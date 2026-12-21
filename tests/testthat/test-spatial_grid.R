test_that("s2 cells are factors with the cells seen in prep() as levels", {
  data <- geometry_data(grid_points())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry, type = "s2", resolution = 10) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_s2_10"))
  expect_s3_class(res$geometry_s2_10, "factor")
  expect_identical(
    as.character(res$geometry_s2_10),
    c("87ee71", "87ee71", "87ee29", "47e671", NA, NA)
  )
  expect_identical(levels(res$geometry_s2_10), c("47e671", "87ee29", "87ee71"))
})

test_that("geohash cells are factors with the cells seen in prep() as levels", {
  skip_if_not_installed("geohashTools")
  data <- geometry_data(grid_points())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry, type = "geohash", resolution = 5) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_geohash_5"))
  expect_identical(
    as.character(res$geometry_geohash_5),
    c("9zmrh", "9zmrh", "9zt9z", "u09tv", NA, NA)
  )
  expect_identical(levels(res$geometry_geohash_5), c("9zmrh", "9zt9z", "u09tv"))
})

test_that("a higher resolution gives smaller cells", {
  data <- geometry_data(grid_points()[1:2])
  cells <- function(resolution) {
    recipe(y ~ ., data = data) |>
      step_spatial_grid(geometry, resolution = resolution) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_length(levels(cells(8)$geometry_s2_8), 1)
  expect_length(levels(cells(20)$geometry_s2_20), 2)
})

test_that("the default resolution depends on the type", {
  skip_if_not_installed("geohashTools")
  data <- geometry_data(grid_points())
  prepped <- function(type) {
    recipe(y ~ ., data = data) |>
      step_spatial_grid(geometry, type = type) |>
      prep()
  }

  expect_identical(prepped("s2")$steps[[1]]$resolution, 10L)
  expect_identical(prepped("geohash")$steps[[1]]$resolution, 5L)
})

test_that("cells unseen in prep() are NA in bake()", {
  data <- geometry_data(grid_points()[1:2])
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry) |>
    prep()

  res <- bake(rec, new_data = geometry_data(grid_points()[c(2, 3, 4)]))

  expect_identical(levels(res$geometry_s2_10), "87ee71")
  expect_identical(as.character(res$geometry_s2_10), c("87ee71", NA, NA))
})

