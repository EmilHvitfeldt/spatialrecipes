# Prepares `boston_canopy` from the copy shipped in spatialsample, which in
# turn is built from the City of Boston open data (see R/data.R for sources).
#
# Changes from the spatialsample version:
# - Reprojected from EPSG:2249 (NAD83 / Massachusetts Mainland, US survey feet)
#   to EPSG:26919 (NAD83 / UTM zone 19N, meters), so no PROJ network access or
#   extra unit definitions are needed.
# - Area columns converted from square US survey feet to square meters.
# - Missing heat measurements, coded as 0 in the source, are set to NA.

boston_canopy <- spatialsample::boston_canopy

us_ft_to_m <- 1200 / 3937
area_cols <- c(
  "land_area",
  "canopy_gain",
  "canopy_loss",
  "canopy_no_change",
  "canopy_area_2014",
  "canopy_area_2019",
  "change_canopy_area"
)
heat_cols <- c(
  "mean_temp_morning",
  "mean_temp_evening",
  "mean_temp",
  "mean_heat_index_morning",
  "mean_heat_index_evening",
  "mean_heat_index"
)

boston_canopy[area_cols] <- lapply(
  sf::st_drop_geometry(boston_canopy)[area_cols],
  \(x) x * us_ft_to_m^2
)

missing_heat <- boston_canopy$mean_temp == 0
stopifnot(
  identical(missing_heat, boston_canopy$mean_heat_index == 0),
  identical(missing_heat, boston_canopy$mean_temp_morning == 0)
)
boston_canopy[missing_heat, heat_cols] <- NA_real_

boston_canopy <- sf::st_transform(boston_canopy, 26919)

usethis::use_data(boston_canopy, overwrite = TRUE, compress = "xz")
