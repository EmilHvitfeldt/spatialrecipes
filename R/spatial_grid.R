#' Grid cell index
#'
#' `step_spatial_grid()` creates a *specification* of a recipe step that will
#' assign each point in the selected columns to a cell of a global grid, and
#' return the cell as a factor. The factor can be followed by steps such as
#' [recipes::step_dummy()], target encoding or feature hashing.
#'
#' See the [Regions: joins, grids and shapes](https://emilhvitfeldt.github.io/spatialrecipes/articles/regions.html) article for maps of what this step does.
#'
#' @inheritParams doc_params
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which point columns
#'   (`sfc` columns) to index, for example [all_geometry_predictors()]. See
#'   [recipes::selections()] for more details.
#' @param type A single string, one of `"s2"` or `"geohash"`. It is evaluated
#'   when the step is created and stored in the step, so it can't be tuned with
#'   [tune::tune()].
#' @param resolution A whole number, or a vector of unique whole numbers, giving
#'   the size of the cells. Larger values give smaller cells. For `"s2"` it is
#'   the cell level, from 0 to 30. For `"geohash"` it is the number of
#'   characters in the geohash, from 1 to 12. Use a vector to get one column per
#'   resolution. Defaults to `NULL`, which uses 10 for `"s2"` (cells of about 10
#'   kilometers across) and 5 for `"geohash"` (cells of about 5 kilometers
#'   across). The default is resolved in [recipes::prep()]. A single value is
#'   tunable with [grid_resolution()], a vector is not.
#' @param levels A named list of the cells of each new column seen when
#'   [recipes::prep()] is used. This field is a placeholder and is not meant to
#'   be set by the user.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' The new columns are factors named `{column}_{type}_{resolution}`, for example
#' `geometry_s2_10`. The levels are the sorted cell identifiers seen in
#' [recipes::prep()]. For `"s2"` the identifier is the cell token, a
#' hexadecimal string, and for `"geohash"` it is the geohash.
#'
#' Cells that are not seen in [recipes::prep()] become `NA` in
#' [recipes::bake()], because they are not levels of the factor. Use
#' [recipes::step_unknown()] afterwards to give them a level. Note that
#' [recipes::step_novel()] can't help, since it only recodes the levels it was
#' trained on. Missing and empty points, and points with longitude outside of
#' -180 to 180 or latitude outside of -90 to 90, also give `NA`.
#'
#' The cell indexes use longitude and latitude. Columns in a geographic CRS
#' (such as EPSG:4326 or EPSG:4230) are used as they are, with no datum shift.
#' Columns in a projected CRS are transformed to EPSG:4326 internally, so the
#' columns themselves are never changed. Points that can't be transformed give
#' `NA` and a warning of class `spatialrecipes_transform_failed`. A column
#' without a CRS is an error, since it can't be transformed.
#' The CRS of the point columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs from the
#' recorded one.
#'
#' The `"s2"` type uses the s2 package, which is installed with sf. The
#' `"geohash"` type needs the geohashTools package.
#'
#' # Multiple resolutions
#'
#' When `resolution` is a vector, the step returns one column per resolution,
#' in the order given, each with its own levels. Both grids are hierarchical:
#' an s2 cell at a coarser level contains the cells of the finer levels, and a
#' geohash is a prefix of the longer geohashes inside it. The columns therefore
#' form a true hierarchy, which lets downstream encoding steps pool information
#' at several scales.
#'
#' A vector `resolution` can't be tuned with [tune::tune()], and
#' [recipes::tunable()] returns no parameters for it.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `type`, `resolution`, and `id`, with one row per selected
#' column and resolution:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{type}{character, the type of grid}
#'   \item{resolution}{integer, the resolution. `NA` for an untrained step
#'     where it is being tuned.}
#'   \item{id}{character, id of this step}
#' }
#'
#' @export
#' @examples
#' library(recipes)
#'
#' points <- tibble::tibble(
#'   y = 1:3,
#'   geometry = sf::st_sfc(
#'     sf::st_point(c(-93.65, 42.03)),
#'     sf::st_point(c(-93.64, 42.04)),
#'     sf::st_point(c(-93.20, 42.50)),
#'     crs = 4326
#'   )
#' )
#'
#' rec <- recipe(y ~ ., data = points) |>
#'   step_spatial_grid(geometry, type = "s2", resolution = 8) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 1)
#'
#' # Several resolutions, from coarse to fine
#' recipe(y ~ ., data = points) |>
#'   step_spatial_grid(geometry, resolution = c(5, 8, 12)) |>
#'   prep() |>
#'   bake(new_data = NULL)
step_spatial_grid <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    type = c("s2", "geohash"),
    resolution = NULL,
    levels = NULL,
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_grid")
  ) {
    type <- rlang::arg_match(type)

    add_step(
      recipe,
      step_spatial_grid_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        type = type,
        resolution = resolution,
        levels = levels,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_grid_new <-
  function(
    terms,
    role,
    trained,
    type,
    resolution,
    levels,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_grid",
      terms = terms,
      role = role,
      trained = trained,
      type = type,
      resolution = resolution,
      levels = levels,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_grid <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  resolution <- resolution_or_default(x)
  check_grid_resolution(resolution, x$type, arg = "resolution")
  resolution <- as.integer(resolution)
  suffixes <- grid_suffixes(x$type, resolution)

  from_crs <- record_crs(training, columns)
  check_has_crs(from_crs)
  check_geometry_types(training, columns)
  check_xy_new_names(columns, suffixes)

  levels <- list()
  for (col in columns) {
    cells <- grid_cells(
      training[[col]],
      x$type,
      resolution,
      from_crs[[col]],
      col
    )
    for (i in seq_along(resolution)) {
      levels[[paste0(col, "_", suffixes[i])]] <- sort(unique(cells[[i]]))
    }
  }

  step_spatial_grid_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    type = x$type,
    resolution = resolution,
    levels = levels,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_grid <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names)

  suffixes <- grid_suffixes(object$type, object$resolution)
  res <- list()
  for (col in col_names) {
    cells <- grid_cells(
      new_data[[col]],
      object$type,
      object$resolution,
      object$from_crs[[col]],
      col
    )
    for (i in seq_along(suffixes)) {
      name <- paste0(col, "_", suffixes[i])
      res[[name]] <- factor(cells[[i]], levels = object$levels[[name]])
    }
  }

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

# Suffixes of the new columns, one per resolution.
grid_suffixes <- function(type, resolution) {
  paste0(type, "_", resolution)
}

grid_defaults <- list(s2 = 10L, geohash = 5L)

# The resolution of the step, or the default of its type when not set.
resolution_or_default <- function(x) {
  if (is.null(x$resolution)) {
    grid_defaults[[x$type]]
  } else {
    x$resolution
  }
}

grid_ranges <- list(s2 = c(0L, 30L), geohash = c(1L, 12L))

check_grid_resolution <- function(
  resolution,
  type,
  arg = "resolution",
  call = rlang::caller_env()
) {
  range <- grid_ranges[[type]]
  ok <- is.numeric(resolution) &&
    length(resolution) >= 1 &&
    !anyNA(resolution) &&
    all(resolution == round(resolution)) &&
    all(resolution >= range[1]) &&
    all(resolution <= range[2])
  if (!ok) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a whole number, or a vector of whole numbers, from {range[1]} to {range[2]} for {.code type = {.val {type}}}.",
        x = "Instead, {.arg {arg}} is {.obj_type_friendly {resolution}}."
      ),
      call = call
    )
  }
  if (anyDuplicated(resolution) > 0) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must not contain duplicates.",
        x = "Duplicated values: {.val {unique(resolution[duplicated(resolution)])}}."
      ),
      call = call
    )
  }
  invisible(resolution)
}