test_that("other CRSs are transformed to longitude and latitude", {
  skip_if_not_installed("geohashTools")
  points <- grid_points()[1:4]
  projected <- sf::st_transform(points, 3857)

  cells <- function(geometry, type) {
    recipe(y ~ ., data = geometry_data(geometry)) |>
      step_spatial_grid(geometry, type = type, resolution = 6) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(
    cells(projected, "s2")$geometry_s2_6,
    cells(points, "s2")$geometry_s2_6
  )
  expect_identical(
    cells(projected, "geohash")$geometry_geohash_6,
    cells(points, "geohash")$geometry_geohash_6
  )
})

test_that("geographic CRSs are used as they are", {
  point <- sf::st_point(c(-93.65, 42.03))
  cells <- function(crs) {
    recipe(y ~ ., data = geometry_data(sf::st_sfc(point, crs = crs))) |>
      step_spatial_grid(geometry, resolution = 20) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(cells(4230)$geometry_s2_20, cells(4326)$geometry_s2_20)
})

test_that("points that can't be transformed warn and give NA", {
  geometry <- sf::st_sfc(
    sf::st_point(c(1e9, 1e9)),
    sf::st_point(c(500000, 4650000)),
    crs = 26915
  )
  rec <- recipe(y ~ ., data = geometry_data(geometry)) |>
    step_spatial_grid(geometry, resolution = 8)

  expect_snapshot(rec_prepped <- prep(rec))
  expect_warning(
    res <- bake(rec_prepped, new_data = geometry_data(geometry)),
    class = "spatialrecipes_transform_failed"
  )
  expect_identical(is.na(res$geometry_s2_8), c(TRUE, FALSE))
})

test_that("points at the poles and the antimeridian work", {
  skip_if_not_installed("geohashTools")
  data <- geometry_data(
    sf::st_sfc(
      sf::st_point(c(0, 90)),
      sf::st_point(c(180, 0)),
      sf::st_point(c(-180, -90)),
      crs = 4326
    )
  )

  for (type in c("s2", "geohash")) {
    res <- recipe(y ~ ., data = data) |>
      step_spatial_grid(geometry, type = type) |>
      prep() |>
      bake(new_data = NULL)
    expect_all_false(is.na(res[[2]]))
  }
})

test_that("longitude 180 and -180 give the same cell", {
  skip_if_not_installed("geohashTools")
  data <- geometry_data(
    sf::st_sfc(
      sf::st_point(c(180, 10)),
      sf::st_point(c(-180, 10)),
      crs = 4326
    )
  )

  for (type in c("s2", "geohash")) {
    res <- recipe(y ~ ., data = data) |>
      step_spatial_grid(geometry, type = type) |>
      prep() |>
      bake(new_data = NULL)
    expect_identical(res[[2]][1], res[[2]][2])
  }
})

test_that("a column with only missing points gives NA", {
  data <- geometry_data(sf::st_sfc(sf::st_point(), sf::st_point(), crs = 4326))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(levels(res$geometry_s2_10), character())
  expect_all_equal(as.character(res$geometry_s2_10), NA_character_)
})

test_that("multiple point columns each get their own column", {
  data <- tibble::tibble(
    y = 1:2,
    a = grid_points()[1:2],
    b = grid_points()[3:4]
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_grid(a, b) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_s2_10", "b_s2_10"))
  expect_identical(levels(res$a_s2_10), "87ee71")
  expect_identical(levels(res$b_s2_10), c("47e671", "87ee29"))
})

test_that("works on new data and after serialization", {
  rec <- recipe(y ~ ., data = geometry_data(grid_points())) |>
    step_spatial_grid(geometry) |>
    prep()

  new_data <- geometry_data(grid_points()[3])
  expect_identical(
    as.character(bake(rec, new_data = new_data)$geometry_s2_10),
    "87ee29"
  )

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)
  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("works with step_sfc_point() and step_unknown()", {
  data <- tibble::tibble(
    y = 1:3,
    lon = c(-93.65, -93.2, 2.35),
    lat = c(42.03, 42.5, 48.85)
  )

  rec <- recipe(y ~ ., data = data[1:2, ]) |>
    step_sfc_point(lon, lat, crs = 4326) |>
    step_spatial_grid(geometry) |>
    step_unknown(geometry_s2_10, new_level = "unseen") |>
    prep()
  res <- bake(rec, new_data = data)

  expect_identical(
    as.character(res$geometry_s2_10),
    c("87ee71", "87ee29", "unseen")
  )
})

test_that("keep_original_cols works", {
  data <- geometry_data(grid_points())
  res <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_s2_10"))
})

test_that("a vector resolution gives one column per resolution", {
  data <- geometry_data(grid_points())

  res <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry, resolution = c(8, 10, 6)) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_s2_8", "geometry_s2_10", "geometry_s2_6"))
  expect_identical(
    as.character(res$geometry_s2_10),
    c("87ee71", "87ee71", "87ee29", "47e671", NA, NA)
  )
  expect_identical(levels(res$geometry_s2_8), c("47e67", "87ee3", "87ee7"))
})

test_that("a vector resolution works for geohash", {
  skip_if_not_installed("geohashTools")
  res <- recipe(y ~ ., data = geometry_data(grid_points())) |>
    step_spatial_grid(geometry, type = "geohash", resolution = c(3, 5)) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_geohash_3", "geometry_geohash_5"))
  expect_identical(levels(res$geometry_geohash_3), c("9zm", "9zt", "u09"))
})

test_that("coarser cells are the parents of finer cells", {
  skip_if_not_installed("geohashTools")
  data <- geometry_data(grid_points())

  for (type in c("s2", "geohash")) {
    res <- recipe(y ~ ., data = data) |>
      step_spatial_grid(geometry, type = type, resolution = c(4, 6)) |>
      prep() |>
      bake(new_data = NULL)
    fine <- as.character(res[[3]])
    coarse <- as.character(res[[2]])
    pairs <- unique(data.frame(fine, coarse)[!is.na(fine), ])
    expect_identical(anyDuplicated(pairs$fine), 0L)
  }
})

test_that("a vector resolution works with multiple columns and keep_original_cols", {
  data <- tibble::tibble(
    y = 1:2,
    a = grid_points()[1:2],
    b = grid_points()[3:4]
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_grid(a, b, resolution = c(6, 8), keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("a", "b", "y", "a_s2_6", "a_s2_8", "b_s2_6", "b_s2_8")
  )
})

test_that("unseen cells are NA for every resolution", {
  rec <- recipe(y ~ ., data = geometry_data(grid_points()[1:2])) |>
    step_spatial_grid(geometry, resolution = c(6, 10)) |>
    prep()

  res <- bake(rec, new_data = geometry_data(grid_points()[c(2, 3)]))

  expect_identical(as.character(res$geometry_s2_10), c("87ee71", NA))
  expect_identical(levels(res$geometry_s2_6), "87ef")
})

test_that("invalid arguments error", {
  rec <- recipe(y ~ ., data = geometry_data(grid_points()))

  expect_snapshot(error = TRUE, step_spatial_grid(rec, geometry, type = "h3"))
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(rec, geometry, resolution = 31))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(rec, geometry, resolution = 2.5))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(rec, geometry, resolution = c(5, 31)))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(rec, geometry, resolution = c(5, 5)))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(rec, geometry, resolution = c(5, NA)))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(rec, geometry, resolution = numeric()))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(rec, geometry, type = "geohash", resolution = 0))
  )
})

