test_that("exclude_nca", {
  my_conc <- PKNCAconc(data.frame(conc=c(1.1^(3:0), 1.1), time=0:4, subject=1), conc~time|subject)
  my_data <- PKNCAdata(my_conc, intervals=data.frame(start=0, end=Inf, aucinf.obs=TRUE, aucpext.inf.obs=TRUE))
  suppressMessages(
    my_result <- pk.nca(my_data)
  )

  my_result_excluded <- exclude(my_result, FUN=exclude_nca_max.aucinf.pext())
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, nrow(my_result_excluded$result)-2),
                 rep("aucpext > 20", 2)))

  my_result_excluded <- exclude(my_result, FUN=exclude_nca_max.aucinf.pext(50))
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, nrow(my_result_excluded$result)-2),
                 rep("aucpext > 50", 2)))

  my_result_excluded <- exclude(my_result, FUN=exclude_nca_span.ratio())
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, 4),
                 rep("span.ratio < 2", 12)))
  my_result_excluded <- exclude(my_result, FUN=exclude_nca_span.ratio(1))
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, 4),
                 rep("span.ratio < 1", 12)))

  my_result_excluded <- exclude(my_result, FUN=exclude_nca_min.hl.r.squared())
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, 4),
                 rep("r.squared < 0.9", 12)))
  my_result_excluded <- exclude(my_result, FUN=exclude_nca_min.hl.r.squared(0.95))
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, 4),
                 rep("r.squared < 0.95", 12)))

  my_result_excluded <- exclude(my_result, FUN=exclude_nca_min.hl.adj.r.squared())
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, 4),
                 rep("adj.r.squared < 0.9", 12)))
  my_result_excluded <- exclude(my_result, FUN=exclude_nca_min.hl.adj.r.squared(0.95))
  expect_equal(as.data.frame(my_result_excluded)$exclude,
               c(rep(NA_character_, 4),
                 rep("adj.r.squared < 0.95", 12)))

  my_data <- PKNCAdata(my_conc, intervals=data.frame(start=0, end=Inf, cmax=TRUE))
  suppressMessages(
    my_result <- pk.nca(my_data)
  )
  expect_equal(my_result,
               exclude(my_result, FUN=exclude_nca_max.aucinf.pext()),
               info="Result is ignored when not calculated")
  expect_equal(my_result,
               exclude(my_result, FUN=exclude_nca_span.ratio()),
               info="Result is ignored when not calculated")
  expect_equal(my_result,
               exclude(my_result, FUN=exclude_nca_min.hl.r.squared()),
               info="Result is ignored when not calculated")
  expect_equal(my_result,
               exclude(my_result, FUN=exclude_nca_min.hl.adj.r.squared()),
               info="Result is ignored when not calculated")
})

test_that("exclude_nca_max.aucinf.pext", {
  my_conc <- PKNCAconc(data.frame(conc=c(1.1^(3:0), 1.1), time=0:4, subject=1), conc~time|subject)
  my_data <- PKNCAdata(my_conc, intervals=data.frame(start=0, end=Inf, aucpext.inf.pred=TRUE, aucpext.inf.obs=TRUE))
  suppressMessages(
    my_result <- pk.nca(my_data)
  )
  expect_equal(
    as.data.frame(my_result)$exclude,
    rep(NA_character_, nrow(as.data.frame(my_result)))
  )
  my_result_exclude_20 <- exclude(my_result, FUN = exclude_nca_max.aucinf.pext(max.aucinf.pext = 20))
  expect_equal(
    as.data.frame(my_result_exclude_20)$exclude,
    c(rep(NA_character_, nrow(as.data.frame(my_result_exclude_20))-4), rep("aucpext > 20", 4))
  )
  my_result_exclude_50 <- exclude(my_result, FUN = exclude_nca_max.aucinf.pext(max.aucinf.pext = 50))
  expect_equal(
    as.data.frame(my_result_exclude_50)$exclude,
    c(rep(NA_character_, nrow(as.data.frame(my_result_exclude_50))-4), rep("aucpext > 50", 4))
  )
})

test_that("exclude_nca_max.aucinf.pext checks aucivpext.inf.obs and aucivpext.inf.pred for IV bolus", {
  # Short bolus profile where aucivpext.inf.obs and aucivpext.inf.pred exceed 20%
  d_high <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2),
    conc = c(80, 72, 62, 48)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_data_high <- PKNCAdata(
    PKNCAconc(d_high, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0)
  )
  res_high <- pk.nca(o_data_high)
  df_high_raw <- as.data.frame(res_high)
  pext_high <- df_high_raw$PPORRES[df_high_raw$PPTESTCD == "aucivpext.inf.obs"]
  expect_gt(pext_high, 20)

  res_high_excl <- exclude(res_high, FUN = exclude_nca_max.aucinf.pext(20))
  df_high_excl <- as.data.frame(res_high_excl)
  iv_obs_deps <- get.parameter.deps("aucivinf.obs")
  in_deps <- df_high_excl$PPTESTCD %in% iv_obs_deps
  expect_true(all(c("aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs", "cl.iv.inf.obs") %in% df_high_excl$PPTESTCD[in_deps]))
  # Without a measured t = 0 sample, aucivpbext.inf.obs already carries the
  # measured-t0 exclusion reason before aucivpext > 20 is appended.
  expected_high_excl <- ifelse(
    df_high_excl$PPTESTCD[in_deps] == "aucivpbext.inf.obs",
    paste(auciv_pbext_no_t0_reason, "aucivpext > 20", sep = "; "),
    "aucivpext > 20"
  )
  expect_equal(df_high_excl$exclude[in_deps], expected_high_excl)
  # Parameters outside aucivinf.obs's dependants (including plain aucinf.obs)
  # are not excluded
  expect_true(all(is.na(df_high_excl$exclude[!in_deps])))
  expect_true("aucinf.obs" %in% df_high_excl$PPTESTCD[!in_deps])

  # Complete bolus profile where aucivpext.inf.obs (~0.98%) is below 20%
  d_low <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  o_data_low <- PKNCAdata(
    PKNCAconc(d_low, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0)
  )
  res_low <- pk.nca(o_data_low)
  res_low_excl <- exclude(res_low, FUN = exclude_nca_max.aucinf.pext(20))
  df_low_excl <- as.data.frame(res_low_excl)
  is_low_pbext <- df_low_excl$PPTESTCD == "aucivpbext.inf.obs"
  expect_identical(df_low_excl$exclude[is_low_pbext], auciv_pbext_no_t0_reason)
  expect_true(all(is.na(df_low_excl$exclude[!is_low_pbext])))

  # Predicted-Clast bolus profile checks aucivpext.inf.pred
  iv_pred <- pknca_interval_table(0, Inf, dosing = "single", route = "iv_bolus", clast_type = "pred")
  res_pred <- pk.nca(PKNCAdata(
    PKNCAconc(d_high, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0),
    intervals = iv_pred
  ))
  res_pred_excl <- exclude(res_pred, FUN = exclude_nca_max.aucinf.pext(20))
  df_pred_excl <- as.data.frame(res_pred_excl)
  iv_pred_deps <- get.parameter.deps("aucivinf.pred")
  in_pred_deps <- df_pred_excl$PPTESTCD %in% iv_pred_deps
  expect_true(all(c("aucivinf.pred", "aucivpext.inf.pred", "cl.iv.inf.pred") %in% df_pred_excl$PPTESTCD[in_pred_deps]))
  expected_pred_excl <- ifelse(
    df_pred_excl$PPTESTCD[in_pred_deps] == "aucivpbext.inf.pred",
    paste(auciv_pbext_no_t0_reason, "aucivpext > 20", sep = "; "),
    "aucivpext > 20"
  )
  expect_equal(df_pred_excl$exclude[in_pred_deps], expected_pred_excl)
  expect_true(all(is.na(df_pred_excl$exclude[!in_pred_deps])))
})

test_that("exclude_nca_max.aucinf.pext judges the IV bolus AUCs by aucivpext alone", {
  # The plain percent extrapolated is above 60 and the IV bolus one below
  o_data <- PKNCAdata(
    PKNCAconc(
      data.frame(id = 1, time = c(0, 0.25, 0.5, 1, 2), conc = c(0, 80, 72, 62, 48)),
      conc ~ time | id
    ),
    PKNCAdose(
      data.frame(id = 1, time = 0, dose = 100), dose ~ time | id,
      route = "intravascular", duration = 0
    ),
    intervals =
      data.frame(
        start = 0, end = Inf,
        aucpext.inf.obs = TRUE, cl.inf.obs = TRUE,
        aucivpext.inf.obs = TRUE, cl.iv.inf.obs = TRUE
      )
  )
  res <- pk.nca(o_data)
  df_res <- as.data.frame(res)
  value <- stats::setNames(df_res$PPORRES, df_res$PPTESTCD)
  expect_equal(round(value[["aucpext.inf.obs"]], 1), 60.4)
  expect_equal(round(value[["aucivpext.inf.obs"]], 1), 58.3)

  df_excl <- as.data.frame(exclude(res, FUN = exclude_nca_max.aucinf.pext(60)))
  excluded <- df_excl$PPTESTCD[!is.na(df_excl$exclude)]
  expect_setequal(excluded, c("aucinf.obs", "aucpext.inf.obs", "cl.inf.obs"))
  expect_equal(unique(df_excl$exclude[!is.na(df_excl$exclude)]), "aucpext > 60")
})

test_that("exclude_nca_max.aucinf.pext judges route-switching IV MRT/Vss by aucpext for infusions and aucivpext for boluses", {
  # Short IV infusion profile where aucpext.inf.obs > 20%
  d_inf <- data.frame(
    id = 1,
    time = c(0, 0.5, 1, 2, 3, 4),
    conc = c(0, 40, 80, 72, 62, 48)
  )
  o_data_inf <- PKNCAdata(
    PKNCAconc(d_inf, conc ~ time | id),
    PKNCAdose(
      data.frame(id = 1, time = 0, dose = 100, dur = 1), dose ~ time | id,
      route = "intravascular", duration = "dur"
    ),
    intervals = data.frame(
      start = 0, end = Inf,
      aucpext.inf.obs = TRUE, mrt.iv.inf.obs = TRUE, vss.iv.inf.obs = TRUE
    )
  )
  res_inf <- pk.nca(o_data_inf)
  df_inf_excl <- as.data.frame(
    exclude(res_inf, FUN = exclude_nca_max.aucinf.pext(20))
  )
  exc_inf <- stats::setNames(df_inf_excl$exclude, df_inf_excl$PPTESTCD)
  expect_equal(exc_inf[["mrt.iv.inf.obs"]], "aucpext > 20")
  expect_equal(exc_inf[["vss.iv.inf.obs"]], "aucpext > 20")

  # Bolus with both aucpext.inf.obs (> 60%) and aucivpext.inf.obs (< 60%):
  # route-switching mrt.iv.inf.obs and vss.iv.inf.obs are judged by aucivpext alone
  o_data_bolus <- PKNCAdata(
    PKNCAconc(
      data.frame(id = 1, time = c(0, 0.25, 0.5, 1, 2), conc = c(0, 80, 72, 62, 48)),
      conc ~ time | id
    ),
    PKNCAdose(
      data.frame(id = 1, time = 0, dose = 100), dose ~ time | id,
      route = "intravascular", duration = 0
    ),
    intervals = data.frame(
      start = 0, end = Inf,
      aucpext.inf.obs = TRUE, aucivpext.inf.obs = TRUE,
      mrt.iv.inf.obs = TRUE, vss.iv.inf.obs = TRUE
    )
  )
  res_bolus <- pk.nca(o_data_bolus)
  df_bolus_excl <- as.data.frame(
    exclude(res_bolus, FUN = exclude_nca_max.aucinf.pext(60))
  )
  exc_bolus <- stats::setNames(df_bolus_excl$exclude, df_bolus_excl$PPTESTCD)
  expect_equal(exc_bolus[["aucpext.inf.obs"]], "aucpext > 60")
  expect_true(is.na(exc_bolus[["mrt.iv.inf.obs"]]))
  expect_true(is.na(exc_bolus[["vss.iv.inf.obs"]]))

  df_bolus_excl20 <- as.data.frame(
    exclude(res_bolus, FUN = exclude_nca_max.aucinf.pext(20))
  )
  exc_bolus20 <- stats::setNames(df_bolus_excl20$exclude, df_bolus_excl20$PPTESTCD)
  expect_equal(exc_bolus20[["mrt.iv.inf.obs"]], "aucivpext > 20")
  expect_equal(exc_bolus20[["vss.iv.inf.obs"]], "aucivpext > 20")

  # Single bolus requesting aucpext.inf.obs and mrt.iv.inf.obs without
  # aucivpext.inf.obs: plain aucpext.inf.obs still judges mrt.iv.inf.obs
  o_data_bolus_no_ivpext <- PKNCAdata(
    PKNCAconc(
      data.frame(id = 1, time = c(0, 0.25, 0.5, 1, 2), conc = c(0, 80, 72, 62, 48)),
      conc ~ time | id
    ),
    PKNCAdose(
      data.frame(id = 1, time = 0, dose = 100), dose ~ time | id,
      route = "intravascular", duration = 0
    ),
    intervals = data.frame(
      start = 0, end = Inf,
      aucpext.inf.obs = TRUE, mrt.iv.inf.obs = TRUE, vss.iv.inf.obs = TRUE
    )
  )
  res_bolus_no_ivpext <- pk.nca(o_data_bolus_no_ivpext)
  df_no_ivpext <- as.data.frame(
    exclude(res_bolus_no_ivpext, FUN = exclude_nca_max.aucinf.pext(20))
  )
  exc_no_ivpext <- stats::setNames(df_no_ivpext$exclude, df_no_ivpext$PPTESTCD)
  expect_equal(exc_no_ivpext[["aucpext.inf.obs"]], "aucpext > 20")
  expect_equal(exc_no_ivpext[["mrt.iv.inf.obs"]], "aucpext > 20")
  expect_equal(exc_no_ivpext[["vss.iv.inf.obs"]], "aucpext > 20")

  # Same when aucivpext.inf.obs is present but NA
  res_bolus_na_ivpext <- res_bolus
  res_bolus_na_ivpext$result$PPORRES[
    res_bolus_na_ivpext$result$PPTESTCD == "aucivpext.inf.obs"
  ] <- NA_real_
  df_na_ivpext <- as.data.frame(
    exclude(res_bolus_na_ivpext, FUN = exclude_nca_max.aucinf.pext(20))
  )
  exc_na_ivpext <- stats::setNames(df_na_ivpext$exclude, df_na_ivpext$PPTESTCD)
  expect_equal(exc_na_ivpext[["mrt.iv.inf.obs"]], "aucpext > 20")
  expect_equal(exc_na_ivpext[["vss.iv.inf.obs"]], "aucpext > 20")
})

test_that("exclude_nca_count_conc_measured", {
  my_conc <- PKNCAconc(data.frame(conc=c(1.1^(c(3:0, -Inf)), 1.1), time=0:5, subject = 1), conc~time|subject)
  my_data <- PKNCAdata(my_conc, intervals=data.frame(start=0, end=Inf, aucinf.obs=TRUE, aucpext.inf.obs=TRUE, count.conc.measured = TRUE))
  suppressMessages(
    my_result <- pk.nca(my_data)
  )
  expect_equal(
    as.data.frame(my_result)$exclude,
    rep(NA_character_, 17)
  )
  my_result_exclude5 <- exclude(my_result, FUN = exclude_nca_count_conc_measured(min_count = 5))
  expect_equal(
    as.data.frame(my_result_exclude5)$exclude,
    rep(NA_character_, 17)
  )
  my_result_exclude10 <- exclude(my_result, FUN = exclude_nca_count_conc_measured(min_count = 10))
  expect_equal(
    as.data.frame(my_result_exclude10)$exclude,
    c("count.conc.measured < 10", rep(NA_character_, 14), rep("count.conc.measured < 10", 2))
  )
})

test_that("exclude_nca_tmax_early", {
  my_conc <- PKNCAconc(data.frame(conc=c(1.1^(c(3:0, -Inf)), 1.1), time=0:5, subject = 1), conc~time|subject)
  my_data <- PKNCAdata(my_conc, intervals=data.frame(start=0, end=Inf, auclast = TRUE, half.life = TRUE))
  suppressMessages(
    my_result <- pk.nca(my_data)
  )
  expect_equal(
    as.data.frame(my_result)$exclude,
    rep(NA_character_, nrow(as.data.frame(my_result)))
  )
  my_result_exclude_1 <- exclude(my_result, FUN = exclude_nca_tmax_early(tmax_early = 1))
  expect_equal(
    as.data.frame(my_result_exclude_1)$exclude,
    rep("tmax < 1 (likely missed dose, insufficient PK samples, or PK sample swap)", nrow(as.data.frame(my_result_exclude_1)))
  )
  my_result_exclude_0 <- exclude(my_result, FUN = exclude_nca_tmax_0())
  expect_equal(
    as.data.frame(my_result_exclude_0)$exclude,
    rep("tmax <= 0 (likely missed dose, insufficient PK samples, or PK sample swap)", nrow(as.data.frame(my_result_exclude_0)))
  )
  # This should never happen in real code
  expect_error(
    exclude_nca_tmax_early()(data.frame(PPTESTCD = "tmax", PPORRES = 1:2)),
    regexp = "Should not see more than one tmax (please report this as a bug)",
    fixed = TRUE
  )
})

test_that("the default exclude_nca_tmax_early() excludes only a negative Tmax; exclude_nca_tmax_0() also excludes a Tmax of 0", {
  # The registered descriptions of the two rules say this
  results <-
    data.frame(
      PPTESTCD = c("tmax", "auclast"),
      PPORRES = c(0, 5),
      stringsAsFactors = FALSE
    )
  expect_equal(exclude_nca_tmax_early()(results), c(NA_character_, NA_character_))
  expect_equal(
    exclude_nca_tmax_0()(results),
    rep("tmax <= 0 (likely missed dose, insufficient PK samples, or PK sample swap)", 2)
  )
  negative <- results
  negative$PPORRES[1] <- -1
  expect_equal(
    exclude_nca_tmax_early()(negative),
    rep("tmax < 0 (likely missed dose, insufficient PK samples, or PK sample swap)", 2)
  )
})

