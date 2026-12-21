# Pairwise expected values for three-arm fixed-effects ANOVA bioequivalence
# assessments and direct be_extract_param() calls (default comparison = "pairwise").
# Each row in assess and param equals the direct two-arm-only call on R + Tk
# (verified in test-bioequivalence-assess.R); GMR, CI, and model_df also
# match the pairwise ratio, CI, and df of three-arm designs in
# be-anova-baseline.R.
list(parallel_3arm = list(assess = structure(list(endpoint = c("auclast", 
"auclast"), test = c("T1", "T2"), n = c(40L, 40L), design = c("parallel", 
"parallel"), units = c("h*ng/mL", "h*ng/mL"), gm_reference = c(92.980305604946622, 
92.980305604946793), gm_reference_lower = c(83.037319691834625, 
81.590407767493275), gm_reference_upper = c(104.11387629650814, 
105.96021599776486), gm_test = c(108.84863363743068, 98.978936761266056
), gm_test_lower = c(97.208744696681876, 86.854218839166506), 
    gm_test_upper = c(121.88229651256907, 112.79624701400078), 
    gmr_percent = c(117.06633241226932, 106.45150724907934), 
    ci_lower = c(99.762924126796506, 88.489666209307103), ci_upper = c(137.37093518872587, 
    128.05928512372367), cvwr_percent = c(NA_real_, NA_real_), 
    cvwt_percent = c(NA_real_, NA_real_), swr = c(NA_real_, NA_real_
    ), rule = c("ABE", "ABE"), limit_lower = c(80, 80), limit_upper = c(125, 
    125), criterion = c(NA_real_, NA_real_), regulator = c("ABE", 
    "ABE"), model_type = c("anova", "anova"), comparison = c("pairwise", 
    "pairwise"), pass = c(FALSE, FALSE)), row.names = 1:2, class = "data.frame", caption = "ABE bioequivalence assessment (90% CI). Geometric means and the geometric mean ratio are least-squares means from a fixed-effects ANOVA; the 90% CI comes from exponentiated least-squares-mean differences (emmeans). Bioequivalence requires the confidence interval within 80.00-125.00%. Source: ICH M13A (2024), section 2.2.4. Each test-versus-reference comparison was fit on the data of those two arms only, excluding other treatment arms (ICH M13A section 2.2.3)."), 
    caption = "ABE bioequivalence assessment (90% CI). Geometric means and the geometric mean ratio are least-squares means from a fixed-effects ANOVA; the 90% CI comes from exponentiated least-squares-mean differences (emmeans). Bioequivalence requires the confidence interval within 80.00-125.00%. Source: ICH M13A (2024), section 2.2.4. Each test-versus-reference comparison was fit on the data of those two arms only, excluding other treatment arms (ICH M13A section 2.2.3).", 
    param = structure(list(test = c("T1", "T2"), n = c(40L, 40L
    ), units = c("h*ng/mL", "h*ng/mL"), gm_reference = c(92.980305604946622, 
    92.980305604946793), gm_reference_lower = c(83.037319691834625, 
    81.590407767493275), gm_reference_upper = c(104.11387629650814, 
    105.96021599776486), gm_test = c(108.84863363743068, 98.978936761266056
    ), gm_test_lower = c(97.208744696681876, 86.854218839166506
    ), gm_test_upper = c(121.88229651256907, 112.79624701400078
    ), model_gmr_percent = c(117.06633241226932, 106.45150724907934
    ), model_ci_lower = c(99.762924126796506, 88.489666209307103
    ), model_ci_upper = c(137.37093518872587, 128.05928512372367
    ), model_df = c(38L, 38L), model_error = c(NA_character_, 
    NA_character_), isc_pe_log = c(NA_real_, NA_real_), isc_se = c(NA_real_, 
    NA_real_), isc_df = c(NA_real_, NA_real_), isc_gmr_percent = c(NA_real_, 
    NA_real_), isc_ci_lower = c(NA_real_, NA_real_), isc_ci_upper = c(NA_real_, 
    NA_real_), isc_n = c(0L, 0L), swr = c(NA_real_, NA_real_), 
        swt = c(NA_real_, NA_real_), cvwr_percent = c(NA_real_, 
        NA_real_), cvwt_percent = c(NA_real_, NA_real_), df_wr = c(NA_real_, 
        NA_real_), df_wt = c(NA_real_, NA_real_), isc_swr = c(NA_real_, 
        NA_real_), isc_swt = c(NA_real_, NA_real_), isc_cvwr_percent = c(NA_real_, 
        NA_real_), isc_cvwt_percent = c(NA_real_, NA_real_), 
        isc_df_wr = c(NA_real_, NA_real_), isc_df_wt = c(NA_real_, 
        NA_real_), sw_ratio = c(NA_real_, NA_real_), sw_ratio_ci_upper = c(NA_real_, 
        NA_real_), isc_sw_ratio = c(NA_real_, NA_real_), isc_sw_ratio_ci_upper = c(NA_real_, 
        NA_real_)), row.names = c(NA, -2L), class = "data.frame")), 
    parallel_3arm_cov = list(assess = structure(list(endpoint = c("auclast", 
    "auclast"), test = c("T1", "T2"), n = c(40L, 40L), design = c("parallel", 
    "parallel"), units = c("h*ng/mL", "h*ng/mL"), gm_reference = c(92.370377530965598, 
    97.091747271061834), gm_reference_lower = c(83.047504695218706, 
    85.978766597548727), gm_reference_upper = c(102.73983157623209, 
    109.6411097901991), gm_test = c(109.56736879089171, 94.787580275200085
    ), gm_test_lower = c(98.508816541904409, 83.938331216507663
    ), gm_test_upper = c(121.86734878347148, 107.03912317785674
    ), gmr_percent = c(118.6174309552444, 97.626814780221309), 
        ci_lower = c(102.0339330621762, 81.922716575891329), 
        ci_upper = c(137.89623220589084, 116.34129533903265), 
        cvwr_percent = c(NA_real_, NA_real_), cvwt_percent = c(NA_real_, 
        NA_real_), swr = c(NA_real_, NA_real_), rule = c("ABE", 
        "ABE"), limit_lower = c(80, 80), limit_upper = c(125, 
        125), criterion = c(NA_real_, NA_real_), regulator = c("ABE", 
        "ABE"), model_type = c("anova", "anova"), comparison = c("pairwise", 
        "pairwise"), pass = c(FALSE, TRUE)), row.names = 1:2, class = "data.frame", caption = "ABE bioequivalence assessment (90% CI). Geometric means and the geometric mean ratio are least-squares means from a fixed-effects ANOVA; the 90% CI comes from exponentiated least-squares-mean differences (emmeans). Bioequivalence requires the confidence interval within 80.00-125.00%. Source: ICH M13A (2024), section 2.2.4. The model includes WT as additive covariate(s); least-squares means are at the mean of numeric covariates and averaged over the levels of factor covariates. Each test-versus-reference comparison was fit on the data of those two arms only, excluding other treatment arms (ICH M13A section 2.2.3)."), 
        caption = "ABE bioequivalence assessment (90% CI). Geometric means and the geometric mean ratio are least-squares means from a fixed-effects ANOVA; the 90% CI comes from exponentiated least-squares-mean differences (emmeans). Bioequivalence requires the confidence interval within 80.00-125.00%. Source: ICH M13A (2024), section 2.2.4. The model includes WT as additive covariate(s); least-squares means are at the mean of numeric covariates and averaged over the levels of factor covariates. Each test-versus-reference comparison was fit on the data of those two arms only, excluding other treatment arms (ICH M13A section 2.2.3).", 
        param = structure(list(test = c("T1", "T2"), n = c(40L, 
        40L), units = c("h*ng/mL", "h*ng/mL"), gm_reference = c(92.370377530965598, 
        97.091747271061834), gm_reference_lower = c(83.047504695218706, 
        85.978766597548727), gm_reference_upper = c(102.73983157623209, 
        109.6411097901991), gm_test = c(109.56736879089171, 94.787580275200085
        ), gm_test_lower = c(98.508816541904409, 83.938331216507663
        ), gm_test_upper = c(121.86734878347148, 107.03912317785674
        ), model_gmr_percent = c(118.6174309552444, 97.626814780221309
        ), model_ci_lower = c(102.0339330621762, 81.922716575891329
        ), model_ci_upper = c(137.89623220589084, 116.34129533903265
        ), model_df = c(37L, 37L), model_error = c(NA_character_, 
        NA_character_), isc_pe_log = c(NA_real_, NA_real_), isc_se = c(NA_real_, 
        NA_real_), isc_df = c(NA_real_, NA_real_), isc_gmr_percent = c(NA_real_, 
        NA_real_), isc_ci_lower = c(NA_real_, NA_real_), isc_ci_upper = c(NA_real_, 
        NA_real_), isc_n = c(0L, 0L), swr = c(NA_real_, NA_real_
        ), swt = c(NA_real_, NA_real_), cvwr_percent = c(NA_real_, 
        NA_real_), cvwt_percent = c(NA_real_, NA_real_), df_wr = c(NA_real_, 
        NA_real_), df_wt = c(NA_real_, NA_real_), isc_swr = c(NA_real_, 
        NA_real_), isc_swt = c(NA_real_, NA_real_), isc_cvwr_percent = c(NA_real_, 
        NA_real_), isc_cvwt_percent = c(NA_real_, NA_real_), 
            isc_df_wr = c(NA_real_, NA_real_), isc_df_wt = c(NA_real_, 
            NA_real_), sw_ratio = c(NA_real_, NA_real_), sw_ratio_ci_upper = c(NA_real_, 
            NA_real_), isc_sw_ratio = c(NA_real_, NA_real_), 
            isc_sw_ratio_ci_upper = c(NA_real_, NA_real_)), row.names = c(NA, 
        -2L), class = "data.frame")), williams_3arm = list(assess = structure(list(
        endpoint = c("auclast", "auclast"), test = c("T1", "T2"
        ), n = c(18L, 18L), design = c("other", "other"), units = c("h*ng/mL", 
        "h*ng/mL"), gm_reference = c(94.15728999277907, 94.157289992779312
        ), gm_reference_lower = c(78.281889081739024, 81.434351576654564
        ), gm_reference_upper = c(113.25218850463827, 108.86800333197363
        ), gm_test = c(94.058467959568119, 92.20063225365746), 
        gm_test_lower = c(78.199728949043887, 79.742085855615755
        ), gm_test_upper = c(113.13332557285382, 106.60564614984308
        ), gmr_percent = c(99.89504579707156, 97.921926449590842
        ), ci_lower = c(81.400420499723197, 86.593683652666698
        ), ci_upper = c(122.59175214989162, 110.73213743926213
        ), cvwr_percent = c(NA_real_, NA_real_), cvwt_percent = c(NA_real_, 
        NA_real_), swr = c(NA_real_, NA_real_), rule = c("ABE", 
        "ABE"), limit_lower = c(80, 80), limit_upper = c(125, 
        125), criterion = c(NA_real_, NA_real_), regulator = c("ABE", 
        "ABE"), model_type = c("anova", "anova"), comparison = c("pairwise", 
        "pairwise"), pass = c(TRUE, TRUE)), row.names = 1:2, class = "data.frame", caption = "ABE bioequivalence assessment (90% CI). Geometric means (with 90% CI) are least-squares means from a mixed-effects model (lmerTest::lmer, Satterthwaite degrees of freedom); the geometric mean ratio and its 90% CI come from a fixed-effects ANOVA (so gm_test / gm_reference equals gmr_percent / 100 only for complete balanced data). Bioequivalence requires the confidence interval within 80.00-125.00%. Source: ICH M13A (2024), section 2.2.4. Each test-versus-reference comparison was fit on the data of those two arms only, excluding other treatment arms (ICH M13A section 2.2.3)."), 
        caption = "ABE bioequivalence assessment (90% CI). Geometric means (with 90% CI) are least-squares means from a mixed-effects model (lmerTest::lmer, Satterthwaite degrees of freedom); the geometric mean ratio and its 90% CI come from a fixed-effects ANOVA (so gm_test / gm_reference equals gmr_percent / 100 only for complete balanced data). Bioequivalence requires the confidence interval within 80.00-125.00%. Source: ICH M13A (2024), section 2.2.4. Each test-versus-reference comparison was fit on the data of those two arms only, excluding other treatment arms (ICH M13A section 2.2.3).", 
        param = structure(list(test = c("T1", "T2"), n = c(18L, 
        18L), units = c("h*ng/mL", "h*ng/mL"), gm_reference = c(94.15728999277907, 
        94.157289992779312), gm_reference_lower = c(78.281889081739024, 
        81.434351576654564), gm_reference_upper = c(113.25218850463827, 
        108.86800333197363), gm_test = c(94.058467959568119, 
        92.20063225365746), gm_test_lower = c(78.199728949043887, 
        79.742085855615755), gm_test_upper = c(113.13332557285382, 
        106.60564614984308), model_gmr_percent = c(99.89504579707156, 
        97.921926449590842), model_ci_lower = c(81.400420499723197, 
        86.593683652666698), model_ci_upper = c(122.59175214989162, 
        110.73213743926213), model_df = c(15L, 15L), model_error = c(NA_character_, 
        NA_character_), isc_pe_log = c(-0.0010500931841942857, 
        -0.02099969370854371), isc_se = c(0.12454656480356723, 
        0.074374497453170027), isc_df = c(12L, 12L), isc_gmr_percent = c(99.895045797071518, 
        97.921926449590828), isc_ci_lower = c(80.009253781701389, 
        85.765236124174962), isc_ci_upper = c(124.72332515468705, 
        111.80175223579045), isc_n = c(18L, 18L), swr = c(NA_real_, 
        NA_real_), swt = c(NA_real_, NA_real_), cvwr_percent = c(NA_real_, 
        NA_real_), cvwt_percent = c(NA_real_, NA_real_), df_wr = c(NA_real_, 
        NA_real_), df_wt = c(NA_real_, NA_real_), isc_swr = c(NA_real_, 
        NA_real_), isc_swt = c(NA_real_, NA_real_), isc_cvwr_percent = c(NA_real_, 
        NA_real_), isc_cvwt_percent = c(NA_real_, NA_real_), 
            isc_df_wr = c(NA_real_, NA_real_), isc_df_wt = c(NA_real_, 
            NA_real_), sw_ratio = c(NA_real_, NA_real_), sw_ratio_ci_upper = c(NA_real_, 
            NA_real_), isc_sw_ratio = c(NA_real_, NA_real_), 
            isc_sw_ratio_ci_upper = c(NA_real_, NA_real_)), row.names = c(NA, 
        -2L), class = "data.frame")))
