test_that("counts are computed within each radius, boundary included", {
  data <- geometry_data(planar_points(cbind(c(0, 10, 100), c(0, 0, 0))))
  ref <- planar_points(cbind(c(0, 5, 10, 20), c(0, 0, 0, 0)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      all_geometry_predictors(),
      ref = ref,
      radius = c(5, 10),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_count_5", "geometry_count_10"))
  expect_identical(res$geometry_count_5, c(1L, 1L, 0L))
  expect_identical(res$geometry_count_10, c(2L, 3L, 0L))
})

test_that("manhattan metric is used", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_points(cbind(c(1, 3), c(1, 3)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = ref,
      radius = 1.5,
      metric = "manhattan"
    ) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_count_1.5, 0L)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = ref,
      radius = 1.5,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_count_1.5, 1L)
})

test_that("missing CRS works for planar metrics", {
  data <- geometry_data(planar_points(cbind(3, 4), crs = sf::NA_crs_))
  ref <- planar_points(cbind(0, 0), crs = sf::NA_crs_)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(geometry, ref = ref, radius = 5, metric = "euclidean") |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_count_5, 1L)
})

test_that("radii smaller than the self tolerance still count", {
  data <- geometry_data(planar_points(cbind(0, 0), crs = sf::NA_crs_))
  ref <- planar_points(cbind(1.5e-7, 0), crs = sf::NA_crs_)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = ref,
      radius = 2e-7,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_count_0.0000002, 1L)
})

test_that("haversine radius is in meters", {
  data <- geometry_data(planar_points(cbind(1, 0), crs = 4326))
  ref <- planar_points(cbind(c(0, 5), c(0, 0)), crs = 4326)
  one_degree <- 6371008.8 * pi / 180

  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = ref,
      radius = c(1000, 1.01 * one_degree)
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_count_1000, 0L)
  expect_identical(res[[3]], 1L)
})

test_that("counts match step_spatial_distance()", {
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
    step_spatial_count(all_geometry_predictors(), ref = ref, radius = 2000) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(
    res$geometry_count_2000,
    as.integer(rowSums(all_dist > 0 & all_dist <= 2000))
  )
})

test_that("a row does not count itself when ref contains it", {
  points <- planar_points(cbind(c(0, 0.5, 10), c(0, 0, 0)))
  data <- geometry_data(points)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = points,
      radius = 1,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_count_1, c(1L, 1L, 0L))
})

test_that("a row does not count itself when ref is in another CRS", {
  points <- ames_fixed_points()
  projected <- sf::st_transform(points, 3857)

  bake_with <- function(data, ref, metric) {
    recipe(y ~ ., data = geometry_data(data)) |>
      step_spatial_count(geometry, ref = ref, radius = 10, metric = metric) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_all_equal(
    bake_with(projected, points, "euclidean")$geometry_count_10,
    0L
  )
  expect_all_equal(
    bake_with(points, projected, "haversine")$geometry_count_10,
    0L
  )
})

test_that("radius names are not padded", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = c(0.5, 1000),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_count_0.5", "geometry_count_1000"))
})

test_that("ref can be an sf object", {
  ref <- ames_reference_split()$reference
  data <- geometry_data(ames_fixed_points())

  bake_with <- function(ref) {
    recipe(y ~ ., data = data) |>
      step_spatial_count(geometry, ref = ref, radius = 3000) |>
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
      step_spatial_count(geometry, ref = ref, radius = 3000) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(
    bake_with(sf::st_transform(ref, 3857)),
    bake_with(ref)
  )
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      radius = 2,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("y", "a_count_2", "b_count_2"),
    ignore.order = TRUE
  )
  expect_identical(res$a_count_2, c(0L, 0L))
  expect_identical(res$b_count_2, c(0L, 1L))
})

test_that("empty points give NA", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4)), sf::st_point(), crs = 3857)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 5,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_count_5, c(1L, NA))
})

