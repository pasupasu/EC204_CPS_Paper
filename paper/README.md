# EC204 paper replication

Run `do paper/EC204.do` from the repository root in Stata 19 with outreg2 installed and the consolidated IPUMS CPS ASEC extract in data/raw.dta. The script reads raw data directly. It neither reads nor writes legacy cleaned files. Results go to paper_output/ and rerunning replaces those outputs. Use this entry point for the paper. Older results/, logs/, plots/ and the longitudinal scripts are historical and may describe earlier samples or specifications.

Table 1 definitions are documented by the recodes. Tables 2, 3 and 6 are numerical Excel exports. Tables 4A, 4B and 5 use outreg2 Word exports. The log contains summary statistics, residual summaries and heteroskedasticity tests, correlations, joint tests and slope contrasts. Two PNGs show the residual distributions. Table 3 reports above minus below the unrounded pooled mean. Model order follows the tables. The unclustered fits produce diagnostics only.

## Verification on December 4, 2026
The original cleaning run reproduced every field of the saved Version B sample, sorted by person. The original regression and robustness coefficient and diagnostic CSVs and regression LaTeX export matched the saved files byte for byte. The standalone analysis matched all six original coefficient vectors and covariance matrices within 1e-11, R-squared within 1e-12 and sample and cluster counts exactly. Run paper/verify_models.do after rebuilding the archived regressions in a clean checkout. Its loop compares saved results only.

Models 1–2 use 109,417 men. Models 3–6 exclude one unmatched spouse record. The pooled spending cap is $10,242 in 1999 dollars. Spending slopes are 0.001469 and 0.003120 in Models 1 and 3. Married-group comparison p = 0.413088. Joint health test p = 0.003171. Poor-health slope p = 0.003879. Sample mean residuals are numerically zero and can vary with floating-point precision. The exact multiple-employer rate difference in Table 3 is 0.005450917.

See archive/README.md for the original workflow and reconstructed portions. The standalone file covers the six reported models. Additional functional forms, expanded controls, premium sensitivity and collinearity checks remain separate.
