# invalid ref errors

    Code
      step_spatial_count(rec, geometry, radius = 1)
    Condition
      Error in `step_spatial_count()`:
      ! `ref` is absent but must be supplied.

---

    Code
      prep(step_spatial_count(rec, geometry, ref = 1, radius = 1))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `ref` must be an <sfc> or <sf> object, not a number.

---

    Code
      prep(step_spatial_count(rec, geometry, ref = point[0], radius = 1))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `ref` must contain at least one geometry, not an <sfc> of length 0.
      i Supported types are "POINT".

# invalid radius errors

    Code
      step_spatial_count(rec, geometry, ref = ref)
    Condition
      Error in `step_spatial_count()`:
      ! `radius` is absent but must be supplied.

---

    Code
      prep_with("a")
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `radius` must be a numeric vector of positive, finite values, not a string.

---

    Code
      prep_with(numeric())
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `radius` must be a numeric vector of positive, finite values, not an empty numeric vector.

---

    Code
      prep_with(c(1, NA))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `radius` must be a numeric vector of positive, finite values, not a double vector.

---

    Code
      prep_with(-1)
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `radius` must be a numeric vector of positive, finite values, not a number.

---

    Code
      prep_with(Inf)
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `radius` must be a numeric vector of positive, finite values, not a number.

---

    Code
      prep_with(c(1, 1))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `radius` must not contain duplicated values.

---

    Code
      prep_with(c(0.1 + 0.2, 0.3))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! `radius` must not contain duplicated values.

# metric must match the type of CRS

    Code
      prep(step_spatial_count(recipe(y ~ ., data = geographic), geometry, ref = planar_points(
        cbind(0, 0), crs = 4326), radius = 1, metric = "euclidean"))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! "euclidean" distances need a projected CRS, but geometry uses longitude and latitude.
      i Use `metric = "haversine"`, or use `step_spatial_reproject()` to transform the data to a projected CRS.

---

    Code
      prep(step_spatial_count(recipe(y ~ ., data = projected), geometry, ref = planar_points(
        cbind(0, 0)), radius = 1))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! "haversine" distances need longitude and latitude coordinates, but geometry has EPSG:3857.
      i Use `metric = "euclidean"` or `metric = "manhattan"`, or use `step_spatial_reproject()` to transform the data to a geographic CRS.

# non-point columns error

    Code
      prep(step_spatial_count(recipe(y ~ ., data = geometry_data(polygon)), geometry,
      ref = planar_points(cbind(0, 0)), radius = 1, metric = "euclidean"))
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `prep()`:
      ! geometry contains unsupported geometry types.
      x Found "POLYGON".
      i Supported types are "POINT".

# bake errors when the CRS of new data differs

    Code
      bake(rec, new_data = new_data)
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:3857.
      x Actual: EPSG:32615.

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_count()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_count_1`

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
      * Reference point counts for: <none>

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
      * Reference point counts for: <none> | Trained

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
      * Reference point counts for: geometry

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
      * Reference point counts for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_count()`:
      ! The following required column is missing from `new_data`: geometry.

