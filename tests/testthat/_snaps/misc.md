# record_crs() checks geometry types when `types` is given

    Code
      record_crs(df, "a", "POINT")
    Condition
      Error:
      ! a contains unsupported geometry types.
      x Found "LINESTRING".
      i Supported types are "POINT".

# check_has_crs() does nothing unless required

    Code
      check_has_crs(crs)
    Condition <spatialrecipes_crs_missing>
      Error:
      ! Column a has no CRS, so it can't be transformed.
      i Use `sf::st_set_crs()` to set the CRS of the data first.

# prep_target_crs() checks and parses the target CRS

    Code
      prep_target_crs("nope")
    Condition
      Error:
      ! `crs` must be a single CRS that `sf::st_crs()` understands.
      i For example an EPSG code like `26915` or a string like `"EPSG:26915"`.
      Caused by error in `st_crs.character()`:
      ! invalid crs: nope

# check_sf_reference() requires an sf object

    Code
      check_sf_reference(ref)
    Condition
      Error:
      ! `ref` must be an <sf> object, not a <sfc_POINT> object.

# record_crs() errors on non-sfc columns

    Code
      record_crs(df, "a")
    Condition
      Error:
      ! Column a must be an <sfc> geometry column, not an integer vector.

# record_crs() errors on missing columns

    Code
      record_crs(df, "typo")
    Condition <spatialrecipes_crs_column>
      Error:
      ! Column typo is not present in the data.

# check_crs() errors on unnamed crs

    Code
      check_crs(df, list(sf::st_crs(4326)))
    Condition
      Error:
      ! `crs` must be a named list.

# check_crs() errors when the CRS differs

    Code
      check_crs(new, crs)
    Condition <spatialrecipes_crs_mismatch>
      Error:
      ! The CRS of column a in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:4326.
      x Actual: EPSG:4269.

---

    Code
      check_crs(none, crs)
    Condition
      Error:
      ! The CRS of column a in `new_data` does not match the CRS used in `prep()`.
      i Expected: EPSG:4326.
      x Actual: no CRS.

# check_crs() checks geometry types unless types is NULL

    Code
      check_crs(df, crs)
    Condition
      Error:
      ! a contains unsupported geometry types.
      x Found "LINESTRING".
      i Supported types are "POINT".

# check_crs() errors when the column is missing or not sfc

    Code
      check_crs(tibble::tibble(b = 1), crs)
    Condition
      Error:
      ! Column a must be an <sfc> geometry column in `new_data`, not NULL.

---

    Code
      check_crs(tibble::tibble(a = 1), crs)
    Condition <spatialrecipes_crs_column>
      Error:
      ! Column a must be an <sfc> geometry column in `new_data`, not a number.

# check_geometry_types() errors on unsupported types

    Code
      check_geometry_types(lines, "a")
    Condition
      Error:
      ! a contains unsupported geometry types.
      x Found "LINESTRING".
      i Supported types are "POINT".

# check_geometry_types() skips the scan for matching sfc classes

    Code
      check_geometry_types(mixed, "a")
    Condition
      Error:
      ! a contains unsupported geometry types.
      x Found "LINESTRING".
      i Supported types are "POINT".

# check_reference() errors on empty geometries

    Code
      check_reference(sf::st_sfc(sf::st_point(), sf::st_point(c(1, 2))), finite = TRUE)
    Condition
      Error:
      ! `ref` must not contain empty geometries.

---

    Code
      check_reference(sf::st_sfc(sf::st_polygon()), types = shape_types)
    Condition
      Error:
      ! `ref` must not contain empty geometries.

