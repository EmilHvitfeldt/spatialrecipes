# Euclidean distance fields

`step_spatial_distance_field()` creates a *specification* of a recipe
step that will compute the Euclidean distance from each point in one or
more geometry columns to the four corners and the center of the study
area. The five distance columns let a model carve up space with
distance-based splits (Behrens et al., 2018).

## Usage

``` r
step_spatial_distance_field(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  bbox = NULL,
  from_crs = NULL,
  anchors = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_distance_field")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points) to compute distances from, for example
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

- bbox:

  An optional study area, as a `bbox` object from
  [`sf::st_bbox()`](https://r-spatial.github.io/sf/reference/st_bbox.html),
  or an `sfc` or `sf` object whose bounding box is used. It is
  transformed to the CRS of each selected column when the recipe is
  trained. The default, `NULL`, uses the bounding box of the points of
  each column in the training data. It is captured when the step is
  created and checked when the recipe is trained, so it can't be tuned
  with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).
  Once trained, the step only keeps the resulting anchor points.

- from_crs:

  A named list of the CRS of each geometry column, recorded when
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used. This field is a placeholder and is not meant to be set by the
  user.

- anchors:

  A named list with the coordinates of the five anchor points of each
  geometry column, recorded when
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

Every selected column gets five new numeric columns, named
`{column}_dist_topleft`, `{column}_dist_topright`,
`{column}_dist_bottomleft`, `{column}_dist_bottomright` and
`{column}_dist_center`. They hold the distance from each row to the
corresponding anchor point of the study area, in the units of the CRS.
Top means the largest y coordinate and right means the largest x
coordinate.

The study area is the bounding box of the training points of the column,
computed in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
unless `bbox` is set. Set `bbox` when the training data does not cover
the area of interest, so that the anchor points are the same for any
sample of the data.

If `bbox` is in a different CRS than a column, its four corners are
transformed and the bounding box of the transformed corners is used. The
edges of the box are not densified, so for large areas the anchor points
can differ slightly from the true corners of the study area. Give `bbox`
in the CRS of the column to avoid this.

If the study area has no width or no height, for example because the
training points lie on a line, some anchor points coincide and
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
warns that some distance columns are identical.

Distances are Euclidean, so the CRS of the columns must not use
longitude and latitude. Use
[`step_spatial_reproject()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_reproject.md)
to project columns first.

Only point geometries are supported. Rows with an empty point (such as
the ones
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates for missing coordinates) get `NA`. Any Z or M values are
ignored.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms` and `id`:

- terms:

  character, the selectors or variables selected

- id:

  character, id of this step

## References

Behrens, T., Schmidt, K., Viscarra Rossel, R. A., Gries, P., Scholten,
T., and MacMillan, R. A. (2018). Spatial modelling with Euclidean
distance fields and machine learning. *European Journal of Soil
Science*, 69(5), 757-770.

## See also

[`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md)
for distances to your own reference points.

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

# UTM zone 15N covers Ames
rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_reproject(all_geometry_predictors(), crs = 26915) |>
  step_spatial_distance_field(all_geometry_predictors()) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 6
#>    Sale_Price geometry_dist_topleft geometry_dist_topright
#>         <int>                 <dbl>                  <dbl>
#>  1     215000                 6182.                  3636.
#>  2     105000                 6201.                  3671.
#>  3     172000                 6239.                  3655.
#>  4     244000                 6437.                  3553.
#>  5     189900                 4519.                  5068.
#>  6     195500                 4520.                  5068.
#>  7     213500                 4937.                  4634.
#>  8     191500                 4942.                  4648.
#>  9     236500                 5020.                  4564.
#> 10     189000                 4522.                  5095.
#> # ℹ 2,920 more rows
#> # ℹ 3 more variables: geometry_dist_bottomleft <dbl>,
#> #   geometry_dist_bottomright <dbl>, geometry_dist_center <dbl>

tidy(rec, number = 3)
#> # A tibble: 1 × 2
#>   terms    id                          
#>   <chr>    <chr>                       
#> 1 geometry spatial_distance_field_5CjcJ
```
