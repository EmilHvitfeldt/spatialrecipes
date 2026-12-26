# Internal helpers shared between steps go here.

# Records the CRS of each column in `cols`. When `types` is given, also checks
# that the columns only contain geometries of those types.
record_crs <- function(
  data,
  cols,
  types = NULL,
  call = rlang::caller_env()
) {
  out <- lapply(cols, function(col) {
    if (!col %in% names(data)) {
      cli::cli_abort(
        "Column {.field {col}} is not present in the data.",
        class = "spatialrecipes_crs_column",
        call = call
      )
    }
    if (!inherits(data[[col]], "sfc")) {
      cli::cli_abort(
        "Column {.field {col}} must be an {.cls sfc} geometry column, not {.obj_type_friendly {data[[col]]}}.",
        class = "spatialrecipes_crs_column",
        call = call
      )
    }
    sf::st_crs(data[[col]])
  })
  out <- rlang::set_names(out, cols)
  if (!is.null(types)) {
    check_geometry_types(data, cols, types, call = call)
  }
  out
}

# Checks that the CRS of every column in `crs` matches the one recorded in
# `prep()`, then that the columns only contain geometries of `types`. Use
# `types = NULL` to skip the geometry type check.
check_crs <- function(
  new_data,
  crs,
  types = "POINT",
  call = rlang::caller_env()
) {
  if (length(crs) > 0 && !rlang::is_named(crs)) {
    cli::cli_abort("{.arg crs} must be a named list.", call = call)
  }
  for (col in names(crs)) {
    if (!inherits(new_data[[col]], "sfc")) {
      cli::cli_abort(
        "Column {.field {col}} must be an {.cls sfc} geometry column in {.arg new_data}, not {.obj_type_friendly {new_data[[col]]}}.",
        class = "spatialrecipes_crs_column",
        call = call
      )
    }
    new_crs <- sf::st_crs(new_data[[col]])
    if (!crs_equal(new_crs, crs[[col]])) {
      cli::cli_abort(
        c(
          "The CRS of column {.field {col}} in {.arg new_data} does not match the CRS used in {.fn prep}.",
          i = "Expected: {crs_label(crs[[col]])}.",
          x = "Actual: {crs_label(new_crs)}."
        ),
        class = "spatialrecipes_crs_mismatch",
        call = call
      )
    }
  }
  if (!is.null(types)) {
    check_geometry_types(new_data, names(crs), types, call = call)
  }
  invisible(new_data)
}

# The head shared by the `bake()` methods: checks the columns, their CRS and
# their geometry types.
check_bake_data <- function(
  new_data,
  object,
  types = "POINT",
  call = rlang::caller_env()
) {
  check_new_data(c(object$columns, object[["ref_col"]]), object, new_data)
  check_crs(new_data, object$from_crs, types = types, call = call)
}

# The tail shared by the `bake()` methods: adds the columns that `f(col)`
# returns for each selected column, and drops the originals if requested.
bake_new_columns <- function(
  new_data,
  object,
  f,
  call = rlang::caller_env()
) {
  res <- unlist(lapply(unname(object$columns), f), recursive = FALSE)
  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res), call = call)
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  recipes::remove_original_cols(new_data, object, object$columns)
}

crs_equal <- function(x, y) {
  if (is.na(x) || is.na(y)) {
    return(is.na(x) && is.na(y))
  }
  identical(x$wkt, y$wkt) || isTRUE(x == y)
}

crs_label <- function(crs) {
  if (is.na(crs)) {
    return("no CRS")
  }
  if (!is.na(crs$input) && nchar(crs$input) <= 60) {
    return(crs$input)
  }
  name <- crs$Name
  if (!is.null(name) && !is.na(name)) {
    return(name)
  }
  "unnamed CRS"
}

