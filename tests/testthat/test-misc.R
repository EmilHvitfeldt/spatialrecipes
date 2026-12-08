test_that("record_crs() records the CRS of each sfc column", {
  df <- tibble::tibble(
    a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326),
    b = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4269)
  )

  expect_identical(
    record_crs(df, c("a", "b")),
    list(a = sf::st_crs(4326), b = sf::st_crs(4269))
  )
})

test_that("record_crs() errors on non-sfc columns", {
  df <- tibble::tibble(a = 1:2)

  expect_snapshot(error = TRUE, record_crs(df, "a"))
})

test_that("record_crs() errors on missing columns", {
  df <- tibble::tibble(a = 1:2)

  expect_snapshot(error = TRUE, record_crs(df, "typo"))
  expect_error(record_crs(df, "typo"), class = "spatialrecipes_crs_column")
})

test_that("check_crs() errors on unnamed crs", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))

  expect_snapshot(error = TRUE, check_crs(df, list(sf::st_crs(4326))))
})

test_that("crs_equal() treats equivalent CRS definitions as equal", {
  expect_identical(crs_equal(sf::st_crs(4326), sf::st_crs("EPSG:4326")), TRUE)
  expect_identical(
    crs_equal(sf::st_crs(4326), sf::st_crs(sf::st_crs(4326)$wkt)),
    TRUE
  )
  expect_identical(crs_equal(sf::st_crs(4326), sf::st_crs(4269)), FALSE)
})

test_that("crs_label() handles long inputs and missing names", {
  long <- sf::st_crs(sf::st_crs(4326)$wkt)

  expect_identical(crs_label(long), "WGS 84")
  expect_identical(crs_label(sf::st_crs(NA)), "no CRS")
})

test_that("check_crs() passes when the CRS matches", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(df, "a")

  expect_identical(check_crs(df, crs), df)
})

test_that("check_crs() errors when the CRS differs", {
  train <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(train, "a")
  new <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4269))
  none <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2))))

  expect_snapshot(error = TRUE, check_crs(new, crs))
  expect_snapshot(error = TRUE, check_crs(none, crs))
  expect_error(check_crs(new, crs), class = "spatialrecipes_crs_mismatch")
})

test_that("check_crs() passes when both CRSs are missing", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2))))
  crs <- record_crs(df, "a")

  expect_identical(check_crs(df, crs), df)
})

test_that("check_crs() errors when the column is missing or not sfc", {
  train <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(train, "a")

  expect_snapshot(error = TRUE, check_crs(tibble::tibble(b = 1), crs))
  expect_snapshot(error = TRUE, check_crs(tibble::tibble(a = 1), crs))
  expect_error(
    check_crs(tibble::tibble(a = 1), crs),
    class = "spatialrecipes_crs_column"
  )
})

test_that("check_same_crs() and references_in_crs() accept NULL", {
  df <- tibble::tibble(a = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  crs <- record_crs(df, "a")

  expect_identical(check_same_crs(crs, "a", NULL), crs)
  expect_null(references_in_crs(NULL, crs))
})

test_that("nearest_reference() handles chunks and edge cases", {
  xy <- cbind(c(1, 5, NA, 9, 2), c(2, 6, NA, 10, 2))
  ref_xy <- cbind(c(0, 4, 9), c(0, 4, 9))

  expected <- nearest_reference(xy, ref_xy, "euclidean")
  expect_identical(expected, c(sqrt(5), sqrt(5), NA, 1, sqrt(8)))
  expect_identical(
    nearest_reference(xy, ref_xy, "euclidean", max_cells = 6),
    expected
  )
  expect_identical(
    nearest_reference(xy, ref_xy, "euclidean", max_cells = 1),
    expected
  )
  expect_identical(
    nearest_reference(xy[3, , drop = FALSE], ref_xy, "euclidean"),
    NA_real_
  )
  expect_identical(
    nearest_reference(xy[0, , drop = FALSE], ref_xy, "euclidean"),
    numeric()
  )
})

test_that("nearest_reference() ignores non-finite reference points", {
  xy <- cbind(c(1, 5), c(2, 6))

  expect_identical(
    nearest_reference(xy, cbind(c(0, NaN), c(0, NaN)), "euclidean"),
    c(sqrt(5), sqrt(61))
  )
  expect_identical(
    nearest_reference(xy, cbind(NaN, NaN), "euclidean"),
    c(NA_real_, NA_real_)
  )
})

test_that("dedupe_references() stores each distinct reference once", {
  a <- planar_points(cbind(0, 0))
  b <- planar_points(cbind(1, 1))

  res <- dedupe_references(list(x = a, y = b, z = a))
  expect_identical(res$ref, list(a, b))
  expect_identical(res$index, c(x = 1L, y = 2L, z = 1L))
})
