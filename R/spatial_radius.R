#' Search radius
#'
#' The radius used by [step_spatial_count()], for use with [tune::tune()]. The
#' unit is the one of the `metric` of the step: meters for `"haversine"` and CRS
#' units otherwise, so the default range is only a starting point and usually
#' needs adjusting with [dials::update.parameters()] or `range`.
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_spatial_count()]
#' @export
#' @examples
#' spatial_radius()
spatial_radius <- function(range = c(100, 5000), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "double",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(spatial_radius = "Search radius"),
    finalize = NULL
  )
}
