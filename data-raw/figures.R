# Builds the figures shown on the help pages of the steps, in man/figures/.
# They reuse the plotting helpers of the vignettes, so run this from the root
# of the package after changing a helper.
devtools::load_all(quiet = TRUE)
library(recipes)

source("vignettes/_setup.R")
helpers <- function(file) {
  env <- new.env(parent = globalenv())
  source(file, local = env)
  env
}
distances <- helpers("vignettes/_distances.R")
neighborhoods <- helpers("vignettes/_neighborhoods.R")
coordinates <- helpers("vignettes/_coordinates.R")
regions <- helpers("vignettes/_regions.R")

save_figure <- function(name, plots, width = 6, height = 3.6) {
  path <- file.path("man", "figures", paste0(name, ".png"))
  ragg::agg_png(
    path,
    width = width,
    height = height,
    units = "in",
    res = 144,
    background = "transparent"
  )
  on.exit(dev.off())
  if (inherits(plots, "gg")) {
    print(plots)
  } else {
    grid::grid.newpage()
    n <- length(plots)
    for (i in seq_len(n)) {
      print(plots[[i]], vp = grid::viewport(x = (i - 0.5) / n, width = 1 / n))
    }
  }
}

dir.create("man/figures", showWarnings = FALSE, recursive = TRUE)

# Ames homes -----------------------------------------------------------------
data(ames, package = "modeldata")

refs <- sf::st_sfc(
  sf::st_point(c(-93.6460, 42.0254)),
  sf::st_point(c(-93.6136, 42.0256)),
  sf::st_point(c(-93.6500, 42.0000)),
  sf::st_point(c(-93.6000, 42.0450)),
  crs = 4326
)

point_rec <- recipe(
  Sale_Price ~ Longitude + Latitude + Year_Built,
  data = ames
) |>
  step_sfc_point(lon = Longitude, lat = Latitude)
base_rec <- point_rec |>
  step_spatial_transform(all_geometry_predictors(), crs = 26915)
ctx <- spatial_context(base_rec, refs)
ctx_plain <- spatial_context(base_rec)
bake_with <- \(step_rec) bake(prep(step_rec), new_data = NULL)

# step_sfc_point(): the points on a map
save_figure(
  "step_sfc_point",
  ggplot() +
    geom_sf(data = ctx$homes, colour = navy, size = 0.4) +
    coord_map_like()
)

# step_spatial_transform(): degrees and meters
deg <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_xy(all_geometry_predictors()) |>
  bake_with()
meters <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_xy(all_geometry_predictors(), crs = 26915) |>
  bake_with()
units <- coordinates$plot_units(ctx, deg, meters)
save_figure("step_spatial_transform", units, width = 8, height = 3.4)

# step_spatial_xy(): the two columns as maps
xy <- bake_with(
  base_rec |> step_spatial_xy(all_geometry_predictors())
)
xy_maps <- list(
  plot_value_map(
    ctx_plain,
    list(x = xy$geometry_x),
    refs = NULL,
    legend = "x (m)"
  ),
  plot_value_map(
    ctx_plain,
    list(y = xy$geometry_y),
    refs = NULL,
    legend = "y (m)"
  )
)
save_figure("step_spatial_xy", xy_maps, width = 7, height = 3.4)

# step_spatial_rotate()
rotate_prepped <- prep(
  point_rec |>
    step_spatial_rotate(
      all_geometry_predictors(),
      angles = c(30, 60),
      crs = 26915
    )
)
save_figure(
  "step_spatial_rotate",
  coordinates$plot_rotation_axes(
    ctx_plain,
    rotate_prepped$steps[[2]]$center$geometry,
    c(30, 60)
  )
)

# step_spatial_sphere()
equator <- data.frame(lon = seq(-175, 180, by = 5), lat = 0)
sphere <- recipe(~ lon + lat, data = equator) |>
  step_sfc_point(lon = lon, lat = lat) |>
  step_spatial_sphere(all_geometry_predictors()) |>
  prep() |>
  bake(new_data = equator)
sphere$lon <- equator$lon
save_figure(
  "step_spatial_sphere",
  coordinates$plot_antimeridian(sphere),
  width = 8,
  height = 3.4
)

# step_spatial_distance()
dist <- bake_with(
  base_rec |>
    step_spatial_distance(
      all_geometry_predictors(),
      ref = refs[1:2],
      metric = "euclidean"
    )
)
save_figure(
  "step_spatial_distance",
  distances$plot_distance_lines(
    ctx,
    dist,
    c("geometry_dist_1", "geometry_dist_2")
  )
)

# step_spatial_nearest()
nearest <- bake_with(
  base_rec |>
    step_spatial_nearest(
      all_geometry_predictors(),
      ref = refs,
      metric = "euclidean"
    )
)
save_figure(
  "step_spatial_nearest",
  distances$plot_nearest(ctx, nearest$geometry_nearest_dist)
)

