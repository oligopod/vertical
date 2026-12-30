\name{supply_chain}
\alias{supply_chain}
\alias{chain_change}
\alias{chain_state}
\alias{chain_flows}
\alias{SupplyChainFit-class}
\alias{SupplyChainResult-class}
\alias{specify_model.SupplyChainDAG}
\alias{calibrate_model.SupplyChainDAG}
\alias{simulate,SupplyChainFit-method}
\alias{simulate,SupplyChainResult-method}
\alias{simulate_steps,SupplyChainFit-method}
\alias{validate_counterfactual,SupplyChainFit-method}
\alias{comparison_data,SupplyChainResult-method}
\alias{show,SupplyChainFit-method}
\alias{show,SupplyChainResult-method}
\title{Simultaneous pricing and sourcing across a network of markets}
\description{
How would losing a supplier affect the price of a finished product?
Each edge represents a way for a buyer to obtain an input. Firms choose
prices or quantities simultaneously.

\tabular{ll}{
  \strong{Task} \tab \strong{Function} \cr
  Define markets, products and supply links \tab \code{supply_chain()} \cr
  Calculate flows at the supplied prices \tab \code{chain_flows()} \cr
  Solve for prices with known costs \tab \code{specify_model()} \cr
  Recover costs from observed prices and other inputs \tab \code{calibrate_model()} \cr
  Add or remove a supplier link \tab \code{chain_change()} \cr
  Change ownership, costs or tariffs \tab \code{counterfactual()} \cr
  Solve the proposed scenario \tab \code{simulate()} \cr
  Inspect prices, shipments and profits \tab \code{chain_state()}
}

For example, use \code{chain_change(disconnect = "c")} to remove
contract \code{c}. Pass that change to \code{simulate()} with the fitted
network, then compare \code{chain_state()} before and after the loss.
}
\usage{
supply_chain(markets, products, categories = data.frame(), edges = data.frame(),
             estimate = FALSE, variant = NULL, ownerPre = NULL, circular = FALSE,
             models = NULL)

\method{specify_model}{SupplyChainDAG}(spec, ...)

\method{calibrate_model}{SupplyChainDAG}(spec, observations = NULL, ...,
                                      recover = NULL, constrain = "global")

chain_change(connect = NULL, disconnect = NULL, restore = NULL,
             add_markets = NULL, add_products = NULL, add_categories = NULL,
             drop_categories = NULL, valuation = NULL, label = NULL)

chain_flows(spec)

chain_state(object, pre = FALSE)
}
\arguments{
\item{markets}{A data frame with unique character \code{id} or a
directed \code{igraph} with one vertex per market. Final markets
need positive \code{size} and \code{alpha}. For seller Logit these are market
volume and the magnitude of price sensitivity. Mean utility is
\eqn{\delta - \alpha p}. The slope on price is \eqn{-\alpha}, which is
the signed coefficient used by ordinary seller Logit models in
\pkg{antitrust} and by two-tier Logit bargaining calibration.
For CES they are total expenditure and the
between-nest substitution elasticity (\code{gamma} in antitrust, greater
than one). Use NA for both in input-only markets. Logical
\code{outside} defaults to TRUE. With FALSE, final customers choose among
available products only. At least one must survive disagreement and the
pricing equilibrium requires at least two owners in that market except under \code{"moncom"}.
Set \code{demand} to \code{"logit"} (default), \code{"logit_nests"},
\code{"ces"} or \code{"ces_nests"}. Both CES families require supplied
demand parameters. Flat CES supports Bertrand and monopolistic
competition (\code{"moncom"}). Nested CES requires Bertrand pricing.
Set \code{supply} to \code{"bertrand"} (default), \code{"cournot"}
(requires an outside good and supplied demand), or \code{"auction2nd"}
(flat Logit only). For flat Logit or CES, \code{"moncom"} gives
monopolistic competition. Input-only markets have derived demand. Leave their
selectors missing for mixed contracts or set \code{supply} to
\code{"bertrand"} or \code{"moncom"} for posted offers or \code{"bargain"}
for negotiation. Internal valuations and outside quotes can coexist with
these rules.}
\item{models}{Optional list of model selections named by market ID.
Use \code{antitrust::model_spec()} for compatible final-market rules
or \code{"bargain"} or \code{"moncom"} for an input market. Selections must agree with
any explicit fields in \code{markets}. Set the fields directly for
nested Cournot. See the market models section for joint pricing.}
\item{ownerPre}{Optional vector of firm IDs, one per product across all
markets. Name it by unique product ID or supply it in product row order.
Use the same firm ID for common control. If the product table also has
an owner column both sources must agree.}
\item{products}{Data frame with character \code{id}, \code{market} and
\code{owner} (optional with \code{ownerPre}), and physical unit \code{cost}.
Use nonnegative costs except for signed auction costs or retained fitted costs.
Set \code{delta} to the Logit mean utility intercept or the log of
the positive CES weight (\code{log(meanval)}). Bertrand, moncom and Cournot products
also require a positive starting \code{price}. Auction payments are computed
and may be omitted when supplying primitives. Use NA for both fields on
input-only products. Nested products need a character \code{nest} and a
common \code{sigma} within each market and nest. For nested Logit this is
a dissimilarity parameter in (0,1]. For nested CES it is a substitution
elasticity at least as large as \code{alpha}. \code{active} defaults to TRUE.}
\item{categories}{Data frame with \code{product} (buyer product ID),
\code{category}, \code{model} (ces or logit), positive \code{requirement}
per unit of output (default 1) and \code{elasticity} (CES substitution
elasticity above one or positive Logit price sensitivity). Logit uses a
cost shift \code{K} (default zero) at least log-sum-exp of mean utilities
divided by the slope, unless \code{signed = TRUE} permits a signed
sourcing adjustment. Categories are required in fixed proportions.}
\item{edges}{Data frame with character \code{id}, \code{input} and
\code{output} (product IDs), \code{category}, positive net starting
\code{price} and either a positive CES \code{weight} or Logit
\code{meanval}. Give the other parameter NA. \code{conduct} defaults to
\code{"posted"} unless the input market selects bargaining. Use the same \code{control} ID for one common quote
across buyers of the same product (defaults to the edge ID). Use
\code{"outside"} for fixed quotes, \code{"internal"} for fixed resource
valuations under common ownership, or \code{"bargain"} with buyer
\code{power} strictly between zero and one for a bilateral agreement.
For upstream \code{"cournot"} use \code{\link{sc_cournot}} separately.
Delivered price equals net price divided by one minus \code{tariff},
plus \code{duty}. Both default to zero. Tariff rates are finite and below one.
A negative rate is an ad valorem subsidy. The duty ledger records a negative
amount when there is no offsetting specific duty. Specific duties are nonnegative.
\code{active} defaults to TRUE.}
\item{circular}{Set TRUE to allow cycles between markets or products, including
within-market supply and internal self-use. The default requires a market
DAG. Circular production requires supplied primitives. It cannot be used
with \code{estimate = TRUE}.}
\item{estimate}{Use TRUE to build a bargaining specification for estimation.
Supply observed retail and edge prices, ownership, categories and market
sizes. Omit product costs, final utilities, demand slopes and bargaining
weights. See \code{\link{network_bargaining}} for examples.}
\item{variant}{For two-tier estimation, use \code{"standard"} for Bertrand
or \code{"auction2nd"} for second-score auctions. Defaults to Bertrand.}
\item{observations}{Data frame with one row per edge. Supply \code{edge}
(edge ID), retail \code{shares}, retail \code{margins} and supplier
\code{marginsUp}. Both margins are fractions of the corresponding price.
Add a \code{nests} column for nested Logit.}
\item{constrain}{Pool bargaining weights by \code{"global"},
\code{"wholesaler"}, \code{"retailer"} or \code{"pair"}.}
\item{spec}{The network returned by \code{supply_chain}.}
\item{recover}{Character IDs of products whose physical costs are to
be inferred from observed retail and posted prices. Provide starting
costs for these products, holding all other primitives fixed.}
\item{...}{Named solver controls \code{tol} and \code{gain_tol}
(default \code{1e-7}), \code{maxit} (default 100), \code{solver} and
\code{warm_start}. See the solver controls section for choices.}
\item{connect}{New edge rows. A \code{share} can replace a weight or
mean utility. It is a CES spending share or Logit unit share at reference
prices, before simultaneous shocks. Use \code{reference_price} to
supply the new link's delivered reference price or omit it to use the
starting quote with its duties. Set \code{preserve_cost = TRUE} for
all additions to a category to preserve its previous reference cost.}
\item{disconnect,restore}{Character edge IDs to disable or reactivate.}
\item{add_markets,add_products,add_categories}{New rows with the same
schema as the corresponding constructor arguments.}
\item{drop_categories}{Data frame with \code{product} and \code{category}.
Removes the physical requirement and all associated edges.}
\item{valuation}{Positive net resource valuations named by internal edge
ID. Supply these when ownership makes a posted or negotiated link internal.
Separation restores its saved external terms.}
\item{label}{Optional step label.}
\item{object}{A supply-chain fit, result or counterfactual path.}
\item{pre}{Return the preceding state for a result, or the original
baseline for a path, instead of the last solved state.}
}
\details{
Use \code{specify_model()} with supplied demand, cost and sourcing
primitives. To recover selected physical costs from observed retail
and posted input prices, pass those product IDs as \code{recover} to
\code{calibrate_model()}. This solves a linear system and checks
identification and consistency. Supply auction product costs directly.

For observed two-tier bargaining, set \code{estimate = TRUE} and
pass an observations table to \code{calibrate()} or
\code{calibrate_model()}. See \code{\link{network_bargaining}}.
}
\section{Market models}{
\describe{
  \item{Logit}{Multiply the Logit share by \code{size} to obtain
  final sales. The optional outside good has zero mean utility. When
  comparing surplus without an outside good, use the same utility
  normalization across scenarios.}
  \item{CES}{Multiply the expenditure share by \code{size} and divide
  by price to obtain physical sales. The optional outside good has unit
  price and weight. For a final-only market it enters both expenditure
  and unit shares. Compensating variation is initial expenditure times
  the proportional change in the price index.}
  \item{Monopolistic competition}{Each product represents many small
  sellers. A seller treats the price index and market activity as fixed.
  For unit cost \eqn{c}, including purchased inputs, the optimal price is
  \eqn{c + 1/\alpha} under flat Logit and \eqn{c\alpha/(\alpha-1)}
  under flat CES. Use supplied demand parameters. Common ownership alone
  leaves these markups unchanged. Changes to costs, internal transfer
  prices and available suppliers can still change prices. The solver
  checks each markup equation directly. Portfolio deviations apply only
  to strategic decisions.}
  \item{Second-score auctions}{A bid equals physical cost plus the cost
  of the input bundle. Logit shares evaluated at bids are winning
  probabilities. With owner win probability \eqn{S}, expected markup
  conditional on winning is \eqn{-\log(1-S)/(\alpha S)}. Buyer surplus
  equals inclusive value less expected bidder rents. During bargaining,
  a transfer deviation holds wins and payments fixed. Disagreement
  recomputes wins with surviving payments fixed.}
  \item{Cournot}{Final firms choose sales. In deviations and failed
  negotiations, surviving rivals hold quantities fixed and prices
  clear the market again.}
}

Market selectors apply to final sales, including products sold both to
consumers and as inputs. Use edge \code{conduct} for intermediate sales.

For an input-only market with \code{supply = "moncom"}, a posted supplier
takes the buyer's category index and output as fixed. Let \eqn{a} be the
category's \code{elasticity}, \eqn{t} the buyer-price tariff fraction and
\eqn{d} the per-unit duty. Net quotes are \eqn{c + (1-t)/a} under Logit
and \eqn{(ac + (1-t)d)/(a-1)} under CES. A shared quote requires the
same perceived demand slope as a function of price for every buyer.
Use separate control IDs when the category or tax terms imply different
slopes. A dual-use market's supply selector governs only final sales.

For joint pricing use \code{coordination::coalition_spec("logit", c("x", "y"))}
with all final product IDs of the participating owners in that market.
The group sets those prices to maximize members' combined network
profits. Other decisions remain separate. Joint pricing leaves ownership
and contract terms unchanged. It does not test whether firms can sustain
the agreement over time. For custom final demand,
derivatives and disjoint Bertrand groups, see
\code{antitrust::network_model()}.
}
\section{Sourcing and contracts}{
An \code{igraph} arc runs from supplier market to buyer market. Use
vertex names for market IDs, with \code{id} attributes or vertex
numbers as fallbacks. Set \code{size}, \code{alpha} and \code{outside}
as vertex attributes in the units of the market table.

The edge table must cover exactly the supplied market arcs. To embed
the contracts in the graph, supply one arc per contract and set its
edge attributes. Parallel contracts need distinct IDs. Graph attributes
and fields in any supplied tables must agree.

Keep one row per input, buyer product and category. Losing an essential
input shuts down the buyer's output and can propagate lost supply.
Inactive links keep their starting prices for restoration but leave the
solved price vector.

A firm with every live posted quote for a required input may be able
to raise them jointly while final demand stays positive. Consumer
substitution offers no constraint when retail prices are held fixed
during the deviation. An independent supplier, an outside quote or a
negotiated contract can provide an alternative. When an input quote
changes auction awards, that channel can constrain the deviation.
Recheck sourcing after mergers and exits. The solver's screen
checks for unbounded posted quotes.
}
\section{Counterfactuals}{
Apply \code{simulate(fit, proposal)}. Use \code{chain_change()} to change
network links and \code{counterfactual()} for ownership, costs, product exit
or tariffs. Tariffs use edge IDs and a rate of zero removes the tariff.
Cost changes are additive for final auction products and proportional
for other products. Name ownership changes by product ID or supply the
complete vector in current row order.

Use \code{\link{ownership_table}} to review ownership and contract changes
before solving. Use \code{combine_counterfactuals()} to apply different
edits in the same step or \code{add_step()} to solve in sequence.
Simulate on a solved result or path to continue from that state.

General-network diagnostics include finite deviation probes. For
calibrated two-tier models, \code{\link{checkEquilibrium}} reports
stationarity and applicable participation checks.
}
\section{Solver controls}{
\describe{
  \item{\code{solver}}{Choose \code{"newton"} (default) or
  \code{"broyden"} from \pkg{nleqslv}, \code{"BB"} from \pkg{BB},
  or \code{"fixed_point"}. The last option updates controls from
  normalized residuals. The solver and tolerances apply to the baseline
  and subsequent steps. Diagnostics count residual evaluations across
  starts, excluding the final equilibrium and deviation checks.}
  \item{\code{warm_start}}{For general networks, \code{TRUE} carries
  solved prices forward by control type, ID and supplier product.
  New controls use the supplied prices. A failed warm solve retries
  from the specified prices and repeats the economic checks.
  Set \code{FALSE} to use specified prices for each step.}
}

Read \code{chain_state(result)$diagnostics} for \code{start}
(\code{"specified"}, \code{"previous"} or \code{"cold_retry"}), the
number of reused \code{warm_controls} and unsuccessful \code{retries}.
}
\section{Circular production}{
With \code{circular = TRUE}, gross output solves \eqn{(I-H)q=y} within
each cyclic block. \eqn{H_{ij}} is the amount of input i per unit of
output j and \eqn{y} is final demand. Firms still choose prices
simultaneously.

\code{chain_flows()} checks physical clearing at the supplied prices.
A strategic fit also requires a sufficient productivity bound
for all live cycles and required disagreements. Rewiring or a failed
negotiation triggers a new check. The condition can fail even when
clearing is possible at the supplied prices.

Read \code{chain_state(fit)$diagnostics$productivity} by cyclic block.
The certificate margin measures contraction slack, amplification is
the maximum inverse clearing row sum, \code{rcond} is the reciprocal
infinity-norm condition number and \code{clearing_error} is the
scaled residual. A block near the productivity boundary can have
large gross output even with a well-conditioned clearing system.
}
\value{
\describe{
  \item{\code{supply_chain()}}{A \code{SupplyChainDAG} specification.}
  \item{\code{specify_model()}, \code{calibrate_model()}}{A \code{SupplyChainFit}.}
  \item{\code{chain_change()}}{A \code{Counterfactual}.}
  \item{\code{simulate()}}{A \code{SupplyChainResult} or \code{CounterfactualPath}.}
  \item{\code{chain_state()}, \code{chain_flows()}}{Lists of quantities,
  sales, shipments, prices, profits, duties and surplus. The state also
  reports the current chain and diagnostics. Flows include auction
  payments and productivity diagnostics when applicable.}
}
}
\section{Reading a solved network}{
Use \code{chain_state(path)} for the last state, \code{chain_state(path, pre = TRUE)}
for the original fit and \code{chain_state(antitrust::result_at(path, i))}
for step \code{i}. The returned list includes these fields.
\describe{
  \item{\code{prices}}{Final prices or expected auction payments
named by \code{retail:} plus product ID, strategic input quotes named by
  \code{posted:} plus control ID or \code{bargain:} plus edge ID.
  A common posted quote can cover several contracts.}
  \item{\code{delivered}, \code{flows}, \code{duties}}{Delivered unit price,
  input quantity and total duty revenue by edge ID. Use \code{delivered}
  for fixed quotes and internal valuations too.}
  \item{\code{quantities}, \code{final}, \code{product_profits}}{Total production,
  final sales and profit by product ID.}
  \item{\code{dq}, \code{dx}}{For general pricing games, quantity and
  shipment derivatives by product or edge (rows) and strategic control
  (columns). A \code{retail:} column differentiates with respect to final
  sales for Cournot and price for Bertrand. Circular games store \code{dx} with more than one million
  entries as a compact \code{FlowSlopes} object. Select rows and columns
  with \code{dx[edges, controls, drop = FALSE]} to expand only the required
  block. Linear indexing and \code{as.matrix(dx)} expand all entries and may require
  substantial memory.}
  \item{\code{profits}, \code{surplus}}{Profit by owner and consumer surplus by market.}
  \item{\code{chain}}{Network tables and the IDs of live contracts in \code{chain$used}.}
  \item{\code{diagnostics}}{For general networks inspect \code{max_residual},
  \code{deviations} and \code{bargaining}. For calibrated two-tier models
  use \code{\link{checkEquilibrium}}.}
}
}
\seealso{\code{\link{fake_network}} for simulated inputs and product contracts.}
\examples{
m <- data.frame(id = c("cans", "drinks"), size = c(NA, 100), alpha = c(NA, 1))
p <- data.frame(id = c("A", "B", "C", "X"), owner = c("A", "B", "C", "X"),
  market = c("cans", "cans", "cans", "drinks"), cost = 1,
  price = c(NA, NA, NA, 4), delta = c(NA, NA, NA, 4))
g <- data.frame(product = "X", category = "can", model = "ces", elasticity = 4)
e <- data.frame(id = letters[1:3], input = LETTERS[1:3], output = "X",
  category = "can", price = 1.6, weight = 1/3)
fit <- specify_model(supply_chain(m, p, g, e))

# The drink still uses cans from A and B after supplier C leaves.
result <- simulate(fit, chain_change(disconnect = "c"))
before <- chain_state(result, pre = TRUE)
after <- chain_state(result)
rbind(before = c(drinkPrice = before$prices[["retail:X"]], before$flows),
      after = c(drinkPrice = after$prices[["retail:X"]], after$flows))

# Internal recycling. One quarter of each unit is used in production.
market <- data.frame(id = "mill", size = 6, alpha = 1)
product <- data.frame(id = "paper", market = "mill", owner = "A",
                      cost = 1, price = 3, delta = 3)
category <- data.frame(product = "paper", category = "pulp",
                       requirement = .25, model = "ces", elasticity = 3)
recycle <- data.frame(id = "reuse", input = "paper", output = "paper",
                      category = "pulp", price = 1, weight = 1, conduct = "internal")
loop <- supply_chain(market, product, category, recycle, circular = TRUE)
chain_flows(loop)$quantities  # 3 final units require 4 gross units
chain_state(specify_model(loop))$diagnostics$productivity
}
