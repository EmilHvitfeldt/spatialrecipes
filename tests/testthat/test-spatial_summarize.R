test_that("summaries are computed within each radius, boundary included", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(cbind(c(1, 3, 5, 20), 0), value = c(10, 20, 60, 5))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      all_geometry_predictors(),
      ref = ref,
      ref_attr = "value",
      radius = c(3, 5),
      fn = c("mean", "median", "min", "max", "sum"),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_mean_value_3, c(15, NA))
  expect_identical(res$geometry_mean_value_5, c(30, NA))
  expect_identical(res$geometry_median_value_5, c(20, NA))
  expect_identical(res$geometry_min_value_5, c(10, NA))
  expect_identical(res$geometry_max_value_5, c(60, NA))
  expect_identical(res$geometry_sum_value_5, c(90, 0))
  expect_identical(res$geometry_sum_value_3, c(30, 0))
})

test_that("column names are ordered by function then radius", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 1)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = c(2, 4),
      fn = c("max", "sum"),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "geometry_max_value_2",
      "geometry_max_value_4",
      "geometry_sum_value_2",
      "geometry_sum_value_4"
    )
  )
})

test_that("a row does not summarize itself", {
  pts <- planar_points(cbind(c(0, 1), c(0, 0)))
  data <- geometry_data(pts)
  ref <- sf::st_sf(value = c(100, 1), geometry = pts)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 5,
      fn = "sum",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_sum_value_5, c(1, 100))
})

test_that("share is the proportion of neighbors in a category", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(
    cbind(c(1, 2, 3, 4), 0),
    value = c("large", "small", "large", NA)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 10,
      fn = "share",
      value = "large",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_share_value_10, c(2 / 3, NA))
})

test_that("share_total is the share of the numeric total", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(cbind(c(1, 2, 50), 0), value = c(1, 2, 7))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 10,
      fn = "share_total",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_share_total_value_10, c(0.3, 0))
})

test_that("share_total is NA when the total is 0", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(cbind(c(1, 2), 0), value = c(0, 0))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 10,
      fn = "share_total",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_share_total_value_10, c(NA_real_, NA_real_))
})

test_that("share_total uses fill when the total is 0", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(cbind(c(1, 2), 0), value = c(0, 0))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 10,
      fn = "share_total",
      fill = -1,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_share_total_value_10, c(-1, -1))
})

test_that("non-finite values are ignored", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(cbind(c(1, 2, 3), 0), value = c(1, Inf, 5))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = c(1.5, 10),
      fn = c("sum", "mean"),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_sum_value_1.5, c(1, 0))
  expect_identical(res$geometry_sum_value_10, c(6, 0))
  expect_identical(res$geometry_mean_value_10, c(3, NA_real_))
})

test_that("custom functions are applied to neighbor values", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(cbind(c(1, 2, 3), 0), value = c(1, 2, 6))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      fn = list(spread = \(x) max(x) - min(x), n = length),
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_spread_value_2, c(1, NA))
  expect_identical(res$geometry_n_value_2, c(2, NA))
})

test_that("custom functions must return a single number", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 1)

  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      fn = list(bad = \(x) "a"),
      metric = "euclidean"
    )

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("fill replaces undefined summaries only", {
  data <- geometry_data(planar_points(cbind(c(0, 100), c(0, 0))))
  ref <- planar_sf(cbind(1, 0), value = 4)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 5,
      fn = c("mean", "sum", "share_total"),
      fill = -1,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_mean_value_5, c(4, -1))
  expect_identical(res$geometry_sum_value_5, c(4, 0))
  expect_identical(res$geometry_share_total_value_5, c(1, 0))
})

test_that("empty points give NA, also with fill", {
  data <- geometry_data(sf::st_sfc(
    sf::st_point(c(0, 0)),
    sf::st_point(),
    crs = 3857
  ))
  ref <- planar_sf(cbind(1, 0), value = 4)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 5,
      fn = c("mean", "sum"),
      fill = 0,
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_mean_value_5, c(4, NA))
  expect_identical(res$geometry_sum_value_5, c(4, NA))
})

test_that("haversine radius is in meters", {
  data <- geometry_data(planar_points(cbind(0, 0), crs = 4326))
  ref <- sf::st_sf(
    value = c(1, 2),
    geometry = planar_points(cbind(c(0.009, 0.02), 0), crs = 4326)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 1500,
      fn = "sum"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_sum_value_1500, 1)
})

test_that("ref is transformed to the CRS of the column", {
  data <- geometry_data(planar_points(cbind(0, 0), crs = 3857))
  ref <- sf::st_sf(
    value = 5,
    geometry = sf::st_transform(planar_points(cbind(10, 0), crs = 3857), 4326)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 11,
      fn = "sum",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_sum_value_11, 5)
})

test_that("multiple geometry columns each get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(c(0, 10), 0)),
    b = planar_points(cbind(c(0, 10), 1))
  )
  ref <- planar_sf(cbind(1, 0), value = 3)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      a,
      b,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      fn = "sum",
      metric = "euclidean"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_sum_value_2", "b_sum_value_2"))
  expect_identical(res$a_sum_value_2, c(3, 0))
  expect_identical(res$b_sum_value_2, c(3, 0))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 3)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      fn = "sum",
      metric = "euclidean",
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_sum_value_2"))
})

