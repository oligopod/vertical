#' Republic and Santek waste services in Chattanooga
#'
#' Republic acquired Santek, a rival in waste collection and disposal. A
#' collector can use its own landfill or negotiate a fee to use another
#' firm's facility. Can average disposal prices fall even as independent
#' collectors pay more? Each row pairs a collector with a disposal supplier.
#'
#' The example simulates the merger of the collection and disposal
#' businesses before any divestitures. It converts dollar margins to
#' fractions and excludes internal transfers from bargaining. The data
#' provide one collection margin. Dividing each pair's volume by total volume
#' assigns all baseline demand to the nine pairs. The volumes are inferred
#' from market information in the paper.
#'
#' The model pools collectors' bargaining weights by disposal supplier
#' (\code{constrain = "wholesaler"}). When Republic buys Santek, the fee
#' that Republic paid Santek becomes an internal transfer. Santek's fees
#' to rival collectors rise by about 89 percent and Waste Connections'
#' external fees rise by 22 percent. Section 4.2 of the paper reports
#' increases of 88 and 22 percent, respectively.
#'
#' Using each period's volumes, the average collection price rises 13.26
#' percent and the average disposal price falls 3.18 percent. The paper
#' reports a 12 percent increase and a 2.8 percent decrease, respectively.
#' The disposal average reflects both the new internal transfer and shifts
#' in volumes. Holding premerger volumes fixed gives a 9.26 percent increase
#' across all routes and a 63.88 percent increase on routes that remain
#' external. Holding postmerger volumes fixed gives a 5.76 percent increase
#' across all routes. Facility-level divestiture volumes are unavailable.
#' \href{https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/republic.md}{Independent checks of weighting and divestitures}.
#'
#' On July 1, 2021, a federal court entered a final judgment requiring
#' divestitures, including collection and disposal assets in the Chattanooga
#' area.
#' \href{https://www.justice.gov/atr/case/us-and-state-alabama-v-republic-services-inc-and-santek-waste-services-llc}{DOJ case}.
#'
#' @format Nine rows. \code{disposal} and \code{collection} identify firms.
#' WasteConn denotes Waste Connections. WM-ADS denotes the combined Waste
#' Management and Advanced Disposal Services. Regional denotes an unnamed
#' regional collector. \code{volume} is thousands of tons.
#' \code{disposalPrice}, \code{collectionPrice}, \code{disposalMargin} and
#' \code{collectionMargin} are dollars per ton. Zero disposal margins denote
#' internal supply. Missing collection margins are \code{NA}.
#' @source \insertCite{loudermilk2023;textual}{vertical}, Table 2, section 4.2 and Appendix B.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{simulate}}
#' @examples
#' d <- republicSantek
#' combine <- function(x) ifelse(x == "Santek", "Republic", x)
#' base <- with(d, vertical::calibrate("logit",
#'   shares = volume / sum(volume), prices = collectionPrice,
#'   margins = collectionMargin / collectionPrice,
#'   ownerPre = collection,
#'   pricesUp = disposalPrice, ownerPreUp = disposal,
#'   constrain = "wholesaler",
#'   marginsUp = ifelse(disposal == collection, NA, disposalMargin / disposalPrice)))
#' merger <- vertical::counterfactual(ownership = list(
#'   up = combine(d$disposal), down = combine(d$collection)))
#' fit <- vertical::simulate(base, merger)
#' average <- function(pre) {
#'   weights <- calcShares(fit, pre = pre)
#'   vapply(calcPrices(fit, pre = pre), stats::weighted.mean,
#'          numeric(1), w = weights)
#' }
#' # Changes in average prices using each period's volumes, in percent.
#' round(cbind(simulatedPct = 100 * (average(FALSE) / average(TRUE) - 1),
#'             paperPct = c(up = -2.8, down = 12)), 2)
#'
#' # Disposal prices in dollars per ton. Separate internal transfers from rival fees.
#' before <- calcPrices(fit, pre = TRUE)$up
#' after <- calcPrices(fit, pre = FALSE)$up
#' external <- combine(d$disposal) != combine(d$collection)
#' status <- ifelse(d$disposal == d$collection, "self-supply",
#'                  ifelse(external, "external", "newly internal"))
#' data.frame(d[c("disposal", "collection")], status,
#'            before = round(before, 2), after = round(after, 2),
#'            changePct = round(100 * (after / before - 1), 2), row.names = NULL)
#'
#' # Disposal price indices use fixed volumes in both periods.
#' # allPre and allPost weight all routes by premerger and postmerger volumes.
#' # externalPre uses premerger volumes for routes that stay external.
#' tons <- d$volume[external]
#' round(100 * c(
#'   allPre = calcPriceDelta(fit, market = TRUE, index = "laspeyres")$up,
#'   allPost = calcPriceDelta(fit, market = TRUE, index = "paasche")$up,
#'   externalPre = sum(tons * after[external]) / sum(tons * before[external]) - 1
#' ), 2)
"republicSantek"

