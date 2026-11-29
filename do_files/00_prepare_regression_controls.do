// Construct the shared controls for the spending and insurance regressions.
// Run after loading the cleaned analysis sample.

*-------------------------------------------------------------------------------
* 1. Restrict the sample and check control inputs
*-------------------------------------------------------------------------------

drop if occly == 9840 | indly == 9890
assert !missing(age, race, marst, educ, health, famsize, incwage, cpi99, region, occly, indly, classwly, firmsize, year, cpsid)
assert inrange(health, 1, 5)
assert incwage >= 0 & incwage < 99999997

*-------------------------------------------------------------------------------
* 2. Create earnings and demographic controls
*-------------------------------------------------------------------------------

gen double ln_real_earnings = ln(1 + incwage * cpi99)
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

*-------------------------------------------------------------------------------
* 3. Create occupation and industry controls
*-------------------------------------------------------------------------------

// Broad code ranges cover both the 2019 and 2020+ classifications.
gen byte occupation_group = .
replace occupation_group = 1 if inrange(occly, 10, 3550)
replace occupation_group = 2 if inrange(occly, 3600, 4655)
replace occupation_group = 3 if inrange(occly, 4700, 4965)
replace occupation_group = 4 if inrange(occly, 5000, 5940)
replace occupation_group = 5 if inrange(occly, 6000, 6130)
replace occupation_group = 6 if inrange(occly, 6200, 6950)
replace occupation_group = 7 if inrange(occly, 7000, 7640)
replace occupation_group = 8 if inrange(occly, 7700, 8990)
replace occupation_group = 9 if inrange(occly, 9000, 9760)
label define occupation_group_labels 1 "Management and professional" 2 "Service" 3 "Sales" 4 "Office support" 5 "Farming fishing forestry" 6 "Construction extraction" 7 "Installation maintenance repair" 8 "Production" 9 "Transportation material moving"
label values occupation_group occupation_group_labels

gen byte industry_group = .
replace industry_group = 1 if inrange(indly, 170, 290)
replace industry_group = 2 if inrange(indly, 370, 490)
replace industry_group = 3 if inrange(indly, 570, 690)
replace industry_group = 4 if inrange(indly, 770, 770)
replace industry_group = 5 if inrange(indly, 1070, 3990)
replace industry_group = 6 if inrange(indly, 4070, 4590)
replace industry_group = 7 if inrange(indly, 4670, 5791)
replace industry_group = 8 if inrange(indly, 6070, 6390)
replace industry_group = 9 if inrange(indly, 6470, 6781)
replace industry_group = 10 if inrange(indly, 6870, 7190)
replace industry_group = 11 if inrange(indly, 7270, 7790)
replace industry_group = 12 if inrange(indly, 7860, 7890)
replace industry_group = 13 if inrange(indly, 7970, 8470)
replace industry_group = 14 if inrange(indly, 8560, 8690)
replace industry_group = 15 if inrange(indly, 8770, 9290)
replace industry_group = 16 if inrange(indly, 9370, 9590)
label define industry_group_labels 1 "Agriculture forestry fishing" 2 "Mining" 3 "Utilities" 4 "Construction" 5 "Manufacturing" 6 "Wholesale" 7 "Retail" 8 "Transportation warehousing" 9 "Information" 10 "Finance insurance real estate" 11 "Professional business services" 12 "Education" 13 "Health social assistance" 14 "Arts accommodation food" 15 "Other services" 16 "Public administration"
label values industry_group industry_group_labels

*-------------------------------------------------------------------------------
* 4. Check the constructed controls
*-------------------------------------------------------------------------------

assert !missing(race_group, education_group, occupation_group, industry_group, ln_real_earnings)
