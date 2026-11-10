/**********************************************************************
Project:     Health Insurance and Job Lock: Exploring The Relationship Between Employer-Sponsored Health Insurance and Job Mobility
Authors:     Nikita Afanaskin, Gabriel Burr, Varvara Puzrina
Purpose:     Descriptive statistics and regression analysis
Input:       Cleaned IPUMS CPS ASEC, 2019-2026 dataset
Outputs:     Log, model estimates, tables, and figures

Sample:      Men aged 26-64 with their own employer coverage, one baseline employer, linked adjacent surveys
Outcome:     Two or more employers in calendar year t, reported at survey t+1
Predictor:   Family non-premium medical spending in constant 1999 dollars
**********************************************************************/

// Run from the project folder; optional arguments override input and output paths.
args input output
if "`input'" == "" local input "data/sl_quantitative_long_clean.dta"
if "`output'" == "" local output "."

clear all
set more off
capture log close
// Keep this analysis separate from earlier and longitudinal outputs.
foreach folder in logs results plots {
    capture mkdir "`output'/`folder'"
    capture mkdir "`output'/`folder'/quantitative_longitudinal"
}
local results "`output'/results/quantitative_longitudinal"
local plots "`output'/plots/quantitative_longitudinal"
capture mkdir "`results'/descriptive"
capture mkdir "`results'/unadjusted"
capture mkdir "`results'/adjusted"
log using "`output'/logs/quantitative_longitudinal/regression_results.log", text replace

capture which outreg2
if _rc ssc install outreg2

*-------------------------------------------------------------------------------
* 1. Load cleaned data and define models
*-------------------------------------------------------------------------------

use "`input'", clear
isid cpsidv
assert numemps == 1
assert inrange(age_t1 - age, 0, 2)
assert sex == sex_t1 & race == race_t1
describe
count
do "do_files/00_prepare_regression_controls.do"

// Recompute the cap after the civilian-sample correction.
_pctile medspend, percentiles(99)
replace medspend_cap = min(medspend, r(r1))
replace medspend_k_cap = medspend_cap / 1000

// Define retained controls and household clusters.
assert inlist(jobchange, 0, 1)
assert !missing(medspend, medspend_k, medspend_k_cap, ln_medspend, age, classwly, year, cpsid)
assert medspend >= 0
egen long household_id = group(cpsid)
local controls "c.age##c.age i.race_group i.marst i.education_group i.health c.famsize c.ln_real_earnings i.region i.classwly i.firmsize i.industry_group i.occupation_group i.grpdeply i.year"
local variance "vce(cluster household_id)"
local uncapped "c.medspend_k"
local capped "c.medspend_k_cap"
local logged "c.ln_medspend"
local quadratic "c.medspend_k_cap##c.medspend_k_cap"
local cubic "c.medspend_k_cap##c.medspend_k_cap##c.medspend_k_cap"
local forms "uncapped capped logged quadratic cubic"

*-------------------------------------------------------------------------------
* 2. Descriptive statistics
*-------------------------------------------------------------------------------

