test_that("record_crs() records the CRS of each sfc column", {
  df <- tibble::tibble(
    a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326),
    b = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4269)
  )

  expect_identical(
    record_crs(df, c("a", "b")),
    list(a = sf::st_crs(4326), b = sf::st_crs(4269))
  )
})

test_that("record_crs() checks geometry types when `types` is given", {
  df <- tibble::tibble(
    a = sf::st_sfc(sf::st_linestring(rbind(c(0, 0), c(1, 1))), crs = 4326)
  )

  expect_identical(record_crs(df, "a"), list(a = sf::st_crs(4326)))
  expect_identical(
    record_crs(df, "a", "LINESTRING"),
    list(a = sf::st_crs(4326))
  )
  expect_snapshot(error = TRUE, record_crs(df, "a", "POINT"))
})

test_that("check_has_crs() does nothing unless required", {
  crs <- list(a = sf::st_crs(NA))

  expect_identical(check_has_crs(crs, required = FALSE), crs)
  expect_snapshot(error = TRUE, cnd_class = TRUE, check_has_crs(crs))
})

test_that("prep_target_crs() checks and parses the target CRS", {
  expect_identical(prep_target_crs(4326), sf::st_crs(4326))
  expect_null(prep_target_crs(NULL, allow_null = TRUE))
  expect_snapshot(error = TRUE, prep_target_crs("nope"))
})

test_that("prep_references() and trained_reference() give each column its reference", {
  from_crs <- list(a = sf::st_crs(4326), b = sf::st_crs(4326))
  ref <- sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326)
  refs <- prep_references(ref, from_crs)

  expect_length(refs$ref, 1)
  expect_identical(refs$index, c(a = 1L, b = 1L))
  object <- list(ref = refs$ref, ref_index = refs$index)
  expect_identical(trained_reference(object, "b"), ref)
})

test_that("check_sf_reference() requires an sf object", {
  ref <- sf::st_sfc(sf::st_point(c(1, 2)))

  expect_snapshot(error = TRUE, check_sf_reference(ref))
  expect_no_error(check_sf_reference(sf::st_sf(geometry = ref)))
})

test_that("resolve_ref_columns() drops the reference column", {
  training <- tibble::tibble(
    a = sf::st_sfc(sf::st_point(c(1, 2))),
    b = sf::st_sfc(sf::st_point(c(1, 2)))
  )
  info <- tibble::tibble(
    variable = c("a", "b"),
    type = list("sfc", "sfc"),
    role = "predictor",
    source = "original"
  )
  x <- list(ref = NULL, ref_col = rlang::quos(b))
  out <- resolve_ref_columns(x, c("a", "b"), training, info, "measure to")

  expect_identical(out$columns, "a")
  expect_identical(unname(out$ref_col), "b")
})

test_that("record_crs() errors on non-sfc columns", {
  df <- tibble::tibble(a = 1:2)

  expect_snapshot(error = TRUE, record_crs(df, "a"))
})

test_that("record_crs() errors on missing columns", {
  df <- tibble::tibble(a = 1:2)

  expect_snapshot(error = TRUE, cnd_class = TRUE, record_crs(df, "typo"))
})

test_that("check_crs() errors on unnamed crs", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))

  expect_snapshot(error = TRUE, check_crs(df, list(sf::st_crs(4326))))
})

test_that("crs_equal() treats equivalent CRS definitions as equal", {
  expect_identical(crs_equal(sf::st_crs(4326), sf::st_crs("EPSG:4326")), TRUE)
  expect_identical(
    crs_equal(sf::st_crs(4326), sf::st_crs(sf::st_crs(4326)$wkt)),
    TRUE
  )
  expect_identical(crs_equal(sf::st_crs(4326), sf::st_crs(4269)), FALSE)
})

test_that("crs_label() handles long inputs and missing names", {
  long <- sf::st_crs(sf::st_crs(4326)$wkt)
  unnamed <- structure(
    list(input = NA_character_, wkt = "y", Name = NA),
    class = "crs"
  )
  long_proj <- sf::st_crs(paste(
    "+proj=longlat +datum=WGS84 +no_defs +type=crs +a=6378137",
    "+b=6356752.314245 +towgs84=0,0,0 +units=m"
  ))

  expect_identical(crs_label(long), "WGS 84")
  expect_identical(crs_label(sf::st_crs(NA)), "no CRS")
  expect_identical(crs_label(long_proj), "unknown")
  expect_identical(crs_label(unnamed), "unnamed CRS")
})

