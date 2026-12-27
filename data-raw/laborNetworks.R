# One establishment per character. Paired strings identify each job's
# labor market and employer. Only labor_only splits the product market.
laborNetworks <- local({
  layouts <- list(
    both = c("AAAAA", "12345"),
    labor_only = c("AAAAA", "12345"),
    product_only = c("ABABA", "12345"),
    asymmetric = c("AABABABAB", "122334455"),
    parties_single_home = c("ABABABAB", "12334455")
  )
  # Separate marginal medians in $100,000 per worker. Do not combine
  # with the median percentage margin, which has a different denominator.
  anchors <- data.frame(case = c("both", "labor_only", "product_only"),
                        price = c(67, 71, 1.2), margin = c(32, 36, .28),
                        wage = c(.64, .64, .068), outside = c(.1, .1, .212),
                        displacement = c(.12, .12, .074))
  make_case <- function(key) {
    labor <- paste0("L", strsplit(layouts[[key]][1], "")[[1]])
    firm <- strsplit(layouts[[key]][2], "")[[1]]
    product <- rep("P1", length(firm))
    if (key == "labor_only") product[firm %in% c("2", "5")] <- "P2"
    # Illustrative symmetric establishments, one worker per unit.
    n <- length(firm)
    i <- match(key, anchors$case, nomatch = 1L)
    wage <- anchors$wage[i] / anchors$price[i]
    margin <- anchors$margin[i] / anchors$price[i]
    outside <- anchors$outside[i]
    jobs <- data.frame(id = paste0("J", seq_len(n)), owner = paste0("F", firm),
                       labor_market = labor, product_market = product,
                       labor_share = .48 / ave(rep(1, n), labor, FUN = sum),
                       product_share = (1 - outside) / ave(rep(1, n), product, FUN = sum),
                       wage = wage, margin = margin)
    # In a market with multiproduct firms, Bertrand logit markups
    # depend on each owner's combined share in that market.
    s <- ave(jobs$product_share, interaction(product, firm, drop = TRUE), FUN = sum)
    alpha <- 1 / (margin * (1 - ave(s, product, FUN = mean)))
    jobs$margin <- 1 / (alpha * (1 - s))
    price <- 1 - margin + jobs$margin
    l <- unique(labor)
    p <- unique(product)
    markets <- data.frame(id = c(l, p), size = c(rep(NA_real_, length(l)),
      as.numeric(table(factor(product, levels = p))) / (1 - outside)),
      alpha = c(rep(NA_real_, length(l)), alpha[match(p, product)]))
    products <- data.frame(id = c(l, jobs$id), market = c(l, product),
      owner = c(l, jobs$owner), cost = c(rep(0, length(l)), rep(1 - margin - wage, n)),
      price = c(rep(NA_real_, length(l)), price),
      delta = c(rep(NA_real_, length(l)), log(jobs$product_share / outside) + alpha * price))
    categories <- data.frame(product = jobs$id, category = "labor",
                             model = "ces", requirement = 1, elasticity = 2)
    edges <- data.frame(id = paste0("E", seq_len(n)), input = labor,
                        output = jobs$id, category = "labor", price = jobs$wage,
                        conduct = "outside", weight = 1)
    list(jobs = jobs, markets = markets, products = products,
         categories = categories, edges = edges)
  }
  cases <- setNames(lapply(names(layouts), make_case), names(layouts))
  list(anchors = anchors, cases = cases)
})
save(laborNetworks, file = "data/laborNetworks.rda", compress = "xz", version = 2)