// Summarize model variables and categorical controls.
local summary "jobchange medspend medspend_cap medspend_k medspend_k_cap ln_medspend age famsize ln_real_earnings"
tabstat `summary', statistics(n mean p50 sd min max) columns(statistics)
foreach variable in race_group marst education_group health region classwly firmsize industry_group occupation_group grpdeply year {
    tabulate `variable'
}
outreg2 using "`results'/descriptive/descriptive_statistics.doc", replace word sum(log) keep(`summary')

// Group zero spending separately from quartiles of positive uncapped spending.
xtile spending_group = medspend if medspend > 0, nq(4)
replace spending_group = 0 if medspend == 0
label define spending_groups 0 "Zero spending" 1 "Positive: Q1" 2 "Positive: Q2" 3 "Positive: Q3" 4 "Positive: Q4"
label values spending_group spending_groups
tabstat `summary', by(spending_group) statistics(n mean p50 sd min max) columns(statistics)

// Export the spending-group summary table.
preserve
collapse (count) N=jobchange (mean) mean_jobchange=jobchange mean_spending=medspend mean_capped=medspend_cap mean_log=ln_medspend mean_age=age (sd) sd_jobchange=jobchange sd_spending=medspend sd_capped=medspend_cap sd_log=ln_medspend sd_age=age (p50) median_spending=medspend (min) min_spending=medspend (max) max_spending=medspend, by(spending_group)
export delimited using "`results'/descriptive/summary_by_spending.csv", replace
restore

*-------------------------------------------------------------------------------
* 3. Generate descriptive figures
*-------------------------------------------------------------------------------

// Export the spending distribution and observed job-change proportions.
histogram ln_medspend, percent title("Distribution of logged medical spending") xtitle("ln(1 + spending in 1999 dollars)")
graph export "`plots'/ln_medspend_distribution.png", replace
graph bar (mean) jobchange, over(spending_group, label(angle(20))) ytitle("Proportion with two or more employers") title("Job-change indicator by spending group")
graph export "`plots'/jobchange_by_spending.png", replace

*-------------------------------------------------------------------------------
* 4. Run models without controls
*-------------------------------------------------------------------------------

// Estimate each functional form without controls.
foreach form of local forms {
    regress jobchange ``form'', `variance'
    estimates store simple_`form'
    estimates save "`results'/unadjusted/simple_`form'.ster", replace
}

*-------------------------------------------------------------------------------
* 5. Run models with controls
*-------------------------------------------------------------------------------

// Add demographic, health, earnings, family, job, and year controls.
foreach form of local forms {
    regress jobchange ``form'' `controls', `variance'
    estimates store mult_`form'
    estimates save "`results'/adjusted/mult_`form'.ster", replace
}

*-------------------------------------------------------------------------------
* 6. Check nonlinear terms and fitted probabilities
*-------------------------------------------------------------------------------

// Test nonlinear terms jointly and count fitted values outside zero to one.
foreach specification in simple mult {
    estimates restore `specification'_quadratic
    test c.medspend_k_cap#c.medspend_k_cap
    estimates restore `specification'_cubic
    test c.medspend_k_cap#c.medspend_k_cap#c.medspend_k_cap
    test c.medspend_k_cap#c.medspend_k_cap c.medspend_k_cap#c.medspend_k_cap#c.medspend_k_cap
    foreach form of local forms {
        estimates restore `specification'_`form'
        predict double fitted_probability if e(sample), xb
        display "Fitted probabilities outside [0,1]: `specification'_`form'"
        count if (fitted_probability < 0 | fitted_probability > 1) & !missing(fitted_probability)
        drop fitted_probability
    }
}

*-------------------------------------------------------------------------------
* 7. Comparison and results
*-------------------------------------------------------------------------------

// Export separate five-column tables for unadjusted and adjusted models.
foreach specification in simple mult {
    local folder "unadjusted"
    if "`specification'" == "mult" local folder "adjusted"
    local write_mode "replace"
    local adjusted "None"
    if "`specification'" == "mult" local adjusted "Demographics + health + earnings + family + job + year"
    foreach form of local forms {
        estimates restore `specification'_`form'
        outreg2 using "`results'/`folder'/`specification'_comparison.doc", `write_mode' word ctitle("`form'") keep(medspend_k medspend_k_cap ln_medspend c.medspend_k_cap#c.medspend_k_cap c.medspend_k_cap#c.medspend_k_cap#c.medspend_k_cap) dec(6) addtext(Controls, `adjusted', SE clustering, Household, Weights, None)
        local write_mode "append"
    }
}

// Export coefficients and model diagnostics without interpretation.
local models "simple_uncapped simple_capped simple_logged simple_quadratic simple_cubic mult_uncapped mult_capped mult_logged mult_quadratic mult_cubic"
do "do_files/07_export_model_details.do" "`results'" "`models'"

log close
