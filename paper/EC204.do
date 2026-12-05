* EC204: Family medical spending and job mobility
* Run from the project root with the 2019-2026 IPUMS extract in data/raw.dta.
* Install outreg2 once with ssc install outreg2.
version 19
clear all
set more off
capture log close
which outreg2
capture mkdir "paper_output"
log using "paper_output/EC204.log", text replace
use "data/raw.dta", clear
count
assert _N == 1221587

*** Sample and dependent variable
* Men
keep if sex == 1

* Aged 26-64
keep if inrange(age, 26, 64)

* Wage & salary workers last year (not self-employed, not armed forces).
keep if inrange(classwly, 20, 28)
drop if occly == 9840 | indly == 9890
drop if popstat == 2

* Employed at some point last year
keep if numemps != 0

* Policyholders of their own employer coverage
keep if grpownly == 2

* Keep each person's first appearance (people can be in two consecutive ASECs)
drop if cpsidp == 0
isid cpsidp year
bysort cpsidp (year): keep if _n == 1
isid cpsidp
assert _N == 109417
assert inlist(numemps, 1, 2, 3)
* JobChange: 1 if two or more employers, 0 if exactly one
gen byte jobchange = .
replace jobchange = 1 if numemps >= 2 & numemps < .
replace jobchange = 0 if numemps == 1
* Table 1. Distinguish own plan ownership from potential access through a spouse.
gen byte spouse_esi = 0
replace spouse_esi = 1 if marst == 1 & sploc > 0 & inlist(grpownly_sp, 0, 1)
replace spouse_esi = 2 if marst == 1 & sploc > 0 & grpownly_sp == 2
label define spouse_esi_lbl 0 "No married spouse present" 1 "Spouse, no own plan" 2 "Spouse owns plan"
label values spouse_esi spouse_esi_lbl
label variable spouse_esi "Spouse's own employer coverage"
* One spouse was reported present but not linked. Keep that worker in Models 1-2.
replace spouse_esi = . if marst == 1 & sploc == 0
count if missing(spouse_esi)
assert r(N) == 1
tab spouse_esi, missing

* Deflate family spending net of premiums before applying the pooled cutoff.
assert !missing(moop, hipval, cpi99) & moop >= hipval
gen double medspend = (moop - hipval) * cpi99
sum medspend, detail
_pctile medspend, percentiles(99)
scalar cap99 = r(r1)
display cap99
assert abs(cap99 - 10242) < .01
gen double medspend_k_cap = min(medspend, cap99) / 1000
gen double medspend_k_cap_sq = medspend_k_cap^2
gen age_squared = age^2

* Controls. Reference categories are White, below high school and excellent health.
assert !missing(age, race, educ, health, famsize, cpsid)
assert inrange(health,1,5)
gen byte race_group = cond(race == 100, 1, cond(race == 200, 2, cond(race == 651, 3, 4)))
label define race_groups 1 "White" 2 "Black" 3 "Asian" 4 "Other or multiple races"
label values race_group race_groups
gen byte education_group = .
replace education_group = 1 if inrange(educ, 2, 72)
replace education_group = 2 if educ == 73
replace education_group = 3 if inrange(educ, 80, 110)
replace education_group = 4 if educ == 111
replace education_group = 5 if inrange(educ, 123, 125)
label define education_groups 1 "Below high school" 2 "High school" 3 "Some college or associate" 4 "Bachelor" 5 "Graduate"
label values education_group education_groups
* ASEC employer counts refer to the prior calendar year.
assert !missing(year)
gen byte covid_period = year - 1 >= 2020
label variable covid_period "Reference year 2020 onward"

assert inlist(spouse_esi, 0, 1, 2) | missing(spouse_esi)
gen byte spouse_no_plan = spouse_esi == 1 if !missing(spouse_esi)
gen byte spouse_owns_plan = spouse_esi == 2 if !missing(spouse_esi)

assert inrange(race_group, 1, 4)
gen byte black = race_group == 2
gen byte asian = race_group == 3
gen byte other_race = race_group == 4

