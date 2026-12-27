# Partial disagreement terms at supplied trial values. Keep both market
# assignments fixed when changing the establishment ownership map.
sc_labor <- function(jobs, focal, displacement = 0) {
  jobs <- .sc_graph_table(jobs, list(id = "", owner = "", labor_market = "",
                                     product_market = "", labor_share = NA_real_,
                                     product_share = NA_real_, wage = NA_real_,
                                     margin = NA_real_), "establishment")
  if (!is.character(focal) || length(focal) != 1L || !focal %in% jobs$id)
    stop("Supply one known focal establishment ID.")
  if (!is.numeric(displacement) || length(displacement) != 1L ||
      !is.finite(displacement) || displacement < 0 || displacement > 1)
    stop("Displacement must be a probability.")
  if (anyNA(jobs) || any(jobs$wage < 0))
    stop("Supply finite margins, nonnegative wages and complete shares.")
  i <- match(focal, jobs$id)
  diversion <- function(share, market) {
    if (any(share < 0) || share[i] >= 1 ||
        any(vapply(split(share, market), sum, numeric(1)) > 1 + 1e-12))
      stop("Invalid market shares or undefined focal diversion.")
    # Remove only the focal share from the denominator, even when
    # additional jobs are unavailable because of common ownership.
    ifelse(market == market[i] & seq_along(share) != i, share / (1 - share[i]), 0)
  }
  product <- diversion(jobs$product_share, jobs$product_market) * jobs$margin
  worker <- (1 - displacement) * diversion(jobs$labor_share, jobs$labor_market) * jobs$wage
  same <- jobs$owner == jobs$owner[i]
  list(product_recapture = sum(product[same]), worker_loss = sum(worker[same]),
       worker_alternatives = sum(worker[!same]))
}

# A separate supplier for each job keeps worker diversion distinct from
# recapture of sales by the employer's other products.
sc_labor_bargain <- function(x, ownership, outside_wage, update = TRUE,
                             tol = 1e-10, maxit = 100L) {
  j <- x$jobs
  n <- nrow(j)
  if (!is.data.frame(j) || !n || anyDuplicated(j$id) ||
      nrow(x$edges) != n || !setequal(j$id, x$edges$output) ||
      nrow(x$categories) != n || any(x$categories$requirement != 1))
    stop("Supply a laborNetworks case with one unit labor contract per job.")
  if (!is.character(ownership) || !length(ownership) || is.null(names(ownership)) ||
      anyDuplicated(names(ownership)) || !all(names(ownership) %in% j$id) ||
      anyNA(ownership) || any(!nzchar(ownership)))
    stop("Name each new owner by a unique job ID.")
  if (!is.numeric(outside_wage) || !is.null(dim(outside_wage)) ||
      !length(outside_wage) %in% c(1L, n) ||
      any(!is.finite(outside_wage)) || any(outside_wage < 0))
    stop("Supply one nonnegative outside wage or one per job in row order.")
  if (!is.logical(update) || length(update) != 1L || is.na(update) ||
      !is.numeric(tol) || length(tol) != 1L || !is.finite(tol) || tol <= 0 ||
      !is.numeric(maxit) || length(maxit) != 1L || !is.finite(maxit) ||
      maxit < 0 || maxit != floor(maxit))
    stop("Use a logical update flag, positive tolerance and nonnegative integer maxit.")

  x$jobs <- NULL
  x$edges <- x$edges[match(j$id, x$edges$output), ]
  q <- x$products[match(j$id, x$products$id), ]
  inp <- x$products[match(j$labor_market, x$products$id), ]
  own <- j$owner
  own[match(names(ownership), j$id)] <- unname(ownership)
  inp$id <- inp$owner <- paste0("worker_", j$id)
  if (!identical(q$owner, j$owner) || !identical(q$market, j$product_market) ||
      !identical(x$edges$input, j$labor_market) || anyNA(inp$market) ||
      any(inp$id %in% c(j$id, j$owner, own)) ||
      !isTRUE(all.equal(q$price - q$cost - j$wage, j$margin)))
    stop("Inconsistent job, owner, market or margin data.")

  baseline <- chain_flows(do.call(supply_chain, x))
  size <- x$markets$size[match(j$product_market, x$markets$id)]
  if (!isTRUE(all.equal(unname(baseline$final[j$id]), rep(1, n))) ||
      !isTRUE(all.equal(j$product_share, 1 / size)))
    stop("Expected one unit of baseline output per job and matching product shares.")

  # Keep the initial outside mass fixed, including after output changes.
  outside <- 1 - stats::ave(j$labor_share, j$labor_market, FUN = sum)
  fallback <- function(jobs) {
    inside <- vapply(jobs$id, function(id) sc_labor(jobs, id)$worker_alternatives,
                     numeric(1), USE.NAMES = FALSE)
    inside + outside * unname(outside_wage) / (1 - jobs$labor_share)
  }
  b <- fallback(j)
  gain <- j$margin - vapply(j$id, function(id) sc_labor(j, id)$product_recapture,
                            numeric(1), USE.NAMES = FALSE)
  if (any(gain <= 0 | j$wage <= b))
    stop("Both parties need positive baseline gains from each contract.")
  power <- gain / (gain + j$wage - b)
  x$edges$input <- inp$id
  x$edges$power <- power
  x$edges$conduct <- "bargain"
  x$edges$price <- j$wage
  q$owner <- own
  post <- j
  post$owner <- own
  k <- 0L
  repeat {
    inp$cost <- b
    x$products <- rbind(inp, q)
    fit <- specify_model(do.call(supply_chain, x), tol = min(1e-11, tol))
    z <- chain_state(fit)
    price <- unname(z$prices[paste0("retail:", j$id)])
    post$wage <- unname(z$delivered[x$edges$id])
    post$margin <- price - post$wage - q$cost
    units <- unname(z$final[j$id])
    post$labor_share <- j$labor_share * units
    post$product_share <- j$product_share * units
    next_b <- fallback(post)
    gap <- max(abs(next_b - b))
    if (!update || gap <= tol) break
    if (k >= maxit) stop("Worker alternatives did not converge within maxit updates.")
    b <- next_b
    q$price <- price
    x$edges$price <- post$wage
    k <- k + 1L
  }
  list(jobs = post, price = price, power = power, fallback = b,
       fit = fit, updates = k, gap = gap)
}
