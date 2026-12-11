#' Grid resolution
#'
#' The resolution of the cells created by [step_spatial_grid()], for use with
#' [tune::tune()]. Larger values give smaller cells. The meaning depends on the
#' `type` of the step: the cell level for `"s2"` (0 to 30) and the number of
#' characters for `"geohash"` (1 to 12). The tunable method of the step uses a
#' range suited to its `type`.
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_spatial_grid()]
#' @export
#' @examples
#' grid_resolution()
grid_resolution <- function(range = c(4L, 14L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(grid_resolution = "Grid resolution"),
    finalize = NULL
  )
}
