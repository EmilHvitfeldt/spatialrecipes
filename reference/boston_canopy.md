# Boston tree canopy and heat index data

Tree canopy coverage and change for the city of Boston, Massachusetts
from 2014 to 2019, together with temperature and heat index data for
July 2019. The data is aggregated to a grid of regular 25 hectare
hexagons, clipped to the city boundaries, so the hexagons along the
coast and the city limits are irregular.

## Usage

``` r
boston_canopy
```

## Format

A data frame (of class `sf`, `tbl_df`, `tbl` and `data.frame`) with 682
rows and 19 columns:

- grid_id:

  Unique identifier of each hexagon. Letters give the X position in the
  grid (west to east) and numbers the Y position (north to south).

- land_area:

  Area excluding water bodies, in square meters. The hexagon `"AC-9"`
  has no land, so its canopy columns are all 0.

- canopy_gain:

  Area of canopy gain between the two years, in square meters.

- canopy_loss:

  Area of canopy loss between the two years, in square meters.

- canopy_no_change:

  Area of no canopy change between the two years, in square meters.

- canopy_area_2014:

  Total canopy area in 2014 (the baseline), in square meters.

- canopy_area_2019:

  Total canopy area in 2019, in square meters.

- change_canopy_area:

  The change in canopy area between the two years, in square meters.

- change_canopy_percentage:

  The gain or loss of canopy relative to 2014, as a percentage: (2019
  canopy - 2014 canopy) / 2014 canopy.

- canopy_percentage_2014:

  Canopy as a percentage of land area in 2014.

- canopy_percentage_2019:

  Canopy as a percentage of land area in 2019.

- change_canopy_absolute:

  Change in percent canopy from 2014 to 2019, in percentage points.

- mean_temp_morning:

  Mean temperature for July 2019 from 6am to 7am.

- mean_temp_evening:

  Mean temperature for July 2019 from 7pm to 8pm.

- mean_temp:

  Mean temperature for July 2019 from 6am to 7am, 3pm to 4pm and 7pm to
  8pm combined.

- mean_heat_index_morning:

  Mean heat index for July 2019 from 6am to 7am.

- mean_heat_index_evening:

  Mean heat index for July 2019 from 7pm to 8pm.

- mean_heat_index:

  Mean heat index for July 2019 from 6am to 7am, 3pm to 4pm and 7pm to
  8pm combined.

- geometry:

  The hexagon, as an `sfc` column in EPSG:26919 (NAD83 / UTM zone 19N),
  in meters.

The source does not state the temperature unit. The values, around 90,
are consistent with degrees Fahrenheit. 37 hexagons have no heat
measurements.

## Source

Canopy data is from
<https://data.boston.gov/dataset/hex-tree-canopy-change-metrics> and
heat data is from <https://data.boston.gov/dataset/hex-mean-heat-index>.
Most field definitions are from
<https://data.boston.gov/dataset/canopy-change-assessment-data-dictionary>.
Prepared for R by the spatialsample package.

## Details

This is the dataset of the same name in the spatialsample package, with
three changes: the geometry is reprojected to EPSG:26919 (NAD83 / UTM
zone 19N), so the linear units are meters, the area columns are
converted from square US survey feet to square meters, and missing heat
measurements, which are coded as 0 in the source, are `NA`.

The data is made available under the Public Domain Dedication and
License v1.0, whose full text can be found at
<https://opendatacommons.org/licenses/pddl/1-0/>.

## Examples

``` r
boston_canopy
#> Simple feature collection with 682 features and 18 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: 319362.5 ymin: 4677280 xmax: 341516.2 ymax: 4695785
#> Projected CRS: NAD83 / UTM zone 19N
#> # A tibble: 682 × 19
#>    grid_id land_area canopy_gain canopy_loss canopy_no_change canopy_area_2014
#>  * <chr>       <dbl>       <dbl>       <dbl>            <dbl>            <dbl>
#>  1 AB-4       73862.      1424.         290.           4987.             5277.
#>  2 I-33       24695.       822.        1096.           7309.             8405.
#>  3 AO-9       25098.       575.         110.           2502.             2612.
#>  4 H-10      250049.      6791.        7466.          32128.            39594.
#>  5 V-7        10023.        20.3        336.             22.3             358.
#>  6 Q-22      246016.     11354.       14329.          95378.           109707.
#>  7 X-4        78834.       769.         164.            638.              802.
#>  8 P-18      249978.     10306.       10512.          85019.            95531.
#>  9 J-29      239178.      3537.        1443.         221913.           223355.
#> 10 G-28      245407.      8085.        3646.         111719.           115365.
#> # ℹ 672 more rows
#> # ℹ 13 more variables: canopy_area_2019 <dbl>, change_canopy_area <dbl>,
#> #   change_canopy_percentage <dbl>, canopy_percentage_2014 <dbl>,
#> #   canopy_percentage_2019 <dbl>, change_canopy_absolute <dbl>,
#> #   mean_temp_morning <dbl>, mean_temp_evening <dbl>, mean_temp <dbl>,
#> #   mean_heat_index_morning <dbl>, mean_heat_index_evening <dbl>,
#> #   mean_heat_index <dbl>, geometry <MULTIPOLYGON [m]>

plot(boston_canopy["mean_temp"])
```
