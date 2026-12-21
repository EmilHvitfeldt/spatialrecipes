test_that("shape descriptors are computed per geometry type", {
  data <- geometry_data(shape_geometries())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "geometry_polsby_popper",
      "geometry_reock",
      "geometry_schwartzberg",
      "geometry_elongation",
      "geometry_orientation",
      "geometry_sinuosity"
    )
  )
  expect_equal(
    res$geometry_polsby_popper,
    c(pi / 4, 0.16 * pi, 0.16 * pi, NA, NA, NA, NA),
    tolerance = 1e-12
  )
  expect_equal(
    res$geometry_schwartzberg,
    sqrt(res$geometry_polsby_popper),
    tolerance = 1e-12
  )
  expect_equal(
    res$geometry_reock,
    c(2 / pi, 4 / (pi * 17 / 4), 4 / (pi * 17 / 4), NA, NA, NA, NA),
    tolerance = 1e-12
  )
  expect_identical(res$geometry_elongation, c(0, 0.75, 0.75, NA, NA, NA, NA))
  expect_identical(
    res$geometry_orientation[2:7],
    c(90, 0, NA, NA, NA, NA)
  )
  expect_identical(res$geometry_sinuosity, c(NA, NA, NA, 1, 1.4, NA, NA))
})

test_that("reock uses the smallest enclosing circle", {
  triangle <- \(...) sf::st_polygon(list(rbind(..., ..1)))
  data <- geometry_data(
    sf::st_sfc(
      triangle(c(0, 0), c(4, 0), c(0, 3)),
      triangle(c(0, 0), c(2, 0), c(1, sqrt(3))),
      triangle(c(0, 0), c(10, 0), c(5, 1)),
      crs = 3857
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = "reock") |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(
    res$geometry_reock,
    c(6 / (pi * 2.5^2), sqrt(3) / (pi * 4 / 3), 5 / (pi * 25)),
    tolerance = 1e-12
  )
})

test_that("reock handles degenerate polygons, multipolygons and non-polygons", {
  triangle <- \(...) sf::st_polygon(list(rbind(..., ..1)))
  data <- geometry_data(
    sf::st_sfc(
      triangle(c(0, 0), c(1e-9, 0), c(0, 1e-9)),
      triangle(c(0, 0), c(4, 0), c(0, 3)),
      sf::st_multipolygon(list(
        list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 1), c(0, 0))),
        list(rbind(c(5, 0), c(6, 0), c(6, 1), c(5, 1), c(5, 0)))
      )),
      sf::st_point(c(1, 1)),
      sf::st_polygon(),
      crs = 3857
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = "reock") |>
    prep() |>
    bake(new_data = NULL)

  circle <- pi * (sqrt(37) / 2)^2
  expect_identical(
    is.na(res$geometry_reock),
    c(FALSE, FALSE, FALSE, TRUE, TRUE)
  )
  expect_equal(res$geometry_reock[2], 6 / (pi * 2.5^2), tolerance = 1e-8)
  expect_equal(res$geometry_reock[3], 2 / circle, tolerance = 1e-8)
  expect_equal(res$geometry_reock[1], 1 / pi, tolerance = 1e-6)
})

test_that("shape descriptors are plain numerics", {
  data <- geometry_data(shape_geometries())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_all_true(vapply(res[-1], is.numeric, logical(1)))
  expect_all_false(vapply(res[-1], inherits, logical(1), what = "units"))
})

test_that("shape selects and orders the new columns", {
  data <- geometry_data(shape_geometries())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = c("sinuosity", "elongation")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_sinuosity", "geometry_elongation"))
})

test_that("orientation is the bearing of the long side of the rectangle", {
  angles <- c(0, 30, 90, 135, 179)
  data <- geometry_data(
    sf::st_sfc(lapply(angles, tilted_rectangle), crs = 3857)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = c("orientation", "elongation")) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(res$geometry_orientation, angles, tolerance = 1e-9)
  expect_equal(res$geometry_elongation, rep(0.75, 5), tolerance = 1e-9)
})

