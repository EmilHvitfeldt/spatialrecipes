# Changelog

## spatialrecipes (development version)

- Initial CRAN submission.

- `boston_canopy` is a new dataset of tree canopy and heat measures for
  682 hexagons covering Boston. It is the spatialsample dataset of the
  same name, in meters, with missing heat measurements as `NA`.
  ([\#62](https://github.com/EmilHvitfeldt/spatialrecipes/issues/62))

- [`all_geometry()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/all_geometry.md)
  and
  [`all_geometry_predictors()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/all_geometry.md)
  are new selectors that match `sfc` columns, which recipes otherwise
  types as `"other"`.
  ([\#2](https://github.com/EmilHvitfeldt/spatialrecipes/issues/2))

- [`step_sfc_point()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_sfc_point.md)
  is a new step that combines a longitude column and a latitude column
  into a point geometry (`sfc`) column.
  ([\#1](https://github.com/EmilHvitfeldt/spatialrecipes/issues/1))

- [`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md)
  is a new step that computes the compass bearing from point geometry
  columns to a set of reference points or to a second geometry column,
  as degrees or as sine and cosine columns.
  ([\#32](https://github.com/EmilHvitfeldt/spatialrecipes/issues/32))

- [`step_spatial_bearing()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_bearing.md)
  and
  [`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md)
  are much faster for large reference sets, because the nearest
  reference is now found with
  [`sf::st_nearest_feature()`](https://r-spatial.github.io/sf/reference/st_nearest_feature.html)
  instead of a full distance matrix. Manhattan and Hausdorff distances,
  and haversine distances with `sf::sf_use_s2(FALSE)`, still use the
  previous approach.
  ([\#75](https://github.com/EmilHvitfeldt/spatialrecipes/issues/75))

- [`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md)
  is a new step that counts the reference points within one or more
  radii of point geometry columns, with one column per radius.
  [`spatial_radius()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/spatial_radius.md)
  is the matching tuning parameter.
  ([\#18](https://github.com/EmilHvitfeldt/spatialrecipes/issues/18))

- [`step_spatial_distance()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance.md)
  is a new step that computes the distance from geometry columns to a
  set of reference geometries or to a second geometry column, using
  Euclidean, Manhattan or haversine distances. Lines and polygons are
  supported, and `shape_distance` chooses between the shortest distance
  between shapes (`"min_edge"`), the distance between centroids
  (`"centroid"`) and the Hausdorff distance (`"hausdorff"`).
  ([\#6](https://github.com/EmilHvitfeldt/spatialrecipes/issues/6),
  [\#8](https://github.com/EmilHvitfeldt/spatialrecipes/issues/8))

- [`step_spatial_distance_field()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_distance_field.md)
  is a new step that computes Euclidean distances from point geometry
  columns to the four corners and the center of the study area, given by
  the training data or a `bbox`.
  ([\#13](https://github.com/EmilHvitfeldt/spatialrecipes/issues/13))

- [`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md)
  is a new step that assigns point geometry columns to cells of an s2 or
  geohash grid at a tunable resolution, and returns the cells as
  factors. `resolution` can be a vector to get one column per
  resolution, named `{column}_{type}_{resolution}`.
  [`grid_resolution()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/grid_resolution.md)
  is the matching tuning parameter.
  ([\#16](https://github.com/EmilHvitfeldt/spatialrecipes/issues/16),
  [\#17](https://github.com/EmilHvitfeldt/spatialrecipes/issues/17))

- [`step_spatial_grid()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_grid.md)
  now warns about points that can’t be transformed to longitude and
  latitude, and uses columns in a geographic CRS other than WGS 84 as
  they are, like
  [`step_spatial_sphere()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_sphere.md)
  does.
  ([\#71](https://github.com/EmilHvitfeldt/spatialrecipes/issues/71))

- [`step_spatial_join()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_join.md)
  is a new step that transfers attributes of reference polygons, such as
  a census tract or its income, to geometry columns, using a spatial
  predicate such as `"intersects"` or `"within"`. Geometries that relate
  to several polygons use the first one or error, and unmatched
  geometries get `NA`. Character attributes become factors with levels
  fixed when the recipe is trained.
  ([\#21](https://github.com/EmilHvitfeldt/spatialrecipes/issues/21))

- [`step_spatial_kde()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_kde.md)
  is a new step that estimates the kernel density of reference points at
  point geometry columns, as a smooth alternative to
  [`step_spatial_count()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_count.md),
  with one column per bandwidth and a choice of kernels.
  [`spatial_bandwidth()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/spatial_bandwidth.md)
  is the matching tuning parameter.
  ([\#20](https://github.com/EmilHvitfeldt/spatialrecipes/issues/20))

- [`step_spatial_measures()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_measures.md)
  is a new step that creates area, perimeter, length and vertex count
  columns from geometry columns, with `NA` for geometry types a measure
  doesn’t apply to.
  ([\#14](https://github.com/EmilHvitfeldt/spatialrecipes/issues/14))

- [`step_spatial_nearest()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_nearest.md)
  is a new step that finds the nearest reference geometry for geometry
  columns and returns the distance to it. Lines and polygons are
  supported, and `shape_distance` chooses between the shortest distance
  between shapes (`"min_edge"`), the distance between centroids
  (`"centroid"`) and the Hausdorff distance (`"hausdorff"`).
  ([\#7](https://github.com/EmilHvitfeldt/spatialrecipes/issues/7),
  [\#8](https://github.com/EmilHvitfeldt/spatialrecipes/issues/8))

- [`step_spatial_rotate()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_rotate.md)
  is a new step that creates rotated x and y coordinates of point
  geometry columns at one or several angles, optionally after
  transforming them to a projected CRS, to let tree-based models split
  along oblique directions.
  ([\#11](https://github.com/EmilHvitfeldt/spatialrecipes/issues/11))

- [`step_spatial_shape()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_shape.md)
  is a new step that creates compactness (Polsby-Popper, Reock and
  Schwartzberg), elongation, orientation and sinuosity columns from
  polygon and line geometry columns, with `NA` for geometry types a
  metric doesn’t apply to.
  ([\#15](https://github.com/EmilHvitfeldt/spatialrecipes/issues/15))

- [`step_spatial_sphere()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_sphere.md)
  is a new step that converts longitude and latitude of point geometry
  columns to Cartesian x, y and z coordinates on the unit sphere, which
  removes antimeridian wraparound.
  ([\#12](https://github.com/EmilHvitfeldt/spatialrecipes/issues/12))

- [`step_spatial_summarize()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_summarize.md)
  is a new step that summarizes an attribute of the reference points
  within one or more radii of point geometry columns, using the mean,
  median, min, max, sum, the share of a category, the share of a numeric
  total, or custom functions. `fill` replaces summaries that are
  undefined for an empty neighborhood.
  ([\#19](https://github.com/EmilHvitfeldt/spatialrecipes/issues/19))

- [`step_spatial_reproject()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_reproject.md)
  is a new step that reprojects geometry columns to a different
  coordinate reference system, for example from longitude and latitude
  to a projected CRS.
  ([\#34](https://github.com/EmilHvitfeldt/spatialrecipes/issues/34))

- [`step_spatial_xy()`](https://emilhvitfeldt.github.io/spatialrecipes/reference/step_spatial_xy.md)
  is a new step that extracts x and y coordinates from point geometry
  columns, optionally after transforming them to a different CRS.
  ([\#10](https://github.com/EmilHvitfeldt/spatialrecipes/issues/10))