# Checks that a user-supplied target CRS is understood by `sf::st_crs()`.
check_target_crs <- function(
  crs,
  allow_null = FALSE,
  arg = "crs",
  call = rlang::caller_env()
) {
  if (allow_null && is.null(crs)) {
    return(invisible())
  }
  parent <- NULL
  valid <- inherits(crs, "crs") ||
    ((is.numeric(crs) || is.character(crs)) && length(crs) == 1)
  out <- tryCatch(
    if (valid) sf::st_crs(crs) else NULL,
    error = function(e) {
      parent <<- e
      NULL
    }
  )
  if (is.null(out) || is.na(out)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a single CRS that {.fn sf::st_crs} understands.",
        i = "For example an EPSG code like {.code 26915} or a string like {.code \"EPSG:26915\"}."
      ),
      parent = parent,
      call = call
    )
  }
  invisible()
}

# Checks a user-supplied target CRS and parses it into an `sf::crs` object,
# keeping `NULL` when `allow_null`.
prep_target_crs <- function(
  crs,
  allow_null = FALSE,
  arg = "crs",
  call = rlang::caller_env()
) {
  check_target_crs(crs, allow_null = allow_null, arg = arg, call = call)
  as_target_crs(crs)
}

# Parses a checked target CRS into an `sf::crs` object, keeping `NULL`.
as_target_crs <- function(crs) {
  if (is.null(crs)) {
    return(NULL)
  }
  sf::st_crs(crs)
}

# Checks that `names` is `n` distinct, non-missing strings.
check_xy_names <- function(
  names,
  arg = "names",
  n = 2,
  call = rlang::caller_env()
) {
  if (
    !is.character(names) ||
      length(names) != n ||
      anyNA(names) ||
      !all(nzchar(names)) ||
      anyDuplicated(names) > 0
  ) {
    example <- c("x", "y", "z")[seq_len(n)]
    n_word <- c("two", "three")[n - 1]
    cli::cli_abort(
      c(
        "{.arg {arg}} must be {n_word} distinct, non-empty strings, for example {.code {deparse(example)}}.",
        x = "Instead, {.arg {arg}} is {.obj_type_friendly {names}}: {.val {names}}."
      ),
      call = call
    )
  }
  invisible(names)
}

# Checks that no recorded CRS in `crs` is longitude and latitude. `what` is the
# subject and verb of the message, such as "Rotation needs".
check_projected_crs <- function(
  crs,
  what,
  hint = "Use {.fn step_spatial_reproject} to transform the data to a projected CRS first.",
  class = "spatialrecipes_crs_longlat",
  call = rlang::caller_env()
) {
  for (col in names(crs)) {
    if (isTRUE(sf::st_is_longlat(crs[[col]]))) {
      cli::cli_abort(
        c(
          "{what} a projected CRS, but {.field {col}} uses longitude and latitude.",
          i = hint
        ),
        class = class,
        call = call
      )
    }
  }
  invisible(crs)
}

# Checks that the columns created from `columns` and `names` are unique.
check_new_names <- function(columns, names, call = rlang::caller_env()) {
  new_names <- paste0(
    rep(columns, each = length(names)),
    "_",
    rep(names, times = length(columns))
  )
  if (anyDuplicated(new_names) > 0) {
    cli::cli_abort(
      "The new column names are not unique: {.val {unique(new_names[duplicated(new_names)])}}.",
      call = call
    )
  }
  invisible(new_names)
}

# Checks that every recorded CRS in `crs` is known. Does nothing unless
# `required`.
check_has_crs <- function(crs, required = TRUE, call = rlang::caller_env()) {
  if (!required) {
    return(invisible(crs))
  }
  for (col in names(crs)) {
    if (is.na(crs[[col]])) {
      cli::cli_abort(
        c(
          "Column {.field {col}} has no CRS, so it can't be transformed.",
          i = "Use {.fn sf::st_set_crs} to set the CRS of the data first."
        ),
        class = "spatialrecipes_crs_missing",
        call = call
      )
    }
  }
  invisible(crs)
}