test_that("exclude_nca_by_param works as expected", {
  # Define the input
  my_conc <- PKNCAconc(data.frame(conc=c(1.1^(3:0), 1.1), time=0:4, subject=1), conc~time|subject)
  my_data <- PKNCAdata(my_conc, intervals=data.frame(start=0, end=Inf, span.ratio=TRUE))
  suppressMessages(
    my_result <- pk.nca(my_data)
  )

  # excludes rows based on min_thr
  res_min_excluded <- PKNCA::exclude(
    my_result,
    FUN = exclude_nca_by_param("span.ratio", min_thr = 100)
  )
  expect_equal(
    as.data.frame(res_min_excluded)$exclude,
    c(rep(NA, 11), "span.ratio < 100")
  )

  # does not exclude rows when min_thr is not met
  res_min_not_excluded <- PKNCA::exclude(
    my_result,
    FUN = exclude_nca_by_param("span.ratio", min_thr = 0.01)
  )
  expect_equal(
    as.data.frame(res_min_not_excluded)$exclude,
    rep(NA_character_, 12)
  )

  # excludes rows based on max_thr
  res_max_excluded <- PKNCA::exclude(
    my_result,
    FUN = exclude_nca_by_param("span.ratio", max_thr = 0.01)
  )
  expect_equal(
    as.data.frame(res_max_excluded)$exclude,
    c(rep(NA, 11), "span.ratio > 0.01")
  )

  # does not exclude rows when max_thr is not exceeded
  res_max_not_excluded <- PKNCA::exclude(
    my_result,
    FUN = exclude_nca_by_param("span.ratio", max_thr = 100)
  )
  expect_equal(
    as.data.frame(res_max_not_excluded)$exclude,
    rep(NA_character_, 12)
  )

  # throws an error for invalid min_thr
  expect_error(
    exclude_nca_by_param("span.ratio", min_thr = "invalid"),
    "Assertion on 'min_thr' failed: Must be of type 'number'"
  )

  # throws an error for invalid max_thr
  expect_error(
    exclude_nca_by_param(parameter = "span.ratio", max_thr = c(1, 2)),
    "Assertion on 'max_thr' failed: Must have length 1"
  )

  # throws an error when min_thr is greater than max_thr
  expect_error(
    exclude_nca_by_param("span.ratio", min_thr = 10, max_thr = 5),
    "if both defined min_thr must be less than max_thr"
  )

  # returns the original object with a missing-parameter warning when not found
  expect_warning(
    res <- PKNCA::exclude(
      my_result,
      FUN = exclude_nca_by_param("nonexistent", min_thr = 0)
    ),
    class = "pknca_warning_exclude_parameter_missing"
  )
  expect_true(all(is.na(as.data.frame(res)$exclude)))

  # returns the object when the parameter's value is NA
  my_result_na <- my_result
  my_result_na$result$PPORRES <- NA
  res <- PKNCA::exclude(
    my_result_na,
    FUN = exclude_nca_by_param("span.ratio", min_thr = 0)
  )
  expect_true(all(is.na(as.data.frame(res)$exclude)))

  # marks records associated with the affected_parameters
  res <- PKNCA::exclude(
    my_result,
    FUN = exclude_nca_by_param(
      "span.ratio", min_thr = 0.01, affected_parameters = c("lambda.z", "span.ratio")
    )
  )
  # All span.ratio records should be NA (not excluded)
  expect_true(all(is.na(as.data.frame(res)$exclude[res$result$PPTESTCD == "span.ratio"])))
  expect_true(all(is.na(as.data.frame(res)$exclude[res$result$PPTESTCD == "lambda.z"])))

  # produces an error when more than 1 PPORRES is per parameter (should never happen in real code)
  expect_error(
    exclude_nca_by_param(
      param = "r.squared",
      min_thr = 0.7
    )(data.frame(PPTESTCD = "r.squared", PPORRES = c(1, 1))),
    regexp = "Should not see more than one r.squared (please report this as a bug)",
    fixed = TRUE
  )
})

test_that("half-life QC rules never exclude interval AUCs/AUMCs or parameters derived only from them", {
  d_conc <-
    data.frame(
      subject = 1,
      time = c(0, 0.5, 1, 2, 4, 8, 12, 24),
      conc = c(0, 8, 10, 7, 4, 2, 1.2, 0.4)
    )
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  # The first interval ends before Tlast (24), so it only interpolates; the
  # second reaches past Tlast and extrapolates with the half-life.
  intervals <-
    data.frame(
      start = c(0, 0),
      end = c(12, 36),
      aucinf.obs = TRUE,
      aucint.inf.obs = TRUE,
      aucint.inf.pred = TRUE,
      aumcint.inf.obs = TRUE,
      aumcint.inf.pred = TRUE,
      cl.int.inf.obs = TRUE,
      cav.int.inf.obs = TRUE,
      mrt.int.inf.obs = TRUE,
      vss.int.inf.obs = TRUE,
      kel.int.inf.obs = TRUE,
      thalf.eff.int.inf.obs = TRUE,
      vz.int.inf.obs = TRUE,
      half.life = TRUE,
      span.ratio = TRUE
    )
  # Requesting both aucinf.obs and interval-AUC derived parameters in one
  # interval intentionally mixes AUC bases to compare their exclusions together
  o_data <- suppressWarnings(PKNCAdata(o_conc, o_dose, intervals = intervals))
  my_result <- suppressWarnings(pk.nca(o_data))
  res_df <- as.data.frame(my_result)
  # The method column still records that the half-life was used on the
  # post-Tlast interval (and not on the pre-Tlast interval)
  expect_match(
    res_df$PPANMETH[res_df$PPTESTCD == "aucint.inf.obs" & res_df$end == 36],
    "Extrapolation: half-life",
    fixed = TRUE
  )
  expect_match(
    res_df$PPANMETH[res_df$PPTESTCD == "aucint.inf.obs" & res_df$end == 12],
    "Extrapolation: none",
    fixed = TRUE
  )

  # Thresholds no half-life meets: exclude half.life, aucinf.obs, and
  # vz.int.inf.obs (which depends on lambda.z directly), but never the interval
  # AUCs/AUMCs or parameters derived only from them.
  kept_params <- c(
    "aucint.inf.obs", "aucint.inf.pred",
    "aumcint.inf.obs", "aumcint.inf.pred",
    "cl.int.inf.obs", "cav.int.inf.obs", "mrt.int.inf.obs",
    "vss.int.inf.obs", "kel.int.inf.obs", "thalf.eff.int.inf.obs"
  )
  excluded_params <- c("half.life", "aucinf.obs", "vz.int.inf.obs")
  rules <- list(
    list(fun = exclude_nca_span.ratio(min.span.ratio = 5), reason = "span.ratio < 5"),
    list(fun = exclude_nca_min.hl.r.squared(1), reason = "r.squared < 1"),
    list(fun = exclude_nca_min.hl.adj.r.squared(1), reason = "adj.r.squared < 1")
  )
  for (rule in rules) {
    excluded <- as.data.frame(exclude(my_result, FUN = rule$fun))
    for (interval_end in c(12, 36)) {
      for (param in excluded_params) {
        expect_equal(
          excluded$exclude[excluded$PPTESTCD == param & excluded$end == interval_end],
          rule$reason,
          info = paste(rule$reason, param, interval_end)
        )
      }
      for (param in kept_params) {
        expect_equal(
          excluded$exclude[excluded$PPTESTCD == param & excluded$end == interval_end],
          NA_character_,
          info = paste(rule$reason, param, interval_end)
        )
      }
    }
  }
})

test_that("a parameter depending on the half-life directly keeps a half-life exclusion", {
  my_conc <- PKNCAconc(data.frame(conc = c(1.1^(3:0), 1.1), time = 0:4, subject = 1), conc~time|subject)
  my_data <- PKNCAdata(my_conc, intervals = data.frame(start = 0, end = Inf, aucinf.obs = TRUE))
  suppressMessages(my_result <- pk.nca(my_data))
  excluded <- as.data.frame(exclude(my_result, FUN = exclude_nca_span.ratio()))
  expect_equal(
    excluded$exclude[excluded$PPTESTCD %in% "aucinf.obs"],
    "span.ratio < 2"
  )
})

test_that("half-life exclusion rules omit interval AUCs and derived parameters without a method column", {
  slice <-
    data.frame(
      PPTESTCD = c("span.ratio", "aucinf.obs", "vz.int.inf.obs", "aucint.inf.obs", "cl.int.inf.obs"),
      PPORRES = c(1, 5, 10, 4, 2)
    )
  expect_equal(
    exclude_nca_span.ratio(2)(slice),
    c("span.ratio < 2", "span.ratio < 2", "span.ratio < 2", NA_character_, NA_character_)
  )
  # Degenerate slices
  expect_equal(
    exclude_nca_span.ratio(2)(data.frame(PPTESTCD = character(), PPORRES = numeric())),
    character()
  )
  expect_equal(
    exclude_nca_span.ratio(2)(data.frame(PPTESTCD = "aucint.inf.obs", PPORRES = NA_real_)),
    NA_character_
  )
})

test_that("exclude_nca_halflife_affected_parameters() derives exclusions dynamically from the registry", {
  local_interval_cols()

  # New parameter depending only on an interval AUC (e.g. dose-normalized)
  add.interval.col(
    name = "pknca_test_aucint_dn",
    FUN = "pk.calc.dn",
    unit_type = "auc_dosenorm",
    pretty_name = "Test interval AUC DN",
    depends = "aucint.inf.obs"
  )
  # New parameter depending on both an interval AUC and lambda.z directly
  add.interval.col(
    name = "pknca_test_mixed_hl",
    FUN = "pk.calc.vz",
    unit_type = "volume",
    pretty_name = "Test mixed half-life param",
    depends = c("aucint.inf.obs", "lambda.z")
  )
  # Companion parameter (FUN = NA) depending on an interval AUC
  add.interval.col(
    name = "pknca_test_aucint_companion",
    FUN = NA,
    unit_type = "auc",
    pretty_name = "Test interval AUC companion",
    depends = "aucint.inf.obs"
  )

  affected <- exclude_nca_halflife_affected_parameters()
  expect_false("pknca_test_aucint_dn" %in% affected)
  expect_false("pknca_test_aucint_companion" %in% affected)
  expect_true("pknca_test_mixed_hl" %in% affected)

  # Direct evaluation with a rule confirms the dynamic set is enforced
  slice <-
    data.frame(
      PPTESTCD = c("span.ratio", "pknca_test_aucint_dn", "pknca_test_aucint_companion", "pknca_test_mixed_hl"),
      PPORRES = c(1, 2, 3, 4)
    )
  expect_equal(
    exclude_nca_span.ratio(2)(slice),
    c("span.ratio < 2", NA_character_, NA_character_, "span.ratio < 2")
  )
})

test_that("exclude_nca_by_param() checks thresholds without testthat", {
  # A bad threshold is an ordinary error, not a failed testthat expectation
  err <- tryCatch(exclude_nca_by_param("cmax", min_thr = "a"), error = function(e) e)
  expect_s3_class(err, "error")
  expect_false(inherits(err, "expectation"))
  expect_match(conditionMessage(err), "Assertion on 'min_thr' failed", fixed = TRUE)
})

test_that("exclusion rules do not load testthat", {
  # A separate R session with the installed package, where testthat is not
  # already loaded
  pknca_path <- getNamespaceInfo("PKNCA", "path")
  skip_if(
    dir.exists(file.path(pknca_path, "man")),
    "The installed package is needed (run under R CMD check, not devtools::load_all())"
  )
  code <-
    sprintf(
      "suppressMessages(library(PKNCA, lib.loc = '%s')); invisible(pknca_exclude_rules()); invisible(exclude_nca_by_param('cmax', min_thr = 1)); cat(isNamespaceLoaded('testthat'))",
      normalizePath(dirname(pknca_path), winslash = "/")
    )
  out <- system2(file.path(R.home("bin"), "Rscript"), args = c("-e", shQuote(code)), stdout = TRUE, stderr = TRUE)
  expect_equal(utils::tail(out, 1), "FALSE")
})

# The main fixture's Tmax values 1, 1, 2, 2, 2, and 8 have quartiles 1.25 and
# 2:  the inner fences are 0.125 and 3.125 hours (widened 10% to 0.1125 and
# 3.4375), and the outer fences -1 and 4.25 hours (0 and 4.675 after limiting
# at the interval start and widening 10%)
tmax_coverage_reason_nominal <-
  "no sample in the outer Tmax range of the group (nominal time 0 to 4.675 hr after the interval start, nearest sample at 8 hr)"

test_that("exclude_nca_tmax_coverage excludes a subject with no sample within the outer fences and tells of one missing some", {
  o_nca <- tmax_coverage_results()
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), "pknca_message_tmax_coverage_partial")
  result <- as.data.frame(collected$value)
  # Every parameter of subject 6, and nothing else, is excluded
  expect_equal(
    result$exclude,
    c(rep(NA_character_, 15), rep(tmax_coverage_reason_nominal, 3))
  )
  expect_equal(result$subject[!is.na(result$exclude)], rep(6, 3))
  # Subject 5 gets a message, once, and is not excluded
  expect_length(collected$conditions, 1)
  partial <- collected$conditions[[1]]
  expect_equal(
    conditionMessage(partial),
    "Cmax and Tmax may be unreliable for start=0, end=24, subject=5:  no usable sample at nominal time 1 hr, within the inner Tmax range of the group (nominal time 0.1125 to 3.4375 hr after the interval start)"
  )
  expect_equal(partial$group, data.frame(start = 0, end = 24, subject = 5))
  expect_equal(partial$tmax_range, c(0.1125, 3.4375))
  expect_equal(partial$time_nominal_missing, 1)
  expect_equal(partial$reason, "NA concentration")
})

test_that("exclude_nca_tmax_coverage treats NA concentrations at the nominal times as missing samples", {
  d_conc <- tmax_coverage_conc()
  # Subject 6 gets rows at the nominal times it missed, with NA concentrations
  d_conc <-
    rbind(
      d_conc,
      data.frame(subject = 6, time_nominal = c(0.5, 1, 2, 4), time = c(0.5, 1, 2, 4), conc = NA_real_)
    )
  o_nca <- tmax_coverage_results(d_conc)
  result <- as.data.frame(suppressMessages(exclude(o_nca, FUN = exclude_nca_tmax_coverage())))
  expect_equal(result$exclude[result$subject == 6], rep(tmax_coverage_reason_nominal, 3))
  expect_true(all(is.na(result$exclude[result$subject != 6])))
  missing_samples <- pknca_missing_samples(o_nca)
  expect_equal(missing_samples$reason[missing_samples$subject == 6], rep("NA concentration", 4))
})

test_that("exclude_nca_tmax_coverage treats excluded concentrations as missing samples", {
  d_conc <- tmax_coverage_conc()
  d_conc$excl <- NA_character_
  # Subject 4 has its samples within the Tmax range excluded
  d_conc$excl[d_conc$subject == 4 & d_conc$time_nominal %in% c(0.5, 1, 2)] <- "Swap"
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", exclude = "excl", timeu = "hr", concu = "ng/mL")
  o_dose <- PKNCAdose(data.frame(subject = unique(d_conc$subject), time = 0, dose = 1), dose ~ time | subject, route = "extravascular")
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE))))
  collected <- collect_conditions(suppressWarnings(exclude(o_nca, FUN = exclude_nca_tmax_coverage())), "pknca_message_tmax_coverage_partial")
  outliers <- collect_conditions(suppressMessages(exclude(o_nca, FUN = exclude_nca_tmax_coverage())), "pknca_warning_tmax_coverage_outlier")
  result <- as.data.frame(collected$value)
  # Subject 4 now has Tmax at 4 hours:  the Tmax values 1, 1, 2, 4, 2, and 8
  # have quartiles 1.25 and 3.5, so the inner range is 0 to 6.875 hours (0 to
  # 7.5625 widened) and the outer range 0 to 10.25 hours (0 to 11.275 widened).
  # After an extravascular dose, the predose sample of subject 6 does not count,
  # and its 8-hour sample is only within the outer range, so it is flagged and
  # not excluded.
  expect_equal(result$PPORRES[result$subject == 4 & result$PPTESTCD == "tmax"], 4)
  expect_true(all(is.na(result$exclude)))
  expect_length(outliers$conditions, 1)
  expect_equal(outliers$conditions[[1]]$group$subject, 6)
  expect_equal(outliers$conditions[[1]]$nearest_sample, 8)
  # Subjects 4 (excluded samples) and 5 (an NA concentration) are missing
  # samples in the inner range
  expect_equal(
    vapply(collected$conditions, function(x) x$group$subject, FUN.VALUE = 1),
    c(4, 5)
  )
  expect_equal(collected$conditions[[1]]$time_nominal_missing, c(0.5, 1, 2))
  expect_equal(collected$conditions[[1]]$reason, rep("excluded", 3))
  expect_match(
    conditionMessage(collected$conditions[[1]]),
    "no usable sample at nominal time 0.5, 1, 2 hr, within the inner Tmax range of the group (nominal time 0 to 7.5625 hr after the interval start)",
    fixed = TRUE
  )
})

test_that("exclude_nca_tmax_coverage uses the actual times without nominal times", {
  d_conc <- tmax_coverage_conc()
  d_conc$time <- d_conc$time + 0.05 * (d_conc$time > 0)
  o_nca <- tmax_coverage_results(d_conc, time.nominal = NULL)
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), c("warning", "message"))
  result <- as.data.frame(collected$value)
  expect_equal(
    result$exclude[result$subject == 6],
    rep("no sample in the outer Tmax range of the group (actual time 0 to 4.73 hr after the interval start, nearest sample at 8.05 hr)", 3)
  )
  expect_true(all(is.na(result$exclude[result$subject != 6])))
  # Without a schedule, a subject missing some samples gets no message
  expect_length(collected$conditions, 0)
})

test_that("exclude_nca_tmax_coverage does not check a group with too few subjects", {
  d_conc <- tmax_coverage_conc()
  o_nca <- tmax_coverage_results(d_conc[d_conc$subject %in% c(1, 2, 6), ])
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), "pknca_message_tmax_coverage_few_subjects")
  expect_true(all(is.na(as.data.frame(collected$value)$exclude)))
  # One message for the group, not one per subject
  expect_length(collected$conditions, 1)
  expect_equal(
    conditionMessage(collected$conditions[[1]]),
    "Tmax coverage is not checked for start=0, end=24:  3 subject(s) have a Tmax, fewer than the 4 needed (min_subjects)"
  )
  # The group is checked when min_subjects allows it:  the Tmax values 1, 1,
  # and 8 have quartiles 1 and 4.5, so the inner range is 0 to 9.75 hours (0 to
  # 10.725 widened), and subject 6 has a sample in it but is missing the others
  expect_message(
    result_min3 <- as.data.frame(exclude(o_nca, FUN = exclude_nca_tmax_coverage(min_subjects = 3))),
    regexp = "subject=6:  no usable sample at nominal time 0.5, 1, 2, 4 hr, within the inner Tmax range of the group (nominal time 0 to 10.725 hr after the interval start)",
    fixed = TRUE,
    class = "pknca_message_tmax_coverage_partial"
  )
  expect_true(all(is.na(result_min3$exclude)))
  # A single-subject group is never checked
  o_nca_one <- tmax_coverage_results(d_conc[d_conc$subject == 6, ])
  expect_message(
    result_one <- exclude(o_nca_one, FUN = exclude_nca_tmax_coverage()),
    regexp = "1 subject(s) have a Tmax, fewer than the 4 needed",
    fixed = TRUE,
    class = "pknca_message_tmax_coverage_few_subjects"
  )
  expect_true(all(is.na(as.data.frame(result_one)$exclude)))
  expect_error(exclude_nca_tmax_coverage(min_subjects = 1))
  expect_error(exclude_nca_tmax_coverage(min_subjects = 4.5))
  expect_error(exclude_nca_tmax_coverage(k_warn = -1))
  expect_error(exclude_nca_tmax_coverage(k_warn = 3, k_exclude = 1.5))
})

