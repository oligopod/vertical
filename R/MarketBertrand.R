# Resolve table selectors once per demand family. Keep extensions local to
# the graph, since their evaluators can depend on provider parameters.
.sc_standard_evaluator <- local({
  cache <- list()
  function(demand) {
    if (is.null(cache[[demand]])) {
      spec <- antitrust::model_spec(demand, "bertrand")
      cache[[demand]] <<- antitrust::network_model(spec)$evaluate
    }
    cache[[demand]]
  }
})

.sc_final_evaluator <- function(chain, market, demand) {
  module <- .sc_module(chain, market)
  if (!is.null(module$evaluate)) return(module$evaluate)
  .sc_standard_evaluator(demand)
}

.market_bertrand <- function(price, delta, alpha, size, outside, nest = NULL, sigma = NULL) {
  evaluate <- .sc_standard_evaluator(if (is.null(nest)) "logit" else "logit_nests")
  evaluate(price, delta, alpha, size, outside, nest, sigma)
}

# At a fixed vector of rivals' sales, price clears the consumer market.
# sigma = 1 gives ordinary Logit. The outside good has utility zero.
.sc_inverse_final <- function(y, p, m, slopes = FALSE) {
  outside <- m$size - sum(y)
  if (any(y <= 0) || outside <= 0) stop("Cournot requires interior sales and outside share")
  nested <- m$demand == "logit_nests"
  sigma <- if (nested) p$sigma else rep(1, length(y))
  group <- if (nested) p$nest else seq_along(y)
  total <- if (nested) stats::ave(y, group, FUN = sum) else y
  price <- (p$delta - sigma * log(y / total) - log(total / outside)) / m$alpha
  if (!slopes) return(price)
  -(diag(sigma / y, length(y)) + outer(group, group, "==") *
      ((1 - sigma) / total) + 1 / outside) / m$alpha
}
