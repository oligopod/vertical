.sc_market_fields <- list(id = "", size = NA_real_, alpha = NA_real_, outside = TRUE,
                          demand = NA_character_, supply = NA_character_)
.sc_product_fields <- list(id = "", market = "", owner = "", cost = NA_real_,
                           price = NA_real_, delta = NA_real_, active = TRUE,
                           nest = NA_character_, sigma = NA_real_)
.sc_category_fields <- list(product = "", category = "", model = "",
                            requirement = 1, elasticity = NA_real_, K = 0, signed = FALSE)

# One row per economic choice. In particular, a second invoice for an
# identical choice must not add a term to the sourcing denominator.
.sc_edge_fields <- list(
  id = "", input = "", output = "", category = "", control = "",
  conduct = "posted", power = NA_real_, price = NA_real_, tariff = 0, duty = 0,
  weight = NA_real_, meanval = NA_real_, active = TRUE
)

.sc_graph_table <- function(x, fields, name) {
  if (!is.data.frame(x) || anyDuplicated(names(x)) ||
      !all(names(x) %in% names(fields)))
    stop("Invalid ", name, " table or unsupported columns")
  x <- as.data.frame(x)
  for (key in names(fields)) {
    default <- fields[[key]]
    value <- x[[key]]
    if (is.null(value)) value <- rep(default, nrow(x))
    if (!is.null(dim(value))) stop("Invalid ", name, " field ", key)
    if (is.character(default)) {
      if (is.factor(value) || (is.logical(value) && all(is.na(value))))
        value <- as.character(value)
      if (!is.character(value) || (!is.na(default) && anyNA(value)) ||
          any(trimws(value) == "", na.rm = TRUE))
        stop("Expected nonempty strings for ", name, " field ", key)
    } else if (is.logical(default)) {
      if (!is.logical(value) || anyNA(value))
        stop("Expected logical ", name, " field ", key)
    } else {
      if (is.logical(value) && all(is.na(value))) value <- as.numeric(value)
      if (!is.numeric(value) || any(is.infinite(value) | is.nan(value)))
        stop("Invalid numeric ", name, " field ", key)
    }
    x[[key]] <- value
  }
  if ("id" %in% names(fields) && anyDuplicated(x$id))
    stop("Duplicate ", name, " id")
  rownames(x) <- NULL
  x[names(fields)]
}

.sc_graph_edges <- function(edges, extra = list()) {
  if (is.data.frame(edges) && !"control" %in% names(edges))
    edges$control <- edges[["id"]]
  .sc_graph_table(edges, c(.sc_edge_fields, extra), "edge")
}

.sc_graph_price <- function(edges) edges$price / (1 - edges$tariff) + edges$duty

.sc_validate_tariff <- function(rate, ids) {
  invalid <- if (!is.numeric(rate)) seq_along(rate) else
    which(!is.finite(rate) | rate >= 1)
  if (length(invalid)) {
    stop("Invalid edge tariff for ", paste(ids[invalid], collapse = ", "),
         ". Rates must be finite and less than 1. Use zero for no tariff.")
  }
}

# Encode product IDs as integers before joining. No delimiter restrictions
# on user-supplied IDs or category names, even with repeated category labels.
.sc_group_index <- function(categories, edges, ids) {
  if (!nrow(edges)) return(integer())
  match(paste(match(edges$output, ids), edges$category),
        paste(match(categories$product, ids), categories$category))
}