test_that("orientation wraps at 180 degrees", {
  data <- geometry_data(
    sf::st_sfc(tilted_rectangle(10), tilted_rectangle(190), crs = 3857)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = "orientation") |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(res$geometry_orientation, c(10, 10), tolerance = 1e-9)
})

test_that("output = 'sincos' encodes the doubled orientation angle", {
  data <- geometry_data(
    sf::st_sfc(
      tilted_rectangle(0),
      tilted_rectangle(180),
      tilted_rectangle(45),
      crs = 3857
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(
      geometry,
      metrics = c("elongation", "orientation", "sinuosity"),
      output = "sincos"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "geometry_elongation",
      "geometry_orientation_sin",
      "geometry_orientation_cos",
      "geometry_sinuosity"
    )
  )
  expect_equal(res$geometry_orientation_sin, c(0, 0, 1), tolerance = 1e-9)
  expect_equal(res$geometry_orientation_cos, c(1, 1, 0), tolerance = 1e-9)
})

test_that("output is ignored without the orientation metric", {
  data <- geometry_data(shape_geometries())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = "sinuosity", output = "sincos") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_sinuosity"))
})

test_that("multipolygons and polygons with holes use all parts", {
  hole <- rbind(c(1, 1), c(2, 1), c(2, 2), c(1, 2), c(1, 1))
  data <- geometry_data(
    sf::st_sfc(
      sf::st_polygon(list(square_polygon(4)[[1]], hole)),
      sf::st_multipolygon(list(
        square_polygon(1),
        sf::st_polygon(list(rbind(
          c(3, 0),
          c(4, 0),
          c(4, 1),
          c(3, 1),
          c(3, 0)
        )))
      )),
      crs = 3857
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(
      geometry,
      metrics = c("polsby_popper", "elongation")
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(
    res$geometry_polsby_popper,
    c(4 * pi * 15 / 20^2, 4 * pi * 2 / 8^2),
    tolerance = 1e-12
  )
  expect_identical(res$geometry_elongation, c(0, 0.75))
})

test_that("sinuosity is NA for closed lines and multilinestrings", {
  data <- geometry_data(
    sf::st_sfc(
      sf::st_linestring(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0))),
      sf::st_multilinestring(list(
        rbind(c(0, 0), c(0, 1)),
        rbind(c(0, 0), c(1, 0))
      )),
      sf::st_linestring(rbind(c(0, 0), c(2, 0))),
      crs = 3857
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = "sinuosity") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_sinuosity, c(NA, NA, 1))
})

test_that("polygons without area have no rectangle", {
  data <- geometry_data(
    sf::st_sfc(
      sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(2, 0), c(0, 0)))),
      crs = 3857
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(
    unlist(res[-1], use.names = FALSE),
    c(0, 0, 0, NA, NA, NA)
  )
})

