library(ggplot2)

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
