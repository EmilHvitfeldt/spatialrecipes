#' Distance to a reference location
#'
#' `step_spatial_distance()` creates a *specification* of a recipe step that
#' will compute the distance from each geometry in one or more geometry columns
#' to a reference: a fixed set of geometries (`ref`), or a second geometry
#' column in the data (`ref_col`).
#'
#' \if{html}{\figure{step_spatial_distance.png}{options: alt="Map of Ames with six homes joined by straight lines to two reference points, each line labeled with its length in meters." width="100%"}}
#'
#' See `vignette("distances", package = "spatialrecipes")` for more on distances, directions and nearest locations.
#'
#' @inheritParams doc_params
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points, lines or polygons) to compute distances from, for
#'   example [all_geometry_predictors()]. See [recipes::selections()] for more
#'   details.
#' @param ref An `sfc` or `sf` object of points, lines or polygons to measure
#'   distances to. It is evaluated when the step is created and stored in the
#'   step. It is transformed to the CRS of each selected column when the recipe
#'   is trained. Exactly one of `ref` and `ref_col` must be given.
#' @param ref_col A call to `vars()` to select a second geometry column in the
#'   data to measure distances to, row by row. It must select exactly one `sfc`
#'   column with the same CRS as the columns in `...`, and is never itself used
#'   as a column to measure from. Exactly one of `ref` and `ref_col` must be
#'   given.
#' @param metric A single string, one of `"haversine"`, `"euclidean"` or
#'   `"manhattan"`. `"haversine"` measures great-circle distance on a sphere
#'   with a radius of 6371010 meters (the radius used by s2, so distances match
#'   [sf::st_distance()]), requires longitude and latitude coordinates, and
#'   returns meters. `"euclidean"` and `"manhattan"` measure in the units of a
#'   projected (or missing) CRS and error on longitude and latitude
#'   coordinates. Lines and polygons are measured with sf, where `"manhattan"`
#'   is not supported. Defaults to `"haversine"`.
#' @param shape_distance A single string, one of `"min_edge"`, `"centroid"` or
#'   `"hausdorff"`, for how the distance is measured when lines or polygons are
#'   involved. `"min_edge"` is the shortest distance between the two shapes,
#'   `"centroid"` first reduces every shape to its centroid, and `"hausdorff"`
#'   is the Hausdorff distance between the two shapes. It has no effect on
#'   points. Defaults to `"min_edge"`. It is evaluated when the step is created
#'   and stored in the step, so it can't be tuned with [tune::tune()].
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Points, lines and polygons are supported, including their multi versions
#' (`GEOMETRYCOLLECTION` is not). The distance between two shapes is the
#' shortest distance between them, so it is 0 for a point inside a polygon and
#' for shapes that touch or overlap. Rows with an empty geometry (such as the
#' empty points [step_sfc_point()] creates for missing coordinates) get a
#' distance of `NA`.
#'
#' Shapes other than points are measured with sf, according to
#' `shape_distance`:
#'
#' \describe{
#'   \item{`"min_edge"`}{the shortest distance between the two shapes.
#'     `"euclidean"` is planar in the units of the CRS, and `"haversine"` is
#'     geodesic in meters using s2, which needs `sf::sf_use_s2()` to be `TRUE`
#'     and uses the same sphere radius of 6371010 meters as for points.
#'     `"manhattan"` is not supported.}
#'   \item{`"centroid"`}{the distance between the centroids of the two shapes,
#'     measured as for points. Centroids are planar, so it needs a projected
#'     CRS and `"euclidean"` or `"manhattan"`, not `"haversine"`.}
#'   \item{`"hausdorff"`}{the Hausdorff distance between the two shapes, the
#'     largest distance from a point on one shape to the nearest point on the
#'     other. It is computed by GEOS on a projected CRS, so it needs
#'     `"euclidean"`.}
#' }
#'
#' `shape_distance` has no effect when all geometries are points.
#'
#' The new columns are plain numeric vectors, not `units` objects, and depend
#' on what is passed to the step:
#'
#' - With `ref`, every selected column gets one new column for each point in
#'   `ref`, named `{column}_dist_{i}` where `i` is the position of the point in
#'   `ref`. One reference point gives one column and five reference points give
#'   five, each holding the distance from that row to that point. The distances
#'   to all points are computed for every row.
#' - With `ref_col`, every selected column gets a single new column named
#'   `{column}_dist`. The distance is computed row by row, between the point in
#'   the selected column and the point in `ref_col` on the same row.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `metric`, `shape_distance`, and `id`:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{metric}{character, the distance metric}
#'   \item{shape_distance}{character, how distances to shapes are measured}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_bearing()] for the direction to a reference.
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
#'   step_spatial_distance(all_geometry_predictors(), ref = fixed_points) |>
#'   prep()
#'
#' # One column per reference point
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_distance <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    ref = NULL,
    ref_col = NULL,
    metric = c("haversine", "euclidean", "manhattan"),
    shape_distance = c("min_edge", "centroid", "hausdorff"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_distance")
  ) {
    metric <- rlang::arg_match(metric)
    shape_distance <- rlang::arg_match(shape_distance)

    add_step(
      recipe,
      step_spatial_distance_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        ref = ref,
        ref_col = ref_col,
        metric = metric,
        shape_distance = shape_distance,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_distance_new <-
  function(
    terms,
    role,
    trained,
    ref,
    ref_col,
    metric,
    shape_distance,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_distance",
      terms = terms,
      role = role,
      trained = trained,
      ref = ref,
      ref_col = ref_col,
      metric = metric,
      shape_distance = shape_distance,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_distance <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_ref_args(x$ref, x$ref_col, "measure distances to")
  check_reference(x$ref, allow_null = TRUE, types = shape_types)

  ref_col <- select_ref_col(x$ref_col, training, info)
  columns <- setdiff(columns, ref_col)

  from_crs <- record_crs(training, c(columns, ref_col))
  check_geometry_types(training, c(columns, ref_col), shape_types)
  check_metric_crs(x$metric, from_crs)

  check_same_crs(from_crs, columns, ref_col)
  ref <- references_in_crs(reference_geometry(x$ref), from_crs)
  check_shape_metric(
    x$metric,
    x$shape_distance,
    c(training[c(columns, ref_col)], ref)
  )
  ref <- lapply(ref, reduce_shapes, x$shape_distance)

  step_spatial_distance_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    ref = ref,
    ref_col = ref_col,
    metric = x$metric,
    shape_distance = x$shape_distance,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_distance <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  col_names <- c(object$columns, object$ref_col)
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names, shape_types)
  check_shape_metric(
    object$metric,
    object$shape_distance,
    c(new_data[col_names], object$ref)
  )

  res <- lapply(unname(object$columns), \(col) {
    distance_columns(new_data, col, object)
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

distance_columns <- function(new_data, col, object) {
  x <- reduce_shapes(new_data[[col]], object$shape_distance)
  if (is.null(object$ref_col)) {
    dist <- distances_to_ref(
      x,
      object$ref[[col]],
      object$metric,
      object$shape_distance
    )
    new_names <- paste0(col, "_dist_", seq_len(ncol(dist)))
  } else {
    y <- reduce_shapes(new_data[[object$ref_col]], object$shape_distance)
    dist <- matrix(
      distances_by_row(x, y, object$metric, object$shape_distance),
      ncol = 1
    )
    new_names <- paste0(col, "_dist")
  }
  out <- lapply(seq_along(new_names), \(i) dist[, i])
  names(out) <- new_names
  out
}

#' @export
print.step_spatial_distance <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Spatial distance on "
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
tidy.step_spatial_distance <- function(x, ...) {
  if (is_trained(x)) {
    terms <- x$columns
  } else {
    terms <- unname(sel2char(x$terms))
  }
  res <- tibble(
    terms = terms,
    metric = x$metric,
    shape_distance = x$shape_distance
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_distance <- function(x, ...) {
  c("spatialrecipes", "sf")
}