# Validate eligible groups without constructing a data frame and a dense
# sourcing Jacobian for each one. Keep the scalar check for small networks
# and boundary cases so its diagnostics and normalization tolerances apply.
.sc_validate_sources <- function(g, e, group, eligible) {
  k <- which(eligible)
  if (!length(k)) return(invisible(NULL))
  id <- group[k]
  ids <- unique(id)
  if (length(ids) >= 128L && !any(e$conduct[k] == "cournot")) {
    d <- .sc_graph_price(e)[k]
    for (model in c("ces", "logit")) {
      at <- which(g$model[id] == model)
      if (!length(at)) next
      rows <- k[at]
      cats <- unique(id[at])
      j <- match(id[at], cats)
      slope <- g$elasticity[cats]
      a <- g$requirement[cats]
      price <- d[at]
      total <- function(x) as.vector(rowsum(x, j, reorder = FALSE))
      # Find maxima in category order. This works for unsorted contracts
      # and choice sets of different sizes.
      peak <- function(x) {
        ix <- order(j, -x, method = "radix")
        x[ix[!duplicated(j[ix])]]
      }
      if (model == "ces") {
        z <- log(e$weight[rows]) + (1 - slope[j]) * log(price)
      } else {
        mu <- e$meanval[rows]
        high <- peak(mu)
        bound <- (high + log(total(exp(mu - high[j])))) / slope
        if (any(!g$signed[cats] &
                g$K[cats] < bound - 1e-12 * pmax(1, abs(bound))))
          stop("Logit K permits negative resource costs. Increase K or specify signed = TRUE.")
        z <- mu - slope[j] * price
      }
      if (any(!is.finite(z))) stop("Non-finite sourcing log weights.")
      high <- peak(z)
      w <- exp(z - high[j])
      den <- total(w)
      share <- w / den[j]
      inclusive <- high + log(den)
      if (model == "ces") {
        P <- exp(inclusive / (1 - slope))
        h <- a[j] * share * P[j] / price
        B <- 0
      } else {
        P <- g$K[cats] - inclusive / slope
        h <- a[j] * share
        B <- a * (P - total(share * price))
      }
      if (any(!is.finite(P)) || any(!is.finite(B)) || any(!is.finite(h)))
        stop("Non-finite sourcing cost or quantity.")
    }
    return(invisible(NULL))
  }
  sets <- split(k, match(id, ids))
  for (r in seq_along(ids)) {
    choices <- e[sets[[r]], , drop = FALSE]
    if ("cournot" %in% choices$conduct &&
        (sum(choices$conduct == "outside") != 1L ||
         !all(choices$conduct %in% c("cournot", "outside"))))
      stop("Cournot sourcing requires exactly one available outside source")
    .sc_source(g[ids[r], ], choices, .sc_graph_price(choices))
  }
  invisible(NULL)
}

.sc_graph_group <- function(categories, edges, i) {
  edges$output == categories$product[i] & edges$category == categories$category[i]
}

# Project only active relationships onto markets. Endpoint IDs stay on the
# multigraph, which is discarded after computing the order.
.sc_graph_order <- function(markets, edges, from, to, enabled) {
  arcs <- data.frame(from = from, to = to, edges[c("id", "input", "output")])
  graph <- igraph::graph_from_data_frame(arcs[enabled, ], directed = TRUE,
                                         vertices = markets["id"])
  if (!igraph::is_dag(graph)) stop("Market cycle or self-loop")
  igraph::as_ids(igraph::topo_sort(graph, mode = "out"))
}

