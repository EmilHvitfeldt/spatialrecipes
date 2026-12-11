# invalid angles error

    Code
      prep(step_spatial_rotate(rec, geometry, angles = "a"))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! `angles` must be a numeric vector of distinct, finite angles in degrees.
      x Instead, `angles` is a string.

---

    Code
      prep(step_spatial_rotate(rec, geometry, angles = c(10, 10)))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! `angles` must be a numeric vector of distinct, finite angles in degrees.
      x Instead, `angles` is a double vector.

---

    Code
      prep(step_spatial_rotate(rec, geometry, angles = numeric()))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! `angles` must be a numeric vector of distinct, finite angles in degrees.
      x Instead, `angles` is an empty numeric vector.

---

    Code
      prep(step_spatial_rotate(rec, geometry, angles = NA_real_))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! `angles` must be a numeric vector of distinct, finite angles in degrees.
      x Instead, `angles` is a numeric `NA`.

# invalid names error

    Code
      prep(step_spatial_rotate(rec, geometry, names = "x"))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! `names` must be two distinct, non-empty strings, for example `c("x", "y")`.
      x Instead, `names` is a string: "x".

# invalid crs errors

    Code
      prep(step_spatial_rotate(rec, geometry, crs = "nonsense"))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! `crs` must be a single CRS that `sf::st_crs()` understands.
      i For example an EPSG code like `26915` or a string like `"EPSG:26915"`.
      Caused by error in `st_crs.character()`:
      ! invalid crs: nonsense

# longitude and latitude errors

    Code
      prep(step_spatial_rotate(rec, geometry))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! Rotation needs a projected CRS, but geometry would be rotated in longitude and latitude.
      i Set `crs` to a projected CRS, or use `step_spatial_transform()` to transform the data first.

---

    Code
      prep(step_spatial_rotate(rec, geometry, crs = 4326))
    Condition <recipes_error_step>
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! Rotation needs a projected CRS, but geometry would be rotated in longitude and latitude.
      i Set `crs` to a projected CRS, or use `step_spatial_transform()` to transform the data first.

# crs on a column without a CRS errors

    Code
      prep(step_spatial_rotate(rec, geometry, crs = 26915))
    Condition <recipes_error_step>
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! Column geometry has no CRS, so it can't be transformed.
      i Use `sf::st_set_crs()` to set the CRS of the data first.

# non-point and non-geometry columns error

    Code
      prep(step_spatial_rotate(recipe(y ~ ., data = geometry_data(polygon)), geometry))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! geometry must only contain point geometries.
      x Found "POLYGON".
      i Lines and polygons are not supported yet.

---

    Code
      prep(step_spatial_rotate(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)), x))
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `prep()`:
      ! Column x must be an <sfc> geometry column, not a number.

# bake errors when the CRS of new data differs

    Code
      bake(rec, new_data = new_data)
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:3857.
      x Actual: EPSG:26915.

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_rotate()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_x_30`

# points that can't be transformed warn and give NA

    Code
      res <- bake(prep(rec), new_data = NULL)
    Condition
      Warning:
      1 point in geometry could not be transformed and has `NA` coordinates.
      i The points may be outside the area where the target CRS is valid.

# print() formats each angle on its own

    Code
      print(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Rotated coordinates (30, 60.5 degrees) for: geometry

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
      * Rotated coordinates (30, 60 degrees) for: <none>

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
      * Rotated coordinates (30, 60 degrees) for: <none> | Trained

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
      * Rotated coordinates (30, 60 degrees) for: geometry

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
      * Rotated coordinates (30, 60 degrees) for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_rotate()`:
      ! The following required column is missing from `new_data`: geometry.

