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
#' \href{https://oligopod.github.io/ioverse/experiments/case-replication/republic.html}{Independent checks of weighting and divestitures}.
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
#' **Supplier access.** This example keeps all four supply relationships
#' open. The FTC expert's five scenarios in \code{benchmarks} examine
#' how limiting access to Mattress Firm could affect competing suppliers.
#' Third-party mattresses at Mattress Firm accounted
#' for 8.8 percent of US unit sales at or above 2,000 dollars, the sales
#' exposed if the retailer drops those products. The court rejected the
#' expert's price model.
#'
#' **Sales mix.** The model groups private labels with Tempur Sealy and
#' combines competing suppliers and retailers. The example varies Tempur
#' Sealy's share of sales at the competing retailer. Its low value, 11.35
#' percent, assigns all of the combined 16.3 percent at Mattress Firm to
#' Tempur Sealy and treats the opinion's 24.8 percent wholesale share as
#' comparable. The public exhibits use different share definitions.
#'
#' **Prices and margins.** The exhibits do not report them for each
#' supplier-retailer pair. The example assumes a 20 percent outside share,
#' 3,000-dollar retail and 1,500-dollar wholesale prices, a 30 percent
#' supplier margin and a Logit price coefficient of -0.002 per dollar.
#' Multiproduct Bertrand pricing determines retail margins. The competing
#' retailer's price response can reverse under other substitution or contract
#' assumptions.
#' \href{https://oligopod.github.io/ioverse/experiments/case-replication/tempur.html}{Independent checks of substitution and fixed wholesale contracts}.
#'
#' The FTC filed its complaint on July 2, 2024. The court denied a preliminary
#' injunction on January 31, 2025, the acquisition closed on February 5, 2025,
#' and the FTC dismissed the complaint on April 11, 2025.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/231-0016-tempur-sealy-international-inc-mattress-firm-group-inc-matter}{FTC case}.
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
#' water at Raccoon Mountain required less electricity? A 5 percent reduction
#' in pumping electricity per MWh of storage output cuts annual gross
#' generation by 141,494 MWh (0.088 percent). Coal use falls by 25,174 MMBtu
#' at Kingston and 52,123 MMBtu at Shawnee (about 0.088 percent at each).
#'
#' The storage plant buys electricity to pump water uphill and supplies
#' electricity back to the same grid. The example uses \code{chain_flows()}
#' to follow this loop. It holds final deliveries, supply shares and annual
#' average prices fixed. With a fixed generation mix, a fractional
#' reduction in gross output lowers both coal plants' fuel use by the
#' same fraction. Net generation already deducts pumping, so the baseline
#' adds pumping back to measure gross output. This setup describes annual
#' energy flows at observed prices.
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
#' fuel <- subset(x$edges, category == "fuel")
#' totals <- function(z) {
#'   heat <- tapply(z$flows[fuel$id], fuel$output, sum)
#'   c(grid = z$quantities[["grid"]], heat)
#' }
#' before <- totals(base)
#' improved <- totals(after)
#' data.frame(source = names(before), unit = c("MWh", "MMBtu", "MMBtu"),
#'            baseline = round(before), saved = round(before - improved),
#'            savedPct = round(100 * (1 - improved / before), 3),
#'            row.names = NULL)
"tvaGrid"

