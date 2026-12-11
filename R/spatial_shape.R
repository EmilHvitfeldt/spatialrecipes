#' Geometry shape descriptors
#'
#' `step_spatial_shape()` creates a *specification* of a recipe step that will
#' create numeric columns describing how round, stretched, rotated or winding
#' each geometry in one or more geometry columns is. Polygon examples are
#' districts, parcels and building footprints. Line examples are rivers and
#' roads.
#'
#' @inheritParams recipes::step_center
#' @param ... One or more selector functions to choose which geometry columns
#'   (`sfc` columns) to describe, for example [all_geometry_predictors()]. See
#'   [recipes::selections()] for more details.
#' @param metrics A character vector of the shape descriptors to create, any of
#'   `"polsby_popper"`, `"reock"`, `"schwartzberg"`, `"elongation"`,
#'   `"orientation"` and `"sinuosity"`. Each metric adds one column per selected
#'   column, except `"orientation"` with `output = "sincos"`, which adds two.
#'   Defaults to all six. It is evaluated when the step is created and stored in
#'   the step, so it can't be tuned with [tune::tune()].
#' @param output A single string, one of `"degrees"` or `"sincos"`. Only used by
#'   the `"orientation"` metric. `"degrees"` returns the orientation in degrees
#'   clockwise from north, in `[0, 180)`. `"sincos"` returns two columns, the
#'   sine and cosine of twice the orientation, which avoids the jump from 179 to
#'   0 degrees. The angle is doubled because an orientation is the same
#'   after a half turn, so 0 and 180 degrees must give the same values. It is
#'   evaluated when the step is created and stored in the step, so it can't be
#'   tuned with [tune::tune()].
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? By default, the new columns are predictors.
#' @param columns A character string of the selected variable names. This field
#'   is a placeholder and will be populated once [recipes::prep()] is used.
#' @param keep_original_cols A logical to keep the original geometry columns
#'   after the descriptors are created. Defaults to `FALSE`.
#' @param from_crs A named list of the CRS of each geometry column, recorded
#'   when [recipes::prep()] is used. This field is a placeholder and is not
#'   meant to be set by the user.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of existing steps (if any).
#' @details
#'
#' The new columns are named `{column}_{metric}`, for example
#' `geometry_polsby_popper`. With `output = "sincos"` the orientation columns
#' are named `{column}_orientation_sin` and `{column}_orientation_cos`. The
#' metrics apply to these geometry types, and give `NA` for all others:
#'
#' \describe{
#'   \item{`"polsby_popper"`}{polygons and multipolygons. `4 * pi * area /
#'     perimeter^2`, between 0 and 1, where 1 is a circle.}
#'   \item{`"reock"`}{polygons and multipolygons. The area divided by the area
#'     of the smallest circle that contains the geometry, between 0 and 1.}
#'   \item{`"schwartzberg"`}{polygons and multipolygons. The perimeter of the
#'     circle with the same area divided by the perimeter, between 0 and 1. This
#'     is the square root of `"polsby_popper"`.}
#'   \item{`"elongation"`}{polygons and multipolygons. One minus the short side
#'     divided by the long side of the minimum rotated rectangle, between 0
#'     (a square) and 1 (a line).}
#'   \item{`"orientation"`}{polygons and multipolygons. The direction of the
#'     long side of the minimum rotated rectangle, see `output`.}
#'   \item{`"sinuosity"`}{linestrings. The length divided by the straight-line
#'     distance between the first and last vertex, at least 1. Closed lines have
#'     no such distance and give `NA`, as do multilinestrings, where the ends are
#'     ambiguous.}
#' }
#'
#' Missing and empty geometries also give `NA`, as do degenerate geometries
#' where a metric is undefined, such as the elongation of a polygon with no
#' area. The values are
#' plain numbers, not `units` objects. The area of a multipolygon is that of all
#' its parts, and its perimeter includes the boundaries of holes. The minimum
#' circle and rectangle cover all parts.
#'
#' `"polsby_popper"`, `"schwartzberg"` and `"sinuosity"` only use areas and
#' lengths, so they follow [step_spatial_measures()]: they are planar in a
#' projected CRS, and geodesic for longitude and latitude when
#' [sf::sf_use_s2()] is `TRUE`. `"reock"`, `"elongation"` and `"orientation"`
#' need planar geometry, so [recipes::prep()] errors if one of them is used on a
#' column with longitude and latitude. Use [step_spatial_transform()] first to
#' project the data.
#'
#' The CRS of the geometry columns is recorded in [recipes::prep()], and
#' [recipes::bake()] errors if the CRS of the new data differs from the recorded
#' one.
#'
#' # Tidying
#'
#' When you [`tidy()`][tidy.recipe()] this step, a tibble is returned with
#' columns `terms`, `metric`, and `id`, with one row per selected column and
#' metric:
#'
#' \describe{
#'   \item{terms}{character, the selectors or variables selected}
#'   \item{metric}{character, the metric}
#'   \item{id}{character, id of this step}
#' }
#'
#' @seealso [step_spatial_measures()] for areas, perimeters and lengths.
#' @export
#' @examples
#' library(recipes)
#'
#' shapes <- tibble::tibble(
#'   y = 1:2,
#'   geometry = sf::st_sfc(
#'     sf::st_polygon(list(rbind(c(0, 0), c(4, 0), c(4, 1), c(0, 1), c(0, 0)))),
#'     sf::st_polygon(list(rbind(c(0, 0), c(2, 0), c(2, 2), c(0, 2), c(0, 0)))),
#'     crs = 3857
#'   )
#' )
#'
#' rec <- recipe(y ~ ., data = shapes) |>
#'   step_spatial_shape(geometry, metrics = c("polsby_popper", "elongation")) |>
#'   prep()
#'
#' bake(rec, new_data = NULL)
#'
#' tidy(rec, number = 1)
step_spatial_shape <-
  function(
    recipe,
    ...,
    role = "predictor",
    trained = FALSE,
    metrics = shape_choices,
    output = c("degrees", "sincos"),
    from_crs = NULL,
    columns = NULL,
    keep_original_cols = FALSE,
    skip = FALSE,
    id = rand_id("spatial_shape")
  ) {
    metrics <- rlang::arg_match(metrics, shape_choices, multiple = TRUE)
    output <- rlang::arg_match(output)

    add_step(
      recipe,
      step_spatial_shape_new(
        terms = rlang::enquos(...),
        role = role,
        trained = trained,
        metrics = metrics,
        output = output,
        from_crs = from_crs,
        columns = columns,
        keep_original_cols = keep_original_cols,
        skip = skip,
        id = id
      )
    )
  }

