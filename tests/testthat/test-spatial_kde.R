kde_values <- function(kernel, bandwidth, distances) {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_points(cbind(distances, 0))
  recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = ref,
      bandwidth = bandwidth,
      kernel = kernel,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)
}

test_that("kernels give the expected density for one reference point", {
  h <- 2
  u <- 0.5
  expected <- c(
    gaussian = exp(-u^2 / 2) / (2 * pi),
    epanechnikov = 2 / pi * (1 - u^2),
    quartic = 3 / pi * (1 - u^2)^2,
    triangular = 3 / pi * (1 - u),
    uniform = 1 / pi
  ) /
    h^2

  for (kernel in names(expected)) {
    res <- kde_values(kernel, h, 1)
    expect_identical(res$geometry_kde_2, unname(expected[[kernel]]))
  }
})

test_that("kernels integrate to 1 over the plane", {
  for (kernel in c("gaussian", "epanechnikov", "quartic", "triangular")) {
    total <- stats::integrate(
      \(r) kde_kernel(kernel, r) * 2 * pi * r,
      lower = 0,
      upper = 10
    )$value
    expect_equal(total, 1, tolerance = 1e-6)
  }
  expect_equal(
    stats::integrate(
      \(r) kde_kernel("uniform", r) * 2 * pi * r,
      lower = 0,
      upper = 1
    )$value,
    1,
    tolerance = 1e-6
  )
})

test_that("compact kernels ignore points beyond the bandwidth", {
  for (kernel in c("epanechnikov", "quartic", "triangular")) {
    res <- kde_values(kernel, 2, c(2, 3))
    expect_identical(res$geometry_kde_2, 0)
  }
  expect_identical(kde_values("uniform", 2, 2)$geometry_kde_2, 1 / pi / 4)
  expect_true(kde_values("gaussian", 2, 20)$geometry_kde_2 > 0)
})

test_that("density sums over reference points", {
  one <- kde_values("gaussian", 2, 1)$geometry_kde_2
  two <- kde_values("gaussian", 2, c(1, 1.5))$geometry_kde_2
  expect_gt(two, one)
  expect_identical(
    two,
    one + kde_values("gaussian", 2, 1.5)$geometry_kde_2
  )
})

test_that("several bandwidths create one column each", {
  res <- kde_values("gaussian", c(1, 10), 1)

  expect_named(res, c("y", "geometry_kde_1", "geometry_kde_10"))
})

test_that("default kernel is gaussian", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(1, 0)),
      bandwidth = 2,
      metric = "euclidean"
    )

  expect_identical(
    bake(prep(rec), new_data = NULL)$geometry_kde_2,
    kde_values("gaussian", 2, 1)$geometry_kde_2
  )
})

test_that("haversine bandwidth is in meters", {
  data <- geometry_data(planar_points(cbind(1, 0), crs = 4326))
  ref <- planar_points(cbind(0, 0), crs = 4326)
  one_degree <- 6371010 * pi / 180

  res <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = ref,
      bandwidth = c(1000, 2 * one_degree),
      kernel = "epanechnikov"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_kde_1000, 0)
  expect_identical(
    res[[3]],
    2 / pi * (1 - 0.25) / (2 * one_degree)^2
  )
})

test_that("missing CRS works for euclidean metric", {
  data <- geometry_data(planar_points(cbind(0, 0), crs = sf::NA_crs_))
  ref <- planar_points(cbind(1, 0), crs = sf::NA_crs_)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = ref,
      bandwidth = 2,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(
    res$geometry_kde_2,
    kde_values("gaussian", 2, 1)$geometry_kde_2
  )
})

test_that("a row does not contribute to its own density", {
  points <- planar_points(cbind(c(0, 0.5, 10), c(0, 0, 0)))
  data <- geometry_data(points)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = points,
      bandwidth = 1,
      kernel = "epanechnikov",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expected <- 2 / pi * (1 - 0.25)
  expect_identical(res$geometry_kde_1, c(expected, expected, 0))
})

