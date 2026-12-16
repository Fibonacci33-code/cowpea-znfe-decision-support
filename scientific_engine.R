

# ============================================================
# COWPEA Zn-Fe DECISION SUPPORT FRAMEWORK
# Scientific integration layer - Prototype V2.3
# ============================================================

scientific_engine <- readRDS(
  "ML_framework_V2.3_HARMONIZADO.rds"
)

scientific_config <- scientific_engine$configuracao

scientific_limitations <- scientific_engine$limitacoes

# ------------------------------------------------------------
# 1. Harmonized experimental data
# ------------------------------------------------------------

dados_decisao <- scientific_engine$dados_decisao

grid_decisao <- scientific_engine$grid_decisao

modelo_final_rf_zn <- scientific_engine$modelo_rf_zn

modelo_final_rf_fe <- scientific_engine$modelo_rf_fe

pred_yield_ensemble <- scientific_engine$ann_ensemble

# ------------------------------------------------------------
# 2. Economic accounting models
# ------------------------------------------------------------

economic_models <- c(
  "Reference",
  "Cumulative"
)

get_economic_data <- function(
    accounting = c("Reference", "Cumulative")) {

  accounting <- match.arg(accounting)

  dados <- scientific_engine$sensibilidade_economica

  dados <- dados[
    dados$Economic_Model == accounting,
    ,
    drop = FALSE
  ]

  stopifnot(
    nrow(dados) == 144,
    !anyDuplicated(
      dados[c("Scenario", "AppMode", "Zn", "Fe")]
    )
  )

  # Compatibility with original Shiny variable names

  dados$Total_Cost_Scenario <-
    dados$Scenario_Total_Cost

  dados$Gross_Revenue_Scenario <-
    dados$Scenario_Revenue

  dados$Net_Profit_Scenario <-
    dados$Scenario_Net_Profit

  dados$Pareto_4obj_scenario <-
    dados$Scenario_Pareto

  dados$Dist_Ideal_4_scenario <-
    dados$Scenario_Distance

  dados$Rank_4obj_scenario <-
    dados$Scenario_Pareto_Rank

  dados
}

# ------------------------------------------------------------
# 3. Strategic treatments
# ------------------------------------------------------------

economic_key_treatments <-
  scientific_engine$tratamentos_estrategicos

economic_key_treatments$Treatment <- paste0(
  format(
    economic_key_treatments$Zn,
    trim = TRUE,
    scientific = FALSE
  ),
  " Zn + ",
  format(
    economic_key_treatments$Fe,
    trim = TRUE,
    scientific = FALSE
  ),
  " Fe + ",
  economic_key_treatments$AppMode
)

# ------------------------------------------------------------
# 4. Experimental uncertainty
# ------------------------------------------------------------

experimental_uncertainty <-
  scientific_engine$incerteza_experimental

# ------------------------------------------------------------
# 5. Predictive performance and benchmark
# ------------------------------------------------------------

model_performance <-
  scientific_engine$desempenho_modelos

# ------------------------------------------------------------
# 6. Internal consistency checks
# ------------------------------------------------------------

stopifnot(

  nrow(dados_decisao) == 192,

  nrow(grid_decisao) == 48,

  nrow(economic_key_treatments) == 5,

  nrow(experimental_uncertainty) == 48,

  nrow(model_performance) == 12,

  nrow(get_economic_data("Reference")) == 144,

  nrow(get_economic_data("Cumulative")) == 144,

  identical(
    scientific_config$operational_recommendations,
    FALSE
  )
)





# ============================================================
# 7. ECONOMIC COMPATIBILITY LAYER - ML-065
# ============================================================

normalize_economic_objective <- function(x) {

  amplitude <- max(x) - min(x)

  if (amplitude == 0) {
    return(rep(1, length(x)))
  }

  (x - min(x)) / amplitude
}

build_compatible_economics <- function(
    accounting = c("Reference", "Cumulative")) {

  accounting <- match.arg(accounting)

  result <- get_economic_data(accounting)

  multiplier <- result$Cost_Multiplier

  frequency <- if (accounting == "Cumulative") {

    unname(scientific_config$cumulative_multiplier[as.character(result$AppMode)])

  } else {

    rep(1, nrow(result))
  }

  result$Application_Cost_Scenario <-
    result$Application_Cost * multiplier

  result$Zn_Cost_Scenario <-
    result$Zn *
    scientific_config$zn_product_price *
    frequency *
    multiplier

  result$Fe_Cost_Scenario <-
    result$Fe *
    scientific_config$fe_product_price *
    frequency *
    multiplier

  calculated_cost <-
    scientific_config$baseline_cost * multiplier +
    result$Application_Cost_Scenario +
    result$Zn_Cost_Scenario +
    result$Fe_Cost_Scenario

  stopifnot(
    max(abs(
      calculated_cost -
      result$Total_Cost_Scenario
    )) < 1e-6
  )

  result$Yield_norm <- NA_real_
  result$Zn_norm <- NA_real_
  result$Fe_norm <- NA_real_
  result$Profit_norm <- NA_real_

  for (scenario in unique(result$Scenario)) {

    idx <- which(result$Scenario == scenario)

    result$Yield_norm[idx] <-
      normalize_economic_objective(
        result$Pred_Yield[idx]
      )

    result$Zn_norm[idx] <-
      normalize_economic_objective(
        result$Pred_Zn_mgkg[idx]
      )

    result$Fe_norm[idx] <-
      normalize_economic_objective(
        result$Pred_Fe_mgkg[idx]
      )

    result$Profit_norm[idx] <-
      normalize_economic_objective(
        result$Net_Profit_Scenario[idx]
      )
  }

  result
}

# Default historical reference accounting

resultado_cenarios <-
  build_compatible_economics("Reference")

sensibilidade_economica <-
  resultado_cenarios

# Baseline economic grid

grid_economico <-
  scientific_engine$economia_referencia

baseline_data <- resultado_cenarios[
  resultado_cenarios$Scenario == "Baseline",
  ,
  drop = FALSE
]

treatment_key <- function(x) {

  paste(
    as.character(x$AppMode),
    x$Zn,
    x$Fe,
    sep = "|"
  )
}

idx <- match(
  treatment_key(grid_economico),
  treatment_key(baseline_data)
)

stopifnot(
  !anyNA(idx),
  !anyDuplicated(idx)
)

grid_economico$Pareto_4obj <-
  baseline_data$Pareto_4obj_scenario[idx]

for (column in c(
  "Yield_norm",
  "Zn_norm",
  "Fe_norm",
  "Profit_norm"
)) {

  grid_economico[[column]] <-
    baseline_data[[column]][idx]
}

stopifnot(

  nrow(grid_economico) == 48,

  nrow(resultado_cenarios) == 144,

  nrow(sensibilidade_economica) == 144,

  sum(grid_economico$Pareto_4obj) == 1,

  !anyNA(grid_economico),

  max(abs(
    grid_economico$Net_Profit -
    baseline_data$Net_Profit_Scenario[idx]
  )) < 1e-6
)