test_that("exclude_nca_tmax_coverage checks each summary group on its own", {
  d_conc_a <- tmax_coverage_conc()
  d_conc_a$treatment <- "A"
  # In treatment B, every subject has its Tmax at 8 hours, so subject 6 is
  # within the range
  d_conc_b <- d_conc_a[d_conc_a$subject == 6, ]
  d_conc_b <- d_conc_b[rep(seq_len(nrow(d_conc_b)), 4), ]
  d_conc_b$subject <- rep(c(1, 2, 3, 6), each = 3)
  d_conc_b$treatment <- "B"
  d_all <- rbind(d_conc_a, d_conc_b)
  o_conc <-
    PKNCAconc(
      d_all,
      conc ~ time | treatment + subject,
      time.nominal = "time_nominal", timeu = "hr", concu = "ng/mL"
    )
  d_dose <- unique(d_all[, c("treatment", "subject")])
  d_dose$time <- 0
  d_dose$dose <- 1
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + subject, route = "extravascular")
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE))))
  result <- as.data.frame(suppressMessages(exclude(o_nca, FUN = exclude_nca_tmax_coverage())))
  excluded <- as.data.frame(unique(result[!is.na(result$exclude), c("treatment", "subject")]))
  rownames(excluded) <- NULL
  expect_equal(excluded, data.frame(treatment = "A", subject = 6))
})

test_that("exclude_nca_tmax_coverage warns and does not exclude when no nominal time is in the interval", {
  d_conc <- tmax_coverage_conc()
  # Actual times are a week later, and the nominal times are relative to the
  # dose
  d_conc$time <- d_conc$time + 168
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", timeu = "hr", concu = "ng/mL")
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = data.frame(start = 168, end = 192, cmax = TRUE, tmax = TRUE))))
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), "pknca_warning_tmax_coverage_no_nominal")
  expect_true(all(is.na(as.data.frame(collected$value)$exclude)))
  expect_length(collected$conditions, 1)
  expect_equal(
    conditionMessage(collected$conditions[[1]]),
    "Tmax coverage is not checked for start=168, end=192:  no nominal time of the group is after the interval start, so the nominal times may not share the origin of the actual times and the interval (168 to 192 hr)"
  )
})

test_that("exclude_nca_tmax_coverage does not judge a subject without a usable Tmax, and does not use excluded Tmax values", {
  o_nca <- tmax_coverage_results()
  # With the Tmax of subject 6 excluded, five subjects remain, and subject 6 is
  # not judged
  o_nca_excl <- exclude(o_nca, reason = "Manual", mask = o_nca$result$subject == 6 & o_nca$result$PPTESTCD == "tmax")
  result <- as.data.frame(suppressWarnings(exclude(o_nca_excl, FUN = exclude_nca_tmax_coverage())))
  expect_equal(result$exclude[!is.na(result$exclude)], "Manual")
  # A missing Tmax is not judged either
  o_nca_na <- o_nca
  o_nca_na$result$PPORRES[o_nca_na$result$subject == 6 & o_nca_na$result$PPTESTCD == "tmax"] <- NA
  result_na <- as.data.frame(suppressWarnings(exclude(o_nca_na, FUN = exclude_nca_tmax_coverage())))
  expect_true(all(is.na(result_na$exclude)))
})

test_that("exclude_nca_tmax_coverage reports a subject with no sample in the interval", {
  o_nca <- tmax_coverage_results()
  # Subject 6 loses every concentration after the calculation, so its Tmax has
  # no sample to place it by and it does not enter the fences:  the Tmax values
  # 1, 1, 2, 2, and 2 give the outer range 0 to 5 hours (0 to 5.5 widened)
  o_nca$data$conc$data$conc[o_nca$data$conc$data$subject == 6] <- NA
  result <- as.data.frame(suppressWarnings(exclude(o_nca, FUN = exclude_nca_tmax_coverage())))
  expect_equal(
    result$exclude[result$subject == 6],
    rep("no sample in the outer Tmax range of the group (nominal time 0 to 5.5 hr after the interval start, no sample after the interval start)", 3)
  )
})

test_that("exclude_nca_tmax_coverage leaves the time unit out of the text when there is none", {
  d_conc <- tmax_coverage_conc()
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal")
  o_dose <- PKNCAdose(data.frame(subject = unique(d_conc$subject), time = 0, dose = 1), dose ~ time | subject, route = "extravascular")
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE))))
  result <- as.data.frame(suppressWarnings(exclude(o_nca, FUN = exclude_nca_tmax_coverage())))
  expect_equal(
    result$exclude[result$subject == 6],
    rep("no sample in the outer Tmax range of the group (nominal time 0 to 4.675 after the interval start, nearest sample at 8)", 2)
  )
})

test_that("exclude_nca_tmax_coverage does not check sparse data", {
  d_conc <-
    rbind(
      data.frame(subject = 1, time_nominal = c(0, 2), time = c(0, 2), conc = c(0, 2)),
      data.frame(subject = 2, time_nominal = c(1, 4), time = c(1, 4), conc = c(3, 1)),
      data.frame(subject = 3, time_nominal = c(0, 4), time = c(0, 4), conc = c(0, 1.5)),
      data.frame(subject = 4, time_nominal = c(1, 2), time = c(1, 2), conc = c(2.5, 2))
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", sparse = TRUE)
  o_nca <- suppressWarnings(suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 4, cmax = TRUE, tmax = TRUE)))))
  expect_message(
    result <- exclude(o_nca, FUN = exclude_nca_tmax_coverage()),
    class = "pknca_message_tmax_coverage_sparse"
  )
  expect_true(all(is.na(as.data.frame(result)$exclude)))
})

test_that("exclude_nca_tmax_coverage only checks NCA results", {
  o_conc <- PKNCAconc(tmax_coverage_conc(), conc ~ time | subject)
  expect_error(
    exclude(o_conc, FUN = exclude_nca_tmax_coverage()),
    class = "pknca_error_tmax_coverage_not_results"
  )
  # This should never happen in real code
  o_nca <- tmax_coverage_results()
  expect_error(
    exclude_nca_tmax_coverage()(data.frame(PPTESTCD = "tmax", PPORRES = 1:2), o_nca),
    regexp = "Should not see more than one tmax (please report this as a bug)",
    fixed = TRUE
  )
})

test_that("exclude_nca_tmax_coverage does not exclude when the nominal times restart at each dose", {
  # Doses at 0 and 24 hours; the nominal times are relative to the most recent
  # dose, so the second dose's samples have nominal times of 1 to 24 hours
  peaks <- c(1, 1, 2, 2, 1, 4)
  nominal_first <- c(0, 1, 2, 4, 8, 24)
  nominal_second <- c(1, 2, 4, 8, 24)
  d_conc <- data.frame()
  for (current_subject in seq_along(peaks)) {
    d_conc <-
      rbind(
        d_conc,
        data.frame(
          subject = current_subject,
          time_nominal = c(nominal_first, nominal_second),
          time = c(nominal_first, 24 + nominal_second),
          conc =
            c(
              ifelse(nominal_first == 0, 0, 10 / (1 + abs(nominal_first - peaks[current_subject]))),
              2 + 10 / (1 + abs(nominal_second - peaks[current_subject]))
            )
        )
      )
  }
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", timeu = "hr", concu = "ng/mL")
  d_dose <- data.frame(subject = rep(1:6, each = 2L), time = rep(c(0, 24), 6L), dose = 1)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject, route = "extravascular")
  o_nca <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc,
      o_dose,
      intervals = data.frame(start = c(0, 24), end = c(24, 48), cmax = TRUE, tmax = TRUE)
    )))
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), "warning")
  expect_true(all(is.na(as.data.frame(collected$value)$exclude)))
  # One warning, for the second interval, and no other warning
  expect_length(collected$conditions, 1)
  expect_s3_class(collected$conditions[[1]], "pknca_warning_tmax_coverage_no_nominal")
  expect_equal(
    conditionMessage(collected$conditions[[1]]),
    "Tmax coverage is not checked for start=24, end=48:  no nominal time of the group is after the interval start, so the nominal times may not share the origin of the actual times and the interval (24 to 48 hr)"
  )

  # With doses at 0 and 12 hours and samples to 24 hours after the second, some
  # nominal times are after the start of the second interval, but most samples
  # in it have nominal times before its start
  nominal_first <- c(0, 1, 2, 4, 8, 12)
  nominal_second <- c(1, 2, 4, 8, 12, 24)
  d_conc_12 <- data.frame()
  for (current_subject in seq_along(peaks)) {
    d_conc_12 <-
      rbind(
        d_conc_12,
        data.frame(
          subject = current_subject,
          time_nominal = c(nominal_first, nominal_second),
          time = c(nominal_first, 12 + nominal_second),
          conc =
            c(
              ifelse(nominal_first == 0, 0, 10 / (1 + abs(nominal_first - peaks[current_subject]))),
              2 + 10 / (1 + abs(nominal_second - peaks[current_subject]))
            )
        )
      )
  }
  o_conc_12 <- PKNCAconc(d_conc_12, conc ~ time | subject, time.nominal = "time_nominal", timeu = "hr", concu = "ng/mL")
  o_nca_12 <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc_12,
      intervals = data.frame(start = c(0, 12), end = c(12, 36), cmax = TRUE, tmax = TRUE)
    )))
  collected_12 <- collect_conditions(exclude(o_nca_12, FUN = exclude_nca_tmax_coverage()), "warning")
  expect_true(all(is.na(as.data.frame(collected_12$value)$exclude)))
  expect_length(collected_12$conditions, 1)
  expect_equal(
    conditionMessage(collected_12$conditions[[1]]),
    "Tmax coverage is not checked for start=12, end=36:  24 of the 36 samples of the group with an actual time in the interval have a nominal time outside it, so the nominal times may not share the origin of the actual times and the interval (12 to 36 hr)"
  )
})

# Concentration data where subjects 1 to 5 have Tmax at `peaks` (in hours) and
# subject 6 has samples only at 0, 8, and 24 hours (Tmax at 8 hours)
tmax_coverage_start_conc <- function(peaks) {
  nominal <- c(0, 0.5, 1, 2, 4, 8, 24)
  ret <- data.frame()
  for (current_subject in seq_along(peaks)) {
    conc <- ifelse(nominal == 0, 0, 10 / (1 + abs(nominal - peaks[current_subject])))
    if (peaks[current_subject] == 0) {
      conc[nominal == 0] <- 20
    }
    ret <- rbind(ret, data.frame(subject = current_subject, time_nominal = nominal, time = nominal, conc = conc))
  }
  rbind(
    ret,
    data.frame(subject = length(peaks) + 1, time_nominal = c(0, 8, 24), time = c(0, 8, 24), conc = c(0, 3, 1))
  )
}

test_that("an exclude_nca_tmax_coverage rule can be used again, on the same or another object", {
  d_conc <- tmax_coverage_conc()
  o_nca_small <- tmax_coverage_results(d_conc[d_conc$subject %in% c(1, 2, 6), ])
  o_nca <- tmax_coverage_results()
  rule_fun <- exclude_nca_tmax_coverage()
  # The group-level message is given in every call
  expect_message(exclude(o_nca_small, FUN = rule_fun), class = "pknca_message_tmax_coverage_few_subjects")
  expect_message(exclude(o_nca_small, FUN = rule_fun), class = "pknca_message_tmax_coverage_few_subjects")
  # Another object gets its own verdicts, and the same object gets the same ones
  first <- suppressMessages(exclude(o_nca, FUN = rule_fun))
  second <- suppressMessages(exclude(o_nca, FUN = rule_fun))
  expect_equal(as.data.frame(first)$exclude, c(rep(NA_character_, 15), rep(tmax_coverage_reason_nominal, 3)))
  expect_equal(second, first)
  # The subject message is given in every call, too
  expect_message(exclude(o_nca, FUN = rule_fun), class = "pknca_message_tmax_coverage_partial")
})

# The best of three elapsed times of applying exclude_nca_tmax_coverage() to
# `n_subjects` subjects
time_tmax_coverage <- function(n_subjects) {
  nominal <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  d_conc <- data.frame(subject = rep(seq_len(n_subjects), each = length(nominal)), time_nominal = nominal, time = nominal)
  d_conc$conc <- ifelse(d_conc$time == 0, 0, 10 / (1 + abs(d_conc$time - (1 + d_conc$subject %% 3))))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal")
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE))))
  times <- replicate(3, system.time(exclude(o_nca, FUN = exclude_nca_tmax_coverage()))[["elapsed"]])
  min(times)
}

test_that("exclude_nca_tmax_coverage takes time in proportion to the number of subjects", {
  skip_on_cran()
  # Each group is judged once per call, so eight times the subjects take
  # about eight times as long; judging each subject against its whole group
  # on every call would take about 64 times as long.  The floor on the
  # smaller time keeps timer resolution from deciding the ratio.
  ratio <- time_tmax_coverage(800) / max(time_tmax_coverage(100), 0.02)
  expect_lt(ratio, 16)
})

test_that("exclude_nca_tmax_coverage judges the first dose by its own samples when the nominal times restart", {
  d_conc <- restart_conc(peaks = c(1, 1, 2, 2, 1, 1))
  # Subject 6 has no sample from 0.5 to 4 hours after the first dose, but has
  # them after the second dose, at the same nominal times
  d_conc <- d_conc[!(d_conc$subject == 6 & d_conc$time %in% c(1, 2, 4)), ]
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", timeu = "hr", concu = "ng/mL")
  d_dose <- data.frame(subject = rep(1:6, each = 2L), time = rep(c(0, 24), 6L), dose = 1)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject, route = "extravascular")
  o_nca <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc,
      o_dose,
      intervals = data.frame(start = c(0, 24), end = c(24, 48), cmax = TRUE, tmax = TRUE)
    )))
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), "warning")
  result <- as.data.frame(collected$value)
  # In the first interval, subject 6 has Tmax at 8 hours:  the Tmax values 1,
  # 1, 2, 2, 1, and 8 give the outer range 0 to 5 hours (0 to 5.5 widened),
  # which subject 6 has no sample in
  expect_equal(result$PPORRES[result$start == 0 & result$PPTESTCD == "tmax"], c(1, 1, 2, 2, 1, 8))
  expect_equal(
    result$exclude[!is.na(result$exclude)],
    rep("no sample in the outer Tmax range of the group (nominal time 0 to 5.5 hr after the interval start, nearest sample at 8 hr)", 2)
  )
  expect_equal(unique(result[!is.na(result$exclude), c("subject", "start")]), data.frame(subject = 6, start = 0), ignore_attr = TRUE)
  # The second interval is not checked
  expect_length(collected$conditions, 1)
  expect_s3_class(collected$conditions[[1]], "pknca_warning_tmax_coverage_no_nominal")
  expect_match(conditionMessage(collected$conditions[[1]]), "Tmax coverage is not checked for start=24, end=48:", fixed = TRUE)
})

test_that("exclude_nca_tmax_coverage does not check an interval with more than one dose when the nominal times restart", {
  o_conc <- PKNCAconc(restart_conc(peaks = c(1, 1, 2, 2, 1, 4)), conc ~ time | subject, time.nominal = "time_nominal", timeu = "hr", concu = "ng/mL")
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 48, cmax = TRUE, tmax = TRUE))))
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), "warning")
  expect_true(all(is.na(as.data.frame(collected$value)$exclude)))
  expect_length(collected$conditions, 1)
  expect_equal(
    conditionMessage(collected$conditions[[1]]),
    "Tmax coverage is not checked for start=0, end=48:  the nominal times of 6 subject(s) go back to the start of the schedule while the actual times increase within the interval, so the nominal times may not share the origin of the actual times and the interval (0 to 48 hr)"
  )
})

test_that("exclude_nca_tmax_coverage flags, and does not exclude, a subject with a sample only within the outer fences", {
  d_conc <- tmax_coverage_conc()
  # Subject 6 has samples at 0, 4, and 12 hours, so its Tmax is 4 hours:  the
  # Tmax values 1, 1, 2, 2, 2, and 4 have quartiles 1.25 and 2, so the inner
  # range is 0.125 to 3.125 hours (0.1125 to 3.4375 widened) and the outer
  # range 0 to 4.25 hours (0 to 4.675 widened)
  d_conc <- d_conc[d_conc$subject != 6, ]
  d_conc <- rbind(d_conc, data.frame(subject = 6, time_nominal = c(0, 4, 12), time = c(0, 4, 12), conc = c(0, 3, 1)))
  o_nca <- tmax_coverage_results(d_conc)
  collected <- collect_conditions(suppressMessages(exclude(o_nca, FUN = exclude_nca_tmax_coverage())), "pknca_warning_tmax_coverage_outlier")
  expect_true(all(is.na(as.data.frame(collected$value)$exclude)))
  expect_length(collected$conditions, 1)
  outlier <- collected$conditions[[1]]
  expect_equal(
    conditionMessage(outlier),
    "Possible data issue for start=0, end=24, subject=6:  no sample in the inner Tmax range of the group (nominal time 0.1125 to 3.4375 hr after the interval start, nearest sample at 4 hr); not excluded, since a sample is in the outer range"
  )
  expect_equal(outlier$group, data.frame(start = 0, end = 24, subject = 6))
  expect_equal(outlier$tmax_range, c(0.1125, 3.4375))
  expect_equal(outlier$nearest_sample, 4)
  # With the outer fences at the inner fences, the same subject is excluded
  result_equal <- as.data.frame(suppressMessages(exclude(o_nca, FUN = exclude_nca_tmax_coverage(k_exclude = 1.5))))
  expect_equal(
    result_equal$exclude[!is.na(result_equal$exclude)],
    rep("no sample in the outer Tmax range of the group (nominal time 0.1125 to 3.4375 hr after the interval start, nearest sample at 4 hr)", 3)
  )
  expect_equal(result_equal$subject[!is.na(result_equal$exclude)], rep(6, 3))
})

