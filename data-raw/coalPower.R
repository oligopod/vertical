# Run from the package root. The optional Python extractor rebuilds the
# nine public aggregates from the specified revision of EIA-923.
coalPower <- local({
  raw <- read.csv("data-raw/coalPower.csv")
  generation <- unique(raw[c("plantID", "plant", "plantMWh")])
  d <- raw[c("plant", "supplier", "heat", "dollars")]
  d$price <- d$dollars / d$heat
  bill <- ave(d$dollars, d$plant, FUN = sum)
  d$share <- d$dollars / bill
  d$edge <- paste0("E", seq_len(nrow(d)))
  plants <- generation$plant
  g <- setNames(generation$plantMWh, plants)
  sellers <- unique(d$supplier)
  ids <- paste0("S", seq_along(sellers))
  input <- ids[match(d$supplier, sellers)]
  n <- length(ids) + length(plants)
  # One composite unit per MWh, split in the observed proportions.
  # At the trial price the normalized final share is exactly one half.
  markets <- data.frame(id = c("coal", "plant", "system"),
                        size = c(NA, NA, 2 * sum(g)), alpha = c(NA, NA, 1))
  products <- data.frame(id = c(ids, plants, "load"),
                         market = c(rep("coal", length(ids)), rep("plant", 2), "system"),
                         owner = c(ids, rep("TVA", 3)), cost = 0,
                         price = c(rep(NA_real_, n), 1), delta = c(rep(NA_real_, n), 1))
  make_case <- function(e) {
    # Invert CES cost shares, then match baseline expenditure per MWh.
    w <- d$share * d$price^(e - 1)
    w <- w / ave(w, d$plant, FUN = sum)
    index <- ave(w * d$price^(1 - e), d$plant, FUN = sum)^(1 / (1 - e))
    req <- bill / g[d$plant] / index
    categories <- data.frame(product = c(plants, "load", "load"),
                             category = c("fuel", "fuel", plants), model = "ces",
                             requirement = c(req[match(plants, d$plant)], g / sum(g)),
                             elasticity = e)
    edges <- data.frame(id = c(d$edge, paste0("TVA_", plants)),
                        input = c(input, plants), output = c(d$plant, "load", "load"),
                        category = c(rep("fuel", nrow(d)), plants),
                        price = c(d$price, 1, 1), weight = c(w, 1, 1),
                        conduct = c(rep("outside", nrow(d)), "internal", "internal"))
    list(markets = markets, products = products, categories = categories, edges = edges)
  }
  elasticities <- c(1.1, 2, 5)
  list(receipts = d, generation = generation,
       cases = setNames(lapply(elasticities, make_case), as.character(elasticities)))
})
save(coalPower, file = "data/coalPower.rda", compress = "xz", version = 2)
