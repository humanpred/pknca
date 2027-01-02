# Regulatory bioequivalence assessment and reference scaling.
#
# Expected values are pinned constants computed from the deterministic
# generate_be_replicate() data (helper-bioequivalence.R) and cross-checked
# during development against PowerTOST 1.5.7 and replicateBE 1.1.3, which are
# NOT dependencies of PKNCA.  Each pinned block notes how its numbers arise.

# be_regulator --------------------------------------------------------------

test_that("be_regulator returns the documented constants for every framework", {
  expect_equal(be_regulator("ABE")$scaling, "none")

  ema <- be_regulator("EMA")
  expect_equal(ema$scaling, "abel")
  expect_equal(ema$cvswitch, 0.30)
  expect_equal(ema$r_const, 0.76)
  expect_equal(ema$cvcap, 0.50)
  expect_true(ema$pe_constr)

  expect_identical(ema$widen_like, "cmax")
  expect_identical(ema$pe_only_like, character())

  hc <- be_regulator("HC")
  expect_equal(hc$r_const, 0.76)
  expect_true(is.na(hc$cvswitch))
  expect_true(is.na(hc$cvcap))
  expect_equal(hc$switch_swr, 0.294)
  expect_equal(hc$cap_swr, 0.534)
  expect_identical(hc$limit_cap, c(lower = 66.7, upper = 150))
  expect_identical(hc$switch_basis, "swr")
  expect_identical(hc$widen_like, c("cmax", "auc"))
  expect_identical(hc$pe_only_like, "cmin")

  # GCC version 3.2 adopts the EMA rules.
  gcc <- be_regulator("GCC")
  expect_equal(gcc$scaling, "abel")
  expect_equal(gcc$cvswitch, 0.30)
  expect_equal(gcc$r_const, 0.76)
  expect_equal(gcc$cvcap, 0.50)
  expect_identical(gcc$widen_like, "cmax")
  expect_identical(gcc$pe_only_like, character())

  fda <- be_regulator("FDA")
  expect_equal(fda$scaling, "rsabe")
  expect_equal(fda$switch_swr, 0.294)
  expect_equal(fda$est_method, "isc")
})

test_that("be_regulator scaling constants match their regulatory definitions", {
  # FDA RSABE: r_const = log(1.25) / sigma_w0 with sigma_w0 = 0.25.
  expect_equal(be_regulator("FDA")$r_const, log(1.25) / 0.25)
  # NTID: r_const = -log(0.9) / 0.1; HVNTID is unscaled (no r_const).
  expect_equal(be_regulator("NTID")$r_const, -log(0.9) / 0.1)
  expect_true(is.na(be_regulator("HVNTID")$r_const))
  # swT/swR ratio cap applies to the narrow therapeutic index frameworks only.
  expect_equal(be_regulator("NTID")$sw_ratio_cap, 2.5)
  expect_equal(be_regulator("HVNTID")$sw_ratio_cap, 2.5)
  expect_true(is.na(be_regulator("EMA")$sw_ratio_cap))
  # EMA constant 0.76 ~ log(1.25) / sqrt(log(1 + 0.30^2)), rounded by the EMA.
  expect_equal(round(log(1.25) / sqrt(log(1 + 0.30^2)), 2), 0.76)
})

test_that("be_regulator rejects unknown frameworks", {
  expect_error(be_regulator("XYZ"))
})

# be_expand_limits ----------------------------------------------------------

test_that("be_expand_limits reproduces the regulatory acceptance limits", {
  # swR = 0.485616493 (CVwR 51.57%): EMA and GCC capped at 50%, HC uncapped.
  expect_equal(unname(be_expand_limits(0.485616493, "EMA")), c(69.83678, 143.19102), tolerance = 1e-5)
  expect_equal(unname(be_expand_limits(0.485616493, "HC")), c(69.13780, 144.63867), tolerance = 1e-5)
  expect_equal(unname(be_expand_limits(0.485616493, "GCC")), c(69.83678, 143.19102), tolerance = 1e-5)
  # swR = 0.395143191 (CVwR 41.11%): uncapped expansion; the GCC version 3.2
  # table gives 74.62-134.02% at CVwR 40%.
  expect_equal(unname(be_expand_limits(0.395143191, "EMA")), c(74.05895, 135.02757), tolerance = 1e-5)
  expect_equal(unname(be_expand_limits(0.395143191, "GCC")), c(74.05895, 135.02757), tolerance = 1e-5)
  expect_equal(unname(be_expand_limits(sqrt(log(1 + 0.40^2)), "GCC")), c(74.62, 134.02), tolerance = 1e-4)
})

test_that("be_expand_limits stays at 80-125% below the switching variability", {
  # swR = 0.132 corresponds to CVwR ~ 13% (below the 30% switch).
  expect_equal(unname(be_expand_limits(0.132057326, "EMA")), c(80, 125))
  expect_equal(unname(be_expand_limits(0.132057326, "GCC")), c(80, 125))
  # ABE never widens.
  expect_equal(unname(be_expand_limits(0.6, "ABE")), c(80, 125))
})

test_that("be_expand_limits caps at the framework maximum", {
  # Above the EMA cap (CVwR > 50%) the limits are fixed at 69.84-143.19%.
  expect_equal(unname(be_expand_limits(0.9, "EMA")), c(69.83678, 143.19102), tolerance = 1e-5)
  expect_equal(unname(be_expand_limits(0.9, "GCC")), c(69.83678, 143.19102), tolerance = 1e-5)
  # Health Canada caps at 66.7-150.0% (swR > 0.534).
  expect_identical(unname(be_expand_limits(0.9, "HC")), c(66.7, 150))
})

test_that("be_expand_limits applies Health Canada's swR switch and 66.7-150.0% cap", {
  # Degenerate zero variability stays at 80-125%.
  expect_identical(be_expand_limits(0, "HC"), c(lower = 80, upper = 125))
  # swR <= 0.294 stays at 80-125%, even when CVwR exceeds 30%.
  expect_identical(be_expand_limits(0.2936, "HC"), c(lower = 80, upper = 125))
  expect_identical(be_expand_limits(0.294, "HC"), c(lower = 80, upper = 125))
  # EMA and GCC switch on CVwR > 30%, so swR = 0.294 (CVwR 30.05%) widens there.
  expect_equal(
    unname(be_expand_limits(0.294, "EMA")),
    c(79.976288, 125.037062),
    tolerance = 1e-5
  )
  # Just above swR = 0.294 widens by exp(+/- 0.76 * swR) * 100.
  expect_equal(
    be_expand_limits(0.2941, "HC"),
    c(lower = exp(-0.76 * 0.2941) * 100, upper = exp(0.76 * 0.2941) * 100),
    tolerance = 1e-12
  )
  # Mid-range swR = 0.5 widens without hitting the cap.
  expect_equal(
    be_expand_limits(0.5, "HC"),
    c(lower = exp(-0.38) * 100, upper = exp(0.38) * 100),
    tolerance = 1e-12
  )
  # At swR = 0.534 the formula gives 66.64-150.06%, which clamps to 66.7-150.0%.
  expect_identical(be_expand_limits(0.534, "HC"), c(lower = 66.7, upper = 150))
  # Above swR = 0.534 stays capped at 66.7-150.0%.
  expect_identical(be_expand_limits(0.9, "HC"), c(lower = 66.7, upper = 150))
  # Limits never narrow below 80-125% even if a custom swR-based regulator
  # switches below log(1.25) / r_const.
  custom_hc <- be_regulator("HC")
  custom_hc$switch_swr <- 0.20
  expect_identical(be_expand_limits(0.25, custom_hc), c(lower = 80, upper = 125))
})

# be_design -----------------------------------------------------------------

test_that("be_design classifies the standard crossover designs", {
  full <- be_design(
    generate_be_replicate(24, 1, "full"), "subject", "sequence", "period", "treatment", "R"
  )
  expect_equal(full$design, "full_replicate")
  expect_true(full$replicate_reference && full$replicate_test)
  expect_true(all(full$feasible))

  partial <- be_design(
    generate_be_replicate(30, 2, "partial"), "subject", "sequence", "period", "treatment", "R"
  )
  expect_equal(partial$design, "partial_replicate")
  expect_true(partial$replicate_reference)
  expect_false(partial$replicate_test)
  expect_true(partial$feasible[["rsabe"]])
  expect_false(partial$feasible[["ntid"]])

  conv <- be_design(
    generate_be_replicate(16, 3, "2x2"), "subject", "sequence", "period", "treatment", "R"
  )
  expect_equal(conv$design, "2x2x2")
  expect_equal(unname(conv$feasible[c("abe", "abel", "ntid")]), c(TRUE, FALSE, FALSE))
})

test_that("be_design can derive sequences and flags dropout as unbalanced", {
  d <- generate_be_replicate(24, 1, "full")
  expect_equal(
    be_design(d, "subject", NA, "period", "treatment", "R")$sequences,
    c("RTRT", "TRTR")
  )
  expect_false(be_design(d[-3, ], "subject", "sequence", "period", "treatment", "R")$balanced)
})

test_that("be_design errors on an unknown reference value", {
  expect_error(
    be_design(generate_be_replicate(8, 1, "full"), "subject", "sequence", "period", "treatment", "Z"),
    "not found"
  )
})

test_that("be_design needs one row per subject and period", {
  # The long data of two endpoints give each subject two rows per period, which
  # would otherwise read as a replicated reference and test.
  d <- generate_be_replicate(16, 3, "2x2")
  expect_error(
    be_design(rbind(d, d), "subject", "sequence", "period", "treatment", "R"),
    regexp = "Subject(s) 1, 2, 3, 4, 5 have more than one row in a period",
    fixed = TRUE,
    class = "pknca_error_be_design_duplicate_period"
  )
  par <- data.frame(subject = 1:8, period = 1L, treatment = rep(c("R", "T"), each = 4))
  expect_error(
    be_design(rbind(par, par), "subject", NA, "period", "treatment", "R"),
    class = "pknca_error_be_design_duplicate_period"
  )
  # A missing period is one period: one row per subject is still parallel.
  par$period <- NA
  expect_identical(be_design(par, "subject", NA, "period", "treatment", "R")$design, "parallel")
  par2 <- rbind(par, par[1, ])
  expect_error(
    be_design(par2, "subject", NA, "period", "treatment", "R"),
    regexp = "Subject(s) 1 have",
    fixed = TRUE,
    class = "pknca_error_be_design_duplicate_period"
  )
})

# be_within_var -------------------------------------------------------------

test_that("be_within_var needs one row per subject and period", {
  # Two endpoints of a 2x2 crossover would otherwise give a "replicated"
  # reference and a within-subject variance between the endpoints.
  d <- generate_be_replicate(16, 3, "2x2")
  expect_error(
    be_within_var(rbind(d, d), "PK", "subject", "period", "treatment", "R"),
    class = "pknca_error_be_within_var_duplicate_period"
  )
  expect_error(
    be_within_var(rbind(d, d), "PK", "subject", "period", "treatment", "R", model_type = "isc"),
    class = "pknca_error_be_within_var_duplicate_period"
  )
})

test_that("be_within_var (anova) matches the ANOVA within-subject variances", {
  # Pinned to the reference implementation's CV.calc on the high-variability
  # full replicate: swR = 0.446... here is dataset-specific.
  d <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  wv <- be_within_var(d, "PK", "subject", "period", "treatment", "R")
  expect_equal(wv$swR, 0.485616493, tolerance = 1e-7)
  expect_equal(wv$cvwr_percent, 51.5704078, tolerance = 1e-5)
  expect_equal(wv$df_wR, 22)
  expect_equal(wv$swT, 0.383008171, tolerance = 1e-7)
  expect_equal(wv$df_wT, 22)
  # swT/swR upper 90% confidence bound (used by the NTID criterion).
  expect_equal(wv$sw_ratio, 0.788705030, tolerance = 1e-7)
  expect_equal(wv$sw_ratio_ci_upper, 1.128639463, tolerance = 1e-7)
})

test_that("be_within_var returns NA test variability for a partial replicate", {
  dp <- generate_be_replicate(30, 505, "partial", cv_wr = 0.40)
  wv <- be_within_var(dp, "PK", "subject", "period", "treatment", "R")
  expect_equal(wv$swR, 0.428849840, tolerance = 1e-7)
  expect_true(is.na(wv$swT))
  expect_true(is.na(wv$sw_ratio))
  expect_error(
    be_within_var(dp, "PK", "subject", "period", "treatment", "R", model_type = "nlme"),
    "fully replicated"
  )
})

test_that("be_within_var (isc) is the FDA within-sequence estimator (known answer)", {
  # Reference differences D = R1 - R2 of 0.1, 0.3 (TRR), -0.2, 0 (RTR), and 0.4,
  # 0.2 (RRT): the sequence means are 0.2, -0.1, and 0.3, each D deviates by
  # 0.1, so s2wR = 6 * 0.01 / (2 * (6 - 3)) = 0.01 on 3 degrees of freedom.
  seqs <- rep(c("TRR", "RTR", "RRT"), each = 2)
  d <- data.frame(
    subject = rep(1:6, each = 3), sequence = rep(seqs, each = 3),
    period = rep(1:3, 6), treatment = unlist(strsplit(seqs, ""))
  )
  d$logpk <- 0
  first_r <- !duplicated(paste(d$subject, d$treatment)) & d$treatment == "R"
  d$logpk[first_r] <- c(0.1, 0.3, -0.2, 0, 0.4, 0.2)
  d$PK <- exp(d$logpk)
  wv <- be_within_var(d, "PK", "subject", "period", "treatment", "R", model_type = "isc", sequence = "sequence")
  expect_equal(wv$s2wR, 0.01, tolerance = 1e-12)
  expect_equal(wv$df_wR, 3)
  # Without the sequence column, the sequence is the treatment pattern.
  expect_equal(be_within_var(d, "PK", "subject", "period", "treatment", "R", model_type = "isc"), wv)
})

test_that("be_within_var (isc) matches the FDA guidance, and equals the ANOVA for a full replicate", {
  # Partial replicate: the expected value comes from a literal transcription of
  # the FDA progesterone guidance SAS code (`model dlat = seq`, s2wr = MSE / 2).
  dp <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.45, cv_wt = 0.40)
  wp <- be_within_var(dp, "PK", "subject", "period", "treatment", "R", model_type = "isc", sequence = "sequence")
  expect_equal(wp$swR, 0.565267363, tolerance = 1e-8)
  expect_equal(wp$df_wR, 21)
  expect_true(is.na(wp$swT))
  # The EMA ANOVA has period effects common to the sequences, so it differs.
  wa <- be_within_var(dp, "PK", "subject", "period", "treatment", "R", model_type = "anova")
  expect_equal(wa$swR, 0.576194165, tolerance = 1e-8)
  expect_equal(wa$df_wR, 22)
  # Full replicate (TRTR/RTRT): the two estimators are identical.
  d <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  wf <- be_within_var(d, "PK", "subject", "period", "treatment", "R", model_type = "isc", sequence = "sequence")
  wf_anova <- be_within_var(d, "PK", "subject", "period", "treatment", "R")
  for (nm in c("swR", "swT", "df_wR", "df_wT", "sw_ratio", "sw_ratio_ci_upper")) {
    expect_equal(wf[[nm]], wf_anova[[nm]], tolerance = 1e-10)
  }
})

test_that("be_within_var nlme agrees with anova to within a few percent", {
  d <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  a <- be_within_var(d, "PK", "subject", "period", "treatment", "R", model_type = "anova")
  b <- be_within_var(d, "PK", "subject", "period", "treatment", "R", model_type = "nlme")
  expect_equal(b$swR, a$swR, tolerance = 0.1)
  expect_equal(b$swT, a$swT, tolerance = 0.1)
})

test_that("be_within_var (nlme) includes sequence, matches nlme::lme(), and is invariant to sequence shifts", {
  d <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "full",
    cv_wr = 0.35, cv_wt = 0.30, gmr = 0.95
  )

  # Direct nlme::lme() reference fits with and without sequence.
  ref_dat <- data.frame(
    .subject = factor(as.character(d$subject)),
    .sequence = factor(as.character(d$sequence)),
    .period = factor(as.character(d$period), levels = c("1", "2", "3", "4")),
    .trt = stats::relevel(factor(as.character(d$treatment)), ref = "R"),
    .logval = log(d$PK)
  )
  stats::contrasts(ref_dat$.sequence) <-
    stats::contr.treatment(levels(ref_dat$.sequence))
  stats::contrasts(ref_dat$.period) <-
    stats::contr.treatment(levels(ref_dat$.period))
  stats::contrasts(ref_dat$.trt) <-
    stats::contr.treatment(levels(ref_dat$.trt))

  fit_seq <- nlme::lme(
    .logval ~ .sequence + .period + .trt,
    random = ~ 1 | .subject,
    weights = nlme::varIdent(form = ~ 1 | .trt),
    data = ref_dat,
    control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
  )
  mult_seq <- stats::coef(
    fit_seq$modelStruct$varStruct,
    unconstrained = FALSE, allCoef = TRUE
  )
  swR_seq <- fit_seq$sigma * mult_seq[["R"]]
  swT_seq <- fit_seq$sigma * mult_seq[["T"]]

  fit_noseq <- nlme::lme(
    .logval ~ .period + .trt,
    random = ~ 1 | .subject,
    weights = nlme::varIdent(form = ~ 1 | .trt),
    data = ref_dat,
    control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
  )
  mult_noseq <- stats::coef(
    fit_noseq$modelStruct$varStruct,
    unconstrained = FALSE, allCoef = TRUE
  )
  swR_noseq <- fit_noseq$sigma * mult_noseq[["R"]]
  swT_noseq <- fit_noseq$sigma * mult_noseq[["T"]]

  wv_seq <- be_within_var(
    d, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme", sequence = "sequence"
  )
  wv_noseq <- be_within_var(
    d, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme"
  )

  expect_equal(wv_seq$swR, swR_seq, tolerance = 1e-12)
  expect_equal(wv_seq$swT, swT_seq, tolerance = 1e-12)
  expect_equal(wv_seq$s2wR, swR_seq^2, tolerance = 1e-12)
  expect_equal(wv_seq$s2wT, swT_seq^2, tolerance = 1e-12)
  expect_equal(wv_seq$swR, 0.41342497, tolerance = 1e-7)
  expect_equal(wv_seq$swT, 0.29482185, tolerance = 1e-7)

  expect_equal(wv_noseq$swR, swR_noseq, tolerance = 1e-12)
  expect_equal(wv_noseq$swT, swT_noseq, tolerance = 1e-12)
  expect_false(isTRUE(all.equal(wv_seq$swR, wv_noseq$swR, tolerance = 1e-5)))

  # Invariant under a sequence shift when sequence is supplied (whereas
  # omitting sequence moves the estimate).
  d_shift <- d
  is_rtrt <- d_shift$sequence == "RTRT"
  d_shift$PK[is_rtrt] <- d_shift$PK[is_rtrt] * exp(1.0)
  wv_shift <- be_within_var(
    d_shift, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme", sequence = "sequence"
  )
  for (nm in c(
    "swR", "swT", "s2wR", "s2wT", "cvwr_percent", "cvwt_percent",
    "sw_ratio", "sw_ratio_ci_upper"
  )) {
    expect_equal(wv_shift[[nm]], wv_seq[[nm]], tolerance = 1e-6, label = nm)
  }
  wv_shift_noseq <- be_within_var(
    d_shift, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme"
  )
  expect_false(
    isTRUE(all.equal(wv_shift_noseq$swT, wv_noseq$swT, tolerance = 1e-4))
  )

  # Matches be_assess(model_type = "nlme") on the same data.
  if (requireNamespace("emmeans", quietly = TRUE)) {
    d_long <- be_replicate_long(d, "cmax")
    ba <- be_assess(
      d_long, "treatment", "R", "cmax",
      regulator = "EMA", model_type = "nlme"
    )
    expect_equal(wv_seq$swR, ba$swr, tolerance = 1e-12)
    expect_equal(wv_seq$cvwr_percent, ba$cvwr_percent, tolerance = 1e-12)
    expect_equal(wv_seq$cvwt_percent, ba$cvwt_percent, tolerance = 1e-12)
  }

  # Independent of options("contrasts").
  old_contr <- options(contrasts = c("contr.sum", "contr.poly"))
  on.exit(options(old_contr), add = TRUE)
  wv_sum <- be_within_var(
    d, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme", sequence = "sequence"
  )
  expect_equal(wv_sum$swR, wv_seq$swR, tolerance = 1e-12)
  expect_equal(wv_sum$swT, wv_seq$swT, tolerance = 1e-12)
  options(old_contr)

  # Single-level sequence drops .sequence and matches sequence = NULL.
  d_one_seq <- d
  d_one_seq$sequence <- "S1"
  wv_one_seq <- be_within_var(
    d_one_seq, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme", sequence = "sequence"
  )
  expect_equal(wv_one_seq$swR, wv_noseq$swR, tolerance = 1e-12)
  expect_equal(wv_one_seq$swT, wv_noseq$swT, tolerance = 1e-12)

  # Repeated-measures parallel (RR/TT): sequence is confounded with treatment,
  # so .be_model_formula() drops .sequence and matches sequence = NULL.
  withr::local_seed(20261230L)
  nsub_par <- 16L
  seq_par <- rep(c("RR", "TT"), each = nsub_par / 2L)
  trt_par <- rep(c("R", "T"), each = nsub_par / 2L)
  b_par <- stats::rnorm(nsub_par, sd = 0.25)
  d_rrtt <- data.frame(
    subject = rep(seq_len(nsub_par), each = 2L),
    sequence = rep(seq_par, each = 2L),
    period = rep(1:2, times = nsub_par),
    treatment = rep(trt_par, each = 2L),
    PK = exp(
      log(100) + rep(b_par, each = 2L) +
        stats::rnorm(2L * nsub_par, sd = ifelse(rep(trt_par, each = 2L) == "R", 0.30, 0.25))
    )
  )
  wv_rrtt_seq <- be_within_var(
    d_rrtt, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme", sequence = "sequence"
  )
  wv_rrtt_noseq <- be_within_var(
    d_rrtt, "PK", "subject", "period", "treatment", "R",
    model_type = "nlme"
  )
  expect_equal(wv_rrtt_seq$swR, wv_rrtt_noseq$swR, tolerance = 1e-12)
  expect_equal(wv_rrtt_seq$swT, wv_rrtt_noseq$swT, tolerance = 1e-12)

  # Missing sequence in an analyzed row fails with pknca_error_be_nlme_failed.
  d_na_seq <- d
  d_na_seq$sequence[1L] <- NA_character_
  expect_error(
    be_within_var(
      d_na_seq, "PK", "subject", "period", "treatment", "R",
      model_type = "nlme", sequence = "sequence"
    ),
    class = "pknca_error_be_nlme_failed"
  )
})

# Internal criterion building blocks ----------------------------------------

test_that(".be_isc reproduces the intra-subject contrast point estimate", {
  # Expected values come from a literal transcription of the SAS code in the FDA
  # progesterone and warfarin guidances (ilat per subject, `model ilat = seq`,
  # `estimate intercept 1 seq 1/m ... 1/m`, 90% CI), computed separately from
  # .be_isc().
  d <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  isc <- .be_isc(be_isc_work(d), "R", "T", alpha = 0.10)
  expect_equal(isc$gmr_percent, 88.3595729, tolerance = 1e-8)
  expect_equal(isc$se, 0.104889919, tolerance = 1e-8)
  expect_equal(isc$df, 22)
  expect_equal(isc$n, 24)
  expect_equal(c(isc$ci_lower, isc$ci_upper), c(73.7959174, 105.797372), tolerance = 1e-8)

  dp <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.45, cv_wt = 0.40)
  iscp <- .be_isc(be_isc_work(dp), "R", "T", alpha = 0.10)
  expect_equal(iscp$gmr_percent, 96.2343254, tolerance = 1e-8)
  expect_equal(iscp$se, 0.101554674, tolerance = 1e-8)
  expect_equal(iscp$df, 21)
  expect_equal(c(iscp$ci_lower, iscp$ci_upper), c(80.8048204, 114.610061), tolerance = 1e-8)
})

test_that(".be_isc averages the sequence means with equal weight (known answer)", {
  # Contrasts 0.1, 0.2, 0.3 in sequence TR and -0.1, 0.1 in sequence RT: the
  # sequence means are 0.2 and 0, so the estimate is 0.1 (the pooled mean would
  # be 0.12).  The residual mean square is 0.04 / 3 on 5 - 2 = 3 degrees of
  # freedom, so se = sqrt(0.04 / 3 * (1/3 + 1/2)) / 2.
  seqs <- c("TR", "TR", "TR", "RT", "RT")
  work <- data.frame(
    .subject = factor(rep(1:5, each = 2)),
    .sequence = factor(rep(seqs, each = 2)),
    .period = factor(rep(1:2, 5)),
    .trt = unlist(strsplit(seqs, "")),
    .logval = 0
  )
  work$.logval[work$.trt == "T"] <- c(0.1, 0.2, 0.3, -0.1, 0.1)
  se <- sqrt(0.04 / 3 * (1 / 3 + 1 / 2)) / 2
  isc <- .be_isc(work, "R", "T", alpha = 0.10)
  expect_equal(isc$pe_log, 0.1, tolerance = 1e-12)
  expect_equal(isc$se, se, tolerance = 1e-12)
  expect_equal(isc$df, 3)
  expect_equal(isc$n, 5)
  expect_equal(
    c(isc$ci_lower, isc$ci_upper),
    100 * exp(0.1 + c(-1, 1) * stats::qt(0.95, 3) * se),
    tolerance = 1e-12
  )
})

test_that(".be_isc is unaffected by period effects, even with unequal sequence sizes", {
  for (design in c("full", "partial")) {
    d <- generate_be_replicate(24, 20240501, design, cv_wr = 0.45, cv_wt = 0.40)
    # Subjects 1 and 3 are in different sequences of the partial design and the
    # same sequence of the full design, so both designs become unbalanced.
    d <- d[!(d$subject %in% c("1", "3")), ]
    shifted <- d
    shifted$PK <- d$PK * exp(c(0, 0.3, -0.2, 0.15)[as.integer(as.character(d$period))])
    expect_equal(
      .be_isc(be_isc_work(shifted), "R", "T", alpha = 0.10),
      .be_isc(be_isc_work(d), "R", "T", alpha = 0.10),
      tolerance = 1e-10
    )
  }
})

test_that(".be_isc uses only subjects with every administration their sequence calls for", {
  d <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  work <- be_isc_work(d)
  # Subject 5 loses its second reference administration.
  drop_row <- which(work$.subject == "5" & work$.trt == "R")[2]
  incomplete <- .be_isc(work[-drop_row, ], "R", "T", alpha = 0.10)
  expect_equal(incomplete, .be_isc(work[work$.subject != "5", ], "R", "T", alpha = 0.10))
  expect_equal(incomplete$n, 23)
  expect_equal(incomplete$df, 21)
})

test_that(".be_isc derives the sequence from the treatment pattern when it is absent", {
  d <- generate_be_replicate(24, 20240501, "partial", cv_wr = 0.45, cv_wt = 0.40)
  work <- be_isc_work(d)
  no_seq <- work
  no_seq$.sequence <- factor(NA_character_)
  expect_equal(.be_isc(no_seq, "R", "T"), .be_isc(work, "R", "T"))
  # A subject missing a period would form a pattern of its own; it is excluded
  # as it is when the sequence is known.
  drop_row <- which(work$.subject == "2")[3]
  expect_equal(.be_isc(no_seq[-drop_row, ], "R", "T"), .be_isc(work[-drop_row, ], "R", "T"))
  expect_equal(.be_isc(no_seq[-drop_row, ], "R", "T")$n, 23)
})

test_that(".be_isc errors when it cannot be estimated", {
  d <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  work <- be_isc_work(d)
  part_seq <- work
  part_seq$.sequence[part_seq$.subject == "3"] <- NA
  expect_error(.be_isc(part_seq, "R", "T"), class = "pknca_error_be_isc_sequence_missing")
  expect_error(.be_isc(part_seq, "R", "T"), class = "pknca_error_be_not_estimable")
  expect_identical(.be_isc_or_na(part_seq, "R", "T"), .be_isc_na())
  # One subject per sequence leaves no degrees of freedom.
  expect_error(
    .be_isc(work[work$.subject %in% c("1", "2"), ], "R", "T"),
    class = "pknca_error_be_isc_insufficient"
  )
  expect_error(
    .be_isc(work[work$.subject %in% c("1", "2"), ], "R", "T"),
    class = "pknca_error_be_not_estimable"
  )
  # Subject 3 is in sequence TRTR; one of its rows says RTRT.
  mixed <- work
  mixed$.sequence <- as.character(mixed$.sequence)
  mixed$.sequence[which(mixed$.subject == "3")[1]] <- "RTRT"
  expect_error(.be_isc(mixed, "R", "T"), class = "pknca_error_be_isc_sequence_inconsistent")
  expect_error(.be_isc(mixed, "R", "T"), class = "pknca_error_be_not_estimable")
  expect_identical(.be_isc_or_na(mixed, "R", "T"), .be_isc_na())
  # be_assess() rejects a missing sequence in be_dataset(), before any model
  # could drop the row, for every regulator.
  long <- be_replicate_long(d)
  long$sequence <- as.character(long$sequence)
  long$sequence[long$subject == "3"] <- NA
  for (regulator in c("ABE", "EMA", "FDA")) {
    expect_error(
      be_assess(long, "treatment", "R", "auclast", regulator = regulator),
      class = "pknca_error_be_design_missing"
    )
  }
})

test_that(".be_isc with a single sequence is the mean of the contrasts", {
  # A fixed-order crossover (every subject gets T then R) has one sequence, so
  # the estimate is the mean contrast with sd / sqrt(n) and n - 1 degrees of
  # freedom.
  d <- generate_be_replicate(24, 20240501, "2x2", cv_wr = 0.3, cv_wt = 0.3)
  d <- d[d$sequence == "TR", ]
  ilat <- log(d$PK[d$treatment == "T"]) - log(d$PK[d$treatment == "R"])
  isc <- .be_isc(be_isc_work(d), "R", "T", alpha = 0.10)
  expect_equal(isc$pe_log, mean(ilat), tolerance = 1e-12)
  expect_equal(isc$se, stats::sd(ilat) / sqrt(12), tolerance = 1e-12)
  expect_equal(isc$df, 11)
  expect_equal(isc$n, 12)
  # be_extract_param() computes the ISC through .be_isc_or_na() for every model
  # and regulator, so it must return the estimate rather than fail.
  expect_identical(.be_isc_or_na(be_isc_work(d), "R", "T", alpha = 0.10), isc)
  # End to end, average bioequivalence on this design uses the mixed model
  # (treatment is aliased with period in the fixed-effects ANOVA), which needs
  # the suggested packages.
  skip_if_no_be_mixed()
  expect_warning(
    abe <- suppressMessages(
      be_assess(
        be_replicate_long(d), "treatment", "R", "auclast", regulator = "ABE"
      )
    ),
    class = "pknca_warning_be_trt_aliased_period"
  )
  expect_equal(abe$gmr_percent, 100 * exp(mean(ilat)), tolerance = 1e-8)
})

test_that(".be_isc excludes a subject with an administration of unknown treatment", {
  for (design in c("full", "partial")) {
    d <- generate_be_replicate(24, 20240501, design, cv_wr = 0.45, cv_wt = 0.40)
    work <- be_isc_work(d)
    unknown <- work
    unknown$.trt[which(unknown$.subject == "5")[1]] <- NA
    expected <- .be_isc(work[work$.subject != "5", ], "R", "T")
    expect_equal(.be_isc(unknown, "R", "T"), expected)
    unknown$.sequence <- factor(NA_character_)
    expect_equal(.be_isc(unknown, "R", "T"), expected)
  }
})

test_that(".be_isc compares each test formulation with the reference", {
  d <- generate_be_williams()
  work <- data.frame(
    .subject = factor(d$subject), .sequence = factor(d$sequence),
    .period = factor(d$period), .trt = d$treatment, .logval = log(d$PPORRES)
  )
  for (tl in c("T1", "T2")) {
    expect_equal(.be_isc(work, "R", tl), .be_isc(work[work$.trt %in% c("R", tl), ], "R", tl))
  }
  # A subject missing only T2 still contributes to T1 versus R.
  drop_row <- which(work$.subject == "1" & work$.trt == "T2")
  expect_equal(.be_isc(work[-drop_row, ], "R", "T1")$n, 18)
  expect_equal(.be_isc(work[-drop_row, ], "R", "T2")$n, 17)
})

test_that(".be_rsabe_bound is monotone in the point estimate and flips once", {
  # Signature: (pe_log, se, df_pe, s2wR, dfRR, r_const).
  # Larger |point estimate| should only ever worsen (increase) the bound.
  b_small <- .be_rsabe_bound(log(1.00), 0.05, 30, 0.09, 30, log(1.25) / 0.25)
  b_large <- .be_rsabe_bound(log(1.20), 0.05, 30, 0.09, 30, log(1.25) / 0.25)
  expect_lt(b_small, b_large)
  # A tiny within-reference variance (s2wR -> 0) makes scaling impossible to pass
  # for a non-unity ratio.
  expect_gt(.be_rsabe_bound(log(1.20), 0.05, 30, 1e-6, 30, log(1.25) / 0.25), 0)
})

test_that(".be_rsabe_bound matches the PowerTOST RSABE/NTID criterion formula", {
  # Cross-check the linearized bound against an independent recomputation of the
  # same Howe/Hyslop criterion used by PowerTOST's power.RSABE / power.NTID:
  #   hw = qt(0.95, df_pe) * se; Em = pe^2 - se^2; Es = r^2 * s2wR
  #   Cm = max((pe-hw)^2, (pe+hw)^2); Cs = Es * dfRR / qchisq(0.95, dfRR)
  #   bound = Em - Es + sqrt((Cm-Em)^2 + (Cs-Es)^2)
  pt_bound <- function(pe, se, df_pe, s2wR, dfRR, r) {
    hw <- stats::qt(0.95, df_pe) * se
    Em <- pe^2 - se^2
    Es <- r^2 * s2wR
    Cm <- max((pe - hw)^2, (pe + hw)^2)
    Cs <- Es * dfRR / stats::qchisq(0.95, dfRR)
    Em - Es + sqrt((Cm - Em)^2 + (Cs - Es)^2)
  }
  for (args in list(
    list(pe = log(1.05), se = 0.10, df_pe = 23, s2wR = 0.236, dfRR = 22, r = log(1.25) / 0.25),
    list(pe = log(0.92), se = 0.06, df_pe = 35, s2wR = 0.09, dfRR = 34, r = -log(0.9) / 0.1)
  )) {
    expect_equal(
      do.call(.be_rsabe_bound, unname(args[c("pe", "se", "df_pe", "s2wR", "dfRR", "r")])),
      do.call(pt_bound, args),
      tolerance = 1e-10
    )
  }
})

# be_assess: expanding-limits frameworks (no oracle dependency) --------------

test_that("be_assess (EMA) reproduces the reference scaling decision", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40), "cmax")
  res <- be_assess(d, "treatment", "R", "cmax", regulator = "EMA", model_type = "anova")
  expect_s3_class(res, "be_assess")
  expect_equal(res$gmr_percent, 88.359573, tolerance = 1e-5)
  expect_equal(c(res$ci_lower, res$ci_upper), c(75.617477, 103.248804), tolerance = 1e-4)
  expect_equal(res$cvwr_percent, 51.5704078, tolerance = 1e-5)
  expect_equal(c(res$limit_lower, res$limit_upper), c(69.83678, 143.19102), tolerance = 1e-4)
  expect_identical(res$rule, "ABEL")
  expect_true(res$pass)
})

test_that("be_assess applies HC, GCC, and ABE limits correctly", {
  skip_if_no_be_mixed()
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  d <- be_replicate_long(g)
  hc <- be_assess(d, "treatment", "R", "auclast", regulator = "HC", model_type = "anova")
  expect_equal(c(hc$limit_lower, hc$limit_upper), c(69.13780, 144.63867), tolerance = 1e-4)
  expect_identical(hc$rule, "ABEL")
  expect_true(hc$pass)

  gcc <- be_assess(be_replicate_long(g, "cmax"), "treatment", "R", "cmax", regulator = "GCC", model_type = "anova")
  expect_equal(c(gcc$limit_lower, gcc$limit_upper), c(69.83678, 143.19102), tolerance = 1e-4)
  expect_identical(gcc$rule, "ABEL")
  expect_true(gcc$pass)

  # Unscaled ABE fails here because the conventional CI dips below 80%.
  abe <- be_assess(d, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova")
  expect_equal(c(abe$limit_lower, abe$limit_upper), c(80, 125))
  expect_false(abe$pass)
  expect_true(is.na(abe$swr))
})

# be_assess: endpoint-specific expanding limits ------------------------------

test_that("every regulator documents its endpoint rules and source", {
  regulators <- expect_registry_members(
    eval(formals(be_regulator)$name),
    required = c("ABE", "FDA", "EMA", "descriptive")
  )
  for (nm in regulators) {
    reg <- be_regulator(nm)
    expect_type(reg$widen_like, "character")
    expect_type(reg$pe_only_like, "character")
    expect_true(all(c(reg$widen_like, reg$pe_only_like) %in% c("cmax", "cmin", "auc")), label = nm)
    # Only the expanding-limits frameworks treat endpoints differently.
    expect_identical(
      length(reg$widen_like) > 0, identical(reg$scaling, "abel"), label = nm
    )
    expect_identical(is.na(reg$reference), !reg$decision, label = nm)
  }
})

# The parameters of a full replicate's Cmax from the FDA model type, which
# carry both the model and the intra-subject contrast estimates.
be_test_cmax_params <- function() {
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"), "cmax")
  ds <- be_dataset(d, "treatment", "R", "cmax")
  ds_ep <- ds$data[ds$data$PPTESTCD == "cmax", ]
  p <- be_extract_param(be_fit_model_single(ds_ep, "isc"), ds_ep, alpha = 0.10)
  p$endpoint <- "cmax"
  p
}

test_that("Health Canada widens Cmax with a replicated reference and fails narrow-variability Cmax outside 80-125", {
  skip_if_no_be_mixed()
  # High variability (swR = 0.4856 > 0.294): Cmax widens just like AUC, so the
  # 90% CI (75.6-103.2%) passes against the widened 69.14-144.64% limits.
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  hc <- be_assess(
    be_replicate_long(g, "cmax"), "treatment", "R", "cmax",
    regulator = "HC", model_type = "anova"
  )
  expect_equal(hc$gmr_percent, 88.359573, tolerance = 1e-5)
  expect_equal(c(hc$ci_lower, hc$ci_upper), c(75.617477, 103.248804), tolerance = 1e-4)
  expect_equal(c(hc$limit_lower, hc$limit_upper), c(69.13780, 144.63867), tolerance = 1e-4)
  expect_identical(hc$rule, "ABEL")
  expect_true(hc$pass)
  expect_identical(summary(hc)$rule, "ABEL")

  # Point-estimate constraint still applies to widened Cmax (80.0-125.0%
  # inclusive, with no rounding).
  g_low <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40, gmr = 0.85)
  hc_low <- be_assess(
    be_replicate_long(g_low, "cmax"), "treatment", "R", "cmax",
    regulator = "HC", model_type = "anova"
  )
  expect_equal(hc_low$gmr_percent, 88.359573 * 0.85 / 1.05, tolerance = 1e-5)
  expect_identical(hc_low$rule, "ABEL")
  expect_false(hc_low$pass)
  g_high <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40, gmr = 1.50)
  hc_high <- be_assess(
    be_replicate_long(g_high, "cmax"), "treatment", "R", "cmax",
    regulator = "HC", model_type = "anova"
  )
  expect_equal(hc_high$gmr_percent, 88.359573 * 1.50 / 1.05, tolerance = 1e-5)
  expect_identical(hc_high$rule, "ABEL")
  expect_false(hc_high$pass)

  # Below swR = 0.294 (or with widen_default = FALSE), Cmax with GMR inside
  # 80-125% and CI outside 80-125% fails under HC.
  p <- be_test_cmax_params()
  p$model_gmr_percent <- 90
  p$model_ci_lower <- 76
  p$model_ci_upper <- 106
  p$swr <- 0.25
  p$cvwr_percent <- sqrt(exp(0.25^2) - 1) * 100
  res_low_var <- be_table(p, "HC")
  expect_identical(res_low_var$rule, "ABE")
  expect_identical(c(res_low_var$limit_lower, res_low_var$limit_upper), c(80, 125))
  expect_false(res_low_var$pass)

  # Exact unrounded CI boundary check for Cmax under HC.
  p_edge <- p
  p_edge$model_gmr_percent <- 100
  p_edge$model_ci_lower <- 79.99
  p_edge$model_ci_upper <- 125
  expect_false(be_table(p_edge, "HC")$pass)
  p_edge$model_ci_lower <- 80
  expect_true(be_table(p_edge, "HC")$pass)
})

test_that("Health Canada judges Cmin and Ctrough by a one-sided >= 80.0% point-estimate rule", {
  skip_if_no_be_mixed()
  p <- be_test_cmax_params()
  p$model_ci_lower <- 60
  p$model_ci_upper <- 200
  for (ep in c("cmin", "cmin.dn", "ctrough", "ctrough.dn", "CMIN", "CTROUGH")) {
    p_ep <- p
    p_ep$endpoint <- ep
    for (case in list(list(130, TRUE), list(80, TRUE), list(79.9, FALSE))) {
      p_ep$model_gmr_percent <- case[[1]]
      res <- be_table(p_ep, "HC")
      expect_identical(res$rule, "PE", label = paste(ep, case[[1]]))
      expect_identical(res$limit_lower, 80, label = paste(ep, case[[1]]))
      expect_identical(res$limit_upper, Inf, label = paste(ep, case[[1]]))
      expect_identical(res$pass, case[[2]], label = paste(ep, case[[1]]))
    }
  }

  # print, summary, and be_compare display the one-sided Inf upper limit cleanly.
  g_hi <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40, gmr = 1.60)
  d_cmin <- rbind(be_replicate_long(g_hi, "cmin"), be_replicate_long(g_hi, "cmax"))
  hc_cmin <- be_assess(
    d_cmin, "treatment", "R", c("cmin", "cmax"),
    regulator = "HC", model_type = "anova"
  )
  expect_identical(hc_cmin$rule, c("PE", "ABEL"))
  expect_identical(hc_cmin$limit_upper[1], Inf)
  expect_identical(hc_cmin$pass, c(TRUE, FALSE))
  withr::local_options(width = 300)
  out_hc <- capture.output(print(hc_cmin))
  cmin_line <- grep("^\\s*cmin\\b", out_hc, value = TRUE)
  cmax_line <- grep("^\\s*cmax\\b", out_hc, value = TRUE)
  expect_length(cmin_line, 1L)
  expect_length(cmax_line, 1L)
  expect_match(cmin_line, "\\bPE\\s+80\\.00\\s+Inf\\b")
  expect_no_match(cmax_line, "\\bInf\\b")
  expect_output(print(summary(hc_cmin)), "PE")
  cmp <- be_compare(
    d_cmin, "treatment", "R", c("cmin", "cmax"),
    regulators = c("ABE", "EMA", "HC"), model_type = "anova"
  )
  out_cmp <- capture.output(print(cmp))
  hc_cmin_line <- grep("^\\s*HC\\s+cmin\\b", out_cmp, value = TRUE)
  expect_length(hc_cmin_line, 1L)
  expect_match(hc_cmin_line, "\\bPE\\s+80\\.00\\s+Inf\\b")
  expect_identical(sum(grepl("\\bInf\\b", out_cmp)), 1L)
  expect_identical(summary(cmp)$HC, c(FALSE, TRUE))
})

test_that("HC steady-state on replicated data with swR > 0.294 uses 80-125 with widen_default = FALSE", {
  skip_if_no_be_mixed()
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  d <- rbind(
    be_replicate_long(g, "cmax"),
    be_replicate_long(g, "auclast"),
    be_replicate_long(g, "cmin")
  )
  ep <- c("cmax", "auclast", "cmin")
  hc_def <- be_assess(d, "treatment", "R", ep, regulator = "HC")
  expect_true(all(hc_def$swr > 0.294))
  expect_identical(
    stats::setNames(hc_def$rule, hc_def$endpoint),
    c(cmax = "ABEL", auclast = "ABEL", cmin = "PE")
  )
  expect_true(all(hc_def$limit_lower[1:2] < 80))
  expect_true(all(hc_def$limit_upper[1:2] > 125))
  hc_ss <- be_assess(
    d, "treatment", "R", ep,
    regulator = "HC", widen_default = FALSE
  )
  expect_true(all(hc_ss$swr > 0.294))
  expect_identical(
    stats::setNames(hc_ss$rule, hc_ss$endpoint),
    c(cmax = "ABE", auclast = "ABE", cmin = "PE")
  )
  expect_identical(hc_ss$limit_lower, c(80, 80, 80))
  expect_identical(hc_ss$limit_upper, c(125, 125, Inf))
})

test_that("non-replicated designs give the same HC (widen_default = FALSE) and ABE decision for Cmax and AUC", {
  skip_if_no_be_mixed()
  g2 <- generate_be_replicate(16, 20240501, "2x2", cv_wr = 0.25, cv_wt = 0.25)
  d2 <- rbind(be_replicate_long(g2, "cmax"), be_replicate_long(g2, "auclast"))
  hc_2x2 <- be_assess(
    d2, "treatment", "R", c("cmax", "auclast"),
    regulator = "HC", model_type = "anova", widen_default = FALSE
  )
  abe_2x2 <- be_assess(
    d2, "treatment", "R", c("cmax", "auclast"),
    regulator = "ABE", model_type = "anova"
  )
  expect_identical(hc_2x2$rule, abe_2x2$rule)
  expect_identical(hc_2x2$limit_lower, abe_2x2$limit_lower)
  expect_identical(hc_2x2$limit_upper, abe_2x2$limit_upper)
  expect_identical(hc_2x2$pass, abe_2x2$pass)
  expect_equal(hc_2x2$gmr_percent, abe_2x2$gmr_percent, tolerance = 1e-12)
  expect_equal(hc_2x2$ci_lower, abe_2x2$ci_lower, tolerance = 1e-12)
  expect_equal(hc_2x2$ci_upper, abe_2x2$ci_upper, tolerance = 1e-12)
  # Steady-state Cmin on a 2x2 crossover uses the one-sided PE rule under HC.
  d2_ss <- rbind(d2, be_replicate_long(g2, "cmin"))
  hc_ss <- be_assess(
    d2_ss, "treatment", "R", c("cmax", "auclast", "cmin"),
    regulator = "HC", model_type = "anova", widen_default = FALSE
  )
  expect_identical(hc_ss$rule, c("ABE", "ABE", "PE"))
  expect_identical(hc_ss$limit_upper, c(125, 125, Inf))
  # Default widening on a 2x2 crossover still requires a replicated reference.
  expect_error(
    be_assess(d2, "treatment", "R", c("cmax", "auclast"), regulator = "HC"),
    regexp = paste(
      "The HC framework requires a replicated reference to widen cmax, auclast,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
})

test_that("EMA, GCC, and HC require a replicated reference only when an endpoint can widen", {
  skip_if_no_be_mixed()
  g2 <- generate_be_replicate(16, 20240501, "2x2", cv_wr = 0.25, cv_wt = 0.25)
  d2_cmax <- be_replicate_long(g2, "cmax")
  d2_auc <- be_replicate_long(g2, "auclast")
  d2_cmin <- be_replicate_long(g2, "cmin", units = "ng/mL")
  d2_ctrough <- be_replicate_long(g2, "ctrough", units = "ng/mL")
  d2_tmax <- be_replicate_long(g2, "tmax", units = "h")
  d2_cdisc_auc <- be_replicate_long(g2, "AUCLST")
  d2_cdisc_cmin <- be_replicate_long(g2, "CMIN", units = "ng/mL")
  d2_peak <- be_replicate_long(g2, "peak", units = "ng/mL")
  d2_all <- rbind(d2_cmax, d2_auc, d2_cmin)

  # EMA: non-widening endpoints (auclast, AUCLST, tmax, unclassified) succeed
  # and match widen_default = FALSE; widening (cmax, cmin) and mixed error.
  ema_auc <- be_assess(d2_auc, "treatment", "R", "auclast", regulator = "EMA")
  ema_auc_nw <- be_assess(
    d2_auc, "treatment", "R", "auclast",
    regulator = "EMA", widen_default = FALSE
  )
  expect_identical(as.data.frame(ema_auc), as.data.frame(ema_auc_nw))
  expect_identical(attr(ema_auc, "caption"), attr(ema_auc_nw, "caption"))
  expect_identical(ema_auc$model_type, "anova")
  expect_identical(ema_auc$rule, "ABE")
  expect_equal(c(ema_auc$limit_lower, ema_auc$limit_upper), c(80, 125))
  expect_true(is.na(ema_auc$swr))
  expect_no_match(attr(ema_auc, "caption"), "Within-formulation variances", fixed = TRUE)

  ema_auc_empty <- be_assess(
    d2_auc, "treatment", "R", "auclast",
    regulator = "EMA", widen_endpoints = character()
  )
  expect_identical(as.data.frame(ema_auc_empty), as.data.frame(ema_auc))

  ema_cdisc <- be_assess(d2_cdisc_auc, "treatment", "R", "AUCLST", regulator = "EMA")
  expect_identical(ema_cdisc$rule, "ABE")

  ema_tmax <- suppressWarnings(
    be_assess(d2_tmax, "treatment", "R", "tmax", regulator = "EMA")
  )
  expect_identical(ema_tmax$rule, "ABE")

  expect_warning(
    ema_peak <- be_assess(d2_peak, "treatment", "R", "peak", regulator = "EMA"),
    class = "pknca_warning_be_endpoint_unclassified"
  )
  expect_identical(ema_peak$rule, "ABE")

  # EMA 2-decimal rounding still applies on a 2x2 auclast assessment.
  d2_edge <- d2_auc
  scale_edge <- 79.996 / ema_auc$ci_lower
  d2_edge$PPORRES[d2_edge$treatment == "T"] <-
    d2_edge$PPORRES[d2_edge$treatment == "T"] * scale_edge
  ema_edge <- be_assess(d2_edge, "treatment", "R", "auclast", regulator = "EMA")
  gcc_edge <- be_assess(
    d2_edge, "treatment", "R", "auclast",
    regulator = "GCC", model_type = "anova"
  )
  expect_equal(ema_edge$ci_lower, 79.996, tolerance = 1e-10)
  expect_true(ema_edge$pass)
  expect_false(gcc_edge$pass)

  expect_error(
    be_assess(d2_cmax, "treatment", "R", "cmax", regulator = "EMA"),
    regexp = paste(
      "The EMA framework requires a replicated reference to widen cmax,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(d2_cmin, "treatment", "R", "cmin", regulator = "EMA"),
    regexp = paste(
      "The EMA framework requires a replicated reference to widen cmin,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(d2_all, "treatment", "R", c("cmax", "auclast"), regulator = "EMA"),
    regexp = paste(
      "The EMA framework requires a replicated reference to widen cmax,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  # Explicit widen_endpoints hints distinguish explicit-only and combined widening.
  expect_error(
    be_assess(
      d2_auc, "treatment", "R", "auclast",
      regulator = "EMA", widen_endpoints = "auclast"
    ),
    regexp = paste(
      "The EMA framework requires a replicated reference to widen auclast,",
      "which the 2x2x2 design does not provide.",
      "Omit `widen_endpoints` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(
      d2_cmax, "treatment", "R", "cmax",
      regulator = "EMA", widen_default = FALSE, widen_endpoints = "cmax"
    ),
    regexp = paste(
      "The EMA framework requires a replicated reference to widen cmax,",
      "which the 2x2x2 design does not provide.",
      "Omit `widen_endpoints` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(
      d2_all, "treatment", "R", c("cmax", "auclast"),
      regulator = "EMA", widen_endpoints = "auclast"
    ),
    regexp = paste(
      "The EMA framework requires a replicated reference to widen cmax, auclast,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` and omit `widen_endpoints`",
      "to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )

  # GCC: non-widening endpoints succeed (default lmer on 2x2) and match
  # widen_default = FALSE; widening and mixed endpoints error.
  gcc_auc <- be_assess(d2_auc, "treatment", "R", "auclast", regulator = "GCC")
  gcc_auc_nw <- be_assess(
    d2_auc, "treatment", "R", "auclast",
    regulator = "GCC", widen_default = FALSE
  )
  expect_identical(as.data.frame(gcc_auc), as.data.frame(gcc_auc_nw))
  expect_identical(attr(gcc_auc, "caption"), attr(gcc_auc_nw, "caption"))
  expect_identical(gcc_auc$model_type, "lmer")
  expect_identical(gcc_auc$rule, "ABE")
  expect_equal(c(gcc_auc$limit_lower, gcc_auc$limit_upper), c(80, 125))
  expect_true(is.na(gcc_auc$swr))

  expect_error(
    be_assess(d2_cmax, "treatment", "R", "cmax", regulator = "GCC"),
    regexp = paste(
      "The GCC framework requires a replicated reference to widen cmax,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(d2_all, "treatment", "R", c("cmax", "auclast"), regulator = "GCC"),
    regexp = paste(
      "The GCC framework requires a replicated reference to widen cmax,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )

  # HC: non-widening PE endpoints (cmin, ctrough, CMIN) and ABE endpoints
  # (tmax, unclassified) succeed and match widen_default = FALSE; widening
  # (cmax, auclast) and mixed endpoints error naming only the widening ones.
  hc_cmin <- be_assess(d2_cmin, "treatment", "R", "cmin", regulator = "HC")
  hc_cmin_nw <- be_assess(
    d2_cmin, "treatment", "R", "cmin",
    regulator = "HC", widen_default = FALSE
  )
  expect_identical(as.data.frame(hc_cmin), as.data.frame(hc_cmin_nw))
  expect_identical(attr(hc_cmin, "caption"), attr(hc_cmin_nw, "caption"))
  expect_identical(hc_cmin$model_type, "lmer")
  expect_identical(hc_cmin$rule, "PE")
  expect_equal(c(hc_cmin$limit_lower, hc_cmin$limit_upper), c(80, Inf))
  expect_true(is.na(hc_cmin$swr))
  expect_no_match(attr(hc_cmin, "caption"), "Within-formulation variances", fixed = TRUE)

  # HC Cmin passes on point estimate alone even when 90% CI crosses 80%.
  d2_cmin_pe <- d2_cmin
  scale_pe <- 78 / hc_cmin$ci_lower
  d2_cmin_pe$PPORRES[d2_cmin_pe$treatment == "T"] <-
    d2_cmin_pe$PPORRES[d2_cmin_pe$treatment == "T"] * scale_pe
  hc_pe_pass <- be_assess(d2_cmin_pe, "treatment", "R", "cmin", regulator = "HC")
  abe_pe_fail <- be_assess(d2_cmin_pe, "treatment", "R", "cmin", regulator = "ABE")
  expect_lt(hc_pe_pass$ci_lower, 80)
  expect_gte(hc_pe_pass$gmr_percent, 80)
  expect_true(hc_pe_pass$pass)
  expect_false(abe_pe_fail$pass)

  hc_ctrough <- be_assess(d2_ctrough, "treatment", "R", "ctrough", regulator = "HC")
  expect_identical(hc_ctrough$rule, "PE")
  expect_equal(hc_ctrough$limit_upper, Inf)

  hc_cdisc <- be_assess(d2_cdisc_cmin, "treatment", "R", "CMIN", regulator = "HC")
  expect_identical(hc_cdisc$rule, "PE")

  hc_tmax <- suppressWarnings(
    be_assess(d2_tmax, "treatment", "R", "tmax", regulator = "HC")
  )
  expect_identical(hc_tmax$rule, "ABE")

  expect_warning(
    hc_peak <- be_assess(d2_peak, "treatment", "R", "peak", regulator = "HC"),
    class = "pknca_warning_be_endpoint_unclassified"
  )
  expect_identical(hc_peak$rule, "ABE")

  expect_error(
    be_assess(d2_cmax, "treatment", "R", "cmax", regulator = "HC"),
    regexp = paste(
      "The HC framework requires a replicated reference to widen cmax,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(d2_auc, "treatment", "R", "auclast", regulator = "HC"),
    regexp = paste(
      "The HC framework requires a replicated reference to widen auclast,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(
      d2_all, "treatment", "R", c("cmax", "auclast", "cmin"),
      regulator = "HC"
    ),
    regexp = paste(
      "The HC framework requires a replicated reference to widen cmax, auclast,",
      "which the 2x2x2 design does not provide.",
      "Pass `widen_default = FALSE` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
  expect_error(
    be_assess(
      d2_cmin, "treatment", "R", "cmin",
      regulator = "HC", widen_endpoints = "cmin"
    ),
    regexp = paste(
      "The HC framework requires a replicated reference to widen cmin,",
      "which the 2x2x2 design does not provide.",
      "Omit `widen_endpoints` to assess without widening."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )

  # Parallel design: non-widening endpoints succeed under EMA, GCC, and HC.
  d_par <- generate_be_parallel(
    effect = c(R = 0, T = log(1.05)), sd = c(R = 0.20, T = 0.20)
  )
  d_par_cmin <- d_par
  d_par_cmin$PPTESTCD <- "cmin"
  d_par_cmin$PPORRESU <- "ng/mL"
  ema_par <- be_assess(d_par, "treatment", "R", "auclast", regulator = "EMA")
  gcc_par <- be_assess(d_par, "treatment", "R", "auclast", regulator = "GCC")
  hc_par <- be_assess(d_par_cmin, "treatment", "R", "cmin", regulator = "HC")
  expect_identical(ema_par$model_type, "anova")
  expect_identical(gcc_par$model_type, "anova")
  expect_identical(hc_par$model_type, "anova")
  expect_identical(c(ema_par$rule, gcc_par$rule, hc_par$rule), c("ABE", "ABE", "PE"))

  # Degenerate single-treatment design still errors for non-widening endpoint.
  d_one <- data.frame(
    subject = 1:2, sequence = "R", period = 1L, treatment = "R"
  )
  des_one <- be_design(d_one, "subject", "sequence", "period", "treatment", "R")
  expect_error(
    be_assess(
      d2_auc, "treatment", "R", "auclast",
      regulator = "EMA", design = des_one
    ),
    regexp = paste(
      "The EMA framework requires both a test and reference formulation,",
      "which the other design does not provide."
    ),
    fixed = TRUE,
    class = "pknca_error_be_infeasible_design"
  )
})

test_that("be_compare includes EMA, GCC, and HC on a 2x2 when no endpoint widens", {
  skip_if_no_be_mixed()
  g2 <- generate_be_replicate(16, 20240501, "2x2", cv_wr = 0.25, cv_wt = 0.25)
  d2_auc <- be_replicate_long(g2, "auclast")
  d2_cmax <- be_replicate_long(g2, "cmax")
  d2_cmin <- be_replicate_long(g2, "cmin", units = "ng/mL")
  d2_tmax <- be_replicate_long(g2, "tmax", units = "h")
  d2_both <- rbind(d2_cmax, d2_auc)

  # auclast: EMA and GCC do not widen, so only HC and FDA are skipped.
  warns_auc <- testthat::capture_warnings(
    cmp_auc <- be_compare(d2_auc, "treatment", "R", "auclast")
  )
  expect_identical(unique(cmp_auc$regulator), c("ABE", "EMA", "GCC"))
  expect_length(warns_auc, 2L)
  expect_true(any(grepl("Skipping HC:.*auclast.*widen_default = FALSE", warns_auc)))
  expect_true(any(grepl("Skipping FDA:", warns_auc, fixed = TRUE)))
  expect_equal(
    as.data.frame(cmp_auc[cmp_auc$regulator == "EMA", , drop = FALSE]),
    as.data.frame(be_assess(d2_auc, "treatment", "R", "auclast", regulator = "EMA")),
    ignore_attr = c("row.names", "caption")
  )
  expect_equal(
    as.data.frame(cmp_auc[cmp_auc$regulator == "GCC", , drop = FALSE]),
    as.data.frame(be_assess(d2_auc, "treatment", "R", "auclast", regulator = "GCC")),
    ignore_attr = c("row.names", "caption")
  )

  # cmin: HC uses PE (does not widen), while EMA, GCC, and FDA are skipped.
  warns_cmin <- testthat::capture_warnings(
    cmp_cmin <- be_compare(d2_cmin, "treatment", "R", "cmin")
  )
  expect_identical(unique(cmp_cmin$regulator), c("ABE", "HC"))
  expect_length(warns_cmin, 3L)
  expect_true(any(grepl("Skipping EMA:.*cmin.*widen_default = FALSE", warns_cmin)))
  expect_true(any(grepl("Skipping GCC:.*cmin.*widen_default = FALSE", warns_cmin)))
  expect_true(any(grepl("Skipping FDA:", warns_cmin, fixed = TRUE)))
  hc_row <- cmp_cmin[cmp_cmin$regulator == "HC", , drop = FALSE]
  expect_identical(hc_row$rule, "PE")
  expect_equal(c(hc_row$limit_lower, hc_row$limit_upper), c(80, Inf))

  # cmax + auclast: EMA, HC, and GCC all have a widening endpoint -> only ABE.
  warns_both <- testthat::capture_warnings(
    cmp_both <- be_compare(d2_both, "treatment", "R", c("cmax", "auclast"))
  )
  expect_identical(unique(cmp_both$regulator), "ABE")
  expect_length(warns_both, 4L)

  # With widen_default = FALSE: ABE, EMA, HC, GCC all succeed; only FDA skipped.
  warns_nw <- testthat::capture_warnings(
    cmp_nw <- be_compare(
      d2_both, "treatment", "R", c("cmax", "auclast"),
      widen_default = FALSE
    )
  )
  expect_identical(unique(cmp_nw$regulator), c("ABE", "EMA", "HC", "GCC"))
  expect_length(warns_nw, 1L)
  expect_match(warns_nw, "Skipping FDA:", fixed = TRUE)

  # tmax: none of EMA, HC, GCC widen tmax; only FDA is skipped.
  cmp_tmax <- suppressWarnings(be_compare(d2_tmax, "treatment", "R", "tmax"))
  expect_identical(unique(cmp_tmax$regulator), c("ABE", "EMA", "HC", "GCC"))
})

test_that("a widened endpoint below the switching variability uses ABE", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 2024, "full", cv_wr = 0.12, cv_wt = 0.12, gmr = 1.02), "cmax")
  res <- be_assess(d, "treatment", "R", "cmax", regulator = "EMA", model_type = "anova")
  expect_lt(res$cvwr_percent, 30)
  expect_equal(c(res$limit_lower, res$limit_upper), c(80, 125))
  expect_identical(res$rule, "ABE")
  expect_true(res$pass)
})

test_that("widen_endpoints adds endpoints and widen_default drops the framework's own", {
  skip_if_no_be_mixed()
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  d <- rbind(be_replicate_long(g, "cmax"), be_replicate_long(g, "auclast"))
  endpoints <- c("cmax", "auclast")
  # Both endpoints have the same values, with an interval of 75.6-103.2%, so a
  # widened endpoint passes and an unwidened one fails.
  ema_add <- be_assess(d, "treatment", "R", endpoints, regulator = "EMA", model_type = "anova", widen_endpoints = "auclast")
  expect_identical(stats::setNames(ema_add$rule, ema_add$endpoint), c(cmax = "ABEL", auclast = "ABEL"))
  expect_identical(ema_add$pass, c(TRUE, TRUE))
  expect_match(attr(ema_add, "caption"), "limits of cmax, auclast widen", fixed = TRUE)
  ema_none <- be_assess(d, "treatment", "R", endpoints, regulator = "EMA", model_type = "anova", widen_default = FALSE)
  expect_identical(stats::setNames(ema_none$rule, ema_none$endpoint), c(cmax = "ABE", auclast = "ABE"))
  expect_equal(ema_none$limit_lower, c(80, 80))
  expect_identical(ema_none$pass, c(FALSE, FALSE))
  expect_match(attr(ema_none, "caption"), "cmax, auclast: the confidence interval must lie within", fixed = TRUE)
  ema_only <- be_assess(
    d, "treatment", "R", endpoints, regulator = "EMA", model_type = "anova",
    widen_endpoints = "auclast", widen_default = FALSE
  )
  expect_identical(stats::setNames(ema_only$rule, ema_only$endpoint), c(cmax = "ABE", auclast = "ABEL"))
  expect_identical(ema_only$pass, c(FALSE, TRUE))
  # An empty widen_endpoints adds nothing.
  ema_empty <- be_assess(d, "treatment", "R", endpoints, regulator = "EMA", model_type = "anova", widen_endpoints = character())
  expect_identical(ema_empty$rule, c("ABEL", "ABE"))
  # Health Canada widens both Cmax and AUC by default, drops both with
  # widen_default = FALSE, and keeps Cmin on the one-sided PE rule unless
  # explicitly named in widen_endpoints.
  d_hc <- rbind(d, be_replicate_long(g, "cmin"))
  ep_hc <- c("cmax", "auclast", "cmin")
  hc_def <- be_assess(d_hc, "treatment", "R", ep_hc, regulator = "HC", model_type = "anova")
  expect_identical(stats::setNames(hc_def$rule, hc_def$endpoint), c(cmax = "ABEL", auclast = "ABEL", cmin = "PE"))
  expect_identical(hc_def$pass, c(TRUE, TRUE, TRUE))
  hc_add <- be_assess(d_hc, "treatment", "R", ep_hc, regulator = "HC", model_type = "anova", widen_endpoints = "cmin")
  expect_identical(stats::setNames(hc_add$rule, hc_add$endpoint), c(cmax = "ABEL", auclast = "ABEL", cmin = "ABEL"))
  hc_none <- be_assess(d_hc, "treatment", "R", ep_hc, regulator = "HC", model_type = "anova", widen_default = FALSE)
  expect_identical(stats::setNames(hc_none$rule, hc_none$endpoint), c(cmax = "ABE", auclast = "ABE", cmin = "PE"))
  expect_identical(hc_none$pass, c(FALSE, FALSE, TRUE))
})

test_that("be_compare adds widen_endpoints to each framework's own choice", {
  skip_if_no_be_mixed()
  # A partial AUC (aucint.last) of a modified-release product is judged like AUC,
  # so the EMA and GCC widen it only when it is named.
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  d <- rbind(be_replicate_long(g, "cmax"), be_replicate_long(g, "auclast"), be_replicate_long(g, "aucint.last"))
  endpoints <- c("cmax", "auclast", "aucint.last")
  regulators <- c("EMA", "HC", "GCC", "FDA")
  cmp <- be_compare(d, "treatment", "R", endpoints, regulators = regulators, model_type = "anova", widen_endpoints = "aucint.last")
  expect_identical(
    stats::setNames(cmp$rule, paste(cmp$regulator, cmp$endpoint)),
    c(
      "EMA cmax" = "ABEL", "EMA auclast" = "ABE", "EMA aucint.last" = "ABEL",
      "HC cmax" = "ABEL", "HC auclast" = "ABEL", "HC aucint.last" = "ABEL",
      "GCC cmax" = "ABEL", "GCC auclast" = "ABE", "GCC aucint.last" = "ABEL",
      "FDA cmax" = "RSABE", "FDA auclast" = "RSABE", "FDA aucint.last" = "RSABE"
    )
  )
  # widen_default = FALSE drops each expanding-limits framework's own choice and
  # leaves FDA unchanged.
  cmp_none <- be_compare(d, "treatment", "R", endpoints, regulators = regulators, model_type = "anova", widen_default = FALSE)
  expect_identical(
    stats::setNames(cmp_none$rule, paste(cmp_none$regulator, cmp_none$endpoint)),
    c(
      "EMA cmax" = "ABE", "EMA auclast" = "ABE", "EMA aucint.last" = "ABE",
      "HC cmax" = "ABE", "HC auclast" = "ABE", "HC aucint.last" = "ABE",
      "GCC cmax" = "ABE", "GCC auclast" = "ABE", "GCC aucint.last" = "ABE",
      "FDA cmax" = "RSABE", "FDA auclast" = "RSABE", "FDA aucint.last" = "RSABE"
    )
  )
})

test_that("a factor endpoint column is classified by its label", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"), "cmax")
  ds <- be_dataset(d, "treatment", "R", "cmax")
  ds_ep <- ds$data[ds$data$PPTESTCD == "cmax", ]
  p <- be_extract_param(be_fit_model_single(ds_ep, "anova"), ds_ep, alpha = 0.10)
  p$endpoint <- "cmax"
  p_factor <- p
  p_factor$endpoint <- factor("cmax")
  expect_identical(be_table(p_factor, "EMA")$rule, "ABEL")
  expect_equal(be_table(p_factor, "EMA")$limit_lower, be_table(p, "EMA")$limit_lower)
})

test_that("the widened limits never narrow below 80.00-125.00%", {
  # Just above the 30% switch (CVwR 30.001%), exp(-0.76 * swR) is 80.0024%,
  # fractionally inside 80-125%.
  swr <- sqrt(log(1 + 0.30001^2))
  expect_equal(exp(-0.76 * swr) * 100, 80.0024, tolerance = 1e-6)
  for (rg in c("EMA", "HC", "GCC")) {
    expect_identical(unname(be_expand_limits(swr, rg)), c(80, 125), label = rg)
  }
})

test_that("every registered exposure parameter is judged like Cmax or like AUC", {
  # A new concentration, peak excretion-rate, AUC, average-concentration, or
  # urinary-amount parameter fails here until it is placed in one of the two
  # groups.
  concept <- parameter_classification()$concept
  exposure <- names(concept)[concept %in% c(
    "peak_conc", "min_conc", "trough_conc", "peak_excretion_rate",
    "auc", "average_conc", "excreted_amount", "excreted_fraction"
  )]
  # The standard errors and degrees of freedom of the sparse AUCs are not
  # endpoints.
  exposure <- exposure[!grepl("_(se|df)$", exposure)]
  cmax_like <- .be_cmax_like_params()
  auc_like <- .be_auc_like_params()
  expect_setequal(exposure, c(cmax_like, auc_like))
  expect_true(all(c(cmax_like, auc_like) %in% names(get.interval.cols())))
  expect_length(intersect(cmax_like, auc_like), 0)
  # Rmax (ermax) is the only excretion rate the guidances judge; erint and
  # erlst stay in "excretion_rate" and are neither Cmax-like nor AUC-like.
  expect_identical(names(concept)[concept %in% "peak_excretion_rate"], "ermax")
  expect_true("ermax" %in% cmax_like)
  expect_length(
    intersect(names(concept)[concept %in% "excretion_rate"], c(cmax_like, auc_like)),
    0
  )
})

test_that("derived Cmax-like and AUC-like lists match the expected parameter sets", {
  expected_cmax <- c(
    "cmax", "cmax.dn", "cmin", "cmin.dn", "ctrough", "ctrough.dn", "ermax"
  )
  expected_auc <- c(
    "auclast", "auclast.dn", "aucall", "aucall.dn",
    "aucinf.obs", "aucinf.obs.dn", "aucinf.pred", "aucinf.pred.dn",
    "aucint.last", "aucint.all", "aucint.inf.obs", "aucint.inf.pred",
    "aucint.last.dose", "aucint.all.dose", "aucint.inf.obs.dose",
    "aucint.inf.pred.dose",
    "aucivlast", "aucivall", "aucivinf.obs", "aucivinf.pred",
    "aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred",
    "sparse_auclast",
    "cav", "cav.dn", "cav.last", "cav.last.dn", "cav.int.last", "cav.int.all",
    "cav.int.inf.obs", "cav.int.inf.pred", "cav.all", "cav.iv.last",
    "cav.iv.all", "cav.ivint.last", "cav.ivint.all", "cav.ivint.inf.obs",
    "cav.ivint.inf.pred",
    "ae", "fe"
  )
  cmax_like <- .be_cmax_like_params()
  cmin_like <- .be_like_params("cmin")
  auc_like <- .be_auc_like_params()
  expect_setequal(cmax_like, expected_cmax)
  expect_length(cmax_like, 7L)
  expect_setequal(cmin_like, c("cmin", "cmin.dn", "ctrough", "ctrough.dn"))
  expect_length(cmin_like, 4L)
  expect_setequal(auc_like, expected_auc)
  expect_length(auc_like, 42L)
  expect_false(.be_endpoint_matches_group("cmin", character()))
  expect_false(.be_endpoint_matches_group("peak", "cmin"))
  expect_error(.be_like_params("other"), regexp = "Must be element of set")

  # A newly registered parameter with a mapped concept is picked up from the
  # registry, while a companion output without its own FUN is excluded.
  local_interval_cols()
  add.interval.col(
    "pknca_test_be_cmax_",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test BE Cmax-like",
    desc = "Test BE Cmax-like"
  )
  add.interval.col(
    "pknca_test_be_auc_comp_",
    FUN = NA,
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test BE AUC companion",
    desc = "Test BE AUC companion",
    depends = "auclast"
  )
  expect_true("pknca_test_be_cmax_" %in% .be_cmax_like_params())
  expect_identical(.be_endpoint_like("pknca_test_be_cmax_"), "cmax")
  expect_false("pknca_test_be_auc_comp_" %in% .be_auc_like_params())
  expect_identical(.be_endpoint_like("pknca_test_be_auc_comp_"), "other")
})

test_that("an endpoint is judged by its PKNCA name or its CDISC code", {
  like <- c(
    cmax = "cmax", CMAX = "cmax", CMAXD = "cmax", ctrough = "cmax", CTROUGH = "cmax", cmin = "cmax",
    ermax = "cmax", ERMAX = "cmax",
    auclast = "auc", AUCLST = "auc", AUCIFO = "auc", AUCINT = "auc", cav = "auc", CAVG = "auc",
    ae = "auc", RCAMINT = "auc", fe = "auc",
    tmax = "other", half.life = "other", SPARSEAS = "other",
    ertmax = "other", ertlst = "other", erint = "other", erlst = "other",
    peak = NA_character_
  )
  for (ep in names(like)) {
    expect_identical(.be_endpoint_like(ep), like[[ep]], label = ep)
  }
  # No CDISC code names parameters from both groups.
  cmax_like <- .be_cmax_like_params()
  auc_like <- .be_auc_like_params()
  codes <- expect_registry_members(
    unique(suppressMessages(pknca_cdisc_codes())$pptestcd_cdisc),
    required = c("CMAX", "AUCLST")
  )
  for (code in codes) {
    params <- .be_endpoint_parameters(code)
    expect_false(
      any(params %in% cmax_like) && any(params %in% auc_like),
      label = code
    )
  }
})

test_that("CDISC-coded, steady-state, and urinary endpoints follow the Cmax and AUC rules", {
  skip_if_no_be_mixed()
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  endpoints <- c("CMAX", "AUCLST", "ctrough", "ermax", "ae")
  d <- do.call(rbind, lapply(endpoints, be_replicate_long, d = g))
  expected <- list(
    EMA = c(CMAX = "ABEL", AUCLST = "ABE", ctrough = "ABEL", ermax = "ABEL", ae = "ABE"),
    GCC = c(CMAX = "ABEL", AUCLST = "ABE", ctrough = "ABEL", ermax = "ABEL", ae = "ABE"),
    HC = c(CMAX = "ABEL", AUCLST = "ABEL", ctrough = "PE", ermax = "ABEL", ae = "ABEL")
  )
  for (rg in names(expected)) {
    res <- expect_no_warning(be_assess(d, "treatment", "R", endpoints, regulator = rg, model_type = "anova"))
    expect_identical(stats::setNames(res$rule, res$endpoint), expected[[rg]], label = rg)
  }
})

test_that("widen_endpoints and widen_default are checked against the endpoints and the framework", {
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"), "cmax")
  expect_error(
    be_assess(d, "treatment", "R", "cmax", regulator = "EMA", widen_endpoints = "ctrough"),
    class = "pknca_error_be_widen_endpoints_unknown"
  )
  expect_error(
    be_assess(d, "treatment", "R", "cmax", regulator = "FDA", widen_endpoints = "cmax"),
    class = "pknca_error_be_widen_endpoints_not_abel"
  )
  expect_error(
    be_assess(d, "treatment", "R", "cmax", regulator = "FDA", widen_default = FALSE),
    class = "pknca_error_be_widen_endpoints_not_abel"
  )
  # Arguments that change nothing are accepted for any framework.
  skip_if_no_be_mixed()
  expect_identical(
    be_assess(d, "treatment", "R", "cmax", regulator = "FDA", widen_endpoints = character())$rule,
    "RSABE"
  )
  expect_error(
    be_assess(d, "treatment", "R", "cmax", regulator = "EMA", widen_endpoints = NA_character_),
    regexp = "widen_endpoints"
  )
  expect_error(
    be_assess(d, "treatment", "R", "cmax", regulator = "EMA", widen_default = NA),
    regexp = "widen_default"
  )
  # be_compare checks the endpoints once and passes widen_endpoints only to the
  # expanding-limits frameworks, so FDA is assessed rather than skipped.
  expect_error(
    be_compare(d, "treatment", "R", "cmax", regulators = c("EMA", "FDA"), widen_endpoints = "ctrough"),
    class = "pknca_error_be_widen_endpoints_unknown"
  )
  cmp <- be_compare(d, "treatment", "R", "cmax", regulators = c("EMA", "FDA"), widen_endpoints = "cmax")
  expect_identical(cmp$regulator, c("EMA", "FDA"))
  expect_identical(cmp$rule, c("ABEL", "RSABE"))
})

test_that("an endpoint that is not a PKNCA parameter keeps 80.00-125.00% with a warning", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"), "peak")
  expect_warning(
    res <- be_assess(d, "treatment", "R", "peak", regulator = "EMA", model_type = "anova"),
    class = "pknca_warning_be_endpoint_unclassified"
  )
  expect_identical(res$rule, "ABE")
  expect_equal(c(res$limit_lower, res$limit_upper), c(80, 125))
  # Naming it widens it without a warning.
  expect_no_warning(
    res_w <- be_assess(d, "treatment", "R", "peak", regulator = "EMA", model_type = "anova", widen_endpoints = "peak")
  )
  expect_identical(res_w$rule, "ABEL")
  # Frameworks that do not widen, and the EMA without its own choice, need no
  # classification; Health Canada's point-estimate rule still could apply.
  expect_no_warning(be_assess(d, "treatment", "R", "peak", regulator = "ABE", model_type = "anova"))
  expect_no_warning(be_assess(d, "treatment", "R", "peak", regulator = "EMA", model_type = "anova", widen_default = FALSE))
  expect_warning(
    be_assess(be_replicate_long(generate_be_replicate(24, 20240501, "full"), "peak"), "treatment", "R", "peak",
              regulator = "HC", model_type = "anova", widen_default = FALSE),
    class = "pknca_warning_be_endpoint_unclassified"
  )
})

test_that("the caption names each endpoint's rule and the source guidance", {
  skip_if_no_be_mixed()
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  d <- rbind(be_replicate_long(g, "cmax"), be_replicate_long(g, "auclast"))
  for (rg in c("ABE", "EMA", "HC", "GCC", "FDA", "NTID", "HVNTID")) {
    res <- be_assess(d, "treatment", "R", c("cmax", "auclast"), regulator = rg)
    expect_match(attr(res, "caption"), paste0("Source: ", be_regulator(rg)$reference, "."), fixed = TRUE)
  }
  hc <- be_assess(
    rbind(d, be_replicate_long(g, "cmin")), "treatment", "R",
    c("cmax", "auclast", "cmin"), regulator = "HC", model_type = "anova"
  )
  expect_match(attr(hc, "caption"), "limits of cmax, auclast widen", fixed = TRUE)
  expect_match(attr(hc, "caption"), "when swR exceeds 0.294", fixed = TRUE)
  expect_match(attr(hc, "caption"), "cmin: the point estimate alone must be at least 80.0% (no upper limit).", fixed = TRUE)
  expect_match(
    attr(hc, "caption"),
    "Within-formulation variances (swR, swT) are estimated by ANOVA on each formulation's replicates.",
    fixed = TRUE
  )
  # When no endpoint widens on a replicated design, swR is still in the results
  # so EMA, GCC, and HC keep the within-formulation variance sentence.
  d_auc <- be_replicate_long(g, "auclast")
  for (rg in c("EMA", "GCC")) {
    res_auc <- be_assess(
      d_auc, "treatment", "R", "auclast",
      regulator = rg, model_type = "anova"
    )
    expect_match(
      attr(res_auc, "caption"),
      "Within-formulation variances (swR, swT) are estimated by ANOVA on each formulation's replicates.",
      fixed = TRUE, label = paste(rg, "auclast")
    )
    res_nowiden <- be_assess(
      d, "treatment", "R", c("cmax", "auclast"),
      regulator = rg, model_type = "anova", widen_default = FALSE
    )
    expect_match(
      attr(res_nowiden, "caption"),
      "Within-formulation variances (swR, swT) are estimated by ANOVA on each formulation's replicates.",
      fixed = TRUE, label = paste(rg, "widen_default = FALSE")
    )
  }
  hc_nowiden_rep <- be_assess(
    rbind(d, be_replicate_long(g, "cmin")), "treatment", "R",
    c("cmax", "auclast", "cmin"),
    regulator = "HC", model_type = "anova", widen_default = FALSE
  )
  expect_true(all(is.finite(hc_nowiden_rep$swr)))
  expect_match(
    attr(hc_nowiden_rep, "caption"),
    "Within-formulation variances (swR, swT) are estimated by ANOVA on each formulation's replicates.",
    fixed = TRUE
  )
  # On a non-replicated design with widen_default = FALSE, swR is NA and the
  # within-formulation variance sentence is omitted.
  g2 <- generate_be_replicate(16, 20240501, "2x2", cv_wr = 0.25, cv_wt = 0.25)
  d2 <- rbind(be_replicate_long(g2, "cmax"), be_replicate_long(g2, "auclast"))
  for (rg in c("EMA", "GCC", "HC")) {
    res_2x2 <- be_assess(
      d2, "treatment", "R", c("cmax", "auclast"),
      regulator = rg, model_type = "anova", widen_default = FALSE
    )
    expect_true(all(is.na(res_2x2$swr)), label = rg)
    expect_no_match(
      attr(res_2x2, "caption"),
      "Within-formulation variances",
      fixed = TRUE, label = rg
    )
  }
  desc <- be_assess(d, "treatment", "R", c("cmax", "auclast"), regulator = "descriptive", model_type = "anova")
  expect_no_match(attr(desc, "caption"), "Source:", fixed = TRUE)
  expect_false("rule" %in% names(desc))
})

test_that("print.be_regulator shows the endpoint rules and the source", {
  out <- capture.output(print(be_regulator("HC")))
  expect_true(any(grepl("swR switch:         0.294", out, fixed = TRUE)))
  expect_true(any(grepl("swR cap:            0.534", out, fixed = TRUE)))
  expect_true(any(grepl("Limit cap:          66.7-150.0%", out, fixed = TRUE)))
  widen_line <- grep("^  Widened endpoints:", out, value = TRUE)
  expect_length(widen_line, 1L)
  expect_match(widen_line, "Cmax", fixed = TRUE)
  expect_match(widen_line, "AUC", fixed = TRUE)
  expect_true(any(grepl("Point estimate only: Cmin and Ctrough", out, fixed = TRUE)))
  expect_identical(
    grep("^  PE constraint:", out, value = TRUE),
    "  PE constraint:      80.00-125.00% (does not apply to Cmin and Ctrough)"
  )
  expect_true(any(grepl(paste0("Reference:          ", be_regulator("HC")$reference), out, fixed = TRUE)))
  for (rg in c("ABE", "EMA", "GCC", "FDA", "NTID", "HVNTID")) {
    out_other <- capture.output(print(be_regulator(rg)))
    expect_identical(
      grep("^  PE constraint:", out_other, value = TRUE),
      "  PE constraint:      80.00-125.00%",
      label = rg
    )
  }
  out_desc <- capture.output(print(be_regulator("descriptive")))
  expect_identical(
    grep("^  PE constraint:", out_desc, value = TRUE),
    "  PE constraint:      none"
  )
  expect_false(any(grepl("Reference:", out_desc, fixed = TRUE)))
})

# be_assess: FDA reference-scaled family (no oracle dependency) ---------------

test_that("be_assess (FDA RSABE) computes the linearized criterion", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40))
  res <- be_assess(d, "treatment", "R", "auclast", regulator = "FDA")
  # Linearized Howe/Hyslop bound on the intra-subject contrasts; the expected
  # values come from a literal transcription of the FDA progesterone guidance
  # SAS code, computed separately from PKNCA.
  expect_equal(res$gmr_percent, 88.3595729, tolerance = 1e-8)
  expect_equal(c(res$ci_lower, res$ci_upper), c(73.7959174, 105.797372), tolerance = 1e-8)
  expect_equal(res$swr, 0.485616493, tolerance = 1e-8)
  expect_equal(res$criterion, -0.0735236679, tolerance = 1e-8)
  expect_identical(res$rule, "RSABE")
  expect_true(is.na(res$limit_lower))
  expect_true(res$pass)
})

test_that("be_assess (FDA RSABE) uses the FDA within-subject variance for a partial replicate", {
  skip_if_no_be_mixed()
  dp <- be_replicate_long(generate_be_replicate(24, 20240501, "partial", cv_wr = 0.45, cv_wt = 0.40))
  res <- be_assess(dp, "treatment", "R", "auclast", regulator = "FDA")
  # From the SAS transcription of the FDA progesterone guidance.
  expect_equal(res$swr, 0.565267363, tolerance = 1e-8)
  expect_equal(res$cvwr_percent, 100 * sqrt(exp(0.565267363^2) - 1), tolerance = 1e-8)
  expect_equal(c(res$ci_lower, res$ci_upper), c(80.8048204, 114.610061), tolerance = 1e-8)
  expect_equal(res$criterion, -0.157507556, tolerance = 1e-8)
  # The expanding-limits frameworks keep the EMA ANOVA estimator.
  ema <- be_assess(dp, "treatment", "R", "auclast", regulator = "EMA", model_type = "anova")
  expect_equal(ema$swr, 0.576194165, tolerance = 1e-8)
})

test_that("be_assess (FDA RSABE) falls back to unscaled ABE when swR < 0.294", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 2024, "full", cv_wr = 0.12, cv_wt = 0.12, gmr = 1.02))
  res <- be_assess(d, "treatment", "R", "auclast", regulator = "FDA")
  # Below the switch the criterion is not used and the conventional limits apply.
  expect_true(is.na(res$criterion))
  expect_equal(c(res$limit_lower, res$limit_upper), c(80, 125))
  expect_identical(res$rule, "ABE")
  expect_true(res$pass)
})

test_that("be_assess (NTID) enforces all three gates", {
  skip_if_no_be_mixed()
  # High variability: scaled bound and ratio pass, but the conventional CI dips
  # below 80% so NTID fails.
  d_hi <- be_replicate_long(generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40))
  ntid_hi <- be_assess(d_hi, "treatment", "R", "auclast", regulator = "NTID")
  expect_identical(ntid_hi$rule, "NTID")
  # From the warfarin guidance SAS code with Delta = 1/0.9 (the guidance prints
  # it rounded as 1.11111), computed separately from PKNCA.
  expect_equal(ntid_hi$criterion, -0.130132422, tolerance = 1e-8)
  expect_false(ntid_hi$pass)

  # Low variability with a tight CI: all three gates pass.
  d_lo <- be_replicate_long(generate_be_replicate(24, 2024, "full", cv_wr = 0.12, cv_wt = 0.12, gmr = 1.02))
  ntid_lo <- be_assess(d_lo, "treatment", "R", "auclast", regulator = "NTID")
  expect_true(ntid_lo$pass)
})

test_that("be_assess (HVNTID) is unscaled: conventional CI plus the ratio bound", {
  skip_if_no_be_mixed()
  # HVNTID has no reference-scaled bound (criterion is NA); it needs the
  # conventional 90% CI within 80-125% and swT/swR upper bound <= 2.5.
  d_hi <- be_replicate_long(generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40))
  hv_hi <- be_assess(d_hi, "treatment", "R", "auclast", regulator = "HVNTID")
  expect_identical(hv_hi$rule, "HVNTID")
  expect_true(is.na(hv_hi$criterion))
  expect_false(hv_hi$pass) # conventional CI dips below 80%
  d_lo <- be_replicate_long(generate_be_replicate(24, 2024, "full", cv_wr = 0.12, cv_wt = 0.12, gmr = 1.02))
  expect_true(be_assess(d_lo, "treatment", "R", "auclast", regulator = "HVNTID")$pass)
})

test_that("be_assess errors when the design cannot support the framework", {
  dp <- be_replicate_long(generate_be_replicate(30, 505, "partial", cv_wr = 0.40))
  expect_error(
    be_assess(dp, "treatment", "R", "auclast", regulator = "NTID"),
    "fully replicated"
  )
  # But RSABE and ABEL only need a replicated reference and still work.
  skip_if_no_be_mixed()
  expect_true(is.finite(be_assess(dp, "treatment", "R", "auclast", regulator = "FDA")$criterion))
})

test_that("be_assess warns about and skips missing endpoints", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  expect_warning(
    res <- be_assess(d, "treatment", "R", c("auclast", "cmax"), regulator = "FDA"),
    "not found and skipped: cmax"
  )
  expect_equal(res$endpoint, "auclast")
  expect_error(
    be_assess(d, "treatment", "R", "cmax", regulator = "FDA"),
    "None of the requested endpoints"
  )
})

test_that("be_assess (EMA) fails a widened endpoint on the point-estimate constraint", {
  skip_if_no_be_mixed()
  # The geometric mean ratio is above 125% while its confidence interval lies
  # within the (capped) widened limits, so only the point-estimate constraint
  # fails the decision.
  d <- be_replicate_long(generate_be_replicate(64, 2, "full", cv_wr = 0.55, cv_wt = 0.05, gmr = 1.29), "cmax")
  res <- be_assess(d, "treatment", "R", "cmax", regulator = "EMA", model_type = "anova")
  expect_equal(res$gmr_percent, 129.6211, tolerance = 1e-6)
  expect_equal(c(res$ci_lower, res$ci_upper), c(120.1078, 139.8879), tolerance = 1e-6)
  expect_equal(c(res$limit_lower, res$limit_upper), c(69.83678, 143.19102), tolerance = 1e-6)
  expect_identical(res$rule, "ABEL")
  expect_false(res$pass)
})

# be_assess: method B (mixed model) requires the modeling packages ------------

test_that("be_assess method B (mixed model) matches method A on a balanced design", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40))
  a <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA", model_type = "anova")
  b <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA", model_type = "lmer")
  expect_equal(b$gmr_percent, a$gmr_percent, tolerance = 1e-6)
  expect_equal(b$ci_lower, a$ci_lower, tolerance = 1e-6)
  expect_equal(b$ci_upper, a$ci_upper, tolerance = 1e-6)
})

# be_compare ----------------------------------------------------------------

test_that("be_compare assesses one dataset under several frameworks", {
  skip_if_no_be_mixed()
  g <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  d <- rbind(be_replicate_long(g, "cmax"), be_replicate_long(g, "auclast"))
  cmp <- be_compare(
    d, "treatment", "R", c("cmax", "auclast"),
    regulators = c("EMA", "HC", "GCC", "FDA", "NTID", "HVNTID"), model_type = "anova"
  )
  expect_s3_class(cmp, "be_compare")
  expect_setequal(unique(cmp$regulator), c("EMA", "HC", "GCC", "FDA", "NTID", "HVNTID"))
  # The same values for both endpoints, so only the rules differ.  The 90% CI
  # (75.6-103.2%) dips below 80%: widened Cmax passes for EMA, HC, and GCC and
  # widened AUC passes for HC, and FDA passes by reference scaling.  The
  # unwidened AUC of EMA and GCC fails, as do NTID and HVNTID.
  passes <- stats::setNames(cmp$pass, paste(cmp$regulator, cmp$endpoint))
  rules <- stats::setNames(cmp$rule, paste(cmp$regulator, cmp$endpoint))
  expect_identical(
    rules[c("EMA cmax", "EMA auclast", "HC cmax", "HC auclast", "GCC cmax", "GCC auclast")],
    c("EMA cmax" = "ABEL", "EMA auclast" = "ABE", "HC cmax" = "ABEL", "HC auclast" = "ABEL",
      "GCC cmax" = "ABEL", "GCC auclast" = "ABE")
  )
  expect_true(all(passes[c("EMA cmax", "HC cmax", "HC auclast", "GCC cmax", "FDA cmax", "FDA auclast")]))
  expect_false(any(passes[c("EMA auclast", "GCC auclast", "NTID cmax", "NTID auclast", "HVNTID cmax", "HVNTID auclast")]))

  grid <- summary(cmp)
  expect_s3_class(grid, "summary_be_compare")
  expect_true("FDA" %in% names(grid))
})

test_that("be_compare skips frameworks the design cannot support", {
  skip_if_no_be_mixed()
  dp <- be_replicate_long(generate_be_replicate(30, 505, "partial", cv_wr = 0.40))
  expect_warning(
    cmp <- be_compare(dp, "treatment", "R", "auclast", regulators = c("EMA", "FDA", "NTID"), model_type = "anova"),
    "Skipping NTID"
  )
  expect_setequal(unique(cmp$regulator), c("EMA", "FDA"))
})

# S3 methods and the full PKNCAresults pipeline ------------------------------

test_that("be_assess S3 methods print and summarize without error", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  res <- be_assess(d, "treatment", "R", "auclast", regulator = "FDA")
  expect_output(print(res), "Bioequivalence assessment: FDA")
  expect_s3_class(as.data.frame(res), "data.frame")
  expect_false(inherits(as.data.frame(res), "be_assess"))
  expect_output(print(summary(res)), "pass = bioequivalent")
  expect_output(print(be_regulator("EMA")), "regulator: EMA")
  expect_output(print(be_design(generate_be_replicate(12, 1, "full"), "subject", "sequence", "period", "treatment", "R")), "full_replicate")
  expect_output(print(be_within_var(generate_be_replicate(8, 1, "full"), "PK", "subject", "period", "treatment", "R")), "Within-subject")
})

test_that("be_assess runs end-to-end from a PKNCAresults object", {
  skip_if_no_be_mixed()
  d <- generate_be_replicate(12, 20240501, "full", cv_wr = 0.30, cv_wt = 0.28)
  # Build minimal concentration data: one observation per subject/period is not
  # enough for NCA, so expand each row into a short profile.
  conc <- do.call(rbind, lapply(seq_len(nrow(d)), function(i) {
    times <- c(0, 1, 2, 4, 8)
    cmax <- d$PK[i] / 10
    data.frame(
      subject = d$subject[i], sequence = d$sequence[i], period = d$period[i],
      treatment = d$treatment[i], time = times,
      conc = c(0, cmax, cmax * 0.8, cmax * 0.5, cmax * 0.2)
    )
  }))
  dose <- conc[conc$time == 0, c("subject", "sequence", "period", "treatment")]
  dose$dose <- 100
  dose$time <- 0
  o_conc <- PKNCAconc(conc, conc ~ time | sequence + period + treatment + subject,
                      concu = "ng/mL", timeu = "h", amountu = "mg")
  o_dose <- PKNCAdose(dose, dose ~ time | sequence + period + treatment + subject)
  o_res <- suppressWarnings(suppressMessages(
    pk.nca(PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)))
  ))
  res <- suppressMessages(be_assess(o_res, "treatment", "R", c("cmax", "auclast"), regulator = "EMA"))
  expect_setequal(res$endpoint, c("cmax", "auclast"))
  expect_true(all(is.finite(res$gmr_percent)))
  expect_true(all(res$ci_lower < res$ci_upper))
})

# Pipeline stage functions ---------------------------------------------------

test_that("be_fit_model_single dispatches and bundles within-variances", {
  skip_if_not_installed("lme4")
  skip_if_not_installed("lmerTest")
  ds <- be_dataset(be_replicate_long(generate_be_replicate(24, 20240501, "full")),
                   "treatment", "R", "auclast")
  ds_ep <- ds$data[ds$data$PPTESTCD == "auclast", ]
  for (mt in c("lmer", "anova")) {
    fit <- be_fit_model_single(ds_ep, mt, scaling = TRUE)
    expect_s3_class(fit, "be_fit")
    expect_identical(fit$model_type, mt)
    expect_equal(fit$ref_var$sw, 0.485616493, tolerance = 1e-7) # ANOVA swR, shared
  }
})

test_that("be_extract_param returns both the model and ISC point estimates", {
  skip_if_no_be_mixed()
  ds <- be_dataset(be_replicate_long(generate_be_replicate(24, 20240501, "full")),
                   "treatment", "R", "auclast")
  ds_ep <- ds$data[ds$data$PPTESTCD == "auclast", ]
  p <- be_extract_param(be_fit_model_single(ds_ep, "lmer"), ds_ep, alpha = 0.10)
  # lmer model contrast == replicateBE method.A on the balanced design
  expect_equal(p$model_gmr_percent, 88.359573, tolerance = 1e-5)
  expect_equal(c(p$model_ci_lower, p$model_ci_upper), c(75.617477, 103.248804), tolerance = 1e-4)
  # The ISC estimate used by the FDA family: the same ratio as the model on this
  # balanced, complete design, with a wider interval on n - m degrees of freedom.
  expect_equal(p$isc_gmr_percent, 88.3595729, tolerance = 1e-8)
  expect_equal(c(p$isc_ci_lower, p$isc_ci_upper), c(73.7959174, 105.797372), tolerance = 1e-8)
  expect_equal(p$isc_df, 22)
  expect_equal(p$swr, 0.485616493, tolerance = 1e-7)
})

test_that("be_table applies the regulator decision to extracted parameters", {
  skip_if_no_be_mixed()
  ds <- be_dataset(be_replicate_long(generate_be_replicate(24, 20240501, "full"), "cmax"),
                   "treatment", "R", "cmax")
  ds_ep <- ds$data[ds$data$PPTESTCD == "cmax", ]
  p <- be_extract_param(be_fit_model_single(ds_ep, "lmer"), ds_ep, alpha = 0.10)
  p$endpoint <- "cmax"
  tab <- be_table(p, "EMA", design = "full_replicate", model_type = "lmer")
  expect_equal(c(tab$limit_lower, tab$limit_upper), c(69.83678, 143.19102), tolerance = 1e-4)
  expect_true(tab$pass)
  expect_identical(tab$regulator, "EMA")
  # The same values as an AUC keep 80.00-125.00% under the EMA.
  p$endpoint <- "auclast"
  tab_auc <- be_table(p, "EMA", design = "full_replicate", model_type = "lmer")
  expect_equal(c(tab_auc$limit_lower, tab_auc$limit_upper), c(80, 125))
  expect_identical(tab_auc$rule, "ABE")
  expect_false(tab_auc$pass)
})

test_that("model_type lmer and anova give the same GMR on a balanced design", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  lmer_res <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA", model_type = "lmer")
  anova_res <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA", model_type = "anova")
  expect_equal(lmer_res$gmr_percent, anova_res$gmr_percent, tolerance = 1e-6)
  expect_equal(lmer_res$ci_lower, anova_res$ci_lower, tolerance = 1e-6)
})

# Design-steered model selection, geometric means, and units ------------------

test_that("be_design recommends the model from the design's repeated measures", {
  # A parallel study has one measurement per subject -> fixed-effects ANOVA.
  par <- be_design(
    data.frame(
      subject = 1:8, sequence = rep(c("R", "T"), each = 4),
      period = 1L, treatment = rep(c("R", "T"), each = 4)
    ),
    "subject", "sequence", "period", "treatment", "R"
  )
  expect_identical(par$design, "parallel")
  expect_identical(par$recommended_model_type, "anova")
  # Crossover and replicate designs have repeated measures -> mixed model (lmer).
  full <- be_design(generate_be_replicate(24, 1, "full"), "subject", "sequence", "period", "treatment", "R")
  conv <- be_design(generate_be_replicate(16, 3, "2x2"), "subject", "sequence", "period", "treatment", "R")
  expect_identical(full$recommended_model_type, "lmer")
  expect_identical(conv$design, "2x2x2")
  expect_identical(conv$recommended_model_type, "lmer")
})

test_that("be_assess auto-selects lmer for repeated measures and isc for the FDA family", {
  skip_if_no_be_mixed()
  full <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  conv <- be_replicate_long(generate_be_replicate(16, 9, "2x2", cv_wr = 0.3, cv_wt = 0.3))
  # both the replicate and the 2x2 crossover have repeated measures -> lmer
  expect_identical(be_assess(full, "treatment", "R", "auclast", regulator = "ABE")$model_type, "lmer")
  expect_identical(be_assess(conv, "treatment", "R", "auclast", regulator = "ABE")$model_type, "lmer")
  # FDA always uses the intra-subject-contrast (isc) path regardless of design
  expect_identical(be_assess(full, "treatment", "R", "auclast", regulator = "FDA")$model_type, "isc")
})

test_that("model_type nlme requires a fully replicated design", {
  dp <- be_replicate_long(generate_be_replicate(30, 505, "partial", cv_wr = 0.40))
  expect_error(
    be_assess(dp, "treatment", "R", "auclast", regulator = "FDA", model_type = "nlme"),
    "fully replicated"
  )
})

test_that("be_assess reports geometric means with measurement-scale 90% CIs", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  res <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA")
  for (col in c("gm_reference", "gm_reference_lower", "gm_reference_upper",
                "gm_test", "gm_test_lower", "gm_test_upper")) {
    expect_true(col %in% names(res))
  }
  expect_true(res$gm_reference_lower < res$gm_reference && res$gm_reference < res$gm_reference_upper)
  expect_true(res$gm_test_lower < res$gm_test && res$gm_test < res$gm_test_upper)
  # the geometric mean ratio equals gm_test / gm_reference
  expect_equal(res$gmr_percent, res$gm_test / res$gm_reference * 100, tolerance = 1e-6)
})

test_that("be_assess keeps the units column as NA with a warning when units are absent", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  d$PPORRESU <- NULL # remove the units column

  # be_dataset(), be_fit_model_single(), be_extract_param(), and be_table()
  # keep a consistent NA_character_ units representation throughout the pipeline
  ds <- be_dataset(d, "treatment", "R", "auclast")
  expect_true(".units" %in% names(ds$data))
  expect_identical(ds$columns$units, NA_character_)
  expect_true(is.character(ds$data$.units) && all(is.na(ds$data$.units)))
  fit <- be_fit_model_single(ds$data, "anova", scaling = FALSE)
  expect_identical(attr(fit, "units"), NA_character_)
  p <- be_extract_param(fit, ds$data)
  expect_true("units" %in% names(p))
  expect_identical(p$units, NA_character_)
  # A fit without the attribute, or with conflicting units, is checked the
  # same way as the data
  fit_no_attr <- fit
  attr(fit_no_attr, "units") <- NULL
  expect_identical(be_extract_param(fit_no_attr, ds$data)$units, NA_character_)
  fit_two <- fit
  attr(fit_two, "units") <- c("mg/L", "ng/mL")
  expect_error(
    be_extract_param(fit_two, ds$data),
    class = "pknca_error_be_units_mixed"
  )
  p$endpoint <- "auclast"
  tab_na <- be_table(p, "ABE", design = "full_replicate", model_type = "anova")
  expect_true("units" %in% names(tab_na))
  expect_identical(tab_na$units, NA_character_)
  p_logical_na <- p
  p_logical_na$units <- NA
  expect_identical(be_table(p_logical_na, "ABE")$units, NA_character_)
  p_no_units <- p[, setdiff(names(p), "units"), drop = FALSE]
  expect_identical(be_table(p_no_units, "ABE")$units, NA_character_)

  # be_assess(), be_fit_models(), and be_compare() keep units = NA_character_
  # and emit pknca_warning_be_units_missing without claiming omission
  w <- expect_warning(
    res <- be_assess(d, "treatment", "R", "auclast", regulator = "EMA"),
    class = "pknca_warning_be_units_missing"
  )
  expect_no_match(conditionMessage(w), "omitting", ignore.case = TRUE)
  expect_true("units" %in% names(res))
  expect_identical(res$units, NA_character_)
  expect_true(all(is.na(res$units)))

  expect_warning(
    fm <- be_fit_models(d, "treatment", "R", "auclast", regulator = "EMA"),
    class = "pknca_warning_be_units_missing"
  )
  expect_true("units" %in% names(fm))
  expect_identical(fm$units, NA_character_)

  expect_warning(
    cmp <- be_compare(
      d, "treatment", "R", "auclast", regulators = c("ABE", "EMA", "descriptive")
    ),
    class = "pknca_warning_be_units_missing"
  )
  expect_true("units" %in% names(cmp))
  expect_true(is.character(cmp$units) && all(is.na(cmp$units)))
  expect_identical(nrow(cmp), 3L)

  # Formatting and printing work cleanly with NA units
  fmt <- format(res)
  expect_identical(fmt$units, NA_character_)
  expect_true(is.numeric(fmt$gm_reference))
  out_assess <- capture.output(print(res))
  expect_true(any(grepl("auclast", out_assess, fixed = TRUE)))
  expect_true(any(grepl("units", out_assess, fixed = TRUE)))
  expect_true(any(grepl("<NA>", out_assess, fixed = TRUE)))
  out_sum <- capture.output(print(summary(res)))
  expect_true(any(grepl("auclast", out_sum, fixed = TRUE)))
  out_cmp <- capture.output(print(cmp))
  expect_true(any(grepl("EMA", out_cmp, fixed = TRUE)))
  out_cmp_sum <- capture.output(print(summary(cmp)))
  expect_true(any(grepl("auclast:T", out_cmp_sum, fixed = TRUE)))

  # Mixed presence across endpoints: one with units and one all-NA keeps both
  # without signaling pknca_warning_be_units_missing
  base <- generate_be_replicate(24, 20240501, "full")
  d_one <- rbind(
    be_replicate_long(base, "cmax", units = "ng/mL"),
    be_replicate_long(base, "auclast", units = NA_character_)
  )
  res_one <- expect_no_warning(
    be_assess(d_one, "treatment", "R", c("cmax", "auclast"), regulator = "ABE")
  )
  expect_identical(res_one$units, c("ng/mL", NA_character_))
})

test_that("units flow from a data.frame via the PPORRESU/PPSTRESU column", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"), units = "ng/mL")
  expect_identical(
    be_assess(d, "treatment", "R", "auclast", regulator = "EMA")$units, "ng/mL"
  )
  # PPSTRES takes precedence over PPORRES, and so does its PPSTRESU column
  d$PPSTRES <- d$PPORRES
  d$PPSTRESU <- "ug/mL"
  expect_identical(
    be_assess(d, "treatment", "R", "auclast", regulator = "EMA")$units, "ug/mL"
  )
})

test_that("be_assess output is sorted by endpoint (requested) then reference-first test", {
  skip_if_no_be_mixed()
  base <- generate_be_replicate(24, 20240501, "full")
  d <- rbind(be_replicate_long(base, "cmax"), be_replicate_long(base, "auclast"))
  res <- be_assess(d, "treatment", "R", c("cmax", "auclast"), regulator = "EMA")
  expect_identical(res$endpoint, c("cmax", "auclast"))
  # per-endpoint units differ
  expect_identical(res$units, c("ng/mL", "h*ng/mL"))
})

test_that("be_assess attaches a methods caption", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  ema <- suppressWarnings(be_assess(d, "treatment", "R", "auclast", regulator = "EMA"))
  expect_match(attr(ema, "caption"), "least-squares means")
  expect_match(attr(ema, "caption"), "mixed-effects model")
  fda <- suppressWarnings(be_assess(d, "treatment", "R", "auclast", regulator = "FDA"))
  expect_match(attr(fda, "caption"), "intra-subject contrasts")
  expect_match(attr(fda, "caption"), "Howe/Hyslop")
})

test_that("be_compare emits the units-missing warning only once", {
  skip_if_no_be_mixed()
  d <- be_replicate_long(generate_be_replicate(24, 20240501, "full"))
  d$PPORRESU <- NULL # unit-less
  # In testthat edition 3, expect_warning() consumes one match and lets any
  # second warning of that class reach the outer expect_no_warning().
  expect_no_warning(
    expect_warning(
      be_compare(
        d, "treatment", "R", "auclast",
        regulators = c("EMA", "HC", "GCC", "FDA")
      ),
      class = "pknca_warning_be_units_missing"
    ),
    class = "pknca_warning_be_units_missing"
  )
})

# Friendlier defaults and the non-log-normal guard ---------------------------

test_that("be_assess defaults to ABE so a simple 2x2 works out of the box", {
  skip_if_no_be_mixed()
  expect_identical(formals(be_assess.default)$regulator, "ABE")
  d <- be_replicate_long(generate_be_replicate(16, 9, "2x2", cv_wr = 0.3, cv_wt = 0.3))
  res <- be_assess(d, "treatment", "R", "auclast") # no regulator argument
  expect_identical(res$regulator, "ABE")
})

test_that("be_compare includes non-widening frameworks so a 2x2 degrades gracefully", {
  skip_if_no_be_mixed()
  g <- generate_be_replicate(16, 9, "2x2", cv_wr = 0.3, cv_wt = 0.3)
  d_auc <- be_replicate_long(g, "auclast")
  cmp_auc <- suppressWarnings(be_compare(d_auc, "treatment", "R", "auclast"))
  expect_identical(unique(cmp_auc$regulator), c("ABE", "EMA", "GCC"))
  d_cmax <- be_replicate_long(g, "cmax")
  cmp_cmax <- suppressWarnings(be_compare(d_cmax, "treatment", "R", "cmax"))
  expect_identical(unique(cmp_cmax$regulator), "ABE")
})

test_that("be_dataset warns for non-log-normal endpoints (e.g. Tmax)", {
  d <- be_replicate_long(generate_be_replicate(16, 9, "2x2"), "tmax")
  expect_warning(
    be_dataset(d, "treatment", "R", "tmax"),
    "not log-normal"
  )
})

test_that("the be_assess object keeps the classes of its table", {
  tbl <- tibble::tibble(endpoint = "auclast", regulator = "ABE", model_type = "anova", design = "2x2")
  result <- .be_assess_object(tbl, alpha = 0.1)
  expect_equal(class(result), c("be_assess", class(tbl)))
  expect_equal(attr(result, "alpha"), 0.1)
  expect_equal(attr(result, "regulator"), "ABE")
})

# Degrees of freedom and finite estimates ------------------------------------
#
# A confidence interval or a within-subject variance without residual degrees
# of freedom would be NaN, and a decision on it a silent FAIL; each is an error
# of class pknca_error_be_no_df instead.  A decision on any estimate that is
# not finite is an error of class pknca_error_be_estimate_not_finite.  Both
# inherit from pknca_error_be_not_estimable.

test_that("a fixed-effects ANOVA contrast without degrees of freedom is an error", {
  # A 2x2 crossover of two subjects: four observations for the intercept,
  # subject, period, and treatment.  The contrast is checked before the
  # geometric means, so emmeans does not warn about NaNs first.
  d2 <- be_replicate_long(generate_be_replicate(2, 20240501, "2x2"))
  for (rg in c("ABE", "descriptive")) {
    expect_no_warning(expect_error(
      be_assess(d2, "treatment", "R", "auclast", regulator = rg, model_type = "anova"),
      regexp = "the fixed-effects ANOVA gives 0 degrees of freedom",
      class = "pknca_error_be_contrast_no_df"
    ))
  }
  # A parallel study of one subject per arm.
  p2 <- generate_be_parallel(n_per_arm = 1, effect = c(R = 0, T1 = log(1.1)), sd = c(R = 0.2, T1 = 0.2))
  expect_error(
    be_assess(p2, "treatment", "R", "auclast"),
    regexp = "the fixed-effects ANOVA gives 0 degrees of freedom",
    class = "pknca_error_be_contrast_no_df"
  )
  # A 3x3 Williams design of three subjects: each pairwise comparison has six
  # observations for six coefficients.
  expect_error(
    be_assess(generate_be_williams(nsub = 3), "treatment", "R", "auclast", model_type = "anova"),
    class = "pknca_error_be_contrast_no_df"
  )
})

test_that(".be_check_contrast_df accepts only one positive, finite value", {
  expect_identical(.be_check_contrast_df(2, "T", "R", "model"), 2)
  for (bad in list(0, -1, NA_real_, NaN, Inf, numeric(), c(1, 2))) {
    expect_error(
      .be_check_contrast_df(bad, "T", "R", "model"),
      class = "pknca_error_be_contrast_no_df",
      label = paste(format(bad), collapse = ",")
    )
  }
})

test_that("a gls treatment of one observation is an error whatever the row order", {
  # The Satterthwaite degrees of freedom of such a contrast are not identified:
  # 0 for one row order and a small positive number for another.
  cases <- list(
    data.frame(treatment = c("T", "R", "R"), PPORRES = c(20, 22, 25)),
    data.frame(treatment = c("R", "R", "T"), PPORRES = c(22, 25, 20)),
    data.frame(treatment = c("R", "R", "R", "T"), PPORRES = c(22, 25, 21, 20)),
    data.frame(treatment = c("R", "T", "T"), PPORRES = c(22, 20, 24))
  )
  for (case in cases) {
    d <- cbind(subject = seq_len(nrow(case)), period = 1L, case, PPTESTCD = "auclast", PPORRESU = "h*ng/mL")
    expect_error(
      be_assess(d, "treatment", "R", "auclast", model_type = "gls"),
      regexp = "needs at least two observations per treatment",
      class = "pknca_error_be_contrast_no_df",
      label = paste(case$treatment, collapse = "")
    )
  }
})

test_that("a replicated formulation without within-subject degrees of freedom is not called unreplicated", {
  # Two subjects of a full replicate: each formulation is replicated, but
  # lm(log ~ subject + period) on its rows leaves no residual degrees of freedom.
  d <- generate_be_replicate(2, 20240501, "full")
  wv <- be_within_var(d, "PK", "subject", "period", "treatment", "R")
  expect_identical(c(wv$df_wR, wv$df_wT), c(0, 0))
  expect_true(is.na(wv$swR))
  expect_output(print(wv), "Test:      no residual degrees of freedom (df = 0", fixed = TRUE)
  expect_error(
    be_within_var(d, "PK", "subject", "period", "treatment", "R", model_type = "nlme"),
    class = "pknca_error_be_within_var_no_df"
  )
  # Each expanding-limits framework on the endpoint it widens, so its decision
  # needs the reference variance.
  skip_if_no_be_mixed()
  for (case in list(c("EMA", "cmax"), c("GCC", "cmax"), c("HC", "auclast"))) {
    expect_error(
      suppressWarnings(expect_warning(
        be_assess(be_replicate_long(d, case[2]), "treatment", "R", case[2], regulator = case[1], model_type = "anova"),
        class = "pknca_warning_be_few_replicated_subjects"
      )),
      regexp = "no residual degrees of freedom",
      class = "pknca_error_be_within_var_no_df",
      label = case[1]
    )
  }
  # The nlme path keeps the ANOVA's 0 degrees of freedom.
  expect_error(
    suppressWarnings(be_assess(be_replicate_long(d, "cmax"), "treatment", "R", "cmax", regulator = "EMA", model_type = "nlme")),
    class = "pknca_error_be_within_var_no_df"
  )
  # A formulation given once to each subject is still reported as unreplicated.
  wv_2x2 <- be_within_var(generate_be_replicate(8, 1, "2x2"), "PK", "subject", "period", "treatment", "R")
  expect_true(is.na(wv_2x2$df_wR))
  expect_output(print(wv_2x2), "Test:      not replicated", fixed = TRUE)
})

test_that("every scaling decision stops when a within-subject variance it needs is missing", {
  skip_if_no_be_mixed()
  p <- be_test_cmax_params()
  passes <- c(EMA = TRUE, GCC = TRUE, HC = TRUE, FDA = TRUE, NTID = FALSE, HVNTID = FALSE)
  for (rg in names(passes)) {
    expect_identical(be_table(p, rg)$pass, passes[[rg]], label = rg)
  }
  p_auc <- p
  p_auc$endpoint <- "auclast"
  # Regulator, the parameters, and the variance columns its decision reads.
  cases <- list(
    list("EMA", p, "swr", "df_wr", "abel_reference"),
    list("GCC", p, "swr", "df_wr", "abel_reference"),
    list("HC", p_auc, "swr", "df_wr", "abel_reference"),
    list("FDA", p, "isc_swr", "isc_df_wr", "rsabe_reference"),
    list("NTID", p, "isc_swr", "isc_df_wr", "ntid"),
    list("NTID", p, "isc_swt", "isc_df_wt", "ntid"),
    list("HVNTID", p, "isc_swr", "isc_df_wr", "hvntid"),
    list("HVNTID", p, "isc_swt", "isc_df_wt", "hvntid")
  )
  for (case in cases) {
    label <- paste(case[[1]], case[[3]])
    no_df <- case[[2]]
    no_df[[case[[3]]]] <- NA_real_
    no_df[[case[[4]]]] <- 0
    expect_error(be_table(no_df, case[[1]]), class = "pknca_error_be_within_var_no_df", label = label)
    unreplicated <- case[[2]]
    unreplicated[[case[[3]]]] <- NA_real_
    unreplicated[[case[[4]]]] <- NA_real_
    expect_error(
      be_table(unreplicated, case[[1]]),
      class = sprintf("pknca_error_be_%s_not_replicated", case[[5]]),
      label = label
    )
  }
})

test_that("every decision stops when an estimate it uses is not finite", {
  skip_if_no_be_mixed()
  p <- be_test_cmax_params()
  p_auc <- p
  p_auc$endpoint <- "auclast"
  # Regulator, the parameters, and the column made NaN.
  cases <- list(
    list("ABE", p, "model_ci_lower"),
    list("EMA", p, "model_ci_upper"),
    list("GCC", p, "model_gmr_percent"),
    list("HC", p_auc, "model_ci_lower"),
    list("HC", p, "model_gmr_percent"),
    list("FDA", p, "isc_se"),
    list("NTID", p, "model_ci_upper"),
    list("NTID", p, "isc_se"),
    list("HVNTID", p, "model_ci_lower")
  )
  for (case in cases) {
    bad <- case[[2]]
    bad[[case[[3]]]] <- NaN
    expect_error(
      be_table(bad, case[[1]]),
      class = "pknca_error_be_estimate_not_finite",
      label = paste(case[[1]], case[[3]])
    )
  }
  # Health Canada judges Cmin by its point estimate alone, which needs no
  # interval, while Cmax requires a finite interval; descriptive makes no
  # decision.
  no_ci <- p
  no_ci$model_ci_lower <- NaN
  expect_error(be_table(no_ci, "HC"), class = "pknca_error_be_estimate_not_finite")
  no_ci_cmin <- no_ci
  no_ci_cmin$endpoint <- "cmin"
  expect_true(be_table(no_ci_cmin, "HC")$pass)
  expect_true(is.nan(be_table(no_ci, "descriptive")$ci_lower))
})

test_that("be_compare raises the error when the data stop every framework", {
  d2 <- be_replicate_long(generate_be_replicate(2, 20240501, "2x2"))
  expect_error(
    suppressWarnings(be_compare(d2, "treatment", "R", "auclast", regulators = c("ABE", "descriptive"), model_type = "anova")),
    class = "pknca_error_be_contrast_no_df"
  )
  # EMA does not widen auclast, so both ABE and EMA fail for zero df.
  expect_error(
    suppressWarnings(be_compare(d2, "treatment", "R", "auclast", regulators = c("ABE", "EMA"), model_type = "anova")),
    class = "pknca_error_be_contrast_no_df"
  )
  # When a framework fails for another reason (here HC widens auclast and needs
  # a replicated reference), the generic error stays.
  expect_error(
    suppressWarnings(be_compare(d2, "treatment", "R", "auclast", regulators = c("ABE", "HC"), model_type = "anova")),
    class = "pknca_error_be_no_frameworks"
  )
})

# Session contrasts independence and contrast-vector extraction ----------------

# Run `be_assess()` under the given session `contrasts` option without leaking
# the option outside the call.
be_assess_with_contrasts <- function(contrasts_opt, ...) {
  withr::local_options(contrasts = contrasts_opt)
  be_assess(...)
}

# Recode a treatment column from `"R"`/`"T"` to `"0"`/`"1"` (character or
# numeric) while keeping the rest of the dataset intact.
be_recode_01 <- function(d, col = "treatment", numeric_col = FALSE) {
  out <- d
  mapped <- ifelse(as.character(out[[col]]) == "R", "0", "1")
  out[[col]] <- if (numeric_col) as.numeric(mapped) else mapped
  out
}

# Deterministic balanced 2x2 crossover with exact closed-form log contrast.
# Subjects 1 and 2 follow sequence 01; subjects 3 and 4 follow sequence 10.
# With log(y) = log(100) + s_i + 0.1 * I(period == 2) + log(1.25) * I(trt == 1)
# + e_ip where e_i = (+0.05, -0.05) for subjects 1, 3 and (-0.05, +0.05) for
# subjects 2, 4, the within-subject contrasts d_i = log(y_T) - log(y_R) are
# log(1.25) + c(-0.10, +0.10, +0.10, -0.10).  Within each sequence the mean is
# exactly log(1.25) (GMR = 125%), the residual sum of squares of d_i is
# 4 * 0.10^2 = 0.04 on df = 2, so Var(d_i | seq) = 0.02 and
# SE = sqrt(0.02 / 4) = sqrt(0.005).
be_exact_2x2_01 <- function() {
  subj <- rep(1:4, each = 2)
  seq_vec <- rep(c("01", "01", "10", "10"), each = 2)
  per <- rep(c(1L, 2L), times = 4)
  trt <- c("0", "1", "0", "1", "1", "0", "1", "0")
  s_eff <- rep(c(0, 0.2, -0.1, 0.3), each = 2)
  p_eff <- ifelse(per == 2L, 0.1, 0)
  t_eff <- ifelse(trt == "1", log(1.25), 0)
  err <- c(0.05, -0.05, -0.05, 0.05, 0.05, -0.05, -0.05, 0.05)
  data.frame(
    subject = subj,
    sequence = seq_vec,
    period = per,
    treatment = trt,
    PPTESTCD = "auclast",
    PPORRES = exp(log(100) + s_eff + p_eff + t_eff + err),
    PPORRESU = "h*ng/mL"
  )
}

test_that("be_assess results are invariant to session contrasts across all model types and codings", {
  # Cover every model_type accepted by be_fit_model_single(), plus both the
  # FDA RSABE and ABE/FDA-mixed paths of "isc".
  rep_raw <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  rep_inc <- rep_raw[-c(which(rep_raw$subject == "5")[4], which(rep_raw$subject == "8")[2]), ]
  d_rep <- be_replicate_long(rep_inc, "cmax")
  d_2x2 <- be_replicate_long(generate_be_replicate(24, 20240501, "2x2"), "auclast")
  d_par <- generate_be_parallel(
    n_per_arm = 15,
    effect = c(R = 0, T = log(1.10)),
    sd = c(R = 0.20, T = 0.45)
  )

  # Each row pairs a model_type with a compatible dataset, regulator, and
  # optional package requirement.
  model_table <- list(
    list(name = "anova_2x2", model_type = "anova", data = d_2x2, endpoint = "auclast", regulator = "ABE", pkgs = c("lme4", "lmerTest", "emmeans")),
    list(name = "isc_abe", model_type = "isc", data = d_rep, endpoint = "cmax", regulator = "ABE", pkgs = c("lme4", "lmerTest", "emmeans")),
    list(name = "isc_fda", model_type = "isc", data = d_rep, endpoint = "cmax", regulator = "FDA", pkgs = c("lme4", "lmerTest", "emmeans")),
    list(name = "lmer_2x2", model_type = "lmer", data = d_2x2, endpoint = "auclast", regulator = "ABE", pkgs = c("lme4", "lmerTest", "emmeans")),
    list(name = "nlme_rep", model_type = "nlme", data = d_rep, endpoint = "cmax", regulator = "EMA", pkgs = "emmeans"),
    list(name = "gls_par", model_type = "gls", data = d_par, endpoint = "auclast", regulator = "ABE", pkgs = "emmeans")
  )
  covered_types <- unique(vapply(model_table, "[[", character(1), "model_type"))
  expect_setequal(covered_types, eval(formals(be_fit_model_single)$model_type))

  contrast_sets <- list(
    contr_sum = c("contr.sum", "contr.poly"),
    contr_SAS = c("contr.SAS", "contr.poly")
  )
  codings <- list(
    RT = list(ref = "R", recode = FALSE, numeric = FALSE),
    char01 = list(ref = "0", recode = TRUE, numeric = FALSE),
    num01 = list(ref = "0", recode = TRUE, numeric = TRUE)
  )
  num_cols <- c(
    "gm_reference", "gm_reference_lower", "gm_reference_upper",
    "gm_test", "gm_test_lower", "gm_test_upper",
    "gmr_percent", "ci_lower", "ci_upper", "cvwr_percent", "cvwt_percent", "swr"
  )

  for (spec in model_table) {
    pkgs_ok <- all(vapply(spec$pkgs, requireNamespace, logical(1), quietly = TRUE))
    if (!pkgs_ok) {
      next
    }
    for (coding_name in names(codings)) {
      coding <- codings[[coding_name]]
      dat <- if (coding$recode) be_recode_01(spec$data, numeric_col = coding$numeric) else spec$data
      baseline <- expect_no_warning(
        be_assess_with_contrasts(
          c("contr.treatment", "contr.poly"),
          dat, "treatment", coding$ref, spec$endpoint,
          regulator = spec$regulator, model_type = spec$model_type
        )
      )
      for (cname in names(contrast_sets)) {
        lbl <- paste(spec$name, coding_name, cname, sep = ":")
        actual <- expect_no_warning(
          be_assess_with_contrasts(
            contrast_sets[[cname]],
            dat, "treatment", coding$ref, spec$endpoint,
            regulator = spec$regulator, model_type = spec$model_type
          )
        )
        for (col in num_cols) {
          expect_equal(actual[[col]], baseline[[col]], tolerance = 1e-10, label = paste(lbl, col))
        }
        expect_identical(actual$pass, baseline$pass, label = lbl)
      }
    }
  }
})

test_that("treatments coded 0/1 match exact closed-form GMR and CI under contr.sum and contr.SAS", {
  skip_if_no_be_mixed()
  # Exact balanced 2x2 derivation in be_exact_2x2_01():
  #   pe_log = log(1.25) -> GMR = 125%
  #   SE = sqrt(0.005), df = 2, alpha = 0.10 ->
  #   CI = 100 * exp(log(1.25) +/- qt(0.95, 2) * sqrt(0.005))
  #      = [101.680910033727, 153.666996044953]
  d_exact <- be_exact_2x2_01()
  expected_gmr <- 125
  expected_ci <- c(101.680910033727, 153.666996044953)
  for (cname in c("contr.treatment", "contr.sum", "contr.SAS")) {
    res <- be_assess_with_contrasts(
      c(cname, "contr.poly"),
      d_exact, "treatment", "0", "auclast",
      regulator = "ABE", model_type = "anova"
    )
    expect_equal(res$gmr_percent, expected_gmr, tolerance = 1e-10, label = cname)
    expect_equal(c(res$ci_lower, res$ci_upper), expected_ci, tolerance = 1e-10, label = cname)
  }

  # Balanced 24-subject 2x2 crossover with treatments coded "0"/"1" (seed
  # 123).  Because every subject receives one "0" and one
  # "1" and each period has 12 "0" and 12 "1", subject and period effects
  # cancel identically in the treatment contrast, so the exact GMR is
  # 100 * exp(mean(log(y_1)) - mean(log(y_0))) = 101.150290233293.
  set.seed(123)
  seq24 <- rep(c("RT", "TR"), length.out = 24)
  subj_eff <- stats::rnorm(24, sd = 0.3)
  rows <- vector("list", 24)
  for (i in seq_len(24)) {
    forms <- if (seq24[i] == "RT") c("0", "1") else c("1", "0")
    mu <- log(100) + subj_eff[i]
    rows[[i]] <- data.frame(
      subject = i, sequence = seq24[i], period = c(1L, 2L), form = forms,
      PPTESTCD = "auclast", PPORRES = exp(mu + stats::rnorm(2, sd = 0.1)),
      PPORRESU = "h*ng/mL"
    )
  }
  d24 <- do.call(rbind, rows)
  hand_gmr <- 101.150290233293
  for (cname in c("contr.treatment", "contr.sum", "contr.SAS")) {
    res <- be_assess_with_contrasts(
      c(cname, "contr.poly"),
      d24, "form", "0", "auclast",
      regulator = "ABE", model_type = "anova"
    )
    expect_equal(res$gmr_percent, hand_gmr, tolerance = 1e-10, label = cname)
  }
  # A numeric treatment column with a numeric reference gives the same ratio
  d24_num <- d24
  d24_num$form <- as.numeric(d24_num$form)
  for (cname in c("contr.treatment", "contr.sum", "contr.SAS")) {
    res <- be_assess_with_contrasts(
      c(cname, "contr.poly"),
      d24_num, "form", 0, "auclast",
      regulator = "ABE", model_type = "anova"
    )
    expect_equal(res$gmr_percent, hand_gmr, tolerance = 1e-10, label = cname)
  }
})

test_that("contrast helpers handle non-default contrasts, aliasing, and degenerate inputs", {
  # .be_trt_factor preserves numeric-looking levels and sets treatment contrasts
  # under contr.sum, and handles single-level and NA inputs cleanly.
  withr::local_options(contrasts = c("contr.sum", "contr.poly"))
  f_num <- .be_trt_factor(c(0, 1, 0, 1), 0)
  # be_dataset() returns the treatment without contrasts; fits set them
  d_rep <- be_replicate_long(generate_be_replicate(24, 20240501, "full"), "cmax")
  ds_rep <- be_dataset(d_rep, "treatment", "R", "cmax")
  expect_equal(levels(ds_rep$data$.trt), c("R", "T"))
  expect_null(attr(ds_rep$data$.trt, "contrasts"))
  expect_null(
    attr(.be_trt_factor(c(0, 1), 0, contrasts = FALSE), "contrasts")
  )
  expect_identical(levels(f_num), c("0", "1"))
  expect_equal(attr(f_num, "contrasts"), stats::contr.treatment(c("0", "1")))

  f_one <- .be_trt_factor(c("0", "0"), "0")
  expect_identical(levels(f_one), "0")
  expect_null(attr(f_one, "contrasts"))

  f_na <- .be_trt_factor(c("0", NA, "1"), "0")
  expect_identical(levels(f_na), c("0", "1"))
  expect_true(is.na(f_na[2]))

  # .be_set_factor_contrasts assigns level-named treatment contrast matrices
  # on .trt, .sequence, .period, unordered .cov_* columns without contrasts,
  # and (when requested) .subject, while leaving ordered and single-level
  # factors untouched.
  c_in <- data.frame(
    .trt = factor(c("R", "T1", "T2"), levels = c("R", "T1", "T2")),
    .sequence = factor(c("RT1", "T1R", "T2R"), levels = c("RT1", "T1R", "T2R")),
    .period = factor(c("P1", "P2", "P3"), levels = c("P1", "P2", "P3")),
    .subject = factor(c("S1", "S2", "S3"), levels = c("S1", "S2", "S3")),
    .cov_grp = factor(c("A", "B", "A"), levels = c("A", "B")),
    .cov_ord = ordered(c("low", "mid", "high"), levels = c("low", "mid", "high")),
    .cov_one = factor(c("X", "X", "X"), levels = "X")
  )
  c_out <- .be_set_factor_contrasts(c_in)
  expect_identical(colnames(attr(c_out$.trt, "contrasts")), c("T1", "T2"))
  expect_equal(
    attr(c_out$.trt, "contrasts"),
    stats::contr.treatment(c("R", "T1", "T2"))
  )
  expect_identical(
    colnames(attr(c_out$.sequence, "contrasts")),
    c("T1R", "T2R")
  )
  expect_equal(
    attr(c_out$.sequence, "contrasts"),
    stats::contr.treatment(c("RT1", "T1R", "T2R"))
  )
  expect_identical(colnames(attr(c_out$.period, "contrasts")), c("P2", "P3"))
  expect_equal(
    attr(c_out$.period, "contrasts"),
    stats::contr.treatment(c("P1", "P2", "P3"))
  )
  expect_identical(colnames(attr(c_out$.cov_grp, "contrasts")), "B")
  expect_null(attr(c_out$.subject, "contrasts"))
  expect_null(attr(c_out$.cov_ord, "contrasts"))
  expect_null(attr(c_out$.cov_one, "contrasts"))

  c_subj <- .be_set_factor_contrasts(c_in, include_subject = TRUE)
  expect_identical(colnames(attr(c_subj$.subject, "contrasts")), c("S2", "S3"))

  # Degenerate inputs (zero-row data frame, NAs in factor levels).
  c_empty <- .be_set_factor_contrasts(c_in[0, , drop = FALSE])
  expect_identical(colnames(attr(c_empty$.trt, "contrasts")), c("T1", "T2"))
  c_na <- .be_set_factor_contrasts(data.frame(
    .trt = factor(c("R", NA, "T"), levels = c("R", "T")),
    .sequence = factor(c("RT", NA, "TR"), levels = c("RT", "TR")),
    .period = factor(c("P1", NA, "P2"), levels = c("P1", "P2"))
  ))
  expect_identical(colnames(attr(c_na$.trt, "contrasts")), "T")
  expect_identical(colnames(attr(c_na$.sequence, "contrasts")), "TR")
  expect_identical(colnames(attr(c_na$.period, "contrasts")), "P2")

  # .be_trt_contrast extracts the exact contrast even from an lm fit directly
  # under contr.sum or contr.SAS without pre-set contrasts on `.trt`.
  d_exact <- be_exact_2x2_01()
  w <- data.frame(
    .subject = factor(d_exact$subject),
    .period = factor(d_exact$period),
    .trt = stats::relevel(factor(d_exact$treatment), ref = "0"),
    .logval = log(d_exact$PPORRES)
  )
  m_sum <- stats::lm(.logval ~ .subject + .period + .trt, data = w)
  ctr_sum <- .be_trt_contrast(m_sum, "1", "0")
  expect_equal(ctr_sum$estimate, log(1.25), tolerance = 1e-12)
  expect_equal(ctr_sum$variance, 0.005, tolerance = 1e-12)
  expect_equal(ctr_sum$se, sqrt(0.005), tolerance = 1e-12)
  expect_identical(ctr_sum$df, 2L)

  withr::local_options(contrasts = c("contr.SAS", "contr.poly"))
  m_sas <- stats::lm(.logval ~ .subject + .period + .trt, data = w)
  ctr_sas <- .be_trt_contrast(m_sas, "1", "0")
  expect_equal(ctr_sas$estimate, log(1.25), tolerance = 1e-12)
  expect_equal(ctr_sas$variance, 0.005, tolerance = 1e-12)

  # Aliased treatment (single-sequence crossover) errors with the classed
  # condition under non-default session contrasts without emitting the
  # period-aliasing warning.
  d_alias <- d_exact[d_exact$sequence == "01", , drop = FALSE]
  expect_no_warning(
    expect_error(
      be_assess(d_alias, "treatment", "0", "auclast", model_type = "anova"),
      class = "pknca_error_be_trt_not_estimable"
    )
  )
  expect_no_warning(
    expect_error(
      be_assess(d_alias, "treatment", "0", "auclast", model_type = "anova"),
      class = "pknca_error_be_not_estimable"
    )
  )
  w_alias <- data.frame(
    .subject = factor(d_alias$subject),
    .sequence = factor(d_alias$sequence),
    .period = factor(d_alias$period),
    .trt = stats::relevel(factor(d_alias$treatment), ref = "0"),
    .logval = log(d_alias$PPORRES)
  )
  expect_error(
    .be_fda_mixed(w_alias),
    class = "pknca_error_be_fda_model_aliased"
  )

  # Degenerate contrast helper inputs.
  expect_error(
    .be_trt_contrast(m_sas, "missing", "0"),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    .be_trt_contrast(m_sas, "missing", "0"),
    class = "pknca_error_be_not_estimable"
  )
  expect_error(
    .be_trt_contrast_vec(stats::terms(m_sas), w, "1", "missing"),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    .be_trt_contrast_vec(stats::terms(m_sas), w, "1", "missing"),
    class = "pknca_error_be_not_estimable"
  )
  expect_error(
    .be_trt_contrast_vec(stats::terms(m_sas), w[0, , drop = FALSE], "1", "0"),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    .be_trt_contrast_vec(stats::terms(m_sas), w[0, , drop = FALSE], "1", "0"),
    class = "pknca_error_be_not_estimable"
  )
  w_no_trt <- w[, setdiff(names(w), ".trt"), drop = FALSE]
  expect_error(
    .be_trt_contrast_vec(stats::terms(m_sas), w_no_trt, "1", "0"),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    .be_trt_contrast_vec(stats::terms(m_sas), w_no_trt, "1", "0"),
    class = "pknca_error_be_not_estimable"
  )
  expect_true(.be_contrast_estimable(matrix(0, 2, 2), c(0, 0), integer(0)))
  expect_false(.be_contrast_estimable(matrix(0, 2, 2), c(0, 1), integer(0)))

  # be_within_var with model_type = "nlme" is invariant to session contrasts
  # for "0"/"1" treatments.
  d_rep <- be_recode_01(generate_be_replicate(24, 20240501, "full"))
  wv_ref <- withr::with_options(
    list(contrasts = c("contr.treatment", "contr.poly")),
    be_within_var(d_rep, "PK", "subject", "period", "treatment", "0", model_type = "nlme")
  )
  wv_sas <- be_within_var(d_rep, "PK", "subject", "period", "treatment", "0", model_type = "nlme")
  expect_equal(wv_sas$swR, wv_ref$swR, tolerance = 1e-10)
  expect_equal(wv_sas$swT, wv_ref$swT, tolerance = 1e-10)
})

# Arm geometric means from lmer for anova/isc with repeated subjects ----------

be_counting_fit_single <- function(ds_ep, model_type = c("lmer", "nlme", "anova", "isc", "gls"),
                                   scaling = TRUE,
                                   comparison = c("pairwise", "all_arms"),
                                   call_state = NULL, real_fit_single = NULL) {
  model_type <- match.arg(model_type)
  if (identical(model_type, "lmer")) {
    call_state$n_lmer <- call_state$n_lmer + 1L
  }
  real_fit_single(
    ds_ep, model_type = model_type, scaling = scaling, comparison = comparison
  )
}

be_bind_fit_single_spy <- function(fn, ...) {
  bound <- list(...)
  f <- formals(fn)
  for (nm in names(bound)) {
    f[[nm]] <- bound[[nm]]
  }
  formals(fn) <- f
  fn
}

be_failing_lmer_fit_single <- function(ds_ep, model_type = c("lmer", "nlme", "anova", "isc", "gls"),
                                       scaling = TRUE,
                                       comparison = c("pairwise", "all_arms"),
                                       real_fit_single = NULL) {
  model_type <- match.arg(model_type)
  if (identical(model_type, "lmer")) {
    .be_abort_model_failed(
      simpleError("mocked lmer failure"), ds_ep,
      model = "The mixed model (lme4::lmer())",
      class = "pknca_error_be_lmer_failed"
    )
  }
  real_fit_single(
    ds_ep, model_type = model_type, scaling = scaling, comparison = comparison
  )
}

# Compare the six arm geometric-mean columns (`gm_reference*`, `gm_test*`).
# Calls that execute the same underlying model on the same data leave
# `tolerance = NULL` (the default) and assert `expect_identical()`.
be_assert_arm_cols_equal <- function(actual, expected, tolerance = NULL,
                                     label = NULL) {
  arm_cols <- c(
    "gm_reference", "gm_reference_lower", "gm_reference_upper",
    "gm_test", "gm_test_lower", "gm_test_upper"
  )
  for (col in arm_cols) {
    col_label <- paste(label, col)
    if (is.null(tolerance)) {
      expect_identical(actual[[col]], expected[[col]], label = col_label)
    } else {
      expect_equal(
        actual[[col]], expected[[col]],
        tolerance = tolerance,
        label = col_label
      )
    }
  }
}

test_that("anova and isc arm geometric means match lmer on the 24-subject full replicate", {
  skip_if_no_be_mixed()

  g <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "full",
    bsv = 0.40, cv_wr = 0.10, cv_wt = 0.10, gmr = 1.0
  )
  d <- be_replicate_long(g, "cmax")

  r_anova <- be_assess(d, "treatment", "R", "cmax", regulator = "ABE", model_type = "anova")
  r_lmer <- be_assess(d, "treatment", "R", "cmax", regulator = "ABE", model_type = "lmer")
  r_isc <- suppressWarnings(be_assess(d, "treatment", "R", "cmax", regulator = "FDA"))

  # Arm geometric means and CIs of anova and isc equal lmer's.
  be_assert_arm_cols_equal(r_anova, r_lmer, label = "anova")
  be_assert_arm_cols_equal(r_isc, r_lmer, label = "isc")

  # Pinned lmer arm columns (incorporating between-subject variability).
  expect_equal(
    c(r_lmer$gm_reference, r_lmer$gm_reference_lower, r_lmer$gm_reference_upper),
    c(91.724502739788, 81.382622798453, 103.380600348768),
    tolerance = 1e-8
  )
  expect_equal(
    c(r_lmer$gm_test, r_lmer$gm_test_lower, r_lmer$gm_test_upper),
    c(87.958840377673, 78.041536497100, 99.136407967473),
    tolerance = 1e-8
  )

  # GMR and CI of anova and isc remain unchanged from each type's own model.
  expect_equal(
    c(r_anova$gmr_percent, r_anova$ci_lower, r_anova$ci_upper),
    c(95.894594955943, 92.332374797397, 99.594247001037),
    tolerance = 1e-8
  )
  expect_equal(
    c(r_isc$gmr_percent, r_isc$ci_lower, r_isc$ci_upper),
    c(95.894594955943, 91.782303000922, 100.191137518874),
    tolerance = 1e-8
  )

  # Identity for lmer: gm_test / gm_reference == gmr_percent / 100.
  expect_equal(
    r_lmer$gm_test / r_lmer$gm_reference,
    r_lmer$gmr_percent / 100,
    tolerance = 1e-8
  )

  # Captions document that arm geometric means come from lmer.
  expect_match(attr(r_anova, "caption"), "lmerTest::lmer", fixed = TRUE)
  expect_match(
    attr(r_anova, "caption"),
    "gm_test / gm_reference equals gmr_percent / 100 only for complete balanced data",
    fixed = TRUE
  )
  expect_match(attr(r_isc, "caption"), "lmerTest::lmer", fixed = TRUE)
  expect_match(
    attr(r_isc, "caption"),
    "gm_test / gm_reference equals gmr_percent / 100 only for complete balanced data",
    fixed = TRUE
  )
})

test_that("anova and isc arm geometric means match lmer with a dropout", {
  skip_if_no_be_mixed()

  g <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "full",
    bsv = 0.40, cv_wr = 0.10, cv_wt = 0.10, gmr = 1.0
  )
  g$PK[g$subject == "3" & g$period %in% c(2, 3, 4)] <- NA
  d <- be_replicate_long(g, "cmax")
  d <- d[!is.na(d$PPORRES), ]
  d$PPORRES[d$subject == "3"] <- d$PPORRES[d$subject == "3"] * 10

  expect_message(
    r_lmer <- be_assess(
      d, "treatment", "R", "cmax", regulator = "ABE", model_type = "lmer"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )
  expect_message(
    r_anova <- be_assess(
      d, "treatment", "R", "cmax", regulator = "ABE", model_type = "anova"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )
  # FDA on a replicate design keeps all rows required by its guidance methods.
  expect_no_message(
    r_isc <- suppressWarnings(
      be_assess(d, "treatment", "R", "cmax", regulator = "FDA")
    )
  )
  expect_no_message(
    r_fda_lmer <- suppressWarnings(
      be_assess(
        d, "treatment", "R", "cmax", regulator = "FDA", model_type = "lmer"
      )
    )
  )

  expect_identical(r_lmer$n, 23L)
  expect_identical(r_anova$n, 23L)
  expect_identical(r_isc$n, 24L)
  expect_equal(
    r_lmer$gm_test / r_lmer$gm_reference,
    r_lmer$gmr_percent / 100,
    tolerance = 1e-8
  )
  # anova arm geometric means equal lmer's on the 23 complete subjects; FDA isc
  # arm geometric means equal FDA lmer's on all 24 subjects while keeping its
  # own FDA mixed-model GMR.
  be_assert_arm_cols_equal(r_anova, r_lmer, label = "dropout_anova")
  be_assert_arm_cols_equal(r_isc, r_fda_lmer, label = "dropout_isc")
  expect_equal(r_anova$gmr_percent, 95.217029163069, tolerance = 1e-8)
  expect_equal(r_isc$gmr_percent, 95.624643159067, tolerance = 1e-8)
})

test_that("anova arm geometric means match lmer on 2x2x2, partial replicate, and multi-arm crossover", {
  skip_if_no_be_mixed()

  d_2x2 <- be_replicate_long(
    generate_be_replicate(nsub = 24, seed = 20240501, design = "2x2", bsv = 0.40, cv_wr = 0.15, cv_wt = 0.15),
    "auclast"
  )
  r_2x2_anova <- be_assess(d_2x2, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova")
  r_2x2_lmer <- be_assess(d_2x2, "treatment", "R", "auclast", regulator = "ABE", model_type = "lmer")
  be_assert_arm_cols_equal(r_2x2_anova, r_2x2_lmer, label = "2x2x2")
  expect_equal(
    r_2x2_lmer$gm_test / r_2x2_lmer$gm_reference,
    r_2x2_lmer$gmr_percent / 100,
    tolerance = 1e-8
  )

  d_part <- be_replicate_long(
    generate_be_replicate(nsub = 24, seed = 20240501, design = "partial", bsv = 0.40, cv_wr = 0.25, cv_wt = 0.25),
    "cmax"
  )
  r_part_anova <- be_assess(d_part, "treatment", "R", "cmax", regulator = "ABE", model_type = "anova")
  r_part_lmer <- be_assess(d_part, "treatment", "R", "cmax", regulator = "ABE", model_type = "lmer")
  be_assert_arm_cols_equal(r_part_anova, r_part_lmer, label = "partial")
  expect_equal(
    r_part_lmer$gm_test / r_part_lmer$gm_reference,
    r_part_lmer$gmr_percent / 100,
    tolerance = 1e-8
  )

  # Multi-arm Williams crossover (2 test formulations): arm columns match lmer.
  # Pairwise (default) fits lmer once per pair (2 fits); all_arms fits once.
  d_will <- generate_be_williams()
  r_will_lmer <- be_assess(
    d_will, "treatment", "R", "auclast", regulator = "ABE", model_type = "lmer"
  )
  real_fit_single <- be_fit_model_single
  call_state <- new.env(parent = emptyenv())
  call_state$n_lmer <- 0L
  spy <- purrr::partial(
    be_counting_fit_single,
    call_state = call_state,
    real_fit_single = real_fit_single
  )
  local_mocked_bindings(be_fit_model_single = spy)
  r_will_anova <- be_assess(
    d_will, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova"
  )
  expect_identical(call_state$n_lmer, 2L)
  be_assert_arm_cols_equal(
    r_will_anova, r_will_lmer, label = "williams_pairwise"
  )
  r_will_lmer_all <- be_assess(
    d_will, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "lmer", comparison = "all_arms"
  )
  call_state$n_lmer <- 0L
  r_will_anova_all <- be_assess(
    d_will, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "anova", comparison = "all_arms"
  )
  expect_identical(call_state$n_lmer, 1L)
  be_assert_arm_cols_equal(
    r_will_anova_all, r_will_lmer_all, label = "williams_all"
  )
})

test_that("parallel anova keeps subject-free lm arm columns and does not require lme4", {
  skip_if_not_installed("emmeans")

  d_par <- generate_be_parallel()
  local_without_package("lme4")
  res <- be_assess(
    d_par, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova"
  )

  # Pairwise default: each row's arm CIs come from that pair's two-arm lm.
  expect_equal(
    res$gm_reference,
    c(88.675668424502, 88.675668424502),
    tolerance = 1e-8
  )
  expect_equal(
    res$gm_reference_lower,
    c(76.370428362956, 79.065886739405),
    tolerance = 1e-8
  )
  expect_equal(
    res$gm_reference_upper,
    c(102.963599119294, 99.453436808333),
    tolerance = 1e-8
  )
  expect_equal(
    res$gm_test,
    c(148.487092627960, 89.730065624738),
    tolerance = 1e-8
  )
  expect_equal(
    res$gm_test_lower,
    c(127.882011738340, 80.006018921021),
    tolerance = 1e-8
  )
  expect_equal(
    res$gm_test_upper,
    c(172.412181958927, 100.635986962030),
    tolerance = 1e-8
  )
  expect_no_match(attr(res, "caption"), "lmerTest::lmer", fixed = TRUE)

  # All-arms option keeps the single three-arm lm arm CIs.
  res_all <- be_assess(
    d_par, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "anova", comparison = "all_arms"
  )
  expect_equal(
    res_all$gm_reference_lower,
    c(76.613635782032, 76.613635782032),
    tolerance = 1e-8
  )
  expect_equal(
    res_all$gm_reference_upper,
    c(102.636744624725, 102.636744624725),
    tolerance = 1e-8
  )
  expect_equal(
    res_all$gm_test_lower,
    c(128.289261699978, 77.524609496736),
    tolerance = 1e-8
  )
  expect_equal(
    res_all$gm_test_upper,
    c(171.864865265711, 103.857145870032),
    tolerance = 1e-8
  )
})

test_that("crossover anova and isc stop with the lmer package errors when lme4/lmerTest/emmeans are unavailable", {
  d_2x2 <- be_replicate_long(
    generate_be_replicate(nsub = 16, seed = 20240501, design = "2x2"),
    "auclast"
  )
  d_full <- be_replicate_long(
    generate_be_replicate(nsub = 24, seed = 20240501, design = "full"),
    "cmax"
  )

  local_without_package("lme4")
  expect_error(
    be_assess(d_2x2, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova"),
    class = "pknca_error_be_missing_lme4"
  )
  expect_error(
    be_assess(d_full, "treatment", "R", "cmax", regulator = "FDA"),
    class = "pknca_error_be_missing_lme4"
  )

  local_without_package("lmerTest")
  expect_error(
    be_assess(d_2x2, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova"),
    class = "pknca_error_be_missing_lme4"
  )

  skip_if_not_installed("lme4")
  skip_if_not_installed("lmerTest")
  local_without_package("emmeans")
  expect_error(
    be_assess(d_2x2, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova"),
    class = "pknca_error_be_lmer_missing_emmeans"
  )
  expect_error(
    be_assess(d_full, "treatment", "R", "cmax", regulator = "FDA"),
    class = "pknca_error_be_lmer_missing_emmeans"
  )
})

test_that("crossover anova stops with pknca_error_be_lmer_failed when the lmer fit fails", {
  d_2x2 <- be_replicate_long(
    generate_be_replicate(nsub = 16, seed = 20240501, design = "2x2"),
    "auclast"
  )
  real_fit_single <- be_fit_model_single
  fail_lmer <- be_bind_fit_single_spy(
    be_failing_lmer_fit_single,
    real_fit_single = real_fit_single
  )
  local_mocked_bindings(be_fit_model_single = fail_lmer)
  err <- expect_error(
    be_assess(d_2x2, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova"),
    class = "pknca_error_be_lmer_failed"
  )
  expect_s3_class(err, "pknca_error_be_model_failed")
  expect_s3_class(err, "pknca_error_be_not_estimable")
  expect_match(conditionMessage(err$parent), "mocked lmer failure", fixed = TRUE)
})

test_that("be_compare fits lmer once per endpoint across regulators and matches be_assess", {
  skip_if_no_be_mixed()

  g1 <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "full",
    bsv = 0.40, cv_wr = 0.45, cv_wt = 0.40, gmr = 1.05
  )
  g2 <- generate_be_replicate(
    nsub = 24, seed = 20240502, design = "full",
    bsv = 0.40, cv_wr = 0.35, cv_wt = 0.30, gmr = 1.02
  )
  d <- rbind(be_replicate_long(g1, "cmax"), be_replicate_long(g2, "auclast"))

  # Baseline individual be_assess() calls for every default regulator.
  default_regs <- c("ABE", "EMA", "HC", "GCC", "FDA")
  indiv <- list()
  for (rg in default_regs) {
    indiv[[rg]] <- as.data.frame(
      be_assess(d, "treatment", "R", endpoints = c("cmax", "auclast"), regulator = rg)
    )
  }
  expected_default <- as.data.frame(dplyr::bind_rows(indiv))
  rownames(expected_default) <- NULL

  real_fit_single <- be_fit_model_single
  call_state <- new.env(parent = emptyenv())
  call_state$n_lmer <- 0L
  spy <- be_bind_fit_single_spy(
    be_counting_fit_single,
    call_state = call_state,
    real_fit_single = real_fit_single
  )
  local_mocked_bindings(be_fit_model_single = spy)

  cmp_default <- be_compare(d, "treatment", "R", endpoints = c("cmax", "auclast"))
  expect_identical(call_state$n_lmer, 2L)
  expect_equal(as.data.frame(cmp_default), expected_default, tolerance = 1e-12)

  # Same single-fit-per-endpoint count with explicit model_type = "anova".
  call_state$n_lmer <- 0L
  cmp_anova <- be_compare(
    d, "treatment", "R", endpoints = c("cmax", "auclast"), model_type = "anova"
  )
  expect_identical(call_state$n_lmer, 2L)
  expect_equal(
    cmp_anova[cmp_anova$regulator == "ABE", "gmr_percent"],
    be_assess(d, "treatment", "R", c("cmax", "auclast"), regulator = "ABE", model_type = "anova")$gmr_percent,
    tolerance = 1e-12
  )

  # Scaling regulator before ABE does not leak within-subject variances into ABE.
  call_state$n_lmer <- 0L
  cmp_rev <- be_compare(
    d, "treatment", "R", endpoints = c("cmax", "auclast"),
    regulators = c("EMA", "ABE", "FDA")
  )
  expect_identical(call_state$n_lmer, 2L)
  abe_rows <- cmp_rev[cmp_rev$regulator == "ABE", , drop = FALSE]
  ema_rows <- cmp_rev[cmp_rev$regulator == "EMA", , drop = FALSE]
  expect_true(all(is.na(abe_rows$swr)))
  expect_true(all(is.na(abe_rows$cvwr_percent)))
  expect_false(anyNA(ema_rows$swr))
})

test_that("be_assess caption describes arm means and FDA mixed model per endpoint", {
  skip_if_no_be_mixed()

  # One repeated endpoint (cmax, 2 periods) and one parallel endpoint (auclast,
  # period 1 only) in a single dataset.
  g_rep <- generate_be_replicate(
    nsub = 20, seed = 20240501, design = "2x2",
    bsv = 0.40, cv_wr = 0.15, cv_wt = 0.15
  )
  d_cmax <- be_replicate_long(g_rep, "cmax")
  d_auclast <- be_replicate_long(g_rep[g_rep$period == "1", , drop = FALSE], "auclast")
  d_mixed <- rbind(d_cmax, d_auclast)

  res_mixed <- be_assess(
    d_mixed, "treatment", "R", endpoints = c("cmax", "auclast"),
    regulator = "ABE", model_type = "anova"
  )
  r_cmax_lmer <- be_assess(d_cmax, "treatment", "R", "cmax", regulator = "ABE", model_type = "lmer")
  r_auc_par <- be_assess(d_auclast, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova")
  be_assert_arm_cols_equal(
    res_mixed[res_mixed$endpoint == "cmax", , drop = FALSE],
    r_cmax_lmer, label = "mixed_cmax"
  )
  be_assert_arm_cols_equal(
    res_mixed[res_mixed$endpoint == "auclast", , drop = FALSE],
    r_auc_par, label = "mixed_auclast"
  )
  cap_mixed <- attr(res_mixed, "caption")
  expect_match(
    cap_mixed,
    "a mixed-effects model (lmerTest::lmer, Satterthwaite degrees of freedom) for cmax and a fixed-effects ANOVA for auclast",
    fixed = TRUE
  )
  expect_match(
    cap_mixed,
    "for endpoints whose arm means and ratio come from different models",
    fixed = TRUE
  )

  # One replicated endpoint (cmax, 4 periods -> FDA mixed model) and one
  # non-replicated crossover endpoint (auclast, periods 1-2 -> ANOVA ratio).
  g_full <- generate_be_replicate(
    nsub = 24, seed = 20240501, design = "full",
    bsv = 0.40, cv_wr = 0.25, cv_wt = 0.25
  )
  d_full_cmax <- be_replicate_long(g_full, "cmax")
  d_half_auc <- be_replicate_long(g_full[g_full$period %in% c("1", "2"), , drop = FALSE], "auclast")
  res_fda_mixed <- be_assess(
    rbind(d_full_cmax, d_half_auc), "treatment", "R",
    endpoints = c("cmax", "auclast"), regulator = "ABE", model_type = "isc"
  )
  cap_fda_mixed <- attr(res_fda_mixed, "caption")
  expect_match(
    cap_fda_mixed,
    "the FDA mixed-effects model (treatment-specific between- and within-subject variances, REML, Satterthwaite degrees of freedom) for cmax and a fixed-effects ANOVA for auclast",
    fixed = TRUE
  )

  # Direct .be_caption() checks for FDA regulator with mixed named and unnamed
  # flags and degenerate empty flags.
  cap_fda_named <- .be_caption(
    be_regulator("FDA"), "isc", 0.10,
    repeated = c(cmax = TRUE, auclast = FALSE),
    has_fda = c(cmax = TRUE, auclast = FALSE)
  )
  expect_match(
    cap_fda_named,
    "(lmerTest::lmer, Satterthwaite degrees of freedom) for cmax and a fixed-effects ANOVA for auclast.",
    fixed = TRUE
  )
  expect_match(
    cap_fda_named,
    "REML, Satterthwaite degrees of freedom) for cmax and a fixed-effects ANOVA for auclast;",
    fixed = TRUE
  )

  cap_fda_unnamed <- .be_caption(
    be_regulator("FDA"), "isc", 0.10,
    repeated = c(TRUE, FALSE),
    has_fda = c(TRUE, FALSE)
  )
  expect_match(cap_fda_unnamed, "for endpoints with repeated subjects and a fixed-effects ANOVA otherwise.", fixed = TRUE)
  expect_match(cap_fda_unnamed, "for endpoints with replicated treatments and a fixed-effects ANOVA otherwise;", fixed = TRUE)

  cap_empty <- .be_caption(
    be_regulator("ABE"), "anova", 0.10,
    repeated = logical(0), has_fda = logical(0)
  )
  expect_no_match(cap_empty, "lmerTest::lmer", fixed = TRUE)
})

test_that("BE assessment rejects mixed or partially missing units within one endpoint", {
  skip_if_no_be_mixed()
  base <- generate_be_replicate(16, seed = 20240501, design = "2x2")
  d_ok <- be_replicate_long(base, "auclast", units = "mg/L")

  # Reference ng/mL, test ug/mL -> pknca_error_be_units_mixed naming endpoint and units
  d_mixed <- d_ok
  d_mixed$PPORRES[d_mixed$treatment == "T"] <-
    d_mixed$PPORRES[d_mixed$treatment == "T"] / 1000
  d_mixed$PPORRESU <- ifelse(d_mixed$treatment == "T", "ug/mL", "ng/mL")
  err_mixed <- expect_error(
    be_assess(d_mixed, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_mixed"
  )
  expect_false(inherits(err_mixed, "pknca_error_be_units_partial_missing"))
  expect_match(conditionMessage(err_mixed), "auclast", fixed = TRUE)
  expect_match(conditionMessage(err_mixed), "ng/mL", fixed = TRUE)
  expect_match(conditionMessage(err_mixed), "ug/mL", fixed = TRUE)
  # Each unit is quoted, so units differing only by spaces are distinguishable
  d_space <- d_ok
  d_space$PPORRESU[d_space$treatment == "T"] <- " mg/L"
  err_space <- expect_error(
    be_assess(d_space, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_mixed"
  )
  expect_match(conditionMessage(err_space), "(' mg/L', 'mg/L')", fixed = TRUE)

  # A blank unit is a missing unit
  d_blank <- d_ok
  d_blank$PPORRESU[1] <- ""
  err_blank <- expect_error(
    be_assess(d_blank, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_partial_missing"
  )
  expect_match(conditionMessage(err_blank), "1 row", fixed = TRUE)
  d_all_blank <- d_ok
  d_all_blank$PPORRESU <- ""
  expect_warning(
    res_all_blank <- be_assess(
      d_all_blank, "treatment", "R", "auclast", regulator = "ABE"
    ),
    class = "pknca_warning_be_units_missing"
  )
  expect_true("units" %in% names(res_all_blank))
  expect_identical(res_all_blank$units, NA_character_)

  # Mixed distinct non-NA units plus an NA row -> pknca_error_be_units_mixed
  d_mixed_na <- d_mixed
  d_mixed_na$PPORRESU[1] <- NA_character_
  expect_error(
    be_assess(d_mixed_na, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_mixed"
  )

  # One NA unit among mg/L rows -> pknca_error_be_units_partial_missing
  # inheriting pknca_error_be_units_mixed, naming endpoint and count (1)
  d_partial <- d_ok
  d_partial$PPORRESU[1] <- NA_character_
  err_partial <- expect_error(
    be_assess(d_partial, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_partial_missing"
  )
  expect_s3_class(err_partial, "pknca_error_be_units_mixed")
  expect_match(conditionMessage(err_partial), "auclast", fixed = TRUE)
  expect_match(conditionMessage(err_partial), "mg/L", fixed = TRUE)
  expect_match(conditionMessage(err_partial), "1 row", fixed = TRUE)

  # Multiple NA rows report the exact missing count
  d_partial3 <- d_ok
  d_partial3$PPORRESU[c(1, 3, 5)] <- NA_character_
  err_partial3 <- expect_error(
    be_assess(d_partial3, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_partial_missing"
  )
  expect_match(conditionMessage(err_partial3), "3 row", fixed = TRUE)

  # Consistent units succeed and preserve the unit string
  res_ok <- be_assess(d_ok, "treatment", "R", "auclast", regulator = "ABE")
  expect_identical(res_ok$units, "mg/L")

  # Different units across two endpoints succeed, keeping each endpoint's unit
  d_two <- rbind(
    be_replicate_long(base, "cmax", units = "mg/L"),
    be_replicate_long(base, "auclast", units = "h*mg/L")
  )
  res_two <- be_assess(
    d_two, "treatment", "R", c("cmax", "auclast"), regulator = "ABE"
  )
  expect_identical(res_two$endpoint, c("cmax", "auclast"))
  expect_identical(res_two$units, c("mg/L", "h*mg/L"))

  # All NA units emit the renamed warning and match the consistent-unit result
  d_all_na <- d_ok
  d_all_na$PPORRESU <- NA_character_
  expect_warning(
    res_all_na <- be_assess(
      d_all_na, "treatment", "R", "auclast", regulator = "ABE"
    ),
    class = "pknca_warning_be_units_missing"
  )
  expect_true("units" %in% names(res_all_na))
  expect_identical(res_all_na$units, NA_character_)
  expect_equal(res_all_na$gmr_percent, res_ok$gmr_percent, tolerance = 1e-12)
  expect_equal(res_all_na$ci_lower, res_ok$ci_lower, tolerance = 1e-12)
  expect_equal(res_all_na$ci_upper, res_ok$ci_upper, tolerance = 1e-12)
  expect_identical(res_all_na$pass, res_ok$pass)

  # Same errors through be_compare(), be_fit_models(), be_dataset(), and
  # direct be_fit_model_single()
  expect_error(
    be_compare(
      d_mixed, "treatment", "R", "auclast", regulators = c("ABE", "descriptive")
    ),
    class = "pknca_error_be_units_mixed"
  )
  expect_error(
    be_compare(
      d_partial, "treatment", "R", "auclast",
      regulators = c("ABE", "descriptive")
    ),
    class = "pknca_error_be_units_partial_missing"
  )
  expect_error(
    be_fit_models(d_mixed, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_mixed"
  )
  expect_error(
    be_dataset(d_mixed, "treatment", "R", "auclast"),
    class = "pknca_error_be_units_mixed"
  )
  ds_ok <- be_dataset(d_ok, "treatment", "R", "auclast")
  ds_ep_mixed <- ds_ok$data
  ds_ep_mixed$.units[1] <- "ug/mL"
  expect_error(
    be_fit_model_single(ds_ep_mixed, model_type = "anova", scaling = FALSE),
    class = "pknca_error_be_units_mixed"
  )
  ds_ep_partial <- ds_ok$data
  ds_ep_partial$.units[1] <- NA_character_
  expect_error(
    be_fit_model_single(ds_ep_partial, model_type = "anova", scaling = FALSE),
    class = "pknca_error_be_units_partial_missing"
  )

  # Degenerate inputs to .be_endpoint_unit()
  expect_identical(.be_endpoint_unit(NULL, "auclast"), NA_character_)
  expect_identical(.be_endpoint_unit(character(0), "auclast"), NA_character_)
  expect_identical(.be_endpoint_unit(NA_character_, "auclast"), NA_character_)
  expect_identical(
    .be_endpoint_unit(c(NA_character_, NA_character_), "auclast"),
    NA_character_
  )
  expect_identical(.be_endpoint_unit("mg/L", "auclast"), "mg/L")
})

test_that("sparse bootstrap BE path rejects mixed or partially missing units", {
  d_serial <- data.frame(
    time = rep(c(0, 1, 2, 4, 8, 24), each = 3),
    conc = c(0, 0, 0, 5, 6, 4, 8, 7, 9, 6, 5, 7, 3, 2.5, 3.5, 0.6, 0.4, 0.5)
  )
  d_serial$animal <- seq_len(nrow(d_serial))
  d_mixed <- rbind(
    data.frame(d_serial, treatment = "R", concu = "ng/mL"),
    data.frame(
      time = d_serial$time, conc = d_serial$conc * 1.1 / 1000,
      animal = d_serial$animal, treatment = "T", concu = "ug/mL"
    )
  )
  o_conc_mixed <- PKNCAconc(
    d_mixed, conc ~ time | treatment + animal,
    concu = "concu", timeu = "hr", sparse = TRUE
  )
  o_boot_mixed <- sparse_bootstrap(
    o_conc_mixed, n_boot = 5, seed = 1, paired = "treatment"
  )
  d_int <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE)
  o_nca_mixed <- suppressMessages(
    pk.nca(PKNCAdata(o_boot_mixed, intervals = d_int))
  )
  expect_s3_class(o_nca_mixed, "PKNCAresults_sparse_bootstrap")
  err_boot <- expect_error(
    be_assess(o_nca_mixed, "treatment", "R", endpoints = "auclast"),
    class = "pknca_error_be_units_mixed"
  )
  expect_match(conditionMessage(err_boot), "auclast", fixed = TRUE)
  expect_match(conditionMessage(err_boot), "hr*ng/mL", fixed = TRUE)
  expect_match(conditionMessage(err_boot), "hr*ug/mL", fixed = TRUE)
  expect_error(
    be_compare(
      o_nca_mixed, "treatment", "R", endpoints = "auclast",
      regulators = c("ABE", "descriptive")
    ),
    class = "pknca_error_be_units_mixed"
  )

  # Consistent units succeed, and partially missing units abort
  d_unif <- d_mixed
  d_unif$conc[d_unif$treatment == "T"] <- d_serial$conc * 1.1
  d_unif$concu <- "ng/mL"
  o_conc_unif <- PKNCAconc(
    d_unif, conc ~ time | treatment + animal,
    concu = "concu", timeu = "hr", sparse = TRUE
  )
  o_boot_unif <- sparse_bootstrap(
    o_conc_unif, n_boot = 5, seed = 1, paired = "treatment"
  )
  o_nca_unif <- suppressMessages(
    pk.nca(PKNCAdata(o_boot_unif, intervals = d_int))
  )
  res_boot <- be_assess(
    o_nca_unif, "treatment", "R", endpoints = c("cmax", "auclast")
  )
  expect_identical(res_boot$units, c("ng/mL", "hr*ng/mL"))

  o_nca_partial <- o_nca_unif
  idx_auc <- which(o_nca_partial$result$PPTESTCD == "auclast")[1]
  o_nca_partial$result$PPORRESU[idx_auc] <- NA_character_
  err_boot_partial <- expect_error(
    be_assess(o_nca_partial, "treatment", "R", endpoints = "auclast"),
    class = "pknca_error_be_units_partial_missing"
  )
  expect_s3_class(err_boot_partial, "pknca_error_be_units_mixed")
  expect_match(conditionMessage(err_boot_partial), "1 row", fixed = TRUE)
})

test_that("be_dataset() and be_assess() warn on non-positive values and error on unusable reference or missing test levels", {
  set.seed(123)
  nsub <- 24L
  seqs <- rep(c("RT", "TR"), length.out = nsub)
  subj_effect <- stats::rnorm(nsub, sd = 0.3)
  rows <- vector("list", nsub)
  for (i in seq_len(nsub)) {
    forms <- if (seqs[i] == "RT") c("R", "T") else c("T", "R")
    mu <- log(100) + subj_effect[i]
    rows[[i]] <- data.frame(
      subject = i, sequence = seqs[i], period = c(1L, 2L), form = forms,
      PPTESTCD = "auclast", PPORRES = exp(mu + stats::rnorm(2, sd = 0.1)),
      PPORRESU = "h*ng/mL"
    )
  }
  d <- do.call(rbind, rows)

  # All-NA reference and all-zero reference/dataset stop with pknca_error_be_reference_unusable
  d_ref_na <- d
  d_ref_na$PPORRES[d_ref_na$form == "R"] <- NA_real_
  err_ref_na <- expect_error(
    be_assess(d_ref_na, "form", "R", "auclast"),
    class = "pknca_error_be_reference_unusable"
  )
  expect_s3_class(err_ref_na, "pknca_error_be_not_estimable")

  d_ref_zero <- d
  d_ref_zero$PPORRES[d_ref_zero$form == "R"] <- 0
  expect_error(
    expect_warning(
      be_assess(d_ref_zero, "form", "R", "auclast"),
      class = "pknca_warning_be_nonpositive_dropped",
      regexp = "24"
    ),
    class = "pknca_error_be_reference_unusable"
  )

  d_all_zero <- d
  d_all_zero$PPORRES <- 0
  expect_error(
    expect_warning(
      be_assess(d_all_zero, "form", "R", "auclast"),
      class = "pknca_warning_be_nonpositive_dropped",
      regexp = "48"
    ),
    class = "pknca_error_be_reference_unusable"
  )

  d_all_na <- d
  d_all_na$PPORRES <- NA_real_
  expect_error(
    be_assess(d_all_na, "form", "R", "auclast"),
    class = "pknca_error_be_reference_unusable"
  )

  # No test levels (only reference rows, all-NA test arm, or single-row data)
  d_ref_only <- d[d$form == "R", ]
  err_no_test <- expect_error(
    be_assess(d_ref_only, "form", "R", "auclast"),
    class = "pknca_error_be_no_test_levels"
  )
  expect_s3_class(err_no_test, "pknca_error_be_not_estimable")

  d_test_na <- d
  d_test_na$PPORRES[d_test_na$form == "T"] <- NA_real_
  expect_error(
    be_assess(d_test_na, "form", "R", "auclast"),
    class = "pknca_error_be_no_test_levels"
  )
  expect_error(
    be_dataset(d[1L, ], "form", "R", "auclast"),
    class = "pknca_error_be_no_test_levels"
  )

  # Non-default min_replicates on non-bootstrap inputs is a classed error
  expect_error(
    be_assess(d, "form", "R", "auclast", min_replicates = 0.5),
    class = "pknca_error_be_min_replicates_not_bootstrap"
  )
  expect_no_warning(
    expect_error(
      be_compare(
        d, "form", "R", "auclast",
        regulators = c("ABE", "descriptive"), min_replicates = 0.5
      ),
      class = "pknca_error_be_min_replicates_not_bootstrap"
    )
  )

  skip_if_no_be_mixed()

  # Subject 2 with T = 0 warns on the dropped non-positive row, then excludes
  # subject 2 (who now lacks T) before fitting the crossover model, giving GMR
  # 100.82.
  res_base <- be_assess(d, "form", "R", "auclast")
  expect_equal(round(res_base$gmr_percent, 2), 101.15)
  d_t0 <- d
  d_t0$PPORRES[d_t0$subject == 2L & d_t0$form == "T"] <- 0
  expect_message(
    expect_warning(
      res_t0 <- be_assess(d_t0, "form", "R", "auclast"),
      class = "pknca_warning_be_nonpositive_dropped",
      regexp = "1"
    ),
    class = "pknca_message_be_incomplete_subjects"
  )
  expect_equal(round(res_t0$gmr_percent, 2), 100.82)

  # Non-positive value in an unrequested endpoint does not warn
  d_extra <- rbind(
    d,
    data.frame(
      subject = 1L, sequence = "RT", period = 1L, form = "R",
      PPTESTCD = "tlag", PPORRES = 0, PPORRESU = "hr"
    )
  )
  expect_no_warning(be_assess(d_extra, "form", "R", "auclast"))

  # Any min_replicates on non-bootstrap inputs is an error, including the
  # value that is the bootstrap default
  expect_error(
    be_assess(d, "form", "R", "auclast", min_replicates = 0.9),
    class = "pknca_error_be_min_replicates_not_bootstrap"
  )
  expect_error(
    be_assess(d, "form", "R", "auclast", min_replicates = 0.8),
    class = "pknca_error_be_min_replicates_not_bootstrap"
  )

  # be_compare() collapses repeated pknca_warning_be_nonpositive_dropped warnings
  warns <- testthat::capture_warnings(
    be_compare(
      d_t0, "form", "R", "auclast", regulators = c("ABE", "descriptive")
    )
  )
  expect_length(warns, 1L)
  expect_match(warns, "Dropped 1 non-positive", fixed = TRUE)
})

# Unified fixed-effects ANOVA fitting ----------------------------------------

be_anova_baseline_specs <- function() {
  list(
    crossover_2x2 = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 16, seed = 20261221, design = "2x2"),
        "auclast"
      ),
      endpoint = "auclast",
      regulator = "ABE",
      scaling = FALSE,
      covariates = NULL,
      needs_mixed = TRUE
    ),
    replicate_full = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 24, seed = 20261222, design = "full"),
        "cmax"
      ),
      endpoint = "cmax",
      regulator = "EMA",
      scaling = TRUE,
      covariates = NULL,
      needs_mixed = TRUE
    ),
    replicate_partial = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 24, seed = 20261223, design = "partial"),
        "cmax"
      ),
      endpoint = "cmax",
      regulator = "EMA",
      scaling = TRUE,
      covariates = NULL,
      needs_mixed = TRUE
    ),
    parallel_2arm = list(
      data = generate_be_parallel(
        n_per_arm = 15, seed = 20261224,
        effect = c(R = 0, T1 = log(1.08)),
        sd = c(R = 0.22, T1 = 0.30)
      ),
      endpoint = "auclast",
      regulator = "ABE",
      scaling = FALSE,
      covariates = NULL,
      needs_mixed = FALSE
    ),
    parallel_3arm = list(
      data = generate_be_parallel(n_per_arm = 20, seed = 20261225),
      endpoint = "auclast",
      regulator = "ABE",
      scaling = FALSE,
      covariates = NULL,
      needs_mixed = FALSE
    ),
    parallel_3arm_cov = list(
      data = generate_be_parallel(n_per_arm = 20, seed = 20261225),
      endpoint = "auclast",
      regulator = "ABE",
      scaling = FALSE,
      covariates = "WT",
      needs_mixed = FALSE
    ),
    williams_3arm = list(
      data = generate_be_williams(nsub = 18, seed = 20261226),
      endpoint = "auclast",
      regulator = "ABE",
      scaling = FALSE,
      covariates = NULL,
      needs_mixed = TRUE
    )
  )
}

# Compare two BE data frames column by column.  Defaults to `tolerance = NULL`
# (`expect_identical()`) for same-computation checks; pass a numeric tolerance
# when comparing against decimal fixtures subject to cross-platform BLAS/LAPACK
# and REML optimizer rounding.
be_expect_df_equal <- function(actual, expected, tolerance = NULL,
                               label = NULL) {
  expect_identical(names(actual), names(expected), label = label)
  expect_identical(nrow(actual), nrow(expected), label = label)
  for (col in names(expected)) {
    col_label <- paste(label, col, sep = "$")
    if (!is.null(tolerance) && is.numeric(expected[[col]])) {
      expect_equal(
        actual[[col]], expected[[col]],
        tolerance = tolerance,
        label = col_label
      )
    } else {
      expect_identical(actual[[col]], expected[[col]], label = col_label)
    }
  }
}

# Compare two single-row (or matched) BE data frames on every column outside
# `exclude_cols`.  Pairwise and two-arm-only runs execute identical code on
# identical rows, so `tolerance = NULL` (the default) uses `expect_identical()`.
be_expect_cols_match <- function(actual, expected, exclude_cols = character(),
                                 tolerance = NULL, label = NULL) {
  cols <- setdiff(names(expected), exclude_cols)
  expect_true(all(cols %in% names(actual)), label = label)
  for (col in cols) {
    col_label <- paste(label, col, sep = "$")
    if (!is.null(tolerance) && is.numeric(expected[[col]])) {
      expect_equal(
        actual[[col]], expected[[col]],
        tolerance = tolerance, label = col_label
      )
    } else {
      expect_identical(actual[[col]], expected[[col]], label = col_label)
    }
  }
}

be_counting_anova_fit <- function(work,
                                  reference_value = levels(work$.trt)[1],
                                  context = NULL,
                                  call_state = NULL,
                                  real_anova_fit = NULL) {
  call_state$n_calls <- call_state$n_calls + 1L
  real_anova_fit(
    work,
    reference_value = reference_value,
    context = context
  )
}

test_that("fixed-effects ANOVA matches pinned reference fixtures across designs", {
  skip_if_not_installed("emmeans")
  # be-anova-baseline.R holds two-arm results and, for three-arm designs, the
  # pairwise ratio, CI, and df together with the arm means of an all-arm fit.
  baseline <- dget(testthat::test_path("fixtures", "be-anova-baseline.R"))
  # be-anova-pairwise-3arm.R holds full pairwise results for three-arm designs.
  pairwise_3arm <- dget(
    testthat::test_path("fixtures", "be-anova-pairwise-3arm.R")
  )
  specs <- be_anova_baseline_specs()
  expect_identical(names(specs), names(baseline))
  two_arm_names <- c(
    "crossover_2x2", "replicate_full", "replicate_partial", "parallel_2arm"
  )
  three_arm_names <- c("parallel_3arm", "parallel_3arm_cov", "williams_3arm")
  expect_identical(names(pairwise_3arm), three_arm_names)

  has_mixed <-
    requireNamespace("lme4", quietly = TRUE) &&
    requireNamespace("lmerTest", quietly = TRUE)

  # Arm geometric means and their limits come from iterative REML optimization
  # in lmer, whose last digits vary across BLAS/LAPACK implementations and R
  # versions.
  fixture_tol <- 1e-8

  # Two-arm designs match the pinned two-arm results in be-anova-baseline.R
  # (excluding the comparison column).
  for (nm in two_arm_names) {
    spec <- specs[[nm]]
    if (spec$needs_mixed && !has_mixed) {
      next
    }
    actual_assess <- be_assess(
      spec$data, "treatment", "R", spec$endpoint,
      regulator = spec$regulator, model_type = "anova",
      covariates = spec$covariates
    )
    expect_identical(actual_assess$comparison, "pairwise", label = nm)
    actual_df <- as.data.frame(actual_assess)
    be_expect_df_equal(
      actual_df[, setdiff(names(actual_df), "comparison"), drop = FALSE],
      baseline[[nm]]$assess,
      tolerance = fixture_tol, label = paste0(nm, ":assess")
    )
    expect_identical(
      attr(actual_assess, "caption"), baseline[[nm]]$caption,
      label = paste0(nm, ":caption")
    )

    ds <- be_dataset(
      spec$data, "treatment", "R", spec$endpoint,
      covariates = spec$covariates
    )
    fit <- be_fit_model_single(ds$data, "anova", scaling = spec$scaling)
    actual_param <- be_extract_param(fit, ds$data, alpha = 0.10)
    be_expect_df_equal(
      as.data.frame(actual_param), baseline[[nm]]$param,
      tolerance = fixture_tol, label = paste0(nm, ":param")
    )
  }

  # Three-arm designs match the pinned pairwise results in
  # be-anova-pairwise-3arm.R (both be_assess() and direct
  # be_fit_model_single()/be_extract_param()), match direct two-arm-only calls
  # bit-for-bit, and match the pairwise ratio, CI, and df in
  # be-anova-baseline.R; comparison = "all_arms" matches the arm means of an
  # all-arm fit in be-anova-baseline.R.
  for (nm in three_arm_names) {
    spec <- specs[[nm]]
    if (spec$needs_mixed && !has_mixed) {
      next
    }
    actual_assess <- be_assess(
      spec$data, "treatment", "R", spec$endpoint,
      regulator = spec$regulator, model_type = "anova",
      covariates = spec$covariates
    )
    be_expect_df_equal(
      as.data.frame(actual_assess), pairwise_3arm[[nm]]$assess,
      tolerance = fixture_tol, label = paste0(nm, ":assess")
    )
    expect_identical(
      attr(actual_assess, "caption"), pairwise_3arm[[nm]]$caption,
      label = paste0(nm, ":caption")
    )

    ds <- be_dataset(
      spec$data, "treatment", "R", spec$endpoint,
      covariates = spec$covariates
    )
    fit <- be_fit_model_single(ds$data, "anova", scaling = spec$scaling)
    actual_param <- be_extract_param(fit, ds$data, alpha = 0.10)
    be_expect_df_equal(
      as.data.frame(actual_param), pairwise_3arm[[nm]]$param,
      tolerance = fixture_tol, label = paste0(nm, ":param")
    )

    # Cross-check against direct two-arm-only calls and the pinned three-arm
    # values in be-anova-baseline.R.
    for (tl in c("T1", "T2")) {
      d_sub <- spec$data[spec$data$treatment %in% c("R", tl), , drop = FALSE]
      sub_assess <- be_assess(
        d_sub, "treatment", "R", spec$endpoint,
        regulator = spec$regulator, model_type = "anova",
        covariates = spec$covariates
      )
      row_a <- as.data.frame(actual_assess)[actual_assess$test == tl, , drop = FALSE]
      be_expect_cols_match(row_a, as.data.frame(sub_assess), label = paste(nm, "assess", tl))
      ds_sub <- be_dataset(
        d_sub, "treatment", "R", spec$endpoint,
        covariates = spec$covariates
      )
      sub_param <- be_extract_param(
        be_fit_model_single(ds_sub$data, "anova", scaling = spec$scaling),
        ds_sub$data, alpha = 0.10
      )
      row_p <- actual_param[actual_param$test == tl, , drop = FALSE]
      be_expect_cols_match(row_p, sub_param, label = paste(nm, "param", tl))
    }

    expect_equal(
      actual_assess$gmr_percent, baseline[[nm]]$assess$gmr_percent,
      tolerance = fixture_tol, label = paste0(nm, ":baseline_gmr")
    )
    expect_equal(
      actual_assess$ci_lower, baseline[[nm]]$assess$ci_lower,
      tolerance = fixture_tol, label = paste0(nm, ":baseline_ci_lower")
    )
    expect_equal(
      actual_assess$ci_upper, baseline[[nm]]$assess$ci_upper,
      tolerance = fixture_tol, label = paste0(nm, ":baseline_ci_upper")
    )
    expect_identical(
      actual_param$model_df, baseline[[nm]]$param$model_df,
      label = paste0(nm, ":baseline_df")
    )
    all_assess <- be_assess(
      spec$data, "treatment", "R", spec$endpoint,
      regulator = spec$regulator, model_type = "anova",
      covariates = spec$covariates, comparison = "all_arms"
    )
    be_assert_arm_cols_equal(
      all_assess, baseline[[nm]]$assess,
      tolerance = fixture_tol, label = paste0(nm, ":baseline_all_arms_gm")
    )
  }
})

test_that("be_fit_model_single anova and isc preserve fit$model and degenerate-arm failure stage", {
  # Expected fit$model: lm(.logval ~ [.sequence] + [.period] + .trt + covariates)
  cases <- list(
    crossover_2x2 = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 16, seed = 20261221, design = "2x2"),
        "auclast"
      ),
      endpoint = "auclast",
      covariates = NULL,
      formula = .logval ~ .sequence + .period + .trt,
      model_types = c("anova", "isc")
    ),
    replicate_full = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 24, seed = 20261222, design = "full"),
        "cmax"
      ),
      endpoint = "cmax",
      covariates = NULL,
      formula = .logval ~ .sequence + .period + .trt,
      model_types = c("anova", "isc")
    ),
    replicate_partial = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 24, seed = 20261223, design = "partial"),
        "cmax"
      ),
      endpoint = "cmax",
      covariates = NULL,
      formula = .logval ~ .sequence + .period + .trt,
      model_types = c("anova", "isc")
    ),
    parallel_2arm = list(
      data = generate_be_parallel(
        n_per_arm = 15, seed = 20261224,
        effect = c(R = 0, T1 = log(1.08)),
        sd = c(R = 0.22, T1 = 0.30)
      ),
      endpoint = "auclast",
      covariates = NULL,
      formula = .logval ~ .trt,
      model_types = c("anova", "isc")
    ),
    parallel_2arm_cov = list(
      data = generate_be_parallel(
        n_per_arm = 15, seed = 20261224,
        effect = c(R = 0, T1 = log(1.08)),
        sd = c(R = 0.22, T1 = 0.30)
      ),
      endpoint = "auclast",
      covariates = "WT",
      formula = .logval ~ .trt + .cov_WT,
      model_types = "anova"
    )
  )

  for (nm in names(cases)) {
    cs <- cases[[nm]]
    ds <- be_dataset(
      cs$data, "treatment", "R", cs$endpoint,
      covariates = cs$covariates
    )
    d_exp <- ds$data
    d_exp$.trt <- stats::relevel(factor(as.character(d_exp$.trt)), ref = "R")
    # Assign contrast matrices so columns use level names on R 4.1+.
    stats::contrasts(d_exp$.trt) <- stats::contr.treatment(levels(d_exp$.trt))
    d_exp$.sequence <- droplevels(d_exp$.sequence)
    if (nlevels(d_exp$.sequence) >= 2L) {
      stats::contrasts(d_exp$.sequence) <-
        stats::contr.treatment(levels(d_exp$.sequence))
    }
    d_exp$.period <- droplevels(d_exp$.period)
    if (nlevels(d_exp$.period) >= 2L) {
      stats::contrasts(d_exp$.period) <-
        stats::contr.treatment(levels(d_exp$.period))
    }
    expected_lm <- stats::lm(cs$formula, data = d_exp)

    for (mt in cs$model_types) {
      lbl <- paste(nm, mt, sep = ":")
      fit <- be_fit_model_single(ds$data, mt, scaling = FALSE)
      expect_s3_class(fit$model, "lm")
      expect_identical(
        deparse(stats::formula(fit$model)),
        deparse(cs$formula),
        label = lbl
      )
      expect_identical(
        attr(stats::terms(fit$model), "term.labels"),
        attr(stats::terms(expected_lm), "term.labels"),
        label = lbl
      )
      expect_equal(
        stats::coef(fit$model),
        stats::coef(expected_lm),
        tolerance = 1e-12,
        label = lbl
      )
      expect_identical(
        fit$model$df.residual,
        expected_lm$df.residual,
        label = lbl
      )
    }
  }

  # Degenerate arm fails at extraction time rather than aborting at fit time:
  # 3-arm parallel under all_arms where reference R has all-NA .logval fits lm
  # on T1/T2, then aborts in be_extract_param().
  d_par3 <- generate_be_parallel(n_per_arm = 10, seed = 20261225)
  ds_deg <- be_dataset(d_par3, "treatment", "R", "auclast")$data
  ds_deg$.logval[ds_deg$.trt == "R"] <- NA_real_
  fit_deg <- suppressWarnings(
    be_fit_model_single(ds_deg, "anova", scaling = FALSE, comparison = "all_arms")
  )
  expect_s3_class(fit_deg$model, "lm")
  expect_identical(attr(stats::terms(fit_deg$model), "term.labels"), ".trt")
  expect_error(
    be_extract_param(fit_deg, ds_deg, alpha = 0.10, comparison = "all_arms"),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_error(
    be_extract_param(fit_deg, ds_deg, alpha = 0.10, comparison = "all_arms"),
    class = "pknca_error_be_not_estimable"
  )

  # Single-sequence 2x2 crossover (treatment aliased with period) fits at fit
  # time with .logval ~ .period + .trt and fails at extraction time without
  # emitting the period-aliasing warning.
  d_1seq <- be_replicate_long(
    generate_be_replicate(nsub = 16, seed = 20261221, design = "2x2"),
    "auclast"
  )
  d_1seq <- d_1seq[d_1seq$sequence == "TR", , drop = FALSE]
  ds_1seq <- be_dataset(d_1seq, "treatment", "R", "auclast")$data
  expect_no_warning(
    fit_1seq <- be_fit_model_single(ds_1seq, "anova", scaling = FALSE)
  )
  expect_identical(
    attr(stats::terms(fit_1seq$model), "term.labels"),
    c(".period", ".trt")
  )
  expect_no_warning(
    expect_error(
      be_extract_param(fit_1seq, ds_1seq, alpha = 0.10),
      class = "pknca_error_be_trt_not_estimable"
    )
  )
  expect_no_warning(
    expect_error(
      be_extract_param(fit_1seq, ds_1seq, alpha = 0.10),
      class = "pknca_error_be_not_estimable"
    )
  )
})

test_that("two-arm parallel reuses fit$model while crossover, replicate, and multi-arm call .be_anova_fit", {
  skip_if_no_be_mixed()
  real_anova_fit <- .be_anova_fit

  # Two-arm single-period parallel (with and without covariate) reuses
  # fit$model, so .be_anova_fit() is not called during extraction.
  d_par2 <- generate_be_parallel(
    n_per_arm = 15, seed = 20261224,
    effect = c(R = 0, T1 = log(1.08)),
    sd = c(R = 0.22, T1 = 0.30)
  )
  for (cov_spec in list(NULL, "WT")) {
    ds <- be_dataset(
      d_par2, "treatment", "R", "auclast",
      covariates = cov_spec
    )
    call_state <- new.env(parent = emptyenv())
    call_state$n_calls <- 0L
    spy <- be_bind_fit_single_spy(
      be_counting_anova_fit,
      call_state = call_state,
      real_anova_fit = real_anova_fit
    )
    local_mocked_bindings(.be_anova_fit = spy)
    fit <- be_fit_model_single(ds$data, "anova", scaling = FALSE)
    expect_true(.be_anova_model_matches(fit$model, ds$data))
    p <- be_extract_param(fit, ds$data, alpha = 0.10)
    expect_identical(call_state$n_calls, 0L)
    expect_true(is.finite(p$model_gmr_percent))
  }

  # Two-arm parallel with distinct period per arm has `.period` in fit$model,
  # so it does not reuse fit$model and calls .be_anova_fit() once.
  d_par2_2per <- d_par2
  d_par2_2per$period <- ifelse(d_par2_2per$treatment == "R", 1L, 2L)
  ds_par2_2per <- be_dataset(d_par2_2per, "treatment", "R", "auclast")
  call_state <- new.env(parent = emptyenv())
  call_state$n_calls <- 0L
  spy <- be_bind_fit_single_spy(
    be_counting_anova_fit,
    call_state = call_state,
    real_anova_fit = real_anova_fit
  )
  local_mocked_bindings(.be_anova_fit = spy)
  fit_2per <- be_fit_model_single(ds_par2_2per$data, "anova", scaling = FALSE)
  expect_false(.be_anova_model_matches(fit_2per$model, ds_par2_2per$data))
  p_2per <- be_extract_param(fit_2per, ds_par2_2per$data, alpha = 0.10)
  expect_identical(call_state$n_calls, 1L)
  expect_true(is.finite(p_2per$model_gmr_percent))

  # Two-arm crossover and replicate designs have `.sequence` (not `.subject`)
  # in fit$model, so extraction uses the non-reuse path (.be_anova_fit once).
  repeated_two_arm <- list(
    crossover_2x2 = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 16, seed = 20261221, design = "2x2"),
        "auclast"
      ),
      endpoint = "auclast"
    ),
    replicate_full = list(
      data = be_replicate_long(
        generate_be_replicate(nsub = 24, seed = 20261222, design = "full"),
        "cmax"
      ),
      endpoint = "cmax"
    )
  )
  for (nm in names(repeated_two_arm)) {
    tc <- repeated_two_arm[[nm]]
    ds <- be_dataset(tc$data, "treatment", "R", tc$endpoint)
    call_state <- new.env(parent = emptyenv())
    call_state$n_calls <- 0L
    spy <- be_bind_fit_single_spy(
      be_counting_anova_fit,
      call_state = call_state,
      real_anova_fit = real_anova_fit
    )
    local_mocked_bindings(.be_anova_fit = spy)
    fit <- be_fit_model_single(ds$data, "anova", scaling = FALSE)
    expect_identical(
      attr(stats::terms(fit$model), "term.labels"),
      c(".sequence", ".period", ".trt"),
      label = nm
    )
    expect_false(.be_anova_model_matches(fit$model, ds$data), label = nm)
    p <- be_extract_param(fit, ds$data, alpha = 0.10)
    expect_identical(call_state$n_calls, 1L, label = nm)
    expect_true(is.finite(p$model_gmr_percent))
  }

  # Direct extraction on three-arm fits: parallel reuses fit$model (0 calls to
  # .be_anova_fit under both pairwise and all_arms); Williams fits a subject
  # model once per pair under pairwise (2 calls) and once under all_arms (1).
  three_arm_cases <- list(
    parallel_3arm = list(
      data = generate_be_parallel(n_per_arm = 20, seed = 20261225),
      expected_calls = c(pairwise = 0L, all_arms = 0L)
    ),
    williams_3arm = list(
      data = generate_be_williams(nsub = 18, seed = 20261226),
      expected_calls = c(pairwise = 2L, all_arms = 1L)
    )
  )
  for (nm in names(three_arm_cases)) {
    tc <- three_arm_cases[[nm]]
    ds <- be_dataset(tc$data, "treatment", "R", "auclast")
    for (comp in c("pairwise", "all_arms")) {
      call_state <- new.env(parent = emptyenv())
      call_state$n_calls <- 0L
      spy <- be_bind_fit_single_spy(
        be_counting_anova_fit,
        call_state = call_state,
        real_anova_fit = real_anova_fit
      )
      local_mocked_bindings(.be_anova_fit = spy)
      fit <- be_fit_model_single(
        ds$data, "anova", scaling = FALSE, comparison = comp
      )
      be_extract_param(fit, ds$data, alpha = 0.10, comparison = comp)
      expect_identical(
        call_state$n_calls, unname(tc$expected_calls[[comp]]),
        label = paste(nm, comp, sep = ":")
      )
    }
  }

  # When fit$model does not match ds_ep on a two-arm parallel design,
  # extraction falls back to .be_anova_fit().
  ds_par <- be_dataset(d_par2, "treatment", "R", "auclast", covariates = "WT")
  fit_par <- be_fit_model_single(ds_par$data, "anova", scaling = FALSE)
  expect_true(.be_anova_model_matches(fit_par$model, ds_par$data))
  expect_false(.be_anova_model_matches(NULL, ds_par$data))
  expect_false(.be_anova_model_matches(fit_par$model, ds_par$data[-1L, ]))
  ds_cov_changed <- ds_par$data
  ds_cov_changed$.cov_WT[1L] <- ds_cov_changed$.cov_WT[1L] + 10
  expect_false(.be_anova_model_matches(fit_par$model, ds_cov_changed))
  fit_mismatch <- be_fit_model_single(
    ds_par$data[-1L, , drop = FALSE], "anova", scaling = FALSE
  )
  expect_false(.be_anova_model_matches(fit_mismatch$model, ds_par$data))
  p_reuse <- be_extract_param(fit_par, ds_par$data, alpha = 0.10)
  p_fallback <- be_extract_param(fit_mismatch, ds_par$data, alpha = 0.10)
  expect_equal(p_fallback$model_gmr_percent, p_reuse$model_gmr_percent, tolerance = 1e-12)
  expect_equal(p_fallback$model_ci_lower, p_reuse$model_ci_lower, tolerance = 1e-12)
  expect_equal(p_fallback$model_ci_upper, p_reuse$model_ci_upper, tolerance = 1e-12)
  expect_identical(p_fallback$model_df, p_reuse$model_df)
})

test_that(".be_anova_fit handles crossover covariates through the non-reuse path and rejects degenerate inputs", {
  skip_if_no_be_mixed()
  real_anova_fit <- .be_anova_fit
  d_2x2 <- be_replicate_long(
    generate_be_replicate(nsub = 16, seed = 20261221, design = "2x2"),
    "auclast"
  )

  # Period-varying covariate in a 2x2 crossover goes through the non-reuse path
  # and matches an explicit fixed-effects lm(log ~ subject + period + trt + BASE).
  withr::local_seed(20261227)
  d_base <- d_2x2
  d_base$BASE <- stats::rnorm(nrow(d_base))
  ds_base <- be_dataset(
    d_base, "treatment", "R", "auclast",
    covariates = "BASE"
  )
  call_state <- new.env(parent = emptyenv())
  call_state$n_calls <- 0L
  spy <- be_bind_fit_single_spy(
    be_counting_anova_fit,
    call_state = call_state,
    real_anova_fit = real_anova_fit
  )
  local_mocked_bindings(.be_anova_fit = spy)
  r_base_cov <- be_assess(
    d_base, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "anova", covariates = "BASE"
  )
  expect_identical(call_state$n_calls, 1L)
  d_exp <- d_base
  d_exp$treatment <- stats::relevel(factor(as.character(d_exp$treatment)), ref = "R")
  lm_exp <- stats::lm(
    log(PPORRES) ~ subject + period + treatment + BASE,
    data = d_exp
  )
  est_exp <- unname(stats::coef(lm_exp)["treatmentT"])
  se_exp <- sqrt(stats::vcov(lm_exp)["treatmentT", "treatmentT"])
  ci_exp <- exp(est_exp + c(-1, 1) * stats::qt(0.95, lm_exp$df.residual) * se_exp) * 100
  expect_equal(r_base_cov$gmr_percent, exp(est_exp) * 100, tolerance = 1e-10)
  expect_equal(c(r_base_cov$ci_lower, r_base_cov$ci_upper), ci_exp, tolerance = 1e-10)

  # Unadjusted fit differs from period-varying covariate fit.
  r_base <- be_assess(
    d_2x2, "treatment", "R", "auclast", regulator = "ABE", model_type = "anova"
  )
  expect_false(isTRUE(all.equal(r_base_cov$gmr_percent, r_base$gmr_percent)))

  # Subject-level covariate in a 2x2 crossover also goes through the non-reuse
  # path and is absorbed by `.subject`, matching the unadjusted contrast.
  d_wt <- d_2x2
  d_wt$WT <- 60 + as.integer(d_wt$subject)
  call_state$n_calls <- 0L
  r_wt <- be_assess(
    d_wt, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "anova", covariates = "WT"
  )
  expect_identical(call_state$n_calls, 1L)
  expect_equal(
    c(r_wt$gmr_percent, r_wt$ci_lower, r_wt$ci_upper),
    c(r_base$gmr_percent, r_base$ci_lower, r_base$ci_upper),
    tolerance = 1e-10
  )

  # Three-arm Williams crossover with a period-varying covariate goes through
  # the non-reuse path once per test arm and matches explicit pairwise lm fits.
  d_will <- generate_be_williams(nsub = 18, seed = 20261226)
  withr::local_seed(20261228)
  d_will$BASE <- stats::rnorm(nrow(d_will))
  call_state$n_calls <- 0L
  r_will <- be_assess(
    d_will, "treatment", "R", "auclast",
    regulator = "ABE", model_type = "anova", covariates = "BASE"
  )
  expect_identical(call_state$n_calls, 2L)
  for (tl in c("T1", "T2")) {
    dw <- d_will[d_will$treatment %in% c("R", tl), , drop = FALSE]
    dw$subject <- factor(dw$subject)
    dw$period <- factor(dw$period)
    dw$treatment <- stats::relevel(factor(dw$treatment), ref = "R")
    lm_w <- stats::lm(
      log(PPORRES) ~ subject + period + treatment + BASE,
      data = dw
    )
    tname <- paste0("treatment", tl)
    est_w <- unname(stats::coef(lm_w)[tname])
    se_w <- sqrt(stats::vcov(lm_w)[tname, tname])
    ci_w <- exp(est_w + c(-1, 1) * stats::qt(0.95, lm_w$df.residual) * se_w) * 100
    row_w <- r_will[r_will$test == tl, , drop = FALSE]
    expect_equal(row_w$gmr_percent, exp(est_w) * 100, tolerance = 1e-10, label = tl)
    expect_equal(c(row_w$ci_lower, row_w$ci_upper), ci_w, tolerance = 1e-10, label = tl)
  }

  # A covariate aliased with sequence is rejected on the all-arm fit.
  d_seq <- d_2x2
  d_seq$SEQ_COPY <- as.character(d_seq$sequence)
  expect_error(
    be_assess(
      d_seq, "treatment", "R", "auclast",
      regulator = "ABE", model_type = "anova", covariates = "SEQ_COPY"
    ),
    class = "pknca_error_be_covariate_aliased"
  )
  expect_error(
    be_assess(
      d_seq, "treatment", "R", "auclast",
      regulator = "ABE", model_type = "anova", covariates = "SEQ_COPY"
    ),
    class = "pknca_error_be_not_estimable"
  )

  # Degenerate inputs to .be_anova_fit().
  ds <- be_dataset(d_2x2, "treatment", "R", "auclast")
  w <- ds$data
  err_empty <- expect_error(
    .be_anova_fit(w[0L, , drop = FALSE], reference_value = "R"),
    class = "pknca_error_be_trt_not_estimable"
  )
  expect_s3_class(err_empty, "pknca_error_be_not_estimable")
  expect_error(
    .be_anova_fit(w[0L, , drop = FALSE], reference_value = "R"),
    class = "pknca_error_be_not_estimable"
  )

  w_na <- w
  w_na$.logval <- NA_real_
  expect_error(
    .be_anova_fit(w_na, reference_value = "R"),
    class = "pknca_error_be_trt_not_estimable"
  )

  expect_error(
    .be_anova_fit(w[1L, , drop = FALSE], reference_value = "R"),
    class = "pknca_error_be_trt_not_estimable"
  )

  expect_error(
    .be_anova_fit(w, reference_value = "MISSING"),
    class = "pknca_error_be_trt_not_estimable"
  )

  expect_error(
    .be_anova_fit(w, reference_value = NA_character_),
    class = "pknca_error_be_trt_not_estimable"
  )

  expect_error(
    .be_anova_fit(w[w$.trt == "R", , drop = FALSE], reference_value = "R"),
    class = "pknca_error_be_trt_not_estimable"
  )
})

# Multi-arm pairwise vs all_arms comparisons (ICH M13A section 2.2.3) ---------

# Deterministic 6-period, 3-arm full replicate crossover (each subject receives
# R, T1, and T2 twice) with arm-specific within-subject variability.
be_generate_3arm_replicate <- function(nsub = 18L, seed = 20261229L,
                                       effect = c(R = 0, T1 = log(1.06), T2 = log(0.92)),
                                       cv = c(R = 0.42, T1 = 0.36, T2 = 0.25),
                                       bsv = 0.35, mu = log(100),
                                       endpoint = "cmax") {
  withr::local_seed(seed)
  seqs <- list(
    c("R", "T1", "T2", "R", "T1", "T2"),
    c("T1", "T2", "R", "T1", "T2", "R"),
    c("T2", "R", "T1", "T2", "R", "T1")
  )
  sw <- sqrt(log(cv^2 + 1))
  b <- stats::rnorm(nsub, sd = bsv)
  rows <- vector("list", nsub)
  for (i in seq_len(nsub)) {
    trts <- seqs[[(i - 1L) %% length(seqs) + 1L]]
    rows[[i]] <- data.frame(
      subject = i,
      sequence = paste(trts, collapse = "-"),
      period = seq_along(trts),
      treatment = trts,
      PPTESTCD = endpoint,
      PPORRES = exp(
        mu + effect[trts] + b[i] + stats::rnorm(length(trts), sd = sw[trts])
      ),
      PPORRESU = if (endpoint == "cmax") "ng/mL" else "h*ng/mL"
    )
  }
  do.call(rbind, rows)
}

test_that("comparison argument validation signals pknca_error_be_comparison_invalid", {
  d <- generate_be_parallel()
  invalid_vals <- list(
    "invalid", "pair", "", NA_character_, NA, NULL, 1,
    character(0), c("all_arms", "pairwise"), c("pairwise", "other")
  )
  for (bad in invalid_vals) {
    lbl <- paste(deparse(bad), collapse = "")
    expect_error(
      be_assess(d, "treatment", "R", "auclast", comparison = bad),
      class = "pknca_error_be_comparison_invalid",
      label = paste0("be_assess:", lbl)
    )
    expect_error(
      be_fit_models(d, "treatment", "R", "auclast", comparison = bad),
      class = "pknca_error_be_comparison_invalid",
      label = paste0("be_fit_models:", lbl)
    )
    expect_error(
      be_within_var(
        d, "PPORRES", "subject", "period", "treatment", "R",
        comparison = bad
      ),
      class = "pknca_error_be_comparison_invalid",
      label = paste0("be_within_var:", lbl)
    )
    expect_no_warning(
      expect_error(
        be_compare(
          d, "treatment", "R", "auclast",
          regulators = c("ABE", "descriptive"), comparison = bad
        ),
        class = "pknca_error_be_comparison_invalid",
        label = paste0("be_compare:", lbl)
      )
    )
  }

  # be_table() accepts NA_character_ (default), "pairwise", and "all_arms", and
  # rejects invalid strings with pknca_error_be_comparison_invalid.
  skip_if_not_installed("emmeans")
  ds <- be_dataset(d, "treatment", "R", "auclast")
  p <- be_extract_param(be_fit_model_single(ds$data, "anova", scaling = FALSE), ds$data)
  p$endpoint <- "auclast"
  expect_identical(be_table(p, "ABE")$comparison, c(NA_character_, NA_character_))
  expect_identical(
    be_table(p, "ABE", comparison = "pairwise")$comparison,
    c("pairwise", "pairwise")
  )
  expect_identical(
    be_table(p, "ABE", comparison = "all_arms")$comparison,
    c("all_arms", "all_arms")
  )
  expect_error(
    be_table(p, "ABE", comparison = "bad"),
    class = "pknca_error_be_comparison_invalid"
  )
})

test_that("3-arm parallel pairwise matches 2-arm subsets and all_arms matches 3-arm fits", {
  skip_if_not_installed("emmeans")
  d <- generate_be_parallel(n_per_arm = 20, seed = 20261225)

  for (cov_spec in list(NULL, "WT")) {
    cov_lbl <- if (is.null(cov_spec)) "nocov" else "WT"
    for (mt in c("anova", "gls", "isc")) {
      lbl <- paste("parallel", mt, cov_lbl, sep = ":")
      res_pw <- be_assess(
        d, "treatment", "R", "auclast",
        model_type = mt, covariates = cov_spec
      )
      expect_identical(res_pw$comparison, c("pairwise", "pairwise"), label = lbl)
      expect_identical(attr(res_pw, "comparison"), "pairwise", label = lbl)
      expect_identical(res_pw$design, c("parallel", "parallel"), label = lbl)
      expect_identical(attr(res_pw, "design"), "parallel", label = lbl)

      # Pairwise row for (R, tl) matches a direct call on R + tl data on every
      # column including `design` ("parallel"), bit-for-bit.
      for (tl in c("T1", "T2")) {
        d_sub <- d[d$treatment %in% c("R", tl), , drop = FALSE]
        res_sub <- be_assess(
          d_sub, "treatment", "R", "auclast",
          model_type = mt, covariates = cov_spec
        )
        expect_identical(res_sub$design, "parallel", label = paste(lbl, tl))
        row_pw <- as.data.frame(res_pw)[res_pw$test == tl, , drop = FALSE]
        be_expect_cols_match(
          row_pw, as.data.frame(res_sub),
          label = paste(lbl, tl)
        )
      }

      # All-arms option fits one 3-arm model and reports whole-study design.
      res_all <- be_assess(
        d, "treatment", "R", "auclast",
        model_type = mt, covariates = cov_spec, comparison = "all_arms"
      )
      expect_identical(res_all$comparison, c("all_arms", "all_arms"), label = lbl)
      expect_identical(attr(res_all, "comparison"), "all_arms", label = lbl)
      expect_identical(res_all$design, c("other", "other"), label = lbl)

      d_fit <- d
      d_fit$treatment <- stats::relevel(factor(d_fit$treatment), ref = "R")
      fml <- if (is.null(cov_spec)) log(PPORRES) ~ treatment else log(PPORRES) ~ treatment + WT
      if (mt %in% c("anova", "isc")) {
        fit_all <- stats::lm(fml, data = d_fit)
        expected_df <- if (is.null(cov_spec)) 57L else 56L
        expect_identical(fit_all$df.residual, expected_df, label = lbl)
        emm <- emmeans::emmeans(fit_all, ~treatment)
        arm <- as.data.frame(summary(emm, infer = c(TRUE, FALSE), level = 0.90))
        ctr <- as.data.frame(summary(
          emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
          infer = c(TRUE, TRUE), level = 0.90
        ))
        expect_equal(res_all$gm_reference, rep(exp(arm$emmean[1]), 2), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$gm_reference_lower, rep(exp(arm$lower.CL[1]), 2), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$gm_reference_upper, rep(exp(arm$upper.CL[1]), 2), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$gm_test, exp(arm$emmean[2:3]), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-10, label = lbl)
      } else {
        fit_all <-
          if (is.null(cov_spec)) {
            nlme::gls(
              log(PPORRES) ~ treatment,
              weights = nlme::varIdent(form = ~ 1 | treatment),
              data = d_fit
            )
          } else {
            nlme::gls(
              log(PPORRES) ~ treatment + WT,
              weights = nlme::varIdent(form = ~ 1 | treatment),
              data = d_fit
            )
          }
        emm <- emmeans::emmeans(
          fit_all, ~treatment, data = d_fit, mode = "satterthwaite"
        )
        arm <- as.data.frame(summary(emm, infer = c(TRUE, FALSE), level = 0.90))
        ctr <- as.data.frame(summary(
          emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
          infer = c(TRUE, TRUE), level = 0.90
        ))
        expect_equal(res_all$gm_reference, rep(exp(arm$emmean[1]), 2), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$gm_test, exp(arm$emmean[2:3]), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-8, label = lbl)
      }
      # Pairwise and all-arms CIs actually differ on this heteroscedastic 3-arm data.
      if (mt %in% c("anova", "isc") || !is.null(cov_spec)) {
        expect_false(
          isTRUE(all.equal(res_pw$ci_lower, res_all$ci_lower, tolerance = 1e-5)),
          label = paste0(lbl, ":differs")
        )
      }
    }
  }
})

test_that("3-arm Williams crossover pairwise matches 2-arm subsets and all_arms matches 3-arm fits", {
  skip_if_no_be_mixed()
  d <- generate_be_williams(nsub = 18, seed = 20261226)
  withr::local_seed(20261230)
  d$BASE <- stats::rnorm(nrow(d))

  for (cov_spec in list(NULL, "BASE")) {
    cov_lbl <- if (is.null(cov_spec)) "nocov" else "BASE"
    for (mt in c("anova", "lmer", "nlme", "isc")) {
      lbl <- paste("williams", mt, cov_lbl, sep = ":")
      res_pw <- be_assess(
        d, "treatment", "R", "auclast",
        model_type = mt, covariates = cov_spec
      )
      expect_identical(res_pw$comparison, c("pairwise", "pairwise"), label = lbl)
      expect_identical(attr(res_pw, "comparison"), "pairwise", label = lbl)

      # Pairwise row for (R, tl) equals a direct call on R + tl data on EVERY column.
      for (tl in c("T1", "T2")) {
        d_sub <- d[d$treatment %in% c("R", tl), , drop = FALSE]
        res_sub <- be_assess(
          d_sub, "treatment", "R", "auclast",
          model_type = mt, covariates = cov_spec
        )
        row_pw <- as.data.frame(res_pw)[res_pw$test == tl, , drop = FALSE]
        be_expect_cols_match(
          row_pw, as.data.frame(res_sub),
          label = paste(lbl, tl)
        )
      }

      # All-arms option fits one 3-arm model.
      res_all <- be_assess(
        d, "treatment", "R", "auclast",
        model_type = mt, covariates = cov_spec, comparison = "all_arms"
      )
      expect_identical(res_all$comparison, c("all_arms", "all_arms"), label = lbl)

      d_fit <- d
      d_fit$subject <- factor(d_fit$subject)
      d_fit$sequence <- factor(d_fit$sequence)
      d_fit$period <- factor(d_fit$period)
      d_fit$treatment <- stats::relevel(factor(d_fit$treatment), ref = "R")

      if (mt == "lmer") {
        fml <- if (is.null(cov_spec)) {
          log(PPORRES) ~ sequence + period + treatment + (1 | subject)
        } else {
          log(PPORRES) ~ sequence + period + treatment + BASE + (1 | subject)
        }
        fit_all <- lmerTest::lmer(fml, data = d_fit)
        emm <- emmeans::emmeans(fit_all, ~treatment, lmer.df = "satterthwaite")
        arm <- as.data.frame(summary(emm, infer = c(TRUE, FALSE), level = 0.90))
        ctr <- as.data.frame(summary(
          emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
          infer = c(TRUE, TRUE), level = 0.90
        ))
        expect_equal(res_all$gm_reference, rep(exp(arm$emmean[1]), 2), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$gm_test, exp(arm$emmean[2:3]), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-10, label = lbl)
        expect_equal(res_all$ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-10, label = lbl)
      } else if (mt == "nlme") {
        fml <- if (is.null(cov_spec)) {
          log(PPORRES) ~ sequence + period + treatment
        } else {
          log(PPORRES) ~ sequence + period + treatment + BASE
        }
        fit_all <- nlme::lme(
          fml,
          random = ~ 1 | subject,
          weights = nlme::varIdent(form = ~ 1 | treatment),
          data = d_fit,
          control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
        )
        emm <- emmeans::emmeans(fit_all, ~treatment, data = d_fit)
        arm <- as.data.frame(summary(emm, infer = c(TRUE, FALSE), level = 0.90))
        ctr <- as.data.frame(summary(
          emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
          infer = c(TRUE, TRUE), level = 0.90
        ))
        expect_equal(res_all$gm_reference, rep(exp(arm$emmean[1]), 2), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$gm_test, exp(arm$emmean[2:3]), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-8, label = lbl)
        expect_equal(res_all$ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-8, label = lbl)
      } else {
        # anova and isc (non-replicated Williams): ratio/CI/df from single
        # all-arm lm(log ~ subject + period + treatment [+ BASE]), df = 32 (or 31).
        fml <- if (is.null(cov_spec)) {
          log(PPORRES) ~ subject + period + treatment
        } else {
          log(PPORRES) ~ subject + period + treatment + BASE
        }
        fit_all <- stats::lm(fml, data = d_fit)
        expected_df <- if (is.null(cov_spec)) 32L else 31L
        expect_identical(fit_all$df.residual, expected_df, label = lbl)
        for (tl in c("T1", "T2")) {
          coef_nm <- paste0("treatment", tl)
          est <- unname(stats::coef(fit_all)[coef_nm])
          se <- sqrt(stats::vcov(fit_all)[coef_nm, coef_nm])
          ci <- exp(est + c(-1, 1) * stats::qt(0.95, expected_df) * se) * 100
          row_a <- res_all[res_all$test == tl, , drop = FALSE]
          expect_equal(row_a$gmr_percent, exp(est) * 100, tolerance = 1e-10, label = paste(lbl, tl))
          expect_equal(c(row_a$ci_lower, row_a$ci_upper), ci, tolerance = 1e-10, label = paste(lbl, tl))
        }
      }
      # Pairwise and all-arms CIs differ because T1 and T2 have different SDs.
      expect_false(
        isTRUE(all.equal(res_pw$ci_lower, res_all$ci_lower, tolerance = 1e-5)),
        label = paste0(lbl, ":differs")
      )
    }
    # model_type = "gls" is for parallel designs; Williams has repeated
    # measures, so be_assess() refuses it under both comparison options.
    for (comp in c("pairwise", "all_arms")) {
      expect_error(
        be_assess(
          d, "treatment", "R", "auclast",
          model_type = "gls", covariates = cov_spec, comparison = comp
        ),
        class = "pknca_error_be_gls_repeated",
        label = paste("williams:gls", cov_lbl, comp, sep = ":")
      )
    }
  }
})

test_that("3-arm full replicate handles scaling, FDA mixed model, nlme, and be_compare under both options", {
  skip_if_no_be_mixed()
  d_rep <- be_generate_3arm_replicate(nsub = 18L, seed = 20261229L, endpoint = "cmax")
  # Drop one observation in T2 so incomplete data differentiate pairwise vs
  # all_arms FDA mixed model and derived sequences.
  d_rep_inc <- d_rep[!(d_rep$subject == 1L & d_rep$period == 3L), , drop = FALSE]

  # EMA (lmer, anova, nlme), FDA (RSABE), NTID, HVNTID under pairwise match
  # direct 2-arm subset calls bit-for-bit on EVERY column including `design`.
  pair_specs <- list(
    list(reg = "EMA", mt = "lmer"),
    list(reg = "EMA", mt = "anova"),
    list(reg = "EMA", mt = "nlme"),
    list(reg = "FDA", mt = "isc"),
    list(reg = "NTID", mt = "isc"),
    list(reg = "HVNTID", mt = "isc")
  )
  for (sp in pair_specs) {
    lbl <- paste("rep3", sp$reg, sp$mt, sep = ":")
    res_pw <- be_assess(
      d_rep_inc, "treatment", "R", "cmax",
      regulator = sp$reg, model_type = sp$mt
    )
    expect_identical(res_pw$comparison, c("pairwise", "pairwise"), label = lbl)
    expect_identical(res_pw$design, c("full_replicate", "full_replicate"), label = lbl)
    expect_identical(attr(res_pw, "design"), "full_replicate", label = lbl)
    expect_true(all(is.finite(res_pw$cvwt_percent)), label = lbl)
    for (tl in c("T1", "T2")) {
      d_sub <- d_rep_inc[d_rep_inc$treatment %in% c("R", tl), , drop = FALSE]
      res_sub <- be_assess(
        d_sub, "treatment", "R", "cmax",
        regulator = sp$reg, model_type = sp$mt
      )
      row_pw <- as.data.frame(res_pw)[res_pw$test == tl, , drop = FALSE]
      be_expect_cols_match(
        row_pw, as.data.frame(res_sub),
        label = paste(lbl, tl)
      )
    }
  }

  # Without a sequence column, derived sequences under pairwise also match the
  # 2-arm subset bit-for-bit (both derive the 2-arm pattern and full_replicate).
  # Collapsing the two R-first 6-period sequences into one derived sequence
  # leaves non-zero net weights on periods 1, 3, 4, 6 in .be_isc().
  d_noseq <- d_rep_inc
  d_noseq$sequence <- NULL
  expect_warning(
    expect_warning(
      res_noseq_pw <- be_assess(
        d_noseq, "treatment", "R", "cmax", regulator = "FDA"
      ),
      class = "pknca_warning_be_isc_period_unbalanced"
    ),
    class = "pknca_warning_be_isc_period_unbalanced"
  )
  expect_warning(
    res_noseq_t1 <- be_assess(
      d_noseq[d_noseq$treatment %in% c("R", "T1"), , drop = FALSE],
      "treatment", "R", "cmax", regulator = "FDA"
    ),
    class = "pknca_warning_be_isc_period_unbalanced"
  )
  be_expect_cols_match(
    as.data.frame(res_noseq_pw)[res_noseq_pw$test == "T1", , drop = FALSE],
    as.data.frame(res_noseq_t1),
    label = "rep3_noseq_FDA"
  )

  # Mixed 3-arm replication (R and T1 replicated, T2 unreplicated): pairwise
  # reports each pair's design ("full_replicate" for T1, "partial_replicate"
  # for T2), matching the two-arm-only calls.
  d_mix <- d_rep[!(d_rep$treatment == "T2" & d_rep$period > 3L), , drop = FALSE]
  res_mix_pw <- be_assess(d_mix, "treatment", "R", "cmax", regulator = "EMA")
  expect_identical(res_mix_pw$design, c("full_replicate", "partial_replicate"))
  expect_identical(attr(res_mix_pw, "design"), "full_replicate, partial_replicate")
  for (tl in c("T1", "T2")) {
    d_sub <- d_mix[d_mix$treatment %in% c("R", tl), , drop = FALSE]
    res_sub <- be_assess(d_sub, "treatment", "R", "cmax", regulator = "EMA")
    be_expect_cols_match(
      as.data.frame(res_mix_pw)[res_mix_pw$test == tl, , drop = FALSE],
      as.data.frame(res_sub),
      label = paste("mix_rep", tl, sep = ":")
    )
  }
  # Passing `design` explicitly keeps that label for every row.
  whole_des <- be_design(d_mix, "subject", "sequence", "period", "treatment", "R")
  res_mix_des <- be_assess(
    d_mix, "treatment", "R", "cmax", regulator = "EMA", design = whole_des
  )
  expect_identical(res_mix_des$design, c("other", "other"))

  # Under all_arms, nlme with scaling errors (multiple test arms in one model),
  # while HVNTID uses the all-arm 3x3 FDA mixed model and reports design "other".
  expect_error(
    be_assess(
      d_rep_inc, "treatment", "R", "cmax",
      regulator = "EMA", model_type = "nlme", comparison = "all_arms"
    ),
    class = "pknca_error_be_nlme_multiple_test"
  )
  res_hv_all <- be_assess(
    d_rep_inc, "treatment", "R", "cmax",
    regulator = "HVNTID", comparison = "all_arms"
  )
  expect_identical(res_hv_all$design, c("other", "other"))
  ds_all <- be_dataset(d_rep_inc, "treatment", "R", "cmax")
  fda_all <- .be_fda_mixed(ds_all$data)
  for (tl in c("T1", "T2")) {
    fc <- fda_all$contrasts[[tl]]
    ci <- exp(fc$pe_log + c(-1, 1) * stats::qt(0.95, fc$df) * fc$se) * 100
    row_a <- res_hv_all[res_hv_all$test == tl, , drop = FALSE]
    expect_equal(row_a$gmr_percent, exp(fc$pe_log) * 100, tolerance = 1e-8, label = tl)
    expect_equal(c(row_a$ci_lower, row_a$ci_upper), ci, tolerance = 1e-8, label = tl)
  }

  # be_compare() on 3-arm replicate matches stacked be_assess() calls and
  # reuses lmer_cache: 2 lmer fits total under pairwise, 1 under all_arms.
  regs <- c("ABE", "EMA", "FDA", "NTID")
  real_fit_single <- be_fit_model_single
  call_state <- new.env(parent = emptyenv())
  spy <- be_bind_fit_single_spy(
    be_counting_fit_single,
    call_state = call_state,
    real_fit_single = real_fit_single
  )
  local_mocked_bindings(be_fit_model_single = spy)

  for (comp in c("pairwise", "all_arms")) {
    call_state$n_lmer <- 0L
    cmp <- be_compare(
      d_rep_inc, "treatment", "R", "cmax",
      regulators = regs, comparison = comp
    )
    expected_n <- if (comp == "pairwise") 2L else 1L
    expect_identical(call_state$n_lmer, expected_n, label = comp)
    expect_identical(attr(cmp, "comparison"), comp, label = comp)
    expect_true(all(cmp$comparison == comp), label = comp)
    indiv <- list()
    for (rg in regs) {
      indiv[[rg]] <- as.data.frame(
        be_assess(
          d_rep_inc, "treatment", "R", "cmax",
          regulator = rg, comparison = comp
        )
      )
    }
    expected_cmp <- as.data.frame(dplyr::bind_rows(indiv))
    rownames(expected_cmp) <- NULL
    expect_equal(as.data.frame(cmp), expected_cmp, tolerance = 1e-10, label = comp)
  }
})

test_that("two-arm designs give identical results under pairwise and all_arms", {
  skip_if_no_be_mixed()
  d_par2 <- generate_be_parallel(
    n_per_arm = 15, seed = 20261224,
    effect = c(R = 0, T1 = log(1.08)),
    sd = c(R = 0.22, T1 = 0.30)
  )
  d_2x2 <- be_replicate_long(
    generate_be_replicate(nsub = 16, seed = 20261221, design = "2x2"),
    "auclast"
  )
  d_full <- be_replicate_long(
    generate_be_replicate(nsub = 24, seed = 20261222, design = "full"),
    "cmax"
  )
  d_part <- be_replicate_long(
    generate_be_replicate(nsub = 24, seed = 20261223, design = "partial"),
    "cmax"
  )
  cases <- list(
    list(name = "par2_anova", data = d_par2, ep = "auclast", reg = "ABE", mt = "anova"),
    list(name = "par2_gls", data = d_par2, ep = "auclast", reg = "ABE", mt = "gls"),
    list(name = "2x2_anova", data = d_2x2, ep = "auclast", reg = "ABE", mt = "anova"),
    list(name = "2x2_lmer", data = d_2x2, ep = "auclast", reg = "ABE", mt = "lmer"),
    list(name = "2x2_nlme", data = d_2x2, ep = "auclast", reg = "ABE", mt = "nlme"),
    list(name = "full_ema_nlme", data = d_full, ep = "cmax", reg = "EMA", mt = "nlme"),
    list(name = "full_fda_isc", data = d_full, ep = "cmax", reg = "FDA", mt = "isc"),
    list(name = "part_fda_isc", data = d_part, ep = "cmax", reg = "FDA", mt = "isc")
  )
  for (cs in cases) {
    r_pw <- be_assess(
      cs$data, "treatment", "R", cs$ep,
      regulator = cs$reg, model_type = cs$mt, comparison = "pairwise"
    )
    r_all <- be_assess(
      cs$data, "treatment", "R", cs$ep,
      regulator = cs$reg, model_type = cs$mt, comparison = "all_arms"
    )
    expect_identical(r_pw$comparison, "pairwise", label = cs$name)
    expect_identical(r_all$comparison, "all_arms", label = cs$name)
    expect_identical(attr(r_pw, "caption"), attr(r_all, "caption"), label = cs$name)
    be_expect_cols_match(
      as.data.frame(r_pw), as.data.frame(r_all),
      exclude_cols = "comparison", label = cs$name
    )
  }
})

test_that("comparison is recorded in output, attributes, print, summary, and caption", {
  skip_if_no_be_mixed()
  d_will <- generate_be_williams(nsub = 18, seed = 20261226)
  for (comp in c("pairwise", "all_arms")) {
    res <- be_assess(d_will, "treatment", "R", "auclast", comparison = comp)
    expect_identical(res$comparison, c(comp, comp))
    expect_identical(attr(res, "comparison"), comp)
    expect_null(attr(as.data.frame(res), "comparison"))
    expect_identical(as.data.frame(res)$comparison, c(comp, comp))
    expect_output(print(res), paste0("comparison: ", comp), fixed = TRUE)
    s <- summary(res)
    expect_identical(attr(s, "comparison"), comp)
    expect_match(attr(s, "caption"), paste0("comparison ", comp), fixed = TRUE)
    if (comp == "pairwise") {
      expect_match(attr(res, "caption"), "ICH M13A section 2.2.3", fixed = TRUE)
    } else {
      expect_match(
        attr(res, "caption"),
        "All treatment arms were fit together in a single model.",
        fixed = TRUE
      )
    }

    cmp <- be_compare(
      d_will, "treatment", "R", "auclast",
      regulators = c("ABE", "descriptive"), comparison = comp
    )
    expect_identical(attr(cmp, "comparison"), comp)
    expect_null(attr(as.data.frame(cmp), "comparison"))
    expect_output(print(cmp), paste0("comparison: ", comp), fixed = TRUE)
    sc <- summary(cmp)
    expect_identical(attr(sc, "comparison"), comp)
    expect_match(attr(sc, "caption"), paste0("comparison: ", comp), fixed = TRUE)
  }
})

test_that("row subsets of be_assess and be_compare keep and print their comparison", {
  skip_if_no_be_mixed()
  d_will <- generate_be_williams(nsub = 18, seed = 20261226)
  for (comp in c("pairwise", "all_arms")) {
    res <- be_assess(d_will, "treatment", "R", "auclast", comparison = comp)
    res_bracket <- res[1L, , drop = FALSE]
    res_filter <- dplyr::filter(res, test == "T1")
    for (sub_res in list(res_bracket, res_filter)) {
      expect_s3_class(sub_res, "be_assess")
      expect_identical(attr(sub_res, "comparison"), comp)
      expect_output(print(sub_res), paste0("comparison: ", comp), fixed = TRUE)
      sub_s <- summary(sub_res)
      expect_identical(attr(sub_s, "comparison"), comp)
      expect_match(
        attr(sub_s, "caption"),
        paste0("comparison ", comp),
        fixed = TRUE
      )
    }

    cmp <- be_compare(
      d_will, "treatment", "R", "auclast",
      regulators = c("ABE", "descriptive"), comparison = comp
    )
    cmp_bracket <- cmp[1:2, , drop = FALSE]
    cmp_filter <- dplyr::filter(cmp, test == "T1")
    for (sub_cmp in list(cmp_bracket, cmp_filter)) {
      expect_s3_class(sub_cmp, "be_compare")
      expect_identical(attr(sub_cmp, "comparison"), comp)
      expect_output(print(sub_cmp), paste0("comparison: ", comp), fixed = TRUE)
      sub_sc <- summary(sub_cmp)
      expect_identical(attr(sub_sc, "comparison"), comp)
      expect_match(
        attr(sub_sc, "caption"),
        paste0("comparison: ", comp),
        fixed = TRUE
      )
    }
  }
})

test_that("mutate, select, and column subsetting drop attributes cleanly on be_assess and be_compare", {
  skip_if_no_be_mixed()
  d_will <- generate_be_williams(nsub = 18, seed = 20261226)
  res <- be_assess(d_will, "treatment", "R", "auclast", model_type = "anova")
  desc <- be_assess(
    d_will, "treatment", "R", "auclast",
    regulator = "descriptive", model_type = "anova"
  )
  cmp <- be_compare(
    d_will, "treatment", "R", "auclast",
    regulators = c("ABE", "descriptive"), model_type = "anova"
  )

  # Only row subsetting keeps attributes; dplyr::mutate(), dplyr::select(), and
  # column subsetting keep the S3 class while dropping custom attributes.
  cmp_variants <- list(
    mutate = dplyr::mutate(cmp, extra = 1),
    select = dplyr::select(cmp, dplyr::everything()),
    col_bracket = cmp[names(cmp)],
    col_matrix = cmp[, names(cmp), drop = FALSE]
  )
  for (nm in names(cmp_variants)) {
    obj <- cmp_variants[[nm]]
    expect_s3_class(obj, "be_compare")
    expect_null(attr(obj, "comparison"))
    expect_null(attr(obj, "regulators"))

    out_print <- utils::capture.output(print(obj))
    expect_false(any(grepl("Bioequivalence comparison", out_print, fixed = TRUE)), info = nm)
    expect_match(out_print[1L], "regulator", fixed = TRUE, info = nm)

    sc <- summary(obj)
    expect_s3_class(sc, "summary_be_compare")
    expect_identical(names(sc), c("endpoint", "ABE", "descriptive"), info = nm)
    expect_null(attr(sc, "comparison"))
    expect_identical(
      attr(sc, "caption"),
      "Pass/fail by endpoint and regulator.",
      info = nm
    )
    out_sum <- utils::capture.output(print(sc))
    expect_true(
      any(grepl("^Caption: Pass/fail by endpoint and regulator\\.$", out_sum)),
      info = nm
    )
  }

  res_variants <- list(
    mutate = dplyr::mutate(res, extra = 1),
    select = dplyr::select(res, dplyr::everything()),
    col_bracket = res[names(res)],
    col_matrix = res[, names(res), drop = FALSE]
  )
  for (nm in names(res_variants)) {
    obj <- res_variants[[nm]]
    expect_s3_class(obj, "be_assess")
    expect_null(attr(obj, "comparison"))

    out_print <- utils::capture.output(print(obj))
    expect_false(any(grepl("Bioequivalence assessment", out_print, fixed = TRUE)), info = nm)
    expect_false(any(grepl("Design:", out_print, fixed = TRUE)), info = nm)
    expect_false(any(grepl("^Caption:", out_print)), info = nm)
    expect_match(out_print[1L], "endpoint", fixed = TRUE, info = nm)

    s <- summary(obj)
    expect_s3_class(s, "summary_be_assess")
    expect_null(attr(s, "comparison"))
    expect_identical(attr(s, "caption"), "Pass = bioequivalent.", info = nm)
    out_sum <- utils::capture.output(print(s))
    expect_true(any(grepl("^Caption: Pass = bioequivalent\\.$", out_sum)), info = nm)
  }

  # Descriptive (no pass column) and select() dropping numeric/pass columns.
  desc_mut <- dplyr::mutate(desc, extra = 1)
  expect_identical(
    attr(summary(desc_mut), "caption"),
    "No regulatory decision was applied."
  )
  res_narrow <- dplyr::select(res, endpoint, test)
  s_narrow <- summary(res_narrow)
  expect_identical(names(s_narrow), c("endpoint", "test"))
  expect_identical(
    attr(s_narrow, "caption"),
    "No regulatory decision was applied."
  )

  # Mutating summary objects drops their caption; print omits the Caption line.
  out_s_mut <- utils::capture.output(print(dplyr::mutate(summary(res), extra = 1)))
  expect_false(any(grepl("^Caption:", out_s_mut)))
  out_sc_mut <- utils::capture.output(print(dplyr::mutate(summary(cmp), extra = 1)))
  expect_false(any(grepl("^Caption:", out_sc_mut)))

  # Partial attribute loss prints and summarizes whatever attributes remain.
  res_no_comp <- res
  attr(res_no_comp, "comparison") <- NULL
  out_rc <- utils::capture.output(print(res_no_comp))
  expect_identical(out_rc[2L], "Design: other")
  expect_identical(
    attr(summary(res_no_comp), "caption"),
    "ABE assessment (model_type anova, 90% CI); pass = bioequivalent."
  )

  res_only_reg <- res
  attr(res_only_reg, "model_type") <- NULL
  attr(res_only_reg, "alpha") <- NULL
  attr(res_only_reg, "comparison") <- NULL
  attr(res_only_reg, "design") <- NULL
  out_rr <- utils::capture.output(print(res_only_reg))
  expect_identical(out_rr[1L], "Bioequivalence assessment: ABE")
  expect_identical(
    attr(summary(res_only_reg), "caption"),
    "ABE assessment; pass = bioequivalent."
  )

  res_no_reg <- res
  attr(res_no_reg, "regulator") <- NULL
  expect_identical(
    attr(summary(res_no_reg), "caption"),
    "Assessment (model_type anova, comparison pairwise, 90% CI); pass = bioequivalent."
  )

  cmp_no_regs <- cmp
  attr(cmp_no_regs, "regulators") <- NULL
  out_cnr <- utils::capture.output(print(cmp_no_regs))
  expect_identical(
    out_cnr[1L],
    "Bioequivalence comparison (90% CI, comparison: pairwise)"
  )

  cmp_only_regs <- cmp
  attr(cmp_only_regs, "alpha") <- NULL
  attr(cmp_only_regs, "comparison") <- NULL
  out_cor <- utils::capture.output(print(cmp_only_regs))
  expect_identical(
    out_cor[1L],
    "Bioequivalence comparison across ABE, descriptive"
  )

  # Degenerate inputs: 0 rows and NA attribute values.
  res0_mut <- dplyr::mutate(res[0L, , drop = FALSE], extra = 1)
  expect_identical(nrow(summary(res0_mut)), 0L)
  expect_identical(attr(summary(res0_mut), "caption"), "Pass = bioequivalent.")

  cmp0_mut <- dplyr::mutate(cmp[0L, , drop = FALSE], extra = 1)
  expect_identical(nrow(summary(cmp0_mut)), 0L)
  expect_identical(
    attr(summary(cmp0_mut), "caption"),
    "Pass/fail by endpoint and regulator."
  )

  cmp_na <- cmp
  attr(cmp_na, "regulators") <- NA_character_
  attr(cmp_na, "comparison") <- NA_character_
  attr(cmp_na, "alpha") <- NA_real_
  out_cna <- utils::capture.output(print(cmp_na))
  expect_false(any(grepl("Bioequivalence comparison", out_cna, fixed = TRUE)))
  sc_na <- summary(cmp_na)
  expect_identical(names(sc_na), c("endpoint", "ABE", "descriptive"))
  expect_identical(attr(sc_na, "caption"), "Pass/fail by endpoint and regulator.")
})

test_that("summary of be_compare falls back to kept summary columns when pivot keys are dropped", {
  skip_if_no_be_mixed()
  d_will <- generate_be_williams(nsub = 18, seed = 20261226)
  cmp <- be_compare(
    d_will, "treatment", "R", "auclast",
    regulators = c("ABE", "descriptive"), model_type = "anova"
  )

  # Dropping regulator via select() or bracket subsetting.
  sc_ep <- summary(dplyr::select(cmp, endpoint))
  expect_s3_class(sc_ep, "summary_be_compare")
  expect_identical(names(sc_ep), "endpoint")
  expect_identical(sc_ep$endpoint, cmp$endpoint)
  expect_null(attr(sc_ep, "comparison"))
  expect_identical(attr(sc_ep, "caption"), "Bioequivalence comparison.")
  out_ep <- utils::capture.output(print(sc_ep))
  expect_true(any(grepl("^Caption: Bioequivalence comparison\\.$", out_ep)))

  sc_ep_pass <- summary(cmp[c("endpoint", "pass")])
  expect_s3_class(sc_ep_pass, "summary_be_compare")
  expect_identical(names(sc_ep_pass), c("endpoint", "pass"))
  expect_identical(sc_ep_pass$endpoint, cmp$endpoint)
  expect_identical(sc_ep_pass$pass, cmp$pass)
  expect_identical(attr(sc_ep_pass, "caption"), "Bioequivalence comparison.")

  # Dropping endpoint (with or without test).
  sc_reg_pass <- summary(cmp[c("regulator", "pass")])
  expect_identical(names(sc_reg_pass), c("regulator", "pass"))
  expect_identical(sc_reg_pass$regulator, cmp$regulator)
  expect_identical(sc_reg_pass$pass, cmp$pass)

  sc_no_ep <- summary(cmp[c("test", "regulator", "pass")])
  expect_identical(names(sc_no_ep), c("regulator", "test", "pass"))
  expect_identical(sc_no_ep$test, cmp$test)

  # Dropping test keeps every row instead of collapsing multi-arm comparisons.
  sc_no_test <- summary(cmp[c("endpoint", "regulator", "pass")])
  expect_identical(names(sc_no_test), c("regulator", "endpoint", "pass"))
  expect_identical(nrow(sc_no_test), nrow(cmp))

  # Numeric summary columns are formatted like summary.be_assess().
  sc_num <- summary(cmp[c("endpoint", "gmr_percent", "ci_lower", "ci_upper")])
  expect_identical(
    names(sc_num),
    c("endpoint", "gmr_percent", "ci_lower", "ci_upper")
  )
  expect_equal(sc_num$gmr_percent, round(cmp$gmr_percent, 2))
  expect_equal(sc_num$ci_lower, round(cmp$ci_lower, 2))
  expect_equal(sc_num$ci_upper, round(cmp$ci_upper, 2))

  # Preserved comparison attribute appears in the fallback caption.
  cmp_no_reg <- cmp
  cmp_no_reg$regulator <- NULL
  sc_no_reg <- summary(cmp_no_reg)
  expect_identical(
    names(sc_no_reg),
    c("endpoint", "test", "gmr_percent", "ci_lower", "ci_upper", "rule", "pass")
  )
  expect_identical(attr(sc_no_reg, "comparison"), "pairwise")
  expect_identical(
    attr(sc_no_reg, "caption"),
    "Bioequivalence comparison (comparison: pairwise)."
  )

  # Empty-string comparison attribute is treated as absent.
  cmp_empty_comp <- cmp_no_reg
  attr(cmp_empty_comp, "comparison") <- ""
  expect_identical(
    attr(summary(cmp_empty_comp), "caption"),
    "Bioequivalence comparison."
  )

  # Degenerate inputs: 0 rows, 0 columns, and non-summary columns only.
  sc_zero_rows <- summary(cmp[0L, c("endpoint", "pass"), drop = FALSE])
  expect_identical(nrow(sc_zero_rows), 0L)
  expect_identical(names(sc_zero_rows), c("endpoint", "pass"))
  expect_identical(attr(sc_zero_rows, "caption"), "Bioequivalence comparison.")

  sc_zero_cols <- summary(cmp[, character(), drop = FALSE])
  expect_identical(nrow(sc_zero_cols), nrow(cmp))
  expect_identical(ncol(sc_zero_cols), 0L)

  sc_other_col <- summary(dplyr::select(cmp, n))
  expect_identical(nrow(sc_other_col), nrow(cmp))
  expect_identical(ncol(sc_other_col), 0L)
})

test_that("multi-arm degenerate cases behave consistently under pairwise and all_arms", {
  skip_if_no_be_mixed()

  # 3-subject Williams crossover: each pairwise comparison has 0 residual df
  # (error), while all_arms has 2 residual df and succeeds.
  d_will3 <- generate_be_williams(nsub = 3, seed = 20261226)
  expect_error(
    be_assess(d_will3, "treatment", "R", "auclast", model_type = "anova", comparison = "pairwise"),
    class = "pknca_error_be_contrast_no_df"
  )
  # 3 subjects across 3 sequences leaves 1 subject per sequence (boundary lmer
  # fit for arm means), while the fixed-effects ANOVA has 2 residual df.
  res_will3_all <- suppressWarnings(be_assess(
    d_will3, "treatment", "R", "auclast",
    model_type = "anova", comparison = "all_arms"
  ))
  expect_identical(res_will3_all$test, c("T1", "T2"))
  expect_true(all(is.finite(res_will3_all$gmr_percent)))

  # Multi-arm study where one endpoint lacks T2 (only R and T1 have values).
  d_par <- generate_be_parallel(n_per_arm = 15, seed = 20261225)
  d_cmax <- d_par[d_par$treatment %in% c("R", "T1"), , drop = FALSE]
  d_cmax$PPTESTCD <- "cmax"
  d_cmax$PPORRESU <- "ng/mL"
  d_both <- rbind(d_par, d_cmax)
  for (comp in c("pairwise", "all_arms")) {
    res_both <- be_assess(
      d_both, "treatment", "R", c("auclast", "cmax"),
      model_type = "anova", comparison = comp
    )
    expect_identical(res_both$endpoint, c("auclast", "auclast", "cmax"), label = comp)
    expect_identical(res_both$test, c("T1", "T2", "T1"), label = comp)
    expect_identical(res_both$comparison, rep(comp, 3L), label = comp)
  }

  # Covariate constant within one pair (R, T1) only: pairwise errors with
  # pknca_error_be_covariate_constant.
  d_const <- d_par
  d_const$SITE <- ifelse(d_const$treatment == "T2", "B", "A")
  err_const <- expect_error(
    be_assess(d_const, "treatment", "R", "auclast", covariates = "SITE", comparison = "pairwise"),
    class = "pknca_error_be_covariate_constant"
  )
  expect_s3_class(err_const, "pknca_error_be_not_estimable")
  expect_error(
    be_assess(d_const, "treatment", "R", "auclast", covariates = "SITE", comparison = "all_arms"),
    class = "pknca_error_be_covariate_aliased"
  )
})

test_that("multi-arm crossover with one endpoint missing a test arm succeeds across model types", {
  skip_if_no_be_mixed()
  skip_if_not_installed("nlme")

  withr::local_seed(1)
  d <- expand.grid(
    subject = 1:9,
    period = 1:3,
    PPTESTCD = c("cmax", "auclast")
  )
  d$PPTESTCD <- as.character(d$PPTESTCD)
  d$treatment <- c("R", "T1", "T2")[(d$subject + d$period) %% 3 + 1]
  d$PPORRES <- exp(stats::rnorm(nrow(d), 3, 0.1))
  d <- d[!(d$PPTESTCD == "auclast" & d$treatment == "T2"), ]

  for (mt in c("lmer", "anova", "isc", "nlme")) {
    expect_no_warning(
      expect_warning(
        res <- suppressMessages(
          be_assess(
            d,
            reference_col = "treatment",
            reference_value = "R",
            endpoints = c("cmax", "auclast"),
            subject = "subject",
            model_type = mt
          )
        ),
        class = "pknca_warning_be_units_missing"
      )
    )
    expect_identical(res$endpoint, c("cmax", "cmax", "auclast"), label = mt)
    expect_identical(res$test, c("T1", "T2", "T1"), label = mt)
    expect_true(all(is.finite(res$gmr_percent)), label = mt)
    expect_true(all(is.finite(res$ci_lower)), label = mt)
    expect_true(all(is.finite(res$ci_upper)), label = mt)
  }
})

test_that("direct be_fit_model_single() and be_extract_param() follow comparison on 3-arm data", {
  skip_if_no_be_mixed()

  # Invalid comparison signals pknca_error_be_comparison_invalid on both
  # exported direct functions, and mismatched fit/extract comparison signals
  # pknca_error_be_comparison_mismatch.
  d_par <- generate_be_parallel(n_per_arm = 20, seed = 20261225)
  ds_par <- be_dataset(d_par, "treatment", "R", "auclast")
  expect_error(
    be_fit_model_single(ds_par$data, "anova", scaling = FALSE, comparison = "bad"),
    class = "pknca_error_be_comparison_invalid"
  )
  fit_par_pw <- be_fit_model_single(ds_par$data, "anova", scaling = FALSE)
  expect_s3_class(fit_par_pw, "be_fit")
  expect_identical(attr(fit_par_pw, "comparison"), "pairwise")
  expect_identical(names(fit_par_pw$pairs), c("T1", "T2"))
  expect_error(
    be_extract_param(fit_par_pw, ds_par$data, comparison = "bad"),
    class = "pknca_error_be_comparison_invalid"
  )
  expect_error(
    be_extract_param(fit_par_pw, ds_par$data, comparison = "all_arms"),
    class = "pknca_error_be_comparison_mismatch"
  )
  fit_par_all <- be_fit_model_single(
    ds_par$data, "anova", scaling = FALSE, comparison = "all_arms"
  )
  expect_identical(attr(fit_par_all, "comparison"), "all_arms")
  expect_null(fit_par_all$pairs)
  expect_error(
    be_extract_param(fit_par_all, ds_par$data, comparison = "pairwise"),
    class = "pknca_error_be_comparison_mismatch"
  )
  # Pairwise fit missing a test arm errors cleanly.
  fit_par_missing <- fit_par_pw
  fit_par_missing$pairs$T2 <- NULL
  expect_error(
    be_extract_param(fit_par_missing, ds_par$data, comparison = "pairwise"),
    class = "pknca_error_be_comparison_mismatch"
  )
  # Extracting a two-arm subset from a multi-arm pairwise fit works for
  # matching arms and errors for an unknown arm.
  ds_par_t1 <- be_dataset(
    d_par[d_par$treatment %in% c("R", "T1"), , drop = FALSE],
    "treatment", "R", "auclast"
  )
  p_from_multi <- be_extract_param(fit_par_pw, ds_par_t1$data, alpha = 0.10)
  p_direct_t1 <- be_extract_param(
    be_fit_model_single(ds_par_t1$data, "anova", scaling = FALSE),
    ds_par_t1$data, alpha = 0.10
  )
  be_expect_cols_match(p_from_multi, p_direct_t1, label = "par:sub_from_multi")
  expect_error(
    be_extract_param(fit_par_missing, ds_par$data[ds_par$data$.trt %in% c("R", "T2"), ], comparison = "pairwise"),
    class = "pknca_error_be_comparison_mismatch"
  )
  # be_table() validates design length.
  p_par_pw <- be_extract_param(fit_par_pw, ds_par$data, alpha = 0.10)
  p_par_pw$endpoint <- "auclast"
  expect_error(
    be_table(p_par_pw, "ABE", design = c("parallel", "parallel", "parallel")),
    class = "pknca_error_be_design_length"
  )

  # Degenerate inputs (empty, single subject) to direct be_fit_model_single().
  for (comp in c("pairwise", "all_arms")) {
    expect_error(
      be_fit_model_single(ds_par$data[0L, , drop = FALSE], "anova", comparison = comp),
      class = "pknca_error_be_too_few_subjects"
    )
    expect_error(
      be_fit_model_single(ds_par$data[1L, , drop = FALSE], "anova", comparison = comp),
      class = "pknca_error_be_too_few_subjects"
    )
  }

  # 3-arm parallel (anova, gls, isc): default pairwise equals direct call on
  # R + Tk-only data bit-for-bit; all_arms matches explicit 3-arm model.
  for (mt in c("anova", "gls", "isc")) {
    fit_pw <- be_fit_model_single(ds_par$data, mt, scaling = FALSE)
    p_pw <- be_extract_param(fit_pw, ds_par$data, alpha = 0.10)
    for (tl in c("T1", "T2")) {
      ds_sub <- be_dataset(
        d_par[d_par$treatment %in% c("R", tl), , drop = FALSE],
        "treatment", "R", "auclast"
      )
      p_sub <- be_extract_param(
        be_fit_model_single(ds_sub$data, mt, scaling = FALSE),
        ds_sub$data, alpha = 0.10
      )
      row_pw <- p_pw[p_pw$test == tl, , drop = FALSE]
      be_expect_cols_match(row_pw, p_sub, label = paste("direct_par", mt, tl, sep = ":"))
    }
    fit_all <- be_fit_model_single(
      ds_par$data, mt, scaling = FALSE, comparison = "all_arms"
    )
    p_all <- be_extract_param(
      fit_all, ds_par$data, alpha = 0.10, comparison = "all_arms"
    )
    d_fit <- d_par
    d_fit$treatment <- stats::relevel(factor(d_fit$treatment), ref = "R")
    if (mt %in% c("anova", "isc")) {
      lm_all <- stats::lm(log(PPORRES) ~ treatment, data = d_fit)
      expect_identical(p_pw$model_df, c(38L, 38L), label = paste("par_df_pw", mt))
      expect_identical(p_all$model_df, c(57L, 57L), label = paste("par_df_all", mt))
      emm <- emmeans::emmeans(lm_all, ~treatment)
      ctr <- as.data.frame(summary(
        emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
        infer = c(TRUE, TRUE), level = 0.90
      ))
      expect_equal(p_all$model_gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-10)
      expect_equal(p_all$model_ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-10)
      expect_equal(p_all$model_ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-10)
    } else {
      gls_all <- nlme::gls(
        log(PPORRES) ~ treatment,
        weights = nlme::varIdent(form = ~ 1 | treatment),
        data = d_fit
      )
      emm <- emmeans::emmeans(gls_all, ~treatment, data = d_fit, mode = "satterthwaite")
      ctr <- as.data.frame(summary(
        emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
        infer = c(TRUE, TRUE), level = 0.90
      ))
      expect_equal(p_all$model_gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-8)
      expect_equal(p_all$model_ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-8)
      expect_equal(p_all$model_ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-8)
    }
  }

  # 3-arm Williams crossover (anova, lmer, nlme, gls, isc): default pairwise
  # equals direct call on R + Tk-only data bit-for-bit; all_arms matches
  # explicit 3-arm model.
  d_will <- generate_be_williams(nsub = 18, seed = 20261226)
  ds_will <- be_dataset(d_will, "treatment", "R", "auclast")
  for (mt in c("anova", "lmer", "nlme", "gls", "isc")) {
    fit_pw <- be_fit_model_single(ds_will$data, mt, scaling = FALSE)
    p_pw <- be_extract_param(fit_pw, ds_will$data, alpha = 0.10)
    for (tl in c("T1", "T2")) {
      ds_sub <- be_dataset(
        d_will[d_will$treatment %in% c("R", tl), , drop = FALSE],
        "treatment", "R", "auclast"
      )
      p_sub <- be_extract_param(
        be_fit_model_single(ds_sub$data, mt, scaling = FALSE),
        ds_sub$data, alpha = 0.10
      )
      row_pw <- p_pw[p_pw$test == tl, , drop = FALSE]
      be_expect_cols_match(row_pw, p_sub, label = paste("direct_will", mt, tl, sep = ":"))
    }
    fit_all <- be_fit_model_single(
      ds_will$data, mt, scaling = FALSE, comparison = "all_arms"
    )
    p_all <- be_extract_param(
      fit_all, ds_will$data, alpha = 0.10, comparison = "all_arms"
    )
    d_fit <- d_will
    d_fit$subject <- factor(d_fit$subject)
    d_fit$sequence <- factor(d_fit$sequence)
    d_fit$period <- factor(d_fit$period)
    d_fit$treatment <- stats::relevel(factor(d_fit$treatment), ref = "R")
    if (mt %in% c("anova", "isc")) {
      lm_all <- stats::lm(log(PPORRES) ~ subject + period + treatment, data = d_fit)
      expect_identical(p_pw$model_df, c(15L, 15L), label = paste("will_df_pw", mt))
      expect_identical(p_all$model_df, c(32L, 32L), label = paste("will_df_all", mt))
      for (tl in c("T1", "T2")) {
        cn <- paste0("treatment", tl)
        est <- unname(stats::coef(lm_all)[cn])
        se <- sqrt(stats::vcov(lm_all)[cn, cn])
        ci <- exp(est + c(-1, 1) * stats::qt(0.95, 32L) * se) * 100
        row_a <- p_all[p_all$test == tl, , drop = FALSE]
        expect_equal(row_a$model_gmr_percent, 100 * exp(est), tolerance = 1e-10)
        expect_equal(c(row_a$model_ci_lower, row_a$model_ci_upper), ci, tolerance = 1e-10)
      }
    } else if (mt == "lmer") {
      lmer_all <- lmerTest::lmer(
        log(PPORRES) ~ sequence + period + treatment + (1 | subject),
        data = d_fit
      )
      emm <- emmeans::emmeans(lmer_all, ~treatment, lmer.df = "satterthwaite")
      ctr <- as.data.frame(summary(
        emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
        infer = c(TRUE, TRUE), level = 0.90
      ))
      expect_equal(p_all$model_gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-10)
      expect_equal(p_all$model_ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-10)
      expect_equal(p_all$model_ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-10)
    } else if (mt == "nlme") {
      lme_all <- nlme::lme(
        log(PPORRES) ~ sequence + period + treatment,
        random = ~ 1 | subject,
        weights = nlme::varIdent(form = ~ 1 | treatment),
        data = d_fit,
        control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
      )
      emm <- emmeans::emmeans(lme_all, ~treatment, data = d_fit)
      ctr <- as.data.frame(summary(
        emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
        infer = c(TRUE, TRUE), level = 0.90
      ))
      expect_equal(p_all$model_gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-8)
      expect_equal(p_all$model_ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-8)
      expect_equal(p_all$model_ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-8)
    } else {
      gls_all <- nlme::gls(
        log(PPORRES) ~ sequence + period + treatment,
        weights = nlme::varIdent(form = ~ 1 | treatment),
        data = d_fit
      )
      emm <- emmeans::emmeans(gls_all, ~treatment, data = d_fit, mode = "satterthwaite")
      ctr <- as.data.frame(summary(
        emmeans::contrast(emm, "trt.vs.ctrl1", adjust = "none"),
        infer = c(TRUE, TRUE), level = 0.90
      ))
      expect_equal(p_all$model_gmr_percent, 100 * exp(ctr$estimate), tolerance = 1e-8)
      expect_equal(p_all$model_ci_lower, 100 * exp(ctr$lower.CL), tolerance = 1e-8)
      expect_equal(p_all$model_ci_upper, 100 * exp(ctr$upper.CL), tolerance = 1e-8)
    }
  }
})

test_that("within-subject variances under all_arms are computed per arm for EMA, NTID, and HVNTID", {
  skip_if_no_be_mixed()
  d_rep <- be_generate_3arm_replicate(nsub = 18L, seed = 20261229L, endpoint = "cmax")

  # Independent per-arm ANOVA within-subject variances from each arm's own data.
  arm_sw <- stats::setNames(numeric(3L), c("R", "T1", "T2"))
  arm_cv <- stats::setNames(numeric(3L), c("R", "T1", "T2"))
  arm_df <- stats::setNames(integer(3L), c("R", "T1", "T2"))
  for (arm in c("R", "T1", "T2")) {
    da <- d_rep[d_rep$treatment == arm, , drop = FALSE]
    da$subject <- factor(da$subject)
    da$period <- factor(da$period)
    fit_a <- stats::lm(log(PPORRES) ~ subject + period, data = da)
    s2w <- stats::deviance(fit_a) / fit_a$df.residual
    arm_sw[[arm]] <- sqrt(s2w)
    arm_cv[[arm]] <- sqrt(exp(s2w) - 1) * 100
    arm_df[[arm]] <- fit_a$df.residual
  }
  expect_identical(unname(arm_df), c(15L, 15L, 15L))
  expect_equal(
    unname(arm_sw),
    c(0.454904985364217, 0.304516177476956, 0.235554735168424),
    tolerance = 1e-10
  )
  expect_equal(
    unname(arm_cv),
    c(47.9486169140129, 31.1713927966074, 23.8860321878042),
    tolerance = 1e-10
  )

  # Direct be_extract_param(..., comparison = "all_arms") populates swt,
  # cvwt_percent, df_wt, sw_ratio, and sw_ratio_ci_upper for every test arm.
  ds_rep <- be_dataset(d_rep, "treatment", "R", "cmax")
  for (mt in c("lmer", "anova", "isc")) {
    fit_all <- be_fit_model_single(
      ds_rep$data, mt, scaling = TRUE, comparison = "all_arms"
    )
    p_all <- be_extract_param(
      fit_all, ds_rep$data, alpha = 0.10, comparison = "all_arms"
    )
    expect_equal(p_all$swr, rep(arm_sw[["R"]], 2L), tolerance = 1e-12, label = mt)
    expect_equal(p_all$swt, unname(arm_sw[c("T1", "T2")]), tolerance = 1e-12, label = mt)
    expect_equal(p_all$cvwr_percent, rep(arm_cv[["R"]], 2L), tolerance = 1e-12, label = mt)
    expect_equal(p_all$cvwt_percent, unname(arm_cv[c("T1", "T2")]), tolerance = 1e-12, label = mt)
    expect_identical(p_all$df_wr, c(15L, 15L), label = mt)
    expect_identical(p_all$df_wt, c(15L, 15L), label = mt)
    expect_equal(
      p_all$sw_ratio,
      c(0.669406111768916, 0.517810845664462),
      tolerance = 1e-10, label = mt
    )
    expect_equal(
      p_all$sw_ratio_ci_upper,
      c(1.03778396130017, 0.802764989996631),
      tolerance = 1e-10, label = mt
    )
  }

  # EMA under all_arms reports each test arm's cvwt_percent (1e-8 on the lmer
  # GMR and CIs for iterative REML convergence across platforms).
  res_ema <- be_assess(
    d_rep, "treatment", "R", "cmax", regulator = "EMA", comparison = "all_arms"
  )
  expect_identical(res_ema$design, c("other", "other"))
  expect_equal(res_ema$cvwr_percent, c(47.9486169140129, 47.9486169140129), tolerance = 1e-10)
  expect_equal(res_ema$cvwt_percent, c(31.1713927966074, 23.8860321878042), tolerance = 1e-10)
  expect_equal(res_ema$swr, c(0.454904985364217, 0.454904985364217), tolerance = 1e-10)
  expect_equal(res_ema$gmr_percent, c(94.9065783161438, 88.2819502155758), tolerance = 1e-8)
  expect_equal(res_ema$ci_lower, c(83.7480391688988, 77.9022946115748), tolerance = 1e-8)
  expect_equal(res_ema$ci_upper, c(107.55187461181, 100.044584985914), tolerance = 1e-8)
  expect_identical(res_ema$pass, c(TRUE, TRUE))

  # NTID under all_arms with exact expected values (1e-8 on the FDA mixed-model
  # CIs for stats::optim() REML convergence across platforms).
  res_ntid <- be_assess(
    d_rep, "treatment", "R", "cmax", regulator = "NTID", comparison = "all_arms"
  )
  expect_identical(res_ntid$design, c("other", "other"))
  expect_identical(res_ntid$comparison, c("all_arms", "all_arms"))
  expect_equal(res_ntid$gmr_percent, c(94.9065783161445, 88.2819502155763), tolerance = 1e-10)
  expect_equal(res_ntid$ci_lower, c(81.6768550060495, 77.4782873312161), tolerance = 1e-8)
  expect_equal(res_ntid$ci_upper, c(110.279204641405, 100.592088471803), tolerance = 1e-8)
  expect_equal(res_ntid$cvwr_percent, c(47.9486169140129, 47.9486169140129), tolerance = 1e-10)
  expect_equal(res_ntid$cvwt_percent, c(31.1713927966074, 23.8860321878042), tolerance = 1e-10)
  expect_equal(res_ntid$swr, c(0.454904985364217, 0.454904985364217), tolerance = 1e-10)
  expect_equal(res_ntid$criterion, c(-0.132797539366552, -0.117360561362841), tolerance = 1e-10)
  expect_identical(res_ntid$pass, c(TRUE, FALSE))

  # HVNTID under all_arms with exact expected values (1e-8 on the FDA mixed-model
  # CIs for stats::optim() REML convergence across platforms).
  res_hv <- be_assess(
    d_rep, "treatment", "R", "cmax", regulator = "HVNTID", comparison = "all_arms"
  )
  expect_identical(res_hv$design, c("other", "other"))
  expect_identical(res_hv$comparison, c("all_arms", "all_arms"))
  expect_equal(res_hv$gmr_percent, c(94.9065783161445, 88.2819502155763), tolerance = 1e-10)
  expect_equal(res_hv$ci_lower, c(81.6768550060495, 77.4782873312161), tolerance = 1e-8)
  expect_equal(res_hv$ci_upper, c(110.279204641405, 100.592088471803), tolerance = 1e-8)
  expect_equal(res_hv$cvwr_percent, c(47.9486169140129, 47.9486169140129), tolerance = 1e-10)
  expect_equal(res_hv$cvwt_percent, c(31.1713927966074, 23.8860321878042), tolerance = 1e-10)
  expect_equal(res_hv$swr, c(0.454904985364217, 0.454904985364217), tolerance = 1e-10)
  expect_true(all(is.na(res_hv$criterion)))
  expect_identical(res_hv$pass, c(TRUE, FALSE))

  # Per-arm swT/swR <= 2.5 cap actively separates passing T1 from failing T2
  # under all_arms even when both 90% CIs lie well within 80-125%.
  d_cap <- be_generate_3arm_replicate(
    nsub = 18L, seed = 20261231L,
    effect = c(R = 0, T1 = 0, T2 = 0),
    cv = c(R = 0.08, T1 = 0.08, T2 = 0.25),
    bsv = 0.30, endpoint = "auclast"
  )
  ds_cap <- be_dataset(d_cap, "treatment", "R", "auclast")
  p_cap <- be_extract_param(
    be_fit_model_single(ds_cap$data, "isc", comparison = "all_arms"),
    ds_cap$data, alpha = 0.10, comparison = "all_arms"
  )
  expect_equal(p_cap$sw_ratio_ci_upper, c(1.40620591793528, 3.50540302020186), tolerance = 1e-10)
  expect_equal(p_cap$isc_sw_ratio_ci_upper, c(1.40620591793528, 3.50540302020186), tolerance = 1e-10)
  res_cap_hv <- be_assess(
    d_cap, "treatment", "R", "auclast", regulator = "HVNTID", comparison = "all_arms"
  )
  expect_true(all(res_cap_hv$ci_lower > 80 & res_cap_hv$ci_upper < 125))
  expect_identical(res_cap_hv$pass, c(TRUE, FALSE))
  res_cap_ntid <- be_assess(
    d_cap, "treatment", "R", "auclast", regulator = "NTID", comparison = "all_arms"
  )
  expect_identical(res_cap_ntid$pass, c(TRUE, FALSE))

  # nlme with scaling = FALSE under all_arms also reports per-arm swt.
  p_nlme_all <- be_extract_param(
    be_fit_model_single(ds_rep$data, "nlme", scaling = FALSE, comparison = "all_arms"),
    ds_rep$data, alpha = 0.10, comparison = "all_arms"
  )
  expect_true(all(is.finite(p_nlme_all$swt)))
  expect_identical(p_nlme_all$df_wt, c(15L, 15L))
})

test_that("be_within_var follows comparison = 'pairwise' and 'all_arms' on multi-arm data and keeps two-arm shape", {
  d_rep <- be_generate_3arm_replicate(nsub = 18L, seed = 20261229L, endpoint = "cmax")
  d_noseq <- d_rep[, setdiff(names(d_rep), "sequence"), drop = FALSE]
  ref_fields <- c("swR", "s2wR", "cvwr_percent", "df_wR")
  test_fields <- c("swT", "s2wT", "cvwt_percent", "df_wT", "sw_ratio", "sw_ratio_ci_upper")
  all_fields <- c(ref_fields, test_fields)
  has_emmeans <- requireNamespace("emmeans", quietly = TRUE)
  has_mixed <- has_emmeans &&
    requireNamespace("lme4", quietly = TRUE) &&
    requireNamespace("lmerTest", quietly = TRUE)

  # 3-arm full replicate under default comparison = "pairwise": for every model
  # type (anova, isc with and without sequence, nlme), both reference and test
  # quantities are named vectors ordered by sorted test levels, each Tk is
  # bit-for-bit identical to be_within_var() on R+Tk only, and swR/swT match
  # what pairwise be_assess() uses for that pair.
  pw_cases <- list(
    list(label = "anova", data = d_rep, mt = "anova", seq = NULL, reg = "EMA"),
    list(label = "isc_seq", data = d_rep, mt = "isc", seq = "sequence", reg = "FDA"),
    list(label = "isc_noseq", data = d_noseq, mt = "isc", seq = NULL, reg = "FDA"),
    list(label = "nlme_seq", data = d_rep, mt = "nlme", seq = "sequence", reg = "EMA"),
    list(label = "nlme", data = d_noseq, mt = "nlme", seq = NULL, reg = "EMA")
  )
  for (cs in pw_cases) {
    wv3 <- be_within_var(
      cs$data, "PPORRES", "subject", "period", "treatment", "R",
      model_type = cs$mt, sequence = cs$seq
    )
    expect_s3_class(wv3, "be_within_var")
    expect_identical(wv3$comparison, "pairwise", label = cs$label)
    for (f in all_fields) {
      expect_identical(names(wv3[[f]]), c("T1", "T2"), label = paste(cs$label, f))
    }
    for (tl in c("T1", "T2")) {
      d_pair <- cs$data[cs$data$treatment %in% c("R", tl), , drop = FALSE]
      wv_pair <- be_within_var(
        d_pair, "PPORRES", "subject", "period", "treatment", "R",
        model_type = cs$mt, sequence = cs$seq
      )
      for (f in all_fields) {
        expect_identical(
          wv3[[f]][[tl]], wv_pair[[f]],
          label = paste(cs$label, tl, f)
        )
      }
    }
    if ((cs$mt == "nlme" && has_emmeans) || (cs$mt != "nlme" && has_mixed)) {
      ds <- be_dataset(
        cs$data, "treatment", "R", endpoints = "cmax",
        subject = "subject", sequence = cs$seq, period = "period"
      )
      fit <- be_fit_model_single(
        ds$data, model_type = cs$mt, scaling = TRUE, comparison = "pairwise"
      )
      ext <- be_extract_param(fit, ds$data, comparison = "pairwise")
      swr_col <- if (cs$mt == "isc") "isc_swr" else "swr"
      swt_col <- if (cs$mt == "isc") "isc_swt" else "swt"
      expect_equal(
        unname(wv3$swR), ext[[swr_col]],
        tolerance = 1e-12, label = paste(cs$label, "ext swR")
      )
      expect_equal(
        unname(wv3$swT), ext[[swt_col]],
        tolerance = 1e-12, label = paste(cs$label, "ext swT")
      )
      if (identical(cs$label, "isc_noseq")) {
        expect_warning(
          expect_warning(
            res_assess <- be_assess(
              cs$data, "treatment", "R", endpoints = "cmax",
              regulator = cs$reg, model_type = cs$mt,
              subject = "subject", sequence = cs$seq, period = "period",
              comparison = "pairwise"
            ),
            class = "pknca_warning_be_isc_period_unbalanced"
          ),
          class = "pknca_warning_be_isc_period_unbalanced"
        )
      } else {
        res_assess <- be_assess(
          cs$data, "treatment", "R", endpoints = "cmax",
          regulator = cs$reg, model_type = cs$mt,
          subject = "subject", sequence = cs$seq, period = "period",
          comparison = "pairwise"
        )
      }
      expect_equal(
        unname(wv3$swR), res_assess$swr,
        tolerance = 1e-12, label = paste(cs$label, "assess swr")
      )
      expect_equal(
        unname(wv3$cvwr_percent), res_assess$cvwr_percent,
        tolerance = 1e-12, label = paste(cs$label, "assess cvwr")
      )
      expect_equal(
        unname(wv3$cvwt_percent), res_assess$cvwt_percent,
        tolerance = 1e-12, label = paste(cs$label, "assess cvwt")
      )
    }
    out_txt <- utils::capture.output(res <- withVisible(print(wv3)))
    expect_false(res$visible)
    expect_identical(res$value, wv3)
    expect_true(any(grepl("comparison pairwise", out_txt)))
    expect_true(any(grepl("Reference \\(T1\\): swR =", out_txt)))
    expect_true(any(grepl("Reference \\(T2\\): swR =", out_txt)))
    expect_true(any(grepl("Test \\(T1\\): swT =", out_txt)))
    expect_true(any(grepl("Test \\(T2\\): swT =", out_txt)))
    expect_identical(sum(grepl("swT/swR =", out_txt)), 2L)
  }

  # Pin pairwise nlme reference and test SDs (which differ by pair).
  wv3_nlme_pw <- be_within_var(
    d_rep, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "nlme"
  )
  expect_identical(wv3_nlme_pw$df_wR, c(T1 = 15L, T2 = 15L))
  expect_identical(wv3_nlme_pw$df_wT, c(T1 = 15L, T2 = 15L))
  expect_equal(
    wv3_nlme_pw$swR,
    c(T1 = 0.396668831816562, T2 = 0.395139596665628),
    tolerance = 1e-8
  )
  expect_equal(
    wv3_nlme_pw$swT,
    c(T1 = 0.331710620781622, T2 = 0.238643284573234),
    tolerance = 1e-8
  )

  # 3-arm full replicate under comparison = "all_arms": nlme keeps the joint
  # treatment-specific residual variance model with scalar reference fields.
  wv3_nlme_all <- be_within_var(
    d_rep, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "nlme", comparison = "all_arms"
  )
  expect_identical(wv3_nlme_all$comparison, "all_arms")
  for (rf in ref_fields) {
    expect_null(names(wv3_nlme_all[[rf]]))
    expect_length(wv3_nlme_all[[rf]], 1L)
  }
  for (tf in test_fields) {
    expect_identical(names(wv3_nlme_all[[tf]]), c("T1", "T2"))
  }
  expect_identical(wv3_nlme_all$df_wR, 15L)
  expect_identical(wv3_nlme_all$df_wT, c(T1 = 15L, T2 = 15L))
  expect_equal(wv3_nlme_all$swR, 0.389704861821545, tolerance = 1e-8)
  expect_equal(
    wv3_nlme_all$swT,
    c(T1 = 0.311259280856586, T2 = 0.223062215406001),
    tolerance = 1e-8
  )
  expect_equal(
    wv3_nlme_all$sw_ratio,
    c(T1 = 0.798705151898051, T2 = 0.572387561097830),
    tolerance = 1e-8
  )
  expect_equal(
    wv3_nlme_all$sw_ratio_ci_upper,
    c(T1 = 1.238236971361495, T2 = 0.887375570840485),
    tolerance = 1e-8
  )
  nlme_all_txt <- utils::capture.output(print(wv3_nlme_all))
  expect_true(any(grepl("comparison all_arms", nlme_all_txt)))
  expect_true(any(grepl("^  Reference: swR =", nlme_all_txt)))

  # 3-arm all_arms with sequence matches nlme::lme() and is shift-invariant.
  ref3 <- data.frame(
    .subject = factor(as.character(d_rep$subject)),
    .sequence = factor(as.character(d_rep$sequence)),
    .period = factor(as.character(d_rep$period), levels = as.character(1:6)),
    .trt = stats::relevel(factor(as.character(d_rep$treatment)), ref = "R"),
    .logval = log(d_rep$PPORRES)
  )
  stats::contrasts(ref3$.sequence) <-
    stats::contr.treatment(levels(ref3$.sequence))
  stats::contrasts(ref3$.period) <-
    stats::contr.treatment(levels(ref3$.period))
  stats::contrasts(ref3$.trt) <-
    stats::contr.treatment(levels(ref3$.trt))
  fit3 <- nlme::lme(
    .logval ~ .sequence + .period + .trt,
    random = ~ 1 | .subject,
    weights = nlme::varIdent(form = ~ 1 | .trt),
    data = ref3,
    control = nlme::lmeControl(opt = "optim", returnObject = TRUE)
  )
  mult3 <- stats::coef(
    fit3$modelStruct$varStruct,
    unconstrained = FALSE, allCoef = TRUE
  )
  wv3_nlme_all_seq <- be_within_var(
    d_rep, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "nlme", sequence = "sequence", comparison = "all_arms"
  )
  expect_equal(wv3_nlme_all_seq$swR, fit3$sigma * mult3[["R"]], tolerance = 1e-12)
  expect_equal(
    wv3_nlme_all_seq$swT,
    stats::setNames(fit3$sigma * mult3[c("T1", "T2")], c("T1", "T2")),
    tolerance = 1e-12
  )
  d3_shift <- d_rep
  first_seq3 <- unique(d3_shift$sequence)[1L]
  is_s1 <- d3_shift$sequence == first_seq3
  d3_shift$PPORRES[is_s1] <- d3_shift$PPORRES[is_s1] * exp(1.0)
  wv3_shift <- be_within_var(
    d3_shift, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "nlme", sequence = "sequence", comparison = "all_arms"
  )
  expect_equal(wv3_shift$swR, wv3_nlme_all_seq$swR, tolerance = 1e-6)
  expect_equal(wv3_shift$swT, wv3_nlme_all_seq$swT, tolerance = 1e-6)
  expect_true(any(grepl("Test \\(T1\\): swT =", nlme_all_txt)))
  expect_true(any(grepl("Test \\(T2\\): swT =", nlme_all_txt)))

  # anova and isc under comparison = "all_arms" keep scalar reference fields.
  for (mt in c("anova", "isc")) {
    seq_arg <- if (mt == "isc") "sequence" else NULL
    wv_all <- be_within_var(
      d_rep, "PPORRES", "subject", "period", "treatment", "R",
      model_type = mt, sequence = seq_arg, comparison = "all_arms"
    )
    for (rf in ref_fields) {
      expect_null(names(wv_all[[rf]]), label = paste(mt, rf))
      expect_length(wv_all[[rf]], 1L)
    }
    for (tf in test_fields) {
      expect_identical(names(wv_all[[tf]]), c("T1", "T2"), label = paste(mt, tf))
    }
  }

  # Multi-arm outputs are ordered by sorted test levels even when the input
  # treatment factor has unsorted levels.
  d_unsorted <- d_rep
  d_unsorted$treatment <- factor(d_unsorted$treatment, levels = c("T2", "R", "T1"))
  wv_unsorted_pw <- be_within_var(
    d_unsorted, "PPORRES", "subject", "period", "treatment", "R"
  )
  wv_unsorted_all <- be_within_var(
    d_unsorted, "PPORRES", "subject", "period", "treatment", "R",
    comparison = "all_arms"
  )
  expect_identical(names(wv_unsorted_pw$swR), c("T1", "T2"))
  expect_identical(names(wv_unsorted_pw$swT), c("T1", "T2"))
  expect_identical(names(wv_unsorted_all$swT), c("T1", "T2"))

  # Two-arm full replicate keeps unnamed scalar fields and original print shape,
  # with identical values under both comparison settings.
  d2 <- generate_be_replicate(24, 20240501, "full", cv_wr = 0.45, cv_wt = 0.40)
  for (mt in c("anova", "isc", "nlme")) {
    seq_arg <- if (mt == "isc") "sequence" else NULL
    wv2_pw <- be_within_var(
      d2, "PK", "subject", "period", "treatment", "R",
      model_type = mt, sequence = seq_arg, comparison = "pairwise"
    )
    wv2_all <- be_within_var(
      d2, "PK", "subject", "period", "treatment", "R",
      model_type = mt, sequence = seq_arg, comparison = "all_arms"
    )
    for (f in all_fields) {
      expect_null(names(wv2_pw[[f]]), label = paste(mt, "pw", f))
      expect_length(wv2_pw[[f]], 1L)
      expect_identical(wv2_pw[[f]], wv2_all[[f]], label = paste(mt, f))
    }
    txt2 <- utils::capture.output(print(wv2_pw))
    expect_true(any(grepl("^  Reference: swR =", txt2)))
    expect_true(any(grepl("^  Test:      swT =", txt2)))
    expect_true(any(grepl("^  swT/swR =", txt2)))
  }
})

test_that("be_within_var (isc, sequence = NULL) derives sequences per pair under pairwise", {
  # Four 3-arm sequences whose two pairs sharing R periods (1,4) or (3,6)
  # collapse to two derived sequences within each R+Tk subset (df = 14) while
  # staying four sequences across all arms (df = 12).
  withr::local_seed(20261231L)
  seqs <- list(
    c("R", "T1", "T2", "R", "T1", "T2"),
    c("R", "T2", "T1", "R", "T2", "T1"),
    c("T1", "T2", "R", "T1", "T2", "R"),
    c("T2", "T1", "R", "T2", "T1", "R")
  )
  nsub <- 16L
  sw <- c(R = 0.40, T1 = 0.35, T2 = 0.25)
  b <- stats::rnorm(nsub, sd = 0.30)
  rows <- vector("list", nsub)
  for (i in seq_len(nsub)) {
    trts <- seqs[[(i - 1L) %% length(seqs) + 1L]]
    rows[[i]] <- data.frame(
      subject = i,
      period = seq_along(trts),
      treatment = trts,
      PPTESTCD = "cmax",
      PPORRES = exp(log(100) + b[i] + stats::rnorm(length(trts), sd = sw[trts])),
      PPORRESU = "ng/mL"
    )
  }
  d4 <- do.call(rbind, rows)

  wv_pw <- be_within_var(
    d4, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "isc", sequence = NULL, comparison = "pairwise"
  )
  wv_all <- be_within_var(
    d4, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "isc", sequence = NULL, comparison = "all_arms"
  )
  expect_identical(wv_pw$df_wR, c(T1 = 14L, T2 = 14L))
  # Each test arm has disjoint period pairs across the collapsed sequences,
  # so df_wT remains 12 while df_wR increases from 12 to 14.
  expect_identical(wv_pw$df_wT, c(T1 = 12L, T2 = 12L))
  expect_identical(wv_all$df_wR, 12L)
  expect_identical(wv_all$df_wT, c(T1 = 12L, T2 = 12L))
  expect_false(isTRUE(all.equal(unname(wv_pw$swR[["T1"]]), wv_all$swR)))

  all_fields <- c(
    "swR", "s2wR", "cvwr_percent", "df_wR",
    "swT", "s2wT", "cvwt_percent", "df_wT",
    "sw_ratio", "sw_ratio_ci_upper"
  )
  for (tl in c("T1", "T2")) {
    d_pair <- d4[d4$treatment %in% c("R", tl), , drop = FALSE]
    wv_pair <- be_within_var(
      d_pair, "PPORRES", "subject", "period", "treatment", "R",
      model_type = "isc", sequence = NULL
    )
    for (f in all_fields) {
      expect_identical(wv_pw[[f]][[tl]], wv_pair[[f]], label = paste(tl, f))
    }
  }
  if (requireNamespace("emmeans", quietly = TRUE) &&
    requireNamespace("lme4", quietly = TRUE) &&
    requireNamespace("lmerTest", quietly = TRUE)) {
    ds4 <- be_dataset(
      d4, "treatment", "R", endpoints = "cmax",
      subject = "subject", period = "period"
    )
    fit4 <- be_fit_model_single(
      ds4$data, model_type = "isc", scaling = TRUE, comparison = "pairwise"
    )
    ext4 <- be_extract_param(fit4, ds4$data, comparison = "pairwise")
    expect_equal(unname(wv_pw$swR), ext4$isc_swr, tolerance = 1e-12)
    expect_equal(unname(wv_pw$swT), ext4$isc_swt, tolerance = 1e-12)
  }
})

test_that("be_within_var handles mixed replication and degenerate multi-arm inputs", {
  d_rep <- be_generate_3arm_replicate(nsub = 18L, seed = 20261229L, endpoint = "cmax")

  # Mixed replication: R and T1 replicated, T2 given once per subject.
  is_second_t2 <- d_rep$treatment == "T2" &
    duplicated(paste(d_rep$subject, d_rep$treatment))
  d_mix <- d_rep[!is_second_t2, , drop = FALSE]
  wv_mix <- be_within_var(
    d_mix, "PPORRES", "subject", "period", "treatment", "R"
  )
  wv_rt1 <- be_within_var(
    d_mix[d_mix$treatment %in% c("R", "T1"), , drop = FALSE],
    "PPORRES", "subject", "period", "treatment", "R"
  )
  expect_identical(wv_mix$swR[["T1"]], wv_rt1$swR)
  expect_identical(wv_mix$swR[["T2"]], wv_rt1$swR)
  expect_identical(wv_mix$df_wR, c(T1 = 15L, T2 = 15L))
  expect_identical(wv_mix$swT[["T1"]], wv_rt1$swT)
  expect_identical(wv_mix$s2wT[["T1"]], wv_rt1$s2wT)
  expect_identical(wv_mix$cvwt_percent[["T1"]], wv_rt1$cvwt_percent)
  expect_identical(wv_mix$sw_ratio[["T1"]], wv_rt1$sw_ratio)
  expect_identical(wv_mix$sw_ratio_ci_upper[["T1"]], wv_rt1$sw_ratio_ci_upper)
  expect_identical(wv_mix$df_wT, c(T1 = 15, T2 = NA_real_))
  expect_true(is.na(wv_mix$swT[["T2"]]))
  expect_true(is.na(wv_mix$sw_ratio[["T2"]]))
  expect_true(is.na(wv_mix$sw_ratio_ci_upper[["T2"]]))
  mix_txt <- utils::capture.output(print(wv_mix))
  expect_true(any(grepl("Reference \\(T1\\): swR =", mix_txt)))
  expect_true(any(grepl("Test \\(T1\\): swT =", mix_txt)))
  expect_true(any(grepl("Test \\(T2\\): not replicated", mix_txt)))

  # nlme under pairwise: unreplicated T2 does not stop T1; under all_arms the
  # joint guard still errors.
  wv_mix_nlme <- be_within_var(
    d_mix, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "nlme"
  )
  wv_rt1_nlme <- be_within_var(
    d_mix[d_mix$treatment %in% c("R", "T1"), , drop = FALSE],
    "PPORRES", "subject", "period", "treatment", "R",
    model_type = "nlme"
  )
  for (f in c(
    "swR", "s2wR", "cvwr_percent", "swT", "s2wT", "cvwt_percent",
    "sw_ratio", "sw_ratio_ci_upper"
  )) {
    expect_identical(wv_mix_nlme[[f]][["T1"]], wv_rt1_nlme[[f]], label = f)
    expect_true(is.na(wv_mix_nlme[[f]][["T2"]]), label = paste("T2 NA", f))
  }
  expect_identical(wv_mix_nlme$df_wR, c(T1 = 15, T2 = NA_real_))
  expect_identical(wv_mix_nlme$df_wT, c(T1 = 15, T2 = NA_real_))
  mix_nlme_txt <- utils::capture.output(print(wv_mix_nlme))
  expect_true(any(grepl("Reference \\(T1\\): swR =", mix_nlme_txt)))
  expect_true(any(grepl("Test \\(T1\\): swT =", mix_nlme_txt)))
  expect_true(any(grepl("Reference \\(T2\\): swR = NA", mix_nlme_txt)))
  expect_true(any(grepl("Test \\(T2\\): not replicated", mix_nlme_txt)))
  expect_error(
    be_within_var(
      d_mix, "PPORRES", "subject", "period", "treatment", "R",
      model_type = "nlme", comparison = "all_arms"
    ),
    class = "pknca_error_be_within_var_nlme_not_replicated"
  )

  # T2 with df = 0 (one replicated subject) does not stop T1 under pairwise
  # nlme, while all_arms errors with pknca_error_be_within_var_no_df.
  drop_t2_extra <- d_rep$treatment == "T2" &
    d_rep$subject != 1L &
    duplicated(paste(d_rep$subject, d_rep$treatment))
  d_mix_df0 <- d_rep[!drop_t2_extra, , drop = FALSE]
  wv_mix_df0 <- be_within_var(
    d_mix_df0, "PPORRES", "subject", "period", "treatment", "R",
    model_type = "nlme"
  )
  expect_identical(wv_mix_df0$swR[["T1"]], wv_rt1_nlme$swR)
  expect_identical(wv_mix_df0$swT[["T1"]], wv_rt1_nlme$swT)
  expect_true(is.na(wv_mix_df0$swR[["T2"]]))
  expect_true(is.na(wv_mix_df0$swT[["T2"]]))
  expect_identical(wv_mix_df0$df_wR, c(T1 = 15, T2 = NA_real_))
  expect_identical(wv_mix_df0$df_wT, c(T1 = 15, T2 = 0))
  expect_error(
    be_within_var(
      d_mix_df0, "PPORRES", "subject", "period", "treatment", "R",
      model_type = "nlme", comparison = "all_arms"
    ),
    class = "pknca_error_be_within_var_no_df"
  )

  # Unreplicated 3-arm crossover (Williams): named NA vectors for both ref and
  # test under pairwise, scalar ref NA under all_arms, nlme errors under both.
  d_will <- generate_be_williams(nsub = 18L, seed = 20260928L)
  wv_will <- be_within_var(
    d_will, "PPORRES", "subject", "period", "treatment", "R"
  )
  expect_identical(wv_will$swR, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(wv_will$df_wR, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(wv_will$swT, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(wv_will$df_wT, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(wv_will$sw_ratio, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(wv_will$sw_ratio_ci_upper, c(T1 = NA_real_, T2 = NA_real_))
  will_txt <- utils::capture.output(print(wv_will))
  expect_true(any(grepl("Test \\(T1\\): not replicated", will_txt)))
  expect_true(any(grepl("Test \\(T2\\): not replicated", will_txt)))

  wv_will_all <- be_within_var(
    d_will, "PPORRES", "subject", "period", "treatment", "R",
    comparison = "all_arms"
  )
  expect_identical(wv_will_all$swR, NA_real_)
  expect_identical(wv_will_all$df_wR, NA_real_)
  expect_identical(wv_will_all$swT, c(T1 = NA_real_, T2 = NA_real_))
  for (comp in c("pairwise", "all_arms")) {
    expect_error(
      be_within_var(
        d_will, "PPORRES", "subject", "period", "treatment", "R",
        model_type = "nlme", comparison = comp
      ),
      class = "pknca_error_be_within_var_nlme_not_replicated"
    )
  }

  # One replicated subject in T1 (df = 0) and T2 unreplicated (df = NA): no
  # pair is replicated, so nlme errors with pknca_error_be_within_var_no_df
  # under both comparison settings.
  drop_t1_extra <- d_mix$treatment == "T1" &
    d_mix$subject != 1L &
    duplicated(paste(d_mix$subject, d_mix$treatment))
  d_df0 <- d_mix[!drop_t1_extra, , drop = FALSE]
  wv_df0 <- be_within_var(
    d_df0, "PPORRES", "subject", "period", "treatment", "R"
  )
  expect_identical(wv_df0$df_wR, c(T1 = 15L, T2 = 15L))
  expect_identical(wv_df0$df_wT, c(T1 = 0, T2 = NA_real_))
  expect_identical(wv_df0$swT, c(T1 = NA_real_, T2 = NA_real_))
  for (comp in c("pairwise", "all_arms")) {
    expect_error(
      be_within_var(
        d_df0, "PPORRES", "subject", "period", "treatment", "R",
        model_type = "nlme", comparison = comp
      ),
      class = "pknca_error_be_within_var_no_df"
    )
  }
  df0_txt <- utils::capture.output(print(wv_df0))
  expect_true(any(grepl("Test \\(T1\\): no residual degrees of freedom", df0_txt)))
  expect_true(any(grepl("Test \\(T2\\): not replicated", df0_txt)))

  # Unreplicated reference with replicated T1 and T2: swT is finite while
  # swR, sw_ratio, and sw_ratio_ci_upper are named NA vectors under pairwise.
  is_second_r <- d_rep$treatment == "R" &
    duplicated(paste(d_rep$subject, d_rep$treatment))
  d_noref <- d_rep[!is_second_r, , drop = FALSE]
  wv_noref <- be_within_var(
    d_noref, "PPORRES", "subject", "period", "treatment", "R"
  )
  expect_identical(wv_noref$swR, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(wv_noref$df_wR, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(names(wv_noref$swT), c("T1", "T2"))
  expect_true(all(is.finite(wv_noref$swT)))
  expect_identical(wv_noref$df_wT, c(T1 = 15L, T2 = 15L))
  expect_identical(wv_noref$sw_ratio, c(T1 = NA_real_, T2 = NA_real_))
  expect_identical(wv_noref$sw_ratio_ci_upper, c(T1 = NA_real_, T2 = NA_real_))
  wv_noref_all <- be_within_var(
    d_noref, "PPORRES", "subject", "period", "treatment", "R",
    comparison = "all_arms"
  )
  expect_identical(wv_noref_all$swR, NA_real_)
  expect_identical(wv_noref_all$df_wR, NA_real_)
  for (comp in c("pairwise", "all_arms")) {
    expect_error(
      be_within_var(
        d_noref, "PPORRES", "subject", "period", "treatment", "R",
        model_type = "nlme", comparison = comp
      ),
      class = "pknca_error_be_within_var_nlme_not_replicated"
    )
  }

  # Reference-only data (0 test arms): unnamed scalars, nlme errors.
  d_ref_only <- d_rep[d_rep$treatment == "R", , drop = FALSE]
  for (comp in c("pairwise", "all_arms")) {
    wv_ref <- be_within_var(
      d_ref_only, "PPORRES", "subject", "period", "treatment", "R",
      comparison = comp
    )
    expect_identical(wv_ref$df_wR, 15L)
    expect_identical(wv_ref$swT, NA_real_)
    expect_identical(wv_ref$df_wT, NA_real_)
    expect_identical(wv_ref$sw_ratio, NA_real_)
    expect_identical(wv_ref$sw_ratio_ci_upper, NA_real_)
    expect_error(
      be_within_var(
        d_ref_only, "PPORRES", "subject", "period", "treatment", "R",
        model_type = "nlme", comparison = comp
      ),
      class = "pknca_error_be_within_var_nlme_not_replicated"
    )
  }

  # Degenerate inputs: empty data, all-NA values, and single row.
  expect_error(
    be_within_var(
      d_rep[0, , drop = FALSE], "PPORRES", "subject", "period", "treatment", "R"
    )
  )
  d_na <- d_rep
  d_na$PPORRES <- NA_real_
  expect_error(
    be_within_var(d_na, "PPORRES", "subject", "period", "treatment", "R"),
    class = "pknca_error_be_within_var_ref_not_found"
  )
  d_one <- d_rep[d_rep$treatment == "R", , drop = FALSE][1, , drop = FALSE]
  wv_one <- be_within_var(
    d_one, "PPORRES", "subject", "period", "treatment", "R"
  )
  expect_identical(wv_one$swR, NA_real_)
  expect_identical(wv_one$swT, NA_real_)
  expect_identical(wv_one$df_wR, NA_real_)
  expect_error(
    be_within_var(
      d_one, "PPORRES", "subject", "period", "treatment", "R",
      model_type = "nlme"
    ),
    class = "pknca_error_be_within_var_nlme_not_replicated"
  )
})

test_that("be_assess ignores unusable placebo arm for NTID, HVNTID, and heteroscedastic EMA", {
  skip_if_no_be_mixed()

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

  d_with_zero <- rbind(d_base, d_placebo_zero)
  d_with_na <- rbind(d_base, d_placebo_na)

  # NTID: results and reported design match with and without Placebo (zero and NA)
  res_ntid_base <- be_assess(
    d_base, "treatment", "R", endpoints = "cmax", regulator = "NTID"
  )
  expect_identical(res_ntid_base$design, "full_replicate")
  expect_identical(attr(res_ntid_base, "design"), "full_replicate")

  expect_warning(
    res_ntid_zero <- be_assess(
      d_with_zero, "treatment", "R", endpoints = "cmax", regulator = "NTID"
    ),
    class = "pknca_warning_be_nonpositive_dropped",
    regexp = "'Placebo'"
  )
  expect_identical(res_ntid_zero, res_ntid_base)

  expect_warning(
    res_ntid_na <- be_assess(
      d_with_na, "treatment", "R", endpoints = "cmax", regulator = "NTID"
    ),
    class = "pknca_warning_be_unusable_arms_dropped",
    regexp = "'Placebo'"
  )
  expect_identical(res_ntid_na, res_ntid_base)

  # HVNTID: results and reported design match with and without Placebo (zero and NA)
  res_hv_base <- be_assess(
    d_base, "treatment", "R", endpoints = "cmax", regulator = "HVNTID"
  )
  expect_identical(res_hv_base$design, "full_replicate")

  expect_warning(
    res_hv_zero <- be_assess(
      d_with_zero, "treatment", "R", endpoints = "cmax", regulator = "HVNTID"
    ),
    class = "pknca_warning_be_nonpositive_dropped"
  )
  expect_identical(res_hv_zero, res_hv_base)

  expect_warning(
    res_hv_na <- be_assess(
      d_with_na, "treatment", "R", endpoints = "cmax", regulator = "HVNTID"
    ),
    class = "pknca_warning_be_unusable_arms_dropped"
  )
  expect_identical(res_hv_na, res_hv_base)

  # Heteroscedastic EMA (nlme): results and reported design match (zero and NA)
  if (requireNamespace("nlme", quietly = TRUE)) {
    res_ema_base <- be_assess(
      d_base, "treatment", "R", endpoints = "cmax",
      regulator = "EMA", heteroscedastic = TRUE
    )
    expect_identical(res_ema_base$design, "full_replicate")
    expect_identical(res_ema_base$model_type, "nlme")

    expect_warning(
      res_ema_zero <- be_assess(
        d_with_zero, "treatment", "R", endpoints = "cmax",
        regulator = "EMA", heteroscedastic = TRUE
      ),
      class = "pknca_warning_be_nonpositive_dropped"
    )
    expect_identical(res_ema_zero, res_ema_base)

    expect_warning(
      res_ema_na <- be_assess(
        d_with_na, "treatment", "R", endpoints = "cmax",
        regulator = "EMA", heteroscedastic = TRUE
      ),
      class = "pknca_warning_be_unusable_arms_dropped"
    )
    expect_identical(res_ema_na, res_ema_base)
  }

  # be_compare() collapses omitted-arm warnings across frameworks (zero and NA)
  cmp_base <- be_compare(
    d_base, "treatment", "R", endpoints = "cmax",
    regulators = c("ABE", "EMA", "NTID", "HVNTID")
  )
  warns_zero <- testthat::capture_warnings(
    cmp_zero <- be_compare(
      d_with_zero, "treatment", "R", endpoints = "cmax",
      regulators = c("ABE", "EMA", "NTID", "HVNTID")
    )
  )
  expect_length(warns_zero, 1L)
  expect_match(warns_zero, "'Placebo'", fixed = TRUE)
  expect_identical(cmp_zero, cmp_base)

  warns_na <- testthat::capture_warnings(
    cmp_na <- be_compare(
      d_with_na, "treatment", "R", endpoints = "cmax",
      regulators = c("ABE", "EMA", "NTID", "HVNTID")
    )
  )
  expect_length(warns_na, 1L)
  expect_match(warns_na, "'Placebo'", fixed = TRUE)
  expect_identical(cmp_na, cmp_base)

  # A missed period in an analyzed arm still counts toward the design:
  # with 12 subjects and one missing R period, n_replicated_reference stays 12
  # (no pknca_warning_be_few_replicated_subjects warning) and NTID runs.
  d_12 <- be_replicate_long(
    generate_be_replicate(
      nsub = 12, seed = 20240501, design = "full", cv_wr = 0.08, cv_wt = 0.08
    ),
    endpoint = "cmax"
  )
  d_12_miss <- d_12
  d_12_miss$PPORRES[d_12_miss$subject == "1" & d_12_miss$period == "4"] <- NA_real_
  expect_no_warning(
    res_12_miss <- be_assess(
      d_12_miss, "treatment", "R", endpoints = "cmax", regulator = "NTID"
    )
  )
  expect_identical(res_12_miss$design, "full_replicate")
  expect_identical(res_12_miss$n, 12L)
  expect_equal(round(res_12_miss$cvwr_percent, 2), 8.36)

  # Two endpoints where an extra arm is usable for only one endpoint:
  # requesting both keeps the arm in the study design (blocking NTID, analyzed
  # in ABE for the usable endpoint); requesting only the unusable endpoint omits it.
  d_auc <- d_base
  d_auc$PPTESTCD <- "auclast"
  d_auc$PPORRESU <- "h*ng/mL"
  d_t2_auc <- d_placebo_zero
  d_t2_auc$treatment <- factor("T2")
  d_t2_auc$PPTESTCD <- "auclast"
  d_t2_auc$PPORRES <- c(85, 90, 95, 88, 92, 97)
  d_t2_auc$PPORRESU <- "h*ng/mL"
  d_t2_cmax <- d_t2_auc
  d_t2_cmax$PPTESTCD <- "cmax"
  d_t2_cmax$PPORRES <- 0
  d_t2_cmax$PPORRESU <- "ng/mL"
  d_two <- rbind(d_base, d_auc, d_t2_cmax, d_t2_auc)

  expect_error(
    expect_warning(
      be_assess(
        d_two, "treatment", "R",
        endpoints = c("cmax", "auclast"), regulator = "NTID"
      ),
      class = "pknca_warning_be_nonpositive_dropped"
    ),
    class = "pknca_error_be_infeasible_design"
  )
  expect_warning(
    res_two_abe <- be_assess(
      d_two, "treatment", "R",
      endpoints = c("cmax", "auclast"), regulator = "ABE"
    ),
    class = "pknca_warning_be_nonpositive_dropped"
  )
  expect_identical(res_two_abe$endpoint, c("cmax", "auclast", "auclast"))
  expect_identical(res_two_abe$test, c("T", "T", "T2"))
  expect_identical(res_two_abe$design, c("full_replicate", "full_replicate", "parallel"))

  expect_warning(
    res_cmax_ntid <- be_assess(
      d_two, "treatment", "R", endpoints = "cmax", regulator = "NTID"
    ),
    class = "pknca_warning_be_unusable_arms_dropped"
  )
  expect_identical(res_cmax_ntid, res_ntid_base)
})

# Top-level helper checking whether a function formal list contains `...`
be_has_dots_formal <- function(fn_name, ns) {
  "..." %in% names(formals(get(fn_name, envir = ns)))
}

test_that("all exported be_*() functions reject unknown arguments", {
  ns <- asNamespace("PKNCA")
  be_exports <- sort(grep("^be_", getNamespaceExports("PKNCA"), value = TRUE))
  expect_gt(length(be_exports), 0L)

  has_dots <- vapply(
    X = be_exports,
    FUN = be_has_dots_formal,
    FUN.VALUE = logical(1L),
    ns = ns
  )
  expect_identical(be_exports[has_dots], c("be_assess", "be_dataset"))

  # Every exported be_*() without `...` rejects an unexpected named argument
  for (fn_name in be_exports[!has_dots]) {
    fn <- get(fn_name, envir = ns)
    expect_error(
      do.call(fn, list(foo_unused = 1)),
      regexp = "unused argument",
      info = fn_name
    )
  }

  d <- be_replicate_long(
    generate_be_replicate(nsub = 24, seed = 20240501, design = "full"),
    endpoint = "cmax"
  )

  # be_assess.default(): misspelled, ambiguous prefix, unrelated, and unnamed
  err_regulatr <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", regulatr = "FDA"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_regulatr),
    "Unknown argument(s) to be_assess(): `regulatr` (did you mean `regulator`?)."
  )

  err_regulators <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", regulators = "EMA"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_regulators),
    "Unknown argument(s) to be_assess(): `regulators` (did you mean `regulator`?)."
  )

  err_alhpa <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", alhpa = 0.05
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_alhpa),
    "Unknown argument(s) to be_assess(): `alhpa` (did you mean `alpha`?)."
  )

  err_widen <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", Widen = "cmax"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_widen),
    paste0(
      "Unknown argument(s) to be_assess(): ",
      "`Widen` (did you mean `widen_endpoints` or `widen_default`?)."
    )
  )

  err_unrelated <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", foo_unused = 1
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unrelated),
    "Unknown argument(s) to be_assess(): `foo_unused`."
  )

  err_unnamed <- expect_error(
    be_assess(
      d, "treatment", "R", "cmax", "ABE", "anova", 0.10, NULL, NULL, NULL,
      NULL, NULL, FALSE, NULL, TRUE, NULL, "pairwise", "extra_unnamed"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unnamed),
    "Unknown argument(s) to be_assess(): (unnamed)."
  )

  err_multi <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", regulatr = "FDA", alhpa = 0.05, zzz = 1
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_multi),
    paste0(
      "Unknown argument(s) to be_assess(): ",
      "`regulatr` (did you mean `regulator`?), ",
      "`alhpa` (did you mean `alpha`?), `zzz`."
    )
  )

  # Misspelled internal cache name is rejected without suggesting `.lmer_cache`
  err_cache_typo <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", lmer_cache = new.env(parent = emptyenv())
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_cache_typo),
    "Unknown argument(s) to be_assess(): `lmer_cache`."
  )

  # Internal `.lmer_cache` used by be_compare() keeps working in be_assess.default(),
  # and an unknown argument alongside `.lmer_cache` still errors.
  err_cache_plus_typo <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", .lmer_cache = new.env(parent = emptyenv()),
      regulatr = "FDA"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_cache_plus_typo),
    "Unknown argument(s) to be_assess(): `regulatr` (did you mean `regulator`?)."
  )

  # Duplicate allowed internal cache argument aborts
  err_cache_dup <- expect_error(
    be_assess(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax",
      .lmer_cache = new.env(parent = emptyenv()),
      .lmer_cache = new.env(parent = emptyenv())
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_cache_dup),
    "Duplicate argument(s) to be_assess(): `.lmer_cache`."
  )

  # Real arguments keep working
  d_par <- generate_be_parallel()
  d_par <- d_par[d_par$treatment %in% c("R", "T1"), , drop = FALSE]
  res_no_cache <- suppressWarnings(
    be_assess(
      d_par, reference_col = "treatment", reference_value = "R",
      endpoints = "auclast", regulator = "ABE", model_type = "anova"
    )
  )
  res_with_cache <- suppressWarnings(
    be_assess(
      d_par, reference_col = "treatment", reference_value = "R",
      endpoints = "auclast", regulator = "ABE", model_type = "anova",
      .lmer_cache = new.env(parent = emptyenv())
    )
  )
  expect_identical(res_with_cache, res_no_cache)

  # be_dataset.default(): misspelled, unrelated, unnamed, and `.lmer_cache`
  err_ds_subjct <- expect_error(
    be_dataset(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", subjct = "subject"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_subjct),
    "Unknown argument(s) to be_dataset(): `subjct` (did you mean `subject`?)."
  )

  err_ds_endponts <- expect_error(
    be_dataset(
      d, reference_col = "treatment", reference_value = "R",
      endponts = "cmax"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_endponts),
    "Unknown argument(s) to be_dataset(): `endponts` (did you mean `endpoints`?)."
  )

  err_ds_unrelated <- expect_error(
    be_dataset(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", foo_unused = 1
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_unrelated),
    "Unknown argument(s) to be_dataset(): `foo_unused`."
  )

  err_ds_unnamed <- expect_error(
    be_dataset(
      d, "treatment", "R", "cmax", NULL, NULL, NULL, NULL, "extra_unnamed"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_unnamed),
    "Unknown argument(s) to be_dataset(): (unnamed)."
  )

  err_ds_cache <- expect_error(
    be_dataset(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", .lmer_cache = new.env(parent = emptyenv())
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_cache),
    "Unknown argument(s) to be_dataset(): `.lmer_cache`."
  )

  ds_ok <- suppressWarnings(
    be_dataset(
      d, reference_col = "treatment", reference_value = "R",
      endpoints = "cmax", subject = "subject"
    )
  )
  expect_s3_class(ds_ok, "be_dataset")
})

# EMA default fixed-effects model and two-decimal rounding --------------------

make_be_rounding_params <- function(endpoint, gmr, lo, hi, swr = NA_real_) {
  data.frame(
    endpoint = endpoint, test = "T", n = 24L, units = "ng/mL",
    gm_reference = 100, gm_reference_lower = 90, gm_reference_upper = 110,
    gm_test = gmr, gm_test_lower = lo, gm_test_upper = hi,
    model_gmr_percent = gmr, model_ci_lower = lo, model_ci_upper = hi,
    model_df = 44, model_error = NA_character_,
    isc_pe_log = NA_real_, isc_se = NA_real_, isc_df = NA_real_,
    isc_gmr_percent = NA_real_, isc_ci_lower = NA_real_,
    isc_ci_upper = NA_real_, isc_n = 24L,
    swr = swr, swt = NA_real_,
    cvwr_percent = if (is.na(swr)) NA_real_ else sqrt(exp(swr^2) - 1) * 100,
    cvwt_percent = NA_real_,
    df_wr = if (is.na(swr)) NA_real_ else 22, df_wt = NA_real_,
    isc_swr = NA_real_, isc_swt = NA_real_,
    isc_cvwr_percent = NA_real_, isc_cvwt_percent = NA_real_,
    isc_df_wr = NA_real_, isc_df_wt = NA_real_,
    sw_ratio = NA_real_, sw_ratio_ci_upper = NA_real_,
    isc_sw_ratio = NA_real_, isc_sw_ratio_ci_upper = NA_real_,
    stringsAsFactors = FALSE
  )
}

test_that("be_regulator sets EMA default model and rounding while keeping others unchanged", {
  ema <- be_regulator("EMA")
  expect_identical(ema$default_model_type, "anova")
  expect_identical(ema$decision_digits, 2L)

  for (rg in c("ABE", "HC", "GCC", "descriptive")) {
    reg <- be_regulator(rg)
    expect_identical(reg$default_model_type, NA_character_, label = rg)
    expect_identical(reg$decision_digits, NA_integer_, label = rg)
  }
  for (rg in c("FDA", "NTID", "HVNTID")) {
    reg <- be_regulator(rg)
    expect_identical(reg$default_model_type, "isc", label = rg)
    expect_identical(reg$decision_digits, NA_integer_, label = rg)
  }

  out_ema <- capture.output(print(ema))
  expect_true(any(grepl("Default model:      anova", out_ema, fixed = TRUE)))
  expect_true(any(grepl(
    "Decision rounding:  2 decimal places (half away from zero)",
    out_ema,
    fixed = TRUE
  )))

  out_gcc <- capture.output(print(be_regulator("GCC")))
  expect_false(any(grepl("Default model:", out_gcc, fixed = TRUE)))
  expect_false(any(grepl("Decision rounding:", out_gcc, fixed = TRUE)))

  out_fda <- capture.output(print(be_regulator("FDA")))
  expect_true(any(grepl("Default model:      isc", out_fda, fixed = TRUE)))
  expect_false(any(grepl("Decision rounding:", out_fda, fixed = TRUE)))
})

test_that("EMA defaults to fixed-effects ANOVA, respects explicit model_type, and leaves other regulators unchanged", {
  skip_if_no_be_mixed()

  # Unbalanced partial replicate (drop one replicate period from subject 1)
  # so fixed-effects ANOVA and lmer produce distinct GMR/CI values.
  d_rep <- generate_be_replicate(
    nsub = 24, seed = 20261230, design = "partial", cv_wr = 0.45, gmr = 1.04
  )
  d_rep <- d_rep[!(d_rep$subject == "1" & d_rep$period == "3"), , drop = FALSE]
  l_rep <- be_replicate_long(d_rep, "cmax")

  ema_def <- be_assess(l_rep, "treatment", "R", "cmax", regulator = "EMA")
  ema_anova <- be_assess(
    l_rep, "treatment", "R", "cmax", regulator = "EMA", model_type = "anova"
  )
  ema_lmer <- be_assess(
    l_rep, "treatment", "R", "cmax", regulator = "EMA", model_type = "lmer"
  )
  expect_identical(ema_def$model_type, "anova")
  expect_identical(as.data.frame(ema_def), as.data.frame(ema_anova))
  expect_identical(ema_lmer$model_type, "lmer")
  expect_false(isTRUE(all.equal(ema_def$ci_lower, ema_lmer$ci_lower)))

  # Non-EMA regulators keep their previous default model types.
  gcc_def <- be_assess(l_rep, "treatment", "R", "cmax", regulator = "GCC")
  hc_def <- be_assess(l_rep, "treatment", "R", "cmax", regulator = "HC")
  abe_def <- be_assess(l_rep, "treatment", "R", "cmax", regulator = "ABE")
  fda_def <- be_assess(l_rep, "treatment", "R", "cmax", regulator = "FDA")
  expect_identical(gcc_def$model_type, "lmer")
  expect_identical(hc_def$model_type, "lmer")
  expect_identical(abe_def$model_type, "lmer")
  expect_identical(fda_def$model_type, "isc")
  expect_equal(gcc_def$ci_lower, ema_lmer$ci_lower, tolerance = 1e-12)
  expect_equal(gcc_def$ci_upper, ema_lmer$ci_upper, tolerance = 1e-12)

  # be_compare() picks the per-regulator defaults when model_type = NULL.
  cmp <- be_compare(
    l_rep, "treatment", "R", "cmax",
    regulators = c("ABE", "EMA", "HC", "GCC", "FDA")
  )
  expect_identical(
    stats::setNames(cmp$model_type, cmp$regulator),
    c(ABE = "lmer", EMA = "anova", HC = "lmer", GCC = "lmer", FDA = "isc")
  )

  # heteroscedastic = TRUE still selects nlme on a full replicate for EMA.
  l_full <- be_replicate_long(
    generate_be_replicate(nsub = 24, seed = 20261230, design = "full"),
    "cmax"
  )
  ema_het <- be_assess(
    l_full, "treatment", "R", "cmax",
    regulator = "EMA", heteroscedastic = TRUE
  )
  expect_identical(ema_het$model_type, "nlme")

  # Parallel design with widen_default = FALSE stays anova for EMA and GCC.
  d_par <- generate_be_parallel(n_per_arm = 12, seed = 20261230)
  d_par <- d_par[d_par$treatment %in% c("R", "T1"), , drop = FALSE]
  expect_identical(
    be_assess(
      d_par, "treatment", "R", "auclast",
      regulator = "EMA", widen_default = FALSE
    )$model_type,
    "anova"
  )
  expect_identical(
    be_assess(
      d_par, "treatment", "R", "auclast",
      regulator = "GCC", widen_default = FALSE
    )$model_type,
    "anova"
  )
})

test_that(".be_round_decision rounds halves away from zero and handles floating-point and degenerate inputs", {
  # Exact decimal halves (including those stored slightly below in IEEE 754).
  expect_identical(.be_round_decision(79.994, 2L), 79.99)
  expect_identical(.be_round_decision(79.9949, 2L), 79.99)
  expect_identical(.be_round_decision(79.9949999999, 2L), 79.99)
  expect_identical(.be_round_decision(79.995, 2L), 80)
  expect_identical(.be_round_decision(79.996, 2L), 80)
  expect_identical(.be_round_decision(79.985, 2L), 79.99)
  expect_identical(.be_round_decision(80.005, 2L), 80.01)
  expect_identical(.be_round_decision(125.004, 2L), 125)
  expect_identical(.be_round_decision(125.0049, 2L), 125)
  expect_identical(.be_round_decision(125.005, 2L), 125.01)
  expect_identical(.be_round_decision(125.006, 2L), 125.01)
  expect_identical(.be_round_decision(69.834, 2L), 69.83)
  expect_identical(.be_round_decision(69.835, 2L), 69.84)
  expect_identical(.be_round_decision(69.845, 2L), 69.85)
  expect_identical(.be_round_decision(143.185, 2L), 143.19)
  expect_identical(.be_round_decision(143.194, 2L), 143.19)
  expect_identical(.be_round_decision(143.195, 2L), 143.20)
  expect_identical(.be_round_decision(-79.995, 2L), -80)
  expect_identical(.be_round_decision(0, 2L), 0)

  # Floating-point values produced via exp(log(...)) * 100.
  expect_identical(.be_round_decision(exp(log(0.79995)) * 100, 2L), 80)
  expect_identical(.be_round_decision(exp(log(1.25005)) * 100, 2L), 125.01)
  expect_identical(.be_round_decision(exp(log(0.69835)) * 100, 2L), 69.84)
  expect_identical(.be_round_decision(exp(log(1.43195)) * 100, 2L), 143.20)

  # NA or NULL digits return the input unchanged.
  expect_identical(.be_round_decision(79.995, NA_integer_), 79.995)
  expect_identical(.be_round_decision(79.995, NULL), 79.995)

  # Degenerate inputs: empty, NA, NaN, Inf, -Inf.
  expect_identical(.be_round_decision(numeric(0), 2L), numeric(0))
  expect_identical(.be_round_decision(NA_real_, 2L), NA_real_)
  expect_true(is.nan(.be_round_decision(NaN, 2L)))
  expect_identical(.be_round_decision(c(Inf, -Inf), 2L), c(Inf, -Inf))
  expect_identical(
    .be_round_decision(c(NA_real_, Inf, 79.995), 2L),
    c(NA_real_, Inf, 80)
  )
})

test_that("EMA rounds CI limits, PE constraint, and widened limits to two decimals while reporting full precision", {
  # Conventional 80.00-125.00% bounds (unwidened auclast): EMA rounds to 2 dp;
  # ABE, GCC, and HC compare at full precision.
  abe_cases <- list(
    list(lo = 79.996, hi = 120, ema = TRUE, other = FALSE),
    list(lo = 79.995, hi = 120, ema = TRUE, other = FALSE),
    list(lo = exp(log(0.79995)) * 100, hi = 120, ema = TRUE, other = FALSE),
    list(lo = 79.994, hi = 120, ema = FALSE, other = FALSE),
    list(lo = 79.9949, hi = 120, ema = FALSE, other = FALSE),
    list(lo = 90, hi = 125.004, ema = TRUE, other = FALSE),
    list(lo = 90, hi = 125.0049, ema = TRUE, other = FALSE),
    list(lo = 90, hi = 125.005, ema = FALSE, other = FALSE),
    list(lo = 90, hi = exp(log(1.25005)) * 100, ema = FALSE, other = FALSE),
    list(lo = 90, hi = 125.006, ema = FALSE, other = FALSE)
  )
  for (cs in abe_cases) {
    p <- make_be_rounding_params("auclast", 100, cs$lo, cs$hi)
    lbl <- sprintf("ABE lo=%.6f hi=%.6f", cs$lo, cs$hi)
    tab_ema <- be_table(p, "EMA")
    expect_identical(tab_ema$pass, cs$ema, label = lbl)
    expect_identical(tab_ema$ci_lower, cs$lo, label = lbl)
    expect_identical(tab_ema$ci_upper, cs$hi, label = lbl)
    for (rg in c("ABE", "GCC")) {
      expect_identical(
        be_table(p, rg)$pass, cs$other, label = paste(rg, lbl)
      )
    }
  }

  # Point-estimate constraint (80.00-125.00%) on a widened endpoint (swR = 0.5,
  # capped limits 69.83678... - 143.19102...): CI is well inside widened limits.
  pe_cases <- list(
    list(gmr = 79.996, lo = 72, hi = 110, ema = TRUE, other = FALSE),
    list(gmr = 79.995, lo = 72, hi = 110, ema = TRUE, other = FALSE),
    list(gmr = 79.994, lo = 72, hi = 110, ema = FALSE, other = FALSE),
    list(gmr = 125.004, lo = 90, hi = 140, ema = TRUE, other = FALSE),
    list(gmr = 125.005, lo = 90, hi = 140, ema = FALSE, other = FALSE),
    list(gmr = 125.006, lo = 90, hi = 140, ema = FALSE, other = FALSE)
  )
  for (cs in pe_cases) {
    p <- make_be_rounding_params("cmax", cs$gmr, cs$lo, cs$hi, swr = 0.50)
    lbl <- sprintf("PE gmr=%.6f", cs$gmr)
    tab_ema <- be_table(p, "EMA")
    expect_identical(tab_ema$pass, cs$ema, label = lbl)
    expect_identical(tab_ema$gmr_percent, cs$gmr, label = lbl)
    for (rg in c("GCC", "HC")) {
      expect_identical(
        be_table(p, rg)$pass, cs$other, label = paste(rg, lbl)
      )
    }
  }

  # Widened capped limits (swR = 0.50 -> 69.83678198... to 143.19101936...,
  # rounded to 69.84 and 143.19 for EMA comparison, reported at full precision).
  cap_lo <- exp(-0.76 * sqrt(log(1 + 0.50^2))) * 100
  cap_hi <- exp(0.76 * sqrt(log(1 + 0.50^2))) * 100
  abel_cap_cases <- list(
    list(lo = 69.835, hi = 130, ema = TRUE, gcc = FALSE),
    list(lo = 69.834, hi = 130, ema = FALSE, gcc = FALSE),
    list(lo = 80, hi = 143.194, ema = TRUE, gcc = FALSE),
    list(lo = 80, hi = 143.195, ema = FALSE, gcc = FALSE)
  )
  for (cs in abel_cap_cases) {
    p <- make_be_rounding_params("cmax", 100, cs$lo, cs$hi, swr = 0.50)
    lbl <- sprintf("ABEL cap lo=%.4f hi=%.4f", cs$lo, cs$hi)
    tab_ema <- be_table(p, "EMA")
    expect_identical(tab_ema$pass, cs$ema, label = lbl)
    expect_equal(tab_ema$limit_lower, cap_lo, tolerance = 1e-12, label = lbl)
    expect_equal(tab_ema$limit_upper, cap_hi, tolerance = 1e-12, label = lbl)
    expect_identical(be_table(p, "GCC")$pass, cs$gcc, label = lbl)
  }

  # Uncapped widened limits (swR = 0.395143191 -> 74.05895... to 135.02757...,
  # rounded to 74.06 and 135.03 for EMA comparison).
  swr_mid <- 0.395143191
  mid_lo <- exp(-0.76 * swr_mid) * 100
  mid_hi <- exp(0.76 * swr_mid) * 100
  abel_mid_cases <- list(
    list(lo = 74.055, hi = 120, ema = TRUE, gcc = FALSE),
    list(lo = 74.054, hi = 120, ema = FALSE, gcc = FALSE),
    list(lo = 85, hi = 135.034, ema = TRUE, gcc = FALSE),
    list(lo = 85, hi = 135.035, ema = FALSE, gcc = FALSE)
  )
  for (cs in abel_mid_cases) {
    p <- make_be_rounding_params("cmax", 100, cs$lo, cs$hi, swr = swr_mid)
    lbl <- sprintf("ABEL mid lo=%.4f hi=%.4f", cs$lo, cs$hi)
    tab_ema <- be_table(p, "EMA")
    expect_identical(tab_ema$pass, cs$ema, label = lbl)
    expect_equal(tab_ema$limit_lower, mid_lo, tolerance = 1e-12, label = lbl)
    expect_equal(tab_ema$limit_upper, mid_hi, tolerance = 1e-12, label = lbl)
    expect_identical(be_table(p, "GCC")$pass, cs$gcc, label = lbl)
  }
})

test_that("be_assess end-to-end applies EMA two-decimal rounding on CI boundaries", {
  skip_if_no_be_mixed()

  # Shift the test arm of a balanced 2x2x2 dataset so ci_lower lands cleanly
  # on 79.996, 79.995, and 79.994 without changing residual variance.
  d_base <- be_replicate_long(
    generate_be_replicate(nsub = 16, seed = 20261231, design = "2x2", cv_wr = 0.10, cv_wt = 0.10),
    "auclast"
  )
  base_res <- be_assess(
    d_base, "treatment", "R", "auclast",
    regulator = "EMA", widen_default = FALSE
  )
  expect_identical(base_res$model_type, "anova")

  for (target in c(79.996, 79.995, 79.994)) {
    d_shift <- d_base
    scale_t <- target / base_res$ci_lower
    is_t <- d_shift$treatment == "T"
    d_shift$PPORRES[is_t] <- d_shift$PPORRES[is_t] * scale_t

    ema_res <- be_assess(
      d_shift, "treatment", "R", "auclast",
      regulator = "EMA", widen_default = FALSE
    )
    abe_res <- be_assess(
      d_shift, "treatment", "R", "auclast", regulator = "ABE"
    )
    gcc_res <- be_assess(
      d_shift, "treatment", "R", "auclast",
      regulator = "GCC", widen_default = FALSE
    )
    expect_equal(ema_res$ci_lower, target, tolerance = 1e-10)
    expect_identical(ema_res$pass, target >= 79.995)
    expect_false(abe_res$pass)
    expect_false(gcc_res$pass)
  }
})

test_that("be_table() has no alpha formal and be_compare() checks widening frameworks", {
  expect_false("alpha" %in% names(formals(be_table)))

  d <- be_replicate_long(
    generate_be_replicate(nsub = 16, seed = 20261231, design = "2x2", cv_wr = 0.10, cv_wt = 0.10),
    "auclast"
  )
  ds <- be_dataset(d, "treatment", "R", "auclast")
  fit <- be_fit_model_single(ds$data, "anova", scaling = FALSE)
  p <- be_extract_param(fit, ds$data)
  p$endpoint <- "auclast"
  expect_error(be_table(p, "ABE", alpha = 0.05), regexp = "unused argument")

  # be_compare() stops like be_assess() when no requested regulator can widen
  err_one <- expect_error(
    be_compare(
      d, "treatment", "R",
      endpoints = "auclast", regulators = "ABE",
      widen_endpoints = "auclast"
    ),
    class = "pknca_error_be_widen_endpoints_not_abel"
  )
  expect_match(conditionMessage(err_one), "ABE", fixed = TRUE)

  err_two <- expect_error(
    be_compare(
      d, "treatment", "R",
      endpoints = "auclast", regulators = c("ABE", "FDA"),
      widen_default = FALSE
    ),
    class = "pknca_error_be_widen_endpoints_not_abel"
  )
  expect_match(conditionMessage(err_two), "ABE, FDA", fixed = TRUE)

  # Defaults are accepted when no regulator widens
  res_default <- be_compare(
    d, "treatment", "R",
    endpoints = "auclast", regulators = "ABE", model_type = "anova"
  )
  expect_identical(nrow(res_default), 1L)

  # Widening arguments succeed when at least one requested regulator can widen
  res_mixed <- be_compare(
    d, "treatment", "R",
    endpoints = "auclast", regulators = c("ABE", "EMA"),
    model_type = "anova", widen_default = FALSE
  )
  expect_identical(res_mixed$regulator, c("ABE", "EMA"))
})