test_that("check_crs() passes when the CRS matches", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(df, "a")

  expect_identical(check_crs(df, crs), df)
})

test_that("check_crs() errors when the CRS differs", {
  train <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(train, "a")
  new <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4269))
  none <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2))))

  expect_snapshot(error = TRUE, cnd_class = TRUE, check_crs(new, crs))
  expect_snapshot(error = TRUE, check_crs(none, crs))
})

test_that("check_crs() checks geometry types unless types is NULL", {
  df <- tibble::tibble(
    a = sf::st_sfc(sf::st_linestring(rbind(c(0, 0), c(1, 1))), crs = 4326)
  )
  crs <- record_crs(df, "a")

  expect_snapshot(error = TRUE, check_crs(df, crs))
  expect_identical(check_crs(df, crs, types = NULL), df)
  expect_identical(check_crs(df, crs, types = "LINESTRING"), df)
})

test_that("check_crs() passes when both CRSs are missing", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2))))
  crs <- record_crs(df, "a")

  expect_identical(check_crs(df, crs), df)
})

test_that("check_crs() errors when the column is missing or not sfc", {
  train <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(train, "a")

  expect_snapshot(error = TRUE, check_crs(tibble::tibble(b = 1), crs))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    check_crs(tibble::tibble(a = 1), crs)
  )
})

test_that("check_same_crs() and references_in_crs() accept NULL", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(df, "a")

  expect_identical(check_same_crs(crs, "a", NULL), crs)
  expect_null(references_in_crs(NULL, crs))
})

test_that("check_geometry_types() errors on unsupported types", {
  lines <- list(a = sf::st_sfc(sf::st_linestring(rbind(c(0, 0), c(1, 1)))))
  expect_snapshot(check_geometry_types(lines, "a"), error = TRUE)
  expect_identical(check_geometry_types(lines, "a", shape_types), lines)
})

test_that("check_geometry_types() skips the scan for matching sfc classes", {
  points <- data.frame(a = 1)
  points$a <- planar_points(cbind(1, 2))
  mixed <- data.frame(a = 1:2)
  mixed$a <- sf::st_sfc(
    sf::st_point(c(1, 2)),
    sf::st_linestring(rbind(c(0, 0), c(1, 1)))
  )

  expect_identical(check_geometry_types(points, "a"), points)
  expect_identical(check_geometry_types(points, "a", shape_types), points)
  expect_snapshot(check_geometry_types(mixed, "a"), error = TRUE)
  expect_identical(check_geometry_types(mixed, "a", shape_types), mixed)
})

test_that("geometry_types() and is_all_points() handle mixed geometry columns", {
  points <- planar_points(cbind(1:3, 1:3))
  mixed <- sf::st_sfc(
    sf::st_point(c(1, 2)),
    sf::st_linestring(rbind(c(0, 0), c(1, 1))),
    sf::st_point()
  )
  general_points <- sf::st_sfc(sf::st_point(c(1, 2)), sf::st_point())
  class(general_points) <- c("sfc_GEOMETRY", "sfc")

  expect_identical(geometry_types(points), rep("POINT", 3))
  expect_identical(geometry_types(mixed), c("POINT", "LINESTRING", "POINT"))
  expect_identical(geometry_types(points[0]), character())
  expect_identical(is_all_points(points), TRUE)
  expect_identical(is_all_points(general_points), TRUE)
  expect_identical(is_all_points(mixed), FALSE)
  expect_identical(is_all_points(mixed[c(1, 3)]), TRUE)
})

test_that("check_reference() errors on empty geometries", {
  expect_snapshot(
    check_reference(
      sf::st_sfc(sf::st_point(), sf::st_point(c(1, 2))),
      finite = TRUE
    ),
    error = TRUE
  )
  expect_snapshot(
    check_reference(sf::st_sfc(sf::st_polygon()), types = shape_types),
    error = TRUE
  )
})

