test_that("conditional odds use all equations within each pool and respect limits", {
  odds <- vertical:::.vertical_profile_odds
  expect_equal(odds(c(3, 5, 1, -2, 150), c(1, 2, 0, 1, 1), c(2, 2, 1, 3, 4)),
               c(1, 13/5, 1/99, 99))
  # With one shared weight, minimizing (t-1)^2 + (3-w*t)^2 +
  # (t-w*t)^2 gives t=5/3 and w=7/5. Retail alone would give 1.
  fit <- vertical:::.vertical_profile(1, 1, c(3, 0), c(0, 1),
    c(0, 0), c(1, 1), c(1, 1), c(1e-9, 1e9))
  expect_equal(fit$t, 5/3)
  expect_equal(unname(fit$b), 5/12)
})

test_that("nested calibration searches beyond the first stationary point", {
  run <- function(maxit) calibrate(
    demand = "logit_nests", shares = c(.1203, .1726, .3736, .1284),
    ownerPre = c("2", "3", "2", "2"), ownerPreUp = c("4", "2", "5", "1"),
    prices = rep(20, 4), pricesUp = rep(10, 4),
    marginsUp = c(.481, .600, .862, .102), margins = c(NA, NA, 3.376, NA)/20,
    nests = c("a", "a", "b", "b"), sigma = .606, constrain = "pair",
    control.slopes = list(maxit = maxit))
  # Independent interval search gives loss .06823754 here. A single
  # root search can stop at t=.1521785 with loss .334895.
  expect_equal(as.numeric(-1/run(1500)@model@down@slopes$alpha), .25661599,
               tolerance = 1e-6)
  expect_error(run(1L), "certify")
  expect_error(run(0L), "positive integer")
})
