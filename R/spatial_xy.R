#' Extract x and y coordinates
#'
#' `step_spatial_xy()` creates a *specification* of a recipe step that will
#' extract the x and y coordinates of one or more geometry columns into numeric
#' columns, optionally after transforming them to a different coordinate
#' reference system (CRS).
#'
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points) to extract coordinates from, for example
#'   [all_geometry_predictors()]. See [recipes::selections()] for more details.
#' @param crs An optional CRS to transform the selected columns to before the
#'   coordinates are extracted. Anything accepted by [sf::st_crs()] works, such
#'   as an EPSG code (`26915`), a string (`"EPSG:26915"`), or a `crs` object. The
#'   default, `NULL`, extracts the coordinates in the CRS of each column. It is
#'   evaluated when the step is created and stored in the step, so it can't be
#'   tuned with [tune::tune()].
#' @param names A character vector of length 2 with the suffixes of the x and y
#'   columns. The new columns are named `{column}_{names[1]}` and
#'   `{column}_{names[2]}`. Defaults to `c("x", "y")`.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? By default, the new columns are predictors.
#' @param columns A character string of the selected variable names. This field
#'   is a placeholder and will be populated once [recipes::prep()] is used.
#' @param keep_original_cols A logical to keep the original geometry columns
#'   after the coordinates are extracted. Defaults to `FALSE`.
#' @param from_crs A named list of the CRS of each geometry column, recorded
#'   when [recipes::prep()] is used. This field is a placeholder and is not
#'   meant to be set by the user.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Only point geometries are supported. Rows with an empty point (such as the
#' ones [step_sfc_point()] creates for missing coordinates) get `NA`. Any Z or M
#' values are ignored. Points that can't be transformed to `crs`, for example
#' because they are outside the area where it is valid, also get `NA` and
#' trigger a warning.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs from the recorded
#' one. When `crs` is set, every selected column must have a CRS. Use
#' [sf::st_set_crs()] to assign a CRS to data that has none.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `crs`, and `id`:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{crs}{character, a label for the target CRS, `NA` if `crs` is `NULL`}
#'   \item{id}{character, id of this step}
#' }
#'
#' @export
#' @examplesIf rlang::is_installed("modeldata")
#' library(recipes)
#' data(ames, package = "modeldata")
#'
#' # Projected coordinates in meters, UTM zone 15N covers Ames
#' rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
#'   step_sfc_point(lon = Longitude, lat = Latitude) |>
#'   step_spatial_xy(all_geometry_predictors(), crs = 26915) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_xy <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    crs = NULL,
    names = c("x", "y"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_xy")
  ) {
    add_step(
      recipe,
      step_spatial_xy_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        crs = crs,
        names = names,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_xy_new <-
  function(
    terms,
    role,
    trained,
    crs,
    names,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_xy",
      terms = terms,
      role = role,
      trained = trained,
      crs = crs,
      names = names,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_xy <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_target_crs(x$crs, allow_null = TRUE)
  crs <- as_target_crs(x$crs)
  check_xy_names(x$names)

  from_crs <- record_crs(training, columns)
  check_points(training, columns)
  if (!is.null(crs)) {
    check_has_crs(from_crs)
  }
  check_xy_new_names(columns, x$names)

  step_spatial_xy_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    crs = crs,
    names = x$names,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_xy <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_points(new_data, col_names)

  res <- lapply(unname(col_names), \(col) {
    xy_columns(new_data[[col]], col, object)
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

xy_columns <- function(geometry, col, object) {
  needs_transform <- !is.null(object$crs) &&
    !crs_equal(object$from_crs[[col]], object$crs)
  if (needs_transform) {
    geometry <- transform_warn_lost(geometry, object$crs, col)
  }
  xy <- point_coords(geometry)
  out <- list(xy[, 1], xy[, 2])
  names(out) <- paste0(col, "_", object$names)
  out
}

transform_warn_lost <- function(geometry, crs, col) {
  was_empty <- sf::st_is_empty(geometry)
  geometry <- sf::st_transform(geometry, crs)
  lost <- sum(sf::st_is_empty(geometry) & !was_empty)
  if (lost > 0) {
    cli::cli_warn(
      c(
        "{lost} point{?s} in {.field {col}} could not be transformed and {?has/have} {.code NA} coordinates.",
        i = "The points may be outside the area where the target CRS is valid."
      ),
      class = "spatialrecipes_transform_failed"
    )
  }
  geometry
}

#' @export
print.step_spatial_xy <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- if (is.null(x$crs)) {
      "Spatial coordinates for "
    } else {
      paste0(
        "Spatial coordinates in ",
        crs_label(as_target_crs(x$crs)),
        " for "
      )
    }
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
tidy.step_spatial_xy <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  crs <- if (is.null(x$crs)) {
    NA_character_
  } else {
    crs_label(as_target_crs(x$crs))
  }
  res <- tibble(
    terms = terms,
    crs = rep(crs, length(terms))
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_xy <- function(x, ...) {
  c("spatialrecipes", "sf")
}
