# At t = -1/alpha, retail residuals are a*t - m. Each pool minimizes
# ||y(t) - w*z(t)||^2 over bargaining odds w = (1-b)/b. Both y and z
# are affine. Minimize the cross product of residuals at two arguments
# too, for the interval bound below. A zero-exposure pool defaults to b=.5.
.vertical_profile_odds <- function(y, z, id, other_y = y, other_z = z) {
  xy <- rowsum(cbind((y * other_z + other_y * z) / 2, z * other_z), id)
  p <- xy[, 1L]
  q <- xy[, 2L]
  lo <- 1 / 99
  hi <- 99
  odds <- rep(1, length(p))
  pos <- q > 0
  odds[pos] <- pmin(hi, pmax(lo, p[pos] / q[pos]))
  # A concave or linear cross product takes its minimum at an endpoint.
  end <- !pos & (p != 0 | q != 0)
  odds[end] <- ifelse(2 * p[end] > (lo + hi) * q[end], hi, lo)
  odds
}

.vertical_profile <- function(a, m, y0, y1, z0, z1, id, limits, maxit = 1500L) {
  if (!is.numeric(maxit) || length(maxit) != 1L || !is.finite(maxit) ||
      maxit < 1 || maxit != floor(maxit))
    stop("control.slopes$maxit must be a positive integer")
  A <- sum(a^2)
  if (!is.finite(A) || A <= 0 || any(!is.finite(limits)) || any(limits <= 0))
    stop("Profile calibration requires informative retail margins and positive scale bounds")
  center <- sum(a * m) / A
  clip <- function(t) min(limits[2L], max(limits[1L], t))
  at <- function(t) {
    y <- y0 + t * y1
    z <- z0 + t * z1
    odds <- .vertical_profile_odds(y, z, id)
    w <- odds[id]
    r <- y - w * z
    retail <- a * t - m
    list(t = t, y = y, z = z, retail = retail, b = 1 / (1 + odds),
         loss = sum(r^2) + sum(retail^2), bargaining = sum(r^2),
         slope = sum(r * (y1 - w * z1)) + sum(retail * a))
  }
  # The retail loss alone rules out every t outside this interval.
  best <- at(clip(center))
  radius <- sqrt((best$t - center)^2 + best$bargaining / A)
  left <- at(clip(center - radius))
  right <- at(clip(center + radius))
  if (left$t == right$t) return(best)
  if (left$loss < best$loss) best <- left
  if (right$loss < best$loss) best <- right
  root <- function(l, h) {
    s <- stats::uniroot(function(t) at(t)$slope, c(l$t, h$t),
                        f.lower = l$slope, f.upper = h$slope,
                        tol = 1e-13 * l$t, check.conv = TRUE)$root
    at(s)
  }
  if (left$slope < 0 && right$slope > 0) {
    trial <- root(left, right)
    if (trial$loss < best$loss) best <- trial
  }
  # If z0 = 0, substituting v = t*w gives a convex least squares
  # problem with linear constraints t/99 <= v <= 99*t.
  if (all(z0 == 0)) return(best)

  # General case. The fixed-odds loss between l and h is a quadratic
  # in the Bernstein basis. Its three nonnegative basis functions let
  # us lower-bound it by minimizing each coefficient independently.
  lower <- function(l, h) {
    w <- .vertical_profile_odds(l$y, l$z, id, h$y, h$z)[id]
    cross <- sum((l$y - w * l$z) * (h$y - w * h$z)) + sum(l$retail * h$retail)
    if (cross >= min(l$loss, h$loss)) return(min(l$loss, h$loss))
    s <- (l$loss - cross) / (l$loss - cross + h$loss - cross)
    max(0, (1 - s)^2 * l$loss + 2 * s * (1 - s) * cross + s^2 * h$loss)
  }
  gap <- 1e-13 * max(sum(m^2), A * best$t^2, .Machine$double.xmin)
  stack <- list(list(left, right))
  splits <- 0L
  while (length(stack)) {
    n <- length(stack)
    l <- stack[[n]][[1L]]
    h <- stack[[n]][[2L]]
    stack[[n]] <- NULL
    if (lower(l, h) >= best$loss - gap) next
    mid <- at((l$t + h$t) / 2)
    if (splits >= maxit || mid$t <= l$t || mid$t >= h$t)
      stop("Could not certify profiled calibration. Check data or increase control.slopes$maxit.")
    splits <- splits + 1L
    if (mid$loss < best$loss) best <- mid
    if (l$slope < 0 && h$slope > 0 && (best$t <= l$t || best$t >= h$t)) {
      trial <- root(l, h)
      if (trial$loss < best$loss) best <- trial
    }
    stack[[n]] <- list(l, mid)
    stack[[n + 1L]] <- list(mid, h)
  }
  best
}
