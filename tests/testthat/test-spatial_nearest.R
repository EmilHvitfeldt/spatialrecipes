test_that("nearest distance and id are computed in CRS units", {
  data <- geometry_data(planar_points(cbind(c(3, 10, -6), c(4, 10, 8))))
  ref <- planar_points(cbind(c(0, 10), c(0, 9)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      all_geometry_predictors(),
      ref = ref,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("y", "geometry_nearest_dist", "geometry_nearest_id"))
  expect_identical(res$geometry_nearest_dist, c(5, 1, 10))
  expect_identical(res$geometry_nearest_id, c(1L, 2L, 1L))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(geometry, ref = ref, metric = "manhattan") |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_nearest_dist, c(7, 1, 14))
})

test_that("missing CRS works for planar metrics", {
  data <- geometry_data(planar_points(cbind(3, 4), crs = sf::NA_crs_))
  ref <- planar_points(cbind(0, 0), crs = sf::NA_crs_)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(geometry, ref = ref, metric = "euclidean") |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_nearest_dist, 5)
})

test_that("haversine is the default metric and matches a known value", {
  data <- geometry_data(planar_points(cbind(1, 0), crs = 4326))
  ref <- planar_points(cbind(c(0, 5), c(0, 0)), crs = 4326)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(geometry, ref = ref) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(
    res$geometry_nearest_dist,
    6371008.8 * pi / 180,
    tolerance = 1e-12
  )
  expect_identical(res$geometry_nearest_id, 1L)
})

test_that("results match the minimum of step_spatial_distance()", {
  split <- ames_reference_split()
  data <- split$data[1:50, c("Sale_Price", "Longitude", "Latitude")]
  ref <- sf::st_geometry(split$reference)

  base <- recipe(Sale_Price ~ ., data = data) |>
    step_sfc_point(lon = Longitude, lat = Latitude)
  all_dist <- base |>
    step_spatial_distance(all_geometry_predictors(), ref = ref) |>
    prep() |>
    bake(new_data = NULL)
  all_dist <- as.matrix(all_dist[, -1])
  res <- base |>
    step_spatial_nearest(all_geometry_predictors(), ref = ref) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_nearest_dist, apply(all_dist, 1, min))
  expect_identical(res$geometry_nearest_id, apply(all_dist, 1, which.min))
})

test_that("ties go to the first reference point", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_points(cbind(c(1, -1, 0), c(0, 0, 5)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(geometry, ref = ref, metric = "euclidean") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_nearest_id, 1L)
})

test_that("ref can be an sf object", {
  ref <- ames_reference_split()$reference
  data <- geometry_data(ames_fixed_points())

  bake_with <- function(ref) {
    recipe(y ~ ., data = data) |>
      step_spatial_nearest(geometry, ref = ref) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(bake_with(ref), bake_with(sf::st_geometry(ref)))
})

test_that("ref is transformed to the CRS of the column", {
  data <- geometry_data(ames_fixed_points())
  ref <- ames_reference_split()$reference

  bake_with <- function(ref) {
    recipe(y ~ ., data = data) |>
      step_spatial_nearest(geometry, ref = ref) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_equal(
    bake_with(sf::st_transform(ref, 3857)),
    bake_with(ref),
    tolerance = 1e-6
  )
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "a_nearest_dist",
      "a_nearest_id",
      "b_nearest_dist",
      "b_nearest_id"
    ),
    ignore.order = TRUE
  )
  expect_identical(res$b_nearest_dist, c(0, sqrt(2)))
})

test_that("empty points give NA", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4)), sf::st_point(), crs = 3857)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_nearest_dist, c(5, NA))
  expect_identical(res$geometry_nearest_id, c(1L, NA))
})

test_that("works after step_sfc_point() on new data", {
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_nearest(
      all_geometry_predictors(),
      ref = ames_fixed_points()
    ) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_named(
    res,
    c("Sale_Price", "geometry_nearest_dist", "geometry_nearest_id")
  )
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_nearest_dist))
  expect_all_true(res$geometry_nearest_id %in% 1:2)
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(3, 4)))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean",
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("geometry", "y", "geometry_nearest_dist", "geometry_nearest_id")
  )
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(geometry, ref = ames_fixed_points()) |>
    prep()

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)

  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("invalid ref errors", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))
  point <- planar_points(cbind(0, 0))
  polygon <- sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 3857
  )

  expect_snapshot(error = TRUE, step_spatial_nearest(rec, geometry))
  expect_snapshot(error = TRUE, step_spatial_nearest(rec, geometry, ref = 1))
  expect_snapshot(
    error = TRUE,
    step_spatial_nearest(rec, geometry, ref = point[0])
  )
  expect_snapshot(
    error = TRUE,
    step_spatial_nearest(rec, geometry, ref = polygon)
  )
  expect_snapshot(
    error = TRUE,
    step_spatial_nearest(rec, geometry, ref = planar_points(cbind(Inf, 0)))
  )
})

test_that("metric must match the type of CRS", {
  geographic <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  projected <- geometry_data(planar_points(cbind(1, 2), crs = 3857))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_nearest(
      recipe(y ~ ., data = geographic),
      geometry,
      ref = planar_points(cbind(0, 0), crs = 4326),
      metric = "euclidean"
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_nearest(
      recipe(y ~ ., data = projected),
      geometry,
      ref = planar_points(cbind(0, 0))
    ))
  )
})

test_that("ref and column must agree on having a CRS", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_nearest(
      rec,
      geometry,
      ref = planar_points(cbind(0, 0), crs = sf::NA_crs_),
      metric = "euclidean"
    ))
  )
})

test_that("non-point and non-geometry columns error", {
  polygon <- sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 3857
  )
  ref <- planar_points(cbind(0, 0))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_nearest(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry,
      ref = ref,
      metric = "euclidean"
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_nearest(
      recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x,
      ref = ref,
      metric = "euclidean"
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    prep()

  new_data <- geometry_data(planar_points(cbind(1, 2), crs = 32615))
  expect_error(
    bake(rec, new_data = new_data),
    class = "spatialrecipes_crs_mismatch"
  )
})

test_that("bake errors when a column in new data is not sfc", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    prep()

  new_data <- data
  new_data$geometry <- 1
  expect_error(
    bake(rec, new_data = new_data),
    class = "spatialrecipes_crs_column"
  )
})

test_that("columns with the same CRS share one stored reference", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    prep()

  expect_length(rec$steps[[1]]$ref, 1L)
})

test_that("prep() on a trained recipe is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    prep()

  expect_identical(
    bake(prep(rec), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  data$geometry_nearest_dist <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    )

  expect_snapshot(error = TRUE, prep(rec))
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(ref = planar_points(cbind(0, 0))) |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(ref = planar_points(cbind(0, 0)), id = "id")

  expect <- tibble::tibble(
    terms = character(),
    metric = character(),
    id = character()
  )
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(ref = planar_points(cbind(0, 0)))

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    )

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      all_geometry_predictors(),
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean",
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "all_geometry_predictors()",
      metric = "euclidean",
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(terms = "geometry", metric = "euclidean", id = "id")
  )
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(geometry, ref = planar_points(cbind(0, 0)))

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(3, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_nearest(
      geometry,
      ref = planar_points(cbind(0, 0)),
      metric = "euclidean"
    ) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
