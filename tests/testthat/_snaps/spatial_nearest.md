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
      ! `ref` must contain at least one point, not an <sfc> of length 0.

---

    Code
      prep(step_spatial_nearest(rec, geometry, ref = polygon))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! ref must only contain point geometries.
      x Found "POLYGON".
      i Lines and polygons are not supported yet.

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

# non-point and non-geometry columns error

    Code
      prep(step_spatial_nearest(recipe(y ~ ., data = geometry_data(polygon)),
      geometry, ref = ref, metric = "euclidean"))
    Condition
      Error in `step_spatial_nearest()`:
      Caused by error in `prep()`:
      ! geometry must only contain point geometries.
      x Found "POLYGON".
      i Lines and polygons are not supported yet.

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