#' Tempur Sealy, Mattress Firm and raising rivals' costs
#'
#' Can Tempur Sealy raise the wholesale price it charges a competing retailer
#' while consumers gain overall? If that retailer raises its price, some
#' shoppers may switch to Mattress Firm, the retailer Tempur Sealy acquired.
#' The example models the incentive to raise rivals' costs while both suppliers
#' continue to sell through both retailers.
#'
#' Across four illustrative sales mixes, the wholesale price Tempur Sealy
#' charges the competing retailer rises 8.62 to 10.69 percent. That retailer
#' raises the price of Tempur Sealy mattresses by 1.86 to 2.78 percent, while
#' Mattress Firm cuts their price by 6.94 to 11.90 percent. Integration removes
#' the wholesale markup from the combined firm's cost of selling its own
#' mattresses. The overall retail price index, weighted by postmerger volumes,
#' falls 1.22 to 4.93 percent. Compensating variation (\code{cvDollars}) ranges
#' from -107.61 to -15.93 dollars per potential buyer. Negative values denote
#' consumer gains.
#'
#' The FTC filed its complaint on July 2, 2024. The court denied a preliminary
#' injunction on January 31, 2025, the acquisition closed on February 5, 2025,
#' and the FTC dismissed the complaint on April 11, 2025.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/231-0016-tempur-sealy-international-inc-mattress-firm-group-inc-matter}{FTC case}.
#'
#' Third-party mattresses sold at Mattress Firm accounted for 8.8 percent
#' of US unit sales at or above 2,000 dollars. That share measures sales
#' exposed if Mattress Firm drops those products. The bundled benchmarks
#' come from the FTC expert's model of five scenarios for supplier access
#' to Mattress Firm. The court rejected that model. The example calculates
#' price changes with access open across all four combinations.
#'
#' The example groups private labels with Tempur Sealy, combines rival
#' suppliers and treats all other stores as one competing retailer. It
#' varies Tempur Sealy's assumed share of sales at that retailer (\code{mixPct}
#' in the example output).
#' The low scenario assigns the entire combined 16.3 percent to Tempur
#' Sealy and uses the opinion's 24.8 percent wholesale share on the same
#' basis. This implies a mix of about 11.35 percent. Private labels and
#' differences in share definitions make this an illustrative calculation.
#'
#' The public exhibits do not identify prices, margins or bargaining
#' weights for each supplier and retailer pair. The example assumes a 20
#' percent outside share, retail and wholesale prices of 3,000 and 1,500
#' dollars, a 30 percent supplier margin and a Logit price coefficient of
#' -0.002 per dollar. Multiproduct Bertrand pricing determines retail margins.
#' The competing retailer's price response can reverse under different
#' substitution or contract assumptions.
#' \href{https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/tempur.md}{Independent checks of substitution and fixed wholesale contracts}.
#'
#' @format A list with two elements. \code{shares} gives fractions of US
#' unit sales priced at least 2000 dollars. \code{combined} includes
#' Tempur Sealy and private labels at Mattress Firm, \code{thirdParty}
#' covers its other suppliers and \code{otherRetailers} covers all other
#' outlets. \code{benchmarks} gives the FTC expert's five foreclosure
#' scenarios (SSB denotes Serta Simmons Bedding), average retail price
#' changes in percent (\code{priceLow}, \code{priceHigh}) and annual
#' consumer harm in millions of dollars (\code{harmLow}, \code{harmHigh}).
#' @source U.S. District Court for the Southern District of Texas (2025), FTC v. Tempur Sealy, No. 4:24-cv-02508, Document 515,
#' p. 77 (wholesale share), p. 80 (PDX5, slide 46), p. 86 (ruling on the
#' price model) and pp. 92-93 (Exhibits 5976 and 5977),
#' \url{https://www.govinfo.gov/content/pkg/USCOURTS-txsd-4_24-cv-02508/pdf/USCOURTS-txsd-4_24-cv-02508-1.pdf}.
#' Related theory: \insertCite{bisceglia2026;textual}{vertical}.
#' @references \insertAllCited{}
#' @seealso \code{\link{calibrate}}, \code{\link{simulate}}, \code{\link{calcPriceDelta}}
#' @examples
#' # Published FTC expert scenarios for supplier access to Mattress Firm.
#' tempurSealy$benchmarks
#' rrc <- function(otherMix) {
#'   # The exhibits supply the group shares. The outside share and rival mix are assumed.
#'   x <- tempurSealy$shares
#'   s <- 0.8 * c(x[1:2], x[3] * c(otherMix, 1 - otherMix))
#'   supplier <- rep(c("TS", "Rival"), 2)
#'   retailer <- rep(c("MF", "Other"), each = 2)
#'   # 500 is -1 / (-0.002). The denominator uses the share of all products sold by the retailer.
#'   markup <- 500 / (1 - stats::ave(s, retailer, FUN = sum))
#'   base <- vertical::calibrate("logit",
#'     shares = s, prices = rep(3000, 4), margins = markup / 3000,
#'     pricesUp = rep(1500, 4), marginsUp = rep(0.30, 4),
#'     ownerPreUp = supplier,
#'     ownerPre = retailer,
#'     constrain = "wholesaler")
#'   merger <- vertical::counterfactual(ownership = list(
#'     down = ifelse(retailer == "MF", "TS", retailer)))
#'   fit <- vertical::simulate(base, merger)
#'   other <- supplier == "TS" & retailer == "Other"
#'   mf <- supplier == "TS" & retailer == "MF"
#'   change <- calcPriceDelta(fit)
#'   market <- calcPriceDelta(fit, market = TRUE)
#'   data.frame(mixPct = 100 * otherMix,
#'              tsWholesaleOtherPct = 100 * change$up[other],
#'              tsRetailOtherPct = 100 * change$down[other],
#'              tsRetailMFPct = 100 * change$down[mf],
#'              wholesaleIndexPct = 100 * market$up,
#'              retailIndexPct = 100 * market$down,
#'              cvDollars = CV(fit))
#' }
#' low <- with(as.list(tempurSealy$shares), (0.248 - combined) / otherRetailers)
#' # Open access with negotiated wholesale prices. Price changes and the
#' # assumed share of Tempur Sealy sales at Other are in percent.
#' round(do.call(rbind, lapply(c(low, 0.25, 0.40, 0.55), rrc)), 2)
"tempurSealy"

