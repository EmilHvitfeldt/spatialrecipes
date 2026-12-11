# invalid measures error

    Code
      step_spatial_measures(rec, geometry, measures = "volume")
    Condition
      Error in `step_spatial_measures()`:
      ! `measures` must be one of "area", "perimeter", "length", or "vertex_count", not "volume".

---

    Code
      prep(step_spatial_measures(rec, geometry, measures = c("area", "area")))
    Condition
      Error in `step_spatial_measures()`:
      Caused by error in `prep()`:
      ! `measures` must be a non-empty character vector of distinct measures.

---

    Code
      prep(step_spatial_measures(rec, geometry, measures = character()))
    Condition
      Error in `step_spatial_measures()`:
      Caused by error in `prep()`:
      ! `measures` must be a non-empty character vector of distinct measures.

---

    Code
      step_spatial_measures(rec, geometry, measures = 1)
    Condition
      Error in `step_spatial_measures()`:
      ! `measures` must be a character vector, not the number 1.

# non-geometry columns error

    Code
      prep(step_spatial_measures(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x))
    Condition
      Error in `step_spatial_measures()`:
      Caused by error in `prep()`:
      ! Column x must be an <sfc> geometry column, not a number.

# bake errors when the CRS of new data differs

    Code
      bake(rec, new_data = geometry_data(mixed_geometries(26915)))
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:3857.
      x Actual: EPSG:26915.

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_measures()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_area`

# print() lists the measures

    Code
      print(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Geometry measures (area, length) for: geometry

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
      * Geometry measures (area, perimeter, length, vertex_count) for: <none>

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
      Training data contained 8 data points and 1 incomplete row.
      
      -- Operations 
      * Geometry measures (area, perimeter, length, vertex_count) for: <none> |
        Trained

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
      * Geometry measures (area, perimeter, length, vertex_count) for: geometry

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
      Training data contained 8 data points and 1 incomplete row.
      
      -- Operations 
      * Geometry measures (area, perimeter, length, vertex_count) for: geometry |
        Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_measures()`:
      ! The following required column is missing from `new_data`: geometry.

