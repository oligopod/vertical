# Run from the vertical package root. See ?cableTV for sources and units.
cableTV <- local({
  # Representative pre-integration moments from Table A.VIII.
  # The satellite split uses Table A.I. The logit slope comes from Table III.
  shares <- c(cable = .61, directv = .19 * 91/149, dish = .19 * 58/149)
  prices <- c(cable = 55.06, directv = 57.75, dish = 57.75)
  alpha <- .08
  fee <- 1.48
  make <- function(backup, freeze = FALSE, wtp = 4, discount = 0, sigma = .04) {
    s <- unname(shares)
    p <- unname(prices)
    s0 <- 1 - sum(s)
    distributors <- names(shares)
    if (backup) {
      # discount = 0 holds the price fixed after dropping the RSN. Equal net
      # variable costs on the two versions make both bundles the same price.
      net <- wtp-discount
      stopifnot(net>0)
      q <- 1-exp(-alpha*net/sigma)
      inside <- rep(c(q,1-q),3)
      share <- rep(s,each=2)*inside
      price <- rep(p+(1-q)*discount,each=2)-rep(c(0,discount),3)
      id <- as.vector(rbind(distributors,paste0(distributors,"_backup")))
      m <- data.frame(id=c("program","retail"),size=c(NA,1),alpha=c(NA,alpha),demand=c(NA,"logit_nests"))
      products <- data.frame(id=c("RSN",id),market=c("program",rep("retail",6)),owner=c("RSN",rep(distributors,each=2)),
         cost=c(0,price-rep(1/(alpha*(1-s)),each=2)-rep(c(fee,0),3)),price=c(NA,price),
         delta=c(NA,log(share/s0)+alpha*price-(1-sigma)*log(inside)),
         nest=c(NA,rep(distributors,each=2)),sigma=c(NA,rep(sigma,6)))
      cats <- data.frame(product=distributors,category="sports",model="ces",elasticity=2,requirement=1)
      edges <- data.frame(id=paste0("E",1:3),input="RSN",output=distributors,category="sports",
               price=fee,weight=1,conduct="bargain",power=1/(1+alpha*(s0+1/expm1(alpha*net))*q*fee))
    } else {
      m <- data.frame(id=c("program","retail"),size=c(NA,1),alpha=c(NA,alpha))
      products <- data.frame(id=c("RSN", distributors), market=c("program",rep("retail",3)),owner=c("RSN",distributors),
                 cost=c(0,p-1/(alpha*(1-s))-fee), price=c(NA,p),delta=c(NA,log(s/s0)+alpha*p))
      cats <- data.frame(product=distributors,category="sports",model="ces",elasticity=2,requirement=1)
      edges <- data.frame(id=paste0("E",1:3),input="RSN",output=distributors,category="sports",
               price=fee,weight=1,conduct="bargain",power=1/(1+alpha*s0*fee))
    }
    if (freeze) {
      edges$conduct[2:3] <- "outside"
      edges$power[2:3] <- NA_real_
    }
    list(markets=m, products=products, categories=cats, edges=edges)
  }
  list(shares = shares, prices = prices, fee = fee,
       cases = list(fixed = make(FALSE, TRUE), backup = make(TRUE),
                    discounted = make(TRUE, discount=fee), exit = make(FALSE)))
})
save(cableTV, file = "data/cableTV.rda", compress = "xz", version = 2)
