test_that("moncom matches antitrust costs and prices under either final demand", {
  price <- c(2, 2.5, 3)
  share <- c(.3, .25, .25)
  for (demand in c("ces", "logit")) {
    ces <- demand == "ces"
    alpha <- if (ces) 2 else 1.5
    m <- data.frame(id = "sale", size = 125, alpha = alpha)
    delta <- log(share/.2) + if (ces) (alpha-1)*log(price) else alpha*price
    p <- data.frame(id = letters[1:3], owner = c("A","A","B"), market = "sale",
                    price = price, cost = 0, delta = delta)
    stand <- antitrust::calibrate(demand, "moncom", prices = price, shares = share,
      margins = if (ces) rep(1/alpha, 3) else 1/(price*alpha),
      ownerPre = p$owner, insideSize = 100, priceOutside = if (ces) 1 else 0)
    graph <- supply_chain(m, p, models = list(sale = antitrust::model_spec(demand, "moncom")))
    expect_identical(graph, supply_chain(transform(m, demand = demand, supply = "moncom"), p))
    fit <- calibrate_model(graph, recover = p$id)
    expect_equal(chain_state(fit)$chain$products$cost, unname(antitrust::calcMC(stand@model)))
    expect_equal(unname(chain_state(fit)$prices), price)
    expect_equal(unname(chain_state(fit)$final), if (ces) 125*share/price else 125*share)
    result <- simulate(fit, counterfactual(ownership = c(c = "A")))
    expect_equal(chain_state(fit)$prices, chain_state(result)$prices)
    expect_equal(CV(result), 0, tolerance = 1e-7)
    expect_true(all(checkEquilibrium(result, level = "full")$status == "pass"))
    expect_error(supply_chain(transform(m, demand = paste0(demand, "_nests"),
                                        supply = "moncom"), p), "flat")
  }
})

test_that("moncom input prices use delivered slopes and buyer costs", {
  m <- data.frame(id = c("grain", "bread"), size = c(NA, 100), alpha = c(NA, 3),
                  demand = c(NA, "ces"), supply = "moncom", outside = FALSE)
  p <- data.frame(id = c("x","y"), market = m$id, owner = c("A","B"),
                  price = c(NA, 5), delta = c(NA, 0), cost = c(1, .5))
  e <- data.frame(id = "xy", input = "x", output = "y", category = "flour",
                  price = 1.5, tariff = .2, duty = .25)
  for (model in c("ces","logit")) {
    g <- data.frame(product = "y", category = "flour", model = model, elasticity = 4)
    terms <- if (model == "ces") transform(e, weight = 1) else transform(e, meanval = 0)
    graph <- supply_chain(m, p, g, terms)
    fit <- specify_model(graph)
    state <- chain_state(fit)
    # Delivered price is w/.8 + .25. Perceived slopes are 4/(w+.2) and 4/.8.
    quote <- if (model == "ces") (4 + .25*.8)/3 else 1 + .8/4
    target <- c(1.5*(.5 + quote/.8 + .25), quote)
    expect_equal(unname(state$prices), target, tolerance = 1e-7)
    obs <- supply_chain(m, transform(p, cost = 0, price = c(NA, target[1])),
                        g, transform(terms, price = quote))
    expect_equal(chain_state(calibrate_model(obs, recover = p$id))$chain$products$cost,
                 p$cost, tolerance = 1e-7)
    post <- simulate(fit, counterfactual(tariff = c(xy = 0)))
    next_quote <- if (model == "ces") (4 + .25)/3 else 1.25
    expect_equal(unname(chain_state(post)$prices), c(1.5*(.5 + next_quote + .25), next_quote),
                 tolerance = 1e-7)
    expect_true(all(checkEquilibrium(post, level = "full")$status == "pass"))
  }
})

test_that("moncom handles small trial sales and simulated one-firm markets", {
  m <- data.frame(id = "final", supply = "moncom", alpha = 100, size = 10)
  p <- data.frame(id = "a", owner = "A", cost = 1, price = 20, delta = 0, market = "final")
  fit <- specify_model(supply_chain(m, p))
  expect_equal(unname(chain_state(fit)$prices), 1.01, tolerance = 1e-7)
  net <- igraph::graph_from_literal(input -+ retail)
  net <- igraph::set_vertex_attr(net, "supply", value = rep("moncom", 2))
  net <- igraph::set_vertex_attr(net, "outside", value = c(TRUE,FALSE))
  g <- fake_network(net, n_firms = 1, n_products = 1, seed = 20)
  expect_identical(g$edges$conduct, "posted")
  expect_lt(max(abs(chain_state(specify_model(g))$residual)), 1e-6)
})

test_that("shared quotes cannot silently pool different moncom markups", {
  m <- data.frame(id = c("input", "shop"), size = c(NA, 100), alpha = c(NA, 1),
                  supply = c("moncom", "bertrand"))
  p <- data.frame(id = c("x","a","b"), market = c("input","shop","shop"),
                  owner = c("X","A","B"), cost = 1, price = c(NA, 3, 3), delta = c(NA, 4, 4))
  g <- data.frame(product = c("a","b"), category = "part", model = "ces", elasticity = 3)
  e <- data.frame(id = c("xa","xb"), input = "x", output = g$product,
                  category = "part", control = "x", price = 1.5, weight = 1)
  fit <- specify_model(supply_chain(m, p, g, e))
  expect_equal(chain_state(fit)$prices[["posted:x"]], 1.5, tolerance = 1e-7)
  expect_true(all(checkEquilibrium(fit, level = "full")$status == "pass"))
  g$elasticity[2] <- 4
  expect_error(specify_model(supply_chain(m, p, g, e)), "Shared moncom")
  e$control <- e$id
  s <- chain_state(specify_model(supply_chain(m, p, g, e)))
  expect_equal(unname(s$prices[c("posted:xa","posted:xb")]), c(1.5, 4/3), tolerance = 1e-7)
})
