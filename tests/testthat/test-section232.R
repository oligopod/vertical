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
