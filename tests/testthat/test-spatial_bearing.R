test_that("planar bearings are degrees clockwise from north", {
  data <- geometry_data(
    planar_points(cbind(c(0, 1, 0, -1), c(1, 0, -1, 0)))
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(
      geometry,
      ref = planar_points(cbind(0, 0)),
      aggregate = "all"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "geometry_bearing_1"))
  expect_identical(res$geometry_bearing_1, c(180, 270, 0, 90))
})

test_that("missing CRS works with planar bearings", {
  data <- geometry_data(planar_points(cbind(0, 0), crs = sf::NA_crs_))
  ref <- planar_points(cbind(1, 1), crs = sf::NA_crs_)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_bearing, 45)
})

test_that("geographic bearings match known values", {
  data <- geometry_data(planar_points(cbind(0, 0), crs = 4326))
  bake_with <- function(xy) {
    recipe(y ~ ., data = data) |>
      step_spatial_bearing(geometry, ref = planar_points(xy, crs = 4326)) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(bake_with(cbind(0, 10))$geometry_bearing, 0)
  expect_identical(bake_with(cbind(10, 0))$geometry_bearing, 90)
  expect_identical(bake_with(cbind(0, -10))$geometry_bearing, 180)
  expect_identical(bake_with(cbind(-10, 0))$geometry_bearing, 270)
})

test_that("geographic bearings follow the great circle", {
  data <- geometry_data(planar_points(cbind(-90, 45), crs = 4326))
  ref <- planar_points(cbind(90, 45), crs = 4326)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref) |>
    prep() |>
    bake(new_data = NULL)
  expect_equal(res$geometry_bearing, 0, tolerance = 1e-12)
})

test_that("aggregate = 'nearest' uses the nearest reference point", {
  data <- geometry_data(planar_points(cbind(c(0, 10), c(0, 0))))
  ref <- planar_points(cbind(c(1, 10, 9), c(0, 3, 0)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref) |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("y", "geometry_bearing"))
  expect_identical(res$geometry_bearing, c(90, 270))
})

test_that("aggregate = 'all' gives a column per reference point", {
  data <- geometry_data(planar_points(cbind(0, 0)))
  ref <- planar_points(cbind(c(0, 1, 0), c(1, 0, -1)))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref, aggregate = "all") |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("y", paste0("geometry_bearing_", 1:3)))
  expect_identical(
    unlist(res[1, -1], use.names = FALSE),
    c(0, 90, 180)
  )
})

test_that("nearest bearing agrees with the nearest column of all", {
  split <- ames_reference_split()
  data <- split$data[1:50, c("Sale_Price", "Longitude", "Latitude")]
  ref <- sf::st_geometry(split$reference)[1:7]

  base <- recipe(Sale_Price ~ ., data = data) |>
    step_sfc_point(lon = Longitude, lat = Latitude)
  geom <- bake(prep(base), new_data = NULL)$geometry
  nearest <- apply(unclass(sf::st_distance(geom, ref)), 1, which.min)

  all <- base |>
    step_spatial_bearing(
      all_geometry_predictors(),
      ref = ref,
      aggregate = "all"
    ) |>
    prep() |>
    bake(new_data = NULL)
  res <- base |>
    step_spatial_bearing(all_geometry_predictors(), ref = ref) |>
    prep() |>
    bake(new_data = NULL)

  all_matrix <- as.matrix(all[, -1])
  expect_identical(
    res$geometry_bearing,
    unname(all_matrix[cbind(seq_along(nearest), nearest)])
  )
})

test_that("sincos output replaces each column with a sin and cos column", {
  data <- geometry_data(planar_points(cbind(c(0, 1, 0), c(1, 0, -1))))
  ref <- planar_points(cbind(0, 0))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref, output = "sincos") |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("y", "geometry_bearing_sin", "geometry_bearing_cos"))
  expect_equal(res$geometry_bearing_sin, c(0, -1, 0), tolerance = 1e-12)
  expect_equal(res$geometry_bearing_cos, c(-1, 0, 1), tolerance = 1e-12)

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(
      geometry,
      ref = ref,
      aggregate = "all",
      output = "sincos"
    ) |>
    prep() |>
    bake(new_data = NULL)
  expect_named(
    res,
    c("y", "geometry_bearing_1_sin", "geometry_bearing_1_cos")
  )
})

