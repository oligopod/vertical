# vertical

Could a merger between retailers lower prices if the deal also included
their suppliers? `vertical` extends
[antitrust](https://oligopod.github.io/antitrust/) to study how firms set
or negotiate prices along a supply chain. Compare mergers, divestitures,
changes in supplier access and trade policies.

## Installation

Run this in a fresh session with R 4.1 or later.

```r
install.packages("vertical", repos = c(
  oligopod = "https://oligopod.r-universe.dev",
  CRAN = "https://cloud.r-project.org"
))
```

## What changes when the deal includes suppliers?

Start with four products. Each has its own supplier and retailer,
each earning the same dollar markup on that product. The example
constructs wholesale and retail prices from costs and markups.
The shares leave 35% of buyers choosing none of the products.

```r
library(vertical)
shares <- c(.15, .20, .12, .18)
markup <- 1 / (1 - shares)
wholesale <- c(1, 1.2, .9, 1.1) + markup
retail <- wholesale + c(.5, .6, .4, .55) + markup
fit <- vertical::calibrate(
  "logit", conduct = "vertical_bargaining",
  prices = retail, shares = shares, margins = markup / retail,
  ownerPre = paste0("D", 1:4), pricesUp = wholesale,
  marginsUp = markup / wholesale, ownerPreUp = paste0("U", 1:4),
  insideSize = 65, labels = c("one", "two", "three", "four")
)
retailers <- simulate(fit, counterfactual(
  ownership = list(down = c(two = "D1"))))
both <- simulate(fit, counterfactual(
  ownership = list(up = c(two = "U1"), down = c(one = "U1", two = "U1"))))
data.frame(product = c("one", "two", "three", "four"),
  retailersPct = round(100 * calcPriceDelta(retailers)$down, 2),
  bothTiersPct = round(100 * calcPriceDelta(both)$down, 2))
```

- **Merge the first two retailers.** Product one’s price rises **6.2%**.
  A customer who switches to product two still buys from the merged firm.
- **Combine both retailers and their suppliers.** Product one’s price
  falls **11.8%**. The firm now treats the wholesale markup as an internal
  transfer. Here that saving outweighs the loss of retail competition.

Both changes use the same starting prices. Smaller supplier margins
can reverse the second result.

[Compare the two mergers](vignettes/linked-supply-chain-merger.Rmd) · [Test divestitures](vignettes/divestitures.Rmd)

## Explore real mergers

- [Republic and Santek](https://oligopod.github.io/vertical/reference/republicSantek.html).
  Why can average disposal prices fall even as independent waste collectors pay more?
- [Tempur Sealy and Mattress Firm](https://oligopod.github.io/vertical/reference/tempurSealy.html).
  Can consumers gain even when a competing retailer pays more for mattresses?

## Check the results

Run `vertical::checkEquilibrium(both)` to test whether the prices
satisfy the model’s conditions. The Republic and Santek replication
also checks how the choice of volume weights changes the measured
price effect.

[Independent case check](https://oligopod.github.io/ioverse/experiments/case-replication/republic.html) · [Network equations](https://github.com/oligopod/vertical/blob/main/docs/production-networks.md)

## Explore further

- [Apply tariffs and quotas](vignettes/vertical-tariffs-quotas.Rmd) and [review policy equations](https://github.com/oligopod/vertical/blob/main/docs/vertical-trade-policy.md).
- [Trace steel and aluminum tariffs through 33 industries](vignettes/section232-industries.Rmd) using [industry data from trade](https://oligopod.github.io/trade/reference/section232Industries.html).
- [Build a first network](vignettes/getting-started.Rmd) or [change suppliers](vignettes/production-network.Rmd).
- [Connect retail and procurement](vignettes/mixed-markets.Rmd) or [change product quality](vignettes/quality-mix.Rmd).

[Release notes](NEWS.md) · [Report a bug](https://github.com/oligopod/vertical/issues/new?template=bug_report.yml)