# NCA results of tmax_coverage_start_conc() over 0 to 24 hours, with a dose at
# time 0 given as `...` to PKNCAdose(), or without dose data when `...` is
# empty
tmax_coverage_start_results <- function(peaks, ...) {
  d_conc <- tmax_coverage_start_conc(peaks)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", timeu = "hr", concu = "ng/mL")
  intervals <- data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)
  o_data <-
    if (...length() == 0) {
      PKNCAdata(o_conc, intervals = intervals)
    } else {
      d_dose <- data.frame(subject = unique(d_conc$subject), time = 0, dose = 1)
      PKNCAdata(o_conc, PKNCAdose(d_dose, dose ~ time | subject, ...), intervals = intervals)
    }
  suppressMessages(pk.nca(o_data))
}

test_that("exclude_nca_tmax_coverage counts a sample at the interval start after an intravascular bolus or without dose data", {
  # Subjects 1 to 5 have Tmax at 0, 1, 1, 2, and 2 hours, and subject 6 has
  # samples only at 0, 8, and 24 hours (Tmax at 8 hours).  The quartiles are 1
  # and 2, so the inner range is 0 to 3.5 hours (0 to 3.85 widened) and the
  # outer range 0 to 5 hours (0 to 5.5 widened).
  peaks <- c(0, 1, 1, 2, 2)
  excluded_reason <-
    rep("no sample in the outer Tmax range of the group (nominal time 0 to 5.5 hr after the interval start, nearest sample at 8 hr)", 2)
  # After an extravascular dose, the predose sample does not count, even with a
  # Tmax at the interval start in the group
  o_nca_ev <- tmax_coverage_start_results(peaks, route = "extravascular")
  result_ev <- as.data.frame(exclude(o_nca_ev, FUN = exclude_nca_tmax_coverage()))
  expect_equal(result_ev$PPORRES[result_ev$PPTESTCD == "tmax"], c(0, 1, 1, 2, 2, 8))
  expect_equal(result_ev$exclude[!is.na(result_ev$exclude)], excluded_reason)
  expect_equal(result_ev$subject[!is.na(result_ev$exclude)], c(6, 6))
  # An infusion is not a bolus
  o_nca_infusion <- tmax_coverage_start_results(peaks, route = "intravascular", duration = 0.5)
  result_infusion <- as.data.frame(exclude(o_nca_infusion, FUN = exclude_nca_tmax_coverage()))
  expect_equal(result_infusion$exclude[!is.na(result_infusion$exclude)], excluded_reason)
  # After an intravascular bolus, the sample at the interval start counts, so
  # subject 6 has a sample within the inner range and only gets a message for
  # the samples it is missing
  o_nca_bolus <- tmax_coverage_start_results(peaks, route = "intravascular")
  collected <- collect_conditions(exclude(o_nca_bolus, FUN = exclude_nca_tmax_coverage()), "pknca_message_tmax_coverage_partial")
  expect_true(all(is.na(as.data.frame(collected$value)$exclude)))
  expect_length(collected$conditions, 1)
  expect_equal(
    conditionMessage(collected$conditions[[1]]),
    "Cmax and Tmax may be unreliable for start=0, end=24, subject=6:  no usable sample at nominal time 0.5, 1, 2 hr, within the inner Tmax range of the group (nominal time 0 to 3.85 hr after the interval start)"
  )
  expect_equal(collected$conditions[[1]]$tmax_range, c(0, 3.85))
  # Without dose data, PKNCA cannot know that time 0 is predose, so the sample
  # at the interval start counts as it does for an intravascular bolus
  o_nca_none <- tmax_coverage_start_results(peaks)
  collected_none <- collect_conditions(
    exclude(o_nca_none, FUN = exclude_nca_tmax_coverage()),
    "pknca_message_tmax_coverage_partial"
  )
  expect_true(all(is.na(as.data.frame(collected_none$value)$exclude)))
  expect_length(collected_none$conditions, 1)
  expect_equal(
    conditionMessage(collected_none$conditions[[1]]),
    conditionMessage(collected$conditions[[1]])
  )
})

test_that("exclude_nca_tmax_coverage uses the last dose at or before the interval start for the route", {
  cache <- new.env(parent = emptyenv())
  cache$has_dose <- TRUE
  cache$dose_key_cols <- "subject"
  cache$dose_key <- pknca_interval_group_key(data.frame(subject = c(1, 1, 2)), "subject")
  cache$dose_time <- c(0, 24, 0)
  cache$dose_route <- c("intravascular", "extravascular", "intravascular")
  cache$dose_duration <- c(0, 0, 0)
  subject_1 <- data.frame(subject = 1)
  expect_true(exclude_nca_tmax_coverage_start_counts(subject_1, start = 0, cache = cache))
  expect_true(exclude_nca_tmax_coverage_start_counts(subject_1, start = 12, cache = cache))
  expect_false(exclude_nca_tmax_coverage_start_counts(subject_1, start = 24, cache = cache))
  # No dose at or before the interval start counts as unknown route
  expect_true(exclude_nca_tmax_coverage_start_counts(subject_1, start = -1, cache = cache))
  # No dose for the subject counts as unknown route
  expect_true(exclude_nca_tmax_coverage_start_counts(data.frame(subject = 3), start = 0, cache = cache))
  expect_true(exclude_nca_tmax_coverage_start_counts(data.frame(subject = 2), start = 0, cache = cache))
  # No dosing data in the results at all
  cache_no_dose <- new.env(parent = emptyenv())
  cache_no_dose$has_dose <- FALSE
  expect_true(exclude_nca_tmax_coverage_start_counts(subject_1, start = 0, cache = cache_no_dose))
})

# Concentration data for subjects with identical profiles peaking at the
# nominal time of 1 hour, with every post-dose sample drawn `offset` hours
# from its nominal time (one value, or one per row)
tmax_coverage_offset_conc <- function(n_subjects, offset) {
  nominal <- c(0, 0.5, 1, 2, 4, 8, 12)
  ret <-
    data.frame(
      subject = rep(seq_len(n_subjects), each = length(nominal)),
      time_nominal = nominal,
      conc = ifelse(nominal == 0, 0, 10 / (1 + abs(nominal - 1)))
    )
  ret$time <- ret$time_nominal + offset * (ret$time_nominal > 0)
  ret
}

test_that("exclude_nca_tmax_coverage places the Tmax and the samples on the same basis", {
  # With nominal times, the Tmax is placed at the nominal time of its sample,
  # so an offset between the actual and nominal times moves nothing
  for (current_offset in c(-0.001, -0.05, -0.1)) {
    o_nca <- tmax_coverage_results(tmax_coverage_offset_conc(n_subjects = 6, offset = current_offset))
    collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), c("warning", "message"))
    expect_true(all(is.na(as.data.frame(collected$value)$exclude)), info = current_offset)
    expect_length(collected$conditions, 0)
  }
  set.seed(5)
  d_conc_random <- tmax_coverage_offset_conc(n_subjects = 20, offset = -0.05 + stats::rnorm(20 * 7, sd = 0.01))
  o_nca_random <- tmax_coverage_results(d_conc_random)
  collected_random <- collect_conditions(exclude(o_nca_random, FUN = exclude_nca_tmax_coverage()), c("warning", "message"))
  expect_true(all(is.na(as.data.frame(collected_random$value)$exclude)))
  expect_length(collected_random$conditions, 0)
})

test_that("two samples drawn out of order are not a restart of the nominal times", {
  d_conc <- tmax_coverage_conc()
  # Subject 1's 1-hour sample was drawn after its 2-hour sample
  d_conc$time[d_conc$subject == 1 & d_conc$time_nominal == 1] <- 2.05
  d_conc$time[d_conc$subject == 1 & d_conc$time_nominal == 2] <- 1.95
  expect_equal(
    pknca_nominal_restart_keys(d_conc, id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"),
    character()
  )
  o_nca <- tmax_coverage_results(d_conc)
  # Subject 1's Tmax is at an actual time of 2.05 hours, the 1-hour nominal
  # sample, so the fences and subject 6's exclusion are as without the swap
  result <- as.data.frame(suppressMessages(exclude(o_nca, FUN = exclude_nca_tmax_coverage())))
  expect_equal(result$PPORRES[result$subject == 1 & result$PPTESTCD == "tmax"], 2.05)
  expect_equal(result$exclude, c(rep(NA_character_, 15), rep(tmax_coverage_reason_nominal, 3)))
  expect_equal(nrow(pknca_missing_samples(o_nca)), 5)
})

test_that("exclude_nca_tmax_coverage does not judge a subject whose samples have no nominal time", {
  d_conc <- tmax_coverage_conc()
  d_conc$time_nominal[d_conc$subject == 3] <- NA
  o_nca <- tmax_coverage_results(d_conc)
  collected <- collect_conditions(exclude(o_nca, FUN = exclude_nca_tmax_coverage()), "pknca_message_tmax_coverage_no_nominal_subject")
  result <- as.data.frame(collected$value)
  expect_length(collected$conditions, 1)
  expect_equal(
    conditionMessage(collected$conditions[[1]]),
    "Tmax coverage is not checked for start=0, end=24, subject=3:  its samples in the interval have no nominal time"
  )
  expect_equal(collected$conditions[[1]]$group, data.frame(start = 0, end = 24, subject = 3))
  # Subject 3 is not excluded and does not enter the fences:  the Tmax values
  # 1, 1, 2, 2, and 8 give the outer range 0 to 5 hours (0 to 5.5 widened)
  expect_true(all(is.na(result$exclude[result$subject != 6])))
  expect_equal(
    result$exclude[result$subject == 6],
    rep("no sample in the outer Tmax range of the group (nominal time 0 to 5.5 hr after the interval start, nearest sample at 8 hr)", 3)
  )
})

test_that("an error while an exclude_nca_tmax_coverage rule prepares leaves it usable", {
  o_nca <- tmax_coverage_results()
  rule_fun <- exclude_nca_tmax_coverage()
  testthat::local_mocked_bindings(
    pknca_cdisc_get_timeu_orig = function(x) stop("transient failure")
  )
  expect_error(exclude(o_nca, FUN = rule_fun), regexp = "transient failure")
  testthat::local_mocked_bindings(
    pknca_cdisc_get_timeu_orig = function(x) "hr"
  )
  expect_equal(
    as.data.frame(suppressMessages(exclude(o_nca, FUN = rule_fun)))$exclude,
    c(rep(NA_character_, 15), rep(tmax_coverage_reason_nominal, 3))
  )
})

test_that("exclude_nca_max.hl.tobit.residual and exclude_nca_max.hl.adj.tobit.residual exclude over threshold and NA excludes nothing", {
  # Subject 1 lies on an exact exponential line with a compatible BLQ tail
  # (tobit.residual = 0, adj.tobit.residual = 0); subject 2 has noise so
  # tobit.residual (~0.143) and adj.tobit.residual (~0.175) are positive and distinct.
  d_conc <-
    rbind(
      data.frame(
        subject = 1,
        time = c(0, 1, 2, 4, 8, 12, 24),
        conc = c(0, 16, 8, 4, 1, 0.25, 0)
      ),
      data.frame(
        subject = 2,
        time = c(0, 1, 2, 4, 8, 12, 24),
        conc = c(0, 10, 8, 4, 2, 0.5, 0)
      )
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, lloq = 0.25)
  o_data <-
    PKNCAdata(
      o_conc,
      intervals = data.frame(
        start = 0, end = Inf,
        cmax = TRUE, auclast = TRUE, aucinf.obs = TRUE, aucpext.inf.obs = TRUE
      ),
      options = list(hl_method = "tobit")
    )
  res_tobit <- suppressMessages(pk.nca(o_data))
  res_df <- as.data.frame(res_tobit)

  # Confirm the fixture's residual ordering so the threshold tests are informative
  s1_res <- res_df$PPORRES[res_df$subject == 1 & res_df$PPTESTCD == "tobit.residual"]
  s2_res <- res_df$PPORRES[res_df$subject == 2 & res_df$PPTESTCD == "tobit.residual"]
  s2_adj <- res_df$PPORRES[res_df$subject == 2 & res_df$PPTESTCD == "adj.tobit.residual"]
  expect_equal(s1_res, 0)
  expect_gt(s2_res, 0.1)
  expect_lt(s2_res, 0.16)
  expect_gt(s2_adj, 0.16)

  # Default NA (and explicit NA_real_) excludes nothing
  expect_equal(
    as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.tobit.residual()))$exclude,
    rep(NA_character_, nrow(res_df))
  )
  expect_equal(
    as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.tobit.residual(NA_real_)))$exclude,
    rep(NA_character_, nrow(res_df))
  )
  expect_equal(
    as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.adj.tobit.residual()))$exclude,
    rep(NA_character_, nrow(res_df))
  )
  expect_equal(
    as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.adj.tobit.residual(NA_real_)))$exclude,
    rep(NA_character_, nrow(res_df))
  )

  # Threshold 0.05 excludes only subject 2's half-life-dependent rows
  hl_deps <- get.parameter.deps("half.life")
  expected_s2_mask <- res_df$subject == 2 & res_df$PPTESTCD %in% hl_deps

  excl_tobit <- as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.tobit.residual(0.05)))
  expect_equal(
    excl_tobit$exclude,
    ifelse(expected_s2_mask, "tobit.residual > 0.05", NA_character_)
  )
  # Non-half-life parameters remain unexcluded for both subjects
  expect_true(all(is.na(excl_tobit$exclude[excl_tobit$PPTESTCD %in% c("cmax", "tmax", "tlast", "auclast")])))

  excl_adj <- as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.adj.tobit.residual(0.05)))
  expect_equal(
    excl_adj$exclude,
    ifelse(expected_s2_mask, "adj.tobit.residual > 0.05", NA_character_)
  )

  # Threshold 0.16 lies between subject 2's tobit.residual (~0.143) and
  # adj.tobit.residual (~0.175): only the adjusted rule excludes subject 2
  excl_between_raw <- as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.tobit.residual(0.16)))
  expect_equal(excl_between_raw$exclude, rep(NA_character_, nrow(res_df)))

  excl_between_adj <- as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.adj.tobit.residual(0.16)))
  expect_equal(
    excl_between_adj$exclude,
    ifelse(expected_s2_mask, "adj.tobit.residual > 0.16", NA_character_)
  )

  # Threshold 0 excludes subject 2 (positive residual) and keeps subject 1 (exact line, residual 0)
  excl_zero <- as.data.frame(exclude(res_tobit, FUN = exclude_nca_max.hl.tobit.residual(0)))
  expect_equal(
    excl_zero$exclude,
    ifelse(expected_s2_mask, "tobit.residual > 0", NA_character_)
  )
})

test_that("Tobit residual exclusions never exclude interval AUCs or parameters derived only from them", {
  d_conc <-
    data.frame(
      subject = 1,
      time = c(0, 0.5, 1, 2, 4, 8, 12, 24),
      conc = c(0, 8, 10, 7, 4, 2, 1.2, 0.4)
    )
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, lloq = 0.2)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <-
    data.frame(
      start = c(0, 0),
      end = c(12, 36),
      aucinf.obs = TRUE,
      aucint.inf.obs = TRUE,
      aucint.inf.pred = TRUE,
      cl.int.inf.obs = TRUE,
      cav.int.inf.obs = TRUE,
      vz.int.inf.obs = TRUE,
      half.life = TRUE
    )
  o_data <- suppressWarnings(PKNCAdata(o_conc, o_dose, intervals = intervals, options = list(hl_method = "tobit")))
  my_result <- suppressWarnings(pk.nca(o_data))
  res_df <- as.data.frame(my_result)
  expect_match(
    res_df$PPANMETH[res_df$PPTESTCD == "aucint.inf.obs" & res_df$end == 36],
    "Extrapolation: half-life",
    fixed = TRUE
  )
  for (FUN in list(exclude_nca_max.hl.tobit.residual(0), exclude_nca_max.hl.adj.tobit.residual(0))) {
    excluded <- as.data.frame(exclude(my_result, FUN = FUN))
    for (interval_end in c(12, 36)) {
      expect_false(is.na(excluded$exclude[excluded$PPTESTCD == "half.life" & excluded$end == interval_end]))
      expect_false(is.na(excluded$exclude[excluded$PPTESTCD == "aucinf.obs" & excluded$end == interval_end]))
      expect_false(is.na(excluded$exclude[excluded$PPTESTCD == "vz.int.inf.obs" & excluded$end == interval_end]))
      expect_true(is.na(excluded$exclude[excluded$PPTESTCD == "aucint.inf.obs" & excluded$end == interval_end]))
      expect_true(is.na(excluded$exclude[excluded$PPTESTCD == "aucint.inf.pred" & excluded$end == interval_end]))
      expect_true(is.na(excluded$exclude[excluded$PPTESTCD == "cl.int.inf.obs" & excluded$end == interval_end]))
      expect_true(is.na(excluded$exclude[excluded$PPTESTCD == "cav.int.inf.obs" & excluded$end == interval_end]))
    }
  }
})

test_that("half-life exclusion rules refuse the wrong half-life method with a classed error", {
  d_conc <-
    data.frame(
      subject = 1,
      time = c(0, 1, 2, 4, 8, 12, 24),
      conc = c(0, 10, 8, 4, 2, 0.5, 0)
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, lloq = 0.25)
  res_ll <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
    )))
  res_tobit <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
      options = list(hl_method = "tobit")
    )))

  # The condition carries the rule and both methods
  err <- expect_error(
    exclude(res_tobit, FUN = exclude_nca_min.hl.r.squared()),
    class = "pknca_error_exclude_halflife_method_mismatch"
  )
  expect_equal(err$rule, "exclude_nca_min.hl.r.squared")
  expect_equal(err$expected_method, "log-linear")
  expect_equal(err$actual_method, "tobit")

  # A slice with both sets of parameters is not judged
  both <- data.frame(PPTESTCD = c("r.squared", "tobit.residual"), PPORRES = c(0.5, 0.5))
  expect_null(
    exclude_nca_check_halflife_method(
      both, expected_method = "tobit", rule_name = "r", suggested_rules = "s"
    )
  )

  # Log-linear rules applied to Tobit results
  expect_error(
    exclude(res_tobit, FUN = exclude_nca_min.hl.r.squared()),
    class = "pknca_error_exclude_halflife_method_mismatch",
    regexp = "exclude_nca_max\\.hl\\.tobit\\.residual\\(\\)"
  )
  expect_error(
    exclude(res_tobit, FUN = exclude_nca_min.hl.adj.r.squared()),
    class = "pknca_error_exclude_halflife_method_mismatch",
    regexp = "exclude_nca_max\\.hl\\.adj\\.tobit\\.residual\\(\\)"
  )

  # Tobit rules applied to log-linear results (both default NA and numeric threshold)
  expect_error(
    exclude(res_ll, FUN = exclude_nca_max.hl.tobit.residual()),
    class = "pknca_error_exclude_halflife_method_mismatch",
    regexp = "exclude_nca_min\\.hl\\.r\\.squared\\(\\)"
  )
  expect_error(
    exclude(res_ll, FUN = exclude_nca_max.hl.tobit.residual(0.1)),
    class = "pknca_error_exclude_halflife_method_mismatch",
    regexp = "exclude_nca_min\\.hl\\.r\\.squared\\(\\)"
  )
  expect_error(
    exclude(res_ll, FUN = exclude_nca_max.hl.adj.tobit.residual()),
    class = "pknca_error_exclude_halflife_method_mismatch",
    regexp = "exclude_nca_min\\.hl\\.adj\\.r\\.squared\\(\\)"
  )
  expect_error(
    exclude(res_ll, FUN = exclude_nca_max.hl.adj.tobit.residual(0.1)),
    class = "pknca_error_exclude_halflife_method_mismatch",
    regexp = "exclude_nca_min\\.hl\\.adj\\.r\\.squared\\(\\)"
  )

  # Method detection also works via individual indicator parameters (including
  # lambda.z.n.points.blq alone and deprecated aliases) and failed NA fits
  for (tobit_param in c("tobit.residual", "adj.tobit.residual", "lambda.z.n.points.blq", "tobit_residual", "adj_tobit_residual", "lambda.z.n.points_blq")) {
    slice <- data.frame(PPTESTCD = tobit_param, PPORRES = NA_real_)
    expect_error(
      exclude_nca_min.hl.r.squared()(slice),
      class = "pknca_error_exclude_halflife_method_mismatch"
    )
    expect_error(
      exclude_nca_min.hl.adj.r.squared()(slice),
      class = "pknca_error_exclude_halflife_method_mismatch"
    )
  }
  for (ll_param in c("r.squared", "adj.r.squared")) {
    slice <- data.frame(PPTESTCD = ll_param, PPORRES = NA_real_)
    expect_error(
      exclude_nca_max.hl.tobit.residual()(slice),
      class = "pknca_error_exclude_halflife_method_mismatch"
    )
    expect_error(
      exclude_nca_max.hl.adj.tobit.residual()(slice),
      class = "pknca_error_exclude_halflife_method_mismatch"
    )
  }
})

