# Coordinates and reference systems

A location is usually stored as two numeric columns, but a model sees
only numbers. It doesn’t know that a degree of longitude is a different
length than a degree of latitude, that a coordinate system can be tied
to a particular region, or that longitude jumps from 180 to -180 at the
antimeridian. This article shows visually how to turn locations into
geometry columns, change their coordinate reference system, and hand
them to a model as numeric columns that behave well.

``` r

library(spatialrecipes)
library(recipes)

data(ames, package = "modeldata")
```

## From two columns to a point

Locations usually arrive as two numeric columns.
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
combines them into one point geometry column, which every other step in
this package works on.

``` r

point_rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude)

bake(prep(point_rec), new_data = NULL)
#> # A tibble: 2,930 × 2
#>    Sale_Price             geometry
#>         <int>          <POINT [°]>
#>  1     215000 (-93.61975 42.05403)
#>  2     105000 (-93.61976 42.05301)
#>  3     172000 (-93.61939 42.05266)
#>  4     244000 (-93.61732 42.05125)
#>  5     189900  (-93.63893 42.0609)
#>  6     195500 (-93.63893 42.06078)
#>  7     213500 (-93.63379 42.06298)
#>  8     191500 (-93.63383 42.06073)
#>  9     236500 (-93.63285 42.06112)
#> 10     189000 (-93.63907 42.05919)
#> # ℹ 2,920 more rows
```

The two columns are gone, replaced by `geometry`. It also records the
coordinate reference system (CRS), which says what the numbers mean. The
default, `crs = 4326`, is longitude and latitude in degrees.

## Degrees and meters

A degree of longitude is shorter than a degree of latitude everywhere
except at the equator, where they are about the same. In Ames, the
difference is large enough that a circle in degrees is a stretched
ellipse on the ground. To see what that does, we pick the homes within a
radius of one kilometer around one home, first with a radius in degrees
(the same number on both axes, sized as one kilometer of latitude) and
then with a radius in meters.

``` r

base_rec <- point_rec |>
  step_spatial_reproject(all_geometry_predictors(), crs = 26915)
```

![Two plots of the Ames homes side by side, both with equal scales on
the axes, each with a circle around the same home. On the left the axes
are longitude and latitude in degrees and the circle has a radius of
0.009 degrees. On the right the axes are x and y in meters and the
circle has a radius of 1000 meters. Homes inside both circles are red,
and homes only inside the circle in meters are orange. The circle in
meters contains more homes, on the west side of the chosen
home.](coordinates_files/figure-html/degrees-vs-meters-1.png)

The two circles select different homes. The circle in meters contains
187 homes, and the circle in degrees only 138, because on the ground it
is narrower than it is tall. The orange homes are the ones it misses.

Steps that measure distances need the second picture.
[`step_spatial_reproject()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_reproject.md)
converts a geometry column to another CRS. Here we use UTM zone 15N,
which covers Ames and measures in meters. Pick a CRS that fits your
study area, and when it spans a continent, one that keeps distances
reasonable there.

``` r

base_baked <- bake(prep(base_rec), new_data = NULL)
base_baked
#> # A tibble: 2,930 × 2
#>    Sale_Price           geometry
#>         <int>        <POINT [m]>
#>  1     215000 (448716.8 4655961)
#>  2     105000 (448715.8 4655848)
#>  3     172000   (448746 4655808)
#>  4     244000   (448916 4655650)
#>  5     189900 (447135.5 4656735)
#>  6     195500   (447136 4656722)
#>  7     213500 (447562.5 4656963)
#>  8     191500 (447557.9 4656713)
#>  9     236500 (447638.8 4656756)
#> 10     189000 (447122.9 4656546)
#> # ℹ 2,920 more rows
```

The values look the same, but the column now holds projected points.
Every recipe in the other articles starts with these two steps.

## Coordinates as columns

A model can’t use a geometry column directly.
[`step_spatial_xy()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_xy.md)
pulls the x and y coordinates out into numeric columns, optionally
transforming them on the way. Set `crs` and the columns are in meters:

``` r

xy_rec <- point_rec |>
  step_spatial_xy(all_geometry_predictors(), crs = 26915)

bake(prep(xy_rec), new_data = NULL)
#> # A tibble: 2,930 × 3
#>    Sale_Price geometry_x geometry_y
#>         <int>      <dbl>      <dbl>
#>  1     215000    448717.   4655961.
#>  2     105000    448716.   4655848.
#>  3     172000    448746.   4655808.
#>  4     244000    448916.   4655650.
#>  5     189900    447135.   4656735.
#>  6     195500    447136.   4656722.
#>  7     213500    447563.   4656963.
#>  8     191500    447558.   4656713.
#>  9     236500    447639.   4656756.
#> 10     189000    447123.   4656546.
#> # ℹ 2,920 more rows
```