#' Mergers across labor and product markets
#'
#' Can a merger depress wages even when the employers sell in separate
#' markets? In the labor-only example F1 buys F2. Workers at both firms
#' lose a competing employer. When bargaining reflects the change in
#' workers' alternatives, wages fall 11.6 percent at the merging firms
#' and 3.1 percent at the other three employers. Holding alternative
#' earnings fixed leaves every wage unchanged.
#'
#' The five networks separate competition for workers from competition
#' for customers. In the example, the outside wage equals 88 percent of
#' the initial wage for each job.
#'
#' In \code{both}, firms hire and sell in one region. In \code{labor_only}, firms F1
#' and F2 hire locally but sell in separate product markets. In \code{product_only},
#' all firms sell together and each hires in just one of two regions, with
#' F1 and F2 in different regions. In \code{asymmetric}, only F1 hires locally.
#' In \code{parties_single_home}, F1 and F2 hire in different regions and the three
#' rivals hire in both. Each establishment sells a distinct product.
#'
#' The first two layouts use hospital benchmarks. The third uses Colombian
#' manufacturing benchmarks. The last two reuse the \code{both} benchmark.
#' Establishments start with one worker and one unit of output. Divide
#' employment and sales equally within each market after reserving 52 percent
#' of employment and the indicated fraction of sales for outside options.
#' Wages and margins are normalized by the reference price. Logit price
#' sensitivity matches the reference margin at the mean owner share across
#' establishments. Each owner's combined share determines its markup.
#'
#' Use \code{sc_labor_bargain()} to negotiate wages. Set \code{update = FALSE} to
#' hold alternative earnings fixed while wages adjust. Pass the original
#' supply chain to \code{specify_model()} to hold wages themselves fixed.
#' All establishment assignments and shares are illustrative.
#'
#' @format A list with two elements. The \code{anchors} table reports separate
#' medians of \code{price}, \code{margin} and \code{wage} in 100,000 US
#' dollars per worker, the product \code{outside} share and the
#' \code{displacement} probability. Each entry in \code{cases} contains a
#' \code{jobs} table for \code{sc_labor()} followed by the \code{markets},
#' \code{products}, \code{categories} and \code{edges} tables for
#' \code{supply_chain()}.
#' @source Market configurations and replication summary tables for 2006 US
#' hospitals and 1991 Colombian manufacturing.
#' @references Hosken, Larson-Koester and Taragin. Labor and Product Market
#' Effects of Mergers.
#' @seealso [sc_labor()], [sc_labor_bargain()], [supply_chain()]
#' @examples
#' # Two employers compete for workers but sell in separate markets.
#' x <- laborNetworks$cases$labor_only
#' wages <- function(update) {
#'   post <- sc_labor_bargain(x, c(J2 = "F1"), .88 * x$jobs$wage, update = update)
#'   round(100 * (post$jobs$wage / x$jobs$wage - 1), 1)
#' }
#' data.frame(job = x$jobs$id, employerBefore = x$jobs$owner,
#'            fixedAlternativesPct = wages(FALSE),
#'            updatedAlternativesPct = wages(TRUE))
"laborNetworks"