test_that("a column without a CRS is described as is", {
  data <- geometry_data(
    sf::st_sfc(
      rectangle_polygon(4, 1),
      sf::st_linestring(rbind(c(0, 0), c(3, 0), c(3, 4)))
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(
      geometry,
      metrics = c("elongation", "sinuosity")
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_elongation, c(0.75, NA))
  expect_identical(res$geometry_sinuosity, c(NA, 1.4))
})

test_that("a column with only inapplicable geometries gives NA", {
  data <- geometry_data(planar_points(cbind(1:2, 3:4)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_all_equal(unlist(res[-1]), NA_real_)
})

test_that("longitude and latitude use geodesic areas and lengths", {
  data <- geometry_data(
    sf::st_sfc(
      square_polygon(1),
      sf::st_linestring(rbind(c(0, 0), c(1, 0), c(1, 1))),
      crs = 4326
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(
      geometry,
      metrics = c("polsby_popper", "schwartzberg", "sinuosity")
    ) |>
    prep() |>
    bake(new_data = NULL)

  area <- as.numeric(sf::st_area(data$geometry[1]))
  perimeter <- as.numeric(sf::st_length(sf::st_boundary(data$geometry[1])))
  expect_identical(
    res$geometry_polsby_popper[1],
    4 * pi * area / perimeter^2
  )
  expect_gt(res$geometry_sinuosity[2], 1)
  expect_lt(res$geometry_sinuosity[2], 2)
})

test_that("planar metrics error on longitude and latitude", {
  rec <- recipe(
    y ~ .,
    data = geometry_data(sf::st_sfc(square_polygon(1), crs = 4326))
  )

  expect_snapshot(error = TRUE, prep(step_spatial_shape(rec, geometry)))
  expect_error(
    prep(step_spatial_shape(rec, geometry, metrics = "reock")),
    class = "spatialrecipes_crs_longlat"
  )
  expect_no_error(
    prep(step_spatial_shape(rec, geometry, metrics = "polsby_popper"))
  )
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = sf::st_sfc(square_polygon(1), square_polygon(2), crs = 3857),
    b = sf::st_sfc(
      rectangle_polygon(4, 1),
      rectangle_polygon(1, 4),
      crs = 3857
    )
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(a, b, metrics = "elongation") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_elongation", "b_elongation"))
  expect_identical(res$a_elongation, c(0, 0))
  expect_identical(res$b_elongation, c(0.75, 0.75))
})

test_that("works on new data and after serialization", {
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry, metrics = c("elongation", "sinuosity")) |>
    prep()

  new_data <- geometry_data(sf::st_sfc(rectangle_polygon(2, 1), crs = 3857))
  expect_identical(bake(rec, new_data = new_data)$geometry_elongation, 0.5)

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)
  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("works after step_spatial_reproject()", {
  polygon <- sf::st_sfc(square_polygon(1), crs = 4326)
  data <- geometry_data(polygon)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_reproject(geometry, crs = 6933) |>
    step_spatial_shape(geometry, metrics = c("reock", "elongation")) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(names(res), c("y", "geometry_reock", "geometry_elongation"))
  expect_gt(res$geometry_reock, 0.5)
})

test_that("keep_original_cols works", {
  data <- geometry_data(shape_geometries())
  res <- recipe(y ~ ., data = data) |>
    step_spatial_shape(
      geometry,
      metrics = "elongation",
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_elongation"))
})

test_that("invalid metrics and output error", {
  rec <- recipe(y ~ ., data = geometry_data(shape_geometries()))

  expect_snapshot(
    error = TRUE,
    step_spatial_shape(rec, geometry, metrics = "volume")
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_shape(rec, geometry, metrics = c("reock", "reock")))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_shape(rec, geometry, metrics = character()))
  )
  expect_snapshot(
    error = TRUE,
    step_spatial_shape(rec, geometry, output = "radians")
  )
})

test_that("non-geometry columns error", {
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_shape(
      recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(shape_geometries(3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry) |>
    prep()

  expect_error(
    bake(rec, new_data = geometry_data(shape_geometries(26915))),
    class = "spatialrecipes_crs_mismatch"
  )
})

test_that("name collision errors", {
  data <- geometry_data(shape_geometries())
  data$geometry_elongation <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("required_pkgs() includes sf", {
  rec <- recipe(y ~ ., data = geometry_data(shape_geometries())) |>
    step_spatial_shape(geometry)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("print() lists the metrics", {
  rec <- recipe(y ~ ., data = geometry_data(shape_geometries())) |>
    step_spatial_shape(geometry, metrics = c("reock", "sinuosity"))

  expect_snapshot(print(rec))
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(id = "id")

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
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(
      all_geometry_predictors(),
      metrics = c("elongation", "sinuosity"),
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = rep("all_geometry_predictors()", 2),
      metric = c("elongation", "sinuosity"),
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = rep("geometry", 2),
      metric = c("elongation", "sinuosity"),
      id = "id"
    )
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(shape_geometries())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_shape(geometry) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
