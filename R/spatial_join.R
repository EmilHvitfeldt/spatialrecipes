#' Transfer polygon attributes to geometry columns
#'
#' `step_spatial_join()` creates a *specification* of a recipe step that will
#' find, for each geometry in one or more geometry columns, the reference
#' polygon it relates to, and copy attributes of that polygon onto the row, such
#' as the census tract, its income or its land-use class.
#'
#' \if{html}{\figure{step_spatial_join.png}{options: alt="Two maps of North Carolina, one with counties filled by births and one with points colored by the births of the county they fall in." width="100%"}}
#'
#' See `vignette("regions", package = "spatialrecipes")` for more on joins, grids and shapes.
#'
#' @inheritParams step_spatial_count
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns of points, lines or polygons) to join, for example
#'   [all_geometry_predictors()]. See [recipes::selections()] for more details.
#' @param ref An `sf` object of polygons with the attributes to transfer. It is
#'   evaluated when the step is created and stored in the step. It is
#'   transformed to the CRS of each selected column when the recipe is trained.
#'   Only the geometry and the columns in `ref_cols` are stored.
#' @param ref_cols A character vector with the names of the columns of `ref` to
#'   transfer. They must be plain numeric (no classes such as `units`),
#'   logical, character or factor columns.
#' @param predicate The spatial predicate that decides which polygons a geometry
#'   relates to. One of `"intersects"`, `"within"`, `"covered_by"`, `"touches"`,
#'   `"crosses"`, `"overlaps"`, `"contains"` and `"covers"`. The geometry of the
#'   row is the first argument of the predicate and the polygon the second, so
#'   `"within"` finds the polygons that contain the row. Defaults to
#'   `"intersects"`.
#' @param multiple What to do with a geometry that relates to several polygons.
#'   `"first"` uses the polygon that comes first in `ref`, and `"error"` throws
#'   an error when [recipes::bake()] finds such a geometry. Defaults to
#'   `"first"`.
#' @inherit step_spatial_count return
#' @details
#'
#' Points, lines and polygons are supported in the selected columns, including
#' their multi versions (`GEOMETRYCOLLECTION` is not), and `ref` must contain
#' polygons or multipolygons. For points, `"intersects"` and `"within"` give
#' the same result except for points that lie on the boundary of a polygon,
#' where only `"intersects"` matches.
#'
#' Every selected column gets one new column for each entry of `ref_cols`,
#' named `{column}_{ref_col}`. Rows with an empty geometry, and rows that don't
#' relate to any polygon, get `NA`. Character and factor attributes become
#' factors, with the levels fixed in [recipes::prep()]: the levels of a factor,
#' and the sorted unique values of a character vector. Values that don't occur
#' in `ref` therefore can't appear in new data. Numeric and logical attributes
#' keep their type. An `NA` in an attribute of `ref` is kept as `NA`, so it
#' can't be told apart from a row that doesn't relate to any polygon.
#'
#' A geometry can relate to several polygons when the polygons overlap, or when
#' it lies on the shared boundary of two polygons. With `multiple = "first"`
#' the choice is deterministic, always the first matching polygon in `ref`, so
#' order `ref` accordingly if one polygon should win.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `ref_col`, `predicate`, and `id`, with one row for each
#' combination of selected column and attribute:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{ref_col}{character, the transferred column of `ref`}
#'   \item{predicate}{character, the spatial predicate}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_summarize()] for summaries of the reference points
#'   within a radius.
#' @export
#' @examplesIf rlang::is_installed("modeldata")
#' library(recipes)
#' data(ames, package = "modeldata")
#'
#' # Two made-up districts with an attribute each
#' districts <- sf::st_sf(
#'   district = c("west", "east"),
#'   density = c(10, 30),
#'   geometry = sf::st_sfc(
#'     sf::st_polygon(list(rbind(
#'       c(-93.70, 41.98), c(-93.63, 41.98), c(-93.63, 42.07),
#'       c(-93.70, 42.07), c(-93.70, 41.98)
#'     ))),
#'     sf::st_polygon(list(rbind(
#'       c(-93.63, 41.98), c(-93.55, 41.98), c(-93.55, 42.07),
#'       c(-93.63, 42.07), c(-93.63, 41.98)
#'     ))),
#'     crs = 4326
#'   )
#' )
#'
#' rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
#'   step_sfc_point(lon = Longitude, lat = Latitude) |>
#'   step_spatial_join(
#'     all_geometry_predictors(),
#'     ref = districts,
#'     ref_cols = c("district", "density")
#'   ) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_join <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    ref,
    ref_cols,
    predicate = c(
      "intersects",
      "within",
      "covered_by",
      "touches",
      "crosses",
      "overlaps",
      "contains",
      "covers"
    ),
    multiple = c("first", "error"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_join")
  ) {
    rlang::check_required(ref)
    rlang::check_required(ref_cols)
    predicate <- rlang::arg_match(predicate)
    multiple <- rlang::arg_match(multiple)

    add_step(
      recipe,
      step_spatial_join_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        ref = ref,
        ref_cols = ref_cols,
        predicate = predicate,
        multiple = multiple,
        ref_index = NULL,
        ref_values = NULL,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_join_new <-
  function(
    terms,
    role,
    trained,
    ref,
    ref_cols,
    predicate,
    multiple,
    ref_index,
    ref_values,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_join",
      terms = terms,
      role = role,
      trained = trained,
      ref = ref,
      ref_cols = ref_cols,
      predicate = predicate,
      multiple = multiple,
      ref_index = ref_index,
      ref_values = ref_values,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_join <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_join_ref(x$ref, x$ref_cols)

  from_crs <- record_crs(training, columns)
  check_geometry_types(training, columns, shape_types)
  refs <- dedupe_references(
    references_in_crs(reference_geometry(x$ref), from_crs)
  )
  ref_values <- join_reference_values(x$ref, x$ref_cols)

  step_spatial_join_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    ref = refs$ref,
    ref_cols = x$ref_cols,
    predicate = x$predicate,
    multiple = x$multiple,
    ref_index = refs$index,
    ref_values = ref_values,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_join <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names, shape_types)

  res <- lapply(unname(col_names), \(col) {
    match <- join_match(
      new_data[[col]],
      object$ref[[object$ref_index[[col]]]],
      object$predicate,
      object$multiple,
      col
    )
    out <- lapply(object$ref_values, \(values) values[match])
    names(out) <- paste(col, names(object$ref_values), sep = "_")
    out
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

check_join_ref <- function(ref, ref_cols, call = rlang::caller_env()) {
  if (!inherits(ref, "sf")) {
    cli::cli_abort(
      "{.arg ref} must be an {.cls sf} object, not {.obj_type_friendly {ref}}.",
      call = call
    )
  }
  check_reference(
    ref,
    arg = "ref",
    finite = TRUE,
    types = c("POLYGON", "MULTIPOLYGON"),
    call = call
  )
  invalid <- which(!sf::st_is_valid(sf::st_geometry(ref)))
  if (length(invalid) > 0) {
    cli::cli_abort(
      c(
        "{.arg ref} must contain valid polygons, but {cli::qty(invalid)}row{?s} {invalid} {?is/are} invalid.",
        i = "Use {.fn sf::st_make_valid} to repair them."
      ),
      call = call
    )
  }
  if (
    !is.character(ref_cols) ||
      length(ref_cols) == 0 ||
      anyNA(ref_cols) ||
      anyDuplicated(ref_cols) > 0
  ) {
    cli::cli_abort(
      "{.arg ref_cols} must be a character vector of distinct column names, not {.obj_type_friendly {ref_cols}}.",
      call = call
    )
  }
  missing <- setdiff(ref_cols, names(ref))
  if (length(missing) > 0) {
    cli::cli_abort(
      "{.arg ref_cols} must be columns of {.arg ref}, but {.val {missing}} can't be found.",
      call = call
    )
  }
  if (attr(ref, "sf_column") %in% ref_cols) {
    cli::cli_abort(
      "{.arg ref_cols} must not include the geometry column of {.arg ref}.",
      call = call
    )
  }
  values <- sf::st_drop_geometry(ref)[ref_cols]
  ok <- vapply(
    values,
    \(v) {
      (is.numeric(v) && !is.object(v)) ||
        is.logical(v) ||
        is.character(v) ||
        is.factor(v)
    },
    logical(1)
  )
  if (!all(ok)) {
    cli::cli_abort(
      c(
        "Columns {.field {ref_cols[!ok]}} of {.arg ref} must be numeric, logical, character or factor.",
        i = "Supported types are plain numeric (no classes such as {.cls units}), logical, character and factor."
      ),
      call = call
    )
  }
  invisible(ref)
}

# The requested attributes of `ref` as a list of plain vectors, with character
# vectors turned into factors.
join_reference_values <- function(ref, ref_cols) {
  values <- as.list(sf::st_drop_geometry(ref)[ref_cols])
  lapply(values, \(v) {
    if (is.character(v)) {
      factor(v, levels = sort(unique(v)))
    } else if (is.factor(v)) {
      factor(as.character(v), levels = levels(v))
    } else {
      as.vector(v)
    }
  })
}

# For every geometry of `x`, the row of `ref` it relates to (the first one when
# several do), or `NA`. Empty geometries give `NA`.
join_match <- function(x, ref, predicate, multiple, col) {
  pred <- switch(
    predicate,
    intersects = sf::st_intersects,
    within = sf::st_within,
    covered_by = sf::st_covered_by,
    touches = sf::st_touches,
    crosses = sf::st_crosses,
    overlaps = sf::st_overlaps,
    contains = sf::st_contains,
    covers = sf::st_covers
  )
  hits <- unclass(pred(x, ref, sparse = TRUE))
  n_hits <- lengths(hits)
  n_hits[sf::st_is_empty(x)] <- 0L
  if (multiple == "error" && any(n_hits > 1)) {
    cli::cli_abort(
      c(
        "{sum(n_hits > 1)} row{?s} of {.field {col}} relate{?s/} to more than one polygon of {.arg ref}.",
        i = "Use {.code multiple = \"first\"} to use the first matching polygon."
      ),
      class = "spatialrecipes_multiple_matches",
      call = NULL
    )
  }
  vapply(
    seq_along(hits),
    \(i) if (n_hits[[i]] == 0L) NA_integer_ else min(hits[[i]]),
    integer(1)
  )
}

#' @export
print.step_spatial_join <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Spatial join for "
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
tidy.step_spatial_join <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  ref_cols <- if (is.character(x$ref_cols)) x$ref_cols else NA_character_
  grid <- expand.grid(
    ref_col = ref_cols,
    terms = terms,
    stringsAsFactors = FALSE
  )
  res <- tibble(
    terms = grid$terms,
    ref_col = grid$ref_col,
    predicate = x$predicate
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_join <- function(x, ...) {
  c("spatialrecipes", "sf")
}