#' Coal procurement at two Tennessee Valley Authority plants
#'
#' Six suppliers deliver coal to Kingston and Shawnee. Three serve
#' both plants. Which plant's coal bill rises more when Navajo Transitional
#' Energy raises its delivered price by 10 percent?
#'
#' At a substitution elasticity of 2, Shawnee's coal bill rises 7.49 percent
#' and Kingston's rises 1.66 percent. Navajo accounted for 77 percent of
#' Shawnee's baseline coal spending and 18 percent of Kingston's. Greater
#' substitutability between suppliers reduces the bill increase at both plants.
#'
#' Multiply each delivery's tonnage by its heat content, then multiply
#' by its fuel cost in cents per MMBtu and divide by 100. Aggregate heat
#' and expenditure separately by plant and supplier. Annual purchases can
#' differ from coal burned because of inventories.
#'
#' The model fits a constant elasticity of substitution (CES) input bundle
#' to each plant's 2023 spending and generation. The three cases fix the
#' elasticity at 1.1, 2 or 5. Higher values let a plant shift more easily
#' toward cheaper suppliers. Each case holds generation at its 2023 level
#' and changes the delivered quote using the fitted supplier weights.
#'
#' The price increase is imposed. The calculation measures fuel procurement
#' costs at fixed generation and leaves supplier pricing, dispatch and
#' retail demand unspecified.
#'
#' @format A list with \code{receipts}, \code{generation} and \code{cases}.
#' The nine receipt rows identify each \code{plant}, \code{supplier} and
#' delivery link (\code{edge}). Heat received
#' (\code{heat}) is in millions of British thermal units (MMBtu),
#' \code{dollars} is total delivered cost, \code{price} is dollars per MMBtu
#' and \code{share} is the fraction of plant coal expenditure. The
#' \code{generation} table gives plant IDs (\code{plantID}), plant names
#' (\code{plant}) and coal-fired net generation (\code{plantMWh}, in
#' megawatt-hours). Each case contains four tables ready for
#' \code{\link{supply_chain}}, keyed by the assumed CES elasticity.
#' @source Pages 1 and 5 of the Form EIA-923 schedules 2 through 5 workbook,
#' plants 3407 and 1379, operator 18642.
#' @references US Energy Information Administration. Form EIA-923,
#' 2023 final revision.
#' \url{https://www.eia.gov/electricity/data/eia923/archive/xls/f923_2023.zip}
#' @seealso [tvaGrid], [supply_chain()], [chain_flows()]
#' @examples
#' d <- coalPower$receipts
#' bill <- function(x, increase) {
#'   i <- match(d$edge, x$edges$id)
#'   x$edges$price[i] <- d$price * (1 + increase * startsWith(d$supplier, "NAVAJO "))
#'   f <- chain_flows(do.call(supply_chain, x))
#'   tapply(f$flows[d$edge] * x$edges$price[i], d$plant, sum)
#' }
#' # Plant coal bill changes in percent, with one column per elasticity.
#' round(sapply(coalPower$cases, function(x) 100 * (bill(x, .10) / bill(x, 0) - 1)), 2)
"coalPower"

#' Electricity sales and pumped storage in the TVA system
#'
#' How much coal could the Tennessee Valley Authority save if pumping
#' water at Raccoon Mountain required less electricity? Reducing the
#' electricity needed per unit of storage output by 5 percent saves
#' 141,494 megawatt-hours of generation per year. Coal purchases fall
#' by 25,174 million British thermal units (MMBtu) at Kingston and
#' 52,123 MMBtu at Shawnee. Final deliveries and the generation mix
#' stay fixed.
#'
#' Start with \code{coalPower} at CES elasticity 2. Deliveries include losses
#' and own use as a balancing item. Add pumping to reported disposition to
#' recover gross grid supply because net generation already deducts pumping.
#' The residual covers all sources except the two coal plants and storage
#' generation. Grid inputs are required in fixed proportions. Storage
#' requires pumping MWh per generated MWh and returns electricity to the grid.
#'
#' The example uses \code{chain_flows()} at observed annual average sales prices.
#' Separate terminal markets have normalized demand to reproduce quantities.
#' The balancing item and internal transfers have unit quotes. Only coal
#' procurement has substitution across suppliers. This annual exercise
#' does not model hourly dispatch, storage arbitrage or strategic tariffs.
#'
#' @format A list with \code{deliveries} by \code{channel} (\code{MWh} and
#' \code{dollars}), \code{pumping} and \code{generation} at the storage plant
#' (both in MWh), and a \code{network} for \code{supply_chain()}.
#' @source US Energy Information Administration, calendar year 2023.
#' Form EIA-861, utility 18642, bundled service summed across states.
#' Form EIA-923, Page 1 Energy Storage, plant 6151, and sources for \code{coalPower}.
#' @references US Energy Information Administration. Form EIA-861, Operational
#' Data and Sales to Ultimate Customers.
#' \url{https://www.eia.gov/electricity/data/eia861/}
#' Form EIA-923, Power Plant Operations Report.
#' \url{https://www.eia.gov/electricity/data/eia923/}
#' @seealso [coalPower], [supply_chain()], [chain_flows()]
#' @examples
#' # Reduce the electricity needed per MWh of storage output by 5 percent.
#' x <- tvaGrid$network
#' base <- chain_flows(do.call(supply_chain, x))
#' i <- x$categories$category == "pumping"
#' x$categories$requirement[i] <- .95 * x$categories$requirement[i]
#' after <- chain_flows(do.call(supply_chain, x))
#' fuel <- x$edges$category == "fuel"
#' heat <- function(z) {
#'   tapply(z$flows[x$edges$id[fuel]], x$edges$output[fuel], sum)
#' }
#' round(c(gridMWhSaved = unname(base$quantities["grid"] - after$quantities["grid"]),
#'         setNames(heat(base) - heat(after), paste0(names(heat(base)), "MMBtuSaved"))))
"tvaGrid"