test_that("works on new data", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 3)

  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      fn = "mean",
      metric = "euclidean"
    ) |>
    prep()

  new <- geometry_data(planar_points(cbind(c(1, 50), 0)))
  expect_identical(bake(rec, new)$geometry_mean_value_2, c(NA_real_, NA_real_))

  new <- geometry_data(planar_points(cbind(c(2, 50), 0)))
  expect_identical(bake(rec, new)$geometry_mean_value_2, c(3, NA))
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 3)

  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      metric = "euclidean"
    ) |>
    prep()

  restored <- unserialize(serialize(rec, NULL))
  expect_identical(bake(restored, data), bake(rec, data))
})

test_that("invalid ref and ref_attr error", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 3)
  make <- function(...) {
    recipe(y ~ ., data = data) |>
      step_spatial_summarize(geometry, radius = 1, metric = "euclidean", ...)
  }

  expect_snapshot(error = TRUE, prep(make(ref = ref$geometry, ref_attr = "a")))
  expect_snapshot(error = TRUE, prep(make(ref = ref, ref_attr = "missing")))
  expect_snapshot(error = TRUE, prep(make(ref = ref, ref_attr = "geometry")))
  expect_snapshot(error = TRUE, prep(make(ref = ref, ref_attr = 1)))
  expect_snapshot(
    error = TRUE,
    recipe(y ~ ., data = data) |>
      step_spatial_summarize(geometry, radius = 1)
  )
})

test_that("invalid fn, value and fill error", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 3)
  make <- function(...) {
    recipe(y ~ ., data = data) |>
      step_spatial_summarize(
        geometry,
        ref = ref,
        ref_attr = "value",
        radius = 1,
        metric = "euclidean",
        ...
      )
  }

  expect_snapshot(error = TRUE, prep(make(fn = "average")))
  expect_snapshot(error = TRUE, prep(make(fn = c("mean", "mean"))))
  expect_snapshot(error = TRUE, prep(make(fn = list(mean))))
  expect_snapshot(error = TRUE, prep(make(fn = 1)))
  expect_snapshot(error = TRUE, prep(make(fn = "share")))
  expect_snapshot(error = TRUE, prep(make(fn = "mean", value = "large")))
  expect_snapshot(error = TRUE, prep(make(fn = "mean", fill = "a")))
  expect_snapshot(error = TRUE, prep(make(fn = "mean", fill = Inf)))
  expect_snapshot(error = TRUE, prep(make(fn = "mean", fill = TRUE)))
})

test_that("non-numeric attributes only support share", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = "a")

  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      fn = c("mean", "sum"),
      metric = "euclidean"
    )
  expect_snapshot(error = TRUE, prep(rec))
})

test_that("invalid radius errors", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 3)

  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(geometry, ref = ref, ref_attr = "value", radius = -1)
  expect_snapshot(error = TRUE, prep(rec))
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(0, 0), crs = 3857))
  ref <- planar_sf(cbind(1, 0), value = 3)

  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 2,
      metric = "euclidean"
    ) |>
    prep()

  new <- geometry_data(planar_points(cbind(0, 0), crs = 4326))
  expect_snapshot(error = TRUE, bake(rec, new))
})

test_that("tidy() works on untrained steps with unnamed list fn", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_sf(cbind(1, 0), value = 3)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = 1,
      fn = list(mean),
      metric = "euclidean"
    ) |>
    tidy(number = 1)

  expect_identical(res$fn, NA_character_)
})

test_that("tidy() has one row per column, function and radius", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(c(0, 10), 0)),
    b = planar_points(cbind(c(0, 10), 1))
  )
  ref <- planar_sf(cbind(1, 0), value = 3)

  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      a,
      b,
      ref = ref,
      ref_attr = "value",
      radius = c(1, 2),
      fn = c("mean", "sum"),
      metric = "euclidean",
      id = "id"
    ) |>
    prep()

  res <- tidy(rec, number = 1)
  expect_identical(nrow(res), 8L)
  expect_identical(unique(res$terms), c("a", "b"))
  expect_identical(unique(res$fn), c("mean", "sum"))
  expect_identical(unique(res$radius), c(1, 2))
})

test_that("tunable() exposes radius", {
  skip_if_not_installed("dials")
  ref <- planar_sf(cbind(1, 0), value = 3)
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_summarize(geometry, ref = ref, ref_attr = "value", radius = 1)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, "radius")
  expect_identical(info$call_info[[1]]$fun, "spatial_radius")
})

test_that("radius can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  ref <- planar_sf(cbind(1, 0), value = 3)
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_summarize(
      geometry,
      ref = ref,
      ref_attr = "value",
      radius = tune::tune()
    )

  params <- tune::tunable(rec)
  expect_identical(params$name, "radius")
  expect_identical(params$component, "step_spatial_summarize")
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
      radius = 1
    ) |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
      radius = 1,
      id = "id"
    )

  expect <- tibble::tibble(
    terms = character(),
    fn = character(),
    ref_attr = character(),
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
    step_spatial_summarize(
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
      radius = 1
    )

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
      radius = 1,
      metric = "euclidean"
    )

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      all_geometry_predictors(),
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
      radius = 1,
      metric = "euclidean",
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "all_geometry_predictors()",
      fn = "mean",
      ref_attr = "value",
      radius = 1,
      metric = "euclidean",
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = "geometry",
      fn = "mean",
      ref_attr = "value",
      radius = 1,
      metric = "euclidean",
      id = "id"
    )
  )
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
      radius = 1
    )

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_summarize(
      geometry,
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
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
    step_spatial_summarize(
      geometry,
      ref = planar_sf(cbind(0, 0), value = 1),
      ref_attr = "value",
      radius = 1,
      metric = "euclidean"
    ) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
