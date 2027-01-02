# Gate tests verifying that options passed via PKNCAdata(options = ),
# PKNCA.options(), and direct pk.calc.*(options = ) propagate to every
# calculation that depends on them.

# Explicit named allow-list of AUC-derived candidates exempt from differing
# between auc.method = "linear" and auc.method = "lin up/log down" on the dense
# fixture.  Any newly registered parameter derived from pknca_auc_roots() that
# ignores auc.method fails the gate until either fixed or justified here.
OPTION_PASSTHROUGH_AUC_ALLOWLIST <- c(
  # Sparse-only SE and DF companions: refused on dense data and calculated by
  # linear-trapezoidal sparse estimators regardless of auc.method.
  auclast_se = "sparse-only linear-trapezoidal estimator",
  auclast_df = "sparse-only linear-trapezoidal estimator",
  aucall_se = "sparse-only linear-trapezoidal estimator",
  aucall_df = "sparse-only linear-trapezoidal estimator",
  aumclast_se = "sparse-only linear-trapezoidal estimator",
  aumclast_df = "sparse-only linear-trapezoidal estimator",
  aumcall_se = "sparse-only linear-trapezoidal estimator",
  aumcall_df = "sparse-only linear-trapezoidal estimator",
  aucivlast_se = "sparse-only linear-trapezoidal estimator",
  aucivlast_df = "sparse-only linear-trapezoidal estimator",
  aucivall_se = "sparse-only linear-trapezoidal estimator",
  aucivall_df = "sparse-only linear-trapezoidal estimator",
  aumcivlast_se = "sparse-only linear-trapezoidal estimator",
  aumcivlast_df = "sparse-only linear-trapezoidal estimator",
  aumcivall_se = "sparse-only linear-trapezoidal estimator",
  aumcivall_df = "sparse-only linear-trapezoidal estimator",
  aucinf.obs_se = "sparse-only linear-trapezoidal estimator",
  aucinf.obs_df = "sparse-only linear-trapezoidal estimator",
  aumcinf.obs_se = "sparse-only linear-trapezoidal estimator",
  aumcinf.obs_df = "sparse-only linear-trapezoidal estimator",
  aucivinf.obs_se = "sparse-only linear-trapezoidal estimator",
  aucivinf.obs_df = "sparse-only linear-trapezoidal estimator",
  aumcivinf.obs_se = "sparse-only linear-trapezoidal estimator",
  aumcivinf.obs_df = "sparse-only linear-trapezoidal estimator"
)

option_passthrough_candidates <- function() {
  roots <- pknca_auc_roots()
  sort(unique(unlist(lapply(roots, get.parameter.deps))))
}

# Dense IV bolus fixture where "linear" and "lin up/log down" differ materially
# for every AUC-type parameter: predose row at t = 0, descending [0, 0.5] after
# C0 back-extrapolation (c0 = 250 -> 100), late Tmax at t = 2 with a steep
# descending tail, trailing zero at t = 20 (aucall != auclast, tlast < end),
# steady-state interval [0, 24] with tau = 24, and a reference arm with a
# flatter decline so secondary ratios, MRs, and bioavailability also differ.
option_passthrough_fixture <- function(dense_candidates, secondary_candidates) {
  d_conc_test <- data.frame(
    subject = 1,
    treatment = "test",
    time = c(0, 0.5, 1, 2, 4, 8, 12, 16, 20),
    conc = c(2, 100, 40, 120, 30, 6, 1.5, 0.3, 0)
  )
  d_conc_ref <- data.frame(
    subject = 1,
    treatment = "ref",
    time = c(0, 0.5, 1, 2, 4, 8, 12, 16, 20),
    conc = c(1, 50, 45, 55, 40, 30, 22, 16, 0)
  )
  d_conc <- rbind(d_conc_test, d_conc_ref)
  d_dose <- data.frame(
    subject = c(1, 1),
    treatment = c("test", "ref"),
    time = c(0, 0),
    dose = c(100, 100)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + subject)
  o_dose <- PKNCAdose(
    d_dose,
    dose ~ time | treatment + subject,
    route = "intravascular",
    duration = 0
  )

  primary_candidates <- setdiff(dense_candidates, secondary_candidates)
  ivl_test <- data.frame(
    treatment = "test",
    interval_id = "test_ivl",
    start = 0,
    end = 24,
    tau = 24
  )
  ivl_ref <- data.frame(
    treatment = "ref",
    interval_id = "ref_ivl",
    start = 0,
    end = 24,
    tau = 24
  )
  for (p in dense_candidates) {
    ivl_test[[p]] <- TRUE
    ivl_ref[[p]] <- p %in% primary_candidates
  }
  for (p in secondary_candidates) {
    ivl_test[[paste0(p, "_ref")]] <- "ref_ivl"
    ivl_ref[[paste0(p, "_ref")]] <- NA_character_
    ivl_test[[paste0(p, "_ref_vary")]] <- "treatment"
    ivl_ref[[paste0(p, "_ref_vary")]] <- NA_character_
  }

  list(
    conc = o_conc,
    dose = o_dose,
    intervals = rbind(ivl_test, ivl_ref),
    test_time = d_conc_test$time,
    test_conc = d_conc_test$conc
  )
}

option_passthrough_run_test_arm <- function(conc, dose, intervals, options = list()) {
  o_data <- suppressWarnings(
    PKNCAdata(conc, dose, intervals = intervals, options = options)
  )
  df <- as.data.frame(suppressWarnings(pk.nca(o_data)))
  df_test <- df[df$treatment == "test", c("PPTESTCD", "PPORRES"), drop = FALSE]
  stats::setNames(df_test$PPORRES, df_test$PPTESTCD)
}

