# Bioequivalence pipeline: be_dataset validation and the average-BE end-to-end
# path (be_fit_models/be_assess).  Regulatory reference-scaling pins live in
# test-bioequivalence-assess.R.

# Deterministic 2x2 crossover long data (ABE only, reference not replicated).
make_be_df <- function(nsub = 24, seed = 123, test_effect = 0, endpoint = "auclast") {
  set.seed(seed)
  sequence <- rep(c("RT", "TR"), length.out = nsub)
  subj_effect <- stats::rnorm(nsub, sd = 0.3)
  do.call(rbind, lapply(seq_len(nsub), function(i) {
    forms <- if (sequence[i] == "RT") c("R", "T") else c("T", "R")
    mu <- log(100) + subj_effect[i] + ifelse(forms == "T", test_effect, 0)
    data.frame(
      subject = i, sequence = sequence[i], period = c(1, 2), form = forms,
      PPTESTCD = endpoint, PPORRES = exp(mu + stats::rnorm(2, sd = 0.1)),
      PPORRESU = if (endpoint == "cmax") "ng/mL" else "h*ng/mL"
    )
  }))
}

# Simulate crossover concentration-time data for a full-pipeline integration test
simulate_be_conc <- function(nsub = 8, seed = 42) {
  set.seed(seed)
  times <- c(0, 0.5, 1, 1.5, 2, 4, 6, 8, 12, 24)
  sequence <- rep(c("RT", "TR"), length.out = nsub)
  subj_cl <- stats::rnorm(nsub, mean = log(5), sd = 0.25)
  dose <- 100
  v <- 50
  ka <- 1.0
  rows <- list()
  for (i in seq_len(nsub)) {
    forms <- if (sequence[i] == "RT") c("R", "T") else c("T", "R")
    for (p in 1:2) {
      form <- forms[p]
      cl <- exp(subj_cl[i] + ifelse(form == "T", -0.05, 0) + stats::rnorm(1, sd = 0.05))
      ke <- cl / v
      conc <- (dose * ka / (v * (ka - ke))) * (exp(-ke * times) - exp(-ka * times))
      conc <- conc * exp(stats::rnorm(length(times), sd = 0.05))
      conc[times == 0] <- 0
      rows[[length(rows) + 1]] <-
        data.frame(
          subject = i, sequence = sequence[i], period = p, form = form,
          time = times, conc = conc
        )
    }
  }
  do.call(rbind, rows)
}

# be_dataset validation (no modeling packages required) ----------------------

test_that("be_dataset rejects non-data input", {
  expect_error(
    be_dataset(1:10, reference_col = "form", reference_value = "R"),
    "must be a PKNCAresults object or a data.frame"
  )
})

test_that("be_dataset requires a PPTESTCD column", {
  d <- data.frame(form = c("R", "T"), PPORRES = c(1, 2))
  expect_error(be_dataset(d, reference_col = "form", reference_value = "R"), "PPTESTCD")
})

test_that("be_dataset requires reference_col to be a column", {
  expect_error(
    be_dataset(make_be_df(), reference_col = "not_a_col", reference_value = "R"),
    "not_a_col"
  )
})

test_that("be_dataset errors when reference_value is absent", {
  expect_error(
    be_dataset(make_be_df(), reference_col = "form", reference_value = "Z"),
    'Reference value, "Z", not found'
  )
})

test_that("be_dataset needs a result column", {
  d <- make_be_df()
  d$PPORRES <- NULL
  expect_error(
    be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    "PPORRES.*PPSTRES"
  )
})

test_that("be_dataset errors when the subject column cannot be found", {
  d <- make_be_df()
  names(d)[names(d) == "subject"] <- "patient"
  expect_error(
    be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    "Could not determine the subject column"
  )
})

test_that("be_dataset standardizes columns and relevels the reference first", {
  ds <- be_dataset(make_be_df(), reference_col = "form", reference_value = "R", endpoints = "auclast")
  expect_s3_class(ds, "be_dataset")
  expect_identical(levels(ds$data$.trt)[1], "R")
  expect_identical(ds$reference_value, "R")
  expect_identical(ds$test_levels, "T")
  expect_identical(ds$endpoints, "auclast")
  expect_true(all(c(".subject", ".period", ".trt", ".logval") %in% names(ds$data)))
})

test_that("be_dataset prefers PPSTRES over PPORRES", {
  d <- make_be_df()
  d$PPSTRES <- d$PPORRES
  ds <- be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast")
  expect_identical(ds$columns$value, "PPSTRES")
})

test_that("be_dataset stops when a design column is missing in an analyzed row", {
  for (col in c("subject", "sequence", "period", "form")) {
    d <- make_be_df()
    d[[col]][3] <- NA
    expect_error(
      be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast"),
      regexp = paste0("Design column\\(s\\) ", col, " have missing values"),
      class = "pknca_error_be_design_missing"
    )
  }
  # A row without a value is not analyzed, so its design columns may be missing.
  d <- make_be_df()
  d$PPORRES[3] <- NA
  d$sequence[3] <- NA
  ds <- be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast")
  expect_equal(nrow(ds$data), nrow(d) - 1)
  # Without a sequence column there is no sequence to check.
  d <- make_be_df()
  d$sequence <- NULL
  ds <- be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast")
  expect_true(all(is.na(ds$data$.sequence)))
  # Rows of an endpoint that was not requested are not analyzed.
  d <- rbind(make_be_df(), make_be_df(endpoint = "cmax"))
  d$period[d$PPTESTCD == "cmax"][1] <- NA
  ds <- be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast")
  expect_identical(ds$endpoints, "auclast")
  expect_error(
    be_dataset(d, reference_col = "form", reference_value = "R", endpoints = c("auclast", "cmax")),
    class = "pknca_error_be_design_missing"
  )
})

test_that("be_dataset checks only the subject and treatment for a parallel design", {
  d <- generate_be_parallel()
  d$period <- NA
  d$sequence <- NA
  ds <- be_dataset(d, reference_col = "treatment", reference_value = "R", endpoints = "auclast", sequence = "sequence")
  expect_equal(nrow(ds$data), nrow(d))
  d$treatment[2] <- NA
  expect_error(
    be_dataset(d, reference_col = "treatment", reference_value = "R", endpoints = "auclast"),
    regexp = "Design column\\(s\\) treatment have missing values",
    class = "pknca_error_be_design_missing"
  )
})

test_that("be_dataset needs no period column when each subject has one row per endpoint", {
  d <- generate_be_parallel(effect = c(R = 0, T = log(1.10)), sd = c(R = 0.20, T = 0.30))
  d_no_period <- d
  d_no_period$period <- NULL
  d_no_period <- rbind(d_no_period, transform(d_no_period, PPTESTCD = "cmax"))
  ds <- be_dataset(d_no_period, reference_col = "treatment", reference_value = "R", endpoints = c("auclast", "cmax"))
  expect_identical(ds$columns$period, ".period")
  expect_identical(levels(ds$data$.period), "1")
  expect_equal(nrow(ds$data), 2 * nrow(d))
  expect_identical(.be_design_dataset(ds)$design, "parallel")
  expect_identical(.be_design_dataset(ds)$n_periods, 1L)
  # A single-period parallel study gives the same assessment with or without its
  # period column.
  skip_if_not_installed("emmeans")
  d_no_period <- d[names(d) != "period"]
  expect_equal(
    be_assess(d_no_period, "treatment", "R", "auclast"),
    be_assess(d, "treatment", "R", "auclast")
  )
  expect_equal(
    be_assess(d_no_period, "treatment", "R", "auclast", model_type = "gls"),
    be_assess(d, "treatment", "R", "auclast", model_type = "gls")
  )
})

test_that("be_dataset needs a period column when a subject has several rows of an endpoint", {
  d <- make_be_df()
  d$period <- NULL
  expect_error(
    be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    regexp = "Could not determine the period column; supply it explicitly (tried: period, Period, PERIOD, PER, per).",
    fixed = TRUE,
    class = "pknca_error_be_period_column_not_found"
  )
  # Repeated rows of an endpoint that was not requested do not need a period.
  d_par <- generate_be_parallel()
  d_par$period <- NULL
  d_cmax <- transform(d_par, PPTESTCD = "cmax")
  ds <- be_dataset(rbind(d_par, d_cmax, d_cmax), reference_col = "treatment", reference_value = "R", endpoints = "auclast")
  expect_identical(ds$columns$period, ".period")
  # A second row of a requested endpoint needs a period even when its value is
  # missing, since the row still shows a repeated administration.
  d_na <- d_par[1, ]
  d_na$PPORRES <- NA
  expect_error(
    be_dataset(rbind(d_par, d_na), reference_col = "treatment", reference_value = "R", endpoints = "auclast"),
    class = "pknca_error_be_period_column_not_found"
  )
  # A `.period` column of the data is replaced, as are the other standardized
  # columns.
  d_par$.period <- "A"
  ds <- be_dataset(d_par, reference_col = "treatment", reference_value = "R", endpoints = "auclast")
  expect_identical(levels(ds$data$.period), "1")
})

test_that("a comparison with one subject is an error before any model is fit", {
  d <- make_be_df()
  d_one <- d[d$subject == 1, ]
  for (model_type in list(NULL, "lmer", "nlme", "anova", "isc")) {
    expect_error(
      be_assess(d_one, reference_col = "form", reference_value = "R", endpoints = "auclast", model_type = model_type),
      regexp = "Endpoint auclast has 1 subject(s); the bioequivalence comparison needs at least 2.",
      fixed = TRUE,
      class = "pknca_error_be_too_few_subjects"
    )
  }
  expect_error(
    be_fit_models(d_one, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    regexp = "Endpoint auclast has 1 subject(s); the bioequivalence comparison needs at least 2.",
    fixed = TRUE,
    class = "pknca_error_be_not_estimable"
  )
  # The exported single-endpoint fitter checks too, for every model type.
  ds_ep <- be_dataset(d_one, reference_col = "form", reference_value = "R", endpoints = "auclast")$data
  for (model_type in c("lmer", "nlme", "anova", "isc", "gls")) {
    expect_error(
      be_fit_model_single(ds_ep, model_type = model_type),
      regexp = "Endpoint auclast has 1 subject(s); the bioequivalence comparison needs at least 2.",
      fixed = TRUE,
      class = "pknca_error_be_too_few_subjects"
    )
  }
})

test_that("an endpoint with values for only one treatment is an error before any model is fit", {
  d <- generate_be_parallel(effect = c(R = 0, T = log(1.10)), sd = c(R = 0.20, T = 0.30))
  d_cmax <- transform(d[d$treatment == "R", ], PPTESTCD = "cmax")
  expect_error(
    be_assess(rbind(d, d_cmax), "treatment", "R", c("auclast", "cmax")),
    regexp = "Endpoint cmax has values only for R; the bioequivalence comparison needs the reference (R) and a test formulation.",
    fixed = TRUE,
    class = "pknca_error_be_single_treatment"
  )
  d_cmax <- transform(d[d$treatment == "T", ], PPTESTCD = "cmax")
  expect_error(
    be_assess(rbind(d, d_cmax), "treatment", "R", c("auclast", "cmax")),
    regexp = "Endpoint cmax has values only for T; the bioequivalence comparison needs the reference (R) and a test formulation.",
    fixed = TRUE,
    class = "pknca_error_be_not_estimable"
  )
})

test_that("a mixed model that lme4 cannot fit is a comparison that cannot be estimated", {
  skip_if_not_installed("lme4")
  skip_if_not_installed("lmerTest")
  # A crossover with an infinite response causes lme4::lmer() to fail.
  d_inf <- make_be_df()
  d_inf$PPORRES[1L] <- Inf
  err <- expect_error(
    be_assess(d_inf, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    regexp = "The mixed model (lme4::lmer()) for endpoint auclast could not be fit, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_lmer_failed"
  )
  expect_s3_class(err, "pknca_error_be_model_failed")
  expect_s3_class(err, "pknca_error_be_not_estimable")
  expect_identical(conditionMessage(err$parent), "NA/NaN/Inf in 'y'")
  # be_compare() raises it when every framework fails with it, keeping classes
  # and parent intact.
  err_cmp <- expect_error(
    expect_warning(
      be_compare(d_inf, reference_col = "form", reference_value = "R", endpoints = "auclast", regulators = "ABE"),
      class = "pknca_warning_be_skipped_framework"
    ),
    class = "pknca_error_be_lmer_failed"
  )
  expect_s3_class(err_cmp, "pknca_error_be_model_failed")
  expect_s3_class(err_cmp, "pknca_error_be_not_estimable")
  expect_identical(conditionMessage(err_cmp$parent), "NA/NaN/Inf in 'y'")
  # A 2x2 crossover with two subjects (even with sequence present) stops with
  # pknca_error_be_contrast_no_df before lmer() is called.
  d_two <- make_be_df()[1:4, ]
  expect_no_warning(expect_error(
    be_assess(d_two, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    regexp = "the fixed-effects ANOVA gives 0 degrees of freedom (too few observations).",
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  ))
  # The classed errors of the model formula keep their own class.
  d <- make_be_df()
  d$ARM <- d$form
  expect_error(
    be_assess(d, reference_col = "form", reference_value = "R", endpoints = "auclast", covariates = "ARM"),
    class = "pknca_error_be_covariate_aliased"
  )
  expect_error(
    be_assess(d, reference_col = "form", reference_value = "R", endpoints = "auclast", covariates = "ARM"),
    class = "pknca_error_be_not_estimable"
  )
  expect_error(
    suppressWarnings(
      be_compare(
        d, reference_col = "form", reference_value = "R", endpoints = "auclast",
        regulators = c("ABE", "descriptive"), covariates = "ARM"
      )
    ),
    class = "pknca_error_be_covariate_aliased"
  )
})

test_that("be_dataset stops when a subject has more than one sequence", {
  d <- make_be_df()
  # Subject 2 is in sequence TR.
  d$sequence[d$subject == 2][1] <- "RT"
  expect_error(
    be_dataset(d, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    regexp = "Subject\\(s\\) 2 have more than one sequence",
    class = "pknca_error_be_sequence_inconsistent"
  )
})

test_that("be_dataset warns about and skips a missing endpoint", {
  expect_warning(
    ds <- be_dataset(make_be_df(), reference_col = "form", reference_value = "R",
                     endpoints = c("auclast", "cmax")),
    "not found and skipped: cmax"
  )
  expect_identical(ds$endpoints, "auclast")
})

# Average-BE end-to-end (requires the modeling packages) ---------------------

test_that("be_assess (ABE) returns the expected structure for a 2x2 crossover", {
  skip_if_no_be_mixed()
  res <- be_assess(make_be_df(test_effect = 0), reference_col = "form", reference_value = "R",
                   endpoints = "auclast", regulator = "ABE")
  expect_s3_class(res, "be_assess")
  expect_identical(res$endpoint, "auclast")
  expect_identical(res$test, "T")
  expect_identical(res$regulator, "ABE")
  # a 2x2 crossover has repeated measures per subject, so be_design steers it to
  # the mixed model (lmer); the fixed-effects ANOVA is for parallel designs
  expect_identical(res$model_type, "lmer")
  expect_true(res$ci_lower < res$gmr_percent && res$gmr_percent < res$ci_upper)
  expect_gt(res$gmr_percent, 85)
  expect_lt(res$gmr_percent, 117)
  expect_true(is.na(res$swr))
})

test_that("be_fit_models is the engine and matches be_assess values", {
  skip_if_no_be_mixed()
  d <- make_be_df()
  tbl <- be_fit_models(d, reference_col = "form", reference_value = "R",
                       endpoints = "auclast", regulator = "ABE")
  expect_s3_class(tbl, "data.frame")
  expect_false(inherits(tbl, "be_assess"))
  res <- be_assess(d, reference_col = "form", reference_value = "R",
                   endpoints = "auclast", regulator = "ABE")
  expect_equal(as.data.frame(res), tbl)
})

test_that("be_assess classifies the design from each endpoint's rows", {
  skip_if_no_be_mixed()
  # Two endpoints of a 2x2 crossover: each subject has two rows per period in
  # the long data, but each endpoint has one.
  d <- rbind(make_be_df(endpoint = "auclast"), make_be_df(seed = 124, endpoint = "cmax"))
  res <- be_assess(d, reference_col = "form", reference_value = "R",
                   endpoints = "auclast", regulator = "ABE")
  expect_identical(attr(res, "design"), "2x2x2")
  expect_identical(res$design, "2x2x2")
  expect_equal(
    res,
    be_assess(d[d$PPTESTCD == "auclast", ], reference_col = "form", reference_value = "R",
              endpoints = "auclast", regulator = "ABE")
  )
  both <- be_assess(d, reference_col = "form", reference_value = "R",
                    endpoints = c("auclast", "cmax"), regulator = "ABE")
  expect_identical(both$design, c("2x2x2", "2x2x2"))
  # Non-widening endpoints work on a 2x2 crossover under EMA; widening ones
  # still require a replicated reference.
  ema_auc <- be_assess(
    d, reference_col = "form", reference_value = "R",
    endpoints = "auclast", regulator = "EMA"
  )
  expect_identical(ema_auc$design, "2x2x2")
  expect_identical(ema_auc$rule, "ABE")
  expect_error(
    be_assess(d, reference_col = "form", reference_value = "R",
              endpoints = "cmax", regulator = "EMA"),
    regexp = "cmax.*widen_default = FALSE",
    class = "pknca_error_be_infeasible_design"
  )
})

test_that("be_assess classifies a parallel design with several endpoints as parallel", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel(effect = c(R = 0, T = log(1.10)), sd = c(R = 0.20, T = 0.30))
  d_cmax <- d
  d_cmax$PPTESTCD <- "cmax"
  d_cmax$PPORRESU <- "ng/mL"
  res <- be_assess(rbind(d, d_cmax), "treatment", "R", "auclast")
  expect_identical(attr(res, "design"), "parallel")
  expect_identical(res$model_type, "anova")
  expect_equal(res, be_assess(d, "treatment", "R", "auclast"))
})

test_that("a missing endpoint value does not change the design", {
  skip_if_no_be_mixed()
  # A full replicate where aucinf.obs could not be calculated for most
  # administrations (for example, lambda.z was not estimable).
  full <- generate_be_replicate(24, 20240501, "full")
  d_inf <- be_replicate_long(full, endpoint = "aucinf.obs")
  set.seed(5)
  d_inf$PPORRES[sample(nrow(d_inf), 55)] <- NA
  d <- rbind(be_replicate_long(full, endpoint = "auclast"), d_inf)
  res <- be_assess(d, "treatment", "R", c("auclast", "aucinf.obs"), regulator = "ABE")
  expect_identical(res$design, c("full_replicate", "full_replicate"))
  expect_identical(res$endpoint, c("auclast", "aucinf.obs"))
  expect_equal(
    as.data.frame(res)[2, ],
    as.data.frame(be_assess(d_inf, "treatment", "R", "aucinf.obs", regulator = "ABE")),
    ignore_attr = TRUE
  )

  # A 2x2 crossover where Cmax is missing for every subject in period 2 is
  # still a 2x2 crossover; Cmax alone cannot be fit by the crossover model.
  d_cmax <- make_be_df(seed = 124, endpoint = "cmax")
  d_cmax$PPORRES[d_cmax$period == 2] <- NA
  d2 <- rbind(make_be_df(endpoint = "auclast"), d_cmax)
  expect_identical(
    be_assess(d2, reference_col = "form", reference_value = "R",
              endpoints = "auclast", regulator = "ABE")$design,
    "2x2x2"
  )
  expect_error(
    be_assess(d2, reference_col = "form", reference_value = "R",
              endpoints = c("auclast", "cmax"), regulator = "ABE"),
    regexp = "Endpoint cmax has one value per subject, so model_type = 'lmer', which needs repeated measures, cannot be fit",
    fixed = TRUE,
    class = "pknca_error_be_endpoint_not_repeated"
  )
})

test_that("be_assess stops when an endpoint has two values for a subject and period", {
  # Two intervals of the results give auclast twice for subject 1, period 1.
  d <- make_be_df()
  d_dup <- rbind(d, d[1, ])
  expect_error(
    be_assess(d_dup, reference_col = "form", reference_value = "R", endpoints = "auclast"),
    regexp = "Subject(s) 1 for auclast have more than one value in a period; the results may hold several intervals for an endpoint. Filter them to one interval per endpoint before the bioequivalence assessment.",
    fixed = TRUE,
    class = "pknca_error_be_dataset_duplicate_period"
  )
  # Rows of an endpoint that is not assessed do not matter.
  d_other <- d[1, ]
  d_other$PPTESTCD <- "cmax"
  expect_s3_class(
    be_dataset(rbind(d, d_other, d_other), reference_col = "form", reference_value = "R", endpoints = "auclast"),
    "be_dataset"
  )
})

test_that("be_assess stops when endpoints disagree on a subject's treatment in a period", {
  d_cmax <- make_be_df(endpoint = "cmax")
  d_cmax$form[1] <- setdiff(c("R", "T"), d_cmax$form[1])
  d <- rbind(make_be_df(endpoint = "auclast"), d_cmax)
  expect_error(
    be_assess(d, reference_col = "form", reference_value = "R", endpoints = c("auclast", "cmax")),
    regexp = "Subject(s) 1 have a period whose treatment or sequence differs between endpoints.",
    fixed = TRUE,
    class = "pknca_error_be_dataset_design_conflict"
  )
})

test_that("be_compare raises the design errors of the data once", {
  d <- make_be_df()
  expect_error(
    be_compare(rbind(d, d[1, ]), reference_col = "form", reference_value = "R",
               endpoints = "auclast", regulators = c("ABE", "EMA")),
    class = "pknca_error_be_dataset_duplicate_period"
  )
  d_cmax <- make_be_df(endpoint = "cmax")
  d_cmax$form[1] <- setdiff(c("R", "T"), d_cmax$form[1])
  expect_error(
    be_compare(rbind(d, d_cmax), reference_col = "form", reference_value = "R",
               endpoints = c("auclast", "cmax"), regulators = c("ABE", "EMA")),
    class = "pknca_error_be_dataset_design_conflict"
  )
})

test_that("be_assess confidence interval widens with smaller alpha", {
  skip_if_no_be_mixed()
  d <- make_be_df()
  ci90 <- be_assess(d, reference_col = "form", reference_value = "R",
                    endpoints = "auclast", regulator = "ABE", alpha = 0.10)
  ci95 <- be_assess(d, reference_col = "form", reference_value = "R",
                    endpoints = "auclast", regulator = "ABE", alpha = 0.05)
  expect_lt(ci95$ci_lower, ci90$ci_lower)
  expect_gt(ci95$ci_upper, ci90$ci_upper)
})

test_that("be_assess works end-to-end from a PKNCAresults object", {
  skip_if_no_be_mixed()
  conc_data <- simulate_be_conc()
  dose_data <- conc_data[conc_data$time == 0, c("subject", "sequence", "period", "form")]
  dose_data$dose <- 100
  dose_data$time <- 0
  o_conc <- PKNCAconc(conc_data, conc ~ time | sequence + period + form + subject,
                      concu = "ng/mL", timeu = "h", amountu = "mg")
  o_dose <- PKNCAdose(dose_data, dose ~ time | sequence + period + form + subject)
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)
  )
  o_res <- suppressWarnings(pk.nca(o_data))

  res <- suppressMessages(be_assess(
    o_res, reference_col = "form", reference_value = "R",
    endpoints = c("cmax", "auclast"), regulator = "ABE"
  ))
  expect_setequal(res$endpoint, c("cmax", "auclast"))
  expect_true(all(is.finite(res$gmr_percent)))
  expect_true(all(res$gmr_percent > 0))
  expect_true(all(res$ci_lower < res$ci_upper))
})

# Descriptive framework ---------------------------------------------------------

test_that("be_regulator marks only the descriptive framework as making no decision", {
  # Enumerate every framework so a new one must declare its decision flag.
  all_regs <- expect_registry_members(
    eval(formals(be_regulator)$name),
    required = c("ABE", "FDA", "EMA", "descriptive")
  )
  for (nm in all_regs) {
    reg <- be_regulator(nm)
    expect_identical(reg$decision, nm != "descriptive", info = nm)
  }
  desc <- be_regulator("descriptive")
  expect_identical(desc$scaling, "none")
  expect_identical(desc$est_method, "anova")
  expect_false(desc$pe_constr)
  expect_output(print(desc), "Decision:\\s+none \\(descriptive")
  expect_error(be_expand_limits(0.3, "descriptive"), class = "pknca_error_be_expand_limits_descriptive")
})

test_that("descriptive mode returns the ABE estimates with no decision columns", {
  skip_if_no_be_mixed()
  d <- make_be_df(test_effect = 0.2)
  abe <- be_assess(d, "form", "R", "auclast", regulator = "ABE")
  desc <- be_assess(d, "form", "R", "auclast", regulator = "descriptive")
  expect_identical(
    names(desc),
    c(
      "endpoint", "test", "n", "design", "units",
      "gm_reference", "gm_reference_lower", "gm_reference_upper",
      "gm_test", "gm_test_lower", "gm_test_upper",
      "gmr_percent", "ci_lower", "ci_upper",
      "cvwr_percent", "cvwt_percent", "swr",
      "regulator", "model_type", "comparison"
    )
  )
  shared <- setdiff(names(desc), "regulator")
  expect_equal(as.data.frame(desc)[shared], as.data.frame(abe)[shared])
  expect_identical(desc$regulator, "descriptive")
  expect_match(attr(desc, "caption"), "^Descriptive treatment comparison \\(90% CI\\)\\.")
  expect_match(attr(desc, "caption"), "No regulatory decision was applied", fixed = TRUE)
  expect_output(print(desc), "Treatment comparison: descriptive, no regulatory decision")
  s <- summary(desc)
  expect_identical(names(s), c("endpoint", "test", "gmr_percent", "ci_lower", "ci_upper"))
  expect_match(attr(s, "caption"), "no regulatory decision was applied", fixed = TRUE)
})

test_that("be_compare stacks descriptive rows with missing decision columns", {
  skip_if_no_be_mixed()
  d <- make_be_df(test_effect = 0.2)
  cmp <- be_compare(d, "form", "R", "auclast", regulators = c("ABE", "descriptive"))
  expect_identical(cmp$regulator, c("ABE", "descriptive"))
  expect_equal(cmp$gmr_percent[1], cmp$gmr_percent[2])
  expect_identical(cmp$pass[2], NA)
  expect_true(is.na(cmp$limit_lower[2]) && is.na(cmp$limit_upper[2]))
  expect_equal(cmp$limit_lower[1], 80)
  grid <- summary(cmp)
  expect_identical(names(grid), c("endpoint", "ABE", "descriptive"))
  expect_identical(grid$descriptive, NA)
  only_desc <- be_compare(d, "form", "R", "auclast", regulators = "descriptive")
  expect_false("pass" %in% names(only_desc))
  expect_identical(summary(only_desc)$descriptive, NA)
})

# Covariates ------------------------------------------------------------------

test_that("be_dataset standardizes covariate columns", {
  d <- generate_be_parallel()
  d$SEX <- rep(c("F", "M"), length.out = nrow(d))
  d$.cov_stale <- 1
  ds <- be_dataset(d, "treatment", "R", "auclast", covariates = c("WT", "SEX"))
  expect_identical(ds$columns$covariates, c("WT", "SEX"))
  expect_identical(ds$data$.cov_WT, d$WT)
  expect_identical(ds$data$.cov_SEX, factor(d$SEX))
  # a `.cov_` column that was not requested is not carried as a covariate
  expect_false(".cov_stale" %in% names(ds$data))
  expect_identical(be_dataset(d, "treatment", "R", "auclast")$columns$covariates, character())
})

test_that("be_dataset validates covariates", {
  d <- generate_be_parallel()
  expect_error(be_dataset(d, "treatment", "R", "auclast", covariates = "AGE"), "AGE")
  expect_error(be_dataset(d, "treatment", "R", "auclast", covariates = 1), "character")
  expect_error(
    be_dataset(d, "treatment", "R", "auclast", covariates = c("WT", "WT")),
    "duplicated"
  )
  expect_error(
    be_dataset(d, "treatment", "R", "auclast", covariates = "treatment"),
    class = "pknca_error_be_covariate_design_col"
  )
  d$WT[3] <- NA
  err_na <- expect_error(
    be_dataset(d, "treatment", "R", "auclast", covariates = "WT"),
    regexp = "^Covariate\\(s\\) WT have missing values in rows that would be analyzed\\.$",
    class = "pknca_error_be_covariate_missing"
  )
  expect_false(inherits(err_na, "pknca_error_be_covariate_not_finite"))
  expect_false(inherits(err_na, "pknca_error_be_not_estimable"))

  # Non-finite numeric covariates (Inf, -Inf, NaN) in analyzed rows stop with
  # pknca_error_be_covariate_not_finite (inheriting
  # pknca_error_be_covariate_missing, not pknca_error_be_not_estimable).
  for (bad_val in c(Inf, -Inf, NaN)) {
    d_nf <- generate_be_parallel()
    d_nf$WT[3] <- bad_val
    err_nf <- expect_error(
      be_assess(d_nf, "treatment", "R", "auclast", covariates = "WT"),
      regexp = "^Covariate\\(s\\) WT have values that are not finite in rows that would be analyzed\\.$",
      class = "pknca_error_be_covariate_not_finite"
    )
    expect_s3_class(err_nf, "pknca_error_be_covariate_missing")
    expect_false(inherits(err_nf, "pknca_error_be_not_estimable"))
  }

  # Non-finite values in numeric-backed S3 covariates (Date, POSIXct, difftime)
  # stop with pknca_error_be_covariate_not_finite rather than failing in qr().
  d_date <- generate_be_parallel()
  d_date$VISIT_DATE <- as.Date("2025-01-01") + seq_len(nrow(d_date))
  d_date$VISIT_DATE[3] <- as.Date(Inf, origin = "1970-01-01")
  err_date <- expect_error(
    be_dataset(d_date, "treatment", "R", "auclast", covariates = "VISIT_DATE"),
    regexp = "^Covariate\\(s\\) VISIT_DATE have values that are not finite in rows that would be analyzed\\.$",
    class = "pknca_error_be_covariate_not_finite"
  )
  expect_s3_class(err_date, "pknca_error_be_covariate_missing")
  expect_false(inherits(err_date, "pknca_error_be_not_estimable"))

  d_dt <- generate_be_parallel()
  d_dt$ELAPSED <- as.difftime(seq_len(nrow(d_dt)), units = "hours")
  d_dt$ELAPSED[3] <- as.difftime(Inf, units = "hours")
  err_dt <- expect_error(
    be_dataset(d_dt, "treatment", "R", "auclast", covariates = "ELAPSED"),
    regexp = "^Covariate\\(s\\) ELAPSED have values that are not finite in rows that would be analyzed\\.$",
    class = "pknca_error_be_covariate_not_finite"
  )
  expect_s3_class(err_dt, "pknca_error_be_covariate_missing")
  expect_false(inherits(err_dt, "pknca_error_be_not_estimable"))

  # Degenerate and typed inputs to .be_covariate_issue(): empty, single-value,
  # POSIXct, Date NA, and factor codes.
  expect_identical(.be_covariate_issue(numeric(0)), "ok")
  expect_identical(.be_covariate_issue(as.Date(character(0))), "ok")
  expect_identical(.be_covariate_issue(1), "ok")
  expect_identical(.be_covariate_issue(NA_real_), "missing")
  expect_identical(.be_covariate_issue(Inf), "not_finite")
  expect_identical(.be_covariate_issue(as.Date(c("2025-01-01", NA))), "missing")
  expect_identical(
    .be_covariate_issue(as.POSIXct(c(1, -Inf), origin = "1970-01-01", tz = "UTC")),
    "not_finite"
  )
  expect_identical(.be_covariate_issue(factor(c("a", "b"))), "ok")
  expect_identical(.be_covariate_issue(factor(c("a", NA))), "missing")

  # Mixed missing and non-finite covariates report both covariate names.
  d_mix <- generate_be_parallel()
  d_mix$AGE <- seq_len(nrow(d_mix))
  d_mix$WT[2] <- NA
  d_mix$AGE[4] <- Inf
  err_mix <- expect_error(
    be_dataset(d_mix, "treatment", "R", "auclast", covariates = c("WT", "AGE")),
    regexp = "^Covariate\\(s\\) WT, AGE have missing values or values that are not finite in rows that would be analyzed\\.$",
    class = "pknca_error_be_covariate_not_finite"
  )
  expect_s3_class(err_mix, "pknca_error_be_covariate_missing")
  expect_false(inherits(err_mix, "pknca_error_be_not_estimable"))

  # A missing or non-finite covariate on a row that is dropped (missing value)
  # is not an error.
  d$PPORRES[3] <- NA
  expect_s3_class(be_dataset(d, "treatment", "R", "auclast", covariates = "WT"), "be_dataset")
  d_drop_inf <- generate_be_parallel()
  d_drop_inf$WT[3] <- Inf
  d_drop_inf$PPORRES[3] <- NA
  expect_s3_class(
    be_dataset(d_drop_inf, "treatment", "R", "auclast", covariates = "WT"),
    "be_dataset"
  )
  # nor is one on a row of an endpoint that is not analyzed
  d_cmax <- generate_be_parallel()
  d_cmax$PPTESTCD <- "cmax"
  d_cmax$WT[5] <- NA
  d_cmax$WT[6] <- Inf
  expect_s3_class(
    be_dataset(rbind(generate_be_parallel(), d_cmax), "treatment", "R", "auclast", covariates = "WT"),
    "be_dataset"
  )
})

test_that("a covariate with a single value is an error", {
  d <- generate_be_parallel()
  d$SITE <- "A"
  err <- expect_error(
    be_assess(d, "treatment", "R", "auclast", covariates = "SITE"),
    class = "pknca_error_be_covariate_constant"
  )
  expect_s3_class(err, "pknca_error_be_not_estimable")
})

test_that("a covariate aliased with treatment is an error, not a silent NA", {
  d <- generate_be_parallel()
  d$ARM <- d$treatment
  expect_error(
    be_assess(d, "treatment", "R", "auclast", covariates = "ARM"),
    class = "pknca_error_be_covariate_aliased"
  )
})

test_that("the fixed-effects contrast refuses a treatment nested within subject", {
  # Each subject receives one formulation twice (RR/TT), so the subject fixed
  # effect absorbs the treatment effect.
  d <- data.frame(
    subject = rep(1:4, each = 2),
    sequence = rep(c("RR", "TT"), each = 4),
    period = rep(1:2, 4),
    treatment = rep(c("R", "T"), each = 4),
    PPTESTCD = "auclast",
    PPORRES = c(100, 110, 90, 95, 120, 105, 98, 101),
    PPORRESU = "h*ng/mL"
  )
  expect_error(
    be_assess(d, "treatment", "R", "auclast", model_type = "anova"),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    be_assess(d, "treatment", "R", "auclast", model_type = "anova"),
    class = "pknca_error_be_not_estimable"
  )
  ds <- be_dataset(d, "treatment", "R", "auclast")
  fit <- be_fit_model_single(ds$data, "anova", scaling = FALSE)
  expect_error(
    be_extract_param(fit, ds$data, alpha = 0.1),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    be_extract_param(fit, ds$data, alpha = 0.1),
    class = "pknca_error_be_not_estimable"
  )
  expect_error(
    suppressWarnings(
      be_compare(
        d, "treatment", "R", "auclast",
        regulators = c("ABE", "descriptive"), model_type = "anova"
      )
    ),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    suppressWarnings(
      be_compare(
        d, "treatment", "R", "auclast",
        regulators = c("ABE", "descriptive"), model_type = "anova"
      )
    ),
    class = "pknca_error_be_not_estimable"
  )
})

test_that("covariates enter the fixed-effects parallel model as additive terms", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel()
  res <- be_assess(d, "treatment", "R", "auclast", covariates = "WT")
  expect_identical(res$model_type, c("anova", "anova"))
  for (tl in c("T1", "T2")) {
    dd <- d[d$treatment %in% c("R", tl), ]
    dd$treatment <- factor(dd$treatment, levels = c("R", tl))
    cf <- stats::coef(stats::lm(log(PPORRES) ~ treatment + WT, data = dd))
    expect_equal(res$gmr_percent[res$test == tl], unname(100 * exp(cf[paste0("treatment", tl)])))
  }
  expect_match(attr(res, "caption"), "includes WT as additive covariate", fixed = TRUE)
  # without the covariate the estimate differs
  res0 <- be_assess(d, "treatment", "R", "auclast")
  expect_false(isTRUE(all.equal(res0$gmr_percent, res$gmr_percent)))
})

