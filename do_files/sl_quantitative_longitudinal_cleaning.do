// Data cleaning pipeline for the longitudinal simple linear regression with a
// quantitative regressor (medical spending). Medical spending is measured in
// year t and job change in year t+1, using the same CPS ASEC link as the
// difference-in-differences model (simple_model_cleaning.do).
//
// NOTE: The paths to the data are directory relative, cd to the
// directory first in stata, then run the do file.
//
// Input:  data/raw.dta   (IPUMS CPS ASEC, 2019-2026)
// Output: data/sl_quantitative_long_clean.dta (one row per linked man, t -> t+1)
//
// IPUMS codes used below:
//   SEX      1 = male
//   CLASSWLY 0 = NIU, 10-14 = self-employed, 20-28 = wage/salary,
//            26 = armed forces, 29 = unpaid family worker
//   NUMEMPS  0 = NIU, 1 = one, 2 = two, 3 = three or more
//   GRPOWNLY 0 = NIU, 1 = no, 2 = yes
//   MOOP     family medical out-of-pocket spending (dollars)
//   HIPVAL   family health insurance premium payments (dollars)
//   CPI99    CPI-U adjustment factor to 1999 dollars
//   ASECOVERH 0 = regular ASEC household, 1 = ASEC oversample household

clear all

log using "logs/sl_quantitative_long.log", replace

local raw   "data/raw.dta"
local clean "data/sl_quantitative_long_clean.dta"

tempfile year_t1

*-------------------------------------------------------------------------------
* 1. Year t+1 records: outcome side of the link
*---	----------------------------------------------------------------------------
use cpsidv year asecoverh age sex race numemps using "`raw'", clear

// Any record with a valid person identifier can be the second ASEC of a link
keep if cpsidv != 0

// Shift year back so it lines up with the year t record
replace year = year - 1

rename (asecoverh age sex race numemps) =_t1
save `year_t1'

*-------------------------------------------------------------------------------
* 2. Restrict the year t sample
*-------------------------------------------------------------------------------
use "`raw'", clear

// Men
keep if sex == 1

// Aged 26-64
keep if inrange(age, 26, 64)

// Wage & salary workers last year (not self-employed, not armed forces).
keep if inrange(classwly, 20, 28) & classwly != 26

// Exactly one employer last year (same baseline as the linked DiD model)
keep if numemps == 1

// Policyholders of their own employer coverage
keep if grpownly == 2

// Valid person identifier
keep if cpsidv != 0

*-------------------------------------------------------------------------------
* 3. Create x in year t
*-------------------------------------------------------------------------------
// Ensure that MOOP includes premiums (measured by HIPVAL)
count if moop < hipval
assert r(N) == 0

// Medical spending net of premiums, in constant 1999 dollars
gen double medspend = (moop - hipval) * cpi99
label variable medspend "Family non-premium medical OOP spending, year t (1999 $)"

*-------------------------------------------------------------------------------
* 4. Link to year t+1
*-------------------------------------------------------------------------------
// CPSIDV is the IPUMS validated identifier: CPSIDP plus a check digit that
// changes when sex, race or age are inconsistent across survey months
merge 1:1 cpsidv year using `year_t1', keep(match) nogenerate

// CPSIDV already enforces matching sex and race
assert sex_t1 == sex & race_t1 == race

// CPSIDV allows some implausible age changes, so require a rise of 0-2 years
keep if inrange(age_t1 - age, 0, 2)

// Final checks: oversample status is a household trait, so it must match,
// and each man appears in only one link
assert asecoverh_t1 == asecoverh
isid cpsidv
tab asecoverh

*-------------------------------------------------------------------------------
* 5. Create y from year t+1
*-------------------------------------------------------------------------------
// JobChange: 1 if two or more employers, 0 if exactly one
gen byte jobchange = .
replace jobchange = 1 if numemps_t1 >= 2 & numemps_t1 < .
replace jobchange = 0 if numemps_t1 == 1
label variable jobchange "Two or more employers in year t+1"

// Men with no employer in year t+1 (NUMEMPS NIU) have no defined outcome
drop if missing(jobchange)

*-------------------------------------------------------------------------------
* 6. Final versions of x (built on the linked analysis sample)
*-------------------------------------------------------------------------------
// Check the distribution and zeroes for skewness
summarize medspend, detail
count if medspend == 0
tabstat medspend, statistics(p90 p95 p99 max) by(year)

// Cap at the 99th percentile of the linked sample
_pctile medspend, percentiles(99)
local cap = r(r1)
display "99th percentile cap: " %9.2f `cap'
count if medspend > `cap'

gen double medspend_cap = min(medspend, `cap')
label variable medspend_cap "Medical spending, capped at p99 (1999 $)"

// Version 1.a: thousands of dollars, uncapped
gen double medspend_k = medspend / 1000
label variable medspend_k "Medical spending (thousands of 1999 $)"

// Version 1.b: thousands of dollars, capped
gen double medspend_k_cap = medspend_cap / 1000
label variable medspend_k_cap "Medical spending, capped at p99 (thousands of 1999 $)"

// Version 2: log of one plus spending, from the uncapped dollars
gen double ln_medspend = ln(1 + medspend)
label variable ln_medspend "Log of one plus medical spending (1999 $)"

// Version 3: quadratic model
gen double medspend_k_cap_sq = medspend_k_cap * medspend_k_cap
label variable medspend_k_cap_sq "Medical spending capped squared"

// Version 4: cubic model
gen double medspend_k_cap_cb = medspend_k_cap_sq * medspend_k_cap
label variable medspend_k_cap_cb "Medical spending capped cubed"

// Scan results
tab year jobchange
summarize medspend_k medspend_k_cap ln_medspend, detail
tabstat medspend_k medspend_k_cap ln_medspend, statistics(n mean sd) by(jobchange)

// Convert existing variables to ideal types before storing
compress
save "`clean'", replace

log close