test_that("half-life exclusion rules do not error on results without half-life or degenerate slices", {
  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 4, 3, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, lloq = 0.5)
  res_no_hl_ll <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )))
  res_no_hl_tobit <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE),
      options = list(hl_method = "tobit")
    )))

  for (res_no_hl in list(res_no_hl_ll, res_no_hl_tobit)) {
    for (rule_fun in list(
      exclude_nca_min.hl.r.squared(),
      exclude_nca_min.hl.adj.r.squared(),
      exclude_nca_max.hl.tobit.residual(),
      exclude_nca_max.hl.tobit.residual(0.1),
      exclude_nca_max.hl.adj.tobit.residual(),
      exclude_nca_max.hl.adj.tobit.residual(0.1)
    )) {
      expect_equal(exclude(res_no_hl, FUN = rule_fun), res_no_hl)
    }
  }

  # Degenerate direct slices: empty, single non-half-life row, single NA row, NA residual
  empty_slice <- data.frame(PPTESTCD = character(), PPORRES = numeric())
  single_cmax <- data.frame(PPTESTCD = "cmax", PPORRES = 5)
  single_na <- data.frame(PPTESTCD = NA_character_, PPORRES = NA_real_)
  na_tobit <- data.frame(PPTESTCD = c("tobit.residual", "adj.tobit.residual", "half.life"), PPORRES = c(NA_real_, NA_real_, NA_real_))

  for (rule_fun in list(
    exclude_nca_min.hl.r.squared(),
    exclude_nca_min.hl.adj.r.squared(),
    exclude_nca_max.hl.tobit.residual(),
    exclude_nca_max.hl.tobit.residual(0.1),
    exclude_nca_max.hl.adj.tobit.residual(),
    exclude_nca_max.hl.adj.tobit.residual(0.1)
  )) {
    expect_equal(rule_fun(empty_slice), character())
    expect_equal(rule_fun(single_cmax), NA_character_)
    expect_equal(rule_fun(single_na), NA_character_)
  }
  expect_equal(exclude_nca_max.hl.tobit.residual(0.1)(na_tobit), rep(NA_character_, 3))
  expect_equal(exclude_nca_max.hl.adj.tobit.residual(0.1)(na_tobit), rep(NA_character_, 3))
})

test_that("Tobit residual exclusion rule factories validate their threshold argument", {
  for (factory in list(exclude_nca_max.hl.tobit.residual, exclude_nca_max.hl.adj.tobit.residual)) {
    expect_error(factory(-0.1), regexp = ">= 0")
    expect_error(factory(Inf), regexp = "finite")
    expect_error(factory(-Inf), regexp = "finite")
    expect_error(factory("0.1"), regexp = "number")
    expect_error(factory(c(0.1, 0.2)), regexp = "length 1")
    expect_error(factory(NULL), regexp = "number")
    expect_error(factory(numeric(0)), regexp = "length 1")
  }
})

test_that("half-life QC rules drop interval AUCs and conditional IV roots from the static affected set", {
  affected <- exclude_nca_halflife_affected_parameters()
  # Every registered interval AUC or AUMC to infinity, and every conditional
  # IV AUC/AUMC root (which enters half-life QC dynamically only when
  # half-life extrapolated a pre-bolus gap), is omitted from the static set
  all_names <- names(get.interval.cols())
  interval_aucs <- grep("^(aucint|aumcint|aucivint|aumcivint)\\.inf\\.", all_names, value = TRUE)
  expect_length(interval_aucs, 12L)
  expect_false(any(interval_aucs %in% affected))
  cond_roots <- grep("^aum?civ(int\\.)?(last|all)$", all_names, value = TRUE)
  expect_length(cond_roots, 8L)
  expect_false(any(cond_roots %in% affected))
  expect_equal(
    sort(setdiff(get.parameter.deps("half.life"), affected)),
    c(
      "aucint.inf.obs", "aucint.inf.obs.dose", "aucint.inf.pred",
      "aucint.inf.pred.dose", "aucivall", "aucivall_df", "aucivall_se",
      "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred", "aucivint.last",
      "aucivlast", "aucivlast_df", "aucivlast_se", "aucivpbext.all",
      "aucivpbext.int.all", "aucivpbext.int.last", "aucivpbext.last",
      "aucivpbextall", "aucivpbextint.all", "aucivpbextint.last",
      "aucivpbextlast", "aumcint.inf.obs", "aumcint.inf.obs.dose",
      "aumcint.inf.pred", "aumcint.inf.pred.dose", "aumcivall",
      "aumcivall_df", "aumcivall_se", "aumcivint.all", "aumcivint.inf.obs",
      "aumcivint.inf.pred", "aumcivint.last", "aumcivlast", "aumcivlast_df",
      "aumcivlast_se", "cav.int.inf.obs", "cav.int.inf.pred",
      "cav.iv.all", "cav.iv.last", "cav.ivint.all", "cav.ivint.inf.obs",
      "cav.ivint.inf.pred", "cav.ivint.last", "cl.int.inf.obs",
      "cl.int.inf.pred", "cl.iv.all", "cl.iv.last", "cl.ivint.all",
      "cl.ivint.inf.obs", "cl.ivint.inf.pred", "cl.ivint.last",
      "deg.fluc.iv", "f.int.inf.obs", "f.int.inf.pred", "f.int.obs",
      "f.int.pred", "kel.int.inf.obs", "kel.int.inf.pred", "kel.iv.all",
      "kel.iv.last", "kel.ivint.all", "kel.ivint.inf.obs",
      "kel.ivint.inf.pred", "kel.ivint.last", "mr.aucint.inf.obs",
      "mr.aucint.inf.pred", "mr.aucivall", "mr.aucivint.all",
      "mr.aucivint.inf.obs", "mr.aucivint.inf.pred", "mr.aucivint.last",
      "mr.aucivlast", "mr.cav.int.inf.obs", "mr.cav.int.inf.pred",
      "mr.cav.iv.all", "mr.cav.iv.last", "mr.cav.ivint.all",
      "mr.cav.ivint.inf.obs", "mr.cav.ivint.inf.pred", "mr.cav.ivint.last",
      "mrt.int.inf.obs", "mrt.int.inf.pred", "mrt.iv.all", "mrt.iv.last",
      "mrt.ivint.all", "mrt.ivint.inf.obs", "mrt.ivint.inf.pred",
      "mrt.ivint.last", "ratio.aucint.inf.obs", "ratio.aucint.inf.pred",
      "ratio.aucivall", "ratio.aucivint.all", "ratio.aucivint.inf.obs",
      "ratio.aucivint.inf.pred", "ratio.aucivint.last", "ratio.aucivlast",
      "ratio.cav.int.inf.obs", "ratio.cav.int.inf.pred", "ratio.cav.iv.all",
      "ratio.cav.iv.last", "ratio.cav.ivint.all", "ratio.cav.ivint.inf.obs",
      "ratio.cav.ivint.inf.pred", "ratio.cav.ivint.last",
      "thalf.eff.int.inf.obs", "thalf.eff.int.inf.pred",
      "thalf.eff.iv.all", "thalf.eff.iv.last", "thalf.eff.ivint.all",
      "thalf.eff.ivint.inf.obs", "thalf.eff.ivint.inf.pred",
      "thalf.eff.ivint.last", "vss.int.inf.obs", "vss.int.inf.pred",
      "vss.iv.all", "vss.iv.last", "vss.ivint.all", "vss.ivint.inf.obs",
      "vss.ivint.inf.pred", "vss.ivint.last"
    )
  )
  # Nothing outside the half-life's dependents is added
  expect_true(all(affected %in% get.parameter.deps("half.life")))
})

test_that("exclude_nca_tmax_coverage checks each imputation method of a split interval once", {
  d <- Theoph[Theoph$Subject %in% 1:3, ]
  o_nca <-
    suppressMessages(pk.nca(PKNCAdata(
      PKNCAconc(d, conc ~ Time | Subject),
      intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE, impute = c("start_conc0", NA))
    )))
  collected <-
    collect_conditions(
      exclude(o_nca, FUN = exclude_nca_tmax_coverage()),
      "pknca_message_tmax_coverage_few_subjects"
    )
  expect_equal(
    vapply(X = collected$conditions, FUN = conditionMessage, FUN.VALUE = ""),
    c(
      "Tmax coverage is not checked for start=0, end=24, impute=start_conc0:  3 subject(s) have a Tmax, fewer than the 4 needed (min_subjects)",
      "Tmax coverage is not checked for start=0, end=24, impute=NA:  3 subject(s) have a Tmax, fewer than the 4 needed (min_subjects)"
    )
  )
})

# Collect environments of exclude_nca_by_param() closures inside a rule
exclude_rule_param_envs <- function(fun, visited = list()) {
  env <- environment(fun)
  if (is.null(env) || any(vapply(visited, identical, logical(1), y = env))) {
    return(list())
  }
  visited <- c(visited, list(env))
  if (
    exists("parameter_names", envir = env, inherits = FALSE) &&
      exists("affected_names", envir = env, inherits = FALSE)
  ) {
    return(list(env))
  }
  found <- list()
  for (obj_name in ls(envir = env, all.names = TRUE)) {
    val <- get(obj_name, envir = env, inherits = FALSE)
    if (is.function(val)) {
      found <- c(found, exclude_rule_param_envs(val, visited = visited))
    }
  }
  found
}

# Counting wrapper for parameter_renames(), used with local_mocked_bindings()
exclude_nca_renames_counter <- new.env(parent = emptyenv())
exclude_nca_renames_counter$count <- 0L
exclude_nca_renames_counter$real_fun <- NULL

exclude_nca_count_parameter_renames <- function(
  all_intervals = get.interval.cols()
) {
  exclude_nca_renames_counter$count <- exclude_nca_renames_counter$count + 1L
  exclude_nca_renames_counter$real_fun(all_intervals = all_intervals)
}

test_that("exclusion rules match per-parameter deprecated-name lookups across the registry", {
  rules <- pknca_exclude_rules()
  callable_rules <- expect_registry_members(
    rules$rule[rules$callable_with_defaults],
    required = "exclude_nca_min.hl.r.squared"
  )
  checked_rules <- character()
  for (rule_name in callable_rules) {
    rule_fun <- getExportedValue("PKNCA", rule_name)()
    envs <- exclude_rule_param_envs(rule_fun)
    if (length(envs) > 0) {
      checked_rules <- c(checked_rules, rule_name)
    }
    for (env in envs) {
      expect_equal(
        env$parameter_names,
        parameter_and_deprecated_names(env$parameter),
        info = rule_name
      )
      expect_equal(
        env$affected_names,
        unique(unlist(
          lapply(
            X = env$affected_parameters,
            FUN = parameter_and_deprecated_names
          )
        )),
        info = rule_name
      )
    }
  }
  expect_equal(
    checked_rules,
    setdiff(
      rules$rule[rules$callable_with_defaults],
      "exclude_nca_tmax_coverage"
    )
  )

  # Also check the non-default rule built on exclude_nca_by_param()
  count_envs <- exclude_rule_param_envs(exclude_nca_count_conc_measured(min_count = 3))
  expect_length(count_envs, 1L)
  expect_equal(
    count_envs[[1]]$parameter_names,
    parameter_and_deprecated_names(count_envs[[1]]$parameter)
  )
  expect_equal(
    count_envs[[1]]$affected_names,
    unique(unlist(
      lapply(
        X = count_envs[[1]]$affected_parameters,
        FUN = parameter_and_deprecated_names
      )
    ))
  )

  # Half-life method parameter sets include their exact deprecated names
  expect_equal(
    exclude_nca_halflife_method_params(),
    list(
      tobit = c(
        "tobit.residual", "tobit_residual",
        "adj.tobit.residual", "adj_tobit_residual",
        "lambda.z.n.points.blq", "lambda.z.n.points_blq"
      ),
      "log-linear" = c("r.squared", "adj.r.squared")
    )
  )
})

test_that("exclude_nca_by_param() and exclude_nca_halflife_method_params() look up parameter renames once", {
  exclude_nca_renames_counter$real_fun <- parameter_renames
  exclude_nca_renames_counter$count <- 0L
  testthat::local_mocked_bindings(
    parameter_renames = exclude_nca_count_parameter_renames
  )

  rule_fun <- exclude_nca_by_param(
    "span.ratio",
    min_thr = 2,
    affected_parameters = c(
      "half.life", "cl.inf.obs", "vz.inf.obs", "aucpext.inf.obs", "span.ratio"
    )
  )
  expect_equal(exclude_nca_renames_counter$count, 1L)
  # The built rule still excludes both current and deprecated names
  slice <- data.frame(
    PPTESTCD = c("span.ratio", "cl.obs", "vz.obs", "cmax"),
    PPORRES = c(1, 5, 10, 20)
  )
  expect_equal(
    rule_fun(slice),
    c("span.ratio < 2", "span.ratio < 2", "span.ratio < 2", NA_character_)
  )

  # Degenerate affected_parameters (empty) also looks up renames once
  exclude_nca_renames_counter$count <- 0L
  empty_rule <- exclude_nca_by_param(
    "span.ratio",
    min_thr = 2,
    affected_parameters = character()
  )
  expect_equal(exclude_nca_renames_counter$count, 1L)
  expect_equal(empty_rule(slice), rep(NA_character_, nrow(slice)))

  # Half-life method parameter lookup also calls parameter_renames() once
  exclude_nca_renames_counter$count <- 0L
  hl_params <- exclude_nca_halflife_method_params()
  expect_equal(exclude_nca_renames_counter$count, 1L)
  expect_true(all(c("tobit.residual", "tobit_residual") %in% hl_params$tobit))
})

test_that("pknca_register_exclude_rule stores a rule in the registry", {
  saved_rules <- get("exclude_rules", envir = PKNCA:::.PKNCAEnv)
  withr::defer(assign("exclude_rules", saved_rules, envir = PKNCA:::.PKNCAEnv))

  ret <- PKNCA:::pknca_register_exclude_rule(
    name = "exclude_nca_test_custom",
    description = "Exclude based on a test rule",
    arguments = c(thr = "Test threshold")
  )
  expect_null(ret)
  registered <- get("exclude_rules", envir = PKNCA:::.PKNCAEnv)[["exclude_nca_test_custom"]]
  expect_identical(
    registered,
    list(
      description = "Exclude based on a test rule",
      arguments = c(thr = "Test threshold"),
      parameters = character()
    )
  )
  PKNCA:::pknca_register_exclude_rule(
    name = "exclude_nca_test_custom",
    description = "Exclude based on a test rule",
    arguments = c(thr = "Test threshold"),
    parameters = "cmax"
  )
  registered_param <- get(
    "exclude_rules", envir = PKNCA:::.PKNCAEnv
  )[["exclude_nca_test_custom"]]
  expect_identical(registered_param$parameters, "cmax")
})

test_that("exclude_nca_tmax_coverage reports no sample in the interval for an IV bolus with only an imputed start", {
  d_conc <- rbind(
    data.frame(Subject = 1, time = c(0, 1, 2, 4), conc = c(10, 8, 5, 2)),
    data.frame(Subject = 2, time = c(0, 1, 2, 4), conc = c(12, 9, 6, 3)),
    data.frame(Subject = 3, time = c(0, 1, 2, 4), conc = c(11, 7, 4, 2)),
    data.frame(Subject = 4, time = c(0, 1, 2, 4), conc = c(13, 8, 5, 1)),
    # Subject 5 has only a predose sample (shifted to t = 0 by start_predose)
    # and a missing sample in [0, 4], leaving no measured sample in the interval
    data.frame(Subject = 5, time = c(-0.1, 1), conc = c(10, NA))
  )
  d_dose <- data.frame(Subject = 1:5, time = 0, dose = 100, route = "intravascular")
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject, route = "route", duration = 0),
    intervals = data.frame(
      start = 0,
      end = 4,
      cmax = TRUE,
      tmax = TRUE,
      impute = "start_predose"
    )
  )
  o_res <- pk.nca(o_data)
  o_res_excl <- exclude(o_res, FUN = exclude_nca_tmax_coverage())
  df_excl <- as.data.frame(o_res_excl)

  expect_true(all(is.na(df_excl$exclude[df_excl$Subject %in% 1:4])))
  expect_equal(
    df_excl$exclude[df_excl$Subject == 5],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 after the interval start, no sample in the interval)",
      2L
    )
  )
})

test_that("exclude_nca_tmax_coverage_nearest returns NA for empty input and nearest time otherwise", {
  expect_identical(
    PKNCA:::exclude_nca_tmax_coverage_nearest(numeric(0), c(1, 3)),
    NA_real_
  )
  expect_equal(PKNCA:::exclude_nca_tmax_coverage_nearest(5, c(1, 3)), 5)
  expect_equal(PKNCA:::exclude_nca_tmax_coverage_nearest(c(0, 2, 5), c(1, 3)), 2)
  # Equally near times return the first one
  expect_equal(PKNCA:::exclude_nca_tmax_coverage_nearest(c(0, 4), c(1, 3)), 0)
})

