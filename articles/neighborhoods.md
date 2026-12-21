# Neighborhoods: counts, densities and summaries

A home is shaped by its surroundings: how many other homes are close,
how crowded the area is, how old the buildings around it are. This
article shows visually how the steps that describe a neighborhood work.

``` r

library(spatialrecipes)
library(recipes)

data(ames, package = "modeldata")
```

## The setup

We use the Ames housing data again, projected to UTM zone 15N so that
distances are in meters. This time we keep `Year_Built` as well.

``` r

base_rec <- recipe(Sale_Price ~ Longitude + Latitude + Year_Built, data = ames) |>
  step_sfc_point(lon = Longitude, lat = Latitude) |>
  step_spatial_transform(all_geometry_predictors(), crs = 26915)
```

The reference points are the homes themselves, as an `sf` object with
the attribute we want to summarize. A home never counts itself, so
describing the homes with the homes is fine.

``` r

homes <- sf::st_as_sf(bake(prep(base_rec), new_data = NULL))
ref <- homes[, "Year_Built"]
```

![Map of Ames with 2,930 grey points for the homes and one dark point, a
home in a fairly crowded part of the
city.](neighborhoods_files/figure-html/setup-map-1.png)

We follow the dark home, called A, through the figures and tables. The
tables show the new columns for its row.

## Counting nearby points

[`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md)
counts the reference points within a radius. Give it several radii to
get one column for each.

``` r

count_rec <- base_rec |>
  step_spatial_count(
    all_geometry_predictors(),
    ref = ref,
    radius = c(250, 500, 1000),
    metric = "euclidean"
  )

count_baked <- bake(prep(count_rec), new_data = NULL)
followed(ctx, count_baked)
#> # A tibble: 1 × 4
#>   home  geometry_count_250 geometry_count_500 geometry_count_1000
#>   <chr>              <int>              <int>               <int>
#> 1 A                     26                125                 450
```

For the followed home, the circles below show what each radius counts.

![Three maps of the same area of Ames, each centered on one home with a
circle around it. The circles have radius 250, 500 and 1000 meters, the
homes inside each circle are dark, and each map is labeled with the
number of homes
inside.](neighborhoods_files/figure-html/count-circles-1.png)

Doing this for every home gives a map of how crowded each part of the
city is.

![Three maps of Ames, one per radius of 250, 500 and 1000 meters. Every
home is colored by the number of other homes within the radius. The
small radius gives a patchy map with low counts, and the large radius a
smooth one with the highest counts in the dense parts of the east and
north.](neighborhoods_files/figure-html/count-map-1.png)

A small radius picks out the block a home is on, and a large one the
part of town. Subtracting two columns gives a ring:
`geometry_count_1000 - geometry_count_500` is the number of homes
between 500 and 1000 meters away.

## Smoothing the count

A count has a cliff at the edge of the radius: a home 499 meters away
counts fully and one at 501 meters not at all.
[`step_spatial_kde()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_kde.md)
replaces the cliff with a kernel, so that nearby points contribute more
than distant ones.

``` r

kde_rec <- base_rec |>
  step_spatial_kde(
    all_geometry_predictors(),
    ref = ref,
    bandwidth = c(250, 500, 1000),
    metric = "euclidean"
  )

kde_baked <- bake(prep(kde_rec), new_data = NULL)
followed(ctx, kde_baked)
#> # A tibble: 1 × 4
#>   home  geometry_kde_250 geometry_kde_500 geometry_kde_1000
#>   <chr>            <dbl>            <dbl>             <dbl>
#> 1 A             0.000152         0.000138         0.0000890
```

The new columns are densities, in homes per square meter, which is why
the numbers are small. The kernel decides how a single point contributes
at each distance, here for a bandwidth of 1000 meters.

![Line chart of the density that one reference point contributes against
the distance to it, for five kernels. The gaussian curve is smooth and
never reaches zero. The epanechnikov, quartic and triangular curves fall
to zero at 1000 meters, and the uniform kernel is a flat line that drops
to zero at 1000 meters.](neighborhoods_files/figure-html/kernels-1.png)

The default `"gaussian"` kernel fades without a cutoff, and the others
reach zero at the bandwidth. The `"uniform"` kernel is the count again,
divided by the area of the circle.

![Three maps of Ames, one per bandwidth of 250, 500 and 1000 meters.
Every home is colored by the density of homes around it, in homes per
square kilometer. The small bandwidth shows separate hot spots, and the
large one blends them into broad
areas.](neighborhoods_files/figure-html/kde-map-1.png)

The maps show the same pattern as the counts, without the blocky edges.
The densities are in homes per square kilometer here, which is the
values above times 1,000,000.

## Summarizing what is nearby

Counting treats every reference point alike.
[`step_spatial_summarize()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_summarize.md)
summarizes an attribute of the points within the radius instead, such as
the mean year built of the surrounding homes.

``` r

summarize_rec <- base_rec |>
  step_spatial_summarize(
    all_geometry_predictors(),
    ref = ref,
    ref_attr = "Year_Built",
    radius = c(250, 500, 1000),
    fn = "mean",
    metric = "euclidean"
  )

summarize_baked <- bake(prep(summarize_rec), new_data = NULL)
followed(ctx, summarize_baked)
#> # A tibble: 1 × 4
#>   home  geometry_mean_Year_Built_250 geometry_mean_Year_Built_500 geometry_mean_Year_Built_1000
#>   <chr>                        <dbl>                        <dbl>                         <dbl>
#> 1 A                            1991.                        1992.                         1994.
```

It looks at the same homes as the count did, now colored by the year
they were built.

![Three maps of the same area of Ames, each centered on one home with a
circle around it. The circles have radius 250, 500 and 1000 meters. The
homes inside each circle are colored by the year built, and each map is
labeled with the mean year built of the homes
inside.](neighborhoods_files/figure-html/summarize-circles-1.png)

![Three maps of Ames, one per radius of 250, 500 and 1000 meters. Every
home is colored by the mean year built of the homes around it. Old and
new parts of the city show up as separate regions, and the regions get
smoother as the radius
grows.](neighborhoods_files/figure-html/summarize-map-1.png)

Old and new parts of the city separate cleanly. A home with no neighbor
within the radius has nothing to summarize, so the result is `NA` (the
grey points), or the number you give to `fill`. That happens to 4 homes
at 250 meters here.

Besides `"mean"`, `fn` takes `"median"`, `"min"`, `"max"`, `"sum"`,
`"share"` and `"share_total"`, or a named list of your own functions.

## Choosing the scale

Every step here has a scale you have to pick: the radius for counts and
summaries, the bandwidth for densities. A small scale describes the
immediate block and a large one the part of town, and the right one
depends on your data. Both are tunable, with
[`spatial_radius()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/spatial_radius.md)
and
[`spatial_bandwidth()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/spatial_bandwidth.md).
Their default ranges are in meters, so adjust them if your coordinates
use other units.

| You want to know… | Use |
|:---|:---|
| How many points are close | [`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md) |
| How dense the points are, without a hard edge | [`step_spatial_kde()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_kde.md) |
| What the points around are like | [`step_spatial_summarize()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_summarize.md) |
