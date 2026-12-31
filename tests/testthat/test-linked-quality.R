# Check every returned auction solution, including intermediate path steps,
# against the independent supplier and retailer residuals in helper-vertical.R.
linked_quality_solve <- function(fit, scenario, kind) {
  if (kind != "second_score") return(simulate(fit, scenario))
  x <- withCallingHandlers(simulate(fit, scenario), warning = function(w) {
    if (identical(conditionMessage(w),
        "'calcPrices' may not have fully converged. 'nleqslv' termcd: 2"))
      invokeRestart("muffleWarning")
  })
  states <- if (methods::is(x, "CounterfactualPath")) x@results else list(x)
  for (state in states) {
    residual <- fixture_costs(vertical_second_score_residual(state))
    expect_lt(max(abs(residual)), 1e-7)
  }
  x
}

test_that("all linked games preserve pre-demand and compound quality", {
  expect_true(all(supportedModels()$quality))
  for (kind in c("flat_vertical", "nested_bertrand", "second_score")) {
    fit <- vertical_calibrate(kind)
    d <- fit@model@down
    shock <- function(q) stats::setNames(q, d@labels[1])
    first <- counterfactual(quality = shock(.05))
    y <- linked_quality_solve(fit, first, kind)
    expect_equal(calcShares(y, TRUE), calcShares(fit@model, TRUE))
    baseline_cost <- fixture_costs(calcMC(fit@model, TRUE))
    expect_equal(fixture_costs(calcMC(y, TRUE)), baseline_cost)
    expect_equal(fixture_costs(calcMC(y, FALSE)), baseline_cost, tolerance = 1e-6)
    scale <- if (kind == "nested_bertrand")
      d@slopes$sigma[as.character(d@nests[1])] else 1
    expected <- d@slopes$meanval
    expected[1] <- expected[1] + scale * log(1.05)
    expect_equal(y@down@slopes$meanval, expected)
    expect_equal(fit@model@down@slopes$meanval, d@slopes$meanval)
    expect_true(is.finite(CV(y)))
    # Outside probabilities recover the inclusive values independently.
    s0 <- calcShares(y, TRUE)
    s1 <- calcShares(y, FALSE)
    loss <- (log1p(-sum(s0)) - log1p(-sum(s1))) / d@slopes$alpha
    if (kind == "second_score") {
      loss <- loss + d@priceOutside + sum(s1 * calcMargins(y, FALSE, level = TRUE)$down) -
        sum(s0 * calcMargins(y, TRUE, level = TRUE)$down)
    }
    expect_equal(as.numeric(CV(y)), as.numeric(d@mktSize * loss), tolerance = 1e-6)
    path <- linked_quality_solve(fit, add_step(first, quality = shock(.02)), kind)
    z <- final_result(path)
    both <- linked_quality_solve(fit, counterfactual(quality = shock(1.05 * 1.02 - 1)), kind)
    expect_equal(calcShares(z, TRUE), s1, tolerance = 1e-6)
    expect_equal(calcShares(z, FALSE), calcShares(both, FALSE), tolerance = 1e-6)
    expect_equal(CV(y) + CV(z), CV(both), tolerance = 1e-6)
    last <- final_result(linked_quality_solve(path, counterfactual(), kind))
    expect_equal(calcShares(last, TRUE), calcShares(last, FALSE), tolerance = 1e-6)
    expect_lt(abs(CV(last)), 1e-5)
    expect_true(all(is.finite(last@down@pricePost)))
  }
})

test_that("quality cannot restore removed links and uses the original policy anchor", {
  fit <- vertical_calibrate()
  label <- fit@model@down@labels[1]
  quality <- stats::setNames(.015, label)
  expect_error(simulate(fit, counterfactual(quality = c(missing = .02))), "active downstream")
  expect_error(simulate(fit, add_step(counterfactual(exit = label), quality = quality)),
    "active downstream")
  expect_error(simulate(fit, counterfactual(exit = label, quality = quality)),
    "active downstream")
  a <- simulate(fit, counterfactual(quality = quality))
  b <- simulate(as_vertical_trade_fit(fit), counterfactual(quality = quality))
  expect_equal(calcShares(b, FALSE), calcShares(a, FALSE), tolerance = 1e-6)
  expect_equal(CV(b), CV(a), tolerance = 1e-6)
})

test_that("a common processing cost changes buyer loss even with a fixed numeraire", {
  # Hold wholesale offers fixed and normalize to the first bidder. The
  # shift cancels in every winning probability and conditional rent.
  m <- vertical_calibrate("second_score")@model
  m@down@normIndex <- 1
  m@down@shareInside <- 1
  before <- CV(m)
  s <- calcShares(m, FALSE)
  m@down@mcDelta <- m@down@mcDelta + 1
  expect_equal(calcShares(m, FALSE), s, tolerance = 1e-8)
  expect_equal(as.numeric(CV(m) - before), as.numeric(m@down@mktSize), tolerance = 1e-7)
})
