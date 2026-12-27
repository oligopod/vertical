test_that("the generation link transmits a gas shock through the power bargain", {
  solve_case <- function(x, shock = character()) {
    i <- x$edges$id %in% shock
    x$edges$price[i] <- 1.1 * x$edges$price[i]
    z <- chain_state(specify_model(do.call(supply_chain, x), tol = 1e-11))
    c(power = z$delivered[["electricity"]] * paperEnergy$scale,
      paper = z$prices[["retail:paper"]], output = z$final[["paper"]])
  }
  for (key in names(paperEnergy$margins)) {
    x <- paperEnergy$linked[[key]]
    y <- paperEnergy$direct[[key]]
    expect_false("generation" %in% y$edges$id)
    expect_equal(solve_case(x), c(power = 70, paper = 4, output = 1), tolerance = 1e-8)
    expect_equal(solve_case(x), solve_case(y), tolerance = 1e-8)
    flow <- chain_flows(do.call(supply_chain, x))
    expect_equal(unname(flow$flows[c("direct", "electricity")]) * c(7.13, 70),
                 c(1291, 1234))
    expect_equal(solve_case(y, "generation"), solve_case(y))
    expect_gt(solve_case(x, "generation")[["power"]], 70)
    both <- c("generation", "direct")
    expect_equal(solve_case(y, both), solve_case(x, "direct"), tolerance = 1e-8)
    result <- solve_case(x, both)
    expect_gt(result[["paper"]], solve_case(y, both)[["paper"]])
    # With one paper product the retail FOC and bilateral split imply
    # the following margins, independently of the solver's residuals.
    unit <- result[["paper"]] - 2 - (1291 * 1.1 + 1234 * result[["power"]] / 70) / 2525
    expect_equal(unit, 1 / (2 - result[["output"]]), tolerance = 1e-7)
    m <- paperEnergy$margins[[key]]
    expect_equal(result[["power"]] - 70 * (1 - m) - .1 * .39 * 7.42 * 7.51,
                 m * 70 * unit, tolerance = 1e-7)
  }
})