# step_spatial_bearing()
bearing <- bake_with(
  base_rec |> step_spatial_bearing(all_geometry_predictors(), ref = refs[1])
)
save_figure(
  "step_spatial_bearing",
  distances$plot_bearing_arrows(ctx, bearing$geometry_bearing)
)

# step_spatial_distance_field()
field <- bake_with(
  base_rec |> step_spatial_distance_field(all_geometry_predictors())
)
save_figure(
  "step_spatial_distance_field",
  distances$plot_distance_field(ctx_plain, field),
  height = 4.2
)

# Neighborhoods: the homes are their own reference points ---------------------
homes <- sf::st_as_sf(bake_with(base_rec))
ref <- homes[, "Year_Built"]
i <- neighborhoods$center_home(ctx_plain)
radii <- c(250, 500, 1000)

# step_spatial_count()
count <- bake_with(
  base_rec |>
    step_spatial_count(
      all_geometry_predictors(),
      ref = ref,
      radius = radii,
      metric = "euclidean"
    )
)
save_figure(
  "step_spatial_count",
  neighborhoods$plot_neighborhood(
    ctx_plain,
    radii,
    paste(
      c(
        count$geometry_count_250[i],
        count$geometry_count_500[i],
        count$geometry_count_1000[i]
      ),
      "homes"
    )
  ),
  width = 8,
  height = 3.2
)

# step_spatial_kde()
kde <- bake_with(
  base_rec |>
    step_spatial_kde(
      all_geometry_predictors(),
      ref = ref,
      bandwidth = 500,
      metric = "euclidean"
    )
)
save_figure(
  "step_spatial_kde",
  plot_value_map(
    ctx_plain,
    list(kde = kde$geometry_kde_500 * 1e6),
    refs = NULL,
    legend = "Homes per square kilometer"
  )
)

# step_spatial_summarize()
summarized <- bake_with(
  base_rec |>
    step_spatial_summarize(
      all_geometry_predictors(),
      ref = ref,
      ref_attr = "Year_Built",
      radius = radii,
      metric = "euclidean"
    )
)
save_figure(
  "step_spatial_summarize",
  neighborhoods$plot_neighborhood(
    ctx_plain,
    radii,
    paste(
      "mean",
      round(c(
        summarized$geometry_mean_Year_Built_250[i],
        summarized$geometry_mean_Year_Built_500[i],
        summarized$geometry_mean_Year_Built_1000[i]
      ))
    ),
    value = homes$Year_Built,
    legend = "Year built"
  ),
  width = 8,
  height = 3.6
)

# Regions: North Carolina -------------------------------------------------------
nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE) |>
  sf::st_transform(32119)
set.seed(1)
locations <- tibble::tibble(
  id = 1:400,
  geometry = suppressWarnings(sf::st_sample(nc, 400))
)

# step_spatial_join()
joined <- recipe(id ~ geometry, data = locations) |>
  step_spatial_join(geometry, ref = nc, ref_cols = c("NAME", "BIR74")) |>
  bake_with()
save_figure(
  "step_spatial_join",
  regions$plot_join(
    nc,
    sf::st_sf(locations),
    ref_value = nc$BIR74,
    joined = joined$geometry_BIR74,
    legend = "Births in 1974"
  ),
  width = 8,
  height = 3.8
)

# step_spatial_grid()
grid <- recipe(id ~ geometry, data = locations) |>
  step_spatial_grid(geometry, type = "s2", resolution = c(4, 6, 8)) |>
  bake_with()
save_figure(
  "step_spatial_grid",
  regions$plot_grid_cells(
    sf::st_sf(locations),
    grid,
    c(
      "Resolution 4" = "geometry_s2_4",
      "Resolution 6" = "geometry_s2_6",
      "Resolution 8" = "geometry_s2_8"
    ),
    crs = sf::st_crs(nc)
  ),
  width = 8,
  height = 3.4
)

# step_spatial_measures()
county_data <- tibble::as_tibble(nc[, "NAME"])
measures <- recipe(NAME ~ geometry, data = county_data) |>
  step_spatial_measures(
    geometry,
    measures = c("area", "perimeter", "vertex_count")
  ) |>
  bake_with()
save_figure(
  "step_spatial_measures",
  regions$plot_county_maps(
    nc,
    list(
      "Area (km\u00b2)" = measures$geometry_area / 1e6,
      "Perimeter (km)" = measures$geometry_perimeter / 1e3,
      "Vertices" = measures$geometry_vertex_count
    )
  ),
  width = 9,
  height = 3
)

# step_spatial_shape()
shape <- recipe(NAME ~ geometry, data = county_data) |>
  step_spatial_shape(geometry, metrics = c("elongation", "orientation")) |>
  bake_with()
save_figure(
  "step_spatial_shape",
  regions$plot_orientation(
    nc,
    shape$geometry_orientation,
    shape$geometry_elongation
  ),
  height = 3.4
)
