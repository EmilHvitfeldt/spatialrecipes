#' Boston tree canopy and heat index data
#'
#' Tree canopy coverage and change for the city of Boston, Massachusetts from
#' 2014 to 2019, together with temperature and heat index data for July 2019.
#' The data is aggregated to a grid of regular 25 hectare hexagons, clipped to
#' the city boundaries, so the hexagons along the coast and the city limits are
#' irregular.
#'
#' This is the dataset of the same name in the spatialsample package, with
#' three changes: the geometry is reprojected to EPSG:26919 (NAD83 / UTM zone
#' 19N), so the linear units are meters, the area columns are converted from
#' square US survey feet to square meters, and missing heat measurements, which
#' are coded as 0 in the source, are `NA`.
#'
#' The data is made available under the Public Domain Dedication and License
#' v1.0, whose full text can be found at
#' <https://opendatacommons.org/licenses/pddl/1-0/>.
#'
#' @format A data frame (of class `sf`, `tbl_df`, `tbl` and `data.frame`) with
#'   682 rows and 19 columns:
#' \describe{
#'   \item{grid_id}{Unique identifier of each hexagon. Letters give the X
#'     position in the grid (west to east) and numbers the Y position (north to
#'     south).}
#'   \item{land_area}{Area excluding water bodies, in square meters. The hexagon
#'     `"AC-9"` has no land, so its canopy columns are all 0.}
#'   \item{canopy_gain}{Area of canopy gain between the two years, in square
#'     meters.}
#'   \item{canopy_loss}{Area of canopy loss between the two years, in square
#'     meters.}
#'   \item{canopy_no_change}{Area of no canopy change between the two years, in
#'     square meters.}
#'   \item{canopy_area_2014}{Total canopy area in 2014 (the baseline), in square
#'     meters.}
#'   \item{canopy_area_2019}{Total canopy area in 2019, in square meters.}
#'   \item{change_canopy_area}{The change in canopy area between the two years,
#'     in square meters.}
#'   \item{change_canopy_percentage}{The gain or loss of canopy relative to
#'     2014, as a percentage: (2019 canopy - 2014 canopy) / 2014 canopy.}
#'   \item{canopy_percentage_2014}{Canopy as a percentage of land area in 2014.}
#'   \item{canopy_percentage_2019}{Canopy as a percentage of land area in 2019.}
#'   \item{change_canopy_absolute}{Change in percent canopy from 2014 to 2019,
#'     in percentage points.}
#'   \item{mean_temp_morning}{Mean temperature for July 2019 from 6am to 7am.}
#'   \item{mean_temp_evening}{Mean temperature for July 2019 from 7pm to 8pm.}
#'   \item{mean_temp}{Mean temperature for July 2019 from 6am to 7am, 3pm to
#'     4pm and 7pm to 8pm combined.}
#'   \item{mean_heat_index_morning}{Mean heat index for July 2019 from 6am to
#'     7am.}
#'   \item{mean_heat_index_evening}{Mean heat index for July 2019 from 7pm to
#'     8pm.}
#'   \item{mean_heat_index}{Mean heat index for July 2019 from 6am to 7am, 3pm
#'     to 4pm and 7pm to 8pm combined.}
#'   \item{geometry}{The hexagon, as an `sfc` column in EPSG:26919 (NAD83 / UTM
#'     zone 19N), in meters.}
#' }
#'
#' The source does not state the temperature unit. The values, around 90, are
#' consistent with degrees Fahrenheit. 37 hexagons have no heat measurements.
#'
#' @source Canopy data is from
#'   <https://data.boston.gov/dataset/hex-tree-canopy-change-metrics> and heat
#'   data is from <https://data.boston.gov/dataset/hex-mean-heat-index>. Most
#'   field definitions are from
#'   <https://data.boston.gov/dataset/canopy-change-assessment-data-dictionary>.
#'   Prepared for R by the spatialsample package.
#' @examples
#' boston_canopy
#'
#' plot(boston_canopy["mean_temp"])
"boston_canopy"
