# Center separately within nests so even a nest with negligible aggregate
# share has well-defined conditional shares and derivatives.
.market_bertrand <- function(price, delta, alpha, size, outside, nest = NULL, sigma = NULL) {
  u <- delta - alpha * price
  n <- length(u)
  if (is.null(nest)) {
    inclusive <- u
  } else {
    group <- match(nest, unique(nest))
    first <- !duplicated(group)
    peak <- vapply(split(u, group), max, numeric(1), USE.NAMES = FALSE)
    weight <- exp((u - peak[group]) / sigma)
    mass <- rowsum(weight, group, reorder = FALSE)[, 1L]
    within <- weight / mass[group]
    inclusive <- peak + sigma[first] * log(mass)
  }
  if (outside) inclusive <- c(inclusive, 0)
  w <- exp(inclusive - max(inclusive))
  value <- max(inclusive) + log1p(sum(w[-which.max(inclusive)]))
  s <- w / sum(w)
  if (is.null(nest)) {
    s <- s[seq_len(n)]
    dq <- alpha * (size * s) * (matrix(s, n, n, byrow = TRUE) - diag(n))
  } else {
    s <- within * s[group]
    # d log(s_i) / d price_j has a within-nest component and a
    # market-wide component. Singleton nests collapse to flat Logit.
    correction <- outer(group, group, "==") *
      matrix(within * (1 / sigma - 1), n, n, byrow = TRUE)
    dq <- alpha * (size * s) * (matrix(s, n, n, byrow = TRUE) +
      correction - diag(1 / sigma, nrow = n))
  }
  list(q = size * s, dq = dq, surplus = size * value / alpha)
}

# At a fixed vector of rivals' sales, price clears the consumer market.
# sigma = 1 gives ordinary Logit. The outside good has utility zero.
.sc_inverse_final <- function(y, p, m, slopes = FALSE) {
  outside <- m$size - sum(y)
  if (any(y <= 0) || outside <= 0) stop("Cournot requires interior sales and outside share")
  nested <- m$demand == "logit_nests"
  sigma <- if (nested) p$sigma else rep(1, length(y))
  group <- if (nested) p$nest else seq_along(y)
  total <- if (nested) stats::ave(y, group, FUN = sum) else y
  price <- (p$delta - sigma * log(y / total) - log(total / outside)) / m$alpha
  if (!slopes) return(price)
  -(diag(sigma / y, length(y)) + outer(group, group, "==") *
      ((1 - sigma) / total) + 1 / outside) / m$alpha
}
