# points that can't be transformed warn and give NA

    Code
      rec_prepped <- prep(rec)
    Condition
      Warning:
      1 point in geometry could not be transformed and has `NA` coordinates.
      i The points may be outside the area where the target CRS is valid.
      Warning:
      1 point in geometry could not be transformed and has `NA` coordinates.
      i The points may be outside the area where the target CRS is valid.

---

    Code
      res <- bake(rec_prepped, new_data = geometry_data(geometry))
    Condition <spatialrecipes_transform_failed>
      Warning:
      1 point in geometry could not be transformed and has `NA` coordinates.
      i The points may be outside the area where the target CRS is valid.

# invalid arguments error

    Code
      step_spatial_grid(rec, geometry, type = "h3")
    Condition
      Error in `step_spatial_grid()`:
      ! `type` must be one of "s2" or "geohash", not "h3".

---

    Code
      prep(step_spatial_grid(rec, geometry, resolution = 31))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! `resolution` must be a whole number, or a vector of whole numbers, from 0 to 30 for `type = "s2"`.
      x Instead, `resolution` is a number.

---

    Code
      prep(step_spatial_grid(rec, geometry, resolution = 2.5))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! `resolution` must be a whole number, or a vector of whole numbers, from 0 to 30 for `type = "s2"`.
      x Instead, `resolution` is a number.

---

    Code
      prep(step_spatial_grid(rec, geometry, resolution = c(5, 31)))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! `resolution` must be a whole number, or a vector of whole numbers, from 0 to 30 for `type = "s2"`.
      x Instead, `resolution` is a double vector.

---

    Code
      prep(step_spatial_grid(rec, geometry, resolution = c(5, 5)))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! `resolution` must not contain duplicates.
      x Duplicated values: 5.

---

    Code
      prep(step_spatial_grid(rec, geometry, resolution = c(5, NA)))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! `resolution` must be a whole number, or a vector of whole numbers, from 0 to 30 for `type = "s2"`.
      x Instead, `resolution` is a double vector.

---

    Code
      prep(step_spatial_grid(rec, geometry, resolution = numeric()))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! `resolution` must be a whole number, or a vector of whole numbers, from 0 to 30 for `type = "s2"`.
      x Instead, `resolution` is an empty numeric vector.

---

    Code
      prep(step_spatial_grid(rec, geometry, type = "geohash", resolution = 0))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! `resolution` must be a whole number, or a vector of whole numbers, from 1 to 12 for `type = "geohash"`.
      x Instead, `resolution` is a number.

# non-point and non-geometry columns error

    Code
      prep(step_spatial_grid(recipe(y ~ ., data = geometry_data(shape_geometries(4326))),
      geometry))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! geometry contains unsupported geometry types.
      x Found "POLYGON" and "LINESTRING".
      i Supported types are "POINT".

---

    Code
      prep(step_spatial_grid(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)), x))
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `prep()`:
      ! Column x must be an <sfc> geometry column, not a number.

# bake errors when the CRS of new data differs

    Code
      bake(rec, new_data = geometry_data(grid_points(3857)))
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:4326.
      x Actual: EPSG:3857.

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_grid()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_s2_10`

# print() shows the type and resolution

    Code
      print(step_spatial_grid(rec, geometry, resolution = 8))
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Grid cells (s2, resolution 8) for: geometry

---

    Code
      print(step_spatial_grid(rec, geometry, type = "geohash"))
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Grid cells (geohash, resolution 5) for: geometry

---

    Code
      print(step_spatial_grid(rec, geometry, resolution = c(5, 7)))
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Grid cells (s2, resolution 5, 7) for: geometry

---

    Code
      print(step_spatial_grid(rec, geometry, resolution = tune::tune()))
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Grid cells (s2, resolution tuned) for: geometry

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
      * Grid cells (s2, resolution 10) for: <none>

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
      Training data contained 6 data points and 1 incomplete row.
      
      -- Operations 
      * Grid cells (s2, resolution 10) for: <none> | Trained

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
      * Grid cells (s2, resolution 10) for: geometry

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
      Training data contained 6 data points and 1 incomplete row.
      
      -- Operations 
      * Grid cells (s2, resolution 10) for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_grid()`:
      ! The following required column is missing from `new_data`: geometry.

