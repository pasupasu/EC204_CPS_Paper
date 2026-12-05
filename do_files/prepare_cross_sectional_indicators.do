* Indicators for the paper models. Run after the shared controls and spending cap.
* ASEC employer counts refer to the prior calendar year.
assert !missing(year)
gen byte covid_period = year - 1 >= 2020
label variable covid_period "Reference year 2020 onward"

assert inlist(spouse_esi, 0, 1, 2) | missing(spouse_esi)
gen byte spouse_no_plan = spouse_esi == 1 if !missing(spouse_esi)
gen byte spouse_owns_plan = spouse_esi == 2 if !missing(spouse_esi)

assert inrange(race_group, 1, 4)
cap gen byte black = race_group == 2
cap gen byte asian = race_group == 3
cap gen byte other_race = race_group == 4

assert inrange(education_group, 1, 5)
cap gen byte high_school = education_group == 2
cap gen byte some_college = education_group == 3
cap gen byte bachelor = education_group == 4
cap gen byte graduate = education_group == 5

assert inrange(health, 1, 5)
cap gen byte very_good_health = health == 2
cap gen byte good_health = health == 3
cap gen byte fair_health = health == 4
cap gen byte poor_health = health == 5

gen double spend_x_spouse_no_plan = medspend_k_cap * spouse_no_plan
gen double spend_x_spouse_owns_plan = medspend_k_cap * spouse_owns_plan
cap gen double medspend_k_cap_health_very_good = medspend_k_cap * very_good_health
cap gen double medspend_k_cap_health_good = medspend_k_cap * good_health
cap gen double medspend_k_cap_health_fair = medspend_k_cap * fair_health
cap gen double medspend_k_cap_health_poor = medspend_k_cap * poor_health