step_spatial_shape_new <-
  function(
    terms,
    role,
    trained,
    metrics,
    output,
    from_crs,
    columns,
    keep_original_cols,
    skip,
    id
  ) {
    step(
      subclass = "spatial_shape",
      terms = terms,
      role = role,
      trained = trained,
      metrics = metrics,
      output = output,
      from_crs = from_crs,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  }

#' @export
prep.step_spatial_shape <- function(x, training, info = NULL, ...) {
  columns <- recipes::recipes_eval_select(x$terms, training, info)

  check_metrics(x$metrics, arg = "metrics")

  from_crs <- record_crs(training, columns)
  check_shape_crs(x$metrics, from_crs)
  check_xy_new_names(columns, shape_suffixes(x$metrics, x$output))

  step_spatial_shape_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    metrics = x$metrics,
    output = x$output,
    from_crs = from_crs,
    columns = columns,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_spatial_shape <- function(object, new_data, ...) {
  col_names <- object$columns
  if (length(col_names) == 0) {
    return(new_data)
  }
  check_new_data(col_names, object, new_data)
  check_crs(new_data, object$from_crs)

  res <- lapply(unname(col_names), \(col) {
    out <- shape_values(new_data[[col]], object$metrics)
    if (object$output == "sincos" && "orientation" %in% names(out)) {
      out <- orientation_sin_cos(out)
    }
    names(out) <- paste0(col, "_", names(out))
    out
  })
  res <- unlist(res, recursive = FALSE)

  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res))
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  new_data <- recipes::remove_original_cols(new_data, object, object$columns)
  new_data
}

shape_choices <- c(
  "polsby_popper",
  "reock",
  "schwartzberg",
  "elongation",
  "orientation",
  "sinuosity"
)

planar_metrics <- c("reock", "elongation", "orientation")

polygon_types <- c("POLYGON", "MULTIPOLYGON")

