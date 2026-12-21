# Geometry shape descriptors

`step_spatial_shape()` creates a *specification* of a recipe step that
will create numeric columns describing how round, stretched, rotated or
winding each geometry in one or more geometry columns is. Polygon
examples are districts, parcels and building footprints. Line examples
are rivers and roads.

## Usage

``` r
step_spatial_shape(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  metrics = shape_choices,
  output = c("degrees", "sincos"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_shape")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns) to describe, for example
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

- metrics:

  A character vector of the shape descriptors to create, any of
  `"polsby_popper"`, `"reock"`, `"schwartzberg"`, `"elongation"`,
  `"orientation"` and `"sinuosity"`. Each metric adds one column per
  selected column, except `"orientation"` with `output = "sincos"`,
  which adds two. Defaults to all six. It is evaluated when the step is
  created and stored in the step, so it can't be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

- output:

  A single string, one of `"degrees"` or `"sincos"`. Only used by the
  `"orientation"` metric. `"degrees"` returns the orientation in degrees
  clockwise from north, in `[0, 180)`. `"sincos"` returns two columns,
  the sine and cosine of twice the orientation, which avoids the jump
  from 179 to 0 degrees. The angle is doubled because an orientation is
  the same after a half turn, so 0 and 180 degrees must give the same
  values. It is evaluated when the step is created and stored in the
  step, so it can't be tuned with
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

The new columns are named `{column}_{metric}`, for example
`geometry_polsby_popper`. With `output = "sincos"` the orientation
columns are named `{column}_orientation_sin` and
`{column}_orientation_cos`. The metrics apply to these geometry types,
and give `NA` for all others:

- `"polsby_popper"`:

  polygons and multipolygons. `4 * pi * area / perimeter^2`, between 0
  and 1, where 1 is a circle.

- `"reock"`:

  polygons and multipolygons. The area divided by the area of the
  smallest circle that contains the geometry, between 0 and 1.

- `"schwartzberg"`:

  polygons and multipolygons. The perimeter of the circle with the same
  area divided by the perimeter, between 0 and 1. This is the square
  root of `"polsby_popper"`.

- `"elongation"`:

  polygons and multipolygons. One minus the short side divided by the
  long side of the minimum rotated rectangle, between 0 (a square) and 1
  (a line).

- `"orientation"`:

  polygons and multipolygons. The direction of the long side of the
  minimum rotated rectangle, see `output`.

- `"sinuosity"`:

  linestrings. The length divided by the straight-line distance between
  the first and last vertex, at least 1. Closed lines have no such
  distance and give `NA`, as do multilinestrings, where the ends are
  ambiguous.

Missing and empty geometries also give `NA`, as do degenerate geometries
where a metric is undefined, such as the elongation of a polygon with no
area. The values are plain numbers, not `units` objects. The area of a
multipolygon is that of all its parts, and its perimeter includes the
boundaries of holes. The minimum circle and rectangle cover all parts.

`"polsby_popper"`, `"schwartzberg"` and `"sinuosity"` only use areas and
lengths, so they follow
[`step_spatial_measures()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_measures.md):
they are planar in a projected CRS, and geodesic for longitude and
latitude when
[`sf::sf_use_s2()`](https://r-spatial.github.io/sf/reference/s2.html) is
`TRUE`. `"reock"`, `"elongation"` and `"orientation"` need planar
geometry, so
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
errors if one of them is used on a column with longitude and latitude.
Use
[`step_spatial_reproject()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_reproject.md)
first to project the data.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs from the recorded one.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `metric`, and
`id`, with one row per selected column and metric:

- terms:

  character, the selectors or variables selected

- metric:

  character, the metric

- id:

  character, id of this step

## See also

[`step_spatial_measures()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_measures.md)
for areas, perimeters and lengths.

## Examples

``` r
library(recipes)

shapes <- tibble::tibble(
  y = 1:2,
  geometry = sf::st_sfc(
    sf::st_polygon(list(rbind(c(0, 0), c(4, 0), c(4, 1), c(0, 1), c(0, 0)))),
    sf::st_polygon(list(rbind(c(0, 0), c(2, 0), c(2, 2), c(0, 2), c(0, 0)))),
    crs = 3857
  )
)

rec <- recipe(y ~ ., data = shapes) |>
  step_spatial_shape(geometry, metrics = c("polsby_popper", "elongation")) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2 × 3
#>       y geometry_polsby_popper geometry_elongation
#>   <int>                  <dbl>               <dbl>
#> 1     1                  0.503                0.75
#> 2     2                  0.785                0   

tidy(rec, number = 1)
#> # A tibble: 2 × 3
#>   terms    metric        id                 
#>   <chr>    <chr>         <chr>              
#> 1 geometry polsby_popper spatial_shape_4y8jQ
#> 2 geometry elongation    spatial_shape_4y8jQ
```