test_that("works after step_sfc_point() on new data", {
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_count(
      all_geometry_predictors(),
      ref = ames_fixed_points(),
      radius = 5000
    ) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_named(res, c("Sale_Price", "geometry_count_5000"))
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_count_5000))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(3, 4)))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 5,
      metric = "euclidean",
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_count_5"))
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(geometry, ref = ames_fixed_points(), radius = 1000) |>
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

  expect_snapshot(error = TRUE, step_spatial_count(rec, geometry, radius = 1))
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_count(rec, geometry, ref = 1, radius = 1))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_count(rec, geometry, ref = point[0], radius = 1))
  )
})

test_that("invalid radius errors", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))
  ref <- planar_points(cbind(0, 0))
  prep_with <- function(radius) {
    prep(step_spatial_count(
      rec,
      geometry,
      ref = ref,
      radius = radius,
      metric = "euclidean"
    ))
  }

  expect_snapshot(error = TRUE, step_spatial_count(rec, geometry, ref = ref))
  expect_snapshot(error = TRUE, prep_with("a"))
  expect_snapshot(error = TRUE, prep_with(numeric()))
  expect_snapshot(error = TRUE, prep_with(c(1, NA)))
  expect_snapshot(error = TRUE, prep_with(-1))
  expect_snapshot(error = TRUE, prep_with(Inf))
  expect_snapshot(error = TRUE, prep_with(c(1, 1)))
  expect_snapshot(error = TRUE, prep_with(c(0.1 + 0.2, 0.3)))
})

test_that("metric must match the type of CRS", {
  geographic <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  projected <- geometry_data(planar_points(cbind(1, 2), crs = 3857))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_count(
      recipe(y ~ ., data = geographic),
      geometry,
      ref = planar_points(cbind(0, 0), crs = 4326),
      radius = 1,
      metric = "euclidean"
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_count(
      recipe(y ~ ., data = projected),
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1
    ))
  )
})

test_that("non-point columns error", {
  polygon <- sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 3857
  )

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_count(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      metric = "euclidean"
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      metric = "euclidean"
    ) |>
    prep()

  new_data <- geometry_data(planar_points(cbind(1, 2), crs = 32615))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    bake(rec, new_data = new_data)
  )
})

test_that("columns with the same CRS share one stored reference", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      metric = "euclidean"
    ) |>
    prep()

  expect_length(rec$steps[[1]]$ref, 1L)
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  data$geometry_count_1 <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      metric = "euclidean"
    )

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("tidy() has one row per column and radius", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      radius = c(1, 2),
      metric = "euclidean",
      id = "id"
    ) |>
    prep()

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = c("a", "a", "b", "b"),
      radius = c(1, 2, 1, 2),
      metric = "euclidean",
      id = "id"
    )
  )
})

test_that("tunable() exposes radius", {
  skip_if_not_installed("dials")
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1
    )

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, "radius")
  expect_identical(info$call_info[[1]]$fun, "spatial_radius")
})

test_that("spatial_radius() is a double parameter", {
  skip_if_not_installed("dials")
  param <- spatial_radius()

  expect_s3_class(param, "quant_param")
  expect_identical(param$type, "double")
  expect_identical(dials::range_get(param), list(lower = 100, upper = 5000))
})

test_that("radius can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = tune::tune()
    )

  params <- tune::tunable(rec)
  expect_identical(params$name, "radius")
  expect_identical(params$component, "step_spatial_count")
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(ref = planar_points(cbind(0, 0)), radius = 1) |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      id = "id"
    )

  expect <- tibble::tibble(
    terms = character(),
    radius = numeric(),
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
    step_spatial_count(ref = planar_points(cbind(0, 0)), radius = 1)

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      metric = "euclidean"
    )

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      all_geometry_predictors(),
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      metric = "euclidean",
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "all_geometry_predictors()",
      radius = 1,
      metric = "euclidean",
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = "geometry",
      radius = 1,
      metric = "euclidean",
      id = "id"
    )
  )
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(geometry, ref = planar_points(cbind(0, 0)), radius = 1)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1,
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
    step_spatial_count(
      geometry,
      ref = planar_points(cbind(0, 0)),
      radius = 1,
      metric = "euclidean"
    ) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
