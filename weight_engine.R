# Cowpea Zn-Fe DSS V2.2
# Multi-objective weight sensitivity engine

weight_robustness <- readRDS("Weight_Robustness_V2.2.rds")

stopifnot(
  weight_robustness$Version == "2.2",
  nrow(weight_robustness$All_Selections) == 10626,
  nrow(weight_robustness$Context_Robustness) == 6
)

normalize_objective_weights <- function(weights) {
  stopifnot(
    is.numeric(weights),
    length(weights) == 4,
    all(is.finite(weights)),
    all(weights >= 0),
    sum(weights) > 0
  )

  weights <- as.numeric(weights) / sum(weights)
  names(weights) <- c("Yield", "Zinc", "Iron", "Profit")
  weights
}

calculate_weighted_decision <- function(
  data,
  weights = c(Yield = 0.25, Zinc = 0.25,
              Iron = 0.25, Profit = 0.25)
) {

  weights <- normalize_objective_weights(weights)

  if (!'Scenario_Net_Profit' %in% names(data)) {
    stopifnot('Net_Profit_Scenario' %in% names(data))
    data$Scenario_Net_Profit <- data$Net_Profit_Scenario
  }

  objetivos <- as.matrix(data[c(
    "Pred_Yield",
    "Pred_Zn_mgkg",
    "Pred_Fe_mgkg",
    "Scenario_Net_Profit"
  )])

  stopifnot(
    nrow(objetivos) == 48,
    all(is.finite(objetivos))
  )

  normalizar <- function(x) {
    amplitude <- max(x) - min(x)
    if (amplitude == 0) {
      return(rep(1, length(x)))
    }
    (x - min(x)) / amplitude
  }

  norm <- apply(objetivos, 2, normalizar)

  distancia <- sqrt(as.numeric(
    ((1 - norm)^2) %*% weights
  ))

  resultado <- data
  resultado$Weighted_Distance <- distancia
  resultado$Weighted_Global_Rank <- NA_integer_

  ordem <- order(
    distancia,
    as.character(resultado$AppMode),
    resultado$Zn,
    resultado$Fe
  )

  resultado$Weighted_Global_Rank[ordem] <-
    seq_along(ordem)

  resultado$Treatment_ID <- paste(
    resultado$AppMode,
    resultado$Zn,
    resultado$Fe,
    sep = "|"
  )

  resultado
}
