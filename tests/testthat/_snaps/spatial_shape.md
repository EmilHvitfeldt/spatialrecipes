# planar metrics error on longitude and latitude

    Code
      prep(step_spatial_shape(rec, geometry))
    Condition
      Error in `step_spatial_shape()`:
      Caused by error in `prep()`:
      ! "reock", "elongation", and "orientation" need a projected CRS, but geometry uses longitude and latitude.
      i Use `step_spatial_reproject()` to transform the data to a projected CRS first.

# invalid metrics and output error

    Code
      step_spatial_shape(rec, geometry, metrics = "volume")
    Condition
      Error in `step_spatial_shape()`:
      ! `metrics` must be one of "polsby_popper", "reock", "schwartzberg", "elongation", "orientation", or "sinuosity", not "volume".

---

    Code
      prep(step_spatial_shape(rec, geometry, metrics = c("reock", "reock")))
    Condition
      Error in `step_spatial_shape()`:
      Caused by error in `prep()`:
      ! `metrics` must be a non-empty character vector of distinct metrics.

---

    Code
      prep(step_spatial_shape(rec, geometry, metrics = character()))
    Condition
      Error in `step_spatial_shape()`:
      Caused by error in `prep()`:
      ! `metrics` must be a non-empty character vector of distinct metrics.

---

    Code
      step_spatial_shape(rec, geometry, output = "radians")
    Condition
      Error in `step_spatial_shape()`:
      ! `output` must be one of "degrees" or "sincos", not "radians".

# non-geometry columns error

    Code
      prep(step_spatial_shape(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)), x))
    Condition
      Error in `step_spatial_shape()`:
      Caused by error in `prep()`:
      ! Column x must be an <sfc> geometry column, not a number.

# bake errors when the CRS of new data differs

    Code
      bake(rec, new_data = geometry_data(shape_geometries(26915)))
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:3857.
      x Actual: EPSG:26915.

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_shape()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_elongation`

# print() lists the metrics

    Code
      print(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Shape descriptors (reock, sinuosity) for: geometry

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
      * Shape descriptors (polsby_popper, reock, schwartzberg, elongation,
        orientation, sinuosity) for: <none>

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
      Training data contained 7 data points and 1 incomplete row.
      
      -- Operations 
      * Shape descriptors (polsby_popper, reock, schwartzberg, elongation,
        orientation, sinuosity) for: <none> | Trained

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
      * Shape descriptors (polsby_popper, reock, schwartzberg, elongation,
        orientation, sinuosity) for: geometry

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
      Training data contained 7 data points and 1 incomplete row.
      
      -- Operations 
      * Shape descriptors (polsby_popper, reock, schwartzberg, elongation,
        orientation, sinuosity) for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_shape()`:
      ! The following required column is missing from `new_data`: geometry.

