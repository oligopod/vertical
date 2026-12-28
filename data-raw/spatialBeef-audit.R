# Independent national reconstruction for vertical::spatialBeef.
# Moschini and Smith (2026), doi:10.1111/ajae.70003, Sections 4-5 and Tables S1-S5.
# Rscript data-raw/spatialBeef-audit.R [data/spatialBeef.rda] [--refit]
# Base R only. Solves the bid first-order conditions in the paper. No packaged
# cost increments enter the solver. They serve as an independent regression check.

beef_equilibrium <- function(x, alpha = x$alpha, base = x$cost, match_totals = FALSE) {
  plants <- x$plants
  counties <- x$counties
  J <- nrow(plants)
  N <- nrow(counties)
  xyz <- function(d) {
    y <- d$lat * pi / 180
    a <- d$lon * pi / 180
    cbind(cos(y) * cos(a), cos(y) * sin(a), sin(y))
  }
  distance <- 3958.76 * acos(tcrossprod(xyz(plants), xyz(counties)))
  cutoff <- 650
  if (match_totals) {
    # Sensitivity only. Match the link count and the Table 1 fringe total,
    # without claiming to identify the original links or plant capacities.
    fringe <- !plants$firm %in% c("JBS", "Tyson", "Cargill", "National")
    plants$daily[fringe] <- plants$daily[fringe] * 18415 / sum(plants$daily[fringe])
    cutoff <- mean(sort(distance)[34669:34670])
    stopifnot(sum(distance <= cutoff) == 34669L, abs(sum(plants$daily) - 106565) < 1e-6)
  }
  links <- which(distance <= cutoff, arr.ind = TRUE)
  j <- links[, 1]
  i <- links[, 2]
  miles <- distance[links]
  f <- match(plants$firm, unique(plants$firm))[j]
  group <- i + N * (f - 1L)
  owner <- match(group, unique(group))
  stopifnot(all(tabulate(i, N) > 0), all(tabulate(j, J) > 0),
            all(counties$sales > 0), is.finite(alpha), alpha > 0)
  # Links are ordered by county. Preserve the order of first occurrence
  # for the dense owner-county identifiers. Plant IDs need sorted sums.
  by_plant <- function(z) as.vector(rowsum(z, j))
  by_county <- function(z) as.vector(rowsum(z, i, reorder = FALSE))
  by_owner <- function(z) as.vector(rowsum(z, owner, reorder = FALSE))[owner]

  capacity <- 240 * plants$daily
  retained <- .99 - .00025 * pmin(miles, 100)
  freight <- .00040583 * miles / retained
  value <- x$wholesale - base - freight
  h <- 1 / (alpha * retained)
  # At fixed contracts, L is the firm's exposure to each spot bid through
  # all contract indices. Divide (6) by M * s / h. With z = county mean bid,
  # A = sum of share * markdown over this owner's local plants, the resulting
  # FOC is markdown - A - h - L * (h + bid - z) = 0.
  solve_bids <- function(contracts, L, increment) {
    available <- (counties$sales - by_county(contracts))[i]
    stopifnot(all(available > 0))
    bid <- value - increment[j] - 1.5 * h
    for (it in seq_len(500L)) {
      u <- bid / h
      v <- exp(u - max(u))
      share <- v / by_county(v)[i]
      spot <- available * share
      z <- by_county(share * bid)[i]
      markdown <- value - increment[j] - bid
      A <- by_owner(share * markdown)
      foc <- markdown - A - h - L * (h + bid - z)
      ratio <- by_plant(spot + contracts) / capacity
      target <- 2.1785 * pmax(0, ratio - 1)^1.5
      error <- max(abs(foc), abs(increment - target))
      if (error < 1e-10) break

      # Bid update at fixed marginal cost. For the simultaneous change in
      # costs, linearize logit quantities and solve a J by J Newton step.
      # Convergence is tested against the original FOCs and capacity rule.
      dp <- foc / (1 + L)
      dq <- spot * (dp / h - by_county(share * dp / h)[i])
      excess <- pmax(0, ratio + by_plant(dq) / capacity - 1)
      slope <- 1.5 * 2.1785 * sqrt(excess)
      scale <- 1 / (h * (1 + L))
      Q <- S <- matrix(0, J, N)
      Q[links] <- spot
      S[links] <- share * scale
      response <- (diag(by_plant(spot * scale)) - tcrossprod(Q, S)) / capacity
      dc <- solve(diag(J) + slope * response, 2.1785 * excess^1.5 - increment)
      increment <- increment + .85 * dc
      bid <- bid + .85 * (dp - dc[j] / (1 + L))
    }
    if (error >= 1e-10) stop("National bid or marginal cost residual exceeds tolerance")
    stopifnot(max(abs(by_county(share) - 1)) < 1e-12)
    list(spot = spot, share = share, bid = bid, markdown = markdown,
         increment = increment, error = error, iterations = it)
  }

  # Section 4.4 assigns contracts in proportion to purchases from the first
  # (no-contract) equilibrium. Recompute those assignments in each scenario.
  zero <- numeric(length(i))
  initial <- solve_bids(zero, zero, numeric(J))
  contracts <- initial$spot * x$contracts[counties$region[i]]
  available <- counties$sales - by_county(contracts)
  # A bid in Kansas, for example, enters the Kansas, five-area and US indices.
  region <- counties$region
  key <- c("South Plains", "Kansas", "Nebraska", "Colorado", "Western Cornbelt")
  areas <- list(region == key[1], region == key[2], region == key[3],
                region %in% key, rep(TRUE, N))
  index <- c(1L, 2L, 3L, 4L, 4L, 5L)[match(region, key, nomatch = 6L)]
  L <- zero
  for (k in seq_along(areas)) {
    volume <- rowsum(contracts * (index[i] == k), f)[f]
    L <- L + areas[[k]][i] * volume / sum(available[areas[[k]]])
  }
  fit <- solve_bids(contracts, L, initial$increment)
  prices <- vapply(areas, function(a) {
    weighted.mean(fit$bid, fit$spot * a[i])
  }, numeric(1))
  indexed <- prices[index[i]]
  purchases <- fit$spot + contracts
  stopifnot(max(abs(by_county(purchases) - counties$sales)) < 1e-6)

  # Compare nominal bids with Table 3 and distances with Table 4. The
  # weighting and treatment of indexed payments are not fully specified.
  summarize <- function(w) {
    avg <- function(a) weighted.mean(a, w)
    c(bid = 41.7 * avg(fit$bid), miles = avg(miles),
      markdown = 41.7 * avg(fit$markdown), capacity = 41.7 * avg(fit$increment[j]),
      freight = 41.7 * avg(freight))
  }
  diagnostics <- rbind(purchases = summarize(purchases), spot = summarize(fit$spot),
                       contracts = summarize(contracts),
                       county_equal = summarize(purchases / counties$sales[i]),
                       plant_equal = summarize(purchases / by_plant(purchases)[j]))
  paid <- 41.7 * sum(fit$spot * fit$bid + contracts * indexed) / sum(purchases)
  list(links = data.frame(plant = j, county = i, miles, retained, freight,
                          share = fit$share, bid = fit$bid, contracts, spot = fit$spot,
                          purchases, markdown = fit$markdown, indexed),
       costIncrement = setNames(fit$increment, plants$plant),
       diagnostics = diagnostics, paid = paid,
       max_residual = max(initial$error, fit$error),
       iterations = c(initial = initial$iterations, baseline = fit$iterations))
}

