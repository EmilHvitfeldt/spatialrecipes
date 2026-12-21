# Unit-sphere Cartesian coordinates

`step_spatial_sphere()` creates a *specification* of a recipe step that
will convert the longitude and latitude of one or more geometry columns
into Cartesian `x`, `y` and `z` coordinates on the unit sphere.

## Usage

``` r
step_spatial_sphere(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  names = c("x", "y", "z"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_sphere")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points) to convert, for example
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

- names:

  A character vector of length 3 with the suffixes of the x, y and z
  columns. The new columns are named `{column}_{names[1]}`,
  `{column}_{names[2]}` and `{column}_{names[3]}`. Defaults to
  `c("x", "y", "z")`.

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

Longitude jumps from 180 to -180 at the antimeridian, so nearby points
can end up far apart in a model. On the unit sphere, nearby points are
close in all three columns, with `x = cos(lat) * cos(lon)`,
`y = cos(lat) * sin(lon)` and `z = sin(lat)`.

The coordinates are on a sphere of radius 1. There is no radius
argument, use
[`recipes::step_normalize()`](https://recipes.tidymodels.org/reference/step_normalize.html)
or
[`recipes::step_range()`](https://recipes.tidymodels.org/reference/step_range.html)
if another scale is needed.

The geometry columns must have a CRS. Columns with longitude and
latitude coordinates are used as is. Columns in a projected CRS are
transformed to longitude and latitude (EPSG:4326) first, so the CRS must
be known. Use
[`sf::st_set_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
to assign a CRS to data that has none.

Only point geometries are supported. Rows with an empty point (such as
the ones
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates for missing coordinates) get `NA`. Any Z or M values are
ignored. Points that can't be transformed to longitude and latitude also
get `NA` and trigger a warning.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs from the recorded one.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms` and `id`:

- terms:

  character, the selectors or variables selected

- id:

  character, id of this step

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_sphere(all_geometry_predictors()) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 4
#>    Sale_Price geometry_x geometry_y geometry_z
#>         <int>      <dbl>      <dbl>      <dbl>
#>  1     215000    -0.0469     -0.741      0.670
#>  2     105000    -0.0469     -0.741      0.670
#>  3     172000    -0.0469     -0.741      0.670
#>  4     244000    -0.0468     -0.741      0.670
#>  5     189900    -0.0471     -0.741      0.670
#>  6     195500    -0.0471     -0.741      0.670
#>  7     213500    -0.0471     -0.741      0.670
#>  8     191500    -0.0471     -0.741      0.670
#>  9     236500    -0.0470     -0.741      0.670
#> 10     189000    -0.0471     -0.741      0.670
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 1 × 2
#>   terms    id                  
#>   <chr>    <chr>               
#> 1 geometry spatial_sphere_EZ1U7
```
