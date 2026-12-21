# Figure helpers for coordinates.Rmd. They only draw: every number they show
# comes from the baked data passed in.

# Which homes fall inside a circle around the followed home, with the radius
# given in meters and given in degrees (the same number of degrees on both
# axes, sized as `radius` meters of latitude). `deg` and `meters` are baked
# data with `geometry_x` and `geometry_y` columns in degrees and in meters.
# Homes are colored by which of the two circles contain them.
plot_units <- function(ctx, deg, meters, radius = 1000, home = 1) {
  radius_deg <- radius / 111195
  dist_m <- sqrt(
    (meters$geometry_x - meters$geometry_x[home])^2 +
      (meters$geometry_y - meters$geometry_y[home])^2
  )
  dist_deg <- sqrt(
    (deg$geometry_x - deg$geometry_x[home])^2 +
      (deg$geometry_y - deg$geometry_y[home])^2
  )
  in_m <- dist_m <= radius
  in_deg <- dist_deg <= radius_deg
  labels <- c(
    both = "Inside both circles",
    meters = "Only inside the circle in meters",
    degrees = "Only inside the circle in degrees",
    none = "Outside"
  )
  group <- ifelse(
    in_m & in_deg,
    "both",
    ifelse(in_m, "meters", ifelse(in_deg, "degrees", "none"))
  )
  group <- factor(group, levels = names(labels), labels = labels)

  angle <- seq(0, 2 * pi, length.out = 200)
  ring_deg <- data.frame(
    x = deg$geometry_x[home] + radius_deg * cos(angle),
    y = deg$geometry_y[home] + radius_deg * sin(angle)
  )
  ring_m <- data.frame(
    x = meters$geometry_x[home] + radius * cos(angle),
    y = meters$geometry_y[home] + radius * sin(angle)
  )

  panel <- \(data, ring_xy, xlab, ylab, title) {
    data$group <- group
    ggplot() +
      geom_point(
        data = data[order(data$group == labels[["none"]], decreasing = TRUE), ],
        aes(geometry_x, geometry_y, colour = group),
        size = 0.6
      ) +
      geom_polygon(
        data = ring_xy,
        aes(x, y),
        fill = NA,
        colour = "#D1495B",
        linewidth = 0.6
      ) +
      geom_point(
        data = data[home, ],
        aes(geometry_x, geometry_y),
        colour = "black",
        size = 1.8
      ) +
      scale_colour_manual(
        values = c(
          "Inside both circles" = "#D1495B",
          "Only inside the circle in meters" = "#EDAE49",
          "Only inside the circle in degrees" = "#00798C",
          "Outside" = "grey75"
        ),
        drop = TRUE
      ) +
      guides(colour = guide_legend(nrow = 2, override.aes = list(size = 2))) +
      coord_fixed() +
      labs(x = xlab, y = ylab, title = title, colour = NULL) +
      theme(
        panel.grid.major = element_line(colour = "grey85"),
        plot.title = element_text(face = "bold", hjust = 0.5)
      )
  }
  list(
    degrees = panel(
      deg,
      ring_deg,
      "Longitude (degrees)",
      "Latitude (degrees)",
      paste0(
        "Radius of ",
        signif(radius_deg, 2),
        " degrees: ",
        sum(in_deg),
        " homes"
      )
    ),
    meters = panel(
      meters,
      ring_m,
      "x (meters)",
      "y (meters)",
      paste0("Radius of ", radius, " meters: ", sum(in_m), " homes")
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
