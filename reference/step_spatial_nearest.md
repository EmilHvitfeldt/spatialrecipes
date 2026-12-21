# Nearest reference point

`step_spatial_nearest()` creates a *specification* of a recipe step that
will find, for each geometry in one or more geometry columns, the
nearest geometry in a fixed set of reference geometries. It returns the
distance to it.

## Usage

``` r
step_spatial_nearest(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  ref,
  metric = c("haversine", "euclidean", "manhattan"),
  shape_distance = c("min_edge", "centroid", "hausdorff"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_nearest")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points, lines or polygons) to find the nearest reference
  geometry for, for example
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

  An `sfc` or `sf` object of points, lines or polygons to search. It is
  evaluated when the step is created and stored in the step. It is
  transformed to the CRS of each selected column when the recipe is
  trained. Only the geometry is used, any attributes of an `sf` object
  are ignored.

- metric:

  A single string, one of `"haversine"`, `"euclidean"` or `"manhattan"`.
  `"haversine"` measures great-circle distance on a sphere with a radius
  of 6371010 meters (the radius used by s2, so distances match
  [`sf::st_distance()`](https://r-spatial.github.io/sf/reference/geos_measures.html)),
  requires longitude and latitude coordinates, and returns meters.
  `"euclidean"` and `"manhattan"` measure in the units of a projected
  (or missing) CRS and error on longitude and latitude coordinates.
  Lines and polygons are measured with sf, where `"manhattan"` is not
  supported. Defaults to `"haversine"`.

- shape_distance:

  A single string, one of `"min_edge"`, `"centroid"` or `"hausdorff"`,
  for how the distance is measured when lines or polygons are involved.
  `"min_edge"` is the shortest distance between the two shapes,
  `"centroid"` first reduces every shape to its centroid, and
  `"hausdorff"` is the Hausdorff distance between the two shapes. It has
  no effect on points. Defaults to `"min_edge"`. It is evaluated when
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

See the [Distances, directions and nearest
locations](https://emilhvitfeldt.github.io/spatialrecipes/articles/distances.html)
article for maps of what this step does.

Points, lines and polygons are supported, including their multi versions
(`GEOMETRYCOLLECTION` is not). The distance between two shapes is the
shortest distance between them, so it is 0 for a point inside a polygon
and for shapes that touch or overlap. Rows with an empty geometry (such
as the empty points
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates for missing coordinates) get `NA`.

Shapes other than points are measured with sf, according to
`shape_distance`. See the details of
[`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md)
for how each option combines with `metric`. `shape_distance` has no
effect when all geometries are points.

Every selected column gets a new column, `{column}_nearest_dist`, with
the distance to the nearest geometry in `ref`, as a plain numeric vector
in the units described for `metric`.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `metric`,
`shape_distance`, and `id`:

- terms:

  character, the selectors or variables selected

- metric:

  character, the distance metric

- shape_distance:

  character, how distances to shapes are measured

- id:

  character, id of this step

## See also

[`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md)
for the distance to every reference geometry.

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
  step_spatial_nearest(all_geometry_predictors(), ref = fixed_points) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 2
#>    Sale_Price geometry_nearest_dist
#>         <int>                 <dbl>
#>  1     215000                 3202.
#>  2     105000                 3090.
#>  3     172000                 3047.
#>  4     244000                 2868.
#>  5     189900                 3990.
#>  6     195500                 3977.
#>  7     213500                 4298.
#>  8     191500                 4055.
#>  9     236500                 4118.
#> 10     189000                 3801.
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 1 × 4
#>   terms    metric    shape_distance id                   
#>   <chr>    <chr>     <chr>          <chr>                
#> 1 geometry haversine min_edge       spatial_nearest_N7gYB
```
