#' Republic and Santek waste services in Chattanooga
#'
#' Republic acquired Santek, a rival in waste collection and disposal. A
#' collector can use its own landfill or negotiate a fee to use another
#' firm's facility. Each row pairs a collector with a disposal supplier.
#'
#' The example simulates the merger of the collection and disposal
#' businesses before any divestitures. It converts dollar margins to
#' fractions and excludes internal transfers from bargaining. The data
#' include only one collection margin. Each input share is a pair's volume
#' divided by total volume across the nine observed collector-disposal pairs.
#' This assigns all baseline volume to those pairs.
#'
#' The model pools collectors' bargaining weights by disposal supplier
#' (\code{constrain = "wholesaler"}). When Republic buys Santek, the fee
#' that Republic paid Santek becomes an internal transfer. Santek's fees
#' to rival collectors rise by about 89 percent and Waste Connections'
#' external fees rise by 22 percent. Section 4.2 of the paper reports
#' increases of 88 and 22 percent, respectively.
#'
#' Why does the average disposal price fall by 3.18 percent? The first
#' comparison weights each route by its share of volume in that period.
#' Both the transfer price and the mix of routes change. Holding premerger
#' volumes fixed gives a 9.26 percent increase across all routes and a
#' 63.88 percent increase on routes that remain external. The data do
#' not show how much volume was divested at each facility. See the
#' \href{https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/republic.md}{independent checks of weighting and divestitures}.
#'
#' On July 1, 2021, a federal court entered a final judgment requiring
#' divestitures, including collection and disposal assets in the Chattanooga
#' area.
#' \href{https://www.justice.gov/atr/case/us-and-state-alabama-v-republic-services-inc-and-santek-waste-services-llc}{DOJ case}.
#'
#' @format Nine rows. \code{disposal} and \code{collection} identify firms.
#' WasteConn denotes Waste Connections. \code{volume} is thousands of tons.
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
#' # Upstream disposal and downstream collection, each with its own period's volumes.
#' cbind(changePct = 100 * (average(FALSE) / average(TRUE) - 1),
#'       paperPct = c(up = -2.8, down = 12))
#'
#' # Disposal prices in dollars per ton. Separate internal transfers from rival fees.
#' before <- calcPrices(fit, pre = TRUE)$up
#' after <- calcPrices(fit, pre = FALSE)$up
#' external <- combine(d$disposal) != combine(d$collection)
#' status <- ifelse(d$disposal == d$collection, "self-supply",
#'                  ifelse(external, "external", "newly internal"))
#' data.frame(d[c("disposal", "collection")], status, before, after,
#'            changePct = 100 * (after / before - 1), row.names = NULL)
#'
#' # Price indices hold the same volumes on both sides of the comparison.
#' tons <- d$volume[external]
#' 100 * c(allPre = calcPriceDelta(fit, market = TRUE, index = "laspeyres")$up,
#'         allPost = calcPriceDelta(fit, market = TRUE, index = "paasche")$up,
#'         externalPre = sum(tons * after[external]) / sum(tons * before[external]) - 1)
"republicSantek"

