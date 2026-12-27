# Run from the vertical package root. See ?softDrinks for sources and units.
softDrinks <- local({
  d <- data.frame(id=c("Coke","DietCoke","Pepsi","DietPepsi","DP","DietDP"),
                  firm=rep(c("C","P","D"),each=2),
                  p=c(.358,.370,.316,.341,.371,.379),s=c(.0247,.0199,.0225,.0157,.0053,.0049),
                  elast=c(-2.095,-2.077,-1.891,-2.056,-2.296,-2.364))
  lopez <- d
  # Luco and Marshall Table 2. Convert 67.6 oz prices to 12 oz.
  d$p <- rep(c(1.442,1.365,1.435),each=2)*12/67.6
  d$s <- rep(c(.042,.036,.009),each=2)
  x <- d$p*(1-d$s)
  alpha <- -sum(x*d$elast)/sum(x^2)
  # Luco and Marshall (2020), Table 6 col. 2 (within-store, log price x 100).
  target <- data.frame(brand=c("C","P"),own=c(-1.1,-1.2),dr=c(2.2,.7))
  # Yoffie and Kim, Cola Wars Continue, Ex. 5. Industry mean $ per 12 oz.
  w <- 1.59/24
  make <- function(brand, m, a = alpha) {
    i <- d$firm==brand
    dr <- d$firm=="D"
    bottle <- ifelse(dr,brand,d$firm)
    b <- paste0("B",bottle)
    markup <- 1/(a*(1-ave(d$s,b,FUN=sum)))
    markets <- data.frame(id=c("concentrate","beverage"), size=c(NA,1),alpha=c(NA,a))
    # Unit supplier margin m*w. Downstream markups implied by logit ownership.
    up <- paste0("u",d$id)
    products <- data.frame(id=c(up,d$id), owner=c(d$firm,b),
                           market=rep(markets$id,each=6),
                           cost=c(rep((1-m)*w,6),d$p-markup-w),
                           price=c(rep(NA_real_,6),d$p),
                           delta=c(rep(NA_real_,6),log(d$s/(1-sum(d$s)))+a*d$p))
    cat <- data.frame(product=d$id,category="syrup",model="ces",requirement=1,elasticity=2)
    # A failed contract deletes one SKU. Other SKUs of both parties recapture
    # logit diversion. Bargaining on unit fees splits the two incremental gains.
    beta <- 1/(1+a*m*w*(1-ave(d$s,d$firm,FUN=sum)))
    edges <- data.frame(id=paste0('e',1:6),input=up,output=d$id,category="syrup",
                        price=w,conduct="bargain",
                        power=beta,weight=1)
    buy <- b == paste0("B",brand)
    list(network=list(markets=markets,products=products,categories=cat,edges=edges),
         ownership=setNames(rep(brand,sum(buy)),d$id[buy]),
         valuation=setNames(rep((1-m)*w,sum(i)),edges$id[i]))
  }
  margins <- c(low=.01, matched=.05, intermediate=.32, high=.78)
  list(inputs=d, lopez=lopez, alpha=alpha, quote=w, margins=margins, targets=target,
       Coke=lapply(margins, function(m) make("C",m)),
       Pepsi=lapply(margins, function(m) make("P",m)))
})
save(softDrinks, file = "data/softDrinks.rda", compress = "xz", version = 2)