# Suffixes of the new columns, in order.
shape_suffixes <- function(metrics, output) {
  if (output == "sincos") {
    pos <- match("orientation", metrics)
    if (!is.na(pos)) {
      metrics <- append(
        metrics[-pos],
        c("orientation_sin", "orientation_cos"),
        after = pos - 1
      )
    }
  }
  metrics
}

# One list element per metric, each with one value per geometry. `NA` for empty
# geometries, types the metric doesn't apply to, and undefined values. Shared
# intermediate results are computed once.
shape_values <- function(x, metrics) {
  area <- perimeter <- rect <- NULL
  if (any(metrics %in% c("polsby_popper", "reock", "schwartzberg"))) {
    area <- measure_geometry(x, "area")
  }
  if (any(metrics %in% c("polsby_popper", "schwartzberg"))) {
    perimeter <- measure_geometry(x, "perimeter")
  }
  if (any(metrics %in% c("elongation", "orientation"))) {
    rect <- rectangle_shape(x)
  }

  out <- lapply(metrics, \(metric) {
    switch(
      metric,
      polsby_popper = 4 * pi * area / perimeter^2,
      reock = area / bounding_circle_area(x),
      schwartzberg = 2 * pi * sqrt(area / pi) / perimeter,
      elongation = 1 - rect$short / rect$long,
      orientation = rect$angle,
      sinuosity = sinuosity(x)
    )
  })
  out <- lapply(out, \(v) {
    v[!is.finite(v)] <- NA_real_
    v
  })
  names(out) <- metrics
  out
}

# Indicator of the non-empty geometries of one of `types`.
applies_to <- function(x, types) {
  !sf::st_is_empty(x) & as.character(sf::st_geometry_type(x)) %in% types
}

# Area of the smallest circle around each polygon, `NA` where it doesn't apply.
# Only the vertices of the convex hull matter.
bounding_circle_area <- function(x) {
  out <- rep(NA_real_, length(x))
  applies <- applies_to(x, polygon_types)
  if (!any(applies)) {
    return(out)
  }
  hulls <- sf::st_convex_hull(x[applies])
  out[applies] <- vapply(
    unclass(hulls),
    \(g) {
      pi *
        enclosing_radius_sq(unique(unname(sf::st_coordinates(sf::st_sfc(g))[,
          1:2,
          drop = FALSE
        ])))
    },
    numeric(1)
  )
  out
}

# Squared radius of the smallest circle around the rows of `p`, by the
# incremental algorithm of Welzl. `p` is expected to be the convex hull, so it
# is small.
enclosing_radius_sq <- function(p) {
  n <- nrow(p)
  center <- p[1, ]
  r2 <- 0
  inside <- \(q) sum((q - center)^2) <= r2 * (1 + 1e-12)
  with_diameter <- function(a, b) {
    center <<- (a + b) / 2
    r2 <<- sum((a - center)^2)
  }
  with_circumcircle <- function(a, b, c) {
    d <- 2 *
      (a[1] * (b[2] - c[2]) + b[1] * (c[2] - a[2]) + c[1] * (a[2] - b[2]))
    if (abs(d) < 1e-300) {
      # Collinear points: the farthest pair gives the circle.
      pairs <- list(list(a, b), list(a, c), list(b, c))
      sizes <- vapply(pairs, \(q) sum((q[[1]] - q[[2]])^2), numeric(1))
      pair <- pairs[[which.max(sizes)]]
      return(with_diameter(pair[[1]], pair[[2]]))
    }
    a2 <- sum(a^2)
    b2 <- sum(b^2)
    c2 <- sum(c^2)
    center <<- c(
      (a2 * (b[2] - c[2]) + b2 * (c[2] - a[2]) + c2 * (a[2] - b[2])) / d,
      (a2 * (c[1] - b[1]) + b2 * (a[1] - c[1]) + c2 * (b[1] - a[1])) / d
    )
    r2 <<- sum((a - center)^2)
  }
  for (i in seq_len(n)[-1]) {
    if (inside(p[i, ])) {
      next
    }
    center <- p[i, ]
    r2 <- 0
    for (j in seq_len(i - 1)) {
      if (inside(p[j, ])) {
        next
      }
      with_diameter(p[i, ], p[j, ])
      for (k in seq_len(j - 1)) {
        if (!inside(p[k, ])) {
          with_circumcircle(p[i, ], p[j, ], p[k, ])
        }
      }
    }
  }
  r2
}