#' A cable operator acquires a regional sports network
#'
#' What would satellite distributors pay for sports programming if the
#' local cable operator bought the sports network? With fixed contracts,
#' DirecTV and Dish each pay the original 1.48 dollars per subscriber.
#' When fees are negotiated and distributors can also offer a package
#' without sports, the fee rises to 3.64 dollars. Both contract terms and
#' the available packages change, so the comparison cannot isolate the
#' effect of the alternative package.
#'
#' The representative market uses published averages and illustrative
#' contracts. These predictions describe the example market.
#'
#' The regional sports network (RSN) initially supplies cable and two
#' satellite distributors. Split the combined satellite share in the
#' ratio 91 to 58. Use the rival affiliate fee for all three contracts,
#' zero programming marginal cost and a Logit price slope of 0.08 in
#' absolute value. Infer distribution costs and bargaining weights so
#' all cases match aggregate distributor shares, prices and starting fees.
#'
#' In \code{fixed}, satellite fees stay constant. In \code{backup} and \code{discounted},
#' each distributor also offers a version without the RSN in the same
#' nest. Assume a four dollar willingness to pay for sports, nest scale
#' 0.04 and a price discount of zero or 1.48 dollars respectively.
#' The backup is available even before disagreement. In \code{exit}, losing
#' the RSN removes the entire bundle. Use this extreme assumption only
#' as a stress test. The example uses a near-zero internal transfer price
#' after integration. Carriage decisions and regional heterogeneity in
#' the paper are outside this illustration.
#'
#' @format A list of distributor \code{shares}, monthly \code{prices} in
#' dollars, the \code{fee} per subscriber in dollars, and four \code{cases}
#' ready for \code{supply_chain()}.
#' @source Crawford et al. (2018), Tables III, A.I and A.VIII.
#' @references Crawford, Lee, Whinston and Yurukoglu (2018). The Welfare Effects
#' of Vertical Integration in Multichannel Television Markets.
#' \url{https://web.stanford.edu/~ayurukog/ECTA14031.pdf}
#' @seealso [supply_chain()], [chain_change()], [network_reports]
#' @examples
#' # The cable operator takes ownership of the regional sports network.
#' # Its own fee becomes a near-zero internal transfer.
#' deal <- combine_counterfactuals(counterfactual(ownership = c(RSN = "cable")),
#'                                 chain_change(valuation = c(E1 = 1e-7)))
#' fees <- function(x) {
#'   fit <- specify_model(do.call(supply_chain, x))
#'   post <- vertical::simulate(fit, deal)
#'   rivals <- c(DirecTV = "E2", Dish = "E3")
#'   setNames(chain_state(post)$delivered[rivals], names(rivals))
#' }
#' fixed <- fees(cableTV$cases$fixed)
#' backup <- fees(cableTV$cases$backup)
#' data.frame(distributor = names(fixed), beforeUSD = cableTV$fee,
#'            fixedUSD = round(fixed, 2), negotiatedUSD = round(backup, 2),
#'            negotiatedPct = round(100 * (backup / cableTV$fee - 1), 1),
#'            row.names = NULL)
"cableTV"

