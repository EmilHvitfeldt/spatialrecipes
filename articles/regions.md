# Regions: joins, grids and shapes

Places belong to regions: a county, a district, a grid cell. Regions
also have a size and a shape, which can say something about what is
inside them. This article shows visually how the steps that work with
regions work.

``` r

library(spatialrecipes)
library(recipes)
```

## The setup

We use the 100 counties of North Carolina that ship with sf, projected
to the state plane CRS, where the unit is meters. They have attributes,
for example the number of births in 1974.

``` r

nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE) |>
  sf::st_transform(32119)
```

To have something to join, we scatter 400 random locations over the
state. They stand in for observations such as sales or sensors.

``` r

set.seed(1)
locations <- tibble::tibble(
  id = 1:400,
  geometry = suppressWarnings(sf::st_sample(nc, 400))
)
```

![Map of the 100 counties of North Carolina outlined in grey, with 400
dark points scattered over
them.](regions_files/figure-html/setup-map-1.png)

## Attributes from polygons

[`step_spatial_join()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_join.md)
finds the polygon each location falls in and copies the attributes you
ask for onto the row.

``` r

join_rec <- recipe(id ~ geometry, data = locations) |>
  step_spatial_join(
    geometry,
    ref = nc,
    ref_cols = c("NAME", "BIR74")
  )

join_baked <- bake(prep(join_rec), new_data = NULL)
join_baked
#> # A tibble: 400 × 3
#>       id geometry_NAME geometry_BIR74
#>    <int> <fct>                  <dbl>
#>  1     1 Avery                    781
#>  2     2 Hyde                     338
#>  3     3 Bladen                  1782
#>  4     4 Buncombe                7515
#>  5     5 Madison                  765
#>  6     6 Sampson                 3025
#>  7     7 Wilkes                  3146
#>  8     8 Randolph                4456
#>  9     9 Pender                  1228
#> 10    10 Bladen                  1782
#> # ℹ 390 more rows
```

Every location now knows its county and the county’s number of births.
Text columns become factors, and numbers stay numbers.

![Two maps of North Carolina side by side. On the left, the counties are
filled by the number of births in 1974. On the right, 400 points are
colored by the same number, so every point has the color of the county
it is in.](regions_files/figure-html/join-map-1.png)

Locations that are in no polygon get `NA`. When one lies in several
(overlapping polygons, or on a shared edge), `multiple = "first"` picks
the first polygon in `ref` and `multiple = "error"` stops instead.
`predicate` changes the relation, for example `"within"`.

## Cells instead of polygons

Often there are no polygons to join.
[`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md)
assigns each location to a cell of a global grid instead, either S2
cells or geohashes. The cell is a factor that a later step can encode.

``` r

grid_rec <- recipe(id ~ geometry, data = locations) |>
  step_spatial_grid(geometry, type = "s2", resolution = c(4, 6, 8))

grid_baked <- bake(prep(grid_rec), new_data = NULL)
grid_baked
#> # A tibble: 400 × 4
#>       id geometry_s2_4 geometry_s2_6 geometry_s2_8
#>    <int> <fct>         <fct>         <fct>        
#>  1     1 885           8851          88509        
#>  2     2 89b           89a5          89a59        
#>  3     3 89b           89ab          89aa5        
#>  4     4 885           885b          885a1        
#>  5     5 885           885b          885a3        
#>  6     6 89b           89ab          89abf        
#>  7     7 885           8851          88517        
#>  8     8 885           8853          88537        
#>  9     9 89b           89ab          89abd        
#> 10    10 89b           89ab          89abb        
#> # ℹ 390 more rows
```

A larger resolution means smaller cells. Giving several resolutions
returns one column for each, and the cells are nested, so a coarse cell
contains the finer ones.

![Three maps of North Carolina, each with the 400 points over a grid of
cells. The grid has 3 cells at resolution 4, 14 at resolution 6 and 115
at resolution 8, and the maps are cropped to the points. The cells are
filled by how many points they hold, and the small cells hold
few.](regions_files/figure-html/grid-cells-1.png)

