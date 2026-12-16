# Cowpea Zn-Fe ML Decision-Support Framework
# Independent recommendation execution

library(dplyr)

framework <- readRDS("ML_framework_reprodutivel_TESTE.rds")

recommendation <- framework$recommend_treatment_with_uncertainty(
  objective = "balanced",
  scenario = "Baseline"
)

print(recommendation)
