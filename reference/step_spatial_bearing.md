# Bearing to a reference location

`step_spatial_bearing()` creates a *specification* of a recipe step that
will compute the compass direction from each point in one or more
geometry columns to a reference: a fixed set of points (`ref`), or a
second geometry column in the data (`ref_col`).

## Usage

``` r
step_spatial_bearing(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  ref = NULL,
  ref_col = NULL,
  aggregate = c("nearest", "all"),
  output = c("degrees", "sincos"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_bearing")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points) to compute bearings from, for example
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

  An `sfc` or `sf` object of points to compute bearings to. It is
  evaluated when the step is created and stored in the step. It is
  transformed to the CRS of each selected column when the recipe is
  trained. Exactly one of `ref` and `ref_col` must be given.

- ref_col:

  A call to [`vars()`](https://dplyr.tidyverse.org/reference/vars.html)
  to select a second geometry column in the data to measure distances
  to, row by row. It must select exactly one `sfc` column with the same
  CRS as the columns in `...`, and is never itself used as a column to
  measure from. Exactly one of `ref` and `ref_col` must be given.

- aggregate:

  A single string, one of `"nearest"` or `"all"`. Only used with `ref`.
  `"nearest"` returns the bearing to the nearest reference point only,
  and `"all"` returns the bearing to every reference point. Averaging
  bearings is not meaningful, so there is no `"mean"`. Defaults to
  `"nearest"`.

- output:

  A single string, one of `"degrees"` or `"sincos"`. `"degrees"` returns
  the bearing in degrees clockwise from north, in `[0, 360)`. `"sincos"`
  returns two columns, the sine and cosine of the bearing, which avoids
  the jump between 359 and 0 degrees. Defaults to `"degrees"`.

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

See the [Distances, directions and nearest
locations](https://emilhvitfeldt.github.io/spatialrecipes/articles/distances.html)
article for maps of what this step does.

Only point geometries are supported. Rows with an empty point (such as
the ones
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates for missing coordinates) get `NA`. The bearing between two
identical points is undefined and also gives `NA`. For longitude and
latitude coordinates, points less than a micrometre apart are treated as
identical.

For columns with longitude and latitude coordinates the bearing is the
initial bearing of the great-circle path on a sphere. For projected
columns (and columns without a CRS) the bearing is the planar angle
between the two points, with north being the positive y direction.

The new columns are plain numeric vectors. With `output = "degrees"` the
columns are named as follows, and with `output = "sincos"` each of them
is replaced by two columns with the suffixes `_sin` and `_cos`:

- With `ref` and `aggregate = "nearest"`, every selected column gets a
  single column named `{column}_bearing`, holding the bearing to the
  nearest point in `ref`.

- With `ref` and `aggregate = "all"`, every selected column gets one
  column for each point in `ref`, named `{column}_bearing_{i}` where `i`
  is the position of the point in `ref`.

- With `ref_col`, every selected column gets a single column named
  `{column}_bearing`. The bearing is computed row by row, between the
  point in the selected column and the point in `ref_col` on the same
  row.

The nearest point is found with haversine distance for longitude and
latitude coordinates, and Euclidean distance otherwise.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `aggregate`,
`output`, and `id`:

- terms:

  character, the selectors or variables selected

- aggregate:

  character, how multiple reference points are handled, or `NA` when
  `ref_col` is used

- output:

  character, the encoding of the bearing

- id:

  character, id of this step

## See also

[`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md)
for the distance to a reference.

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
  step_spatial_bearing(all_geometry_predictors(), ref = fixed_points) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 2
#>    Sale_Price geometry_bearing
#>         <int>            <dbl>
#>  1     215000             171.
#>  2     105000             171.
#>  3     172000             171.
#>  4     244000             174.
#>  5     189900             188.
#>  6     195500             188.
#>  7     213500             194.
#>  8     191500             194.
#>  9     236500             195.
#> 10     189000             189.
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 1 × 4
#>   terms    aggregate output  id                   
#>   <chr>    <chr>     <chr>   <chr>                
#> 1 geometry nearest   degrees spatial_bearing_lYqjR
```
