test_that("Cournot matches analytical output, antitrust costs and the fixed-point solve", {
  m <- data.frame(id = "shop", size = 100, alpha = 1)
  p <- data.frame(id = c("x", "y"), market = "shop", owner = c("A", "B"),
                  cost = 1, delta = 3, price = 2.5)
  models <- list(shop = antitrust::model_spec("logit", "cournot"))
  graph <- supply_chain(m, p, models = models)
  expect_identical(graph, supply_chain(transform(m, supply = "cournot"), p))
  for (solver in c("newton", "fixed_point")) {
    s <- chain_state(specify_model(graph, solver = solver))
    expect_equal(unname(s$prices), c(3, 3))
    expect_equal(unname(s$final), rep(100 / 3, 2))
  }
  stand <- antitrust::specify("logit", "cournot", prices = c(3, 3),
    parameters = list(alpha = -1, meanval = c(3, 3)), ownerPre = p$owner, insideSize = 100)
  observed <- supply_chain(m, transform(p, price = 3, cost = 0), models = models)
  inferred <- chain_state(calibrate_model(observed, recover = p$id))
  expect_equal(inferred$chain$products$cost, unname(antitrust::calcMC(stand@model)))
  expect_error(supply_chain(transform(m, outside = FALSE), p, models = models), "outside")
  expect_error(supply_chain(transform(m, supply = "bertrand"), p, models = models), "conflicts")
  expect_error(supply_chain(m, p, models = list(shop = antitrust::model_spec("linear", "stackelberg"))),
               "Unsupported network")
  expect_error(supply_chain(m, p, models = list(bad = models$shop)), "market IDs")
})

test_that("nested Cournot differentiates the entire owner's inverse-demand receipts", {
  m <- data.frame(id = "shop", size = 50, alpha = 1.2, demand = "logit_nests", supply = "cournot")
  p <- data.frame(id = letters[1:3], market = "shop", owner = c("A", "B", "A"),
                  cost = c(1, 1.1, .9), delta = c(3, 3.1, 2.8), price = c(2, 2.3, 2.7),
                  nest = c("a", "a", "b"), sigma = c(.7, .7, 1))
  net <- supply_chain(m, p)
  s <- .sc_evaluate(net)
  for (j in 1:3) {
    profit <- function(h) {
      y <- s$final
      y[j] <- y[j] + h
      within <- y / c(rep(sum(y[1:2]), 2), y[3])
      price <- (p$delta - log(y / (50 - sum(y))) + (1 - p$sigma) * log(within)) / 1.2
      sum((price - p$cost) * y * (p$owner == p$owner[j]))
    }
    expect_equal(unname(s$gradient[j]), (profit(1e-5) - profit(-1e-5)) / 2e-5)
  }
  fit <- specify_model(net)
  expect_lt(max(abs(chain_state(fit)$residual)), 1e-7)
})

test_that("failed bargaining freezes rival sales and re-clears their prices", {
  m <- data.frame(id = c("parts", "shop"), size = c(NA, 100), alpha = c(NA, 1))
  p <- data.frame(id = c("part", "x", "y"), market = c("parts", "shop", "shop"),
                  owner = c("A", "B", "A"), cost = 1, price = c(NA, 3, 3), delta = c(NA, 3, 3))
  g <- data.frame(product = "x", category = "part", model = "ces", elasticity = 4)
  e <- data.frame(id = "px", input = "part", output = "x", category = "part",
                  weight = 1, power = .5, price = 1.5)
  net <- supply_chain(m, p, g, e, models = list(parts = "bargain",
                       shop = antitrust::model_spec("logit", "cournot")))
  b <- .sc_evaluate(net)$bargaining
  expect_equal(b$supplier_fallback, (2 + log(2)) * 100 / 3)
  expect_equal(b$buyer_fallback, 0)
})

test_that("four market rules coexist across successive cost shocks", {
  m <- data.frame(id = c("part", "shop", "retail", "bid"), size = c(NA, 100, 80, 50),
                  alpha = c(NA, 1, 1, 1))
  p <- data.frame(id = c("a", "x", "y", "r", "b"), market = m$id[c(1, 2, 2, 3, 4)],
                  cost = 1, price = c(NA, 4, 3, 3, NA), delta = c(NA, 4, 3, 3, 3),
                  owner = c("A", "X", "Y", "A", "B"))
  models <- list(part = "bargain", shop = antitrust::model_spec("logit", "cournot"),
                 retail = antitrust::model_spec("logit", "bertrand"),
                 bid = antitrust::model_spec("logit", "auction2nd"))
  g <- data.frame(product = "x", category = "part", model = "ces", elasticity = 4)
  e <- data.frame(id = "ax", input = "a", output = "x", category = "part",
                  weight = 1, power = .5, price = 1.5)
  fit <- specify_model(supply_chain(m, p, g, e, models = models))
  path <- simulate(fit, counterfactual(costs = c(x = .1)) |>
                     add_step(counterfactual(costs = c(y = .1))))
  s <- chain_state(path)
  expect_lt(max(abs(s$residual)), 1e-7)
  expect_equal(s$prices[["retail:x"]] - 1.1 - s$prices[["bargain:ax"]],
               s$prices[["bargain:ax"]] - 1)
  expect_equal(s$prices[["retail:y"]] - 1.1,
               1 + s$final[["y"]] / (100 - sum(s$final[c("x", "y")])))
  expect_equal(s$prices[c("retail:r", "retail:b")],
               chain_state(fit)$prices[c("retail:r", "retail:b")])
})

test_that("generated Cournot shares and circular mixed markets clear", {
  g <- igraph::set_vertex_attr(igraph::make_empty_graph(1), "supply", value = "cournot")
  d <- fake_network(g, n_firms = 2, n_products = c(1, 2), seed = 1729)
  expect_equal(unname(chain_state(specify_model(d))$prices), d$products$price)
  A <- matrix(c(.15, .20, .25, .10), 2L, dimnames = list(c("a", "b"), c("a", "b")))
  x <- fake_economy(A, n_firms = 2L, seed = 11)
  x$markets$supply[1] <- "cournot"
  s <- chain_state(specify_model(x))
  expect_lt(max(abs(s$residual)), 1e-7)
  expect_equal(chain_flows(s$chain)$final, s$final)
})