# Input-only markets may declare a common selling rule. Leave it
# unspecified when contracts in the same market use different mechanisms.
.sc_market_models <- function(m, p, retail, estimate) {
  final <- !is.na(m$size)
  if (any(!final & (!is.na(m$demand) | (!is.na(m$supply) & !m$supply %in% c("bertrand", "bargain", "moncom")))))
    stop("Only final markets specify consumer demand or auctions. Input markets use bertrand, moncom or bargain.")
  if (any(!is.na(m$demand) & !m$demand %in% c("logit", "logit_nests", "ces", "ces_nests")))
    stop("Unsupported market demand")
  if (any(final & !is.na(m$supply) & !m$supply %in% c("bertrand", "auction2nd", "cournot", "moncom")))
    stop("Unsupported market supply")
  atom <- m$supply %in% "moncom"
  if (any(atom) && estimate)
    stop("moncom requires supplied demand parameters")
  if (any(atom & m$demand %in% c("logit_nests", "ces_nests")))
    stop("moncom requires flat Logit or CES demand")
  ces <- m$demand %in% c("ces", "ces_nests")
  if (any(ces)) {
    if (estimate || any(ces & !is.na(m$supply) & !m$supply %in% c("bertrand", "moncom")))
      stop("CES final demand requires Bertrand or flat moncom pricing and supplied primitives")
    if (anyNA(m$alpha[ces]) || any(m$alpha[ces] <= 1))
      stop("CES requires alpha (gamma) greater than one")
  }
  if (any(m$supply %in% "cournot")) {
    if (estimate) stop("Cournot requires supplied demand and cost primitives")
    if (any(m$supply %in% "cournot" & !m$outside))
      stop("Final Cournot requires an outside good to identify clearing prices")
  }
  # Preserve omitted selectors for inference from legacy observations and
  # variant arguments until the estimated graph has been calibrated.
  if (!estimate) {
    m$demand[final & is.na(m$demand)] <- "logit"
    m$supply[final & is.na(m$supply)] <- "bertrand"
  }
  if (any(m$demand %in% "logit_nests" & m$supply %in% "auction2nd"))
    stop("Nested Logit demand is unsupported for auction2nd")
  if (any(!retail & (!is.na(p$nest) | !is.na(p$sigma))))
    stop("Only final products can specify nest or sigma")
  if (any(p$sigma <= 0 | (p$sigma > 1 & !p$market %in% m$id[ces]), na.rm = TRUE))
    stop("Product sigma must be in (0, 1]")
  for (i in which(final)) {
    rows <- retail & p$market == m$id[i]
    nest <- p$nest[rows]
    sigma <- p$sigma[rows]
    if (estimate && all(is.na(nest)) && all(is.na(sigma))) next
    if (m$demand[i] %in% c("logit", "ces") || m$supply[i] %in% "auction2nd") {
      if (any(!is.na(nest) | !is.na(sigma)))
        stop("Product nest and sigma require nested Logit or nested CES demand")
      next
    }
    if (ces[i] && (anyNA(nest) || anyNA(sigma) || any(sigma < m$alpha[i])))
      stop("Nested CES requires product nest and sigma >= alpha in market ", m$id[i])
    if (anyNA(nest) || (anyNA(sigma) && !(estimate && all(is.na(sigma)))))
      stop("Nested Logit requires product nest and sigma for market ", m$id[i])
    if (anyDuplicated(unique(data.frame(nest, sigma))$nest))
      stop("Inconsistent sigma within a nest in market ", m$id[i])
  }
  m
}

# Prune from the full enabled set so mutually dependent products survive
# unless a category becomes unavailable. Process each lost product once,
# decrementing the number of available sources for each affected category.
.sc_circular_active <- function(active, required_by, group, eligible, seller) {
  count <- tabulate(group[eligible], length(required_by))
  lost <- unique(required_by[count == 0L])
  active[lost] <- FALSE
  n <- length(active)
  outgoing <- split(group[eligible], factor(seller[eligible], levels = seq_len(n)))
  queue <- integer(n)
  end <- length(lost)
  queue[seq_len(end)] <- lost
  i <- 1L
  while (i <= end) {
    for (g in outgoing[[queue[i]]]) {
      count[g] <- count[g] - 1L
      j <- required_by[g]
      if (count[g] == 0L && active[j]) {
        active[j] <- FALSE
        end <- end + 1L
        queue[end] <- j
      }
    }
    i <- i + 1L
  }
  active
}

# Traverse backwards from surviving final offerings. Unneeded cycles
# remain in the specification for restoration but have no live controls.
.sc_circular_live <- function(live, eligible, seller, buyer) {
  n <- length(live)
  incoming <- split(seller[eligible], factor(buyer[eligible], levels = seq_len(n)))
  queue <- integer(n)
  end <- sum(live)
  queue[seq_len(end)] <- which(live)
  i <- 1L
  while (i <= end) {
    for (j in incoming[[queue[i]]]) {
      if (!live[j]) {
        live[j] <- TRUE
        end <- end + 1L
        queue[end] <- j
      }
    }
    i <- i + 1L
  }
  live
}

supply_chain <- function(markets, products, categories = data.frame(),
                         edges = data.frame(), estimate = FALSE, variant = NULL,
                         ownerPre = NULL, circular = FALSE, models = NULL) {
  if (!is.logical(circular) || length(circular) != 1L || is.na(circular))
    stop("Expected logical circular")
  products <- .network_owners(products, ownerPre)
  if (inherits(markets, "igraph")) {
    tables <- .network_graph_inputs(markets, products, edges, circular)
    markets <- tables$markets
    edges <- tables$edges
  }
  extensions <- NULL
  if (!is.null(models)) {
    markets <- .sc_select_models(markets, models)
    custom <- !vapply(models, function(x)
      identical(x, "bargain") || identical(x, "moncom") ||
        identical(class(x)[1L], "antitrust_model_spec"), logical(1))
    if (any(custom)) extensions <- models[custom]
  }
  graph <- .sc_graph_build(markets, products, categories, edges, estimate = estimate,
                           circular = circular, extensions = extensions)
  if (!is.null(variant)) {
    if (!estimate) stop("Set estimate = TRUE to select a bargaining variant")
    graph$variant <- match.arg(variant, c("standard", "auction2nd"))
  }
  graph
}

