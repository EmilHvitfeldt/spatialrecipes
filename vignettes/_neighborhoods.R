# Figure helpers for neighborhoods.Rmd. They only draw: every number they show
# comes from the baked data passed in.

# The followed home has a fairly crowded neighborhood: the one whose number of
# homes within 500 m is closest to the 80th percentile
center_home <- function(ctx) {
  near <- lengths(sf::st_is_within_distance(ctx$homes, ctx$homes, 500))
  which.min(abs(near - stats::quantile(near, 0.8)))
}

# The followed home is called A, in the figures and in the tables
home_label <- function(ctx, colour = navy) {
  xy <- sf::st_coordinates(ctx$homes[center_home(ctx), ])
  geom_text(
    data = data.frame(x = xy[1], y = xy[2], label = "A"),
    aes(x, y, label = label),
    nudge_y = 120,
    nudge_x = -120,
    fontface = "bold",
    size = 3.6,
    colour = colour
  )
}

# The new columns of the baked data for the followed home, with its name
followed <- function(ctx, baked) {
  new <- baked[center_home(ctx), grepl("^geometry_", names(baked))]
  tibble::add_column(new, home = "A", .before = 1)
}

plot_overview <- function(ctx) {
  ggplot() +
    geom_sf(data = ctx$homes, colour = "grey75", size = 0.4) +
    geom_sf(data = ctx$homes[center_home(ctx), ], colour = navy, size = 2.2) +
    home_label(ctx) +
    coord_map_like()
}

# One home with a circle per radius. The homes within the circle are colored by
# `value` (or navy), and each panel is labeled with a number from the baked data.
plot_neighborhood <- function(
  ctx,
  radii,
  labels,
  value = NULL,
  legend = NULL
) {
  i <- center_home(ctx)
  home <- ctx$homes[i, ]
  d <- as.numeric(sf::st_distance(home, ctx$homes))
  facets <- factor(paste(radii, "m"), levels = paste(radii, "m"))

  circles <- sf::st_sf(
    facet = facets,
    label = labels,
    geometry = sf::st_sfc(
      lapply(radii, \(r) sf::st_geometry(sf::st_buffer(home, r))[[1]]),
      crs = sf::st_crs(home)
    )
  )
  near <- do.call(
    rbind,
    lapply(seq_along(radii), \(j) {
      keep <- ctx$homes[d > 0 & d <= radii[j], ]
      keep$facet <- facets[j]
      keep$value <- if (is.null(value)) {
        NA_real_
      } else {
        value[d > 0 & d <= radii[j]]
      }
      keep
    })
  )
  far <- do.call(
    rbind,
    lapply(seq_along(radii), \(j) {
      out <- ctx$homes
      out$facet <- facets[j]
      out
    })
  )
  box <- sf::st_bbox(circles[length(radii), ])
  top <- sf::st_sf(
    facet = facets,
    label = labels,
    geometry = sf::st_sfc(
      lapply(radii, \(r) sf::st_point(sf::st_coordinates(home) + c(0, r + 60))),
      crs = sf::st_crs(home)
    )
  )

  p <- ggplot() +
    geom_sf(data = far, colour = "grey85", size = 0.4) +
    geom_sf(data = circles, fill = NA, colour = "grey30", linewidth = 0.5)
  if (is.null(value)) {
    p <- p + geom_sf(data = near, colour = navy, size = 0.7)
  } else {
    p <- p +
      geom_sf(data = near, aes(colour = value), size = 0.9) +
      labs(colour = legend)
  }
  p +
    geom_sf(data = home, colour = "#D1495B", size = 2.4) +
    home_label(ctx, colour = "#D1495B") +
    geom_sf_label(
      data = top,
      aes(label = label),
      size = 3,
      colour = "grey20",
      linewidth = 0,
      fill = alpha("white", 0.85),
      label.padding = unit(0.15, "lines")
    ) +
    facet_wrap(vars(facet)) +
    coord_sf(
      datum = NULL,
      xlim = box[c("xmin", "xmax")] + c(-80, 80),
      ylim = box[c("ymin", "ymax")] + c(-80, 180)
    ) +
    labs(x = NULL, y = NULL) +
    theme(axis.text = element_blank(), panel.grid.major = element_blank())
}

# The contribution of one reference point at increasing distances, one curve per
# kernel. The curves come from baking the step on points along a line.
plot_kernels <- function(bandwidth = 1000) {
  kernels <- c("gaussian", "epanechnikov", "quartic", "triangular", "uniform")
  dist <- seq(10, 2.5 * bandwidth, length.out = 400)
  pts <- tibble::tibble(x = dist, y = 0)
  origin <- sf::st_sfc(sf::st_point(c(0, 0)), crs = 26915)

  curves <- do.call(
    rbind,
    lapply(kernels, \(k) {
      rec <- recipes::recipe(~ x + y, data = pts) |>
        step_sfc_point(lon = x, lat = y, crs = 26915) |>
        step_spatial_kde(
          all_geometry_predictors(),
          ref = origin,
          bandwidth = bandwidth,
          kernel = k,
          metric = "euclidean"
        )
      baked <- recipes::bake(recipes::prep(rec), new_data = NULL)
      data.frame(
        kernel = k,
        distance = dist,
        density = baked[[paste0("geometry_kde_", bandwidth)]] * 1e6
      )
    })
  )
  curves$kernel <- factor(curves$kernel, levels = kernels)

  ggplot(curves, aes(distance, density, colour = kernel)) +
    geom_line(linewidth = 0.8) +
    scale_colour_manual(
      values = c("#2E4057", "#D1495B", "#EDAE49", "#00798C", "#8D8D8D")
    ) +
    labs(
      x = "Distance to the reference point (m)",
      y = "Density contributed (per km\u00b2)",
      colour = NULL
    ) +
    theme(
      legend.key.width = unit(0.8, "cm"),
      legend.title.position = "top"
    )
}
