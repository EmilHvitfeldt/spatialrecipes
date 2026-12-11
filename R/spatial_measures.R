#' Geometry measures
#'
#' `step_spatial_measures()` creates a *specification* of a recipe step that
#' will create numeric columns with the area, perimeter, length or vertex count
#' of one or more geometry columns. These describe the size and complexity of
#' polygons and lines, such as parcels, districts, rivers and roads.
#'
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns) to measure, for example [all_geometry_predictors()]. See
#'   [recipes::selections()] for more details.
#' @param measures A character vector of the measures to create, any of
#'   `"area"`, `"perimeter"`, `"length"` and `"vertex_count"`. Each measure adds
#'   one column per selected column. Defaults to all four. It is evaluated when
#'   the step is created and stored in the step, so it can't be tuned with
#'   [tune::tune()].
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? By default, the new columns are predictors.
#' @param columns A character string of the selected variable names. This field
#'   is a placeholder and will be populated once [recipes::prep()] is used.
#' @param keep_original_cols A logical to keep the original geometry columns
#'   after the measures are created. Defaults to `FALSE`.
#' @param from_crs A named list of the CRS of each geometry column, recorded
#'   when [recipes::prep()] is used. This field is a placeholder and is not
#'   meant to be set by the user.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' The new columns are named `{column}_{measure}`, for example
#' `geometry_area`. The measures apply to these geometry types, and give `NA`
#' for all others:
#'
#' \describe{
#'   \item{`"area"`}{polygons and multipolygons.}
#'   \item{`"perimeter"`}{polygons and multipolygons. The length of the
#'     boundary, including the boundaries of holes.}
#'   \item{`"length"`}{linestrings and multilinestrings. Polygons have a
#'     `"perimeter"`, not a `"length"`.}
#'   \item{`"vertex_count"`}{every geometry type. The number of coordinates of
#'     all parts and rings, so the closing vertex of a polygon ring is counted.}
#' }
#'
#' Missing and empty geometries also give `NA`. The values are plain numbers,
#' not `units` objects.
#'
#' The measures are computed with [sf::st_area()] and [sf::st_length()] (on the
#' boundary for the perimeter), so no CRS is required and nothing is
#' transformed. In a projected CRS, or without a CRS, the measures are planar
#' and in the units of the CRS (for example square meters and meters). For
#' columns with longitude and latitude, and when [sf::sf_use_s2()] is `TRUE`,
#' they are geodesic and in square meters and meters, so an equal-area CRS is
#' not needed. With `sf::sf_use_s2(FALSE)`, sf needs the lwgeom package for
#' these columns and errors if it isn't installed. Polygons with longitude and latitude must be valid on the
#' sphere, otherwise sf errors. Use [sf::st_make_valid()] to repair them. Use
#' [step_spatial_transform()] first to measure in a specific CRS, such as an
#' equal-area one.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs from the recorded
#' one.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `measure`, and `id`, with one row per selected column and
#' measure:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{measure}{character, the measure}
#'   \item{id}{character, id of this step}
#' }
#'
#' @export
#' @examples
#' library(recipes)
#'
#' hulls <- tibble::tibble(
#'   y = 1:2,
#'   geometry = sf::st_sfc(
#'     sf::st_polygon(list(rbind(c(0, 0), c(2, 0), c(2, 1), c(0, 1), c(0, 0)))),
#'     sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
#'     crs = 3857
#'   )
#' )
#'
#' rec <- recipe(y ~ ., data = hulls) |>
#'   step_spatial_measures(geometry, measures = c("area", "perimeter")) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 1)
step_spatial_measures <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    measures = c("area", "perimeter", "length", "vertex_count"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_measures")
  ) {
    measures <- rlang::arg_match(measures, measure_choices, multiple = TRUE)

    add_step(
      recipe,
      step_spatial_measures_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        measures = measures,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_measures_new <-
  function(
    terms,
    role,
    trained,
    measures,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_measures",
      terms = terms,
      role = role,
      trained = trained,
      measures = measures,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_measures <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_measures(x$measures, arg = "measures")

  from_crs <- record_crs(training, columns)
  check_xy_new_names(columns, x$measures)

  step_spatial_measures_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    measures = x$measures,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_measures <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)

  res <- lapply(unname(col_names), \(col) {
    out <- lapply(object$measures, \(measure) {
      measure_geometry(new_data[[col]], measure)
    })
    names(out) <- paste0(col, "_", object$measures)
    out
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

measure_choices <- c("area", "perimeter", "length", "vertex_count")

# Geometry types each measure applies to.
measure_types <- list(
  area = c("POLYGON", "MULTIPOLYGON"),
  perimeter = c("POLYGON", "MULTIPOLYGON"),
  length = c("LINESTRING", "MULTILINESTRING")
)

# One value per geometry, `NA` for empty geometries and for types the measure
# doesn't apply to.
measure_geometry <- function(x, measure) {
  out <- rep(NA_real_, length(x))
  applies <- !sf::st_is_empty(x)
  if (measure != "vertex_count") {
    types <- as.character(sf::st_geometry_type(x))
    applies <- applies & types %in% measure_types[[measure]]
  }
  if (!any(applies)) {
    return(out)
  }
  geometry <- x[applies]
  out[applies] <- switch(
    measure,
    area = as.numeric(sf::st_area(geometry)),
    perimeter = as.numeric(sf::st_length(sf::st_boundary(geometry))),
    length = as.numeric(sf::st_length(geometry)),
    vertex_count = vertex_counts(geometry)
  )
  out
}

vertex_counts <- function(x) {
  vapply(unclass(x), count_vertices, numeric(1))
}

# Points are numeric vectors (`NA` if a coordinate is missing), multipoints and
# linestrings are matrices, and everything else is a (nested) list of those.
count_vertices <- function(g) {
  if (is.matrix(g)) {
    as.numeric(nrow(g))
  } else if (is.list(g)) {
    sum(vapply(g, count_vertices, numeric(1)))
  } else if (anyNA(g)) {
    NA_real_
  } else {
    as.numeric(length(g) > 0)
  }
}

check_measures <- function(
  measures,
  arg = "measures",
  call = rlang::caller_env()
) {
  if (length(measures) == 0 || anyDuplicated(measures) > 0) {
    cli::cli_abort(
      "{.arg {arg}} must be a non-empty character vector of distinct measures.",
      call = call
    )
  }
  invisible(measures)
}

#' @export
print.step_spatial_measures <-
  function(x, width = max(20, options()$width - 30), ...) {
    measures <- paste0(x$measures, collapse = ", ")
    title <- paste0("Geometry measures (", measures, ") for ")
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
tidy.step_spatial_measures <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  n_terms <- length(terms)
  res <- tibble(
    terms = rep(terms, each = length(x$measures)),
    measure = rep(as.character(x$measures), times = n_terms)
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_measures <- function(x, ...) {
  c("spatialrecipes", "sf")
}
