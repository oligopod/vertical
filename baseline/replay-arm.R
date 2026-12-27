# Generate only from the pre-consolidation installation documented in README.
library(vertical)
stopifnot(grepl("aarch64|arm64|x86_64", R.version$arch),
          packageVersion("vertical") == "0.3.1.9011",
          packageVersion("antitrust") == "1.0.1.9019")
ref <- readRDS("tests/testthat/fixtures/vertical-9011-examples.rds")
out <- list()
for (x in ref$tests) {
  if (!x$source %in% c("republicSantek", "tempurSealy")) next
  if (x$pre) {
    old <- options(matprod = "internal")
    fit <- do.call(calibrate, ref$fits[[x$j]])
    options(old)
    s <- fit@model
  } else {
    stopifnot(length(x$proposal) == 1L)
    s <- simulate(fit, do.call(counterfactual, x$proposal[[1L]]))
  }
  values <- list(prices = unlist(calcPrices(s, x$pre)), shares = calcShares(s, x$pre),
                 costs = unlist(calcMC(s, x$pre)),
                 margins = unlist(calcMargins(s, x$pre, level = TRUE)),
                 weights = if (x$pre) s@up@bargpowerPre else s@up@bargpowerPost)
  out[[paste(x$j, x$pre)]] <- lapply(values, as.numeric)
}
dput(out, control = c("keepNA", "keepInteger", "niceNames", "showAttributes", "digits17"))
