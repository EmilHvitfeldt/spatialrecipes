#' Rotated coordinates
#'
#' `step_spatial_rotate()` creates a *specification* of a recipe step that will
#' create rotated x and y coordinates of one or more geometry columns at one or
#' several angles. The rotated axes are not aligned with north and east, which
#' lets tree-based models make splits that follow diagonal spatial structure
#' (Møller et al., 2020).
#'
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points) to rotate, for example
#'   [all_geometry_predictors()]. See [recipes::selections()] for more details.
#' @param angles A numeric vector of rotation angles in degrees, counted
#'   counter-clockwise. Each angle adds a rotated x and y pair of columns.
#'   Defaults to `c(30, 60)`. It is evaluated when the step is created and
#'   stored in the step, so it can't be tuned with [tune::tune()].
#' @param crs An optional CRS to transform the selected columns to before they
#'   are rotated. Anything accepted by [sf::st_crs()] works, such as an EPSG
#'   code (`26915`), a string (`"EPSG:26915"`), or a `crs` object. The default,
#'   `NULL`, rotates the coordinates in the CRS of each column. It is evaluated
#'   when the step is created and stored in the step, so it can't be tuned with
#'   [tune::tune()].
#' @param names A character vector of length 2 with the suffixes of the x and y
#'   columns. The new columns are named `{column}_{names[1]}_{angle}` and
#'   `{column}_{names[2]}_{angle}`. The angle is written in fixed notation
#'   rounded to 6 digits, with a negative sign spelled out as `neg` (for
#'   example `geometry_x_neg30`). Defaults to `c("x", "y")`.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? By default, the new columns are predictors.
#' @param center A named list with the center of each geometry column, recorded
#'   when [recipes::prep()] is used. This field is a placeholder and is not
#'   meant to be set by the user.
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
#' With the angle \eqn{\theta}, the new columns are
#' \eqn{x' = (x - x_c)\cos\theta + (y - y_c)\sin\theta} and
#' \eqn{y' = -(x - x_c)\sin\theta + (y - y_c)\cos\theta}, where
#' \eqn{(x_c, y_c)} is the center of the points of the column in the training
#' data, recorded in [recipes::prep()]. Rotating around the center, rather than
#' the origin of the CRS, keeps the new columns small and well scaled, and means
#' the columns are centered on the training data. Use [recipes::step_range()] or
#' [recipes::step_normalize()] if another scale is needed.
#'
#' Rotation is only meaningful in a projected CRS. The coordinates are rotated
#' in `crs` when it is set, and in the CRS of each column otherwise. In both
#' cases the CRS must not use longitude and latitude, so use `crs` (or
#' [step_spatial_transform()]) to project columns with longitude and latitude
#' first. When `crs` is set, every selected column must have a CRS. Use
#' [sf::st_set_crs()] to assign a CRS to data that has none.
#'
#' Only point geometries are supported. Rows with an empty point (such as the
#' ones [step_sfc_point()] creates for missing coordinates) get `NA`. Any Z or M
#' values are ignored. Points that can't be transformed to `crs`, for example
#' because they are outside the area where it is valid, also get `NA` and
#' trigger a warning.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs from the recorded
#' one.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `angle`, `crs`, and `id`, with one row per selected column
#' and angle:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{angle}{numeric, the rotation angle in degrees}
#'   \item{crs}{character, a label for the target CRS, `NA` if `crs` is `NULL`}
#'   \item{id}{character, id of this step}
#' }
#'
#' @references Møller, A. B., Beucher, A. M., Pouladi, N., and Greve, M. H.
#'   (2020). Oblique geographic coordinates as covariates for digital soil
#'   mapping. *SOIL*, 6, 269-289.
#' @export
#' @examplesIf rlang::is_installed("modeldata")
#' library(recipes)
#' data(ames, package = "modeldata")
#'
#' # UTM zone 15N covers Ames
#' rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
#'   step_sfc_point(lon = Longitude, lat = Latitude) |>
#'   step_spatial_rotate(all_geometry_predictors(), angles = c(15, 45), crs = 26915) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_rotate <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    angles = c(30, 60),
    crs = NULL,
    names = c("x", "y"),
    from_crs = NULL,
    center = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_rotate")
  ) {
    add_step(
      recipe,
      step_spatial_rotate_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        angles = angles,
        crs = crs,
        names = names,
        from_crs = from_crs,
        center = center,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_rotate_new <-
  function(
    terms,
    role,
    trained,
    angles,
    crs,
    names,
    from_crs,
    center,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_rotate",
      terms = terms,
      role = role,
      trained = trained,
      angles = angles,
      crs = crs,
      names = names,
      from_crs = from_crs,
      center = center,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_rotate <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_angles(x$angles, arg = "angles")
  check_target_crs(x$crs, allow_null = TRUE, arg = "crs")
  crs <- as_target_crs(x$crs)
  check_xy_names(x$names, arg = "names")

  from_crs <- record_crs(training, columns)
  check_points(training, columns)
  if (!is.null(crs)) {
    check_has_crs(from_crs)
  }
  check_rotation_crs(from_crs, crs)
  check_xy_new_names(columns, rotate_suffixes(x$names, x$angles))

  step_spatial_rotate_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    angles = x$angles,
    crs = crs,
    names = x$names,
    from_crs = from_crs,
    center = rotation_centers(training, columns, from_crs, crs),
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_rotate <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_points(new_data, col_names)

  res <- lapply(unname(col_names), \(col) {
    rotate_columns(new_data[[col]], col, object)
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

# Coordinates in the CRS the rotation happens in.
rotation_xy <- function(geometry, col, from_crs, crs) {
  if (!is.null(crs) && !crs_equal(from_crs, crs)) {
    geometry <- transform_warn_lost(geometry, crs, col)
  }
  point_coords(geometry)
}

rotation_centers <- function(data, columns, from_crs, crs) {
  out <- lapply(columns, \(col) {
    # Points lost in the transformation warn in bake(), not here.
    xy <- withCallingHandlers(
      rotation_xy(data[[col]], col, from_crs[[col]], crs),
      spatialrecipes_transform_failed = \(w) rlang::cnd_muffle(w)
    )
    center <- colMeans(xy, na.rm = TRUE)
    center[is.nan(center)] <- NA_real_
    center
  })
  rlang::set_names(out, columns)
}

rotate_suffixes <- function(names, angles) {
  c(outer(names, angle_labels(angles), paste, sep = "_"))
}

# Fixed notation, rounded to 6 digits, with a leading minus spelled out.
angle_labels <- function(angles) {
  labels <- vapply(
    angles,
    \(angle) format(round(angle, 6), scientific = FALSE, trim = TRUE),
    character(1)
  )
  sub("^-", "neg", labels)
}

rotate_columns <- function(geometry, col, object) {
  xy <- rotation_xy(geometry, col, object$from_crs[[col]], object$crs)
  x <- xy[, 1] - object$center[[col]][[1]]
  y <- xy[, 2] - object$center[[col]][[2]]

  out <- lapply(object$angles, \(angle) {
    theta <- angle * pi / 180
    list(
      x * cos(theta) + y * sin(theta),
      -x * sin(theta) + y * cos(theta)
    )
  })
  out <- unlist(out, recursive = FALSE)
  names(out) <- paste0(col, "_", rotate_suffixes(object$names, object$angles))
  out
}

check_angles <- function(angles, arg = "angles", call = rlang::caller_env()) {
  if (
    !is.numeric(angles) ||
      length(angles) == 0 ||
      !all(is.finite(angles)) ||
      anyDuplicated(angles) > 0
  ) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a numeric vector of distinct, finite angles in degrees.",
        x = "Instead, {.arg {arg}} is {.obj_type_friendly {angles}}."
      ),
      call = call
    )
  }
  invisible(angles)
}

# Checks that the CRS the rotation happens in is not longitude and latitude.
check_rotation_crs <- function(crs, to, call = rlang::caller_env()) {
  for (col in names(crs)) {
    rotate_crs <- if (is.null(to)) crs[[col]] else to
    if (isTRUE(sf::st_is_longlat(rotate_crs))) {
      cli::cli_abort(
        c(
          "Rotation needs a projected CRS, but {.field {col}} would be rotated in longitude and latitude.",
          i = "Set {.arg crs} to a projected CRS, or use {.fn step_spatial_transform} to transform the data first."
        ),
        class = "spatialrecipes_crs_longlat",
        call = call
      )
    }
  }
  invisible(crs)
}

#' @export
print.step_spatial_rotate <-
  function(x, width = max(20, options()$width - 30), ...) {
    angles <- paste0(vapply(x$angles, format, character(1)), collapse = ", ")
    title <- paste0("Rotated coordinates (", angles, " degrees) for ")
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
tidy.step_spatial_rotate <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  crs <- if (is.null(x$crs)) {
    NA_character_
  } else if (is_trained(x)) {
    crs_label(x$crs)
  } else {
    tryCatch(
      crs_label(as_target_crs(x$crs)),
      error = \(e) format(x$crs)[[1]]
    )
  }
  n_terms <- length(terms)
  res <- tibble(
    terms = rep(terms, each = length(x$angles)),
    angle = rep(as.numeric(x$angles), times = n_terms),
    crs = rep(crs, n_terms * length(x$angles))
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_rotate <- function(x, ...) {
  c("spatialrecipes", "sf")
}
