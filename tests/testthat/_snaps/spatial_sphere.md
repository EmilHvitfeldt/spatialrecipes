# invalid names error

    Code
      prep(step_spatial_sphere(rec, geometry, names = c("x", "y")))
    Condition
      Error in `step_spatial_sphere()`:
      Caused by error in `prep()`:
      ! `names` must be three distinct, non-empty strings, for example `c("x", "y", "z")`.
      x Instead, `names` is a character vector: "x" and "y".

---

    Code
      prep(step_spatial_sphere(rec, geometry, names = c("x", "y", "y")))
    Condition
      Error in `step_spatial_sphere()`:
      Caused by error in `prep()`:
      ! `names` must be three distinct, non-empty strings, for example `c("x", "y", "z")`.
      x Instead, `names` is a character vector: "x", "y", and "y".

# a column without a CRS errors

    Code
      prep(step_spatial_sphere(recipe(y ~ ., data = data), geometry))
    Condition
      Error in `step_spatial_sphere()`:
      Caused by error in `prep()`:
      ! Column geometry has no CRS, so it can't be transformed.
      i Use `sf::st_set_crs()` to set the CRS of the data first.

# non-point and non-geometry columns error

    Code
      prep(step_spatial_sphere(recipe(y ~ ., data = geometry_data(polygon)), geometry))
    Condition
      Error in `step_spatial_sphere()`:
      Caused by error in `prep()`:
      ! geometry must only contain point geometries.
      x Found "POLYGON".
      i Lines and polygons are not supported yet.

---

    Code
      prep(step_spatial_sphere(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)), x))
    Condition
      Error in `step_spatial_sphere()`:
      Caused by error in `prep()`:
      ! Column x must be an <sfc> geometry column, not a number.

# bake errors when the CRS of new data differs

    Code
      bake(rec, new_data = new_data)
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:4326.
      x Actual: EPSG:3857.

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_sphere()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_x`

# points that can't be transformed warn and give NA

    Code
      res <- bake(prep(rec), new_data = NULL)
    Condition
      Warning:
      1 point in geometry could not be transformed and has `NA` coordinates.
      i The points may be outside the area where the target CRS is valid.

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
      * Unit-sphere coordinates for: <none>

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
      * Unit-sphere coordinates for: <none> | Trained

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
      * Unit-sphere coordinates for: geometry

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
      * Unit-sphere coordinates for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_sphere()`:
      ! The following required column is missing from `new_data`: geometry.

