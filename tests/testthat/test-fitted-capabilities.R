test_that("fitted capabilities distinguish promotion, auctions and partial equilibria", {
  status <- function(fit, key) {
    tab <- antitrust::model_capabilities(fit)
    tab$status[tab$operation == key]
  }
  fit <- vertical_calibrate()
  expect_equal(status(fit, "tariff"), "unavailable")
  expect_equal(status(as_vertical_trade_fit(fit), "tariff"), "conditional")
  expect_equal(status(as_vertical_trade_fit(fit), "quota"), "conditional")
  for (base in list(vertical_calibrate("second_score"), vertical_calibrate(chain_level = "wholesaler"))) {
    f <- as_vertical_trade_fit(base)
    expect_equal(status(f, "quota"), "unavailable")
    expect_error(validate_counterfactual(f, counterfactual(quota = list(up = .8))))
  }
})

test_that("linked tier changes, quality and exits use consistent product identities", {
  f <- as_vertical_trade_fit(vertical_calibrate())
  labels <- f@model@down@labels
  key <- function(x) rev(setNames(x, labels))
  mask <- c(TRUE, TRUE, FALSE, TRUE)
  tariff <- c(0, .02, 0, 0)
  cost <- c(-.01, 0, 0, 0)
  quality <- c(product1 = .01)
  change <- function(transform) counterfactual(exit = transform(mask),
    costs = list(up = transform(cost), down = numeric(4)),
    quality = quality, tariff = list(up = transform(tariff)))
  first <- simulate(f, change(key))
  reference <- simulate(f, change(identity))
  expect_identical(first@down@subset, mask)
  expect_equal(vertical_policy_diagnostics(first)$up$tariff, tariff)
  expect_equal(calcMC(first, FALSE), calcMC(reference, FALSE))
  expect_equal(first@down@pricePost, reference@down@pricePost)
  steps <- add_step(change(key), tariff = list(down = .01))
  last <- counterfactual(quality = quality)
  resumed <- final_result(simulate(simulate(f, steps), last))
  direct <- final_result(simulate(f, add_step(steps, last)))
  expect_identical(resumed@down@subset, mask)
  expect_equal(resumed@down@pricePost, direct@down@pricePost)
  expect_equal(vertical_policy_diagnostics(resumed)$up$tariff, tariff)
  expect_equal(resumed@down@slopes$meanval[1] - f@model@down@slopes$meanval[1],
               2 * log1p(.01))
  expect_error(validate_counterfactual(f, add_step(steps, quality = c(product3 = .1))),
               "active downstream")
  for (x in list(c(product1 = TRUE, product1 = FALSE, product3 = TRUE, product4 = TRUE),
                 c(key(mask)[-1], unknown = FALSE), c(key(mask)[-1], TRUE),
                 key(mask)[-1], matrix(mask, 2))) {
    expect_error(validate_counterfactual(f, counterfactual(exit = x)))
  }
  expect_error(validate_counterfactual(f, counterfactual(tariff = list(up = c(unknown = .2)))))
  expect_error(validate_counterfactual(f, counterfactual(ownership = list(rep("X", 4)))))
  expect_error(validate_counterfactual(f, counterfactual(costs = list(up = rep(Inf, 4), down = cost))))
})
