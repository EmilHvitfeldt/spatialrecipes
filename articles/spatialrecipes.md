# Getting started with spatialrecipes

spatialrecipes adds steps to [recipes](https://recipes.tidymodels.org/)
that turn locations into features a model can use. Where a house is
matters for its price, but raw latitude and longitude rarely say it
well. The steps here describe a location by what is around it: how far
from a landmark, how many neighbors, which region it falls in.

You can think of this package as being an expanding of the
[step_geodist()](https://recipes.tidymodels.org/reference/step_geodist.html)
step.

``` r

library(spatialrecipes)
library(recipes)

data(ames, package = "modeldata")
```

## A first recipe

All the steps in spatialrecipes operate on geometry (`sfc`) columns, so
a recipe needs one before anything else. If the data doesn’t already
have a geometry column,
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates one from the location columns. Some steps and options, such as
`"euclidean"` distances, need a projected CRS, so the geometry is
projected with
[`step_spatial_transform()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_transform.md)
before them. After that come the steps that create features.

``` r

refs <- sf::st_sfc(
  sf::st_point(c(-93.6460, 42.0254)),
  sf::st_point(c(-93.6136, 42.0256)),
  crs = 4326
)

rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_transform(all_geometry_predictors(), crs = 26915) |>
  step_spatial_nearest(
    all_geometry_predictors(),
    ref = refs,
    metric = "euclidean",
    keep_original_cols = TRUE
  ) |>
  step_spatial_bearing(
    all_geometry_predictors(),
    ref = refs[1],
    output = "sincos"
  )
```

The four steps do this:

1.  [`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
    combines `Longitude` and `Latitude` into one point column named
    `geometry`.
2.  [`step_spatial_transform()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_transform.md)
    projects it to UTM zone 15N, which measures in meters.
3.  [`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md)
    adds the distance to the closest of two reference points, the
    university campus and downtown.
4.  [`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md)
    adds the direction to the campus as a sine and a cosine.

[`all_geometry_predictors()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/all_geometry.md)
selects the geometry columns, in the same way that
[`all_numeric_predictors()`](https://recipes.tidymodels.org/reference/has_role.html)
selects numbers. Train the recipe and apply it:

``` r

prepped <- prep(rec)
baked <- bake(prepped, new_data = NULL)
baked
#> # A tibble: 2,930 × 4
#>    Sale_Price geometry_nearest_dist geometry_bearing_sin geometry_bearing_cos
#>         <int>                 <dbl>                <dbl>                <dbl>
#>  1     215000                 3198.               -0.570               -0.821
#>  2     105000                 3086.               -0.584               -0.812
#>  3     172000                 3042.               -0.594               -0.804
#>  4     244000                 2864.               -0.643               -0.766
#>  5     189900                 3985.               -0.154               -0.988
#>  6     195500                 3972.               -0.155               -0.988
#>  7     213500                 4293.               -0.243               -0.970
#>  8     191500                 4050.               -0.256               -0.967
#>  9     236500                 4113.               -0.272               -0.962
#> 10     189000                 3796.               -0.159               -0.987
#> # ℹ 2,920 more rows
```

The original longitude and latitude are gone, replaced by three new
columns. The distance step has `keep_original_cols = TRUE`, because the
bearing step after it needs the geometry.

![Four maps of Ames in a two by two grid. The first colors every home by
the base 10 logarithm of its sale price. The second colors every home by
the distance to the nearest of two reference points, growing with the
distance from the two points. The third and fourth color every home by
the sine and the cosine of the direction to the first reference
point.](spatialrecipes_files/figure-html/first-recipe-1.png)

These are the columns a model gets in place of raw coordinates.

## The steps

| Article | Steps |
|:---|:---|
| [Distances, directions and nearest locations](https://emilhvitfeldt.github.io/spatialrecipes/articles/distances.html) | [`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md), [`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md), [`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md), [`step_spatial_distance_field()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance_field.md) |
| [Neighborhoods: counts, densities and summaries](https://emilhvitfeldt.github.io/spatialrecipes/articles/neighborhoods.html) | [`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md), [`step_spatial_kde()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_kde.md), [`step_spatial_summarize()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_summarize.md) |
| [Coordinates and reference systems](https://emilhvitfeldt.github.io/spatialrecipes/articles/coordinates.html) | [`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md), [`step_spatial_transform()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_transform.md), [`step_spatial_xy()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_xy.md), [`step_spatial_rotate()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_rotate.md), [`step_spatial_sphere()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_sphere.md) |
| [Regions: joins, grids and shapes](https://emilhvitfeldt.github.io/spatialrecipes/articles/regions.html) | [`step_spatial_join()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_join.md), [`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md), [`step_spatial_measures()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_measures.md), [`step_spatial_shape()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_shape.md) |

Each article uses maps to show what the steps do.
