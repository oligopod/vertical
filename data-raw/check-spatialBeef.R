# From the repository root, run Rscript data-raw/check-spatialBeef.R.
# Independent checks on the national reconstruction. Requires only base R.
source("data-raw/spatialBeef-audit.R")
load("data/spatialBeef.rda")
x <- spatialBeef
fit <- beef_equilibrium(x)
z <- fit$links
p <- x$plants
d <- x$counties
cwt <- 41.7
stopifnot(nrow(z) == 34625L,
          max(abs(fit$costIncrement[p$plant] - x$costIncrement[p$plant])) < 1e-7,
          max(abs(rowsum(z$purchases, z$county)[, 1] - d$sales)) < 1e-6,
          max(abs(rowsum(z$share, z$county)[, 1] - 1)) < 1e-10,
          all(z$spot >= 0), all(z$contracts >= 0))
mean_bid <- function(v) weighted.mean(v, z$purchases)
stopifnot(abs(mean_bid(z$miles) - 97.43441) < 1e-4,
          abs(cwt * mean_bid(z$bid) - 145.92796) < 1e-4,
          abs(cwt * mean_bid(z$markdown) - 2.40555) < 1e-4)

# Recompute profit changes from equations (2)-(5) instead of differentiating
# the solver residual. Change one bid, with all rivals' bids and precommitted
# quantities fixed. Integrate the processing cost curve above capacity.
q <- rowsum(z$purchases, z$plant)[, 1]
K <- 240 * p$daily
extra <- function(q, K) (2.1785 / 2.5) * K * pmax(q / K - 1, 0)^2.5
region <- d$region[z$county]
local <- c("South Plains", "Kansas", "Nebraska")
five <- c(local, "Colorado", "Western Cornbelt")
index <- ifelse(region %in% local, region, ifelse(region %in% five, "five", "US"))
members <- c(setNames(lapply(local, function(r) region == r), local),
             list(five = region %in% five, US = rep(TRUE, nrow(z))))
denom <- vapply(members, function(in_area) sum(z$spot[in_area]), numeric(1))
quote <- vapply(members, function(a) weighted.mean(z$bid[a], z$spot[a]), numeric(1))
stopifnot(max(abs(z$indexed - quote[index])) < 1e-8)
check_bid <- function(row) {
  rows <- which(z$county == z$county[row])
  j <- z$plant[rows]
  own <- p$firm == p$firm[z$plant[row]]
  here <- own[j]
  M <- sum(z$spot[rows])
  original <- z$bid[rows]
  old <- z$spot[rows]
  haul <- 0.00040583 * z$miles[rows] / z$retained[rows]
  # Only the indices covering this county change. Contracts settled on
  # each index may belong to the same owner in many other counties.
  exposure <- vapply(names(members), function(key) {
    if (!members[[key]][row]) return(0)
    sum(z$contracts[own[z$plant] & index == key]) / denom[key]
  }, numeric(1))
  profit_change <- function(step) {
    bid <- original + step * (rows == row)
    v <- x$alpha * bid * z$retained[rows]
    weight <- exp(v - max(v))
    new <- M * weight / sum(weight)
    delta <- new - old
    unit <- x$wholesale - x$cost - haul
    change <- delta * unit - (new * bid - old * original) -
      (extra(q[j] + delta, K[j]) - extra(q[j], K[j]))
    sum(change[here]) - sum(exposure) * sum(new * bid - old * original)
  }
  h <- 1e-6
  up <- profit_change(h)
  down <- profit_change(-h)
  c(gradient = (up - down) / (2 * h * M), curvature = (up + down) / (h^2 * M))
}
# Include all 43 plants and each of the ten contracting regions.
largest <- function(id) vapply(split(seq_len(nrow(z)), id),
  function(rows) rows[which.max(z$spot[rows])], integer(1))
probe <- unique(c(largest(z$plant), largest(region)))
deriv <- vapply(probe, check_bid, numeric(2))
cat("Bids checked:", length(probe), "  Max absolute profit slope per spot head:",
    max(abs(deriv[1, ])), "\n")
stopifnot(max(abs(deriv[1, ])) < 1e-6, all(deriv[2, ] < 0))

# Eq. (7) and the capacity effect in section 5.1. Use common weights for
# nominal bids, markdowns, capacity costs and freight. This identity
# need not hold for a mixture of spot bids and contract payments.
total <- cwt * (x$wholesale - x$cost)
components <- z$bid + z$markdown + fit$costIncrement[z$plant] + z$freight
stopifnot(max(abs(cwt * components - total)) < 1e-8)
required <- total - 142.66 - 3.69 - 1.16
max_freight <- cwt * .00040583 * 152 / .965
cat("Published moments under common weights, dollars per live cwt\n")
print(c(required_freight = required, max_freight = max_freight,
        minimum_gap = required - max_freight,
        minimum_miles = .965 * required / (cwt * .00040583)))
# Independent-plant markdown bounds. The largest retention is .99.
# Neither alternative alpha can reach Table 3's Iowa spatial markdown.
floor_ia <- cwt / (.99 * c(refit = 22.32, yield_scaled = x$alpha * .417))
print(floor_ia)
stopifnot(required - max_freight > .61, all(floor_ia > 1.765))
