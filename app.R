# ============================================================
# COWPEA Zn-Fe DECISION SUPPORT FRAMEWORK
# Experimental Prototype V2.3
# ============================================================

library(shiny)
library(dplyr)
library(ggplot2)
library(ranger)
library(nnet)

# ------------------------------------------------------------
# 1. LOAD HARMONIZED ANALYTICAL ENGINE V2.3
# ------------------------------------------------------------


# ============================================================
# HARMONIZED SCIENTIFIC ENGINE - V2.3
# Transitional integration: not ready for deployment
# ============================================================
source("scientific_engine.R", local = TRUE)

# Validated multi-objective weight engine
source("weight_engine.R", local = TRUE)

stopifnot(nrow(dados_decisao) == 192)
stopifnot(nrow(grid_decisao) == 48)
stopifnot(nrow(model_performance) == 12)
stopifnot(nrow(economic_key_treatments) == 5)


# ------------------------------------------------------------
# 1A. EXPERIMENTAL DOMAIN CHECK FOR CLOUD
# ------------------------------------------------------------

check_domain <- function(Zn, Fe, AppMode) {

  valid_zn <- c(0, 7.5, 15, 22.5)
  valid_fe <- c(0, 5, 15, 25)
  valid_mode <- c("S", "F", "SF")

  within_domain <-
    Zn %in% valid_zn &&
    Fe %in% valid_fe &&
    AppMode %in% valid_mode

  warning_message <- if (within_domain) {
    paste(
      "Recommendation is within the experimental domain.",
      "It corresponds to one of the 48 Zn × Fe × application-mode",
      "combinations evaluated in the field experiment."
    )
  } else {
    paste(
      "Warning: recommendation is outside the experimental domain.",
      "This prototype should only be used for the 48 experimentally",
      "tested Zn × Fe × application-mode combinations."
    )
  }

  data.frame(
    Within_Experimental_Domain = within_domain,
    Warning = warning_message,
    stringsAsFactors = FALSE
  )
}

# ------------------------------------------------------------
# 1A. RESTORE SCENARIO RECOMMENDATION FUNCTION FOR CLOUD
# ------------------------------------------------------------

recommend_treatment_scenario <- function(
    objective = c(
      "max_yield",
      "max_zn",
      "max_fe",
      "max_profit",
      "balanced"
    ),
    scenario = c(
      "Baseline",
      "Favorable",
      "Unfavorable"
    ),
    economic_data = resultado_cenarios
) {

  objective <- match.arg(objective)
  scenario  <- match.arg(scenario)

  scenario_data <- economic_data %>%
    filter(Scenario == scenario)

  recommendation <- switch(

    objective,

    max_yield =
      scenario_data %>%
      arrange(desc(Pred_Yield)) %>%
      slice_head(n = 1),

    max_zn =
      scenario_data %>%
      arrange(desc(Pred_Zn_mgkg)) %>%
      slice_head(n = 1),

    max_fe =
      scenario_data %>%
      arrange(desc(Pred_Fe_mgkg)) %>%
      slice_head(n = 1),

    max_profit =
      scenario_data %>%
      arrange(desc(Net_Profit_Scenario)) %>%
      slice_head(n = 1),

    balanced =
      scenario_data %>%
      filter(Pareto_4obj_scenario) %>%
      arrange(Dist_Ideal_4_scenario) %>%
      slice_head(n = 1)
  )

  domain_result <- check_domain(
    Zn = recommendation$Zn[1],
    Fe = recommendation$Fe[1],
    AppMode = as.character(recommendation$AppMode[1])
  )

  objective_label <- switch(
    objective,
    max_yield  = "Maximum Yield",
    max_zn     = "Maximum Grain Zn",
    max_fe     = "Maximum Grain Fe",
    max_profit = "Maximum Net Profit",
    balanced   = "Best Balanced Bioeconomic Compromise"
  )

  output <- data.frame(
    Scenario = scenario,
    Objective = objective_label,
    Zn_kg_ha = recommendation$Zn[1],
    Fe_kg_ha = recommendation$Fe[1],
    Application_Mode = as.character(recommendation$AppMode[1]),
    Predicted_Yield_kg_ha = recommendation$Pred_Yield[1],
    Predicted_Grain_Zn_mg_kg = recommendation$Pred_Zn_mgkg[1],
    Predicted_Grain_Fe_mg_kg = recommendation$Pred_Fe_mgkg[1],
    Net_Profit_USD_ha = recommendation$Net_Profit_Scenario[1],
    Economic_Accounting = as.character(recommendation$Economic_Model[1]),
    Within_Experimental_Domain =
      domain_result$Within_Experimental_Domain[1],
    Reliability_Message =
      domain_result$Warning[1]
  )

  return(output)
}

# ------------------------------------------------------------
# 1A.2 REBUILD TREATMENT-LEVEL EXPERIMENTAL UNCERTAINTY
# ------------------------------------------------------------

if (!exists("dados_decisao")) {

  if (exists("dados_real")) {

    dados_decisao <- dados_real %>%
      transmute(
        Block   = factor(Block),
        AppMode = factor(AppMode),
        Zn      = as.numeric(as.character(Zn)),
        Fe      = as.numeric(as.character(Fe)),
        Yield   = as.numeric(Yield),
        Zn_mgkg = as.numeric(Zn_mgkg),
        Fe_mgkg = as.numeric(Fe_mgkg)
      )

  } else {

    stop(
      "Required experimental data objects were not found in the harmonized analytical framework V2.3."
    )
  }
}

treatment_uncertainty <- dados_decisao %>%
  group_by(
    Zn,
    Fe,
    AppMode
  ) %>%
  summarise(

    Experimental_n = dplyr::n(),

    Observed_Yield_Mean = mean(
      Yield,
      na.rm = TRUE
    ),

    Observed_Yield_SD = sd(
      Yield,
      na.rm = TRUE
    ),

    Observed_Zn_Mean = mean(
      Zn_mgkg,
      na.rm = TRUE
    ),

    Observed_Zn_SD = sd(
      Zn_mgkg,
      na.rm = TRUE
    ),

    Observed_Fe_Mean = mean(
      Fe_mgkg,
      na.rm = TRUE
    ),

    Observed_Fe_SD = sd(
      Fe_mgkg,
      na.rm = TRUE
    ),

    .groups = "drop"
  ) %>%
  mutate(

    t_critical =
      qt(
        0.975,
        df = Experimental_n - 1
      ),

    Observed_Yield_SE =
      Observed_Yield_SD /
      sqrt(Experimental_n),

    Observed_Zn_SE =
      Observed_Zn_SD /
      sqrt(Experimental_n),

    Observed_Fe_SE =
      Observed_Fe_SD /
      sqrt(Experimental_n),

    Observed_Yield_LCL95 =
      Observed_Yield_Mean -
      t_critical *
      Observed_Yield_SE,

    Observed_Yield_UCL95 =
      Observed_Yield_Mean +
      t_critical *
      Observed_Yield_SE,

    Observed_Zn_LCL95 =
      Observed_Zn_Mean -
      t_critical *
      Observed_Zn_SE,

    Observed_Zn_UCL95 =
      Observed_Zn_Mean +
      t_critical *
      Observed_Zn_SE,

    Observed_Fe_LCL95 =
      Observed_Fe_Mean -
      t_critical *
      Observed_Fe_SE,

    Observed_Fe_UCL95 =
      Observed_Fe_Mean +
      t_critical *
      Observed_Fe_SE
  )

stopifnot(
  nrow(treatment_uncertainty) == 48
)

# ------------------------------------------------------------
# 1A.3 SELF-CONTAINED RECOMMENDATION + UNCERTAINTY WRAPPER
# ------------------------------------------------------------

recommend_treatment_with_uncertainty <- function(
    objective = c(
      "max_yield",
      "max_zn",
      "max_fe",
      "max_profit",
      "balanced"
    ),
    scenario = c(
      "Baseline",
      "Favorable",
      "Unfavorable"
    ),
    economic_data = resultado_cenarios
) {

  objective <- match.arg(objective)
  scenario  <- match.arg(scenario)

  recommendation <-
    recommend_treatment_scenario(
      objective = objective,
      scenario = scenario,
      economic_data = economic_data
    )

  uncertainty_row <-
    treatment_uncertainty %>%
    filter(
      Zn == recommendation$Zn_kg_ha[1],
      Fe == recommendation$Fe_kg_ha[1],
      as.character(AppMode) ==
        recommendation$Application_Mode[1]
    ) %>%
    slice_head(
      n = 1
    )

  if (nrow(uncertainty_row) != 1) {

    stop(
      "Experimental uncertainty information was not found for the selected treatment."
    )
  }

  output <- bind_cols(
    recommendation,
    uncertainty_row %>%
      select(
        Experimental_n,
        Observed_Yield_Mean,
        Observed_Yield_LCL95,
        Observed_Yield_UCL95,
        Observed_Zn_Mean,
        Observed_Zn_LCL95,
        Observed_Zn_UCL95,
        Observed_Fe_Mean,
        Observed_Fe_LCL95,
        Observed_Fe_UCL95
      )
  )

  return(output)
}

# ------------------------------------------------------------
# 1A.4 LOCAL ECONOMIC SCENARIO SIMULATION
# ------------------------------------------------------------



