source(system.file("examples", "section232.R", package = "vertical",
                   mustWork = TRUE), local = TRUE)

skip_if_not_installed("trade", minimum_version = "0.9.1.9013")

test_that("both Section 232 models use the industry rows in notebook order", {
  x <- trade::section232Industries
  for (year in 2018:2021) {
    expect_identical(.section232_data(year)$x, x[x$Year == year, ])
  }
})

test_that("Section 232 reconstructs all four joint duty removals", {
  # USITC 232model_YEAR.nb, section 6, FindRoot output. Steel then aluminum
  # within each source. Prices at or above one have five decimal places.
  reference <- rbind(
    c(.991952, .989887, 1.01830, 1.01817, .997939, .995896),
    c(.991353, .989146, 1.01813, 1.01787, .997767, .995601),
    c(.994848, .993311, 1.01906, 1.01960, .998678, .997291),
    c(.992512, .992983, 1.01844, 1.01947, .998077, .997160))
  for (year in 2018:2021) {
    same <- section232_network(year)
    expect_equal(as.matrix(same[3:6]), matrix(1, 6, 4), ignore_attr = TRUE)
    r <- section232_network(year, 0, 0)
    expect_lt(max(abs(r$seller - reference[year - 2017, ])), 5.1e-6)
    expect_equal(r$buyer / r$seller, c(1, 1, 1/1.25, 1/1.10, 1, 1))
    expect_equal(r$quantity, r$seller^c(2.5, 4, 15, 20, 15, 20))
    for (m in unique(r$metal)) {
      x <- r[r$metal == m, ]
      expect_equal(sum(x$initial_share), 1)
      expect_equal(sum(x$initial_share * x$buyer * x$quantity),
                   x$spending[1], tolerance = 1e-9)
    }
  }
})

test_that("Section 232 distinguishes spending, output and substitution", {
  fixed <- section232_network(steel = 0, demand = "fixed_spending")
  linked <- section232_network(steel = 0)
  volume <- section232_network(steel = 0, demand = "fixed_output")
  expect_equal(fixed$spending, rep(1, 6))
  expect_lt(volume$quantity[1], linked$quantity[1])
  expect_lt(linked$quantity[1], fixed$quantity[1])
  expect_gt(linked$quantity[2], 1)
  expect_equal(fixed$quantity[2], 1)
  cut <- section232_network(steel = .10)
  expect_equal(round(100 * (cut$quantity[c(1, 3)] - 1), 2), c(-1.20, 16.78))
  expect_error(section232_network(year = 2017))
  expect_error(section232_network(steel = NA_real_))
  expect_error(section232_network(aluminum = c(0, .1)))
  expect_error(section232_network(steel = Inf))
})

test_that("Section 232 moncom passes the steel duty cut through to all buyers", {
  # The guide's 25% to 10% experiment. These are model predictions, separate
  # from the USITC estimates of removing each duty entirely.
  ids <- c("steel_domestic", "steel_covered", "steel_uncovered")
  expected <- rbind(
    "2018" = c(-1.48, 19.10, -1.60),
    "2019" = c(-1.57, 18.96, -1.71),
    "2020" = c(-0.92, 19.82, -1.00),
    "2021" = c(-1.39, 19.21, -1.50))
  for (year in 2018:2021) {
    fit <- section232_moncom(year)
    before <- chain_state(fit)
    x <- subset(trade::section232Industries, Year == year)
    home <- paste0("home", x$industry)
    expect_lt(max(abs(before$prices - 1)), 1e-8)
    expect_equal(unname(before$quantities[home]), x$output - x$exports)

    links <- before$chain$edges
    covered <- links$id[links$input == "steel_covered"]
    expect_length(covered, sum(x$steel_imp > 0))
    rates <- setNames(rep(.10 / 1.10, length(covered)), covered)
    after <- chain_state(simulate(fit, counterfactual(tariff = rates)))
    expect_lt(max(abs(after$residual)), 1e-7)
    expect_lt(max(abs(after$prices[paste0("posted:", ids)] - 1)), 1e-8)
    delivered <- before$delivered
    expect_lt(max(abs(delivered[covered] - 1.25)), 1e-8)
    delivered[covered] <- 1.10
    expect_equal(after$delivered, delivered, tolerance = 1e-8)

    # All industries have the same covered share of steel imports. Their
    # common CES change in relative import quantities survives aggregation.
    ratio <- after$quantities[ids] / before$quantities[ids]
    expect_equal(unname(ratio["steel_covered"] / ratio["steel_uncovered"]),
                 (1.10 / 1.25)^(-1.493), tolerance = 1e-8)
    expect_equal(round(100 * unname(ratio - 1), 2), expected[as.character(year), ])
  }
})
