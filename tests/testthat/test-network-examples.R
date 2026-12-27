# Frozen independently from the linked package before removing the duplicate
# solver. See baseline/README.md. No fitted objects are loaded into the DAG.
example_network_fit <- function(a, profile = TRUE) {
  args <- a[intersect(names(a), names(formals(observed_network)))]
  if (is.null(args$labels)) args$labels <- paste0("Prod", seq_along(a$shares))
  net <- do.call(observed_network, args)
  net$spec$edges$id <- net$observations$edge <- args$labels
  net$observations$nests <- a$nests
  options <- a[intersect(names(a), c("variant", "chain_level", "sigma"))]
  options$control.slopes <- list(profile = profile)
  do.call(calibrate, c(list(net$spec, net$observations, constrain = net$constrain), options))
}

example_stages <- function(ref, fits) {
  results <- list()
  for (x in ref$tests) {
    fit <- fits[[x$j]]
    if (x$pre) {
      object <- fit
    } else {
      if (!is.null(x$proposal)) {
        if (x$policy) fit <- as_vertical_trade_fit(fit)
        steps <- lapply(x$proposal, function(args) do.call(counterfactual, args))
        result <- simulate(fit, Reduce(add_step, steps))
        path <- if (is(result, "CounterfactualPath")) result@results else list(result)
        k <- 0L
      }
      k <- k + 1L
      object <- path[[k]]
    }
    z <- chain_state(object)
    e <- z$chain$edges
    p <- z$chain$products
    d <- match(e$output, p$id)
    u <- match(e$input, p$id)
    actual <- list(prices = c(z$delivered, p$price[d]), shares = calcShares(object, x$pre),
      costs = p$cost[c(u, d)], margins = unlist(calcMargins(object, x$pre, level = TRUE)),
      weights = if (x$pre) z$kernel@up@bargpowerPre else z$kernel@up@bargpowerPost,
      q = z$flows, ps = z$product_profits[c(u, d)], shadow = unlist(z$policy$shadowPost))
    if (!x$pre) actual$cv <- CV(object)
    results[[length(results) + 1L]] <- actual
  }
  results
}

test_that("profiled calibration preserves price effects within 0.3 basis points of baseline", {
  ref <- readRDS(test_path("fixtures", "vertical-9011-examples.rds"))
  results <- example_stages(ref, lapply(ref$fits, example_network_fit))
  expect_length(results, 94L)
  baseline <- lapply(ref$fits, function(x) c(x$pricesUp, x$prices))
  for (i in seq_along(results)) {
    price <- as.numeric(results[[i]]$prices)
    expected <- as.numeric(ref$tests[[i]]$expected$prices)
    expect_identical(is.na(price), is.na(expected))
    expect_true(all(abs(price - expected) <= 3e-5 * abs(baseline[[ref$tests[[i]]$j]]) + 1e-8,
                    na.rm = TRUE), info = paste("stage", i))
  }
})

test_that("historical BB fits reproduce the original examples at every solved stage", {
  ref <- readRDS(test_path("fixtures", "vertical-9011-examples.rds"))
  expect_length(ref$tests, 94)
  expect_equal(sum(vapply(ref$tests, function(x) x$pre, logical(1))), 40)
  # The archived optimizer took different steps under OpenBLAS. Require a
  # single historical run to explain all six Tempur Sealy states together.
  openblas <- dget(test_path("fixtures", "tempur-sealy-openblas.R"))
  matches <- c(reference = TRUE, openblas = TRUE)
  # On ARM use R's internal matrix products for the two sensitive fits.
  # The reference was generated independently with vertical 0.3.1.9011.
  arm <- grepl("aarch64|arm64", R.version$arch, ignore.case = TRUE)
  if (arm) {
    arm_refs <- lapply(c("internal", "ubuntu", "windows"), function(tag)
      dget(test_path("fixtures", paste0("linked-arm-", tag, ".R"))))
    arm_matches <- rep(TRUE, length(arm_refs))
  }
  with_internal <- function(expr) {
    old <- options(matprod = "internal")
    on.exit(options(old))
    force(expr)
  }
  fits <- lapply(seq_along(ref$fits), function(i) {
    if (arm && i %in% c(7L, 9:11))
      with_internal(example_network_fit(ref$fits[[i]], profile = FALSE))
    else example_network_fit(ref$fits[[i]], profile = FALSE)
  })
  results <- example_stages(ref, fits)
  for (i in seq_along(results)) {
    x <- ref$tests[[i]]
    actual <- results[[i]]
    key <- paste(x$j, x$pre)
    data_case <- x$source %in% c("republicSantek", "tempurSealy")
    alternate <- if (!arm && x$source == "tempurSealy") openblas[[key]]
    for (name in names(x$expected)) {
      a <- as.numeric(actual[[name]])
      agrees <- function(b) {
        identical(is.na(a), is.na(b)) && all(abs(a - b) < 1e-6, na.rm = TRUE)
      }
      ok <- agrees(x$expected[[name]])
      if (arm && data_case) {
        # A single historical run must explain both cases in their entirety.
        arm_matches <- arm_matches & vapply(arm_refs, function(run)
          agrees(run[[key]][[name]]), logical(1))
        ok <- any(arm_matches)
      }
      if (!is.null(alternate)) {
        matches <- matches & c(ok, agrees(alternate[[name]]))
        ok <- any(matches)
      }
      expect_true(ok, info = paste(x$source, x$j, name))
    }
  }
})

test_that("graph fit updates and sequential reporting retain linked product labels", {
  ref <- readRDS(test_path("fixtures", "vertical-9011-examples.rds"))
  data <- ref$fits[[which(vapply(ref$fits, function(a) !is.null(a$nests), logical(1)))[1]]]
  fit <- example_network_fit(data)
  revised <- update(fit, sigma = .7)
  expect_equal(unname(getParms(revised)$sigma), c(.7, .7))
  proposal <- add_step(counterfactual(ownership = list(up = c(two = "U1")), label = "Merger"),
                       ownership = list(up = c(two = "X")), label = "Sale")
  result <- simulate(revised, proposal)
  expect_identical(ownership_table(revised, proposal), ownership_table(result))
  expect_equal(colnames(vertical_path_prices(result)), c("0", "Merger", "Sale"))
  expect_true(all(checkEquilibrium(result)$status == "pass"))
  expect_equal(nrow(summary(result)), 2)
  expect_equal(length(merger_type(result)), 2)
})
