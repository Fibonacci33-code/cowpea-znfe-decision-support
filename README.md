# Cowpea Zn-Fe Decision Support Framework

**Version 2.3 - Experimental Research Prototype**

## Research context

A machine-learning decision-support framework for multi-objective agronomic biofortification of cowpea with zinc and iron in Mozambique.

The framework integrates:

- Grain yield prediction.
- Grain zinc and iron concentration prediction.
- Economic evaluation under alternative accounting assumptions.
- Four-objective Pareto analysis.
- Weighted compromise selection.
- Economic and preference sensitivity analysis.
- Experimental uncertainty and model reliability.

## Experimental design

- Location: Namacurra, Mozambique.
- Crop: Cowpea (Vigna unguiculata L. Walp.), cultivar IT-16.
- Randomized complete block design.
- Three fertilizer application regimes.
- Four nominal Zn rates: 0, 7.5, 15 and 22.5 kg product/ha.
- Four nominal Fe rates: 0, 5, 15 and 25 kg product/ha.
- 48 treatment combinations, four blocks and 192 plots.

## Fertilizer application protocol

| Regime | Sowing | 40 DAP | 45 DAP | Events | Cumulative multiplier |
|---|---:|---:|---:|---:|---:|
| S | 100% | 0% | 0% | 1 | 1 |
| F | 0% | 50% | 50% | 2 | 1 |
| SF | 100% | 50% | 50% | 3 | 2 |

Percentages are fractions of the nominal commercial fertilizer product rate.

- Zn source: zinc sulphate monohydrate (35% elemental Zn).
- Fe source: Fe-EDTA (13% elemental Fe).

## Predictive modelling

- Artificial neural network ensemble for grain yield.
- Random forest models for grain Zn and Fe concentrations.
- Leave-one-block-out internal validation.
- Treatment-mean benchmark comparison.
- Predictions restricted to the evaluated treatment combinations.

## Economic accounting

Reference accounting charges the nominal fertilizer quantity once.

Cumulative accounting charges the total fertilizer quantity applied across the experimental schedule.

Economic sensitivity applies the scenario cost multiplier to total production cost.

| Scenario | Grain price (USD/kg) | Cost multiplier |
|---|---:|---:|
| Unfavorable | 0.56 | 1.20 |
| Baseline | 0.70 | 1.00 |
| Favorable | 0.84 | 0.80 |

## Baseline strategic results

| Indicator | Result |
|---|---:|
| Balanced treatment | SF Zn15 Fe15 |
| Predicted grain yield (kg/ha) | 2029.97 |
| Predicted grain Zn (mg/kg) | 83.35 |
| Predicted grain Fe (mg/kg) | 118.42 |
| Reference net profit (USD/ha) | 982.35 |
| Cumulative net profit (USD/ha) | 884.85 |
| Maximum cumulative profit treatment | F Zn15 Fe15 |
| Maximum cumulative profit (USD/ha) | 930.40 |

## Decision robustness

| Indicator | Result |
|---|---:|
| Objective-weight configurations | 1,771 |
| Economic contexts | 6 |
| Weight-context decisions | 10,626 |
| Candidate-treatment evaluations | 510,048 |
| SF Zn15 Fe15 selections | 10195 |
| Distinct selected treatments | 4 |
| Overall robustness | 95.9439% |
| Interior-weight robustness | 97.2480% |
| Strategic-profile robustness | 97.6190% |

## Running the application

Open the application directory in RStudio and execute:

```r
shiny::runApp()
```

The application uses the archived V2.3 scientific and robustness objects.

## Main application files

- app.R
- scientific_engine.R
- weight_engine.R
- ML_framework_V2.3_HARMONIZADO.rds
- Weight_Robustness_V2.3.rds
- scientific_data/
- www/
- manifest.json

## Scientific interpretation and limitations

- This application is an experimental research prototype.
- Internal validation does not establish external predictive validity.
- Environmental inputs provide descriptive assessment and do not modify archived biological predictions.
- Economic scenarios represent sensitivity assumptions rather than market probabilities.
- Selection frequencies describe robustness across the evaluated objective weights and economic contexts.
- Results do not constitute externally validated fertilizer recommendations.

## Researcher

Tancredo Jose Carlos

PhD Research in Crop Science

Sokoine University of Agriculture, Tanzania

Research supported by PASET-RSIF.

## Repository

https://github.com/Fibonacci33-code/cowpea-znfe-decision-support


## Scientific reproducibility

The V2.3 reproduction script recalculates Pareto
membership, normalized distances and all 10,626
objective-weight decisions from archived predictions.

From the repository root:

```bash
Rscript --vanilla reproducibility/run_recommendations.R
```

See [reproducibility documentation](reproducibility/README.md)
for scientific scope, archived results and execution instructions.
