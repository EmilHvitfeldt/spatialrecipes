#' Nearest reference point
#'
#' `step_spatial_nearest()` creates a *specification* of a recipe step that
#' will find, for each geometry in one or more geometry columns, the nearest
#' geometry in a fixed set of reference geometries. It returns the distance to
#' it.
#'
#' \if{html}{\figure{step_spatial_nearest.png}{options: alt="Map of Ames with every home colored by the distance to its nearest reference point." width="100%"}}
#'
#' See `vignette("distances", package = "spatialrecipes")` for more on distances, directions and nearest locations.
#'
#' @inheritParams step_spatial_distance
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points, lines or polygons) to find the nearest reference
#'   geometry for, for example [all_geometry_predictors()]. See
#'   [recipes::selections()] for more details.
#' @param ref An `sfc` or `sf` object of points, lines or polygons to search. It
#'   is evaluated when the step is created and stored in the step. It is
#'   transformed to the CRS of each selected column when the recipe is trained.
#'   Only the geometry is used, any attributes of an `sf` object are ignored.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Points, lines and polygons are supported, including their multi versions
#' (`GEOMETRYCOLLECTION` is not). The distance between two shapes is the
#' shortest distance between them, so it is 0 for a point inside a polygon and
#' for shapes that touch or overlap. Rows with an empty geometry (such as the
#' empty points [step_sfc_point()] creates for missing coordinates) get `NA`.
#'
#' Shapes other than points are measured with sf, according to
#' `shape_distance`. See the details of [step_spatial_distance()] for how each
#' option combines with `metric`. `shape_distance` has no effect when all
#' geometries are points.
#'
#' Every selected column gets a new column, `{column}_nearest_dist`, with the
#' distance to the nearest geometry in `ref`, as a plain numeric vector in the
#' units described for `metric`.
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
#' @seealso [step_spatial_distance()] for the distance to every reference
#'   geometry.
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
#'   step_spatial_nearest(all_geometry_predictors(), ref = fixed_points) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_nearest <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    ref,
    metric = c("haversine", "euclidean", "manhattan"),
    shape_distance = c("min_edge", "centroid", "hausdorff"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_nearest")
  ) {
    rlang::check_required(ref)
    metric <- rlang::arg_match(metric)
    shape_distance <- rlang::arg_match(shape_distance)

    add_step(
      recipe,
      step_spatial_nearest_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        ref = ref,
        ref_index = NULL,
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

step_spatial_nearest_new <-
  function(
    terms,
    role,
    trained,
    ref,
    ref_index,
    metric,
    shape_distance,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_nearest",
      terms = terms,
      role = role,
      trained = trained,
      ref = ref,
      ref_index = ref_index,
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
prep.step_spatial_nearest <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_reference(x$ref, finite = TRUE, types = shape_types)

  from_crs <- record_crs(training, columns)
  check_geometry_types(training, columns, shape_types)
  check_metric_crs(x$metric, from_crs)
  refs <- references_in_crs(reference_geometry(x$ref), from_crs)
  check_shape_metric(x$metric, x$shape_distance, c(training[columns], refs))
  refs <- dedupe_references(lapply(refs, reduce_shapes, x$shape_distance))

  step_spatial_nearest_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    ref = refs$ref,
    ref_index = refs$index,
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
bake.step_spatial_nearest <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names, shape_types)
  check_shape_metric(
    object$metric,
    object$shape_distance,
    c(new_data[col_names], object$ref)
  )

  res <- lapply(unname(col_names), \(col) {
    nearest_distance(
      reduce_shapes(new_data[[col]], object$shape_distance),
      object$ref[[object$ref_index[[col]]]],
      object$metric,
      object$shape_distance
    )
  })
  names(res) <- paste0(col_names, "_nearest_dist")

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

#' @export
print.step_spatial_nearest <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Nearest reference point for "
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
tidy.step_spatial_nearest <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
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
required_pkgs.step_spatial_nearest <- function(x, ...) {
  c("spatialrecipes", "sf")
}