#' Soft drink bottler integration and rival brands
#'
#' How does acquiring a bottler affect the prices of the acquirer's own
#' soft drinks and of Dr Pepper, which the bottler also sells? The cases
#' illustrate Coca-Cola's acquisition of Coca-Cola Enterprises' North American
#' bottling operations and PepsiCo's acquisitions of Pepsi Bottling Group and
#' PepsiAmericas in 2010. Product labels \code{C}, \code{D} and \code{P}
#' denote Coca-Cola, Dr Pepper and Pepsi brands, including diet variants.
#'
#' With a 5 percent concentrate margin, the model predicts that Coke's
#' price falls about 1.2 percent and Dr Pepper's rises only 0.1 percent.
#' The study estimates a 1.1 percent decrease and a 2.2 percent increase.
#' The small own-brand gap reflects the choice of margin. Increasing
#' that margin to 32 percent predicts a much larger fall for Coke.
#'
#' The comparisons use different benchmarks. The model measures changes
#' relative to the other cola brand. The study uses products bottled by
#' nonintegrated bottlers in the same store. The table converts both sets
#' of log changes to percentages.
#'
#' The model uses treated pre-integration means for each regular and diet
#' pair. It fits a single Logit price slope by least squares to six published
#' own-price elasticities. Other products form the outside option. Each
#' product requires its own concentrate, initially priced at 1.59 dollars per
#' 288 ounces. The bottler sets consumer prices directly, and a lost agreement
#' removes the product. The calibration fits bargaining weights to the same
#' initial fees at each assumed upstream margin.
#'
#' After integration the acquirer owns all four bottler products.
#' Its own concentrate transfers at cost, and the two Dr Pepper fees remain
#' negotiated. The five percent margin (\code{matched}) was chosen to
#' approximate the published own-brand responses, so the own-brand comparison
#' reflects that calibration choice. Other margins show sensitivity to the
#' assumed margin while preserving premerger prices and shares. The targets
#' are within-store estimates from scanner data. The model uses representative
#' averages in place of the scanner panel, regression weights and fixed effects.
#'
#' @format A list with \code{inputs} and \code{lopez} tables (product
#' \code{id}, \code{firm}, price \code{p} in dollars per 12 ounces, unit
#' share \code{s} and own-price elasticity \code{elast}), positive fitted
#' price sensitivity \code{alpha}, concentrate \code{quote} of 0.06625 dollars
#' per 12 ounces (1.59 divided by 24), assumed \code{margins} as fractions,
#' published comparison \code{targets} and four scenarios each
#' for \code{Coke} and \code{Pepsi}. Target columns \code{own} and \code{dr}
#' give relative changes in log prices times 100 for the acquiring cola brand
#' and Dr Pepper. Each scenario contains \code{network} tables for
#' \code{supply_chain()}, new \code{ownership} and internal transfer
#' \code{valuation}.
#' @source Luco and Marshall (2020), Tables 2 and 6 (column 2).
#' Lopez, Liu and Zhu (2013), Tables 1 and 3. Yoffie and Kim (2010), Exhibit 5.
#' @references Luco and Marshall (2020). The Competitive Impact of Vertical
#' Integration by Multiproduct Firms.
#' \url{https://g-marshall.github.io/soda_vi.pdf}
#'
#' Lopez, Liu and Zhu (2013).
#' \url{https://ageconsearch.umn.edu/record/155327/files/wp18.pdf}
#'
#' Yoffie and Kim (2010). Cola Wars Continue.
#' @seealso [supply_chain()], [chain_change()], [network_reports]
#' @examples
#' effects <- function(x, brand) {
#'   fit <- specify_model(do.call(supply_chain, x$network))
#'   deal <- combine_counterfactuals(counterfactual(ownership = x$ownership),
#'                                   chain_change(valuation = x$valuation))
#'   post <- vertical::simulate(fit, deal)
#'   d <- softDrinks$inputs
#'   ids <- paste0("retail:", d$id)
#'   dl <- 100 * log(chain_state(post)$prices[ids] / chain_state(fit)$prices[ids])
#'   by_brand <- tapply(dl, d$firm, mean)
#'   comparison <- setdiff(c("C", "P"), brand)
#'   c(own = by_brand[[brand]], dr = by_brand[["D"]]) - by_brand[[comparison]]
#' }
#' compareBottlers <- function(deal, brand) {
#'   target <- softDrinks$targets[softDrinks$targets$brand == brand, c("own", "dr")]
#'   cases <- softDrinks[[deal]][c("matched", "intermediate")]
#'   predictions <- vapply(cases, effects, numeric(2), brand = brand)
#'   pct <- 100 * expm1(cbind(unlist(target), predictions) / 100)
#'   dimnames(pct) <- list(c("Acquirer", "Dr Pepper"),
#'                         c("studyPct", "margin5Pct", "margin32Pct"))
#'   round(pct, 2)
#' }
#' # Model changes are relative to the other cola brand. The paper uses nonintegrated bottlers.
#' list(Coke = compareBottlers("Coke", "C"), Pepsi = compareBottlers("Pepsi", "P"))
"softDrinks"

