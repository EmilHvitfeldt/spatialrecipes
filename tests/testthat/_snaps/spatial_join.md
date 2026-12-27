# multiple matches use the first polygon or error

    Code
      bake(prepped, new_data = data)
    Condition <spatialrecipes_multiple_matches>
      Error:
      ! 1 row of geometry relates to more than one polygon of `ref`.
      i Use `multiple = "first"` to use the first matching polygon.

# bake errors when the CRS differs

    Code
      bake(rec, new_data = join_data(crs = 3395))
    Condition <spatialrecipes_crs_mismatch>
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:3857.
      x Actual: EPSG:3395.

# bad arguments error

    Code
      prep_join(ref = ref)
    Condition
      Error in `step_spatial_join()`:
      ! `ref_cols` is absent but must be supplied.

---

    Code
      prep_join(ref_cols = "size")
    Condition
      Error in `step_spatial_join()`:
      ! `ref` is absent but must be supplied.

---

    Code
      prep_join(ref = 1, ref_cols = "size")
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! `ref` must be an <sf> object, not a number.

---

    Code
      prep_join(ref = planar_sf(cbind(0, 0), 1), ref_cols = "value")
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! ref contains unsupported geometry types.
      x Found "POINT".
      i Supported types are "POLYGON" and "MULTIPOLYGON".

---

    Code
      prep_join(ref = ref, ref_cols = 1)
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! `ref_cols` must be a character vector of distinct column names, not a number.

---

    Code
      prep_join(ref = ref, ref_cols = "nope")
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! `ref_cols` must be columns of `ref`, but "nope" can't be found.

---

    Code
      prep_join(ref = ref, ref_cols = "geometry")
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! `ref_cols` must not include the geometry column of `ref`.

---

    Code
      prep_join(ref = ref, ref_cols = "size", predicate = "nope")
    Condition
      Error in `step_spatial_join()`:
      ! `predicate` must be one of "intersects", "within", "covered_by", "touches", "crosses", "overlaps", "contains", or "covers", not "nope".

---

    Code
      prep_join(ref = ref, ref_cols = "size", multiple = "all")
    Condition
      Error in `step_spatial_join()`:
      ! `multiple` must be one of "first" or "error", not "all".

---

    Code
      prep_join(ref = ref, ref_cols = "bad")
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! Columns bad of `ref` must be numeric, logical, character or factor.
      i Supported types are plain numeric (no classes such as <units>), logical, character and factor.

---

    Code
      prep_join(ref = ref, ref_cols = "bad")
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! Columns bad of `ref` must be numeric, logical, character or factor.
      i Supported types are plain numeric (no classes such as <units>), logical, character and factor.

# invalid reference polygons error

    Code
      prep(step_spatial_join(rec, all_geometry_predictors(), ref = ref, ref_cols = "value"))
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `prep()`:
      ! `ref` must contain valid polygons, but row 1 is invalid.
      i Use `sf::st_make_valid()` to repair them.

# a new column that already exists errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_join()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_size`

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
      * Spatial join for: <none>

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
      Training data contained 4 data points and no incomplete rows.
      
      -- Operations 
      * Spatial join for: <none> | Trained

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
      * Spatial join for: geometry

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
      Training data contained 4 data points and no incomplete rows.
      
      -- Operations 
      * Spatial join for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_join()`:
      ! The following required column is missing from `new_data`: geometry.

