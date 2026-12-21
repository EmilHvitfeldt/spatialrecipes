# Summarize reference attributes within a radius

`step_spatial_summarize()` creates a *specification* of a recipe step
that will summarize, for each point in one or more geometry columns, an
attribute of the reference points within one or more radii, such as the
mean price of nearby listings.

## Usage

``` r
step_spatial_summarize(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  ref,
  ref_attr,
  radius,
  fn = "mean",
  value = NULL,
  fill = NA,
  metric = c("haversine", "euclidean", "manhattan"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_summarize")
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

  An `sf` object of points with the attribute to summarize. It is
  evaluated when the step is created and stored in the step. It is
  transformed to the CRS of each selected column when the recipe is
  trained.

- ref_attr:

  A single string, the name of the column of `ref` to summarize.

- radius:

  A numeric vector of one or more positive radii, in the units described
  for `metric`. Every radius creates one new column per selected column.
  This argument is tunable with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`spatial_radius()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/spatial_radius.md).

- fn:

  A character vector with one or more of `"mean"`, `"median"`, `"min"`,
  `"max"`, `"sum"`, `"share"` and `"share_total"`, or a named list of
  functions. A function receives the (non-missing) values of the
  reference points within the radius and must return a single value.
  Defaults to `"mean"`.

- value:

  A single value, required by and only allowed with `fn = "share"`: the
  category to take the share of.

- fill:

  A single number or `NA`, used for rows where the summary is undefined,
  because no reference point is within the radius or, for
  `"share_total"`, because the total is 0. Defaults to `NA`.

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

Only point geometries are supported. Rows with an empty point get `NA`.

Every selected column gets one new numeric column for each combination
of `fn` and `radius`, named `{column}_{fn}_{ref_attr}_{radius}`. The
reference points that are summarized are the same as in
[`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md):
the ones whose distance to the row is greater than 0 and at most the
radius, so a row doesn't summarize itself when `ref` contains the
training data. Reference points where a numeric `ref_attr` is missing or
not finite (`NA`, `NaN`, `Inf` and `-Inf`) are ignored, and so are
reference points where a non-numeric `ref_attr` is `NA`.

The built-in functions are:

- `"mean"`, `"median"`, `"min"` and `"max"` of the values. They are
  undefined (and get `fill`) when no reference point is within the
  radius.

- `"sum"`, the sum of the values. It is 0 when no reference point is
  within the radius.

- `"share"`, the proportion of the reference points within the radius
  where `ref_attr` equals `value`, for example the share of nearby parks
  that are `"large"`. It is undefined (and gets `fill`) when no
  reference point is within the radius.

- `"share_total"`, the sum of the values within the radius divided by
  the sum of the values of all reference points, so the share of a
  numeric total that is nearby. It is 0 when no reference point is
  within the radius, and undefined (and gets `fill`) when the total is
  0.

All but `"share"` require `ref_attr` to be numeric. Custom functions in
`fn` are undefined for an empty neighborhood and get `fill` without
being called.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `fn`, `ref_attr`,
`radius`, `metric`, and `id`, with one row for each combination of
selected column, function and radius:

- terms:

  character, the selectors or variables selected

- fn:

  character, the name of the function

- ref_attr:

  character, the summarized column of `ref`

- radius:

  numeric, the radius

- metric:

  character, the distance metric

- id:

  character, id of this step

## See also

[`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md)
for the number of reference points within a radius.

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

# Hand-picked points with a made-up attribute
fixed_points <- sf::st_sf(
  size = c(10, 30),
  geometry = sf::st_sfc(
    sf::st_point(c(-93.6460, 42.0254)),
    sf::st_point(c(-93.6136, 42.0256)),
    crs = 4326
  )
)

rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_summarize(
    all_geometry_predictors(),
    ref = fixed_points,
    ref_attr = "size",
    radius = 3000,
    fn = c("mean", "max")
  ) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 3
#>    Sale_Price geometry_mean_size_3000 geometry_max_size_3000
#>         <int>                   <dbl>                  <dbl>
#>  1     215000                      NA                     NA
#>  2     105000                      NA                     NA
#>  3     172000                      NA                     NA
#>  4     244000                      30                     30
#>  5     189900                      NA                     NA
#>  6     195500                      NA                     NA
#>  7     213500                      NA                     NA
#>  8     191500                      NA                     NA
#>  9     236500                      NA                     NA
#> 10     189000                      NA                     NA
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 2 × 6
#>   terms    fn    ref_attr radius metric    id                     
#>   <chr>    <chr> <chr>     <dbl> <chr>     <chr>                  
#> 1 geometry mean  size       3000 haversine spatial_summarize_PXKst
#> 2 geometry max   size       3000 haversine spatial_summarize_PXKst
```
