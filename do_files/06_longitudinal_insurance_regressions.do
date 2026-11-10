/**********************************************************************
Project:     Health Insurance and Job Lock
Authors:     Nikita Afanaskin, Gabriel Burr, Varvara Puzrina
Purpose:     Longitudinal own/spouse insurance association models
Sample:      Married men aged 25-54, one baseline employer, linked surveys
Outcome:     Two or more employers in calendar year t, reported at survey t+1
**********************************************************************/

clear all
set more off
capture log close
foreach folder in results plots logs {
    capture mkdir "`folder'"
    capture mkdir "`folder'/insurance_longitudinal"
}
local results "results/insurance_longitudinal"
log using "logs/insurance_longitudinal/regression_results.log", text replace
capture which outreg2
if _rc ssc install outreg2

// Validate the linked sample and construct controls.
use "data/simple_linear_data_clean.dta", clear
isid cpsidv
assert numemps == 1 & marst == 1
assert inrange(age_t1-age, 0, 2)
assert sex == sex_t1 & race == race_t1
assert inlist(jobchange, 0, 1) & inlist(ownesi, 0, 1) & inlist(spouse_esi, 0, 1)
label variable spouse_esi "Spouse is own employer-plan policyholder"
do "do_files/00_prepare_regression_controls.do"
egen long household_id = group(cpsid)
local variance "vce(cluster household_id)"
local controls "c.age##c.age i.race_group i.education_group i.health c.famsize c.ln_real_earnings i.region i.classwly i.firmsize i.industry_group i.occupation_group i.year"

// Export the four observed insurance cells.
table ownesi spouse_esi, statistic(mean jobchange) statistic(frequency)
preserve
collapse (count) N=jobchange (mean) jobchange_rate=jobchange age=age famsize=famsize ln_real_earnings=ln_real_earnings, by(ownesi spouse_esi)
export delimited using "`results'/insurance_cells.csv", replace
restore

// Estimate the simple association and the unadjusted and adjusted interactions.
regress jobchange i.ownesi, `variance'
estimates store own_only
estimates save "`results'/own_only.ster", replace
regress jobchange i.ownesi##i.spouse_esi, `variance'
estimates store interaction_unadjusted
estimates save "`results'/interaction_unadjusted.ster", replace
regress jobchange i.ownesi##i.spouse_esi `controls', `variance'
estimates store interaction_adjusted
estimates save "`results'/interaction_adjusted.ster", replace

// Export model comparisons and the full coefficient/diagnostic files.
local models "own_only interaction_unadjusted interaction_adjusted"
local write_mode "replace"
foreach model of local models {
    estimates restore `model'
    local adjusted "No"
    if "`model'" == "interaction_adjusted" local adjusted "Yes"
    outreg2 using "`results'/insurance_comparison.doc", `write_mode' word ctitle("`model'") keep(1.ownesi 1.spouse_esi 1.ownesi#1.spouse_esi) dec(6) addtext(Controls, `adjusted', SE clustering, Household, Weights, None)
    local write_mode "append"
}
do "do_files/07_export_model_details.do" "`results'" "`models'"

// Estimate own-insurance contrasts by spouse coverage.
estimates restore interaction_adjusted
lincom 1.ownesi
lincom 1.ownesi + 1.ownesi#1.spouse_esi
lincom 1.ownesi#1.spouse_esi
margins ownesi#spouse_esi, saving("`results'/adjusted_cell_predictions.dta", replace)
marginsplot, title("Adjusted predictions by insurance group") ytitle("Predicted probability")
graph export "plots/insurance_longitudinal/adjusted_insurance_predictions.png", replace

log close
