test_that("TVA reconciles annual net supply with both directions of storage", {
  x <- tvaGrid$network
  initial <- chain_flows(do.call(supply_chain, x))
  expect_equal(unname(initial$final[tvaGrid$deliveries$channel]), tvaGrid$deliveries$MWh)
  expect_equal(unname(initial$flows[c("grid_storage", "storage_grid")]), c(2783533, 2229782))
  expect_equal(unname(initial$flows[coalPower$receipts$edge]), coalPower$receipts$heat)
  i <- x$categories$category == "pumping"
  x$categories$requirement[i] <- .95 * x$categories$requirement[i]
  after <- chain_flows(do.call(supply_chain, x))
  ratio <- 2783533 / (158711208 + 2783533)
  expect_equal(unname(after$quantities["grid"]), 158711208 / (1 - .95 * ratio))
  expect_equal(after$final, initial$final)
})

test_that("cable scenarios match the same starting market and vary disagreement", {
  deal <- combine_counterfactuals(counterfactual(ownership = c(RSN = "cable")),
                                  chain_change(valuation = c(E1 = 1e-7)))
  expected <- c(fixed = 0, backup = 146.2694541, discounted = 91.9063605, exit = 1669.301318)
  for (key in names(expected)) {
    x <- cableTV$cases[[key]]
    fit <- specify_model(do.call(supply_chain, x))
    z <- chain_state(fit)
    for (id in names(cableTV$shares)) {
      ids <- names(z$final)[startsWith(names(z$final), id)]
      expect_equal(sum(z$final[ids]), cableTV$shares[[id]], tolerance = 1e-6)
      price <- z$prices[paste0("retail:", ids)]
      expect_equal(weighted.mean(price, z$final[ids]), cableTV$prices[[id]], tolerance = 1e-6)
    }
    expect_equal(unname(z$delivered[x$edges$id]), rep(1.48, 3), tolerance = 1e-6)
    post <- chain_state(vertical::simulate(fit, deal))
    change <- 100 * (mean(post$delivered[c("E2", "E3")]) / 1.48 - 1)
    expect_equal(change, expected[[key]], tolerance = 1e-5)
  }
})

test_that("bottler acquisition preserves third-party bargaining across margins", {
  d <- softDrinks$inputs
  for (brand in c("Coke", "Pepsi")) {
    own <- d$firm == substr(brand, 1, 1)
    dr <- d$firm == "D"
    for (key in names(softDrinks$margins)) {
      x <- softDrinks[[brand]][[key]]
      expect_setequal(names(x$ownership), d$id[own | dr])
      expect_setequal(names(x$valuation), x$network$edges$id[own])
      fit <- specify_model(do.call(supply_chain, x$network))
      z <- chain_state(fit)
      ids <- paste0("retail:", d$id)
      expect_equal(unname(z$prices[ids]), d$p, tolerance = 1e-6)
      expect_equal(unname(z$final[d$id]), d$s, tolerance = 1e-6)
      deal <- combine_counterfactuals(counterfactual(ownership = x$ownership),
                                      chain_change(valuation = x$valuation))
      post <- chain_state(vertical::simulate(fit, deal))
      expect_true(all(c("bargain:e5", "bargain:e6") %in% names(post$prices)))
      if (key == "matched") {
        dl <- 100 * log(post$prices[ids] / z$prices[ids])
        effects <- c(mean(dl[own]), mean(dl[dr])) - mean(dl[!own & !dr])
        target <- if (brand == "Coke") c(-1.18287694, .11861812) else c(-1.26751781, .10264722)
        expect_equal(effects, target, tolerance = 1e-6)
      }
    }
  }
})
