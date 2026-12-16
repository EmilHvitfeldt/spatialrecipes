# invalid ref errors

    Code
      step_spatial_nearest(rec, geometry)
    Condition
      Error in `step_spatial_nearest()`:
      ! `ref` is absent but must be supplied.

---

    Code
      prep(step_spatial_nearest(rec, geometry, ref = 1))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! `ref` must be an <sfc> or <sf> object, not a number.

---

    Code
      prep(step_spatial_nearest(rec, geometry, ref = point[0]))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! `ref` must contain at least one geometry, not an <sfc> of length 0.
      i Supported types are "POINT", "MULTIPOINT", "LINESTRING", "MULTILINESTRING", "POLYGON", and "MULTIPOLYGON".

---

    Code
      prep(step_spatial_nearest(rec, geometry, ref = collection))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! ref contains unsupported geometry types.
      x Found "GEOMETRYCOLLECTION".
      i Supported types are "POINT", "MULTIPOINT", "LINESTRING", "MULTILINESTRING", "POLYGON", and "MULTIPOLYGON".

---

    Code
      prep(step_spatial_nearest(rec, geometry, ref = planar_points(cbind(Inf, 0))))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! `ref` must not contain missing or non-finite coordinates.

# metric must match the type of CRS

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = geographic), geometry, ref = planar_points(
        cbind(0, 0), crs = 4326), metric = "euclidean"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! "euclidean" distances need a projected CRS, but geometry uses longitude and latitude.
      i Use `metric = "haversine"`, or use `step_spatial_transform()` to transform the data to a projected CRS.

---

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = projected), geometry, ref = planar_points(
        cbind(0, 0))))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! "haversine" distances need longitude and latitude coordinates, but geometry has EPSG:3857.
      i Use `metric = "euclidean"` or `metric = "manhattan"`, or use `step_spatial_transform()` to transform the data to a geographic CRS.

# ref and column must agree on having a CRS

    Code
      prep(step_spatial_nearest(rec, geometry, ref = planar_points(cbind(0, 0), crs = sf::NA_crs_),
      metric = "euclidean"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! `ref` and column geometry must either both have a CRS or both have none.
      i `ref`: no CRS.
      i geometry: EPSG:3857.

# unsupported and non-geometry columns error

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = geometry_data(collection)),
      geometry, ref = ref, metric = "euclidean"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! geometry contains unsupported geometry types.
      x Found "GEOMETRYCOLLECTION".
      i Supported types are "POINT", "MULTIPOINT", "LINESTRING", "MULTILINESTRING", "POLYGON", and "MULTIPOLYGON".

---

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)), x,
      ref = ref, metric = "euclidean"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! Column x must be an <sfc> geometry column, not a number.

# bake errors when the CRS of new data differs

    Code
      bake(rec, new_data = new_data)
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:3857.
      x Actual: EPSG:32615.

# bake errors when a column in new data is not sfc

    Code
      bake(rec, new_data = new_data)
    Condition <spatialrecipes_crs_column>
      Error in `bake()`:
      ! Column geometry must be an <sfc> geometry column in `new_data`, not a number.

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_nearest_dist`

# ref with shapes must have finite coordinates

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = data), geometry, ref = ref))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! `ref` must not contain missing or non-finite coordinates.

# shapes need euclidean or s2 haversine distances

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = geometry_data(polygon)),
      geometry, ref = planar_points(cbind(0, 0)), metric = "manhattan"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! "manhattan" distances only support point geometries.
      i Use `metric = "euclidean"` for lines and polygons, or `shape_distance = "centroid"`.

---

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = geometry_data(geographic)),
      geometry, ref = sf::st_sfc(square_polygon(1), crs = 4326)))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! "haversine" distances to lines and polygons need s2.
      i Use `sf::sf_use_s2(TRUE)`, or use `step_spatial_transform()` to transform the data to a projected CRS and `metric = "euclidean"`.

# shape_distance must suit the metric

    Code
      step_spatial_nearest(rec, geometry, ref = ref, shape_distance = "mean")
    Condition
      Error in `step_spatial_nearest()`:
      ! `shape_distance` must be one of "min_edge", "centroid", or "hausdorff", not "mean".

---

    Code
      prep(step_spatial_nearest(rec, geometry, ref = ref, metric = "manhattan",
        shape_distance = "hausdorff"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! `shape_distance = "hausdorff"` needs `metric = "euclidean"`.
      i Use `step_spatial_transform()` to transform the data to a projected CRS.

---

    Code
      prep(step_spatial_nearest(geographic, geometry, ref = ref, shape_distance = "centroid"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! `shape_distance = "centroid"` needs a projected CRS, not `metric = "haversine"`.
      i Use `step_spatial_transform()` to transform the data to a projected CRS, and use `metric = "euclidean"` or `metric = "manhattan"`.

# empty printing

    Code
      rec
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Nearest reference point for: <none>

---

    Code
      prep(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Nearest reference point for: <none> | Trained

# printing

    Code
      print(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Nearest reference point for: geometry

---

    Code
      prep(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Nearest reference point for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_nearest()`:
      ! The following required column is missing from `new_data`: geometry.