Without `crs` you get the coordinates as they are, so longitude and
latitude here. The columns are named `{column}_x` and `{column}_y`, and
`names` changes the suffixes.

## Rotated axes

A tree model splits on one column at a time, so with x and y it can only
cut the map along north-south and east-west lines. When the spatial
pattern runs diagonally, that takes many splits.
[`step_spatial_rotate()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_rotate.md)
adds the coordinates measured along axes turned by an angle (Møller et
al., 2020).

``` r

rotate_rec <- point_rec |>
  step_spatial_rotate(
    all_geometry_predictors(),
    angles = c(30, 60),
    crs = 26915
  )

rotate_prepped <- prep(rotate_rec)
rotate_baked <- bake(rotate_prepped, new_data = NULL)
rotate_baked
#> # A tibble: 2,930 × 5
#>    Sale_Price geometry_x_30 geometry_y_30 geometry_x_60 geometry_y_60
#>         <int>         <dbl>         <dbl>         <dbl>         <dbl>
#>  1     215000         2751.          902.         2833.         -594.
#>  2     105000         2693.          804.         2735.         -650.
#>  3     172000         2700.          755.         2715.         -696.
#>  4     244000         2768.          533.         2663.         -922.
#>  5     189900         1768.         2363.         2713.         1162.
#>  6     195500         1762.         2351.         2701.         1155.
#>  7     213500         2252.         2346.         3123.          906.
#>  8     191500         2123.         2132.         2905.          785.
#>  9     236500         2215.         2129.         2982.          737.
#> 10     189000         1663.         2205.         2542.         1078.
#> # ℹ 2,920 more rows
```

Every angle adds an x and a y column, named after the angle. The axes
are turned counter-clockwise around the center of the training points:

![Map of Ames with the original x and y axes in grey and two sets of
rotated axes drawn as arrows from the same center point, one turned by
30 degrees and one by 60 degrees
counter-clockwise.](coordinates_files/figure-html/rotation-axes-1.png)

Each new column is the position along one of those arrows, so every home
gets a new value for each. This is what they look like on the map:

![Four maps of Ames. The first two color every home by its position
along the x and y axes rotated by 30 degrees, and the last two by 60
degrees. The color changes steadily along a diagonal direction in each
map, and the direction is different for every
map.](coordinates_files/figure-html/rotation-maps-1.png)

A split on any of these cuts the map along a diagonal line. Rotation
only makes sense for projected coordinates, so give it `crs`, or
transform first.

## Coordinates on a sphere

Longitude has a seam: it jumps from 180 to -180 at the antimeridian, so
two points a few kilometers apart can be 350 degrees apart as numbers.
[`step_spatial_sphere()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_sphere.md)
converts longitude and latitude to x, y and z coordinates on a unit
sphere, where nearby points are always close. It only matters for data
that spans the globe or crosses the seam.

To see it, take points every five degrees of longitude along the
equator, and mark two of them that are 10 degrees apart on either side
of the seam.

``` r

equator <- data.frame(lon = seq(-175, 180, by = 5), lat = 0)

sphere_rec <- recipe(~ lon + lat, data = equator) |>
  step_sfc_point(lon = lon, lat = lat) |>
  step_spatial_sphere(all_geometry_predictors())

sphere_baked <- bake(prep(sphere_rec), new_data = equator)
head(sphere_baked)
#> # A tibble: 6 × 3
#>   geometry_x geometry_y geometry_z
#>        <dbl>      <dbl>      <dbl>
#> 1     -0.996    -0.0872          0
#> 2     -0.985    -0.174           0
#> 3     -0.966    -0.259           0
#> 4     -0.940    -0.342           0
#> 5     -0.906    -0.423           0
#> 6     -0.866    -0.5             0
```

![Two plots side by side. On the left, dots along a line of longitudes
from -180 to 180 degrees, with two red dots at longitudes -175 and 175
at opposite ends of the line. On the right, the same dots by their x and
y sphere coordinates, forming a circle, where the two red dots are close
together.](coordinates_files/figure-html/antimeridian-1.png)

On the left, the two marked points are at opposite ends of the scale. On
the right, they are close together. The `z` column is the latitude,
which is 0 for every point here, so it isn’t shown.

## Choosing between them

| You want to… | Use |
|:---|:---|
| Turn longitude and latitude columns into points | [`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md) |
| Work in meters instead of degrees | [`step_spatial_reproject()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_reproject.md) |
| Give a model the coordinates as plain columns | [`step_spatial_xy()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_xy.md) |
| Let tree models split diagonally | [`step_spatial_rotate()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_rotate.md) |
| Avoid the seam at 180 degrees longitude | [`step_spatial_sphere()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_sphere.md) |

## References

Møller, A. B., Beucher, A. M., Pouladi, N., and Greve, M. H. (2020).
Oblique geographic coordinates as covariates for digital soil mapping.
*SOIL*, 6, 269-289.