# Reference and distance helpers ----------------------------------------------

check_reference <- function(
  ref,
  arg = "ref",
  finite = FALSE,
  allow_null = FALSE,
  types = "POINT",
  call = rlang::caller_env()
) {
  if (allow_null && is.null(ref)) {
    return(invisible())
  }
  ref <- reference_geometry(ref)
  if (!inherits(ref, "sfc")) {
    cli::cli_abort(
      "{.arg {arg}} must be an {.cls sfc} or {.cls sf} object, not {.obj_type_friendly {ref}}.",
      call = call
    )
  }
  if (length(ref) == 0) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must contain at least one geometry, not an {.cls sfc} of length 0.",
        i = "Supported types are {.val {types}}."
      ),
      call = call
    )
  }
  if (any(sf::st_is_empty(ref))) {
    cli::cli_abort(
      "{.arg {arg}} must not contain empty geometries.",
      call = call
    )
  }
  check_geometry_types(rlang::list2(!!arg := ref), arg, types, call = call)
  if (finite && !all(is.finite(unlist(unclass(ref), use.names = FALSE)))) {
    cli::cli_abort(
      "{.arg {arg}} must not contain missing or non-finite coordinates.",
      call = call
    )
  }
  invisible()
}

# Validates that exactly one of `ref` and `ref_col` was supplied. `action`
# completes the sentence "Supply `ref` to ... fixed points".
check_ref_args <- function(
  ref,
  ref_col,
  action,
  call = rlang::caller_env()
) {
  has_ref <- !is.null(ref)
  has_ref_col <- !is.null(ref_col)

  if (has_ref && has_ref_col) {
    cli::cli_abort(
      c(
        "Both {.arg ref} and {.arg ref_col} were supplied.",
        i = "Supply only one of them."
      ),
      call = call
    )
  }
  if (!has_ref && !has_ref_col) {
    cli::cli_abort(
      c(
        "Neither {.arg ref} nor {.arg ref_col} was supplied.",
        i = "Supply {.arg ref} to {action} fixed points, or {.arg ref_col} to {action} another geometry column."
      ),
      call = call
    )
  }
}

# Resolves the `ref_col` selection (a call to `vars()`) to the name of exactly
# one column, or `NULL` when `ref_col` wasn't supplied.
select_ref_col <- function(
  ref_col,
  training,
  info,
  call = rlang::caller_env()
) {
  if (is.null(ref_col)) {
    return(NULL)
  }
  col <- recipes::recipes_eval_select(ref_col, training, info, call = call)
  if (length(col) != 1) {
    cli::cli_abort(
      "{.arg ref_col} must select exactly one column, not {length(col)}.",
      call = call
    )
  }
  col
}

# Resolves the `ref`/`ref_col` handling of the distance and bearing steps.
# Returns the reference column (or `NULL`) and the columns without it.
resolve_ref_columns <- function(
  x,
  columns,
  training,
  info,
  action,
  call = rlang::caller_env()
) {
  check_ref_args(x$ref, x$ref_col, action, call = call)
  ref_col <- select_ref_col(x$ref_col, training, info, call = call)
  list(columns = setdiff(columns, ref_col), ref_col = ref_col)
}

# Checks that `ref` is an `sf` object holding valid reference geometries.
check_sf_reference <- function(
  ref,
  arg = "ref",
  types = "POINT",
  call = rlang::caller_env()
) {
  if (!inherits(ref, "sf")) {
    cli::cli_abort(
      "{.arg {arg}} must be an {.cls sf} object, not {.obj_type_friendly {ref}}.",
      call = call
    )
  }
  check_reference(ref, arg = arg, finite = TRUE, types = types, call = call)
  invisible(ref)
}

# Returns the geometry of an `sf` object, and anything else unchanged.
reference_geometry <- function(ref) {
  if (inherits(ref, "sf")) {
    sf::st_geometry(ref)
  } else {
    ref
  }
}

