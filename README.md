# Cowpea Zn-Fe Decision Support Framework

## Version 2.2 - Experimental Research Prototype

### 1. Overview

A machine-learning decision-support framework for
multi-objective zinc and iron agronomic biofortification
of cowpea (Vigna unguiculata L. Walp.).

The framework integrates predictive modelling,
bioeconomic analysis, Pareto optimization,
objective-weight sensitivity analysis and interactive
decision support through R Shiny.

### 2. Experimental foundation

- Location: Namacurra, Mozambique.
- Cowpea cultivar: IT-16.
- Experimental observations: 192.
- Experimental blocks: 4.
- Factorial arrangement: 3 x 4 x 4.
- Experimentally tested treatments: 48.
- Application modes: soil, foliar and soil + foliar.

The decision domain is restricted to experimentally
represented management alternatives.

### 3. Scientific data harmonization

Version 2.2 incorporates the updated experimental
dataset used in the companion agronomic study.

Grain yield observations were preserved.

Grain Zn and Fe concentrations were updated across
all 192 experimental observations relative to V2.1.

All 192 plot identifiers and all 576 yield, zinc
and iron measurements matched the consolidated
experimental source spreadsheet.

This verification establishes computational agreement
with the supplied source dataset, not independent
verification of laboratory provenance.

### 4. Predictive modelling

- Grain yield: archived ANN ensemble predictions.
- Grain Zn: harmonized Random Forest model.
- Grain Fe: harmonized Random Forest model.
- Internal evaluation: leave-one-block-out (LOBO).
- Benchmark: training-block treatment means.

The original ANN training and ensemble-generation
procedures have not been fully reconstructed.

### 5. Model evaluation

#### Plot-level LOBO

| Outcome | Model | R2 | RMSE | MAE |
|---|---|---:|---:|---:|
| Grain yield | ANN | 0.9900 | 14.1301 | 11.6351 |
| Grain yield | Benchmark | 0.9913 | 13.1844 | 11.3601 |
| Grain Zn | RF | 0.8699 | 4.9148 | 3.9573 |
| Grain Zn | Benchmark | 0.8520 | 5.2418 | 4.2367 |
| Grain Fe | RF | 0.6991 | 6.5428 | 5.1101 |
| Grain Fe | Benchmark | 0.6636 | 6.9179 | 5.3658 |

#### Aggregated LOBO

| Outcome | Model | R2 | RMSE | MAE |
|---|---|---:|---:|---:|
| Grain yield | ANN | 0.9989 | 4.5967 | 3.2832 |
| Grain Zn | RF | 0.9958 | 0.8468 | 0.7016 |
| Grain Fe | RF | 0.9883 | 1.1617 | 0.9913 |

#### Final model agreement

| Outcome | Model | R2 | RMSE | MAE |
|---|---|---:|---:|---:|
| Grain yield | ANN | 0.9990 | 4.4588 | 2.9285 |
| Grain Zn | RF | 0.9972 | 0.6908 | 0.5758 |
| Grain Fe | RF | 0.9923 | 0.9447 | 0.7937 |

Yield errors are expressed in kg/ha and mineral
concentration errors in mg/kg.

Aggregated LOBO describes treatment-level recovery
from out-of-fold predictions.

Final model agreement is not independent predictive
validation. No external validation has been established.

### 6. Economic accounting

Two economic accounting regimes are implemented:

- Reference: historical nominal-rate accounting.
- Cumulative: accounting for reported application
  frequencies of one, two and three applications
  for soil, foliar and combined modes, respectively.

Cumulative accounting remains conditional on the
reported application frequencies.

| Scenario | Grain price (USD/kg) | Cost multiplier |
|---|---:|---:|
| Unfavorable | 0.56 | 1.20 |
| Baseline | 0.70 | 1.00 |
| Favorable | 0.84 | 0.80 |

Users can modify grain prices, fertilizer prices
and production/application costs.

### 7. Multi-objective optimization

Four objectives are jointly maximized:

- Grain yield.
- Grain zinc concentration.
- Grain iron concentration.
- Net profit.

The framework uses scenario-specific min-max
normalization and weighted Euclidean distance
to the ideal solution.

Equal weights of 25% define the default
balanced compromise.

#### Pareto-efficient alternatives