Only cells that hold a training location become levels, so a new
location in an empty cell gets `NA`.
[`step_unknown()`](https://recipes.tidymodels.org/reference/step_unknown.html)
gives those a level. The resolution is tunable with
[`grid_resolution()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/grid_resolution.md).

## How big, and what shape

Polygons have a size, and a shape, even when they are not joined to
anything. Here the counties are the rows.
[`step_spatial_measures()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_measures.md)
measures their area, perimeter and number of vertices.

``` r

county_data <- tibble::as_tibble(nc[, "NAME"])

measures_rec <- recipe(NAME ~ geometry, data = county_data) |>
  step_spatial_measures(
    geometry,
    measures = c("area", "perimeter", "vertex_count")
  )

measures_baked <- bake(prep(measures_rec), new_data = NULL)
measures_baked
#> # A tibble: 100 × 4
#>    NAME        geometry_area geometry_perimeter geometry_vertex_count
#>    <fct>               <dbl>              <dbl>                 <dbl>
#>  1 Ashe          1137590142.            141678.                    27
#>  2 Alleghany      611196991.            119942.                    26
#>  3 Surry         1423728763.            160511.                    28
#>  4 Currituck      694661115.            301539.                    38
#>  5 Northampton   1520991764.            211973.                    34
#>  6 Hertford       967855261.            160904.                    22
#>  7 Camden         616042081.            150508.                    24
#>  8 Gates          903814094.            123274.                    17
#>  9 Warren        1179531734.            141095.                    14
#> 10 Stokes        1232968370.            140633.                     6
#> # ℹ 90 more rows
```

![Three maps of North Carolina counties side by side, colored by area,
by perimeter and by the number of vertices of their outline. The largest
counties by area are in the southeast, and a block of counties in the
north-central part has the fewest
vertices.](regions_files/figure-html/measures-map-1.png)

[`step_spatial_shape()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_shape.md)
describes how the polygon is shaped, independent of its size. Several
metrics are built in, and each is on a scale from 0 to 1. Polsby-Popper
and Reock are 1 for a circle, and elongation is 0 for a square and 1 for
a line.

``` r

shape_rec <- recipe(NAME ~ geometry, data = county_data) |>
  step_spatial_shape(
    geometry,
    metrics = c("polsby_popper", "reock", "elongation", "orientation")
  )

shape_baked <- bake(prep(shape_rec), new_data = NULL)
shape_baked
#> # A tibble: 100 × 5
#>    NAME        geometry_polsby_popper geometry_reock geometry_elongation
#>    <fct>                        <dbl>          <dbl>               <dbl>
#>  1 Ashe                        0.712           0.655              0.152 
#>  2 Alleghany                   0.534           0.458              0.425 
#>  3 Surry                       0.694           0.627              0.223 
#>  4 Currituck                   0.0960          0.172              0.567 
#>  5 Northampton                 0.425           0.341              0.388 
#>  6 Hertford                    0.470           0.426              0.214 
#>  7 Camden                      0.342           0.172              0.794 
#>  8 Gates                       0.747           0.538              0.347 
#>  9 Warren                      0.745           0.609              0.0443
#> 10 Stokes                      0.783           0.627              0.144 
#> # ℹ 90 more rows
#> # ℹ 1 more variable: geometry_orientation <dbl>
```

![Three maps of North Carolina counties, colored by the Polsby-Popper
score, the Reock score and the elongation. Counties with simple, boxy
outlines in the north score highest on Polsby-Popper, and the elongation
is highest in a few counties in the
northeast.](regions_files/figure-html/shape-map-1.png)

The orientation is the direction of the long side of the county, in
degrees clockwise from north. Every county below has a line along its
orientation. A nearly square county has no clear direction, so look at
the lines of the elongated ones.

![Map of North Carolina counties with a short line through the middle of
each, along the direction of the long side of the county. The lines are
colored by elongation.](regions_files/figure-html/orientation-map-1.png)

`output = "sincos"` returns the sine and cosine of twice the
orientation, so 0 and 179 degrees, which are nearly the same direction,
are no longer far apart.

### Lines

Lines are measured by `"length"` and described by `"sinuosity"`, the
length divided by the straight-line distance between the ends. A
straight line has a sinuosity of 1, and the more it winds, the larger it
gets.

``` r

x <- seq(0, 10000, length.out = 100)
wave <- \(amplitude) {
  sf::st_linestring(cbind(x, amplitude * sin(x / 10000 * 4 * pi)))
}
lines <- sf::st_sf(
  name = c("Straight", "Gentle", "Winding"),
  geometry = sf::st_sfc(wave(0), wave(1000), wave(3000), crs = 3857)
)

lines_rec <- recipe(name ~ geometry, data = tibble::as_tibble(lines)) |>
  step_spatial_measures(
    geometry,
    measures = "length",
    keep_original_cols = TRUE
  ) |>
  step_spatial_shape(geometry, metrics = "sinuosity")

lines_baked <- bake(prep(lines_rec), new_data = NULL)
lines_baked
#> # A tibble: 3 × 3
#>   name     geometry_length geometry_sinuosity
#>   <fct>              <dbl>              <dbl>
#> 1 Straight          10000                1   
#> 2 Gentle            13203.               1.32
#> 3 Winding           26684.               2.67
```

![Three lines side by side, a straight one, a gently winding one and a
strongly winding one, each labeled with its length and its sinuosity.
The sinuosity grows from 1 for the straight line to 2.67 for the winding
one.](regions_files/figure-html/lines-1.png)

The first step keeps the geometry with `keep_original_cols = TRUE`,
since the second step needs it too.

### Clipped hexagons

The `boston_canopy` data that ships with the package is a grid of
regular hexagons over Boston, clipped to the city boundary. The inland
hexagons all have the same size and shape, so a shape metric picks out
the ones the boundary cut.

``` r

hexagons <- tibble::as_tibble(boston_canopy[, "grid_id"])

hexagon_rec <- recipe(grid_id ~ geometry, data = hexagons) |>
  step_spatial_measures(
    geometry,
    measures = "area",
    keep_original_cols = TRUE
  ) |>
  step_spatial_shape(geometry, metrics = "polsby_popper")

hexagon_baked <- bake(prep(hexagon_rec), new_data = NULL)
hexagon_baked
#> # A tibble: 682 × 3
#>    grid_id geometry_area geometry_polsby_popper
#>    <fct>           <dbl>                  <dbl>
#>  1 AB-4           74930.                  0.263
#>  2 I-33           24696.                  0.361
#>  3 AO-9           25322.                  0.412
#>  4 H-10          250010.                  0.907
#>  5 V-7            10015.                  0.300
#>  6 Q-22          250003.                  0.907
#>  7 X-4            95348.                  0.139
#>  8 P-18          250003.                  0.907
#>  9 J-29          250010.                  0.907
#> 10 G-28          250013.                  0.907
#> # ℹ 672 more rows
```

![Two maps of the hexagons covering Boston side by side, colored by area
in square kilometers and by the Polsby-Popper score. Most hexagons are
the same size and have a high score, and the small, low scoring ones lie
along the coast and the city
limits.](regions_files/figure-html/hexagon-map-1.png)

The full hexagons have an area of 0.25 square kilometers (25 hectares)
and a Polsby-Popper score near 0.9. Small areas and low scores mark the
hexagons along the coast and the city limits.

## Choosing between them

| You want to… | Use |
|:---|:---|
| Copy attributes of the polygon a location is in | [`step_spatial_join()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_join.md) |
| Use the cell a location is in, without polygons | [`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md) |
| Know how big a polygon or line is | [`step_spatial_measures()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_measures.md) |
| Know how round, stretched or winding it is | [`step_spatial_shape()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_shape.md) |
