* Run from the EC204_CPS_Paper project root. Output goes to the Stata Results window.
version 19
use "data/sl_quantitative_clean.dta", clear
do "do_files/00_prepare_regression_controls.do"
_pctile medspend, percentiles(99)
replace medspend_k_cap = min(medspend, r(r1))/1000
replace spouse_esi = . if marst == 1 & sploc == 0
do "do_files/prepare_cross_sectional_indicators.do"
egen long household_id = group(cpsid)

local controls black asian other_race high_school some_college bachelor graduate very_good_health good_health fair_health poor_health famsize spouse_no_plan spouse_owns_plan covid_period
local health very_good_health good_health fair_health poor_health
local vce vce(cluster household_id)

* Center on the common estimation sample used by all four paper models.
quietly regress jobchange medspend_k_cap c.age##c.age `controls', `vce'
keep if e(sample)
quietly summarize age, meanonly
gen double age_c = age - r(mean)
quietly summarize medspend_k_cap, meanonly
gen double spend_c = medspend_k_cap - r(mean)

foreach form in original centered {
    local a age
    local x medspend_k_cap
    if "`form'" == "centered" {
        local a age_c
        local x spend_c
    }
    local common c.`a'##c.`a' `controls'
    local interactions
    foreach h of local health {
        local interactions `interactions' c.`x'#c.`h'
    }
    display "MODEL 3 - `form'"
    quietly regress jobchange `x' `common', `vce'
    estat vif
    display "MODEL 4 - `form'"
    quietly regress jobchange c.`x'##c.`x' `common', `vce'
    estat vif
    display "MODEL 5 - `form'"
    quietly regress jobchange `x' c.`x'#c.spouse_no_plan c.`x'#c.spouse_owns_plan `common', `vce'
    estat vif
    display "MODEL 6 - `form'"
    quietly regress jobchange `x' `interactions' `common', `vce'
    estat vif
    display "Observations: " e(N) "   Households: " e(N_clust)
}
