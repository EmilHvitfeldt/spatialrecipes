test_that("distances go to the corners and center of the training bbox", {
  data <- geometry_data(planar_points(cbind(c(0, 6, 3), c(0, 8, 4))))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(all_geometry_predictors()) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "geometry_dist_topleft",
      "geometry_dist_topright",
      "geometry_dist_bottomleft",
      "geometry_dist_bottomright",
      "geometry_dist_center"
    )
  )
  expect_identical(res$geometry_dist_topleft, c(8, 6, 5))
  expect_identical(res$geometry_dist_topright, c(10, 0, 5))
  expect_identical(res$geometry_dist_bottomleft, c(0, 10, 5))
  expect_identical(res$geometry_dist_bottomright, c(6, 8, 5))
  expect_identical(res$geometry_dist_center, c(5, 5, 0))
})

test_that("bbox overrides the training bbox", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(1, 2))))
  bbox <- sf::st_bbox(
    c(xmin = 0, ymin = 0, xmax = 6, ymax = 8),
    crs = sf::st_crs(3857)
  )

  res <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry, bbox = bbox) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_dist_bottomleft, sqrt(c(2, 8)))
  expect_identical(res$geometry_dist_topright, sqrt(c(25 + 49, 16 + 36)))
  expect_identical(res$geometry_dist_center, sqrt(c(4 + 9, 1 + 4)))
})

test_that("bbox can be an sfc or sf object and is transformed to the column", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(1, 2))))
  area <- planar_points(cbind(c(0, 600000), c(0, 800000)), crs = 3857)

  bake_with <- function(bbox) {
    recipe(y ~ ., data = data) |>
      step_spatial_distance_field(geometry, bbox = bbox) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(
    bake_with(sf::st_sf(geometry = area)),
    bake_with(area)
  )
  expect_identical(bake_with(sf::st_bbox(area)), bake_with(area))
  expect_equal(
    bake_with(sf::st_transform(area, 4326)),
    bake_with(area),
    tolerance = 1e-3
  )
})

test_that("a transformed bbox covers the curved edges", {
  bb <- sf::st_bbox(
    c(xmin = -125, ymin = 24, xmax = -66, ymax = 50),
    crs = 4326
  )
  t <- seq(0, 1, length.out = 2000)
  edges <- rbind(
    cbind(-125 + t * 59, 24),
    cbind(-125 + t * 59, 50),
    cbind(-125, 24 + t * 26),
    cbind(-66, 24 + t * 26)
  )
  truth <- sf::st_as_sf(as.data.frame(edges), coords = 1:2, crs = 4326) |>
    sf::st_transform(5070) |>
    sf::st_bbox() |>
    unclass()

  res <- bbox_in_crs(bb, sf::st_crs(5070), "geometry")
  expect_identical(names(res), c("xmin", "ymin", "xmax", "ymax"))
  expect_equal(res, truth[names(res)], tolerance = 5e-3)

  local_mocked_bindings(gdal_version = \() "3.3.0")
  res <- bbox_in_crs(bb, sf::st_crs(5070), "geometry")
  expect_equal(res, truth[names(res)], tolerance = 5e-3)
})

test_that("missing CRS works", {
  data <- geometry_data(planar_points(
    cbind(c(0, 3), c(0, 4)),
    crs = sf::NA_crs_
  ))

  res <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_dist_topright, c(5, 0))

  bbox <- sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 6, ymax = 8))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry, bbox = bbox) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_dist_topright, c(10, 5))
})

test_that("multiple geometry columns each get distances", {
  data <- tibble::tibble(
    y = 1:2,
    a = planar_points(cbind(c(0, 3), c(0, 4))),
    b = planar_points(cbind(c(0, 6), c(0, 8)))
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(a, b) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(ncol(res), 11L)
  expect_identical(res$a_dist_topright, c(5, 0))
  expect_identical(res$b_dist_topright, c(10, 0))
})

test_that("new data uses the anchors from training", {
  train <- geometry_data(planar_points(cbind(c(0, 3), c(0, 4))))
  rec <- recipe(y ~ ., data = train) |>
    step_spatial_distance_field(geometry) |>
    prep()
  res <- bake(rec, new_data = geometry_data(planar_points(cbind(6, 8))))

  expect_identical(res$geometry_dist_topright, sqrt(9 + 16))
  expect_identical(res$geometry_dist_bottomleft, 10)
})

test_that("empty points give NA distances", {
  data <- geometry_data(
    sf::st_sfc(
      sf::st_point(c(0, 0)),
      sf::st_point(c(6, 8)),
      sf::st_point(),
      crs = 3857
    )
  )
  res <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$geometry_dist_center, c(5, 5, NA))
})

test_that("only empty points error without bbox", {
  data <- geometry_data(sf::st_sfc(sf::st_point(), crs = 3857))
  rec <- recipe(y ~ ., data = data)

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_distance_field(rec, geometry))
  )

  bbox <- sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 6, ymax = 8), crs = 3857)
  res <- step_spatial_distance_field(rec, geometry, bbox = bbox) |>
    prep() |>
    bake(new_data = NULL)
  expect_identical(res$geometry_dist_center, NA_real_)
})

test_that("trained step does not keep the bbox", {
  data <- geometry_data(planar_points(cbind(c(0, 6), c(0, 8)), crs = 3857))
  bbox <- sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 6, ymax = 8), crs = 3857)
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry, bbox = bbox) |>
    prep()

  expect_null(rec$steps[[1]]$bbox)
})