.sc_graph_build <- function(markets, products, categories, edges,
                            entry = NULL, previous = NULL, added = integer(),
                            estimate = FALSE, check_contracts = TRUE,
                            circular = isTRUE(previous$circular),
                            extensions = previous$models) {
  m <- .sc_graph_table(markets, .sc_market_fields, "market")
  p <- .sc_graph_table(products, .sc_product_fields, "product")
  g <- .sc_graph_table(categories, .sc_category_fields, "category")
  e <- .sc_graph_edges(edges)
  if (!nrow(m) || !nrow(p) || !all(p$market %in% m$id))
    stop("Products require known market IDs")
  if (!is.logical(estimate) || length(estimate) != 1L || is.na(estimate))
    stop("Expected logical estimate")
  if (estimate && circular) stop("Circular production requires supplied primitives, not estimate = TRUE")
  if (estimate) {
    if (any(!is.na(c(p$cost, p$delta, m$alpha, e$power))))
      stop("Omit costs, utilities, slopes and bargaining weights when estimating")
    retail <- !is.na(p$price)
  } else {
    retail <- !is.na(p$delta)
  }
  m <- .sc_market_models(m, p, retail, estimate)
  auction <- retail & p$market %in% m$id[m$supply %in% "auction2nd"]
  # Auction payments are outcomes, not starting quotes. Calibrated costs
  # can also be signed and retain that interpretation through graph edits.
  if (!estimate && (anyNA(p$cost) ||
      any(p$cost < 0 & !auction & !p$id %in% previous$signed_cost_ids)))
    stop("Invalid product cost")
  if (any(!retail & !is.na(p$price)))
    stop("A product price requires final demand")
  if (any(retail & !auction & (is.na(p$price) | p$price <= 0)))
    stop("Bertrand and moncom final products require positive price")
  final <- !is.na(m$size)
  if ((!estimate && (any(final != !is.na(m$alpha)) || any(m$alpha[final] <= 0))) ||
      any(m$size[final] <= 0) ||
      !all(p$market[retail] %in% m$id[final]))
    stop("Final markets require positive size and alpha")

  if (anyDuplicated(g[c("product", "category")]) || !all(g$product %in% p$id))
    stop("Duplicate category or unknown buyer product")
  if (!all(g$model %in% c("ces", "logit")) || anyNA(g) ||
      any(g$requirement <= 0 | g$elasticity <= (g$model == "ces")))
    stop("Invalid category model, requirement, elasticity or normalization")
  if (anyDuplicated(e[c("input", "output", "category")]))
    stop("Duplicate sourcing alternative")
  seller <- match(e$input, p$id)
  buyer <- match(e$output, p$id)
  if (anyNA(seller) || anyNA(buyer)) stop("Unknown product endpoint")
  source <- match(p$market[seller], m$id)
  common_rule <- !final[source] & !is.na(m$supply[source])
  bargain <- common_rule & m$supply[source] == "bargain"
  if (!"conduct" %in% names(edges)) e$conduct[bargain] <- "bargain"
  conflict <- common_rule & ((bargain & e$conduct == "posted") |
                              (!bargain & e$conduct == "bargain"))
  if (any(conflict)) stop("Contract conduct conflicts with input market supply on ",
                          paste(e$id[conflict], collapse = ", "))
  group <- .sc_group_index(g, e, p$id)
  if (anyNA(group)) stop("Unknown category at edge output")
  if (!all(e$conduct %in% c("posted", "outside", "internal", "cournot", "bargain")))
    stop("Unsupported edge conduct")
  # Integrated links can retain the original terms for a later separation.
  if ((!estimate && any(e$conduct == "bargain" & is.na(e$power))) ||
      any(!is.na(e$power) & (!e$conduct %in% c("bargain", "internal") |
                             e$power <= 0 | e$power >= 1)))
    stop("Bargaining links require buyer power strictly between zero and one")
  .sc_validate_tariff(e$tariff, e$id)
  delivered <- .sc_graph_price(e)
  if (anyNA(e[c("price", "duty")]) || any(e$price <= 0 | e$duty < 0) ||
      any(!is.finite(delivered) | delivered <= 0))
    stop("Invalid edge price or duty. Delivered prices must be positive and finite.")
  for (rows in split(seq_len(nrow(e)), e$control)) {
    if (length(rows) > 1L && (any(e$conduct[rows] != "posted") ||
        length(unique(e$input[rows])) != 1L || length(unique(e$price[rows])) != 1L))
      stop("Shared control requires one posted supplier product and quote")
  }

  eligible <- e$active & p$active[seller] & p$active[buyer]
  if (circular) {
    # Market order is for display only. Flow accounting uses product SCCs.
    markets_order <- m$id
    feasible <- .sc_circular_active(p$active, match(g$product, p$id),
                                    group, eligible, seller)
    eligible <- eligible & feasible[seller] & feasible[buyer]
  } else {
    markets_order <- .sc_graph_order(m, e, p$market[seller], p$market[buyer], eligible)
    # Forward production feasibility precedes the reverse demand trace.
    feasible <- p$active
    for (market in markets_order) {
      outputs <- p$id[p$market == market]
      for (i in which(g$product %in% outputs)) {
        if (!any(eligible & group == i))
          feasible[p$id == g$product[i]] <- FALSE
      }
      eligible <- eligible & feasible[seller]
    }
  }
  if (!all(added %in% group[eligible]))
    stop("Each new category needs an available input")
  live <- retail & feasible
  empty <- setdiff(m$id[final & !m$outside], p$market[live])
  if (length(empty))
    stop("No available final product in market without an outside good: ",
         paste(empty, collapse = ", "))
  if (circular) {
    live <- .sc_circular_live(live, eligible, seller, buyer)
  } else {
    for (market in rev(markets_order)) {
      needed <- eligible & live[buyer] & p$market[buyer] == market
      live[seller[needed]] <- TRUE
    }
  }
  used <- eligible & live[buyer]
  # Preview keeps incomplete terms visible. A simulation requires every
  # live contract to agree with the owners of its two endpoints.
  common <- p$owner[seller] == p$owner[buyer]
  if (any(used & common & e$conduct %in% c("outside", "cournot")))
    stop("Only posted or negotiated links can be integrated")
  separated <- used & !common & e$conduct == "internal"
  if (check_contracts && any(separated))
    stop("Separation requires prior external terms for ", paste(e$id[separated], collapse = ", "))
  if (check_contracts && any(used & common & e$conduct != "internal"))
    stop("Common ownership requires explicit internal valuation on live links only")

  # Resolve entrants jointly within each revised choice set. A disconnected
  # edge retains its primitive, even when a later edit changes the cost scale.
  if (!is.null(entry) && nrow(entry) > 0L) {
    new <- match(entry$id, e$id)
    if (any(!eligible[new])) stop("New edge is unavailable")
    for (i in unique(group[new])) {
      rows <- which(eligible & group == i)
      added <- which(group[new] == i)
      at <- match(new[added], rows)
      # Eligibility reflects the entire step. Reference prices on existing
      # links predate even an ownership-induced change of valuation.
      prior <- match(e$id[rows], previous$edges$id)
      d <- .sc_graph_price(previous$edges)[prior]
      d[at] <- .sc_graph_price(e[rows[at], ])
      reference <- entry$reference_price[added]
      d[at] <- ifelse(is.na(reference), d[at], reference)
      target <- rep(NA_real_, length(rows))
      target[at] <- entry$share[added]
      preserve <- unique(entry$preserve_cost[added])
      if (length(preserve) != 1L) stop("Conflicting preserve_cost for category")
      original <- NULL
      if (preserve) {
        old <- previous$edges
        old <- old[.sc_graph_group(g, old, i) & old$id %in% previous$used, ]
        if (!nrow(old)) stop("No previous active cost to preserve")
        original <- .sc_source(g[i, ], old, .sc_graph_price(old))$P
      }
      revised <- .sc_enter(g[i, ], e[rows, ], d, target, original)
      g[i, ] <- revised$cat
      e[rows, ] <- revised$edges
    }
  }
  ces <- g$model[group] == "ces"
  if (any(ces != !is.na(e$weight) | ces == !is.na(e$meanval)) ||
      any(e$weight[ces] <= 0))
    stop("Supply exactly a positive CES weight or a Logit meanval")
  .sc_validate_sources(g, e, group, eligible)
  chain <- structure(list(markets = m, products = p, categories = g, edges = e,
                 order = markets_order, live = p$id[live], used = e$id[used]),
            class = "SupplyChainDAG")
  if (length(extensions)) {
    if (estimate) stop("Network extensions require supplied demand primitives")
    chain$models <- extensions
    for (id in names(extensions)) .sc_pricing_groups(chain, id)
  }
  chain$seed <- previous$seed
  chain$economy <- previous$economy
  chain$surplus_offset <- previous$surplus_offset
  chain$signed_cost_ids <- previous$signed_cost_ids
  if (estimate) chain$estimate <- TRUE
  if (circular) chain$circular <- TRUE
  chain
}

