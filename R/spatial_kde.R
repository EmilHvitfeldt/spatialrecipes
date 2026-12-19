#' Kernel density of reference points
#'
#' `step_spatial_kde()` creates a *specification* of a recipe step that will
#' estimate, for each point in one or more geometry columns, the kernel density
#' of a fixed set of reference points at that location. It is a smooth
#' alternative to [step_spatial_count()]: nearby reference points contribute
#' more than distant ones, so there is no cliff at the edge of a radius.
#'
#' \if{html}{\figure{step_spatial_kde.png}{options: alt="Map of Ames with every home colored by the kernel density of the homes around it." width="100%"}}
#'
#' See `vignette("neighborhoods", package = "spatialrecipes")` for more on counts, densities and summaries of neighborhoods.
#'
#' @inheritParams step_spatial_count
#' @param ref An `sfc` or `sf` object of points to estimate the density of. It
#'   is evaluated when the step is created and stored in the step. It is
#'   transformed to the CRS of each selected column when the recipe is trained.
#'   Only the geometry is used, any attributes of an `sf` object are ignored.
#' @param bandwidth A numeric vector of one or more positive bandwidths, in the
#'   units described for `metric`. The bandwidth is the scale of the kernel:
#'   the standard deviation for `"gaussian"`, and the distance beyond which a
#'   reference point no longer contributes for the other kernels. Every
#'   bandwidth creates one new column per selected column. There is no default,
#'   since a good bandwidth depends on the scale of the data. This argument is
#'   tunable with [tune::tune()], see [spatial_bandwidth()].
#' @param kernel A single string, one of `"gaussian"`, `"epanechnikov"`,
#'   `"quartic"`, `"triangular"` or `"uniform"`. Defaults to `"gaussian"`.
#' @param metric A single string, one of `"haversine"` or `"euclidean"`.
#'   `"haversine"` measures great-circle distance on a sphere with a radius of
#'   6371010 meters (the radius used by s2, so distances match
#'   [sf::st_distance()]), requires longitude and latitude coordinates, and
#'   returns meters. `"euclidean"` measures in the units of a projected (or
#'   missing) CRS and errors on longitude and latitude coordinates. Defaults to
#'   `"haversine"`.
#' @inherit step_spatial_count return
#' @details
#'
#' Only point geometries are supported. Rows with an empty point get `NA`.
#'
#' Every selected column gets one new numeric column for each value in
#' `bandwidth`, named `{column}_kde_{bandwidth}`, with the sum over all
#' reference points at distance \eqn{d} greater than 0 of the two-dimensional
#' kernel \eqn{K(d / h) / h^2}, where \eqn{h} is the bandwidth. Every kernel
#' integrates to 1 over the plane, so the result is the density of reference
#' points per unit area, in reference points per squared meter for
#' `"haversine"` and per squared CRS unit for `"euclidean"`. Multiplying it by
#' an area gives the expected number of reference points in that area, and it
#' is comparable between bandwidths. The values are small when the unit is
#' small, which matters for models that are sensitive to scale, so consider
#' normalizing the new columns, for example with [recipes::step_normalize()].
#'
#' The kernels, with \eqn{u = d / h}, are:
#'
#' * `"gaussian"`: proportional to \eqn{\exp(-u^2 / 2)}, with no cutoff.
#' * `"epanechnikov"`: proportional to \eqn{1 - u^2} for \eqn{u < 1}.
#' * `"quartic"`: proportional to \eqn{(1 - u^2)^2} for \eqn{u < 1}.
#' * `"triangular"`: proportional to \eqn{1 - u} for \eqn{u < 1}.
#' * `"uniform"`: constant for \eqn{u \le 1}, which is `step_spatial_count()`
#'   divided by the area of the circle.
#'
#' Reference points at (numerically) distance 0 are left out, so a row doesn't
#' contribute to its own density when `ref` contains the training data, even if
#' `ref` was transformed from another CRS, and training and new data are
#' treated the same. This also means that other reference points at exactly the
#' same location as the row are left out.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `bandwidth`, `kernel`, `metric`, and `id`, with one row for
#' each combination of selected column and bandwidth:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{bandwidth}{numeric, the bandwidth}
#'   \item{kernel}{character, the kernel}
#'   \item{metric}{character, the distance metric}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_count()] for the number of reference points within a
#'   radius, and [step_spatial_nearest()] for the distance to the nearest
#'   reference point.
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
#'   step_spatial_kde(
#'     all_geometry_predictors(),
#'     ref = fixed_points,
#'     bandwidth = c(1000, 3000)
#'   ) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_kde <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    ref,
    bandwidth,
    kernel = c("gaussian", "epanechnikov", "quartic", "triangular", "uniform"),
    metric = c("haversine", "euclidean"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_kde")
  ) {
    rlang::check_required(ref)
    rlang::check_required(bandwidth)
    kernel <- rlang::arg_match(kernel)
    metric <- rlang::arg_match(metric)

    add_step(
      recipe,
      step_spatial_kde_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        ref = ref,
        bandwidth = bandwidth,
        kernel = kernel,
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

step_spatial_kde_new <-
  function(
    terms,
    role,
    trained,
    ref,
    bandwidth,
    kernel,
    metric,
    ref_index,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_kde",
      terms = terms,
      role = role,
      trained = trained,
      ref = ref,
      bandwidth = bandwidth,
      kernel = kernel,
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
prep.step_spatial_kde <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_reference(x$ref, arg = "ref", finite = TRUE)
  check_radius(x$bandwidth, arg = "bandwidth")

  from_crs <- record_crs(training, columns)
  check_geometry_types(training, columns)
  check_metric_crs(x$metric, from_crs)
  refs <- dedupe_references(
    references_in_crs(reference_geometry(x$ref), from_crs)
  )

  step_spatial_kde_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    ref = refs$ref,
    bandwidth = x$bandwidth,
    kernel = x$kernel,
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
bake.step_spatial_kde <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names)

  res <- lapply(unname(col_names), \(col) {
    density <- kde_at_reference(
      point_coords(new_data[[col]]),
      point_coords(object$ref[[object$ref_index[[col]]]]),
      object$metric,
      object$bandwidth,
      object$kernel
    )
    out <- lapply(seq_along(object$bandwidth), \(i) density[, i])
    names(out) <- paste0(col, "_kde_", format_radius(object$bandwidth))
    out
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

# Two-dimensional kernels, as functions of the scaled distance `u` that
# integrate to 1 over the plane.
kde_kernel <- function(kernel, u) {
  switch(
    kernel,
    gaussian = exp(-u^2 / 2) / (2 * pi),
    epanechnikov = ifelse(u < 1, 2 / pi * (1 - u^2), 0),
    quartic = ifelse(u < 1, 3 / pi * (1 - u^2)^2, 0),
    triangular = ifelse(u < 1, 3 / pi * (1 - u), 0),
    uniform = ifelse(u <= 1, 1 / pi, 0)
  )
}

# Kernel density of the rows of `ref_xy` at every row of `xy`, as a numeric
# matrix with one column per bandwidth. Rows with missing coordinates give `NA`.
# Rows are processed in chunks sized so that each distance matrix has about
# `max_cells` cells.
kde_at_reference <- function(
  xy,
  ref_xy,
  metric,
  bandwidth,
  kernel,
  max_cells = 1e7,
  self_tolerance = 1e-6
) {
  n <- nrow(xy)
  out <- matrix(NA_real_, nrow = n, ncol = length(bandwidth))
  if (n == 0) {
    return(out)
  }
  self_tolerance <- min(self_tolerance, min(bandwidth) / 2)
  chunk_size <- max(1L, floor(max_cells / nrow(ref_xy)))
  for (start in seq.int(1L, n, by = chunk_size)) {
    rows <- start:min(start + chunk_size - 1L, n)
    xy_rows <- xy[rows, , drop = FALSE]
    ok <- !is.na(xy_rows[, 1]) & !is.na(xy_rows[, 2])
    if (!any(ok)) {
      next
    }
    d <- distance_to_ref(xy_rows[ok, , drop = FALSE], ref_xy, metric)
    keep <- d > self_tolerance
    keep[is.na(keep)] <- FALSE
    for (j in seq_along(bandwidth)) {
      k <- kde_kernel(kernel, d / bandwidth[[j]]) / bandwidth[[j]]^2
      k[!keep] <- 0
      out[rows[ok], j] <- rowSums(k)
    }
  }
  out
}

#' @export
print.step_spatial_kde <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Reference kernel density for "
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
tidy.step_spatial_kde <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  bandwidth <- if (is.numeric(x$bandwidth)) x$bandwidth else NA_real_
  n_terms <- length(terms)
  res <- tibble(
    terms = rep(terms, each = length(bandwidth)),
    bandwidth = rep(bandwidth, times = n_terms),
    kernel = x$kernel,
    metric = x$metric
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_kde <- function(x, ...) {
  c("spatialrecipes", "sf")
}

#' @rdname tunable_spatialrecipes
#' @include tunable.R
#' @export
tunable.step_spatial_kde <- function(x, ...) {
  tibble::tibble(
    name = "bandwidth",
    call_info = list(list(pkg = "spatialrecipes", fun = "spatial_bandwidth")),
    source = "recipe",
    component = "step_spatial_kde",
    component_id = x$id
  )
}
