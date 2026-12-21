# Figure helpers for coordinates.Rmd. They only draw: every number they show
# comes from the baked data passed in.

# The followed home, a circle of `radius` meters around it, and the same circle
# in degrees. `deg` and `meters` are baked data with `geometry_x` and
# `geometry_y` columns in degrees and in meters.
plot_units <- function(ctx, deg, meters, radius = 1000, home = 1) {
  circle <- sf::st_buffer(ctx$homes[home, ], radius)
  ring <- \(x) {
    xy <- sf::st_coordinates(sf::st_geometry(x))
    data.frame(x = xy[, 1], y = xy[, 2])
  }
  panel <- \(data, ring_xy, xlab, ylab) {
    ggplot() +
      geom_point(
        data = data,
        aes(geometry_x, geometry_y),
        colour = "grey75",
        size = 0.4
      ) +
      geom_polygon(
        data = ring_xy,
        aes(x, y),
        fill = alpha("#D1495B", 0.25),
        colour = "#D1495B",
        linewidth = 0.6
      ) +
      geom_point(
        data = data[home, ],
        aes(geometry_x, geometry_y),
        colour = navy,
        size = 1.8
      ) +
      coord_fixed() +
      labs(x = xlab, y = ylab) +
      theme(panel.grid.major = element_line(colour = "grey85"))
  }
  list(
    degrees = panel(
      deg,
      ring(sf::st_transform(circle, 4326)),
      "Longitude (degrees)",
      "Latitude (degrees)"
    ),
    meters = panel(
      meters,
      ring(circle),
      "x (meters)",
      "y (meters)"
    )
  )
}

# The original axes and the rotated ones, from the center the step recorded
plot_rotation_axes <- function(ctx, center, angles, length = 2500) {
  rad <- angles * pi / 180
  axes <- rbind(
    data.frame(
      axis = "x",
      angle = "0\u00b0",
      dx = 1,
      dy = 0
    ),
    data.frame(
      axis = "y",
      angle = "0\u00b0",
      dx = 0,
      dy = 1
    ),
    do.call(
      rbind,
      lapply(seq_along(angles), \(i) {
        data.frame(
          axis = c("x", "y"),
          angle = paste0(angles[i], "\u00b0"),
          dx = c(cos(rad[i]), -sin(rad[i])),
          dy = c(sin(rad[i]), cos(rad[i]))
        )
      })
    )
  )
  axes$angle <- factor(axes$angle, levels = unique(axes$angle))
  axes$x <- center[[1]]
  axes$y <- center[[2]]
  axes$xend <- axes$x + axes$dx * length
  axes$yend <- axes$y + axes$dy * length

  ggplot() +
    geom_sf(data = ctx$homes, colour = "grey85", size = 0.3) +
    geom_segment(
      data = axes,
      aes(x, y, xend = xend, yend = yend, colour = angle),
      arrow = arrow(length = unit(0.12, "inches"), type = "closed"),
      linewidth = 0.8
    ) +
    geom_text(
      data = axes,
      aes(xend, yend, label = axis, colour = angle),
      nudge_x = 250,
      nudge_y = 250,
      fontface = "bold",
      show.legend = FALSE
    ) +
    scale_colour_manual(values = c("grey40", "#D1495B", "#00798C")) +
    labs(colour = "Rotation") +
    coord_map_like() +
    theme(legend.key.width = unit(0.8, "cm"))
}

# Points around the equator, with two neighbors across the antimeridian marked.
# `baked` has the longitude and the three sphere coordinates.
plot_antimeridian <- function(baked, marked = c(-175, 175)) {
  baked$marked <- baked$lon %in% marked
  baked <- baked[order(baked$marked), ]
  style <- list(
    scale_colour_manual(values = c("grey70", "#D1495B"), guide = "none"),
    scale_size_manual(values = c(1, 3), guide = "none")
  )

  list(
    longitude = ggplot(baked, aes(lon, 0, colour = marked, size = marked)) +
      geom_point() +
      style +
      scale_x_continuous(breaks = seq(-180, 180, 90)) +
      labs(x = "Longitude (degrees)", y = NULL) +
      theme(
        axis.text.y = element_blank(),
        panel.grid.major.y = element_blank()
      ),
    sphere = ggplot(
      baked,
      aes(geometry_x, geometry_y, colour = marked, size = marked)
    ) +
      geom_point() +
      style +
      coord_fixed() +
      labs(x = "x", y = "y") +
      theme(panel.grid.major = element_line(colour = "grey85"))
  )
}
