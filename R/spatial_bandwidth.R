#' Kernel bandwidth
#'
#' The bandwidth used by [step_spatial_kde()], for use with [tune::tune()]. The
#' unit is the one of the `metric` of the step: meters for `"haversine"` and CRS
#' units otherwise, so the default range is only a starting point and usually
#' needs adjusting with [dials::update.parameters()] or `range`.
#'
#' @inheritParams spatial_radius
#' @return A dials quantitative parameter object.
#' @seealso [step_spatial_kde()]
#' @export
#' @examples
#' spatial_bandwidth()
spatial_bandwidth <- function(range = c(100, 5000), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "double",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(spatial_bandwidth = "Kernel bandwidth"),
    finalize = NULL
  )
}
