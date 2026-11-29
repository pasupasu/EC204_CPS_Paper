// Export coefficients, confidence intervals, and diagnostics for stored models.
// Arguments: results folder and a quoted list of model names.

args results models

*-------------------------------------------------------------------------------
* 1. Set up output files
*-------------------------------------------------------------------------------

tempname coefficients diagnostics
postfile `coefficients' str32 model str100 term double coefficient se p ci_low ci_high using "`results'/coefficients.dta", replace
postfile `diagnostics' str32 model double N clusters r_squared model_F df_residual below_zero above_one using "`results'/model_diagnostics.dta", replace

*-------------------------------------------------------------------------------
* 2. Collect coefficients and model diagnostics
*-------------------------------------------------------------------------------

foreach model of local models {
    estimates restore `model'
    matrix B = e(b)
    matrix V = e(V)
    local names : colnames B
    local j = 0
    foreach term of local names {
        local ++j
        scalar coefficient = B[1,`j']
        scalar standard_error = sqrt(V[`j',`j'])
        if standard_error > 0 {
            scalar probability = 2 * ttail(e(df_r), abs(coefficient / standard_error))
            scalar critical = invttail(e(df_r), .025)
            post `coefficients' ("`model'") ("`term'") (coefficient) (standard_error) (probability) (coefficient-critical*standard_error) (coefficient+critical*standard_error)
        }
    }

    // Count linear-model predictions outside the probability range.
    predict double check_prediction if e(sample), xb
    quietly count if check_prediction < 0 & !missing(check_prediction)
    local below = r(N)
    quietly count if check_prediction > 1 & !missing(check_prediction)
    local above = r(N)
    post `diagnostics' ("`model'") (e(N)) (e(N_clust)) (e(r2)) (e(F)) (e(df_r)) (`below') (`above')
    drop check_prediction
}
postclose `coefficients'
postclose `diagnostics'

*-------------------------------------------------------------------------------
* 3. Export CSV files
*-------------------------------------------------------------------------------

preserve
use "`results'/coefficients.dta", clear
export delimited using "`results'/coefficients.csv", replace
use "`results'/model_diagnostics.dta", clear
export delimited using "`results'/model_diagnostics.csv", replace
restore