test_that("covariates enter the lmer crossover model", {
  skip_if_no_be_mixed()
  d <- make_be_df(test_effect = 0.1)
  # a period-varying covariate (for example a baseline measured each period)
  set.seed(5)
  d$BASE <- stats::rnorm(nrow(d))
  res <- be_assess(d, "form", "R", "auclast", covariates = "BASE")
  d$form <- factor(d$form, levels = c("R", "T"))
  d$period <- factor(d$period)
  fit <- lmerTest::lmer(log(PPORRES) ~ sequence + period + form + BASE + (1 | subject), data = d)
  emm <- emmeans::emmeans(fit, ~form, lmer.df = "satterthwaite")
  ctr <- as.data.frame(summary(emmeans::contrast(emm, "trt.vs.ctrl1"), infer = TRUE, level = 0.9))
  expect_equal(res$gmr_percent, 100 * exp(ctr$estimate))
  expect_equal(res$ci_lower, 100 * exp(ctr$lower.CL))
  expect_equal(res$ci_upper, 100 * exp(ctr$upper.CL))

  # A categorical covariate (character or factor) enters the lmer crossover
  # model and its within-subject df upper bound.
  d_fac <- make_be_df(test_effect = 0.1)
  d_fac$SITE <- ifelse(d_fac$subject <= 12, "S1", "S2")
  res_fac <- be_assess(d_fac, "form", "R", "auclast", covariates = "SITE")
  d_fac$form <- factor(d_fac$form, levels = c("R", "T"))
  d_fac$period <- factor(d_fac$period)
  fit_fac <- lmerTest::lmer(
    log(PPORRES) ~ sequence + period + form + SITE + (1 | subject),
    data = d_fac
  )
  emm_fac <- emmeans::emmeans(fit_fac, ~form, lmer.df = "satterthwaite")
  ctr_fac <- as.data.frame(
    summary(emmeans::contrast(emm_fac, "trt.vs.ctrl1"), infer = TRUE, level = 0.9)
  )
  expect_equal(res_fac$gmr_percent, 100 * exp(ctr_fac$estimate))
  expect_equal(res_fac$ci_lower, 100 * exp(ctr_fac$lower.CL))
  expect_equal(res_fac$ci_upper, 100 * exp(ctr_fac$upper.CL))
})

test_that("covariates with an intra-subject-contrast framework warn that they do not affect the ratio", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  d$WT <- as.numeric(d$subject) + 60
  expect_warning(
    res <- be_assess(d, "treatment", "R", "auclast", regulator = "FDA", covariates = "WT"),
    class = "pknca_warning_be_covariates_isc"
  )
  plain <- be_assess(d, "treatment", "R", "auclast", regulator = "FDA")
  expect_equal(res$gmr_percent, plain$gmr_percent)
  expect_equal(res$criterion, plain$criterion)
  expect_match(
    attr(res, "caption"),
    "Covariates enter neither the intra-subject contrasts nor the FDA mixed model.",
    fixed = TRUE
  )
  # The unscaled criterion, from the FDA mixed model, does not use them either.
  d_lo <- be_replicate_long(generate_be_replicate(24, 2024, "full", cv_wr = 0.12, cv_wt = 0.12))
  d_lo$WT <- as.numeric(d_lo$subject) + 60
  lo <- suppressWarnings(be_assess(d_lo, "treatment", "R", "auclast", regulator = "HVNTID", covariates = "WT"))
  lo_plain <- be_assess(d_lo, "treatment", "R", "auclast", regulator = "HVNTID")
  expect_equal(c(lo$ci_lower, lo$ci_upper), c(lo_plain$ci_lower, lo_plain$ci_upper))
})

# Heteroscedastic models ------------------------------------------------------

test_that("the heteroscedastic 2x2 crossover reproduces the model_compare_nca() ratio", {
  skip_if_not_installed("emmeans")
  d <- be_replicate_long(generate_be_replicate(24, 11, "2x2", cv_wr = 0.2, cv_wt = 0.4))
  res <- be_assess(d, "treatment", "R", "auclast", heteroscedastic = TRUE)
  expect_identical(res$model_type, "nlme")
  expect_identical(res$design, "2x2x2")
  # a non-replicated formulation has no within-subject variance to report
  expect_true(is.na(res$swr) && is.na(res$cvwt_percent))
  # The core of nca.reporter::model_compare_nca(): nlme::lme with
  # varIdent(~ 1 | treatment), a subject random intercept, and the emmeans
  # treatment-versus-reference contrast, with nlme's default optimizer.
  fit <- nlme::lme(
    log(PPORRES) ~ sequence + period + treatment, random = ~ 1 | subject,
    weights = nlme::varIdent(form = ~ 1 | treatment), data = d
  )
  emm <- emmeans::emmeans(fit, specs = ~treatment, level = 0.9, data = d)
  ci <- as.data.frame(stats::confint(emmeans::contrast(emm, method = "trt.vs.ctrl1"), level = 0.9))
  expect_equal(res$gmr_percent, 100 * exp(ci$estimate), tolerance = 1e-5)
  expect_equal(res$ci_lower, 100 * exp(ci$lower.CL), tolerance = 1e-5)
  expect_equal(res$ci_upper, 100 * exp(ci$upper.CL), tolerance = 1e-5)
  arm <- as.data.frame(emm)
  expect_equal(res$gm_reference, exp(arm$emmean[arm$treatment == "R"]), tolerance = 1e-5)
  expect_equal(res$gm_test, exp(arm$emmean[arm$treatment == "T"]), tolerance = 1e-5)
  expect_match(attr(res, "caption"), "treatment-specific residual variances (nlme::lme)", fixed = TRUE)
})

test_that("heteroscedastic = TRUE refuses homoscedastic model types", {
  d <- make_be_df()
  expect_error(
    be_assess(d, "form", "R", "auclast", heteroscedastic = TRUE, model_type = "lmer"),
    class = "pknca_error_be_heteroscedastic_lmer"
  )
  for (mt in c("anova", "isc")) {
    expect_error(
      be_assess(d, "form", "R", "auclast", heteroscedastic = TRUE, model_type = mt),
      class = "pknca_error_be_heteroscedastic_model_type"
    )
  }
  expect_error(be_assess(d, "form", "R", "auclast", heteroscedastic = NA), "heteroscedastic")
})

test_that("nlme is for repeated measures and gls is for parallel designs", {
  expect_error(
    be_assess(generate_be_parallel(), "treatment", "R", "auclast", model_type = "nlme"),
    class = "pknca_error_be_nlme_parallel"
  )
  expect_error(
    be_assess(make_be_df(), "form", "R", "auclast", model_type = "gls"),
    class = "pknca_error_be_gls_repeated"
  )
})

test_that("heteroscedastic nlme fits several test levels in a non-replicated crossover", {
  skip_if_not_installed("emmeans")
  d <- generate_be_williams()
  res <- be_assess(d, "treatment", "R", "auclast", heteroscedastic = TRUE)
  expect_identical(res$test, c("T1", "T2"))
  expect_identical(res$model_type, c("nlme", "nlme"))
  expect_identical(res$comparison, c("pairwise", "pairwise"))
  expect_identical(res$n, c(18L, 18L))
  # Pairwise default matches separate two-arm nlme fits.
  for (tl in c("T1", "T2")) {
    dp <- d[d$treatment %in% c("R", tl), , drop = FALSE]
    dp$treatment <- factor(dp$treatment, levels = c("R", tl))
    dp$period <- factor(dp$period)
    dp$sequence <- factor(dp$sequence)
    fit_p <- nlme::lme(
      log(PPORRES) ~ sequence + period + treatment, random = ~ 1 | subject,
      weights = nlme::varIdent(form = ~ 1 | treatment), data = dp,
      control = nlme::lmeControl(opt = "optim")
    )
    emm_p <- emmeans::emmeans(fit_p, ~treatment, data = dp)
    ctr_p <- as.data.frame(summary(
      emmeans::contrast(emm_p, "trt.vs.ctrl1", adjust = "none"),
      infer = TRUE, level = 0.9
    ))
    row <- res[res$test == tl, , drop = FALSE]
    expect_equal(row$gmr_percent, 100 * exp(ctr_p$estimate), tolerance = 1e-6)
    expect_equal(row$ci_lower, 100 * exp(ctr_p$lower.CL), tolerance = 1e-6)
    expect_equal(row$ci_upper, 100 * exp(ctr_p$upper.CL), tolerance = 1e-6)
  }
  # comparison = "all_arms" matches the single three-arm nlme fit.
  res_all <- be_assess(
    d, "treatment", "R", "auclast",
    heteroscedastic = TRUE, comparison = "all_arms"
  )
  expect_identical(res_all$comparison, c("all_arms", "all_arms"))
  d$treatment <- factor(d$treatment, levels = c("R", "T1", "T2"))
  d$period <- factor(d$period)
  fit <- nlme::lme(
    log(PPORRES) ~ sequence + period + treatment, random = ~ 1 | subject,
    weights = nlme::varIdent(form = ~ 1 | treatment), data = d,
    control = nlme::lmeControl(opt = "optim")
  )
  emm <- emmeans::emmeans(fit, ~treatment, data = d)
  ctr <- as.data.frame(summary(
    emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
    infer = TRUE, level = 0.9
  ))
  expect_equal(res_all$gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-6)
  expect_equal(res_all$ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-6)
  expect_equal(res_all$ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-6)
})

test_that("heteroscedastic nlme keeps the full-replicate requirement only when scaling", {
  skip_if_not_installed("emmeans")
  dp <- be_replicate_long(generate_be_replicate(30, 505, "partial", cv_wr = 0.40))
  # no scaling: a partial replicate is accepted, and the replicated reference
  # varIdent variance is a within-subject variance while the test variance is not
  abe <- be_assess(dp, "treatment", "R", "auclast", heteroscedastic = TRUE)
  expect_identical(abe$model_type, "nlme")
  expect_false(is.na(abe$swr))
  expect_true(is.na(abe$cvwt_percent))
  # EMA does not widen auclast, so heteroscedastic nlme does not need a full
  # replicate for auclast alone; cmax does widen and keeps the requirement.
  ema_auc <- be_assess(
    dp, "treatment", "R", "auclast", regulator = "EMA", heteroscedastic = TRUE
  )
  expect_identical(ema_auc$model_type, "nlme")
  expect_identical(ema_auc$rule, "ABE")
  dp_cmax <- be_replicate_long(
    generate_be_replicate(30, 505, "partial", cv_wr = 0.40),
    endpoint = "cmax"
  )
  expect_error(
    be_assess(
      dp_cmax, "treatment", "R", "cmax",
      regulator = "EMA", heteroscedastic = TRUE
    ),
    class = "pknca_error_be_resolve_model_nlme_not_replicated"
  )
  # several test levels with scaling requested is an error in the all-arms fitter
  ds <- be_dataset(generate_be_williams(), "treatment", "R", "auclast")
  expect_error(
    be_fit_model_single(ds$data, "nlme", scaling = TRUE, comparison = "all_arms"),
    class = "pknca_error_be_nlme_multiple_test"
  )
  # under pairwise (default), each pair has one test level and fits
  fit_pw <- be_fit_model_single(ds$data, "nlme", scaling = TRUE)
  expect_s3_class(fit_pw, "be_fit")
  expect_identical(names(fit_pw$pairs), c("T1", "T2"))
})

test_that("heteroscedastic = TRUE on a full replicate matches model_type = 'nlme'", {
  skip_if_not_installed("emmeans")
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  het <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA", heteroscedastic = TRUE)
  nl <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA", model_type = "nlme")
  expect_equal(as.data.frame(het), as.data.frame(nl))
  # the varIdent within-subject variances carry the design-based ANOVA degrees
  # of freedom, as in be_within_var(), so the NTID ratio bound is available
  ds <- be_dataset(d, "treatment", "R", "auclast")
  p <- be_extract_param(be_fit_model_single(ds$data, "nlme"), ds$data)
  wv <- be_within_var(generate_be_replicate(24, 20240501, "full"), "PK", "subject", "period",
                      "treatment", "R", model_type = "anova")
  expect_equal(p$df_wr, wv$df_wR)
  expect_equal(p$df_wt, wv$df_wT)
  expect_false(is.na(p$sw_ratio_ci_upper))
})

# Parallel designs ------------------------------------------------------------

test_that("the homoscedastic parallel design reproduces the pooled two-sample t interval", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel()
  res <- be_assess(d, "treatment", "R", "auclast")
  expect_identical(res$test, c("T1", "T2"))
  expect_identical(res$model_type, c("anova", "anova"))
  expect_identical(res$n, c(40L, 40L))
  for (tl in c("T1", "T2")) {
    dd <- d[d$treatment %in% c("R", tl), ]
    tt <- stats::t.test(log(dd$PPORRES[dd$treatment == tl]), log(dd$PPORRES[dd$treatment == "R"]),
                        var.equal = TRUE, conf.level = 0.9)
    row <- res[res$test == tl, ]
    expect_equal(row$gmr_percent, 100 * exp(unname(tt$estimate[1] - tt$estimate[2])))
    expect_equal(c(row$ci_lower, row$ci_upper), 100 * exp(tt$conf.int[1:2]))
  }
  # intra-subject contrasts do not exist in a parallel design
  ds <- be_dataset(d, "treatment", "R", "auclast")
  p <- be_extract_param(be_fit_model_single(ds$data, "anova", scaling = FALSE), ds$data)
  expect_true(all(is.na(p$isc_gmr_percent)))
})

test_that("the heteroscedastic parallel design uses gls with a Welch-type interval", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel()
  res <- be_assess(d, "treatment", "R", "auclast", heteroscedastic = TRUE)
  expect_identical(res$model_type, c("gls", "gls"))
  expect_identical(res$test, c("T1", "T2"))
  expect_true(all(is.na(res$swr)))
  expect_match(attr(res, "caption"), "nlme::gls, Satterthwaite degrees of freedom from emmeans", fixed = TRUE)
  # The model degrees of freedom are Satterthwaite, which here match Welch.
  # emmeans takes them from the gls model's apVar, nlme's finite-difference
  # approximation to the covariance of the variance parameters, so they agree
  # with the exact Welch value only to that approximation, which differs by
  # platform (a relative difference of about 3e-5 on Windows and 1.3e-4 on
  # macOS); 1e-3 is the tolerance of the interval check below.
  ds <- be_dataset(d, "treatment", "R", "auclast")
  p <- be_extract_param(be_fit_model_single(ds$data, "gls"), ds$data)
  expect_identical(p$test, c("T1", "T2"))
  for (i in seq_along(p$test)) {
    welch <- stats::t.test(log(d$PPORRES[d$treatment == p$test[i]]), log(d$PPORRES[d$treatment == "R"]))
    expect_equal(p$model_df[i], unname(welch$parameter), tolerance = 1e-3)
  }
  # With treatment as the only fixed effect, gls with varIdent estimates each
  # arm mean and variance separately, so the ratio is the ratio of geometric
  # means and its interval is the Welch interval.
  for (tl in c("T1", "T2")) {
    x <- log(d$PPORRES[d$treatment == tl])
    y <- log(d$PPORRES[d$treatment == "R"])
    tt <- stats::t.test(x, y, var.equal = FALSE, conf.level = 0.9)
    row <- res[res$test == tl, ]
    expect_equal(row$gmr_percent, 100 * exp(mean(x) - mean(y)), tolerance = 1e-6)
    expect_equal(row$gm_test, exp(mean(x)), tolerance = 1e-6)
    expect_equal(c(row$ci_lower, row$ci_upper), 100 * exp(tt$conf.int[1:2]), tolerance = 1e-3)
  }
  # the homoscedastic and heteroscedastic ratios agree; the intervals differ
  hom <- be_assess(d, "treatment", "R", "auclast")
  expect_equal(res$gmr_percent, hom$gmr_percent, tolerance = 1e-6)
  expect_false(isTRUE(all.equal(res$ci_lower, hom$ci_lower)))
})

test_that("gls with a covariate matches a direct gls fit", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel()
  res <- be_assess(
    d, "treatment", "R", "auclast", heteroscedastic = TRUE,
    covariates = "WT", regulator = "descriptive"
  )
  expect_identical(res$comparison, c("pairwise", "pairwise"))
  for (tl in c("T1", "T2")) {
    dp <- d[d$treatment %in% c("R", tl), , drop = FALSE]
    dp$treatment <- factor(dp$treatment, levels = c("R", tl))
    fit_p <- nlme::gls(
      log(PPORRES) ~ treatment + WT,
      weights = nlme::varIdent(form = ~ 1 | treatment),
      data = dp
    )
    cf_p <- stats::coef(fit_p)
    expect_equal(
      res$gmr_percent[res$test == tl],
      unname(100 * exp(cf_p[paste0("treatment", tl)])),
      tolerance = 1e-6
    )
  }
  expect_false("pass" %in% names(res))
  res_all <- be_assess(
    d, "treatment", "R", "auclast", heteroscedastic = TRUE,
    covariates = "WT", regulator = "descriptive", comparison = "all_arms"
  )
  expect_identical(res_all$comparison, c("all_arms", "all_arms"))
  d$treatment <- factor(d$treatment, levels = c("R", "T1", "T2"))
  fit <- nlme::gls(
    log(PPORRES) ~ treatment + WT,
    weights = nlme::varIdent(form = ~ 1 | treatment),
    data = d
  )
  cf <- stats::coef(fit)
  expect_equal(
    res_all$gmr_percent,
    unname(100 * exp(cf[c("treatmentT1", "treatmentT2")])),
    tolerance = 1e-6
  )
})

test_that("a test level whose name is inside another level name gets its own contrast", {
  skip_if_not_installed("emmeans")
  # Levels sort as R, AT, T, so a substring search for "T" meets "AT - R" first.
  d <- generate_be_parallel(effect = c(R = 0, AT = log(1.3), T = log(0.7)), sd = c(R = 0.2, AT = 0.5, T = 0.3))
  res <- be_assess(d, "treatment", "R", "auclast", heteroscedastic = TRUE)
  expect_identical(res$test, c("AT", "T"))
  for (tl in c("AT", "T")) {
    expect_equal(
      res$gmr_percent[res$test == tl],
      100 * exp(mean(log(d$PPORRES[d$treatment == tl])) - mean(log(d$PPORRES[d$treatment == "R"]))),
      tolerance = 1e-6
    )
  }
})

test_that("an intra-subject-contrast regulator errors when no subject has both formulations", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel()
  ds <- be_dataset(d, "treatment", "R", "auclast")
  p <- be_extract_param(be_fit_model_single(ds$data, "anova", scaling = FALSE), ds$data)
  p$endpoint <- "auclast"
  expect_error(be_table(p, "FDA"), class = "pknca_error_be_isc_insufficient")
  expect_error(be_table(p, "FDA"), class = "pknca_error_be_not_estimable")
})

test_that("be_design counts test replication per test formulation", {
  # Each subject receives R, T1, and T2 once: no formulation is replicated,
  # although every subject received a test formulation twice in total.
  w <- be_design(generate_be_williams(), "subject", "sequence", "period", "treatment", "R")
  expect_identical(w$design, "other")
  expect_identical(w$reps_reference, 1)
  expect_identical(w$reps_test, 1)
  expect_identical(w$n_replicated_reference, 0L)
  expect_identical(w$n_replicated_test, 0L)
  expect_false(w$replicate_reference)
  expect_false(w$replicate_test)
  expect_identical(
    w$feasible,
    c(abe = TRUE, abel = FALSE, rsabe = FALSE, ntid = FALSE, hvntid = FALSE)
  )
  expect_identical(w$recommended_model_type, "lmer")
  # One test formulation replicated and the other not: the test is not
  # replicated as a whole, and reps_test is the smaller per-formulation median.
  d <- data.frame(
    subject = rep(1:12, each = 5), period = rep(1:5, 12),
    treatment = rep(c("R", "T1", "R", "T1", "T2"), 12)
  )
  expect_no_warning(
    m <- be_design(d, "subject", NA_character_, "period", "treatment", "R")
  )
  expect_identical(m$reps_reference, 2)
  expect_identical(m$reps_test, 1)
  expect_identical(m$n_replicated_reference, 12L)
  expect_identical(m$n_replicated_test, 0L)
  expect_false(m$replicate_test)
  expect_identical(m$feasible[["abel"]], TRUE)
  expect_identical(m$feasible[["ntid"]], FALSE)
  # Both test formulations replicated.
  d2 <- data.frame(
    subject = rep(1:12, each = 6), period = rep(1:6, 12),
    treatment = rep(c("R", "T1", "T2", "R", "T1", "T2"), 12)
  )
  expect_no_warning(
    f <- be_design(d2, "subject", NA_character_, "period", "treatment", "R")
  )
  expect_identical(f$reps_test, 2)
  expect_identical(f$n_replicated_reference, 12L)
  expect_identical(f$n_replicated_test, 12L)
  expect_true(f$replicate_test)
  expect_identical(f$feasible[["ntid"]], TRUE)
})

make_be_sequences <- function(seqs, n_per) {
  rows <- list()
  sid <- 0L
  for (i in seq_along(seqs)) {
    seq_name <- names(seqs)[i]
    trts <- seqs[[i]]
    for (k in seq_len(n_per[i])) {
      sid <- sid + 1L
      rows[[length(rows) + 1L]] <- data.frame(
        subject = sid,
        sequence = seq_name,
        period = seq_along(trts),
        treatment = trts,
        stringsAsFactors = FALSE
      )
    }
  }
  do.call(rbind, rows)
}

