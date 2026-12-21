# Figure helpers for regions.Rmd. They only draw: every number they show comes
# from the baked data passed in.

# The county attribute, and the same value carried to the locations by the join
plot_join <- function(counties, points, ref_value, joined, legend = NULL) {
  facets <- c("Counties", "Locations with the joined value")
  filled <- counties[, character(0)]
  filled$value <- ref_value
  filled$facet <- factor(facets[1], levels = facets)
  outline <- counties[, character(0)]
  outline$facet <- factor(facets[2], levels = facets)
  points$value <- joined
  points$facet <- factor(facets[2], levels = facets)

  ggplot() +
    geom_sf(
      data = filled,
      aes(fill = value),
      colour = "white",
      linewidth = 0.2
    ) +
    geom_sf(data = outline, fill = NA, colour = "grey60", linewidth = 0.2) +
    geom_sf(
      data = points,
      aes(fill = value),
      shape = 21,
      colour = "white",
      stroke = 0.2,
      size = 1.6
    ) +
    facet_wrap(vars(facet)) +
    labs(fill = legend) +
    coord_map_like()
}

# Grid cells as outlines, filled by the number of locations in each cell
plot_grid_cells <- function(points, baked, columns, crs, outline = NULL) {
  cells <- lapply(seq_along(columns), \(i) {
    col <- baked[[columns[i]]]
    tokens <- levels(col)
    polys <- sf::st_as_sfc(s2::s2_cell_polygon(s2::as_s2_cell(tokens)))
    out <- sf::st_sf(
      n = as.integer(table(col)[tokens]),
      facet = names(columns)[i],
      geometry = sf::st_transform(polys, crs)
    )
    out
  })
  cells <- do.call(rbind, cells)
  cells$facet <- factor(cells$facet, levels = names(columns))

  pts <- do.call(
    rbind,
    lapply(names(columns), \(f) {
      out <- points
      out$facet <- factor(f, levels = names(columns))
      out
    })
  )

  ggplot() +
    geom_sf(data = cells, aes(fill = n), alpha = 0.55, colour = "grey30") +
    geom_sf(data = pts, colour = navy, size = 0.4) +
    facet_wrap(vars(facet), nrow = 1) +
    labs(fill = "Locations in the cell") +
    labs(x = NULL, y = NULL) +
    theme(axis.text = element_blank(), panel.grid.major = element_blank()) +
    coord_sf(
      datum = NULL,
      xlim = sf::st_bbox(points)[c("xmin", "xmax")],
      ylim = sf::st_bbox(points)[c("ymin", "ymax")]
    )
}

# One map of the counties per value
plot_county_values <- function(counties, values, legend = NULL, ...) {
  stacked <- do.call(
    rbind,
    lapply(seq_along(values), \(i) {
      out <- counties[, character(0)]
      out$value <- values[[i]]
      out$facet <- factor(names(values)[i], levels = names(values))
      out
    })
  )
  ggplot(stacked) +
    geom_sf(aes(fill = value), colour = "white", linewidth = 0.2) +
    facet_wrap(vars(facet), ...) +
    labs(fill = legend) +
    coord_map_like()
}

# A short line through the middle of each county along its orientation, in
# degrees clockwise from north, colored by how elongated the county is
plot_orientation <- function(
  counties,
  orientation,
  elongation,
  length = 30000
) {
  mid <- sf::st_coordinates(sf::st_centroid(sf::st_geometry(counties)))
  rad <- orientation * pi / 180
  ticks <- data.frame(
    x = mid[, 1] - sin(rad) * length / 2,
    y = mid[, 2] - cos(rad) * length / 2,
    xend = mid[, 1] + sin(rad) * length / 2,
    yend = mid[, 2] + cos(rad) * length / 2,
    elongation = elongation
  )
  ggplot() +
    geom_sf(data = counties, fill = NA, colour = "grey75", linewidth = 0.3) +
    geom_segment(
      data = ticks,
      aes(x, y, xend = xend, yend = yend, colour = elongation),
      linewidth = 0.9
    ) +
    labs(colour = "Elongation") +
    coord_map_like()
}

# Lines side by side, each labeled with its length and sinuosity
plot_lines <- function(lines, baked) {
  coords <- sf::st_coordinates(lines)
  data <- data.frame(
    x = coords[, 1],
    y = coords[, 2],
    line = factor(coords[, "L1"], labels = lines$name)
  )
  labels <- data.frame(
    line = factor(lines$name, levels = lines$name),
    label = paste0(
      "length ",
      round(baked$geometry_length / 1000, 1),
      " km\nsinuosity ",
      round(baked$geometry_sinuosity, 2)
    )
  )
  ggplot(data, aes(x, y)) +
    geom_path(colour = navy, linewidth = 1) +
    geom_text(
      data = labels,
      aes(x = 5000, y = -6500, label = label),
      size = 3,
      colour = "grey20"
    ) +
    facet_wrap(vars(line), nrow = 1) +
    coord_fixed(ylim = c(-8000, 6000)) +
    labs(x = NULL, y = NULL) +
    theme(axis.text = element_blank(), panel.grid.major = element_blank())
}

# One map per value, each with its own scale, for values in different units
plot_county_maps <- function(counties, values) {
  lapply(names(values), \(name) {
    out <- counties[, character(0)]
    out$value <- values[[name]]
    ggplot(out) +
      geom_sf(aes(fill = value), colour = "white", linewidth = 0.15) +
      labs(fill = name) +
      coord_map_like() +
      theme(
        legend.key.width = unit(0.9, "cm"),
        legend.text = element_text(size = 7)
      )
  })
}
