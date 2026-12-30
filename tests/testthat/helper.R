ames_points <- function() {
  sf::st_as_sf(
    modeldata::ames[, c(
      "Sale_Price",
      "Year_Built",
      "Neighborhood",
      "Longitude",
      "Latitude"
    )],
    coords = c("Longitude", "Latitude"),
    crs = 4326
  )
}

ames_reference_split <- function(n = 100, seed = 1) {
  ames <- modeldata::ames
  withr::with_seed(seed, {
    idx <- sample(nrow(ames), n)
  })
  list(
    data = ames[-idx, ],
    reference = ames_points()[idx, ]
  )
}

ames_reference_polygons <- function() {
  pts <- ames_points()
  groups <- split(sf::st_geometry(pts), pts$Neighborhood)
  groups <- groups[lengths(groups) >= 3]
  hulls <- lapply(groups, \(x) sf::st_convex_hull(sf::st_union(x))[[1]])
  sf::st_sf(
    Neighborhood = names(hulls),
    geometry = sf::st_sfc(hulls, crs = 4326)
  )
}

ames_fixed_points <- function() {
  sf::st_sfc(
    sf::st_point(c(-93.6460, 42.0254)),
    sf::st_point(c(-93.6136, 42.0256)),
    crs = 4326
  )
}

planar_points <- function(xy, crs = 3857) {
  sf::st_sfc(lapply(seq_len(nrow(xy)), \(i) sf::st_point(xy[i, ])), crs = crs)
}

planar_sf <- function(xy, value, crs = 3857) {
  sf::st_sf(value = value, geometry = planar_points(xy, crs = crs))
}

square_polygon <- function(size = 1) {
  sf::st_polygon(list(rbind(
    c(0, 0),
    c(size, 0),
    c(size, size),
    c(0, size),
    c(0, 0)
  )))
}

mixed_geometries <- function(crs = 3857) {
  hole <- rbind(c(1, 1), c(2, 1), c(2, 2), c(1, 2), c(1, 1))
  sf::st_sfc(
    square_polygon(1),
    sf::st_polygon(list(square_polygon(4)[[1]], hole)),
    sf::st_multipolygon(list(square_polygon(1), square_polygon(2))),
    sf::st_linestring(rbind(c(0, 0), c(3, 4))),
    sf::st_multilinestring(list(
      rbind(c(0, 0), c(0, 1)),
      rbind(c(0, 0), c(1, 0), c(1, 1))
    )),
    sf::st_point(c(1, 1)),
    sf::st_geometrycollection(list(sf::st_point(c(1, 1)))),
    sf::st_polygon(),
    crs = crs
  )
}

geometry_data <- function(geometry) {
  tibble::tibble(y = seq_along(geometry), geometry = geometry)
}

rectangle_polygon <- function(width, height) {
  sf::st_polygon(list(rbind(
    c(0, 0),
    c(width, 0),
    c(width, height),
    c(0, height),
    c(0, 0)
  )))
}

tilted_rectangle <- function(bearing, long = 4, short = 1) {
  r <- bearing * pi / 180
  u <- c(sin(r), cos(r)) * long
  v <- c(cos(r), -sin(r)) * short
  sf::st_polygon(list(rbind(c(0, 0), u, u + v, v, c(0, 0))))
}

shape_geometries <- function(crs = 3857) {
  sf::st_sfc(
    square_polygon(1),
    rectangle_polygon(4, 1),
    rectangle_polygon(1, 4),
    sf::st_linestring(rbind(c(0, 0), c(3, 4))),
    sf::st_linestring(rbind(c(0, 0), c(3, 0), c(3, 4))),
    sf::st_point(c(1, 1)),
    sf::st_polygon(),
    crs = crs
  )
}

grid_points <- function(crs = 4326) {
  sf::st_sfc(
    sf::st_point(c(-93.650, 42.030)),
    sf::st_point(c(-93.649, 42.031)),
    sf::st_point(c(-93.200, 42.500)),
    sf::st_point(c(2.350, 48.850)),
    sf::st_point(),
    sf::st_point(c(200, 95)),
    crs = crs
  )
}

two_squares <- function(crs = 3857) {
  sf::st_sf(
    name = c("a", "b"),
    size = c(1.5, 2.5),
    flag = c(TRUE, FALSE),
    geometry = sf::st_sfc(
      square_polygon(1),
      sf::st_polygon(list(rbind(
        c(2, 0),
        c(3, 0),
        c(3, 1),
        c(2, 1),
        c(2, 0)
      ))),
      crs = crs
    )
  )
}

join_data <- function(crs = 3857) {
  geometry_data(planar_points(
    rbind(c(0.5, 0.5), c(2.5, 0.5), c(5, 5), c(1, 0.5)),
    crs = crs
  ))
}
