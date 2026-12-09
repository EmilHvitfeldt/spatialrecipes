#' Unit-sphere Cartesian coordinates
#'
#' `step_spatial_sphere()` creates a *specification* of a recipe step that will
#' convert the longitude and latitude of one or more geometry columns into
#' Cartesian `x`, `y` and `z` coordinates on the unit sphere.
#'
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points) to convert, for example
#'   [all_geometry_predictors()]. See [recipes::selections()] for more details.
#' @param names A character vector of length 3 with the suffixes of the x, y and
#'   z columns. The new columns are named `{column}_{names[1]}`,
#'   `{column}_{names[2]}` and `{column}_{names[3]}`. Defaults to
#'   `c("x", "y", "z")`.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? By default, the new columns are predictors.
#' @param columns A character string of the selected variable names. This field
#'   is a placeholder and will be populated once [recipes::prep()] is used.
#' @param keep_original_cols A logical to keep the original geometry columns
#'   after the coordinates are created. Defaults to `FALSE`.
#' @param from_crs A named list of the CRS of each geometry column, recorded
#'   when [recipes::prep()] is used. This field is a placeholder and is not
#'   meant to be set by the user.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Longitude jumps from 180 to -180 at the antimeridian, so nearby points can
#' end up far apart in a model. On the unit sphere, nearby points are close in
#' all three columns, with
#' `x = cos(lat) * cos(lon)`, `y = cos(lat) * sin(lon)` and `z = sin(lat)`.
#'
#' The coordinates are on a sphere of radius 1. There is no radius argument, use
#' [recipes::step_normalize()] or [recipes::step_range()] if another scale is
#' needed.
#'
#' The geometry columns must have a CRS. Columns with longitude and latitude
#' coordinates are used as is. Columns in a projected CRS are transformed to
#' longitude and latitude (EPSG:4326) first, so the CRS must be known. Use
#' [sf::st_set_crs()] to assign a CRS to data that has none.
#'
#' Only point geometries are supported. Rows with an empty point (such as the
#' ones [step_sfc_point()] creates for missing coordinates) get `NA`. Any Z or M
#' values are ignored. Points that can't be transformed to longitude and
#' latitude also get `NA` and trigger a warning.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs from the recorded
#' one.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms` and `id`:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{id}{character, id of this step}
#' }
#'
#' @export
#' @examplesIf rlang::is_installed("modeldata")
#' library(recipes)
#' data(ames, package = "modeldata")
#'
#' rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
#'   step_sfc_point(lon = Longitude, lat = Latitude) |>
#'   step_spatial_sphere(all_geometry_predictors()) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_sphere <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    names = c("x", "y", "z"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_sphere")
  ) {
    add_step(
      recipe,
      step_spatial_sphere_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        names = names,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_sphere_new <-
  function(
    terms,
    role,
    trained,
    names,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_sphere",
      terms = terms,
      role = role,
      trained = trained,
      names = names,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_sphere <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_xy_names(x$names, n = 3)

  from_crs <- record_crs(training, columns)
  check_points(training, columns)
  check_has_crs(from_crs)
  check_xy_new_names(columns, x$names)

  step_spatial_sphere_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    names = x$names,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_sphere <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_points(new_data, col_names)

  res <- lapply(unname(col_names), \(col) {
    sphere_columns(new_data[[col]], col, object)
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

sphere_columns <- function(geometry, col, object) {
  if (!isTRUE(sf::st_is_longlat(object$from_crs[[col]]))) {
    geometry <- transform_warn_lost(geometry, 4326, col)
  }
  lonlat <- point_coords(geometry) * pi / 180
  lon <- lonlat[, 1]
  lat <- lonlat[, 2]
  out <- list(cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat))
  out <- lapply(out, \(x) replace(x, is.nan(x), NA_real_))
  names(out) <- paste0(col, "_", object$names)
  out
}

#' @export
print.step_spatial_sphere <-
  function(x, width = max(20, options()$width - 30), ...) {
    print_step(
      x$columns,
      x$terms,
      x$trained,
      width = width,
      title = "Unit-sphere coordinates for "
    )
    invisible(x)
  }

#' @export
tidy.step_spatial_sphere <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  res <- tibble(terms = terms)
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_sphere <- function(x, ...) {
  c("spatialrecipes", "sf")
}
