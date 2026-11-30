// Code for generating tables 2 and 3 of the paper

// Define variables of interest
local vars black asian other_race married high_school some_college bachelor graduate very_good_health good_health fair_health poor_health famsize dependent_coverage

// Check summary statistics
sum `vars'

// Export using outreg2 (for LaTeX, my preference)
outreg2 using sum_stats.tex, tex(frag) replace sum(log) keep(`vars')


