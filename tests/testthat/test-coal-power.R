test_that("coal networks reproduce receipts and CES expenditure changes", {
  d <- coalPower$receipts
  g <- coalPower$generation
  expect_equal(nrow(d), 9L)
  expect_equal(length(unique(d$supplier)), 6L)
  expect_equal(g$plantMWh, c(2403970.76, 4713154.429))
  expect_equal(d$heat * d$price, d$dollars)
  expect_equal(names(coalPower$cases), c("1.1", "2", "5"))
  navajo <- startsWith(d$supplier, "NAVAJO ")
  expect_equal(d$share[navajo], c(.18002032, .76608480), tolerance = 1e-7)
  for (key in names(coalPower$cases)) {
    x <- coalPower$cases[[key]]
    base <- chain_flows(do.call(supply_chain, x))
    expect_equal(unname(base$flows[d$edge]), d$heat)
    expect_equal(unname(base$quantities[g$plant]), g$plantMWh)
    shock <- 1 + .1 * navajo
    i <- match(d$edge, x$edges$id)
    x$edges$price[i] <- d$price * shock
    after <- chain_flows(do.call(supply_chain, x))
    cost <- tapply(after$flows[d$edge] * x$edges$price[i], d$plant, sum)
    # Cost index from unshocked expenditure shares, independent of fitted weights.
    r <- 1 - as.numeric(key)
    expected <- tapply(d$dollars, d$plant, sum) *
      tapply(d$share * shock^r, d$plant, sum)^(1 / r)
    expect_equal(cost, expected)
    if (key == "2") expect_equal(sum(cost) - sum(d$dollars), 10748200, tolerance = 1e-6)
  }
})
