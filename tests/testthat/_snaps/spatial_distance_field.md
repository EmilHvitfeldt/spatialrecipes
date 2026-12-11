# only empty points error without bbox

    Code
      prep(step_spatial_distance_field(rec, geometry))
    Condition
      Error in `step_spatial_distance_field()`:
      Caused by error in `prep()`:
      ! Column geometry has no non-empty points to compute the study area from.
      i Set `bbox` to give the study area.

# longitude and latitude errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_distance_field()`:
      Caused by error in `prep()`:
      ! Euclidean distance fields need a projected CRS, but geometry uses longitude and latitude.
      i Use `step_spatial_transform()` to transform the data to a projected CRS first.

# invalid bbox errors

    Code
      prep(step_spatial_distance_field(rec, geometry, bbox = 1))
    Condition
      Error in `step_spatial_distance_field()`:
      Caused by error in `prep()`:
      ! `bbox` must be a <bbox>, <sfc> or <sf> object, not a number.

---

    Code
      prep(step_spatial_distance_field(rec, geometry, bbox = sf::st_sfc(sf::st_point(),
      crs = 3857)))
    Condition
      Error in `step_spatial_distance_field()`:
      Caused by error in `prep()`:
      ! `bbox` must have a finite bounding box.

# bbox and column must agree on having a CRS

    Code
      prep(step_spatial_distance_field(rec, geometry, bbox = bbox))
    Condition
      Error in `step_spatial_distance_field()`:
      Caused by error in `prep()`:
      ! `bbox` and column geometry must either both have a CRS or both have none.
      i `bbox`: no CRS.
      i geometry: EPSG:3857.

# non-point and non-geometry columns error

    Code
      prep(step_spatial_distance_field(recipe(y ~ ., data = geometry_data(polygon)),
      geometry))
    Condition
      Error in `step_spatial_distance_field()`:
      Caused by error in `prep()`:
      ! geometry must only contain point geometries.
      x Found "POLYGON".
      i Lines and polygons are not supported yet.

---

    Code
      prep(step_spatial_distance_field(recipe(y ~ ., data = tibble::tibble(y = 1, x = 2)),
      x))
    Condition
      Error in `step_spatial_distance_field()`:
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

# name collision errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_distance_field()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `geometry_dist_center`

# a study area with no width or height warns

    Code
      prep(step_spatial_distance_field(recipe(y ~ ., data = vertical), geometry))
    Condition
      Warning in `prep()`:
      The study area of geometry is a vertical line, so some distance columns will be identical.
      i Training points that lie on a line, or a `bbox` with no extent, give a study area without width or height.
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 3 data points and no incomplete rows.
      
      -- Operations 
      * Euclidean distance fields for: geometry | Trained

---

    Code
      prep(step_spatial_distance_field(recipe(y ~ ., data = horizontal), geometry))
    Condition
      Warning in `prep()`:
      The study area of geometry is a horizontal line, so some distance columns will be identical.
      i Training points that lie on a line, or a `bbox` with no extent, give a study area without width or height.
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 3 data points and no incomplete rows.
      
      -- Operations 
      * Euclidean distance fields for: geometry | Trained

---

    Code
      prep(step_spatial_distance_field(recipe(y ~ ., data = single), geometry))
    Condition
      Warning in `prep()`:
      The study area of geometry is a single point, so some distance columns will be identical.
      i Training points that lie on a line, or a `bbox` with no extent, give a study area without width or height.
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Euclidean distance fields for: geometry | Trained

# a bbox with no extent warns

    Code
      prep(step_spatial_distance_field(recipe(y ~ ., data = data), geometry, bbox = bbox))
    Condition <spatialrecipes_bbox_degenerate>
      Warning in `prep()`:
      The study area of geometry is a vertical line, so some distance columns will be identical.
      i Training points that lie on a line, or a `bbox` with no extent, give a study area without width or height.
    Message <cliMessage>
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 2 data points and no incomplete rows.
      
      -- Operations 
      * Euclidean distance fields for: geometry | Trained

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
      * Euclidean distance fields for: <none>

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
      Training data contained 2 data points and no incomplete rows.
      
      -- Operations 
      * Euclidean distance fields for: <none> | Trained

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
      * Euclidean distance fields for: geometry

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
      Training data contained 2 data points and no incomplete rows.
      
      -- Operations 
      * Euclidean distance fields for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_distance_field()`:
      ! The following required column is missing from `new_data`: geometry.