#' Tempur Sealy, Mattress Firm and raising rivals' costs
#'
#' Mattress manufacturer Tempur Sealy acquired Mattress Firm, a retailer.
#' If Tempur Sealy raises the wholesale price it charges a rival retailer,
#' some shoppers may switch to Mattress Firm. The example measures this
#' incentive to raise rivals' costs (RRC) while both manufacturers continue
#' to supply both retailers.
#'
#' The court denied a preliminary injunction on January 31, 2025. The
#' FTC dismissed its complaint on April 11, 2025.
#' \href{https://www.ftc.gov/legal-library/browse/cases-proceedings/231-0016-tempur-sealy-international-inc-mattress-firm-group-inc-matter}{FTC case}.
#'
#' Third-party mattresses sold at Mattress Firm accounted for 8.8 percent
#' of US unit sales at or above 2,000 dollars. That share measures sales at
#' risk if Mattress Firm drops those products. The FTC expert modeled five
#' scenarios for suppliers' access to Mattress Firm. The court rejected
#' that model. The example keeps access open, so its price changes answer
#' a different question from the FTC expert's foreclosure benchmarks.
#'
#' The example groups private labels with Tempur Sealy, combines rival
#' suppliers and treats all other stores as one competing retailer. It
#' varies Tempur Sealy's assumed share of sales at that retailer (\code{mix}).
#' The low scenario assigns the entire combined 16.3 percent to Tempur
#' Sealy and uses the opinion's 24.8 percent wholesale share on the same
#' basis. This implies a mix of about 11.35 percent. Private labels and
#' differences in share definitions make this an illustrative calculation.
#'
#' At a mix of 25 percent, the retail price of Tempur Sealy mattresses
#' rises 1.97 percent at the competing retailer and falls 10.47 percent at
#' Mattress Firm. Integration lets the firm earn both margins on its own
#' sales. Across all four products the retail price index falls 3.78 percent
#' using postmerger volumes. Compensating variation (\code{CV}) is in dollars
#' per potential buyer. A negative value indicates a consumer gain. See
#' the \href{https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/tempur.md}{independent checks of substitution and bargaining assumptions}.
#'
#' The public exhibits do not identify prices, margins or bargaining
#' weights for each supplier and retailer pair. The example assumes a 20
#' percent outside share, retail and wholesale prices of 3,000 and 1,500
#' dollars, a 30 percent supplier margin and a Logit price coefficient of
#' -0.002. Multiproduct Bertrand pricing determines retail margins.
#' A retailer-only sensitivity at fixed wholesale prices charges Mattress
#' Firm the internal transfer and includes TS profits on sales to Other.
#' This divisional incentive can change the sign of the retail response.
#' To cancel the transfer while holding external contracts fixed, use
#' \code{chain_level = "retailer", retailer_objective = "consolidated"}.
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
#' # Published access scenarios. Below, access is maintained and wholesale prices adjust after integration.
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
#'   data.frame(mix = otherMix,
#'              tsWholesaleOtherPct = 100 * change$up[other],
#'              tsRetailOtherPct = 100 * change$down[other],
#'              tsRetailMFPct = 100 * change$down[mf],
#'              wholesaleIndexPct = 100 * market$up,
#'              retailIndexPct = 100 * market$down,
#'              cvDollars = CV(fit))
#' }
#' low <- with(as.list(tempurSealy$shares), (0.248 - combined) / otherRetailers)
#' do.call(rbind, lapply(c(low, 0.25, 0.40, 0.55), rrc))
"tempurSealy"

#' Mergers across labor and product markets
#'
#' Five illustrative networks separate competition for workers from
#' competition for customers. Firms F1 and F2 are the proposed merging parties.
#'
#' In both, firms hire and sell in one region. In labor_only, firms F1
#' and F2 hire locally but sell in separate product markets. In product_only,
#' all firms sell together and each hires in just one of two regions, with
#' F1 and F2 in different regions. In asymmetric, only F1 hires locally.
#' In parties_single_home, F1 and F2 hire in different regions and the three
#' rivals hire in both. Each establishment sells a distinct product.
#'
#' The first two layouts use hospital benchmarks. The third uses Colombian
#' manufacturing benchmarks. The last two reuse the both benchmark.
#' Establishments start with one worker and one unit of output. Divide
#' employment and sales equally within each market after reserving 52 percent
#' of employment and the indicated fraction of sales for outside options.
#' Wages and margins are normalized by the reference price. Logit price
#' sensitivity matches the reference margin at the mean owner share across
#' establishments. Each owner's combined share determines its markup.
#'
#' Use sc_labor_bargain to negotiate wages. Set update = FALSE to
#' hold alternative earnings fixed while wages adjust. Pass the original
#' supply chain to specify_model to hold wages themselves fixed.
#' All establishment assignments and shares are illustrative.
#'
#' @format A list with two elements. The anchors table reports separate medians
#' of price, unit margin and wage in 100,000 US dollars per worker, the
#' product outside share and the displacement probability. Each entry in
#' cases contains a jobs table for sc_labor followed by the markets, products,
#' categories and edges tables for supply_chain.
#' @source Hosken, Larson-Koester and Taragin, Labor and Product Market Effects
#' of Mergers. Market configurations and replication summary tables for
#' 2006 US hospitals and 1991 Colombian manufacturing.
#' @examples
#' x <- laborNetworks$cases$labor_only
#' post <- sc_labor_bargain(x, c(J2 = "F1"), .88 * x$jobs$wage)
#' 100 * (post$jobs$wage / x$jobs$wage - 1)
#'
#' # In the asymmetric case F2 owns two establishments.
#' x <- laborNetworks$cases$asymmetric
#' fit <- specify_model(do.call(supply_chain, x[-1]))
#' ids <- x$jobs$id[x$jobs$owner == "F2"]
#' deal <- counterfactual(ownership = setNames(rep("F1", length(ids)), ids))
#' post <- vertical::simulate(fit, deal)
#' chain_state(post)$prices
"laborNetworks"

