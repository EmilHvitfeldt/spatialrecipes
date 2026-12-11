test_that("longitude and latitude become unit-sphere coordinates", {
  data <- geometry_data(
    planar_points(cbind(c(0, 90, 0, 10), c(0, 0, 90, -20)), crs = 4326)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_x", "geometry_y", "geometry_z"))
  expect_equal(res$geometry_x[1:3], c(1, 0, 0), tolerance = 1e-12)
  expect_equal(res$geometry_y[1:3], c(0, 1, 0), tolerance = 1e-12)
  expect_equal(res$geometry_z[1:3], c(0, 0, 1), tolerance = 1e-12)
  radius <- sqrt(res$geometry_x^2 + res$geometry_y^2 + res$geometry_z^2)
  expect_equal(radius, rep(1, 4), tolerance = 1e-12)
})

test_that("points across the antimeridian are close", {
  data <- geometry_data(planar_points(cbind(c(179.9, -179.9), c(0, 0)), 4326))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_lt(abs(diff(res$geometry_x)), 1e-2)
  expect_lt(abs(diff(res$geometry_y)), 1e-2)
  expect_identical(res$geometry_z, c(0, 0))
})

test_that("projected columns are transformed to longitude and latitude", {
  geometry <- ames_fixed_points()
  data <- geometry_data(sf::st_transform(geometry, 26915))
  expected <- recipe(y ~ ., data = geometry_data(geometry)) |>
    step_spatial_sphere(geometry) |>
    prep() |>
    bake(new_data = NULL)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(res, expected, tolerance = 1e-9)
})

test_that("names sets the suffixes", {
  data <- geometry_data(planar_points(cbind(3, 4), crs = 4326))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry, names = c("a", "b", "c")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_a", "geometry_b", "geometry_c"))
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5), crs = 4326),
    b = planar_points(cbind(0:1, 0:1), crs = 4326)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(a, b) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("y", "a_x", "a_y", "a_z", "b_x", "b_y", "b_z"),
    ignore.order = TRUE
  )
})

test_that("empty points give NA", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4)), sf::st_point(), crs = 4326)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$geometry_x), c(FALSE, TRUE))
  expect_identical(is.na(res$geometry_y), c(FALSE, TRUE))
  expect_identical(is.na(res$geometry_z), c(FALSE, TRUE))
})

test_that("works after step_sfc_point() on new data", {
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_sphere(all_geometry_predictors()) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_named(
    res,
    c("Sale_Price", "geometry_x", "geometry_y", "geometry_z")
  )
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_x))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(3, 4), crs = 4326))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("geometry", "y", "geometry_x", "geometry_y", "geometry_z")
  )
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    prep()

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)

  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("invalid names error", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2), 4326)))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_sphere(rec, geometry, names = c("x", "y")))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_sphere(rec, geometry, names = c("x", "y", "y")))
  )
})

test_that("a column without a CRS errors", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = sf::NA_crs_))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_sphere(recipe(y ~ ., data = data), geometry))
  )
})

test_that("non-point and non-geometry columns error", {
  polygon <- sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 4326
  )

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_sphere(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_sphere(
      recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    prep()

  new_data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    bake(rec, new_data = new_data)
  )
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  data$geometry_x <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("points that can't be transformed warn and give NA", {
  data <- geometry_data(
    sf::st_sfc(
      sf::st_point(c(1e7, 1e7)),
      crs = "+proj=ortho +lat_0=0 +lon_0=0"
    )
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry)

  expect_snapshot(res <- bake(prep(rec), new_data = NULL))
  expect_identical(res$geometry_x, NA_real_)
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(id = "id")

  expect <- tibble::tibble(terms = character(), id = character())
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(all_geometry_predictors(), id = "id")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(terms = "all_geometry_predictors()", id = "id")
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(terms = "geometry", id = "id")
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(3, 4)), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_sphere(geometry) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
