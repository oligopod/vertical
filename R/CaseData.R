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
#' Each average uses the volume shares from the corresponding equilibrium,
#' so changes reflect shifts in volume as well as prices. Compare the
#' results with the paper's simulations in Section 4.2. The data do not
#' show the volume divested at each facility.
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
#' cbind(changePct = 100 * (average(FALSE) / average(TRUE) - 1),
#'       paperPct = c(up = -2.8, down = 12))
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
#' scenarios for suppliers' access to Mattress Firm. The court questioned
#' that model. The RRC example below examines a separate question about
#' wholesale prices.
#'
#' The example groups private labels with Tempur Sealy, combines rival
#' suppliers and treats all other stores as one competing retailer. It
#' varies Tempur Sealy's assumed share of sales at that retailer and
#' reports the wholesale and retail price changes for its mattresses there.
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
#' @source U.S. District Court for the Southern District of Texas (2025), FTC v. Tempur Sealy, No. 4:24-cv-02508, Document 515, p. 80
#' (PDX5, slide 46) and pp. 92-93 (Exhibits 5976 and 5977),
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
#'   # Track the same TS product at the independent retailer in both states.
#'   j <- supplier == "TS" & retailer == "Other"
#'   change <- calcPriceDelta(fit)
#'   100 * c(wholesale = change$up[j], retail = change$down[j])
#' }
#' mix <- c(0.25, 0.40, 0.55)
#' data.frame(mix, t(vapply(mix, rrc, numeric(2))))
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
#' The supply chain holds wages fixed. Use sc_labor separately to measure
#' recaptured product profits and lost job alternatives at fixed prices,
#' shares and wages. Neither calculation solves the joint wage bargain.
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
#' jobs <- x$jobs
#' jobs$owner[jobs$owner == "F2"] <- "F1"
#' sc_labor(jobs, "J1", displacement = .12)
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