shape_types <- c(
  "POINT",
  "MULTIPOINT",
  "LINESTRING",
  "MULTILINESTRING",
  "POLYGON",
  "MULTIPOLYGON"
)

# Checks that every column in `cols` of `data` is an `sfc` that only contains
# geometries of the given `types` (or empty geometries).
check_geometry_types <- function(
  data,
  cols,
  types = "POINT",
  call = rlang::caller_env()
) {
  for (col in cols) {
    x <- data[[col]]
    if (!inherits(x, "sfc")) {
      cli::cli_abort(
        "{.field {col}} must be an {.cls sfc} column, not {.obj_type_friendly {x}}.",
        call = call
      )
    }
    if (inherits(x, paste0("sfc_", types))) {
      next
    }
    found <- geometry_types(x)
    bad <- !found %in% types & !sf::st_is_empty(x)
    if (any(bad)) {
      cli::cli_abort(
        c(
          "{.field {col}} contains unsupported geometry types.",
          x = "Found {.val {unique(found[bad])}}.",
          i = "Supported types are {.val {types}}."
        ),
        call = call
      )
    }
  }
  invisible(data)
}

# The geometry type of every geometry of `x`, as a character vector.
geometry_types <- function(x) {
  if (inherits(x, "sfc_POINT")) {
    return(rep("POINT", length(x)))
  }
  as.character(sf::st_geometry_type(x))
}

# Whether every non-empty geometry of `x` is a point. sf only gives an `sfc`
# the class `sfc_POINT` when every geometry is a point, so other geometry
# columns are scanned.
all_points <- function(x) {
  if (inherits(x, "sfc_POINT")) {
    return(TRUE)
  }
  all(geometry_types(x) == "POINT" | sf::st_is_empty(x))
}

# `ref` in the CRS of each recorded column CRS in `crs`, as a named list, or
# `NULL` when `ref` is `NULL`.
references_in_crs <- function(ref, crs, call = rlang::caller_env()) {
  if (is.null(ref)) {
    return(NULL)
  }
  ref_crs <- sf::st_crs(ref)
  out <- list()
  for (col in names(crs)) {
    col_crs <- crs[[col]]
    if (is.na(col_crs) != is.na(ref_crs)) {
      cli::cli_abort(
        c(
          "{.arg ref} and column {.field {col}} must either both have a CRS or both have none.",
          i = "{.arg ref}: {crs_label(ref_crs)}.",
          i = "{.field {col}}: {crs_label(col_crs)}."
        ),
        call = call
      )
    }
    if (is.na(col_crs) || crs_equal(ref_crs, col_crs)) {
      out[[col]] <- ref
    } else {
      out[[col]] <- sf::st_transform(ref, col_crs)
    }
  }
  out
}

# Checks that the recorded CRS of every column in `cols` equals the one of `to`.
# Does nothing when `to` is `NULL`.
check_same_crs <- function(crs, cols, to, call = rlang::caller_env()) {
  if (is.null(to)) {
    return(invisible(crs))
  }
  for (col in cols) {
    if (!crs_equal(crs[[col]], crs[[to]])) {
      cli::cli_abort(
        c(
          "Column {.field {col}} and {.field {to}} must have the same CRS.",
          i = "{.field {col}}: {crs_label(crs[[col]])}.",
          i = "{.field {to}}: {crs_label(crs[[to]])}.",
          i = "Use {.fn step_spatial_reproject} or {.fn sf::st_transform} to put them in the same CRS."
        ),
        call = call
      )
    }
  }
  invisible(crs)
}

