#' Construct a model using the shared antitrust generics
#'
#' For two-tier bargaining with linked prices and margins, pass a [model_spec()]
#' to `calibrate_model()`. Use `sigma` at calibration to fix nesting scales.
#'
#' For a supply network, build a specification with [supply_chain()].
#' Use `specify_model()` to solve the baseline from supplied demand, costs
#' and contracts. Use `calibrate_model()` for supported cases with observed
#' prices or margins. See [network_bargaining] for estimating a network of
#' dedicated supplier and buyer pairs from linked observations.
#' @usage
#' calibrate_model(spec, ...)
#' specify_model(spec, ...)
#' @param spec A two-tier bargaining specification from [model_spec()] or a
#'   `SupplyChainDAG` from [supply_chain()].
#' @param ... Named observations and options for [calibrate()] or
#'   inputs and solver controls described in [supply_chain()].
#' @return `calibrate_model()` returns a `VerticalFit` for two-tier model
#'   specifications or a `SupplyChainFit` for a network. `specify_model()`
#'   returns a `SupplyChainFit` when the network supplies the primitives.
#'   With a `model_spec()` input, `specify_model()` signals an error.
#' @seealso [calibrate()], [supply_chain()], [network_reports]
#' @examples
#' shares <- c(.15, .20, .12, .18)
#' markup <- 1 / (1 - shares)
#' prices_up <- c(1, 1.2, .9, 1.1) + markup
#' prices_down <- prices_up + c(.5, .6, .4, .55) + markup
#' owners_up <- c("U1", "U2", "U3", "U4")
#' owners_down <- c("D1", "D2", "D3", "D4")
#'
#' fit <- vertical::calibrate_model(
#'   vertical::model_spec("logit"),
#'   prices = prices_down, shares = shares, margins = markup / prices_down,
#'   ownerPre = owners_down, pricesUp = prices_up,
#'   marginsUp = markup / prices_up, ownerPreUp = owners_up,
#'   insideSize = 65, labels = c("one", "two", "three", "four")
#' )
#'
#' net <- vertical::fake_network(igraph::graph_from_literal(cans -+ drinks), seed = 42)
#' network_fit <- vertical::specify_model(net)
#' @name calibrate_model
#' @aliases specify_model
#' @importFrom antitrust calibrate_model specify_model
#' @export calibrate_model specify_model
NULL

#' @export
calibrate_model.vertical_model_spec <- function(spec, ...) {
    calibrate(demand = spec, ...)
}

#' @export
specify_model.vertical_model_spec <- function(spec, ...) {
    stop("specify_model() is unsupported for vertical bargaining. Use calibrate_model() with linked observations.")
}