calculate_local_economics <- function(
    grain_price_local = 0.70,
    zn_price_local = 0.87,
    fe_price_local = 5.63,
    baseline_cost_local = 234.72,
    cost_s = 43.82,
    cost_f = 62.59,
    cost_sf = 106.41,
    accounting = c("Reference", "Cumulative")
) {

  accounting <- match.arg(accounting)

  parameters <- c(
    grain_price_local,
    zn_price_local,
    fe_price_local,
    baseline_cost_local,
    cost_s,
    cost_f,
    cost_sf
  )

  if (
    length(parameters) != 7 ||
    !all(is.finite(parameters)) ||
    any(parameters < 0)
  ) {
    stop(
      "Economic parameters must be finite, non-negative numbers."
    )
  }

  result <- build_compatible_economics(
    accounting
  )

  cost_multiplier <- unname(
    scientific_config$scenario_cost_multiplier[
      as.character(result$Scenario)
    ]
  )

  revenue_multiplier <- unname(
    scientific_config$scenario_revenue_multiplier[
      as.character(result$Scenario)
    ]
  )

  application_costs <- c(
    S = cost_s,
    F = cost_f,
    SF = cost_sf
  )

  frequency <- if (
    accounting == "Cumulative"
  ) {

    unname(
      scientific_config$cumulative_multiplier[
        as.character(result$AppMode)
      ]
    )

  } else {

    rep(1, nrow(result))
  }

  result$Grain_Price <-
    grain_price_local *
    revenue_multiplier

  result$Application_Cost <- unname(
    application_costs[
      as.character(result$AppMode)
    ]
  )

  result$Application_Cost_Scenario <-
    result$Application_Cost *
    cost_multiplier

  result$Zn_Cost_Scenario <-
    result$Zn *
    zn_price_local *
    frequency *
    cost_multiplier

  result$Fe_Cost_Scenario <-
    result$Fe *
    fe_price_local *
    frequency *
    cost_multiplier

  result$Total_Cost_Scenario <-
    baseline_cost_local * cost_multiplier +
    result$Application_Cost_Scenario +
    result$Zn_Cost_Scenario +
    result$Fe_Cost_Scenario

  result$Gross_Revenue_Scenario <-
    result$Pred_Yield *
    result$Grain_Price

  result$Net_Profit_Scenario <-
    result$Gross_Revenue_Scenario -
    result$Total_Cost_Scenario

  result$Rank_4obj_scenario <- NA_integer_

  for (scenario in unique(result$Scenario)) {

    idx <- which(
      result$Scenario == scenario
    )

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

    normalized <- as.matrix(
      result[idx, c(
        "Yield_norm",
        "Zn_norm",
        "Fe_norm",
        "Profit_norm"
      )]
    )

    weights <- unname(
      scientific_config$objective_weights[
        c("Yield", "Zinc", "Iron", "Profit")
      ]
    )

    result$Dist_Ideal_4_scenario[idx] <-
      sqrt(
        as.vector(
          (1 - normalized)^2 %*% weights
        )
      )

    objectives <- as.matrix(
      result[idx, c(
        "Pred_Yield",
        "Pred_Zn_mgkg",
        "Pred_Fe_mgkg",
        "Net_Profit_Scenario"
      )]
    )

    efficient <- vapply(

      seq_len(nrow(objectives)),

      function(i) {

        !any(vapply(

          seq_len(nrow(objectives)),

          function(j) {

            all(
              objectives[j, ] >= objectives[i, ]
            ) &&
            any(
              objectives[j, ] > objectives[i, ]
            )
          },

          logical(1)
        ))
      },

      logical(1)
    )

    result$Pareto_4obj_scenario[idx] <-
      efficient

    pareto_idx <- idx[efficient]

    ordered_idx <- pareto_idx[
      order(
        result$Dist_Ideal_4_scenario[pareto_idx],
        as.character(result$AppMode[pareto_idx]),
        result$Zn[pareto_idx],
        result$Fe[pareto_idx]
      )
    ]

    result$Rank_4obj_scenario[ordered_idx] <-
      seq_along(ordered_idx)
  }

  # Synchronize scientific scenario aliases

  result$Scenario_Total_Cost <-
    result$Total_Cost_Scenario

  result$Scenario_Revenue <-
    result$Gross_Revenue_Scenario

  result$Scenario_Net_Profit <-
    result$Net_Profit_Scenario

  result$Scenario_Pareto <-
    result$Pareto_4obj_scenario

  result$Scenario_Distance <-
    result$Dist_Ideal_4_scenario


  result$Scenario_Pareto_Rank <-
    result$Rank_4obj_scenario

  result$Scenario_Global_Rank <-
    NA_integer_

  for (scenario in unique(result$Scenario)) {

    idx <- which(result$Scenario == scenario)

    ordered_global <- idx[order(
      result$Dist_Ideal_4_scenario[idx],
      as.character(result$AppMode[idx]),
      result$Zn[idx],
      result$Fe[idx]
    )]

    result$Scenario_Global_Rank[ordered_global] <-
      seq_along(ordered_global)
  }

  result$Scenario_Rank <-
    result$Scenario_Global_Rank

  result$Scenario_Balanced <- FALSE
  result$Scenario_Maximum_Profit <- FALSE

  for (scenario in unique(result$Scenario)) {

    idx <- which(result$Scenario == scenario)

    efficient_idx <- idx[
      result$Scenario_Pareto[idx]
    ]

    best_balanced <- efficient_idx[
      which.min(
        result$Scenario_Pareto_Rank[efficient_idx]
      )
    ]

    best_profit <- idx[
      which.max(result$Scenario_Net_Profit[idx])
    ]

    result$Scenario_Balanced[best_balanced] <- TRUE
    result$Scenario_Maximum_Profit[best_profit] <- TRUE
  }


  result
}



# ------------------------------------------------------------
# 1B. RECONSTRUCT VISUALIZATION OBJECTS
# ------------------------------------------------------------

# Pareto dataset used by the Shiny visualization.
pareto_plot_data <- grid_economico %>%
  mutate(
    Pareto = Pareto_4obj
  )

# Economic robustness dataset.
economic_robustness <- sensibilidade_economica %>%
  mutate(
    Treatment = paste0(
      format(Zn, trim = TRUE, scientific = FALSE),
      " Zn + ",
      format(Fe, trim = TRUE, scientific = FALSE),
      " Fe + ",
      AppMode
    )
  )

# Strategic treatments used in the economic robustness plot.


# Strategic treatments from the harmonized scientific engine

economic_key_treatments <-
  scientific_engine$tratamentos_estrategicos %>%
  mutate(

    AppMode = as.character(AppMode),

    Treatment = paste0(
      format(
        Zn,
        trim = TRUE,
        scientific = FALSE
      ),
      " Zn + ",
      format(
        Fe,
        trim = TRUE,
        scientific = FALSE
      ),
      " Fe + ",
      AppMode
    )
  )


# Internal consistency checks
stopifnot(
  nrow(pareto_plot_data) == 48,
  nrow(economic_robustness) == 144,
  nrow(economic_key_treatments) == 5
)

# ------------------------------------------------------------
# 2. HELPER FUNCTIONS
# ------------------------------------------------------------

application_label <- function(x) {

  dplyr::case_when(
    x == "S"  ~ "Soil",
    x == "F"  ~ "Foliar",
    x == "SF" ~ "Soil + Foliar",
    TRUE      ~ x
  )
}

objective_labels <- c(
  "Maximum grain yield" = "max_yield",
  "Maximum grain Zn" = "max_zn",
  "Maximum grain Fe" = "max_fe",
  "Maximum net profit" = "max_profit",
  "Balanced bioeconomic compromise" = "balanced"
)

scenario_labels <- c(
  "Baseline" = "Baseline",
  "Favorable" = "Favorable",
  "Unfavorable" = "Unfavorable"
)

# ------------------------------------------------------------
# 3. MODEL RELIABILITY DATA
# ------------------------------------------------------------



# ============================================================
# HARMONIZED MODEL PERFORMANCE - ML-068
# ============================================================

calculate_predictive_metrics <- function(
    observed,
    predicted,
    outcome,
    model) {

  stopifnot(
    length(observed) == length(predicted),
    all(is.finite(observed)),
    all(is.finite(predicted))
  )

  data.frame(

    Outcome = outcome,

    Model = model,

    RMSE = sqrt(
      mean((observed - predicted)^2)
    ),

    MAE = mean(
      abs(observed - predicted)
    ),

    R2 = 1 -
      sum((observed - predicted)^2) /
      sum((observed - mean(observed))^2),

    Pearson_r = cor(
      observed,
      predicted,
      method = "pearson"
    ),

    Spearman_rho = cor(
      observed,
      predicted,
      method = "spearman"
    ),

    check.names = FALSE
  )
}

predictions_lobo <-
  scientific_engine$predicoes_lobo

stopifnot(

  nrow(predictions_lobo) == 192,

  all(
    c(
      "Block",
      "AppMode",
      "Zn",
      "Fe",
      "Yield",
      "Zn_mgkg",
      "Fe_mgkg",
      "Pred_Yield_ANN",
      "Pred_Zn_RF",
      "Pred_Fe_RF"
    ) %in% names(predictions_lobo)
  )
)

build_performance_table <- function(data) {

  rbind(

    calculate_predictive_metrics(
      data$Yield,
      data$Pred_Yield_ANN,
      "Grain yield",
      "ANN ensemble"
    ),

    calculate_predictive_metrics(
      data$Zn_mgkg,
      data$Pred_Zn_RF,
      "Grain Zn",
      "Random Forest"
    ),

    calculate_predictive_metrics(
      data$Fe_mgkg,
      data$Pred_Fe_RF,
      "Grain Fe",
      "Random Forest"
    )
  )
}

# Plot-level internal validation

plot_level_performance <-
  build_performance_table(
    predictions_lobo
  )

# Treatment-level aggregation of LOBO predictions

predictions_treatment <- aggregate(

  predictions_lobo[c(
    "Yield",
    "Zn_mgkg",
    "Fe_mgkg",
    "Pred_Yield_ANN",
    "Pred_Zn_RF",
    "Pred_Fe_RF"
  )],

  by = predictions_lobo[c(
    "AppMode",
    "Zn",
    "Fe"
  )],

  FUN = mean
)

stopifnot(
  nrow(predictions_treatment) == 48
)

treatment_level_performance <-
  build_performance_table(
    predictions_treatment
  )

# Consolidated performance including treatment-mean benchmark

benchmark_performance <-
  scientific_engine$desempenho_modelos

stopifnot(
  nrow(plot_level_performance) == 3,
  nrow(treatment_level_performance) == 3,
  nrow(benchmark_performance) == 12
)



# ------------------------------------------------------------
# 4. USER INTERFACE
# ------------------------------------------------------------