test_that("nearest_coord_distance() handles chunks and edge cases", {
  xy <- cbind(c(1, 5, NA, 9, 2), c(2, 6, NA, 10, 2))
  ref_xy <- cbind(c(0, 4, 9), c(0, 4, 9))

  expected <- nearest_coord_distance(xy, ref_xy, "euclidean")
  expect_identical(expected, c(sqrt(5), sqrt(5), NA, 1, sqrt(8)))
  expect_identical(
    nearest_coord_distance(xy, ref_xy, "euclidean", max_cells = 6),
    expected
  )
  expect_identical(
    nearest_coord_distance(xy, ref_xy, "euclidean", max_cells = 1),
    expected
  )
  expect_identical(
    nearest_coord_distance(xy[3, , drop = FALSE], ref_xy, "euclidean"),
    NA_real_
  )
  expect_identical(
    nearest_coord_distance(xy[0, , drop = FALSE], ref_xy, "euclidean"),
    numeric()
  )
})

test_that("nearest_coord_distance() ignores non-finite reference points", {
  xy <- cbind(c(1, 5), c(2, 6))

  expect_identical(
    nearest_coord_distance(xy, cbind(c(0, NaN), c(0, NaN)), "euclidean"),
    c(sqrt(5), sqrt(61))
  )
  expect_identical(
    nearest_coord_distance(xy, cbind(NaN, NaN), "euclidean"),
    c(NA_real_, NA_real_)
  )
})

test_that("each_distance_chunk() visits every row with coordinates once", {
  set.seed(1)
  xy <- cbind(runif(25), runif(25))
  xy[c(3, 10, 11), ] <- NA
  ref_xy <- cbind(runif(5), runif(5))
  full <- coord_distance_matrix(xy, ref_xy, "euclidean")

  collect <- function(xy, max_cells) {
    visited <- integer()
    ok <- TRUE
    each_distance_chunk(
      xy,
      ref_xy,
      "euclidean",
      function(d, rows) {
        visited <<- c(visited, rows)
        ok <<- ok &&
          identical(
            d,
            coord_distance_matrix(xy[rows, , drop = FALSE], ref_xy, "euclidean")
          )
      },
      max_cells
    )
    list(visited = visited, ok = ok)
  }

  for (max_cells in c(1e7, 500, 40, 1)) {
    res <- collect(xy, max_cells)
    expect_identical(res$visited, setdiff(1:25, c(3, 10, 11)))
    expect_identical(res$ok, TRUE)
  }

  expect_identical(collect(xy[0, , drop = FALSE], 1e7)$visited, integer())
  expect_identical(collect(xy[c(3, 10, 11), ], 1e7)$visited, integer())
  expect_identical(collect(xy[c(3, 10, 11), ], 5)$visited, integer())
})

test_that("each_distance_chunk() sizes chunks by max_cells", {
  xy <- cbind(1:10, 1:10)
  ref_xy <- cbind(1:4, 1:4)
  sizes <- integer()
  each_distance_chunk(
    xy,
    ref_xy,
    "euclidean",
    \(d, rows) sizes <<- c(sizes, length(rows)),
    max_cells = 12
  )
  expect_identical(sizes, c(3L, 3L, 3L, 1L))
})

test_that("row_minimums() gives the smallest finite value of each row", {
  d <- rbind(c(3, 1, 2), c(NA, 5, NA), c(NA, NA, NA), c(Inf, Inf, Inf))
  expect_identical(row_minimums(d), c(1, 5, NA, NA))
})

test_that("nearest_index() skips NA and breaks ties on the first column", {
  d <- rbind(c(3, 1, 2), c(NA, 5, NA), c(2, 1, 1))
  expect_identical(nearest_index(d), c(2L, 2L, 2L))
})

test_that("dedupe_references() stores each distinct reference once", {
  a <- planar_points(cbind(0, 0))
  b <- planar_points(cbind(1, 1))

  res <- dedupe_references(list(x = a, y = b, z = a))
  expect_identical(res$ref, list(a, b))
  expect_identical(res$index, c(x = 1L, y = 2L, z = 1L))
})

test_that("nearest_distance_matrix() chunks shapes like points", {
  x <- sf::st_sfc(
    square_polygon(1),
    sf::st_point(c(5, 0)),
    sf::st_polygon(),
    sf::st_point(c(0, 9))
  )
  ref <- sf::st_sfc(sf::st_point(c(3, 0)), square_polygon(1) + c(7, 0))
  expected <- nearest_distance_matrix(x, ref, "euclidean")

  expect_identical(expected, c(2, 2, NA, sqrt(90)))
  expect_identical(
    nearest_distance_matrix(x, ref, "euclidean", max_cells = 1),
    expected
  )
  expect_identical(nearest_distance_matrix(x[0], ref, "euclidean"), numeric())
})

