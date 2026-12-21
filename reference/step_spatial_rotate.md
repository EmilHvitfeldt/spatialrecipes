# Rotated coordinates

`step_spatial_rotate()` creates a *specification* of a recipe step that
will create rotated x and y coordinates of one or more geometry columns
at one or several angles. The rotated axes are not aligned with north
and east, which lets tree-based models make splits that follow diagonal
spatial structure (Møller et al., 2020).

## Usage

``` r
step_spatial_rotate(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  angles = c(30, 60),
  crs = NULL,
  names = c("x", "y"),
  from_crs = NULL,
  center = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("spatial_rotate")
)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which geometry columns (`sfc`
  columns of points) to rotate, for example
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

- angles:

  A numeric vector of rotation angles in degrees, counted
  counter-clockwise. Each angle adds a rotated x and y pair of columns.
  Defaults to `c(30, 60)`. It is evaluated when the step is created and
  stored in the step, so it can't be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

- crs:

  An optional CRS to transform the selected columns to before they are
  rotated. Anything accepted by
  [`sf::st_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
  works, such as an EPSG code (`26915`), a string (`"EPSG:26915"`), or a
  `crs` object. The default, `NULL`, rotates the coordinates in the CRS
  of each column. It is evaluated when the step is created and stored in
  the step, so it can't be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

- names:

  A character vector of length 2 with the suffixes of the x and y
  columns. The new columns are named `{column}_{names[1]}_{angle}` and
  `{column}_{names[2]}_{angle}`. The angle is written in fixed notation
  rounded to 6 digits, with a negative sign spelled out as `neg` (for
  example `geometry_x_neg30`). Defaults to `c("x", "y")`.

- from_crs:

  A named list of the CRS of each geometry column, recorded when
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used. This field is a placeholder and is not meant to be set by the
  user.

- center:

  A named list with the center of each geometry column, recorded when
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

With the angle \\\theta\\, the new columns are \\x' = (x -
x_c)\cos\theta + (y - y_c)\sin\theta\\ and \\y' = -(x - x_c)\sin\theta +
(y - y_c)\cos\theta\\, where \\(x_c, y_c)\\ is the center of the points
of the column in the training data, recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html).
Rotating around the center, rather than the origin of the CRS, keeps the
new columns small and well scaled, and means the columns are centered on
the training data. Use
[`recipes::step_range()`](https://recipes.tidymodels.org/reference/step_range.html)
or
[`recipes::step_normalize()`](https://recipes.tidymodels.org/reference/step_normalize.html)
if another scale is needed.

Rotation is only meaningful in a projected CRS. The coordinates are
rotated in `crs` when it is set, and in the CRS of each column
otherwise. In both cases the CRS must not use longitude and latitude, so
use `crs` (or
[`step_spatial_transform()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_transform.md))
to project columns with longitude and latitude first. When `crs` is set,
every selected column must have a CRS. Use
[`sf::st_set_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
to assign a CRS to data that has none.

Only point geometries are supported. Rows with an empty point (such as
the ones
[`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
creates for missing coordinates) get `NA`. Any Z or M values are
ignored. Points that can't be transformed to `crs`, for example because
they are outside the area where it is valid, also get `NA` and trigger a
warning.

The CRS of the geometry columns is recorded in
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
and
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)
errors if the CRS of the new data differs from the recorded one.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms`, `angle`, `crs`,
and `id`, with one row per selected column and angle:

- terms:

  character, the selectors or variables selected

- angle:

  numeric, the rotation angle in degrees

- crs:

  character, a label for the target CRS, `NA` if `crs` is `NULL`

- id:

  character, id of this step

## References

Møller, A. B., Beucher, A. M., Pouladi, N., and Greve, M. H. (2020).
Oblique geographic coordinates as covariates for digital soil mapping.
*SOIL*, 6, 269-289.

## Examples

``` r
library(recipes)
data(ames, package = "modeldata")

# UTM zone 15N covers Ames
rec <- recipe(Sale_Price ~ Longitude + Latitude, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_rotate(all_geometry_predictors(), angles = c(15, 45), crs = 26915) |>
  prep()

bake(rec, new_data = NULL)
#> # A tibble: 2,930 × 5
#>    Sale_Price geometry_x_15 geometry_y_15 geometry_x_45 geometry_y_45
#>         <int>         <dbl>         <dbl>         <dbl>         <dbl>
#>  1     215000         2424.         1583.         2891.         159. 
#>  2     105000         2393.         1474.         2810.          79.7
#>  3     172000         2412.         1428.         2803.          30.3
#>  4     244000         2536.         1231.         2811.        -202. 
#>  5     189900         1097.         2740.         2320.        1825. 
#>  6     195500         1094.         2727.         2311.        1815. 
#>  7     213500         1568.         2849.         2783.        1684. 
#>  8     191500         1499.         2609.         2603.        1510. 
#>  9     236500         1588.         2630.         2690.        1483. 
#> 10     189000         1035.         2560.         2177.        1700. 
#> # ℹ 2,920 more rows

tidy(rec, number = 2)
#> # A tibble: 2 × 4
#>   terms    angle crs        id                  
#>   <chr>    <dbl> <chr>      <chr>               
#> 1 geometry    15 EPSG:26915 spatial_rotate_l3bgr
#> 2 geometry    45 EPSG:26915 spatial_rotate_l3bgr
```
