// Data cleaning pipeline for the simple linear regression and the
// difference-in-differences (own ESI x wife's ESI) job lock test
//
// NOTE: The paths to the data are directory relative, cd to the
// directory first in stata, then run the do file.
//
// Input:  data/raw.dta  (IPUMS CPS ASEC, 2019-2026)
// Output: data/simple_linear_data_clean.dta   (one row per linked man, year t -> t+1)
//
// IPUMS codes used below:
//   SEX      1 = male
//   MARST    1 = married, spouse present
//   GRPOWNLY 0 = NIU, 1 = no, 2 = yes
//   GRPOWNLY_SP  GRPOWNLY of the spouse (IPUMS attached characteristic),
//            missing if no spouse in the household
//   GRPDEPLY 1 = no, 2 = yes, 9 = NIU
//   NUMEMPS  0 = NIU, 1 = one, 2 = two, 3 = three or more
//   ASECOVERH 0 = regular ASEC household, 1 = ASEC oversample household

clear all

log using "logs/simple_linear.log", replace

local raw   "data/raw.dta"
local clean "data/simple_linear_data_clean.dta"

tempfile year_t1

*-------------------------------------------------------------------------------
* Year t+1 records: outcome side of the link
*-------------------------------------------------------------------------------
use cpsidv year asecoverh age sex race numemps using "`raw'", clear

// Any record with a valid person identifier can be the second ASEC of a link
keep if cpsidv != 0

// Shift year back so it lines up with the year t record
replace year = year - 1

rename (asecoverh age sex race numemps) =_t1
save `year_t1'

*-------------------------------------------------------------------------------
* 2. Create x in year t
*-------------------------------------------------------------------------------
use "`raw'", clear

// OwnESI: 1 if GRPOWNLY is yes, 0 if no or not in universe
gen byte ownesi = (grpownly == 2)
label variable ownesi "Own employer-sponsored insurance (year t)"

// SpouseESI: 1 if the wife is policyholder of her own employer plan, so the
// man could join her plan if he left his job. Missing if no spouse attached.
gen byte spouse_esi = (grpownly_sp == 2) if !missing(grpownly_sp)
label variable spouse_esi "Wife has own employer-sponsored insurance (year t)"

*-------------------------------------------------------------------------------
* 3. Restrict the year t sample
*-------------------------------------------------------------------------------
// Men
keep if sex == 1

// Married with spouse present in the household, and spouse's coverage known
keep if marst == 1
drop if missing(spouse_esi)

// Aged 25-54
keep if inrange(age, 25, 54)

// Wage & salary workers last year (not self-employed, not armed forces).
keep if inrange(classwly, 20, 28) & classwly != 26

// Exactly one employer last year
keep if numemps == 1

// Valid person identifier
keep if cpsidv != 0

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

// Scan results
tab year jobchange
tab ownesi jobchange, row

// Job change rates and cell sizes for the 2x2 difference-in-differences
table ownesi spouse_esi, statistic(mean jobchange) statistic(frequency)

// Convert existing variables to ideal types before storing
compress
save "`clean'", replace

log close
