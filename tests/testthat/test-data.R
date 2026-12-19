test_that("boston_canopy is an sf object in meters", {
  expect_s3_class(boston_canopy, "sf")
  expect_identical(dim(boston_canopy), c(682L, 19L))
  expect_identical(sf::st_crs(boston_canopy)$epsg, 26919L)
  expect_identical(sf::st_crs(boston_canopy)$units_gdal, "metre")
})

test_that("boston_canopy has missing heat as NA, not 0", {
  heat <- sf::st_drop_geometry(boston_canopy)[c("mean_temp", "mean_heat_index")]
  expect_identical(sum(is.na(heat$mean_temp)), 37L)
  expect_identical(is.na(heat$mean_temp), is.na(heat$mean_heat_index))
  expect_gt(min(heat$mean_temp, na.rm = TRUE), 0)
})

test_that("boston_canopy areas are in square meters", {
  area <- as.numeric(sf::st_area(boston_canopy))
  ratio <- boston_canopy$land_area / area
  expect_lt(abs(median(ratio) - 1), 0.01)
})
