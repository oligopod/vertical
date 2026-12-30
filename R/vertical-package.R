#' Counterfactual Analysis of Supply Chain Mergers, Divestitures, and Trade Policy
#'
#' Compare wholesale and retail prices after horizontal, vertical or hybrid
#' mergers. The
#' `vignette("linked-supply-chain-merger", package = "vertical")`
#' starts with prices, shares and margins observed at two linked tiers.
#' Use `calibrate()` to fit the model, `simulate()` to compare mergers and
#' `update()` to recalibrate with revised observations.
#'
#' ## Divestitures and trade policy
#'
#' Use `ownership_table()` to verify who owns each product at each tier.
#' The
#' `vignette("divestitures", package = "vertical")`
#' compares remedies at one or both tiers. The
#' `vignette("vertical-tariffs-quotas", package = "vertical")`
#' applies tariffs and quotas to the calibrated market.
#'
#' ## Supply networks
#'
#' Use `supply_chain()` to define markets and product-specific contracts or
#' `fake_network()` to generate a network. The
#' `vignette("getting-started", package = "vertical")`
#' shows how a supplier loss changes the effect of a merger.
#'
#' These guides are available in bundles built with vignettes. The
#' repository README also links to their source files.
#'
#' @seealso [calibrate()], [supportedModels()], [as_vertical_trade_fit()]
#' @keywords internal
#' @import methods
#' @rawNamespace useDynLib(vertical, .registration = TRUE, .fixes = "C_")
"_PACKAGE"