ui <- fluidPage(

  tags$head(
    tags$link(rel = "stylesheet", type = "text/css", href = "style.css"),
    tags$script(HTML("
      Shiny.addCustomMessageHandler('cowpea_active_navigation', function(message) {
        var buttons = document.querySelectorAll('.cowpea-top-links .cowpea-nav-link');

        buttons.forEach(function(button) {
          var isActive = button.id === message.active_id;
          button.classList.toggle('active', isActive);

          if (isActive) {
            button.setAttribute('aria-current', 'page');
          } else {
            button.removeAttribute('aria-current');
          }
        });
      });
    "))
  ),

  # ==========================================================
  # TOP NAVIGATION — COWPEA Zn-Fe DSS
  # ==========================================================

  div(
    class = "cowpea-top-navigation",

    div(
      class = "cowpea-top-brand",
      icon("leaf"),
      span("Cowpea Zn–Fe DSS")
    ),

    div(
      class = "cowpea-top-links",
      actionLink("nav_home", label = tagList(icon("home"), " Home"), class = "cowpea-nav-link"),
      actionLink("nav_pareto", label = tagList(icon("bar-chart"), " Pareto analysis"), class = "cowpea-nav-link"),
      actionLink("nav_economic", label = tagList(icon("dollar-sign"), " Economic robustness"), class = "cowpea-nav-link"),
      actionLink("nav_reliability", label = tagList(icon("shield"), " Model reliability"), class = "cowpea-nav-link"),
      actionLink("nav_environmental", label = tagList(icon("globe"), " Environmental assessment"), class = "cowpea-nav-link"),
      actionLink("nav_about", label = tagList(icon("info-circle"), " About"), class = "cowpea-nav-link")
    )
  ),


  div(
    class = "cowpea-hero",

    div(
      class = "cowpea-hero-badges",
      div(
        class = "cowpea-element-badge cowpea-element-zn",
        span(class = "cowpea-element-symbol", "Zn"),
        span(class = "cowpea-element-name", "Zinc")
      ),
      div(
        class = "cowpea-element-badge cowpea-element-fe",
        span(class = "cowpea-element-symbol", "Fe"),
        span(class = "cowpea-element-name", "Iron")
      )
    ),

    div(
      class = "cowpea-hero-content",

      div(
        class = "cowpea-hero-kicker",
        "AGRONOMIC BIOFORTIFICATION | DECISION SUPPORT"
      ),

      h1("Cowpea Zn-Fe Decision Support Framework"),

      p(
        "Experimental decision-support analysis for iron and zinc biofortification of cowpea"
      )
    )
  ),

  sidebarLayout(

    sidebarPanel(

      h4("Decision settings"),

      tags$details(
        tags$summary(icon("sliders-h"), " Objective Preferences"),
        p("Set the relative importance of the four objectives."),
        sliderInput("weight_yield", "Grain yield",
                    min = 0, max = 100, value = 25, step = 5),
        sliderInput("weight_zn", "Grain zinc",
                    min = 0, max = 100, value = 25, step = 5),
        sliderInput("weight_fe", "Grain iron",
                    min = 0, max = 100, value = 25, step = 5),
        sliderInput("weight_profit", "Net profit",
                    min = 0, max = 100, value = 25, step = 5),
        actionButton("reset_weights", "Reset to equal weights"),
        uiOutput("normalized_weights_ui"),
        helpText("Preferences affect the personalized compromise only.")
      ),


      selectInput(
        inputId = "objective",
        label = "Decision objective",
        choices = objective_labels,
        selected = "balanced"
      ),

      selectInput(
        inputId = "scenario",
        label = "Economic scenario",
        choices = scenario_labels,
        selected = "Baseline"
      ),

      radioButtons(
        inputId = "economic_accounting",
        label = "Economic accounting model",
        choices = c(
          "Reference accounting" = "Reference",
          "Cumulative application accounting" = "Cumulative"
        ),
        selected = "Reference"
      ),

      helpText(
        paste(
          "Reference accounting preserves the historical economic assumptions.",
          "Cumulative accounting reflects the total fertilizer quantities",
          "supplied under the experimental application schedule,",
          "using quantity multipliers of 1, 1 and 2 for soil,",
          "foliar and combined application, respectively."
        )
      ),

      helpText(
        "Experimental research prototype. Not validated for operational fertilizer recommendations."
      ),


      tags$details(
        tags$summary(icon("dollar-sign"), " Local Economic Parameters"),
        p("Optional economic simulation inputs (USD)."),
        numericInput("local_grain_price", "Grain price (USD/kg)", value = 0.70, min = 0, step = 0.01),
        numericInput("local_zn_price", "Zn fertilizer price (USD/kg)", value = 0.87, min = 0, step = 0.01),
        numericInput("local_fe_price", "Fe fertilizer price (USD/kg)", value = 5.63, min = 0, step = 0.01),
        numericInput("local_baseline_cost", "Baseline production cost (USD/ha)", value = 234.72, min = 0, step = 1),
        numericInput("local_cost_s", "Soil application cost (USD/ha)", value = 43.82, min = 0, step = 1),
        numericInput("local_cost_f", "Foliar application cost (USD/ha)", value = 62.59, min = 0, step = 1),
        numericInput("local_cost_sf", "Combined application cost (USD/ha)", value = 106.41, min = 0, step = 1)
      ),

      tags$details(
        tags$summary(icon("leaf"), " Local Environmental Parameters"),
        p("Optional environmental context. Inputs do not modify model predictions."),
        h5("Soil conditions"),
        numericInput("env_soil_ph", "Soil pH", value = NA_real_, min = 0, max = 14, step = 0.1),
        selectInput(
          "env_soil_texture", "Soil texture",
          choices = c(
            "Not specified" = "",
            "Sand" = "Sand",
            "Loamy sand" = "Loamy sand",
            "Sandy loam" = "Sandy loam",
            "Loam" = "Loam",
            "Silt loam" = "Silt loam",
            "Silt" = "Silt",
            "Sandy clay loam" = "Sandy clay loam",
            "Clay loam" = "Clay loam",
            "Silty clay loam" = "Silty clay loam",
            "Sandy clay" = "Sandy clay",
            "Silty clay" = "Silty clay",
            "Clay" = "Clay"
          )
        ),
        numericInput("env_soil_zn", "Available soil Zn (DTPA, mg/kg)", value = NA_real_, min = 0, step = 0.1),
        numericInput("env_soil_fe", "Available soil Fe (DTPA, mg/kg)", value = NA_real_, min = 0, step = 0.1),
        h5("Climate conditions"),
        textInput("env_climate_period", "Climate reference period (e.g., Apr-Jul 2025)", value = ""),
        numericInput("env_tmax", "Mean maximum temperature (deg C)", value = NA_real_, step = 0.1),
        numericInput("env_tmin", "Mean minimum temperature (deg C)", value = NA_real_, step = 0.1),
        numericInput("env_rainfall", "Cumulative rainfall (mm)", value = NA_real_, min = 0, step = 1),
        numericInput("env_rh_min", "Minimum relative humidity (%)", value = NA_real_, min = 0, max = 100, step = 1),
        numericInput("env_rh_max", "Maximum relative humidity (%)", value = NA_real_, min = 0, max = 100, step = 1)
      ),

      actionButton(
        inputId = "generate",
        label = tagList(icon("magic"), " Generate experimental analysis"),
        class = "btn-primary",
        width = "100%"
      ),

      br(),
      br(),

      helpText(
        paste(
          "Recommendations are restricted to the 48 experimentally tested",
          "Zn × Fe × application-mode combinations."
        )
      )
    ),

    mainPanel(

      h3(
        "Multi-objective agronomic biofortification decision support"
      ),

      p(
        paste(
          "Select a decision objective and economic scenario, then generate",
          "a recommendation within the experimentally represented management domain."
        )
      ),

      tabsetPanel(

        id = "main_tabs",



        # ======================================================
        # ======================================================
        # TAB 0 — HOME
        # ======================================================

        tabPanel(
          title = "Home",

          div(
            class = "home-intro",

            div(
              class = "home-kicker",
              "SCIENTIFIC RESEARCH AND DECISION SUPPORT"
            ),

            h2("Agronomic biofortification of cowpea with iron and zinc"),

            p(
              paste(
                "An evidence-based decision support framework for exploring",
                "the relationships between grain productivity, nutritional",
                "quality and economic profitability in cowpea."
              )
            )
          ),

          div(
            class = "home-section",

            h3("Research framework"),

            p(
              paste(
                "The framework integrates experimental evidence,",
                "machine learning predictions and multi-objective",
                "optimization to support the comparison of agronomic",
                "biofortification strategies."
              )
            ),

            fluidRow(

              column(
                3,
                div(
                  class = "home-metric-card",
                  div(class = "home-metric-value", icon("flask"), " 48"),
                  div(class = "home-metric-label",
                      "Experimental management combinations")
                )
              ),

              column(
                3,
                div(
                  class = "home-metric-card",
                  div(class = "home-metric-value", icon("clone"), " 4"),
                  div(class = "home-metric-label",
                      "Experimental replicates")
                )
              ),

              column(
                3,
                div(
                  class = "home-metric-card",
                  div(class = "home-metric-value", icon("leaf"), " 3"),
                  div(class = "home-metric-label",
                      "Application modes")
                )
              ),

              column(
                3,
                div(
                  class = "home-metric-card",
                  div(class = "home-metric-value", icon("bar-chart"), " 4"),
                  div(class = "home-metric-label",
                      "Decision dimensions")
                )
              )
            )
          ),

          div(
            class = "home-section",

            h3("Scientific objectives"),

            fluidRow(

              column(
                6,
                div(
                  class = "home-objective-card",
                  h4(icon("leaf"), " Grain productivity"),
                  p("Predicted grain yield (kg ha⁻¹).")
                )
              ),

              column(
                6,
                div(
                  class = "home-objective-card",
                  h4(icon("tint"), " Nutritional quality — Zinc"),
                  p("Predicted grain Zn concentration (mg kg⁻¹).")
                )
              ),

              column(
                6,
                div(
                  class = "home-objective-card",
                  h4(icon("flask"), " Nutritional quality — Iron"),
                  p("Predicted grain Fe concentration (mg kg⁻¹).")
                )
              ),

              column(
                6,
                div(
                  class = "home-objective-card",
                  h4(icon("line-chart"), " Economic profitability"),
                  p("Estimated net profit (US$ ha⁻¹).")
                )
              )
            )
          ),

          div(
            class = "home-section",

            h3("Analytical and decision-support methods"),

            div(
              class = "home-methods-grid",

              div(
                class = "home-method-card",
                h4("Machine learning"),
                p(
                  paste(
                    "Artificial Neural Networks (ANN) and Random Forest",
                    "models support prediction of agronomic and nutritional responses."
                  )
                )
              ),

              div(
                class = "home-method-card",
                h4("Multi-objective optimization"),
                p(
                  paste(
                    "Pareto analysis explores trade-offs among grain yield,",
                    "grain Zn, grain Fe and net profit."
                  )
                )
              ),

              div(
                class = "home-method-card",
                h4("Economic assessment"),
                p(
                  paste(
                    "Unfavorable, baseline and favorable economic scenarios",
                    "allow comparison of estimated treatment profitability."
                  )
                )
              ),

              div(
                class = "home-method-card",
                h4("Decision reliability"),
                p(
                  paste(
                    "Recommendations are checked against the experimentally",
                    "represented management domain."
                  )
                )
              )
            )
          ),

          div(
            class = "home-scope",

            h3("Experimental scope"),

            p(
              strong("Field location: "),
              "Namacurra, Mozambique"
            ),

            p(
              strong("Cowpea genotype: "),
              "IT-16"
            ),

            p(
              strong("Experimental domain: "),
              "One location, one growing season and one genotype."
            ),

            p(
              paste(
                "The framework supports internal exploration of the",
                "experimentally represented treatments. Its predictions",
                "should not be interpreted as externally validated",
                "recommendations for other environments or genotypes."
              )
            )
          ),

          div(
            class = "home-authorship",

            h3("Research and institutional affiliation"),

            p(
              strong("Developed by: "),
              "Tancredo José Carlos"
            ),

            p(
              strong("Professional affiliation: "),
              "Universidade Licungo (UL), Mozambique"
            ),

            p(
              strong("Doctoral research affiliation: "),
              "Sokoine University of Agriculture (SUA), Tanzania"
            ),

            p(
              class = "home-footer-note",
              "Cowpea Zn–Fe Decision Support Framework | Experimental Prototype V2.3"
            )
          )
        ),

        # ======================================================
        # TAB 1 — RECOMMENDATION
        # ======================================================

        tabPanel(
          title = "Recommendation",

          br(),

          uiOutput(
            "recommendation_output"
          )
        ),

        # ======================================================
        # TAB 2 — PARETO ANALYSIS
        # ======================================================

        tabPanel(
          title = "Pareto analysis",

          br(),

          h4("Four-objective Pareto decision map"),

          p(
            paste(
              "The plot is a two-dimensional projection of the",
              "four-objective optimization involving grain yield,",
              "grain Zn, grain Fe and net profit. Pareto efficiency",
              "is determined in the complete four-objective space."
            )
          ),

          p(
            style = "font-size: 13px; color: #66776C;",
            "Pareto efficiency is recalculated using the selected economic scenario ",
            "and user-specified prices and costs. Changes in economic assumptions ",
            "may alter Pareto classification, while agronomic predictions remain unchanged."
          ),

          wellPanel(
            fluidRow(

              column(
                width = 4,
                strong("Experimental alternatives"),
                tags$br(),
                "48 tested combinations"
              ),

              column(
                width = 4,
                strong("Pareto-efficient alternatives"),
                tags$br(),
                textOutput("pareto_count", inline = TRUE)
              ),

              column(
                width = 4,
                strong("Current recommendation"),
                tags$br(),
                textOutput(
                  "pareto_selected_summary",
                  inline = TRUE
                )
              )
            )
          ),

          plotOutput(
            "pareto_plot",
            height = "700px"
          )
        ),

        # ======================================================
        # TAB 3 — ECONOMIC ROBUSTNESS
        # ======================================================

        tabPanel(
          title = "Decision robustness",
          br(),
          h3("Multi-objective preferences and decision robustness"),
          div(
            class = "scientific-card",
            h4("Personalized compromise"),
            p("Uses the generated economic analysis and selected scenario."),
            div(class = "weight-responsive-table", tableOutput("weighted_decision_table")),
            helpText("Preferences update the personalized analysis. Generate the experimental analysis after changing economic parameters.")
          ),
          br(),
          div(
            class = "scientific-card",
            h4("Scientific weight-space robustness"),
            p("Archived results under the six predefined economic contexts."),
            uiOutput("weight_global_summary"),
            plotOutput("weight_context_plot", height = "400px"),
            div(class = "weight-responsive-table", tableOutput("weight_context_table"))
          ),
          br(),
          div(
            class = "scientific-card",
            h4("Treatment selection frequency"),
            plotOutput("weight_frequency_plot", height = "380px"),
            div(class = "weight-responsive-table", tableOutput("weight_frequency_table"))
          ),
          br(),
          div(
            class = "scientific-card",
            h4("Scientific interpretation and limitations"),
            uiOutput("weight_interpretation_limits")
          )
        ),

        tabPanel(
          title = "Economic robustness",

          br(),

          h4("Economic robustness across scenarios"),

          wellPanel(
            h4("Strategic treatment selection"),
            p(
              paste(
                "Five strategic treatments represent complementary management alternatives:",
                "SF-15-15, the biological optimum and balanced compromise;",
                "F-15-15, the maximum cumulative baseline profit treatment;",
                "S-15-15, the soil-only comparator;",
                "SF-15-5, the lower-Fe Pareto-efficient alternative under cumulative baseline accounting;",
                "and S-15-5, the lower-Fe soil-only comparator.",
                "These five treatments are derived from the harmonized scientific framework.",
                "Their economic performance is recalculated using the user-specified prices and costs; ",
                "their Pareto status may change under alternative economic assumptions."
              )
            )
          ),


          p(
            paste(
              "Net profit is compared across unfavorable, baseline",
              "and favorable economic scenarios for selected strategic treatments."
            )
          ),

          plotOutput(
            "economic_plot",
            height = "560px"
          )
        ),

        # ======================================================
        # TAB 4 — MODEL RELIABILITY
        # ======================================================

        tabPanel(
          title = "Model reliability",
        # ======================================================



          br(),

          h3("Predictive performance and decision reliability"),

          p(
            paste(
              "Model evaluation is summarized in three complementary categories.",
              "Plot-level LOBO evaluates grouped out-of-fold predictions for individual experimental observations.",
              "Aggregated LOBO evaluates treatment-level means derived from out-of-fold predictions.",
              "Final model agreement describes correspondence between final predictions and observed treatment means.",
              "Final model agreement is not independent predictive validation."
            )
          ),

          hr(),

          h4("Plot-level grouped out-of-fold performance"),

          div(class = "model-reliability-table", tableOutput("plot_level_table")),

          br(),

          wellPanel(

            strong("Interpretation"),

            p(
              paste(
                "The ANN showed excellent plot-level predictive performance for grain yield.",
                "Random Forest models for grain Zn and Fe showed substantially weaker",
                "plot-level predictive performance, indicating greater unexplained",
                "variation among individual experimental observations."
              )
            )
          ),

          hr(),

          h4("Treatment-level recovery"),

          div(class = "model-reliability-table", tableOutput("treatment_level_table")),

            h4("Comparison with the treatment-mean benchmark"),
            p(
              "Plot-level leave-one-block-out evaluation (192 observations)."
            ),
            tableOutput("benchmark_comparison_table"),
            p(
              paste(
                "The benchmark predicts each held-out plot using the mean",
                "of the corresponding treatment in the three training blocks.",
                "Random Forest reduces RMSE for grain Zn and Fe, whereas",
                "the treatment-mean benchmark slightly outperforms the ANN",
                "for grain yield."
              )
            ),
            p(
              paste(
                "These results represent internal validation within the",
                "experimental treatment domain and do not establish",
                "performance in independent environments."
              )
            ),

          br(),

          wellPanel(

            strong("Interpretation"),

            p(
              paste(
                "After grouped out-of-fold predictions were aggregated at treatment level,",
                "recovery of expected treatment responses was strong for grain yield,",
                "grain Zn and grain Fe. These results support comparison and ranking",
                "of the experimentally represented management alternatives."
              )
            )
          ),

          hr(),

          h4("Reliability statement"),

          wellPanel(

            p(
              strong(
                "IMPORTANT — treatment-level recovery is not independent or external validation."
              )
            ),

            p(
              paste(
                "The framework was developed from one location, one growing season",
                "and one cowpea genotype. Model performance therefore supports internal",
                "decision making within the experimental domain but does not establish",
                "generalizability to other environments, soils, seasons or genotypes."
              )
            ),

            p(
              paste(
                "External multi-environment and multi-genotype validation is required",
                "before broader agronomic deployment."
              )
            )
          )
        ),

        # ======================================================
        # TAB 5 - ENVIRONMENTAL ASSESSMENT
        # ======================================================

        tabPanel(
          title = "Environmental assessment",
          br(),
          h3("Local environmental assessment"),
          p(
            "Compare local soil and climate conditions with the experimental reference conditions from Namacurra, Mozambique."
          ),

          div(
            class = "scientific-card",
            h4("1. Soil assessment"),
            p("Comparison with baseline soil conditions measured before planting in Namacurra, Mozambique."),
            tableOutput("soil_assessment_table"),
            p(
              class = "environmental-note",
              "Differences describe environmental context only; they do not represent predicted changes in crop performance."
            )
          ),

          div(
            class = "scientific-card",
            h4("2. Climate assessment"),
            p(
              "Reference: Quelimane meteorological station, April-July 2025 (complete calendar months)."
            ),
            tableOutput("climate_assessment_table"),
            p(
              class = "environmental-note",
              "Climate comparisons are descriptive. Rainfall totals are directly comparable only for equivalent periods."
            )
          ),

          div(
            class = "scientific-card",
            h4("3. Scientific interpretation"),
            uiOutput("environmental_interpretation"),
            p(
              class = "environmental-note",
              "Environmental comparisons are descriptive and do not modify predicted grain yield, Zn, Fe or economic outcomes. External validation is required before applying predictions to new environments."
            )
          )
        ),

        # TAB 5 — ABOUT
        # ======================================================

        tabPanel(
          title = "About",

          div(
            class = "home-intro",
            div(
              class = "home-kicker",
              "ABOUT THE RESEARCH FRAMEWORK"
            ),
            h2("About the Cowpea Zn–Fe Decision Support Framework"),
            h3("Experimental fertilization protocol"),
            p("The framework evaluates 48 Zn-Fe treatment combinations from a randomized complete block experiment with four blocks and 192 experimental plots."),
            p("Nominal fertilizer rates refer to commercial fertilizer products. Zinc sulphate monohydrate contains 35% elemental Zn, and Fe-EDTA contains 13% elemental Fe."),
            tags$ul(
              tags$li("Soil application (S): the full nominal rate is applied at sowing."),
              tags$li("Foliar application (F): the nominal rate is divided equally between 40 and 45 days after planting (DAP)."),
              tags$li("Combined soil and foliar application (SF): the full nominal rate is applied at sowing, followed by two foliar applications, each supplying half of the nominal rate.")
            ),
            p("The numbers of application events are 1, 2 and 3 for S, F and SF, respectively. The cumulative fertilizer quantity multipliers are 1, 1 and 2, respectively."),
            p("Reference accounting charges the nominal fertilizer quantity once. Cumulative accounting charges the total fertilizer quantity supplied over the experimental application schedule."),
            p("Economic sensitivity scenarios apply the cost multiplier to total production cost, including common production costs, fertilizer costs and application costs."),
            h3("Decision robustness"),
            p("Decision robustness is evaluated across 1,771 objective-weight configurations and six economic contexts, comprising 10,626 weight-context decisions and 510,048 candidate-treatment evaluations."),
            p("Selection frequencies describe robustness within the evaluated experimental treatment domain and economic assumptions. They are not probabilities of adoption or field success."),
            p("The framework is an experimental research prototype and has not undergone external field validation."),
            tags$hr(),
            p(
              paste(
                "An experimental decision-support framework integrating",
                "agronomic biofortification, machine learning and",
                "multi-objective economic analysis for cowpea."
              )
            )
          ),

          div(
            class = "home-section",
            h3("Scientific and experimental foundation"),

            div(
              class = "home-objective-card",
              h4("Field experiment — Namacurra, Mozambique"),
              p(
                paste(
                  "The framework is based on field experimental evidence",
                  "from cowpea cultivar IT-16, covering 48 Zn × Fe ×",
                  "application-mode combinations with four replicates."
                )
              )
            ),

            div(
              class = "home-objective-card",
              h4("Experimental scope"),
              p(
                paste(
                  "The dataset represents one location, one growing",
                  "season and one cowpea genotype."
                )
              )
            )
          ),

          div(
            class = "home-section",
            h3("Analytical framework"),

            fluidRow(
              column(
                6,
                div(
                  class = "home-objective-card",
                  h4("Machine learning"),
                  p(
                    paste(
                      "Artificial Neural Networks (ANN) and Random Forest",
                      "models support prediction and comparison of",
                      "agronomic and nutritional responses."
                    )
                  )
                )
              ),

              column(
                6,
                div(
                  class = "home-objective-card",
                  h4("Multi-objective decision support"),
                  p(
                    paste(
                      "Pareto analysis and economic scenario assessment",
                      "support exploration of trade-offs among",
                      "management alternatives."
                    )
                  )
                )
              )
            )
          ),

          div(
            class = "home-section",
            h3("Decision objectives"),

            fluidRow(
              column(
                6,
                div(
                  class = "home-objective-card",
                  h4("Grain yield"),
                  p("Grain productivity (kg ha⁻¹).")
                )
              ),
              column(
                6,
                div(
                  class = "home-objective-card",
                  h4("Grain zinc"),
                  p("Grain Zn concentration (mg kg⁻¹).")
                )
              ),
              column(
                6,
                div(
                  class = "home-objective-card",
                  h4("Grain iron"),
                  p("Grain Fe concentration (mg kg⁻¹).")
                )
              ),
              column(
                6,
                div(
                  class = "home-objective-card",
                  h4("Net profit"),
                  p("Estimated net profit (US$ ha⁻¹).")
                )
              )
            )
          ),

          div(
            class = "home-scope",
            h3("Scientific limitations"),

            p(
              paste(
                "Recommendations are restricted to the 48 experimentally",
                "represented management combinations. The framework",
                "has not undergone independent external validation."
              )
            ),

            p(
              strong(
                "Independent multi-environment and multi-genotype validation is required before broader agronomic deployment."
              )
            )
          ),

          div(
            class = "home-authorship",
            h3("Research attribution"),

            p(
              strong("Developed by: "),
              "Tancredo José Carlos"
            ),

            p(
              strong("Professional affiliation: "),
              "Universidade Licungo (UL), Mozambique"
            ),

            p(
              strong("Doctoral research affiliation: "),
              "Sokoine University of Agriculture (SUA), Tanzania"
            ),

            p(
              class = "home-footer-note",
              "Cowpea Zn–Fe Decision Support Framework | Experimental Prototype V2.3"
            )
          )
        )
      )
    )
  )
)

# ------------------------------------------------------------
# 5. SERVER
# ------------------------------------------------------------

server <- function(input, output, session) {

  # Multi-objective preference controls

  preference_weights <- reactive({
    w <- c(
      Yield = input$weight_yield,
      Zinc = input$weight_zn,
      Iron = input$weight_fe,
      Profit = input$weight_profit
    )
    validate(need(
      length(w) == 4 && all(is.finite(w)) &&
        all(w >= 0) && sum(w) > 0,
      "At least one objective must have a positive weight."
    ))
    normalize_objective_weights(w)
  })

  observeEvent(input$reset_weights, {
    updateSliderInput(session, "weight_yield", value = 25)
    updateSliderInput(session, "weight_zn", value = 25)
    updateSliderInput(session, "weight_fe", value = 25)
    updateSliderInput(session, "weight_profit", value = 25)
  })

  output$normalized_weights_ui <- renderUI({
    w <- preference_weights()
    tags$div(
      tags$strong("Normalized weights"),
      tags$ul(lapply(seq_along(w), function(i) {
        tags$li(sprintf(
          "%s: %.1f%%", names(w)[i], 100 * w[i]
        ))
      }))
    )
  })

  weighted_decision <- reactive({
    req(input$scenario)
    dados <- economic_results()
    dados <- dados[
      dados$Scenario == input$scenario,
      , drop = FALSE
    ]
    req(nrow(dados) == 48)
    res <- calculate_weighted_decision(
      dados, preference_weights()
    )
    res <- res[res$Scenario_Pareto, , drop = FALSE]
    req(nrow(res) > 0)
    res[which.min(res$Weighted_Global_Rank), , drop = FALSE]
  })

  output$weighted_decision_table <- renderTable({
    x <- weighted_decision()
    w <- preference_weights()
    data.frame(
      Indicator = c(
        "Economic accounting", "Economic scenario",
        "Application mode", "Zn rate (kg/ha)",
        "Fe rate (kg/ha)", "Predicted yield (kg/ha)",
        "Predicted grain Zn (mg/kg)",
        "Predicted grain Fe (mg/kg)",
        "Net profit (USD/ha)",
        "Weighted distance to ideal",
        "Pareto efficient", "Objective weights (%)"
      ),
      Value = c(
        as.character(x$Economic_Model),
        as.character(x$Scenario),
        as.character(x$AppMode),
        x$Zn, x$Fe,
        round(x$Pred_Yield, 2),
        round(x$Pred_Zn_mgkg, 2),
        round(x$Pred_Fe_mgkg, 2),
        round(x$Scenario_Net_Profit, 2),
        round(x$Weighted_Distance, 6),
        "Yes",
        paste(round(100 * w, 1), collapse = " / ")
      )
    )
  }, striped = TRUE, bordered = TRUE)

  output$weight_global_summary <- renderUI({
    x <- weight_robustness$Global_Robustness
    labels <- c(
      "Weight configurations",
      "Economic contexts",
      "Weight-context decisions",
      "SF-15-15 selections",
      "Global robustness",
      "Interior robustness"
    )
    values <- c(
      format(1771, big.mark = ","),
      "6",
      format(x$Total_Weight_Context_Combinations, big.mark = ","),
      format(x$SF15_15_Selections, big.mark = ","),
      sprintf("%.2f%%", x$Overall_Robustness_Percent),
      sprintf("%.2f%%", x$Interior_Robustness_Percent)
    )
    div(class = "weight-metrics-grid",
      lapply(seq_along(labels), function(i) {
        div(class = "weight-metric-card",
          div(class = "weight-metric-value", values[i]),
          div(class = "weight-metric-label", labels[i])
        )
      })
    )
  })

  output$weight_context_table <- renderTable({
    x <- weight_robustness$Context_Robustness
    x <- x[order(
      match(x$Scenario, c("Unfavorable", "Baseline", "Favorable")),
      match(x$Economic_Model, c("Reference", "Cumulative"))
    ), ]
    data.frame(
      Accounting = x$Economic_Model,
      Scenario = x$Scenario,
      "SF-15-15 selections" = as.integer(x$SF15_15_Selections),
      "Weight profiles" = as.integer(x$Total_Weight_Profiles),
      Alternatives = as.integer(x$Alternative_Selections),
      "Robustness (%)" = sprintf("%.2f", x$Robustness_Percent),
      check.names = FALSE
    )
  }, striped = TRUE, width = "100%")

  output$weight_context_plot <- renderPlot({
    x <- weight_robustness$Context_Robustness
    x$Scenario <- factor(x$Scenario, levels = c(
      "Unfavorable", "Baseline", "Favorable"))
    x$Economic_Model <- factor(x$Economic_Model,
      levels = c("Reference", "Cumulative"))
    ggplot2::ggplot(x, ggplot2::aes(
      x = Scenario, y = Robustness_Percent,
      fill = Economic_Model
    )) +
      ggplot2::geom_col(
        position = ggplot2::position_dodge(0.75),
        width = 0.65) +
      ggplot2::geom_text(
        ggplot2::aes(label = sprintf("%.2f%%", Robustness_Percent)),
        position = ggplot2::position_dodge(0.75),
        vjust = -0.5, size = 3.4) +
      ggplot2::scale_y_continuous(
        breaks = seq(0, 100, 25),
        limits = c(0, 110)) +
      ggplot2::scale_fill_manual(values = c(
        Reference = "#164B35",
        Cumulative = "#C5A044")) +
      ggplot2::labs(
        x = NULL,
        y = "SF-15-15 selection frequency (%)",
        fill = "Accounting") +
      ggplot2::theme_minimal(base_size = 12) +
      ggplot2::theme(
        legend.position = "bottom",
        panel.grid.major.x = ggplot2::element_blank(),
        panel.grid.minor = ggplot2::element_blank())
  })

  output$weight_frequency_table <- renderTable({
    x <- weight_robustness$Global_Selection_Frequency
    x <- x[order(-x$Selections), ]
    data.frame(
      Treatment = gsub("|", "-", x$Treatment_ID, fixed = TRUE),
      Mode = x$AppMode,
      "Zn (kg/ha)" = x$Zn,
      "Fe (kg/ha)" = x$Fe,
      Selections = as.integer(x$Selections),
      "Frequency (%)" = sprintf("%.2f", x$Selection_Percent),
      check.names = FALSE
    )
  }, striped = TRUE, width = "100%")

  output$weight_frequency_plot <- renderPlot({
    x <- weight_robustness$Global_Selection_Frequency
    x$Treatment <- gsub("|", "-", x$Treatment_ID, fixed = TRUE)
    ggplot2::ggplot(x, ggplot2::aes(
      x = reorder(Treatment, Selection_Percent),
      y = Selection_Percent
    )) +
      ggplot2::geom_col(fill = "#164B35", width = 0.65) +
      ggplot2::geom_text(
        ggplot2::aes(label = sprintf("%.2f%%", Selection_Percent)),
        hjust = -0.15, size = 3.5) +
      ggplot2::scale_y_continuous(
        breaks = seq(0, 100, 25),
        limits = c(0, 108)) +
      ggplot2::coord_flip() +
      ggplot2::labs(
        x = "Treatment",
        y = "Selection frequency (%)") +
      ggplot2::theme_minimal(base_size = 12) +
      ggplot2::theme(
        panel.grid.major.y = ggplot2::element_blank(),
        panel.grid.minor = ggplot2::element_blank())
  })

  output$weight_interpretation_limits <- renderUI({
    tags$ul(lapply(
      weight_robustness$Interpretation_Limits,
      function(x) tags$li(x)
    ))
  })

  # ----------------------------------------------------------
  # ----------------------------------------------------------
  # 5.0A LOCAL SOIL ASSESSMENT (DESCRIPTIVE ONLY)
  # ----------------------------------------------------------

  output$soil_assessment_table <- renderTable({

    format_numeric <- function(value, digits = 2) {
      if (is.null(value) || length(value) != 1 ||
          is.na(value) || !is.finite(value)) {
        return("Not provided")
      }
      format(round(value, digits), trim = TRUE, scientific = FALSE)
    }

    format_difference <- function(value, reference) {
      if (is.null(value) || length(value) != 1 ||
          is.na(value) || !is.finite(value)) {
        return("Not available")
      }
      sprintf("%+.2f", value - reference)
    }

    texture <- input$env_soil_texture
    texture_valid <- !is.null(texture) && length(texture) == 1 &&
      !is.na(texture) && nzchar(texture)

    data.frame(
      Parameter = c(
        "Soil pH",
        "Soil texture",
        "Available Zn (DTPA, mg/kg)",
        "Available Fe (DTPA, mg/kg)"
      ),
      `Namacurra reference` = c(
        "6.9",
        "Sandy loam",
        "0.1",
        "31"
      ),
      `Local input` = c(
        format_numeric(input$env_soil_ph),
        if (texture_valid) texture else "Not provided",
        format_numeric(input$env_soil_zn),
        format_numeric(input$env_soil_fe)
      ),
      Difference = c(
        format_difference(input$env_soil_ph, 6.9),
        if (!texture_valid) "Not available"
        else if (texture == "Sandy loam") "Same" else "Different",
        format_difference(input$env_soil_zn, 0.1),
        format_difference(input$env_soil_fe, 31)
      ),
      check.names = FALSE
    )
  }, striped = TRUE, bordered = TRUE, spacing = "m")

  # ----------------------------------------------------------
  # 5.0B LOCAL CLIMATE ASSESSMENT (DESCRIPTIVE ONLY)
  # ----------------------------------------------------------

  output$climate_assessment_table <- renderTable({

    reference <- c(28.68, 19.83, 352.1, 57, 96)

    local_values <- list(
      input$env_tmax,
      input$env_tmin,
      input$env_rainfall,
      input$env_rh_min,
      input$env_rh_max
    )

    valid_number <- function(x) {
      is.numeric(x) && length(x) == 1 &&
        !is.na(x) && is.finite(x)
    }

    period <- input$env_climate_period

    period_text <- if (
      is.null(period) || length(period) != 1 ||
      is.na(period) || !nzchar(trimws(period))
    ) {
      "Not provided"
    } else {
      trimws(period)
    }

    normalized_period <- tolower(gsub(
      "[[:space:]\u2013\u2014-]+", "",
      period_text
    ))

    matching_period <- normalized_period %in%
      c("aprjul2025", "apriljuly2025")

    local_display <- vapply(
      local_values,
      function(x) {
        if (!valid_number(x)) return("Not provided")
        sprintf("%.2f", x)
      },
      character(1)
    )

    difference_display <- vapply(
      seq_along(reference),
      function(i) {
        x <- local_values[[i]]
        if (!valid_number(x)) return("Not available")
        if (!matching_period) return("Period not matched")
        sprintf("%+.2f", x - reference[i])
      },
      character(1)
    )

    data.frame(
      Parameter = c(
        "Mean maximum temperature (deg C)",
        "Mean minimum temperature (deg C)",
        "Cumulative rainfall (mm)",
        "Minimum relative humidity (%)",
        "Maximum relative humidity (%)"
      ),
      `Quelimane reference (Apr-Jul 2025)` =
        sprintf("%.2f", reference),
      `Local input` = local_display,
      Difference = difference_display,
      check.names = FALSE
    )

  }, striped = TRUE, bordered = TRUE, spacing = "m")

  # ----------------------------------------------------------
  # 5.0C SCIENTIFIC ENVIRONMENTAL INTERPRETATION
  # ----------------------------------------------------------

  output$environmental_interpretation <- renderUI({

    valid_number <- function(x) {
      is.numeric(x) && length(x) == 1 &&
        !is.na(x) && is.finite(x)
    }

    numeric_interpretation <- function(label, value, reference, unit = "") {
      if (!valid_number(value)) {
        return(p(paste(label, ": local value not provided.")))
      }

      difference <- value - reference

      if (abs(difference) < 1e-9) {
        message <- "matches the experimental reference"
      } else if (difference > 0) {
        message <- "is above the experimental reference"
      } else {
        message <- "is below the experimental reference"
      }

      p(sprintf(
        "%s: %.2f %s (%s; difference: %+.2f %s).",
        label, value, unit, message, difference, unit
      ))
    }

    texture <- input$env_soil_texture

    texture_interpretation <- if (
      is.null(texture) || length(texture) != 1 ||
      is.na(texture) || !nzchar(texture)
    ) {
      p("Soil texture: local value not provided.")
    } else if (texture == "Sandy loam") {
      p("Soil texture: matches the experimental reference (Sandy loam).")
    } else {
      p(paste(
        "Soil texture:", texture,
        "- differs from the experimental reference (Sandy loam)."
      ))
    }

    climate_period <- input$env_climate_period

    climate_period_text <- if (
      is.null(climate_period) || length(climate_period) != 1 ||
      is.na(climate_period) || !nzchar(trimws(climate_period))
    ) {
      ""
    } else {
      trimws(climate_period)
    }

    normalized_climate_period <- tolower(gsub(
      "[[:space:]–—-]+", "",
      climate_period_text
    ))

    matching_climate_period <- normalized_climate_period %in%
      c("aprjul2025", "apriljuly2025")

    climate_labels <- c(
      "Mean maximum temperature",
      "Mean minimum temperature",
      "Cumulative rainfall",
      "Minimum relative humidity",
      "Maximum relative humidity"
    )

    climate_values <- list(
      input$env_tmax,
      input$env_tmin,
      input$env_rainfall,
      input$env_rh_min,
      input$env_rh_max
    )

    climate_reference <- c(28.68, 19.83, 352.1, 57, 96)
    climate_units <- c("deg C", "deg C", "mm", "%", "%")

    climate_interpretation <- if (!nzchar(climate_period_text)) {
      tagList(
        p("Climate reference period: not provided."),
        p("A comparable period is required for numerical climate differences.")
      )
    } else if (!matching_climate_period) {
      tagList(
        p(paste("Local climate period:", climate_period_text)),
        p(
          "The local period does not match the April-July 2025 reference. Direct numerical differences are not reported."
        )
      )
    } else {
      tagList(
        p("The local period matches the April-July 2025 reference label."),
        lapply(seq_along(climate_labels), function(i) {
          numeric_interpretation(
            climate_labels[i],
            climate_values[[i]],
            climate_reference[i],
            climate_units[i]
          )
        })
      )
    }

    tagList(
      h5("Soil interpretation"),
      numeric_interpretation("Soil pH", input$env_soil_ph, 6.9),
      texture_interpretation,
      numeric_interpretation(
        "Available Zn (DTPA)", input$env_soil_zn, 0.1, "mg/kg"
      ),
      numeric_interpretation(
        "Available Fe (DTPA)", input$env_soil_fe, 31, "mg/kg"
      ),
      hr(),
      h5("Climate interpretation"),
      climate_interpretation
    )
  })

  # 5.0 TOP NAVIGATION
  # ----------------------------------------------------------

  observeEvent(input$main_tabs, {
    nav_ids <- c(
      "nav_home",
      "nav_pareto",
      "nav_economic",
      "nav_reliability",
      "nav_environmental",
      "nav_about"
    )

    tab_names <- c(
      "Home",
      "Pareto analysis",
      "Economic robustness",
      "Model reliability",
      "Environmental assessment",
      "About"
    )

    active_id <- nav_ids[match(input$main_tabs, tab_names)]

    session$sendCustomMessage(
      "cowpea_active_navigation",
      list(active_id = if (is.na(active_id)) "" else active_id)
    )
  }, ignoreInit = FALSE)
  observeEvent(input$nav_home, {
    updateTabsetPanel(session, "main_tabs", selected = "Home")
  })

  observeEvent(input$nav_pareto, {
    updateTabsetPanel(session, "main_tabs", selected = "Pareto analysis")
  })

  observeEvent(input$nav_economic, {
    updateTabsetPanel(session, "main_tabs", selected = "Economic robustness")
  })

  observeEvent(input$nav_reliability, {
    updateTabsetPanel(session, "main_tabs", selected = "Model reliability")
  })

  observeEvent(input$nav_environmental, {
    updateTabsetPanel(session, "main_tabs", selected = "Environmental assessment")
  })

  observeEvent(input$nav_about, {
    updateTabsetPanel(session, "main_tabs", selected = "About")
  })


  # ----------------------------------------------------------
  observeEvent(input$generate, {
    updateTabsetPanel(
      session,
      "main_tabs",
      selected = "Recommendation"
    )
  })
  # 5.1 GENERATE RECOMMENDATION
  # ----------------------------------------------------------

  economic_results <- eventReactive(
    input$generate,
    {
      calculate_local_economics(
        grain_price_local = input$local_grain_price,
        zn_price_local = input$local_zn_price,
        fe_price_local = input$local_fe_price,
        baseline_cost_local = input$local_baseline_cost,
        cost_s = input$local_cost_s,
        cost_f = input$local_cost_f,
        cost_sf = input$local_cost_sf,
        accounting = input$economic_accounting
      )
    },
    ignoreInit = TRUE
  )

  recommendation <- eventReactive(
    input$generate,
    {
      recommend_treatment_with_uncertainty(
        objective = input$objective,
        scenario = input$scenario,
        economic_data = economic_results()
      )
    },
    ignoreInit = TRUE
  )

  # ----------------------------------------------------------
  # 5.2 RECOMMENDATION PANEL
  # ----------------------------------------------------------

  output$recommendation_output <- renderUI({

    req(recommendation())

    rec <- recommendation()

    mode_name <- application_label(
      rec$Application_Mode
    )

    tagList(

      h3("Selected experimental treatment"),

      p(
        strong("Decision objective: "),
        rec$Objective,
        tags$br(),
        strong("Economic scenario: "),
        rec$Scenario,
        tags$br(),
        strong("Economic accounting: "),
        rec$Economic_Accounting
      ),

      # ------------------------------------------------------
      # 1. MANAGEMENT
      # ------------------------------------------------------

      wellPanel(

        h4("1. Experimental treatment"),

        fluidRow(

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Nominal Zn product rate"
              ),

              tags$span(
                class = "indicator-value",
                paste0(
                  round(rec$Zn_kg_ha, 1),
                  " kg ha⁻¹"
                )
              )
            )
          ),

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Nominal Fe product rate"
              ),

              tags$span(
                class = "indicator-value",
                paste0(
                  round(rec$Fe_kg_ha, 1),
                  " kg ha⁻¹"
                )
              )
            )
          ),

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Application mode"
              ),

              tags$span(
                class = "indicator-value",
                mode_name
              )
            )
          )
        )
      ),

      # ------------------------------------------------------
      # EXPERIMENTAL APPLICATION GUIDELINES
      # ------------------------------------------------------


      wellPanel(

        h4("Experimental application context"),

        p(

          paste(

            "Treatment rates correspond to the nominal fertilizer",

            "product levels represented in the experimental design.",

            "The framework supports comparative evaluation of",

            "experimentally tested management alternatives."
          )
        ),

        p(

          strong("Fertilizer sources: "),

          "Zinc sulfate monohydrate and Fe-EDTA."
        ),

        p(

          strong("Application mode: "),

          mode_name
        ),

        p(

          class = "text-muted",

          paste(

            "The selected treatment represents an experimental",

            "management alternative rather than an operational",

            "fertilizer prescription."
          )
        )
      ),

      # ------------------------------------------------------
      # 2. PREDICTED OUTCOMES
      # ------------------------------------------------------

      wellPanel(

        h4("2. Predicted outcomes"),

        fluidRow(

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Predicted grain yield"
              ),

              tags$span(
                class = "indicator-value",
                paste0(
                  round(rec$Predicted_Yield_kg_ha, 1),
                  " kg ha⁻¹"
                )
              )
            )
          ),

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Grain Zn concentration"
              ),

              tags$span(
                class = "indicator-value",
                paste0(
                  round(rec$Predicted_Grain_Zn_mg_kg, 2),
                  " mg kg⁻¹"
                )
              )
            )
          ),

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Grain Fe concentration"
              ),

              tags$span(
                class = "indicator-value",
                paste0(
                  round(rec$Predicted_Grain_Fe_mg_kg, 2),
                  " mg kg⁻¹"
                )
              )
            )
          )
        )
      ),

      # ------------------------------------------------------
      # 3. ECONOMIC OUTCOME
      # ------------------------------------------------------

      wellPanel(

        h4("3. Economic outcome"),


        tags$details(

          tags$summary(
            "Economic accounting assumptions"
          ),

          p(

            strong("Reference accounting: "),

            paste(

              "Historical fertilizer cost assumptions are retained",

              "for comparison with the published economic analysis.",

              "Nominal fertilizer quantities are costed once."
            )
          ),

          p(

            strong("Cumulative accounting: "),

            paste(

              "Cumulative accounting reflects total fertilizer quantities",
              "supplied under the experimental application schedule.",
              "The numbers of application events are 1, 2 and 3",
              "for soil, foliar and combined application, respectively.",
              "The cumulative fertilizer quantity multipliers are 1, 1 and 2.",
              "Foliar doses are divided equally between 40 and 45 DAP.",
              "Mode-specific application costs are retained.",
              "Economic scenario cost multipliers apply to total production costs."
            )
          ),

          p(

            paste(

              "The historical and cumulative accounting models",

              "represent different economic assumptions.",

              "The cumulative quantities follow the field application protocol:",

              "one nominal dose for soil or foliar application, and two nominal doses for combined soil and foliar application. The foliar dose is split equally between 40 and 45 DAP."
            )
          ),

          local({

            frequency <- unname(

              scientific_config$cumulative_multiplier[

                as.character(rec$Application_Mode)
              ]
            )

            zn_product <-
              rec$Zn_kg_ha * frequency

            fe_product <-
              rec$Fe_kg_ha * frequency

            zn_elemental <-

              zn_product *

              scientific_config$zn_elemental_fraction

            fe_elemental <-

              fe_product *

              scientific_config$fe_elemental_fraction

            tags$table(

              class = "table table-bordered",

              tags$thead(

                tags$tr(

                  tags$th("Fertilizer"),

                  tags$th("Nominal product (kg/ha)"),

                  tags$th("Conditional cumulative product (kg/ha)"),

                  tags$th("Conditional elemental total (kg/ha)")
                )
              ),

              tags$tbody(

                tags$tr(

                  tags$td("Zn fertilizer"),

                  tags$td(sprintf("%.2f", rec$Zn_kg_ha)),

                  tags$td(sprintf("%.2f", zn_product)),

                  tags$td(sprintf("%.2f", zn_elemental))
                ),

                tags$tr(

                  tags$td("Fe fertilizer"),

                  tags$td(sprintf("%.2f", rec$Fe_kg_ha)),

                  tags$td(sprintf("%.2f", fe_product)),

                  tags$td(sprintf("%.2f", fe_elemental))
                )
              )
            )
          }),

          p(

            class = "text-muted",

            paste(

              "Elemental conversions assume fertilizer contents",

              "of 35% Zn and 13% Fe. Application records and",

              "spray volumes require documentary confirmation.",

              "These estimates are not operational prescriptions."
            )
          )
        ),

        br(),

        fluidRow(

          column(
            width = 6,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Net profit"
              ),

              tags$span(
                class = "indicator-value",
                paste0(
                  "US$ ",
                  round(rec$Net_Profit_USD_ha, 2),
                  " ha⁻¹"
                )
              )
            )
          ),

          column(
            width = 6,

            p(
              strong("Economic scenario"),
              tags$br(),

              tags$span(
                style = "font-size: 22px;",
                rec$Scenario
              )
            )
          )
        ),

        p(
          style = "font-size: 13px; color: #66776C; margin-top: 14px;",
          "Economic simulation based on the selected scenario and user-specified prices and costs. ",
          "Agronomic predictions and experimental uncertainty remain unchanged."
        )
      ),

      # ------------------------------------------------------
      # 4. EXPERIMENTAL EVIDENCE
      # ------------------------------------------------------

      wellPanel(

        h4("4. Experimental evidence"),

        p(
          paste(
            "Observed treatment means and empirical 95% confidence intervals",
            "from the four experimental replicates are shown below. These are descriptive confidence intervals for treatment means, not model prediction intervals."
          )
        ),

        fluidRow(

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Observed mean yield"
              ),

              paste0(
                round(rec$Observed_Yield_Mean, 1),
                " kg ha⁻¹"
              ),

              tags$br(),

              tags$small(
                paste0(
                  "95% CI: ",
                  round(rec$Observed_Yield_LCL95, 1),
                  "–",
                  round(rec$Observed_Yield_UCL95, 1)
                )
              )
            )
          ),

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Observed mean grain Zn"
              ),

              paste0(
                round(rec$Observed_Zn_Mean, 2),
                " mg kg⁻¹"
              ),

              tags$br(),

              tags$small(
                paste0(
                  "95% CI: ",
                  round(rec$Observed_Zn_LCL95, 2),
                  "–",
                  round(rec$Observed_Zn_UCL95, 2)
                )
              )
            )
          ),

          column(
            width = 4,

            div(
              class = "indicator-card",

              div(
                class = "indicator-label",
                "Observed mean grain Fe"
              ),

              paste0(
                round(rec$Observed_Fe_Mean, 2),
                " mg kg⁻¹"
              ),

              tags$br(),

              tags$small(
                paste0(
                  "95% CI: ",
                  round(rec$Observed_Fe_LCL95, 2),
                  "–",
                  round(rec$Observed_Fe_UCL95, 2)
                )
              )
            )
          )
        ),

        p(
          strong("Experimental replicates: "),
          rec$Experimental_n
        )
      ),

      # ------------------------------------------------------
      # 5. DECISION RELIABILITY
      # ------------------------------------------------------

      wellPanel(

        h4("5. Decision reliability"),

        div(
          class = if (isTRUE(rec$Within_Experimental_Domain)) {
            "reliability-card reliability-supported"
          } else {
            "reliability-card reliability-outside"
          },

          strong(
            if (isTRUE(rec$Within_Experimental_Domain)) {

              "WITHIN EXPERIMENTAL DOMAIN"

            } else {

              "OUTSIDE EXPERIMENTAL DOMAIN"
            }
          )
        ),

        p(
          rec$Reliability_Message
        ),

        hr(),

        p(
          strong("Important limitation"),
          tags$br(),

          paste(
            "This prototype is an internal decision-support tool based on one",
            "location, one growing season and one cowpea genotype.",
            "Recommendations are restricted to the 48 experimentally tested",
            "Zn × Fe × application-mode combinations and should not be interpreted",
            "as externally validated farmer recommendations. Mineral-data provenance, cumulative application records and full ANN training reproducibility remain subject to verification."
          )
        )
      )
    )
  })

  # ----------------------------------------------------------
  # 5.3 PARETO DECISION MAP
  # ----------------------------------------------------------

  output$pareto_count <- renderText({
    req(recommendation())
    scenario_selected <- recommendation()$Scenario
    economic_data <- economic_results()
    n_pareto <- sum(economic_data$Scenario == scenario_selected & economic_data$Pareto_4obj_scenario, na.rm = TRUE)
    paste(n_pareto, "non-dominated combinations")
  })

  output$pareto_selected_summary <- renderText({

    req(recommendation())

    rec <- recommendation()

    paste0(
      format(
        rec$Zn_kg_ha,
        trim = TRUE,
        scientific = FALSE
      ),
      " Zn + ",
      format(
        rec$Fe_kg_ha,
        trim = TRUE,
        scientific = FALSE
      ),
      " Fe + ",
      rec$Application_Mode
    )
  })

  output$pareto_plot <- renderPlot({

    req(recommendation())

    rec <- recommendation()

    plot_data <- economic_results() %>%
      filter(Scenario == rec$Scenario) %>%
      transmute(
        Zn, Fe, AppMode,
        Pred_Yield, Pred_Zn_mgkg, Pred_Fe_mgkg,
        Net_Profit = Net_Profit_Scenario,
        Pareto_4obj = Pareto_4obj_scenario
      ) %>%
      mutate(

        Pareto_Status = factor(

          ifelse(
            Pareto_4obj,
            "Pareto-efficient",
            "Dominated"
          ),

          levels = c(
            "Dominated",
            "Pareto-efficient"
          )
        )
      )

    current_rec <- plot_data %>%
      filter(
        Zn == rec$Zn_kg_ha,
        Fe == rec$Fe_kg_ha,
        AppMode == rec$Application_Mode
      ) %>%
      mutate(
        Selected_Label = "Selected"
      )

    ggplot(
      plot_data,
      aes(
        x = Pred_Yield,
        y = Net_Profit
      )
    ) +

      # Dominated alternatives
      geom_point(
        data = filter(
          plot_data,
          Pareto_Status == "Dominated"
        ),
        aes(
          size = Pred_Zn_mgkg,
          fill = Pred_Fe_mgkg
        ),
        shape = 21,
        alpha = 0.35,
        color = "#7A9B86",
        stroke = 0.4
      ) +

      # Pareto-efficient alternatives
      geom_point(
        data = filter(
          plot_data,
          Pareto_Status == "Pareto-efficient"
        ),
        aes(
          size = Pred_Zn_mgkg,
          fill = Pred_Fe_mgkg
        ),
        shape = 24,
        alpha = 0.90,
        color = "#174C38",
        stroke = 0.7
      ) +

      # Selected recommendation
      geom_point(
        data = current_rec,
        aes(
          x = Pred_Yield,
          y = Net_Profit
        ),
        inherit.aes = FALSE,
        shape = 23,
        size = 6.5,
        stroke = 1.6,
        fill = "white",
        color = "#C49A32"
      ) +

      geom_label(
        data = current_rec,
        aes(
          x = Pred_Yield,
          y = Net_Profit,
          label = Selected_Label
        ),
        inherit.aes = FALSE,
        nudge_y = 22,
        size = 3.8,
        label.size = 0.25,
        fill = "white"
      ) +

      scale_size_continuous(
        name = "Predicted grain Zn\n(mg kg⁻¹)",
        range = c(
          2.5,
          7
        )
      ) +

      scale_fill_gradient(
        name = "Predicted grain Fe\n(mg kg⁻¹)",
        low = "#FFF1C2",
        high = "#B7791F"
      ) +

      labs(
        x = "Predicted grain yield (kg ha⁻¹)",
        y = "Net profit (US$ ha⁻¹)",

        subtitle = paste(
          "Circles = dominated alternatives;",
          "triangles = Pareto-efficient alternatives"
        ),

        caption = paste(
          "Pareto efficiency is determined simultaneously from predicted grain yield,",
          "predicted grain Zn, predicted grain Fe and net profit.",
          "The figure is a two-dimensional projection of that four-objective decision space.",
          sep = "\n"
        )
      ) +

      guides(
        size = guide_legend(
          order = 1
        ),
        fill = guide_colorbar(
          order = 2
        )
      ) +

      theme_minimal(
        base_size = 12
      ) +

      theme(
        legend.position = "right",
        panel.grid.minor = element_blank(),

        plot.subtitle = element_text(
          size = 11
        ),

        plot.caption = element_text(
          hjust = 0,
          size = 9
        )
      )
  })

  # ----------------------------------------------------------
  # 5.4 ECONOMIC ROBUSTNESS
  # ----------------------------------------------------------

  output$economic_plot <- renderPlot({

    req(recommendation())

    plot_econ <- economic_results() %>%
      select(-any_of('Treatment')) %>%
      inner_join(
        economic_key_treatments %>%
          select(AppMode, Zn, Fe, Treatment),
        by = c('AppMode', 'Zn', 'Fe')
      ) %>%
      mutate(

        Scenario = factor(
          Scenario,
          levels = c(
            "Unfavorable",
            "Baseline",
            "Favorable"
          )
        )
      )

    ggplot(
      plot_econ,
      aes(
        x = Scenario,
        y = Net_Profit_Scenario,
        group = Treatment
      )
    ) +

      geom_line(
        aes(
          linetype = Treatment,
          color = Treatment
        ),
        linewidth = 1
      ) +

      geom_point(
        aes(
          shape = Treatment,
          color = Treatment
        ),
        size = 2.5
      ) +

      scale_color_manual(
        name = "Treatment",
        values = c(
          "#174C38",
          "#C49A32",
          "#3E8066",
          "#B66A38",
          "#587A9A",
          "#8B5E83"
        )
      ) +

      labs(
        x = "Economic scenario",
        y = "Net profit (US$ ha⁻¹)",
        linetype = "Treatment",
        shape = "Treatment",

        caption = paste(
          "Economic robustness across unfavorable, baseline and favorable",
          "scenarios for selected strategic treatments."
        )
      ) +

      theme_minimal(
        base_size = 12
      )
  })

  # ----------------------------------------------------------
  # 5.5 MODEL RELIABILITY TABLES
  # ----------------------------------------------------------



  # ML-071 - Plot-level benchmark comparison

  output$benchmark_comparison_table <- renderTable({

    benchmark_performance %>%

      filter(
        Evaluation_Level == "Plot-level LOBO"
      ) %>%

      transmute(

        Outcome = Target,

        Model = Model,

        N = N,

        `R²` = sprintf(
          "%.3f",
          R2
        ),

        RMSE = sprintf(
          "%.2f",
          RMSE
        ),

        MAE = sprintf(
          "%.2f",
          MAE
        )
      )

  },

  striped = TRUE,

  bordered = TRUE,

  spacing = "m")


  output$plot_level_table <- renderTable({

    plot_level_performance %>%
      transmute(
        Outcome,
        Model,
        RMSE = sprintf(
          "%.2f",
          RMSE
        ),
        MAE = sprintf(
          "%.2f",
          MAE
        ),
        `R²` = sprintf(
          "%.3f",
          R2
        ),
        `Pearson r` = sprintf(
          "%.3f",
          Pearson_r
        ),
        `Spearman ρ` = sprintf(
          "%.3f",
          Spearman_rho
        )
      )

  },
  striped = TRUE,
  bordered = TRUE,
  spacing = "m")

  output$treatment_level_table <- renderTable({

    treatment_level_performance %>%
      transmute(
        Outcome,
        Model,
        RMSE = sprintf(
          "%.2f",
          RMSE
        ),
        MAE = sprintf(
          "%.2f",
          MAE
        ),
        `R²` = sprintf(
          "%.3f",
          R2
        ),
        `Pearson r` = sprintf(
          "%.3f",
          Pearson_r
        ),
        `Spearman ρ` = sprintf(
          "%.3f",
          Spearman_rho
        )
      )

  },
  striped = TRUE,
  bordered = TRUE,
  spacing = "m")
}

# ------------------------------------------------------------
# 6. RUN APPLICATION
# ------------------------------------------------------------

shinyApp(
  ui = ui,
  server = server
)
