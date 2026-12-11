#' Shared parameter documentation
#'
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? By default, the new columns are predictors.
#' @param columns A character string of the selected variable names. This field
#'   is a placeholder and will be populated once [recipes::prep()] is used.
#' @param from_crs A named list of the CRS of each geometry column, recorded
#'   when [recipes::prep()] is used. This field is a placeholder and is not
#'   meant to be set by the user.
#' @param keep_original_cols A logical to keep the original columns used to
#'   create the new columns. Defaults to `FALSE`.
#' @name doc_params
#' @keywords internal
NULL
