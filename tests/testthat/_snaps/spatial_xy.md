# invalid crs and names error

    Code
      prep(step_spatial_xy(rec, geometry, crs = "nope"))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! `crs` must be a single CRS that `sf::st_crs()` understands.
      i For example an EPSG code like `26915` or a string like `"EPSG:26915"`.
      Caused by error in `st_crs.character()`:
      ! invalid crs: nope

---

    Code
      prep(step_spatial_xy(rec, geometry, names = "x"))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! `names` must be two distinct, non-empty strings, for example `c("x", "y")`.
      x Instead, `names` is a string: "x".

---

    Code
      prep(step_spatial_xy(rec, geometry, names = c("x", "x")))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! `names` must be two distinct, non-empty strings, for example `c("x", "y")`.
      x Instead, `names` is a character vector: "x" and "x".

---

    Code
      prep(step_spatial_xy(rec, geometry, names = c("x", NA)))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! `names` must be two distinct, non-empty strings, for example `c("x", "y")`.
      x Instead, `names` is a character vector: "x" and NA.

---

    Code
      prep(step_spatial_xy(rec, geometry, names = 1:2))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! `names` must be two distinct, non-empty strings, for example `c("x", "y")`.
      x Instead, `names` is an integer vector: 1 and 2.

---

    Code
      prep(step_spatial_xy(rec, geometry, names = c("", "y")))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! `names` must be two distinct, non-empty strings, for example `c("x", "y")`.
      x Instead, `names` is a character vector: "" and "y".

# crs needs a column with a CRS

    Code
      prep(step_spatial_xy(recipe(y ~ ., data = data), geometry, crs = 3857))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! Column geometry has no CRS, so it can't be transformed.
      i Use `sf::st_set_crs()` to set the CRS of the data first.

# non-point and non-geometry columns error

    Code
      prep(step_spatial_xy(recipe(y ~ ., data = geometry_data(polygon)), geometry))
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! geometry must only contain point geometries.
      x Found "POLYGON".
      i Lines and polygons are not supported yet.

---

    Code
      prep(step_spatial_xy(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)), x))
    Condition
      Error in `step_spatial_xy()`:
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
      Error in `step_spatial_xy()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_x`

# duplicated new column names error

    Code
      prep(rec)
    Condition
      Error in `step_spatial_xy()`:
      Caused by error in `prep()`:
      ! The new column names are not unique: "a_b_x".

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
      * Spatial coordinates for: <none>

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
      * Spatial coordinates for: <none> | Trained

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
      * Spatial coordinates for: geometry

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
      * Spatial coordinates for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_xy()`:
      ! The following required column is missing from `new_data`: geometry.

