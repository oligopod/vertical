# Two-tier fits keep linked products. A graph with flexible sourcing can
# switch to the general network solver when the user changes the links.
.vertical_capabilities <- function(model, graph) {
  linked <- !is.null(model)
  policy <- linked && !is.null(.vertical_policy_state(model))
  flexible <- graph && (!linked || (!policy && model@chain_level == "full"))
  accepted <- c("path", "welfare")
  conditions <- c(
    ownership = if (graph) "Identify products by ID. Internal contracts can require a valuation."
                else "Supply up or down owners. Separating firms can require an identified bargaining weight.",
    costs = if (graph) "Name costs by product ID." else "Supply both up and down vectors.",
    exit = if (!linked) "Identify products in the current graph."
           else "Remove linked pairs and retain at least one active pair.")
  blocked <- character()
  if (graph) {
    blocked["quality"] <- "Quality changes require a linked VerticalFit."
    edits <- c("connect", "disconnect", "restore", "add_markets", "add_products",
               "add_categories", "drop_categories", "valuation")
    if (flexible)
      conditions[edits] <- "Use chain_change() with consistent product IDs, contracts and sourcing."
    else blocked[edits] <- "This fit has fixed sourcing links."
  } else {
    conditions["quality"] <- "Name surviving downstream products and supply changes greater than -1."
  }
  blocked["entry"] <- if (flexible) "Use chain_change(add_products = ...) with the required links."
                      else "A new linked product requires new contract terms and a new fit."
  if (policy) {
    conditions["tariff"] <- if (model@supplyDown == "2nd")
      "Upstream tariffs only for second-score auctions."
    else "Tariffs and finite quotas cannot share a tier."
    if (model@supplyDown == "2nd" || model@chain_level != "full")
      blocked["quota"] <- "Finite quotas require both tiers and downstream Bertrand pricing."
    else conditions["quota"] <- "At most one finite quota per link. Keep its tier free of tariffs."
  } else {
    msg <- if (linked && !.vertical_consolidated(model))
      "Use as_vertical_trade_fit() for linked policies."
    else "This model has no linked policy route."
    if (flexible)
      conditions["tariff"] <- "Supply rates by edge ID for the general graph solver."
    else blocked["tariff"] <- msg
    blocked["quota"] <- if (linked && model@chain_level == "full" && model@supplyDown == "bertrand")
      msg else "Finite quotas require a promoted full two-tier Bertrand fit."
  }
  antitrust::capability_table(accepted, conditions, blocked)
}

#' @importFrom antitrust model_capabilities
#' @exportMethod model_capabilities
setMethod("model_capabilities", "VerticalFit", function(object) {
  .vertical_capabilities(object@model, FALSE)
})

#' @exportMethod model_capabilities
setMethod("model_capabilities", "SupplyChainFit", function(object) {
  .vertical_capabilities(object@model$kernel, TRUE)
})
