# Cowpea Zn-Fe DSS V2.3: Reproducibility

## Scope

This release provides the archived predictive results,
experimental observations, economic decision matrices,
Pareto results and objective-weight robustness analyses
for the cowpea biofortification experiment in Namacurra,
Mozambique.

The reproduction script recalculates Pareto membership,
normalized distances and weighted treatment selections
from the archived biological predictions.

It does not refit the original ANN or Random Forest models.
Exact independent reconstruction of the original ANN
training procedure has not been established.

## Experimental design

- Cowpea cultivar IT-16.
- Randomized complete block design.
- 48 treatments and four blocks.
- 192 experimental plots.
- Three fertilizer application regimes.
- Four nominal Zn rates and four nominal Fe rates.

## Fertilizer protocol

| Regime | Sowing | 40 DAP | 45 DAP | Events | Quantity multiplier |
|---|---:|---:|---:|---:|---:|
| S | 100% | 0% | 0% | 1 | 1 |
| F | 0% | 50% | 50% | 2 | 1 |
| SF | 100% | 50% | 50% | 3 | 2 |

The percentages refer to nominal commercial fertilizer rates.
The Zn source contains 35% elemental Zn and the Fe source
contains 13% elemental Fe.

## Predictive modelling

| Outcome | Model | LOBO RMSE | LOBO MAE | LOBO R2 |
|---|---|---:|---:|---:|
| Grain yield | ANN | 14.13 | 11.64 | 0.990 |
| Grain Zn | Random Forest | 4.91 | 3.96 | 0.870 |
| Grain Fe | Random Forest | 6.54 | 5.11 | 0.699 |

The treatment-mean benchmark slightly outperforms ANN
for grain yield, while Random Forest improves mineral
concentration predictions relative to the benchmark.

## Economic accounting

Reference accounting charges nominal fertilizer quantities once.
Cumulative accounting charges the total quantities supplied
under the experimental application schedule.

Scenario cost multipliers apply to total production costs.

## Baseline decision results

| Indicator | Reference | Cumulative |
|---|---:|---:|
| Pareto-efficient treatments | 1 | 4 |
| Balanced treatment | SF-15-15 | SF-15-15 |
| Balanced profit (USD/ha) | 982.35 | 884.85 |
| Maximum profit treatment | SF-15-15 | F-15-15 |
| Maximum profit (USD/ha) | 982.35 | 930.40 |

## Decision robustness

| Indicator | Result |
|---|---:|
| Weight configurations | 1771 |
| Economic contexts | 6 |
| Weight-context decisions | 10626 |
| Candidate-treatment evaluations | 510048 |
| SF-15-15 selections | 10195 |
| Distinct selected treatments | 4 |
| Global robustness | 95.9439% |
| Interior robustness | 97.2480% |
| Strategic-profile robustness | 97.6190% |

## Independent execution

Install the R dependencies specified in the application
manifest.json. The recorded computational environment
is provided in sessionInfo_V2.3.txt.

From the repository root, execute:

```bash
Rscript --vanilla reproducibility/run_recommendations.R
```

Alternatively, in RStudio:

```r
source("reproducibility/run_recommendations.R")
```

The script validates all six economic contexts and
recalculates all 10,626 weighted treatment selections.

## Scientific archives

- ../ML_framework_V2.3_HARMONIZADO.rds
- ../Weight_Robustness_V2.3.rds
- ../scientific_data/Cowpea_IV_Economic_Results_FINAL.rds
- ../scientific_data/Cowpea_IV_Pareto_Results_FINAL.rds
- ../scientific_data/Cowpea_IV_Publication_Tables_MASTER_FINAL.rds
- ../scientific_data/Cowpea_IV_Sensitivity_Robustness_FINAL.rds

## Historical records

The November 2026 documentation, script and archive
are retained for historical traceability only.
They are not the active scientific framework of V2.3.

- README_HISTORICAL_2026-11-04.md
- run_recommendations_HISTORICAL.R
- ML_framework_reprodutivel_TESTE.rds
- REPRODUCIBILITY_AUDIT_2026-11-04.md

## Scientific interpretation

Selection frequencies describe robustness across evaluated
economic scenarios and objective-weight configurations.
They are not probabilities of field success or adoption.

The framework is restricted to the 48 evaluated treatments.
External validation across environments and genotypes
is required before operational fertilizer recommendations.

## Researcher

Tancredo Jose Carlos

PhD Research in Crop Science

Sokoine University of Agriculture, Tanzania

Research supported by PASET-RSIF.
