library(ggplot2)

# ggplot2 can't draw sf graticules with vctrs when sf is older than 1.1-0
can_plot_sf <- utils::packageVersion("sf") >= "1.1.0"

knitr::opts_chunk$set(
  collapse = TRUE,
  comment = "#>",
  fig.align = "center",
  fig.width = 7,
  fig.height = 4.5,
  dpi = 144,
  out.width = "100%"
)

theme_set(
  theme_minimal(base_size = 11) +
    theme(
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "grey50", linewidth = 0.2),
      plot.background = element_rect(fill = NA, colour = NA),
      panel.background = element_rect(fill = NA, colour = NA),
      legend.position = "bottom",
      legend.key.width = unit(1.6, "cm"),
      legend.key.height = unit(0.3, "cm"),
      legend.title.position = "top",
      legend.title = element_text(size = 9),
      strip.text = element_text(face = "bold")
    )
)

options(
  ggplot2.continuous.colour = "viridis",
  ggplot2.continuous.fill = "viridis"
)

# Reference points are always drawn the same way: a numbered red diamond
geom_refs <- function(refs) {
  refs <- sf::st_sf(i = seq_along(refs), geometry = refs)
  list(
    geom_sf(
      data = refs,
      shape = 23,
      size = 3.5,
      fill = "#D1495B",
      colour = "white",
      stroke = 0.8
    ),
    geom_sf_text(
      data = refs,
      aes(label = i),
      nudge_y = 350,
      size = 3.2,
      fontface = "bold",
      colour = "#D1495B"
    )
  )
}

# Map-like axes: equal aspect, no axis titles
coord_map_like <- function() {
  list(
    coord_sf(datum = NULL),
    labs(x = NULL, y = NULL),
    theme(
      axis.text = element_blank(),
      panel.grid.major = element_blank()
    )
  )
}

navy <- "#2E4057"

# The projected points, the six homes we follow, and the projected references
spatial_context <- function(rec, refs = NULL, n_follow = 6, seed = 1) {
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
    refs = if (!is.null(refs)) sf::st_transform(refs, sf::st_crs(homes))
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

# Every home colored by one value per facet. With `free_scales`, every value
# gets its own plot and color scale, drawn side by side as one image.
plot_value_map <- function(
  ctx,
  values,
  refs = ctx$refs,
  legend = NULL,
  free_scales = FALSE,
  ...
) {
  if (free_scales) {
    plots <- lapply(names(values), \(name) {
      plot_value_map(ctx, values[name], refs = refs, legend = legend) +
        ggtitle(name) +
        theme(
          plot.title = element_text(face = "bold", hjust = 0.5),
          legend.key.width = unit(0.7, "cm")
        )
    })
    return(panels(plots))
  }
  p <- ggplot(stack_homes(ctx$homes, values)) +
    geom_sf(aes(colour = value), size = 0.45)
  if (!is.null(refs)) {
    p <- p + geom_refs(refs)
  }
  p <- p + labs(colour = legend) + coord_map_like()
  if (length(values) > 1) {
    p <- p + facet_wrap(vars(facet), ...)
  }
  p
}

# Several plots in one image, side by side or in a grid, so that they stay
# together however the page is laid out
panels <- function(plots, ncol = length(plots)) {
  nrow <- ceiling(length(plots) / ncol)
  grid::grid.newpage()
  for (i in seq_along(plots)) {
    row <- (i - 1) %/% ncol
    col <- (i - 1) %% ncol
    print(
      plots[[i]],
      vp = grid::viewport(
        x = (col + 0.5) / ncol,
        y = 1 - (row + 0.5) / nrow,
        width = 1 / ncol,
        height = 1 / nrow
      )
    )
  }
  invisible(plots)
}
