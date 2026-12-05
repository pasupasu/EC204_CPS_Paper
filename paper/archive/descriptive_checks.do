* Reconstructed checks for the current appendix. Run from the project root.
version 19
use "data/sl_quantitative_clean.dta", clear
do "do_files/00_prepare_regression_controls.do"
replace spouse_esi = . if marst == 1 & sploc == 0
do "do_files/prepare_cross_sectional_indicators.do"
gen age_squared = age^2
capture mkdir "paper_output"

* Table 2. Unweighted sample statistics. Missing links affect only spouse rows.
sum jobchange medspend_k_cap medspend_k_cap_sq age age_squared famsize covid_period ///
    black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health spouse_no_plan spouse_owns_plan
sum medspend_k_cap, detail

* Table 3. Split at the exact sample mean. Nobody is tied at this cutoff.
scalar cutoff = r(mean)
assert medspend_k_cap != cutoff
gen byte above_mean = medspend_k_cap > cutoff
tab above_mean
tabstat jobchange medspend_k_cap medspend_k_cap_sq age age_squared famsize covid_period ///
    black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health spouse_no_plan spouse_owns_plan, ///
    by(above_mean) statistics(n mean sd) save
matrix below = r(Stat1)'
matrix above = r(Stat2)'
matrix difference = above[1...,2] - below[1...,2]
matrix table3 = below, above, difference
matrix colnames table3 = N_below Mean_below SD_below N_above Mean_above SD_above Above_minus_below
matrix list table3
putexcel set "paper_output/Table3.xlsx", replace
putexcel A1 = matrix(table3), names
tab health
corr medspend_k_cap medspend_k_cap_sq

* Figures 1–3. Plain OLS for hettest only. Residual means vanish by construction.
reg jobchange medspend_k_cap
predict double ehat1, resid
sum ehat1
hettest
histogram ehat1, title("Model 1 residuals")
graph export "paper_output/residual1.png", replace
reg jobchange medspend_k_cap medspend_k_cap_sq
predict double ehat2, resid
sum ehat2
hettest
histogram ehat2, title("Model 2 residuals")
graph export "paper_output/residual2.png", replace
