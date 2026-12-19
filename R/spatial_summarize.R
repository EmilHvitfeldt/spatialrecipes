#' Summarize reference attributes within a radius
#'
#' `step_spatial_summarize()` creates a *specification* of a recipe step that
#' will summarize, for each point in one or more geometry columns, an attribute
#' of the reference points within one or more radii, such as the mean price of
#' nearby listings.
#'
#' \if{html}{\figure{step_spatial_summarize.png}{options: alt="Three maps of one home with circles of 250, 500 and 1000 meters, with the homes inside colored by year built and labeled with their mean." width="100%"}}
#'
#' See `vignette("neighborhoods", package = "spatialrecipes")` for more on counts, densities and summaries of neighborhoods.
#'
#' @inheritParams step_spatial_count
#' @param ref An `sf` object of points with the attribute to summarize. It is
#'   evaluated when the step is created and stored in the step. It is
#'   transformed to the CRS of each selected column when the recipe is trained.
#' @param ref_attr A single string, the name of the column of `ref` to
#'   summarize.
#' @param fn A character vector with one or more of `"mean"`, `"median"`,
#'   `"min"`, `"max"`, `"sum"`, `"share"` and `"share_total"`, or a named list
#'   of functions. A function receives the (non-missing) values of the
#'   reference points within the radius and must return a single value. Defaults
#'   to `"mean"`.
#' @param value A single value, required by and only allowed with
#'   `fn = "share"`: the category to take the share of.
#' @param fill A single number or `NA`, used for rows where the summary is
#'   undefined, because no reference point is within the radius or, for
#'   `"share_total"`, because the total is 0. Defaults to `NA`.
#' @inherit step_spatial_count return
#' @details
#'
#' Only point geometries are supported. Rows with an empty point get `NA`.
#'
#' Every selected column gets one new numeric column for each combination of
#' `fn` and `radius`, named `{column}_{fn}_{ref_attr}_{radius}`. The reference
#' points that are summarized are the same as in [step_spatial_count()]: the
#' ones whose distance to the row is greater than 0 and at most the radius, so
#' a row doesn't summarize itself when `ref` contains the training data.
#' Reference points where a numeric `ref_attr` is missing or not finite (`NA`,
#' `NaN`, `Inf` and `-Inf`) are ignored, and so are reference points where a
#' non-numeric `ref_attr` is `NA`.
#'
#' The built-in functions are:
#'
#' * `"mean"`, `"median"`, `"min"` and `"max"` of the values. They are
#'   undefined (and get `fill`) when no reference point is within the radius.
#' * `"sum"`, the sum of the values. It is 0 when no reference point is within
#'   the radius.
#' * `"share"`, the proportion of the reference points within the radius where
#'   `ref_attr` equals `value`, for example the share of nearby parks that are
#'   `"large"`. It is undefined (and gets `fill`) when no reference point is
#'   within the radius.
#' * `"share_total"`, the sum of the values within the radius divided by the
#'   sum of the values of all reference points, so the share of a numeric total
#'   that is nearby. It is 0 when no reference point is within the radius, and
#'   undefined (and gets `fill`) when the total is 0.
#'
#' All but `"share"` require `ref_attr` to be numeric. Custom functions in `fn`
#' are undefined for an empty neighborhood and get `fill` without being called.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `fn`, `ref_attr`, `radius`, `metric`, and `id`, with one row
#' for each combination of selected column, function and radius:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{fn}{character, the name of the function}
#'   \item{ref_attr}{character, the summarized column of `ref`}
#'   \item{radius}{numeric, the radius}
#'   \item{metric}{character, the distance metric}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_count()] for the number of reference points within a
#'   radius.
#' @export
#' @examplesIf rlang::is_installed("modeldata")
#' library(recipes)
#' data(ames, package = "modeldata")
#'
#' # Hand-picked points with a made-up attribute
#' fixed_points <- sf::st_sf(
#'   size = c(10, 30),
#'   geometry = sf::st_sfc(
#'     sf::st_point(c(-93.6460, 42.0254)),
#'     sf::st_point(c(-93.6136, 42.0256)),
#'     crs = 4326
#'   )
#' )
#'
#' rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
#'   step_sfc_point(lon = Longitude, lat = Latitude) |>
#'   step_spatial_summarize(
#'     all_geometry_predictors(),
#'     ref = fixed_points,
#'     ref_attr = "size",
#'     radius = 3000,
#'     fn = c("mean", "max")
#'   ) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 2)
step_spatial_summarize <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    ref,
    ref_attr,
    radius,
    fn = "mean",
    value = NULL,
    fill = NA,
    metric = c("haversine", "euclidean", "manhattan"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_summarize")
  ) {
    rlang::check_required(ref)
    rlang::check_required(ref_attr)
    rlang::check_required(radius)
    metric <- rlang::arg_match(metric)

    add_step(
      recipe,
      step_spatial_summarize_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        ref = ref,
        ref_attr = ref_attr,
        radius = radius,
        fn = fn,
        value = value,
        fill = fill,
        metric = metric,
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

step_spatial_summarize_new <-
  function(
    terms,
    role,
    trained,
    ref,
    ref_attr,
    radius,
    fn,
    value,
    fill,
    metric,
    ref_index,
    ref_values,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_summarize",
      terms = terms,
      role = role,
      trained = trained,
      ref = ref,
      ref_attr = ref_attr,
      radius = radius,
      fn = fn,
      value = value,
      fill = fill,
      metric = metric,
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
prep.step_spatial_summarize <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_summarize_ref(x$ref, x$ref_attr)
  check_radius(x$radius, arg = "radius")
  check_summarize_fn(x$fn, arg = "fn")
  check_summarize_value(x$value, x$fn)
  check_summarize_fill(x$fill, arg = "fill")

  ref_values <- reference_values(x$ref, x$ref_attr)
  check_summarize_values(ref_values, x$fn, x$ref_attr)

  from_crs <- record_crs(training, columns)
  check_geometry_types(training, columns)
  check_metric_crs(x$metric, from_crs)
  refs <- dedupe_references(
    references_in_crs(reference_geometry(x$ref), from_crs)
  )

  step_spatial_summarize_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    ref = refs$ref,
    ref_attr = x$ref_attr,
    radius = x$radius,
    fn = x$fn,
    value = x$value,
    fill = x$fill,
    metric = x$metric,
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
bake.step_spatial_summarize <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)
  check_geometry_types(new_data, col_names)

  fn_names <- summarize_fn_names(object$fn)
  radius_names <- format_radius(object$radius)

  res <- lapply(unname(col_names), \(col) {
    summaries <- summarize_within_reference(
      point_coords(new_data[[col]]),
      point_coords(object$ref[[object$ref_index[[col]]]]),
      object$ref_values,
      object$metric,
      object$radius,
      object$fn,
      object$value,
      object$fill
    )
    out <- list()
    for (f in fn_names) {
      new_names <- paste(col, f, object$ref_attr, radius_names, sep = "_")
      cols <- lapply(seq_along(object$radius), \(i) summaries[[f]][, i])
      names(cols) <- new_names
      out <- c(out, cols)
    }
    out
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

summarize_fns <- c(
  "mean",
  "median",
  "min",
  "max",
  "sum",
  "share",
  "share_total"
)

summarize_fn_names <- function(fn) {
  if (is.list(fn)) names(fn) else fn
}

check_summarize_ref <- function(
  ref,
  ref_attr,
  call = rlang::caller_env()
) {
  if (!inherits(ref, "sf")) {
    cli::cli_abort(
      "{.arg ref} must be an {.cls sf} object, not {.obj_type_friendly {ref}}.",
      call = call
    )
  }
  check_reference(ref, arg = "ref", finite = TRUE, call = call)
  check_string(ref_attr, arg = "ref_attr", call = call)
  if (!ref_attr %in% names(ref)) {
    cli::cli_abort(
      "{.arg ref_attr} must be a column of {.arg ref}, but {.val {ref_attr}} is not.",
      call = call
    )
  }
  if (identical(ref_attr, attr(ref, "sf_column"))) {
    cli::cli_abort(
      "{.arg ref_attr} must not be the geometry column of {.arg ref}.",
      call = call
    )
  }
  invisible(ref)
}

check_summarize_fn <- function(fn, arg = "fn", call = rlang::caller_env()) {
  if (is.character(fn)) {
    if (length(fn) == 0 || anyNA(fn) || anyDuplicated(fn) > 0) {
      cli::cli_abort(
        "{.arg {arg}} must be a character vector of distinct function names.",
        call = call
      )
    }
    bad <- setdiff(fn, summarize_fns)
    if (length(bad) > 0) {
      cli::cli_abort(
        c(
          "{.arg {arg}} contains unknown {cli::qty(bad)}function{?s} {.val {bad}}.",
          i = "Use {.or {.val {summarize_fns}}}, or a named list of functions."
        ),
        call = call
      )
    }
    return(invisible(fn))
  }
  nms <- names(fn)
  if (
    !is.list(fn) ||
      length(fn) == 0 ||
      is.null(nms) ||
      anyNA(nms) ||
      any(nms == "") ||
      anyDuplicated(nms) > 0 ||
      !all(vapply(fn, is.function, logical(1)))
  ) {
    cli::cli_abort(
      "{.arg {arg}} must be a character vector of function names or a named list of functions, not {.obj_type_friendly {fn}}.",
      call = call
    )
  }
  invisible(fn)
}

check_summarize_value <- function(value, fn, call = rlang::caller_env()) {
  if (!is.character(fn) || !"share" %in% fn) {
    if (!is.null(value)) {
      cli::cli_abort(
        c(
          "{.arg value} can only be used with {.code fn = \"share\"}.",
          i = "Remove {.arg value} or add {.code \"share\"} to {.arg fn}."
        ),
        call = call
      )
    }
    return(invisible(value))
  }
  if (!is.atomic(value) || length(value) != 1 || is.na(value)) {
    cli::cli_abort(
      c(
        "{.arg value} must be a single non-missing value, not {.obj_type_friendly {value}}.",
        i = "It is the category that {.code \"share\"} takes the share of."
      ),
      call = call
    )
  }
  invisible(value)
}

check_summarize_fill <- function(
  fill,
  arg = "fill",
  call = rlang::caller_env()
) {
  if (
    !(is.numeric(fill) || (is.logical(fill) && is.na(fill))) ||
      length(fill) != 1
  ) {
    cli::cli_abort(
      "{.arg {arg}} must be a single number or {.code NA}, not {.obj_type_friendly {fill}}.",
      call = call
    )
  }
  if (!is.na(fill) && !is.finite(fill)) {
    cli::cli_abort(
      "{.arg {arg}} must be finite or {.code NA}.",
      call = call
    )
  }
  invisible(fill)
}

# Requires numeric values for every built-in function except "share".
check_summarize_values <- function(
  values,
  fn,
  ref_attr,
  call = rlang::caller_env()
) {
  needs_numeric <- is.character(fn) && any(fn != "share")
  if (needs_numeric && !is.numeric(values)) {
    cli::cli_abort(
      c(
        "Column {.field {ref_attr}} of {.arg ref} must be numeric for {.arg fn} {.val {setdiff(fn, 'share')}}, not {.obj_type_friendly {values}}.",
        i = "Only {.code \"share\"} supports other types."
      ),
      call = call
    )
  }
  invisible(values)
}

reference_values <- function(ref, ref_attr) {
  sf::st_drop_geometry(ref)[[ref_attr]]
}

# Summaries of `values` (one per row of `ref_xy`) over the rows of `ref_xy`
# within each of `radius` of every row of `xy`. Returns a list with one numeric
# matrix per function, with one column per radius. Rows with missing
# coordinates give `NA`. Rows are processed in chunks sized so that each
# distance matrix has about `max_cells` cells.
summarize_within_reference <- function(
  xy,
  ref_xy,
  values,
  metric,
  radius,
  fn,
  value,
  fill,
  max_cells = 1e7,
  self_tolerance = 1e-6
) {
  n <- nrow(xy)
  fn_names <- summarize_fn_names(fn)
  out <- lapply(fn_names, \(f) {
    matrix(NA_real_, nrow = n, ncol = length(radius))
  })
  names(out) <- fn_names
  if (n == 0) {
    return(out)
  }

  self_tolerance <- min(self_tolerance, min(radius) / 2)
  chunk_size <- max(1L, floor(max_cells / nrow(ref_xy)))
  known <- if (is.numeric(values)) is.finite(values) else !is.na(values)
  total <- if (is.numeric(values)) sum(values[known]) else NA_real_
  values_num <- if (is.numeric(values)) {
    values
  } else {
    rep(NA_real_, length(values))
  }
  values_num0 <- ifelse(known, values_num, 0)
  is_value <- if (is.character(fn) && "share" %in% fn) {
    as.numeric(known & values == value)
  }

  for (start in seq.int(1L, n, by = chunk_size)) {
    rows <- start:min(start + chunk_size - 1L, n)
    xy_rows <- xy[rows, , drop = FALSE]
    ok <- !is.na(xy_rows[, 1]) & !is.na(xy_rows[, 2])
    if (!any(ok)) {
      next
    }
    d <- distance_to_ref(xy_rows[ok, , drop = FALSE], ref_xy, metric)
    for (j in seq_along(radius)) {
      near <- d > self_tolerance & d <= radius[[j]]
      near[is.na(near)] <- FALSE
      near <- sweep(near, 2, known, `&`)
      n_near <- rowSums(near)
      empty <- n_near == 0
      for (f in fn_names) {
        res <- if (is.list(fn)) {
          summarize_rows(near, values, fn[[f]], f)
        } else {
          switch(
            f,
            sum = as.numeric(near %*% values_num0),
            mean = as.numeric(near %*% values_num0) / n_near,
            share = as.numeric(near %*% is_value) / n_near,
            share_total = as.numeric(near %*% values_num0) / total,
            summarize_rows(near, values_num, get(f, mode = "function"), f)
          )
        }
        if (f %in% c("sum", "share_total") && is.character(fn)) {
          res[empty] <- 0
        } else {
          res[empty] <- fill
        }
        if (is.character(fn) && f == "share_total" && total == 0) {
          res[] <- fill
        }
        res[is.nan(res)] <- NA_real_
        out[[f]][rows[ok], j] <- res
      }
    }
  }
  out
}

# Applies `f` to the values of the neighbors of every row of `near`. Rows
# without neighbors give `NA`.
summarize_rows <- function(near, values, f, name) {
  vapply(
    seq_len(nrow(near)),
    \(i) {
      idx <- which(near[i, ])
      if (length(idx) == 0) {
        return(NA_real_)
      }
      res <- f(values[idx])
      if (!is.numeric(res) && !is.logical(res) || length(res) != 1) {
        cli::cli_abort(
          "Function {.val {name}} in {.arg fn} must return a single number, not {.obj_type_friendly {res}}.",
          call = NULL
        )
      }
      as.numeric(res)
    },
    numeric(1)
  )
}

#' @export
print.step_spatial_summarize <-
  function(x, width = max(20, options()$width - 30), ...) {
    title <- "Reference summaries for "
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
tidy.step_spatial_summarize <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  radius <- if (is.numeric(x$radius)) x$radius else NA_real_
  fn <- if (is.character(x$fn) || is.list(x$fn)) {
    summarize_fn_names(x$fn)
  }
  if (length(fn) == 0) {
    fn <- NA_character_
  }
  grid <- expand.grid(
    radius = radius,
    fn = fn,
    terms = terms,
    stringsAsFactors = FALSE
  )
  res <- tibble(
    terms = grid$terms,
    fn = grid$fn,
    ref_attr = if (is.character(x$ref_attr)) x$ref_attr else NA_character_,
    radius = grid$radius,
    metric = x$metric
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_summarize <- function(x, ...) {
  c("spatialrecipes", "sf")
}

#' @rdname tunable_spatialrecipes
#' @include tunable.R
#' @export
tunable.step_spatial_summarize <- function(x, ...) {
  tibble::tibble(
    name = "radius",
    call_info = list(list(pkg = "spatialrecipes", fun = "spatial_radius")),
    source = "recipe",
    component = "step_spatial_summarize",
    component_id = x$id
  )
}
