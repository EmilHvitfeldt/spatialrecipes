test_that("attributes are transferred and unmatched rows are NA", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = two_squares(),
      ref_cols = c("name", "size", "flag")
    ) |>
    prep()
  res <- bake(rec, new_data = NULL)

  expect_identical(
    res$geometry_name,
    factor(c("a", "b", NA, "a"), levels = c("a", "b"))
  )
  expect_identical(res$geometry_size, c(1.5, 2.5, NA, 1.5))
  expect_identical(res$geometry_flag, c(TRUE, FALSE, NA, TRUE))
  expect_named(
    res,
    c("y", "geometry_name", "geometry_size", "geometry_flag")
  )
})

test_that("only the geometry and requested columns are stored", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = two_squares(),
      ref_cols = "size"
    ) |>
    prep()

  expect_s3_class(rec$steps[[1]]$ref[[1]], "sfc")
  expect_named(rec$steps[[1]]$ref_values, "size")
})

test_that("predicate is used", {
  data <- geometry_data(planar_points(rbind(c(0.5, 0.5), c(1, 0.5))))
  rec <- function(predicate) {
    recipe(y ~ ., data = data) |>
      step_spatial_join(
        all_geometry_predictors(),
        ref = two_squares(),
        ref_cols = "size",
        predicate = predicate
      ) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(rec("intersects")$geometry_size, c(1.5, 1.5))
  expect_identical(rec("within")$geometry_size, c(1.5, NA))
  expect_identical(rec("touches")$geometry_size, c(NA, 1.5))
})

test_that("every predicate is used", {
  shifted <- sf::st_polygon(list(rbind(
    c(0.5, 0.5),
    c(1.5, 0.5),
    c(1.5, 1.5),
    c(0.5, 1.5),
    c(0.5, 0.5)
  )))
  big <- sf::st_polygon(list(rbind(
    c(-1, -1),
    c(4, -1),
    c(4, 4),
    c(-1, 4),
    c(-1, -1)
  )))
  crossing <- sf::st_linestring(rbind(c(0.5, 0.5), c(1.5, 0.5)))
  inside <- sf::st_linestring(rbind(c(0.2, 0.2), c(0.8, 0.8)))
  join <- function(geometries, predicate) {
    recipe(y ~ ., data = geometry_data(sf::st_sfc(geometries, crs = 3857))) |>
      step_spatial_join(
        all_geometry_predictors(),
        ref = two_squares(),
        ref_cols = "size",
        predicate = predicate
      ) |>
      prep() |>
      bake(new_data = NULL) |>
      _$geometry_size
  }

  expect_identical(
    join(list(square_polygon(0.5), square_polygon(1), big), "covered_by"),
    c(1.5, 1.5, NA)
  )
  expect_identical(join(list(crossing, inside), "crosses"), c(1.5, NA))
  expect_identical(
    join(list(shifted, square_polygon(0.5)), "overlaps"),
    c(1.5, NA)
  )
  expect_identical(join(list(big, square_polygon(0.5)), "contains"), c(1.5, NA))
  expect_identical(join(list(big, square_polygon(0.5)), "covers"), c(1.5, NA))
})

test_that("lines and polygons can be joined", {
  data <- geometry_data(sf::st_sfc(
    sf::st_linestring(rbind(c(0.2, 0.2), c(0.8, 0.8))),
    square_polygon(0.5),
    crs = 3857
  ))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = two_squares(),
      ref_cols = "size",
      predicate = "within"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_size, c(1.5, 1.5))
})

test_that("multiple matches use the first polygon or error", {
  ref <- sf::st_sf(
    size = c(1, 2),
    geometry = sf::st_sfc(
      square_polygon(2),
      square_polygon(3),
      crs = 3857
    )
  )
  data <- geometry_data(planar_points(rbind(c(1, 1), c(2.5, 2.5))))
  rec <- recipe(y ~ ., data = data)

  first <- rec |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = ref,
      ref_cols = "size"
    ) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(first$geometry_size, c(1, 2))

  prepped <- rec |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = ref,
      ref_cols = "size",
      multiple = "error"
    ) |>
    prep(training = data[2, ])
  expect_snapshot(bake(prepped, new_data = data), error = TRUE)
  expect_error(
    bake(prepped, new_data = data),
    class = "spatialrecipes_multiple_matches"
  )
  expect_identical(bake(prepped, new_data = data[2, ])$geometry_size, 2)
})

test_that("empty geometries give NA", {
  data <- geometry_data(sf::st_sfc(
    sf::st_point(c(0.5, 0.5)),
    sf::st_point(),
    crs = 3857
  ))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = two_squares(),
      ref_cols = "size"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_size, c(1.5, NA))
})

test_that("factor levels are fixed in prep", {
  ref <- two_squares()
  ref$name <- factor(ref$name, levels = c("z", "b", "a"))
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = ref,
      ref_cols = "name"
    ) |>
    prep()

  new <- bake(rec, new_data = join_data()[2, ])
  expect_identical(
    new$geometry_name,
    factor("b", levels = c("z", "b", "a"))
  )
})

