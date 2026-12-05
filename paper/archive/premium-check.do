use data/sl_quantitative_clean.dta, clear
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
assert !missing(moop,cpi99,hipval)
gen double gross = moop*cpi99
_pctile gross,p(99)
display r(r1)
gen double inclusive = min(gross,r(r1))/1000
foreach x in medspend_k_cap inclusive {
  foreach model in simple adjusted {
    local z ""
    if "`model'"=="adjusted" local z "`controls'"
    reg jobchange `x' `z', cluster(household_id)
    reg jobchange c.`x'##c.`x' `z', cluster(household_id)
    test `x' c.`x'#c.`x'
  }
  reg jobchange `x' c.`x'#1.spouse_esi c.`x'#2.spouse_esi `controls', cluster(household_id)
  test 1.spouse_esi#c.`x' 2.spouse_esi#c.`x'
  lincom 2.spouse_esi#c.`x'-1.spouse_esi#c.`x'
  local terms ""
  foreach h in very_good good fair poor {
    local terms "`terms' c.`x'#c.`h'_health"
  }
  reg jobchange `x' `terms' `controls', cluster(household_id)
  test `terms'
  lincom `x'+c.`x'#c.poor_health
}
