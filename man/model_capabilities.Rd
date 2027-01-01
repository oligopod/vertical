\name{model_capabilities}
\alias{model_capabilities,VerticalFit-method}
\alias{model_capabilities,VerticalTradeFit-method}
\alias{model_capabilities,SupplyChainFit-method}
\title{Inspect available changes on a fitted vertical market}
\description{
Identify feasible operations and required inputs for linked markets,
promoted policy fits and general supply chains.
}
\usage{
\S4method{model_capabilities}{VerticalFit}(object)
\S4method{model_capabilities}{SupplyChainFit}(object)
}
\arguments{
\item{object}{A vertical fit or a fitted supply chain.}
}
\details{
Use \code{validate_counterfactual()} to check all steps against the evolving
market before solving. A successful validation does not guarantee convergence.
For a linked fit, logical exit masks use TRUE for surviving links.
Provide a full vector in fitted order or name every link by its fitted
label. The same rule applies to tier cost vectors, starting prices and
tier policies. An unnamed scalar policy applies to the entire tier.
In a general graph, a logical mask covers the current product table.
An exited product stays inactive when a later mask has TRUE in its position.
Use \code{chain_change()} for graph edits.
}
\value{
A data frame with an operation, status and reason on each row.
}
