* Run from the EC204 project directory after the cross-sectional regressions.
args destination
local models "results/quantitative_cross_sectional"
if "`destination'" == "" local destination "`models'/ec204-outreg"
capture which outreg
if _rc ssc install outreg
use "data/sl_quantitative_clean.dta", clear
do "do_files/00_prepare_regression_controls.do"
do "do_files/prepare_cross_sectional_indicators.do"
local format "se bdec(6) starloc(1) starlevels(10 5 1) summstat(N \ r2) summdec(0 6) nodisplay"
local spend medspend_k_cap
local square c.medspend_k_cap#c.medspend_k_cap
local displayed_controls age c.age#c.age black asian other_race married high_school some_college bachelor graduate very_good_health good_health fair_health poor_health famsize dependent_coverage
local health_slopes medspend_k_cap_health_very_good medspend_k_cap_health_good medspend_k_cap_health_fair medspend_k_cap_health_poor

tempfile linear quadratic interactions
estimates use "`models'/unadjusted/simple_capped.ster"
outreg, `format' keep(`spend' _cons)
estimates use "`models'/adjusted/mult_capped.ster"
outreg using "`linear'.tex", merge `format' keep(`spend' `displayed_controls' _cons) tex fragment replace

estimates use "`models'/unadjusted/simple_quadratic.ster"
outreg, `format' keep(`spend' `square' _cons)
estimates use "`models'/adjusted/mult_quadratic.ster"
outreg using "`quadratic'.tex", merge `format' keep(`spend' `square' `displayed_controls' _cons) tex fragment replace

estimates use "`models'/adjusted/mult_dependent.ster"
outreg, `format' keep(`spend' `displayed_controls' medspend_k_cap_grpdeply _cons)
estimates use "`models'/adjusted/mult_health.ster"
outreg using "`interactions'.tex", merge `format' keep(`spend' `displayed_controls' `health_slopes' _cons) tex fragment replace

* Keep outreg's numeric cells and typeset the rows as multipage LaTeX tables.
local title1 "Table 4A: Linear Spending Models without Interaction Terms"
local title2 "Table 4B: Quadratic Spending Models without Interaction Terms"
local title3 "Table 5: Spending Models with Interaction Terms"
local leftmodels 1 2 5
local rightmodels 3 4 6
local files `""`linear'.tex" "`quadratic'.tex" "`interactions'.tex""'
tempname src dst
file open `dst' using "`destination'.tex", write replace text
local br = char(92) + char(92)
file write `dst' "\begingroup" _n "\normalfont\fontsize{10.5pt}{12pt}\selectfont\renewcommand{\arraystretch}{0.85}" _n "\setlength{\LTleft}{0pt}\setlength{\LTright}{\fill}" _n
forvalues panel = 1/3 {
    local path : word `panel' of `files'
    local first : word `panel' of `leftmodels'
    local second : word `panel' of `rightmodels'
    if `panel' > 1 file write `dst' "\clearpage" _n
    file write `dst' "\begin{longtable}{@{}p{.38\linewidth}@{\hspace{1em}}cc@{}}" _n
    foreach head in first continued {
        local suffix = cond("`head'"=="first", "", " (continued)")
        file write `dst' "\multicolumn{3}{@{}l}{\textbf{`title`panel''`suffix'}}`br'[1pt]" _n ///
            "\hline & (1) & (2)`br'" _n "VARIABLES & Model `first' & Model `second'`br'" _n "\hline\noalign{\vskip 4pt}" _n
        if "`head'" == "first" file write `dst' "\endfirsthead" _n
        else file write `dst' "\endhead" _n
    }
    file open `src' using "`path'", read text
    file read `src' line
    while r(eof) == 0 {
        local cut = strpos(`"`line'"', "&")
        if `cut' > 0 & !strpos(`"`line'"', "jobchange") {
            local term = strtrim(substr(`"`line'"',1,`cut'-1))
            local term = subinstr("`term'", "\noalign{\smallskip}", "", .)
            local term = subinstr("`term'", "\hline", "", .)
            local term = subinstr("`term'", "bn.", ".", .)
            local term = subinstr("`term'", "\#", "#", .)
            local term = strtrim("`term'")
            local cells = substr(`"`line'"',`cut',.)
            local cells = subinstr(`"`cells'"', "\begin{footnotesize}", "", .)
            local cells = subinstr(`"`cells'"', "\end{footnotesize}", "", .)
            local name "`term'"
            if "`term'" == "`square'" local name "medspend_k_cap_sq"
            if "`term'" == "c.age#c.age" local name "age_squared"
            if "`term'" == "\_cons" local name "Constant"
            if "`term'" == "N" local name "Observations"
            if strpos("`term'", "^2") local name "R-squared"
            local name = subinstr("`name'", "_", "\_", .)
            if "`name'" == "Observations" {
                local left_years = cond(`first' <= 2, "No", "Yes")
                file write `dst' "\noalign{\vskip 5pt}" _n "Year indicators & `left_years' & Yes`br'*" _n
            }
            if "`term'" != "" & !inlist("`name'", "Observations", "R-squared") local cells = substr(`"`cells'"',1,strlen(`"`cells'"')-2)+"`br'*"
            file write `dst' `"`name' `cells'"' _n
        }
        file read `src' line
    }
    file close `src'
    erase "`path'"
    file write `dst' "\hline" _n ///
        "\multicolumn{3}{r@{}}{Household-clustered standard errors in parentheses}`br'*" _n ///
        "\multicolumn{3}{r@{}}{*** \(p<0.01\), ** \(p<0.05\), * \(p<0.1\)}`br'" _n ///
        "\multicolumn{3}{r@{}}{\footnotesize Spending is in thousands of 1999 dollars, capped at the 99th percentile.}`br'" _n ///
        "\multicolumn{3}{r@{}}{\footnotesize Reference groups: White, below high school, excellent health and no dependent coverage.}`br'" _n ///
        "\multicolumn{3}{r@{}}{\footnotesize Married includes spouse present or absent. Separated respondents are in the comparison group.}`br'" _n ///
        "\end{longtable}" _n
}
file write `dst' "\endgroup" _n
file close `dst'
