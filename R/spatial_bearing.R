#' Bearing to a reference location
#'
#' `step_spatial_bearing()` creates a *specification* of a recipe step that
#' will compute the compass direction from each point in one or more geometry
#' columns to a reference: a fixed set of points (`ref`), or a second geometry
#' column in the data (`ref_col`).
#'
#' @inheritParams step_spatial_distance
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points) to compute bearings from, for example
#'   [all_geometry_predictors()]. See [recipes::selections()] for more details.
#' @param ref An `sfc` or `sf` object of points to compute bearings to. It is
#'   evaluated when the step is created and stored in the step. It is
#'   transformed to the CRS of each selected column when the recipe is trained.
#'   Exactly one of `ref` and `ref_col` must be given.
#' @param aggregate A single string, one of `"nearest"` or `"all"`. Only used
#'   with `ref`. `"nearest"` returns the bearing to the nearest reference point
#'   only, and `"all"` returns the bearing to every reference point. Averaging
#'   bearings is not meaningful, so there is no `"mean"`. Defaults to
#'   `"nearest"`.
#' @param output A single string, one of `"degrees"` or `"sincos"`. `"degrees"`
#'   returns the bearing in degrees clockwise from north, in `[0, 360)`.
#'   `"sincos"` returns two columns, the sine and cosine of the bearing, which
#'   avoids the jump between 359 and 0 degrees. Defaults to `"degrees"`.
#' @param columns A character string of the selected variable names. This field
#'   is a placeholder and will be populated once [recipes::prep()] is used.
#' @param crs A named list of the CRS of each geometry column, recorded when
#'   [recipes::prep()] is used. This field is a placeholder and is not meant to
#'   be set by the user.
#' @param keep_original_cols A logical to keep the original geometry columns
#'   after the bearings are computed. Defaults to `FALSE`.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Only point geometries are supported. Rows with an empty point (such as the
#' ones [step_sfc_point()] creates for missing coordinates) get `NA`. The
#' bearing between two identical points is undefined and also gives `NA`. For
#' longitude and latitude coordinates, points less than a micrometre apart are
#' treated as identical.
#'
#' For columns with longitude and latitude coordinates the bearing is the
#' initial bearing of the great-circle path on a sphere. For projected columns
#' (and columns without a CRS) the bearing is the planar angle between the two
#' points, with north being the positive y direction.
#'
#' The new columns are plain numeric vectors. With `output = "degrees"` the
#' columns are named as follows, and with `output = "sincos"` each of them is
#' replaced by two columns with the suffixes `_sin` and `_cos`:
#'
#' - With `ref` and `aggregate = "nearest"`, every selected column gets a
#'   single column named `{column}_bearing`, holding the bearing to the nearest
#'   point in `ref`.
#' - With `ref` and `aggregate = "all"`, every selected column gets one column
#'   for each point in `ref`, named `{column}_bearing_{i}` where `i` is the
#'   position of the point in `ref`.
#' - With `ref_col`, every selected column gets a single column named
#'   `{column}_bearing`. The bearing is computed row by row, between the point
#'   in the selected column and the point in `ref_col` on the same row.
#'
#' The nearest point is found with haversine distance for longitude and
#' latitude coordinates, and Euclidean distance otherwise.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `aggregate`, `output`, and `id`:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{aggregate}{character, how multiple reference points are handled, or
#'     `NA` when `ref_col` is used}
#'   \item{output}{character, the encoding of the bearing}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_distance()] for the distance to a reference.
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
#'   step_spatial_bearing(all_geometry_predictors(), ref = fixed_points) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_bearing <-
  function(
    recipe,
    ...,
    ref = NULL,
    ref_col = NULL,
    aggregate = c("nearest", "all"),
    output = c("degrees", "sincos"),
    role = "predictor",
    trained = FALSE,
    columns = NULL,
    crs = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_bearing")
  ) {
    ref_col <- rlang::enexpr(ref_col)
    has_ref <- !is.null(ref)
    has_ref_col <- !is.null(ref_col)
    if (has_ref_col) {
      if (!rlang::is_symbol(ref_col) && !rlang::is_string(ref_col)) {
        cli::cli_abort("{.arg ref_col} must be a single column name.")
      }
      ref_col <- rlang::as_string(ref_col)
    }

    if (has_ref && has_ref_col) {
      cli::cli_abort(
        c(
          "Both {.arg ref} and {.arg ref_col} were supplied.",
          i = "Supply only one of them."
        )
      )
    }
    if (!has_ref && !has_ref_col) {
      cli::cli_abort(
        c(
          "Neither {.arg ref} nor {.arg ref_col} was supplied.",
          i = "Supply {.arg ref} to compute bearings to fixed points, or {.arg ref_col} to compute bearings to another geometry column."
        )
      )
    }

    aggregate <- rlang::arg_match(aggregate)
    output <- rlang::arg_match(output)
    if (has_ref) {
      check_reference(ref, finite = TRUE)
      ref <- reference_geometry(ref)
    }

    add_step(
      recipe,
      step_spatial_bearing_new(
        terms = rlang::enquos(...),
        ref = ref,
        ref_col = if (has_ref_col) ref_col else NULL,
        aggregate = aggregate,
        output = output,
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

step_spatial_bearing_new <-
  function(
    terms,
    ref,
    ref_col,
    aggregate,
    output,
    role,
    trained,
    columns,
    crs,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_bearing",
      terms = terms,
      ref = ref,
      ref_col = ref_col,
      aggregate = aggregate,
      output = output,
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
prep.step_spatial_bearing <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  ref_col <- x$ref_col
  if (!is.null(ref_col) && !ref_col %in% names(training)) {
    cli::cli_abort(
      "Column {.field {ref_col}} given in {.arg ref_col} was not found in the training data."
    )
  }
  columns <- setdiff(columns, ref_col)

  crs <- record_crs(training, c(columns, ref_col))
  check_points(training, c(columns, ref_col))

  ref <- NULL
  if (is.null(ref_col)) {
    ref <- references_in_crs(x$ref, crs)
  } else {
    check_same_crs(crs, columns, ref_col)
  }

  step_spatial_bearing_new(
    terms = x$terms,
    ref = ref,
    ref_col = ref_col,
    aggregate = x$aggregate,
    output = x$output,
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
bake.step_spatial_bearing <- function(object, new_data, ...) {
  col_names <- c(object$columns, object$ref_col)
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$crs)
  check_points(new_data, col_names)

  res <- list()
  for (col in object$columns) {
    xy <- point_coords(new_data[[col]])
    longlat <- isTRUE(sf::st_is_longlat(object$crs[[col]]))
    if (!is.null(object$ref_col)) {
      ref_xy <- point_coords(new_data[[object$ref_col]])
      bearing <- matrix(
        bearing_degrees(xy[, 1], xy[, 2], ref_xy[, 1], ref_xy[, 2], longlat),
        ncol = 1
      )
      new_names <- paste0(col, "_bearing")
    } else if (object$aggregate == "nearest") {
      bearing <- matrix(
        nearest_bearing(xy, point_coords(object$ref[[col]]), longlat),
        ncol = 1
      )
      new_names <- paste0(col, "_bearing")
    } else {
      ref_xy <- point_coords(object$ref[[col]])
      n <- nrow(xy)
      m <- nrow(ref_xy)
      bearing <- matrix(NA_real_, nrow = n, ncol = m)
      for (j in seq_len(m)) {
        bearing[, j] <- bearing_degrees(
          xy[, 1],
          xy[, 2],
          ref_xy[j, 1],
          ref_xy[j, 2],
          longlat
        )
      }
      new_names <- paste0(col, "_bearing_", seq_len(m))
    }

    for (i in seq_along(new_names)) {
      if (object$output == "degrees") {
        res[[new_names[[i]]]] <- bearing[, i]
      } else {
        radians <- bearing[, i] * pi / 180
        res[[paste0(new_names[[i]], "_sin")]] <- sin(radians)
        res[[paste0(new_names[[i]], "_cos")]] <- cos(radians)
      }
    }
  }

  if (length(res) > 0) {
    res <- tibble::new_tibble(res, nrow = nrow(new_data))
    recipes::check_name(res, new_data, object, newname = names(res))
    new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  }
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

#' @export
print.step_spatial_bearing <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Spatial bearing on "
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
tidy.step_spatial_bearing <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  res <- tibble(
    terms = terms,
    aggregate = if (is.null(x$ref_col)) x$aggregate else NA_character_,
    output = x$output
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_bearing <- function(x, ...) {
  c("spatialrecipes", "sf")
}

# Bearing in degrees clockwise from north, in [0, 360), from (x1, y1) to
# (x2, y2). Uses the initial great-circle bearing for longitude and latitude
# coordinates and the planar angle otherwise. Identical points give `NA`.
bearing_degrees <- function(x1, y1, x2, y2, longlat) {
  if (longlat) {
    p <- pi / 180
    dlon <- (x2 - x1) * p
    east <- sin(dlon) * cos(y2 * p)
    north <- cos(y1 * p) * sin(y2 * p) - sin(y1 * p) * cos(y2 * p) * cos(dlon)
    same <- haversine_distance(x1, y1, x2, y2) < 1e-6
  } else {
    east <- x2 - x1
    north <- y2 - y1
    same <- east == 0 & north == 0
  }
  out <- (atan2(east, north) * 180 / pi) %% 360
  out[!is.na(out) & out >= 360] <- 0
  out[!is.na(same) & same] <- NA_real_
  out
}

# Bearing to the nearest row of `ref_xy` for every row of `xy`. Rows with
# missing coordinates give `NA`. Rows are processed in chunks sized so that each
# distance matrix has about `max_cells` cells.
nearest_bearing <- function(xy, ref_xy, longlat, max_cells = 1e7) {
  n <- nrow(xy)
  bearing <- rep(NA_real_, n)
  if (n == 0) {
    return(bearing)
  }
  metric <- if (longlat) "haversine" else "euclidean"
  chunk_size <- max(1L, floor(max_cells / nrow(ref_xy)))
  for (start in seq.int(1L, n, by = chunk_size)) {
    rows <- start:min(start + chunk_size - 1L, n)
    xy_rows <- xy[rows, , drop = FALSE]
    ok <- !is.na(xy_rows[, 1]) & !is.na(xy_rows[, 2])
    if (!any(ok)) {
      next
    }
    xy_ok <- xy_rows[ok, , drop = FALSE]
    d <- distance_to_ref(xy_ok, ref_xy, metric)
    d[is.na(d)] <- Inf
    nearest <- max.col(-d, "first")
    bearing[rows[ok]] <- bearing_degrees(
      xy_ok[, 1],
      xy_ok[, 2],
      ref_xy[nearest, 1],
      ref_xy[nearest, 2],
      longlat
    )
  }
  bearing
}
