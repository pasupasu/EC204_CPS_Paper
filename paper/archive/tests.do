foreach model in simple_quadratic mult_quadratic {
    estimates restore `model'
    test medspend_k_cap c.medspend_k_cap#c.medspend_k_cap
}
estimates restore mult_spouse
test spend_x_spouse_no_plan spend_x_spouse_owns_plan
lincom spend_x_spouse_owns_plan - spend_x_spouse_no_plan
estimates restore mult_health
testparm medspend_k_cap_health_*