# NCA results with four peers peaking at 1 hr after `start` and subject 5
# sampled at `sample_time` hr after `start` instead of 1 hr (actual times)
tmax_coverage_shared_tmax_results <- function(sample_time, start = 0) {
  peer_times <- start + c(0, 0.5, 1, 2, 4)
  d_conc <- rbind(
    data.frame(
      subject = rep(1:4, each = length(peer_times)),
      time = rep(peer_times, 4L),
      conc = rep(c(0, 5, 10, 6, 2), 4L)
    ),
    data.frame(
      subject = 5L,
      time = start + c(0, 0.5, sample_time, 2, 4),
      conc = c(0, 5, 10, 6, 2)
    )
  )
  o_conc <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "hr",
    concu = "ng/mL"
  )
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(
      start = start,
      end = start + 24,
      cmax = TRUE,
      tmax = TRUE,
      auclast = TRUE
    )
  )
  suppressMessages(pk.nca(o_data))
}

test_that("exclude_nca_tmax_coverage range_tolerance widens shared-Tmax ranges and is configurable", {
  # Peers 1..4 all have Tmax = 1 hr, so quartiles are 1 and 1 (IQR = 0).
  # Default range_tolerance = 0.1 widens [1, 1] to [0.9, 1.1].
  o_105 <- tmax_coverage_shared_tmax_results(1.05)
  collected_105 <- collect_conditions(
    exclude(o_105, FUN = exclude_nca_tmax_coverage()),
    c("warning", "message")
  )
  expect_true(all(is.na(as.data.frame(collected_105$value)$exclude)))
  expect_length(collected_105$conditions, 0L)

  # Nearest sample at 1.2 hr lies outside [0.9, 1.1] and is excluded
  o_120 <- tmax_coverage_shared_tmax_results(1.2)
  res_120 <- as.data.frame(exclude(o_120, FUN = exclude_nca_tmax_coverage()))
  expect_true(all(is.na(res_120$exclude[res_120$subject != 5L])))
  expect_equal(
    res_120$exclude[res_120$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0.9 to 1.1 hr after the interval start, nearest sample at 1.2 hr)",
      3L
    )
  )

  # Larger tolerance (0.25 -> [0.75, 1.25]) keeps the 1.2 hr subject
  res_120_wide <- as.data.frame(
    exclude(o_120, FUN = exclude_nca_tmax_coverage(range_tolerance = 0.25))
  )
  expect_true(all(is.na(res_120_wide$exclude)))

  # Exact boundary samples at 0.9 hr and 1.1 hr are kept at default 0.1
  for (edge_time in c(0.9, 1.1)) {
    o_edge <- tmax_coverage_shared_tmax_results(edge_time)
    collected_edge <- collect_conditions(
      exclude(o_edge, FUN = exclude_nca_tmax_coverage()),
      c("warning", "message")
    )
    expect_true(
      all(is.na(as.data.frame(collected_edge$value)$exclude)),
      info = edge_time
    )
    expect_length(collected_edge$conditions, 0L)
  }

  # range_tolerance = 0 applies no widening and excludes the 1.05 hr subject
  res_105_zero <- as.data.frame(
    exclude(o_105, FUN = exclude_nca_tmax_coverage(range_tolerance = 0))
  )
  expect_true(all(is.na(res_105_zero$exclude[res_105_zero$subject != 5L])))
  expect_equal(
    res_105_zero$exclude[res_105_zero$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 1 to 1 hr after the interval start, nearest sample at 1.05 hr)",
      3L
    )
  )

  # range_tolerance = 0 reproduces exact unwidened nominal-time ranges
  o_nom <- tmax_coverage_results()
  collected_nom_zero <- collect_conditions(
    exclude(o_nom, FUN = exclude_nca_tmax_coverage(range_tolerance = 0)),
    "pknca_message_tmax_coverage_partial"
  )
  res_nom_zero <- as.data.frame(collected_nom_zero$value)
  expect_equal(
    res_nom_zero$exclude[res_nom_zero$subject == 6L],
    rep(
      "no sample in the outer Tmax range of the group (nominal time 0 to 4.25 hr after the interval start, nearest sample at 8 hr)",
      3L
    )
  )
  expect_length(collected_nom_zero$conditions, 1L)
  expect_equal(collected_nom_zero$conditions[[1]]$tmax_range, c(0.125, 3.125))

  # Widening applies to ranges relative to a non-zero interval start
  o_shifted_keep <- tmax_coverage_shared_tmax_results(1.05, start = 24)
  expect_true(
    all(is.na(as.data.frame(
      exclude(o_shifted_keep, FUN = exclude_nca_tmax_coverage())
    )$exclude))
  )
  o_shifted_excl <- tmax_coverage_shared_tmax_results(1.2, start = 24)
  res_shifted_excl <- as.data.frame(
    exclude(o_shifted_excl, FUN = exclude_nca_tmax_coverage())
  )
  expect_equal(
    res_shifted_excl$exclude[res_shifted_excl$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0.9 to 1.1 hr after the interval start, nearest sample at 1.2 hr)",
      3L
    )
  )
})

# Helper: NCA results with peers peaking at `start` (default 4 peers with
# post-start samples at `peer_after`) and one test subject with samples at
# `subject_times` (relative to `start`), optionally with nominal times and
# route/duration
tmax_coverage_zero_tmax_results <- function(
  subject_times,
  peer_after = c(0.25, 0.5, 1, 2),
  route = "intravascular",
  duration = 0,
  start = 0,
  n_peers = 4L,
  peer_nominal = NULL,
  subject_nominal = NULL
) {
  peer_rel <- c(0, peer_after)
  peer_conc <- seq(10, by = -1, length.out = length(peer_rel))
  subj_conc <- seq(10, by = -1, length.out = length(subject_times))
  d_conc <- rbind(
    data.frame(
      subject = rep(seq_len(n_peers), each = length(peer_rel)),
      time = rep(start + peer_rel, n_peers),
      conc = rep(peer_conc, n_peers)
    ),
    data.frame(
      subject = n_peers + 1L,
      time = start + subject_times,
      conc = subj_conc
    )
  )
  o_conc <-
    if (is.null(peer_nominal)) {
      PKNCAconc(
        d_conc,
        conc ~ time | subject,
        timeu = "hr",
        concu = "ng/mL"
      )
    } else {
      d_conc$time_nominal <- c(
        rep(start + peer_nominal, n_peers),
        start + subject_nominal
      )
      PKNCAconc(
        d_conc,
        conc ~ time | subject,
        time.nominal = "time_nominal",
        timeu = "hr",
        concu = "ng/mL"
      )
    }
  intervals <- data.frame(
    start = start,
    end = start + 24,
    cmax = TRUE,
    tmax = TRUE
  )
  o_data <-
    if (is.null(route)) {
      PKNCAdata(o_conc, intervals = intervals)
    } else {
      d_dose <- data.frame(
        subject = seq_len(n_peers + 1L),
        time = start,
        dose = 100
      )
      o_dose <- PKNCAdose(
        d_dose,
        dose ~ time | subject,
        route = route,
        duration = duration
      )
      PKNCAdata(o_conc, o_dose, intervals = intervals)
    }
  suppressMessages(pk.nca(o_data))
}

test_that("exclude_nca_tmax_coverage keeps an IV bolus subject first sampled before the group's next time after 0", {
  # Peers 1..4 peak at t = 0 with next sample at 0.25 hr; subject 5 first
  # sampled at 3 minutes (0.05 hr) is kept with default range_tolerance and
  # other positive values, without warnings or messages
  o_res_3min <- tmax_coverage_zero_tmax_results(c(0.05, 0.25, 0.5, 1, 2))
  for (tol in c(0.1, 0.5)) {
    collected <- collect_conditions(
      exclude(o_res_3min, FUN = exclude_nca_tmax_coverage(range_tolerance = tol)),
      c("warning", "message")
    )
    expect_true(all(is.na(as.data.frame(collected$value)$exclude)), info = tol)
    expect_length(collected$conditions, 0L)
  }

  # range_tolerance = 0 switches off the 0-to-0 early-sample rule
  res_tol0 <- as.data.frame(
    exclude(o_res_3min, FUN = exclude_nca_tmax_coverage(range_tolerance = 0))
  )
  expect_true(all(is.na(res_tol0$exclude[res_tol0$subject != 5L])))
  expect_equal(
    res_tol0$exclude[res_tol0$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.05 hr)",
      2L
    )
  )

  # First sample at 0.25 hr (equal to next sampling time) is excluded as before
  o_res_025 <- tmax_coverage_zero_tmax_results(c(0.25, 0.5, 1, 2))
  res_025 <- as.data.frame(exclude(o_res_025, FUN = exclude_nca_tmax_coverage()))
  expect_true(all(is.na(res_025$exclude[res_025$subject != 5L])))
  expect_equal(
    res_025$exclude[res_025$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.25 hr)",
      2L
    )
  )

  # First sample at 0.5 hr (after next sampling time) is excluded as before
  o_res_050 <- tmax_coverage_zero_tmax_results(c(0.5, 1, 2))
  res_050 <- as.data.frame(exclude(o_res_050, FUN = exclude_nca_tmax_coverage()))
  expect_true(all(is.na(res_050$exclude[res_050$subject != 5L])))
  expect_equal(
    res_050$exclude[res_050$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.5 hr)",
      2L
    )
  )

  # Non-zero interval start: relative times 0.05 hr kept, 0.25 hr excluded
  o_res_shift_keep <- tmax_coverage_zero_tmax_results(
    c(0.05, 0.25, 0.5, 1, 2),
    start = 24
  )
  expect_true(
    all(is.na(as.data.frame(
      exclude(o_res_shift_keep, FUN = exclude_nca_tmax_coverage())
    )$exclude))
  )
  o_res_shift_excl <- tmax_coverage_zero_tmax_results(
    c(0.25, 0.5, 1, 2),
    start = 24
  )
  res_shift_excl <- as.data.frame(
    exclude(o_res_shift_excl, FUN = exclude_nca_tmax_coverage())
  )
  expect_equal(
    res_shift_excl$exclude[res_shift_excl$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.25 hr)",
      2L
    )
  )

  # Two subjects first sampled at 3 min in a 9-subject IV bolus group (7 peers
  # sampled at 0, 0.25, ...) are both kept against the 0.25 hr next time
  d_two_early <- rbind(
    data.frame(
      subject = rep(1:7, each = 4L),
      time = rep(c(0, 0.25, 0.5, 1), 7L),
      conc = rep(c(10, 8, 6, 4), 7L)
    ),
    data.frame(
      subject = rep(8:9, each = 4L),
      time = rep(c(0.05, 0.25, 0.5, 1), 2L),
      conc = rep(c(10, 8, 6, 4), 2L)
    )
  )
  o_two_early <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_two_early, conc ~ time | subject, timeu = "hr", concu = "ng/mL"),
    PKNCAdose(
      data.frame(subject = 1:9, time = 0, dose = 100),
      dose ~ time | subject,
      route = "intravascular"
    ),
    intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)
  )))
  expect_true(
    all(is.na(as.data.frame(
      exclude(o_two_early, FUN = exclude_nca_tmax_coverage())
    )$exclude))
  )

  # When every subject has Tmax = 0 after an IV bolus, all are kept cleanly
  d_all0 <- data.frame(
    subject = rep(1:4, each = 4L),
    time = rep(c(0, 0.25, 0.5, 1), 4L),
    conc = rep(c(10, 8, 6, 4), 4L)
  )
  o_res_all0 <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_all0, conc ~ time | subject, timeu = "hr", concu = "ng/mL"),
    PKNCAdose(
      data.frame(subject = 1:4, time = 0, dose = 100),
      dose ~ time | subject,
      route = "intravascular"
    ),
    intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)
  )))
  collected_all0 <- collect_conditions(
    exclude(o_res_all0, FUN = exclude_nca_tmax_coverage()),
    c("warning", "message")
  )
  expect_true(all(is.na(as.data.frame(collected_all0$value)$exclude)))
  expect_length(collected_all0$conditions, 0L)
})

test_that("exclude_nca_tmax_coverage 0-to-0 rule uses nominal times when present", {
  # Peers have nominal 0, 0.25, 0.5, 1 (actual 0, 0.20, 0.5, 1).
  # Subject 5 has nominal 0.22 (actual 0.22): > actual 0.20, < nominal 0.25 ->
  # kept on nominal times (with partial-coverage message for missing nominal 0)
  o_nom_keep <- tmax_coverage_zero_tmax_results(
    subject_times = c(0.22, 0.5, 1),
    peer_after = c(0.20, 0.5, 1),
    peer_nominal = c(0, 0.25, 0.5, 1),
    subject_nominal = c(0.22, 0.5, 1)
  )
  collected_nom <- collect_conditions(
    exclude(o_nom_keep, FUN = exclude_nca_tmax_coverage()),
    c("warning", "message")
  )
  expect_true(all(is.na(as.data.frame(collected_nom$value)$exclude)))
  expect_length(collected_nom$conditions, 1L)
  expect_s3_class(
    collected_nom$conditions[[1]],
    "pknca_message_tmax_coverage_partial"
  )
  expect_equal(collected_nom$conditions[[1]]$time_nominal_missing, 0)

  # Subject 5 has nominal 0.25 (actual 0.22): < actual 0.25, == nominal 0.25 ->
  # excluded on nominal times
  o_nom_excl <- tmax_coverage_zero_tmax_results(
    subject_times = c(0.22, 0.5, 1),
    peer_after = c(0.25, 0.5, 1),
    peer_nominal = c(0, 0.25, 0.5, 1),
    subject_nominal = c(0.25, 0.5, 1)
  )
  res_nom_excl <- as.data.frame(
    exclude(o_nom_excl, FUN = exclude_nca_tmax_coverage())
  )
  expect_true(all(is.na(res_nom_excl$exclude[res_nom_excl$subject != 5L])))
  expect_equal(
    res_nom_excl$exclude[res_nom_excl$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (nominal time 0 to 0 hr after the interval start, nearest sample at 0.25 hr)",
      2L
    )
  )
})

test_that("exclude_nca_tmax_coverage 0-to-0 rule handles extravascular, lone subject, and peers without later samples", {
  # Extravascular: time 0 does not count, so 3-minute subject is excluded
  o_ev <- tmax_coverage_zero_tmax_results(
    c(0.05, 0.25, 0.5, 1, 2),
    route = "extravascular"
  )
  res_ev <- as.data.frame(exclude(o_ev, FUN = exclude_nca_tmax_coverage()))
  expect_equal(
    res_ev$exclude[res_ev$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.05 hr)",
      2L
    )
  )

  # IV infusion (duration > 0): not a bolus, so 3-minute subject is excluded
  o_inf <- tmax_coverage_zero_tmax_results(
    c(0.05, 0.25, 0.5, 1, 2),
    route = "intravascular",
    duration = 0.5
  )
  res_inf <- as.data.frame(exclude(o_inf, FUN = exclude_nca_tmax_coverage()))
  expect_equal(
    res_inf$exclude[res_inf$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.05 hr)",
      2L
    )
  )

  # One subject alone (IV bolus peaking at 0): skipped by min_subjects cleanly
  d_one <- data.frame(subject = 1L, time = c(0, 0.25, 0.5), conc = c(10, 8, 6))
  o_one <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_one, conc ~ time | subject, timeu = "hr", concu = "ng/mL"),
    PKNCAdose(
      data.frame(subject = 1L, time = 0, dose = 100),
      dose ~ time | subject,
      route = "intravascular"
    ),
    intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)
  )))
  collected_one <- collect_conditions(
    exclude(o_one, FUN = exclude_nca_tmax_coverage()),
    "pknca_message_tmax_coverage_few_subjects"
  )
  expect_true(all(is.na(as.data.frame(collected_one$value)$exclude)))
  expect_length(collected_one$conditions, 1L)

  # Peers have only a sample at t = 0 (no later sample): no next sampling time
  # after 0, so subject 5 (first sampled at 0.05 hr) is excluded
  o_no_later <- tmax_coverage_zero_tmax_results(
    c(0.05, 0.25, 0.5),
    peer_after = numeric(0)
  )
  res_no_later <- as.data.frame(
    exclude(o_no_later, FUN = exclude_nca_tmax_coverage())
  )
  expect_true(all(is.na(res_no_later$exclude[res_no_later$subject != 5L])))
  expect_equal(
    res_no_later$exclude[res_no_later$subject == 5L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.05 hr)",
      2L
    )
  )

  # Direct degenerate checks on the 0-to-0 helpers
  expect_identical(
    PKNCA:::exclude_nca_tmax_next_time_after_start(list(), tolerance = 1e-8),
    NA_real_
  )
  expect_identical(
    PKNCA:::exclude_nca_tmax_next_time_after_start(
      list(list(position = 0)),
      tolerance = 1e-8
    ),
    NA_real_
  )
  expect_identical(
    PKNCA:::exclude_nca_tmax_next_time_after_start(
      list(list(position = c(0.05, 0.25))),
      tolerance = 1e-8
    ),
    NA_real_
  )
  expect_equal(
    PKNCA:::exclude_nca_tmax_next_time_after_start(
      list(list(position = c(0, 0.25, 0.5)), list(position = c(0.05, 0.25))),
      tolerance = 1e-8
    ),
    0.25
  )
  expect_false(
    PKNCA:::exclude_nca_tmax_zero_range_covered(
      position = numeric(0),
      tmax_range = c(0, 0),
      start_counts = TRUE,
      next_time = 0.25,
      range_tolerance = 0.1,
      tolerance = 1e-8
    )
  )
  # A negative (predose) nominal time does not count as an early post-start sample
  expect_false(
    PKNCA:::exclude_nca_tmax_zero_range_covered(
      position = c(-0.1, 0.5),
      tmax_range = c(0, 0),
      start_counts = TRUE,
      next_time = 0.25,
      range_tolerance = 0.1,
      tolerance = 1e-8
    )
  )
})

test_that("exclude_nca_tmax_coverage validates range_tolerance with a classed error", {
  # Boundary valid values succeed
  expect_true(is.function(exclude_nca_tmax_coverage(range_tolerance = 0)))
  expect_true(is.function(exclude_nca_tmax_coverage(range_tolerance = 0L)))
  expect_true(is.function(exclude_nca_tmax_coverage(range_tolerance = 0.99)))

  bad_values <- list(
    -0.1,
    1,
    1L,
    1.5,
    Inf,
    -Inf,
    NA,
    NA_real_,
    NaN,
    "0.1",
    NULL,
    TRUE,
    c(0.1, 0.2),
    numeric(0)
  )
  for (bad in bad_values) {
    expect_error(
      exclude_nca_tmax_coverage(range_tolerance = bad),
      class = "pknca_error_numeric_between"
    )
  }

  # Registered rule metadata records range_tolerance last with default 0.1
  rules <- pknca_exclude_rules()
  tmax_args <- rules$arguments[[which(rules$rule == "exclude_nca_tmax_coverage")]]
  expect_equal(
    tmax_args$argument,
    c("min_subjects", "k_warn", "k_exclude", "range_tolerance")
  )
  expect_equal(tmax_args$default[4L], "0.1")
})

