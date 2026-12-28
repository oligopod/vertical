# National cattle procurement reconstruction

The reconstructed equilibrium predicts a **97.43-mile** mean haul, 54.57 miles
short of the calibration target in [Moschini and Smith, Tables 2–4](https://doi.org/10.1111/ajae.70003).
The reason for the difference remains open. The package keeps the published
parameters. The Morrill County example in `?spatialBeef` addresses a narrower
question about ownership with fixed processing costs and no contracts.

## Reproduce the audit

Run from the repository root in base R. No download or package installation is required.

```sh
Rscript data-raw/spatialBeef-audit.R --refit
Rscript data-raw/check-spatialBeef.R
```

The first command solves the national model and reports alternative weights
and calibrations. Omit `--refit` for the published parameters alone.
The second command checks supply totals, indexed prices, cost increments,
profit derivatives and the accounting identities below. To inspect individual bids, use

```r
source("data-raw/spatialBeef-audit.R")
load("data/spatialBeef.rda")
fit <- beef_equilibrium(spatialBeef)
fit$diagnostics
head(fit$links)
```

Plant and county indices refer to rows of the corresponding data frames.
Link quantities are annual head, shares apply to spot supply, and bids,
indexed prices and costs are dollars per retail pound. Summaries use dollars
per live hundredweight (cwt), multiplying by 41.7 as in footnote 16.

## What the calculation measures

There are 34,625 eligible county–plant pairs compared with 34,669 in the
paper. County and plant-town reference points approximate locations.
The model assigns purchases to these links. Actual shipments are unobserved.
As a sensitivity check, raising the eligibility radius to about 650.76 miles
matches the published count. Scaling the other 20 plants proportionally to
the Table 1 total of 18,415 head/day also matches aggregate capacity. Together
these changes give 97.37 miles. Matching the counts cannot recover the
original locations or link identities.

First solve for purchases without contracts. Fix the regional fraction of
each link's purchases under contracts, then solve again for spot bids and
capacity costs. A spot bid can affect several contract price indices.
For example, changing a Kansas bid can change the Kansas, five-area and
national prices. The solver includes the owner's exposure to all three.
See equations (2)–(6) and [supplementary Tables S1, S3 and S5](https://www.card.iastate.edu/files/publications/pdf/25WP673.pdf).

| Weights on links | Mean bid ($/cwt) | Haul (miles) | Markdown ($/cwt) |
|---|---:|---:|---:|
| All purchases | 145.93 | 97.43 | 2.41 |
| Spot purchases | 146.05 | 107.85 | 2.11 |
| Contract purchases | 145.87 | 92.80 | 2.54 |
| Equal weight per county | 144.64 | 210.79 | 1.85 |
| Equal weight per plant | 145.26 | 113.60 | 1.99 |

Equal-weight rows weight by purchases within each county or plant.
Every row averages nominal spot bids. Paying contracted cattle the applicable
index instead gives an overall average payment of $145.91/cwt.

## Can a new price coefficient explain the gap?

| Calibration | Price sensitivity | Base cost | Bid ($/cwt) | Miles | Markdown ($/cwt) |
|---|---:|---:|---:|---:|---:|
| Paper | 56.28 | 0.3608 | 142.66 | 152 | 3.69 |
| Published parameters, reconstructed | 56.28 | 0.3608 | 145.93 | 97.43 | 2.41 |
| Multiply sensitivity alone by 0.417 | 23.47 | 0.3608 | 143.00 | 147.43 | 4.30 |
| Fit bid and miles | 22.32 | 0.3625 | 142.66 | 152 | 4.47 |

Each of the five groups in Table 4 has a shorter reconstructed haul. The
two-moment refit brings all five within 4.1 miles of the paper, even though
it uses only national targets. All five refitted markdowns are too high.

| Plant group | Paper miles | Reconstructed miles | Refitted miles | Paper markdown ($/cwt) | Refitted markdown ($/cwt) |
|---|---:|---:|---:|---:|---:|
| JBS | 168 | 111.53 | 170.40 | 3.81 | 4.56 |
| Tyson | 138 | 86.28 | 135.50 | 4.58 | 5.19 |
| Cargill | 136 | 81.28 | 136.14 | 3.83 | 4.76 |
| National Beef | 150 | 94.05 | 148.12 | 3.78 | 4.56 |
| Other | 172 | 119.38 | 176.03 | 2.41 | 2.92 |

Multiplying only the coefficient by retail yield changes the model.
A consistent price-unit conversion leaves logit probabilities unchanged.
Both alternative calibrations miss the national markdown. Two checks
help distinguish a mismatch in the reported moments from a convergence problem.

1. **Freight.** At each link, equation (7) and the capacity effect in
   section 5.1 imply that nominal bid, markdown, incremental processing cost
   and freight sum to 41.7 × (3.977 − 0.3608) = 150.79554 dollars per cwt.
   With common weights, Table 3 implies average freight of
   150.79554 − 142.66 − 3.69 − 1.16 = 3.28554. Retained weight is at least
   0.965. At 152 miles the Table 2 freight formula therefore permits at most
   41.7 × 0.00040583 × 152 / 0.965 = 2.66561. The difference is about
   $0.62/cwt. Different weights or a different definition of the price
   being averaged can break this comparison.
2. **Iowa.** For an independent plant with no contracts and fixed marginal
   cost, the spatial markdown is 41.7 / [α × retention × (1 − spot share)].
   Retention never exceeds 0.99. The two alternative coefficients imply
   floors of $1.79 and $1.89/cwt, respectively. Both exceed Iowa's reported
   $1.76/cwt spatial markdown under any nonnegative averaging weights.

The solver recomputes all 43 plant cost increments without reading their
stored values. The checks compare them with the packaged values and perturb
44 bids spanning all plants and contract regions. These checks establish
local first-order agreement. They do not establish uniqueness or identify
the original calculation. Resolving the remaining difference requires the
authors' aggregation conventions or intermediate bid and shipment data.
