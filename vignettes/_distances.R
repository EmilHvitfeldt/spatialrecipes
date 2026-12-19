# Figure helpers for distances.Rmd. They only draw: every number they show
# comes from the baked data passed in.

navy <- "#2E4057"

# The projected points, the six homes we follow, and the projected references
spatial_context <- function(rec, refs, n_follow = 6, seed = 1) {
  homes <- sf::st_as_sf(recipes::bake(recipes::prep(rec), new_data = NULL))

  # One home per k-means cluster, so the followed homes are spread out
  set.seed(seed)
  xy <- sf::st_coordinates(homes)
  centers <- stats::kmeans(xy, centers = n_follow)$centers
  picked <- apply(centers, 1, \(ctr) {
    which.min((xy[, 1] - ctr[1])^2 + (xy[, 2] - ctr[2])^2)
  })

  list(
    homes = homes,
    picked = picked,
    sample_homes = homes[picked, ],
    refs = sf::st_transform(refs, sf::st_crs(homes))
  )
}

# Copies of the homes stacked once per value, for faceting
stack_homes <- function(homes, values) {
  out <- lapply(seq_along(values), \(i) {
    h <- homes
    h$value <- values[[i]]
    h$facet <- names(values)[i]
    h
  })
  out <- sf::st_as_sf(do.call(rbind, out))
  out$facet <- factor(out$facet, levels = names(values))
  out
}

plot_overview <- function(ctx) {
  ggplot() +
    geom_sf(data = ctx$homes, colour = "grey75", size = 0.4) +
    geom_sf(data = ctx$sample_homes, colour = navy, size = 1.6) +
    geom_refs(ctx$refs) +
    coord_map_like()
}

# Straight lines from the followed homes to each reference, labeled in meters
plot_distance_lines <- function(ctx, baked, cols) {
  h <- sf::st_coordinates(ctx$sample_homes)
  r <- sf::st_coordinates(ctx$refs[seq_along(cols)])
  segs <- do.call(
    rbind,
    lapply(seq_along(cols), \(j) {
      data.frame(
        ref = paste("To reference", j),
        x = h[, 1],
        y = h[, 2],
        xend = unname(r[j, 1]),
        yend = unname(r[j, 2]),
        distance = baked[[cols[j]]][ctx$picked]
      )
    })
  )
  # Label near the home end, away from where the lines converge
  segs$lab_x <- segs$x + (segs$xend - segs$x) * 0.3
  segs$lab_y <- segs$y + (segs$yend - segs$y) * 0.3

  ggplot(segs) +
    geom_sf(data = ctx$homes, colour = "grey85", size = 0.3) +
    geom_segment(aes(x, y, xend = xend, yend = yend), colour = "grey40") +
    geom_sf(data = ctx$sample_homes, colour = navy, size = 1.6) +
    geom_label(
      aes(lab_x, lab_y, label = paste0(round(distance), " m")),
      size = 2.6,
      colour = "grey20",
      linewidth = 0,
      label.padding = unit(0.1, "lines"),
      fill = alpha("white", 0.85)
    ) +
    geom_refs(ctx$refs[seq_along(cols)]) +
    facet_wrap(vars(ref)) +
    coord_map_like()
}

# Every home colored by one value per facet
plot_value_map <- function(ctx, values, refs = ctx$refs, legend = NULL, ...) {
  p <- ggplot(stack_homes(ctx$homes, values)) +
    geom_sf(aes(colour = value), size = 0.45) +
    geom_refs(refs) +
    labs(colour = legend) +
    coord_map_like()
  if (length(values) > 1) {
    p <- p + facet_wrap(vars(facet), ...)
  }
  p
}

# Distance to the nearest reference, with lines to the winner for six homes
plot_nearest <- function(ctx, nearest) {
  homes <- ctx$homes
  homes$nearest <- nearest
  winner <- sf::st_nearest_feature(ctx$sample_homes, ctx$refs)
  h <- sf::st_coordinates(ctx$sample_homes)
  r <- sf::st_coordinates(ctx$refs)[winner, ]
  links <- data.frame(x = h[, 1], y = h[, 2], xend = r[, 1], yend = r[, 2])

  ggplot() +
    geom_sf(data = homes, aes(colour = nearest), size = 0.5) +
    geom_segment(
      data = links,
      aes(x, y, xend = xend, yend = yend),
      colour = "white",
      linewidth = 1.1
    ) +
    geom_segment(
      data = links,
      aes(x, y, xend = xend, yend = yend),
      colour = "grey15",
      linewidth = 0.5
    ) +
    geom_sf(data = ctx$sample_homes, colour = "grey15", size = 1.4) +
    geom_refs(ctx$refs) +
    labs(colour = "Distance to nearest (m)") +
    coord_map_like()
}

# A short arrow from each followed home toward the reference, with its bearing
plot_bearing_arrows <- function(ctx, bearing, ref = 1, length = 0.35) {
  h <- sf::st_coordinates(ctx$sample_homes)
  r <- unname(sf::st_coordinates(ctx$refs)[ref, ])
  arrows <- data.frame(
    x = h[, 1],
    y = h[, 2],
    xend = h[, 1] + (r[1] - h[, 1]) * length,
    yend = h[, 2] + (r[2] - h[, 2]) * length,
    bearing = bearing[ctx$picked]
  )

  ggplot() +
    geom_sf(data = ctx$homes, colour = "grey85", size = 0.3) +
    geom_segment(
      data = arrows,
      aes(x, y, xend = xend, yend = yend),
      arrow = arrow(length = unit(0.12, "inches"), type = "closed"),
      colour = navy
    ) +
    geom_text(
      data = arrows,
      aes(x, y, label = paste0(round(bearing) %% 360, "\u00b0")),
      size = 2.7,
      vjust = 1.8,
      colour = "grey20"
    ) +
    geom_refs(ctx$refs[ref]) +
    coord_map_like()
}

# Distances to the corners and center of the bounding box of the points
plot_distance_field <- function(ctx, baked, prefix = "geometry_dist_") {
  anchors <- c(
    topleft = "Top left",
    topright = "Top right",
    bottomleft = "Bottom left",
    bottomright = "Bottom right",
    center = "Center"
  )
  bb <- sf::st_bbox(ctx$homes)
  xy <- rbind(
    c(bb[["xmin"]], bb[["ymax"]]),
    c(bb[["xmax"]], bb[["ymax"]]),
    c(bb[["xmin"]], bb[["ymin"]]),
    c(bb[["xmax"]], bb[["ymin"]]),
    c((bb[["xmin"]] + bb[["xmax"]]) / 2, (bb[["ymin"]] + bb[["ymax"]]) / 2)
  )
  marks <- sf::st_sf(
    facet = factor(anchors, levels = anchors),
    geometry = sf::st_sfc(
      lapply(seq_len(5), \(i) sf::st_point(xy[i, ])),
      crs = sf::st_crs(ctx$homes)
    )
  )
  values <- lapply(names(anchors), \(a) baked[[paste0(prefix, a)]])
  names(values) <- anchors

  ggplot(stack_homes(ctx$homes, values)) +
    geom_sf(aes(colour = value), size = 0.4) +
    geom_sf(
      data = marks,
      shape = 23,
      size = 3.2,
      fill = "#D1495B",
      colour = "white",
      stroke = 0.8
    ) +
    facet_wrap(vars(facet), nrow = 2) +
    labs(colour = "Distance (m)") +
    coord_map_like()
}
