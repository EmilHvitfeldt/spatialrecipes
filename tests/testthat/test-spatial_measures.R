test_that("planar measures are computed per geometry type", {
  data <- geometry_data(mixed_geometries())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "geometry_area",
      "geometry_perimeter",
      "geometry_length",
      "geometry_vertex_count"
    )
  )
  expect_identical(
    res$geometry_area,
    c(1, 15, 5, NA, NA, NA, NA, NA)
  )
  expect_identical(
    res$geometry_perimeter,
    c(4, 20, 12, NA, NA, NA, NA, NA)
  )
  expect_identical(
    res$geometry_length,
    c(NA, NA, NA, 5, 3, NA, NA, NA)
  )
  expect_identical(
    res$geometry_vertex_count,
    c(5, 10, 10, 2, 5, 1, 1, NA)
  )
})

test_that("measures are plain numerics", {
  data <- geometry_data(mixed_geometries())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_all_true(vapply(res[-1], is.numeric, logical(1)))
  expect_all_false(vapply(res[-1], inherits, logical(1), what = "units"))
})

test_that("measures selects and orders the new columns", {
  data <- geometry_data(mixed_geometries())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry, measures = c("vertex_count", "area")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_vertex_count", "geometry_area"))
})

test_that("longitude and latitude measures are geodesic", {
  polygon <- sf::st_sfc(square_polygon(1), crs = 4326)
  data <- geometry_data(polygon)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry, measures = c("area", "perimeter")) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_area, as.numeric(sf::st_area(polygon)))
  expect_identical(
    res$geometry_perimeter,
    as.numeric(sf::st_length(sf::st_boundary(polygon)))
  )
  expect_gt(res$geometry_area, 1e10)
})

test_that("longitude and latitude measures work without s2 when lwgeom is installed", {
  skip_if_not_installed("lwgeom")
  withr::local_options(sf_use_s2 = FALSE)
  suppressMessages(sf::sf_use_s2(FALSE))
  withr::defer(suppressMessages(sf::sf_use_s2(TRUE)))
  data <- geometry_data(sf::st_sfc(square_polygon(1), crs = 4326))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry, measures = "area") |>
    prep() |>
    bake(new_data = NULL)

  expect_gt(res$geometry_area, 1e10)
})

test_that("points with missing coordinates give NA vertex counts", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(NA_real_, NA_real_)), sf::st_point(c(1, 2)))
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry, measures = "vertex_count") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_vertex_count, c(NA, 1))
})

test_that("a column without a CRS is measured as is", {
  data <- geometry_data(
    sf::st_sfc(square_polygon(2), sf::st_linestring(rbind(c(0, 0), c(3, 4))))
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry, measures = c("area", "length")) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_area, c(4, NA))
  expect_identical(res$geometry_length, c(NA, 5))
})

test_that("a column with only inapplicable geometries gives NA", {
  data <- geometry_data(planar_points(cbind(1:2, 3:4)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_area, c(NA_real_, NA))
  expect_identical(res$geometry_perimeter, c(NA_real_, NA))
  expect_identical(res$geometry_length, c(NA_real_, NA))
  expect_identical(res$geometry_vertex_count, c(1, 1))
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = sf::st_sfc(square_polygon(1), square_polygon(2), crs = 3857),
    b = sf::st_sfc(square_polygon(3), square_polygon(4), crs = 3857)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(a, b, measures = "area") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_area", "b_area"))
  expect_identical(res$a_area, c(1, 4))
  expect_identical(res$b_area, c(9, 16))
})

test_that("works on new data and after serialization", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry, measures = c("area", "length")) |>
    prep()

  new_data <- geometry_data(sf::st_sfc(square_polygon(5), crs = 3857))
  expect_identical(bake(rec, new_data = new_data)$geometry_area, 25)

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)
  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("works after step_spatial_transform()", {
  polygon <- sf::st_sfc(square_polygon(1), crs = 4326)
  data <- geometry_data(polygon)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_transform(geometry, crs = 6933) |>
    step_spatial_measures(geometry, measures = "area") |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(
    res$geometry_area,
    as.numeric(sf::st_area(sf::st_transform(polygon, 6933))),
    tolerance = 1e-9
  )
})

test_that("keep_original_cols works", {
  data <- geometry_data(mixed_geometries())
  res <- recipe(y ~ ., data = data) |>
    step_spatial_measures(
      geometry,
      measures = "area",
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_area"))
})

test_that("invalid measures error", {
  rec <- recipe(y ~ ., data = geometry_data(mixed_geometries()))

  expect_snapshot(
    error = TRUE,
    step_spatial_measures(rec, geometry, measures = "volume")
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_measures(rec, geometry, measures = c("area", "area")))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_measures(rec, geometry, measures = character()))
  )
  expect_snapshot(
    error = TRUE,
    step_spatial_measures(rec, geometry, measures = 1)
  )
})

test_that("non-geometry columns error", {
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_measures(
      recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(mixed_geometries(3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry) |>
    prep()

  expect_error(
    bake(rec, new_data = geometry_data(mixed_geometries(26915))),
    class = "spatialrecipes_crs_mismatch"
  )
})

test_that("name collision errors", {
  data <- geometry_data(mixed_geometries())
  data$geometry_area <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("required_pkgs() includes sf", {
  rec <- recipe(y ~ ., data = geometry_data(mixed_geometries())) |>
    step_spatial_measures(geometry)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("print() lists the measures", {
  rec <- recipe(y ~ ., data = geometry_data(mixed_geometries())) |>
    step_spatial_measures(geometry, measures = c("area", "length"))

  expect_snapshot(print(rec))
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(id = "id")

  expect <- tibble::tibble(
    terms = character(),
    measure = character(),
    id = character()
  )
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(
      all_geometry_predictors(),
      measures = c("area", "length"),
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = rep("all_geometry_predictors()", 2),
      measure = c("area", "length"),
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = rep("geometry", 2),
      measure = c("area", "length"),
      id = "id"
    )
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(mixed_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_measures(geometry) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
