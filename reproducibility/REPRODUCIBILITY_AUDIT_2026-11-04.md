# Cowpea Zn-Fe ML Framework
# Reproducibility Audit — 4 November 2026

## 1. Experimental data

- Experimental observations: 192
- Experimental blocks: 4
- Treatment combinations: 48
- Experimental design: 3 x 4 x 4 factorial arrangement
- Cowpea genotype: IT-16
- Experimental location: Namacurra, Mozambique

## 2. Random Forest — grain Zn and Fe

Both models were independently reproduced using leave-one-block-out
(LOBO) cross-validation.

For each of four iterations:
- Training observations: 144
- Test observations: 48
- Number of trees: 1000
- mtry: 2
- Minimum node size: 5
- Split rule: variance
- Predictors: Zn, Fe and AppMode
- Random seed: 123

### Reproduction results

| Model | Blocks | Mean absolute difference | Maximum difference |
|---|---:|---:|---:|
| Random Forest Zn | 4 | 0 | 0 |
| Random Forest Fe | 4 | 0 | 0 |

The independently generated predictions matched all 192
stored predictions for each outcome exactly.

### Original plot-level performance

| Outcome | RMSE | MAE | R2 | Pearson r |
|---|---:|---:|---:|---:|
| Grain Zn | 25.0911 | 19.4389 | 0.1081 | 0.4067 |
| Grain Fe | 27.2213 | 20.8779 | -0.0234 | 0.2681 |

## 3. Artificial Neural Network — grain yield

Recovered ANN configuration:

- Architecture: single hidden layer
- Hidden neurons: 6
- Weight decay: 0.01
- Random seed: 1
- Maximum iterations: 2000
- Inputs: Zn, Fe and AppMode
- Input and response standardization: applied
- Package: nnet

### Original plot-level performance

- RMSE: 14.1301 kg ha-1
- MAE: 11.6351 kg ha-1
- R2: 0.9900
- Pearson r: 0.9950
- Spearman rho: 0.9928

### Independent reproduction

The recovered ANN function and parameters were executed
independently using four LOBO iterations.

Observed differences from stored predictions:

| Block | Mean absolute difference | Maximum difference |
|---|---:|---:|
| 1 | 3.630314 | 10.110680 |
| 2 | 2.864084 | 8.307353 |
| 3 | 3.245197 | 10.100640 |
| 4 | 3.416787 | 10.887310 |

Overall mean absolute difference: 3.289095.

Exact reproduction of the original ANN predictions
has not yet been established.

## 4. Treatment-level recovery

The stored plot-level predictions were aggregated across
the four experimental blocks for each of the 48 treatments.

The resulting values matched the stored treatment-level
evaluation datasets exactly for all three outcomes.

### Treatment-level performance

| Outcome | RMSE | MAE | R2 | Pearson r |
|---|---:|---:|---:|---:|
| Grain yield | 4.5967 | 3.2832 | 0.9989 | 0.9995 |
| Grain Zn | 3.5474 | 2.9951 | 0.9607 | 0.9828 |
| Grain Fe | 3.1826 | 2.4816 | 0.9611 | 0.9843 |

These metrics describe treatment-level recovery from
the stored out-of-fold predictions. They do not represent
independent external validation.

## 5. ANN ensemble

Stored object: pred_yield_ensemble.

- Dimensions: 48 x 5.
- Five predictions per experimental treatment.
- Row means match grid_decisao$Pred_Yield exactly.
- Mean ensemble prediction: 1702.377 kg ha-1.
- RMSE against observed treatment means: 4.45883 kg ha-1.
- MAE against observed treatment means: 2.928499 kg ha-1.

The original generation procedure, individual model
configurations and random seeds have not been recovered.

The ensemble must not be described as independently
validated or as five independently trained networks
without additional evidence.

## 6. Economic and decision-support framework

The original ML_framework_V1.0.RData contains:

- 144 economic scenario-treatment combinations.
- Three economic scenarios: Unfavorable, Baseline and Favorable.
- Multi-objective decision matrices.
- Pareto-efficient treatment alternatives.
- Treatment uncertainty information.
- Recommendation functions.

All 15 objective-by-scenario recommendations with
experimental uncertainty were successfully executed
in an independent R session.

Economic recommendations remain conditional on the
assumed grain prices and input/application costs.

## 7. Computational environment

- R version: 4.5.0
- Platform: Windows 11 x64
- ranger: 0.18.0
- nnet: 7.3-21
- dplyr: 1.2.1

The recorded package environment is available in:

ML_framework_sessionInfo_2026-11-04.txt

## 8. Scientific limitations

1. The framework is based on one location and one growing season.
2. The framework uses one cowpea genotype.
3. Random Forest plot-level prediction of grain Zn and Fe
   showed limited predictive performance.
4. ANN exact prediction reproduction remains unresolved.
5. The original ANN ensemble generation procedure remains undocumented.
6. Treatment-level recovery is not independent external validation.
7. Recommendations are restricted to the 48 experimentally
   tested Zn x Fe x application-mode combinations.
8. Economic recommendations depend on assumed prices and costs.
9. External multi-environment and multi-genotype validation
   is required before broader agronomic deployment.

## 9. Reproducibility status

Random Forest LOBO:
Reproduced exactly.

ANN LOBO:
Partially reproduced; exact prediction matching unresolved.

Treatment-level aggregation:
Reproduced exactly from stored predictions.

ANN ensemble:
Stored outputs verified; generation procedure unresolved.

Economic recommendations:
Successfully executed independently.

Full end-to-end reproduction of model training,
cross-validation, ensemble generation and optimization
has not yet been established.

## 10. Data preservation

The original ML_framework_V1.0.RData and
ML_framework_reprodutivel_TESTE.rds files must remain
unchanged during this audit.

Any future changes must be documented and version-controlled.