assert inrange(education_group, 1, 5)
gen byte high_school = education_group == 2
gen byte some_college = education_group == 3
gen byte bachelor = education_group == 4
gen byte graduate = education_group == 5

assert inrange(health, 1, 5)
gen byte very_good_health = health == 2
gen byte good_health = health == 3
gen byte fair_health = health == 4
gen byte poor_health = health == 5

gen double spend_x_spouse_no_plan = medspend_k_cap * spouse_no_plan
gen double spend_x_spouse_owns_plan = medspend_k_cap * spouse_owns_plan
gen double medspend_k_cap_health_very_good = medspend_k_cap * very_good_health
gen double medspend_k_cap_health_good = medspend_k_cap * good_health
gen double medspend_k_cap_health_fair = medspend_k_cap * fair_health
gen double medspend_k_cap_health_poor = medspend_k_cap * poor_health
* Count unique households and those with multiple sampled workers.
egen long household_id = group(cpsid)
bysort household_id: gen household_size_sample = _N
egen household_tag = tag(household_id)
count if household_tag
count if household_tag & household_size_sample > 1
sort cpsidp

* Table 2. Unweighted sample statistics. Missing links affect only spouse rows.
sum jobchange medspend_k_cap medspend_k_cap_sq age age_squared famsize covid_period ///
    black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health spouse_no_plan spouse_owns_plan
tabstat jobchange medspend_k_cap medspend_k_cap_sq age age_squared famsize covid_period ///
    black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health spouse_no_plan spouse_owns_plan, ///
    statistics(n mean sd min max) save
matrix table2 = r(StatTotal)'
putexcel set "paper_output/Table2.xlsx", replace
putexcel A1 = matrix(table2), names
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

*** Tables 4A, 4B and 5. Unweighted linear probability models.
* Cluster every reported regression by household. Store Table 6 p-values
* immediately after the corresponding two-sided contrast or joint F-test.
putexcel set "paper_output/Table6.xlsx", replace
putexcel A1=("Model") B1=("Null hypothesis") C1=("p-value")

*** Table 4A. Model 1. Simple linear
reg jobchange medspend_k_cap, vce(cluster household_id)
assert e(N) == 109417
estimates save "paper_output/Model1.ster", replace
lincom medspend_k_cap
putexcel A2=(1) B2=("Spending slope = 0") C2=(r(p))
* Predicted probabilities at zero and $1,000.
lincom _cons
lincom _cons + medspend_k_cap
outreg2 using "paper_output/Table4A.doc", replace word dec(6) ctitle(Model 1) ///
    addtext(SE clustering, Household)

*** Table 4A. Model 3. Adjusted linear
reg jobchange medspend_k_cap ///
    age age_squared black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health famsize ///
    spouse_no_plan spouse_owns_plan covid_period, vce(cluster household_id)
assert e(N) == 109416
estimates save "paper_output/Model3.ster", replace
lincom medspend_k_cap
putexcel A3=(3) B3=("Spending slope = 0") C3=(r(p))
* Difference between married groups holding controls constant.
lincom spouse_owns_plan - spouse_no_plan
outreg2 using "paper_output/Table4A.doc", append word dec(6) ctitle(Model 3) ///
    addtext(SE clustering, Household)

*** Table 4B. Model 2. Simple quadratic
reg jobchange medspend_k_cap medspend_k_cap_sq, vce(cluster household_id)
assert e(N) == 109417
estimates save "paper_output/Model2.ster", replace
test medspend_k_cap medspend_k_cap_sq
putexcel A4=(2) B4=("Both spending coefficients = 0") C4=(r(p))
lincom medspend_k_cap_sq
putexcel A5=(2) B5=("Squared term = 0") C5=(r(p))
* Local slope at the pooled mean of spending.
display _b[medspend_k_cap] + 2 * _b[medspend_k_cap_sq] * cutoff
outreg2 using "paper_output/Table4B.doc", replace word dec(6) ctitle(Model 2) ///
    addtext(SE clustering, Household)

