test_that("product and labor diversion follow the two separate partitions", {
  cases <- laborNetworks$cases
  for (key in c("both", "labor_only", "product_only")) {
    j <- cases[[key]]$jobs
    before <- sc_labor(j, "J1")
    expect_equal(before$product_recapture + before$worker_loss, 0)
    j$owner[2] <- "F1"
    d <- laborNetworks$anchors$displacement[match(key, laborNetworks$anchors$case)]
    after <- sc_labor(j, "J1", d)
    expect_equal(after$product_recapture, if (key == "labor_only") 0 else
      j$margin[2] * j$product_share[2] / (1 - j$product_share[1]))
    expect_equal(after$worker_loss, if (key == "product_only") 0 else
      (1 - d) * j$wage[2] * j$labor_share[2] / (1 - j$labor_share[1]))
  }
})

test_that("fixed wages isolate product competition in the five layouts", {
  cases <- laborNetworks$cases
  expect_setequal(names(cases), c("both", "labor_only", "product_only",
                                  "asymmetric", "parties_single_home"))
  for (key in names(cases)) {
    x <- cases[[key]]
    j <- x$jobs
    net <- do.call(supply_chain, x[-1])
    flow <- chain_flows(net)
    expect_equal(unname(flow$flows), rep(1, nrow(j)))
    expect_equal(unname(flow$product_profits[j$id]), j$margin)
    fit <- specify_model(net)
    baseline <- unname(chain_state(fit)$prices)
    expect_equal(baseline, x$products$price[match(j$id, x$products$id)], tolerance = 1e-6)
    targets <- j$id[j$owner == "F2"]
    merger <- counterfactual(ownership = setNames(rep("F1", length(targets)), targets))
    post <- vertical::simulate(fit, merger)
    changed <- unname(chain_state(post)$prices)
    if (key == "labor_only") expect_equal(changed, baseline, tolerance = 1e-6)
    else expect_gt(changed[1], baseline[1])
  }
  coverage <- function(j) unname(vapply(split(j$labor_market, j$owner),
                                        function(z) length(unique(z)), integer(1)))
  expect_equal(coverage(cases$asymmetric$jobs), c(1, 2, 2, 2, 2))
  expect_equal(coverage(cases$parties_single_home$jobs), c(1, 1, 2, 2, 2))
  j <- cases$parties_single_home$jobs
  expect_false(j$labor_market[1] == j$labor_market[2])
})

test_that("a labor-only merger changes pay through worker alternatives", {
  x <- laborNetworks$cases$labor_only
  deal <- c(J2 = "F1")
  outside <- .88 * x$jobs$wage
  frozen <- sc_labor_bargain(x, deal, outside, update = FALSE)
  expect_equal(frozen$jobs$wage, x$jobs$wage, tolerance = 1e-8)
  expect_gt(frozen$gap, 0)
  post <- sc_labor_bargain(x, deal, outside)
  expect_lte(post$gap, 1e-10)
  # Independent joint solution of the paper's no-replacement equations.
  expect_equal(post$price[1], .999178024714022, tolerance = 1e-8)
  expect_equal(post$jobs$wage[1], .00796732483379542, tolerance = 1e-7)
  expect_gt(sc_labor(post$jobs, "J1")$worker_loss, 0)
  expect_error(sc_labor_bargain(x, deal, outside, maxit = 0), "converge")
  expect_error(sc_labor_bargain(x, deal, 1), "positive baseline")
  expect_error(sc_labor_bargain(x, c(bad = "F1"), outside), "job ID")
  x$markets$size[x$markets$id == "P1"] <- 2
  expect_error(sc_labor_bargain(x, deal, outside), "baseline output")
})
