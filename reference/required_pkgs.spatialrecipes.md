# S3 methods for tracking which additional packages are needed for steps.

Recipe-adjacent packages always list themselves as a required package so
that the steps can function properly within parallel processing schemes.

## Usage

``` r
# S3 method for class 'step_sfc_point'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_bearing'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_count'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_distance'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_distance_field'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_grid'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_join'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_kde'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_measures'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_nearest'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_rotate'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_shape'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_sphere'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_summarize'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_transform'
required_pkgs(x, ...)

# S3 method for class 'step_spatial_xy'
required_pkgs(x, ...)
```

## Arguments

- x:

  A recipe step

- ...:

  Not used.

## Value

A character vector