# Checks that the recorded CRS of every column suits `metric`.
check_metric_crs <- function(metric, crs, call = rlang::caller_env()) {
  if (metric %in% c("euclidean", "manhattan")) {
    check_projected_crs(
      crs,
      what = cli::format_inline("{.val {metric}} distances need"),
      hint = "Use {.code metric = \"haversine\"}, or use {.fn step_spatial_reproject} to transform the data to a projected CRS.",
      call = call
    )
  }
  for (col in names(crs)) {
    longlat <- isTRUE(sf::st_is_longlat(crs[[col]]))
    if (metric == "haversine" && !longlat) {
      cli::cli_abort(
        c(
          "{.val {metric}} distances need longitude and latitude coordinates, but {.field {col}} has {crs_label(crs[[col]])}.",
          i = "Use {.code metric = \"euclidean\"} or {.code metric = \"manhattan\"}, or use {.fn step_spatial_reproject} to transform the data to a geographic CRS."
        ),
        call = call
      )
    }
  }
  invisible(crs)
}

# Shapes other than points are measured with sf, which supports neither
# manhattan distances nor spherical distances without s2. Does nothing when all
# `geometries` are points, since `shape_distance` has no effect on points.
check_shape_metric <- function(
  metric,
  shape_distance,
  geometries,
  call = rlang::caller_env()
) {
  if (all(vapply(geometries, all_points, logical(1)))) {
    return(invisible())
  }
  if (shape_distance == "hausdorff" && metric != "euclidean") {
    cli::cli_abort(
      c(
        "{.code shape_distance = \"hausdorff\"} needs {.code metric = \"euclidean\"}.",
        i = "Use {.fn step_spatial_reproject} to transform the data to a projected CRS."
      ),
      call = call
    )
  }
  if (shape_distance == "centroid" && metric == "haversine") {
    cli::cli_abort(
      c(
        "{.code shape_distance = \"centroid\"} needs a projected CRS, not {.code metric = \"haversine\"}.",
        i = "Use {.fn step_spatial_reproject} to transform the data to a projected CRS, and use {.code metric = \"euclidean\"} or {.code metric = \"manhattan\"}."
      ),
      call = call
    )
  }
  if (shape_distance == "min_edge" && metric == "manhattan") {
    cli::cli_abort(
      c(
        "{.val manhattan} distances only support point geometries.",
        i = "Use {.code metric = \"euclidean\"} for lines and polygons, or {.code shape_distance = \"centroid\"}."
      ),
      call = call
    )
  }
  if (
    shape_distance == "min_edge" &&
      metric == "haversine" &&
      !isTRUE(sf::sf_use_s2())
  ) {
    cli::cli_abort(
      c(
        "{.val haversine} distances to lines and polygons need s2.",
        i = "Use {.code sf::sf_use_s2(TRUE)}, or use {.fn step_spatial_reproject} to transform the data to a projected CRS and {.code metric = \"euclidean\"}."
      ),
      call = call
    )
  }
  invisible()
}

# Reduces every geometry to its centroid for `shape_distance = "centroid"`, and
# returns `x` unchanged otherwise. Returns `NULL` for `NULL`.
reduce_shapes <- function(x, shape_distance) {
  if (is.null(x) || shape_distance != "centroid" || all_points(x)) {
    return(x)
  }
  suppressWarnings(sf::st_centroid(x))
}

# Two-column matrix of x/y coordinates, `NA` for empty points.
point_coords <- function(x) {
  if (inherits(x, "sfc_POINT") && length(x) > 0) {
    xy <- tryCatch(sf::st_coordinates(x), warning = \(w) NULL)
    if (!is.null(xy)) {
      xy <- unname(xy[, 1:2, drop = FALSE])
      storage.mode(xy) <- "double"
      return(xy)
    }
  }
  xy <- vapply(
    unclass(x),
    \(p) if (length(p) == 0) c(NA_real_, NA_real_) else as.numeric(p[1:2]),
    numeric(2)
  )
  matrix(xy, ncol = 2, byrow = TRUE)
}

# Named list holding the columns of matrix `m`.
matrix_columns <- function(m, names) {
  rlang::set_names(lapply(seq_len(ncol(m)), \(i) m[, i]), names)
}