.sc_edit <- function(chain, connect = NULL, disconnect = NULL, restore = NULL,
                     add_markets = NULL, add_products = NULL,
                     add_categories = NULL, drop_categories = NULL,
                     reference_chain = chain, check_contracts = TRUE) {
  m <- chain$markets
  p <- chain$products
  g <- chain$categories
  e <- chain$edges
  if (!is.null(add_markets))
    m <- rbind(m, .sc_graph_table(add_markets, .sc_market_fields, "market"))
  if (!is.null(add_products))
    p <- rbind(p, .sc_graph_table(add_products, .sc_product_fields, "product"))

  # Dropping a physical requirement retires its links, including dormant
  # ones. Disconnect instead to preserve their terms for restoration.
  added <- integer()
  if (!is.null(add_categories)) {
    new <- .sc_graph_table(add_categories, .sc_category_fields, "category")
    g <- rbind(g, new)
    if (anyDuplicated(g[c("product", "category")]))
      stop("Duplicate or conflicting category edit")
  }
  if (!is.null(drop_categories)) {
    drop <- .sc_graph_table(drop_categories, list(product = "", category = ""),
                            "drop_categories")
    for (i in seq_len(nrow(drop))) {
      selected <- g$product == drop$product[i] & g$category == drop$category[i]
      if (!any(selected) || !any(chain$categories$product == drop$product[i] &
                                 chain$categories$category == drop$category[i]))
        stop("Unknown or conflicting category removal")
      g <- g[!selected, ]
      e <- e[!.sc_graph_group(drop, e, i), ]
    }
  }
  if (!is.null(add_categories))
    added <- nrow(g) - nrow(new) + seq_len(nrow(new))

  ids <- c(disconnect, restore)
  if ((!is.null(ids) && !is.character(ids)) || anyDuplicated(ids) ||
      !all(ids %in% e$id)) stop("Unknown or conflicting edge edits")
  endpoints <- p$id[p$active]
  if (any(e$id %in% restore & !(e$input %in% endpoints & e$output %in% endpoints)))
    stop("Cannot restore an edge with an inactive endpoint")
  e$active[e$id %in% disconnect] <- FALSE
  e$active[e$id %in% restore] <- TRUE
  entry <- data.frame()
  if (!is.null(connect)) {
    entry <- .sc_graph_edges(connect, list(share = NA_real_,
                                            reference_price = NA_real_,
                                            preserve_cost = FALSE))
    if (!"conduct" %in% names(connect)) {
      source <- match(p$market[match(entry$input, p$id)], m$id)
      entry$conduct[m$supply[source] %in% "bargain"] <- "bargain"
    }
    if (any(entry$id %in% chain$edges$id)) stop("Duplicate edge id")
    e <- rbind(e, entry[names(e)])
  }
  .sc_graph_build(m, p, g, e, entry, reference_chain, added,
                  check_contracts = check_contracts)
}