option_passthrough_direct_roots <- function(
  time,
  conc,
  time_dose,
  route_dose,
  dur_dose,
  start,
  end,
  options
) {
  hl <- pk.calc.half.life(
    conc = conc,
    time = time,
    time.dose = time_dose,
    duration.dose = dur_dose
  )
  lz <- hl$lambda.z
  clast_obs <- pk.calc.clast.obs(conc = conc, time = time)
  clast_pred <- hl$clast.pred
  c0 <- pk.calc.c0(
    conc = conc,
    time = time,
    time.dose = time_dose,
    options = options
  )

  base <- c(
    auclast = pk.calc.auc.last(conc = conc, time = time, options = options),
    aucall = pk.calc.auc.all(conc = conc, time = time, options = options),
    aucinf.obs = pk.calc.auc.inf.obs(
      conc = conc, time = time,
      lambda.z = lz, clast.obs = clast_obs, options = options
    ),
    aucinf.pred = pk.calc.auc.inf.pred(
      conc = conc, time = time,
      lambda.z = lz, clast.pred = clast_pred, options = options
    ),
    aucint.last = pk.calc.aucint.last(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      options = options
    ),
    aucint.all = pk.calc.aucint.all(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      options = options
    ),
    aucint.inf.obs = pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      lambda.z = lz, clast.obs = clast_obs, options = options
    ),
    aucint.inf.pred = pk.calc.aucint.inf.pred(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      lambda.z = lz, clast.pred = clast_pred, options = options
    ),
    aumclast = pk.calc.aumc.last(conc = conc, time = time, options = options),
    aumcall = pk.calc.aumc.all(conc = conc, time = time, options = options),
    aumcinf.obs = pk.calc.aumc.inf.obs(
      conc = conc, time = time,
      lambda.z = lz, clast.obs = clast_obs, options = options
    ),
    aumcinf.pred = pk.calc.aumc.inf.pred(
      conc = conc, time = time,
      lambda.z = lz, clast.pred = clast_pred, options = options
    ),
    aumcint.last = pk.calc.aumcint.last(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      options = options
    ),
    aumcint.all = pk.calc.aumcint.all(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      options = options
    ),
    aumcint.inf.obs = pk.calc.aumcint.inf.obs(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      lambda.z = lz, clast.obs = clast_obs, options = options
    ),
    aumcint.inf.pred = pk.calc.aumcint.inf.pred(
      conc = conc, time = time, start = start, end = end,
      time.dose = time_dose, route = route_dose, duration.dose = dur_dose,
      lambda.z = lz, clast.pred = clast_pred, options = options
    )
  )

  iv <- c(
    aucivlast = pk.calc.auciv(
      conc = conc, time = time, c0 = c0, auc = base[["auclast"]],
      auc.type = "AUClast", options = options
    ),
    aucivall = pk.calc.auciv(
      conc = conc, time = time, c0 = c0, auc = base[["aucall"]],
      auc.type = "AUCall", options = options
    ),
    aucivinf.obs = pk.calc.auciv(
      conc = conc, time = time, c0 = c0, auc = base[["aucinf.obs"]],
      auc.type = "AUCinf", lambda.z = lz, clast = clast_obs, options = options
    ),
    aucivinf.pred = pk.calc.auciv(
      conc = conc, time = time, c0 = c0, auc = base[["aucinf.pred"]],
      auc.type = "AUCinf", lambda.z = lz, clast = clast_pred, options = options
    ),
    aucivint.last = pk.calc.auciv.int(
      conc = conc, time = time, start = start, end = end,
      auc = base[["aucint.last"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose, options = options
    ),
    aucivint.all = pk.calc.auciv.int(
      conc = conc, time = time, start = start, end = end,
      auc = base[["aucint.all"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose, options = options
    ),
    aucivint.inf.obs = pk.calc.auciv.int(
      conc = conc, time = time, start = start, end = end,
      auc = base[["aucint.inf.obs"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose,
      auc.type = "AUCinf", lambda.z = lz, clast = clast_obs, options = options
    ),
    aucivint.inf.pred = pk.calc.auciv.int(
      conc = conc, time = time, start = start, end = end,
      auc = base[["aucint.inf.pred"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose,
      auc.type = "AUCinf", lambda.z = lz, clast = clast_pred, options = options
    ),
    aumcivlast = pk.calc.aumciv(
      conc = conc, time = time, c0 = c0, aumc = base[["aumclast"]],
      auc.type = "AUClast", options = options
    ),
    aumcivall = pk.calc.aumciv(
      conc = conc, time = time, c0 = c0, aumc = base[["aumcall"]],
      auc.type = "AUCall", options = options
    ),
    aumcivinf.obs = pk.calc.aumciv(
      conc = conc, time = time, c0 = c0, aumc = base[["aumcinf.obs"]],
      auc.type = "AUCinf", lambda.z = lz, clast = clast_obs, options = options
    ),
    aumcivinf.pred = pk.calc.aumciv(
      conc = conc, time = time, c0 = c0, aumc = base[["aumcinf.pred"]],
      auc.type = "AUCinf", lambda.z = lz, clast = clast_pred, options = options
    ),
    aumcivint.last = pk.calc.aumciv.int(
      conc = conc, time = time, start = start, end = end,
      aumc = base[["aumcint.last"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose, options = options
    ),
    aumcivint.all = pk.calc.aumciv.int(
      conc = conc, time = time, start = start, end = end,
      aumc = base[["aumcint.all"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose, options = options
    ),
    aumcivint.inf.obs = pk.calc.aumciv.int(
      conc = conc, time = time, start = start, end = end,
      aumc = base[["aumcint.inf.obs"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose,
      auc.type = "AUCinf", lambda.z = lz, clast = clast_obs, options = options
    ),
    aumcivint.inf.pred = pk.calc.aumciv.int(
      conc = conc, time = time, start = start, end = end,
      aumc = base[["aumcint.inf.pred"]], time.dose = time_dose,
      route = route_dose, duration.dose = dur_dose,
      auc.type = "AUCinf", lambda.z = lz, clast = clast_pred, options = options
    )
  )

  c(base, iv)
}

test_that("auc.method passes through to every AUC-derived registered parameter", {
  local_pknca_options(.default = TRUE)

  candidates <- option_passthrough_candidates()
  allow_names <- names(OPTION_PASSTHROUGH_AUC_ALLOWLIST)
  # Every allow-list entry must correspond to a real candidate
  expect_identical(setdiff(allow_names, candidates), character(0))

  dense_candidates <- setdiff(candidates, allow_names)
  pt <- pknca_parameter_table(dense_candidates)
  secondary_candidates <- pt$parameter[pt$secondary]

  fixture <- option_passthrough_fixture(dense_candidates, secondary_candidates)

  # Global default is "lin up/log down"; run per-data "linear" and "lin up/log down"
  res_lin <- option_passthrough_run_test_arm(
    fixture$conc, fixture$dose, fixture$intervals,
    options = list(auc.method = "linear")
  )
  res_log <- option_passthrough_run_test_arm(
    fixture$conc, fixture$dose, fixture$intervals,
    options = list(auc.method = "lin up/log down")
  )

  # Global PKNCA.options(auc.method = "linear") with no per-data override
  PKNCA.options(auc.method = "linear")
  res_global_lin <- option_passthrough_run_test_arm(
    fixture$conc, fixture$dose, fixture$intervals
  )
  PKNCA.options(default = TRUE)

  # Every non-allow-listed candidate must be present, finite, differ materially
  # between "linear" and "lin up/log down", and match the global "linear" run.
  expect_identical(setdiff(dense_candidates, names(res_lin)), character(0))
  expect_identical(setdiff(dense_candidates, names(res_log)), character(0))
  expect_identical(setdiff(dense_candidates, names(res_global_lin)), character(0))

  val_lin <- res_lin[dense_candidates]
  val_log <- res_log[dense_candidates]
  val_glob <- res_global_lin[dense_candidates]

  expect_identical(names(val_lin)[!is.finite(val_lin)], character(0))
  expect_identical(names(val_log)[!is.finite(val_log)], character(0))

  unchanged <- dense_candidates[abs(val_lin - val_log) <= 1e-6]
  expect_identical(unchanged, character(0))

  mismatched_global <- dense_candidates[abs(val_lin - val_glob) > 1e-12]
  expect_identical(mismatched_global, character(0))

  # Direct pk.calc.* calls for every root of pknca_auc_roots() with per-call
  # options = list(auc.method = "linear") (while global is "lin up/log down")
  # must agree with both per-data and global pk.nca() runs to 1e-12.
  roots <- pknca_auc_roots()
  direct_lin <- option_passthrough_direct_roots(
    time = fixture$test_time,
    conc = fixture$test_conc,
    time_dose = 0,
    route_dose = "intravascular",
    dur_dose = 0,
    start = 0,
    end = 24,
    options = list(auc.method = "linear")
  )
  expect_identical(sort(names(direct_lin)), sort(roots))
  expect_equal(
    unname(direct_lin[roots]),
    unname(res_lin[roots]),
    tolerance = 1e-12
  )
  expect_equal(
    unname(direct_lin[roots]),
    unname(res_global_lin[roots]),
    tolerance = 1e-12
  )
})

test_that("allow-listed sparse-only AUC estimators stay linear-only regardless of auc.method", {
  local_pknca_options(.default = TRUE)

  d_sparse <- data.frame(
    subject = rep(1:3, each = 5),
    time = rep(c(0, 0.5, 1, 2, 4), 3),
    conc = c(
      2, 100, 40, 15, 4,
      2.5, 90, 35, 12, 3.5,
      1.5, 110, 45, 18, 4.5
    )
  )
  d_dose <- data.frame(subject = 1:3, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_sparse, conc ~ time | subject, sparse = TRUE)
  o_dose <- PKNCAdose(
    d_dose, dose ~ time | subject,
    route = "intravascular", duration = 0
  )

  sparse_params <- names(OPTION_PASSTHROUGH_AUC_ALLOWLIST)
  ivl <- data.frame(start = 0, end = 4)
  for (p in sparse_params) {
    ivl[[p]] <- TRUE
  }
  r_lin <- as.data.frame(suppressWarnings(pk.nca(suppressWarnings(
    PKNCAdata(o_conc, o_dose, intervals = ivl, options = list(auc.method = "linear"))
  ))))
  o_data_log <- suppressWarnings(
    PKNCAdata(o_conc, o_dose, intervals = ivl, options = list(auc.method = "lin up/log down"))
  )
  res_log <- NULL
  expect_message(
    res_log <- suppressWarnings(pk.nca(o_data_log)),
    class = "pknca_message_sparse_auc_method"
  )
  r_log <- as.data.frame(res_log)
  v_lin <- stats::setNames(r_lin$PPORRES, r_lin$PPTESTCD)[sparse_params]
  v_log <- stats::setNames(r_log$PPORRES, r_log$PPTESTCD)[sparse_params]

  expect_identical(names(v_lin)[!is.finite(v_lin)], character(0))
  expect_equal(unname(v_lin), unname(v_log), tolerance = 1e-12)
})

test_that("direct pk.calc.auc* sub-interval, no-t0 auciv, aucabove, and time.above pass auc.method", {
  local_pknca_options(.default = TRUE)

  time <- c(0, 0.5, 1, 2, 4, 8, 12, 16, 20)
  conc <- c(2, 100, 40, 120, 30, 6, 1.5, 0.3, 0)
  hl <- pk.calc.half.life(conc = conc, time = time, time.dose = 0, duration.dose = 0)
  lz <- hl$lambda.z
  clast_obs <- pk.calc.clast.obs(conc = conc, time = time)
  opt_lin <- list(auc.method = "linear")
  opt_log <- list(auc.method = "lin up/log down")

  # Direct pk.calc.auc/aumc with non-default finite sub-interval where
  # boundary interpolation and extrapolation depend on options, lambda.z, clast
  auc_sub_per <- pk.calc.auc.last(
    conc = conc, time = time, interval = c(2, 6), options = opt_lin
  )
  aumc_sub_per <- pk.calc.aumc.last(
    conc = conc, time = time, interval = c(2, 6), options = opt_lin
  )
  auc_inf_sub_per <- suppressWarnings(
    pk.calc.auc.inf.obs(
      conc = conc, time = time, interval = c(2, 18),
      lambda.z = lz, clast.obs = clast_obs, options = opt_lin
    )
  )
  auc_sub_log <- pk.calc.auc.last(
    conc = conc, time = time, interval = c(2, 6), options = opt_log
  )

  # Direct pk.calc.auciv/aumciv with no t = 0 row: both the finite-auxc branch
  # (replacing the synthetic [0, t1] triangle) and the NA-auxc/auc.type branch
  time_no0 <- c(0.5, 1, 2, 4)
  conc_no0 <- c(100, 40, 20, 10)
  c0_no0 <- pk.calc.c0(conc = conc_no0, time = time_no0, time.dose = 0, options = opt_lin)
  auc_no0_lin <- pk.calc.auc.last(
    conc = c(0, conc_no0), time = c(0, time_no0), options = opt_lin
  )
  aumc_no0_lin <- pk.calc.aumc.last(
    conc = c(0, conc_no0), time = c(0, time_no0), options = opt_lin
  )
  auciv_no0_per <- pk.calc.auciv(
    conc = conc_no0, time = time_no0, c0 = c0_no0,
    auc = auc_no0_lin, options = opt_lin
  )
  aumciv_no0_per <- pk.calc.aumciv(
    conc = conc_no0, time = time_no0, c0 = c0_no0,
    aumc = aumc_no0_lin, options = opt_lin
  )
  auciv_no0_na_per <- pk.calc.auciv(
    conc = conc_no0, time = time_no0, c0 = c0_no0,
    auc = NA_real_, auc.type = "AUClast", options = opt_lin
  )
  auciv_no0_log <- pk.calc.auciv(
    conc = conc_no0, time = time_no0, c0 = c0_no0,
    auc = pk.calc.auc.last(
      conc = c(0, conc_no0), time = c(0, time_no0), options = opt_log
    ),
    options = opt_log
  )

  # aucabove.* and time.above through PKNCAdata(options = ) vs global vs direct
  d_conc <- data.frame(subject = 1, time = time, conc = conc)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  ivl_abv <- data.frame(
    start = 0, end = 16,
    aucabove.predose.all = TRUE,
    aucabove.trough.all = TRUE,
    time.above = TRUE,
    conc_above = 5
  )
  abv_per_df <- as.data.frame(pk.nca(
    PKNCAdata(o_conc, intervals = ivl_abv, options = opt_lin)
  ))
  abv_log_df <- as.data.frame(pk.nca(
    PKNCAdata(o_conc, intervals = ivl_abv, options = opt_log)
  ))
  abv_linlog_df <- as.data.frame(pk.nca(
    PKNCAdata(o_conc, intervals = ivl_abv, options = list(auc.method = "lin-log"))
  ))
  abv_per <- stats::setNames(abv_per_df$PPORRES, abv_per_df$PPTESTCD)
  abv_log <- stats::setNames(abv_log_df$PPORRES, abv_log_df$PPTESTCD)
  abv_linlog <- stats::setNames(abv_linlog_df$PPORRES, abv_linlog_df$PPTESTCD)

  PKNCA.options(auc.method = "linear")
  auc_sub_glob <- pk.calc.auc.last(conc = conc, time = time, interval = c(2, 6))
  aumc_sub_glob <- pk.calc.aumc.last(conc = conc, time = time, interval = c(2, 6))
  auc_inf_sub_glob <- suppressWarnings(
    pk.calc.auc.inf.obs(
      conc = conc, time = time, interval = c(2, 18),
      lambda.z = lz, clast.obs = clast_obs
    )
  )
  auciv_no0_glob <- pk.calc.auciv(
    conc = conc_no0, time = time_no0, c0 = c0_no0, auc = auc_no0_lin
  )
  aumciv_no0_glob <- pk.calc.aumciv(
    conc = conc_no0, time = time_no0, c0 = c0_no0, aumc = aumc_no0_lin
  )
  auciv_no0_na_glob <- pk.calc.auciv(
    conc = conc_no0, time = time_no0, c0 = c0_no0,
    auc = NA_real_, auc.type = "AUClast"
  )
  abv_glob_df <- as.data.frame(pk.nca(PKNCAdata(o_conc, intervals = ivl_abv)))
  abv_glob <- stats::setNames(abv_glob_df$PPORRES, abv_glob_df$PPTESTCD)
  PKNCA.options(default = TRUE)

  # Hand-computed exact values for each direct call
  lz_expected <- -unname(
    stats::coef(stats::lm(log(c(30, 6, 1.5, 0.3)) ~ c(4, 8, 12, 16)))[2]
  )
  # [2, 4] linear (150) + [4, 6] linear with C(6) = 18 (48) = 198
  expect_equal(as.numeric(auc_sub_per), 198, tolerance = 1e-12)
  # [2, 4] log (90 / log(2)) + [4, 6] log with C(6) = 6 * sqrt(5)
  expect_equal(
    as.numeric(auc_sub_log),
    90 / log(2) + 4 * (30 - 6 * sqrt(5)) / log(5),
    tolerance = 1e-12
  )
  # [2, 4] linear AUMC (360) + [4, 6] linear AUMC (228) = 588
  expect_equal(as.numeric(aumc_sub_per), 588, tolerance = 1e-12)
  # Linear AUC on [2, 16] (150 + 72 + 15 + 3.6 = 240.6) + Clast / lambda.z
  expect_equal(
    as.numeric(auc_inf_sub_per),
    240.6 + 0.3 / lz_expected,
    tolerance = 1e-12
  )
  # c0 = 250; linear AUC on [0, 0.5, 1, 2, 4]: 87.5 + 35 + 30 + 30 = 182.5
  expect_equal(as.numeric(auciv_no0_per), 182.5, tolerance = 1e-12)
  expect_equal(as.numeric(auciv_no0_na_per), 182.5, tolerance = 1e-12)
  # c0 = 250; linear AUMC on [0, 0.5, 1, 2, 4]: 12.5 + 22.5 + 40 + 80 = 155
  expect_equal(as.numeric(aumciv_no0_per), 155, tolerance = 1e-12)
  # c0 = 250; log AUC on [0, 0.5, 1, 2, 4]: (75 + 30) / log(2.5) + 40 / log(2)
  expect_equal(
    as.numeric(auciv_no0_log),
    105 / log(2.5) + 40 / log(2),
    tolerance = 1e-12
  )

  expect_equal(auc_sub_per, auc_sub_glob, tolerance = 1e-12)
  expect_equal(aumc_sub_per, aumc_sub_glob, tolerance = 1e-12)
  expect_equal(auc_inf_sub_per, auc_inf_sub_glob, tolerance = 1e-12)
  expect_equal(auciv_no0_per, auciv_no0_glob, tolerance = 1e-12)
  expect_equal(aumciv_no0_per, aumciv_no0_glob, tolerance = 1e-12)
  expect_equal(auciv_no0_na_per, auciv_no0_na_glob, tolerance = 1e-12)
  expect_equal(
    as.numeric(auciv_no0_per),
    as.numeric(auciv_no0_na_per),
    tolerance = 1e-12
  )

  extra_params <- c("aucabove.predose.all", "aucabove.trough.all", "time.above")
  expected_abv_lin <- c(346.5 + 64 / 9, 376.3, 8 + 8 / 9 - 3 / 196)
  expected_abv_linlog <- c(
    124.5 + (98 - 4 * log(3)) / log(2) + 96 / log(5),
    135.7 + 99 / log(2) + 100.8 / log(5),
    8 + 2 * log(6 / 5) / log(2) - 3 / 196
  )
  # Under lin up/log down, [0.5, 1] (100 -> 40, pre-Tmax) uses log instead of
  # linear, reducing both aucabove.* values by 35 - 30 / log(2.5)
  diff_pre_tmax <- 35 - 30 / log(2.5)
  expected_abv_log <- expected_abv_linlog - c(diff_pre_tmax, diff_pre_tmax, 0)

  expect_equal(
    unname(abv_per[extra_params]),
    expected_abv_lin,
    tolerance = 1e-12
  )
  expect_equal(
    unname(abv_per[extra_params]),
    unname(abv_glob[extra_params]),
    tolerance = 1e-12
  )
  expect_equal(
    unname(abv_log[extra_params]),
    expected_abv_log,
    tolerance = 1e-12
  )
  expect_equal(
    unname(abv_linlog[extra_params]),
    expected_abv_linlog,
    tolerance = 1e-12
  )
})

test_that("per-data options override globals for max.missing, keep_interval_cols, conc.blq, and conc.na", {
  local_pknca_options(.default = TRUE)

  # 1. max.missing in summary(): 1 of 4 subjects missing (25%)
  d_mm <- data.frame(
    subject = rep(1:4, each = 3),
    time = rep(c(0, 1, 2), 4),
    conc = c(
      0, 10, 5,
      0, 20, 10,
      0, 30, 15,
      NA_real_, NA_real_, NA_real_
    )
  )
  o_conc_mm <- PKNCAconc(d_mm, conc ~ time | subject)
  ivl_mm <- data.frame(start = 0, end = 2, cmax = TRUE)

  # Global max.missing = 0.5 allows 25% missing; per-data 0.1 gives "NC"
  res_mm_default <- suppressWarnings(pk.nca(PKNCAdata(o_conc_mm, intervals = ivl_mm)))
  res_mm_strict <- suppressWarnings(pk.nca(
    PKNCAdata(o_conc_mm, intervals = ivl_mm, options = list(max.missing = 0.1))
  ))
  expect_false(identical(summary(res_mm_default)$cmax, "NC"))
  expect_identical(summary(res_mm_strict)$cmax, "NC")

  # Global max.missing = 0.1 gives "NC"; per-data 0.5 calculates the summary
  PKNCA.options(max.missing = 0.1)
  res_mm_relaxed <- suppressWarnings(pk.nca(
    PKNCAdata(o_conc_mm, intervals = ivl_mm, options = list(max.missing = 0.5))
  ))
  expect_identical(summary(res_mm_default)$cmax, "NC")
  expect_false(identical(summary(res_mm_relaxed)$cmax, "NC"))
  PKNCA.options(default = TRUE)

  # 2. keep_interval_cols: per-data overrides global NULL and global column name
  d_kic <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  o_conc_kic <- PKNCAconc(d_kic, conc ~ time | subject)
  ivl_visit <- data.frame(start = 0, end = 2, cmax = TRUE, visit = "Day1")
  res_kic_per <- as.data.frame(pk.nca(
    PKNCAdata(o_conc_kic, intervals = ivl_visit, options = list(keep_interval_cols = "visit"))
  ))
  expect_identical(res_kic_per$visit, "Day1")

  PKNCA.options(keep_interval_cols = "visit")
  res_kic_glob <- as.data.frame(pk.nca(PKNCAdata(o_conc_kic, intervals = ivl_visit)))
  expect_identical(res_kic_glob$visit, "Day1")
  ivl_arm <- data.frame(start = 0, end = 2, cmax = TRUE, arm = "B")
  res_kic_override <- as.data.frame(pk.nca(
    PKNCAdata(o_conc_kic, intervals = ivl_arm, options = list(keep_interval_cols = "arm"))
  ))
  expect_identical(res_kic_override$arm, "B")
  PKNCA.options(default = TRUE)

  # 3. conc.blq: per-data "keep" overrides global middle = "drop"
  d_blq <- data.frame(subject = 1, time = c(0, 1, 2, 3, 4), conc = c(0, 10, 0, 10, 0))
  o_conc_blq <- PKNCAconc(d_blq, conc ~ time | subject)
  ivl_blq <- data.frame(start = 0, end = 4, auclast = TRUE, time.above = TRUE, conc_above = 5)
  r_blq_default <- as.data.frame(pk.nca(
    PKNCAdata(o_conc_blq, intervals = ivl_blq, options = list(auc.method = "linear"))
  ))
  r_blq_keep <- as.data.frame(pk.nca(
    PKNCAdata(
      o_conc_blq, intervals = ivl_blq,
      options = list(auc.method = "linear", conc.blq = "keep")
    )
  ))
  expect_equal(r_blq_default$PPORRES[r_blq_default$PPTESTCD == "auclast"], 25)
  expect_equal(r_blq_keep$PPORRES[r_blq_keep$PPTESTCD == "auclast"], 15)
  expect_equal(
    r_blq_default$PPORRES[r_blq_default$PPTESTCD == "time.above"],
    3
  )
  expect_equal(
    r_blq_keep$PPORRES[r_blq_keep$PPTESTCD == "time.above"],
    2
  )

  # 4. conc.na: per-data numeric replacement overrides global "drop"
  d_na <- data.frame(subject = 1, time = c(0, 1, 2, 3), conc = c(0, 10, NA_real_, 10))
  o_conc_na <- PKNCAconc(d_na, conc ~ time | subject)
  ivl_na <- data.frame(start = 0, end = 3, auclast = TRUE)
  r_na_default <- as.data.frame(pk.nca(
    PKNCAdata(o_conc_na, intervals = ivl_na, options = list(auc.method = "linear"))
  ))
  r_na_two <- as.data.frame(pk.nca(
    PKNCAdata(
      o_conc_na, intervals = ivl_na,
      options = list(auc.method = "linear", conc.na = 2)
    )
  ))
  expect_equal(r_na_default$PPORRES, 25)
  expect_equal(r_na_two$PPORRES, 17)
})

# Non-default valid swap values for every option in PKNCA_options_defaults().
# Every new PKNCA option must be added here; the test below fails if any option
# in PKNCA_options_defaults() is missing or unchanged from its default.
option_passthrough_swap_values <- function(
  hl_method_swap = "tobit",
  allow_partial_missing_units_swap = TRUE
) {
  list(
    adj.r.squared.factor = NA_real_,
    r.squared.factor = 0.005,
    max.missing = 0.25,
    auc.method = "linear",
    conc.na = 0.25,
    conc.blq = "keep",
    debug = TRUE,
    first.tmax = FALSE,
    first.tmin = FALSE,
    allow.tmax.in.half.life = TRUE,
    keep_interval_cols = "interval_id",
    min.hl.points = 4,
    max.hl.points = 5,
    min.hl.start.time = 4,
    min.span.ratio = 3,
    max.aucinf.pext = 15,
    min.hl.r.squared = 0.95,
    progress = FALSE,
    tau.choices = c(12, 24),
    auto.interval.method = "legacy",
    auto.interval.tolerance = 0.1,
    single.dose.aucs = check.interval.specification(
      data.frame(start = 0, end = 12, auclast = TRUE)
    ),
    allow_partial_missing_units = allow_partial_missing_units_swap,
    auto_convert_units = FALSE,
    hl_method = hl_method_swap,
    sparse_lambda_z_se = "none",
    adj.tobit.residual.factor = 0.05,
    tobit_n_points_penalty = 0.5,
    tobit_optim_control = list(maxit = 100L)
  )
}

option_passthrough_merge_and_swap <- function(
  options = list(),
  base = PKNCA.options(),
  orig_merge,
  swap_opts,
  state
) {
  merged <- orig_merge(options = options, base = base)
  do.call(PKNCA.options, swap_opts)
  state$swapped <- TRUE
  merged
}

option_passthrough_run_with_swap <- function(o_data, swap_opts) {
  local_pknca_options()
  orig_merge <- merge_pknca_options
  state <- new.env(parent = emptyenv())
  state$swapped <- FALSE
  testthat::local_mocked_bindings(
    merge_pknca_options = purrr::partial(
      option_passthrough_merge_and_swap,
      orig_merge = orig_merge,
      swap_opts = swap_opts,
      state = state
    ),
    .package = "PKNCA"
  )
  res <- suppressMessages(suppressWarnings(pk.nca(o_data)))
  list(
    df = as.data.frame(res),
    swapped = state$swapped,
    after = PKNCA.options()
  )
}

test_that("pk.nca() reads no global option after merge_pknca_options()", {
  local_pknca_options(.default = TRUE)

  defaults <- PKNCA_options_defaults()
  swaps_ll <- option_passthrough_swap_values(hl_method_swap = "tobit")
  swaps_ll_units <- option_passthrough_swap_values(
    hl_method_swap = "tobit",
    allow_partial_missing_units_swap = FALSE
  )
  swaps_tobit <- option_passthrough_swap_values(hl_method_swap = "log-linear")

  # Every option in PKNCA_options_defaults() must have a non-default swap value
  expect_identical(sort(names(swaps_ll)), sort(names(defaults)))
  for (nm in names(defaults)) {
    expect_false(
      identical(swaps_ll[[nm]], defaults[[nm]]),
      info = paste("swap value must differ from default for", nm)
    )
  }

  # Dense fixture with an extravascular group and an IV bolus group, each with
  # tied Cmax, tied Cmin, a BLQ sample between the peaks, a missing
  # concentration, a trailing BLQ, and an LLOQ for Tobit half-life.
  d_conc_dense <- data.frame(
    subject = c(rep(1L, 10L), rep(2L, 10L)),
    time = c(
      0, 1, 2, 3, 4, 5, 6, 8, 12, 16,
      0.5, 1, 2, 3, 4, 5, 6, 8, 12, 16
    ),
    conc = c(
      0, 5, 0, 5, 2.5, NA_real_, 1.25, 0.6, 0.15, 0,
      20, 10, 0, 20, 5, NA_real_, 2.5, 1.2, 0.3, 0
    ),
    lloq = 0.1
  )
  d_dose_dense <- data.frame(
    subject = c(1L, 2L),
    time = c(0, 0),
    dose = c(100, 100),
    route = c("extravascular", "intravascular"),
    duration = c(0, 0)
  )
  o_conc_dense <- PKNCAconc(d_conc_dense, conc ~ time | subject, lloq = "lloq")
  o_dose_dense <- PKNCAdose(
    d_dose_dense,
    dose ~ time | subject,
    route = "route",
    duration = "duration"
  )
  # Units variant with concu present for subject 1 and missing for subject 2 so
  # allow_partial_missing_units decides whether pk.nca() warns or aborts.
  d_conc_dense_units <- d_conc_dense
  d_conc_dense_units$concu <- c(rep("ng/mL", 10L), rep(NA_character_, 10L))
  o_conc_dense_units <- PKNCAconc(
    d_conc_dense_units,
    conc ~ time | subject,
    lloq = "lloq",
    concu = "concu",
    timeu = "hr"
  )
  o_dose_dense_units <- PKNCAdose(
    d_dose_dense,
    dose ~ time | subject,
    route = "route",
    duration = "duration",
    doseu = "mg"
  )
  ivl_dense <- data.frame(
    start = c(0, 0),
    end = c(Inf, 12),
    interval_id = c("inf", "partial"),
    tmax = c(TRUE, FALSE),
    tmin = c(TRUE, FALSE),
    cmax = c(TRUE, FALSE),
    cmin = c(TRUE, FALSE),
    tlast = c(TRUE, FALSE),
    clast.obs = c(TRUE, FALSE),
    auclast = c(TRUE, TRUE),
    aucall = c(TRUE, FALSE),
    aucinf.obs = c(TRUE, FALSE),
    aucint.last = c(FALSE, TRUE),
    aucivlast = c(TRUE, FALSE),
    aucivinf.obs = c(TRUE, FALSE),
    aucivint.last = c(FALSE, TRUE),
    c0 = c(TRUE, FALSE),
    half.life = c(TRUE, FALSE),
    time.above = c(TRUE, FALSE),
    conc_above = c(1, NA_real_)
  )

  # Sparse fixture with tied Cmax, tied Cmin, a BLQ sample between the peaks, a
  # missing concentration, a trailing BLQ, and an LLOQ for Tobit half-life.
  d_conc_sparse <- data.frame(
    subject = rep(1:3, each = 10L),
    time = rep(c(0, 1, 2, 3, 4, 5, 6, 8, 12, 16), 3L),
    conc = c(
      0, 5, 0, 5, 2.5, NA_real_, 1.25, 0.6, 0.15, 0,
      0, 6, 0, 6, 3.0, NA_real_, 1.50, 0.7, 0.18, 0,
      0, 4, 0, 4, 2.0, NA_real_, 1.00, 0.5, 0.12, 0
    ),
    lloq = 0.1
  )
  d_dose_sparse <- data.frame(subject = 1:3, time = 0, dose = 100)
  o_conc_sparse <- PKNCAconc(
    d_conc_sparse,
    conc ~ time | subject,
    sparse = TRUE,
    lloq = "lloq"
  )
  o_dose_sparse <- PKNCAdose(d_dose_sparse, dose ~ time | subject)
  ivl_sparse <- data.frame(
    start = 0,
    end = Inf,
    interval_id = "sparse_inf",
    tmax = TRUE,
    tmin = TRUE,
    auclast = TRUE,
    aucall = TRUE,
    aucinf.obs = TRUE,
    half.life = TRUE
  )

  blq_rule <- list(before.tmax = 0.5, after.tmax = 2)
  cases <- list(
    list(
      label = "dense log-linear",
      data = PKNCAdata(
        o_conc_dense_units,
        o_dose_dense_units,
        intervals = ivl_dense,
        options = list(
          conc.blq = blq_rule,
          allow_partial_missing_units = TRUE
        )
      ),
      swaps = swaps_ll_units,
      expect_partial_missing_units = TRUE
    ),
    list(
      label = "sparse log-linear",
      data = PKNCAdata(
        o_conc_sparse,
        o_dose_sparse,
        intervals = ivl_sparse,
        options = list(conc.blq = blq_rule)
      ),
      swaps = swaps_ll
    ),
    list(
      label = "dense tobit",
      data = PKNCAdata(
        o_conc_dense,
        o_dose_dense,
        intervals = ivl_dense,
        options = list(hl_method = "tobit", conc.blq = blq_rule)
      ),
      swaps = swaps_tobit
    ),
    list(
      label = "sparse tobit",
      data = PKNCAdata(
        o_conc_sparse,
        o_dose_sparse,
        intervals = ivl_sparse,
        options = list(hl_method = "tobit", conc.blq = blq_rule)
      ),
      swaps = swaps_tobit
    )
  )

  for (case in cases) {
    PKNCA.options(default = TRUE)
    base_df <- as.data.frame(
      suppressMessages(suppressWarnings(pk.nca(case$data)))
    )
    swapped <- option_passthrough_run_with_swap(case$data, case$swaps)
    expect_true(swapped$swapped, info = case$label)
    expect_identical(
      swapped$after[names(defaults)],
      case$swaps[names(defaults)],
      info = case$label
    )
    expect_identical(swapped$df, base_df, info = case$label)
    if (isTRUE(case$expect_partial_missing_units)) {
      expect_true("PPORRESU" %in% names(base_df), info = case$label)
      expect_true(anyNA(base_df$PPORRESU), info = case$label)
      expect_true(any(!is.na(base_df$PPORRESU)), info = case$label)
    }
    # Global options were restored after the swap
    expect_identical(PKNCA.options(), defaults, info = case$label)
  }
})

test_that("exported functions with ... reject misspelled arguments with suggestions", {
  d_conc <- data.frame(subject = 1L, time = c(0, 1, 2), conc = c(0, 10, 5))
  res_one <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  u_tbl <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL")
  cc_tss <- c(1, 1.8, 2.3, 2.6, 2.8, 2.9, 2.95)
  tt_tss <- 0:6

  cases <- list(
    list(
      name = "pk.tss",
      fn = pk.tss,
      args = list(
        conc = cc_tss, time = tt_tss, time.dosing = tt_tss,
        type = "stepwise.linear", min_points = 4
      ),
      suggestion = "min.points"
    ),
    list(
      name = "pk.tss.monoexponential",
      fn = pk.tss.monoexponential,
      args = list(
        conc = cc_tss, time = tt_tss, time.dosing = tt_tss,
        output = "single", tss_fraction = 0.8
      ),
      suggestion = "tss.fraction"
    ),
    list(
      name = "pk.tss.stepwise.linear",
      fn = pk.tss.stepwise.linear,
      args = list(
        conc = cc_tss, time = tt_tss, time.dosing = tt_tss,
        min_points = 4
      ),
      suggestion = "min.points"
    ),
    list(
      name = "pk.calc.time_above",
      fn = pk.calc.time_above,
      args = list(
        conc = c(0, 10, 2, 0.5), time = 0:3, conc_above = 1,
        methd = "linear"
      ),
      suggestion = "method"
    ),
    list(
      name = "pk.calc.auciv_pbext",
      fn = pk.calc.auciv_pbext,
      args = list(
        conc = c(0, 10, 5), time = 0:2, auc = 10, auciv = 20,
        conc_blq = "drop"
      ),
      suggestion = "conc.blq"
    ),
    list(
      name = "pknca_unit_conversion (PKNCAresults)",
      fn = pknca_unit_conversion,
      args = list(object = res_one, units = u_tbl, allow_partial = TRUE),
      suggestion = "allow_partial_missing_units"
    ),
    list(
      name = "pknca_unit_conversion (data.frame)",
      fn = pknca_unit_conversion,
      args = list(
        object = as.data.frame(res_one), units = u_tbl, allow_partial = TRUE
      ),
      suggestion = "allow_partial_missing_units"
    )
  )

  for (case in cases) {
    err <- expect_error(
      do.call(case$fn, case$args),
      class = "pknca_error_unknown_argument",
      info = case$name
    )
    expect_match(
      conditionMessage(err),
      sprintf("did you mean `%s`?", case$suggestion),
      fixed = TRUE,
      info = case$name
    )
  }
})