test_that("exclude_nca_tmax_coverage handles degenerate single-point and NA profiles", {
  # Single-point profiles for four subjects all peaking at 1 hr (kept)
  d_single <- data.frame(
    subject = 1:4,
    time = c(1, 1, 1, 1.05),
    conc = c(10, 10, 10, 10)
  )
  o_single <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_single, conc ~ time | subject, timeu = "hr", concu = "ng/mL"),
    intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)
  )))
  expect_true(
    all(is.na(as.data.frame(
      exclude(o_single, FUN = exclude_nca_tmax_coverage())
    )$exclude))
  )

  # All-NA Tmax results return NA exclusions without error
  o_na <- o_single
  o_na$result$PPORRES[o_na$result$PPTESTCD == "tmax"] <- NA_real_
  expect_true(
    all(is.na(as.data.frame(
      exclude(o_na, FUN = exclude_nca_tmax_coverage())
    )$exclude))
  )
})

test_that("exclude_nca rules agree with pk.nca when a post-bolus sample sits at interval end", {
  t_obs <- c(0, 2, 4, 8, 12, 20, 24, 26, 30, 36)
  c_obs <- c(100, 80, 64, 41, 26, 11, 95, 76, 49, 25)
  d_conc <- data.frame(
    subject = rep(1:4, each = length(t_obs)),
    time = rep(t_obs, 4L),
    conc = rep(c_obs, 4L)
  )
  d_dose <- data.frame(
    subject = rep(1:4, each = 2L),
    time = rep(c(0, 24), 4L),
    dose = 100
  )
  ivl <- data.frame(
    start = 0, end = 24,
    half.life = TRUE, span.ratio = TRUE, aucinf.obs = TRUE,
    aucpext.inf.obs = TRUE, cmax = TRUE, tmax = TRUE,
    count.conc.measured = TRUE
  )
  res_pb <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject, route = "intravascular"),
    intervals = ivl
  ))
  res_no24 <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc[d_conc$time != 24, ], conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject, route = "intravascular"),
    intervals = ivl
  ))
  for (rule in list(
    exclude_nca_span.ratio(min.span.ratio = 2),
    exclude_nca_max.aucinf.pext(max.aucinf.pext = 20),
    exclude_nca_count_conc_measured(min_count = 7),
    exclude_nca_tmax_coverage()
  )) {
    expect_equal(
      as.data.frame(exclude(res_pb, FUN = rule))$exclude,
      as.data.frame(exclude(res_no24, FUN = rule))$exclude
    )
  }
  # With post-bolus (24, 95) excluded, only 6 measured samples are in [0, 24],
  # so min_count = 7 excludes AUC parameters (it would not if t = 24 stayed).
  df_cnt <- as.data.frame(exclude(
    res_pb, FUN = exclude_nca_count_conc_measured(min_count = 7)
  ))
  expect_true(all(!is.na(df_cnt$exclude[df_cnt$PPTESTCD == "aucinf.obs"])))
})

test_that("exclude_nca_tmax_coverage excludes a subject whose only in-range sample is a post-bolus sample at end", {
  # Extravascular dose at 0, IV bolus at 24.  Subjects 1-2 peak at 20, 3-4 at
  # 22; subject 5 has only (2, 10) plus post-bolus (24, 95) > (26, 40).
  # Quartiles of c(20, 20, 22, 22, 2) are Q1 = 20, Q3 = 22, IQR = 2, so the
  # widened outer range is [12.6, 30.8] and inner range is [15.3, 27.5].
  d_conc <- rbind(
    data.frame(subject = 1, time = c(0, 4, 20, 24, 26), conc = c(0, 10, 50, 95, 40)),
    data.frame(subject = 2, time = c(0, 4, 20, 24, 26), conc = c(0, 10, 50, 95, 40)),
    data.frame(subject = 3, time = c(0, 4, 22, 24, 26), conc = c(0, 10, 50, 95, 40)),
    data.frame(subject = 4, time = c(0, 4, 22, 24, 26), conc = c(0, 10, 50, 95, 40)),
    data.frame(subject = 5, time = c(0, 2, 24, 26), conc = c(0, 10, 95, 40))
  )
  d_dose <- data.frame(
    subject = rep(1:5, each = 2L),
    time = rep(c(0, 24), 5L),
    dose = 100,
    route = rep(c("extravascular", "intravascular"), 5L),
    duration = 0
  )
  ivl <- data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)
  res_bolus <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject, route = "route", duration = "duration"),
    intervals = ivl
  ))
  df_bolus <- as.data.frame(exclude(res_bolus, FUN = exclude_nca_tmax_coverage()))
  expect_true(all(is.na(df_bolus$exclude[df_bolus$subject %in% 1:4])))
  expect_identical(
    unique(df_bolus$exclude[df_bolus$subject == 5]),
    paste0(
      "no sample in the outer Tmax range of the group ",
      "(actual time 12.6 to 30.8 after the interval start, nearest sample at 2)"
    )
  )

  # Control: IV infusion at 24 keeps (24, 95) inside [0, 24], so subject 5 has
  # a sample at 24 inside the inner range and is not excluded.
  d_dose_inf <- d_dose
  d_dose_inf$duration[d_dose_inf$time == 24] <- 1
  res_inf <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(
      d_dose_inf, dose ~ time | subject, route = "route", duration = "duration"
    ),
    intervals = ivl
  ))
  df_inf <- as.data.frame(exclude(res_inf, FUN = exclude_nca_tmax_coverage()))
  expect_true(all(is.na(df_inf$exclude)))

  # Collection data (volume/duration) never drop the t = 24 row as post-bolus.
  d_coll <- d_conc
  d_coll$vol <- 100
  d_coll$dur <- 4
  res_coll <- pk.nca(PKNCAdata(
    PKNCAconc(d_coll, conc ~ time | subject, volume = "vol", duration = "dur"),
    PKNCAdose(d_dose, dose ~ time | subject, route = "route", duration = "duration"),
    intervals = ivl
  ))
  df_coll <- as.data.frame(exclude(res_coll, FUN = exclude_nca_tmax_coverage()))
  expect_true(all(is.na(df_coll$exclude)))
})

test_that("exclude_nca_tmax_coverage_start_counts ignores excluded doses, supports untimed doses, and handles ties and rounding", {
  d_conc <- data.frame(
    subject = rep(1:2, each = 3),
    time = rep(c(0, 1, 2), 2),
    conc = c(10, 5, 2, 10, 5, 2)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  ivl <- data.frame(start = 0, end = 2, cmax = TRUE, tmax = TRUE)

  # An excluded extravascular dose at t = 0 is ignored, so the route is unknown
  d_dose_excl <- data.frame(
    subject = c(1, 2),
    time = c(0, 0),
    dose = c(100, 100),
    route = c("extravascular", "intravascular"),
    excl = c("Not given", NA_character_)
  )
  o_res_excl <- pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(d_dose_excl, dose ~ time | subject, route = "route", exclude = "excl"),
    intervals = ivl
  ))
  cache_excl <- new.env(parent = emptyenv())
  exclude_nca_tmax_coverage_prepare(o_res_excl, cache_excl)
  expect_true(
    exclude_nca_tmax_coverage_start_counts(
      data.frame(subject = 1), start = 0, cache = cache_excl
    )
  )
  expect_true(
    exclude_nca_tmax_coverage_start_counts(
      data.frame(subject = 2), start = 0, cache = cache_excl
    )
  )

  # Untimed IV bolus PKNCAdose applies to every interval
  o_res_untimed <- pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(
      data.frame(subject = 1:2, dose = 100, route = c("intravascular", "extravascular")),
      dose ~ . | subject,
      route = "route"
    ),
    intervals = ivl
  ))
  cache_untimed <- new.env(parent = emptyenv())
  exclude_nca_tmax_coverage_prepare(o_res_untimed, cache_untimed)
  expect_true(
    exclude_nca_tmax_coverage_start_counts(
      data.frame(subject = 1), start = 0, cache = cache_untimed
    )
  )
  expect_false(
    exclude_nca_tmax_coverage_start_counts(
      data.frame(subject = 2), start = 0, cache = cache_untimed
    )
  )

  # Rounding noise at start and tied mixed routes at start
  cache_rnd <- new.env(parent = emptyenv())
  cache_rnd$has_dose <- TRUE
  cache_rnd$dose_key_cols <- "subject"
  cache_rnd$dose_key <- pknca_interval_group_key(
    data.frame(subject = c(1, 1, 2, 2)), "subject"
  )
  cache_rnd$dose_time <- c(0, 0.1 + 0.2, 0, 0)
  cache_rnd$dose_route <- c(
    "extravascular", "intravascular", "intravascular", "extravascular"
  )
  cache_rnd$dose_duration <- c(0, 0, 0, 0)
  expect_true(
    exclude_nca_tmax_coverage_start_counts(
      data.frame(subject = 1), start = 0.3, cache = cache_rnd
    )
  )
  expect_warning(
    res_tie <- exclude_nca_tmax_coverage_start_counts(
      data.frame(subject = 2), start = 0, cache = cache_rnd
    ),
    class = "pknca_warning_multiple_dose_routes"
  )
  expect_true(res_tie)
})

test_that("exclude_nca_tmax_coverage counts time 0 without dosing data and notes predose for extravascular 0 to 0", {
  times <- c(0, 0.25, 0.5, 1, 2, 4, 8)
  d_conc <- data.frame(
    subject = rep(1:6, each = length(times)),
    time = rep(times, 6L),
    conc = rep(c(10, 8, 6, 4, 2, 1, 0.5), 6L)
  )
  o_conc <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "hr",
    concu = "ng/mL"
  )
  intervals <- data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)

  # 1. No dosing data: 0 of 6 excluded, no warnings or messages
  res_none <- suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = intervals)))
  collected_none <- collect_conditions(
    exclude(res_none, FUN = exclude_nca_tmax_coverage()),
    c("warning", "message")
  )
  df_none <- as.data.frame(collected_none$value)
  expect_true(all(is.na(df_none$exclude)))
  expect_length(collected_none$conditions, 0L)

  # exclude_nca_tmax_0() is unchanged without dosing data (still excludes all 6)
  df_tmax0 <- as.data.frame(exclude(res_none, FUN = exclude_nca_tmax_0()))
  expect_equal(
    df_tmax0$exclude,
    rep(
      "tmax <= 0 (likely missed dose, insufficient PK samples, or PK sample swap)",
      nrow(df_tmax0)
    )
  )

  # 2. IV bolus: 0 of 6 excluded, no warnings or messages
  d_dose <- data.frame(subject = 1:6, time = 0, dose = 100)
  o_dose_bolus <- PKNCAdose(
    d_dose,
    dose ~ time | subject,
    route = "intravascular"
  )
  res_bolus <- suppressMessages(
    pk.nca(PKNCAdata(o_conc, o_dose_bolus, intervals = intervals))
  )
  collected_bolus <- collect_conditions(
    exclude(res_bolus, FUN = exclude_nca_tmax_coverage()),
    c("warning", "message")
  )
  expect_true(all(is.na(as.data.frame(collected_bolus$value)$exclude)))
  expect_length(collected_bolus$conditions, 0L)

  # 3. Extravascular: 6 of 6 excluded, with predose reason
  o_dose_ev <- PKNCAdose(
    d_dose,
    dose ~ time | subject,
    route = "extravascular"
  )
  res_ev <- suppressMessages(
    pk.nca(PKNCAdata(o_conc, o_dose_ev, intervals = intervals))
  )
  df_ev <- as.data.frame(exclude(res_ev, FUN = exclude_nca_tmax_coverage()))
  expected_ev_reason <-
    "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.25 hr; sample at time 0 is taken as predose)"
  expect_equal(df_ev$exclude, rep(expected_ev_reason, nrow(df_ev)))
  expect_equal(length(unique(df_ev$subject[!is.na(df_ev$exclude)])), 6L)

  # Subject without a dose row in PKNCAdose still counts time 0 while dosed
  # extravascular peers are excluded
  o_dose_partial <- PKNCAdose(
    d_dose[d_dose$subject %in% 1:5, ],
    dose ~ time | subject,
    route = "extravascular"
  )
  res_partial <- suppressMessages(
    pk.nca(PKNCAdata(o_conc, o_dose_partial, intervals = intervals))
  )
  df_partial <- as.data.frame(
    exclude(res_partial, FUN = exclude_nca_tmax_coverage())
  )
  expect_equal(
    df_partial$exclude[df_partial$subject %in% 1:5],
    rep(expected_ev_reason, 10L)
  )
  expect_true(all(is.na(df_partial$exclude[df_partial$subject == 6L])))

  # Degenerate extravascular profiles with only a sample at time 0
  d_conc_only0 <- data.frame(subject = 1:6, time = 0, conc = 10)
  res_only0 <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_only0, conc ~ time | subject, timeu = "hr", concu = "ng/mL"),
    o_dose_ev,
    intervals = intervals
  )))
  df_only0 <- as.data.frame(
    exclude(res_only0, FUN = exclude_nca_tmax_coverage())
  )
  expect_equal(
    df_only0$exclude,
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, no sample after the interval start; sample at time 0 is taken as predose)",
      nrow(df_only0)
    )
  )
})

test_that("exclude_nca_tmax_coverage excludes a subject without samples near Tmax without dosing data", {
  intervals <- data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)

  # Five subjects peak at 1 hr (outer range 0.9 to 1.1 hr); subject 6 has
  # samples only at 0 and 8 hr and is excluded even without dosing data
  peer_times <- c(0, 0.25, 0.5, 1, 2, 4, 8)
  peer_conc <- c(0, 2, 5, 10, 6, 3, 1)
  d_conc_peak1 <- rbind(
    data.frame(
      subject = rep(1:5, each = length(peer_times)),
      time = rep(peer_times, 5L),
      conc = rep(peer_conc, 5L)
    ),
    data.frame(subject = 6L, time = c(0, 8), conc = c(0, 1))
  )
  res_peak1 <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_peak1, conc ~ time | subject, timeu = "hr", concu = "ng/mL"),
    intervals = intervals
  )))
  df_peak1 <- as.data.frame(
    exclude(res_peak1, FUN = exclude_nca_tmax_coverage())
  )
  expect_true(all(is.na(df_peak1$exclude[df_peak1$subject %in% 1:5])))
  expect_equal(
    df_peak1$exclude[df_peak1$subject == 6L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0.9 to 1.1 hr after the interval start, nearest sample at 0 hr)",
      2L
    )
  )

  # Five subjects peak at 0 hr (outer range 0 to 0 hr, next time 0.25 hr);
  # subject 6 first sampled at 0.5 hr is excluded without dosing data
  d_conc_peak0 <- rbind(
    data.frame(
      subject = rep(1:5, each = length(peer_times)),
      time = rep(peer_times, 5L),
      conc = rep(c(10, 8, 6, 4, 2, 1, 0.5), 5L)
    ),
    data.frame(
      subject = 6L,
      time = c(0.5, 1, 2, 4, 8),
      conc = c(6, 4, 2, 1, 0.5)
    )
  )
  res_peak0 <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_peak0, conc ~ time | subject, timeu = "hr", concu = "ng/mL"),
    intervals = intervals
  )))
  df_peak0 <- as.data.frame(
    exclude(res_peak0, FUN = exclude_nca_tmax_coverage())
  )
  expect_true(all(is.na(df_peak0$exclude[df_peak0$subject %in% 1:5])))
  expect_equal(
    df_peak0$exclude[df_peak0$subject == 6L],
    rep(
      "no sample in the outer Tmax range of the group (actual time 0 to 0 hr after the interval start, nearest sample at 0.5 hr)",
      2L
    )
  )

  # Subject 6 with no sample at time 0 and only late samples (8, 12 hr) is
  # excluded when outer range starts at 0 without dosing data
  d_no0 <- tmax_coverage_conc()
  d_no0 <- d_no0[!(d_no0$subject == 6 & d_no0$time == 0), ]
  res_no0 <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(
      d_no0,
      conc ~ time | subject,
      time.nominal = "time_nominal",
      timeu = "hr",
      concu = "ng/mL"
    ),
    intervals = intervals
  )))
  df_no0 <- as.data.frame(
    suppressMessages(exclude(res_no0, FUN = exclude_nca_tmax_coverage()))
  )
  expect_true(all(is.na(df_no0$exclude[df_no0$subject %in% 1:5])))
  expect_equal(
    df_no0$exclude[df_no0$subject == 6L],
    rep(
      "no sample in the outer Tmax range of the group (nominal time 0 to 4.675 hr after the interval start, nearest sample at 8 hr)",
      2L
    )
  )
})

test_that("exclude_nca_tmax_coverage matches mixed integer and double subject IDs", {
  pairs <- list(
    list(
      conc = c(100000L, 200000L, 300000L, 400000L),
      dose = c(100000, 200000, 300000, 400000)
    ),
    list(
      conc = c(100000, 200000, 300000, 400000),
      dose = c(100000L, 200000L, 300000L, 400000L)
    )
  )
  iv <- data.frame(start = 0, end = 2, tmax = TRUE, cmax = TRUE)
  for (pair in pairs) {
    o_dose <- PKNCAdose(
      data.frame(
        subject = pair$dose,
        time = 0,
        dose = 100,
        route = "extravascular"
      ),
      dose ~ time | subject,
      route = "route"
    )

    # Valid post-dose peak at t = 1: every subject is kept
    o_conc_ok <- PKNCAconc(
      data.frame(
        subject = rep(pair$conc, each = 3L),
        time = rep(c(0, 1, 2), 4L),
        conc = rep(c(0, 10, 5), 4L)
      ),
      conc ~ time | subject
    )
    res_ok <- suppressMessages(pk.nca(PKNCAdata(o_conc_ok, o_dose, intervals = iv)))
    df_ok <- as.data.frame(exclude(res_ok, FUN = exclude_nca_tmax_coverage()))
    expect_identical(sum(!is.na(df_ok$exclude)), 0L)

    # Extravascular peak at t = 0: t = 0 is predose, so every subject is excluded
    o_conc_t0 <- PKNCAconc(
      data.frame(
        subject = rep(pair$conc, each = 3L),
        time = rep(c(0, 1, 2), 4L),
        conc = rep(c(10, 5, 2), 4L)
      ),
      conc ~ time | subject
    )
    res_t0 <- suppressMessages(pk.nca(PKNCAdata(o_conc_t0, o_dose, intervals = iv)))
    df_t0 <- as.data.frame(
      exclude(res_t0, FUN = exclude_nca_tmax_coverage(range_tolerance = 0))
    )
    expect_identical(
      df_t0$exclude,
      rep(
        paste0(
          "no sample in the outer Tmax range of the group ",
          "(actual time 0 to 0 after the interval start, nearest sample at 1; ",
          "sample at time 0 is taken as predose)"
        ),
        8L
      )
    )
  }
})