test_that("works after step_sfc_point() and step_spatial_reproject()", {
  ames <- modeldata::ames[, c("Sale_Price", "Longitude", "Latitude")]

  rec <- recipe(Sale_Price ~ ., data = ames[1:100, ]) |>
    step_sfc_point(lon = Longitude, lat = Latitude) |>
    step_spatial_reproject(all_geometry_predictors(), crs = 26915) |>
    step_spatial_distance_field(all_geometry_predictors()) |>
    prep()
  res <- bake(rec, new_data = ames[101:110, ])

  expect_identical(ncol(res), 6L)
  expect_identical(nrow(res), 10L)
  expect_all_false(is.na(res$geometry_dist_center))
})

test_that("keep_original_cols works", {
  data <- geometry_data(planar_points(cbind(c(3, 5), c(4, 7))))
  res <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(names(res)[1:2], c("geometry", "y"))
  expect_identical(ncol(res), 7L)
})

test_that("trained recipes survive serialization", {
  data <- geometry_data(planar_points(cbind(c(0, 3), c(0, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry) |>
    prep()

  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(rec, path)

  expect_identical(
    bake(readRDS(path), new_data = NULL),
    bake(rec, new_data = NULL)
  )
})

test_that("longitude and latitude errors", {
  data <- geometry_data(planar_points(cbind(1, 2), crs = 4326))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("invalid bbox errors", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_distance_field(rec, geometry, bbox = 1))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_distance_field(
      rec,
      geometry,
      bbox = sf::st_sfc(sf::st_point(), crs = 3857)
    ))
  )
})

test_that("bbox and column must agree on having a CRS", {
  rec <- recipe(y ~ ., data = geometry_data(planar_points(cbind(1, 2))))
  bbox <- sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 1, ymax = 1))

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_distance_field(rec, geometry, bbox = bbox))
  )
})

test_that("non-point and non-geometry columns error", {
  polygon <- sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 3857
  )

  expect_snapshot(
    error = TRUE,
    prep(step_spatial_distance_field(
      recipe(y ~ ., data = geometry_data(polygon)),
      geometry
    ))
  )
  expect_snapshot(
    error = TRUE,
    prep(step_spatial_distance_field(
      recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x
    ))
  )
})

test_that("bake errors when the CRS of new data differs", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4)), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry) |>
    prep()

  new_data <- geometry_data(planar_points(cbind(1, 2), crs = 32615))
  expect_snapshot(
    error = TRUE,
    cnd_class = TRUE,
    bake(rec, new_data = new_data)
  )
})

test_that("prep() records the CRS and anchors of each column", {
  data <- geometry_data(planar_points(cbind(c(0, 6), c(0, 8)), crs = 3857))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry) |>
    prep()

  step <- rec$steps[[1]]
  expect_identical(step$from_crs$geometry, sf::st_crs(3857))
  expect_identical(
    step$anchors$geometry,
    cbind(c(0, 6, 0, 6, 3), c(8, 8, 0, 0, 4))
  )
})

test_that("name collision errors", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  data$geometry_dist_center <- 1
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry)

  expect_snapshot(error = TRUE, prep(rec))
})

test_that("a study area with no width or height warns", {
  vertical <- geometry_data(planar_points(cbind(c(1, 1, 1), c(0, 5, 10))))
  horizontal <- geometry_data(planar_points(cbind(c(0, 5, 10), c(1, 1, 1))))
  single <- geometry_data(planar_points(cbind(1, 2)))

  expect_snapshot(
    prep(step_spatial_distance_field(recipe(y ~ ., data = vertical), geometry))
  )
  expect_snapshot(
    prep(step_spatial_distance_field(
      recipe(y ~ ., data = horizontal),
      geometry
    ))
  )
  expect_snapshot(
    prep(step_spatial_distance_field(recipe(y ~ ., data = single), geometry))
  )
})

test_that("a bbox with no extent warns", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(1, 2))))
  bbox <- sf::st_bbox(
    c(xmin = 0, ymin = 0, xmax = 0, ymax = 5),
    crs = sf::st_crs(3857)
  )

  expect_snapshot(
    cnd_class = TRUE,
    prep(step_spatial_distance_field(
      recipe(y ~ ., data = data),
      geometry,
      bbox = bbox
    ))
  )
})

test_that("tidy method works", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(all_geometry_predictors(), id = "id")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(terms = "all_geometry_predictors()", id = "id")
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(terms = "geometry", id = "id")
  )
})

test_that("required_pkgs() includes sf", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("spatialrecipes", "sf")
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep/bake is a no-op", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), data[, c("geometry", "y")])
  expect_identical(bake(rec, new_data = data), data[, c("geometry", "y")])
})

test_that("empty selection tidy method works", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(id = "id")

  expect <- tibble::tibble(terms = character(), id = character())
  expect_identical(tidy(rec, number = 1), expect)

  rec <- prep(rec)
  expect_identical(tidy(rec, number = 1), expect)
})

test_that("empty printing", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("printing", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("bake method errors when needed non-standard role columns are missing", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(2, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry) |>
    update_role(geometry, new_role = "potato") |>
    update_role_requirements(role = "potato", bake = FALSE)
  rec <- prep(rec, training = data)

  expect_snapshot(error = TRUE, bake(rec, new_data = data[, "y"]))
})

test_that("0 and 1 rows data work in bake method", {
  data <- geometry_data(planar_points(cbind(c(1, 2), c(3, 4))))
  rec <- recipe(y ~ ., data = data) |>
    step_spatial_distance_field(geometry) |>
    prep()

  expect_identical(nrow(bake(rec, data[1, ])), 1L)
  expect_identical(nrow(bake(rec, data[0, ])), 0L)
})
