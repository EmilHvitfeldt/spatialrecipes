test_that("points are rotated around the center of the training data", {
  data <- geometry_data(
    planar_points(cbind(c(10, 20, 30), c(100, 100, 100)), crs = 3857)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = c(0, 90)) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("y", "geometry_x_0", "geometry_y_0", "geometry_x_90", "geometry_y_90")
  )
  expect_identical(res$geometry_x_0, c(-10, 0, 10))
  expect_identical(res$geometry_y_0, c(0, 0, 0))
  expect_equal(res$geometry_x_90, c(0, 0, 0), tolerance = 1e-12)
  expect_equal(res$geometry_y_90, c(10, 0, -10), tolerance = 1e-12)
})

test_that("rotation preserves distances", {
  xy <- cbind(c(0, 3, 10, -4), c(0, 4, 2, 7))
  data <- geometry_data(planar_points(xy))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = 37) |>
    prep() |>
    bake(new_data = NULL)

  original <- dist(xy)
  rotated <- dist(cbind(res$geometry_x_37, res$geometry_y_37))
  expect_equal(c(rotated), c(original), tolerance = 1e-12)
})

test_that("center is recorded in prep() and reused in bake()", {
  data <- geometry_data(planar_points(cbind(c(0, 10), c(0, 20))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = 0) |>
    prep()

  expect_identical(rec$steps[[1]]$center, list(geometry = c(5, 10)))

  new_data <- geometry_data(planar_points(cbind(5, 10)))
  res <- bake(rec, new_data = new_data)
  expect_identical(res$geometry_x_0, 0)
  expect_identical(res$geometry_y_0, 0)
})

test_that("crs projects the columns before rotating", {
  geometry <- ames_fixed_points()
  data <- geometry_data(geometry)
  projected <- geometry_data(sf::st_transform(geometry, 26915))
  expected <- recipe(y ~ ., data = projected) |>
    step_spatial_rotate(geometry) |>
    prep() |>
    bake(new_data = NULL)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, crs = 26915) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(res, expected, tolerance = 1e-9)
})

test_that("a column with a different projected CRS is projected to crs", {
  data <- geometry_data(sf::st_transform(ames_fixed_points(), 3857))
  expected <- recipe(y ~ ., data = geometry_data(ames_fixed_points())) |>
    step_spatial_rotate(geometry, crs = 26915) |>
    prep() |>
    bake(new_data = NULL)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, crs = 26915) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(res, expected, tolerance = 1e-6)
})

test_that("a column without a CRS is rotated as is", {
  data <- geometry_data(planar_points(cbind(c(0, 2), c(0, 0)), sf::NA_crs_))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = 0) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_x_0, c(-1, 1))
})

test_that("names sets the suffixes", {
  data <- geometry_data(planar_points(cbind(3, 4)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = 45, names = c("a", "b")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_a_45", "geometry_b_45"))
})

test_that("angles are written in fixed notation in the names", {
  data <- geometry_data(planar_points(cbind(3, 4)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = c(-30, 1 / 3, 1e5)) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "geometry_x_neg30",
      "geometry_y_neg30",
      "geometry_x_0.333333",
      "geometry_y_0.333333",
      "geometry_x_100000",
      "geometry_y_100000"
    )
  )
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(a, b, angles = c(10, 20)) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "a_x_10",
      "a_y_10",
      "a_x_20",
      "a_y_20",
      "b_x_10",
      "b_y_10",
      "b_x_20",
      "b_y_20"
    ),
    ignore.order = TRUE
  )
})

test_that("empty points give NA", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4)), sf::st_point(), crs = 3857)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = 30) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$geometry_x_30), c(FALSE, TRUE))
  expect_identical(is.na(res$geometry_y_30), c(FALSE, TRUE))
})

test_that("works after step_sfc_point() on new data", {
  skip_if_not_installed("modeldata")
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_rotate(all_geometry_predictors(), crs = 26915) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_named(
    res,
    c(
      "Sale_Price",
      "geometry_x_30",
      "geometry_y_30",
      "geometry_x_60",
      "geometry_y_60"
    )
  )
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_x_30))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(3, 4)))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = 45, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_x_45", "geometry_y_45"))
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, crs = 26915) |>
    prep()

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)

  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("invalid angles error", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(rec, geometry, angles = "a"))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(rec, geometry, angles = c(10, 10)))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(rec, geometry, angles = numeric()))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(rec, geometry, angles = NA_real_))
  )
})

test_that("invalid names error", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(rec, geometry, names = "x"))
  )
})

test_that("invalid crs errors", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(rec, geometry, crs = "nonsense"))
  )
})

test_that("tidy() on an untrained step with an invalid crs doesn't error", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_rotate(geometry, crs = "nonsense")

  expect_identical(tidy(rec, number = 1)$crs, c("nonsense", "nonsense"))
})

test_that("longitude and latitude errors", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2), 4326)))

  expect_snapshot(error = TRUE, prep(step_spatial_rotate(rec, geometry)))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    prep(step_spatial_rotate(rec, geometry, crs = 4326))
  )
})

test_that("crs on a column without a CRS errors", {
  rec <- recipe(
    y ~ .,
    data = geometry_data(planar_points(cbind(1, 2), sf::NA_crs_))
  )

  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    prep(step_spatial_rotate(rec, geometry, crs = 26915))
  )
})

test_that("non-point and non-geometry columns error", {
  polygon <- sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 3857
  )

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_rotate(
      recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry) |>
    prep()

  new_data <- geometry_data(planar_points(cbind(1, 2), crs = 26915))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    bake(rec, new_data = new_data)
  )
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  data$geometry_x_30 <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("points that can't be transformed warn and give NA", {
  data <- geometry_data(
    sf::st_sfc(
      sf::st_point(c(1e7, 1e7)),
      sf::st_point(c(0, 0)),
      crs = "+proj=ortho +lat_0=0 +lon_0=0"
    )
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = 30, crs = 3857)

  expect_snapshot(res <- bake(prep(rec), new_data = NULL))
  expect_identical(is.na(res$geometry_x_30), c(TRUE, FALSE))
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("print() formats each angle on its own", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry, angles = c(30, 60.5))

  expect_snapshot(print(rec))
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(id = "id")

  expect <- tibble::tibble(
    terms = character(),
    angle = numeric(),
    crs = character(),
    id = character()
  )
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(
      all_geometry_predictors(),
      angles = c(10, 20),
      crs = 26915,
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = rep("all_geometry_predictors()", 2),
      angle = c(10, 20),
      crs = "EPSG:26915",
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = rep("geometry", 2),
      angle = c(10, 20),
      crs = "EPSG:26915",
      id = "id"
    )
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(3, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_rotate(geometry) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
