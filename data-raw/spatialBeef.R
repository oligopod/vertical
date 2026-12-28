# Run from the package root with BEEF_RAW pointing to the input directory.
# Download https://www.nass.usda.gov/sites/default/files/datasets/qs.census2022.txt.gz
# and extract sales.txt there (state, FIPS, value, retaining suppression flags):
# gzip -dc qs.census2022.txt.gz | awk -F '\t' '$10=="CATTLE, ON FEED - SALES FOR SLAUGHTER, MEASURED IN HEAD" && $11=="TOTAL" && ($13=="COUNTY"||$13=="STATE"){print $16,$15 $21,$38}' > sales.txt
# Unzip the national counties (2021 and 2022) and place (2022) files from
# https://www2.census.gov/geo/docs/maps-data/data/gazetteer/YYYY_Gazetteer/
# spatialBeef.csv pairs Table S1 capacities with Gazetteer place IDs and
# processing cost increments. Run data-raw/check-spatialBeef.R to verify
# these increments against a fresh national solve with published parameters.
spatialBeef <- local({
  path <- Sys.getenv("BEEF_RAW", ".")
  gaz <- function(year, type) {
    file <- sprintf("%d_Gaz_%s_national.txt", year, type)
    g <- read.delim(file.path(path, file), fileEncoding = "latin1", quote = "",
                    colClasses = c(GEOID = "character"))
    data.frame(id = g$GEOID, place = g$NAME, lat = g$INTPTLAT, lon = g$INTPTLONG)
  }
  s <- read.table(file.path(path, "sales.txt"), colClasses = "character",
                  col.names = c("state", "id", "sales"), na.strings = "(D)")
  s$sales <- as.numeric(gsub(",", "", s$sales, fixed = TRUE))
  st <- subset(s, nchar(id) == 2 & !is.na(sales) & state != "AK")
  d <- subset(s, nchar(id) == 5 & state %in% st$state)
  d <- d[order(d$id), ]
  d$imputed <- is.na(d$sales)
  for (i in seq_len(nrow(st))) {
    ix <- d$state == st$state[i]
    missing <- ix & d$imputed
    residual <- st$sales[i] - sum(d$sales[ix], na.rm = TRUE)
    if (any(missing)) d$sales[missing] <- residual / sum(missing)
    stopifnot(abs(sum(d$sales[ix]) - st$sales[i]) < 1e-6)
  }
  # Connecticut still uses its historical counties in the farm census.
  g <- rbind(gaz(2022, "counties"), subset(gaz(2021, "counties"), startsWith(id, "09")))
  d <- cbind(d, g[match(d$id, g$id), c("place", "lat", "lon")])
  # Tables S3 and S5. Assign Michigan to the Eastern Cornbelt.
  regions <- strsplit(c("TX OK NM", "KS", "NE", "CO", "IA MN MO",
                        "AZ CA NV UT WA OR ID", "WY MT SD ND", "WI IL MI IN KY",
                        "OH PA NY WV VA CT DE ME MA MD NH NJ RI VT",
                        "AR LA TN MS AL NC SC GA FL"), " ")
  shares <- c(4339810, 3677371, 2899022, 1689047, 944279, 965747, 212568,
              235605, 150086, 5605) /
    c(5061908, 5231064, 4654975, 1819882, 2537337, 1132129, 649627, 576412, 268398, 8407)
  names(shares) <- c("South Plains", "Kansas", "Nebraska", "Colorado",
                     "Western Cornbelt", "Western States", "Northcentral",
                     "Eastern Cornbelt", "Northeast", "Southeast")
  d$region <- rep(names(shares), lengths(regions))[match(d$state, unlist(regions))]
  rownames(d) <- NULL
  p <- read.csv("data-raw/spatialBeef.csv", colClasses = c(id = "character"))
  p$plant <- paste0("p", seq_len(nrow(p)))
  g <- gaz(2022, "place")
  p <- cbind(p, g[match(p$id, g$id), c("lat", "lon")])
  increments <- setNames(p$increment, p$plant)
  p$increment <- NULL
  rownames(p) <- NULL
  stopifnot(!anyNA(p), !anyNA(d), nrow(d) == 1993, nrow(p) == 43)
  list(plants = p, counties = d, alpha = 56.28, cost = .3608, wholesale = 3.977,
       costIncrement = increments, contracts = shares)
})
save(spatialBeef, file = "data/spatialBeef.rda", compress = "xz", version = 2)
