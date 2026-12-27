test_that("CES demand reproduces standalone Bertrand calibration, merger and welfare", {
  for (nested in c(FALSE, TRUE)) {
    demand <- if (nested) "ces_nests" else "ces"
    m <- data.frame(id = "retail", size = 100, alpha = 3)
    p <- data.frame(id = c("x", "y", "z"), market = "retail", owner = LETTERS[1:3],
                    price = c(1.5, 1.7, 1.9), cost = 0, delta = log(c(1, .9, .8)))
    parameters <- list(gamma = 3, meanval = exp(p$delta), normIndex = NA_integer_)
    if (nested) {
      p$nest <- c("B", "B", "A")
      parameters$sigma <- c(B = 4, A = 3.5)
      p$sigma <- parameters$sigma[p$nest]
      w <- exp(p$delta) * p$price^(1 - p$sigma)
      mass <- sum(w[1:2])^(2 / 3) + w[3]^(2 / 2.5)
    } else {
      mass <- sum(exp(p$delta) * p$price^-2)
    }
    parameters$shareInside <- mass / (1 + mass)
    args <- list(demand, "bertrand", prices = p$price, parameters = parameters,
                 ownerPre = p$owner, insideSize = m$size * parameters$shareInside)
    if (nested) args$nests <- p$nest
    stand <- do.call(antitrust::specify, args)
    spec <- antitrust::model_spec(demand, "bertrand")
    graph <- supply_chain(m, p, models = list(retail = spec))
    expect_identical(graph, supply_chain(transform(m, demand = demand), p))
    fit <- calibrate_model(graph, recover = p$id)
    expect_equal(chain_state(fit)$chain$products$cost, unname(antitrust::calcMC(stand)))
    expect_equal(unname(chain_state(fit)$final), unname(antitrust::calcQuantities(stand)))
    result <- simulate(fit, counterfactual(ownership = c(y = "A")))
    ref <- antitrust::simulate(stand, c("A", "A", "C"))
    expect_equal(unname(chain_state(result)$prices), unname(antitrust::calcPrices(ref, FALSE)),
                 tolerance = 1e-6)
    for (revenue in c(FALSE, TRUE)) {
      shares <- calcShares(result, pre = FALSE, revenue = revenue, market = "retail")
      expect_equal(unname(shares), unname(antitrust::calcShares(ref, FALSE, revenue = revenue)),
                   tolerance = 1e-6)
    }
    expect_equal(CV(result), antitrust::CV(ref), tolerance = 1e-6)
  }
})

test_that("generated CES markets with intermediate purchases solve jointly", {
  g <- igraph::graph_from_edgelist(matrix(c("input", "retail"), nrow = 1L))
  for (demand in c("ces", "ces_nests")) {
    markets <- igraph::set_vertex_attr(g, "demand", value = c(NA, demand))
    graph <- fake_network(markets, n_products = 2, seed = 12)
    fit <- specify_model(graph)
    expect_lt(max(abs(chain_state(fit)$residual)), 1e-6)
    result <- simulate(fit, counterfactual(ownership = c(input_P3 = "input_F1")))
    expect_lt(max(abs(chain_state(result)$residual)), 1e-6)
    expect_gt(CV(result), 0)
  }
})
