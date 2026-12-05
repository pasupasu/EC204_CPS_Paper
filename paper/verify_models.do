* Validation only. Run after rebuilding Version B and paper/EC204.do.
* Compare coefficients and complete covariance matrices in model order.
version 19
clear
set obs 1
local model = 0
foreach spec in unadjusted/simple_capped unadjusted/simple_quadratic adjusted/mult_capped adjusted/mult_quadratic adjusted/mult_spouse adjusted/mult_health {
    local ++model
    estimates use "results/quantitative_cross_sectional/`spec'.ster"
    matrix B = e(b)
    matrix V = e(V)
    scalar obs = e(N)
    scalar clusters = e(N_clust)
    scalar fit = e(r2)
    estimates use "paper_output/Model`model'.ster"
    assert e(N) == obs & e(N_clust) == clusters
    assert abs(e(r2)-fit) < 1e-12
    assert mreldif(B,e(b)) < 1e-11
    assert mreldif(V,e(V)) < 1e-11
    display "Model `model' passed"
}
