\name{sc_labor_bargain}
\alias{sc_labor_bargain}
\title{Negotiate wages and retail prices after a change in employer ownership}
\usage{
sc_labor_bargain(x, ownership, outside_wage, update = TRUE,
                 tol = 1e-10, maxit = 100L)
}
\arguments{
\item{x}{An unmodified case from \code{\link{laborNetworks}$cases}.
Each job starts with one worker producing one unit of one retail product.}
\item{ownership}{Character vector of new employer IDs named by job ID.
Unlisted jobs retain their owners. Include all acquired establishments.}
\item{outside_wage}{Pay outside the modeled jobs in normalized price
units, one number or a vector in job row order.}
\item{update}{If true, update worker alternatives using the new ownership,
employment and wages. If false, hold premerger alternative earnings fixed
while negotiating new wages.}
\item{tol}{Absolute tolerance for the largest change in alternative earnings.}
\item{maxit}{Maximum number of updates after the initial solve. Failure
to converge raises an error.}
}
\description{
Use the supply chain bargaining model to compare mergers across labor
and product markets. The five synthetic cases illustrate the equations
in Hosken, Larson-Koester and Taragin, Labor and Product Market Effects of Mergers.
}
\details{
Each job has an independent supplier whose opportunity cost equals
alternative earnings. For job i, add the wages of jobs at other employers
in its labor market weighted by their employment shares, plus outside pay
times the initial outside employment share. Divide by one minus job i's
current employment share. The outside share stays fixed. No additional
displacement discount applies to other modeled jobs.

Recover employer bargaining power separately for each job as the baseline
margin net of product recapture divided by the sum of that gain and the
worker's wage net of alternative earnings. Both gains must be positive.
Keep these powers fixed. Each iteration solves retail prices and negotiated
wages, then scales baseline shares by output. The loop assumes no replacement
labor and need not converge for every outside wage. These examples do not
estimate pooled weights or reproduce the empirical tables.

For hospital examples use 88 percent of the starting wage. For the
manufacturing case (product_only) use 0.04 divided by 1.2.
}
\value{A list containing \code{jobs} (postmerger inputs for \code{\link{sc_labor}}),
\code{price}, \code{power} and \code{fallback} (retail prices, employer
bargaining powers and alternative earnings in job order), \code{fit} (the final supply chain
fit at the specified ownership), \code{updates} (number of updates) and
\code{gap} (largest absolute difference between implied and used fallback
earnings). The gap can be positive when updates are disabled. Supplier
profits measure earnings above fallback pay, not aggregate worker welfare.}
\seealso{\code{\link{sc_labor}}, \code{\link{supply_chain}}}
\examples{
x <- laborNetworks$cases$product_only
fixed <- sc_labor_bargain(x, c(J2 = "F1"), .04 / 1.2, update = FALSE)
data.frame(fixed$jobs[, c("id", "wage")], price = fixed$price)
}
