# Kernel density of reference points

`step_spatial_kde()` creates a *specification* of a recipe step that
will estimate, for each point in one or more geometry columns, the
kernel density of a fixed set of reference points at that location. It
is a smooth alternative to
[`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md):
nearby reference points contribute more than distant ones, so there is
no cliff at the edge of a radius.

## Usage

``` r
step_spatial_kde(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  ref,
  bandwidth,
  kernel = c("gaussian", "epanechnikov", "quartic", "triangular", "uniform"),
  metric = c("haversine", "euclidean"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_kde")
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

  An `sfc` or `sf` object of points to estimate the density of. It is
  evaluated when the step is created and stored in the step. It is
  transformed to the CRS of each selected column when the recipe is
  trained. Only the geometry is used, any attributes of an `sf` object
  are ignored.

- bandwidth:

  A numeric vector of one or more positive bandwidths, in the units
  described for `metric`. The bandwidth is the scale of the kernel: the
  standard deviation for `"gaussian"`, and the distance beyond which a
  reference point no longer contributes for the other kernels. Every
  bandwidth creates one new column per selected column. There is no
  default, since a good bandwidth depends on the scale of the data. This
  argument is tunable with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`spatial_bandwidth()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/spatial_bandwidth.md).

- kernel:

  A single string, one of `"gaussian"`, `"epanechnikov"`, `"quartic"`,
  `"triangular"` or `"uniform"`. Defaults to `"gaussian"`.

- metric:

  A single string, one of `"haversine"` or `"euclidean"`. `"haversine"`
  measures great-circle distance on a sphere with a radius of 6371010
  meters (the radius used by s2, so distances match
  [`sf::st_distance()`](https://r-spatial.github.io/sf/reference/geos_measures.html)),
  requires longitude and latitude coordinates, and returns meters.
  `"euclidean"` measures in the units of a projected (or missing) CRS
  and errors on longitude and latitude coordinates. Defaults to
  `"haversine"`.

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

Every selected column gets one new numeric column for each value in
`bandwidth`, named `{column}_kde_{bandwidth}`, with the sum over all
reference points at distance \\d\\ greater than 0 of the two-dimensional
kernel \\K(d / h) / h^2\\, where \\h\\ is the bandwidth. Every kernel
integrates to 1 over the plane, so the result is the density of
reference points per unit area, in reference points per squared meter
for `"haversine"` and per squared CRS unit for `"euclidean"`.
Multiplying it by an area gives the expected number of reference points
in that area, and it is comparable between bandwidths. The values are
small when the unit is small, which matters for models that are
sensitive to scale, so consider normalizing the new columns, for example
with
[`recipes::step_normalize()`](https://recipes.tidymodels.org/reference/step_normalize.html).

The kernels, with \\u = d / h\\, are:

- `"gaussian"`: proportional to \\\exp(-u^2 / 2)\\, with no cutoff.

- `"epanechnikov"`: proportional to \\1 - u^2\\ for \\u \< 1\\.

- `"quartic"`: proportional to \\(1 - u^2)^2\\ for \\u \< 1\\.

- `"triangular"`: proportional to \\1 - u\\ for \\u \< 1\\.

- `"uniform"`: constant for \\u \le 1\\, which is
  [`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md)
  divided by the area of the circle.

Reference points at (numerically) distance 0 are left out, so a row
doesn't contribute to its own density when `ref` contains the training
data, even if `ref` was transformed from another CRS, and training and
new data are treated the same. This also means that other reference
points at exactly the same location as the row are left out.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `bandwidth`,
`kernel`, `metric`, and `id`, with one row for each combination of
selected column and bandwidth:

- terms:

  character, the selectors or variables selected

- bandwidth:

  numeric, the bandwidth

- kernel:

  character, the kernel

- metric:

  character, the distance metric

- id:

  character, id of this step

## See also

[`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md)
for the number of reference points within a radius, and
[`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md)
for the distance to the nearest reference point.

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
  step_spatial_kde(
    all_geometry_predictors(),
    ref = fixed_points,
    bandwidth = c(1000, 3000)
  ) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 3
#>    Sale_Price geometry_kde_1000 geometry_kde_3000
#>         <int>             <dbl>             <dbl>
#>  1     215000          1.04e- 9      0.0000000178
#>  2     105000          1.48e- 9      0.0000000185
#>  3     172000          1.68e- 9      0.0000000187
#>  4     244000          2.76e- 9      0.0000000194
#>  5     189900          6.36e-11      0.0000000132
#>  6     195500          6.70e-11      0.0000000133
#>  7     213500          2.25e-11      0.0000000121
#>  8     191500          6.20e-11      0.0000000136
#>  9     236500          5.16e-11      0.0000000134
#> 10     189000          1.32e-10      0.0000000143
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 2 × 5
#>   terms    bandwidth kernel   metric    id               
#>   <chr>        <dbl> <chr>    <chr>     <chr>            
#> 1 geometry      1000 gaussian haversine spatial_kde_yYUCW
#> 2 geometry      3000 gaussian haversine spatial_kde_yYUCW
```
