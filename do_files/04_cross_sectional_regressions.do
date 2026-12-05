// Medical spending and job change among men aged 26-64 with own employer coverage.
// Use each man's first appearance; job change means two or more employers last year.
// Export descriptive statistics, household-clustered models, and diagnostics.

// Run from the project folder; optional arguments override input and output paths.
args input output
if "`input'" == "" local input "data/sl_quantitative_clean.dta"
if "`output'" == "" local output "."

clear all
set more off
capture log close
foreach folder in logs results plots {
    capture mkdir "`output'/`folder'"
    capture mkdir "`output'/`folder'/quantitative_cross_sectional"
}
local results "`output'/results/quantitative_cross_sectional"
local plots "`output'/plots/quantitative_cross_sectional"
capture mkdir "`results'/descriptive"
capture mkdir "`results'/unadjusted"
capture mkdir "`results'/adjusted"
capture mkdir "`results'/robustness"
log using "`output'/logs/quantitative_cross_sectional/regression_results.log", text replace

capture which outreg2
if _rc ssc install outreg2

*-------------------------------------------------------------------------------
* 1. Load cleaned data and define models
*-------------------------------------------------------------------------------

use "`input'", clear
describe
count
do "do_files/00_prepare_regression_controls.do"

// Recompute the cap after the civilian-sample correction.
_pctile medspend, percentiles(99)
replace medspend_cap = min(medspend, r(r1))
replace medspend_k_cap = medspend_cap / 1000

assert !missing(medspend, medspend_k, medspend_k_cap, ln_medspend)
// A spouse is reported present but cannot be linked to an insurance response.
replace spouse_esi = . if marst == 1 & sploc == 0
egen long household_id = group(cpsid)
do "do_files/prepare_cross_sectional_indicators.do"
local controls "c.age##c.age black asian other_race high_school some_college bachelor graduate very_good_health good_health fair_health poor_health c.famsize spouse_no_plan spouse_owns_plan covid_period"
local health_slopes "medspend_k_cap_health_very_good medspend_k_cap_health_good medspend_k_cap_health_fair medspend_k_cap_health_poor"
local robustness "`controls' c.ln_real_earnings i.region i.classwly i.firmsize i.industry_group i.occupation_group"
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

