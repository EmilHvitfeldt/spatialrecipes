# Extract x and y coordinates

`step_spatial_xy()` creates a *specification* of a recipe step that will
extract the x and y coordinates of one or more geometry columns into
numeric columns, optionally after transforming them to a different
coordinate reference system (CRS).

## Usage

``` r
step_spatial_xy(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  crs = NULL,
  names = c("x", "y"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_xy")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points) to extract coordinates from, for example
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

- crs:

  An optional CRS to transform the selected columns to before the
  coordinates are extracted. Anything accepted by
  [`sf::st_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
  works, such as an EPSG code (`26915`), a string (`"EPSG:26915"`), or a
  `crs` object. The default, `NULL`, extracts the coordinates in the CRS
  of each column. It is evaluated when the step is created and stored in
  the step, so it can't be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

- names:

  A character vector of length 2 with the suffixes of the x and y
  columns. The new columns are named `{column}_{names[1]}` and
  `{column}_{names[2]}`. Defaults to `c("x", "y")`.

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

See the [Coordinates and reference
systems](https://emilhvitfeldt.github.io/spatialrecipes/articles/coordinates.html)
article for maps of what this step does.

Only point geometries are supported. Rows with an empty point (such as
the ones
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates for missing coordinates) get `NA`. Any Z or M values are
ignored. Points that can't be transformed to `crs`, for example because
they are outside the area where it is valid, also get `NA` and trigger a
warning.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs from the recorded one. When
`crs` is set, every selected column must have a CRS. Use
[`sf::st_set_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
to assign a CRS to data that has none.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `crs`, and `id`:

- terms:

  character, the selectors or variables selected

- crs:

  character, a label for the target CRS, `NA` if `crs` is `NULL`

- id:

  character, id of this step

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

# Projected coordinates in meters, UTM zone 15N covers Ames
rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_xy(all_geometry_predictors(), crs = 26915) |>
  prep()

bake(rec, new_data = NULL)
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

tidy(rec, number = 2)
#> # A tibble: 1 × 3
#>   terms    crs        id              
#>   <chr>    <chr>      <chr>           
#> 1 geometry EPSG:26915 spatial_xy_fYWxN
```