distance_fun <- function(metric) {
  switch(
    metric,
    euclidean = \(x1, y1, x2, y2) sqrt((x2 - x1)^2 + (y2 - y1)^2),
    manhattan = \(x1, y1, x2, y2) abs(x2 - x1) + abs(y2 - y1),
    haversine = haversine_distance
  )
}

# Distances in meters on a sphere with the radius used by s2 (6371010 m), so
# results match sf::st_distance().
haversine_distance <- function(lon1, lat1, lon2, lat2, r = 6371010) {
  p <- pi / 180
  h <- sin((lat2 - lat1) * p / 2)^2 +
    cos(lat1 * p) * cos(lat2 * p) * sin((lon2 - lon1) * p / 2)^2
  2 * r * asin(pmin(1, sqrt(h)))
}

# Distance to the nearest row of `ref_xy` for every row of `xy`. Rows with
# missing coordinates give `NA`. Rows are processed in chunks sized so that each
# distance matrix has about `max_cells` cells, to avoid allocating the full
# distance matrix.
nearest_reference <- function(xy, ref_xy, metric, max_cells = 1e7) {
  dist <- rep(NA_real_, nrow(xy))
  each_distance_chunk(
    xy,
    ref_xy,
    metric,
    function(d, rows) dist[rows] <<- row_minimums(d),
    max_cells
  )
  dist
}

# The smallest value in each row of the distance matrix `d`. Rows without a
# finite value give `NA`.
row_minimums <- function(d) {
  smallest <- d[cbind(seq_len(nrow(d)), nearest_index(d))]
  smallest[!is.finite(smallest)] <- NA_real_
  smallest
}

# The column of the smallest value in each row of the distance matrix `d`, with
# `NA` counting as infinitely far. Ties go to the first column.
nearest_index <- function(d) {
  d[is.na(d)] <- Inf
  max.col(-d, "first")
}

# Drops repeated elements of the list `refs`. Returns the unique references and
# the position in them of each element of `refs`.
dedupe_references <- function(refs) {
  unique_refs <- list()
  index <- integer()
  for (col in names(refs)) {
    pos <- 0L
    for (i in seq_along(unique_refs)) {
      if (identical(unique_refs[[i]], refs[[col]])) {
        pos <- i
        break
      }
    }
    if (pos == 0L) {
      unique_refs <- c(unique_refs, list(refs[[col]]))
      pos <- length(unique_refs)
    }
    index[col] <- pos
  }
  list(ref = unique_refs, index = index)
}

# Puts `ref` in the CRS of each column in `from_crs` and drops repeats. Returns
# the unique references and the position in them for each column.
prep_references <- function(ref, from_crs, call = rlang::caller_env()) {
  dedupe_references(
    references_in_crs(reference_geometry(ref), from_crs, call = call)
  )
}

# The trained reference to use for column `col`.
reference_for <- function(object, col) {
  object$ref[[object$ref_index[[col]]]]
}

# Distances from every row of `xy` to every row of `ref_xy`. Returns a matrix
# with one column per reference point.
distance_to_ref <- function(xy, ref_xy, metric) {
  f <- distance_fun(metric)
  n <- nrow(xy)
  m <- nrow(ref_xy)
  matrix(
    f(
      rep(xy[, 1], times = m),
      rep(xy[, 2], times = m),
      rep(ref_xy[, 1], each = n),
      rep(ref_xy[, 2], each = n)
    ),
    nrow = n,
    ncol = m
  )
}

# Splits the positions `1:n` into chunks of at most `size`.
chunk_rows <- function(n, size) {
  unname(split(seq_len(n), (seq_len(n) - 1L) %/% size))
}

