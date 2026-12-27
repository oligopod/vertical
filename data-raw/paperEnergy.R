# Run from the package root. See ?paperEnergy for the EIA sources.
paperEnergy <- local({
  # Million dollars per year, dollars per Mcf and dollars per MWh.
  bills <- c(gas = 1291, power = 1234)
  quotes <- c(generation = 7.51, direct = 7.13, electricity = 70)
  scale <- sum(bills)
  # Bcf per TWh, Bcf per year's output and TWh per year's output.
  req <- c(.39 * 7.42, bills[["gas"]] / quotes[["direct"]],
           bills[["power"]] / quotes[["electricity"]])
  id <- c("gas", "power", "paper")
  markets <- data.frame(id, size = c(NA, NA, 2), alpha = c(NA, NA, 2))
  categories <- data.frame(product = c("power", "paper", "paper"),
                           category = c("gas", "gas", "power"),
                           requirement = req, model = "ces", elasticity = 2)
  make <- function(margin, linked) {
    # Hold baseline power costs fixed when removing gas from generation.
    gas <- if (linked) req[1] * quotes[["generation"]] else 0
    cost <- (quotes[["electricity"]] * (1 - margin) - gas) / scale
    products <- data.frame(id, market = id, owner = id, cost = c(0, cost, 2),
                           price = c(NA, NA, 4), delta = c(NA, NA, 8))
    # At baseline the paper margin is one and the generator earns the
    # assumed fraction of the power bill. Both are in normalized units.
    buyer <- 1 / (1 + margin * bills[["power"]] / scale)
    edges <- data.frame(id = names(quotes), input = categories$category,
                        output = categories$product, category = categories$category,
                        weight = 1, conduct = c("outside", "outside", "bargain"),
                        power = c(NA, NA, buyer), price = unname(quotes) / scale)
    i <- linked | edges$id != "generation"
    list(markets = markets, products = products, categories = categories[i, ],
         edges = edges[i, ])
  }
  margins <- c(low = .1, middle = .2, high = .3)
  list(bills = bills, quotes = quotes, scale = scale, margins = margins,
       linked = lapply(margins, make, linked = TRUE),
       direct = lapply(margins, make, linked = FALSE))
})
save(paperEnergy, file = "data/paperEnergy.rda", compress = "xz", version = 2)