test_that("exclude_nca_tmax_coverage drops post-bolus samples at rounded interval ends", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  # Peers peak at t = 0.2; subject 5 has its last pre-bolus sample at 0.05 and
  # a post-bolus sample at 0.3 / 0.1 + 0.2, so subject 5 has no sample covering
  # Tmax = 0.2 once the post-bolus sample is excluded.
  for (ts in vals) {
    for (td in vals) {
      for (iv_end in vals) {
        tag <- sprintf("ts=%a td=%a end=%a", ts, td, iv_end)
        d_peers <- data.frame(
          subject = rep(1:4, each = 6L),
          time = rep(c(0, 0.05, 0.2, ts, 0.4, 0.5), 4L),
          conc = rep(c(10, 40, 80, 95, 70, 50), 4L)
        )
        d_s5 <- data.frame(
          subject = 5L,
          time = c(0, 0.05, ts, 0.4, 0.5),
          conc = c(10, 40, 95, 70, 50)
        )
        d_conc <- rbind(d_peers, d_s5)
        d_dose <- data.frame(
          subject = rep(1:5, each = 2L),
          time = rep(c(0, td), 5L),
          dose = 100
        )
        o_res <- suppressWarnings(suppressMessages(pk.nca(PKNCAdata(
          PKNCAconc(d_conc, conc ~ time | subject),
          PKNCAdose(d_dose, dose ~ time | subject, route = "intravascular"),
          intervals = data.frame(start = 0, end = iv_end, cmax = TRUE, tmax = TRUE)
        ))))
        df_excl <- as.data.frame(
          exclude(o_res, FUN = exclude_nca_tmax_coverage(range_tolerance = 0))
        )
        expect_true(all(is.na(df_excl$exclude[df_excl$subject != 5L])), info = tag)
        expect_identical(
          df_excl$exclude[df_excl$subject == 5L],
          rep(
            "no sample in the outer Tmax range of the group (actual time 0.2 to 0.2 after the interval start, nearest sample at 0.05)",
            2L
          ),
          info = tag
        )
      }
    }
  }

  # Two distinct samples within tolerance: exact 0.3 (post-bolus) is dropped,
  # while 0.3 - 1e-9 (predose) stays and covers a group Tmax at 0.3 - 1e-9.
  d_two_peers <- data.frame(
    subject = rep(1:4, each = 5L),
    time = rep(c(0, 0.1, 0.3 - 1e-9, 0.3, 0.4), 4L),
    conc = rep(c(10, 30, 50, 95, 70), 4L)
  )
  d_two_s5 <- data.frame(
    subject = 5L,
    time = c(0, 0.1, 0.3 - 1e-9, 0.3, 0.4),
    conc = c(10, 30, 50, 95, 70)
  )
  d_two_dose <- data.frame(
    subject = rep(1:5, each = 2L),
    time = rep(c(0, 0.3), 5L),
    dose = 100
  )
  o_two <- suppressWarnings(suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(rbind(d_two_peers, d_two_s5), conc ~ time | subject),
    PKNCAdose(d_two_dose, dose ~ time | subject, route = "intravascular"),
    intervals = data.frame(start = 0, end = 0.3, cmax = TRUE, tmax = TRUE)
  ))))
  df_two <- as.data.frame(
    exclude(o_two, FUN = exclude_nca_tmax_coverage(range_tolerance = 0))
  )
  expect_true(all(is.na(df_two$exclude)))
})

test_that("exclude_nca_tmax_coverage keeps end-of-interval samples for undosed subjects when another subject has an IV bolus at end", {
  # Subject 1 has an IV bolus at t = 12 with a post-bolus spike (dropped from
  # [0, 12], leaving no sample in the group Tmax range of 12). Subject 2 has no
  # dosing record at all, so its sample at t = 12 is kept and not excluded.
  d_c <- data.frame(
    subject = c(
      1, 1, 1, 1, 1,
      2, 2, 2,
      3, 3, 3,
      4, 4, 4,
      5, 5, 5
    ),
    time = c(
      0, 1, 6, 12, 14,
      0, 6, 12,
      0, 6, 12,
      0, 6, 12,
      0, 6, 12
    ),
    conc = c(
      100, 50, 20, 120, 40,
      0, 10, 30,
      0, 10, 30,
      0, 10, 30,
      0, 10, 30
    )
  )
  d_d <- data.frame(
    subject = c(1, 1, 3, 4, 5),
    time = c(0, 12, 0, 0, 0),
    dose = 100,
    route = c(
      "intravascular", "intravascular",
      "extravascular", "extravascular", "extravascular"
    ),
    duration = 0
  )
  o_res <- pk.nca(PKNCAdata(
    PKNCAconc(d_c, conc ~ time | subject),
    PKNCAdose(d_d, dose ~ time | subject, route = "route", duration = "duration"),
    intervals = data.frame(start = 0, end = 12, cmax = TRUE, tmax = TRUE)
  ))
  df_ex <- as.data.frame(
    exclude(o_res, FUN = exclude_nca_tmax_coverage(min_subjects = 4))
  )
  s1 <- df_ex[df_ex$subject == 1, ]
  s_other <- df_ex[df_ex$subject != 1, ]
  expect_true(all(!is.na(s1$exclude)))
  expect_true(all(is.na(s_other$exclude)))
  expect_equal(s1$PPORRES[s1$PPTESTCD == "cmax"], 100)
  expect_equal(df_ex$PPORRES[df_ex$subject == 2 & df_ex$PPTESTCD == "tmax"], 12)
})

# Test fixture and helpers for option-backed exclusion rules
exclude_option_fixture_conc <- function(conc_subj2 = c(0, 12, 9, 4.0, 2.0, 0.6)) {
  d_conc <- data.frame(
    subject = rep(1:2, each = 6L),
    time = rep(c(0, 1, 2, 4, 8, 12), 2L),
    conc = c(0, 10, 8, 3.5, 1.8, 0.5, conc_subj2)
  )
  PKNCAconc(d_conc, conc ~ time | subject)
}

exclude_option_fixture_intervals <- function() {
  data.frame(
    start = 0,
    end = Inf,
    aucinf.obs = TRUE,
    aucpext.inf.obs = TRUE,
    span.ratio = TRUE,
    r.squared = TRUE,
    half.life = TRUE
  )
}

exclude_option_fixture_run <- function(
  options = list(),
  conc_subj2 = c(0, 12, 9, 4.0, 2.0, 0.6)
) {
  o_data <- PKNCAdata(
    exclude_option_fixture_conc(conc_subj2 = conc_subj2),
    intervals = exclude_option_fixture_intervals(),
    options = options
  )
  pk.nca(o_data)
}

exclude_option_expected_vec <- function(df, affected, reason) {
  ifelse(df$PPTESTCD %in% affected, reason, NA_character_)
}

exclude_option_rule_specs <- function() {
  list(
    exclude_nca_span.ratio = list(
      option = "min.span.ratio",
      param = "span.ratio",
      fmt = "span.ratio < %g",
      analysis_limit = 5,
      later_global = 4.5,
      explicit_pass = 2.5,
      explicit_fail = 6,
      fallback_global = 5.5,
      other_global = 4.2,
      limit_a = 4.5,
      limit_b = 5.5,
      invalid_range = 0,
      range_error_class = "pknca_error_min_span_ratio_range",
      option_error_class = "pknca_error_invalid_option_min_span_ratio"
    ),
    exclude_nca_max.aucinf.pext = list(
      option = "max.aucinf.pext",
      param = "aucpext.inf.obs",
      fmt = "aucpext > %g",
      analysis_limit = 2,
      later_global = 3,
      explicit_pass = 10,
      explicit_fail = 1.5,
      fallback_global = 2.5,
      other_global = 3.5,
      limit_a = 2,
      limit_b = 3.5,
      invalid_range = 150,
      range_error_class = "pknca_error_max_aucinf_pext_range",
      option_error_class = "pknca_error_invalid_option_max_aucinf_pext"
    ),
    exclude_nca_min.hl.r.squared = list(
      option = "min.hl.r.squared",
      param = "r.squared",
      fmt = "r.squared < %g",
      analysis_limit = 0.99,
      later_global = 0.985,
      explicit_pass = 0.95,
      explicit_fail = 0.995,
      fallback_global = 0.992,
      other_global = 0.988,
      limit_a = 0.99,
      limit_b = 0.995,
      invalid_range = 1.5,
      range_error_class = "pknca_error_min_hl_r2_out_of_bounds",
      option_error_class = "pknca_error_invalid_option_min_hl_r_squared"
    )
  )
}

test_that("option-backed exclusion rules resolve limits in precedence order", {
  local_pknca_options(.default = TRUE)

  rules_tbl <- pknca_exclude_rules()
  option_rules <- sort(rules_tbl$rule[lengths(rules_tbl$options) > 0L])
  specs <- exclude_option_rule_specs()
  expect_identical(option_rules, sort(names(specs)))

  for (rule_name in option_rules) {
    spec <- specs[[rule_name]]
    factory <- getExportedValue("PKNCA", rule_name)
    PKNCA.options(default = TRUE)
    rule_default <- factory()
    affected <- exclude_nca_affected_parameters(rule_default)
    expect_identical(exclude_nca_options_used(rule_default), spec$option)

    # 1. Limit in PKNCAdata(options =), global at default: analysis limit used
    opt_analysis <- stats::setNames(list(spec$analysis_limit), spec$option)
    res_analysis <- exclude_option_fixture_run(options = opt_analysis)
    df_analysis <- as.data.frame(exclude(res_analysis, FUN = factory()))
    expect_identical(
      df_analysis$exclude,
      exclude_option_expected_vec(
        df_analysis,
        affected,
        sprintf(spec$fmt, spec$analysis_limit)
      ),
      info = paste(rule_name, "analysis option")
    )

    # 2a. Global changed after pk.nca(), before rule creation: recorded strict
    # limit is used rather than later global
    do.call(PKNCA.options, opt_analysis)
    res_recorded_strict <- exclude_option_fixture_run()
    do.call(PKNCA.options, stats::setNames(list(spec$later_global), spec$option))
    rule_after_strict <- factory()
    df_recorded_strict <- as.data.frame(
      exclude(res_recorded_strict, FUN = rule_after_strict)
    )
    expect_identical(
      df_recorded_strict$exclude,
      exclude_option_expected_vec(
        df_recorded_strict,
        affected,
        sprintf(spec$fmt, spec$analysis_limit)
      ),
      info = paste(rule_name, "recorded strict wins over later global")
    )

    # 2b. Global default recorded at pk.nca(), then tightened before rule
    # creation: recorded default is used so nothing is excluded
    PKNCA.options(default = TRUE)
    res_recorded_default <- exclude_option_fixture_run()
    do.call(PKNCA.options, opt_analysis)
    rule_after_default <- factory()
    df_recorded_default <- as.data.frame(
      exclude(res_recorded_default, FUN = rule_after_default)
    )
    expect_identical(
      df_recorded_default$exclude,
      rep(NA_character_, nrow(df_recorded_default)),
      info = paste(rule_name, "recorded default wins over later strict global")
    )

    # 3. Explicit argument wins over both recorded analysis limit and global
    do.call(PKNCA.options, stats::setNames(list(spec$later_global), spec$option))
    df_exp_pass <- as.data.frame(
      exclude(res_analysis, FUN = factory(spec$explicit_pass))
    )
    expect_identical(
      df_exp_pass$exclude,
      rep(NA_character_, nrow(df_exp_pass)),
      info = paste(rule_name, "explicit pass")
    )
    df_exp_fail <- as.data.frame(
      exclude(res_analysis, FUN = factory(spec$explicit_fail))
    )
    expect_identical(
      df_exp_fail$exclude,
      exclude_option_expected_vec(
        df_exp_fail,
        affected,
        sprintf(spec$fmt, spec$explicit_fail)
      ),
      info = paste(rule_name, "explicit fail")
    )

    # 4. Results without the option in data$options: global value when the rule
    # was created is used
    do.call(
      PKNCA.options,
      stats::setNames(list(spec$fallback_global), spec$option)
    )
    rule_fallback <- factory()
    do.call(PKNCA.options, stats::setNames(list(spec$other_global), spec$option))
    res_no_opt <- res_analysis
    res_no_opt$data$options[[spec$option]] <- NULL
    df_no_opt <- as.data.frame(exclude(res_no_opt, FUN = rule_fallback))
    expect_identical(
      df_no_opt$exclude,
      exclude_option_expected_vec(
        df_no_opt,
        affected,
        sprintf(spec$fmt, spec$fallback_global)
      ),
      info = paste(rule_name, "missing option falls back to rule creation global")
    )

    # Results with non-list data also fall back cleanly
    res_na_data <- res_analysis
    res_na_data$data <- NA
    group_df <- as.data.frame(res_analysis)
    group_s1 <- group_df[group_df$subject == 1L, , drop = FALSE]
    expect_identical(
      rule_fallback(group_s1, res_na_data),
      exclude_option_expected_vec(
        group_s1,
        affected,
        sprintf(spec$fmt, spec$fallback_global)
      ),
      info = paste(rule_name, "NA data falls back to rule creation global")
    )

    # 5. Rule called directly with only the group: global value when created
    expect_identical(
      rule_fallback(group_s1),
      exclude_option_expected_vec(
        group_s1,
        affected,
        sprintf(spec$fmt, spec$fallback_global)
      ),
      info = paste(rule_name, "direct call without object")
    )
    # Degenerate direct calls: empty slice and NA PPORRES
    expect_identical(
      rule_fallback(data.frame(PPTESTCD = character(), PPORRES = numeric())),
      character(),
      info = paste(rule_name, "empty direct slice")
    )
    expect_identical(
      rule_fallback(data.frame(PPTESTCD = spec$param, PPORRES = NA_real_)),
      NA_character_,
      info = paste(rule_name, "NA direct slice")
    )

    # 6. Invalid stored value in data$options gives the option's classed error
    PKNCA.options(default = TRUE)
    res_bad_range <- res_analysis
    res_bad_range$data$options[[spec$option]] <- spec$invalid_range
    err_range <- expect_error(
      exclude(res_bad_range, FUN = factory()),
      class = spec$range_error_class
    )
    expect_s3_class(err_range, spec$option_error_class)
    expect_s3_class(err_range, "pknca_error_invalid_option")

    res_bad_type <- res_analysis
    res_bad_type$data$options[[spec$option]] <- "bad"
    err_type <- expect_error(
      exclude(res_bad_type, FUN = factory()),
      class = spec$option_error_class
    )
    expect_s3_class(err_type, "pknca_error_invalid_option")

    res_bad_null <- res_analysis
    res_bad_null$data$options[spec$option] <- list(NULL)
    err_null <- expect_error(
      exclude(res_bad_null, FUN = factory()),
      class = spec$option_error_class
    )
    expect_s3_class(err_null, "pknca_error_invalid_option")

    # 7. Same rule object reused across two results with different recorded
    # limits gives each its own text
    PKNCA.options(default = TRUE)
    shared_rule <- factory()
    res_a <- exclude_option_fixture_run(
      options = stats::setNames(list(spec$limit_a), spec$option)
    )
    res_b <- exclude_option_fixture_run(
      options = stats::setNames(list(spec$limit_b), spec$option)
    )
    df_a <- as.data.frame(exclude(res_a, FUN = shared_rule))
    df_b <- as.data.frame(exclude(res_b, FUN = shared_rule))
    df_a_again <- as.data.frame(exclude(res_a, FUN = shared_rule))
    expect_identical(
      df_a$exclude,
      exclude_option_expected_vec(
        df_a,
        affected,
        sprintf(spec$fmt, spec$limit_a)
      ),
      info = paste(rule_name, "reused rule result A")
    )
    expect_identical(
      df_b$exclude,
      exclude_option_expected_vec(
        df_b,
        affected,
        sprintf(spec$fmt, spec$limit_b)
      ),
      info = paste(rule_name, "reused rule result B")
    )
    expect_identical(
      df_a_again$exclude,
      df_a$exclude,
      info = paste(rule_name, "reused rule result A repeated")
    )

    # 8. update() and dplyr::filter() preserve the analysis limit
    o_data_upd <- PKNCAdata(
      exclude_option_fixture_conc(conc_subj2 = c(0, 12.5, 9.2, 4.1, 2.0, 0.6)),
      intervals = exclude_option_fixture_intervals(),
      options = opt_analysis
    )
    res_upd <- expect_no_warning(update(res_analysis, o_data_upd))
    df_upd <- as.data.frame(exclude(res_upd, FUN = factory()))
    expect_identical(
      df_upd$exclude,
      exclude_option_expected_vec(
        df_upd,
        affected,
        sprintf(spec$fmt, spec$analysis_limit)
      ),
      info = paste(rule_name, "update() keeps analysis limit")
    )

    res_filt <- dplyr::filter(res_analysis, subject == 1L)
    df_filt <- as.data.frame(exclude(res_filt, FUN = factory()))
    expect_identical(
      df_filt$exclude,
      exclude_option_expected_vec(
        df_filt,
        affected,
        sprintf(spec$fmt, spec$analysis_limit)
      ),
      info = paste(rule_name, "dplyr::filter() keeps analysis limit")
    )
  }
})

test_that("exclude_nca_max.aucinf.pext uses recorded analysis limit for IV bolus aucivpext and does not re-warn on unusual stored limits", {
  local_pknca_options(.default = TRUE)

  d_conc <- data.frame(
    subject = 1L,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  # Suppress the <1% advisory warning when creating/running the analysis
  o_data <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(
        d_dose,
        dose ~ time | subject,
        route = "intravascular",
        duration = 0
      ),
      options = list(max.aucinf.pext = 0.5)
    )
  )
  res_iv <- suppressWarnings(pk.nca(o_data))
  # exclude() must use the recorded 0.5% limit without repeating the advisory warning
  res_excl <- expect_no_warning(
    exclude(res_iv, FUN = exclude_nca_max.aucinf.pext())
  )
  df_excl <- as.data.frame(res_excl)
  iv_obs_deps <- get.parameter.deps("aucivinf.obs")
  in_deps <- df_excl$PPTESTCD %in% iv_obs_deps
  expected_excl <- ifelse(
    df_excl$PPTESTCD[in_deps] == "aucivpbext.inf.obs",
    paste(auciv_pbext_no_t0_reason, "aucivpext > 0.5", sep = "; "),
    "aucivpext > 0.5"
  )
  expect_identical(df_excl$exclude[in_deps], expected_excl)
  expect_true(all(is.na(df_excl$exclude[!in_deps])))
})