# Calls `f(d, rows)` for chunks of the rows of `xy` that have coordinates:
# `rows` are their positions in `xy` and `d` the distances to every row of
# `ref_xy`. Chunks are sized so that each distance matrix has about `max_cells`
# cells, to avoid allocating the full distance matrix.
each_distance_chunk <- function(xy, ref_xy, metric, f, max_cells = 1e7) {
  size <- max(1L, floor(max_cells / nrow(ref_xy)))
  for (rows in chunk_rows(nrow(xy), size)) {
    rows <- rows[!is.na(xy[rows, 1]) & !is.na(xy[rows, 2])]
    if (length(rows) > 0) {
      f(distance_to_ref(xy[rows, , drop = FALSE], ref_xy, metric), rows)
    }
  }
  invisible()
}

# Distances between geometries -------------------------------------------------

# Distance from every geometry of `x` to every geometry of `ref`, as a matrix
# with one column per geometry of `ref`. Points use the coordinate path, other
# geometries are measured with sf. `points` says whether both are all points.
distances_to_ref <- function(
  x,
  ref,
  metric,
  shape_distance = "min_edge",
  points = all_points(x) && all_points(ref)
) {
  if (points) {
    return(distance_to_ref(point_coords(x), point_coords(ref), metric))
  }
  matrix(
    shape_distance_values(x, ref, shape_distance),
    nrow = length(x),
    ncol = length(ref)
  )
}

# Distance between the geometries of `x` and `y` that share a row.
distances_by_row <- function(x, y, metric, shape_distance = "min_edge") {
  if (all_points(x) && all_points(y)) {
    xy <- point_coords(x)
    ref_xy <- point_coords(y)
    f <- distance_fun(metric)
    return(f(xy[, 1], xy[, 2], ref_xy[, 1], ref_xy[, 2]))
  }
  shape_distance_values(x, y, shape_distance, by_element = TRUE)
}

# `which` is left out for the minimum distance, because sf only uses s2 for
# longitude and latitude when it is missing.
shape_distance_values <- function(x, y, shape_distance, by_element = FALSE) {
  if (shape_distance == "hausdorff") {
    d <- sf::st_distance(x, y, by_element = by_element, which = "Hausdorff")
  } else {
    d <- sf::st_distance(x, y, by_element = by_element)
  }
  as.numeric(d)
}

# Whether `sf::st_nearest_feature()` gives the nearest reference. It does not
# support manhattan distances or Hausdorff distances, and it treats longitude
# and latitude as planar degrees when s2 is off.
uses_nearest_feature <- function(metric, shape_distance) {
  metric != "manhattan" &&
    shape_distance != "hausdorff" &&
    (metric != "haversine" || isTRUE(sf::sf_use_s2()))
}

# Distance from every geometry of `x` to the nearest geometry of `ref`, `NA` for
# empty geometries.
nearest_distance <- function(
  x,
  ref,
  metric,
  shape_distance = "min_edge",
  max_cells = 1e7
) {
  if (!uses_nearest_feature(metric, shape_distance)) {
    return(nearest_distance_matrix(x, ref, metric, shape_distance, max_cells))
  }
  dist <- rep(NA_real_, length(x))
  i <- sf::st_nearest_feature(x, ref)
  found <- !is.na(i)
  if (any(found)) {
    dist[found] <- as.numeric(
      sf::st_distance(x[found], ref[i[found]], by_element = TRUE)
    )
  }
  dist
}

# `nearest_distance()` with chunked distance matrices, for the cases that
# `sf::st_nearest_feature()` does not cover.
nearest_distance_matrix <- function(
  x,
  ref,
  metric,
  shape_distance = "min_edge",
  max_cells = 1e7
) {
  if (all_points(x) && all_points(ref)) {
    return(nearest_reference(
      point_coords(x),
      point_coords(ref),
      metric,
      max_cells
    ))
  }
  dist <- rep(NA_real_, length(x))
  chunk_size <- max(1L, floor(max_cells / length(ref)))
  for (rows in chunk_rows(length(x), chunk_size)) {
    d <- distances_to_ref(x[rows], ref, metric, shape_distance, points = FALSE)
    dist[rows] <- row_minimums(d)
  }
  dist
}
