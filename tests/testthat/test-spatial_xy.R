test_that("coordinates are extracted in the CRS of the column", {
  data <- geometry_data(planar_points(cbind(c(3, 10, -6), c(4, 10, 8))))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(all_geometry_predictors()) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_x", "geometry_y"))
  expect_identical(res$geometry_x, c(3, 10, -6))
  expect_identical(res$geometry_y, c(4, 10, 8))
})

test_that("missing CRS works without a target crs", {
  data <- geometry_data(planar_points(cbind(3, 4), crs = sf::NA_crs_))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_x, 3)
  expect_identical(res$geometry_y, 4)
})

test_that("crs projects before extracting", {
  data <- geometry_data(ames_fixed_points())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry, crs = 26915) |>
    prep() |>
    bake(new_data = NULL)

  expected <- sf::st_coordinates(sf::st_transform(ames_fixed_points(), 26915))
  expect_identical(res$geometry_x, unname(expected[, 1]))
  expect_identical(res$geometry_y, unname(expected[, 2]))
})

test_that("columns already in the target CRS are not transformed", {
  data <- geometry_data(planar_points(cbind(3, 4), crs = 3857))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry, crs = 3857) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_x, 3)
  expect_identical(res$geometry_y, 4)
})

test_that("names sets the suffixes", {
  data <- geometry_data(planar_points(cbind(3, 4)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry, names = c("east", "north")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_east", "geometry_north"))
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(a, b) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("y", "a_x", "a_y", "b_x", "b_y"),
    ignore.order = TRUE
  )
  expect_identical(res$a_y, c(4, 5))
  expect_identical(res$b_x, c(0, 1))
})

test_that("empty points give NA", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4)), sf::st_point(), crs = 3857)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_x, c(3, NA))
  expect_identical(res$geometry_y, c(4, NA))
})

test_that("Z values are ignored", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4, 5)), crs = 3857)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_x, 3)
  expect_identical(res$geometry_y, 4)
})

test_that("works after step_sfc_point() on new data", {
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_xy(all_geometry_predictors(), crs = 26915) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_named(res, c("Sale_Price", "geometry_x", "geometry_y"))
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_x))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(3, 4)))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_x", "geometry_y"))
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry, crs = 26915) |>
    prep()

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)

  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("invalid crs and names error", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(rec, geometry, crs = "nope"))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(rec, geometry, names = "x"))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(rec, geometry, names = c("x", "x")))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(rec, geometry, names = c("x", NA)))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(rec, geometry, names = 1:2))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(rec, geometry, names = c("", "y")))
  )
})

test_that("crs needs a column with a CRS", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = sf::NA_crs_))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(recipe(y ~ ., data = data), geometry, crs = 3857))
  )
})

test_that("non-point and non-geometry columns error", {
  polygon <- sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 3857
  )

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_xy(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)), x))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    prep()

  new_data <- geometry_data(planar_points(cbind(1, 2), crs = 32615))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    bake(rec, new_data = new_data)
  )
})

test_that("bake errors when a column in new data is not sfc", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    prep()

  new_data <- data
  new_data$geometry <- 1
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    bake(rec, new_data = new_data)
  )
})

test_that("prep() on a trained recipe is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    prep()

  expect_identical(
    bake(prep(rec), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  data$geometry_x <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("duplicated new column names error", {
  data <- tibble::tibble(
    a = planar_points(cbind(1, 2)),
    a_b = planar_points(cbind(3, 4))
  )
  rec <- recipe(~., data = data) |>
    step_spatial_xy(a, a_b, names = c("b_x", "x"))

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("points that can't be transformed warn and give NA", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4)), sf::st_point(), crs = 4326)
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry, crs = 26915)

  expect_snapshot(res <- bake(prep(rec), new_data = NULL))
  expect_identical(is.na(res$geometry_x), c(TRUE, TRUE))
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(id = "id")

  expect <- tibble::tibble(
    terms = character(),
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
    step_spatial_xy()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(all_geometry_predictors(), crs = 26915, id = "id")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "all_geometry_predictors()",
      crs = "EPSG:26915",
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(terms = "geometry", crs = "EPSG:26915", id = "id")
  )
})

test_that("tidy method gives NA without a target crs", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry, id = "id")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(terms = "geometry", crs = NA_character_, id = "id")
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(3, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_xy(geometry) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