# A registry selector describes conduct and demand. A fitted stand-alone
# market would also impose its own ownership, costs and deviation payoffs.
.sc_select_models <- function(markets, models) {
  m <- .sc_graph_table(markets, .sc_market_fields, "market")
  ids <- names(models)
  if (!is.list(models) || !length(models) || is.null(ids) || anyDuplicated(ids) ||
      !all(ids %in% m$id)) stop("Supply models as a list named by unique market IDs")
  for (id in ids) {
    i <- match(id, m$id)
    spec <- models[[id]]
    if ((identical(spec, "bargain") || identical(spec, "moncom")) && is.na(m$size[i])) {
      demand <- NA_character_
      supply <- spec
    } else if (!is.na(m$size[i]) && inherits(spec, "antitrust_model_spec") &&
               identical(spec$conduct, "moncom") && spec$demand %in% c("ces", "logit") &&
               identical(spec, antitrust::model_spec(spec$demand, "moncom"))) {
      demand <- spec$demand
      supply <- "moncom"
    } else {
      if (is.na(m$size[i])) stop("Unsupported network model for input market ", id)
      module <- .sc_provider(spec)
      demand <- module$demand
      supply <- module$supply
    }
    if ((!is.na(m$demand[i]) && !identical(m$demand[i], demand)) ||
        (!is.na(m$supply[i]) && m$supply[i] != supply))
      stop("Model conflicts with market selectors for ", id)
    m$demand[i] <- demand
    m$supply[i] <- supply
  }
  m
}

