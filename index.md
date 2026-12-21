# spatialrecipes

spatialrecipes contains extra steps for the
[recipes](https://recipes.tidymodels.org/) package for preprocessing
spatial data. It is an extension package in the same vein as
[textrecipes](https://textrecipes.tidymodels.org/),
[embed](https://embed.tidymodels.org/), and
[themis](https://themis.tidymodels.org/).

It turns locations into features a model can use: how far from a
landmark, how many neighbors, which region, which direction. Every step
works on a point or polygon geometry column and records its coordinate
reference system, so a mix-up of degrees and meters is caught instead of
silently modeled.

## Installation

You can install the development version of spatialrecipes from
[GitHub](https://github.com/) with:

``` r

# install.packages("pak")
pak::pak("EmilHvitfeldt/spatialrecipes")
```

## Example

Locations become a geometry column, the geometry is projected so
distances are in meters, and then the steps create the features.

``` r

library(spatialrecipes)
library(recipes)

data(ames, package = "modeldata")

campus <- sf::st_sfc(sf::st_point(c(-93.6460, 42.0254)), crs = 4326)

rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_transform(all_geometry_predictors(), crs = 26915) |>
  step_spatial_distance(
    all_geometry_predictors(),
    ref = campus,
    metric = "euclidean"
  )

bake(prep(rec), new_data = NULL)
#> # A tibble: 2,930 × 2
#>    Sale_Price geometry_dist_1
#>         <int>           <dbl>
#>  1     215000           3851.
#>  2     105000           3758.
#>  3     172000           3743.
#>  4     244000           3724.
#>  5     189900           3985.
#>  6     195500           3972.
#>  7     213500           4293.
#>  8     191500           4050.
#>  9     236500           4113.
#> 10     189000           3796.
#> # ℹ 2,920 more rows
```

## Steps

| Step | What it does |
|:---|:---|
| [`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md) | Combine longitude and latitude columns into a point column |
| [`step_spatial_transform()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_transform.md) | Transform to another coordinate reference system |
| [`step_spatial_xy()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_xy.md) | Extract x and y coordinates |
| [`step_spatial_rotate()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_rotate.md) | Rotated coordinates for diagonal patterns |
| [`step_spatial_sphere()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_sphere.md) | Coordinates on the unit sphere |
| [`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md) | Distance to each of a set of reference points |
| [`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md) | Distance to the nearest reference point |
| [`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md) | Direction to a reference point |
| [`step_spatial_distance_field()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance_field.md) | Distance to the corners and center of the study area |
| [`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md) | Number of reference points within a radius |
| [`step_spatial_kde()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_kde.md) | Kernel density of reference points |
| [`step_spatial_summarize()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_summarize.md) | Summaries of reference attributes within a radius |
| [`step_spatial_join()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_join.md) | Attributes of the polygon a location falls in |
| [`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md) | Index of the grid cell a location falls in |
| [`step_spatial_measures()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_measures.md) | Area, perimeter, length and vertex count |
| [`step_spatial_shape()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_shape.md) | Roundness, elongation, orientation and sinuosity |

See
[`vignette("spatialrecipes")`](https://emilhvitfeldt.github.io/spatialrecipes/articles/spatialrecipes.md)
to get started. The articles show what each step does on a map.

## Code of Conduct

Please note that the spatialrecipes project is released with a
[Contributor Code of
Conduct](https://contributor-covenant.org/version/2/0/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.
