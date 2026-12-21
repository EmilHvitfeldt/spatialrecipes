#' Euclidean distance fields
#'
#' `step_spatial_distance_field()` creates a *specification* of a recipe step
#' that will compute the Euclidean distance from each point in one or more
#' geometry columns to the four corners and the center of the study area. The
#' five distance columns let a model carve up space with distance-based splits
#' (Behrens et al., 2018).
#'
#' See the [Distances, directions and nearest locations](https://emilhvitfeldt.github.io/spatialrecipes/articles/distances.html) article for maps of what this step does.
#'
#' @inheritParams doc_params
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points) to compute distances from, for example
#'   [all_geometry_predictors()]. See [recipes::selections()] for more details.
#' @param bbox An optional study area, as a `bbox` object from
#'   [sf::st_bbox()], or an `sfc` or `sf` object whose bounding box is used. It
#'   is transformed to the CRS of each selected column when the recipe is
#'   trained. The default, `NULL`, uses the bounding box of the points of each
#'   column in the training data. It is captured when the step is created and
#'   checked when the recipe is trained, so it can't be tuned with
#'   [tune::tune()]. Once trained, the step only keeps the resulting anchor
#'   points.
#' @param anchors A named list with the coordinates of the five anchor points of
#'   each geometry column, recorded when [recipes::prep()] is used. This field
#'   is a placeholder and is not meant to be set by the user.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' Every selected column gets five new numeric columns, named
#' `{column}_dist_topleft`, `{column}_dist_topright`,
#' `{column}_dist_bottomleft`, `{column}_dist_bottomright` and
#' `{column}_dist_center`. They hold the distance from each row to the
#' corresponding anchor point of the study area, in the units of the CRS. Top
#' means the largest y coordinate and right means the largest x coordinate.
#'
#' The study area is the bounding box of the training points of the column,
#' computed in [recipes::prep()], unless `bbox` is set. Set `bbox` when the
#' training data does not cover the area of interest, so that the anchor points
#' are the same for any sample of the data.
#'
#' If `bbox` is in a different CRS than a column, its four corners are
#' transformed and the bounding box of the transformed corners is used. The
#' edges of the box are not densified, so for large areas the anchor points can
#' differ slightly from the true corners of the study area. Give `bbox` in the
#' CRS of the column to avoid this.
#'
#' If the study area has no width or no height, for example because the
#' training points lie on a line, some anchor points coincide and
#' [recipes::prep()] warns that some distance columns are identical.
#'
#' Distances are Euclidean, so the CRS of the columns must not use longitude
#' and latitude. Use [step_spatial_reproject()] to project columns first.
#'
#' Only point geometries are supported. Rows with an empty point (such as the
#' ones [step_sfc_point()] creates for missing coordinates) get `NA`. Any Z or M
#' values are ignored.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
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
#' @references Behrens, T., Schmidt, K., Viscarra Rossel, R. A., Gries, P.,
#'   Scholten, T., and MacMillan, R. A. (2018). Spatial modelling with
#'   Euclidean distance fields and machine learning. *European Journal of Soil
#'   Science*, 69(5), 757-770.
#' @seealso [step_spatial_distance()] for distances to your own reference
#'   points.
#' @export
#' @examplesIf rlang::is_installed("modeldata")
#' library(recipes)
#' data(ames, package = "modeldata")
#'
#' # UTM zone 15N covers Ames
#' rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
#'   step_sfc_point(lon = Longitude, lat = Latitude) |>
#'   step_spatial_reproject(all_geometry_predictors(), crs = 26915) |>
#'   step_spatial_distance_field(all_geometry_predictors()) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 3)
step_spatial_distance_field <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    bbox = NULL,
    from_crs = NULL,
    anchors = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_distance_field")
  ) {
    add_step(
      recipe,
      step_spatial_distance_field_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        bbox = bbox,
        from_crs = from_crs,
        anchors = anchors,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_distance_field_new <-
  function(
    terms,
    role,
    trained,
    bbox,
    from_crs,
    anchors,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_distance_field",
      terms = terms,
      role = role,
      trained = trained,
      bbox = bbox,
      from_crs = from_crs,
      anchors = anchors,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_distance_field <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_bbox(x$bbox, allow_null = TRUE, arg = "bbox")

  from_crs <- record_crs(training, columns)
  check_geometry_types(training, columns)
  check_distance_field_crs(from_crs)

  anchors <- field_anchors(training, columns, from_crs, x$bbox)
  check_degenerate_bbox(anchors)

  step_spatial_distance_field_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    bbox = NULL,
    from_crs = from_crs,
    anchors = anchors,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_distance_field <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names)

  res <- lapply(unname(col_names), \(col) {
    field_columns(new_data[[col]], col, object$anchors[[col]])
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

field_anchor_names <- c(
  "topleft",
  "topright",
  "bottomleft",
  "bottomright",
  "center"
)

# Five-row matrix of x/y coordinates: the four corners and the center of `bb`,
# a numeric vector with `xmin`, `ymin`, `xmax` and `ymax`.
anchor_matrix <- function(bb) {
  xs <- c(bb[["xmin"]], bb[["xmax"]], bb[["xmin"]], bb[["xmax"]])
  ys <- c(bb[["ymax"]], bb[["ymax"]], bb[["ymin"]], bb[["ymin"]])
  cbind(
    c(xs, mean(c(bb[["xmin"]], bb[["xmax"]]))),
    c(ys, mean(c(bb[["ymin"]], bb[["ymax"]])))
  )
}

field_anchors <- function(
  data,
  columns,
  from_crs,
  bbox,
  call = rlang::caller_env()
) {
  out <- lapply(columns, \(col) {
    bb <- if (is.null(bbox)) {
      xy <- point_coords(data[[col]])
      xy <- xy[stats::complete.cases(xy), , drop = FALSE]
      if (nrow(xy) == 0) {
        cli::cli_abort(
          c(
            "Column {.field {col}} has no non-empty points to compute the study area from.",
            i = "Set {.arg bbox} to give the study area."
          ),
          call = call
        )
      }
      c(
        xmin = min(xy[, 1]),
        ymin = min(xy[, 2]),
        xmax = max(xy[, 1]),
        ymax = max(xy[, 2])
      )
    } else {
      bbox_in_crs(bbox, from_crs[[col]], col, call = call)
    }
    anchor_matrix(bb)
  })
  rlang::set_names(out, columns)
}

# Bounding box of `bbox` in `crs`, as a named numeric vector.
bbox_in_crs <- function(bbox, crs, col, call = rlang::caller_env()) {
  bb <- sf::st_bbox(bbox)
  bbox_crs <- sf::st_crs(bb)
  if (is.na(crs) != is.na(bbox_crs)) {
    cli::cli_abort(
      c(
        "{.arg bbox} and column {.field {col}} must either both have a CRS or both have none.",
        i = "{.arg bbox}: {crs_label(bbox_crs)}.",
        i = "{.field {col}}: {crs_label(crs)}."
      ),
      call = call
    )
  }
  if (!is.na(crs) && !crs_equal(bbox_crs, crs)) {
    bb <- transform_bbox(bb, crs)
  }
  unclass(bb)[c("xmin", "ymin", "xmax", "ymax")]
}

gdal_version <- function() {
  sf::sf_extSoftVersion()[["GDAL"]]
}

# `st_transform()` on a bbox densifies the edges (GDAL >= 3.4). Older GDAL
# falls back to transforming points along the edges.
transform_bbox <- function(bb, crs, n = 100) {
  if (utils::compareVersion(gdal_version(), "3.4.0") >= 0) {
    return(sf::st_transform(bb, crs))
  }
  t <- seq(0, 1, length.out = n)
  x <- bb[["xmin"]] + t * (bb[["xmax"]] - bb[["xmin"]])
  y <- bb[["ymin"]] + t * (bb[["ymax"]] - bb[["ymin"]])
  edges <- rbind(
    cbind(x, bb[["ymin"]]),
    cbind(x, bb[["ymax"]]),
    cbind(bb[["xmin"]], y),
    cbind(bb[["xmax"]], y)
  )
  pts <- sf::st_as_sf(
    as.data.frame(edges),
    coords = 1:2,
    crs = sf::st_crs(bb)
  )
  sf::st_bbox(sf::st_transform(pts, crs))
}

field_columns <- function(geometry, col, anchors) {
  dist <- distance_to_ref(point_coords(geometry), anchors, "euclidean")
  out <- lapply(seq_along(field_anchor_names), \(i) dist[, i])
  names(out) <- paste0(col, "_dist_", field_anchor_names)
  out
}

check_bbox <- function(
  bbox,
  allow_null = FALSE,
  arg = "bbox",
  call = rlang::caller_env()
) {
  if (allow_null && is.null(bbox)) {
    return(invisible())
  }
  if (!inherits(bbox, c("bbox", "sfc", "sf"))) {
    cli::cli_abort(
      "{.arg {arg}} must be a {.cls bbox}, {.cls sfc} or {.cls sf} object, not {.obj_type_friendly {bbox}}.",
      call = call
    )
  }
  bb <- unclass(sf::st_bbox(bbox))[c("xmin", "ymin", "xmax", "ymax")]
  if (!all(is.finite(bb))) {
    cli::cli_abort(
      "{.arg {arg}} must have a finite bounding box.",
      call = call
    )
  }
  invisible()
}

# Warns when the study area of a column has no width or no height, because
# some of its distance columns are then identical.
check_degenerate_bbox <- function(anchors, call = rlang::caller_env()) {
  for (col in names(anchors)) {
    a <- anchors[[col]]
    # Rows are topleft, topright, bottomleft, bottomright and center.
    no_width <- isTRUE(a[1, 1] == a[2, 1])
    no_height <- isTRUE(a[1, 2] == a[3, 2])
    if (no_width || no_height) {
      what <- if (no_width && no_height) {
        "a single point"
      } else if (no_width) {
        "a vertical line"
      } else {
        "a horizontal line"
      }
      cli::cli_warn(
        c(
          "The study area of {.field {col}} is {what}, so some distance columns will be identical.",
          i = "Training points that lie on a line, or a {.arg bbox} with no extent, give a study area without width or height."
        ),
        class = "spatialrecipes_bbox_degenerate",
        call = call
      )
    }
  }
  invisible(anchors)
}

# Checks that the recorded CRS of every column is not longitude and latitude.
check_distance_field_crs <- function(crs, call = rlang::caller_env()) {
  for (col in names(crs)) {
    if (isTRUE(sf::st_is_longlat(crs[[col]]))) {
      cli::cli_abort(
        c(
          "Euclidean distance fields need a projected CRS, but {.field {col}} uses longitude and latitude.",
          i = "Use {.fn step_spatial_reproject} to transform the data to a projected CRS first."
        ),
        class = "spatialrecipes_crs_longlat",
        call = call
      )
    }
  }
  invisible(crs)
}

#' @export
print.step_spatial_distance_field <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Euclidean distance fields for "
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
tidy.step_spatial_distance_field <- function(x, ...) {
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
required_pkgs.step_spatial_distance_field <- function(x, ...) {
  c("spatialrecipes", "sf")
}
