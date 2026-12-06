# Cowpea Zn-Fe Decision Support Framework

## Version 2.1 - Experimental Research Prototype

### 1. Overview

A machine-learning decision-support framework for
multi-objective Zn-Fe agronomic biofortification of
cowpea (Vigna unguiculata L. Walp.).

The framework integrates predictive modelling,
bioeconomic analysis, Pareto optimization and
interactive decision support through R Shiny.

### 2. Experimental foundation

- Location: Namacurra, Mozambique.
- Cowpea cultivar: IT-16.
- Experimental observations: 192.
- Experimental blocks: 4.
- Factorial arrangement: 3 x 4 x 4.
- Experimentally tested treatments: 48.

### 3. Scientific data harmonization

Version 2.1 uses a harmonized experimental dataset.
Grain yield observations were preserved.
Grain Zn and Fe concentrations were harmonized
with the companion agronomic study.

The investigator confirmed the laboratory origin
of the harmonized mineral concentrations.
Independent documentary verification remains pending.

Compared with the historical dataset, 58 Zn and
56 Fe observations differ, exclusively within
the soil application mode.

### 4. Predictive modelling

- Grain yield: archived ANN ensemble predictions.
- Grain Zn: harmonized Random Forest model.
- Grain Fe: harmonized Random Forest model.
- Internal evaluation: leave-one-block-out (LOBO).
- Benchmark: training-block treatment means.

Random Forest configuration:

- Number of trees: 1000.
- mtry: 2.
- Minimum node size: 5.
- Random seed: 123.

### 5. Predictive performance

#### Plot-level evaluation

| Outcome | Model | R2 | RMSE | MAE |
|---|---|---:|---:|---:|
| Grain yield | ANN | 0.990 | 14.13 | 11.64 |
| Grain yield | Benchmark | 0.991 | 13.18 | 11.36 |
| Grain Zn | RF | 0.257 | 22.78 | 17.97 |
| Grain Zn | Benchmark | 0.184 | 23.86 | 18.60 |
| Grain Fe | RF | 0.189 | 24.21 | 18.64 |
| Grain Fe | Benchmark | 0.099 | 25.52 | 19.76 |

#### Treatment-level recovery

| Outcome | Model | R2 | RMSE | MAE |
|---|---|---:|---:|---:|
| Grain yield | ANN | 0.999 | 4.60 | 3.28 |
| Grain Zn | RF | 0.968 | 3.50 | 2.94 |
| Grain Fe | RF | 0.976 | 2.92 | 2.19 |

Yield errors are expressed in kg/ha and mineral
concentration errors in mg/kg.

Treatment-level recovery is based on aggregated
out-of-fold predictions and is not external validation.

### 6. Economic accounting

Two economic accounting models are implemented:

- Reference: historical nominal-rate accounting.
- Cumulative: accounting for reported application
  frequencies of one, two and three applications
  for soil, foliar and combined modes, respectively.

Cumulative accounting is conditional on the reported
application frequencies. Documentary verification
of these frequencies remains pending.

The framework evaluates unfavorable, baseline
and favorable economic scenarios.

Users can modify grain prices, fertilizer prices
and production/application costs.

### 7. Multi-objective optimization

Four objectives are jointly maximized:

- Grain yield.
- Grain zinc concentration.
- Grain iron concentration.
- Net profit.

Balanced compromises use equal-weight normalized
Euclidean distance to the ideal solution.

| Scenario | Reference Pareto | Cumulative Pareto |
|---|---:|---:|
| Unfavorable | 19 | 25 |
| Baseline | 17 | 22 |
| Favorable | 16 | 20 |

The decision domain is restricted to the 48
experimentally tested management alternatives.

### 8. Interactive Shiny application

Version 2.1 integrates:

- Five decision objectives.
- Three economic scenarios.
- Two economic accounting models.
- Dynamic economic sensitivity analysis.
- Four-objective Pareto optimization.
- Six strategic experimental treatments.
- Benchmark performance metrics.
- Experimental uncertainty.
- Descriptive environmental comparisons.

Environmental inputs are not predictive model inputs.
Experimental confidence intervals are not
individual prediction intervals.

### 9. Application files

| File | Description |
|---|---|
| app.R | Interactive Shiny application |
| scientific_engine.R | Harmonized scientific engine |
| ML_framework_V2.1_HARMONIZADO.rds | Scientific objects |
| manifest.json | Deployment dependencies |
| www/style.css | Application styling |
| www/cowpea_field_banner.jpg | Application banner |

### 10. Local execution

Required R packages include shiny, dplyr, ggplot2,
ranger and nnet.

The deployment manifest records package dependencies.

From the repository root, execute:

```r
shiny::runApp('.')
```

### 11. Historical archive

The historical V1.5 release is preserved under
the Git tag `v1.5-legacy`.

The original RData workspace and historical
reproducibility materials are retained for traceability.

See [historical documentation](reproducibility/README.md).

Version 2.1 does not require the legacy RData workspace.

### 12. Reproducibility and scientific limitations

- One experimental location, season and genotype.
- No independent external validation.
- Limited plot-level mineral prediction performance.
- Exact ANN retraining has not been established.
- Archived ANN predictions are preserved.
- Full end-to-end model reconstruction is not established.
- Economic results depend on assumed prices and costs.
- Mineral data provenance is investigator-confirmed;
  independent documentary verification remains pending.

This framework is an experimental research prototype,
not an operational fertilizer prescription tool.

Independent multi-environment validation is required
before broader agronomic deployment.

### 13. Version status

Version 2.1 has been consolidated and tested locally.
Public deployment verification is pending.

---

Cowpea Zn-Fe Decision Support Framework

Version 2.1 | December 2026