test_that("a row does not contribute to itself when ref is in another CRS", {
  points <- ames_fixed_points()
  projected <- sf::st_transform(points, 3857)

  bake_with <- function(data, ref, metric) {
    recipe(y ~ ., data = geometry_data(data)) |>
      step_spatial_kde(
        geometry,
        ref = ref,
        bandwidth = 10,
        kernel = "uniform",
        metric = metric
      ) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_all_equal(bake_with(projected, points, "euclidean")$geometry_kde_10, 0)
  expect_all_equal(bake_with(points, projected, "haversine")$geometry_kde_10, 0)
})

test_that("uniform kernel matches step_spatial_count()", {
  split <- ames_reference_split()
  data <- split$data[1:50, c("Sale_Price", "Longitude", "Latitude")]
  ref <- sf::st_geometry(split$reference)

  base <- recipe(Sale_Price ~ ., data = data) |>
    step_sfc_point(lon = Longitude, lat = Latitude)
  kde <- base |>
    step_spatial_kde(
      all_geometry_predictors(),
      ref = ref,
      bandwidth = 2000,
      kernel = "uniform"
    ) |>
    prep() |>
    bake(new_data = NULL)
  count <- base |>
    step_spatial_count(all_geometry_predictors(), ref = ref, radius = 2000) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(
    kde$geometry_kde_2000,
    count$geometry_count_2000 / (pi * 2000^2),
    tolerance = 1e-12
  )
})

test_that("ref can be an sf object", {
  ref <- ames_reference_split()$reference
  data <- geometry_data(ames_fixed_points())

  bake_with <- function(ref) {
    recipe(y ~ ., data = data) |>
      step_spatial_kde(geometry, ref = ref, bandwidth = 3000) |>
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
      step_spatial_kde(geometry, ref = ref, bandwidth = 3000) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_equal(
    bake_with(sf::st_transform(ref, 3857)),
    bake_with(ref),
    tolerance = 1e-8
  )
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 2,
      kernel = "epanechnikov",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_kde_2", "b_kde_2"), ignore.order = TRUE)
  expect_identical(res$a_kde_2, c(0, 0))
  expect_identical(res$b_kde_2[[1]], 0)
  expect_gt(res$b_kde_2[[2]], 0)
})

test_that("empty points give NA", {
  data <- geometry_data(
    sf::st_sfc(sf::st_point(c(3, 4)), sf::st_point(), crs = 3857)
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 5,
      kernel = "uniform",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_kde_5, c(1 / pi / 25, NA))
})

test_that("works after step_sfc_point() on new data", {
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_kde(
      all_geometry_predictors(),
      ref = ames_fixed_points(),
      bandwidth = 5000
    ) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_named(res, c("Sale_Price", "geometry_kde_5000"))
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_kde_5000))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(3, 4)))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 5,
      metric = "euclidean",
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_kde_5"))
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(geometry, ref = ames_fixed_points(), bandwidth = 1000) |>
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

  expect_snapshot(error = TRUE, step_spatial_kde(rec, geometry, bandwidth = 1))
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_kde(rec, geometry, ref = 1, bandwidth = 1))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_kde(rec, geometry, ref = point[0], bandwidth = 1))
  )
})

test_that("invalid bandwidth errors", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))
  ref <- planar_points(cbind(0, 0))
  prep_with <- function(bandwidth) {
    prep(step_spatial_kde(
      rec,
      geometry,
      ref = ref,
      bandwidth = bandwidth,
      metric = "euclidean"
    ))
  }

  expect_snapshot(error = TRUE, step_spatial_kde(rec, geometry, ref = ref))
  expect_snapshot(error = TRUE, prep_with("a"))
  expect_snapshot(error = TRUE, prep_with(numeric()))
  expect_snapshot(error = TRUE, prep_with(-1))
  expect_snapshot(error = TRUE, prep_with(c(1, 1)))
})

test_that("invalid kernel and metric error", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))
  ref <- planar_points(cbind(0, 0))

  expect_snapshot(
    error = TRUE,
    step_spatial_kde(rec, geometry, ref = ref, bandwidth = 1, kernel = "box")
  )
  expect_snapshot(
    error = TRUE,
    step_spatial_kde(
      rec,
      geometry,
      ref = ref,
      bandwidth = 1,
      metric = "manhattan"
    )
  )
})

test_that("metric must match the type of CRS", {
  geographic <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  projected <- geometry_data(planar_points(cbind(1, 2), crs = 3857))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_kde(
      recipe(y ~ ., data = geographic),
      geometry,
      ref = planar_points(cbind(0, 0), crs = 4326),
      bandwidth = 1,
      metric = "euclidean"
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_kde(
      recipe(y ~ ., data = projected),
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1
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
    prep(step_spatial_kde(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
      metric = "euclidean"
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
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
    step_spatial_kde(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
      metric = "euclidean"
    ) |>
    prep()

  expect_length(rec$steps[[1]]$ref, 1L)
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  data$geometry_kde_1 <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
      metric = "euclidean"
    )

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("tidy() has one row per column and bandwidth", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      a,
      b,
      ref = planar_points(cbind(0, 0)),
      bandwidth = c(1, 2),
      kernel = "quartic",
      metric = "euclidean",
      id = "id"
    ) |>
    prep()

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = c("a", "a", "b", "b"),
      bandwidth = c(1, 2, 1, 2),
      kernel = "quartic",
      metric = "euclidean",
      id = "id"
    )
  )
})

test_that("tunable() exposes bandwidth", {
  skip_if_not_installed("dials")
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1
    )

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, "bandwidth")
  expect_identical(info$call_info[[1]]$fun, "spatial_bandwidth")
})

test_that("spatial_bandwidth() is a double parameter", {
  skip_if_not_installed("dials")
  param <- spatial_bandwidth()

  expect_s3_class(param, "quant_param")
  expect_identical(param$type, "double")
  expect_identical(dials::range_get(param), list(lower = 100, upper = 5000))
})

test_that("bandwidth can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = tune::tune()
    )

  params <- tune::tunable(rec)
  expect_identical(params$name, "bandwidth")
  expect_identical(params$component, "step_spatial_kde")
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(ref = planar_points(cbind(0, 0)), bandwidth = 1) |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
      id = "id"
    )

  expect <- tibble::tibble(
    terms = character(),
    bandwidth = numeric(),
    kernel = character(),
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
    step_spatial_kde(ref = planar_points(cbind(0, 0)), bandwidth = 1)

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
      metric = "euclidean"
    )

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      all_geometry_predictors(),
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
      metric = "euclidean",
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "all_geometry_predictors()",
      bandwidth = 1,
      kernel = "gaussian",
      metric = "euclidean",
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = "geometry",
      bandwidth = 1,
      kernel = "gaussian",
      metric = "euclidean",
      id = "id"
    )
  )
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(geometry, ref = planar_points(cbind(0, 0)), bandwidth = 1)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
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
    step_spatial_kde(
      geometry,
      ref = planar_points(cbind(0, 0)),
      bandwidth = 1,
      metric = "euclidean"
    ) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