| Scenario | Reference | Cumulative |
|---|---:|---:|
| Unfavorable | 2 | 9 |
| Baseline | 1 | 6 |
| Favorable | 1 | 4 |

Global rankings cover all 48 treatments.
Pareto rankings cover only non-dominated treatments.

#### Baseline balanced compromise

| Indicator | Reference | Cumulative |
|---|---:|---:|
| Application mode | Soil + Foliar | Soil + Foliar |
| Zn rate | 15 | 15 |
| Fe rate | 15 | 15 |
| Predicted yield (kg/ha) | 2029.97 | 2029.97 |
| Predicted grain Zn (mg/kg) | 83.35 | 83.35 |
| Predicted grain Fe (mg/kg) | 118.42 | 118.42 |
| Net profit (USD/ha) | 982.35 | 787.35 |
| Distance to ideal | 0.000000 | 0.107688 |

These results are conditional on the experimental
domain, accounting assumptions and objective weights.

### 8. Objective-weight robustness

Version 2.2 introduces systematic objective-weight
sensitivity analysis and interactive preferences.

| Indicator | Result |
|---|---:|
| Weight profiles | 1771 |
| Economic contexts | 6 |
| Weight-context combinations | 10626 |
| SF15/15 selections | 9687 |
| Alternative selections | 939 |
| Distinct selected treatments | 7 |
| Overall robustness | 91.16% |
| Interior-weight robustness | 93.02% |

#### Context-specific robustness of SF15/15

| Scenario | Reference (%) | Cumulative (%) |
|---|---:|---:|
| Unfavorable | 99.94 | 63.24 |
| Baseline | 100.00 | 84.98 |
| Favorable | 100.00 | 98.81 |

These frequencies describe selections across a
discrete objective-weight grid.

They must not be interpreted as adoption probabilities,
statistical confidence levels or guarantees of
performance in untested environments.

### 9. Interactive Shiny application

The application integrates:

- Two economic accounting regimes.
- Three economic scenarios.
- Four-objective Pareto optimization.
- Five strategic experimental treatments.
- Interactive objective-weight preferences.
- Dynamic economic sensitivity analysis.
- Experimental uncertainty.
- Model reliability assessment.
- Descriptive environmental comparisons.

Environmental inputs are not predictive model inputs.

Experimental confidence intervals are not individual
model prediction intervals.

### 10. Application files

| File | Description |
|---|---|
| app.R | Interactive Shiny application |
| scientific_engine.R | Harmonized scientific engine |
| weight_engine.R | Objective-weight decision engine |
| ML_framework_V2.2_HARMONIZADO.rds | Scientific framework |
| Weight_Robustness_V2.2.rds | Archived weight robustness results |
| manifest.json | Deployment dependencies |
| www/style.css | Application styling |
| www/cowpea_field_banner.jpg | Application banner |

### 11. Local execution

The validated local environment uses R 4.5.0.

Principal packages include shiny, dplyr, ggplot2,
ranger and nnet.

The deployment manifest records 53 package dependencies.

From the repository root, execute the following R command:

    shiny::runApp(".")

### 12. Historical documentation

Previous framework versions and reproducibility
materials are preserved for scientific traceability.

The November 2026 reproducibility documentation
describes an earlier analytical framework and
must not be interpreted as validation of V2.2.

See [historical documentation](reproducibility/README.md).

The V2.2 application does not require the legacy
RData workspace or the V2.1 framework.

### 13. Reproducibility and scientific limitations

- One experimental location, season and genotype.
- No independent external validation.
- Independent documentary verification of mineral
  concentration provenance remains pending.
- Exact ANN retraining has not been established.
- Archived ANN predictions are preserved.
- Full end-to-end model reconstruction is not established.
- Final model agreement is not independent validation.
- Economic results depend on prices and cost assumptions.
- Cumulative accounting depends on reported application
  frequencies.
- Weight robustness depends on the discrete weight grid.
- Recommendations are restricted to tested treatments.

This framework is an experimental research prototype,
not an operational fertilizer prescription tool.

Independent multi-environment validation is required
before broader agronomic deployment.

### 14. Version status

Version 2.2 has been scientifically harmonized,
computationally audited and tested locally.

Public application deployment and remote execution
verification remain pending.

---

Cowpea Zn-Fe Decision Support Framework

Version 2.2 | December 2026