#' Coal procurement at two Tennessee Valley Authority plants
#'
#' Six suppliers deliver coal to Kingston and Shawnee. Three serve
#' both plants. Compare how a change in a shared supplier's delivered price
#' affects each plant's fuel bill at the 2023 generation mix.
#'
#' Multiply each delivery's tonnage by its heat content, then multiply
#' by its fuel cost in cents per MMBtu and divide by 100. Aggregate heat
#' and expenditure separately by plant and supplier. Annual purchases can
#' differ from coal burned because of inventories.
#'
#' For each elasticity (1.1, 2 or 5), CES weights are proportional to
#' expenditure shares times delivered prices raised to the elasticity minus
#' one. The requirement matches annual procurement expenditure per MWh
#' divided by the CES price index. The load product takes the two plants'
#' outputs in fixed proportions. Its trial price, demand and internal prices
#' are normalizations that hold generation fixed in chain_flows. Replace
#' the delivered quotes without recalibrating the weights.
#'
#' Use this example for conditional sourcing. Supplier margins, dispatch
#' behavior and retail demand are unspecified. A strategic price equilibrium
#' would require additional assumptions.
#'
#' @format A list with receipts, generation and cases. The nine receipts rows
#' identify each plant, supplier and edge. Heat received (heat) is in MMBtu,
#' dollars is total delivered cost, price is dollars per MMBtu and share is
#' the fraction of plant coal expenditure. The generation table gives plant
#' IDs and coal-fired net generation (plantMWh). Each case contains four
#' tables ready for supply_chain, keyed by the assumed CES elasticity.
#' @source US Energy Information Administration, Form EIA-923, 2023 final
#' revision, pages 1 and 5 of the schedules 2 through 5 workbook, plants
#' 3407 and 1379, operator 18642.
#' \url{https://www.eia.gov/electricity/data/eia923/archive/xls/f923_2023.zip}
#' @examples
#' d <- coalPower$receipts
#' bill <- function(x, increase) {
#'   i <- match(d$edge, x$edges$id)
#'   x$edges$price[i] <- d$price * (1 + increase * startsWith(d$supplier, "NAVAJO "))
#'   f <- chain_flows(do.call(supply_chain, x))
#'   tapply(f$flows[d$edge] * x$edges$price[i], d$plant, sum)
#' }
#' # Percentage changes in plant coal bills for a ten percent quote increase.
#' sapply(coalPower$cases, function(x) 100 * (bill(x, .10) / bill(x, 0) - 1))
"coalPower"

#' Electricity sales and pumped storage in the TVA system
#'
#' Trace 2023 coal purchases through two generating plants and the Tennessee
#' Valley Authority grid. Change pumping efficiency at Raccoon Mountain
#' while keeping final deliveries and the gross generation mix fixed.
#'
#' Start with coalPower at CES elasticity 2. Deliveries include losses
#' and own use as a balancing item. Add pumping to reported disposition to
#' recover gross grid supply because net generation already deducts pumping.
#' The residual covers all sources except the two coal plants and storage
#' generation. Grid inputs are required in fixed proportions. Storage
#' requires pumping MWh per generated MWh and returns electricity to the grid.
#'
#' The example uses chain_flows at observed annual average sales prices.
#' Separate terminal markets have normalized demand to reproduce quantities.
#' The balancing item and internal transfers have unit quotes. Only coal
#' procurement has substitution across suppliers. This annual exercise
#' does not model hourly dispatch, storage arbitrage or strategic tariffs.
#'
#' @format A list with deliveries by channel (MWh and dollars), pumping and
#' generation at the storage plant (MWh), and a network for supply_chain.
#' @source US Energy Information Administration, calendar year 2023.
#' Form EIA-861, Operational Data and Sales to Ultimate Customers, utility
#' 18642, bundled service summed across states.
#' \url{https://www.eia.gov/electricity/data/eia861/}
#' Form EIA-923, Page 1 Energy Storage, plant 6151, and coalPower sources.
#' \url{https://www.eia.gov/electricity/data/eia923/}
#' @examples
#' x <- tvaGrid$network
#' base <- chain_flows(do.call(supply_chain, x))
#' i <- x$categories$category == "pumping"
#' x$categories$requirement[i] <- .95 * x$categories$requirement[i]
#' after <- chain_flows(do.call(supply_chain, x))
#' after$quantities["grid"] - base$quantities["grid"]
"tvaGrid"

