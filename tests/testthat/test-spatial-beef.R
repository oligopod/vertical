test_that("spatialBeef reconstructs the national procurement network", {
  x <- spatialBeef
  p <- x$plants
  d <- x$counties
  expect_equal(c(nrow(p), length(unique(p$firm)), sum(p$daily)), c(43, 22, 106334.5))
  expect_identical(names(x$costIncrement), p$plant)
  expect_equal(anyDuplicated(p$plant), 0)
  expect_equal(anyDuplicated(d$id), 0)
  expect_true(all(grepl("^[0-9]{5}$", d$id)))
  expect_equal(c(nrow(d), length(unique(d$state)), sum(d$imputed), sum(d$sales)),
               c(1993, 39, 572, 24446825))
  expect_setequal(unique(d$region), names(x$contracts))
  expect_true(all(x$contracts > 0 & x$contracts < 1))
  expect_equal(x$contracts[[d$region[match("31123", d$id)]]], 2899022 / 4654975)
  xyz <- function(a) {
    y <- a$lat * pi / 180
    z <- a$lon * pi / 180
    cbind(cos(y) * cos(z), cos(y) * sin(z), sin(y))
  }
  miles <- 3958.76 * acos(tcrossprod(xyz(p), xyz(d)))
  expect_equal(sum(miles <= 650), 34625)
  expect_equal(sum(apply(miles, 2, min) >= 100), 1336)

  # Check the no-contract ownership comparison against the external
  # fixed-cost bid equations in Morrill County, dollars per live cwt.
  dist <- miles[, match("31123", d$id)]
  i <- which(dist <= 650)
  expect_length(i, 26)
  expect_true(min(dist[i]) >= 100)
  r <- .965
  value <- x$wholesale - x$cost - x$costIncrement[p$plant[i]] -
    .00040583 * dist[i] / r
  markets <- data.frame(id = "cattle", size = 1, alpha = x$alpha, outside = FALSE)
  products <- data.frame(id = p$plant[i], market = "cattle", owner = p$firm[i],
                         cost = 5 - r * value, price = 5 - r * value + .025,
                         delta = 0, row.names = NULL)
  fit <- specify_model(supply_chain(markets, products))
  apart <- simulate(fit, counterfactual(ownership = setNames(products$id, products$id)))
  bid <- function(z) {
    41.7 * (5 - chain_state(z)$prices[paste0("retail:", products$id)]) / r
  }
  expect_equal(unname(bid(fit)[1]), 141.5441, tolerance = 1e-6)
  expect_equal(unname(bid(apart)[1]), 142.3950, tolerance = 1e-6)
  s <- chain_state(apart)$final[products$id]
  expect_equal(unname(value - bid(apart) / 41.7),
               unname(1 / (x$alpha * r * (1 - s))), tolerance = 1e-6)
})
