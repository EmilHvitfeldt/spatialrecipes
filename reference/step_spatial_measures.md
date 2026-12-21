# Geometry measures

`step_spatial_measures()` creates a *specification* of a recipe step
that will create numeric columns with the area, perimeter, length or
vertex count of one or more geometry columns. These describe the size
and complexity of polygons and lines, such as parcels, districts, rivers
and roads.

## Usage

``` r
step_spatial_measures(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  measures = c("area", "perimeter", "length", "vertex_count"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_measures")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns) to measure, for example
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

- measures:

  A character vector of the measures to create, any of `"area"`,
  `"perimeter"`, `"length"` and `"vertex_count"`. Each measure adds one
  column per selected column. Defaults to all four. It is evaluated when
  the step is created and stored in the step, so it can't be tuned with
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

The new columns are named `{column}_{measure}`, for example
`geometry_area`. The measures apply to these geometry types, and give
`NA` for all others:

- `"area"`:

  polygons and multipolygons.

- `"perimeter"`:

  polygons and multipolygons. The length of the boundary, including the
  boundaries of holes.

- `"length"`:

  linestrings and multilinestrings. Polygons have a `"perimeter"`, not a
  `"length"`.

- `"vertex_count"`:

  every geometry type. The number of coordinates of all parts and rings,
  so the closing vertex of a polygon ring is counted.

Missing and empty geometries also give `NA`. The values are plain
numbers, not `units` objects.

The measures are computed with
[`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html)
and
[`sf::st_length()`](https://r-spatial.github.io/sf/reference/geos_measures.html)
(on the boundary for the perimeter), so no CRS is required and nothing
is transformed. In a projected CRS, or without a CRS, the measures are
planar and in the units of the CRS (for example square meters and
meters). For columns with longitude and latitude, and when
[`sf::sf_use_s2()`](https://r-spatial.github.io/sf/reference/s2.html) is
`TRUE`, they are geodesic and in square meters and meters, so an
equal-area CRS is not needed. With `sf::sf_use_s2(FALSE)`, sf needs the
lwgeom package for these columns and errors if it isn't installed.
Polygons with longitude and latitude must be valid on the sphere,
otherwise sf errors. Use
[`sf::st_make_valid()`](https://r-spatial.github.io/sf/reference/valid.html)
to repair them. Use
[`step_spatial_transform()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_transform.md)
first to measure in a specific CRS, such as an equal-area one.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs from the recorded one.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `measure`, and
`id`, with one row per selected column and measure:

- terms:

  character, the selectors or variables selected

- measure:

  character, the measure

- id:

  character, id of this step

## Examples

``` r
library(recipes)

hulls <- tibble::tibble(
  y = 1:2,
  geometry = sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(2, 0), c(2, 1), c(0, 1), c(0, 0)))),
    sf::st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 0)))),
    crs = 3857
  )
)

rec <- recipe(y ~ ., data = hulls) |>
  step_spatial_measures(geometry, measures = c("area", "perimeter")) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2 × 3
#>       y geometry_area geometry_perimeter
#>   <int>         <dbl>              <dbl>
#> 1     1           2                 6   
#> 2     2           0.5               3.41

tidy(rec, number = 1)
#> # A tibble: 2 × 3
#>   terms    measure   id                    
#>   <chr>    <chr>     <chr>                 
#> 1 geometry area      spatial_measures_E6kU1
#> 2 geometry perimeter spatial_measures_E6kU1
```
