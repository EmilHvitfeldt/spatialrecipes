
<!-- README.md is generated from README.Rmd. Please edit that file -->

# spatialrecipes

<!-- badges: start -->

[![R-CMD-check](https://github.com/EmilHvitfeldt/spatialrecipes/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/EmilHvitfeldt/spatialrecipes/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/EmilHvitfeldt/spatialrecipes/graph/badge.svg)](https://app.codecov.io/gh/EmilHvitfeldt/spatialrecipes)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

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
| `step_sfc_point()` | Combine longitude and latitude columns into a point column |
| `step_spatial_transform()` | Transform to another coordinate reference system |
| `step_spatial_xy()` | Extract x and y coordinates |
| `step_spatial_rotate()` | Rotated coordinates for diagonal patterns |
| `step_spatial_sphere()` | Coordinates on the unit sphere |
| `step_spatial_distance()` | Distance to each of a set of reference points |
| `step_spatial_nearest()` | Distance to the nearest reference point |
| `step_spatial_bearing()` | Direction to a reference point |
| `step_spatial_distance_field()` | Distance to the corners and center of the study area |
| `step_spatial_count()` | Number of reference points within a radius |
| `step_spatial_kde()` | Kernel density of reference points |
| `step_spatial_summarize()` | Summaries of reference attributes within a radius |
| `step_spatial_join()` | Attributes of the polygon a location falls in |
| `step_spatial_grid()` | Index of the grid cell a location falls in |
| `step_spatial_measures()` | Area, perimeter, length and vertex count |
| `step_spatial_shape()` | Roundness, elongation, orientation and sinuosity |

See `vignette("spatialrecipes")` to get started. The articles show what
each step does on a map.

## Code of Conduct

Please note that the spatialrecipes project is released with a
[Contributor Code of
Conduct](https://contributor-covenant.org/version/2/0/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.
