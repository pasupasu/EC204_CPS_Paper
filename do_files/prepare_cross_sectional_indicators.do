* Indicators for the paper models. Run after the shared controls and spending cap.
assert inrange(marst, 1, 6) & inrange(grpdeply, 1, 2)
cap gen byte married = inlist(marst, 1, 2)
label variable married "Married, spouse present or absent"
cap gen byte dependent_coverage = grpdeply == 2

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

cap gen double medspend_k_cap_grpdeply = medspend_k_cap * dependent_coverage
cap gen double medspend_k_cap_health_very_good = medspend_k_cap * very_good_health
cap gen double medspend_k_cap_health_good = medspend_k_cap * good_health
cap gen double medspend_k_cap_health_fair = medspend_k_cap * fair_health
cap gen double medspend_k_cap_health_poor = medspend_k_cap * poor_health
