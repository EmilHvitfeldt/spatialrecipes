# Transform geometry columns to a different CRS

`step_spatial_transform()` creates a *specification* of a recipe step
that will transform one or more geometry columns to a different
coordinate reference system (CRS), for example from longitude and
latitude to a projected CRS.

## Usage

``` r
step_spatial_transform(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  crs,
  from_crs = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("spatial_transform")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns) to transform, for example
  [`all_geometry_predictors()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/all_geometry.md).
  See
  [`recipes::selections()`](https://recipes.tidymodels.org/reference/selections.html)
  for more details.

- role:

  Not used by this step since no new variables are created.

- trained:

  A logical to indicate if the quantities for preprocessing have been
  estimated.

- crs:

  The CRS to transform the selected columns to. Anything accepted by
  [`sf::st_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
  works, such as an EPSG code (`26915`), a string (`"EPSG:26915"`), or a
  `crs` object. It is evaluated when the step is created and stored in
  the step, so it can't be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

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

The selected columns are replaced in place and keep their names. Columns
that are already in the target CRS are left as they are.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and every selected column must have one.
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs from the recorded one. Use
[`sf::st_set_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
to assign a CRS to data that has none.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `crs`, and `id`:

- terms:

  character, the selectors or variables selected

- crs:

  character, a label for the target CRS

- id:

  character, id of this step

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

fixed_points <- sf::st_sfc(
  sf::st_point(c(-93.6460, 42.0254)),
  sf::st_point(c(-93.6136, 42.0256)),
  crs = 4326
)

# Euclidean distances need a projected CRS: UTM zone 15N covers Ames
rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_transform(all_geometry_predictors(), crs = 26915) |>
  step_spatial_distance(
    all_geometry_predictors(),
    ref = fixed_points,
    metric = "euclidean"
  ) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 3
#>    Sale_Price geometry_dist_1 geometry_dist_2
#>         <int>           <dbl>           <dbl>
#>  1     215000           3851.           3198.
#>  2     105000           3758.           3086.
#>  3     172000           3743.           3042.
#>  4     244000           3724.           2864.
#>  5     189900           3985.           4445.
#>  6     195500           3972.           4433.
#>  7     213500           4293.           4474.
#>  8     191500           4050.           4244.
#>  9     236500           4113.           4254.
#> 10     189000           3796.           4284.
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 1 × 3
#>   terms    crs        id                     
#>   <chr>    <chr>      <chr>                  
#> 1 geometry EPSG:26915 spatial_transform_PXKst
```