#' A cable operator acquires a regional sports network
#'
#' What would satellite distributors pay for sports programming if the
#' local cable operator bought the sports network? Fixed contracts keep
#' DirecTV and Dish at their original fee of 1.48 dollars per subscriber.
#' With a backup package at the same price, renegotiating the satellite
#' contracts raises that fee to 3.64 dollars. A separate calibration with a
#' 1.48-dollar backup discount yields a fee of 2.84 dollars.
#'
#' The regional sports network (RSN) initially supplies cable, DirecTV
#' and Dish. The representative market uses published averages for
#' distributor shares, retail prices and affiliate fees. The model uses
#' zero programming marginal cost, divides satellite subscribers by
#' the published 91:58 ratio and recovers distribution costs and
#' bargaining weights from the baseline observations.
#'
#' The \code{backup} and \code{discounted} cases both include an
#' alternative package without the RSN in each distributor's nest. Dropping
#' the RSN takes away four dollars of willingness to pay. A discount makes
#' that alternative more attractive, reducing how much the distributor
#' loses if talks fail. The example also freezes both satellite fees
#' within the same backup package model to isolate the contract change.
#' The bundled \code{fixed} and \code{exit} cases have no backup package.
#' In \code{exit}, losing the RSN removes the whole bundle. The resulting
#' 26.19-dollar negotiated fee is a stress test for weak disagreement
#' options. The cases match the same aggregate observations, but changing
#' the backup discount also changes the fitted package shares, costs and
#' bargaining weights. Only the fixed and negotiated fees within the
#' same backup calibration isolate the effect of renegotiation.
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
#' # Cable now owns the RSN. Programming costs zero at the margin.
#' # The network requires a positive internal valuation, so use a value near zero.
#' deal <- combine_counterfactuals(counterfactual(ownership = c(RSN = "cable")),
#'                                 chain_change(valuation = c(E1 = 1e-7)))
#' fees <- function(x) {
#'   fit <- specify_model(do.call(supply_chain, x))
#'   post <- vertical::simulate(fit, deal)
#'   chain_state(post)$delivered[c("E2", "E3")]
#' }
#' backup <- cableTV$cases$backup
#' frozen <- backup
#' satellite <- frozen$edges$id %in% c("E2", "E3")
#' frozen$edges$conduct[satellite] <- "outside"
#' frozen$edges$power[satellite] <- NA_real_
#' # Compare contracts with the same backup design, then vary the backup discount.
#' after <- rbind(fixedWithBackup = fees(frozen),
#'                negotiatedWithBackup = fees(backup),
#'                negotiatedWithDiscountedBackup = fees(cableTV$cases$discounted),
#'                negotiatedWithoutBackup = fees(cableTV$cases$exit))
#' colnames(after) <- c("DirecTV", "Dish")
#' round(rbind(before = rep(cableTV$fee, 2), after), 2)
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
#' A higher assumed concentrate margin gives the integrated bottler
#' more room to cut its own-brand prices. In the Coke case, relative to
#' Pepsi, a 5 percent margin predicts a 1.18 percent cut for Coke and a
#' 0.12 percent increase for Dr Pepper. At a 32 percent margin the same
#' model predicts a 7.47 percent cut and a 0.81 percent increase.
#'
#' The study estimates effects relative to products sold by nonintegrated
#' bottlers in the same store. For Coke's integration it reports -1.1
#' log points for Coke and +2.2 log points for Dr Pepper, where one log
#' point is 100 times a change in log price. The model uses the rival cola
#' as its comparison and the example reports the estimates in separate
#' tables.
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
#' approximate the published own-brand responses. That margin gives a much
#' smaller increase for Dr Pepper than the study reports, under their
#' respective comparison groups. The higher margin holds premerger
#' prices and shares fixed and illustrates the sensitivity of both effects.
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
#'   ratios <- chain_state(post)$prices[ids] / chain_state(fit)$prices[ids]
#'   # Each brand's change is the geometric mean across regular and diet.
#'   by_brand <- tapply(ratios, d$firm, function(x) sqrt(prod(x)))
#'   rival <- setdiff(c("C", "P"), brand)
#'   100 * (c(acquirer = by_brand[[brand]], drPepper = by_brand[["D"]]) /
#'            by_brand[[rival]] - 1)
#' }
#' model_changes <- function(deal, brand) {
#'   cases <- softDrinks[[deal]][c("matched", "intermediate")]
#'   result <- vapply(cases, effects, numeric(2), brand = brand)
#'   colnames(result) <- c("margin5Pct", "margin32Pct")
#'   round(result, 2)
#' }
#' # Model effects in percent, relative to the rival cola.
#' list(Coke = model_changes("Coke", "C"), Pepsi = model_changes("Pepsi", "P"))
#'
#' # Study estimates in log points, relative to nonintegrated bottlers.
#' with(softDrinks$targets, data.frame(
#'   acquirer = c(C = "Coke", P = "Pepsi")[brand],
#'   acquirerLogPoints = own, drPepperLogPoints = dr, row.names = NULL))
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
#' **Industry inputs.** The 2022 US paper mills industry (NAICS 322120)
#' spent 1,291 million dollars on gas and 1,234 million on electricity.
#' Each bill divided by its average price gives annual fuel use in billion
#' cubic feet and annual electricity purchases in TWh. To link the two
#' markets, multiply the gas share of US electricity generation (0.39)
#' by gas intensity (7.42 billion cubic feet per gas-fired TWh).
#' The direct-only case holds generation costs at their baseline level.
#'
#' **Model assumptions.** A representative paper producer sets price under
#' hypothetical Logit demand. The chosen inputs give the mill a one-half
#' baseline market share and an own-price elasticity of -4. The example
#' illustrates a propagation mechanism under those assumptions; the
#' energy survey does not estimate paper demand or markups. The mill uses
#' gas and electricity in fixed proportions and loses production if its
#' electricity agreement fails. Gas quotes are fixed. Generator margins
#' of 10, 20 and 30 percent are illustrative.
#'
#' **Units.** One model money unit is the industry's combined annual
#' energy bill of 2,525 million dollars. The model measures power in TWh.
#' Multiplying its delivered power price by the scale converts it to
#' million dollars per TWh, equivalent to dollars per MWh.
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
#' solve <- function(x, gas_edges = character()) {
#'   shock <- x$edges$id %in% gas_edges
#'   x$edges$price[shock] <- 1.10 * x$edges$price[shock]
#'   state <- chain_state(specify_model(do.call(supply_chain, x)))
#'   # Million dollars per TWh equals dollars per MWh.
#'   c(powerUSDperMWh = state$delivered[["electricity"]] * paperEnergy$scale,
#'     paperPrice = state$prices[["retail:paper"]], paperOutput = state$final[["paper"]])
#' }
#' linked <- paperEnergy$linked$middle
#' direct <- paperEnergy$direct$middle
#' report <- function(case, gas_edges) {
#'   before <- solve(case)
#'   after <- solve(case, gas_edges)
#'   c(powerUSDperMWh = after[["powerUSDperMWh"]],
#'     powerChangeUSDperMWh = after[["powerUSDperMWh"]] - before[["powerUSDperMWh"]],
#'     paperPriceChangePct = 100 * (after[["paperPrice"]] / before[["paperPrice"]] - 1),
#'     outputChangePct = 100 * (after[["paperOutput"]] / before[["paperOutput"]] - 1))
#' }
#' # Both cases start at the same prices and output. Only the generator's
#' # exposure to the same 10 percent gas price increase differs.
#' round(rbind(millOnly = report(direct, "direct"),
#'             millAndGenerator = report(linked, c("direct", "generation"))), 2)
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
#' The county exercise holds processing costs fixed and sells all cattle
#' to plants within 650 great-circle miles. It abstracts from indexed
#' contracts. Each eligible plant is more than 100 miles away, so the
#' paper's transport assumptions give the same 96.5 percent weight
#' retention for all shipments. With a common retention rate and no outside
#' option, a constant minus the retained-weight bid can act as a selling
#' price in the Logit model. A higher bid lowers that transformed price.
#'
#' **National data.** County sales are imputed where suppressed by dividing
#' the undisclosed state total equally among its suppressed counties. Alaska
#' and states with suppressed totals are excluded. The reconstructed
#' 34,625 links describe potential trades. The national audit compares
#' predicted bids and hauling distances with the paper and records
#' remaining differences.
#' \href{https://github.com/oligopod/vertical/blob/main/data-raw/spatialBeef.md}{National reconstruction, alternative weights and reproduction commands}.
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
#' county <- subset(x$counties, place == "Morrill County" & state == "NE")
#' # Great-circle distance from the county point to each plant town.
#' radians <- pi / 180
#' near <- cos(radians * county$lat) * cos(radians * x$plants$lat)
#' north <- sin(radians * (x$plants$lat - county$lat) / 2)^2
#' east <- sin(radians * (x$plants$lon - county$lon) / 2)^2
#' earthRadiusMiles <- 3958.76
#' miles <- 2 * earthRadiusMiles * asin(sqrt(north + near * east))
#' eligible <- miles <= 650
#' p <- x$plants[eligible, ]
#'
#' # The paper's long-haul shrink and freight rate per retail pound-mile.
#' retention <- 0.965
#' freightRate <- 0.00040583
#' freight <- freightRate * miles[eligible]
#' value <- retention * (x$wholesale - x$cost - x$costIncrement[p$plant]) - freight
#' # A common offset keeps transformed costs positive.
#' offset <- max(value) + 1
#' cost <- offset - value
#' markets <- data.frame(id = "cattle", size = 1, alpha = x$alpha, outside = FALSE)
#' products <- data.frame(id = p$plant, market = "cattle", owner = p$firm,
#'                        cost = cost, price = cost + 1 / x$alpha, delta = 0,
#'                        row.names = NULL)
#' fit <- specify_model(supply_chain(markets, products))
#' separate <- simulate(fit, counterfactual(ownership = setNames(p$plant, p$plant)))
#'
#' # Convert back to bids using the paper's 41.7 retail pounds per live cwt.
#' retailPoundsPerCwt <- 41.7
#' bids <- function(z) {
#'   price <- chain_state(z)$prices[paste0("retail:", p$plant)]
#'   unname(retailPoundsPerCwt * (offset - price) / retention)
#' }
#' commonBid <- bids(fit)
#' separateBid <- bids(separate)
#' increase <- separateBid - commonBid
#' # All bids and increases are dollars per live hundredweight.
#' result <- data.frame(p[c("firm", "city", "state")],
#'                      common = round(commonBid, 2),
#'                      separate = round(separateBid, 2),
#'                      increase = round(increase, 2), row.names = NULL)
#' result[order(increase, decreasing = TRUE), ]
"spatialBeef"
