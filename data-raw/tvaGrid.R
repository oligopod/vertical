# Run from the vertical package root. See ?tvaGrid for sources and units.
tvaGrid <- local({
  load("data/coalPower.rda")

  output <- c(resale=135327231, commercial=1315970, industrial=19541451,
              losses_and_own_use=2502468+24088)
  revenue <- 1000*c(10702604,94687,885247.4,NA)
  # Check the retail revenue split against the observed utility total.
  stopifnot(sum(output)==158711208, sum(revenue[2:3])==979934400)
  price <- revenue/output
  price[4] <- 1 # non-sale balancing item
  pump <- 2783533
  discharge <- 2229782
  gross <- sum(output)+pump  # EIA-861 net generation already deducts pumping
  stations <- with(coalPower$generation, setNames(plantMWh,plant))
  inflow <- c(stations, storage=discharge, residual=gross-sum(stations)-discharge)
  # Residual includes all other generation and net external sources.
  # Each terminal has its own market. Demand is evaluated only at the
  # reference prices. Size and intercept reproduce observed output exactly.
  # Internal transfer quotes of one are normalizations. Use for physical
  # flows and coal expenditure only, never to infer markups or welfare.
  x <- coalPower$cases[["2"]]

  markets <- rbind(x$markets[1:2,],
    data.frame(id=c("system","storage","residual"),size=NA_real_,alpha=NA_real_),
    data.frame(id=names(output),size=2*output,alpha=1))
  products <- rbind(subset(x$products,id!="load"),
    data.frame(id=c("grid","storage","residual"),market=c("system","storage","residual"),
               owner="TVA",cost=0,price=NA_real_,delta=NA_real_),
    data.frame(id=names(output),market=names(output),owner="TVA",cost=0,
               price=price,delta=price))
  inputs <- c(names(inflow),"grid",rep("grid",length(output)))
  buyers <- c(rep("grid",length(inflow)),"storage",names(output))
  cat <- c(names(inflow),"pumping",rep("power",length(output)))
  needs <- rbind(subset(x$categories,product!="load"),
    data.frame(product=buyers,category=cat,model="ces",
               requirement=c(inflow/gross,pump/discharge,rep(1,4)),elasticity=2))
  edges <- rbind(subset(x$edges,output!="load"),
    data.frame(id=paste(inputs,buyers,sep="_"),input=inputs,output=buyers,
               category=cat,price=1,weight=1,conduct="internal"))

  list(deliveries = data.frame(channel = names(output), MWh = unname(output),
                               dollars = revenue),
       pumping = pump, generation = discharge,
       network = list(markets = markets, products = products, categories = needs,
                      edges = edges, circular = TRUE))
})
save(tvaGrid, file = "data/tvaGrid.rda", compress = "xz", version = 2)
