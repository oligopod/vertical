# Worked example for the Section 232 article. Rates are statutory
# fractions of producer prices. Each ratio is new / observed, including duty
# in buyer prices. No published results enter the equilibrium calculation.
# USITC, Publication 5405, companion release, 232 model/232model_YEAR.nb,
# sections 1-6. See ?trade::section232Industries for data definitions.

.section232_data <- function(year) {
  if (!requireNamespace("trade", quietly = TRUE) ||
      package_version(getNamespaceVersion("trade")) < "0.9.1.9013") {
    stop("Install trade 0.9.1.9013 or later for the Section 232 industry data.")
  }
  x <- trade::section232Industries
  x <- x[x$Year == year, ]
  stopifnot(nrow(x) == 33L, !anyDuplicated(x$industry), !anyNA(x))

  # Rows are steel and aluminum. Columns are domestic, covered, uncovered.
  coverage <- rbind(c(.4514, .5094, .3245, .3149),
                    c(.5413, .5728, .3690, .3099))[, year - 2017]
  domestic <- cbind(x$steel_dom, x$alum_dom)
  imports <- cbind(x$steel_imp, x$alum_imp)
  list(x = x, coverage = coverage, domestic = domestic, imports = imports)
}

section232_network <- function(year = 2018, steel = .25, aluminum = .10,
                               demand = c("linked", "fixed_spending", "fixed_output")) {
  substitution <- c(1.493, 6.046)
  demand <- match.arg(demand)
  scalar <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  stopifnot(scalar(year), year %in% 2018:2021,
            scalar(steel), steel >= 0, scalar(aluminum), aluminum >= 0)
  data <- .section232_data(year)
  x <- data$x
  coverage <- data$coverage
  domestic <- data$domestic
  imports <- data$imports
  elasticity <- rbind(c(2.5, 15, 15), c(4, 20, 20))
  tariff_ratio <- cbind(1, (1 + c(steel, aluminum)) / c(1.25, 1.10), 1)
  total <- domestic + imports
  # The notebooks use buyer expenditures. Covered quantities start at
  # covered spending divided by 1 + duty. The constant divisor cancels
  # in each source's quantity ratio, so spending weights suffice here.
  value <- lapply(1:2, function(m) {
    cbind(domestic[, m], imports[, m] * coverage[m],
          imports[, m] * (1 - coverage[m]))
  })
  share <- lapply(value, function(v) {
    spending <- rowSums(v)
    spending[spending == 0] <- 1
    v / spending
  })

  # The notebooks calibrate metal purchases against downstream domestic
  # sales. Gross output divides both sides of their cost-share equations.
  sales <- x$output - x$exports
  home <- sales / (sales + x$imports)
  stopifnot(all(sales > 0), all(rowSums(total) < sales))

  evaluate <- function(log_price, report = FALSE) {
    seller <- exp(matrix(log_price, 2, 3))
    buyer <- seller * tariff_ratio
    # CES unit cost of each metal composite, relative to baseline.
    index <- vapply(1:2, function(m) {
      power <- 1 - substitution[m]
      cost <- drop(share[[m]] %*% buyer[m, ]^power)
      cost[total[, m] == 0] <- 1
      cost^(1 / power)
    }, numeric(nrow(x)))

    # Fixed proportions across metal composites and other inputs. Domestic
    # sales respond to unit costs through CES competition with final imports.
    cost <- 1 + rowSums(total * (index - 1)) / sales
    output <- cost^(-x$elasticity) / (home * cost^(1 - x$elasticity) + 1 - home)
    use <- switch(demand, linked = cbind(output, output),
                  fixed_spending = 1 / index, fixed_output = index * 0 + 1)
    orders <- t(vapply(1:2, function(m) {
      relative <- outer(index[, m], buyer[m, ], "/")
      ratio <- use[, m] * relative^substitution[m]
      colSums(value[[m]] * ratio) / colSums(value[[m]])
    }, numeric(3)))
    supplied <- seller^elasticity
    gap <- log(orders) - log(supplied)
    if (!report) return(c(gap))
    if (any(!is.finite(gap)) || max(abs(gap)) > 1e-9)
      stop("The six source markets did not clear")
    data.frame(metal = rep(c("Steel", "Aluminum"), 3),
               source = rep(c("Domestic", "Covered", "Uncovered"), each = 2),
               seller = c(seller), buyer = c(buyer), quantity = c(supplied),
               spending = rep(colSums(total * use * index) / colSums(total), 3),
               initial_share = unlist(lapply(1:3, function(j)
                 vapply(value, function(v) sum(v[, j]) / sum(v), numeric(1)))))
  }
  fit <- nleqslv::nleqslv(numeric(6), evaluate, method = "Newton",
                           control = list(ftol = 1e-12, xtol = 1e-12))
  evaluate(fit$x, report = TRUE)
}

# Alternative conduct, using the general vertical graph. Each source and
# downstream variety represents many small sellers. Starting net prices are
# one. Set unit costs to one minus the CES margin, after paying for inputs.
section232_moncom <- function(year = 2018) {
  stopifnot(is.numeric(year), length(year) == 1L, year %in% 2018:2021)
  data <- .section232_data(year)
  x <- data$x
  sales <- x$output - x$exports
  metal <- c("steel", "aluminum")
  sigma <- c(1.493, 6.046)
  duty <- c(.25, .10)
  sectors <- paste0("sector", x$industry)
  home <- paste0("home", x$industry)
  foreign <- paste0("foreign", x$industry)
  markets <- data.frame(id = c(metal, sectors), supply = "moncom",
    size = c(NA, NA, sales + x$imports), alpha = c(NA, NA, x$elasticity),
    demand = c(NA, NA, rep("ces", nrow(x))), outside = FALSE)

  # At equal final prices, CES expenditure weights recover sales shares.
  total <- data$domestic + data$imports
  base_cost <- 1 - 1 / x$elasticity
  products <- data.frame(id = home, market = sectors, owner = home,
    price = 1, delta = log(sales), cost = base_cost - rowSums(total) / sales)
  imported <- x$imports > 0
  products <- rbind(products, data.frame(id = foreign[imported],
    market = sectors[imported], owner = foreign[imported], price = 1,
    delta = log(x$imports[imported]), cost = base_cost[imported]))
  groups <- links <- list()
  for (m in 1:2) {
    ids <- paste(metal[m], c("domestic", "covered", "uncovered"), sep = "_")
    products <- rbind(products, data.frame(id = ids, market = metal[m],
      owner = ids, price = NA_real_, delta = NA_real_, cost = 1 - 1 / sigma[m]))
    users <- total[, m] > 0
    groups[[m]] <- data.frame(product = home[users], category = metal[m],
      requirement = total[users, m] / sales[users], model = "ces", elasticity = sigma[m])
    spending <- cbind(data$domestic[, m], data$imports[, m] * data$coverage[m],
                      data$imports[, m] * (1 - data$coverage[m]))
    cells <- which(spending > 0, arr.ind = TRUE)
    i <- cells[, 1]
    j <- cells[, 2]
    wedge <- duty[m] * (j == 2)
    # These weights normalize each baseline CES cost index to one.
    links[[m]] <- data.frame(id = paste(ids[j], home[i], sep = "_"),
      input = ids[j], output = home[i], category = metal[m], control = ids[j],
      price = 1, tariff = wedge / (1 + wedge),
      weight = spending[cells] / total[i, m] * (1 + wedge)^(sigma[m] - 1))
  }
  graph <- vertical::supply_chain(markets, products, do.call(rbind, groups),
                                  do.call(rbind, links))
  vertical::specify_model(graph)
}
