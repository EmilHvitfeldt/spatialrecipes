# custom functions must return a single number

    Code
      prep(rec)
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error:
      ! Function "bad" in `fn` must return a single number, not a string.

# invalid ref and ref_attr error

    Code
      prep(make(ref = ref$geometry, ref_attr = "a"))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `ref` must be an <sf> object, not a <sfc_POINT> object.

---

    Code
      prep(make(ref = ref, ref_attr = "missing"))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `ref_attr` must be a column of `ref`, but "missing" is not.

---

    Code
      prep(make(ref = ref, ref_attr = "geometry"))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `ref_attr` must not be the geometry column of `ref`.

---

    Code
      prep(make(ref = ref, ref_attr = 1))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `ref_attr` must be a single string, not the number 1.

---

    Code
      step_spatial_summarize(recipe(y ~ ., data = data), geometry, radius = 1)
    Condition
      Error in `step_spatial_summarize()`:
      ! `ref` is absent but must be supplied.

# invalid fn, value and fill error

    Code
      prep(make(fn = "average"))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `fn` contains unknown function "average".
      i Use "mean", "median", "min", "max", "sum", "share", or "share_total", or a named list of functions.

---

    Code
      prep(make(fn = c("mean", "mean")))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `fn` must be a character vector of distinct function names.

---

    Code
      prep(make(fn = list(mean)))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `fn` must be a character vector of function names or a named list of functions, not a list.

---

    Code
      prep(make(fn = 1))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `fn` must be a character vector of function names or a named list of functions, not a number.

---

    Code
      prep(make(fn = "share"))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `value` must be a single non-missing value, not NULL.
      i It is the category that `"share"` takes the share of.

---

    Code
      prep(make(fn = "mean", value = "large"))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `value` can only be used with `fn = "share"`.
      i Remove `value` or add `"share"` to `fn`.

---

    Code
      prep(make(fn = "mean", fill = "a"))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `fill` must be a single number or `NA`, not a string.

---

    Code
      prep(make(fn = "mean", fill = Inf))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `fill` must be finite or `NA`.

---

    Code
      prep(make(fn = "mean", fill = TRUE))
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `fill` must be a single number or `NA`, not `TRUE`.

# non-numeric attributes only support share

    Code
      prep(rec)
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! Column value of `ref` must be numeric for `fn` "mean" and "sum", not a string.
      i Only `"share"` supports other types.

# invalid radius errors

    Code
      prep(rec)
    Condition
      Error in `step_spatial_summarize()`:
      Caused by error in `prep()`:
      ! `radius` must be a numeric vector of positive, finite values, not a number.

# bake errors when the CRS of new data differs

    Code
      bake(rec, new)
    Condition
      Error in `bake()`:
      ! The CRS of column geometry in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:3857.
      x Actual: EPSG:4326.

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
      * Reference summaries for: <none>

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
      * Reference summaries for: <none> | Trained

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
      * Reference summaries for: geometry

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
      * Reference summaries for: geometry | Trained

# bake method errors when needed non-standard role columns are missing

    Code
      bake(rec, new_data = data[, "y"])
    Condition
      Error in `step_spatial_summarize()`:
      ! The following required column is missing from `new_data`: geometry.

