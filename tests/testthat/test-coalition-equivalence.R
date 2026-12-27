test_that("a single-market agreement matches the standalone Grim Trigger cooperation stage", {
  skip_if_not_installed("coordination", "0.1.1.9007")
  id <- letters[1:4]
  owner <- c("A", "A", "B", "C")
  prices <- c(2, 2.2, 2.4, 2.6)
  nest <- c("X", "Y", "X", "Y")
  value <- c(3, 2.5, 2, 1.5)
  for (demand in c("logit", "logit_nests", "ces", "ces_nests")) {
    ces <- startsWith(demand, "ces")
    nested <- endsWith(demand, "nests")
    alpha <- if (ces) 3 else 1.5
    sigma <- if (ces) c(X = 4, Y = 3.2) else c(X = .7, Y = .8)
    params <- if (ces) {
      list(gamma = alpha, meanval = value, shareInside = .6, normIndex = NA_integer_)
    } else list(alpha = -alpha, meanval = value)
    if (nested) params$sigma <- sigma
    single <- do.call(antitrust::specify, c(list(demand, "bertrand", prices, params,
      owner, insideSize = 100, labels = id), if (nested) list(nests = nest)))
    agreement <- coordination::coalition_spec(demand, c("c", "a", "b"))
    pay <- coordination::calcProducerSurplusGrimTrigger(
      single, coalition = 1:3, discount = rep(.8, 4))
    pooled <- single@model
    pooled@ownerPre[1:3, 1:3] <- 1
    joint_prices <- antitrust::calcPrices(pooled, pre = TRUE)

    m <- data.frame(id = "shop", size = single@model@mktSize, alpha = alpha)
    p <- data.frame(id = id, market = "shop", owner = owner, price = prices,
                    cost = unname(single@model@mcPre), delta = if (ces) log(value) else value)
    if (nested) {
      p$nest <- nest
      p$sigma <- unname(sigma[nest])
    }
    fit <- specify_model(supply_chain(m, p, models = list(shop = agreement)))
    state <- chain_state(fit)
    expect_equal(unname(state$prices[paste0("retail:", id)]), unname(joint_prices),
                 tolerance = 1e-7, info = demand)
    expect_equal(unname(state$product_profits[id[1:3]]), unname(pay$Coord),
                 tolerance = 1e-7, info = demand)
    # A and B cooperate in pricing but remain distinct accounting entities.
    expect_equal(unname(state$profits[c("A", "B")]),
                 c(sum(pay$Coord[1:2]), pay$Coord[3]), tolerance = 1e-7, info = demand)
  }
})
