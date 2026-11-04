# Cowpea Zn-Fe Machine-Learning Decision-Support Framework

## Overview
This repository provides an experimental machine-learning
decision-support framework for multi-objective Zn-Fe
agronomic biofortification of cowpea.

## Experimental data
The dataset contains 192 observations from a
3 x 4 x 4 factorial experiment with four blocks.

## Requirements
- R 4.5.0
- dplyr 1.2.1
- ranger 0.18.0
- nnet 7.3-21

## Files
- ML_framework_reprodutivel_TESTE.rds: saved framework objects.
- run_recommendations.R: independent recommendation example.
- ML_framework_sessionInfo_2026-11-04.txt: computational environment.

## Usage
From the repository directory, run:

```bash
Rscript --vanilla run_recommendations.R
```

## Reproducibility status
The saved framework and its recommendation functions have
been tested in an independent R session.
All 15 objective-by-scenario recommendations with
experimental uncertainty were successfully executed.

Full end-to-end reproduction of model training,
cross-validation and optimization is not yet established.

## Scientific limitations
The framework is based on a single experimental setting.
Recommendations are restricted to experimentally tested
treatment combinations and are not externally validated.
The reported empirical confidence intervals describe
within-experiment uncertainty of treatment means;
they are not external prediction intervals.
