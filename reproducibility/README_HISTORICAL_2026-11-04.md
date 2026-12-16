> **Historical documentation - 4 November 2026**
>
> This document describes an earlier analytical framework.
> Its datasets, model metrics and recommendations predate
> the V2.2 scientific harmonization.
> These results are retained for historical traceability
> and must not be interpreted as validation of V2.2.
>
> For current results, see the [V2.2 README](../README.md).

# Cowpea Zn-Fe Machine-Learning Decision-Support Framework

## 1. Overview

This repository provides an experimental machine-learning
decision-support framework for multi-objective Zn-Fe agronomic
biofortification of cowpea (Vigna unguiculata L. Walp.).

The framework integrates predictive modelling, treatment-level
evaluation, multi-objective optimization and economic scenario
analysis to support comparisons among experimentally tested
management alternatives.

## 2. Experimental foundation

The framework is based on a field experiment conducted in
Namacurra, Mozambique, using cowpea cultivar IT-16.

Experimental design:
- 192 experimental observations.
- Four experimental blocks.
- 48 Zn x Fe x application-mode treatment combinations.
- Factorial arrangement: 3 x 4 x 4.

Recommendations are restricted to the experimentally tested
treatment combinations.

## 3. Predictive models

### 3.1 Grain yield — Artificial Neural Network

The recovered ANN configuration includes:
- One hidden layer with six neurons.
- Weight decay: 0.01.
- Maximum iterations: 2,000.
- Random seed: 1.
- Predictors: Zn, Fe and application mode.
- Standardization of predictors and response.
- R package: nnet.

Original stored plot-level performance:

| Metric | Result |
|---|---:|
| RMSE | 14.13 |
| MAE | 11.64 |
| R2 | 0.990 |
| Pearson correlation | 0.995 |
| Spearman correlation | 0.993 |

Exact independent reproduction of the original ANN predictions
has not yet been established.

### 3.2 Grain Zn and Fe — Random Forest

Both nutrient models use:
- 1,000 trees.
- mtry: 2.
- Minimum node size: 5.
- Split rule: variance.
- Predictors: Zn, Fe and application mode.
- Random seed: 123.
- R package: ranger.

Original stored plot-level performance:

| Outcome | RMSE | MAE | R2 | Pearson r |
|---|---:|---:|---:|---:|
| Grain Zn | 25.09 | 19.44 | 0.108 | 0.407 |
| Grain Fe | 27.22 | 20.88 | -0.023 | 0.268 |

Both Random Forest models were independently reproduced
using leave-one-block-out cross-validation, with exact
agreement between all 192 independently generated and
stored predictions for each outcome.

## 4. Validation and treatment-level recovery

### 4.1 Plot-level evaluation

Leave-one-block-out (LOBO) evaluation was conducted using
four iterations, with three blocks for training and one
block for testing in each iteration.

### 4.2 Treatment-level recovery

Stored plot-level predictions were aggregated across the
four experimental blocks for each of the 48 treatments.

The aggregated observations and predictions matched the
stored treatment-level evaluation datasets exactly.

| Outcome | RMSE | MAE | R2 | Pearson r |
|---|---:|---:|---:|---:|
| Grain yield | 4.60 | 3.28 | 0.999 | 0.999 |
| Grain Zn | 3.55 | 3.00 | 0.961 | 0.983 |
| Grain Fe | 3.18 | 2.48 | 0.961 | 0.984 |

Treatment-level recovery describes the ability to recover
expected treatment responses from stored out-of-fold
predictions. It does not constitute independent external
validation.

## 5. ANN ensemble

The saved framework contains an ensemble prediction matrix
with 48 treatments and five prediction columns.

Verified properties:
- Dimensions: 48 x 5.
- Row means reproduce grid_decisao$Pred_Yield exactly.
- RMSE against observed treatment means: 4.46 kg ha-1.
- MAE against observed treatment means: 2.93 kg ha-1.

The original ensemble-generation procedure, individual
network configurations and random seeds have not been
recovered. The five columns must not be interpreted as
five independently trained networks without further evidence.

## 6. Economic and multi-objective decision support

The framework includes:
- Three economic scenarios: unfavorable, baseline and favorable.
- 48 experimentally represented treatment combinations.
- 144 treatment-by-scenario combinations.
- Multi-objective decision matrices.
- Pareto optimization.
- Treatment uncertainty information.
- Economic sensitivity analysis.
- Recommendation functions.

All 15 objective-by-scenario recommendations with
experimental uncertainty were successfully executed
in an independent R session.

Economic recommendations depend on assumed grain prices,
nutrient prices and input/application costs.

## 7. Reproducibility files

| File | Description |
|---|---|
| ML_framework_V1.0.RData | Original saved framework objects |
| ML_framework_reprodutivel_TESTE.rds | Serialized framework and recommendation functions |
| run_recommendations.R | Independent recommendation execution |
| ML_framework_sessionInfo_2026-11-04.txt | R and package environment |
| REPRODUCIBILITY_AUDIT_2026-11-04.md | Detailed reproducibility audit |
| app.R | Interactive Shiny decision-support application |
| ../www/style.css | Application styling |
| ../www/cowpea_field_banner.jpg | Application banner |

## 8. Requirements

Recorded computational environment:
- R 4.5.0
- dplyr 1.2.1
- ranger 0.18.0
- nnet 7.3-21

See ML_framework_sessionInfo_2026-11-04.txt for the
complete recorded computational environment.

## 9. Independent execution

From the repository root, enter the reproducibility directory:

```bash
cd reproducibility
```

Run the recommendation example:

```bash
Rscript --vanilla run_recommendations.R
```

The script loads the saved framework and executes a
balanced recommendation under the baseline economic scenario.

## 10. Current reproducibility status

| Component | Status |
|---|---|
| Original framework loading | Tested |
| Independent recommendation execution | Tested |
| Random Forest Zn LOBO | Exactly reproduced |
| Random Forest Fe LOBO | Exactly reproduced |
| ANN LOBO | Partial reproduction |
| Treatment-level aggregation | Exactly reproduced |
| ANN ensemble generation | Original procedure undocumented |
| Economic recommendations | Independently executed |
| Full end-to-end model reconstruction | Not established |

The original stored results have been preserved.

## 11. Scientific limitations

1. The framework is based on one experimental location and one growing season.
2. Model development uses one cowpea genotype.
3. Plot-level prediction of grain Zn and Fe is weak.
4. Exact reproduction of the original ANN predictions remains unresolved.
5. The original ANN ensemble-generation procedure is undocumented.
6. Treatment-level recovery is not independent external validation.
7. Recommendations are restricted to the 48 experimentally tested combinations.
8. Economic recommendations are conditional on assumed prices and costs.
9. Intermediate Zn and Fe rates not experimentally tested should not be recommended.
10. Independent multi-environment and multi-genotype validation is required before broader agronomic deployment.

## 12. Reproducibility policy

Original experimental data, saved model objects and
reported results must be preserved.

Any future changes to models, predictions, recommendations
or evaluation metrics must be documented and version-controlled.

The reproducibility audit provides the detailed record of
the tests performed and the remaining limitations.

---

Cowpea Zn-Fe ML Decision-Support Framework
Reproducibility documentation — 4 November 2026