#' A cable operator acquires a regional sports network
#'
#' Compare alternative outcomes if a satellite distributor fails to
#' reach a carriage agreement. The representative market uses published
#' averages and illustrative contracts.
#'
#' The regional sports network (RSN) initially supplies cable and two
#' satellite distributors. Split the combined satellite share in the
#' ratio 91 to 58. Use the rival affiliate fee for all three contracts,
#' zero programming marginal cost and a Logit price slope of 0.08 in
#' absolute value. Infer distribution costs and bargaining weights so
#' all cases match aggregate distributor shares, prices and starting fees.
#'
#' In fixed, satellite fees stay constant. In backup and discounted,
#' each distributor also offers a version without the RSN in the same
#' nest. Assume a four dollar willingness to pay for sports, nest scale
#' 0.04 and a price discount of zero or 1.48 dollars respectively.
#' The backup is available even before disagreement. In exit, losing
#' the RSN removes the entire bundle. Use this extreme assumption only
#' as a stress test. The example uses a near-zero internal transfer price
#' after integration. Carriage decisions and regional heterogeneity in
#' the paper are outside this illustration.
#'
#' @format A list of distributor shares, monthly prices in dollars, the fee per
#' subscriber in dollars, and four cases ready for supply_chain.
#' @source Crawford, Lee, Whinston and Yurukoglu (2018), The Welfare Effects
#' of Vertical Integration in Multichannel Television Markets, Tables
#' III, A.I and A.VIII. \url{https://web.stanford.edu/~ayurukog/ECTA14031.pdf}
#' @examples
#' deal <- combine_counterfactuals(counterfactual(ownership = c(RSN = "cable")),
#'                                 chain_change(valuation = c(E1 = 1e-7)))
#' fees <- function(x) {
#'   fit <- specify_model(do.call(supply_chain, x))
#'   post <- vertical::simulate(fit, deal)
#'   rivals <- c("E2", "E3")
#'   100 * (chain_state(post)$delivered[rivals] / cableTV$fee - 1)
#' }
#' sapply(cableTV$cases[c("fixed", "backup")], fees)
"cableTV"

#' Soft drink bottler integration and rival brands
#'
#' A concentrate producer acquires a bottler that also sells Dr Pepper.
#' Vary the upstream margin while preserving premerger prices and shares.
#'
#' Use treated pre-integration means for each regular and diet pair.
#' Fit one Logit slope by least squares to six external own elasticities.
#' Unmodeled products form the outside option. Use a common concentrate
#' quote of 1.59 dollars per 288 ounces. Each product requires its own
#' concentrate. The bottler sets consumer prices without a separate retail
#' stage. A lost agreement removes that product. Recompute bargaining
#' weights at each assumed upstream margin to match the initial fees.
#'
#' After integration the acquirer owns all four bottler products.
#' Its own concentrate transfers at cost. The two Dr Pepper fees remain
#' negotiated. The five percent margin (matched) was chosen to approximate
#' own-brand responses. The other margins are sensitivity assumptions.
#' None is an estimated incremental margin. Compare changes in log prices
#' times 100 relative to the other cola brand with the within-store
#' estimates in targets (own and dr). The illustration does not reproduce
#' the scanner panel, regression weights or fixed effects.
#'
#' @format A list with inputs and lopez (product id, firm, price p in dollars
#' per 12 ounces, unit share s and own elasticity elast), fitted demand slope
#' alpha, concentrate quote, assumed margins, published comparison targets
#' and four scenarios each for Coke and Pepsi. Each scenario contains
#' network tables, new ownership and internal transfer valuation.
#' @source Luco and Marshall (2020), The Competitive Impact of Vertical
#' Integration by Multiproduct Firms, Tables 2 and 6, column 2.
#' \url{https://g-marshall.github.io/soda_vi.pdf}
#' Lopez, Liu and Zhu (2013), Tables 1 and 3.
#' \url{https://ageconsearch.umn.edu/record/155327/files/wp18.pdf}
#' Yoffie and Kim (2010), Cola Wars Continue, Exhibit 5.
#' @examples
#' effects <- function(x) {
#'   fit <- specify_model(do.call(supply_chain, x$network))
#'   deal <- combine_counterfactuals(counterfactual(ownership = x$ownership),
#'                                   chain_change(valuation = x$valuation))
#'   post <- vertical::simulate(fit, deal)
#'   d <- softDrinks$inputs
#'   ids <- paste0("retail:", d$id)
#'   dl <- 100 * log(chain_state(post)$prices[ids] / chain_state(fit)$prices[ids])
#'   by_brand <- tapply(dl, d$firm, mean)
#'   by_brand - by_brand[["P"]]
#' }
#' # For the Coke acquisition, Pepsi is the comparison brand.
#' sapply(softDrinks$Coke[c("matched", "intermediate")], effects)
"softDrinks"

