# Regression code and outputs

Run from the project root in Stata:

```stata
do "do_files/08_run_all_regressions.do"
```

The master runs 23 models on local cleaned datasets; it does not run the cleaning scripts. Install `outreg2` if needed (`ssc install outreg2`).

## Code

- `do_files/00_prepare_regression_controls.do`: shared sample restrictions and control construction.
- `do_files/04_cross_sectional_regressions.do`: five functional forms, with and without controls.
- `do_files/05_longitudinal_spending_regressions.do`: the same ten specifications for linked spending data.
- `do_files/06_longitudinal_insurance_regressions.do`: three own/spouse insurance specifications.
- `do_files/07_export_model_details.do`: coefficients, confidence intervals and diagnostics.
- `do_files/08_run_all_regressions.do`: regression master.

## Inputs and reproducibility

Keep `data/sl_quantitative_clean.dta`, `data/sl_quantitative_long_clean.dta`, and `data/simple_linear_data_clean.dta` locally. All datasets, including Stata-format result datasets, are excluded from this commit. CSV summary results and saved model estimates are included.

The saved outputs were generated November 1, 2026 from locally rebuilt civilian samples: 109,568 cross-sectional spending observations, 33,807 linked spending observations and 26,276 linked insurance observations. Changes to Gabriel's cleaning scripts are intentionally not included. Regenerating inputs with the unchanged remote cleaning scripts may therefore produce different samples; use the corresponding local cleaned inputs to reproduce these outputs.

## Results, plots and logs

Each analysis has its own folder under `results/`, `plots/` and `logs/`:

- `quantitative_cross_sectional`
- `quantitative_longitudinal`
- `insurance_longitudinal`

For each spending analysis:

- `descriptive/descriptive_statistics.doc` and `.txt`: overall summary statistics.
- `descriptive/summary_by_spending.csv`: zero spending and positive-spending quartiles.
- `unadjusted/simple_comparison.doc` and `.txt`: five models without controls.
- `adjusted/mult_comparison.doc` and `.txt`: five models with controls.
- Column order: uncapped, capped, logged, quadratic, cubic. Individual `.ster` files have matching model names.

For insurance: `insurance_comparison.doc` and `.txt` contain own_only, interaction_unadjusted and interaction_adjusted; matching `.ster` files store estimates. `insurance_cells.csv` contains the observed four-cell summary.

Each analysis includes `coefficients.csv` and `model_diagnostics.csv`. Logs are `logs/<analysis>/regression_results.log`. Plots are in `plots/<analysis>/`.

All models are unweighted linear probability models with household-clustered standard errors. Spending levels use thousands of 1999 dollars; logged spending uses ln(1 + uncapped dollars). Polynomial models include lower-order terms. Interpret results as associations. Some adjusted models predict outside the probability bounds; counts are reported in diagnostics.