test_that("ref can be an sf object and is transformed to the column CRS", {
  data <- geometry_data(ames_fixed_points())
  ref <- ames_reference_split()$reference

  bake_with <- function(ref) {
    recipe(y ~ ., data = data) |>
      step_spatial_bearing(geometry, ref = ref) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(bake_with(ref), bake_with(sf::st_geometry(ref)))
  expect_equal(
    bake_with(sf::st_transform(ref, 3857)),
    bake_with(ref),
    tolerance = 1e-6
  )
})

test_that("multiple geometry columns each get bearings", {
  data <- tibble::tibble(
    y = 1,
    a = planar_points(cbind(0, 1)),
    b = planar_points(cbind(1, 0))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(a, b, ref = planar_points(cbind(0, 0))) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_bearing", "b_bearing"), ignore.order = TRUE)
  expect_identical(res$a_bearing, 180)
  expect_identical(res$b_bearing, 270)
})

test_that("ref_col computes row-wise bearings", {
  data <- tibble::tibble(
    y = 1:3,
    from = planar_points(cbind(c(0, 0, 0), c(0, 0, 0))),
    to = planar_points(cbind(c(0, 1, 0), c(1, 0, -1)))
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(from, ref_col = vars(to)) |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("to", "y", "from_bearing"))
  expect_identical(res$from_bearing, c(0, 90, 180))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(all_geometry_predictors(), ref_col = vars(to)) |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("to", "y", "from_bearing"))
})

test_that("empty points and identical points give NA", {
  data <- geometry_data(
    sf::st_sfc(
      sf::st_point(c(0, 1)),
      sf::st_point(),
      sf::st_point(c(0, 0)),
      crs = 3857
    )
  )
  ref <- planar_points(cbind(0, 0))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_bearing, c(180, NA, NA))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref, aggregate = "all") |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_bearing_1, c(180, NA, NA))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ref, output = "sincos") |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(is.na(res$geometry_bearing_sin), c(FALSE, TRUE, TRUE))
})

test_that("identical points give NA for geographic coordinates", {
  data <- geometry_data(planar_points(cbind(10, 20), crs = 4326))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(10, 20), 4326)) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_bearing, NA_real_)
})

test_that("works after step_sfc_point() on new data", {
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_bearing(
      all_geometry_predictors(),
      ref = ames_fixed_points()
    ) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_named(res, c("Sale_Price", "geometry_bearing"))
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_bearing))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(3, 4)))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(
      geometry,
      ref = planar_points(cbind(0, 0)),
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_bearing"))
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(ames_fixed_points())
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = ames_fixed_points()) |>
    prep()

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)

  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("exactly one of ref and ref_col is required", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))
  ref <- planar_points(cbind(0, 0))

  expect_snapshot(error = TRUE, prep(step_spatial_bearing(rec, geometry)))
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_bearing(
      rec,
      geometry,
      ref = ref,
      ref_col = vars(geometry)
    ))
  )
})

test_that("invalid arguments error", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))
  ref <- planar_points(cbind(0, 0))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_bearing(rec, geometry, ref = 1))
  )
  expect_snapshot(
    error = TRUE,
    step_spatial_bearing(rec, geometry, ref = ref, aggregate = "mean")
  )
  expect_snapshot(
    error = TRUE,
    step_spatial_bearing(rec, geometry, ref = ref, output = "radians")
  )
})

test_that("missing ref_col errors at prep", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2)))) |>
    step_spatial_bearing(geometry, ref_col = vars(nope))

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("ref_col must select exactly one column", {
  data <- tibble::tibble(
    y = 1,
    from = planar_points(cbind(0, 0)),
    to1 = planar_points(cbind(1, 1)),
    to2 = planar_points(cbind(2, 2))
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(from, ref_col = vars(to1, to2))

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("ref and column must agree on having a CRS", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_bearing(
      rec,
      geometry,
      ref = planar_points(cbind(0, 0), crs = sf::NA_crs_)
    ))
  )
})

test_that("ref_col must have the same CRS as the columns", {
  data <- tibble::tibble(
    y = 1,
    from = planar_points(cbind(1, 2), crs = 3857),
    to = planar_points(cbind(1, 2), crs = 32615)
  )

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_bearing(
      recipe(y ~ ., data = data),
      from,
      ref_col = vars(to)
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
    prep(step_spatial_bearing(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry,
      ref = planar_points(cbind(0, 0))
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(0, 0))) |>
    prep()

  new_data <- geometry_data(planar_points(cbind(1, 2), crs = 32615))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    bake(rec, new_data = new_data)
  )
})