*** Table 4B. Model 4. Adjusted quadratic
reg jobchange medspend_k_cap medspend_k_cap_sq ///
    age age_squared black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health famsize ///
    spouse_no_plan spouse_owns_plan covid_period, vce(cluster household_id)
assert e(N) == 109416
estimates save "paper_output/Model4.ster", replace
test medspend_k_cap medspend_k_cap_sq
putexcel A6=(4) B6=("Both spending coefficients = 0") C6=(r(p))
lincom medspend_k_cap_sq
putexcel A7=(4) B7=("Squared term = 0") C7=(r(p))
* Local slope at the pooled mean of spending.
display _b[medspend_k_cap] + 2 * _b[medspend_k_cap_sq] * cutoff
outreg2 using "paper_output/Table4B.doc", append word dec(6) ctitle(Model 4) ///
    addtext(SE clustering, Household)

*** Table 5. Model 5. Spouse plan interactions
reg jobchange medspend_k_cap spend_x_spouse_no_plan spend_x_spouse_owns_plan ///
    age age_squared black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health famsize ///
    spouse_no_plan spouse_owns_plan covid_period, vce(cluster household_id)
assert e(N) == 109416
estimates save "paper_output/Model5.ster", replace
test spend_x_spouse_no_plan spend_x_spouse_owns_plan
putexcel A8=(5) B8=("Both spouse interactions = 0") C8=(r(p))
lincom spend_x_spouse_owns_plan - spend_x_spouse_no_plan
putexcel A9=(5) B9=("Married group slopes equal") C9=(r(p))
lincom medspend_k_cap
putexcel A10=(5) B10=("No spouse present slope = 0") C10=(r(p))
lincom medspend_k_cap + spend_x_spouse_no_plan
putexcel A11=(5) B11=("Spouse without own plan slope = 0") C11=(r(p))
lincom medspend_k_cap + spend_x_spouse_owns_plan
putexcel A12=(5) B12=("Spouse with own plan slope = 0") C12=(r(p))
outreg2 using "paper_output/Table5.doc", replace word dec(6) ctitle(Model 5) ///
    addtext(SE clustering, Household)

*** Table 5. Model 6. Health interactions
reg jobchange medspend_k_cap ///
    medspend_k_cap_health_very_good medspend_k_cap_health_good ///
    medspend_k_cap_health_fair medspend_k_cap_health_poor ///
    age age_squared black asian other_race high_school some_college bachelor graduate ///
    very_good_health good_health fair_health poor_health famsize ///
    spouse_no_plan spouse_owns_plan covid_period, vce(cluster household_id)
assert e(N) == 109416
estimates save "paper_output/Model6.ster", replace
test medspend_k_cap_health_very_good medspend_k_cap_health_good ///
    medspend_k_cap_health_fair medspend_k_cap_health_poor
putexcel A13=(6) B13=("All four health interactions = 0") C13=(r(p))
lincom medspend_k_cap_health_poor
putexcel A14=(6) B14=("Poor and excellent slopes equal") C14=(r(p))
lincom medspend_k_cap
putexcel A15=(6) B15=("Excellent slope = 0") C15=(r(p))
lincom medspend_k_cap + medspend_k_cap_health_very_good
putexcel A16=(6) B16=("Very good slope = 0") C16=(r(p))
lincom medspend_k_cap + medspend_k_cap_health_good
putexcel A17=(6) B17=("Good slope = 0") C17=(r(p))
lincom medspend_k_cap + medspend_k_cap_health_fair
putexcel A18=(6) B18=("Fair slope = 0") C18=(r(p))
lincom medspend_k_cap + medspend_k_cap_health_poor
putexcel A19=(6) B19=("Poor slope = 0") C19=(r(p))
outreg2 using "paper_output/Table5.doc", append word dec(6) ctitle(Model 6) ///
    addtext(SE clustering, Household)

log close