test_that("be_design classifies TRT/RTR as full_replicate and warns below 12 replicated reference subjects", {
  all_true <- c(abe = TRUE, abel = TRUE, rsabe = TRUE, ntid = TRUE, hvntid = TRUE)
  trt_rtr <- list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R"))

  # 12 TRT + 12 RTR: 12 subjects receive R twice (in RTR), so no warning.
  d12 <- make_be_sequences(trt_rtr, c(12L, 12L))
  expect_no_warning(
    des12 <- be_design(d12, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des12$design, "full_replicate")
  expect_true(des12$replicate_reference)
  expect_true(des12$replicate_test)
  expect_equal(des12$reps_reference, 1.5)
  expect_equal(des12$reps_test, 1.5)
  expect_identical(des12$n_replicated_reference, 12L)
  expect_identical(des12$n_replicated_test, 12L)
  expect_identical(des12$feasible, all_true)
  expect_identical(des12$feasible[c("abel", "rsabe")], c(abel = TRUE, rsabe = TRUE))

  # Derived sequence (sequence = NA) gives the same classification.
  expect_no_warning(
    des12_na <- be_design(d12, "subject", NA_character_, "period", "treatment", "R")
  )
  expect_identical(des12_na$design, "full_replicate")
  expect_identical(des12_na$n_replicated_reference, 12L)
  expect_identical(des12_na$n_replicated_test, 12L)
  expect_identical(des12_na$feasible, all_true)

  # 5 TRT + 5 RTR: 5 subjects receive R twice (< 12) -> warning, still full_replicate.
  d5 <- make_be_sequences(trt_rtr, c(5L, 5L))
  expect_warning(
    des5 <- be_design(d5, "subject", "sequence", "period", "treatment", "R"),
    class = "pknca_warning_be_few_replicated_subjects"
  )
  expect_identical(des5$design, "full_replicate")
  expect_true(des5$replicate_reference)
  expect_true(des5$replicate_test)
  expect_equal(des5$reps_reference, 1.5)
  expect_equal(des5$reps_test, 1.5)
  expect_identical(des5$n_replicated_reference, 5L)
  expect_identical(des5$n_replicated_test, 5L)
  expect_identical(des5$feasible, all_true)
  expect_identical(des5$feasible[c("abel", "rsabe")], c(abel = TRUE, rsabe = TRUE))

  # 11 TRT + 13 RTR: same design as 12/12 (no flip to partial_replicate).
  d11_13 <- make_be_sequences(trt_rtr, c(11L, 13L))
  expect_no_warning(
    des11_13 <- be_design(d11_13, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des11_13$design, "full_replicate")
  expect_true(des11_13$replicate_reference)
  expect_true(des11_13$replicate_test)
  expect_equal(des11_13$reps_reference, 2)
  expect_equal(des11_13$reps_test, 1)
  expect_identical(des11_13$n_replicated_reference, 13L)
  expect_identical(des11_13$n_replicated_test, 11L)
  expect_identical(des11_13$feasible, all_true)

  # Non-replicate designs with fewer than 12 subjects never warn.
  d_2x2 <- make_be_sequences(list(TR = c("T", "R"), RT = c("R", "T")), c(4L, 4L))
  expect_no_warning(
    des_2x2 <- be_design(d_2x2, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des_2x2$design, "2x2x2")
  expect_identical(des_2x2$n_replicated_reference, 0L)
  expect_identical(des_2x2$n_replicated_test, 0L)

  d_par <- make_be_sequences(list(R = "R", T = "T"), c(4L, 4L))
  expect_no_warning(
    des_par <- be_design(d_par, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des_par$design, "parallel")
  expect_identical(des_par$n_replicated_reference, 0L)
  expect_identical(des_par$n_replicated_test, 0L)
})

test_that("be_design enumerates sequence sets with exact design, counts, and feasibility", {
  f_full <- c(abe = TRUE, abel = TRUE, rsabe = TRUE, ntid = TRUE, hvntid = TRUE)
  f_part <- c(abe = TRUE, abel = TRUE, rsabe = TRUE, ntid = FALSE, hvntid = FALSE)
  f_abe <- c(abe = TRUE, abel = FALSE, rsabe = FALSE, ntid = FALSE, hvntid = FALSE)

  cases <- list(
    list(
      label = "TRTR/RTRT (6+6)",
      seqs = list(TRTR = c("T", "R", "T", "R"), RTRT = c("R", "T", "R", "T")),
      n_per = c(6L, 6L),
      design = "full_replicate",
      n_rep_ref = 12L, n_rep_test = 12L, reps_ref = 2, reps_test = 2,
      feasible = f_full, warn = FALSE
    ),
    list(
      label = "TRT/RTR (12+12)",
      seqs = list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")),
      n_per = c(12L, 12L),
      design = "full_replicate",
      n_rep_ref = 12L, n_rep_test = 12L, reps_ref = 1.5, reps_test = 1.5,
      feasible = f_full, warn = FALSE
    ),
    list(
      label = "TRT/RTR (5+5)",
      seqs = list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")),
      n_per = c(5L, 5L),
      design = "full_replicate",
      n_rep_ref = 5L, n_rep_test = 5L, reps_ref = 1.5, reps_test = 1.5,
      feasible = f_full, warn = TRUE
    ),
    list(
      label = "TRR/RTR/RRT (4+4+4)",
      seqs = list(
        TRR = c("T", "R", "R"), RTR = c("R", "T", "R"), RRT = c("R", "R", "T")
      ),
      n_per = c(4L, 4L, 4L),
      design = "partial_replicate",
      n_rep_ref = 12L, n_rep_test = 0L, reps_ref = 2, reps_test = 1,
      feasible = f_part, warn = FALSE
    ),
    list(
      label = "TR/RT (6+6)",
      seqs = list(TR = c("T", "R"), RT = c("R", "T")),
      n_per = c(6L, 6L),
      design = "2x2x2",
      n_rep_ref = 0L, n_rep_test = 0L, reps_ref = 1, reps_test = 1,
      feasible = f_abe, warn = FALSE
    ),
    list(
      label = "Balaam TR/RT/TT/RR (12 each)",
      seqs = list(
        TR = c("T", "R"), RT = c("R", "T"),
        TT = c("T", "T"), RR = c("R", "R")
      ),
      n_per = c(12L, 12L, 12L, 12L),
      design = "2x2x2",
      n_rep_ref = 0L, n_rep_test = 0L, reps_ref = 1, reps_test = 1,
      feasible = f_abe, warn = FALSE
    ),
    list(
      label = "RR/TT (12+12)",
      seqs = list(RR = c("R", "R"), TT = c("T", "T")),
      n_per = c(12L, 12L),
      design = "parallel",
      n_rep_ref = 0L, n_rep_test = 0L, reps_ref = 1, reps_test = 1,
      feasible = f_abe, warn = FALSE
    ),
    list(
      label = "2-arm parallel R/T (6+6)",
      seqs = list(R = "R", T = "T"),
      n_per = c(6L, 6L),
      design = "parallel",
      n_rep_ref = 0L, n_rep_test = 0L, reps_ref = 0.5, reps_test = 0.5,
      feasible = f_abe, warn = FALSE
    ),
    list(
      label = "3-arm parallel R/T1/T2 (4+4+4)",
      seqs = list(R = "R", T1 = "T1", T2 = "T2"),
      n_per = c(4L, 4L, 4L),
      design = "other",
      n_rep_ref = 0L, n_rep_test = 0L, reps_ref = 0, reps_test = 0,
      feasible = f_abe, warn = FALSE
    )
  )

  for (cs in cases) {
    d <- make_be_sequences(cs$seqs, cs$n_per)
    if (cs$warn) {
      expect_warning(
        des <- be_design(d, "subject", "sequence", "period", "treatment", "R"),
        class = "pknca_warning_be_few_replicated_subjects"
      )
    } else {
      expect_no_warning(
        des <- be_design(d, "subject", "sequence", "period", "treatment", "R")
      )
    }
    expect_identical(des$design, cs$design, info = cs$label)
    expect_identical(des$n_replicated_reference, cs$n_rep_ref, info = cs$label)
    expect_identical(des$n_replicated_test, cs$n_rep_test, info = cs$label)
    expect_equal(des$reps_reference, cs$reps_ref, info = cs$label)
    expect_equal(des$reps_test, cs$reps_test, info = cs$label)
    expect_identical(des$feasible, cs$feasible, info = cs$label)
  }
})

test_that("be_design handles degenerate single-row and NA-treatment inputs", {
  all_false <- c(abe = FALSE, abel = FALSE, rsabe = FALSE, ntid = FALSE, hvntid = FALSE)

  d_one <- data.frame(subject = 1L, sequence = "R", period = 1L, treatment = "R")
  expect_no_warning(
    des_one <- be_design(d_one, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des_one$design, "other")
  expect_identical(des_one$n_replicated_reference, 0L)
  expect_identical(des_one$n_replicated_test, 0L)
  expect_equal(des_one$reps_reference, 1)
  expect_equal(des_one$reps_test, 0)
  expect_identical(des_one$feasible, all_false)

  d_na <- make_be_sequences(list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")), c(2L, 2L))
  d_na$treatment <- NA_character_
  d_na$treatment[1L] <- "R"
  expect_no_warning(
    des_na <- be_design(d_na, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des_na$design, "other")
  expect_false(des_na$replicate_reference)
  expect_false(des_na$replicate_test)
  expect_identical(des_na$n_replicated_reference, 0L)
  expect_identical(des_na$n_replicated_test, 0L)
  expect_equal(des_na$reps_reference, 0)
  expect_equal(des_na$reps_test, 0)
  expect_identical(des_na$feasible, all_false)

  # All-NA sequence column in a 3-arm parallel dataset falls back cleanly.
  d_par3 <- data.frame(
    subject = 1:9, sequence = NA_character_, period = 1L,
    treatment = rep(c("R", "T1", "T2"), 3L)
  )
  expect_no_warning(
    des_par3 <- be_design(d_par3, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des_par3$design, "other")
  expect_identical(des_par3$n_replicated_reference, 0L)
  expect_identical(des_par3$n_replicated_test, 0L)
  expect_identical(
    des_par3$feasible,
    c(abe = TRUE, abel = FALSE, rsabe = FALSE, ntid = FALSE, hvntid = FALSE)
  )
})

test_that("be_assess (EMA) runs ABEL on a TRT/RTR design with hand-checkable limits", {
  skip_if_no_be_mixed()

  set.seed(20261219)
  d <- make_be_sequences(
    list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")),
    c(12L, 12L)
  )
  swr_true <- sqrt(log(0.42^2 + 1))
  swt_true <- sqrt(log(0.35^2 + 1))
  subj_eff <- stats::rnorm(24L, sd = 0.35)
  d$PPTESTCD <- "cmax"
  d$PPORRESU <- "ng/mL"
  d$PPORRES <- exp(
    log(100) +
      subj_eff[d$subject] +
      ifelse(d$treatment == "T", log(1.06), 0) +
      stats::rnorm(nrow(d), sd = ifelse(d$treatment == "R", swr_true, swt_true))
  )

  expect_no_warning(
    res <- be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", regulator = "EMA"
    )
  )
  expect_identical(res$design, "full_replicate")
  expect_identical(res$rule, "ABEL")
  expect_identical(res$n, 24L)
  expect_true(res$ci_upper > 125)
  expect_true(res$pass)

  # Hand-check swR directly from the 12 RTR subjects' period 3 - period 1 log
  # differences, and verify the EMA ABEL limits against it.
  rtr <- d[d$sequence == "RTR" & d$treatment == "R", ]
  swr_hand <- stats::sd(log(rtr$PPORRES[rtr$period == 3L]) - log(rtr$PPORRES[rtr$period == 1L])) / sqrt(2)
  cvwr_hand <- sqrt(exp(swr_hand^2) - 1) * 100
  swr_eff <- min(swr_hand, sqrt(log(1 + 0.50^2)))
  lim_hand <- exp(c(-1, 1) * 0.76 * swr_eff) * 100

  expect_equal(res$swr, swr_hand, tolerance = 1e-12)
  expect_equal(res$cvwr_percent, cvwr_hand, tolerance = 1e-10)
  expect_equal(c(res$limit_lower, res$limit_upper), lim_hand, tolerance = 1e-10)
  expect_equal(res$limit_lower, 69.83678198, tolerance = 1e-6)
  expect_equal(res$limit_upper, 143.19101936, tolerance = 1e-6)

  # Independent lmer + emmeans check for GMR and 90% CI.
  d_fit <- d
  d_fit$treatment <- factor(d_fit$treatment, levels = c("R", "T"))
  d_fit$period <- factor(d_fit$period)
  d_fit$sequence <- factor(d_fit$sequence)
  d_fit$subject <- factor(d_fit$subject)
  fit <- lmerTest::lmer(log(PPORRES) ~ sequence + period + treatment + (1 | subject), data = d_fit)
  emm <- emmeans::emmeans(fit, ~treatment, lmer.df = "satterthwaite")
  ctr <- as.data.frame(summary(emmeans::contrast(emm, "trt.vs.ctrl1"), infer = TRUE, level = 0.90))
  expect_equal(res$gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-8)
  expect_equal(res$ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-8)
  expect_equal(res$ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-8)
})

test_that("a covariate aliased with treatment in only one reference-test pair is an error", {
  d <- generate_be_parallel()
  # Site C appears only in T1 among the R/T1 pair, so within that pair it is the
  # treatment, but T2 has sites A and C, so the three-arm model is estimable.
  d$SITE <- NA_character_
  d$SITE[d$treatment == "R"] <- rep(c("A", "B"), length.out = sum(d$treatment == "R"))
  d$SITE[d$treatment == "T1"] <- "C"
  d$SITE[d$treatment == "T2"] <- rep(c("A", "C"), length.out = sum(d$treatment == "T2"))
  ds <- be_dataset(d, "treatment", "R", "auclast", covariates = "SITE")
  expect_s3_class(
    be_fit_model_single(ds$data, "anova", scaling = FALSE, comparison = "all_arms")$model,
    "lm"
  )
  expect_error(
    be_fit_model_single(ds$data, "anova", scaling = FALSE),
    regexp = "when comparing test 'T1' with reference 'R'",
    class = "pknca_error_be_covariate_aliased"
  )
  expect_error(
    be_assess(d, "treatment", "R", "auclast", covariates = "SITE"),
    regexp = "when comparing test 'T1' with reference 'R'",
    class = "pknca_error_be_covariate_aliased"
  )
  # All-arms model is estimable because T2 shares sites with R and T1.
  res_all <- be_assess(
    d, "treatment", "R", "auclast",
    covariates = "SITE", comparison = "all_arms"
  )
  expect_identical(res_all$test, c("T1", "T2"))
  expect_true(all(is.finite(res_all$gmr_percent)))
})

test_that("be_compare raises input errors directly instead of skipping every framework", {
  d <- generate_be_parallel()
  regs <- c("ABE", "descriptive")
  expect_no_warning(
    expect_error(be_compare(d, "treatment", "R", "auclast", regulators = regs, covariates = "AGE"), "AGE")
  )
  expect_no_warning(
    expect_error(
      be_compare(d, "treatment", "R", "auclast", regulators = regs, heteroscedastic = "yes"),
      "heteroscedastic"
    )
  )
  expect_no_warning(
    expect_error(be_compare(d, "treatment", "R", "auclast", regulators = c("ABE", "XYZ")), "XYZ")
  )
  expect_no_warning(
    expect_error(be_compare(d, "treatment", "R", "auclast", regulators = regs, model_type = "glm"), "glm")
  )
  expect_no_warning(
    expect_error(be_compare(d, "treatment", "R", "auclast", regulators = regs, alpha = 2), "alpha")
  )
  expect_no_warning(
    expect_error(
      be_compare(d, "treatment", "Z", "auclast", regulators = regs),
      class = "pknca_error_be_dataset_ref_not_found"
    )
  )
  expect_no_warning(
    expect_error(
      be_compare(
        d, "treatment", "R", "auclast",
        regulators = regs, comparison = "bad"
      ),
      class = "pknca_error_be_comparison_invalid"
    )
  )
})

test_that("be_fit_model_single() refuses a scaling that is not one TRUE or FALSE", {
  ds <- be_dataset(generate_be_williams(), "treatment", "R", "auclast")
  expect_error(be_fit_model_single(ds$data, "anova", scaling = NA), class = "pknca_error_be_scaling_invalid")
  expect_error(be_fit_model_single(ds$data, "anova", scaling = c(TRUE, FALSE)), class = "pknca_error_be_scaling_invalid")
})

test_that("a BE column given as more than one name is refused, and an empty one is searched for", {
  d <- generate_be_williams()
  expect_error(
    be_dataset(d, "treatment", "R", "auclast", subject = c("subject", "period")),
    class = "pknca_error_be_column_invalid"
  )
  expect_error(
    be_dataset(d, "treatment", "R", "auclast", period = 1),
    class = "pknca_error_be_column_invalid"
  )
  expect_equal(
    be_dataset(d, "treatment", "R", "auclast", subject = character(0)),
    be_dataset(d, "treatment", "R", "auclast")
  )
})

test_that("be_fit_model_single() names a scaling it refuses and keeps a number as before", {
  ds <- be_dataset(generate_be_williams(), "treatment", "R", "auclast")
  expect_error(
    be_fit_model_single(ds$data, "anova", scaling = NA),
    class = "pknca_error_be_scaling_invalid",
    regexp = "Assertion on 'scaling' failed: Must be TRUE or FALSE (one logical value or number, not NA).",
    fixed = TRUE
  )
  expect_error(
    be_dataset(generate_be_williams(), "treatment", "R", "auclast", subject = c("subject", "period")),
    class = "pknca_error_be_column_invalid",
    regexp = "Assertion on 'subject' failed",
    fixed = TRUE
  )
  skip_if_no_be_mixed()
  expect_equal(
    be_extract_param(be_fit_model_single(ds$data, "anova", scaling = 1), ds$data),
    be_extract_param(be_fit_model_single(ds$data, "anova", scaling = TRUE), ds$data)
  )
})

test_that("be_dataset() of results without groups looks for the subject column by name", {
  o_nca <-
    pk.nca(PKNCAdata(
      PKNCAconc(data.frame(time = c(0, 1, 2, 4), conc = c(0, 4, 3, 1)), conc ~ time),
      intervals = data.frame(start = 0, end = 4, cmax = TRUE)
    ))
  expect_equal(as_PKNCAconc(o_nca)$columns$subject, character(0))
  expect_error(
    be_dataset(o_nca, reference_col = "start", reference_value = 0, endpoints = "cmax"),
    class = "pknca_error_be_subject_column_not_found",
    regexp = "tried: USUBJID, subject, Subject, ID, id",
    fixed = TRUE
  )
})

test_that("be_design calls RR/TT parallel with a repeated-measures model", {
  d_rrtt <- make_be_sequences(
    list(RR = c("R", "R"), TT = c("T", "T")), c(12L, 12L)
  )
  des <- be_design(d_rrtt, "subject", "sequence", "period", "treatment", "R")
  expect_identical(des$design, "parallel")
  expect_false(des$replicate_reference)
  expect_false(des$replicate_test)
  # Two measurements per subject: the subject is a random effect
  expect_identical(des$recommended_model_type, "lmer")
})

test_that("be_compare collapses pknca_warning_be_few_replicated_subjects to one warning", {
  skip_if_no_be_mixed()

  set.seed(20261219)
  d5 <- make_be_sequences(
    list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")),
    c(5L, 5L)
  )
  subj_eff <- stats::rnorm(10L, sd = 0.35)
  d5$PPTESTCD <- "cmax"
  d5$PPORRESU <- "ng/mL"
  d5$PPORRES <- exp(
    log(100) +
      subj_eff[d5$subject] +
      ifelse(d5$treatment == "T", log(1.05), 0) +
      stats::rnorm(nrow(d5), sd = 0.25)
  )

  cmp_out <- collect_warnings(
    be_compare(
      d5, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax"
    )
  )
  few_cmp <- vapply(
    cmp_out$warnings, inherits, logical(1),
    what = "pknca_warning_be_few_replicated_subjects"
  )
  expect_identical(sum(few_cmp), 1L)
  expect_identical(cmp_out$value$regulator, c("ABE", "EMA", "HC", "GCC", "FDA"))

  # Without units, both collapsed warnings fire once each.
  d5_no_u <- d5
  d5_no_u$PPORRESU <- NULL
  cmp_no_u <- collect_warnings(
    be_compare(
      d5_no_u, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax"
    )
  )
  expect_identical(
    sum(vapply(
      cmp_no_u$warnings, inherits, logical(1),
      what = "pknca_warning_be_few_replicated_subjects"
    )),
    1L
  )
  expect_identical(
    sum(vapply(
      cmp_no_u$warnings, inherits, logical(1),
      what = "pknca_warning_be_units_missing"
    )),
    1L
  )

  # be_assess() still emits the warning once.
  assess_out <- collect_warnings(
    be_assess(
      d5, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", regulator = "EMA"
    )
  )
  few_assess <- vapply(
    assess_out$warnings, inherits, logical(1),
    what = "pknca_warning_be_few_replicated_subjects"
  )
  expect_identical(sum(few_assess), 1L)
})

test_that("be_assess fits RR/TT repeated-measures parallel data with exact GMR", {
  skip_if_no_be_mixed()

  d_rrtt <- make_be_sequences(
    list(RR = c("R", "R"), TT = c("T", "T")), c(12L, 12L)
  )
  # Balanced subject and period offsets summing to 0 per arm so the closed-form
  # GMR is exactly 112.5% and the 90% CI matches the pooled two-sample t-test
  # on subject mean log-values.
  subj_off <- c(
    -0.30, -0.25, -0.20, -0.15, -0.10, -0.05,
    0.05, 0.10, 0.15, 0.20, 0.25, 0.30
  )
  arm_idx <- ((d_rrtt$subject - 1L) %% 12L) + 1L
  per_eff <- ifelse(d_rrtt$period == 2L, 0.10, 0)
  within_off <- ifelse(arm_idx %% 2L == 1L, 0.04, -0.04) *
    ifelse(d_rrtt$period == 1L, 1, -1)
  d_rrtt$PPTESTCD <- "cmax"
  d_rrtt$PPORRESU <- "ng/mL"
  d_rrtt$PPORRES <- exp(
    log(100) +
      ifelse(d_rrtt$treatment == "T", log(1.125), 0) +
      subj_off[arm_idx] +
      per_eff +
      within_off
  )

  res_seq <- be_assess(
    d_rrtt, reference_col = "treatment", reference_value = "R",
    endpoints = "cmax"
  )
  d_rrtt_noseq <- d_rrtt
  d_rrtt_noseq$sequence <- NULL
  res_noseq <- be_assess(
    d_rrtt_noseq, reference_col = "treatment", reference_value = "R",
    endpoints = "cmax"
  )

  expect_equal(as.data.frame(res_seq), as.data.frame(res_noseq))
  expect_identical(res_seq$design, "parallel")
  expect_identical(res_seq$model_type, "lmer")
  expect_identical(res_seq$n, 24L)
  expect_identical(res_seq$rule, "ABE")
  expect_true(is.na(res_seq$swr))
  expect_equal(res_seq$gm_reference, 100 * exp(0.05), tolerance = 1e-10)
  expect_equal(res_seq$gm_test, 112.5 * exp(0.05), tolerance = 1e-10)
  expect_equal(res_seq$gmr_percent, 112.5, tolerance = 1e-10)

  subj_means <- tapply(log(d_rrtt$PPORRES), d_rrtt$subject, mean)
  subj_trt <- tapply(d_rrtt$treatment, d_rrtt$subject, `[`, 1L)
  tt <- stats::t.test(
    subj_means[subj_trt == "T"], subj_means[subj_trt == "R"],
    var.equal = TRUE, conf.level = 0.90
  )
  expect_equal(
    c(res_seq$ci_lower, res_seq$ci_upper),
    exp(tt$conf.int[1:2]) * 100,
    tolerance = 1e-8
  )

  # Heteroscedastic nlme also fits cleanly with and without sequence.
  res_nlme <- be_assess(
    d_rrtt, reference_col = "treatment", reference_value = "R",
    endpoints = "cmax", heteroscedastic = TRUE
  )
  res_nlme_noseq <- be_assess(
    d_rrtt_noseq, reference_col = "treatment", reference_value = "R",
    endpoints = "cmax", heteroscedastic = TRUE
  )
  expect_identical(res_nlme$model_type, "nlme")
  expect_equal(as.data.frame(res_nlme), as.data.frame(res_nlme_noseq))
  expect_equal(res_nlme$gmr_percent, 112.5, tolerance = 1e-8)

  # Reference-scaled frameworks remain infeasible on RR/TT.
  expect_error(
    be_assess(
      d_rrtt, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", regulator = "EMA"
    ),
    class = "pknca_error_be_infeasible_design"
  )

  # Single-sequence within-formulation ISC variance computes exact within-subject SD.
  wv_isc <- be_within_var(
    d_rrtt, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "isc", sequence = "sequence"
  )
  r_rows <- d_rrtt[d_rrtt$treatment == "R", ]
  d_ref <- log(r_rows$PPORRES[r_rows$period == 2L]) -
    log(r_rows$PPORRES[r_rows$period == 1L])
  expect_equal(wv_isc$swR, stats::sd(d_ref) / sqrt(2), tolerance = 1e-12)
  expect_equal(wv_isc$df_wR, 11)

  # A single replicated subject leaves 0 residual degrees of freedom.
  d_one_subj <- d_rrtt[d_rrtt$subject %in% c(1L, 13L), ]
  wv_one <- be_within_var(
    d_one_subj, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "isc", sequence = "sequence"
  )
  expect_identical(c(wv_one$df_wR, wv_one$df_wT), c(0, 0))
  expect_true(is.na(wv_one$swR) && is.na(wv_one$swT))
})

test_that("be_design handles dropouts, unbalanced partial replicates, and NA period/treatment rows", {
  f_full <- c(abe = TRUE, abel = TRUE, rsabe = TRUE, ntid = TRUE, hvntid = TRUE)
  f_part <- c(abe = TRUE, abel = TRUE, rsabe = TRUE, ntid = FALSE, hvntid = FALSE)

  # Subject 1 (in TRT) drops out after period 1: 12 TRT + 12 RTR still has 12
  # replicated reference subjects and 11 replicated test subjects.
  d_drop <- make_be_sequences(
    list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")), c(12L, 12L)
  )
  d_drop <- d_drop[!(d_drop$subject == 1L & d_drop$period > 1L), ]
  for (seq_arg in c("sequence", NA_character_)) {
    expect_no_warning(
      des_drop <- be_design(
        d_drop, "subject", seq_arg, "period", "treatment", "R"
      )
    )
    expect_identical(des_drop$design, "full_replicate")
    expect_identical(des_drop$n_replicated_reference, 12L)
    expect_identical(des_drop$n_replicated_test, 11L)
    expect_equal(des_drop$reps_reference, 1.5)
    expect_equal(des_drop$reps_test, 1)
    expect_false(des_drop$balanced)
    expect_identical(des_drop$feasible, f_full)
  }

  # Unbalanced partial replicate (3/9/14 in TRR/RTR/RRT): 26 replicated R.
  d_part <- make_be_sequences(
    list(TRR = c("T", "R", "R"), RTR = c("R", "T", "R"), RRT = c("R", "R", "T")),
    c(3L, 9L, 14L)
  )
  expect_no_warning(
    des_part <- be_design(
      d_part, "subject", "sequence", "period", "treatment", "R"
    )
  )
  expect_identical(des_part$design, "partial_replicate")
  expect_identical(des_part$n_replicated_reference, 26L)
  expect_identical(des_part$n_replicated_test, 0L)
  expect_equal(des_part$reps_reference, 2)
  expect_equal(des_part$reps_test, 1)
  expect_false(des_part$balanced)
  expect_identical(des_part$feasible, f_part)

  # A row with an NA period keeps all treatment counts and adds NA as a period.
  d_naper <- make_be_sequences(
    list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")), c(12L, 12L)
  )
  d_naper$period[1L] <- NA_integer_
  expect_no_warning(
    des_naper <- be_design(
      d_naper, "subject", "sequence", "period", "treatment", "R"
    )
  )
  expect_identical(des_naper$design, "full_replicate")
  expect_identical(des_naper$n_periods, 4L)
  expect_identical(des_naper$n_replicated_reference, 12L)
  expect_identical(des_naper$n_replicated_test, 12L)
  expect_equal(des_naper$reps_reference, 1.5)
  expect_equal(des_naper$reps_test, 1.5)
  expect_identical(des_naper$feasible, f_full)

  # A row with an NA treatment (subject 1's period 1 T) drops that subject's
  # test replication count from 12 to 11 while keeping design full_replicate.
  d_natrt <- make_be_sequences(
    list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")), c(12L, 12L)
  )
  d_natrt$treatment[1L] <- NA_character_
  expect_no_warning(
    des_natrt <- be_design(
      d_natrt, "subject", "sequence", "period", "treatment", "R"
    )
  )
  expect_identical(des_natrt$design, "full_replicate")
  expect_identical(des_natrt$n_treatments, 2L)
  expect_identical(des_natrt$n_replicated_reference, 12L)
  expect_identical(des_natrt$n_replicated_test, 11L)
  expect_equal(des_natrt$reps_reference, 1.5)
  expect_equal(des_natrt$reps_test, 1)
  expect_identical(des_natrt$feasible, f_full)
})

test_that(".be_abort_model_failed re-signals pknca_error_* and wraps model errors", {
  ds_ep <- data.frame(PPTESTCD = "auclast", stringsAsFactors = FALSE)
  cnd_pknca <- rlang::error_cnd(
    class = "pknca_error_be_covariate_aliased",
    message = "covariate aliased"
  )
  err_pass <- expect_error(
    PKNCA:::.be_abort_model_failed(
      cnd_pknca, ds_ep,
      model = "The mixed model (lme4::lmer())",
      class = "pknca_error_be_lmer_failed"
    ),
    regexp = "covariate aliased",
    fixed = TRUE,
    class = "pknca_error_be_covariate_aliased"
  )
  expect_false(inherits(err_pass, "pknca_error_be_lmer_failed"))
  expect_false(inherits(err_pass, "pknca_error_be_model_failed"))

  cnd_other <- simpleError("singularity failure")
  err_wrap <- expect_error(
    PKNCA:::.be_abort_model_failed(
      cnd_other, ds_ep,
      model = "The mixed model (lme4::lmer())",
      class = "pknca_error_be_lmer_failed"
    ),
    regexp = "The mixed model (lme4::lmer()) for endpoint auclast could not be fit, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_lmer_failed"
  )
  expect_s3_class(err_wrap, "pknca_error_be_model_failed")
  expect_s3_class(err_wrap, "pknca_error_be_not_estimable")
  expect_identical(err_wrap$parent, cnd_other)

  # Without endpoint metadata (NULL, missing PPTESTCD, or NA/empty PPTESTCD),
  # the message omits "for endpoint ...".
  for (ds_empty in list(
    NULL,
    data.frame(x = 1),
    data.frame(PPTESTCD = c(NA_character_, ""), stringsAsFactors = FALSE)
  )) {
    err_no_ep <- expect_error(
      PKNCA:::.be_abort_model_failed(
        cnd_other, ds_empty,
        model = "The linear model (stats::lm())",
        class = "pknca_error_be_lm_failed"
      ),
      regexp = "The linear model (stats::lm()) could not be fit, so the comparison cannot be estimated.",
      fixed = TRUE,
      class = "pknca_error_be_lm_failed"
    )
    expect_s3_class(err_no_ep, "pknca_error_be_model_failed")
    expect_s3_class(err_no_ep, "pknca_error_be_not_estimable")
    expect_identical(err_no_ep$parent, cnd_other)
  }
})

test_that(".be_format_table rounds numeric columns and formats criterion", {
  d <- data.frame(
    endpoint = c("auclast", "cmax"),
    n = c(24L, 24L),
    gm_reference = c(100.126, NA_real_),
    gmr_percent = c(102.2195, 98.7654),
    ci_lower = c(95.1234, 91.1111),
    ci_upper = c(109.8765, 107.2222),
    swr = c(0.34567, NA_real_),
    criterion = c(-0.0123456, NA_real_),
    pass = c(TRUE, FALSE),
    stringsAsFactors = FALSE
  )
  fmt_default <- PKNCA:::.be_format_table(d)
  expect_identical(fmt_default$endpoint, c("auclast", "cmax"))
  expect_identical(fmt_default$n, c(24L, 24L))
  expect_identical(fmt_default$pass, c(TRUE, FALSE))
  expect_equal(fmt_default$gm_reference, c(100.13, NA_real_))
  expect_equal(fmt_default$gmr_percent, c(102.22, 98.77))
  expect_equal(fmt_default$ci_lower, c(95.12, 91.11))
  expect_equal(fmt_default$ci_upper, c(109.88, 107.22))
  expect_equal(fmt_default$swr, c(0.35, NA_real_))
  expect_equal(fmt_default$criterion, c(-0.01235, NA_real_))

  fmt_three <- PKNCA:::.be_format_table(d, digits = 3)
  expect_equal(fmt_three$swr, c(0.346, NA_real_))
  expect_equal(fmt_three$criterion, c(-0.01235, NA_real_))

  d_no_crit <- d[1L, c("endpoint", "gmr_percent")]
  fmt_no_crit <- PKNCA:::.be_format_table(d_no_crit)
  expect_identical(names(fmt_no_crit), c("endpoint", "gmr_percent"))
  expect_equal(fmt_no_crit$gmr_percent, 102.22)

  d_empty <- d[0L, ]
  fmt_empty <- PKNCA:::.be_format_table(d_empty)
  expect_identical(nrow(fmt_empty), 0L)
  expect_identical(names(fmt_empty), names(d))
})

make_be_1seq_2x2 <- function() {
  subj_eff <- c(
    -0.28, -0.22, -0.18, -0.12, -0.07, -0.02,
     0.02,  0.07,  0.12,  0.18,  0.22,  0.28
  )
  diff_off <- c(
    -0.10,  0.08, -0.06,  0.12, -0.04,  0.02,
     0.06, -0.08,  0.04, -0.12,  0.10, -0.02
  )
  data.frame(
    subject = rep(1:12, each = 2L),
    period = rep(1:2, 12L),
    treatment = rep(c("R", "T"), 12L),
    PPTESTCD = "auclast",
    PPORRES = exp(
      log(100) +
        rep(subj_eff, each = 2L) +
        rep(c(0, log(1.10)), 12L) +
        as.vector(rbind(rep(0, 12L), diff_off))
    ),
    PPORRESU = "hr*ng/mL",
    stringsAsFactors = FALSE
  )
}

test_that("be_assess warns when treatment is aliased with period and keeps the CI", {
  skip_if_no_be_mixed()

  d_1seq <- make_be_1seq_2x2()

  # One-sequence 2x2 warns once with pknca_warning_be_trt_aliased_period, does
  # not muffle lme4's rank-deficiency message, and returns the exact ratio/CI.
  out_1seq <- NULL
  expect_message(
    out_1seq <- collect_warnings(
      be_assess(d_1seq, "treatment", "R", "auclast")
    ),
    regexp = "rank deficient"
  )
  alias_warn <- vapply(
    out_1seq$warnings, inherits, logical(1),
    what = "pknca_warning_be_trt_aliased_period"
  )
  expect_identical(sum(alias_warn), 1L)
  expect_match(
    conditionMessage(out_1seq$warnings[[which(alias_warn)]]),
    "Endpoint 'auclast' ('T' vs 'R'): treatment cannot be separated from period",
    fixed = TRUE
  )

  res <- out_1seq$value
  expect_s3_class(res, "be_assess")
  expect_identical(res$design, "2x2x2")
  expect_identical(res$model_type, "lmer")
  expect_equal(res$gm_reference, 100, tolerance = 1e-8)
  expect_equal(res$gm_test, 110, tolerance = 1e-8)
  expect_equal(res$gmr_percent, 110, tolerance = 1e-8)
  expect_equal(res$ci_lower, 105.45719761, tolerance = 1e-6)
  expect_equal(res$ci_upper, 114.73849367, tolerance = 1e-6)
  expect_true(res$pass)

  # Paths that error without reporting a ratio do not signal the warning.
  expect_no_warning(
    expect_error(
      be_assess(d_1seq, "treatment", "R", "auclast", model_type = "anova"),
      class = "pknca_error_be_trt_not_estimable"
    )
  )
  expect_no_warning(
    expect_error(
      be_assess(d_1seq, "treatment", "R", "auclast", model_type = "anova"),
      class = "pknca_error_be_not_estimable"
    )
  )
  expect_no_warning(
    expect_error(
      be_assess(d_1seq, "treatment", "R", "auclast", model_type = "isc"),
      class = "pknca_error_be_trt_not_estimable"
    )
  )
  expect_no_warning(
    expect_error(
      be_assess(d_1seq, "treatment", "R", "auclast", model_type = "isc"),
      class = "pknca_error_be_not_estimable"
    )
  )
  expect_no_warning(
    expect_error(
      be_assess(d_1seq, "treatment", "R", "auclast", model_type = "nlme"),
      regexp = "Singularity in backsolve"
    )
  )

  # The same data with two sequences (half RT, half TR) gives no warning.
  d_2seq <- d_1seq
  tr_rows <- d_2seq$subject >= 7L
  d_2seq$treatment[tr_rows] <- ifelse(
    d_2seq$period[tr_rows] == 1L, "T", "R"
  )
  expect_no_warning(
    res_2seq_noseq <- be_assess(d_2seq, "treatment", "R", "auclast")
  )
  expect_s3_class(res_2seq_noseq, "be_assess")
  d_2seq$sequence <- ifelse(d_2seq$subject <= 6L, "RT", "TR")
  expect_no_warning(
    res_2seq <- be_assess(d_2seq, "treatment", "R", "auclast")
  )
  expect_s3_class(res_2seq, "be_assess")
})

test_that("be_assess warns once for an aliased pair in a multi-arm pairwise comparison", {
  skip_if_no_be_mixed()

  subj_eff <- c(
    -0.28, -0.22, -0.18, -0.12, -0.07, -0.02,
     0.02,  0.07,  0.12,  0.18,  0.22,  0.28
  )
  eps3 <- c(
    -0.04, 0.03, 0.01,  0.02, -0.05, 0.03,  -0.01, 0.04, -0.03,
     0.05, -0.02, -0.03, -0.03, 0.01, 0.02,  0.01, -0.01, 0.00,
     0.03, -0.02, -0.01, -0.04, 0.05, -0.01,  0.02, -0.03, 0.01,
    -0.02, 0.04, -0.02,  0.01, -0.04, 0.03,  0.00, 0.00, 0.00
  )
  # T1 is given only in period 2 (aliased with period vs R), while T2 vs R is a
  # clean two-sequence crossover in periods 1 and 3.
  d3 <- rbind(
    data.frame(
      subject = rep(1:6, each = 3L),
      sequence = "RT1T2",
      period = rep(1:3, 6L),
      treatment = rep(c("R", "T1", "T2"), 6L),
      stringsAsFactors = FALSE
    ),
    data.frame(
      subject = rep(7:12, each = 3L),
      sequence = "T2T1R",
      period = rep(1:3, 6L),
      treatment = rep(c("T2", "T1", "R"), 6L),
      stringsAsFactors = FALSE
    )
  )
  d3$PPTESTCD <- "auclast"
  d3$PPORRESU <- "hr*ng/mL"
  d3$PPORRES <- exp(
    log(100) +
      subj_eff[d3$subject] +
      ifelse(
        d3$treatment == "T1", log(1.08),
        ifelse(d3$treatment == "T2", log(1.04), 0)
      ) +
      ifelse(d3$period == 2L, 0.05, ifelse(d3$period == 3L, -0.03, 0)) +
      eps3
  )

  out <- suppressMessages(
    collect_warnings(
      be_assess(d3, "treatment", "R", "auclast", comparison = "pairwise")
    )
  )
  alias_idx <- which(vapply(
    out$warnings, inherits, logical(1),
    what = "pknca_warning_be_trt_aliased_period"
  ))
  expect_identical(length(alias_idx), 1L)
  msg <- conditionMessage(out$warnings[[alias_idx]])
  expect_match(msg, "Endpoint 'auclast' ('T1' vs 'R')", fixed = TRUE)
  expect_false(grepl("T2", msg, fixed = TRUE))

  res <- out$value
  expect_identical(res$test, c("T1", "T2"))
  expect_equal(res$gmr_percent, c(115.25317463, 104), tolerance = 1e-6)
  expect_equal(res$ci_lower, c(111.84063541, 101.91376024), tolerance = 1e-6)
  expect_equal(res$ci_upper, c(118.76983902, 106.12894642), tolerance = 1e-6)
})

test_that("be_assess and be_compare warn once on a one-sequence replicate design", {
  skip_if_no_be_mixed()

  set.seed(123)
  d_rtrt <- data.frame(
    subject = rep(1:12, each = 4L),
    sequence = "RTRT",
    period = rep(1:4, 12L),
    treatment = rep(c("R", "T", "R", "T"), 12L),
    PPTESTCD = "cmax",
    PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )
  subj_eff <- stats::rnorm(12L, sd = 0.3)
  d_rtrt$PPORRES <- exp(
    log(100) +
      ifelse(d_rtrt$treatment == "T", 0.05, 0) +
      subj_eff[d_rtrt$subject] +
      stats::rnorm(nrow(d_rtrt), sd = 0.45)
  )

  # EMA defaults to fixed-effects ANOVA, which refuses an aliased treatment.
  expect_error(
    be_assess(d_rtrt, "treatment", "R", "cmax", regulator = "EMA"),
    class = "pknca_error_be_trt_not_estimable"
  )

  # Explicit model_type = "lmer" on EMA (and GCC's default lmer) warn once.
  for (rg in c("EMA", "GCC")) {
    ab_out <- suppressMessages(
      collect_warnings(
        be_assess(
          d_rtrt, "treatment", "R", "cmax",
          regulator = rg,
          model_type = if (rg == "EMA") "lmer" else NULL
        )
      )
    )
    expect_identical(
      sum(vapply(
        ab_out$warnings, inherits, logical(1),
        what = "pknca_warning_be_trt_aliased_period"
      )),
      1L,
      label = rg
    )
    expect_identical(ab_out$value$rule, "ABEL", label = rg)
  }

  # FDA RSABE path fits auxiliary lmer for arm means and must still warn once.
  fda_out <- suppressMessages(
    collect_warnings(
      be_assess(d_rtrt, "treatment", "R", "cmax", regulator = "FDA")
    )
  )
  expect_identical(
    sum(vapply(
      fda_out$warnings, inherits, logical(1),
      what = "pknca_warning_be_trt_aliased_period"
    )),
    1L
  )
  expect_identical(fda_out$value$rule, "RSABE")

  # be_compare collapses the warning across regulators to one.
  cmp_out <- suppressMessages(
    collect_warnings(
      be_compare(
        d_rtrt, "treatment", "R", "cmax",
        regulators = c("ABE", "GCC", "FDA")
      )
    )
  )
  expect_identical(
    sum(vapply(
      cmp_out$warnings, inherits, logical(1),
      what = "pknca_warning_be_trt_aliased_period"
    )),
    1L
  )
  expect_identical(cmp_out$value$regulator, c("ABE", "GCC", "FDA"))

  # Low-variability one-sequence replicate: unscaled FDA/NTID and ABE + isc
  # error without reporting a ratio, so they emit no period-aliasing warning.
  d_rtrt_lo <- d_rtrt
  set.seed(123)
  subj_lo <- stats::rnorm(12L, sd = 0.3)
  d_rtrt_lo$PPORRES <- exp(
    log(100) +
      ifelse(d_rtrt_lo$treatment == "T", 0.05, 0) +
      subj_lo[d_rtrt_lo$subject] +
      stats::rnorm(nrow(d_rtrt_lo), sd = 0.15)
  )
  expect_no_warning(
    expect_error(
      suppressMessages(
        be_assess(d_rtrt_lo, "treatment", "R", "cmax", regulator = "FDA")
      ),
      class = "pknca_error_be_fda_model_unavailable"
    )
  )
  expect_no_warning(
    expect_error(
      suppressMessages(
        be_assess(
          d_rtrt_lo, "treatment", "R", "cmax",
          regulator = "ABE", model_type = "isc"
        )
      ),
      class = "pknca_error_be_estimate_not_finite"
    )
  )
  expect_no_warning(
    expect_error(
      suppressMessages(
        be_assess(d_rtrt_lo, "treatment", "R", "cmax", regulator = "NTID")
      ),
      class = "pknca_error_be_fda_model_unavailable"
    )
  )
  # Descriptive + isc with failed FDA mixed model reports NA gmr_percent, so no
  # aliasing warning is signaled.
  expect_no_warning(
    desc_isc <- suppressMessages(
      be_assess(
        d_rtrt_lo, "treatment", "R", "cmax",
        regulator = "descriptive", model_type = "isc"
      )
    )
  )
  expect_true(is.na(desc_isc$gmr_percent))
  # be_compare() with FDA first (fails, populates lmer_cache) and ABE second
  # (succeeds from lmer_cache) still emits the aliasing warning once.
  cmp_lo <- suppressMessages(
    collect_warnings(
      be_compare(
        d_rtrt_lo, "treatment", "R", "cmax",
        regulators = c("FDA", "ABE")
      )
    )
  )
  expect_identical(cmp_lo$value$regulator, "ABE")
  expect_identical(
    sum(vapply(
      cmp_lo$warnings, inherits, logical(1),
      what = "pknca_warning_be_trt_aliased_period"
    )),
    1L
  )
  # be_compare() when every regulator fails re-signals the estimability error
  # and emits no period-aliasing warning.
  cmp_fail_out <- collect_warnings(
    expect_error(
      suppressMessages(
        be_compare(d_rtrt_lo, "treatment", "R", "cmax", regulators = "FDA")
      ),
      class = "pknca_error_be_fda_model_unavailable"
    )
  )
  expect_s3_class(cmp_fail_out$value, "pknca_error_be_not_estimable")
  expect_identical(
    sum(vapply(
      cmp_fail_out$warnings, inherits, logical(1),
      what = "pknca_warning_be_trt_aliased_period"
    )),
    0L
  )
})

test_that("parallel designs never signal pknca_warning_be_trt_aliased_period", {
  skip_if_not_installed("emmeans")

  d_par <- generate_be_parallel(
    effect = c(R = 0, T = log(1.10)), sd = c(R = 0.20, T = 0.30)
  )
  expect_no_warning(
    be_assess(d_par, "treatment", "R", "auclast")
  )
  expect_no_warning(
    be_assess(d_par, "treatment", "R", "auclast", model_type = "gls")
  )

  # Even if a parallel design carries distinct period labels per arm, period
  # does not enter the parallel model, so no aliasing warning is signaled.
  d_par_per <- d_par
  d_par_per$period <- ifelse(d_par_per$treatment == "R", 1L, 2L)
  expect_no_warning(
    be_assess(d_par_per, "treatment", "R", "auclast")
  )

  # Repeated-measures parallel design (RR/TT) compares arms in both periods.
  skip_if_no_be_mixed()
  d_rrtt <- make_be_sequences(
    list(RR = c("R", "R"), TT = c("T", "T")), c(12L, 12L)
  )
  set.seed(20261225)
  d_rrtt$PPTESTCD <- "auclast"
  d_rrtt$PPORRESU <- "hr*ng/mL"
  d_rrtt$PPORRES <- exp(
    log(100) + ifelse(d_rrtt$treatment == "T", log(1.05), 0) +
      stats::rnorm(nrow(d_rrtt), sd = 0.15)
  )
  expect_no_warning(
    be_assess(d_rrtt, "treatment", "R", "auclast")
  )
})

test_that(".be_trt_aliased_period handles degenerate inputs cleanly", {
  d_1seq <- make_be_1seq_2x2()
  ds <- be_dataset(d_1seq, "treatment", "R", "auclast")$data

  # Empty data frame
  expect_no_warning(
    expect_null(PKNCA:::.be_trt_aliased_period(ds[0L, ]))
  )
  # Single row
  expect_no_warning(
    expect_null(PKNCA:::.be_trt_aliased_period(ds[1L, ]))
  )
  # Single treatment
  expect_no_warning(
    expect_null(PKNCA:::.be_trt_aliased_period(ds[ds$.trt == "R", ]))
  )
  # All-NA period
  ds_naper <- ds
  ds_naper$.period <- factor(rep(NA_character_, nrow(ds_naper)))
  expect_no_warning(
    expect_null(PKNCA:::.be_trt_aliased_period(ds_naper))
  )
  # Aliased one-sequence design returns aliased arm(s) and reference level
  expect_no_warning(
    expect_equal(
      PKNCA:::.be_trt_aliased_period(PKNCA:::.be_prepare_model_data(ds)),
      list(aliased = "T", ref_level = "R")
    )
  )

  # Direct 3-stage pipeline warns only at be_table() when a ratio is reported.
  skip_if_no_be_mixed()
  expect_no_warning(
    fit_1seq <- suppressMessages(be_fit_model_single(ds, "lmer"))
  )
  expect_no_warning(
    p_1seq <- be_extract_param(fit_1seq, ds)
  )
  p_1seq$endpoint <- "auclast"
  expect_warning(
    tbl_1seq <- be_table(p_1seq, "ABE"),
    regexp = "Endpoint 'auclast' ('T' vs 'R')",
    fixed = TRUE,
    class = "pknca_warning_be_trt_aliased_period"
  )
  expect_equal(tbl_1seq$gmr_percent, 110, tolerance = 1e-8)

  # Missing endpoint label in a direct be_table() call uses fallback prefix.
  p_na_ep <- p_1seq
  p_na_ep$endpoint <- NA_character_
  expect_warning(
    be_table(p_na_ep, "ABE"),
    regexp = "Treatment comparison ('T' vs 'R')",
    fixed = TRUE,
    class = "pknca_warning_be_trt_aliased_period"
  )

  # Degenerate inputs to .be_signal_aliased_period() emit no warning.
  expect_no_warning(PKNCA:::.be_signal_aliased_period(tbl_1seq, NULL))
  expect_no_warning(PKNCA:::.be_signal_aliased_period(tbl_1seq[0L, ], attr(p_1seq, "aliased_period")))
  tbl_na <- tbl_1seq
  tbl_na$gmr_percent <- NA_real_
  expect_no_warning(PKNCA:::.be_signal_aliased_period(tbl_na, attr(p_1seq, "aliased_period")))
})

# Complete-subject crossover designs with 0 or 1 fixed-effects residual df:
# - `extra_df = FALSE`: two complete subjects (RT, TR), four rows for four
#   fixed-effect parameters (intercept, subject, period, treatment), 0 df.
# - `extra_df = TRUE`: three complete subjects across three periods
#   (RRT on periods 1-3, RT on 1-2, TR on 1 and 3), seven rows for six
#   fixed-effect parameters, 1 df.
make_be_zero_df_complete <- function(seed, extra_df = FALSE) {
  set.seed(seed)
  if (extra_df) {
    return(data.frame(
      subject = c(1, 1, 1, 2, 2, 3, 3),
      period = c(1, 2, 3, 1, 2, 1, 3),
      treatment = c("R", "R", "T", "R", "T", "T", "R"),
      PPTESTCD = "auclast",
      PPORRES = exp(stats::rnorm(7L, 4.6, 0.3)),
      PPORRESU = "h*ng/mL",
      stringsAsFactors = FALSE
    ))
  }
  data.frame(
    subject = c(1, 1, 2, 2),
    period = c(1, 2, 1, 2),
    treatment = c("R", "T", "T", "R"),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(4L, 4.6, 0.3)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
}

test_that("be_assess mixed models stop on zero within-subject df and match hand-calculated 3-subject CIs", {
  skip_if_no_be_mixed()

  anova_no_df_msg <- paste(
    "The confidence interval of treatment 'T' versus 'R' cannot be estimated:",
    "the fixed-effects ANOVA gives 0 degrees of freedom (too few observations)."
  )

  # Two complete subjects (RT, TR) leave 0 within-subject residual df: every
  # crossover model type stops with the same error class and message as anova,
  # with no convergence warnings, across seeds where lmer's Satterthwaite df
  # is below 1 (seed 3) or at least 1 (seeds 1 and 15).
  for (seed in c(1L, 3L, 15L)) {
    d2 <- make_be_zero_df_complete(seed)
    for (mt in c("anova", "lmer", "nlme", "isc")) {
      err_mt <- NULL
      expect_no_warning(
        err_mt <- expect_error(
          be_assess(d2, "treatment", "R", "auclast", model_type = mt),
          regexp = anova_no_df_msg,
          fixed = TRUE,
          class = "pknca_error_be_contrast_no_df",
          label = paste0("seed=", seed, " mt=", mt)
        )
      )
      expect_s3_class(err_mt, "pknca_error_be_no_df")
      expect_s3_class(err_mt, "pknca_error_be_not_estimable")
    }
  }

  # be_fit_models(), descriptive, be_compare(), and direct be_fit_model_single()
  # all stop with the same error and message on two complete subjects.
  d1 <- make_be_zero_df_complete(1L)
  expect_no_warning(expect_error(
    be_fit_models(d1, "treatment", "R", "auclast"),
    regexp = anova_no_df_msg,
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  ))
  expect_no_warning(expect_error(
    be_assess(d1, "treatment", "R", "auclast", regulator = "descriptive"),
    regexp = anova_no_df_msg,
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  ))
  for (regs in list(c("ABE", "EMA"), c("ABE", "descriptive"))) {
    expect_error(
      suppressWarnings(
        be_compare(d1, "treatment", "R", "auclast", regulators = regs)
      ),
      regexp = anova_no_df_msg,
      fixed = TRUE,
      class = "pknca_error_be_contrast_no_df",
      label = paste(regs, collapse = "+")
    )
  }
  expect_error(
    suppressWarnings(
      be_compare(d1, "treatment", "R", "auclast", regulators = c("ABE", "HC"))
    ),
    class = "pknca_error_be_no_frameworks"
  )
  ds1 <- be_dataset(d1, "treatment", "R", "auclast")$data
  for (mt in c("lmer", "nlme")) {
    expect_no_warning(expect_error(
      be_fit_model_single(ds1, model_type = mt),
      regexp = anova_no_df_msg,
      fixed = TRUE,
      class = "pknca_error_be_contrast_no_df",
      label = mt
    ))
  }

  # Two complete subjects plus incomplete subjects (1 dropout as in the
  # verification script, or 30 period-1-only dropouts): incomplete subjects are
  # excluded first, and every model type stops with the same error and message.
  set.seed(15L)
  d_2plus1 <- data.frame(
    subject = c(1, 1, 2, 2, 3),
    period = c(1, 2, 1, 2, 1),
    treatment = c("R", "T", "T", "R", "T"),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(5L, 4.6, 0.3)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  set.seed(1L)
  d_2plus30 <- data.frame(
    subject = c(1, 1, 2, 2, 3:32),
    period = c(1, 2, 1, 2, rep(1, 30)),
    treatment = c("R", "T", "T", "R", rep("R", 15), rep("T", 15)),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(34L, 4.6, 0.3)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  for (d_inc in list(d_2plus1, d_2plus30)) {
    for (mt in c("anova", "lmer", "nlme", "isc")) {
      expect_no_warning(expect_message(
        expect_error(
          be_assess(d_inc, "treatment", "R", "auclast", model_type = mt),
          regexp = anova_no_df_msg,
          fixed = TRUE,
          class = "pknca_error_be_contrast_no_df",
          label = paste0("nrow=", nrow(d_inc), " mt=", mt)
        ),
        class = "pknca_message_be_incomplete_subjects"
      ))
    }
    expect_message(
      expect_error(
        suppressWarnings(
          be_compare(
            d_inc, "treatment", "R", "auclast",
            regulators = c("ABE", "EMA", "descriptive")
          )
        ),
        regexp = anova_no_df_msg,
        fixed = TRUE,
        class = "pknca_error_be_contrast_no_df"
      ),
      class = "pknca_message_be_incomplete_subjects"
    )
  }

  # Three complete subjects in a 2x2 crossover with a period-varying covariate
  # consuming the last residual df: every model type stops with the same error.
  set.seed(1L)
  d_cov0 <- data.frame(
    subject = c(1, 1, 2, 2, 3, 3),
    period = c(1, 2, 1, 2, 1, 2),
    treatment = c("R", "T", "T", "R", "R", "T"),
    cov1 = c(1.0, 2.3, 1.5, 0.8, 2.1, 1.2),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(6L, 4.6, 0.3)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  for (mt in c("anova", "lmer", "nlme", "isc")) {
    expect_no_warning(expect_error(
      be_assess(
        d_cov0, "treatment", "R", "auclast",
        covariates = "cov1", model_type = mt
      ),
      regexp = anova_no_df_msg,
      fixed = TRUE,
      class = "pknca_error_be_contrast_no_df",
      label = mt
    ))
  }

  # Three complete subjects in a 2x2 crossover (2 RT, 1 TR) with exact
  # closed-form log-values (tau = 0.10, period2 = 0.05, subject effects
  # -0.5, +0.5, 0, symmetric within-subject residuals +/-0.05 on RT and 0 on TR):
  # sigma_e^2 = (d1 - d2)^2 / 4 = 0.01, sigma_b^2 = 0.495 > 0, df = 1,
  # SE(tau_hat) = sqrt(3/4 * 0.01) = sqrt(0.0075).  All four crossover model
  # types reproduce the hand-calculated GMR and 90% CI.
  y3 <- log(100) + c(
    -0.5 - 0.05,
    -0.5 + 0.10 + 0.05 + 0.05,
    0.5 + 0.05,
    0.5 + 0.10 + 0.05 - 0.05,
    0.0 + 0.10,
    0.0 + 0.05
  )
  d3_hand <- data.frame(
    subject = c(1, 1, 2, 2, 3, 3),
    sequence = c("RT", "RT", "RT", "RT", "TR", "TR"),
    period = c(1, 2, 1, 2, 1, 2),
    treatment = c("R", "T", "R", "T", "T", "R"),
    PPTESTCD = "auclast",
    PPORRES = exp(y3),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  tau_hand <- 0.10
  se_hand <- sqrt(0.0075)
  gmr_hand <- exp(tau_hand) * 100
  ci_hand <- exp(tau_hand + c(-1, 1) * stats::qt(0.95, df = 1) * se_hand) * 100
  tol_by_mt <- c(anova = 1e-10, isc = 1e-10, lmer = 1e-6, nlme = 1e-4)
  for (mt in names(tol_by_mt)) {
    res_mt <- be_assess(
      d3_hand, "treatment", "R", "auclast",
      model_type = mt
    )
    expect_identical(res_mt$n, 3L, label = mt)
    expect_equal(res_mt$gmr_percent, gmr_hand, tolerance = 1e-10, label = mt)
    expect_equal(
      res_mt$ci_lower, ci_hand[1L],
      tolerance = tol_by_mt[[mt]], label = mt
    )
    expect_equal(
      res_mt$ci_upper, ci_hand[2L],
      tolerance = tol_by_mt[[mt]], label = mt
    )
  }

  # Parallel design: 1 subject per arm stops (anova and gls), while 3 subjects
  # per arm reproduce the hand-calculated pooled (anova) and Welch (gls) CIs.
  d_par1 <- data.frame(
    subject = c(1, 2),
    period = c(1, 1),
    treatment = c("R", "T"),
    PPTESTCD = "auclast",
    PPORRES = c(100, 110),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  for (mt in c("anova", "gls")) {
    expect_error(
      be_assess(d_par1, "treatment", "R", "auclast", model_type = mt),
      class = "pknca_error_be_contrast_no_df",
      label = mt
    )
  }
  y_r <- log(100) + c(-0.1, 0.0, 0.1)
  y_t <- log(100) + 0.10 + c(-0.2, 0.0, 0.2)
  d_par3 <- data.frame(
    subject = 1:6,
    period = rep(1L, 6L),
    treatment = c("R", "R", "R", "T", "T", "T"),
    PPTESTCD = "auclast",
    PPORRES = exp(c(y_r, y_t)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  tt_pool <- stats::t.test(y_t, y_r, var.equal = TRUE, conf.level = 0.90)
  res_par_anova <- be_assess(
    d_par3, "treatment", "R", "auclast", model_type = "anova"
  )
  expect_equal(res_par_anova$gmr_percent, exp(0.10) * 100, tolerance = 1e-10)
  expect_equal(
    c(res_par_anova$ci_lower, res_par_anova$ci_upper),
    exp(as.numeric(tt_pool$conf.int)) * 100,
    tolerance = 1e-10
  )
  tt_welch <- stats::t.test(y_t, y_r, var.equal = FALSE, conf.level = 0.90)
  res_par_gls <- be_assess(
    d_par3, "treatment", "R", "auclast", model_type = "gls"
  )
  expect_equal(res_par_gls$gmr_percent, exp(0.10) * 100, tolerance = 1e-10)
  expect_equal(
    c(res_par_gls$ci_lower, res_par_gls$ci_upper),
    exp(as.numeric(tt_welch$conf.int)) * 100,
    tolerance = 1e-4
  )

  # Three complete subjects across three periods (RRT, RT, TR) give 1
  # fixed-effects residual df: seed 5 has mixed df >= 1 and returns its exact
  # CI, while seed 2 has mixed df 0.8776 < 1 and errors with
  # pknca_error_be_contrast_no_df.
  d5_plus <- make_be_zero_df_complete(5L, extra_df = TRUE)
  expect_warning(
    res5_plus <- be_assess(d5_plus, "treatment", "R", "auclast"),
    class = "pknca_warning_be_few_replicated_subjects"
  )
  expect_s3_class(res5_plus, "be_assess")
  expect_identical(res5_plus$n, 3L)
  expect_equal(res5_plus$gm_reference, 108.727896351298, tolerance = 1e-6)
  expect_equal(res5_plus$gm_test, 98.032994723861, tolerance = 1e-6)
  expect_equal(res5_plus$gmr_percent, 90.163608433219, tolerance = 1e-6)
  expect_equal(res5_plus$ci_lower, 75.548070532411, tolerance = 1e-6)
  expect_equal(res5_plus$ci_upper, 107.606669877971, tolerance = 1e-6)
  expect_identical(res5_plus$pass, FALSE)

  d2_plus <- make_be_zero_df_complete(2L, extra_df = TRUE)
  expect_error(
    suppressWarnings(be_assess(d2_plus, "treatment", "R", "auclast")),
    regexp = "the mixed model gives 0\\.8776[0-9]* degrees of freedom \\(too few observations\\)\\.",
    class = "pknca_error_be_contrast_no_df"
  )

  # On the same 7-row complete-subject data, fixed-effects ANOVA has 1
  # residual df and gets arm geometric means from lmer without applying the
  # mixed-model contrast-df rule.
  res2_anova <- suppressWarnings(
    be_assess(d2_plus, "treatment", "R", "auclast", model_type = "anova")
  )
  expect_s3_class(res2_anova, "be_assess")
  expect_identical(res2_anova$n, 3L)
  expect_equal(res2_anova$gm_reference, 96.270290663503, tolerance = 1e-6)
  expect_equal(
    res2_anova$gm_reference_lower, 81.028356109135, tolerance = 1e-6
  )
  expect_equal(
    res2_anova$gm_reference_upper, 114.379327305524, tolerance = 1e-6
  )
  expect_equal(res2_anova$gm_test, 117.214007263766, tolerance = 1e-6)
  expect_equal(res2_anova$gm_test_lower, 96.910455831232, tolerance = 1e-6)
  expect_equal(res2_anova$gm_test_upper, 141.771322619269, tolerance = 1e-6)
  expect_equal(res2_anova$gmr_percent, 123.666083856304, tolerance = 1e-6)
  expect_equal(res2_anova$ci_lower, 67.671349353902, tolerance = 1e-6)
  expect_equal(res2_anova$ci_upper, 225.993724705781, tolerance = 1e-6)
  expect_identical(res2_anova$pass, FALSE)

  # be_extract_param_isc() with fit$fda also extracts lmer arm means without
  # applying the mixed-model contrast-df rule.
  ds2p_raw <- be_dataset(d2_plus, "treatment", "R", "auclast")$data
  ds2p_prep <- PKNCA:::.be_prepare_model_data(ds2p_raw)
  fit2_isc_fda <- be_fit_model_single(ds2p_raw, model_type = "isc")
  fit2_isc_fda$fda <- list(
    contrasts = list(T = list(pe_log = 0, se = 0.1, df = 10))
  )
  expect_no_warning(
    p2_fda <- PKNCA:::be_extract_param_isc(fit2_isc_fda, ds2p_prep, alpha = 0.10)
  )
  expect_equal(p2_fda$gm_reference, 96.270290663503, tolerance = 1e-6)
  expect_equal(p2_fda$contrasts$T$gm_test, 117.214007263766, tolerance = 1e-6)
  expect_equal(p2_fda$contrasts$T$gmr_percent, 100, tolerance = 1e-8)
  expect_equal(p2_fda$contrasts$T$ci_lower, 83.423001917550, tolerance = 1e-6)
  expect_equal(p2_fda$contrasts$T$ci_upper, 119.871016028449, tolerance = 1e-6)

  # Cached lmer_part does not carry the contrast-df setting across model types:
  # arm-means extraction populating lmer_cache first still lets a later lmer
  # extraction error on contrast df < 1, and a failing lmer call first still
  # lets anova succeed from the same cache.
  fit2_anova <- be_fit_model_single(ds2p_raw, model_type = "anova")
  fit2_lmer <- be_fit_model_single(ds2p_raw, model_type = "lmer")
  key2 <- PKNCA:::.be_lmer_cache_key(ds2p_prep)

  cache_arm_first <- new.env(parent = emptyenv())
  expect_no_warning(
    p2_anova_c <- PKNCA:::be_extract_param_anova(
      fit2_anova, ds2p_prep, alpha = 0.10, lmer_cache = cache_arm_first
    )
  )
  expect_equal(
    p2_anova_c$contrasts$T$gmr_percent, 123.666083856304,
    tolerance = 1e-6
  )
  expect_false(
    is.null(get(key2, envir = cache_arm_first, inherits = FALSE)$lmer_part)
  )
  expect_error(
    PKNCA:::.be_lmer_part_cached(
      fit2_lmer, ds2p_prep, alpha = 0.10, lmer_cache = cache_arm_first
    ),
    regexp = "the mixed model gives 0\\.8776[0-9]* degrees of freedom \\(too few observations\\)\\.",
    class = "pknca_error_be_contrast_no_df"
  )

  cache_lmer_first <- new.env(parent = emptyenv())
  fit2_lmer_c <- PKNCA:::.be_lmer_fit_cached(
    ds2p_prep, scaling = FALSE, lmer_cache = cache_lmer_first
  )
  expect_error(
    PKNCA:::.be_lmer_part_cached(
      fit2_lmer_c, ds2p_prep, alpha = 0.10, lmer_cache = cache_lmer_first
    ),
    class = "pknca_error_be_contrast_no_df"
  )
  expect_no_warning(
    p2_anova_c2 <- PKNCA:::be_extract_param_anova(
      fit2_anova, ds2p_prep, alpha = 0.10, lmer_cache = cache_lmer_first
    )
  )
  expect_equal(p2_anova_c2$gm_reference, 96.270290663503, tolerance = 1e-6)
  expect_equal(
    p2_anova_c2$contrasts$T$gmr_percent, 123.666083856304,
    tolerance = 1e-6
  )

  # Direct be_extract_param_lmer() defaults check_contrast_df = TRUE and allows
  # check_contrast_df = FALSE for arm-mean extraction.
  expect_error(
    PKNCA:::be_extract_param_lmer(fit2_lmer, alpha = 0.10),
    class = "pknca_error_be_contrast_no_df"
  )
  expect_no_warning(
    p2_lmer_nocheck <- PKNCA:::be_extract_param_lmer(
      fit2_lmer, alpha = 0.10, check_contrast_df = FALSE
    )
  )
  expect_equal(p2_lmer_nocheck$gm_reference, 96.270290663503, tolerance = 1e-6)
  expect_equal(
    p2_lmer_nocheck$contrasts$T$df, 0.8776412,
    tolerance = 1e-4
  )
  expect_error(
    PKNCA:::be_extract_param_lmer(
      fit2_lmer, alpha = 0.10, check_contrast_df = NA
    )
  )

  # When mixed df >= 1 (d5_plus), arm-means extraction populating lmer_cache
  # can be reused by a subsequent lmer call with check_contrast_df = TRUE.
  ds5p_raw <- be_dataset(d5_plus, "treatment", "R", "auclast")$data
  ds5p_prep <- PKNCA:::.be_prepare_model_data(ds5p_raw)
  fit5_anova <- be_fit_model_single(ds5p_raw, model_type = "anova")
  fit5_lmer <- be_fit_model_single(ds5p_raw, model_type = "lmer")
  cache5 <- new.env(parent = emptyenv())
  PKNCA:::be_extract_param_anova(
    fit5_anova, ds5p_prep, alpha = 0.10, lmer_cache = cache5
  )
  p5_lmer_cached <- PKNCA:::.be_lmer_part_cached(
    fit5_lmer, ds5p_prep, alpha = 0.10, lmer_cache = cache5
  )
  expect_equal(
    p5_lmer_cached$contrasts$T$gmr_percent, 90.163608433219,
    tolerance = 1e-6
  )
  expect_equal(
    p5_lmer_cached$contrasts$T$ci_lower, 75.548070532411,
    tolerance = 1e-6
  )
  expect_equal(
    p5_lmer_cached$contrasts$T$ci_upper, 107.606669877971,
    tolerance = 1e-6
  )
})

test_that("be_assess lmer df rule covers scaled regulators, multi-arm, cache, non-finite df, and degenerate inputs", {
  skip_if_no_be_mixed()

  anova_no_df_msg <- paste(
    "The confidence interval of treatment 'T' versus 'R' cannot be estimated:",
    "the fixed-effects ANOVA gives 0 degrees of freedom (too few observations)."
  )

  # Partial replicate with 0 fixed-effects residual df (RRT + RT, 5 rows):
  # ABE, descriptive, EMA, HC (both cmax and cmin), GCC, and nlme all stop
  # with pknca_error_be_contrast_no_df and the anova message; FDA stops with
  # pknca_error_be_isc_insufficient.
  set.seed(4L)
  d_rep0 <- data.frame(
    subject = c(1, 1, 1, 2, 2),
    period = c(1, 2, 3, 1, 2),
    treatment = c("R", "R", "T", "R", "T"),
    PPTESTCD = "cmax",
    PPORRES = exp(stats::rnorm(5L, 4.6, 0.3)),
    PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )
  for (rg in c("ABE", "descriptive", "EMA", "HC", "GCC")) {
    expect_error(
      suppressWarnings(
        be_assess(d_rep0, "treatment", "R", "cmax", regulator = rg)
      ),
      regexp = anova_no_df_msg,
      fixed = TRUE,
      class = "pknca_error_be_contrast_no_df",
      label = rg
    )
  }
  d_rep0_cmin <- d_rep0
  d_rep0_cmin$PPTESTCD <- "cmin"
  expect_error(
    suppressWarnings(
      be_assess(d_rep0_cmin, "treatment", "R", "cmin", regulator = "HC")
    ),
    regexp = anova_no_df_msg,
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_error(
    suppressWarnings(
      be_assess(d_rep0, "treatment", "R", "cmax", regulator = "ABE", model_type = "nlme")
    ),
    regexp = anova_no_df_msg,
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_error(
    suppressWarnings(
      be_assess(d_rep0, "treatment", "R", "cmax", regulator = "FDA")
    ),
    class = "pknca_error_be_isc_insufficient"
  )

  # be_compare() running FDA first still reports pknca_error_be_isc_insufficient
  # while stopping ABE (lmer) on zero within-subject df, and re-signals the
  # not-estimable failure.
  expect_error(
    suppressWarnings(
      be_compare(
        d_rep0, "treatment", "R", "cmax",
        regulators = c("FDA", "ABE")
      )
    ),
    class = "pknca_error_be_isc_insufficient"
  )
  expect_error(
    suppressWarnings(
      be_compare(
        d_rep0, "treatment", "R", "cmax",
        regulators = c("ABE", "EMA", "HC", "GCC")
      )
    ),
    regexp = anova_no_df_msg,
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )

  # .be_lmer_fit_cached() rejects zero within-subject df without populating the
  # cache, and be_extract_param_lmer() also enforces .be_check_within_df().
  ds_rep0 <- PKNCA:::.be_prepare_model_data(
    be_dataset(d_rep0, "treatment", "R", "cmax")$data
  )
  cache_rep0 <- new.env(parent = emptyenv())
  expect_error(
    PKNCA:::.be_lmer_fit_cached(
      ds_rep0, scaling = FALSE, lmer_cache = cache_rep0
    ),
    regexp = anova_no_df_msg,
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_identical(ls(cache_rep0), character(0))
  raw_rep0_fit <- list(
    model = suppressMessages(suppressWarnings(lmerTest::lmer(
      PKNCA:::.be_model_formula(ds_rep0, random = TRUE),
      data = ds_rep0
    )))
  )
  expect_error(
    PKNCA:::be_extract_param_lmer(raw_rep0_fit, alpha = 0.10),
    regexp = anova_no_df_msg,
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )

  # Pairwise multi-arm study where T1 vs R has two complete subjects (0
  # within-subject df) while T2 vs R has positive residual df: every model type
  # stops on T1 vs R with the anova message (both seed 3 and seed 1).
  set.seed(3L)
  d_multi <- data.frame(
    subject = c(1, 1, 2, 2, 1, 2, 4, 4, 5, 5),
    period = c(1, 2, 1, 2, 3, 3, 1, 2, 1, 2),
    treatment = c(
      "R", "T1", "T1", "R", "T2", "T2", "R", "T2", "T2", "R"
    ),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(10L, 4.6, 0.3)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  d_multi_s1 <- d_multi
  d_multi_s1$PPORRES[1:4] <- make_be_zero_df_complete(1L)$PPORRES
  multi_msg <- paste(
    "The confidence interval of treatment 'T1' versus 'R' cannot be estimated:",
    "the fixed-effects ANOVA gives 0 degrees of freedom (too few observations)."
  )
  for (dm in list(d_multi, d_multi_s1)) {
    for (mt in c("lmer", "anova", "nlme", "isc")) {
      expect_no_warning(expect_error(
        suppressMessages(
          be_assess(
            dm, "treatment", "R", "auclast",
            model_type = mt, comparison = "pairwise"
          )
        ),
        regexp = multi_msg,
        fixed = TRUE,
        class = "pknca_error_be_contrast_no_df",
        label = mt
      ))
    }
  }

  # 3-subject 3x3 Williams crossover under pairwise comparison leaves 0
  # within-subject df per pair for every model type.
  d_will3 <- generate_be_williams(nsub = 3, seed = 20261226)
  for (mt in c("anova", "lmer", "nlme", "isc")) {
    expect_no_warning(expect_error(
      be_assess(
        d_will3, "treatment", "R", "auclast",
        model_type = mt, comparison = "pairwise"
      ),
      regexp = multi_msg,
      fixed = TRUE,
      class = "pknca_error_be_contrast_no_df",
      label = mt
    ))
  }

  # Two subjects and three arms (sequences RTS, TSR): under pairwise
  # comparison the fixed-effects contrast is aliased (0 df and non-estimable),
  # so every model type stops with pknca_error_be_trt_not_estimable and the
  # anova message; under all_arms the contrasts are estimable with 0 df, so
  # every model type stops with pknca_error_be_contrast_no_df.
  set.seed(1L)
  d_rts_tsr <- data.frame(
    subject = c(1, 1, 1, 2, 2, 2),
    sequence = c("RTS", "RTS", "RTS", "TSR", "TSR", "TSR"),
    period = c(1, 2, 3, 1, 2, 3),
    treatment = c("R", "T", "S", "T", "S", "R"),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(6L, 4.6, 0.3)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  rts_alias_msg <- paste(
    "The effect of treatment 'S' is not estimable;",
    "it is aliased with a design term or covariate."
  )
  rts_nodf_msg <- paste(
    "The confidence interval of treatment 'S' versus 'R' cannot be estimated:",
    "the fixed-effects ANOVA gives 0 degrees of freedom (too few observations)."
  )
  for (mt in c("anova", "lmer", "nlme", "isc")) {
    expect_no_warning(expect_error(
      be_assess(
        d_rts_tsr, "treatment", "R", "auclast",
        model_type = mt, comparison = "pairwise"
      ),
      regexp = rts_alias_msg,
      fixed = TRUE,
      class = "pknca_error_be_trt_not_estimable",
      label = paste("pairwise", mt)
    ))
    expect_no_warning(expect_error(
      be_assess(
        d_rts_tsr, "treatment", "R", "auclast",
        model_type = mt, comparison = "all_arms"
      ),
      regexp = rts_nodf_msg,
      fixed = TRUE,
      class = "pknca_error_be_contrast_no_df",
      label = paste("all_arms", mt)
    ))
  }
  ds_rts <- be_dataset(d_rts_tsr, "treatment", "R", "auclast")$data
  for (mt in c("lmer", "nlme")) {
    expect_no_warning(expect_error(
      be_fit_model_single(
        ds_rts, model_type = mt, scaling = FALSE, comparison = "pairwise"
      ),
      regexp = rts_alias_msg,
      fixed = TRUE,
      class = "pknca_error_be_trt_not_estimable",
      label = paste("fit_single", mt)
    ))
  }

  # Non-finite contrast df (asymptotic df = Inf) raises
  # pknca_error_be_contrast_no_df without saying "too few observations".
  d2_plus <- make_be_zero_df_complete(2L, extra_df = TRUE)
  ds2p <- PKNCA:::.be_prepare_model_data(
    be_dataset(d2_plus, "treatment", "R", "auclast")$data
  )
  fit2p <- be_fit_model_single(ds2p, model_type = "lmer")
  err_inf <- expect_error(
    PKNCA:::.be_emmeans_part(
      fit2p$model, "R", "T", 0.10,
      lmer_df = "asymptotic",
      ref_var = fit2p$ref_var, test_var = fit2p$test_var,
      test_vars = fit2p$test_vars, model_desc = "mixed model",
      min_df = 1
    ),
    regexp = "the mixed model gives no finite degrees of freedom.",
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_s3_class(err_inf, "pknca_error_be_no_df")
  expect_s3_class(err_inf, "pknca_error_be_not_estimable")
  expect_false(grepl("too few observations", conditionMessage(err_inf)))

  # .be_check_contrast_df() enforces min_df = 1 cleanly.
  expect_identical(
    PKNCA:::.be_check_contrast_df(1, "T", "R", "mixed model", min_df = 1),
    1
  )
  expect_error(
    PKNCA:::.be_check_contrast_df(0.5, "T", "R", "mixed model", min_df = 1),
    regexp = "the mixed model gives 0.5 degrees of freedom (too few observations).",
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_identical(
    PKNCA:::.be_check_contrast_df(
      1 - 1e-6, "T", "R", "mixed model", min_df = 1
    ),
    1 - 1e-6
  )
  expect_identical(
    PKNCA:::.be_check_contrast_df(
      1 - 9e-4, "T", "R", "mixed model", min_df = 1
    ),
    1 - 9e-4
  )
  err_tol <- expect_error(
    PKNCA:::.be_check_contrast_df(
      1 - 1.1e-3, "T", "R", "mixed model", min_df = 1
    ),
    regexp = "the mixed model gives 0.9989 degrees of freedom (too few observations).",
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_s3_class(err_tol, "pknca_error_be_no_df")
  expect_s3_class(err_tol, "pknca_error_be_not_estimable")
  expect_error(
    PKNCA:::.be_check_contrast_df(0.968, "T", "R", "mixed model", min_df = 1),
    regexp = "the mixed model gives 0.968 degrees of freedom (too few observations).",
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_error(
    PKNCA:::.be_check_contrast_df(
      0, "T", "R", "fixed-effects ANOVA", min_df = 0
    ),
    regexp = "the fixed-effects ANOVA gives 0 degrees of freedom (too few observations).",
    fixed = TRUE,
    class = "pknca_error_be_contrast_no_df"
  )
  expect_error(
    PKNCA:::.be_check_contrast_df(
      -1e-6, "T", "R", "fixed-effects ANOVA", min_df = 0
    ),
    class = "pknca_error_be_contrast_no_df"
  )
  expect_identical(
    PKNCA:::.be_check_contrast_df(
      1e-6, "T", "R", "fixed-effects ANOVA", min_df = 0
    ),
    1e-6
  )
  for (bad_df in list(numeric(0), NA_real_, NaN, Inf, -Inf)) {
    expect_error(
      PKNCA:::.be_check_contrast_df(
        bad_df, "T", "R", "mixed model", min_df = 1
      ),
      regexp = "the mixed model gives no finite degrees of freedom.",
      fixed = TRUE,
      class = "pknca_error_be_contrast_no_df"
    )
  }

  # Degenerate and boundary inputs to .be_check_within_df().
  expect_null(PKNCA:::.be_check_within_df(ds2p[0L, ]))
  expect_null(PKNCA:::.be_check_within_df(ds2p[1L, ]))
  expect_null(PKNCA:::.be_check_within_df(ds2p[ds2p$.trt == "R", ]))
  ds2p_na <- ds2p
  ds2p_na$.logval <- NA_real_
  expect_null(PKNCA:::.be_check_within_df(ds2p_na))
  ds2p_inf <- ds2p
  ds2p_inf$.logval[1L] <- Inf
  expect_null(PKNCA:::.be_check_within_df(ds2p_inf))
  ds_par <- PKNCA:::.be_prepare_model_data(
    be_dataset(
      generate_be_parallel(n_per_arm = 3L, seed = 1L),
      "treatment", "R", "auclast"
    )$data
  )
  expect_null(PKNCA:::.be_check_within_df(ds_par))
  # Repeated-measures parallel design (RR/TT) has no crossover subjects.
  d_rrtt <- data.frame(
    subject = rep(1:4, each = 2L),
    sequence = rep(c("RR", "TT"), each = 4L),
    period = rep(1:2, 4L),
    treatment = rep(c("R", "T"), each = 4L),
    PPTESTCD = "auclast",
    PPORRES = c(100, 105, 95, 98, 110, 112, 102, 108),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  ds_rrtt <- PKNCA:::.be_prepare_model_data(
    be_dataset(d_rrtt, "treatment", "R", "auclast")$data
  )
  expect_null(PKNCA:::.be_check_within_df(ds_rrtt))
  # Missing .period column (as from a single-period lmer model frame) is handled.
  ds2p_noper <- ds2p[, setdiff(names(ds2p), ".period"), drop = FALSE]
  expect_null(PKNCA:::.be_check_within_df(ds2p_noper))
  # Reference level absent from rows (two test levels only) returns NULL, both
  # above and at the fixed-effects parameter bound.
  ds_noref <- ds2p
  ds_noref$.trt <- factor(
    ifelse(ds_noref$.trt == "R", "T1", "T2"),
    levels = c("R", "T1", "T2")
  )
  expect_null(PKNCA:::.be_check_within_df(ds_noref))
  ds_noref4 <- data.frame(
    .subject = factor(c("1", "1", "2", "2")),
    .period = factor(c("1", "2", "1", "2")),
    .trt = factor(c("T1", "T2", "T2", "T1"), levels = c("R", "T1", "T2")),
    .logval = c(4.5, 4.7, 4.6, 4.4)
  )
  expect_null(PKNCA:::.be_check_within_df(ds_noref4))
  # Single-sequence 2-subject RT crossover has 1 residual df (period aliased
  # with treatment), so .be_check_within_df() allows it.
  d_rt2 <- data.frame(
    subject = c(1, 1, 2, 2),
    period = c(1, 2, 1, 2),
    treatment = c("R", "T", "R", "T"),
    PPTESTCD = "auclast",
    PPORRES = c(100, 120, 90, 115),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  ds_rt2 <- PKNCA:::.be_prepare_model_data(
    be_dataset(d_rt2, "treatment", "R", "auclast")$data
  )
  expect_null(PKNCA:::.be_check_within_df(ds_rt2))
})

test_that("be_assess computes finite Satterthwaite df above emmeans 3000-row limit", {
  skip_on_cran()
  skip_if_no_be_mixed()

  set.seed(1L)
  nsub <- 1600L
  seqs <- rep(c("RT", "TR"), length.out = nsub)
  b <- stats::rnorm(nsub, sd = 0.3)
  d_big <- data.frame(
    subject = rep(seq_len(nsub), each = 2L),
    sequence = rep(seqs, each = 2L),
    period = rep(c(1L, 2L), times = nsub),
    treatment = ifelse(
      rep(seqs, each = 2L) == "RT",
      rep(c("R", "T"), times = nsub),
      rep(c("T", "R"), times = nsub)
    ),
    PPTESTCD = "auclast",
    PPORRES = exp(4.6 + rep(b, each = 2L) + stats::rnorm(2L * nsub, sd = 0.2)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_no_message(
    expect_no_warning(
      res_big <- be_assess(d_big, "treatment", "R", "auclast")
    )
  )
  expect_true(all(is.finite(c(
    res_big$gmr_percent, res_big$ci_lower, res_big$ci_upper
  ))))
  ds_big <- be_dataset(d_big, "treatment", "R", "auclast")$data
  p_big <- be_extract_param(be_fit_model_single(ds_big, "lmer"), ds_big)
  expect_true(is.finite(p_big$model_df))
  expect_equal(p_big$model_df, 1598, tolerance = 1e-6)
})

# Named helpers for mocking emmeans extraction failures without anonymous
# functions.
be_mock_emmeans_part_fail <- function(...) {
  rlang::abort("mocked emmeans summary failure")
}

be_mock_anova_emmeans_fail <- function(...) {
  rlang::abort("mocked parallel emmeans failure")
}

be_mock_covariate_terms_bug <- function(ds) {
  stop("formula builder defect")
}

be_mock_model_formula_bug <- function(ds_ep, random) {
  stop("formula builder defect")
}

test_that("underlying model-fit and emmeans errors carry pknca_error_be_model_failed and pknca_error_be_not_estimable", {
  # 1. stats::lm() failure via be_fit_model_anova(), .be_anova_fit(), and
  #    .be_arm_var() (real failure from Inf response).
  d_par_inf <- data.frame(
    subject = 1:10,
    period = 1L,
    treatment = rep(c("R", "T"), each = 5L),
    PPTESTCD = "auclast",
    PPORRES = c(Inf, 100, 105, 95, 102, 110, 108, 112, 105, 115),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  err_lm <- expect_error(
    be_assess(d_par_inf, "treatment", "R", "auclast", model_type = "anova"),
    regexp = "The linear model (stats::lm()) for endpoint auclast could not be fit, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_lm_failed"
  )
  expect_s3_class(err_lm, "pknca_error_be_model_failed")
  expect_s3_class(err_lm, "pknca_error_be_not_estimable")
  expect_identical(conditionMessage(err_lm$parent), "NA/NaN/Inf in 'y'")

  err_lm_cmp <- expect_error(
    suppressWarnings(
      be_compare(
        d_par_inf, "treatment", "R", "auclast",
        regulators = c("ABE", "descriptive"), model_type = "anova"
      )
    ),
    class = "pknca_error_be_lm_failed"
  )
  expect_s3_class(err_lm_cmp, "pknca_error_be_model_failed")
  expect_s3_class(err_lm_cmp, "pknca_error_be_not_estimable")
  expect_identical(conditionMessage(err_lm_cmp$parent), "NA/NaN/Inf in 'y'")

  # Direct .be_anova_fit() with Inf in .logval wraps stats::lm().
  ds_par_inf <- PKNCA:::.be_prepare_model_data(
    be_dataset(d_par_inf, "treatment", "R", "auclast")$data
  )
  err_anova_fit <- expect_error(
    PKNCA:::.be_anova_fit(ds_par_inf),
    class = "pknca_error_be_lm_failed"
  )
  expect_s3_class(err_anova_fit, "pknca_error_be_model_failed")
  expect_s3_class(err_anova_fit, "pknca_error_be_not_estimable")
  expect_identical(conditionMessage(err_anova_fit$parent), "NA/NaN/Inf in 'y'")

  # be_within_var(model_type = "anova") wraps stats::lm() in .be_arm_var().
  d_wv_inf <- generate_be_replicate(nsub = 8L, seed = 20240501, design = "full")
  d_wv_inf$PK[1L] <- Inf
  err_wv_lm <- expect_error(
    be_within_var(
      d_wv_inf, "PK", "subject", "period", "treatment", "R",
      model_type = "anova"
    ),
    regexp = "The linear model (stats::lm()) could not be fit, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_lm_failed"
  )
  expect_s3_class(err_wv_lm, "pknca_error_be_model_failed")
  expect_s3_class(err_wv_lm, "pknca_error_be_not_estimable")
  expect_identical(conditionMessage(err_wv_lm$parent), "NA/NaN/Inf in 'y'")

  # 2. nlme::lme() failure via be_fit_model_nlme() (real failure: single-
  #    sequence RT where period is aliased with treatment) and via
  #    be_within_var(model_type = "nlme") (single-sequence TRTR).
  d_rt <- data.frame(
    subject = rep(1:12, times = 2L),
    sequence = "RT",
    period = rep(1:2, each = 12L),
    trt = rep(c("alone", "DDI"), each = 12L),
    PPTESTCD = "auclast",
    PPORRES = c(
      95, 102, 88, 110, 99, 105, 92, 108, 101, 97, 104, 96,
      142, 155, 130, 165, 148, 158, 138, 162, 152, 145, 156, 144
    ),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  err_nlme <- expect_error(
    be_assess(
      d_rt, "trt", "alone", "auclast",
      regulator = "descriptive", heteroscedastic = TRUE
    ),
    regexp = "The mixed model (nlme::lme()) for endpoint auclast could not be fit, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_nlme_failed"
  )
  expect_s3_class(err_nlme, "pknca_error_be_model_failed")
  expect_s3_class(err_nlme, "pknca_error_be_not_estimable")
  expect_identical(
    conditionMessage(err_nlme$parent),
    "Singularity in backsolve at level 0, block 1"
  )

  err_nlme_cmp <- expect_error(
    suppressWarnings(
      be_compare(
        d_rt, "trt", "alone", "auclast",
        regulators = c("ABE", "descriptive"), heteroscedastic = TRUE
      )
    ),
    class = "pknca_error_be_nlme_failed"
  )
  expect_s3_class(err_nlme_cmp, "pknca_error_be_model_failed")
  expect_s3_class(err_nlme_cmp, "pknca_error_be_not_estimable")
  expect_identical(
    conditionMessage(err_nlme_cmp$parent),
    "Singularity in backsolve at level 0, block 1"
  )

  d_trtr <- data.frame(
    subject = rep(1:6, each = 4L),
    period = rep(1:4, times = 6L),
    trt = rep(c("T", "R", "T", "R"), times = 6L),
    val = c(
      105, 98, 108, 102, 92, 95, 97, 90, 112, 104, 115, 109,
      88, 91, 86, 94, 120, 110, 118, 113, 99, 101, 103, 96
    ),
    stringsAsFactors = FALSE
  )
  err_wv_nlme <- expect_error(
    be_within_var(
      d_trtr, "val", "subject", "period", "trt", "R",
      model_type = "nlme"
    ),
    regexp = "The mixed model (nlme::lme()) could not be fit, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_nlme_failed"
  )
  expect_s3_class(err_wv_nlme, "pknca_error_be_model_failed")
  expect_s3_class(err_wv_nlme, "pknca_error_be_not_estimable")
  expect_identical(
    conditionMessage(err_wv_nlme$parent),
    "Singularity in backsolve at level 0, block 1"
  )

  # 3. nlme::gls() failure via be_fit_model_gls() (real failures: period
  #    aliased with treatment in a parallel study, and constant arm values).
  d_gls_alias <- data.frame(
    subject = 1:10,
    period = rep(1:2, each = 5L),
    treatment = rep(c("R", "T"), each = 5L),
    PPTESTCD = "auclast",
    PPORRES = c(95, 102, 98, 105, 100, 108, 112, 104, 115, 110),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  err_gls <- expect_error(
    be_assess(
      d_gls_alias, "treatment", "R", "auclast",
      heteroscedastic = TRUE
    ),
    regexp = "The generalized least-squares model (nlme::gls()) for endpoint auclast could not be fit, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_gls_failed"
  )
  expect_s3_class(err_gls, "pknca_error_be_model_failed")
  expect_s3_class(err_gls, "pknca_error_be_not_estimable")
  expect_identical(
    conditionMessage(err_gls$parent),
    'computed "gls" fit is singular, rank 3'
  )

  d_gls_const <- data.frame(
    subject = 1:10,
    period = 1L,
    treatment = rep(c("R", "T"), each = 5L),
    PPTESTCD = "auclast",
    PPORRES = c(rep(100, 5L), 95, 102, 110, 98, 105),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  err_gls_const <- expect_error(
    be_assess(
      d_gls_const, "treatment", "R", "auclast",
      heteroscedastic = TRUE
    ),
    class = "pknca_error_be_gls_failed"
  )
  expect_s3_class(err_gls_const, "pknca_error_be_model_failed")
  expect_s3_class(err_gls_const, "pknca_error_be_not_estimable")
  expect_identical(
    conditionMessage(err_gls_const$parent),
    "false convergence (8)"
  )

  err_gls_cmp <- expect_error(
    suppressWarnings(
      be_compare(
        d_gls_alias, "treatment", "R", "auclast",
        regulators = c("ABE", "descriptive"), heteroscedastic = TRUE
      )
    ),
    class = "pknca_error_be_gls_failed"
  )
  expect_s3_class(err_gls_cmp, "pknca_error_be_model_failed")
  expect_s3_class(err_gls_cmp, "pknca_error_be_not_estimable")
  expect_identical(
    conditionMessage(err_gls_cmp$parent),
    'computed "gls" fit is singular, rank 3'
  )

  # 4. emmeans extraction failure: real failure via be_extract_param() on a gls
  #    fit whose covariate column is missing from ds_ep, plus end-to-end
  #    be_assess() / be_compare() via local_mocked_bindings on internal wrappers.
  skip_if_not_installed("emmeans")
  d_gls_cov <- data.frame(
    subject = 1:6,
    period = 1L,
    treatment = rep(c("R", "T"), each = 3L),
    WT = c(60, 70, 80, 65, 75, 85),
    PPTESTCD = "auclast",
    PPORRES = c(100, 105, 110, 115, 120, 125),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  ds_gls_cov <- be_dataset(
    d_gls_cov, "treatment", "R", "auclast", covariates = "WT"
  )$data
  fit_gls_cov <- be_fit_model_single(ds_gls_cov, model_type = "gls")
  ds_gls_nocov <- ds_gls_cov[, setdiff(names(ds_gls_cov), ".cov_WT"), drop = FALSE]
  err_emm_real <- expect_error(
    be_extract_param(fit_gls_cov, ds_gls_nocov),
    regexp = "The model summary (emmeans) for endpoint auclast could not be computed, so the comparison cannot be estimated.",
    fixed = TRUE,
    class = "pknca_error_be_emmeans_failed"
  )
  expect_s3_class(err_emm_real, "pknca_error_be_model_failed")
  expect_s3_class(err_emm_real, "pknca_error_be_not_estimable")
  expect_identical(
    conditionMessage(err_emm_real$parent),
    "undefined columns selected"
  )

  d_par_ok <- generate_be_parallel(
    n_per_arm = 6L, seed = 20260927,
    effect = c(R = 0, T = log(1.05)), sd = c(R = 0.2, T = 0.2)
  )
  local({
    local_mocked_bindings(.be_emmeans_part_impl = be_mock_emmeans_part_fail)
    err_emm_gls <- expect_error(
      be_assess(d_par_ok, "treatment", "R", "auclast", heteroscedastic = TRUE),
      regexp = "The model summary (emmeans) for endpoint auclast could not be computed, so the comparison cannot be estimated.",
      fixed = TRUE,
      class = "pknca_error_be_emmeans_failed"
    )
    expect_s3_class(err_emm_gls, "pknca_error_be_model_failed")
    expect_s3_class(err_emm_gls, "pknca_error_be_not_estimable")
    expect_identical(
      conditionMessage(err_emm_gls$parent),
      "mocked emmeans summary failure"
    )
    err_emm_cmp <- expect_error(
      suppressWarnings(
        be_compare(
          d_par_ok, "treatment", "R", "auclast",
          regulators = c("ABE", "descriptive"), heteroscedastic = TRUE
        )
      ),
      class = "pknca_error_be_emmeans_failed"
    )
    expect_s3_class(err_emm_cmp, "pknca_error_be_model_failed")
    expect_s3_class(err_emm_cmp, "pknca_error_be_not_estimable")
    expect_identical(
      conditionMessage(err_emm_cmp$parent),
      "mocked emmeans summary failure"
    )
  })
  local({
    local_mocked_bindings(.be_anova_emmeans_arms = be_mock_anova_emmeans_fail)
    err_emm_par <- expect_error(
      be_assess(d_par_ok, "treatment", "R", "auclast", model_type = "anova"),
      regexp = "The model summary (emmeans) for endpoint auclast could not be computed, so the comparison cannot be estimated.",
      fixed = TRUE,
      class = "pknca_error_be_emmeans_failed"
    )
    expect_s3_class(err_emm_par, "pknca_error_be_model_failed")
    expect_s3_class(err_emm_par, "pknca_error_be_not_estimable")
    expect_identical(
      conditionMessage(err_emm_par$parent),
      "mocked parallel emmeans failure"
    )
  })
})

test_that("formula-building defects and covariate errors propagate outside model tryCatch wrappers", {
  d_par <- generate_be_parallel(n_per_arm = 6L, seed = 20260927)
  ds_par <- PKNCA:::.be_prepare_model_data(
    be_dataset(d_par, "treatment", "R", "auclast")$data
  )
  d_rep <- be_replicate_long(
    generate_be_replicate(12, 5, "full"), "auclast"
  )
  ds_rep <- PKNCA:::.be_prepare_model_data(
    be_dataset(d_rep, "treatment", "R", "auclast")$data
  )

  # A defect in formula building must not be wrapped as a model-fit failure.
  local({
    local_mocked_bindings(.be_covariate_terms = be_mock_covariate_terms_bug)
    err_anova <- expect_error(
      PKNCA:::.be_anova_fit(ds_par),
      regexp = "formula builder defect",
      fixed = TRUE
    )
    expect_false(inherits(err_anova, "pknca_error_be_model_failed"))
  })

  local({
    local_mocked_bindings(.be_model_formula = be_mock_model_formula_bug)
    err_lm <- expect_error(
      PKNCA:::be_fit_model_anova(ds_par),
      regexp = "formula builder defect",
      fixed = TRUE
    )
    expect_false(inherits(err_lm, "pknca_error_be_model_failed"))

    err_nlme <- expect_error(
      PKNCA:::be_fit_model_nlme(ds_rep),
      regexp = "formula builder defect",
      fixed = TRUE
    )
    expect_false(inherits(err_nlme, "pknca_error_be_model_failed"))

    err_gls <- expect_error(
      PKNCA:::be_fit_model_gls(ds_par),
      regexp = "formula builder defect",
      fixed = TRUE
    )
    expect_false(inherits(err_gls, "pknca_error_be_model_failed"))

    if (requireNamespace("lme4", quietly = TRUE) &&
        requireNamespace("lmerTest", quietly = TRUE)) {
      err_lmer <- expect_error(
        PKNCA:::be_fit_model_lmer(ds_rep),
        regexp = "formula builder defect",
        fixed = TRUE
      )
      expect_false(inherits(err_lmer, "pknca_error_be_model_failed"))
    }
  })

  # Classed covariate-estimability errors propagate unchanged without being
  # wrapped in pknca_error_be_model_failed.
  d_cov_alias <- data.frame(
    subject = 1:10,
    period = 1L,
    treatment = rep(c("R", "T"), each = 5L),
    GROUP = rep(c("A", "B"), each = 5L),
    PPTESTCD = "auclast",
    PPORRES = c(95, 102, 98, 105, 100, 108, 112, 104, 115, 110),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  ds_cov_alias <- PKNCA:::.be_prepare_model_data(
    be_dataset(
      d_cov_alias, "treatment", "R", "auclast", covariates = "GROUP"
    )$data
  )
  for (fn in list(
    PKNCA:::.be_anova_fit,
    PKNCA:::be_fit_model_anova,
    PKNCA:::be_fit_model_gls
  )) {
    err_cov <- expect_error(
      fn(ds_cov_alias),
      class = "pknca_error_be_covariate_aliased"
    )
    expect_s3_class(err_cov, "pknca_error_be_not_estimable")
    expect_false(inherits(err_cov, "pknca_error_be_model_failed"))
  }

  d_rep_cov <- d_rep
  d_rep_cov$GROUP <- ifelse(d_rep_cov$treatment == "R", "A", "B")
  ds_rep_cov <- PKNCA:::.be_prepare_model_data(
    be_dataset(
      d_rep_cov, "treatment", "R", "auclast", covariates = "GROUP"
    )$data
  )
  err_nlme_cov <- expect_error(
    PKNCA:::be_fit_model_nlme(ds_rep_cov),
    class = "pknca_error_be_covariate_aliased"
  )
  expect_s3_class(err_nlme_cov, "pknca_error_be_not_estimable")
  expect_false(inherits(err_nlme_cov, "pknca_error_be_model_failed"))
  if (requireNamespace("lme4", quietly = TRUE) &&
      requireNamespace("lmerTest", quietly = TRUE)) {
    err_lmer_cov <- expect_error(
      PKNCA:::be_fit_model_lmer(ds_rep_cov),
      class = "pknca_error_be_covariate_aliased"
    )
    expect_s3_class(err_lmer_cov, "pknca_error_be_not_estimable")
    expect_false(inherits(err_lmer_cov, "pknca_error_be_model_failed"))
  }
})

test_that("print.be_regulator prints the swR switch for the FDA framework", {
  fda <- be_regulator("FDA")
  out <- capture.output(ret <- print(fda))
  expect_identical(ret, fda)
  expect_true("  swR switch:         0.294" %in% out)
  expect_true("  CV switch:          30%" %in% out)
  expect_true("  Point estimate:     isc" %in% out)
})

test_that("be_design classifies a 2-treatment 3-period test-replicated crossover as other", {
  d_rtt <- make_be_sequences(
    list(RTT = c("R", "T", "T"), TTR = c("T", "T", "R")),
    c(4L, 4L)
  )
  expect_no_warning(
    des <- be_design(d_rtt, "subject", "sequence", "period", "treatment", "R")
  )
  expect_identical(des$design, "other")
  expect_identical(des$n_treatments, 2L)
  expect_identical(des$n_periods, 3L)
  expect_false(des$replicate_reference)
  expect_true(des$replicate_test)
  expect_identical(des$n_replicated_reference, 0L)
  expect_identical(des$n_replicated_test, 8L)
  expect_identical(
    des$feasible,
    c(abe = TRUE, abel = FALSE, rsabe = FALSE, ntid = FALSE, hvntid = FALSE)
  )
})

test_that(".be_arm_var fits subject-only variance when only one period level is present", {
  arm <- data.frame(
    .subject = factor(rep(1:4, each = 2L)),
    .period = factor(rep("1", 8L)),
    .logval = c(4.0, 4.2, 4.5, 4.1, 3.8, 4.0, 4.3, 4.7)
  )
  res <- .be_arm_var(arm)
  diffs <- c(0.2, -0.4, 0.2, 0.4)
  s2w_exp <- mean(diffs^2 / 2)
  expect_equal(res$s2w, s2w_exp, tolerance = 1e-12)
  expect_equal(res$sw, sqrt(s2w_exp), tolerance = 1e-12)
  expect_identical(res$df, 4L)
  expect_equal(res$cv, sqrt(exp(s2w_exp) - 1) * 100, tolerance = 1e-12)
})

test_that("be_within_var aborts when the reference formulation is absent or has no usable values", {
  d <- data.frame(
    subject = rep(1:4, each = 2L),
    period = rep(1:2, 4L),
    treatment = rep(c("R", "T"), each = 4L),
    PK = c(100, 110, 90, 95, 105, 100, 120, 115)
  )
  expect_error(
    be_within_var(d, "PK", "subject", "period", "treatment", "Z"),
    regexp = "Reference value 'Z' not found in data.",
    fixed = TRUE,
    class = "pknca_error_be_within_var_ref_not_found"
  )
  d_bad_ref <- d
  d_bad_ref$PK[d_bad_ref$treatment == "R"] <- c(NA_real_, 0, -5, NA_real_)
  expect_error(
    be_within_var(d_bad_ref, "PK", "subject", "period", "treatment", "R"),
    regexp = "Reference value 'R' not found in data.",
    fixed = TRUE,
    class = "pknca_error_be_within_var_ref_not_found"
  )
})

test_that("be_within_var returns named per-arm reference and NA test variability when multiple test formulations are unreplicated", {
  d <- data.frame(
    subject = rep(1:6, each = 4L),
    period = rep(1:4, times = 6L),
    treatment = c(
      rep(c("R", "R", "T1", "T2"), 3L),
      rep(c("T1", "R", "T2", "R"), 3L)
    ),
    PK = exp(c(
      4.6, 4.7, 4.5, 4.4,
      4.8, 4.6, 4.9, 4.7,
      4.5, 4.8, 4.6, 4.5,
      4.7, 4.9, 4.8, 4.6,
      4.4, 4.5, 4.3, 4.7,
      4.6, 4.4, 4.5, 4.6
    ))
  )
  wv <- be_within_var(d, "PK", "subject", "period", "treatment", "R")
  ref_rows <- d[d$treatment == "R", , drop = FALSE]
  fit_ref <- stats::lm(
    log(PK) ~ factor(subject) + factor(period),
    data = ref_rows
  )
  s2w_exp <- stats::deviance(fit_ref) / fit_ref$df.residual
  sw_exp <- sqrt(s2w_exp)
  cvwr_exp <- sqrt(exp(s2w_exp) - 1) * 100
  na_arms <- c(T1 = NA_real_, T2 = NA_real_)

  expect_identical(wv$comparison, "pairwise")
  expect_equal(wv$s2wR, c(T1 = s2w_exp, T2 = s2w_exp), tolerance = 1e-12)
  expect_equal(wv$swR, c(T1 = sw_exp, T2 = sw_exp), tolerance = 1e-12)
  expect_equal(
    wv$cvwr_percent,
    c(T1 = cvwr_exp, T2 = cvwr_exp),
    tolerance = 1e-12
  )
  expect_identical(
    wv$df_wR,
    c(T1 = fit_ref$df.residual, T2 = fit_ref$df.residual)
  )
  expect_identical(wv$swT, na_arms)
  expect_identical(wv$s2wT, na_arms)
  expect_identical(wv$cvwt_percent, na_arms)
  expect_identical(wv$df_wT, na_arms)
  expect_identical(wv$sw_ratio, na_arms)
  expect_identical(wv$sw_ratio_ci_upper, na_arms)

  wv_all <- be_within_var(
    d, "PK", "subject", "period", "treatment", "R",
    comparison = "all_arms"
  )
  expect_identical(wv_all$comparison, "all_arms")
  expect_equal(wv_all$s2wR, s2w_exp, tolerance = 1e-12)
  expect_equal(wv_all$swR, sw_exp, tolerance = 1e-12)
  expect_equal(wv_all$cvwr_percent, cvwr_exp, tolerance = 1e-12)
  expect_identical(wv_all$df_wR, fit_ref$df.residual)
  expect_identical(wv_all$swT, na_arms)
  expect_identical(wv_all$s2wT, na_arms)
  expect_identical(wv_all$cvwt_percent, na_arms)
  expect_identical(wv_all$df_wT, na_arms)
  expect_identical(wv_all$sw_ratio, na_arms)
  expect_identical(wv_all$sw_ratio_ci_upper, na_arms)
})

test_that("ANOVA omits period from the repeated-measures model when only one period is present", {
  work <- data.frame(
    PPTESTCD = "auclast",
    .subject = factor(rep(1:6, each = 2L)),
    .sequence = factor(rep(NA_character_, 12L)),
    .period = factor(rep("1", 12L)),
    .trt = factor(rep(c("R", "T"), times = 6L), levels = c("R", "T")),
    .logval = c(4.0, 4.15, 4.5, 4.55, 3.8, 3.92, 4.2, 4.30, 4.6, 4.78, 4.1, 4.22),
    .units = NA_character_
  )
  diffs <- work$.logval[work$.trt == "T"] - work$.logval[work$.trt == "R"]
  tt <- stats::t.test(diffs, conf.level = 0.90)

  # `be_fit_model_single()` rejects duplicate subject-period rows; the internal
  # ANOVA helpers omit `.period` defensively when given single-period repeats.
  expect_error(
    be_fit_model_single(work, model_type = "anova", scaling = FALSE),
    class = "pknca_error_be_fit_duplicate_period"
  )
  fit <- be_fit_model_anova(work, scaling = FALSE)
  expect_identical(attr(stats::terms(fit$model), "term.labels"), ".trt")

  anova_lm <- .be_anova_fit(work, reference_value = "R")
  expect_identical(
    attr(stats::terms(anova_lm), "term.labels"),
    c(".subject", ".trt")
  )
  ctr <- .be_anova_contrast_est(anova_lm, "R", "T", alpha = 0.10)
  expect_equal(ctr$pe_log, mean(diffs), tolerance = 1e-12)
  expect_equal(
    ctr$se,
    stats::sd(diffs) / sqrt(length(diffs)),
    tolerance = 1e-12
  )
  expect_identical(ctr$df, 5L)
  expect_equal(ctr$gmr_percent, exp(mean(diffs)) * 100, tolerance = 1e-12)
  expect_equal(
    c(ctr$ci_lower, ctr$ci_upper),
    exp(as.numeric(tt$conf.int)) * 100,
    tolerance = 1e-10
  )
})

test_that("print.be_dataset prints row count, reference, test count, and endpoints", {
  ds <- be_dataset(
    make_be_df(nsub = 4, endpoint = "auclast"),
    reference_col = "form", reference_value = "R", endpoints = "auclast"
  )
  out <- capture.output(ret <- print(ds))
  expect_identical(ret, ds)
  expect_identical(
    out,
    c(
      'Bioequivalence dataset: 8 row(s), reference "R", 1 test level(s)',
      "  Endpoints: auclast"
    )
  )
})

test_that(".be_lmer_part_cached falls back to extracting when the cache lacks the endpoint key", {
  skip_if_no_be_mixed()
  ds <- be_dataset(
    make_be_df(nsub = 8, endpoint = "auclast"),
    reference_col = "form", reference_value = "R", endpoints = "auclast"
  )
  fit <- be_fit_model_single(ds$data, "lmer", scaling = FALSE)
  empty_cache <- new.env(parent = emptyenv())
  part_cached <- .be_lmer_part_cached(
    fit, ds$data, alpha = 0.10, lmer_cache = empty_cache
  )
  part_direct <- be_extract_param_lmer(fit, alpha = 0.10)
  expect_equal(part_cached, part_direct)
  expect_identical(ls(empty_cache), character(0))
})

test_that("be_assess parallel ANOVA returns NA arm geometric means when emmeans is unavailable", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel(n_per_arm = 10, seed = 20260927)
  res_full <- be_assess(
    d, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "anova"
  )
  expect_false(anyNA(res_full$gm_reference))
  expect_false(anyNA(res_full$gm_reference_lower))
  expect_false(anyNA(res_full$gm_reference_upper))
  expect_false(anyNA(res_full$gm_test))
  expect_false(anyNA(res_full$gm_test_lower))
  expect_false(anyNA(res_full$gm_test_upper))
  local_without_package("emmeans")
  res_no_emm <- be_assess(
    d, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "anova"
  )
  expect_true(all(is.na(res_no_emm$gm_reference)))
  expect_true(all(is.na(res_no_emm$gm_reference_lower)))
  expect_true(all(is.na(res_no_emm$gm_reference_upper)))
  expect_true(all(is.na(res_no_emm$gm_test)))
  expect_true(all(is.na(res_no_emm$gm_test_lower)))
  expect_true(all(is.na(res_no_emm$gm_test_upper)))
  expect_equal(res_no_emm$gmr_percent, res_full$gmr_percent, tolerance = 1e-12)
  expect_equal(res_no_emm$ci_lower, res_full$ci_lower, tolerance = 1e-12)
  expect_equal(res_no_emm$ci_upper, res_full$ci_upper, tolerance = 1e-12)
  expect_identical(res_no_emm$pass, res_full$pass)
})

test_that("be_assess validates the design argument and checks ABE feasibility", {
  d <- make_be_df(nsub = 6, endpoint = "auclast")
  expect_error(
    be_assess(d, "form", "R", "auclast", design = "2x2x2"),
    regexp = "`design` must be a `be_design` object from `be_design()`.",
    fixed = TRUE,
    class = "pknca_error_be_invalid_design"
  )
  d_one <- data.frame(
    subject = 1:2, sequence = "R", period = 1L, treatment = "R"
  )
  des_one <- be_design(d_one, "subject", "sequence", "period", "treatment", "R")
  expect_error(
    be_assess(d, "form", "R", "auclast", regulator = "ABE", design = des_one),
    regexp = paste(
      "The ABE framework requires both a test and reference formulation,",
      "which the other design does not provide."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
})

test_that("be_assess warns and updates the caption for FDA with model_type = 'lmer' and covariates", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(
    generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40),
    endpoint = "auclast"
  )
  set.seed(20261220)
  subj_wt <- stats::setNames(
    round(stats::rnorm(24, mean = 70, sd = 10)),
    levels(d$subject)
  )
  d$WT <- unname(subj_wt[as.character(d$subject)])

  expect_warning(
    res_fda <- be_assess(
      d, "treatment", "R", "auclast",
      regulator = "FDA", model_type = "lmer", covariates = "WT"
    ),
    regexp = paste(
      "The FDA framework decides its reference-scaled criterion with",
      "intra-subject contrasts, which do not use covariates; covariates",
      "enter the geometric means and the unscaled criterion."
    ),
    fixed = TRUE,
    class = "pknca_warning_be_covariates_isc"
  )
  expect_identical(res_fda$regulator, "FDA")
  expect_identical(res_fda$model_type, "lmer")
  res_abe <- be_assess(
    d, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "lmer", covariates = "WT"
  )
  expect_equal(res_fda$gm_reference, res_abe$gm_reference, tolerance = 1e-12)
  expect_equal(res_fda$gm_test, res_abe$gm_test, tolerance = 1e-12)

  cap <- attr(res_fda, "caption")
  expect_match(
    cap,
    paste(
      "Geometric means (with 90% CI) are least-squares means from",
      "a mixed-effects model (lmerTest::lmer, Satterthwaite degrees of freedom)."
    ),
    fixed = TRUE
  )
  expect_match(
    cap,
    paste(
      "and the unscaled 80.00-125.00% criterion uses a mixed-effects model",
      "(lmerTest::lmer, Satterthwaite degrees of freedom);"
    ),
    fixed = TRUE
  )
  expect_match(
    cap,
    "Covariates do not enter the intra-subject contrasts.",
    fixed = TRUE
  )
})

test_that("be_assess caption and .be_endpoint_model_desc use the false description when no endpoint matches", {
  expect_identical(
    .be_endpoint_model_desc(c(auclast = FALSE), "A", "B", "when true"),
    "B"
  )
  expect_identical(
    .be_endpoint_model_desc(logical(0), "A", "B", "when true"),
    "B"
  )
  skip_if_no_be_mixed()
  d <- make_be_df(nsub = 12, endpoint = "auclast")
  res <- be_assess(
    d, "form", "R", "auclast",
    regulator = "ABE", model_type = "isc"
  )
  expect_identical(res$model_type, "isc")
  expect_match(
    attr(res, "caption"),
    "the geometric mean ratio and its 90% CI come from a fixed-effects ANOVA",
    fixed = TRUE
  )
})

test_that(".be_bootstrap_caption_desc falls back to n_boot when surviving counts are omitted", {
  expected <- paste(
    "200 replicates of a stratified nonparametric bootstrap",
    "(Shen and Machado 2017)"
  )
  expect_identical(.be_bootstrap_caption_desc(200L), expected)
  expect_identical(.be_bootstrap_caption_desc(200L, integer(0)), expected)
  cap <- .be_caption(be_regulator("ABE"), "bootstrap", 0.10, n_boot = 200L)
  expect_match(
    cap,
    sprintf("each 90%% CI is the percentile interval of %s.", expected),
    fixed = TRUE
  )
})

# Build a deterministic long bioequivalence data frame from explicit sequence
# vectors (named list of character vectors) and subject counts per sequence.
make_be_seq_long <- function(seqs, n_per, seed = 20261230, cv_wr = 0.45,
                             cv_wt = 0.40, gmr = 1.05, bsv = 0.35,
                             endpoint = "auclast",
                             units = if (endpoint == "cmax") "ng/mL" else "h*ng/mL") {
  set.seed(seed)
  swR <- sqrt(log(cv_wr^2 + 1))
  swT <- sqrt(log(cv_wt^2 + 1))
  d <- make_be_sequences(seqs, n_per)
  nsub <- max(d$subject)
  b <- stats::rnorm(nsub, sd = bsv)
  sd_row <- ifelse(d$treatment == "R", swR, swT)
  eff_row <- ifelse(d$treatment == "R", 0, log(gmr))
  trt_levels <- c("R", sort(setdiff(unique(d$treatment), "R")))
  data.frame(
    subject = factor(d$subject),
    sequence = factor(d$sequence),
    period = factor(d$period),
    treatment = factor(d$treatment, levels = trt_levels),
    PPTESTCD = endpoint,
    PPORRES = exp(log(100) + eff_row + b[d$subject] + stats::rnorm(nrow(d), sd = sd_row)),
    PPORRESU = units
  )
}

test_that("be_assess warns once when FDA ISC period weights do not cancel", {
  skip_if_no_be_mixed()

  # Case 1: two-sequence TRR/RTR partial replicate; period weights are
  # (+1/4, +1/4, -1/2), so a +0.8 log shift in period 3 multiplies the RSABE
  # ratio by exp(-0.4).
  dp <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.45, cv_wt = 0.40)
  d_2seq <- dp[dp$sequence %in% c("TRR", "RTR"), ]
  d_2seq$sequence <- droplevels(d_2seq$sequence)
  d_2seq_long <- be_replicate_long(d_2seq)

  out_2seq <- collect_warnings(
    be_assess(d_2seq_long, "treatment", "R", "auclast", regulator = "FDA")
  )
  unbal_idx <- which(vapply(
    out_2seq$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(unbal_idx), 1L)
  msg_2seq <- conditionMessage(out_2seq$warnings[[unbal_idx]])
  expect_match(msg_2seq, "Endpoint 'auclast' ('T' vs 'R')", fixed = TRUE)
  expect_match(msg_2seq, "periods 1, 2, 3", fixed = TRUE)
  expect_match(msg_2seq, "period effect", fixed = TRUE)

  res_2seq <- out_2seq$value
  expect_identical(res_2seq$rule, "RSABE")
  expect_identical(res_2seq$n, 16L)
  expect_equal(res_2seq$gmr_percent, 104.30751774, tolerance = 1e-6)
  expect_equal(res_2seq$ci_lower, 81.98919687, tolerance = 1e-6)
  expect_equal(res_2seq$ci_upper, 132.70112007, tolerance = 1e-6)
  expect_equal(res_2seq$criterion, -0.07138021, tolerance = 1e-6)

  # Period-3 log shift of +0.8 warns once and shifts the ratio by exp(-0.4).
  d_2seq_shift <- d_2seq
  d_2seq_shift$PK[d_2seq_shift$period == "3"] <-
    d_2seq_shift$PK[d_2seq_shift$period == "3"] * exp(0.8)
  out_shift <- collect_warnings(
    be_assess(
      be_replicate_long(d_2seq_shift), "treatment", "R", "auclast",
      regulator = "FDA"
    )
  )
  expect_identical(
    sum(vapply(
      out_shift$warnings, inherits, logical(1),
      what = "pknca_warning_be_isc_period_unbalanced"
    )),
    1L
  )
  expect_equal(out_shift$value$gmr_percent, 69.91942010, tolerance = 1e-6)
  expect_equal(out_shift$value$ci_lower, 54.95900222, tolerance = 1e-6)
  expect_equal(out_shift$value$ci_upper, 88.95222091, tolerance = 1e-6)
  expect_equal(out_shift$value$criterion, 0.19340907, tolerance = 1e-6)

  # Derived sequences (no sequence column) also warn once with identical values.
  d_2seq_noseq <- d_2seq_long[, setdiff(names(d_2seq_long), "sequence")]
  out_noseq <- collect_warnings(
    be_assess(d_2seq_noseq, "treatment", "R", "auclast", regulator = "FDA")
  )
  expect_identical(
    sum(vapply(
      out_noseq$warnings, inherits, logical(1),
      what = "pknca_warning_be_isc_period_unbalanced"
    )),
    1L
  )
  expect_equal(out_noseq$value$gmr_percent, 104.30751774, tolerance = 1e-6)

  # Case 2: TRR/RTR/RRT when no RRT subject is complete (all RRT miss period 3).
  d_no_rrt <- dp[!(dp$sequence == "RRT" & dp$period == "3"), ]
  out_no_rrt <- collect_warnings(
    be_assess(
      be_replicate_long(d_no_rrt), "treatment", "R", "auclast",
      regulator = "FDA"
    )
  )
  unbal_rrt <- which(vapply(
    out_no_rrt$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(unbal_rrt), 1L)
  expect_match(
    conditionMessage(out_no_rrt$warnings[[unbal_rrt]]),
    "periods 1, 2, 3",
    fixed = TRUE
  )
  expect_equal(out_no_rrt$value$gmr_percent, 104.30751774, tolerance = 1e-6)
  expect_identical(out_no_rrt$value$n, 16L)

  # Also when half of RRT subjects miss period 1 and half miss period 3 (so no
  # RRT subject has both max reference and max test administrations).
  rrt_subjs <- unique(as.character(dp$subject[dp$sequence == "RRT"]))
  rrt_first <- rrt_subjs[seq_len(length(rrt_subjs) / 2L)]
  rrt_second <- setdiff(rrt_subjs, rrt_first)
  d_split_rrt <- dp[!(
    (as.character(dp$subject) %in% rrt_first & dp$period == "1") |
      (as.character(dp$subject) %in% rrt_second & dp$period == "3")
  ), ]
  out_split_rrt <- collect_warnings(
    be_assess(
      be_replicate_long(d_split_rrt), "treatment", "R", "auclast",
      regulator = "FDA"
    )
  )
  expect_identical(
    sum(vapply(
      out_split_rrt$warnings, inherits, logical(1),
      what = "pknca_warning_be_isc_period_unbalanced"
    )),
    1L
  )
  expect_equal(out_split_rrt$value$gmr_percent, 104.30751774, tolerance = 1e-6)

  # Unscaled fallback on TRR/RTR (swR < 0.294) uses a model with a period term,
  # so it does not warn and is invariant to the period-3 shift.
  dp_lo <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.15, cv_wt = 0.15)
  d_2seq_lo <- dp_lo[dp_lo$sequence %in% c("TRR", "RTR"), ]
  d_2seq_lo$sequence <- droplevels(d_2seq_lo$sequence)
  d_2seq_lo_shift <- d_2seq_lo
  d_2seq_lo_shift$PK[d_2seq_lo_shift$period == "3"] <-
    d_2seq_lo_shift$PK[d_2seq_lo_shift$period == "3"] * exp(0.8)
  expect_no_warning(
    res_lo <- be_assess(
      be_replicate_long(d_2seq_lo), "treatment", "R", "auclast",
      regulator = "FDA"
    )
  )
  expect_no_warning(
    res_lo_shift <- be_assess(
      be_replicate_long(d_2seq_lo_shift), "treatment", "R", "auclast",
      regulator = "FDA"
    )
  )
  expect_identical(res_lo$rule, "ABE")
  expect_equal(res_lo$gmr_percent, res_lo_shift$gmr_percent, tolerance = 1e-8)

  # Frameworks using a model with a period term never warn on TRR/RTR.
  for (rg in c("ABE", "EMA", "HC", "GCC", "descriptive")) {
    expect_no_warning(
      be_assess(d_2seq_long, "treatment", "R", "auclast", regulator = rg)
    )
  }
})

test_that("balanced-period designs and partial dropout do not trigger ISC period warning", {
  skip_if_no_be_mixed()

  # TRTR/RTRT (unbalanced subject counts): RSABE and NTID do not warn.
  d_full <- make_be_seq_long(
    list(TRTR = c("T", "R", "T", "R"), RTRT = c("R", "T", "R", "T")),
    c(10L, 14L),
    seed = 20261231
  )
  expect_no_warning(
    res_full_fda <- be_assess(d_full, "treatment", "R", "auclast", regulator = "FDA")
  )
  expect_identical(res_full_fda$rule, "RSABE")
  expect_no_warning(
    res_full_ntid <- be_assess(d_full, "treatment", "R", "auclast", regulator = "NTID")
  )
  expect_identical(res_full_ntid$rule, "NTID")

  # TRT/RTR (3-period full replicate, unbalanced subject counts, >= 12 ref reps).
  d_trt_rtr <- make_be_seq_long(
    list(TRT = c("T", "R", "T"), RTR = c("R", "T", "R")),
    c(10L, 14L),
    seed = 20261232
  )
  expect_no_warning(
    res_trtr <- be_assess(d_trt_rtr, "treatment", "R", "auclast", regulator = "FDA")
  )
  expect_identical(res_trtr$rule, "RSABE")
  expect_no_warning(
    res_trtr_ntid <- be_assess(
      d_trt_rtr, "treatment", "R", "auclast", regulator = "NTID"
    )
  )
  expect_identical(res_trtr_ntid$rule, "NTID")

  # TRR/RTR/RRT complete and unbalanced.
  d_part_unbal <- make_be_seq_long(
    list(
      TRR = c("T", "R", "R"),
      RTR = c("R", "T", "R"),
      RRT = c("R", "R", "T")
    ),
    c(10L, 8L, 6L),
    seed = 20261233
  )
  expect_no_warning(
    res_part <- be_assess(
      d_part_unbal, "treatment", "R", "auclast", regulator = "FDA"
    )
  )
  expect_identical(res_part$rule, "RSABE")

  # Subject dropout that leaves every sequence represented must not warn
  # (with explicit sequence and with derived sequence).
  d_drop <- d_part_unbal[!(
    (as.character(d_part_unbal$subject) == "1" & d_part_unbal$period == "3") |
      (as.character(d_part_unbal$subject) == "11" & d_part_unbal$period == "2") |
      (as.character(d_part_unbal$subject) == "19" & d_part_unbal$period == "3")
  ), ]
  expect_no_warning(
    res_drop <- be_assess(d_drop, "treatment", "R", "auclast", regulator = "FDA")
  )
  expect_identical(res_drop$rule, "RSABE")
  expect_identical(res_drop$n, 21L)

  d_drop_noseq <- d_drop[, setdiff(names(d_drop), "sequence")]
  expect_no_warning(
    res_drop_noseq <- be_assess(
      d_drop_noseq, "treatment", "R", "auclast", regulator = "FDA"
    )
  )
  expect_equal(res_drop_noseq$gmr_percent, res_drop$gmr_percent, tolerance = 1e-10)

  # TR/RT (2x2 crossover): zero period weights in .be_isc() and no warning.
  d_2x2 <- generate_be_replicate(24, 20240501, "2x2", cv_wr = 0.25, cv_wt = 0.25)
  isc_2x2 <- .be_isc(be_isc_work(d_2x2), "R", "T")
  expect_equal(isc_2x2$period_weights, c("1" = 0, "2" = 0), tolerance = 1e-12)
  expect_no_warning(
    be_assess(be_replicate_long(d_2x2), "treatment", "R", "auclast", regulator = "ABE")
  )
})

test_that("ISC period warning applies to NTID, collapses in be_compare, and scopes by endpoint and arm", {
  skip_if_no_be_mixed()

  # TTRR/TRTR full replicate: net weights are (+0.5, 0, 0, -0.5), so only
  # periods 1 and 4 do not cancel.
  d_ttrr <- make_be_seq_long(
    list(TTRR = c("T", "T", "R", "R"), TRTR = c("T", "R", "T", "R")),
    c(12L, 12L),
    seed = 20261230, cv_wr = 0.45, cv_wt = 0.40
  )

  # RSABE warns once naming periods 1, 4 (not 2 or 3) and the ratio.
  expected_fda_msg <- paste(
    "Endpoint 'auclast' ('T' vs 'R'): period effects do not cancel in the",
    "intra-subject contrast estimate (non-zero net weight for periods 1, 4),",
    "so the ratio may carry a period effect."
  )
  out_fda <- collect_warnings(
    be_assess(d_ttrr, "treatment", "R", "auclast", regulator = "FDA")
  )
  idx_fda <- which(vapply(
    out_fda$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(idx_fda), 1L)
  msg_fda <- conditionMessage(out_fda$warnings[[idx_fda]])
  expect_identical(msg_fda, expected_fda_msg)

  # NTID reports the model ratio (no period effect) and decides with the ISC
  # scaled criterion, so it warns once naming periods 1, 4 and the scaled
  # criterion.
  expected_ntid_msg <- paste(
    "Endpoint 'auclast' ('T' vs 'R'): period effects do not cancel in the",
    "intra-subject contrast estimate (non-zero net weight for periods 1, 4),",
    "so the scaled criterion may carry a period effect."
  )
  out_ntid <- collect_warnings(
    be_assess(d_ttrr, "treatment", "R", "auclast", regulator = "NTID")
  )
  idx_ntid <- which(vapply(
    out_ntid$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(idx_ntid), 1L)
  msg_ntid <- conditionMessage(out_ntid$warnings[[idx_ntid]])
  expect_identical(msg_ntid, expected_ntid_msg)

  # HVNTID is unscaled (uses only the FDA mixed model with a period term and
  # within-subject variances with sequence:period), so it does not warn and is
  # invariant to a period-4 shift.  For NTID, the period-4 shift leaves the
  # reported ratio invariant while changing the scaled criterion.
  d_ttrr_shift <- d_ttrr
  d_ttrr_shift$PPORRES[d_ttrr_shift$period == "4"] <-
    d_ttrr_shift$PPORRES[d_ttrr_shift$period == "4"] * exp(0.8)
  out_ntid_shift <- collect_warnings(
    be_assess(d_ttrr_shift, "treatment", "R", "auclast", regulator = "NTID")
  )
  expect_equal(
    out_ntid$value$gmr_percent, out_ntid_shift$value$gmr_percent,
    tolerance = 1e-8
  )
  expect_false(
    isTRUE(all.equal(out_ntid$value$criterion, out_ntid_shift$value$criterion))
  )
  expect_no_warning(
    res_hv <- be_assess(d_ttrr, "treatment", "R", "auclast", regulator = "HVNTID")
  )
  expect_no_warning(
    res_hv_shift <- be_assess(
      d_ttrr_shift, "treatment", "R", "auclast", regulator = "HVNTID"
    )
  )
  expect_equal(res_hv$gmr_percent, res_hv_shift$gmr_percent, tolerance = 1e-8)

  # be_compare() signals each distinct ISC period warning once (ratio for FDA,
  # scaled criterion for NTID) and collapses identical warnings across
  # repeated frameworks.
  out_cmp <- collect_warnings(
    be_compare(
      d_ttrr, "treatment", "R", "auclast",
      regulators = c("ABE", "EMA", "FDA", "NTID", "HVNTID")
    )
  )
  idx_cmp <- which(vapply(
    out_cmp$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(idx_cmp), 2L)
  expect_identical(
    vapply(out_cmp$warnings[idx_cmp], conditionMessage, character(1)),
    c(expected_fda_msg, expected_ntid_msg)
  )
  out_cmp_dup <- collect_warnings(
    be_compare(
      d_ttrr, "treatment", "R", "auclast",
      regulators = c("FDA", "FDA", "NTID", "NTID")
    )
  )
  idx_cmp_dup <- which(vapply(
    out_cmp_dup$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(
    vapply(out_cmp_dup$warnings[idx_cmp_dup], conditionMessage, character(1)),
    c(expected_fda_msg, expected_ntid_msg)
  )

  # Multiple endpoints on TRR/RTR: cmax (high CVwR -> RSABE) warns once while
  # auclast (low CVwR -> unscaled ABE fallback) does not warn.
  dp_hi <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.45, cv_wt = 0.40)
  dp_lo <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.15, cv_wt = 0.15)
  d_2ep <- rbind(
    be_replicate_long(
      droplevels(dp_hi[dp_hi$sequence %in% c("TRR", "RTR"), ]),
      endpoint = "cmax"
    ),
    be_replicate_long(
      droplevels(dp_lo[dp_lo$sequence %in% c("TRR", "RTR"), ]),
      endpoint = "auclast"
    )
  )
  out_2ep <- collect_warnings(
    be_assess(d_2ep, "treatment", "R", c("cmax", "auclast"), regulator = "FDA")
  )
  idx_2ep <- which(vapply(
    out_2ep$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(idx_2ep), 1L)
  expect_match(
    conditionMessage(out_2ep$warnings[[idx_2ep]]),
    "Endpoint 'cmax' ('T' vs 'R')",
    fixed = TRUE
  )

  # Both endpoints high CVwR -> warns once per endpoint (twice total).
  d_2ep_hi <- rbind(
    be_replicate_long(
      droplevels(dp_hi[dp_hi$sequence %in% c("TRR", "RTR"), ]),
      endpoint = "cmax"
    ),
    be_replicate_long(
      droplevels(dp_hi[dp_hi$sequence %in% c("TRR", "RTR"), ]),
      endpoint = "auclast"
    )
  )
  out_2ep_hi <- collect_warnings(
    be_assess(d_2ep_hi, "treatment", "R", c("cmax", "auclast"), regulator = "FDA")
  )
  idx_2ep_hi <- which(vapply(
    out_2ep_hi$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(idx_2ep_hi), 2L)

  # Multi-arm pairwise: T1 vs R uses TRR/RTR (warns), T2 vs R uses TRR/RTR/RRT
  # (balanced, does not warn).
  d_t1 <- make_be_seq_long(
    list(T1RR = c("T1", "R", "R"), RT1R = c("R", "T1", "R")),
    c(8L, 8L),
    seed = 20261234
  )
  d_t1$treatment <- as.character(d_t1$treatment)
  d_t1$subject <- paste0("A", d_t1$subject)
  d_t2 <- make_be_seq_long(
    list(
      T2RR = c("T2", "R", "R"),
      RT2R = c("R", "T2", "R"),
      RRT2 = c("R", "R", "T2")
    ),
    c(6L, 6L, 6L),
    seed = 20261235
  )
  d_t2$treatment <- as.character(d_t2$treatment)
  d_t2$subject <- paste0("B", d_t2$subject)
  d_multi <- rbind(d_t1, d_t2)
  out_multi <- collect_warnings(
    be_assess(
      d_multi, "treatment", "R", "auclast",
      regulator = "FDA", comparison = "pairwise"
    )
  )
  idx_multi <- which(vapply(
    out_multi$warnings, inherits, logical(1),
    what = "pknca_warning_be_isc_period_unbalanced"
  ))
  expect_identical(length(idx_multi), 1L)
  msg_multi <- conditionMessage(out_multi$warnings[[idx_multi]])
  expect_match(msg_multi, "Endpoint 'auclast' ('T1' vs 'R')", fixed = TRUE)
  expect_false(grepl("T2", msg_multi, fixed = TRUE))

  # Direct 3-stage pipeline warns only at be_table() for RSABE/NTID, not at
  # fit or extract, and uses fallback prefix when endpoint is NA.
  d_2seq_long <- be_replicate_long(
    droplevels(dp_hi[dp_hi$sequence %in% c("TRR", "RTR"), ])
  )
  ds_2seq <- be_dataset(d_2seq_long, "treatment", "R", "auclast")$data
  expect_no_warning(fit_2seq <- be_fit_model_single(ds_2seq, "isc"))
  expect_no_warning(p_2seq <- be_extract_param(fit_2seq, ds_2seq))
  p_2seq$endpoint <- "auclast"
  expect_no_warning(be_table(p_2seq, "EMA"))
  w_tbl_fda <- collect_warnings(be_table(p_2seq, "FDA"))
  expect_identical(length(w_tbl_fda$warnings), 1L)
  expect_s3_class(
    w_tbl_fda$warnings[[1L]], "pknca_warning_be_isc_period_unbalanced"
  )
  expect_identical(
    conditionMessage(w_tbl_fda$warnings[[1L]]),
    paste(
      "Endpoint 'auclast' ('T' vs 'R'): period effects do not cancel in the",
      "intra-subject contrast estimate (non-zero net weight for periods 1, 2, 3),",
      "so the ratio may carry a period effect."
    )
  )
  p_na_ep <- p_2seq
  p_na_ep$endpoint <- NA_character_
  w_tbl_na <- collect_warnings(be_table(p_na_ep, "FDA"))
  expect_identical(length(w_tbl_na$warnings), 1L)
  expect_s3_class(
    w_tbl_na$warnings[[1L]], "pknca_warning_be_isc_period_unbalanced"
  )
  expect_identical(
    conditionMessage(w_tbl_na$warnings[[1L]]),
    paste(
      "Treatment comparison ('T' vs 'R'): period effects do not cancel in the",
      "intra-subject contrast estimate (non-zero net weight for periods 1, 2, 3),",
      "so the ratio may carry a period effect."
    )
  )
  ds_ttrr <- be_dataset(d_ttrr, "treatment", "R", "auclast")$data
  expect_no_warning(fit_ttrr <- be_fit_model_single(ds_ttrr, "isc"))
  expect_no_warning(p_ttrr <- be_extract_param(fit_ttrr, ds_ttrr))
  p_ttrr$endpoint <- "auclast"
  w_tbl_ntid <- collect_warnings(be_table(p_ttrr, "NTID"))
  expect_identical(length(w_tbl_ntid$warnings), 1L)
  expect_s3_class(
    w_tbl_ntid$warnings[[1L]], "pknca_warning_be_isc_period_unbalanced"
  )
  expect_identical(conditionMessage(w_tbl_ntid$warnings[[1L]]), expected_ntid_msg)
  p_ttrr_na <- p_ttrr
  p_ttrr_na$endpoint <- NA_character_
  w_tbl_ntid_na <- collect_warnings(be_table(p_ttrr_na, "NTID"))
  expect_identical(length(w_tbl_ntid_na$warnings), 1L)
  expect_s3_class(
    w_tbl_ntid_na$warnings[[1L]], "pknca_warning_be_isc_period_unbalanced"
  )
  expect_identical(
    conditionMessage(w_tbl_ntid_na$warnings[[1L]]),
    paste(
      "Treatment comparison ('T' vs 'R'): period effects do not cancel in the",
      "intra-subject contrast estimate (non-zero net weight for periods 1, 4),",
      "so the scaled criterion may carry a period effect."
    )
  )
})

test_that(".be_isc_period_weights and .be_signal_isc_period_unbalanced handle exact and degenerate inputs", {
  dp <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.45, cv_wt = 0.40)
  w_part <- be_isc_work(dp)
  expect_equal(
    .be_isc(w_part, "R", "T")$period_weights,
    c("1" = 0, "2" = 0, "3" = 0),
    tolerance = 1e-12
  )

  d_2seq <- droplevels(dp[dp$sequence %in% c("TRR", "RTR"), ])
  expect_equal(
    .be_isc(be_isc_work(d_2seq), "R", "T")$period_weights,
    c("1" = 0.25, "2" = 0.25, "3" = -0.5),
    tolerance = 1e-12
  )

  d_ttrr <- make_be_seq_long(
    list(TTRR = c("T", "T", "R", "R"), TRTR = c("T", "R", "T", "R")),
    c(4L, 6L),
    seed = 20261236
  )
  w_ttrr <- data.frame(
    .subject = d_ttrr$subject,
    .sequence = d_ttrr$sequence,
    .period = d_ttrr$period,
    .trt = as.character(d_ttrr$treatment),
    .logval = log(d_ttrr$PPORRES)
  )
  expect_equal(
    .be_isc(w_ttrr, "R", "T")$period_weights,
    c("1" = 0.5, "2" = 0, "3" = 0, "4" = -0.5),
    tolerance = 1e-12
  )

  # Degenerate inputs to .be_isc_period_weights().
  empty_w <- stats::setNames(numeric(0), character(0))
  expect_identical(
    .be_isc_period_weights(w_part[0L, ], factor(), character(), logical(), "R", "T"),
    empty_w
  )
  subj_part <- droplevels(factor(w_part$.subject))
  seq_part <- rep("TRR", nlevels(subj_part))
  expect_identical(
    .be_isc_period_weights(w_part, subj_part, seq_part, rep(FALSE, nlevels(subj_part)), "R", "T"),
    empty_w
  )
  seq_na <- seq_part
  seq_na[1L] <- NA_character_
  expect_identical(
    .be_isc_period_weights(w_part, subj_part, seq_na, rep(TRUE, nlevels(subj_part)), "R", "T"),
    empty_w
  )
  w_naper <- w_part
  w_naper$.period <- factor(rep(NA_character_, nrow(w_naper)))
  expect_identical(
    .be_isc_period_weights(w_naper, subj_part, seq_part, rep(TRUE, nlevels(subj_part)), "R", "T"),
    empty_w
  )
  expect_identical(
    .be_isc_period_weights(w_part, subj_part, seq_part, rep(TRUE, nlevels(subj_part)), "X", "Y"),
    empty_w
  )
  # Single period: subject with both T and R in period 1 cancels to 0.
  w_1p <- data.frame(
    .subject = factor(c(1, 1, 2, 2)),
    .sequence = factor(c("S", "S", "S", "S")),
    .period = factor(c(1, 1, 1, 1)),
    .trt = c("T", "R", "T", "R"),
    .logval = c(4.6, 4.5, 4.7, 4.6)
  )
  expect_equal(
    .be_isc_period_weights(w_1p, w_1p$.subject, c("S", "S"), c(TRUE, TRUE), "R", "T"),
    c("1" = 0),
    tolerance = 1e-12
  )

  # Degenerate and boundary inputs to .be_isc_unbalanced_periods().
  expect_identical(.be_isc_unbalanced_periods(empty_w), character(0))
  expect_identical(
    .be_isc_unbalanced_periods(c("1" = 1e-15, "2" = -1e-15)),
    character(0)
  )
  expect_identical(
    .be_isc_unbalanced_periods(c("1" = 1e-6, "2" = NA_real_, "3" = -1e-6)),
    c("1", "3")
  )

  # Degenerate inputs to .be_signal_isc_period_unbalanced().
  tbl_stub <- data.frame(endpoint = "auclast", test = "T", stringsAsFactors = FALSE)
  rec_stub <- list(list(arm = "T", ref_level = "R", periods = c("1", "2"), endpoint = "auclast"))
  expect_no_warning(.be_signal_isc_period_unbalanced(tbl_stub, NULL, TRUE))
  expect_no_warning(.be_signal_isc_period_unbalanced(tbl_stub, list(), TRUE))
  expect_no_warning(.be_signal_isc_period_unbalanced(tbl_stub[0L, ], rec_stub, logical(0)))
  expect_no_warning(.be_signal_isc_period_unbalanced(tbl_stub, rec_stub, FALSE))
  rec_empty_p <- list(list(arm = "T", ref_level = "R", periods = character(0), endpoint = "auclast"))
  expect_no_warning(.be_signal_isc_period_unbalanced(tbl_stub, rec_empty_p, TRUE))
  # Unmatched endpoint/arm when entry$endpoint is NULL
  rec_no_ep <- list(list(arm = "T2", ref_level = "R", periods = c("1", "2")))
  expect_no_warning(.be_signal_isc_period_unbalanced(tbl_stub, rec_no_ep, TRUE))

  # Exact messages for single-period unbalanced warning with default and NTID
  # quantities.
  rec_1p <- list(list(arm = "T", ref_level = "R", periods = "3", endpoint = "auclast"))
  w_1p_ratio <- collect_warnings(
    .be_signal_isc_period_unbalanced(tbl_stub, rec_1p, TRUE)
  )
  expect_identical(length(w_1p_ratio$warnings), 1L)
  expect_s3_class(
    w_1p_ratio$warnings[[1L]], "pknca_warning_be_isc_period_unbalanced"
  )
  expect_identical(
    conditionMessage(w_1p_ratio$warnings[[1L]]),
    paste(
      "Endpoint 'auclast' ('T' vs 'R'): period effects do not cancel in the",
      "intra-subject contrast estimate (non-zero net weight for period 3),",
      "so the ratio may carry a period effect."
    )
  )
  w_1p_crit <- collect_warnings(
    .be_signal_isc_period_unbalanced(
      tbl_stub, rec_1p, TRUE, quantity = "the scaled criterion"
    )
  )
  expect_identical(length(w_1p_crit$warnings), 1L)
  expect_s3_class(
    w_1p_crit$warnings[[1L]], "pknca_warning_be_isc_period_unbalanced"
  )
  expect_identical(
    conditionMessage(w_1p_crit$warnings[[1L]]),
    paste(
      "Endpoint 'auclast' ('T' vs 'R'): period effects do not cancel in the",
      "intra-subject contrast estimate (non-zero net weight for period 3),",
      "so the scaled criterion may carry a period effect."
    )
  )
})

test_that("be_dataset() keeps only requested endpoints before building factors and design rows", {
  d_auc <- make_be_df(nsub = 24, seed = 123, endpoint = "auclast")
  d_inf <- make_be_df(nsub = 24, seed = 124, endpoint = "aucinf.obs")
  d_cmax <- make_be_df(nsub = 24, seed = 125, endpoint = "cmax")

  ds_only <- be_dataset(d_auc, "form", "R", endpoints = "auclast")
  ds_both <- be_dataset(rbind(d_auc, d_inf), "form", "R", endpoints = "auclast")
  ds_rev <- be_dataset(rbind(d_inf, d_auc), "form", "R", endpoints = "auclast")
  expect_identical(nrow(ds_both$data), 48L)
  expect_identical(unique(ds_both$data$PPTESTCD), "auclast")
  expect_identical(ds_both$endpoints, "auclast")
  expect_identical(ds_both$test_levels, "T")
  expect_identical(ds_both$data, ds_only$data)
  expect_identical(ds_rev$data, ds_only$data)

  # Two requested endpoints are both kept while a third unrequested one is dropped.
  ds_two <- be_dataset(
    rbind(d_auc, d_inf, d_cmax), "form", "R", endpoints = c("auclast", "cmax")
  )
  expect_identical(nrow(ds_two$data), 96L)
  expect_identical(ds_two$endpoints, c("auclast", "cmax"))
  expect_identical(sort(unique(ds_two$data$PPTESTCD)), c("auclast", "cmax"))

  # An extra arm, subject, sequence, period, or covariate level in an
  # unrequested endpoint does not enter test_levels, factor levels, or design_rows.
  d_auc_cov <- d_auc
  d_auc_cov$SITE <- rep(c("A", "B"), length.out = nrow(d_auc_cov))
  d_auc_cov$SITE_F <- factor(d_auc_cov$SITE, levels = c("A", "B", "C"))
  d_extra <- d_inf
  d_extra$form[d_extra$form == "T"] <- "T2"
  d_extra$SITE <- "C"
  d_extra$SITE_F <- factor("C", levels = c("A", "B", "C"))
  d_extra_subj <- data.frame(
    subject = 25L, sequence = "AB", period = 3L, form = "T3",
    PPTESTCD = "aucinf.obs", PPORRES = 110, PPORRESU = "h*ng/mL",
    SITE = "C", SITE_F = factor("C", levels = c("A", "B", "C"))
  )
  ds_extra <- be_dataset(
    rbind(d_auc_cov, d_extra, d_extra_subj), "form", "R",
    endpoints = "auclast", covariates = c("SITE", "SITE_F")
  )
  expect_identical(nrow(ds_extra$data), 48L)
  expect_identical(ds_extra$test_levels, "T")
  expect_identical(levels(ds_extra$data$.trt), c("R", "T"))
  expect_identical(levels(ds_extra$data$.cov_SITE), c("A", "B"))
  expect_identical(levels(ds_extra$data$.cov_SITE_F), c("A", "B"))
  expect_false("25" %in% levels(ds_extra$data$.subject))
  expect_false("AB" %in% levels(ds_extra$data$.sequence))
  expect_false("3" %in% levels(ds_extra$data$.period))
  expect_identical(nrow(ds_extra$design_rows), 48L)

  # Endpoints named by CDISC code or dense/sparse twins keep matching.
  d_cdisc <- rbind(
    make_be_df(nsub = 6, seed = 1, endpoint = "AUCLST"),
    make_be_df(nsub = 6, seed = 2, endpoint = "CMAX")
  )
  ds_cdisc <- be_dataset(d_cdisc, "form", "R", endpoints = "AUCLST")
  expect_identical(nrow(ds_cdisc$data), 12L)
  expect_identical(ds_cdisc$endpoints, "AUCLST")
  expect_identical(unique(ds_cdisc$data$PPTESTCD), "AUCLST")

  d_twin <- rbind(
    make_be_df(nsub = 6, seed = 1, endpoint = "auclast"),
    make_be_df(nsub = 6, seed = 2, endpoint = "sparse_auclast")
  )
  ds_sparse <- be_dataset(d_twin, "form", "R", endpoints = "sparse_auclast")
  expect_identical(nrow(ds_sparse$data), 12L)
  expect_identical(ds_sparse$endpoints, "sparse_auclast")
  expect_identical(unique(ds_sparse$data$PPTESTCD), "sparse_auclast")
  ds_dense <- be_dataset(d_twin, "form", "R", endpoints = "auclast")
  expect_identical(nrow(ds_dense$data), 12L)
  expect_identical(ds_dense$endpoints, "auclast")
  expect_identical(unique(ds_dense$data$PPTESTCD), "auclast")

  # Degenerate inputs to .be_filter_endpoints(): empty, NA, single row, factor.
  expect_identical(nrow(.be_filter_endpoints(d_auc[0L, ], "auclast")), 0L)
  d_na_ep <- d_auc[1:2, ]
  d_na_ep$PPTESTCD[2L] <- NA_character_
  expect_identical(nrow(.be_filter_endpoints(d_na_ep, "auclast")), 1L)
  expect_identical(nrow(.be_filter_endpoints(d_auc[1L, ], "cmax")), 0L)
  d_fac <- d_twin
  d_fac$PPTESTCD <- factor(d_fac$PPTESTCD)
  expect_identical(nrow(.be_filter_endpoints(d_fac, "sparse_auclast")), 12L)
})

test_that("be_fit_model_single() matches single-endpoint input and rejects multiple endpoints or duplicate periods", {
  d_auc <- make_be_df(nsub = 24, seed = 123, endpoint = "auclast")
  d_inf <- make_be_df(nsub = 24, seed = 124, endpoint = "aucinf.obs")
  ds_only <- be_dataset(d_auc, "form", "R", endpoints = "auclast")
  ds_both <- be_dataset(rbind(d_auc, d_inf), "form", "R", endpoints = "auclast")

  fit_both <- be_fit_model_single(ds_both$data, "anova", scaling = FALSE)
  fit_only <- be_fit_model_single(ds_only$data, "anova", scaling = FALSE)
  expect_equal(
    stats::coef(fit_both$model), stats::coef(fit_only$model), tolerance = 1e-12
  )
  expect_identical(stats::df.residual(fit_both$model), 44L)
  expect_identical(
    stats::df.residual(fit_both$model), stats::df.residual(fit_only$model)
  )
  expect_equal(
    stats::fitted(fit_both$model), stats::fitted(fit_only$model),
    tolerance = 1e-12
  )

  # Passing two endpoints from be_dataset() is a classed error.
  ds_two <- be_dataset(
    rbind(d_auc, d_inf), "form", "R", endpoints = c("auclast", "aucinf.obs")
  )
  err_multi <- expect_error(
    be_fit_model_single(ds_two$data, "anova", scaling = FALSE),
    regexp = "2 endpoints \\(auclast, aucinf\\.obs\\)",
    class = "pknca_error_be_fit_multiple_endpoints"
  )
  expect_false(inherits(err_multi, "pknca_error_be_not_estimable"))
  expect_error(
    be_fit_model_single(
      ds_two$data, "anova", scaling = FALSE, comparison = "all_arms"
    ),
    class = "pknca_error_be_fit_multiple_endpoints"
  )

  # Disjoint subjects across two endpoints still trigger the multi-endpoint error.
  d_disj <- rbind(
    d_auc[d_auc$subject <= 12L, ], d_inf[d_inf$subject > 12L, ]
  )
  ds_disj <- be_dataset(
    d_disj, "form", "R", endpoints = c("auclast", "aucinf.obs")
  )
  expect_error(
    be_fit_model_single(ds_disj$data, "anova", scaling = FALSE),
    class = "pknca_error_be_fit_multiple_endpoints"
  )

  # An NA PPTESTCD mixed with a named endpoint triggers the multi-endpoint error.
  d_na_ep <- ds_only$data
  d_na_ep$PPTESTCD[1L] <- NA_character_
  expect_error(
    be_fit_model_single(d_na_ep, "anova", scaling = FALSE),
    class = "pknca_error_be_fit_multiple_endpoints"
  )

  # More than one row per subject and period for a single endpoint is a classed error.
  d_dup_per <- rbind(ds_only$data, ds_only$data[1L, ])
  err_dup <- expect_error(
    be_fit_model_single(d_dup_per, "anova", scaling = FALSE),
    regexp = "Subject\\(s\\) 1 have more than one row in a period",
    class = "pknca_error_be_fit_duplicate_period"
  )
  expect_false(inherits(err_dup, "pknca_error_be_not_estimable"))

  ds_par <- be_dataset(generate_be_parallel(), "treatment", "R", "auclast")
  expect_error(
    be_fit_model_single(
      rbind(ds_par$data, ds_par$data[1L, ]), "anova", scaling = FALSE
    ),
    class = "pknca_error_be_fit_duplicate_period"
  )

  d_na_per <- ds_only$data
  d_na_per$.period[d_na_per$.subject == "1"] <- NA
  expect_error(
    be_fit_model_single(d_na_per, "anova", scaling = FALSE),
    class = "pknca_error_be_fit_duplicate_period"
  )

  # Degenerate inputs (0 rows, 1 row) still stop with pknca_error_be_too_few_subjects.
  expect_error(
    be_fit_model_single(ds_only$data[0L, , drop = FALSE], "anova", scaling = FALSE),
    class = "pknca_error_be_too_few_subjects"
  )
  expect_error(
    be_fit_model_single(ds_only$data[1L, , drop = FALSE], "anova", scaling = FALSE),
    class = "pknca_error_be_too_few_subjects"
  )

  skip_if_no_be_mixed()
  fit_lmer_both <- be_fit_model_single(ds_both$data, "lmer", scaling = FALSE)
  fit_lmer_only <- be_fit_model_single(ds_only$data, "lmer", scaling = FALSE)
  expect_equal(
    be_extract_param(fit_lmer_both, ds_both$data),
    be_extract_param(fit_lmer_only, ds_only$data),
    tolerance = 1e-12
  )
})

test_that("be_dataset omits unusable arms from design_rows while keeping missed periods", {
  d_base <- be_replicate_long(
    generate_be_replicate(
      nsub = 24, seed = 20240501, design = "full", cv_wr = 0.08, cv_wt = 0.08
    ),
    endpoint = "cmax"
  )
  d_placebo_zero <- data.frame(
    subject = factor(25:30),
    sequence = factor("P"),
    period = factor(1L),
    treatment = factor("Placebo"),
    PPTESTCD = "cmax",
    PPORRES = 0,
    PPORRESU = "ng/mL"
  )
  d_placebo_na <- d_placebo_zero
  d_placebo_na$PPORRES <- NA_real_

  ds_base <- be_dataset(d_base, "treatment", "R", endpoints = "cmax")
  des_base <- be_design(
    ds_base$design_rows, "subject", "sequence", "period", "treatment", "R"
  )
  expect_identical(des_base$design, "full_replicate")
  expect_identical(nrow(ds_base$design_rows), 96L)

  # All-zero Placebo arm: one warning with both classes naming the arm,
  # design_rows and classified design match base identically.
  w_zero <- expect_warning(
    ds_zero <- be_dataset(
      rbind(d_base, d_placebo_zero), "treatment", "R", endpoints = "cmax"
    ),
    class = "pknca_warning_be_nonpositive_dropped",
    regexp = "6 non-positive.*'Placebo'"
  )
  expect_s3_class(w_zero, "pknca_warning_be_unusable_arms_dropped")
  expect_identical(ds_zero$test_levels, "T")
  expect_identical(ds_zero$design_rows, ds_base$design_rows)
  expect_identical(
    be_design(
      ds_zero$design_rows, "subject", "sequence", "period", "treatment", "R"
    )$design,
    "full_replicate"
  )

  # All-NA Placebo arm: warns with pknca_warning_be_unusable_arms_dropped only,
  # design_rows and classified design match base identically.
  w_na <- expect_warning(
    ds_na <- be_dataset(
      rbind(d_base, d_placebo_na), "treatment", "R", endpoints = "cmax"
    ),
    class = "pknca_warning_be_unusable_arms_dropped",
    regexp = "Treatment arm 'Placebo'"
  )
  expect_false(inherits(w_na, "pknca_warning_be_nonpositive_dropped"))
  expect_identical(ds_na$test_levels, "T")
  expect_identical(ds_na$design_rows, ds_base$design_rows)
  expect_identical(
    be_design(
      ds_na$design_rows, "subject", "sequence", "period", "treatment", "R"
    )$design,
    "full_replicate"
  )

  # Two unusable arms (one all-zero, one all-NA; and two all-NA) use plural wording.
  d_p1 <- d_placebo_zero
  d_p1$treatment <- factor("Placebo1")
  d_p2 <- d_placebo_na
  d_p2$subject <- factor(31:36)
  d_p2$treatment <- factor("Placebo2")
  w_two_mix <- expect_warning(
    ds_two_mix <- be_dataset(
      rbind(d_base, d_p1, d_p2), "treatment", "R", endpoints = "cmax"
    ),
    class = "pknca_warning_be_nonpositive_dropped",
    regexp = "treatment arms 'Placebo1', 'Placebo2' have no usable values"
  )
  expect_s3_class(w_two_mix, "pknca_warning_be_unusable_arms_dropped")
  expect_identical(ds_two_mix$design_rows, ds_base$design_rows)

  d_p1_na <- d_p1
  d_p1_na$PPORRES <- NA_real_
  w_two_na <- expect_warning(
    be_dataset(
      rbind(d_base, d_p1_na, d_p2), "treatment", "R", endpoints = "cmax"
    ),
    class = "pknca_warning_be_unusable_arms_dropped",
    regexp = "Treatment arms 'Placebo1', 'Placebo2' have no usable"
  )
  expect_false(inherits(w_two_na, "pknca_warning_be_nonpositive_dropped"))

  # A missed or non-positive period inside an analyzed arm still counts in design_rows.
  d_miss_na <- d_base
  d_miss_na$PPORRES[d_miss_na$subject == "1" & d_miss_na$period == "4"] <- NA_real_
  expect_no_warning(
    ds_miss_na <- be_dataset(d_miss_na, "treatment", "R", endpoints = "cmax")
  )
  expect_identical(ds_miss_na$design_rows, ds_base$design_rows)
  expect_identical(nrow(ds_miss_na$data), 95L)
  des_miss_na <- be_design(
    ds_miss_na$design_rows, "subject", "sequence", "period", "treatment", "R"
  )
  expect_identical(des_miss_na$design, "full_replicate")
  expect_identical(des_miss_na$n_replicated_reference, 24L)
  expect_true(des_miss_na$balanced)

  d_miss_zero <- d_base
  d_miss_zero$PPORRES[d_miss_zero$subject == "1" & d_miss_zero$period == "4"] <- 0
  w_miss_zero <- expect_warning(
    ds_miss_zero <- be_dataset(d_miss_zero, "treatment", "R", endpoints = "cmax"),
    class = "pknca_warning_be_nonpositive_dropped",
    regexp = "Dropped 1 non-positive"
  )
  expect_false(inherits(w_miss_zero, "pknca_warning_be_unusable_arms_dropped"))
  expect_identical(ds_miss_zero$design_rows, ds_base$design_rows)

  # Two endpoints where an extra arm is usable for only one endpoint:
  # over all requested endpoints the arm is kept in design_rows when both are
  # requested, and omitted when only the unusable endpoint is requested.
  d_auc <- d_base
  d_auc$PPTESTCD <- "auclast"
  d_auc$PPORRESU <- "h*ng/mL"
  d_t2_auc <- d_placebo_zero
  d_t2_auc$treatment <- factor("T2")
  d_t2_auc$PPTESTCD <- "auclast"
  d_t2_auc$PPORRES <- c(85, 90, 95, 88, 92, 97)
  d_t2_auc$PPORRESU <- "h*ng/mL"
  d_t2_cmax_zero <- d_t2_auc
  d_t2_cmax_zero$PPTESTCD <- "cmax"
  d_t2_cmax_zero$PPORRES <- 0
  d_t2_cmax_zero$PPORRESU <- "ng/mL"
  d_t2_cmax_na <- d_t2_cmax_zero
  d_t2_cmax_na$PPORRES <- NA_real_

  d_two_zero <- rbind(d_base, d_auc, d_t2_cmax_zero, d_t2_auc)
  w_ep_zero <- expect_warning(
    ds_two_zero <- be_dataset(
      d_two_zero, "treatment", "R", endpoints = c("cmax", "auclast")
    ),
    class = "pknca_warning_be_nonpositive_dropped",
    regexp = "Dropped 6 non-positive"
  )
  expect_false(inherits(w_ep_zero, "pknca_warning_be_unusable_arms_dropped"))
  expect_identical(sort(ds_two_zero$test_levels), c("T", "T2"))
  expect_identical(nrow(ds_two_zero$design_rows), 102L)
  expect_identical(
    be_design(
      ds_two_zero$design_rows, "subject", "sequence", "period", "treatment", "R"
    )$design,
    "other"
  )

  d_two_na <- rbind(d_base, d_auc, d_t2_cmax_na, d_t2_auc)
  expect_no_warning(
    ds_two_na <- be_dataset(
      d_two_na, "treatment", "R", endpoints = c("cmax", "auclast")
    )
  )
  expect_identical(sort(ds_two_na$test_levels), c("T", "T2"))
  expect_identical(nrow(ds_two_na$design_rows), 102L)

  expect_warning(
    ds_cmax_only <- be_dataset(
      d_two_zero, "treatment", "R", endpoints = "cmax"
    ),
    class = "pknca_warning_be_unusable_arms_dropped",
    regexp = "'T2'"
  )
  expect_identical(ds_cmax_only$test_levels, "T")
  expect_identical(ds_cmax_only$design_rows, ds_base$design_rows)

  # A reference arm with no usable value still aborts with pknca_error_be_reference_unusable
  # even when an unusable non-reference arm is present.
  d_ref_zero_p <- rbind(d_base, d_placebo_zero)
  d_ref_zero_p$PPORRES[d_ref_zero_p$treatment == "R"] <- 0
  expect_error(
    expect_warning(
      be_dataset(d_ref_zero_p, "treatment", "R", endpoints = "cmax"),
      class = "pknca_warning_be_nonpositive_dropped"
    ),
    class = "pknca_error_be_reference_unusable"
  )
  d_ref_na_p <- rbind(d_base, d_placebo_na)
  d_ref_na_p$PPORRES[d_ref_na_p$treatment == "R"] <- NA_real_
  expect_no_warning(
    expect_error(
      be_dataset(d_ref_na_p, "treatment", "R", endpoints = "cmax"),
      class = "pknca_error_be_reference_unusable"
    )
  )

  # Degenerate inputs to .be_design_rows() and .be_omitted_arms()
  cols <- c("subject", "sequence", "period", "treatment")
  empty_df <- d_base[0L, , drop = FALSE]
  expect_identical(
    nrow(.be_design_rows(empty_df, logical(0), cols, "treatment")),
    0L
  )
  expect_identical(
    .be_omitted_arms(empty_df, logical(0), "treatment", "R"),
    character()
  )
  one_row <- d_base[1L, , drop = FALSE]
  expect_identical(
    nrow(.be_design_rows(one_row, TRUE, cols, "treatment")),
    1L
  )
  expect_identical(
    nrow(.be_design_rows(one_row, FALSE, cols, "treatment")),
    0L
  )
  expect_identical(
    .be_omitted_arms(one_row, TRUE, "treatment", "R"),
    character()
  )
  na_trt <- d_base[1:2, , drop = FALSE]
  na_trt$treatment <- factor(NA_character_)
  expect_identical(
    nrow(.be_design_rows(na_trt, c(FALSE, FALSE), cols, "treatment")),
    0L
  )
  expect_identical(
    .be_omitted_arms(na_trt, c(FALSE, FALSE), "treatment", "R"),
    character()
  )
})

# Helpers for collecting messages without anonymous functions
record_be_message <- function(m, box) {
  box$messages[[length(box$messages) + 1L]] <- m
  invokeRestart("muffleMessage")
}

collect_be_messages <- function(expr) {
  box <- new.env(parent = emptyenv())
  box$messages <- list()
  value <- withCallingHandlers(
    expr,
    message = purrr::partial(record_be_message, box = box)
  )
  list(value = value, messages = box$messages)
}

test_that("crossover BE excludes incomplete subjects across model types and matches complete cases", {
  skip_if_no_be_mixed()

  d_full <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "2x2",
    cv_wr = 0.25, cv_wt = 0.25, gmr = 0.95
  )
  dropped_ids <- c("1", "2", "3", "5", "8", "12")
  d_inc <- d_full[!(as.character(d_full$subject) %in% dropped_ids & d_full$period == "2"), ]
  l_inc <- be_replicate_long(d_inc, "cmax")
  l_cc <- be_replicate_long(
    d_full[!(as.character(d_full$subject) %in% dropped_ids), ], "cmax"
  )

  # Pre-filtered complete cases: no exclusion message, n = 18.
  expect_no_message(
    cc_lmer <- be_assess(l_cc, "treatment", "R", endpoints = "cmax")
  )
  expect_identical(cc_lmer$n, 18L)
  expect_null(attr(cc_lmer, "n_excluded"))
  expect_equal(cc_lmer$gmr_percent, 93.13625, tolerance = 1e-4)
  expect_equal(cc_lmer$ci_lower, 79.22623, tolerance = 1e-4)
  expect_equal(cc_lmer$ci_upper, 109.4885, tolerance = 1e-4)

  # Every crossover model type excludes the 6 incomplete subjects before
  # fitting, reports n = 18, and emits one classed message naming the endpoint
  # and all 6 subjects.
  for (mt in c("lmer", "anova", "nlme", "isc")) {
    out <- collect_be_messages(
      be_assess(l_inc, "treatment", "R", endpoints = "cmax", model_type = mt)
    )
    inc_msgs <- vapply(
      out$messages, inherits, logical(1),
      what = "pknca_message_be_incomplete_subjects"
    )
    expect_identical(sum(inc_msgs), 1L, label = mt)
    msg_txt <- conditionMessage(out$messages[[which(inc_msgs)]])
    expect_match(msg_txt, "cmax: 1, 2, 3, 5, 8, 12", fixed = TRUE, label = mt)
    expect_false(
      inherits(
        out$messages[[which(inc_msgs)]],
        "pknca_message_be_design_levels_dropped"
      ),
      label = mt
    )
    res <- out$value
    expect_identical(res$n, 18L, label = mt)
    expect_null(attr(res, "n_excluded"), label = mt)
    expect_match(
      attr(res, "caption"),
      "excluded before fitting",
      fixed = TRUE, label = mt
    )
    cc_mt <- be_assess(
      l_cc, "treatment", "R", endpoints = "cmax", model_type = mt
    )
    expect_equal(res$gmr_percent, cc_mt$gmr_percent, tolerance = 1e-10, label = mt)
    expect_equal(res$ci_lower, cc_mt$ci_lower, tolerance = 1e-10, label = mt)
    expect_equal(res$ci_upper, cc_mt$ci_upper, tolerance = 1e-10, label = mt)
    expect_equal(res$gm_reference, cc_mt$gm_reference, tolerance = 1e-10, label = mt)
    expect_equal(res$gm_test, cc_mt$gm_test, tolerance = 1e-10, label = mt)
  }

  # Non-replicate regulators (ABE, descriptive, and EMA/HC/GCC without
  # widening) all apply the same exclusion rule and match their complete-case
  # fit under each regulator's default model (anova for EMA, lmer otherwise).
  for (rg in c("ABE", "descriptive", "EMA", "HC", "GCC")) {
    widen_def <- if (rg %in% c("EMA", "HC", "GCC")) FALSE else TRUE
    out_rg <- collect_be_messages(
      be_assess(
        l_inc, "treatment", "R", endpoints = "cmax",
        regulator = rg,
        widen_default = widen_def
      )
    )
    expect_identical(
      sum(vapply(
        out_rg$messages, inherits, logical(1),
        what = "pknca_message_be_incomplete_subjects"
      )),
      1L,
      label = rg
    )
    expect_identical(out_rg$value$n, 18L, label = rg)
    expect_identical(
      out_rg$value$model_type,
      if (rg == "EMA") "anova" else "lmer",
      label = rg
    )
    cc_rg <- be_assess(
      l_cc, "treatment", "R", endpoints = "cmax",
      regulator = rg,
      widen_default = widen_def
    )
    expect_equal(out_rg$value$ci_lower, cc_rg$ci_lower, tolerance = 1e-10, label = rg)
    expect_equal(out_rg$value$ci_upper, cc_rg$ci_upper, tolerance = 1e-10, label = rg)
  }

  # Direct be_fit_model_single() + be_extract_param() emits the message on fit
  # and matches be_assess() without repeating the message on extract.
  ds_inc <- be_dataset(l_inc, "treatment", "R", "cmax")$data
  fit_out <- collect_be_messages(be_fit_model_single(ds_inc, "lmer"))
  expect_identical(
    sum(vapply(
      fit_out$messages, inherits, logical(1),
      what = "pknca_message_be_incomplete_subjects"
    )),
    1L
  )
  expect_no_message(p_inc <- be_extract_param(fit_out$value, ds_inc))
  expect_identical(p_inc$n, 18L)
  expect_null(attr(p_inc, "n_excluded"))
  expect_equal(p_inc$model_gmr_percent, cc_lmer$gmr_percent, tolerance = 1e-10)
})

test_that("replicate designs keep partial-period subjects, filter non-FDA dropouts, and leave FDA unchanged", {
  skip_if_no_be_mixed()

  d_rep <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "full",
    cv_wr = 0.45, cv_wt = 0.40, gmr = 1.05
  )
  l_complete <- be_replicate_long(d_rep, "cmax")

  # Missing only a replicate period (subject 5 misses period 4, still has T
  # and R): subject stays across every framework with no exclusion message.
  d_miss_one <- d_rep[!(d_rep$subject == "5" & d_rep$period == "4"), ]
  l_miss_one <- be_replicate_long(d_miss_one, "cmax")
  for (rg in c("ABE", "EMA", "HC", "GCC", "FDA", "NTID", "HVNTID")) {
    expect_no_message(
      r_rg <- be_assess(l_miss_one, "treatment", "R", "cmax", regulator = rg)
    )
    if (!(rg %in% c("FDA"))) {
      expect_identical(r_rg$n, 24L, label = rg)
    }
  }

  # Subject 3 drops periods 2, 3, 4 (only T in period 1, no R) and subject 6
  # drops periods 2, 4 in RTRT (two R values, no T):
  # - ABE, EMA, HC, GCC, descriptive exclude subjects 3 and 6 (n = 22) and
  #   match the pre-filtered 22-subject dataset identically.
  # - FDA, NTID, HVNTID keep all rows their guidance methods specify (no
  #   exclusion message).
  d_drop2 <- d_rep[
    !(d_rep$subject == "3" & d_rep$period %in% c("2", "3", "4")) &
      !(d_rep$subject == "6" & d_rep$period %in% c("2", "4")),
  ]
  l_drop2 <- be_replicate_long(d_drop2, "cmax")
  l_drop2_cc <- be_replicate_long(
    d_rep[!(d_rep$subject %in% c("3", "6")), ], "cmax"
  )

  for (rg in c("ABE", "EMA", "HC", "GCC", "descriptive")) {
    out_rg <- collect_be_messages(
      be_assess(l_drop2, "treatment", "R", "cmax", regulator = rg)
    )
    expect_identical(
      sum(vapply(
        out_rg$messages, inherits, logical(1),
        what = "pknca_message_be_incomplete_subjects"
      )),
      1L,
      label = rg
    )
    expect_match(
      conditionMessage(out_rg$messages[[1L]]),
      "cmax: 3, 6",
      fixed = TRUE, label = rg
    )
    cc_rg <- be_assess(l_drop2_cc, "treatment", "R", "cmax", regulator = rg)
    expect_identical(out_rg$value$n, 22L, label = rg)
    expect_equal(out_rg$value$gmr_percent, cc_rg$gmr_percent, tolerance = 1e-10, label = rg)
    expect_equal(out_rg$value$ci_lower, cc_rg$ci_lower, tolerance = 1e-10, label = rg)
    expect_equal(out_rg$value$ci_upper, cc_rg$ci_upper, tolerance = 1e-10, label = rg)
    expect_equal(out_rg$value$swr, cc_rg$swr, tolerance = 1e-10, label = rg)
  }

  # FDA family keeps subject 6's two R observations in swR and all 24 subjects
  # in the unscaled FDA mixed model, with no exclusion message.
  wv_all <- be_within_var(
    d_drop2, "PK", "subject", "period", "treatment", "R",
    model_type = "isc", sequence = "sequence"
  )
  for (rg in c("FDA", "NTID", "HVNTID")) {
    expect_no_message(
      r_fda <- be_assess(l_drop2, "treatment", "R", "cmax", regulator = rg)
    )
    expect_equal(r_fda$swr, wv_all$swR, tolerance = 1e-10, label = rg)
    if (rg == "FDA") {
      # RSABE switches to scaled ISC (22 complete-sequence subjects).
      expect_identical(r_fda$n, 22L, label = rg)
    } else {
      # NTID and HVNTID report the unscaled FDA mixed model (all 24 subjects).
      expect_identical(r_fda$n, 24L, label = rg)
    }
  }

  # be_compare() across ABE, EMA, HC, GCC, FDA collapses the exclusion message
  # to one message and keeps lmer_cache separate between ABE/EMA (22 subjects)
  # and FDA (24 subjects).
  cmp_out <- collect_be_messages(
    be_compare(
      l_drop2, "treatment", "R", "cmax",
      regulators = c("ABE", "EMA", "HC", "GCC", "FDA")
    )
  )
  inc_cmp <- vapply(
    cmp_out$messages, inherits, logical(1),
    what = "pknca_message_be_incomplete_subjects"
  )
  expect_identical(sum(inc_cmp), 1L)
  cmp <- cmp_out$value
  expect_null(attr(cmp, "n_excluded"))
  r_fda_solo <- be_assess(l_drop2, "treatment", "R", "cmax", regulator = "FDA")
  expect_equal(
    cmp$gm_reference[cmp$regulator == "FDA"],
    r_fda_solo$gm_reference,
    tolerance = 1e-10
  )
  r_abe_solo <- suppressMessages(
    be_assess(l_drop2, "treatment", "R", "cmax", regulator = "ABE")
  )
  expect_equal(
    cmp$gm_reference[cmp$regulator == "ABE"],
    r_abe_solo$gm_reference,
    tolerance = 1e-10
  )
  expect_false(isTRUE(all.equal(
    cmp$gm_reference[cmp$regulator == "FDA"],
    cmp$gm_reference[cmp$regulator == "ABE"]
  )))
})

test_that("multi-arm crossover filtering distinguishes pairwise from all_arms and multi-endpoint emits one message", {
  skip_if_no_be_mixed()

  d_will <- generate_be_williams(nsub = 18, seed = 20260928)
  # Subject 1 lacks T1 (has R, T2); subject 2 lacks R (has T1, T2);
  # subject 3 lacks both T1 and T2 (has R only).
  d_w_inc <- d_will[
    !(d_will$subject == 1L & d_will$treatment == "T1") &
      !(d_will$subject == 2L & d_will$treatment == "R") &
      !(d_will$subject == 3L & d_will$treatment %in% c("T1", "T2")),
  ]

  # Pairwise: T1 vs R drops subjects 1, 2, 3 (n = 15); T2 vs R drops 2, 3 (n = 16).
  pw_out <- collect_be_messages(
    be_assess(
      d_w_inc, "treatment", "R", "auclast", comparison = "pairwise"
    )
  )
  expect_identical(
    sum(vapply(
      pw_out$messages, inherits, logical(1),
      what = "pknca_message_be_incomplete_subjects"
    )),
    1L
  )
  pw_msg <- conditionMessage(pw_out$messages[[1L]])
  expect_match(pw_msg, "auclast (T1 vs R): 1, 2, 3", fixed = TRUE)
  expect_match(pw_msg, "auclast (T2 vs R): 2, 3", fixed = TRUE)
  expect_identical(pw_out$value$n, c(15L, 16L))

  # All-arms: subject 1 (R + T2) stays; subjects 2 (no R) and 3 (no test) drop.
  all_out <- collect_be_messages(
    be_assess(
      d_w_inc, "treatment", "R", "auclast", comparison = "all_arms"
    )
  )
  expect_identical(
    sum(vapply(
      all_out$messages, inherits, logical(1),
      what = "pknca_message_be_incomplete_subjects"
    )),
    1L
  )
  all_msg <- conditionMessage(all_out$messages[[1L]])
  expect_match(all_msg, "reference and at least one test", fixed = TRUE)
  expect_match(all_msg, "auclast: 2, 3", fixed = TRUE)
  expect_identical(all_out$value$n, c(16L, 16L))

  # Multiple endpoints with different dropped subjects: one message names both
  # endpoints and n stays aligned with requested endpoint order.
  d_cmax <- generate_be_replicate(nsub = 16, seed = 20261201, design = "2x2")
  d_auc <- generate_be_replicate(nsub = 16, seed = 20261202, design = "2x2")
  l_both <- rbind(
    be_replicate_long(
      d_cmax[!(d_cmax$subject %in% c("1", "2") & d_cmax$period == "2"), ],
      "cmax"
    ),
    be_replicate_long(
      d_auc[!(d_auc$subject == "5" & d_auc$period == "2"), ],
      "auclast"
    )
  )
  both_out <- collect_be_messages(
    be_assess(
      l_both, "treatment", "R", endpoints = c("auclast", "cmax")
    )
  )
  expect_identical(
    sum(vapply(
      both_out$messages, inherits, logical(1),
      what = "pknca_message_be_incomplete_subjects"
    )),
    1L
  )
  both_msg <- conditionMessage(both_out$messages[[1L]])
  expect_match(both_msg, "auclast: 5", fixed = TRUE)
  expect_match(both_msg, "cmax: 1, 2", fixed = TRUE)
  expect_identical(both_out$value$endpoint, c("auclast", "cmax"))
  expect_identical(both_out$value$n, c(15L, 14L))
})

test_that("period and sequence level loss from excluding incomplete subjects signals pknca_message_be_design_levels_dropped", {
  skip_if_no_be_mixed()

  # Sequence level lost: all RT subjects drop period 2, leaving only TR.
  d_2x2 <- generate_be_replicate(nsub = 12, seed = 20261210, design = "2x2")
  d_lose_seq <- d_2x2[!(d_2x2$sequence == "RT" & d_2x2$period == "2"), ]
  l_lose_seq <- be_replicate_long(d_lose_seq, "cmax")
  seq_out <- collect_be_messages(
    suppressWarnings(
      be_assess(l_lose_seq, "treatment", "R", "cmax")
    )
  )
  inc_idx <- which(vapply(
    seq_out$messages, inherits, logical(1),
    what = "pknca_message_be_incomplete_subjects"
  ))
  expect_identical(length(inc_idx), 1L)
  expect_s3_class(
    seq_out$messages[[inc_idx]],
    "pknca_message_be_design_levels_dropped"
  )
  expect_match(
    conditionMessage(seq_out$messages[[inc_idx]]),
    "sequence level(s) 'RT' lost for cmax",
    fixed = TRUE
  )
  expect_identical(seq_out$value$n, 6L)

  # Period level lost: in a 3-period crossover, subjects 7-8 (only ones with
  # period 3) lack R and are excluded, dropping period '3'.
  set.seed(20261211)
  d_lose_per <- data.frame(
    subject = c(
      rep(1:6, each = 2L),
      7L, 7L, 8L, 8L
    ),
    sequence = c(
      rep(c("TR", "RT"), each = 6L),
      "TT", "TT", "TT", "TT"
    ),
    period = c(
      rep(1:2, 6L),
      1L, 3L, 1L, 3L
    ),
    treatment = c(
      rep(c("T", "R"), 3L),
      rep(c("R", "T"), 3L),
      "T", "T", "T", "T"
    ),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(16L, 4.6, 0.2)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  per_out <- collect_be_messages(
    be_assess(d_lose_per, "treatment", "R", "auclast")
  )
  per_idx <- which(vapply(
    per_out$messages, inherits, logical(1),
    what = "pknca_message_be_incomplete_subjects"
  ))
  expect_identical(length(per_idx), 1L)
  expect_s3_class(
    per_out$messages[[per_idx]],
    "pknca_message_be_design_levels_dropped"
  )
  per_msg <- conditionMessage(per_out$messages[[per_idx]])
  expect_match(per_msg, "period level(s) '3' lost for auclast", fixed = TRUE)
  expect_match(per_msg, "sequence level(s) 'TT' lost for auclast", fixed = TRUE)
  expect_identical(per_out$value$n, 6L)
})

test_that("parallel designs are unchanged and degenerate incomplete-crossover inputs error cleanly", {
  skip_if_no_be_mixed()

  # Single-period parallel design: no subjects excluded, no message.
  d_par <- generate_be_parallel(n_per_arm = 10, effect = c(R = 0, T = log(1.05)), sd = c(R = 0.2, T = 0.2))
  expect_no_message(
    r_par <- be_assess(d_par, "treatment", "R", "auclast")
  )
  expect_identical(r_par$n, 20L)

  # Single-period parallel with a sequence column (one treatment per sequence,
  # or a constant dummy sequence) is unchanged.
  d_par_seq <- d_par
  d_par_seq$sequence <- d_par_seq$treatment
  expect_no_message(
    r_par_seq <- be_assess(d_par_seq, "treatment", "R", "auclast")
  )
  expect_identical(r_par_seq$design, "parallel")
  expect_identical(r_par_seq$n, 20L)
  d_par_const_seq <- d_par
  d_par_const_seq$sequence <- "1"
  expect_no_message(
    r_par_const <- be_assess(d_par_const_seq, "treatment", "R", "auclast")
  )
  expect_identical(r_par_const$design, "parallel")
  expect_identical(r_par_const$n, 20L)

  # Repeated-measures parallel design (RR/TT): no crossover, no exclusion.
  d_rrtt <- data.frame(
    subject = rep(1:6, each = 2L),
    sequence = rep(c("RR", "TT"), each = 6L),
    period = rep(1:2, 6L),
    treatment = rep(c("R", "T"), each = 6L),
    PPTESTCD = "auclast",
    PPORRES = c(100, 110, 90, 95, 102, 98, 120, 105, 98, 101, 112, 108),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_no_message(
    r_rrtt <- be_assess(d_rrtt, "treatment", "R", "auclast")
  )
  expect_identical(r_rrtt$n, 6L)

  # Degenerate crossover: only 1 complete subject left after dropping 2
  # incomplete subjects -> emits message and aborts with too_few_subjects.
  d_one_left <- data.frame(
    subject = c(1, 1, 2, 3),
    period = c(1, 2, 1, 1),
    treatment = c("R", "T", "R", "T"),
    PPTESTCD = "auclast",
    PPORRES = c(100, 105, 95, 110),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_message(
    expect_error(
      be_assess(d_one_left, "treatment", "R", "auclast"),
      regexp = "Endpoint auclast has 1 subject(s) remaining after excluding 2 incomplete crossover subject(s)",
      fixed = TRUE,
      class = "pknca_error_be_too_few_subjects"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )

  # Degenerate 3-arm all_arms crossover: subjects have (T1, T2) or R only, so
  # 0 subjects have reference plus a test -> aborts with too_few_subjects.
  d_zero_left <- data.frame(
    subject = c(1, 1, 2, 2, 3, 4),
    period = c(1, 2, 1, 2, 1, 1),
    treatment = c("T1", "T2", "T2", "T1", "R", "R"),
    PPTESTCD = "auclast",
    PPORRES = c(100, 105, 95, 110, 98, 102),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_message(
    expect_error(
      be_assess(
        d_zero_left, "treatment", "R", "auclast", comparison = "all_arms"
      ),
      regexp = "Endpoint auclast has 0 subject(s) remaining after excluding 4 incomplete crossover subject(s)",
      fixed = TRUE,
      class = "pknca_error_be_too_few_subjects"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )

  # Degenerate direct helper calls: empty data.frame, NA inputs, single row.
  ds_empty <- be_dataset(d_one_left, "treatment", "R", "auclast")$data[0L, ]
  flt_empty <- PKNCA:::.be_filter_complete_subjects(ds_empty)
  expect_identical(nrow(flt_empty$data), 0L)
  expect_identical(flt_empty$dropped, character(0))
  expect_identical(nrow(PKNCA:::.be_drop_unused_levels(ds_empty, "R")), 0L)
  ds_test_only <- data.frame(
    .trt = factor(c("T1", "T1"), levels = c("R", "T1", "T2")),
    .subject = factor(c("1", "2"), levels = c("1", "2", "3"))
  )
  ds_test_dropped <- PKNCA:::.be_drop_unused_levels(ds_test_only, "R")
  expect_identical(levels(ds_test_dropped$.trt), "T1")
  expect_identical(levels(ds_test_dropped$.subject), c("1", "2"))
  expect_no_message(PKNCA:::.be_inform_incomplete_subjects(list()))
  expect_false(PKNCA:::.be_is_crossover(character(0), character(0)))
  expect_false(PKNCA:::.be_is_crossover(NA_character_, NA_character_))
  expect_false(PKNCA:::.be_is_crossover("R", "1", seq = "TR", per = 1L))
  expect_false(PKNCA:::.be_is_crossover(c("R", "T"), c("1", "2"), per = NULL))
})

test_that("crossover with zero complete subjects errors instead of running as parallel", {
  skip_if_no_be_mixed()

  # 2x2x2 study where subjects 1-12 have period 2 only and 13-24 have period 1
  # only, with sequence and period given: all 24 are incomplete crossover
  # subjects, not a parallel study.
  d_full <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "2x2",
    cv_wr = 0.25, cv_wt = 0.25, gmr = 0.95
  )
  subj_num <- as.integer(as.character(d_full$subject))
  keep <- (subj_num <= 12L & d_full$period == "2") |
    (subj_num >= 13L & d_full$period == "1")
  d_no_cc <- be_replicate_long(d_full[keep, ], "cmax")

  des_no_cc <- be_design(
    d_no_cc, "subject", "sequence", "period", "treatment", "R"
  )
  expect_identical(des_no_cc$design, "2x2x2")
  expect_identical(des_no_cc$recommended_model_type, "lmer")

  for (mt in list(NULL, "lmer", "anova", "nlme", "isc")) {
    err <- NULL
    expect_message(
      err <- expect_error(
        be_assess(d_no_cc, "treatment", "R", "cmax", model_type = mt),
        regexp = "Endpoint cmax has 0 subject(s) remaining after excluding 24 incomplete crossover subject(s)",
        fixed = TRUE,
        class = "pknca_error_be_too_few_subjects"
      ),
      class = "pknca_message_be_incomplete_subjects"
    )
    expect_s3_class(err, "pknca_error_be_not_estimable")
  }

  # be_compare() surfaces pknca_error_be_too_few_subjects when every framework
  # is unestimable.
  err_cmp <- NULL
  cmp_warn <- collect_warnings(
    expect_message(
      err_cmp <- expect_error(
        be_compare(
          d_no_cc, "treatment", "R", "cmax",
          regulators = c("ABE", "descriptive")
        ),
        class = "pknca_error_be_too_few_subjects"
      ),
      class = "pknca_message_be_incomplete_subjects"
    )
  )
  expect_identical(
    sum(vapply(
      cmp_warn$warnings, inherits, logical(1),
      what = "pknca_warning_be_skipped_framework"
    )),
    2L
  )
  expect_s3_class(err_cmp, "pknca_error_be_not_estimable")

  # Direct be_fit_model_single() stops with the same error.
  ds_no_cc <- be_dataset(d_no_cc, "treatment", "R", "cmax")$data
  expect_message(
    expect_error(
      be_fit_model_single(ds_no_cc, "anova"),
      class = "pknca_error_be_too_few_subjects"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )

  # Without a sequence column, multiple periods per treatment still identify
  # the crossover and abort rather than fitting as parallel.
  d_no_cc_noseq <- d_no_cc
  d_no_cc_noseq$sequence <- NULL
  expect_message(
    expect_error(
      be_assess(d_no_cc_noseq, "treatment", "R", "cmax"),
      regexp = "Endpoint cmax has 0 subject(s) remaining after excluding 24 incomplete crossover subject(s)",
      fixed = TRUE,
      class = "pknca_error_be_too_few_subjects"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )

  # Single-sequence crossover where period 1 subjects have R and period 2
  # subjects have T: sequence "RT" spans both treatments across 2 periods.
  d_1seq_split <- data.frame(
    subject = 1:12,
    sequence = "RT",
    period = rep(1:2, each = 6L),
    treatment = rep(c("R", "T"), each = 6L),
    PPTESTCD = "auclast",
    PPORRES = exp(stats::rnorm(12L, 4.6, 0.2)),
    PPORRESU = "h*ng/mL",
    stringsAsFactors = FALSE
  )
  expect_message(
    expect_error(
      be_assess(d_1seq_split, "treatment", "R", "auclast"),
      regexp = "Endpoint auclast has 0 subject(s) remaining after excluding 12 incomplete crossover subject(s)",
      fixed = TRUE,
      class = "pknca_error_be_too_few_subjects"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )

  # Replicate crossover (TRR) where subjects 1-6 have R in periods 2 and 3 only
  # and subjects 7-12 have T in period 1 only: sequence "TRR" spans both
  # treatments even though some subjects have 2 observations.
  d_trr_split <- data.frame(
    subject = c(rep(1:6, each = 2L), 7:12),
    sequence = "TRR",
    period = c(rep(2:3, 6L), rep(1L, 6L)),
    treatment = c(rep("R", 12L), rep("T", 6L)),
    PPTESTCD = "cmax",
    PPORRES = exp(stats::rnorm(18L, 4.6, 0.2)),
    PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )
  expect_message(
    expect_error(
      be_assess(d_trr_split, "treatment", "R", "cmax"),
      regexp = "Endpoint cmax has 0 subject(s) remaining after excluding 12 incomplete crossover subject(s)",
      fixed = TRUE,
      class = "pknca_error_be_too_few_subjects"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )
})

test_that(".be_period_factor keeps value order across types and degenerate inputs", {
  # Numeric and integer periods keep numeric order.
  f_num <- PKNCA:::.be_period_factor(c(10, 2, 1, 3))
  expect_identical(levels(f_num), c("1", "2", "3", "10"))
  expect_identical(as.character(f_num), c("10", "2", "1", "3"))
  expect_false(is.ordered(f_num))

  f_int <- PKNCA:::.be_period_factor(c(10L, -1L, 0L, 2L))
  expect_identical(levels(f_int), c("-1", "0", "2", "10"))

  # Numbers stored as text sort numerically ("10" after "9"), keeping distinct
  # string representations such as "01" and "1" in deterministic order.
  f_chr_num <- PKNCA:::.be_period_factor(c("10", "2", "1", "9"))
  expect_identical(levels(f_chr_num), c("1", "2", "9", "10"))
  f_chr_pad <- PKNCA:::.be_period_factor(c("1", "01", "10", "2"))
  expect_identical(levels(f_chr_pad), c("01", "1", "2", "10"))

  # Text with a shared non-digit prefix followed by a whole number (including
  # leading zeros) sorts by the number, breaking equal-value ties by text.
  f_chr_p <- PKNCA:::.be_period_factor(c("P10", "P2", "P1", "P3"))
  expect_identical(levels(f_chr_p), c("P1", "P2", "P3", "P10"))
  f_chr_period <- PKNCA:::.be_period_factor(
    c("Period 10", "Period 2", "Period 1")
  )
  expect_identical(levels(f_chr_period), c("Period 1", "Period 2", "Period 10"))
  f_chr_visit <- PKNCA:::.be_period_factor(
    c("Visit 2", "Visit 10", "Visit 02", "Visit 1")
  )
  expect_identical(
    levels(f_chr_visit),
    c("Visit 1", "Visit 02", "Visit 2", "Visit 10")
  )
  f_chr_p_pad <- PKNCA:::.be_period_factor(c("P02", "P10", "P01", NA))
  expect_identical(levels(f_chr_p_pad), c("P01", "P02", "P10"))
  expect_identical(as.character(f_chr_p_pad), c("P02", "P10", "P01", NA))

  # Other text (mixed prefixes, case mismatch, trailing text, digits in prefix,
  # mixed numeric and prefixed text, non-finite numbers) keeps character order.
  expect_identical(
    levels(PKNCA:::.be_period_factor(c("P1", "Q2", "P10"))),
    c("P1", "P10", "Q2")
  )
  expect_identical(
    levels(PKNCA:::.be_period_factor(c("P1", "p2", "P10"))),
    c("P1", "P10", "p2")
  )
  expect_identical(
    levels(PKNCA:::.be_period_factor(c("P1a", "P2", "P10"))),
    c("P10", "P1a", "P2")
  )
  expect_identical(
    levels(PKNCA:::.be_period_factor(c("D1P2", "D1P10", "D2P1"))),
    c("D1P10", "D1P2", "D2P1")
  )
  expect_identical(
    levels(PKNCA:::.be_period_factor(c("1", "P2", "P10"))),
    c("1", "P10", "P2")
  )
  f_chr_inf <- PKNCA:::.be_period_factor(c("10", "Inf", "2"))
  expect_identical(levels(f_chr_inf), c("10", "2", "Inf"))
  big_p <- paste0("P", strrep("9", 400L))
  expect_identical(
    levels(PKNCA:::.be_period_factor(c("P10", "P2", big_p))),
    c("P10", "P2", big_p)
  )

  # Factors keep their own level order (dropping unused levels), and ordered
  # factors become unordered with the same level order.
  f_fac <- PKNCA:::.be_period_factor(
    factor(c("P1", "P2", "P10"), levels = c("P10", "P1", "P2", "Unused"))
  )
  expect_identical(levels(f_fac), c("P10", "P1", "P2"))
  expect_identical(as.character(f_fac), c("P1", "P2", "P10"))

  f_ord <- PKNCA:::.be_period_factor(
    ordered(c("C", "A", "B"), levels = c("B", "C", "A"))
  )
  expect_identical(levels(f_ord), c("B", "C", "A"))
  expect_false(is.ordered(f_ord))

  f_fac_na <- PKNCA:::.be_period_factor(
    factor(c("P2", NA, "P1"), levels = c("P2", "P1", NA), exclude = NULL)
  )
  expect_identical(levels(f_fac_na), c("P2", "P1"))
  expect_identical(as.character(f_fac_na), c("P2", NA, "P1"))

  # Dates, date-times, and difftime keep chronological/value order.
  dates <- as.Date(c("2025-01-10", "2025-01-02", "2024-12-31"))
  f_date <- PKNCA:::.be_period_factor(dates)
  expect_identical(levels(f_date), c("2024-12-31", "2025-01-02", "2025-01-10"))

  ct <- as.POSIXct(
    c(
      "2025-01-10 08:00:00",
      "2025-01-02 00:00:00",
      "2025-01-02 12:30:00",
      "2025-01-02 00:00:00"
    ),
    tz = "UTC"
  )
  # as.character() on POSIXt omits "00:00:00" on R >= 4.3 and keeps it
  # alongside non-midnight times on R < 4.3; check level count, time order,
  # and row-to-level mapping independently of that label convention.
  f_ct <- PKNCA:::.be_period_factor(ct)
  expect_identical(nlevels(f_ct), 3L)
  expect_identical(levels(f_ct), as.character(ct)[c(2L, 3L, 1L)])
  expect_identical(as.integer(f_ct), c(3L, 1L, 2L, 1L))
  expect_false(is.ordered(f_ct))

  lt <- as.POSIXlt(ct)
  f_lt <- PKNCA:::.be_period_factor(lt)
  expect_identical(nlevels(f_lt), 3L)
  expect_identical(levels(f_lt), as.character(lt)[c(2L, 3L, 1L)])
  expect_identical(as.integer(f_lt), c(3L, 1L, 2L, 1L))
  expect_false(is.ordered(f_lt))
  expect_identical(f_lt, f_ct)

  f_dt <- PKNCA:::.be_period_factor(as.difftime(c(10, 2, 1), units = "days"))
  expect_identical(levels(f_dt), c("1", "2", "10"))

  # Degenerate inputs: empty, all-NA, mixed NA/NaN, and single point.
  for (empty_x in list(
    numeric(0),
    character(0),
    factor(),
    as.Date(character(0)),
    as.POSIXct(character(0), tz = "UTC"),
    as.POSIXlt(character(0), tz = "UTC")
  )) {
    f_empty <- PKNCA:::.be_period_factor(empty_x)
    expect_identical(length(f_empty), 0L)
    expect_identical(levels(f_empty), character(0))
  }
  for (na_x in list(
    c(NA_real_, NA_real_),
    c(NA_character_, NA_character_),
    factor(c(NA, NA), levels = c("B", "A")),
    as.Date(c(NA, NA)),
    as.POSIXct(c(NA_real_, NA_real_), origin = "1970-01-01", tz = "UTC"),
    as.POSIXlt(c(NA_real_, NA_real_), origin = "1970-01-01", tz = "UTC")
  )) {
    f_na <- PKNCA:::.be_period_factor(na_x)
    expect_identical(length(f_na), 2L)
    expect_true(all(is.na(f_na)))
    expect_identical(levels(f_na), character(0))
  }
  f_nan <- PKNCA:::.be_period_factor(c(10, NA, 2, NaN))
  expect_identical(levels(f_nan), c("2", "10"))
  expect_identical(as.character(f_nan), c("10", NA, "2", NA))

  expect_identical(levels(PKNCA:::.be_period_factor(10)), "10")
  expect_identical(levels(PKNCA:::.be_period_factor("10")), "10")
  expect_identical(
    levels(PKNCA:::.be_period_factor(factor("B", levels = c("B", "A")))),
    "B"
  )
})

test_that("periods 1, 2, 3, 10 match 1, 2, 3, 5 across be_design, be_dataset, be_within_var, and be_assess", {
  # Helper dataset: 24 subjects in a full replicate without a sequence column,
  # half on periods (1, 2, 3, 10) and half on (1, 2, 3, 4), so text sorting
  # splits sequences into four (TRTR/RTRT/TRRT/RTTR) instead of two.
  set.seed(20261230)
  d10 <- data.frame(
    subject = rep(1:24, each = 4L),
    period = c(rep(c(1, 2, 3, 10), 12L), rep(c(1, 2, 3, 4), 12L)),
    treatment = c(
      rep(c("T", "R", "T", "R"), 6L), rep(c("R", "T", "R", "T"), 6L),
      rep(c("T", "R", "T", "R"), 6L), rep(c("R", "T", "R", "T"), 6L)
    ),
    PPTESTCD = "cmax",
    PPORRES = exp(4.6 + rep(c(0, 0, 0, 0.25), 24L) + stats::rnorm(96L, 0, 0.35)),
    PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )
  d5 <- d10
  d5$period[d5$period == 10] <- 5

  d10_chr <- d10
  d10_chr$period <- as.character(d10_chr$period)

  d10_p_chr <- d10
  d10_p_chr$period <- paste0("P", d10_p_chr$period)

  d10_period_chr <- d10
  d10_period_chr$period <- paste0("Period ", d10_period_chr$period)

  d10_fac <- d10
  d10_fac$period <- factor(
    paste0("Period ", d10_fac$period),
    levels = c("Period 1", "Period 2", "Period 3", "Period 4", "Period 10")
  )

  d10_date <- d10
  d10_date$period <- as.Date("2025-01-01") + d10_date$period * 7L

  # Single-cohort 1, 2, 3, 10 vs 1, 2, 3, 5 (all 24 subjects share periods).
  d10_all <- d10
  d10_all$period <- rep(c(1, 2, 3, 10), 24L)
  d5_all <- d10_all
  d5_all$period[d5_all$period == 10] <- 5
  d10_all_chr <- d10_all
  d10_all_chr$period <- as.character(d10_all_chr$period)
  d10_all_p_chr <- d10_all
  d10_all_p_chr$period <- paste0("P", d10_all_p_chr$period)
  d10_all_visit_chr <- d10_all
  d10_all_visit_chr$period <- sprintf("Visit %02d", d10_all_visit_chr$period)
  d10_all_fac <- d10_all
  d10_all_fac$period <- factor(
    paste0("P", d10_all_fac$period),
    levels = c("P1", "P2", "P3", "P10")
  )

  # be_design() derives TRTR/RTRT for every representation (numeric, numeric
  # text, prefixed text, factor, and date).
  for (dat in list(
    d10, d5, d10_chr, d10_p_chr, d10_period_chr, d10_fac, d10_date,
    d10_all, d5_all, d10_all_chr, d10_all_p_chr, d10_all_visit_chr, d10_all_fac
  )) {
    des <- be_design(dat, "subject", NA_character_, "period", "treatment", "R")
    expect_identical(des$sequences, c("RTRT", "TRTR"))
    expect_identical(des$design, "full_replicate")
  }

  # be_dataset() keeps value order in .period levels and derived sequences.
  ds10 <- be_dataset(d10, "treatment", "R", "cmax", subject = "subject", period = "period")
  ds10_chr <- be_dataset(d10_chr, "treatment", "R", "cmax", subject = "subject", period = "period")
  ds10_p_chr <- be_dataset(d10_p_chr, "treatment", "R", "cmax", subject = "subject", period = "period")
  ds10_period_chr <- be_dataset(d10_period_chr, "treatment", "R", "cmax", subject = "subject", period = "period")
  ds10_fac <- be_dataset(d10_fac, "treatment", "R", "cmax", subject = "subject", period = "period")
  ds10_date <- be_dataset(d10_date, "treatment", "R", "cmax", subject = "subject", period = "period")
  expect_identical(levels(ds10$data$.period), c("1", "2", "3", "4", "10"))
  expect_identical(levels(ds10_chr$data$.period), c("1", "2", "3", "4", "10"))
  expect_identical(levels(ds10_p_chr$data$.period), c("P1", "P2", "P3", "P4", "P10"))
  expect_identical(
    levels(ds10_period_chr$data$.period),
    c("Period 1", "Period 2", "Period 3", "Period 4", "Period 10")
  )
  expect_identical(
    levels(ds10_fac$data$.period),
    c("Period 1", "Period 2", "Period 3", "Period 4", "Period 10")
  )
  expect_identical(
    levels(ds10_date$data$.period),
    c("2025-01-08", "2025-01-15", "2025-01-22", "2025-01-29", "2025-03-12")
  )
  for (ds in list(ds10, ds10_chr, ds10_p_chr, ds10_period_chr, ds10_fac, ds10_date)) {
    seq_id <- PKNCA:::.be_isc_sequence(
      ds$data, droplevels(factor(ds$data$.subject)), derived = TRUE
    )
    expect_identical(sort(unique(seq_id)), c("RTRT", "TRTR"))
  }

  # Factor periods with non-alphabetical level order follow the factor levels
  # in be_design(), be_dataset(), and derived ISC sequences.
  d_rev_fac <- data.frame(
    subject = rep(1:4, each = 2L),
    period = factor(
      rep(c("First", "Second"), 4L),
      levels = c("Second", "First")
    ),
    treatment = rep(c("T", "R"), 4L),
    PPTESTCD = "cmax",
    PPORRES = c(100, 105, 98, 102, 101, 99, 104, 100),
    PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )
  des_rev <- be_design(
    d_rev_fac, "subject", NA_character_, "period", "treatment", "R"
  )
  expect_identical(des_rev$sequences, "RT")
  ds_rev <- be_dataset(
    d_rev_fac, "treatment", "R", "cmax", subject = "subject", period = "period"
  )
  expect_identical(levels(ds_rev$data$.period), c("Second", "First"))
  expect_identical(
    unique(PKNCA:::.be_isc_sequence(
      ds_rev$data, droplevels(factor(ds_rev$data$.subject)), derived = TRUE
    )),
    "RT"
  )

  # 2x2 without sequence on periods (2, 10) vs (1, 2): all subjects are TR.
  d_two <- data.frame(
    subject = rep(1:12, each = 2L),
    period = c(rep(c(2, 10), 6L), rep(c(1, 2), 6L)),
    treatment = rep(c("T", "R"), 12L),
    PPTESTCD = "cmax",
    PPORRES = seq(100, 123),
    PPORRESU = "ng/mL",
    stringsAsFactors = FALSE
  )
  des_two <- be_design(
    d_two, "subject", NA_character_, "period", "treatment", "R"
  )
  ds_two <- be_dataset(
    d_two, "treatment", "R", "cmax", subject = "subject", period = "period"
  )
  expect_identical(des_two$sequences, "TR")
  expect_identical(levels(ds_two$data$.period), c("1", "2", "10"))
  expect_identical(
    unique(PKNCA:::.be_isc_sequence(
      ds_two$data, droplevels(factor(ds_two$data$.subject)), derived = TRUE
    )),
    "TR"
  )

  # be_within_var() matches 1, 2, 3, 5 for numeric, text, prefixed text,
  # factor, and date periods across anova, isc, and nlme.
  for (mt in c("anova", "isc", "nlme")) {
    wv5 <- be_within_var(
      d5, "PPORRES", "subject", "period", "treatment", "R", model_type = mt
    )
    for (dat in list(d10, d10_chr, d10_p_chr, d10_period_chr, d10_fac, d10_date)) {
      wv <- be_within_var(
        dat, "PPORRES", "subject", "period", "treatment", "R", model_type = mt
      )
      expect_equal(wv, wv5, tolerance = 1e-12)
    }
  }

  # be_assess() gives identical results for 1, 2, 3, 10 (numeric, text,
  # prefixed text, factor, and date) and 1, 2, 3, 5 under every regulator.
  skip_if_no_be_mixed()
  regulators <- c("ABE", "EMA", "HC", "GCC", "FDA", "NTID", "HVNTID", "descriptive")
  for (reg in regulators) {
    res5 <- be_assess(
      d5, "treatment", "R", "cmax", regulator = reg,
      subject = "subject", period = "period"
    )
    for (dat in list(d10, d10_chr, d10_p_chr, d10_period_chr, d10_fac, d10_date)) {
      res <- be_assess(
        dat, "treatment", "R", "cmax", regulator = reg,
        subject = "subject", period = "period"
      )
      expect_equal(
        as.data.frame(res), as.data.frame(res5),
        tolerance = 1e-12, label = reg
      )
    }

    res5_all <- be_assess(
      d5_all, "treatment", "R", "cmax", regulator = reg,
      subject = "subject", period = "period"
    )
    for (dat in list(d10_all, d10_all_chr, d10_all_p_chr, d10_all_visit_chr, d10_all_fac)) {
      res_all <- be_assess(
        dat, "treatment", "R", "cmax", regulator = reg,
        subject = "subject", period = "period"
      )
      expect_equal(
        as.data.frame(res_all), as.data.frame(res5_all),
        tolerance = 1e-12, label = paste(reg, "single-cohort")
      )
    }
  }
})

# Counting wrapper for `.be_period_factor` used to confirm downstream fitters
# do not re-normalize period columns that are already factors.
be_period_factor_counter <- new.env(parent = emptyenv())
be_period_factor_counter$n <- 0L
be_period_factor_real <- PKNCA:::.be_period_factor
be_period_factor_spy <- function(x) {
  be_period_factor_counter$n <- be_period_factor_counter$n + 1L
  be_period_factor_real(x)
}

test_that(".be_period_factor runs only at the raw-period entry points", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(
    generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40),
    "cmax"
  )
  d$sequence <- NULL
  d$period <- c("P1", "P2", "P3", "P10")[as.integer(d$period)]

  testthat::local_mocked_bindings(.be_period_factor = be_period_factor_spy)

  be_period_factor_counter$n <- 0L
  des <- be_design(d, "subject", NA_character_, "period", "treatment", "R")
  expect_identical(des$sequences, c("RTRT", "TRTR"))
  expect_identical(be_period_factor_counter$n, 1L)

  for (mt in c("anova", "isc", "nlme")) {
    be_period_factor_counter$n <- 0L
    be_within_var(
      d, "PPORRES", "subject", "period", "treatment", "R", model_type = mt
    )
    expect_identical(be_period_factor_counter$n, 1L)
  }

  # be_assess() calls .be_period_factor() once in be_dataset() and once in
  # be_design(); downstream fitters and extractors do not call it again.
  for (reg in c("ABE", "EMA", "FDA")) {
    be_period_factor_counter$n <- 0L
    be_assess(
      d, "treatment", "R", "cmax", regulator = reg,
      subject = "subject", period = "period"
    )
    expect_identical(be_period_factor_counter$n, 2L)
  }
})

test_that("be_fit_model_isc() and .be_lmer_cache_key() do not collide on pasted labels", {
  # Non-replicated 2x2 crossover where subject "1 A" + trt "B" and
  # subject "1" + trt "A B" paste to the same string "1 A B"
  ds_ep <- data.frame(
    PPTESTCD = "cmax",
    .subject = factor(rep(c("1 A", "1", "2 A", "2"), each = 2L)),
    .sequence = factor(rep(c("B-A B", "A B-B"), each = 4L)),
    .period = factor(rep(c(1L, 2L), 4L)),
    .trt = factor(
      c("B", "A B", "B", "A B", "A B", "B", "A B", "B"),
      levels = c("B", "A B")
    ),
    .logval = c(4.6, 4.7, 4.5, 4.65, 4.8, 4.72, 4.4, 4.35)
  )
  fit <- be_fit_model_isc(ds_ep, scaling = FALSE)
  expect_null(fit$fda)

  # Non-replicated 2x2 crossover where subject "A\rB" + trt "C" and
  # subject "A" + trt "B\rC" share a "\r"-joined string
  ds_ep_cr <- ds_ep
  ds_ep_cr$.subject <- factor(rep(c("A\rB", "A", "D\rB", "D"), each = 2L))
  ds_ep_cr$.trt <- factor(
    c("C", "B\rC", "C", "B\rC", "B\rC", "C", "B\rC", "C"),
    levels = c("C", "B\rC")
  )
  fit_cr <- be_fit_model_isc(ds_ep_cr, scaling = FALSE)
  expect_null(fit_cr$fda)

  # Cache key distinguishes separator characters in endpoint / treatment levels
  ds_k1 <- data.frame(
    PPTESTCD = "cmax|trt:A",
    .trt = factor("B")
  )
  ds_k2 <- data.frame(
    PPTESTCD = "cmax",
    .trt = factor("A|trt:B")
  )
  expect_false(identical(.be_lmer_cache_key(ds_k1), .be_lmer_cache_key(ds_k2)))
  ds_k3 <- data.frame(
    PPTESTCD = c("cmax\rA", "B"),
    .trt = factor("R")
  )
  ds_k4 <- data.frame(
    PPTESTCD = c("cmax", "A\rB"),
    .trt = factor("R")
  )
  expect_false(identical(.be_lmer_cache_key(ds_k3), .be_lmer_cache_key(ds_k4)))

  # Boundary shift between endpoints and treatments, and "\r" across them
  ds_k5 <- data.frame(
    PPTESTCD = c("cmax", "A"),
    .trt = factor("B")
  )
  ds_k6 <- data.frame(
    PPTESTCD = "cmax",
    .trt = factor(c("A", "B"))
  )
  expect_false(identical(.be_lmer_cache_key(ds_k5), .be_lmer_cache_key(ds_k6)))
  ds_k7 <- data.frame(
    PPTESTCD = "cmax\rA",
    .trt = factor("B")
  )
  ds_k8 <- data.frame(
    PPTESTCD = "cmax",
    .trt = factor("A\rB")
  )
  expect_identical(.be_lmer_cache_key(ds_k7), "1\rcmax\001\rA\r1\rB")
  expect_identical(.be_lmer_cache_key(ds_k8), "1\rcmax\r1\rA\001\rB")
  ds_k9 <- data.frame(PPTESTCD = NA_character_, .trt = factor("R"))
  ds_k10 <- data.frame(PPTESTCD = "NA", .trt = factor("R"))
  expect_false(identical(.be_lmer_cache_key(ds_k9), .be_lmer_cache_key(ds_k10)))
  ds_empty <- data.frame(PPTESTCD = character(0), .trt = factor(character(0)))
  expect_identical(.be_lmer_cache_key(ds_empty), "0\r0")

  # Subjects are part of the key and cannot be read as treatments
  ds_s1 <- data.frame(
    PPTESTCD = "cmax", .trt = factor("R"), .subject = c("2", "1", "2")
  )
  ds_s2 <- data.frame(PPTESTCD = "cmax", .trt = factor("R"), .subject = "1")
  ds_s3 <- data.frame(PPTESTCD = "cmax", .trt = factor(c("R", "1", "2")))
  expect_identical(.be_lmer_cache_key(ds_s1), "1\rcmax\r1\rR\r1\r2")
  expect_identical(.be_lmer_cache_key(ds_s2), "1\rcmax\r1\rR\r1")
  expect_identical(.be_lmer_cache_key(ds_s3), "1\rcmax\r3\r1\r2\rR")
})

test_that("be_table respects pe_constr = FALSE on a custom be_regulator", {
  skip_if_no_be_mixed()

  d_rep <- generate_be_replicate(
    nsub = 16L, seed = 42L, design = "partial",
    cv_wr = 0.45, cv_wt = 0.40, gmr = 1.0
  )
  ds_rep <- be_dataset(
    be_replicate_long(d_rep, "cmax"), "treatment", "R", "cmax"
  )$data
  fit_rep <- be_fit_model_single(ds_rep, model_type = "anova")
  p_rep <- be_extract_param(fit_rep, ds_rep)
  p_rep$endpoint <- "cmax"
  p_rep$model_gmr_percent <- 128
  p_rep$model_ci_lower <- 115
  p_rep$model_ci_upper <- 140
  p_rep$swr <- 0.45
  p_rep$cvwr_percent <- sqrt(exp(0.45^2) - 1) * 100

  tbl_ema <- be_table(p_rep, regulator = "EMA")
  expect_identical(tbl_ema$rule, "ABEL")
  expect_false(tbl_ema$pass)

  reg_no_pe <- be_regulator("EMA")
  reg_no_pe$pe_constr <- FALSE
  tbl_no_pe <- be_table(p_rep, regulator = reg_no_pe)
  expect_identical(tbl_no_pe$rule, "ABEL")
  expect_true(tbl_no_pe$pass)
})

test_that("be_extract_param falls back to default complete-subject rule on an individual pair fit", {
  skip_if_no_be_mixed()

  # Drop subject 6's T1 observation so subject 6 is incomplete for R vs T1.
  d_ma <- data.frame(
    subject = rep(1:6, each = 3L),
    period = rep(1:3, 6L),
    sequence = rep(c("RT1T2", "T1T2R", "T2RT1"), each = 6L),
    treatment = c(
      "R", "T1", "T2", "R", "T1", "T2",
      "T1", "T2", "R", "T1", "T2", "R",
      "T2", "R", "T1", "T2", "R", "T1"
    ),
    PPTESTCD = "auclast",
    PPORRES = c(
      100, 105, 110, 95, 100, 108,
      102, 112, 98, 99, 107, 94,
      115, 101, 106, 109, 97, 103
    ),
    PPORRESU = "h*ng/mL"
  )[-18L, , drop = FALSE]
  ds_ma <- be_dataset(d_ma, "treatment", "R", "auclast")$data
  fit_ma <- suppressMessages(be_fit_model_single(
    ds_ma, model_type = "anova", comparison = "pairwise"
  ))
  expect_null(attr(fit_ma$pairs$T1, "complete_subjects"))
  ds_pair <- ds_ma[ds_ma$.trt %in% c("R", "T1"), , drop = FALSE]
  ds_pair$.trt <- droplevels(ds_pair$.trt)
  ep_pair <- be_extract_param(fit_ma$pairs$T1, ds_pair)
  expect_identical(ep_pair$n, 5L)
  expect_identical(ep_pair$model_df, 2L)
  expect_equal(ep_pair$model_gmr_percent, 104.926701131118875, tolerance = 1e-12)
  expect_equal(ep_pair$model_ci_lower, 104.057819750406935, tolerance = 1e-12)
  expect_equal(ep_pair$model_ci_upper, 105.802837659551159, tolerance = 1e-12)
  expect_equal(ep_pair$gm_reference, 98.126591528381098, tolerance = 1e-12)
  expect_equal(ep_pair$gm_test, 102.960995423138371, tolerance = 1e-12)
})
