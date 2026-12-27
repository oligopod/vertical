test_that("joint shop prices account for upstream profits without pooling other decisions", {
  skip_if_not_installed("coordination", "0.1.1.9007")
  m <- data.frame(id = c("s", "d", "r"), size = c(NA, 100, 60), alpha = c(NA, 1, 1))
  p <- data.frame(id = c("u", "v", "x", "y", "z", "t", "w"),
                  market = c("s", "s", "d", "d", "d", "r", "r"),
                  owner = c("A", "V", "A", "B", "C", "A", "W"),
                  delta = c(NA, NA, rep(3, 5)), cost = c(.4, .45, rep(1, 5)),
                  price = c(NA, NA, rep(2.5, 5)))
  g <- data.frame(product = "z", category = "part", model = "ces", elasticity = 5)
  e <- data.frame(id = c("uz", "vz"), input = c("u", "v"), output = "z",
                  category = "part", weight = 1, price = .9)
  models <- list(d = coordination::coalition_spec("logit", c("x", "y")))
  check_gradient <- function(net, owners) {
    game <- .sc_game(net)
    z <- game$start
    expect_length(z, length(owners))
    slope <- vapply(seq_along(z), function(i) {
      h <- numeric(length(z))
      h[i] <- 1e-5
      value <- function(x) sum(game$account(x, full = FALSE)$profits[owners[[i]]])
      (value(z + h) - value(z - h)) / 2e-5
    }, numeric(1))
    expect_equal(unname(game$account()$gradient), slope, tolerance = 1e-7)
  }
  # A sells an input to rival C and sells t in a separate market.
  owners <- list(c("A", "B"), c("A", "B"), "C", "A", "W", "A", "V")
  for (circular in c(TRUE, FALSE)) {
    net <- supply_chain(m, p, g, e, models = models, circular = circular)
    check_gradient(net, owners)
    # Even with x inactive, the price of y affects A's input sales to C.
    inactive <- supply_chain(m, transform(p, active = id != "x"), g, e,
                             models = models, circular = circular)
    check_gradient(inactive, owners[-1L])
  }
  fit <- specify_model(net)
  path <- simulate(fit, counterfactual(costs = c(u = .01)) |>
                     add_step(counterfactual(costs = c(z = .01))))
  post <- chain_state(path)$chain
  expect_identical(post$models, models)
  expect_identical(post$products$owner, p$owner)
  expect_error(supply_chain(m, transform(p, owner = replace(owner, 5, "B")), g, e,
                            models = models), "every product")
  solved <- chain_state(fit)$chain
  solved$products$cost[] <- 0
  recovered <- calibrate_model(solved, recover = p$id)
  expect_equal(chain_state(recovered)$chain$products$cost, p$cost, tolerance = 1e-6)
})
