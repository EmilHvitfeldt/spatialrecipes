# exactly one of ref and ref_col is required

    Code
      prep(step_spatial_bearing(rec, geometry))
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! Neither `ref` nor `ref_col` was supplied.
      i Supply `ref` to compute bearings to fixed points, or `ref_col` to compute bearings to another geometry column.

---

    Code
      prep(step_spatial_bearing(rec, geometry, ref = ref, ref_col = vars(geometry)))
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! Both `ref` and `ref_col` were supplied.
      i Supply only one of them.

# invalid arguments error

    Code
      prep(step_spatial_bearing(rec, geometry, ref = 1))
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! `ref` must be an <sfc> or <sf> object, not a number.

---

    Code
      step_spatial_bearing(rec, geometry, ref = ref, aggregate = "mean")
    Condition
      Error in `step_spatial_bearing()`:
      ! `aggregate` must be one of "nearest" or "all", not "mean".

---

    Code
      step_spatial_bearing(rec, geometry, ref = ref, output = "radians")
    Condition
      Error in `step_spatial_bearing()`:
      ! `output` must be one of "degrees" or "sincos", not "radians".

# missing ref_col errors at prep

    Code
      prep(rec)
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! Can't select columns that don't exist.
      x Column `nope` doesn't exist.

# ref_col must select exactly one column

    Code
      prep(rec)
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! `ref_col` must select exactly one column, not 2.

# ref and column must agree on having a CRS

    Code
      prep(step_spatial_bearing(rec, geometry, ref = planar_points(cbind(0, 0), crs = sf::NA_crs_)))
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! `ref` and column geometry must either both have a CRS or both have none.
      i `ref`: no CRS.
      i geometry: EPSG:3857.

# ref_col must have the same CRS as the columns

    Code
      prep(step_spatial_bearing(recipe(y ~ ., data = data), from, ref_col = vars(to)))
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! Column from and to must have the same CRS.
      i from: EPSG:3857.
      i to: EPSG:32615.
      i Use `step_spatial_transform()` or `sf::st_transform()` to put them in the same CRS.

# non-point columns error

    Code
      prep(step_spatial_bearing(recipe(y ~ ., data = geometry_data(polygon)),
      geometry, ref = planar_points(cbind(0, 0))))
    Condition
      Error in `step_spatial_bearing()`:
      Caused by error in `prep()`:
      ! geometry must only contain point geometries.
      x Found "POLYGON".
      i Lines and polygons are not supported yet.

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
      Error in `step_spatial_bearing()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_bearing`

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
      * Spatial bearing on: <none>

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
      * Spatial bearing on: <none> | Trained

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
      * Spatial bearing on: geometry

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
      * Spatial bearing on: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_bearing()`:
      ! The following required column is missing from `new_data`: geometry.