# Cell identifiers of the points in `x`, as strings, one character vector per
# resolution. `NA` for empty points and for coordinates outside of longitude and
# latitude ranges. The conversion to longitude and latitude happens once.
grid_cells <- function(
  x,
  type,
  resolution,
  from_crs,
  col,
  call = rlang::caller_env()
) {
  xy <- point_coords(as_lonlat(x, from_crs, col))
  lon <- xy[, 1]
  lat <- xy[, 2]
  # Longitude 180 is the same meridian as -180.
  lon[lon %in% 180] <- -180
  ok <- is.finite(lon) &
    is.finite(lat) &
    lon >= -180 &
    lon <= 180 &
    lat >= -90 &
    lat <= 90
  out <- rep(list(rep(NA_character_, length(lon))), length(resolution))
  if (!any(ok)) {
    return(out)
  }
  cells <- switch(
    type,
    s2 = s2_cells(lon[ok], lat[ok], resolution),
    geohash = geohash_cells(lon[ok], lat[ok], resolution, call = call)
  )
  for (i in seq_along(resolution)) {
    out[[i]][ok] <- cells[[i]]
  }
  out
}

s2_cells <- function(lon, lat, levels) {
  cells <- s2::as_s2_cell(s2::s2_lnglat(lon, lat))
  lapply(levels, \(level) as.character(s2::s2_cell_parent(cells, level)))
}

geohash_cells <- function(lon, lat, precisions, call = rlang::caller_env()) {
  rlang::check_installed(
    "geohashTools",
    reason = "to use `type = \"geohash\"`."
  )
  # Latitude 90 is outside of the half-open range of the geohash grid.
  lat <- pmin(lat, 90 - 1e-9)
  lapply(precisions, \(precision) geohashTools::gh_encode(lat, lon, precision))
}

#' @export
print.step_spatial_grid <-
  function(x, width = max(20, options()$width - 30), ...) {
    resolution <- resolution_or_default(x)
    if (is.numeric(resolution)) {
      resolution <- paste(resolution, collapse = ", ")
    } else {
      resolution <- "tuned"
    }
    title <- paste0(
      "Grid cells (",
      x$type,
      ", resolution ",
      resolution,
      ") for "
    )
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
tidy.step_spatial_grid <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  resolution <- resolution_or_default(x)
  if (!is.numeric(resolution)) {
    resolution <- NA_integer_
  }
  resolution <- as.integer(resolution)
  n_terms <- length(terms)
  res <- tibble(
    terms = rep(terms, each = length(resolution)),
    type = x$type,
    resolution = rep(resolution, times = n_terms)
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_grid <- function(x, ...) {
  backend <- switch(x$type, s2 = "s2", geohash = "geohashTools")
  c("spatialrecipes", "sf", backend)
}

#' @rdname tunable_spatialrecipes
#' @include tunable.R
#' @export
tunable.step_spatial_grid <- function(x, ...) {
  range <- switch(x$type, s2 = c(4L, 20L), geohash = c(3L, 9L))
  res <- tibble::tibble(
    name = "resolution",
    call_info = list(
      list(pkg = "spatialrecipes", fun = "grid_resolution", range = range)
    ),
    source = "recipe",
    component = "step_spatial_grid",
    component_id = x$id
  )
  if (length(x$resolution) > 1) {
    res <- res[0, ]
  }
  res
}
