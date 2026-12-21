# Distances, directions and nearest locations

A house price depends on where the house is, but latitude and longitude
on their own tell a model very little. What matters is how the house
relates to other places: how far it is from campus, which way downtown
lies, which landmark is closest. This article shows visually how the
steps that compute those relationships work.

``` r

library(spatialrecipes)
library(recipes)

data(ames, package = "modeldata")
```

## The setup

We use the Ames housing data, with the location of 2,930 homes.
Distances need a projected coordinate reference system, so we turn the
two columns into points and project them to UTM zone 15N, where the unit
is meters.

``` r

base_rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_transform(all_geometry_predictors(), crs = 26915)
```

The reference locations are four hand-picked points, given in longitude
and latitude. They don’t need to match the CRS of the data, because the
steps transform them to it.

``` r

refs <- sf::st_sfc(
  sf::st_point(c(-93.6460, 42.0254)),
  sf::st_point(c(-93.6136, 42.0256)),
  sf::st_point(c(-93.6500, 42.0000)),
  sf::st_point(c(-93.6000, 42.0450)),
  crs = 4326
)
```

![Map of Ames with 2,930 grey points for the homes and four numbered red
diamonds for the reference
locations.](distances_files/figure-html/setup-map-1.png)

The grey points are all the homes, and the dark points are six we follow
through the figures and tables, named A to F. Each diamond is numbered
by its position in `ref`, which is also how the new columns are named.

## Distance to a reference

[`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md)
adds one column per reference point with the distance from each home to
it.

``` r

dist_rec <- base_rec |>
  step_spatial_distance(
    all_geometry_predictors(),
    ref = refs[1:2],
    metric = "euclidean"
  )

dist_baked <- bake(prep(dist_rec), new_data = NULL)
```

The two new columns are the distances to reference 1 and 2, in meters.
Here are the rows of the six homes we follow:

``` r

followed(ctx, dist_baked)
#> # A tibble: 6 × 4
#>   home  Sale_Price geometry_dist_1 geometry_dist_2
#>   <chr>      <int>           <dbl>           <dbl>
#> 1 A         129250           3092.           2769.
#> 2 B         132000           2519.            790.
#> 3 C         200000           2749.           5431.
#> 4 D         129900           4933.           3693.
#> 5 E         115000           1767.           3207.
#> 6 F         257000           3348.           4169.
```

On the map:

![Map of Ames showing six homes, each joined by a straight line to both
of reference points 1 and 2. Each line is labeled with its length in
meters.](distances_files/figure-html/distance-segments-1.png)

For every home, that looks like this:

![Two maps of Ames side by side. Each colors every home by its distance
in meters to reference 1 or reference 2, with the color getting lighter
farther from the
reference.](distances_files/figure-html/distance-map-1.png)

> **Which metric?** `"euclidean"` needs projected coordinates, as here.
> The default, `"haversine"`, measures along the Earth’s surface and
> needs longitude and latitude, so use it on points that haven’t been
> projected. We project and use `"euclidean"` here for educational
> purposes, because it makes the distances easy to picture. For data
> spread over a large area or across several UTM zones, no single
> projection keeps distances accurate, so use `"haversine"` on longitude
> and latitude instead.

## The nearest of several references

With many references you sometimes only care about the closest one, like
the nearest school.
[`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md)
returns the distance to it.

``` r

nearest_rec <- base_rec |>
  step_spatial_nearest(
    all_geometry_predictors(),
    ref = refs,
    metric = "euclidean"
  )

nearest_baked <- bake(prep(nearest_rec), new_data = NULL)
followed(ctx, nearest_baked)
#> # A tibble: 6 × 3
#>   home  Sale_Price geometry_nearest_dist
#>   <chr>      <int>                 <dbl>
#> 1 A         129250                 2177.
#> 2 B         132000                  790.
#> 3 C         200000                 2749.
#> 4 D         129900                 3693.
#> 5 E         115000                 1111.
#> 6 F         257000                 3348.
```

One column comes out however many references go in. The step doesn’t say
which reference won, so the lines below are drawn separately with sf.

![Map of Ames with every home colored by the distance in meters to its
nearest reference point, with thin lines joining the six followed homes
to the reference that is nearest to
them.](distances_files/figure-html/nearest-map-1.png)

Where distance to one reference makes rings, the nearest of several
makes a ridge wherever two references are equally close.

## Direction to a reference

