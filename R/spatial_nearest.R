#' Nearest reference point
#'
#' `step_spatial_nearest()` creates a *specification* of a recipe step that
#' will find, for each point in one or more geometry columns, the nearest point
#' in a fixed set of reference points. It returns the distance to that point and
#' its position in `ref`.
#'
#' @inheritParams step_spatial_distance
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points) to find the nearest reference point for, for
#'   example [all_geometry_predictors()]. See [recipes::selections()] for more
#'   details.
#' @param ref An `sfc` or `sf` object of points to search. It is evaluated when
#'   the step is created and stored in the step. It is transformed to the CRS of
#'   each selected column when the recipe is trained. Only the geometry is used,
#'   any attributes of an `sf` object are ignored.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Only point geometries are supported. Rows with an empty point (such as the
#' ones [step_sfc_point()] creates for missing coordinates) get `NA` in both new
#' columns.
#'
#' Every selected column gets two new columns:
#'
#' - `{column}_nearest_dist`: the distance to the nearest point in `ref`, as a
#'   plain numeric vector in the units described for `metric`.
#' - `{column}_nearest_id`: the position of that point in `ref`, as an integer.
#'   If several points are equally near, the first one is used.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `metric`, and `id`:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{metric}{character, the distance metric}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_distance()] for the distance to every reference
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
    ref,
    metric = c("haversine", "euclidean", "manhattan"),
    role = "predictor",
    trained = FALSE,
    columns = NULL,
    crs = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_nearest")
  ) {
    rlang::check_required(ref)
    metric <- rlang::arg_match(metric)
    ref <- check_reference(ref, finite = TRUE)

    add_step(
      recipe,
      step_spatial_nearest_new(
        terms = rlang::enquos(...),
        ref = ref,
        ref_index = NULL,
        metric = metric,
        role = role,
        trained = trained,
        columns = columns,
        crs = crs,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_nearest_new <-
  function(
    terms,
    ref,
    ref_index,
    metric,
    role,
    trained,
    columns,
    crs,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_nearest",
      terms = terms,
      ref = ref,
      ref_index = ref_index,
      metric = metric,
      role = role,
      trained = trained,
      columns = columns,
      crs = crs,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_nearest <- function(x, training, info = NULL, ...) {
  if (isTRUE(x$trained)) {
    return(x)
  }

  columns <- recipes::recipes_eval_select(x$terms, training, info)

  crs <- record_crs(training, columns)
  check_points(training, columns)
  check_metric_crs(x$metric, crs)
  refs <- dedupe_references(references_in_crs(x$ref, crs))

  step_spatial_nearest_new(
    terms = x$terms,
    ref = refs$ref,
    ref_index = refs$index,
    metric = x$metric,
    role = x$role,
    trained = TRUE,
    columns = columns,
    crs = crs,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_nearest <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$crs)
  check_points(new_data, col_names)

  res <- list()
  for (col in col_names) {
    nearest <- nearest_reference(
      point_coords(new_data[[col]]),
      point_coords(object$ref[[object$ref_index[[col]]]]),
      object$metric
    )
    res[[paste0(col, "_nearest_dist")]] <- nearest$dist
    res[[paste0(col, "_nearest_id")]] <- nearest$index
  }

  if (length(res) > 0) {
    res <- tibble::new_tibble(res, nrow = nrow(new_data))
    recipes::check_name(res, new_data, object, newname = names(res))
    new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  }
  recipes::remove_original_cols(new_data, object, object$columns)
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
    metric = x$metric
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_nearest <- function(x, ...) {
  c("spatialrecipes", "sf")
}