# Long and short side and the orientation of the minimum rotated rectangle of
# each polygon. `NA` where it doesn't apply, or where the rectangle collapses.
rectangle_shape <- function(x) {
  n <- length(x)
  out <- list(
    long = rep(NA_real_, n),
    short = rep(NA_real_, n),
    angle = rep(NA_real_, n)
  )
  applies <- applies_to(x, polygon_types)
  if (!any(applies)) {
    return(out)
  }
  rects <- sf::st_minimum_rotated_rectangle(x[applies])
  values <- vapply(
    unclass(rects),
    \(g) {
      if (!inherits(g, "POLYGON")) {
        return(rep(NA_real_, 3))
      }
      m <- g[[1]]
      side1 <- m[2, 1:2] - m[1, 1:2]
      side2 <- m[3, 1:2] - m[2, 1:2]
      len1 <- sqrt(sum(side1^2))
      len2 <- sqrt(sum(side2^2))
      long <- if (len1 >= len2) side1 else side2
      c(
        max(len1, len2),
        min(len1, len2),
        (atan2(long[1], long[2]) * 180 / pi) %% 180
      )
    },
    numeric(3)
  )
  out$long[applies] <- values[1, ]
  out$short[applies] <- values[2, ]
  out$angle[applies] <- values[3, ]
  out
}

# Length of each linestring over the distance between its ends.
sinuosity <- function(x) {
  out <- rep(NA_real_, length(x))
  applies <- applies_to(x, "LINESTRING")
  if (!any(applies)) {
    return(out)
  }
  lines <- x[applies]
  ends <- function(pos) {
    sf::st_sfc(
      lapply(unclass(lines), \(m) {
        sf::st_point(m[if (pos == 1) 1 else nrow(m), 1:2])
      }),
      crs = sf::st_crs(x)
    )
  }
  direct <- as.numeric(sf::st_distance(ends(1), ends(2), by_element = TRUE))
  direct[direct == 0] <- NA_real_
  out[applies] <- as.numeric(sf::st_length(lines)) / direct
  out
}

# Replaces the orientation by the sine and cosine of twice its angle.
orientation_sin_cos <- function(values) {
  pos <- match("orientation", names(values))
  radians <- values[[pos]] * 2 * pi / 180
  append(
    values[-pos],
    list(orientation_sin = sin(radians), orientation_cos = cos(radians)),
    after = pos - 1
  )
}

check_metrics <- function(
  metrics,
  arg = "metrics",
  call = rlang::caller_env()
) {
  if (length(metrics) == 0 || anyDuplicated(metrics) > 0) {
    cli::cli_abort(
      "{.arg {arg}} must be a non-empty character vector of distinct metrics.",
      call = call
    )
  }
  invisible(metrics)
}

# Metrics on rectangles and circles need planar geometry.
check_shape_crs <- function(metrics, crs, call = rlang::caller_env()) {
  used <- intersect(metrics, planar_metrics)
  if (length(used) == 0) {
    return(invisible(crs))
  }
  for (col in names(crs)) {
    if (isTRUE(sf::st_is_longlat(crs[[col]]))) {
      cli::cli_abort(
        c(
          "{.val {used}} need a projected CRS, but {.field {col}} uses longitude and latitude.",
          i = "Use {.fn step_spatial_transform} to transform the data to a projected CRS first."
        ),
        class = "spatialrecipes_crs_longlat",
        call = call
      )
    }
  }
  invisible(crs)
}

#' @export
print.step_spatial_shape <-
  function(x, width = max(20, options()$width - 30), ...) {
    metrics <- paste0(x$metrics, collapse = ", ")
    title <- paste0("Shape descriptors (", metrics, ") for ")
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
tidy.step_spatial_shape <- function(x, ...) {
  if (is_trained(x)) {
    terms <- unname(x$columns)
  } else {
    terms <- unname(sel2char(x$terms))
  }
  n_terms <- length(terms)
  res <- tibble(
    terms = rep(terms, each = length(x$metrics)),
    metric = rep(as.character(x$metrics), times = n_terms)
  )
  res$id <- x$id
  res
}

#' @rdname required_pkgs.spatialrecipes
#' @export
required_pkgs.step_spatial_shape <- function(x, ...) {
  c("spatialrecipes", "sf")
}