#' Direct and indirect natural gas purchases by US paper mills
#'
#' How much does a gas price increase raise paper prices through electricity
#' as well as through the mill's own fuel bill? A mill buys gas directly and
#' negotiates an electricity price with a generator that also buys gas.
#'
#' With a 20 percent generator margin, a 10 percent gas price increase at
#' both buyers raises the modeled paper price by 0.80 percent and lowers
#' output by 3.21 percent. With the same shock at the mill and generation
#' costs fixed, paper prices rise 0.62 percent and output falls 2.47 percent.
#' Ignoring the electricity channel understates the output loss by 23 percent.
#' The generation link adds about 0.19 percentage points to the paper price
#' increase and raises the negotiated electricity price by about 2.07 dollars
#' per MWh relative to the no-link case.
#'
#' The 2022 US paper mills industry (NAICS 322120) spent 1291 million
#' dollars on gas and 1234 million on electricity. Each bill divided by
#' its average price gives billion cubic feet of gas or TWh of electricity
#' per baseline year of output. The example approximates gas use per TWh of
#' purchased power as the US electric power sector gas share (0.39) times
#' gas intensity (7.42 billion cubic feet per gas-fired TWh), abstracting
#' from transmission losses. The direct cases replace this gas input with
#' its original cost.
#'
#' Each model unit of money equals 2525 million dollars. Each gas quote
#' is fixed externally. The electricity quote is a starting value for
#' bargaining. The mill needs both inputs in fixed proportions. There is
#' one supplier per category, so within-category elasticities do not affect
#' the result. A failed electricity contract removes the paper product.
#'
#' One representative mill chooses price under Logit demand. The assumed
#' market size of two, slope of two and intercept of eight give a baseline
#' share of one half at a price of four. Nonenergy unit cost is two, so
#' the mill earns one per unit. Its bargaining weight equals that margin
#' divided by the two parties' combined margins. Generator margins are
#' assumed to be 10, 20 or 30 percent of electricity revenue. The exercise
#' combines these conduct and demand assumptions with industry energy bills
#' and prices to illustrate how a shock propagates.
#'
#' @format A list with \code{bills} (annual million dollars), \code{quotes}
#' (gas in dollars per thousand cubic feet and electricity in dollars per MWh),
#' \code{scale} (combined bill in million dollars), assumed generator
#' \code{margins} as fractions, and two lists of \code{supply_chain()} inputs,
#' \code{linked} and \code{direct}. Each list has \code{low}, \code{middle}
#' and \code{high} margin cases.
#' @source US Energy Information Administration, 2022 Manufacturing Energy
#' Consumption Survey, Tables 7.1 and 7.9, and 2022 national electric power
#' sector generation mix, fuel intensity and gas prices.
#' @references US Energy Information Administration. 2022 Manufacturing
#' Energy Consumption Survey.
#' \url{https://www.eia.gov/consumption/manufacturing/data/2022/}
#'
#' US Energy Information Administration. Electric power generation mix,
#' fuel intensity and natural gas price series.
#' \url{https://www.eia.gov/todayinenergy/detail.php?id=55960}
#' \url{https://www.eia.gov/tools/faqs/faq.php?id=667}
#' \url{https://www.eia.gov/dnav/ng/ng_pri_sum_a_epg0_peu_dmcf_a.htm}
#' @seealso [supply_chain()], [chain_state()], [coalPower]
#' @examples
#' run <- function(x, shock = character()) {
#'   i <- which(is.element(x$edges$id, shock))
#'   x$edges$price[i] <- 1.1 * x$edges$price[i]
#'   z <- chain_state(specify_model(do.call(supply_chain, x)))
#'   c(power_per_MWh = z$delivered[["electricity"]] * paperEnergy$scale,
#'     paper_price = z$prices[["retail:paper"]], output = z$final[["paper"]])
#' }
#' x <- paperEnergy$linked$middle
#' both <- c("direct", "generation")
#' # Each shock raises the selected gas quotes by 10 percent.
#' outcomes <- rbind(base = run(x), mill_only = run(x, "direct"),
#'                 generator_only = run(x, "generation"), both = run(x, both),
#'                 without_link = run(paperEnergy$direct$middle, both))
#' pct <- 100 * (sweep(outcomes, 2, outcomes["base", ], "/") - 1)
#' round(cbind(powerUSDperMWh = outcomes[, "power_per_MWh"],
#'             paperPriceChangePct = pct[, "paper_price"],
#'             outputChangePct = pct[, "output"]), 2)
#' round(c(lossOmittedPct = 100 * (1 - pct["without_link", "output"] /
#'                                      pct["both", "output"])), 1)
"paperEnergy"

