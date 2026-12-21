# Distance to a reference location

`step_spatial_distance()` creates a *specification* of a recipe step
that will compute the distance from each geometry in one or more
geometry columns to a reference: a fixed set of geometries (`ref`), or a
second geometry column in the data (`ref_col`).

## Usage

``` r
step_spatial_distance(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  ref = NULL,
  ref_col = NULL,
  metric = c("haversine", "euclidean", "manhattan"),
  shape_distance = c("min_edge", "centroid", "hausdorff"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_distance")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points, lines or polygons) to compute distances from, for
  example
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

  An `sfc` or `sf` object of points, lines or polygons to measure
  distances to. It is evaluated when the step is created and stored in
  the step. It is transformed to the CRS of each selected column when
  the recipe is trained. Exactly one of `ref` and `ref_col` must be
  given.

- ref_col:

  A call to [`vars()`](https://dplyr.tidyverse.org/reference/vars.html)
  to select a second geometry column in the data to measure distances
  to, row by row. It must select exactly one `sfc` column with the same
  CRS as the columns in `...`, and is never itself used as a column to
  measure from. Exactly one of `ref` and `ref_col` must be given.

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
creates for missing coordinates) get a distance of `NA`.

Shapes other than points are measured with sf, according to
`shape_distance`:

- `"min_edge"`:

  the shortest distance between the two shapes. `"euclidean"` is planar
  in the units of the CRS, and `"haversine"` is geodesic in meters using
  s2, which needs
  [`sf::sf_use_s2()`](https://r-spatial.github.io/sf/reference/s2.html)
  to be `TRUE` and uses the same sphere radius of 6371010 meters as for
  points. `"manhattan"` is not supported.

- `"centroid"`:

  the distance between the centroids of the two shapes, measured as for
  points. Centroids are planar, so it needs a projected CRS and
  `"euclidean"` or `"manhattan"`, not `"haversine"`.

- `"hausdorff"`:

  the Hausdorff distance between the two shapes, the largest distance
  from a point on one shape to the nearest point on the other. It is
  computed by GEOS on a projected CRS, so it needs `"euclidean"`.

`shape_distance` has no effect when all geometries are points.

The new columns are plain numeric vectors, not `units` objects, and
depend on what is passed to the step:

- With `ref`, every selected column gets one new column for each point
  in `ref`, named `{column}_dist_{i}` where `i` is the position of the
  point in `ref`. One reference point gives one column and five
  reference points give five, each holding the distance from that row to
  that point. The distances to all points are computed for every row.

- With `ref_col`, every selected column gets a single new column named
  `{column}_dist`. The distance is computed row by row, between the
  point in the selected column and the point in `ref_col` on the same
  row.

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

[`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md)
for the direction to a reference.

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
  step_spatial_distance(all_geometry_predictors(), ref = fixed_points) |>
  prep()

# One column per reference point
bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 3
#>    Sale_Price geometry_dist_1 geometry_dist_2
#>         <int>           <dbl>           <dbl>
#>  1     215000           3852.           3202.
#>  2     105000           3758.           3090.
#>  3     172000           3744.           3047.
#>  4     244000           3724.           2868.
#>  5     189900           3990.           4448.
#>  6     195500           3977.           4436.
#>  7     213500           4298.           4478.
#>  8     191500           4055.           4248.
#>  9     236500           4118.           4258.
#> 10     189000           3801.           4287.
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 1 × 4
#>   terms    metric    shape_distance id                    
#>   <chr>    <chr>     <chr>          <chr>                 
#> 1 geometry haversine min_edge       spatial_distance_N1WRZ
```
