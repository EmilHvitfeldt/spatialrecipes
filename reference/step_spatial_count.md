# Count reference points within a radius

`step_spatial_count()` creates a *specification* of a recipe step that
will count, for each point in one or more geometry columns, the number
of points in a fixed set of reference points within one or more radii.

## Usage

``` r
step_spatial_count(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  ref,
  radius,
  metric = c("haversine", "euclidean", "manhattan"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_count")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points) to count reference points for, for example
  [`all_geometry_predictors()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/all_geometry.md).
  See
  [`recipes::selections()`](https://recipes.tidymodels.org/reference/selections.html)
  for more details.

- role:

  For model terms created by this step, what analysis role should they
  be assigned? By default, the new columns are predictors.

- trained:

  A logical to indicate if the quantities for preprocessing have been
  estimated.

- ref:

  An `sfc` or `sf` object of points to count. It is evaluated when the
  step is created and stored in the step. It is transformed to the CRS
  of each selected column when the recipe is trained. Only the geometry
  is used, any attributes of an `sf` object are ignored.

- radius:

  A numeric vector of one or more positive radii, in the units described
  for `metric`. Every radius creates one new column per selected column.
  This argument is tunable with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`spatial_radius()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/spatial_radius.md).

- metric:

  A single string, one of `"haversine"`, `"euclidean"` or `"manhattan"`.
  `"haversine"` measures great-circle distance on a sphere with a radius
  of 6371010 meters (the radius used by s2, so distances match
  [`sf::st_distance()`](https://r-spatial.github.io/sf/reference/geos_measures.html)),
  requires longitude and latitude coordinates, and returns meters.
  `"euclidean"` and `"manhattan"` measure in the units of a projected
  (or missing) CRS and error on longitude and latitude coordinates.
  Defaults to `"haversine"`.

- from_crs:

  A named list of the CRS of each geometry column, recorded when
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used. This field is a placeholder and is not meant to be set by the
  user.

- columns:

  A character string of the selected variable names. This field is a
  placeholder and will be populated once
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used.

- keep_original_cols:

  A logical to keep the original columns used to create the new columns.
  Defaults to `FALSE`.

- skip:

  A logical. Should the step be skipped when the recipe is baked by
  [`bake()`](https://recipes.tidymodels.org/reference/bake.html)? While
  all operations are baked when
  [`prep()`](https://recipes.tidymodels.org/reference/prep.html) is run,
  some operations may not be able to be conducted on new data (e.g.
  processing the outcome variable(s)). Care should be taken when using
  `skip = TRUE` as it may affect the computations for subsequent
  operations.

- id:

  A character string that is unique to this step to identify it.

## Value

An updated version of `recipe` with the new step added to the sequence
of existing steps (if any).

## Details

See the [Neighborhoods: counts, densities and
summaries](https://emilhvitfeldt.github.io/spatialrecipes/articles/neighborhoods.html)
article for maps of what this step does.

Only point geometries are supported. Rows with an empty point (such as
the ones
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates for missing coordinates) get `NA`.

Every selected column gets one new integer column for each value in
`radius`, named `{column}_count_{radius}`, with the number of points in
`ref` whose distance to the row is greater than 0 and at most the
radius. The radius has the same units as the distance for `metric`:
meters for `"haversine"`, and the units of the CRS for `"euclidean"` and
`"manhattan"`, which require a projected (or missing) CRS.

Reference points at (numerically) distance 0 are never counted, so a row
doesn't count itself when `ref` contains the training data, even if
`ref` was transformed from another CRS, and training and new data are
treated the same. This also means that other reference points at exactly
the same location as the row are not counted.

Rings are the difference between two columns, for example the number of
points between 500 and 1000 meters is
`{column}_count_1000 - {column}_count_500`.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `radius`,
`metric`, and `id`, with one row for each combination of selected column
and radius:

- terms:

  character, the selectors or variables selected

- radius:

  numeric, the radius

- metric:

  character, the distance metric

- id:

  character, id of this step

## See also

[`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md)
for the distance to the nearest reference point, and
[`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md)
for the distance to every reference point.

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

# Hand-picked points: the Iowa State University Campanile and the Ames Main
# Street Historic District
fixed_points <- sf::st_sfc(
  sf::st_point(c(-93.6460, 42.0254)),
  sf::st_point(c(-93.6136, 42.0256)),
  crs = 4326
)

rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_count(
    all_geometry_predictors(),
    ref = fixed_points,
    radius = c(1000, 3000)
  ) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 3
#>    Sale_Price geometry_count_1000 geometry_count_3000
#>         <int>               <int>               <int>
#>  1     215000                   0                   0
#>  2     105000                   0                   0
#>  3     172000                   0                   0
#>  4     244000                   0                   1
#>  5     189900                   0                   0
#>  6     195500                   0                   0
#>  7     213500                   0                   0
#>  8     191500                   0                   0
#>  9     236500                   0                   0
#> 10     189000                   0                   0
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 2 × 4
#>   terms    radius metric    id                 
#>   <chr>     <dbl> <chr>     <chr>              
#> 1 geometry   1000 haversine spatial_count_acgWf
#> 2 geometry   3000 haversine spatial_count_acgWf
```
