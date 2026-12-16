
# Cowpea Zn-Fe Decision Support Framework V2.3
# Reproduction of archived scientific decision results.
# No predictive model refitting is performed.

local({

  cat("\n=== COWPEA ZN-FE DSS V2.3 ===\n")
  cat("Scientific decision reproduction\n")

  candidates <- c(".", "..")

  valid <- vapply(
    candidates,
    function(x) {
      file.exists(
        file.path(
          x,
          "ML_framework_V2.3_HARMONIZADO.rds"
        )
      ) &&
      file.exists(
        file.path(x, "scientific_engine.R")
      )
    },
    logical(1)
  )

  stopifnot(any(valid))

  repo <- normalizePath(
    candidates[which(valid)[1]],
    winslash = "/",
    mustWork = TRUE
  )

  previous_dir <- getwd()
  on.exit(setwd(previous_dir), add = TRUE)

  setwd(repo)

  env <- new.env(parent = globalenv())

  sys.source(
    "scientific_engine.R",
    envir = env
  )

  sys.source(
    "weight_engine.R",
    envir = env
  )

  framework <- readRDS(
    "ML_framework_V2.3_HARMONIZADO.rds"
  )

  weights_archive <- readRDS(
    "Weight_Robustness_V2.3.rds"
  )

  economics <- readRDS(
    paste0(
      "scientific_data/",
      "Cowpea_IV_Economic_Results_FINAL.rds"
    )
  )

  pareto <- readRDS(
    paste0(
      "scientific_data/",
      "Cowpea_IV_Pareto_Results_FINAL.rds"
    )
  )

  tables <- readRDS(
    paste0(
      "scientific_data/",
      "Cowpea_IV_Publication_Tables_MASTER_FINAL.rds"
    )
  )

  sensitivity <- readRDS(
    paste0(
      "scientific_data/",
      "Cowpea_IV_Sensitivity_Robustness_FINAL.rds"
    )
  )

  stopifnot(
    nrow(framework$dados_decisao) == 192L,
    nrow(framework$grid_decisao) == 48L,
    identical(
      as.character(env$scientific_config$version),
      "2.3"
    ),
    identical(
      as.character(weights_archive$Version),
      "2.3"
    ),
    identical(
      as.numeric(
        env$scientific_config$cumulative_multiplier[
          c("S", "F", "SF")
        ]
      ),
      c(1, 1, 2)
    )
  )

  cat("\n=== EXPERIMENTAL FOUNDATION ===\n")
  cat("Experimental plots: 192\n")
  cat("Treatments: 48\n")
  cat("Blocks: 4\n")
  cat("Cumulative multipliers: S=1, F=1, SF=2\n")

  # Independent calculation of Pareto membership

  nondominated <- function(x) {

    vapply(
      seq_len(nrow(x)),
      function(i) {

        !any(
          vapply(
            seq_len(nrow(x)),
            function(j) {

              all(x[j, ] >= x[i, ]) &&
                any(x[j, ] > x[i, ])
            },
            logical(1)
          )
        )
      },
      logical(1)
    )
  }

  normalize <- function(x) {

    r <- range(x)

    if (diff(r) == 0) {
      return(rep(1, length(x)))
    }

    (x - r[1]) / diff(r)
  }

  contexts <- framework$sensibilidade_economica

  stopifnot(nrow(contexts) == 288L)

  objective_columns <- c(
    "Pred_Yield",
    "Pred_Zn_mgkg",
    "Pred_Fe_mgkg",
    "Scenario_Net_Profit"
  )

  context_results <- list()
  k <- 0L

  cat("\n=== ECONOMIC AND PARETO REPRODUCTION ===\n")

  for (accounting in c("Reference", "Cumulative")) {

    for (scenario in c(
      "Unfavorable",
      "Baseline",
      "Favorable"
    )) {

      d <- contexts[
        contexts$Economic_Model == accounting &
          contexts$Scenario == scenario,
        ,
        drop = FALSE
      ]

      stopifnot(nrow(d) == 48L)

      x <- as.matrix(d[, objective_columns])

      p <- nondominated(x)

      stopifnot(
        identical(
          unname(p),
          unname(as.logical(d$Scenario_Pareto))
        )
      )

      norm <- apply(x, 2, normalize)

      distance <- sqrt(
        rowSums((1 - norm)^2 * 0.25)
      )

      stopifnot(
        max(
          abs(distance - d$Scenario_Distance)
        ) < 1e-8
      )

      eligible <- which(p)

      balanced <- eligible[
        which.min(distance[eligible])
      ]

      maximum_profit <- which.max(
        d$Scenario_Net_Profit
      )

      stopifnot(
        max(
          abs(
            d$Scenario_Revenue -
              d$Scenario_Total_Cost -
              d$Scenario_Net_Profit
          )
        ) < 1e-8
      )

      treatment_id <- paste(
        d$AppMode,
        d$Zn,
        d$Fe,
        sep = "-"
      )

      k <- k + 1L

      context_results[[k]] <- data.frame(
        Accounting = accounting,
        Scenario = scenario,
        Pareto_Count = sum(p),
        Balanced_Treatment = treatment_id[balanced],
        Pred_Yield = d$Pred_Yield[balanced],
        Pred_Zn = d$Pred_Zn_mgkg[balanced],
        Pred_Fe = d$Pred_Fe_mgkg[balanced],
        Balanced_Profit =
          d$Scenario_Net_Profit[balanced],
        Balanced_Distance = distance[balanced],
        Maximum_Profit_Treatment =
          treatment_id[maximum_profit],
        Maximum_Profit =
          d$Scenario_Net_Profit[maximum_profit]
      )
    }
  }

  results <- do.call(rbind, context_results)

  print(results, row.names = FALSE)

  baseline <- results[
    results$Scenario == "Baseline",
    ,
    drop = FALSE
  ]

  reference <- baseline[
    baseline$Accounting == "Reference",
    ,
    drop = FALSE
  ]

  cumulative <- baseline[
    baseline$Accounting == "Cumulative",
    ,
    drop = FALSE
  ]

  stopifnot(
    reference$Pareto_Count == 1L,
    cumulative$Pareto_Count == 4L,
    reference$Balanced_Treatment == "SF-15-15",
    cumulative$Balanced_Treatment == "SF-15-15",
    cumulative$Maximum_Profit_Treatment == "F-15-15",
    abs(reference$Balanced_Profit - 982.3470) < 0.01,
    abs(cumulative$Balanced_Profit - 884.8470) < 0.01,
    abs(cumulative$Maximum_Profit - 930.3974) < 0.01
  )

  # Recompute all archived weight-context decisions.

  cat("\n=== OBJECTIVE-WEIGHT REPRODUCTION ===\n")

  decisions <- weights_archive$All_Selections

  stopifnot(nrow(decisions) == 10626L)

  weight_columns <- c(
    "Weight_Yield",
    "Weight_Zn",
    "Weight_Fe",
    "Weight_Profit"
  )

  reproduced <- logical(nrow(decisions))
  reproduced_distance <- numeric(nrow(decisions))

  for (accounting in c("Reference", "Cumulative")) {

    for (scenario in c(
      "Unfavorable",
      "Baseline",
      "Favorable"
    )) {

      d <- contexts[
        contexts$Economic_Model == accounting &
          contexts$Scenario == scenario,
        ,
        drop = FALSE
      ]

      idx <- which(
        decisions$Economic_Model == accounting &
          decisions$Scenario == scenario
      )

      stopifnot(
        nrow(d) == 48L,
        length(idx) == 1771L
      )

      x <- as.matrix(d[, objective_columns])
      norm <- apply(x, 2, normalize)

      w <- as.matrix(
        decisions[idx, weight_columns]
      )

      stopifnot(
        max(abs(rowSums(w) - 1)) < 1e-8,
        all(w >= 0)
      )

      distances <- sqrt(
        pmax(
          (1 - norm)^2 %*% t(w),
          0
        )
      )

      eligible <- which(d$Scenario_Pareto)

      ids <- paste(
        d$AppMode,
        d$Zn,
        d$Fe,
        sep = "|"
      )

      for (j in seq_along(idx)) {

        winner <- eligible[
          which.min(distances[eligible, j])
        ]

        reproduced[idx[j]] <-
          ids[winner] ==
          as.character(
            decisions$Treatment_ID[idx[j]]
          )

        reproduced_distance[idx[j]] <-
          distances[winner, j]
      }

      cat(
        accounting,
        scenario,
        ":",
        sum(reproduced[idx]),
        "/",
        length(idx),
        "\n"
      )
    }
  }

  stopifnot(
    all(reproduced),
    max(
      abs(
        reproduced_distance -
          decisions$Distance
      )
    ) < 1e-8
  )

  sf_selected <- (
    as.character(decisions$AppMode) == "SF" &
      decisions$Zn == 15 &
      decisions$Fe == 15
  )

  interior <- rowSums(
    decisions[, weight_columns] > 0
  ) == 4L

  strategic <- weights_archive$
    Strategic_Profile_Selections

  strategic_sf <- (
    as.character(strategic$AppMode) == "SF" &
      strategic$Zn == 15 &
      strategic$Fe == 15
  )

  global_percent <- 100 * mean(sf_selected)

  interior_percent <- 100 * mean(
    sf_selected[interior]
  )

  strategic_percent <- 100 * mean(strategic_sf)

  stopifnot(
    sum(sf_selected) == 10195L,
    sum(interior) == 5814L,
    sum(sf_selected & interior) == 5654L,
    nrow(strategic) == 42L,
    sum(strategic_sf) == 41L,
    length(unique(decisions$Treatment_ID)) == 4L,
    sensitivity$Final_SF15_15_Count == 10195L
  )

  cat("\n=== ROBUSTNESS SUMMARY ===\n")
  cat("Weight configurations: 1771\n")
  cat("Economic contexts: 6\n")
  cat("Weight-context decisions: 10626\n")
  cat("Candidate-treatment evaluations: 510048\n")
  cat("Reproduced decisions:", sum(reproduced), "\n")
  cat("SF-15-15 selections:", sum(sf_selected), "\n")
  cat("Global robustness:", global_percent, "%\n")
  cat("Interior robustness:", interior_percent, "%\n")
  cat("Strategic robustness:", strategic_percent, "%\n")

  cat("\n=== MODEL PERFORMANCE ===\n")

  print(framework$desempenho_modelos)

  cat("\n=== PUBLICATION TABLE INVENTORY ===\n")

  stopifnot(length(tables$Tables) == 9L)

  print(
    data.frame(
      Table = names(tables$Tables),
      Rows = vapply(
        tables$Tables,
        nrow,
        integer(1)
      ),
      Columns = vapply(
        tables$Tables,
        ncol,
        integer(1)
      )
    ),
    row.names = FALSE
  )

  cat("\n=== FINAL STATUS ===\n")
  cat("Economic contexts validated: 6/6\n")
  cat("Pareto membership and distances: PASSED\n")
  cat("Weight decisions reproduced: 10626/10626\n")
  cat("Publication tables available: 9/9\n")
  cat("Predictive models refitted: NO\n")
  cat("Scientific archives modified: NO\n")
  cat("External predictive validation: NOT ESTABLISHED\n")

  cat("\nV2.3 REPRODUCTION COMPLETED SUCCESSFULLY\n")

})