#' Direct and indirect natural gas purchases by US paper mills
#'
#' A mill buys gas directly and negotiates an electricity price with
#' a generator that also buys gas. Compare a gas price increase along
#' each path with a benchmark that fixes generation costs.
#'
#' The 2022 US paper mills industry (NAICS 322120) spent 1291 million
#' dollars on gas and 1234 million on electricity. Divide each bill by
#' its average price to obtain billion cubic feet and TWh per baseline
#' year of output. Approximate the gas input per TWh of purchased power
#' by the US electric power sector gas share (0.39) times gas intensity
#' (7.42 billion cubic feet per gas-fired TWh). Ignore transmission losses.
#' The direct cases replace this input with its original cost.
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
#' divided by the two parties' combined margins. Assume generator margins
#' of 10, 20 or 30 percent of electricity revenue. These conduct and demand
#' assumptions illustrate how a shock propagates. Only the energy bills
#' and energy price inputs are industry benchmarks.
#'
#' @format A list with bills (annual million dollars), quotes (gas in dollars per
#' thousand cubic feet and electricity in dollars per MWh), scale (combined
#' bill in million dollars), assumed generator margins and two lists of
#' supply_chain inputs, linked and direct. Each list has low, middle and
#' high margin cases.
#' @source US Energy Information Administration, 2022 Manufacturing Energy
#' Consumption Survey, Tables 7.1 and 7.9.
#' \url{https://www.eia.gov/consumption/manufacturing/data/2022/}
#' National generation mix, fuel intensity and gas price for electric power
#' in 2022.
#' \url{https://www.eia.gov/todayinenergy/detail.php?id=55960}
#' \url{https://www.eia.gov/tools/faqs/faq.php?id=667}
#' \url{https://www.eia.gov/dnav/ng/ng_pri_sum_a_epg0_peu_dmcf_a.htm}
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
#' rbind(base = run(x), mill_only = run(x, "direct"),
#'       generator_only = run(x, "generation"), both = run(x, both),
#'       without_link = run(paperEnergy$direct$middle, both))
"paperEnergy"