test_that("nearest_distance() matches the distance matrix path", {
  x <- sf::st_sfc(
    square_polygon(1),
    sf::st_point(c(5, 0)),
    sf::st_polygon(),
    sf::st_point(c(0, 9))
  )
  ref <- sf::st_sfc(sf::st_point(c(3, 0)), square_polygon(1) + c(7, 0))

  expect_identical(nearest_distance(x, ref, "euclidean"), c(2, 2, NA, sqrt(90)))
  expect_identical(nearest_distance(x[0], ref, "euclidean"), numeric())
  expect_identical(
    nearest_distance(x[3], ref, "euclidean"),
    NA_real_
  )

  points <- c(
    planar_points(cbind(c(1, 5), c(2, 6))),
    sf::st_sfc(sf::st_point(), crs = 3857),
    planar_points(cbind(c(9, 2), c(10, 2)))
  )
  ref_points <- planar_points(cbind(c(0, 4, 9), c(0, 4, 9)))
  expect_identical(
    nearest_distance(points, ref_points, "euclidean"),
    nearest_distance_matrix(points, ref_points, "euclidean")
  )
})

test_that("nearest_distance() matches the distance matrix path for longitude and latitude", {
  set.seed(1)
  lonlat <- \(n) planar_points(cbind(runif(n, -10, 10), runif(n, 40, 60)), 4326)
  x <- lonlat(30)
  ref <- lonlat(8)

  expect_equal(
    nearest_distance(x, ref, "haversine"),
    nearest_distance_matrix(x, ref, "haversine"),
    tolerance = 1e-9
  )
})

test_that("uses_nearest_feature() only covers what sf supports", {
  old_s2 <- suppressMessages(sf::sf_use_s2(TRUE))
  withr::defer(suppressMessages(sf::sf_use_s2(old_s2)))
  expect_identical(uses_nearest_feature("euclidean", "min_edge"), TRUE)
  expect_identical(uses_nearest_feature("euclidean", "centroid"), TRUE)
  expect_identical(uses_nearest_feature("haversine", "min_edge"), TRUE)
  expect_identical(uses_nearest_feature("manhattan", "min_edge"), FALSE)
  expect_identical(uses_nearest_feature("euclidean", "hausdorff"), FALSE)

  suppressMessages(sf::sf_use_s2(FALSE))
  expect_identical(uses_nearest_feature("haversine", "min_edge"), FALSE)
  expect_identical(uses_nearest_feature("euclidean", "min_edge"), TRUE)
})

test_that("nearest_distance() uses the haversine distance without s2", {
  old_s2 <- suppressMessages(sf::sf_use_s2(FALSE))
  withr::defer(suppressMessages(sf::sf_use_s2(old_s2)))
  x <- planar_points(cbind(c(0, 10, 100), c(0, 10, 0)), 4326)
  ref <- planar_points(cbind(c(0, 90), c(1, 0)), 4326)

  expect_identical(
    nearest_distance(x, ref, "haversine"),
    nearest_distance_matrix(x, ref, "haversine")
  )
  expect_equal(
    nearest_distance(x, ref, "haversine")[1],
    haversine_distance(0, 0, 0, 1),
    tolerance = 1e-9
  )
})

test_that("nearest_distance() falls back for manhattan and hausdorff", {
  x <- planar_points(cbind(c(1, 5, 9), c(2, 6, 10)))
  ref <- planar_points(cbind(c(0, 4), c(0, 4)))

  expect_identical(nearest_distance(x, ref, "manhattan"), c(3, 3, 11))

  xs <- sf::st_sfc(square_polygon(1), sf::st_point(c(5, 0)))
  refs <- sf::st_sfc(sf::st_point(c(3, 0)), square_polygon(1) + c(7, 0))
  expect_identical(
    nearest_distance(xs, refs, "euclidean", "hausdorff"),
    nearest_distance_matrix(xs, refs, "euclidean", "hausdorff")
  )
})

test_that("matrix_columns() splits a matrix into a named list of columns", {
  m <- matrix(1:6, ncol = 2)
  expect_identical(matrix_columns(m, c("a", "b")), list(a = 1:3, b = 4:6))
  expect_identical(matrix_columns(m[, 1, drop = FALSE], "a"), list(a = 1:3))
})