test_that("prep() records the CRS of each column in from_crs", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(0, 0))) |>
    prep()

  step <- rec$steps[[1]]
  expect_identical(names(step$from_crs), "geometry")
  expect_identical(step$from_crs$geometry, sf::st_crs(3857))
  expect_null(step$crs)
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  data$geometry_bearing <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(0, 0)))

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("tidy method reports NA aggregate with ref_col", {
  data <- tibble::tibble(
    y = 1,
    from = planar_points(cbind(0, 0)),
    to = planar_points(cbind(1, 1))
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(from, ref_col = vars(to))

  expect_identical(tidy(rec, number = 1)$aggregate, NA_character_)
  expect_identical(tidy(prep(rec), number = 1)$aggregate, NA_character_)
})

test_that("tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(
      all_geometry_predictors(),
      ref = planar_points(cbind(0, 0)),
      output = "sincos",
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "all_geometry_predictors()",
      aggregate = "nearest",
      output = "sincos",
      id = "id"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = "geometry",
      aggregate = "nearest",
      output = "sincos",
      id = "id"
    )
  )
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(0, 0)))

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("bearing helpers handle edge cases", {
  expect_identical(
    bearing_degrees(numeric(), numeric(), numeric(), numeric(), FALSE),
    numeric()
  )
  expect_identical(bearing_degrees(NA, 0, 1, 0, FALSE), NA_real_)
  expect_identical(bearing_degrees(0, 0, -1e-20, 1, FALSE), 0)
  expect_identical(bearing_degrees(10, 20, 10 + 1e-12, 20, TRUE), NA_real_)
  expect_identical(
    nearest_bearing_matrix(matrix(numeric(), ncol = 2), cbind(0, 0), FALSE),
    numeric()
  )
  expect_identical(
    nearest_bearing_matrix(cbind(c(0, NA), c(1, NA)), cbind(0, 0), FALSE),
    c(180, NA)
  )
  expect_identical(
    nearest_bearing_matrix(
      cbind(c(0, 5), c(1, 0)),
      cbind(c(0, 6), c(0, 0)),
      FALSE,
      2
    ),
    c(180, 90)
  )
})

test_that("nearest_bearing() matches the distance matrix path", {
  old_s2 <- suppressMessages(sf::sf_use_s2(TRUE))
  withr::defer(suppressMessages(sf::sf_use_s2(old_s2)))
  x <- c(
    planar_points(cbind(c(0, 5), c(1, 0))),
    sf::st_sfc(sf::st_point(), crs = 3857)
  )
  ref <- planar_points(cbind(c(0, 6), c(0, 0)))

  expect_identical(nearest_bearing(x, ref, FALSE), c(180, 90, NA))
  expect_identical(nearest_bearing(x[0], ref, FALSE), numeric())
  expect_identical(nearest_bearing(x[3], ref, FALSE), NA_real_)

  set.seed(1)
  lonlat <- \(n) planar_points(cbind(runif(n, -10, 10), runif(n, 40, 60)), 4326)
  x <- lonlat(30)
  ref <- lonlat(8)
  expected <- nearest_bearing_matrix(point_coords(x), point_coords(ref), TRUE)
  expect_identical(nearest_bearing(x, ref, TRUE), expected)

  suppressMessages(sf::sf_use_s2(FALSE))
  expect_identical(nearest_bearing(x, ref, TRUE), expected)
})

test_that("references are stored once when columns share a CRS", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(3:4, 4:5)),
    b = planar_points(cbind(0:1, 0:1))
  )
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(a, b, ref = planar_points(cbind(0, 0))) |>
    prep()

  expect_length(rec$steps[[1]]$ref, 1L)
  expect_identical(rec$steps[[1]]$ref_index, c(a = 1L, b = 1L))
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(ref = planar_points(cbind(0, 0))) |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(ref = planar_points(cbind(0, 0)), id = "id")

  expect <- tibble::tibble(
    terms = character(),
    aggregate = character(),
    output = character(),
    id = character()
  )
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(ref = planar_points(cbind(0, 0)))

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(0, 0)))

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(1, 2)))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(0, 0))) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(3, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_bearing(geometry, ref = planar_points(cbind(0, 0))) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