Two homes can be equally far from a reference with one to the east and
one to the west.
[`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md)
adds the direction to a reference, in degrees clockwise from north.

``` r

bearing_rec <- base_rec |>
  step_spatial_bearing(all_geometry_predictors(), ref = refs[1])

bearing_baked <- bake(prep(bearing_rec), new_data = NULL)
followed(ctx, bearing_baked)
#> # A tibble: 6 × 3
#>   home  Sale_Price geometry_bearing
#>   <chr>      <int>            <dbl>
#> 1 A         129250            213. 
#> 2 B         132000            253. 
#> 3 C         200000             91.3
#> 4 D         129900            317. 
#> 5 E         115000            360. 
#> 6 F         257000            183.
```

![Map of Ames where each of the six followed homes has a short arrow
pointing toward reference 1, labeled with a bearing in degrees. Arrows
from homes north of the reference point south, with bearings near
180.](distances_files/figure-html/bearing-arrows-1.png)

0 is north, 90 east, 180 south and 270 west.

### Why degrees can mislead

359 degrees and 1 degree are nearly the same direction but far apart as
numbers.

![Map of Ames with every home colored by its bearing to reference 1,
from dark purple at 0 degrees to yellow at 360. Homes directly south of
reference 1 are split between very dark and very bright colors, with a
sharp edge between
them.](distances_files/figure-html/bearing-degrees-1.png)

Homes just south of the reference get bearings near 0 or near 360
depending on which side of due north they fall, so neighbors end up at
opposite ends of the scale. `output = "sincos"` replaces the angle with
its sine and cosine, which fixes this.

``` r

sincos_rec <- base_rec |>
  step_spatial_bearing(
    all_geometry_predictors(),
    ref = refs[1],
    output = "sincos"
  )

sincos_baked <- bake(prep(sincos_rec), new_data = NULL)
followed(ctx, sincos_baked)
#> # A tibble: 6 × 4
#>   home  Sale_Price geometry_bearing_sin geometry_bearing_cos
#>   <chr>      <int>                <dbl>                <dbl>
#> 1 A         129250             -0.547                -0.837 
#> 2 B         132000             -0.955                -0.295 
#> 3 C         200000              1.000                -0.0231
#> 4 D         129900             -0.677                 0.736 
#> 5 E         115000             -0.00450               1.000 
#> 6 F         257000             -0.0562               -0.998
```

![Two maps of Ames, one coloring homes by the sine of the bearing to
reference 1 and one by the cosine. Both change smoothly across the city
with no sharp edge.](distances_files/figure-html/bearing-sincos-1.png)

Both change smoothly, with no edge, and together they identify every
direction.

## Distance fields

When there are no natural landmarks,
[`step_spatial_distance_field()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance_field.md)
measures the distance to five anchors of the study area itself: its four
corners and its center (Behrens et al., 2018). It needs projected
coordinates.

``` r

field_rec <- base_rec |>
  step_spatial_distance_field(all_geometry_predictors())

field_prepped <- prep(field_rec)
field_baked <- bake(field_prepped, new_data = NULL)
followed(ctx, field_baked)
#> # A tibble: 6 × 7
#>   home  Sale_Price geometry_dist_topleft geometry_dist_topright
#>   <chr>      <int>                 <dbl>                  <dbl>
#> 1 A         129250                 5820.                  4304.
#> 2 B         132000                 7197.                  4770.
#> 3 C         200000                 4310.                  9392.
#> 4 D         129900                10675.                  8190.
#> 5 E         115000                 7146.                  8242.
#> 6 F         257000                 4177.                  5556.
#> # ℹ 3 more variables: geometry_dist_bottomleft <dbl>,
#> #   geometry_dist_bottomright <dbl>, geometry_dist_center <dbl>
```

The anchors are the corners and center of the bounding box of the
training points, and the five new columns are the distances to them.

![Five maps of Ames, one per anchor point of the study area. Each colors
every home by its distance to the top left, top right, bottom left,
bottom right or center anchor, marked with a red diamond, with rings of
color around it.](distances_files/figure-html/distance-field-1.png)

If the training data doesn’t cover your whole area, set `bbox` so the
anchors don’t depend on the sample.

## Choosing between them

| You want to know… | Use |
|:---|:---|
| How far from each of a few specific places | [`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md) |
| How far from the closest of many places | [`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md) |
| Which way a specific place lies | [`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md) |
| Where in the study area, without picking places | [`step_spatial_distance_field()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance_field.md) |

## References

Behrens, T., Schmidt, K., Viscarra Rossel, R. A., Gries, P., Scholten,
T., and MacMillan, R. A. (2018). Spatial modelling with Euclidean
distance fields and machine learning. *European Journal of Soil
Science*, 69(5), 757-770.
