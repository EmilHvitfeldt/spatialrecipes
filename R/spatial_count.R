#' Count reference points within a radius
#'
#' `step_spatial_count()` creates a *specification* of a recipe step that will
#' count, for each point in one or more geometry columns, the number of points
#' in a fixed set of reference points within one or more radii.
#'
#' \if{html}{\figure{step_spatial_count.png}{options: alt="Three maps of one home with circles of 250, 500 and 1000 meters, labeled with the number of homes inside." width="100%"}}
#'
#' See `vignette("neighborhoods", package = "spatialrecipes")` for more on counts, densities and summaries of neighborhoods.
#'
#' @inheritParams step_spatial_distance
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points) to count reference points for, for example
#'   [all_geometry_predictors()]. See [recipes::selections()] for more details.
#' @param ref An `sfc` or `sf` object of points to count. It is evaluated when
#'   the step is created and stored in the step. It is transformed to the CRS of
#'   each selected column when the recipe is trained. Only the geometry is used,
#'   any attributes of an `sf` object are ignored.
#' @param metric A single string, one of `"haversine"`, `"euclidean"` or
#'   `"manhattan"`. `"haversine"` measures great-circle distance on a sphere
#'   with a radius of 6371010 meters (the radius used by s2, so distances match
#'   [sf::st_distance()]), requires longitude and latitude coordinates, and
#'   returns meters. `"euclidean"` and `"manhattan"` measure
#'   in the units of a projected (or missing) CRS and error on longitude and
#'   latitude coordinates. Defaults to `"haversine"`.
#' @param radius A numeric vector of one or more positive radii, in the units
#'   described for `metric`. Every radius creates one new column per selected
#'   column. This argument is tunable with [tune::tune()], see
#'   [spatial_radius()].
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Only point geometries are supported. Rows with an empty point (such as the
#' ones [step_sfc_point()] creates for missing coordinates) get `NA`.
#'
#' Every selected column gets one new integer column for each value in
#' `radius`, named `{column}_count_{radius}`, with the number of points in
#' `ref` whose distance to the row is greater than 0 and at most the radius. The
#' radius has the same units as the distance for `metric`: meters for
#' `"haversine"`, and the units of the CRS for `"euclidean"` and `"manhattan"`,
#' which require a projected (or missing) CRS.
#'
#' Reference points at (numerically) distance 0 are never counted, so a row
#' doesn't count itself when `ref` contains the training data, even if `ref` was
#' transformed from another CRS, and training and new data are treated the same.
#' This also means that other reference points at exactly the same location as
#' the row are not counted.
#'
#' Rings are the difference between two columns, for example the number of
#' points between 500 and 1000 meters is `{column}_count_1000 -
#' {column}_count_500`.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `radius`, `metric`, and `id`, with one row for each
#' combination of selected column and radius:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{radius}{numeric, the radius}
#'   \item{metric}{character, the distance metric}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_nearest()] for the distance to the nearest reference
#'   point, and [step_spatial_distance()] for the distance to every reference
#'   point.
#' @export
#' @examplesIf rlang::is_installed("modeldata")
#' library(recipes)
#' data(ames, package = "modeldata")
#'
#' # Hand-picked points: the Iowa State University Campanile and the Ames Main
#' # Street Historic District
#' fixed_points <- sf::st_sfc(
#'   sf::st_point(c(-93.6460, 42.0254)),
#'   sf::st_point(c(-93.6136, 42.0256)),
#'   crs = 4326
#' )
#'
#' rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
#'   step_sfc_point(lon = Longitude, lat = Latitude) |>
#'   step_spatial_count(
#'     all_geometry_predictors(),
#'     ref = fixed_points,
#'     radius = c(1000, 3000)
#'   ) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_count <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    ref,
    radius,
    metric = c("haversine", "euclidean", "manhattan"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_count")
  ) {
    rlang::check_required(ref)
    rlang::check_required(radius)
    metric <- rlang::arg_match(metric)

    add_step(
      recipe,
      step_spatial_count_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        ref = ref,
        radius = radius,
        metric = metric,
        ref_index = NULL,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_count_new <-
  function(
    terms,
    role,
    trained,
    ref,
    radius,
    metric,
    ref_index,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_count",
      terms = terms,
      role = role,
      trained = trained,
      ref = ref,
      radius = radius,
      metric = metric,
      ref_index = ref_index,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_count <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_reference(x$ref, arg = "ref", finite = TRUE)
  check_radius(x$radius, arg = "radius")

  from_crs <- record_crs(training, columns)
  check_geometry_types(training, columns)
  check_metric_crs(x$metric, from_crs)
  refs <- dedupe_references(
    references_in_crs(reference_geometry(x$ref), from_crs)
  )

  step_spatial_count_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    ref = refs$ref,
    radius = x$radius,
    metric = x$metric,
    ref_index = refs$index,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_count <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names)

  res <- lapply(unname(col_names), \(col) {
    counts <- count_within_reference(
      point_coords(new_data[[col]]),
      point_coords(object$ref[[object$ref_index[[col]]]]),
      object$metric,
      object$radius
    )
    out <- lapply(seq_along(object$radius), \(i) counts[, i])
    names(out) <- paste0(col, "_count_", format_radius(object$radius))
    out
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

# Checks that `radius` is a non-empty vector of distinct positive numbers.
check_radius <- function(radius, arg = "radius", call = rlang::caller_env()) {
  if (
    !is.numeric(radius) ||
      length(radius) == 0 ||
      anyNA(radius) ||
      !all(is.finite(radius)) ||
      any(radius <= 0)
  ) {
    cli::cli_abort(
      "{.arg {arg}} must be a numeric vector of positive, finite values, not {.obj_type_friendly {radius}}.",
      call = call
    )
  }
  if (anyDuplicated(radius) > 0 || anyDuplicated(format_radius(radius)) > 0) {
    cli::cli_abort(
      "{.arg {arg}} must not contain duplicated values.",
      call = call
    )
  }
  invisible(radius)
}

format_radius <- function(radius) {
  vapply(
    radius,
    \(r) format(r, scientific = FALSE, trim = TRUE, digits = 15),
    character(1)
  )
}

# Number of rows of `ref_xy` within each of `radius` of every row of `xy`, as an
# integer matrix with one column per radius. Rows with missing coordinates give
# `NA`. Rows are processed in chunks sized so that each distance matrix has
# about `max_cells` cells.
count_within_reference <- function(
  xy,
  ref_xy,
  metric,
  radius,
  max_cells = 1e7,
  self_tolerance = 1e-6
) {
  n <- nrow(xy)
  counts <- matrix(NA_integer_, nrow = n, ncol = length(radius))
  if (n == 0) {
    return(counts)
  }
  self_tolerance <- min(self_tolerance, min(radius) / 2)
  chunk_size <- max(1L, floor(max_cells / nrow(ref_xy)))
  for (start in seq.int(1L, n, by = chunk_size)) {
    rows <- start:min(start + chunk_size - 1L, n)
    xy_rows <- xy[rows, , drop = FALSE]
    ok <- !is.na(xy_rows[, 1]) & !is.na(xy_rows[, 2])
    if (!any(ok)) {
      next
    }
    d <- distance_to_ref(xy_rows[ok, , drop = FALSE], ref_xy, metric)
    for (j in seq_along(radius)) {
      counts[rows[ok], j] <- as.integer(rowSums(
        d > self_tolerance & d <= radius[[j]],
        na.rm = TRUE
      ))
    }
  }
  counts
}

#' @export
print.step_spatial_count <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Reference point counts for "
    print_step(
      x$columns,
      x$terms,
      x$trained,
      width = width,
      title = title
    )
    invisible(x)
  }

#' @export
tidy.step_spatial_count <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  radius <- if (is.numeric(x$radius)) x$radius else NA_real_
  n_terms <- length(terms)
  res <- tibble(
    terms = rep(terms, each = length(radius)),
    radius = rep(radius, times = n_terms),
    metric = x$metric
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_count <- function(x, ...) {
  c("spatialrecipes", "sf")
}

#' @rdname tunable_spatialrecipes
#' @include tunable.R
#' @export
tunable.step_spatial_count <- function(x, ...) {
  tibble::tibble(
    name = "radius",
    call_info = list(list(pkg = "spatialrecipes", fun = "spatial_radius")),
    source = "recipe",
    component = "step_spatial_count",
    component_id = x$id
  )
}