#' Spatial competition for US fed cattle in 2022
#'
#' Reconstruct potential county-to-plant trading relationships and compare
#' procurement bids under common and separate plant ownership.
#'
#' Allocate the difference between each state total and its disclosed
#' county sales equally across its suppressed counties. This imputes 572
#' counties. The sample excludes Alaska and states with suppressed totals.
#' Use Census internal points for counties and plant towns. The 650-mile
#' great-circle cutoff gives 34,625 possible bids versus 34,669 in the
#' paper. These links describe opportunities to trade. Actual shipments
#' are unobserved. Positive capacities from supplementary Table S1 total
#' 106,334.5 head per day versus 106,565 in Table 1.
#'
#' The national reconstruction does not replicate Tables 3 and 4.
#' With published parameters and weights equal to total purchases,
#' the mean nominal bid is 145.93 dollars per live hundredweight, the
#' mean haul is 97.4 miles and the markdown is 2.41 dollars. The paper
#' reports 142.66, 152 and 3.69, respectively. Weighting only by spot
#' purchases gives 107.8 miles. Refitting price sensitivity and base
#' cost to price and distance gives 22.32 and 0.3625, but predicts a
#' 4.47 dollar markdown. The data retain the published parameters.
#'
#' If bids, markdowns, capacity effects and distances use the same
#' weights, the paper's reported means imply freight of 3.29 dollars per
#' live hundredweight. At 152 miles the published freight formula permits
#' at most 2.67 dollars. The original weighting and pricing conventions
#' remain unresolved. See the
#' \href{https://github.com/oligopod/vertical/blob/main/data-raw/spatialBeef.md}{national reconstruction}
#' for the calculation, alternative weights and reproduction commands.
#'
#' The example isolates the ownership component of the markdown in
#' Morrill County, Nebraska. It holds processing costs fixed and omits
#' indexed contracts. Every eligible plant is at least 100 miles away,
#' so all retain the same fraction of live weight. With no outside good,
#' using five minus the retained-weight bid as a selling price preserves
#' shares and scales profits by a common positive factor. This argument
#' may fail when a firm operates plants with different retention rates.
#' The national capacity and contract model is separate from this example.
#'
#' @format A list with seven elements.
#' \describe{
#'   \item{plants}{43 operating plants. The unique key is \code{plant}.
#'   Columns give firm, city, state, daily capacity in head, Census place
#'   ID and latitude and longitude in degrees. Plants can share a place ID.}
#'   \item{counties}{1,993 counties in 39 states with state, five-digit
#'   FIPS ID, annual fed cattle sales in head, a logical imputation flag,
#'   county name, coordinates in degrees and contracting region.}
#'   \item{alpha}{Published logit price sensitivity per dollar per retail pound.}
#'   \item{cost, wholesale}{Base marginal processing cost and wholesale
#'   beef price in dollars per retail pound.}
#'   \item{costIncrement}{Additional marginal processing cost per retail
#'   pound by plant, calculated in the national reconstruction using the
#'   published parameters. Treat these modeled values as fixed in the example.}
#'   \item{contracts}{Share of supply committed under contracts by region
#'   from supplementary Table S3. Index by \code{counties$region}.}
#' }
#' @source Moschini and Smith, Spatial price competition and buyer power in the
#' U.S. beef packing industry, \doi{10.1111/ajae.70003}.
#' \url{https://www.card.iastate.edu/files/publications/pdf/25WP673.pdf}
#' USDA Census of Agriculture, cattle on feed sold for slaughter.
#' \url{https://www.nass.usda.gov/Publications/AgCensus/2022/}
#' US Census Bureau Gazetteer files, 2022, with 2021 Connecticut counties.
#' \url{https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html}
#' @examples
#' x <- spatialBeef
#' xyz <- function(d) {
#'   y <- d$lat * pi / 180
#'   a <- d$lon * pi / 180
#'   cbind(cos(y) * cos(a), cos(y) * sin(a), sin(y))
#' }
#' county <- subset(x$counties, id == "31123")
#' miles <- 3958.76 * acos(drop(tcrossprod(xyz(x$plants), xyz(county))))
#' i <- which(miles <= 650)
#' stopifnot(min(miles[i]) >= 100)
#' p <- x$plants[i, ]
#' r <- .965
#' value <- x$wholesale - x$cost - x$costIncrement[p$plant] -
#'   .00040583 * miles[i] / r
#' markets <- data.frame(id = "cattle", size = 1, alpha = x$alpha, outside = FALSE)
#' products <- data.frame(id = p$plant, market = "cattle", owner = p$firm,
#'                        cost = 5 - r * value, price = 5 - r * value + .025,
#'                        delta = 0, row.names = NULL)
#' fit <- specify_model(supply_chain(markets, products))
#' plan <- counterfactual(ownership = setNames(p$plant, p$plant))
#' apart <- simulate(fit, plan)
#' # Bids in dollars per live hundredweight
#' bids <- function(z) {
#'   price <- chain_state(z)$prices[paste0("retail:", p$plant)]
#'   41.7 * (5 - price) / r
#' }
#' head(cbind(common = bids(fit), separate = bids(apart)))
"spatialBeef"
