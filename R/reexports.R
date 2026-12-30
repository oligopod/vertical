# Re-export structural classes, lifecycle generics, and economic generics owned
# by antitrust.  Vertical defines its own calibration and registry functions;
# no antitrust function is copied or reached through a private namespace.

#' @importClassesFrom antitrust Auction2ndLogit Auction2ndLogitNests Bargaining Counterfactual CounterfactualPath CounterfactualStep Logit LogitNests StructuralFit
#' @importFrom antitrust add_step combine_counterfactuals tariff_rate compound_cost_shocks counterfactual final_result initialize_cost_state result_at respecify simulate simulate_steps validate_counterfactual
#' @importFrom antitrust getNestsParms getParms summary
#' @importFrom BB BBoptim BBsolve
#' @importFrom MASS ginv
#' @importFrom nleqslv nleqslv
#' @importFrom stats update
#' @export add_step combine_counterfactuals tariff_rate counterfactual final_result result_at respecify simulate simulate_steps validate_counterfactual
#' @export getNestsParms getParms summary
NULL

#' @importFrom antitrust CV HHI HypoMonTest calcDiagnostics calcMC calcMargins calcPriceDelta calcPrices calcProducerSurplus
#' @importFrom antitrust calcQuantities calcRevenues calcShares calcSlopes diversion elast hhi ownerToMatrix ownerToVec
#' @export CV HHI HypoMonTest calcDiagnostics calcMC calcMargins calcPriceDelta calcPrices calcProducerSurplus
#' @export calcQuantities calcRevenues calcShares calcSlopes diversion elast hhi ownerToMatrix ownerToVec
NULL

#' Shared antitrust functions in a vertical workflow
#'
#' These functions use the antitrust generics and data structures. Vertical
#' supplies methods for its fitted markets and solved supply-chain models.
#'
#' @section Build and inspect scenarios:
#' Use [antitrust::tariff_rate()] once to convert statutory duties to buyer-price
#' fractions. Use [antitrust::combine_counterfactuals()] for simultaneous changes.
#' [antitrust::counterfactual()] describes changes and [antitrust::add_step()]
#' sequences them. On a vertical fit, `validate_counterfactual()` checks the
#' supported changes. `simulate()` solves an equilibrium for one step or makes a
#' `CounterfactualPath` for several. [antitrust::result_at()] and
#' [antitrust::final_result()] retrieve the solved models. `simulate_steps()`
#' continues from a solved result. See [vertical_path_prices()] to read either
#' tier along a path. For supply networks, [chain_change()] edits the graph
#' and [chain_state()] returns the quantities, prices and contracts in a
#' solved state. The registered two-tier bargaining models have no
#' [antitrust::respecify()] method.
#'
#' @section Read outcomes for linked pairs:
#' `calcPrices()`, `calcMC()`, `calcMargins()`, and
#' `calcProducerSurplus()` return lists with `up` and `down` entries.
#' `calcShares()`, `calcQuantities()`, `calcRevenues()`, `elast()` and
#' `diversion()` describe the downstream market. These readers accept
#' `VerticalFit` and `VerticalTradeFit` for baseline results. On a solved
#' linked model, use `pre` to select the state. `calcPriceDelta()`
#' compares prices by tier, and `CV()` measures the change in downstream
#' consumer welfare. Both require a solved scenario.
#'
#' @section Read outcomes for supply networks:
#' For general networks, `calcPrices()`, `calcMC()`, `calcMargins()`,
#' `calcShares()`, `calcQuantities()`, `calcRevenues()`, and
#' `calcProducerSurplus()` group sales by seller market on `SupplyChainFit`
#' and `SupplyChainResult` objects. Final sales use product IDs and input
#' sales use contract IDs. Select a single `market` or specific `edge` IDs
#' for a named vector. On a solved step, `pre = TRUE` (the default) reads
#' the state immediately before that step and `pre = FALSE` reads its outcome.
#' Calibrated networks of dedicated pairs retain the tier reports while the
#' pairings are unchanged, unless a network view is requested. See
#' [network_reports] for price changes, concentration, substitution and
#' diagnostic reports.
#'
#' @section Screen ownership and inspect calibration:
#' For linked pairs, `hhi()` supports upstream and downstream concentration. Use
#' [antitrust::HHI()] directly with supplied shares and ownership.
#' `HypoMonTest()` delegates to the downstream demand model.
#' `summary()` gives fit metadata or a solved-equilibrium report.
#' `calcDiagnostics()` compares fitted and observed inputs for an ordinary
#' model; policy models use [vertical_policy_diagnostics()].
#'
#' @section Work with model internals:
#' `getParms()` and `getNestsParms()` read parameters from solved models,
#' with the latter available on nested classes. `calcSlopes()` estimates demand
#' and bargaining parameters on the underlying vertical model.
#' `ownerToMatrix()` builds bargaining ownership matrices for that model.
#' [antitrust::ownerToVec()] is re-exported for antitrust model objects.
#'
#' @seealso \link[=simulate,VerticalFit-method]{Simulate a vertical counterfactual},
#'   \link[=vertical-methods]{Economic measures for vertical equilibrium models},
#'   [network_reports], [antitrust::CV()], [antitrust::hhi()]
#' @name vertical-reexports
#' @aliases CV HHI HypoMonTest add_step calcDiagnostics calcMC calcMargins
#' @aliases calcPriceDelta calcPrices calcProducerSurplus calcQuantities calcRevenues
#' @aliases calcShares calcSlopes combine_counterfactuals tariff_rate counterfactual diversion elast final_result
#' @aliases getNestsParms getParms hhi ownerToMatrix ownerToVec respecify result_at
#' @aliases simulate simulate_steps summary validate_counterfactual
NULL
