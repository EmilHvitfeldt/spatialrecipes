# Grid resolution

The resolution of the cells created by
[`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).
Larger values give smaller cells. The meaning depends on the `type` of
the step: the cell level for `"s2"` (0 to 30) and the number of
characters for `"geohash"` (1 to 12). The tunable method of the step
uses a range suited to its `type`.

## Usage

``` r
grid_resolution(range = c(4L, 14L), trans = NULL)
```

## Arguments

- range:

  A two-element vector holding the *defaults* for the smallest and
  largest possible values, respectively.

- trans:

  A `trans` object from the `scales` package, such as
  [`scales::transform_log10()`](https://scales.r-lib.org/reference/transform_log.html)
  or
  [`scales::transform_reciprocal()`](https://scales.r-lib.org/reference/transform_reciprocal.html).
  If not provided, the default is used which matches the units used in
  `range`. If no transformation, `NULL`.

## Value

A dials quantitative parameter object.

## See also

[`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md)

## Examples

``` r
grid_resolution()
#> Grid resolution (quantitative)
#> Range: [4, 14]
```