test_that("the reference is transformed to the column CRS", {
  data <- geometry_data(sf::st_sfc(
    sf::st_point(c(-93.64, 42.03)),
    sf::st_point(c(0, 0)),
    crs = 4326
  ))
  ref <- sf::st_sf(
    size = 1,
    geometry = sf::st_transform(
      sf::st_sfc(
        sf::st_polygon(list(rbind(
          c(-94, 42),
          c(-93, 42),
          c(-93, 43),
          c(-94, 43),
          c(-94, 42)
        ))),
        crs = 4326
      ),
      26915
    )
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = ref,
      ref_cols = "size"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_size, c(1, NA))
})

test_that("several columns get their own columns", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(rbind(c(0.5, 0.5), c(2.5, 0.5))),
    b = planar_points(rbind(c(2.5, 0.5), c(5, 5)))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_join(
      a,
      b,
      ref = two_squares(),
      ref_cols = "size"
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$a_size, c(1.5, 2.5))
  expect_identical(res$b_size, c(2.5, NA))
})

test_that("keep_original_cols works", {
  res <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = two_squares(),
      ref_cols = "size",
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("geometry", "y", "geometry_size"))
})

test_that("bake errors when the CRS differs", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = two_squares(),
      ref_cols = "size"
    ) |>
    prep()

  expect_error(
    bake(rec, new_data = join_data(crs = 3395)),
    class = "spatialrecipes_crs_mismatch"
  )
})

test_that("bad arguments error", {
  rec <- recipe(y ~ ., data = join_data())
  ref <- two_squares()
  prep_join <- function(...) {
    prep(step_spatial_join(rec, all_geometry_predictors(), ...))
  }

  expect_snapshot(error = TRUE, prep_join(ref = ref))
  expect_snapshot(error = TRUE, prep_join(ref_cols = "size"))
  expect_snapshot(error = TRUE, prep_join(ref = 1, ref_cols = "size"))
  expect_snapshot(
    error = TRUE,
    prep_join(ref = planar_sf(cbind(0, 0), 1), ref_cols = "value")
  )
  expect_snapshot(error = TRUE, prep_join(ref = ref, ref_cols = 1))
  expect_snapshot(error = TRUE, prep_join(ref = ref, ref_cols = "nope"))
  expect_snapshot(error = TRUE, prep_join(ref = ref, ref_cols = "geometry"))
  expect_snapshot(
    error = TRUE,
    prep_join(ref = ref, ref_cols = "size", predicate = "nope")
  )
  expect_snapshot(
    error = TRUE,
    prep_join(ref = ref, ref_cols = "size", multiple = "all")
  )

  ref$bad <- list(1, 2)
  expect_snapshot(error = TRUE, prep_join(ref = ref, ref_cols = "bad"))

  ref <- two_squares()
  ref$bad <- structure(c(1, 2), class = "units")
  expect_snapshot(error = TRUE, prep_join(ref = ref, ref_cols = "bad"))
})

test_that("invalid reference polygons error", {
  rec <- recipe(y ~ ., data = join_data())
  ref <- sf::st_sf(
    value = 1,
    geometry = sf::st_sfc(
      sf::st_polygon(list(rbind(c(0, 0), c(1, 1), c(1, 0), c(0, 1), c(0, 0)))),
      crs = 4326
    )
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_join(
      rec,
      all_geometry_predictors(),
      ref = ref,
      ref_cols = "value"
    ))
  )
})

test_that("a new column that already exists errors", {
  data <- join_data()
  data$geometry_size <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_join(
      geometry,
      ref = two_squares(),
      ref_cols = "size"
    )

  expect_snapshot(error = TRUE, prep(rec))
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- join_data()
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_join(ref = two_squares(), ref_cols = "size") |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(ref = two_squares(), ref_cols = "size", id = "id")

  expect <- tibble::tibble(
    terms = character(),
    ref_col = character(),
    predicate = character(),
    id = character()
  )
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(ref = two_squares(), ref_cols = "size")

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(geometry, ref = two_squares(), ref_cols = "size")

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("tidy method works", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(
      all_geometry_predictors(),
      ref = two_squares(),
      ref_cols = c("name", "size"),
      id = "id"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = rep("all_geometry_predictors()", 2),
      ref_col = c("name", "size"),
      predicate = "intersects",
      id = "id"
    )
  )

  rec <- prep(rec)
  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = rep("geometry", 2),
      ref_col = c("name", "size"),
      predicate = "intersects",
      id = "id"
    )
  )
})

test_that("required_pkgs() includes sf", {
  rec <- recipe(y ~ ., data = join_data()) |>
    step_spatial_join(geometry, ref = two_squares(), ref_cols = "size")

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- join_data()
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_join(geometry, ref = two_squares(), ref_cols = "size") |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- join_data()
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_join(geometry, ref = two_squares(), ref_cols = "size") |>
    prep()

  expect_identical(nrow(bake(rec, data[0, ])), 0L)
  expect_identical(bake(rec, data[1, ])$geometry_size, 1.5)
})