#' Spatial competition for US fed cattle in 2022
#'
#' How much does common ownership of beef packing plants lower their bids
#' for fed cattle? The example compares actual ownership in 2022 with
#' independent ownership of each plant serving Morrill County, Nebraska.
#' JBS's Cactus, Texas, plant bids 141.54 dollars per live hundredweight
#' under common ownership and 142.40 under separate ownership. Independent
#' plants bid more aggressively because they no longer benefit when a
#' competing plant under the same owner wins the cattle.
#'
#' The data impute sales for 572 counties by allocating the difference
#' between each state total and its disclosed county sales equally across
#' its suppressed counties. The sample excludes Alaska and states with
#' suppressed totals. Distances between Census internal points for counties
#' and plant towns give 34,625 eligible links within 650 great-circle miles,
#' versus 34,669 in the paper. The links describe possible trades. Actual
#' shipments are unobserved. Positive capacities from supplementary Table S1
#' total 106,334.5 head per day versus 106,565 in Table 1.
#'
#' Using the published parameters and weighting by total purchases, the
#' national reconstruction gives a mean bid of 145.93 dollars per live
#' hundredweight and a mean haul of 97.4 miles. The paper reports 142.66
#' dollars and 152 miles. Those gaps remain unresolved.
#' \href{https://github.com/oligopod/vertical/blob/main/data-raw/spatialBeef.md}{National reconstruction, alternative weights and reproduction commands}.
#'
#' The county example fixes processing costs, omits indexed contracts and
#' allocates all cattle to eligible plants. Each eligible plant is at least
#' 100 miles away and retains 96.5 percent of live weight under the paper's
#' transport assumptions. Using five minus the retained-weight bid as a
#' selling price preserves shares and scales profits by a common positive
#' factor. The offset of five is arbitrary. This transformation depends on
#' the absence of an outside option and equal weight retention across plants.
#'
#' @format A list with seven elements.
#' \describe{
#'   \item{plants}{43 operating plants. The unique key is \code{plant}.
#'   Columns give \code{firm}, \code{city}, \code{state}, daily capacity
#'   in head (\code{daily}), Census place \code{id}, and latitude (\code{lat})
#'   and longitude (\code{lon}) in degrees. Plants can share a place ID.}
#'   \item{counties}{1,993 counties in 39 states, with \code{state}, five-digit
#'   FIPS \code{id}, annual fed cattle \code{sales} in head, a flag
#'   \code{imputed}, county name (\code{place}), coordinates in degrees
#'   (\code{lat}, \code{lon}), and contracting \code{region}.}
#'   \item{alpha}{Published logit price sensitivity per dollar per retail pound.}
#'   \item{cost, wholesale}{Base marginal processing cost and wholesale
#'   beef price in dollars per retail pound.}
#'   \item{costIncrement}{Additional marginal processing cost per retail
#'   pound by plant, calculated in the national reconstruction using the
#'   published parameters. Treat these modeled values as fixed in the example.}
#'   \item{contracts}{Share of supply committed under contracts by region
#'   from supplementary Table S3. Index by \code{counties$region}.}
#' }
#' @source Plant capacity and contracting inputs from Moschini and Smith.
#' County cattle sales from the 2022 USDA Census of Agriculture. County and
#' plant town coordinates from US Census Bureau Gazetteer files (2022, with
#' 2021 county records for Connecticut).
#' @references Moschini and Smith. Spatial price competition and buyer power in the
#' U.S. beef packing industry, \doi{10.1111/ajae.70003}.
#' \url{https://www.card.iastate.edu/files/publications/pdf/25WP673.pdf}
#' USDA Census of Agriculture, cattle on feed sold for slaughter.
#' \url{https://www.nass.usda.gov/Publications/AgCensus/2022/}
#' US Census Bureau Gazetteer files, 2022, with 2021 Connecticut counties.
#' \url{https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html}
#' @seealso [supply_chain()], [network_reports]
#' @examples
#' x <- spatialBeef
#' xyz <- function(d) {
#'   y <- d$lat * pi / 180
#'   a <- d$lon * pi / 180
#'   cbind(cos(y) * cos(a), cos(y) * sin(a), sin(y))
#' }
#' county <- subset(x$counties, id == "31123")
#' # Great-circle distances use the Earth's mean radius in miles.
#' miles <- 3958.76 * acos(drop(tcrossprod(xyz(x$plants), xyz(county))))
#' i <- which(miles <= 650)
#' stopifnot(min(miles[i]) >= 100)
#' p <- x$plants[i, ]
#' r <- .965
#' # Apply the published freight rate per retail pound-mile, adjusted for shrinkage.
#' value <- x$wholesale - x$cost - x$costIncrement[p$plant] -
#'   .00040583 * miles[i] / r
#' offset <- 5
#' markets <- data.frame(id = "cattle", size = 1, alpha = x$alpha, outside = FALSE)
#' # The 0.025 markup supplies a starting value for the price solver.
#' products <- data.frame(id = p$plant, market = "cattle", owner = p$firm,
#'                        cost = offset - r * value, price = offset - r * value + .025,
#'                        delta = 0, row.names = NULL)
#' fit <- specify_model(supply_chain(markets, products))
#' plan <- counterfactual(ownership = setNames(p$plant, p$plant))
#' apart <- simulate(fit, plan)
#' # Reverse the price transformation and use the paper's 41.7 conversion
#' # factor to report bids in dollars per live hundredweight.
#' bids <- function(z) {
#'   price <- chain_state(z)$prices[paste0("retail:", p$plant)]
#'   unname(41.7 * (offset - price) / r)
#' }
#' head(data.frame(p[c("firm", "city", "state")],
#'                 common = round(bids(fit), 2), separate = round(bids(apart), 2),
#'                 row.names = NULL))
"spatialBeef"