local summary "jobchange medspend medspend_cap medspend_k medspend_k_cap ln_medspend age famsize ln_real_earnings"
tabstat `summary', statistics(n mean p50 sd min max) columns(statistics)
foreach variable in race_group education_group health region classwly firmsize industry_group occupation_group spouse_esi year {
    tabulate `variable'
}
outreg2 using "`results'/descriptive/descriptive_statistics.doc", replace word sum(log) keep(`summary')

// Group zero spending separately from quartiles of positive uncapped spending.
xtile spending_group = medspend if medspend > 0, nq(4)
replace spending_group = 0 if medspend == 0
label define spending_groups 0 "Zero spending" 1 "Positive: Q1" 2 "Positive: Q2" 3 "Positive: Q3" 4 "Positive: Q4"
label values spending_group spending_groups
tabstat `summary', by(spending_group) statistics(n mean p50 sd min max) columns(statistics)

preserve
collapse (count) N=jobchange (mean) mean_jobchange=jobchange mean_spending=medspend mean_capped=medspend_cap mean_log=ln_medspend mean_age=age (sd) sd_jobchange=jobchange sd_spending=medspend sd_capped=medspend_cap sd_log=ln_medspend sd_age=age (p50) median_spending=medspend (min) min_spending=medspend (max) max_spending=medspend, by(spending_group)
export delimited using "`results'/descriptive/summary_by_spending.csv", replace
restore

*-------------------------------------------------------------------------------
* 3. Generate descriptive figures
*-------------------------------------------------------------------------------

histogram ln_medspend, percent title("Distribution of logged medical spending") xtitle("ln(1 + spending in 1999 dollars)")
graph export "`plots'/ln_medspend_distribution.png", replace
graph bar (mean) jobchange, over(spending_group, label(angle(20))) ytitle("Proportion with two or more employers") title("Job-change indicator by spending group")
graph export "`plots'/jobchange_by_spending.png", replace

*-------------------------------------------------------------------------------
* 4. Run models without controls
*-------------------------------------------------------------------------------

regress jobchange `uncapped', `variance'
estimates store simple_uncapped
estimates save "`results'/unadjusted/simple_uncapped.ster", replace

regress jobchange `capped', `variance'
estimates store simple_capped
estimates save "`results'/unadjusted/simple_capped.ster", replace

regress jobchange `logged', `variance'
estimates store simple_logged
estimates save "`results'/unadjusted/simple_logged.ster", replace

regress jobchange `quadratic', `variance'
estimates store simple_quadratic
estimates save "`results'/unadjusted/simple_quadratic.ster", replace

regress jobchange `cubic', `variance'
estimates store simple_cubic
estimates save "`results'/unadjusted/simple_cubic.ster", replace

*-------------------------------------------------------------------------------
* 5. Run models with controls
*-------------------------------------------------------------------------------

regress jobchange `uncapped' `controls', `variance'
estimates store mult_uncapped
estimates save "`results'/adjusted/mult_uncapped.ster", replace

regress jobchange `capped' `controls', `variance'
estimates store mult_capped
estimates save "`results'/adjusted/mult_capped.ster", replace

regress jobchange `logged' `controls', `variance'
estimates store mult_logged
estimates save "`results'/adjusted/mult_logged.ster", replace

regress jobchange `quadratic' `controls', `variance'
estimates store mult_quadratic
estimates save "`results'/adjusted/mult_quadratic.ster", replace

regress jobchange `cubic' `controls', `variance'
estimates store mult_cubic
estimates save "`results'/adjusted/mult_cubic.ster", replace

// Does the spending slope differ for workers by spouse plan ownership?
regress jobchange c.medspend_k_cap spend_x_spouse_no_plan spend_x_spouse_owns_plan `controls', `variance'
test spend_x_spouse_no_plan spend_x_spouse_owns_plan
test spend_x_spouse_no_plan = spend_x_spouse_owns_plan
estimates store mult_spouse
estimates save "`results'/adjusted/mult_spouse.ster", replace

// Does the spending slope differ across self-reported health categories?
regress jobchange c.medspend_k_cap `health_slopes' `controls', `variance'
estimates store mult_health
estimates save "`results'/adjusted/mult_health.ster", replace
testparm `health_slopes'

*-------------------------------------------------------------------------------
* 6. Robustness checks with the expanded control set
*-------------------------------------------------------------------------------

// Repeat the four main adjusted models with earnings, region, and job characteristics.
regress jobchange `capped' `robustness', `variance'
estimates store robust_capped
estimates save "`results'/robustness/robust_capped.ster", replace

regress jobchange `quadratic' `robustness', `variance'
estimates store robust_quadratic
estimates save "`results'/robustness/robust_quadratic.ster", replace

regress jobchange c.medspend_k_cap spend_x_spouse_no_plan spend_x_spouse_owns_plan `robustness', `variance'
estimates store robust_spouse
estimates save "`results'/robustness/robust_spouse.ster", replace

regress jobchange c.medspend_k_cap `health_slopes' `robustness', `variance'
estimates store robust_health
estimates save "`results'/robustness/robust_health.ster", replace
testparm `health_slopes'

*-------------------------------------------------------------------------------
* 7. Test nonlinear terms
*-------------------------------------------------------------------------------

foreach specification in simple mult {
    estimates restore `specification'_quadratic
    test c.medspend_k_cap#c.medspend_k_cap
    estimates restore `specification'_cubic
    test c.medspend_k_cap#c.medspend_k_cap#c.medspend_k_cap
    test c.medspend_k_cap#c.medspend_k_cap c.medspend_k_cap#c.medspend_k_cap#c.medspend_k_cap
}

*-------------------------------------------------------------------------------
* 8. Comparison and results
*-------------------------------------------------------------------------------

// Export separate five-column tables for unadjusted and adjusted models.
foreach specification in simple mult {
    local folder "unadjusted"
    if "`specification'" == "mult" local folder "adjusted"
    local write_mode "replace"
    local adjusted "None"
    if "`specification'" == "mult" local adjusted "Demographics + health + family + spouse plan ownership + COVID period"
    foreach form of local forms {
        estimates restore `specification'_`form'
        outreg2 using "`results'/`folder'/`specification'_comparison.doc", `write_mode' word ctitle("`form'") keep(medspend_k medspend_k_cap ln_medspend c.medspend_k_cap#c.medspend_k_cap c.medspend_k_cap#c.medspend_k_cap#c.medspend_k_cap) dec(6) addtext(Controls, `adjusted', SE clustering, Household, Weights, None)
        local write_mode "append"
    }
}

local models "simple_uncapped simple_capped simple_logged simple_quadratic simple_cubic mult_uncapped mult_capped mult_logged mult_quadratic mult_cubic"
do "do_files/07_export_model_details.do" "`results'" "`models'"

// Export the main and expanded specifications together for comparison.
local checks "mult_capped robust_capped mult_quadratic robust_quadratic mult_spouse robust_spouse mult_health robust_health"
do "do_files/07_export_model_details.do" "`results'/robustness" "`checks'"

log close