.sc_provider <- function(spec) {
  # Re-register an optional provider when reading a saved graph.
  if (inherits(spec, "coordination_coalition_spec") &&
      !requireNamespace("coordination", quietly = TRUE))
    stop("Install coordination to evaluate a coalition specification")
  provider <- antitrust::network_model(spec)
  if (!is.list(provider) || !is.function(provider$evaluate) ||
      !is.function(provider$weights) || length(provider$demand) != 1L ||
      !is.character(provider$demand) || length(provider$supply) != 1L ||
      !is.character(provider$supply) || anyNA(c(provider$demand, provider$supply)))
    stop("Invalid network model provider")
  provider
}

# Standard selectors and table inputs have one canonical graph representation.
# Store any extension specifications, not captured closures or fitted markets.
.sc_module <- function(chain, market) {
  spec <- chain$models[[market]]
  if (!is.null(spec)) return(.sc_provider(spec))
  NULL
}

.sc_pricing_groups <- function(chain, market) {
  provider <- .sc_module(chain, market)
  m <- chain$markets
  i <- match(market, m$id)
  if (!identical(provider$supply, "bertrand") || m$supply[i] != "bertrand" ||
      m$demand[i] != provider$demand)
    stop("Network extensions require matching Bertrand market selectors")
  p <- chain$products
  rows <- which(p$market == market & !is.na(p$delta))
  id <- p$id[rows]
  owner <- p$owner[rows]
  w <- provider$weights(owner, id)
  n <- length(rows)
  if (!is.matrix(w) || !is.numeric(w) || !identical(dim(w), c(n, n)) ||
      !all(w %in% 0:1) || !all(diag(w) == 1) ||
      any(w[outer(owner, owner, "==")] != 1))
    stop("Pricing weights must be binary and preserve ownership")
  group <- max.col(w, ties.method = "first")
  if (!all(w == outer(group, group, "==")))
    stop("Pricing weights must form disjoint groups")
  split(rows, group)
}

# A joint objective applies only to the group's price controls here. Its
# members' other controls, tax accounts and bilateral contracts remain separate.
.sc_decisions <- function(chain, retail, owner) {
  p <- chain$products
  control <- owner
  members <- list()
  for (market in names(chain$models)) {
    for (group in .sc_pricing_groups(chain, market)) {
      live <- intersect(group, retail)
      if (!length(live)) next
      # An inactive product removes a price choice, but its owner may still
      # earn profits elsewhere in the network that depend on the live prices.
      firms <- unique(p$owner[group])
      if (length(firms) < 2L) next
      label <- paste0("coalition:", market, ":", p$id[live[1L]])
      while (label %in% c(p$owner, names(members))) label <- paste0(label, ".")
      members[[label]] <- firms
      control[match(live, retail)] <- label
    }
  }
  list(control = control, members = members)
}

.sc_exposure <- function(decisions, owner) {
  w <- outer(decisions$control, owner, "==")
  for (id in names(decisions$members))
    w[decisions$control == id, ] <- rep(owner %in% decisions$members[[id]],
      each = sum(decisions$control == id))
  w
}
