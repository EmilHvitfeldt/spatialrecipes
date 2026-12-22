# Grid cell index

`step_spatial_grid()` creates a *specification* of a recipe step that
will assign each point in the selected columns to a cell of a global
grid, and return the cell as a factor. The factor can be followed by
steps such as
[`recipes::step_dummy()`](https://recipes.tidymodels.org/reference/step_dummy.html),
target encoding or feature hashing.

## Usage

``` r
step_spatial_grid(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  type = c("s2", "geohash"),
  resolution = NULL,
  levels = NULL,
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_grid")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which point columns (`sfc`
  columns) to index, for example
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

- type:

  A single string, one of `"s2"` or `"geohash"`. It is evaluated when
  the step is created and stored in the step, so it can't be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

- resolution:

  A whole number, or a vector of unique whole numbers, giving the size
  of the cells. Larger values give smaller cells. For `"s2"` it is the
  cell level, from 0 to 30. For `"geohash"` it is the number of
  characters in the geohash, from 1 to 12. Use a vector to get one
  column per resolution. Defaults to `NULL`, which uses 10 for `"s2"`
  (cells of about 10 kilometers across) and 5 for `"geohash"` (cells of
  about 5 kilometers across). The default is resolved in
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html).
  A single value is tunable with
  [`grid_resolution()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/grid_resolution.md),
  a vector is not.

- levels:

  A named list of the cells of each new column seen when
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used. This field is a placeholder and is not meant to be set by the
  user.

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

See the [Regions: joins, grids and
shapes](https://emilhvitfeldt.github.io/spatialrecipes/articles/regions.html)
article for maps of what this step does.

The new columns are factors named `{column}_{type}_{resolution}`, for
example `geometry_s2_10`. The levels are the sorted cell identifiers
seen in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html).
For `"s2"` the identifier is the cell token, a hexadecimal string, and
for `"geohash"` it is the geohash.

Cells that are not seen in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
become `NA` in
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html),
because they are not levels of the factor. Use
[`recipes::step_unknown()`](https://recipes.tidymodels.org/reference/step_unknown.html)
afterwards to give them a level. Note that
[`recipes::step_novel()`](https://recipes.tidymodels.org/reference/step_novel.html)
can't help, since it only recodes the levels it was trained on. Missing
and empty points, and points with longitude outside of -180 to 180 or
latitude outside of -90 to 90, also give `NA`.

The cell indexes use longitude and latitude. Columns in a geographic CRS
(such as EPSG:4326 or EPSG:4230) are used as they are, with no datum
shift. Columns in a projected CRS are transformed to EPSG:4326
internally, so the columns themselves are never changed. Points that
can't be transformed give `NA` and a warning of class
`spatialrecipes_transform_failed`. A column without a CRS is an error,
since it can't be transformed. The CRS of the point columns is recorded
in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs from the recorded one.

The `"s2"` type uses the s2 package, which is installed with sf. The
`"geohash"` type needs the geohashTools package.

## Multiple resolutions

When `resolution` is a vector, the step returns one column per
resolution, in the order given, each with its own levels. Both grids are
hierarchical: an s2 cell at a coarser level contains the cells of the
finer levels, and a geohash is a prefix of the longer geohashes inside
it. The columns therefore form a true hierarchy, which lets downstream
encoding steps pool information at several scales.

A vector `resolution` can't be tuned with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
and
[`recipes::tunable()`](https://generics.r-lib.org/reference/tunable.html)
returns no parameters for it.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `type`,
`resolution`, and `id`, with one row per selected column and resolution:

- terms:

  character, the selectors or variables selected

- type:

  character, the type of grid

- resolution:

  integer, the resolution. `NA` for an untrained step where it is being
  tuned.

- id:

  character, id of this step

## Examples

``` r
library(recipes)

points <- tibble::tibble(
  y = 1:3,
  geometry = sf::st_sfc(
    sf::st_point(c(-93.65, 42.03)),
    sf::st_point(c(-93.64, 42.04)),
    sf::st_point(c(-93.20, 42.50)),
    crs = 4326
  )
)

rec <- recipe(y ~ ., data = points) |>
  step_spatial_grid(geometry, type = "s2", resolution = 8) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 3 × 2
#>       y geometry_s2_8
#>   <int> <fct>        
#> 1     1 87ee7        
#> 2     2 87ee7        
#> 3     3 87ee3        

tidy(rec, number = 1)
#> # A tibble: 1 × 4
#>   terms    type  resolution id                
#>   <chr>    <chr>      <int> <chr>             
#> 1 geometry s2             8 spatial_grid_Rds3Z

# Several resolutions, from coarse to fine
recipe(y ~ ., data = points) |>
  step_spatial_grid(geometry, resolution = c(5, 8, 12)) |>
  prep() |>
  bake(new_data = NULL)
#> # A tibble: 3 × 4
#>       y geometry_s2_5 geometry_s2_8 geometry_s2_12
#>   <int> <fct>         <fct>         <fct>         
#> 1     1 87ec          87ee7         87ee70b       
#> 2     2 87ec          87ee7         87ee709       
#> 3     3 87ec          87ee3         87ee29d       
```
