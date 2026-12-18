# Kernel bandwidth

The bandwidth used by
[`step_spatial_kde()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_kde.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).
The unit is the one of the `metric` of the step: meters for
`"haversine"` and CRS units otherwise, so the default range is only a
starting point and usually needs adjusting with
[`dials::update.parameters()`](https://dials.tidymodels.org/reference/update.parameters.html)
or `range`.

## Usage

``` r
spatial_bandwidth(range = c(100, 5000), trans = NULL)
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

[`step_spatial_kde()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_kde.md)

## Examples

``` r
spatial_bandwidth()
#> Kernel bandwidth (quantitative)
#> Range: [100, 5000]
```