test_that("non-point and non-geometry columns error", {
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(
      recipe(y ~ ., data = geometry_data(shape_geometries(4326))),
      geometry
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_grid(
      recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x
    ))
  )
})

test_that("a column without a CRS errors", {
  rec <- recipe(y ~ ., data = geometry_data(grid_points(sf::NA_crs_)))

  expect_error(
    prep(step_spatial_grid(rec, geometry)),
    class = "spatialrecipes_crs_missing"
  )
})

test_that("bake errors when the CRS of new data differs", {
  rec <- recipe(y ~ ., data = geometry_data(grid_points())) |>
    step_spatial_grid(geometry) |>
    prep()

  expect_error(
    bake(rec, new_data = geometry_data(grid_points(3857))),
    class = "spatialrecipes_crs_mismatch"
  )
})

test_that("name collision errors", {
  data <- geometry_data(grid_points())
  data$geometry_s2_10 <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("required_pkgs() includes the backend", {
  rec <- recipe(y ~ ., data = geometry_data(grid_points()))

  expect_identical(
    required_pkgs(step_spatial_grid(rec, geometry)$steps[[1]]),
    c("spatialrecipes", "sf", "s2")
  )
  expect_identical(
    required_pkgs(step_spatial_grid(rec, geometry, type = "geohash")$steps[[
      1
    ]]),
    c("spatialrecipes", "sf", "geohashTools")
  )
})

test_that("print() shows the type and resolution", {
  skip_if_not_installed("tune")
  rec <- recipe(y ~ ., data = geometry_data(grid_points()))

  expect_snapshot(print(step_spatial_grid(rec, geometry, resolution = 8)))
  expect_snapshot(print(step_spatial_grid(rec, geometry, type = "geohash")))
  expect_snapshot(print(step_spatial_grid(rec, geometry, resolution = c(5, 7))))
  expect_snapshot(print(step_spatial_grid(
    rec,
    geometry,
    resolution = tune::tune()
  )))
})

test_that("tidy() reports the resolved resolution", {
  skip_if_not_installed("tune")
  rec <- recipe(y ~ ., data = geometry_data(grid_points())) |>
    step_spatial_grid(geometry, id = "id")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "geometry",
      type = "s2",
      resolution = 10L,
      id = "id"
    )
  )
  expect_identical(
    tidy(
      step_spatial_grid(
        recipe(y ~ ., data = geometry_data(grid_points())),
        geometry,
        resolution = tune::tune(),
        id = "id"
      ),
      number = 1
    )$resolution,
    NA_integer_
  )
})

test_that("tidy() has one row per term and resolution", {
  rec <- recipe(y ~ ., data = geometry_data(grid_points())) |>
    step_spatial_grid(geometry, resolution = c(5, 7), id = "id")

  expected <- tibble::tibble(
    terms = "geometry",
    type = "s2",
    resolution = c(5L, 7L),
    id = "id"
  )
  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("tunable() has no parameters for a vector resolution", {
  skip_if_not_installed("dials")
  rec <- recipe(y ~ ., data = geometry_data(grid_points()))
  step <- step_spatial_grid(rec, geometry, resolution = c(5, 7))$steps[[1]]

  expect_identical(nrow(tunable(step)), 0L)
})

test_that("tunable() exposes resolution with a range suited to the type", {
  skip_if_not_installed("dials")
  rec <- recipe(y ~ ., data = geometry_data(grid_points()))
  tunable_info <- function(type) {
    step <- step_spatial_grid(rec, geometry, type = type)$steps[[1]]
    tunable(step)
  }

  s2 <- tunable_info("s2")
  expect_identical(s2$name, "resolution")
  expect_identical(s2$call_info[[1]]$range, c(4L, 20L))
  expect_identical(tunable_info("geohash")$call_info[[1]]$range, c(3L, 9L))
})

test_that("grid_resolution() is an integer parameter", {
  skip_if_not_installed("dials")
  param <- grid_resolution()

  expect_s3_class(param, "quant_param")
  expect_identical(param$type, "integer")
  expect_identical(dials::range_get(param), list(lower = 4L, upper = 14L))
  expect_identical(
    nrow(dials::grid_regular(grid_resolution(c(1L, 5L)), levels = 5)),
    5L
  )
})

test_that("resolution can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  rec <- recipe(y ~ ., data = geometry_data(grid_points())) |>
    step_spatial_grid(geometry, resolution = tune::tune())

  params <- tune::tunable(rec)
  expect_identical(params$name, "resolution")
  expect_identical(params$component, "step_spatial_grid")
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(grid_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(grid_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid(id = "id")

  expect <- tibble::tibble(
    terms = character(),
    type = character(),
    resolution = integer(),
    id = character()
  )
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  data <- geometry_data(grid_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(grid_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(grid_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(grid_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_grid(geometry) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
