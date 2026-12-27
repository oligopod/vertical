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

test_that("CV includes a new consumer market even when CES enters in a later step", {
  p <- data.frame(id = c("a", "b"), market = "old", owner = c("A", "B"),
                  cost = 1, price = 2, delta = 0)
  entry <- transform(p, id = c("c", "d"), market = "new", owner = c("C", "D"))
  for (demand in c("logit", "ces")) {
    m <- data.frame(id = "old", size = 100, alpha = if (demand == "ces") 3 else 1,
                    demand = demand)
    fit <- specify_model(supply_chain(m, p))
    new <- data.frame(id = "new", size = 60, alpha = 3, demand = "ces")
    result <- simulate(fit, chain_change(add_markets = new, add_products = entry))
    prices <- calcPrices(result, pre = FALSE, market = "new")
    # The outside good alone has price index one before entry.
    index <- (1 + sum(prices^-2))^(-1 / 2)
    expect_equal(CV(result), 60 * (index - 1), tolerance = 1e-6)
  }
})

test_that("dormant contracts do not exclude the CES outside good from shares", {
  m <- data.frame(id = c("parts", "shop"), size = 100, alpha = c(3, 1),
                  demand = c("ces", "logit"))
  p <- data.frame(id = letters[1:4], market = rep(m$id, each = 2), owner = LETTERS[1:4],
                  cost = 1, price = 2, delta = 0)
  g <- data.frame(product = "c", category = "part", model = "ces", elasticity = 3)
  e <- data.frame(id = "ac", input = "a", output = "c", category = "part",
                  conduct = "outside", weight = 1, price = 1)
  fit <- specify_model(supply_chain(m, p, g, e))
  result <- simulate(fit, counterfactual(exit = "c"))
  for (revenue in c(FALSE, TRUE)) {
    shares <- calcShares(result, pre = FALSE, market = "parts", revenue = revenue)
    expect_equal(shares[["ac"]], 0)
    expect_lt(sum(shares), 1)
    expect_equal(sum((100 * shares)^2), hhi(result, pre = FALSE, market = "parts",
                                            revenue = revenue, insideonly = FALSE))
  }
})
