# Transfer polygon attributes to geometry columns

`step_spatial_join()` creates a *specification* of a recipe step that
will find, for each geometry in one or more geometry columns, the
reference polygon it relates to, and copy attributes of that polygon
onto the row, such as the census tract, its income or its land-use
class.

## Usage

``` r
step_spatial_join(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  ref,
  ref_cols,
  predicate = c("intersects", "within", "covered_by", "touches", "crosses", "overlaps",
    "contains", "covers"),
  multiple = c("first", "error"),
  from_crs = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_join")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points, lines or polygons) to join, for example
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

  An `sf` object of polygons with the attributes to transfer. It is
  evaluated when the step is created and stored in the step. It is
  transformed to the CRS of each selected column when the recipe is
  trained. Only the geometry and the columns in `ref_cols` are stored.

- ref_cols:

  A character vector with the names of the columns of `ref` to transfer.
  They must be plain numeric (no classes such as `units`), logical,
  character or factor columns.

- predicate:

  The spatial predicate that decides which polygons a geometry relates
  to. One of `"intersects"`, `"within"`, `"covered_by"`, `"touches"`,
  `"crosses"`, `"overlaps"`, `"contains"` and `"covers"`. The geometry
  of the row is the first argument of the predicate and the polygon the
  second, so `"within"` finds the polygons that contain the row.
  Defaults to `"intersects"`.

- multiple:

  What to do with a geometry that relates to several polygons. `"first"`
  uses the polygon that comes first in `ref`, and `"error"` throws an
  error when
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
  finds such a geometry. Defaults to `"first"`.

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

Points, lines and polygons are supported in the selected columns,
including their multi versions (`GEOMETRYCOLLECTION` is not), and `ref`
must contain polygons or multipolygons. For points, `"intersects"` and
`"within"` give the same result except for points that lie on the
boundary of a polygon, where only `"intersects"` matches.

Every selected column gets one new column for each entry of `ref_cols`,
named `{column}_{ref_col}`. Rows with an empty geometry, and rows that
don't relate to any polygon, get `NA`. Character and factor attributes
become factors, with the levels fixed in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html):
the levels of a factor, and the sorted unique values of a character
vector. Values that don't occur in `ref` therefore can't appear in new
data. Numeric and logical attributes keep their type. An `NA` in an
attribute of `ref` is kept as `NA`, so it can't be told apart from a row
that doesn't relate to any polygon.

A geometry can relate to several polygons when the polygons overlap, or
when it lies on the shared boundary of two polygons. With
`multiple = "first"` the choice is deterministic, always the first
matching polygon in `ref`, so order `ref` accordingly if one polygon
should win.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `ref_col`,
`predicate`, and `id`, with one row for each combination of selected
column and attribute:

- terms:

  character, the selectors or variables selected

- ref_col:

  character, the transferred column of `ref`

- predicate:

  character, the spatial predicate

- id:

  character, id of this step

## See also

[`step_spatial_summarize()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_summarize.md)
for summaries of the reference points within a radius.

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

# Two made-up districts with an attribute each
districts <- sf::st_sf(
  district = c("west", "east"),
  density = c(10, 30),
  geometry = sf::st_sfc(
    sf::st_polygon(list(rbind(
      c(-93.70, 41.98), c(-93.63, 41.98), c(-93.63, 42.07),
      c(-93.70, 42.07), c(-93.70, 41.98)
    ))),
    sf::st_polygon(list(rbind(
      c(-93.63, 41.98), c(-93.55, 41.98), c(-93.55, 42.07),
      c(-93.63, 42.07), c(-93.63, 41.98)
    ))),
    crs = 4326
  )
)

rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_join(
    all_geometry_predictors(),
    ref = districts,
    ref_cols = c("district", "density")
  ) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 3
#>    Sale_Price geometry_district geometry_density
#>         <int> <fct>                        <dbl>
#>  1     215000 east                            30
#>  2     105000 east                            30
#>  3     172000 east                            30
#>  4     244000 east                            30
#>  5     189900 west                            10
#>  6     195500 west                            10
#>  7     213500 west                            10
#>  8     191500 west                            10
#>  9     236500 west                            10
#> 10     189000 west                            10
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 2 × 4
#>   terms    ref_col  predicate  id                
#>   <chr>    <chr>    <chr>      <chr>             
#> 1 geometry district intersects spatial_join_Z3jx2
#> 2 geometry density  intersects spatial_join_Z3jx2
```