# Table 4 reports plant groups. Weight each link by total modeled purchases.
beef_groups <- function(x, fit) {
  l <- fit$links
  firms <- c("JBS", "Tyson", "Cargill", "National", "Other")
  group <- match(x$plants$firm[l$plant], firms, nomatch = 5L)
  w <- rowsum(l$purchases, group)
  avg <- function(z) as.vector(rowsum(l$purchases * z, group) / w)
  data.frame(row.names = firms, paper_miles = c(168, 138, 136, 150, 172),
             miles = avg(l$miles), paper_markdown = c(3.81, 4.58, 3.83, 3.78, 2.41),
             markdown = 41.7 * avg(l$markdown))
}

# Optional two-moment calibration. The markdown is held out. Use a secant
# update with residuals ordered as miles and dollars per live hundredweight.
beef_refit <- function(x) {
  theta <- c(alpha = x$alpha * .417, base = x$cost)
  target <- c(miles = 152, bid = 142.66)
  jac <- diag(c(-4, -41.7))
  for (k in seq_len(12L)) {
    fit <- beef_equilibrium(x, theta[1], theta[2])
    residual <- fit$diagnostics["purchases", names(target)] - target
    if (max(abs(residual)) < 1e-5) {
      return(list(parameters = theta, fit = fit))
    }
    if (k > 1L) {
      jac <- jac + tcrossprod(as.vector(residual - previous - jac %*% step), step) / sum(step^2)
    }
    step <- -solve(jac, residual)
    previous <- residual
    theta <- theta + step
  }
  stop("Two-moment calibration did not converge")
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  path <- setdiff(args, "--refit")
  if (!length(path)) {
    script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])
    path <- file.path(dirname(script), "..", "data", "spatialBeef.rda")
  }
  load(path)
  x <- spatialBeef
  fit <- beef_equilibrium(x)
  err <- max(abs(fit$costIncrement - x$costIncrement[names(fit$costIncrement)]))
  stopifnot(length(fit$costIncrement) == 43L, err < 1e-8,
            nrow(fit$links) == 34625L, fit$max_residual < 1e-9,
            max(abs(fit$diagnostics["purchases", 1:3] -
                    c(145.927961, 97.434413, 2.405547))) < 1e-5)
  print(fit$diagnostics)
  print(beef_groups(x, fit))
  cat(sprintf("Actual payments $%.4f/cwt, largest cost error %.3g, largest residual %.3g\n",
              fit$paid, err, fit$max_residual))
  if ("--refit" %in% args) {
    cat("Sensitivity matching Table 1 capacity and the eligible link count\n")
    print(beef_equilibrium(x, match_totals = TRUE)$diagnostics["purchases", ])
    cat("Alternative price sensitivity (56.28 x 0.417), with all other inputs fixed\n")
    print(beef_equilibrium(x, x$alpha * .417)$diagnostics["purchases", ])
    cat("Two-moment calibration\n")
    refit <- beef_refit(x)
    print(refit$parameters)
    print(refit$fit$diagnostics["purchases", ])
    print(beef_groups(x, refit$fit))
  }
}
