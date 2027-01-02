
# ============================================================================
# Basic pk.calc.auciv Tests
# ============================================================================
test_that("pk.calc.auciv works correctly", {
  # No time 0 in data and no auc.type to calculate the AUC from c0
  expect_equal(
    pk.calc.auciv(conc = 1:2, time = 1:2, c0 = 3, auc = NA_real_),
    structure(NA_real_, exclude = "No time 0 in data")
  )
  
  # Standard calculation with time 0
  expect_equal(
    # No check is done to confirm that the auc argument matches the data
    pk.calc.auciv(conc = 0:5, time = 0:5, c0 = 1, auc = 2.75),
    2.75 + 1 - 0.5,
    ignore_attr = TRUE
  )
  
  # With check = FALSE
  expect_equal(
    # No verifications are made on the data
    pk.calc.auciv(conc = 0:5, time = 0:5, c0 = 1, auc = 2.75, check=FALSE),
    2.75 + 1 - 0.5,
    ignore_attr = TRUE
  )
  
  # With NA c0
  expect_equal(
    pk.calc.auciv(conc = 0:5, time = 0:5, c0 = NA, auc = 2.75),
    structure(NA_real_, exclude = "c0 is not calculated")
  )
})

# ============================================================================
# pk.calc.auciv_pbext Tests
# ============================================================================
test_that("pk.calc.auciv_pbext calculates percent back-extrapolation correctly", {
  expect_equal(
    pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 1, auciv = 2.1),
    100 * (1 - 1/2.1)
  )
  
  # Zero back-extrapolation (auc = auciv)
  expect_equal(
    pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 2.5, auciv = 2.5),
    0
  )
  
  # 50% back-extrapolation
  expect_equal(
    pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 1, auciv = 2),
    50
  )
})

test_that("aucivpext.inf.obs and aucivpext.inf.pred calculate % extrapolated on the IV bolus basis", {
  d_conc <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0)
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = pknca_interval_table(
      0, Inf, dosing = "single", route = "iv_bolus",
      include = "aucivpext.inf.pred"
    )
  )
  res <- as.data.frame(pk.nca(o_data))
  vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
  expect_equal(
    vals[["aucivpext.inf.obs"]],
    100 * (1 - vals[["aucivlast"]] / vals[["aucivinf.obs"]]),
    tolerance = 1e-12
  )
  expect_equal(
    vals[["aucivpext.inf.pred"]],
    100 * (1 - vals[["aucivlast"]] / vals[["aucivinf.pred"]]),
    tolerance = 1e-12
  )
  expect_equal(vals[["aucivpext.inf.obs"]], 0.983655, tolerance = 1e-5)
  expect_equal(vals[["aucivpext.inf.pred"]], 0.748228, tolerance = 1e-5)

  # Degenerate inputs (single point and all-NA): aucivpext.inf.* is NA
  d_single <- data.frame(id = 1, time = 1, conc = 10)
  res_single <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_single, conc ~ time | id), o_dose,
    intervals = data.frame(start = 0, end = Inf, aucivpext.inf.obs = TRUE, aucivpext.inf.pred = TRUE)
  ))))
  expect_true(is.na(res_single$PPORRES[res_single$PPTESTCD == "aucivpext.inf.obs"]))
  expect_true(is.na(res_single$PPORRES[res_single$PPTESTCD == "aucivpext.inf.pred"]))

  d_na <- data.frame(id = 1, time = c(0.25, 0.5, 1), conc = c(NA_real_, NA_real_, NA_real_))
  res_na <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_na, conc ~ time | id), o_dose,
    intervals = data.frame(start = 0, end = Inf, aucivpext.inf.obs = TRUE, aucivpext.inf.pred = TRUE)
  ))))
  expect_true(is.na(res_na$PPORRES[res_na$PPTESTCD == "aucivpext.inf.obs"]))
  expect_true(is.na(res_na$PPORRES[res_na$PPTESTCD == "aucivpext.inf.pred"]))
})

# ============================================================================
# pk.calc.aumciv Tests
# ============================================================================
test_that("pk.calc.aumciv works correctly", {
  # No time 0 in data and no auc.type to calculate the AUMC from c0
  expect_equal(
    pk.calc.aumciv(conc = 1:2, time = 1:2, c0 = 3, aumc = NA_real_),
    structure(NA_real_, exclude = "No time 0 in data")
  )
  
  # With NA c0
  expect_equal(
    pk.calc.aumciv(conc = 0:5, time = 0:5, c0 = NA, aumc = 2.75),
    structure(NA_real_, exclude = "c0 is not calculated")
  )
  
  # Standard calculation with time 0
  expect_equal(
    pk.calc.aumciv(conc = 0:5, time = 0:5, c0 = 1, aumc = 15, check = FALSE),
    15 + pk.calc.aumc.last(conc = c(1, 1), time = c(0, 1), check = FALSE) - 
      pk.calc.aumc.last(conc = c(0, 1), time = c(0, 1), check = FALSE)
  )
})

# ============================================================================
# NA Data Handling (#353)
# ============================================================================
test_that("NA data are removed from concentrations for calculation of AUCiv (#353)", {
  d_iv_353alt <- data.frame(conc = c(NA, 4, 2, 1, 0.45), time = c(0, 5, 15, 30, 60))
  d_intervals <- data.frame(start = 0, end = Inf, aucivinf.obs = TRUE)
  o_conc_353alt <- PKNCAconc(data = d_iv_353alt, conc~time)
  o_dose <- PKNCAdose(data = data.frame(time = 0), ~time, route = "intravascular")
  o_data_353alt <- PKNCAdata(o_conc_353alt, o_dose, intervals = d_intervals)
  # aucinf.obs cannot start before the first measurement and warns once.  The NA
  # concentration at time 0 is dropped, so aucivinf.obs is calculated from C0
  # rather than from aucinf.obs.
  expect_warning(
    o_nca <- pk.nca(o_data_353alt),
    regexp = "Requesting an AUC range starting (0) before the first measurement (5) is not allowed",
    fixed = TRUE
  )
  expect_s3_class(o_nca, "PKNCAresults")
  result <- as.data.frame(o_nca)
  expect_equal(
    result$PPORRES[result$PPTESTCD == "aucivinf.obs"], 109.02992,
    tolerance = 1e-6
  )
  expect_true(is.na(result$PPORRES[result$PPTESTCD == "aucinf.obs"]))
})

test_that("missing dose information reports missing dose and returns NA (#353)", {
  d_iv_nodose <- data.frame(conc = c(4, 2, 1, 0.45), time = c(5, 15, 30, 60))
  d_intervals <- data.frame(start = 0, end = Inf, aucivinf.obs = TRUE)
  o_conc_nodose <- PKNCAconc(data = d_iv_nodose, conc ~ time)
  o_data_nodose <- PKNCAdata(
    o_conc_nodose, intervals = d_intervals, impute = "start_conc0"
  )
  expect_message(
    o_nca <- pk.nca(o_data_nodose),
    class = "pknca_message_missing_dose"
  )
  expect_s3_class(o_nca, "PKNCAresults")
  res <- as.data.frame(o_nca)
  row_iv <- res[res$PPTESTCD == "aucivinf.obs", , drop = FALSE]
  expect_identical(row_iv$PPORRES, NA_real_)
  expect_identical(row_iv$exclude, "dose time is missing")
})

# ============================================================================
# Wrapper Function Tests (pk.calc.auxciv)
# ============================================================================
test_that("pk.calc.auxciv wrapper correctly delegates to AUC and AUMC functions", {
  conc_data <- 0:5
  time_data <- 0:5
  c0_val <- 1
  
  # Test AUC delegation
  auc_test <- 2.75
  auc_via_wrapper <- pk.calc.auxciv(
    conc = conc_data, time = time_data,
    c0 = c0_val, auxc = auc_test,
    fun_auxc_last = pk.calc.auc.last,
    check = FALSE
  )
  
  auc_direct <- pk.calc.auciv(
    conc = conc_data, time = time_data,
    c0 = c0_val, auc = auc_test,
    check = FALSE
  )
  
  expect_equal(auc_via_wrapper, auc_direct,
               info = "auciv should use auxciv wrapper with auc.last function"
  )
  
  # Test AUMC delegation
  aumc_test <- 15
  aumc_via_wrapper <- pk.calc.auxciv(
    conc = conc_data, time = time_data,
    c0 = c0_val, auxc = aumc_test,
    fun_auxc_last = pk.calc.aumc.last,
    check = FALSE
  )
  
  aumc_direct <- pk.calc.aumciv(
    conc = conc_data, time = time_data,
    c0 = c0_val, aumc = aumc_test,
    check = FALSE
  )
  
  expect_equal(aumc_via_wrapper, aumc_direct,
               info = "aumciv should use auxciv wrapper with aumc.last function"
  )
})

# ============================================================================
# Check Argument Tests
# ============================================================================
test_that("auxciv functions respect the check argument", {
  conc_data <- 0:5
  time_data <- 0:5
  
  # With check = TRUE (default)
  result_checked <- pk.calc.auciv(
    conc = conc_data, time = time_data,
    c0 = 1, auc = 2.75,
    check = TRUE
  )
  
  # With check = FALSE
  result_unchecked <- pk.calc.auciv(
    conc = conc_data, time = time_data,
    c0 = 1, auc = 2.75,
    check = FALSE
  )
  
  expect_equal(result_checked, result_unchecked,
               info = "Results should be the same with clean data"
  )
})


# ============================================================================
# Edge Cases Tests
# ============================================================================
test_that("IV calculations handle edge cases correctly", {
  # Zero concentrations
  expect_true(
    is.numeric(pk.calc.auciv(conc = rep(0, 5), time = 0:4, c0 = 0, auc = 0))
  )
  
  # Single time point after time 0
  result_single <- pk.calc.auciv(
    conc = c(0, 5), time = c(0, 1),
    c0 = 10, auc = 2.5
  )
  expect_true(is.numeric(result_single))
  
})

# ============================================================================
# Back-Extrapolation Percentage Edge Cases
# ============================================================================
test_that("pk.calc.auciv_pbext handles edge cases correctly", {
  # Zero back-extrapolation (auciv = auc)
  expect_equal(pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 5, auciv = 5), 0)
  
  # 100% back-extrapolation (auc = 0, auciv > 0)
  expect_equal(pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 0, auciv = 5), 100)
  
  # auciv < auc is a concentration measured at the dose time above C0:  NA with
  # the reason, and a warning
  expect_warning(
    expect_equal(
      pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 5, auciv = 3),
      structure(NA_real_, exclude = "The concentration at the dose time (measured or imputed) is above C0")
    ),
    regexp = "The AUC with C0 is less than the AUC without it:  the concentration at the dose time (measured, or imputed for the interval) is above C0,",
    fixed = TRUE,
    class = "pknca_warning_auciv_pbext_negative"
  )
  # Equal AUCs within floating-point noise are 0 percent, without a warning
  expect_no_warning(
    expect_equal(pk.calc.auciv_pbext(conc = c(1, 1), time = c(0, 1), auc = 0.1 + 0.2, auciv = 0.3), 0)
  )
  # The tolerance is relative to the larger AUC, so small AUCs are compared
  # as large ones are:  half of auc is a real difference at any scale
  expect_warning(
    expect_equal(
      pk.calc.auciv_pbext(conc = c(1, 1), time = c(0, 1), auc = 2e-10, auciv = 1e-10),
      structure(NA_real_, exclude = "The concentration at the dose time (measured or imputed) is above C0")
    ),
    class = "pknca_warning_auciv_pbext_negative"
  )
  expect_warning(
    expect_equal(
      pk.calc.auciv_pbext(conc = c(1, 1), time = c(0, 1), auc = 1e-9, auciv = 0),
      structure(NA_real_, exclude = "The concentration at the dose time (measured or imputed) is above C0")
    ),
    class = "pknca_warning_auciv_pbext_negative"
  )
  # Beyond the relative tolerance (sqrt(.Machine$double.eps), about 1.5e-8),
  # the difference is real
  expect_warning(
    expect_equal(
      pk.calc.auciv_pbext(conc = c(1, 1), time = c(0, 1), auc = 0.3 * (1 + 1e-7), auciv = 0.3),
      structure(NA_real_, exclude = "The concentration at the dose time (measured or imputed) is above C0")
    ),
    class = "pknca_warning_auciv_pbext_negative"
  )
})

test_that("pk.calc.auciv_pbext returns 0 when both auc and auciv are 0", {
  # Direct call with measured time 0 gives exactly 0
  expect_identical(
    pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 0, auciv = 0),
    0
  )
  # Single point at time 0 also gives 0
  expect_identical(
    pk.calc.auciv_pbext(conc = 0, time = 0, auc = 0, auciv = 0),
    0
  )
  # Without a measured time 0, the time-0 requirement applies first
  no_t0_na <- structure(
    NA_real_,
    exclude = auciv_pbext_no_t0_reason
  )
  expect_equal(
    pk.calc.auciv_pbext(conc = 0, time = 1, auc = 0, auciv = 0),
    no_t0_na
  )
  expect_warning(
    expect_warning(
      expect_equal(
        pk.calc.auciv_pbext(conc = numeric(0), time = numeric(0), auc = 0, auciv = 0),
        no_t0_na
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_warning(
    expect_equal(
      pk.calc.auciv_pbext(conc = c(NA_real_, NA_real_), time = c(0, 1), auc = 0, auciv = 0),
      no_t0_na
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  # One NA AUC with the other 0 stays NA
  expect_identical(
    pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = NA_real_, auciv = 0),
    NA_real_
  )
  expect_identical(
    pk.calc.auciv_pbext(conc = c(0, 1), time = c(0, 1), auc = 0, auciv = NA_real_),
    NA_real_
  )

  # All-zero profile through pk.nca(): all four aucivpbext.* parameters are 0
  o_conc <- PKNCAconc(
    data.frame(subject = "1", time = c(0, 1, 2, 4, 8), conc = rep(0, 5)),
    conc ~ time | subject
  )
  o_dose_iv <- PKNCAdose(
    data.frame(subject = "1", time = 0, dose = 100),
    dose ~ time | subject,
    route = "intravascular"
  )
  o_data <- PKNCAdata(
    o_conc, o_dose_iv,
    intervals = data.frame(
      start = 0, end = Inf,
      aucivpbext.last = TRUE,
      aucivpbext.all = TRUE,
      aucivpbext.inf.obs = TRUE,
      aucivpbext.inf.pred = TRUE
    )
  )
  res <- as.data.frame(suppressWarnings(pk.nca(o_data)))
  for (param in c("aucivpbext.last", "aucivpbext.all", "aucivpbext.inf.obs", "aucivpbext.inf.pred")) {
    row <- res[res$PPTESTCD == param, , drop = FALSE]
    expect_equal(nrow(row), 1L, info = param)
    expect_identical(row$PPORRES, 0, info = param)
    expect_identical(row$exclude, NA_character_, info = param)
  }

  # Interval forms on an all-zero IV bolus profile also give 0
  res_int <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    o_conc, o_dose_iv,
    intervals = data.frame(
      start = 0, end = 8,
      aucivpbext.int.last = TRUE,
      aucivpbext.int.all = TRUE
    )
  ))))
  for (param in c("aucivpbext.int.last", "aucivpbext.int.all")) {
    row <- res_int[res_int$PPTESTCD == param, , drop = FALSE]
    expect_equal(nrow(row), 1L, info = param)
    expect_identical(row$PPORRES, 0, info = param)
    expect_identical(row$exclude, NA_character_, info = param)
  }
})

# Every IV interval parameter, the AUCint and AUMCint it is compared with, and
# aucivlast for one IV profile:  a named list of the values (`value`) and of
# the exclusions (`exclude`)
auciv_test_dose_time <- function(d_conc, d_dose = data.frame(time = 0, dose = 1), start = 0, end = 24, duration = NULL) {
  params <-
    c(
      "aucint.last", "aucint.all", "aucint.inf.obs", "aumcint.last", "aumcint.all", "aumcint.inf.obs",
      "aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred",
      "aumcivint.last", "aumcivint.all", "aumcivint.inf.obs", "aumcivint.inf.pred",
      "aucivpbext.int.last", "aucivpbext.int.all", "aucivlast", "aucivpbext.last"
    )
  intervals <- data.frame(start = start, end = end)
  intervals[params] <- TRUE
  o_dose <-
    if (is.null(duration)) {
      PKNCAdose(d_dose, dose ~ time, route = "intravascular")
    } else {
      PKNCAdose(d_dose, dose ~ time, route = "intravascular", duration = duration)
    }
  res <- as.data.frame(suppressMessages(pk.nca(PKNCAdata(PKNCAconc(d_conc, conc ~ time), o_dose, intervals = intervals))))
  list(
    value = stats::setNames(res$PPORRES, res$PPTESTCD),
    exclude = stats::setNames(res$exclude, res$PPTESTCD)
  )
}

# The IV interval parameters at the first dose are the AUCint and AUMCint, and
# nothing is back-extrapolated
auciv_test_expect_unchanged <- function(value, info) {
  for (type in c("last", "all", "inf.obs")) {
    expect_equal(unname(value[paste0("aucivint.", type)]), unname(value[paste0("aucint.", type)]), info = paste(info, type))
    expect_equal(unname(value[paste0("aumcivint.", type)]), unname(value[paste0("aumcint.", type)]), info = paste(info, type))
  }
  expect_equal(unname(value["aucivint.inf.pred"]), unname(value["aucint.inf.obs"]), info = info)
  expect_equal(unname(value["aumcivint.inf.pred"]), unname(value["aumcint.inf.obs"]), info = info)
  expect_equal(unname(value[c("aucivpbext.int.last", "aucivpbext.int.all")]), c(0, 0), info = info)
}

test_that("at the first dose, a nonzero concentration measured at the dose time is C0 for the interval forms", {
  # The first dose has no profile before it, so the measured 20 is C0, as it is
  # for aucivlast:  every IV AUCint is the AUCint, and nothing is
  # back-extrapolated (the back-extrapolated C0 would be 19.69, above which the
  # measured value would otherwise make auciv < auc)
  d_conc <- data.frame(time = c(0, 1, 2, 4, 8, 12, 24), conc = c(20, 16, 13, 8, 3.5, 1.5, 0.1))
  value <- auciv_test_dose_time(d_conc)$value
  expect_equal(unname(value["aucint.last"]), 90.39018408, tolerance = 1e-9)
  expect_equal(unname(value["aumcint.last"]), 403.29337801, tolerance = 1e-9)
  auciv_test_expect_unchanged(value, info = "measured 20")
  expect_equal(unname(value["aucivlast"]), unname(value["aucint.last"]))
  expect_equal(unname(value["aucivpbext.last"]), 0)
  # A measured value below the back-extrapolated C0 (19.69) is C0 too, so the
  # IV AUCint starts from the measured 19 and equals the AUCint
  d_conc$conc[1] <- 19
  value <- auciv_test_dose_time(d_conc)$value
  expect_equal(unname(value["aucivint.last"]), 89.92156217, tolerance = 1e-9)
  expect_equal(unname(value["aumcivint.last"]), 403.14224706, tolerance = 1e-9)
  auciv_test_expect_unchanged(value, info = "measured 19")
  # A measured zero is not C0 (as for pk.calc.c0()):  C0 is back-extrapolated
  d_conc$conc[1] <- 0
  value <- auciv_test_dose_time(d_conc)$value
  expect_equal(unname(value["aucivint.last"]), unname(value["aucivlast"]))
  expect_equal(unname(value["aucivpbext.int.last"]), unname(value["aucivpbext.last"]))
  expect_gt(unname(value["aucivint.last"]), unname(value["aucint.last"]))
})

test_that("at the first dose, an interval that ends at the next dose uses the measured C0", {
  # The second dose at 12 ends the interval, and the measured value at the
  # first dose is C0 there too
  d_conc <-
    data.frame(
      time = c(0, 1, 2, 4, 8, 12, 13, 14, 16, 24),
      conc = c(20, 16, 13, 8, 3.5, 1.5, 15, 12, 9, 2)
    )
  value <- auciv_test_dose_time(d_conc, d_dose = data.frame(time = c(0, 12), dose = 1), start = 0, end = 12)$value
  expect_equal(unname(value["aucivint.last"]), 84.18645861, tolerance = 1e-9)
  auciv_test_expect_unchanged(value, info = "to the next dose")
})

test_that("an IV infusion at the first dose is unchanged", {
  # An interval that starts at an infusion has nothing to back-extrapolate
  d_conc <- data.frame(time = c(0, 1, 2, 4, 8, 12, 24), conc = c(20, 16, 13, 8, 3.5, 1.5, 0.1))
  value <- auciv_test_dose_time(d_conc, d_dose = data.frame(time = 0, dose = 1, dur = 0.5), duration = "dur")$value
  expect_equal(unname(value["aucivint.last"]), 90.39018408, tolerance = 1e-9)
  auciv_test_expect_unchanged(value, info = "infusion")
})

test_that("after an earlier dose, a concentration at the dose time above the next one is C0", {
  # The concentration measured at 12 (10) is above the one at 13 (5), so it is
  # C0, as for pk.calc.c0(), and the IV AUCint is the AUCint
  d_conc <- data.frame(time = c(0, 1, 2, 4, 8, 12, 13, 14, 16, 24), conc = c(0, 16, 13, 8, 3.5, 10, 5, 4.5, 3, 1))
  res <- auciv_test_dose_time(d_conc, d_dose = data.frame(time = c(0, 12), dose = 1), start = 12, end = 24)
  expect_equal(unname(res$value["aucivint.last"]), 33.92182401, tolerance = 1e-9)
  expect_equal(unname(res$value["aumcivint.last"]), 138.02076032, tolerance = 1e-9)
  auciv_test_expect_unchanged(res$value, info = "above the next concentration")
})


# ============================================================================
# Consistency Tests Between AUC and AUMC
# ============================================================================
test_that("AUCiv and AUMCiv calculations are consistent", {
  conc_data <- 0:5
  time_data <- 0:5
  c0_val <- 1
  
  # Calculate AUCiv
  auciv_result <- pk.calc.auciv(
    conc = conc_data, time = time_data,
    c0 = c0_val, auc = 2.75,
    check = FALSE
  )
  
  # Calculate AUMCiv
  aumciv_result <- pk.calc.aumciv(
    conc = conc_data, time = time_data,
    c0 = c0_val, aumc = 15,
    check = FALSE
  )
  
  # Both should return numeric values
  expect_true(is.numeric(auciv_result))
  expect_true(is.numeric(aumciv_result))
  
  # AUMC should be larger than AUC (for positive concentrations and times)
  expect_true(aumciv_result > auciv_result)
})


# ============================================================================
# Back-extrapolation without a measured time 0 concentration (#352)
# ============================================================================

# The profile without a time 0 measurement and the same profile with a measured
# BLQ (zero) concentration at time 0.  c0 replaces the time 0 concentration in
# both, so every IV parameter must agree between them.
d_iv_352 <- data.frame(conc = c(4, 2, 1, 0.45), time = c(5, 15, 30, 60))
d_iv_352_t0 <- data.frame(conc = c(0, 4, 2, 1, 0.45), time = c(0, 5, 15, 30, 60))
d_dose_352 <- data.frame(dose = 100, time = 0)
params_352_inf <-
  c(
    "c0",
    "aucivlast", "aucivall",
    "aucivinf.obs", "aucivinf.pred",
    "aumcivlast", "aumcivall",
    "aumcivinf.obs", "aumcivinf.pred",
    "aucivpbext.last", "aucivpbext.all",
    "aucivpbext.inf.obs", "aucivpbext.inf.pred"
  )
params_352_int <-
  c(
    "aucivint.last", "aucivint.all",
    "aumcivint.last", "aumcivint.all",
    "aucivpbext.int.last", "aucivpbext.int.all"
  )
params_352 <- c(params_352_inf, params_352_int)

nca_352 <- function(d_conc) {
  d_intervals <- data.frame(start = c(0, 0), end = c(Inf, 60))
  d_intervals[params_352_inf] <- rep(list(c(TRUE, FALSE)), length(params_352_inf))
  d_intervals[params_352_int] <- rep(list(c(FALSE, TRUE)), length(params_352_int))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time),
      PKNCAdose(d_dose_352, dose~time, route = "intravascular"),
      intervals = d_intervals
    )
  as.data.frame(suppressWarnings(pk.nca(o_data)))
}

test_that("IV AUC is calculated without a time 0 concentration (#352)", {
  r <- nca_352(d_iv_352)
  value <- stats::setNames(r$PPORRES, r$PPTESTCD)
  # c0 back-extrapolates to 5.656854, so the AUC starts at time 0 even though
  # the first measurement is at time 5.
  expect_equal(unname(value["c0"]), 5.656854, tolerance = 1e-6)
  expect_equal(unname(value["aucivlast"]), 95.06123, tolerance = 1e-6)
  expect_equal(unname(value["aucivall"]), 95.06123, tolerance = 1e-6)
  expect_equal(unname(value["aucivint.last"]), 95.06123, tolerance = 1e-6)
  expect_equal(unname(value["aucivint.all"]), 95.06123, tolerance = 1e-6)
  expect_equal(unname(value["aucivinf.obs"]), 109.02992, tolerance = 1e-6)
  expect_equal(unname(value["aucivinf.pred"]), 108.45559, tolerance = 1e-6)
  expect_equal(unname(value["aumcivlast"]), 1685.66716, tolerance = 1e-6)
  expect_equal(unname(value["aumcivall"]), 1685.66716, tolerance = 1e-6)
  expect_equal(unname(value["aumcivint.last"]), 1685.66716, tolerance = 1e-6)
  expect_equal(unname(value["aumcivint.all"]), 1685.66716, tolerance = 1e-6)
  expect_equal(unname(value["aumcivinf.obs"]), 2957.39875, tolerance = 1e-6)
  expect_equal(unname(value["aumcivinf.pred"]), 2905.11073, tolerance = 1e-6)

  # Requesting aucivint.inf.* with end = Inf errors and points to aucivinf.*
  err <-
    expect_error(
      PKNCAdata(
        PKNCAconc(d_iv_352, conc~time),
        PKNCAdose(d_dose_352, dose~time, route = "intravascular"),
        intervals = data.frame(start = 0, end = Inf, aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE)
      ),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aucivint.inf.obs: use aucivinf.obs instead",
      "  aucivint.inf.pred: use aucivinf.pred instead",
      sep = "\n"
    )
  )
})

test_that("aucivint.inf.* need no extrapolation for an interval ending before Tlast", {
  d_intervals <-
    data.frame(
      start = 0, end = 30,
      aucivint.last = TRUE, aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_iv_352, conc~time),
      PKNCAdose(d_dose_352, dose~time, route = "intravascular"),
      intervals = d_intervals
    )
  # Only 15 and 30 follow Tmax within the interval, so lambda.z (which the
  # inf variants depend on) is not estimable; it is not needed before Tlast
  expect_warning(
    r <- as.data.frame(pk.nca(o_data)),
    regexp = "Too few points for half-life calculation"
  )
  value <- stats::setNames(r$PPORRES, r$PPTESTCD)
  expect_true(is.finite(value[["aucivint.last"]]))
  expect_equal(value[["aucivint.inf.obs"]], value[["aucivint.last"]])
  expect_equal(value[["aucivint.inf.pred"]], value[["aucivint.last"]])
})

test_that("the percent back-extrapolated is NA without a time 0 concentration (#352)", {
  r <- nca_352(d_iv_352)
  value <- stats::setNames(r$PPORRES, r$PPTESTCD)
  exclude <- stats::setNames(r$exclude, r$PPTESTCD)
  pbext <- grep("^aucivpbext", params_352, value = TRUE)
  # Without a measured concentration at time 0, no AUC describes the observed
  # part of the IV AUC, so the percent back-extrapolated is not calculable.
  expect_true(all(is.na(value[pbext])))
  expect_true(
    all(grepl(
      auciv_pbext_no_t0_reason,
      exclude[pbext],
      fixed = TRUE
    ))
  )
  # AUClast, AUCall, AUCinf,obs, and AUCinf,pred also carry the reason they
  # could not be calculated; the aucint family calculates and does not.
  expect_equal(
    unname(exclude[c("aucivpbext.last", "aucivpbext.all", "aucivpbext.inf.obs", "aucivpbext.inf.pred")]),
    rep(
      paste(
        "Requesting an AUC range starting (0) before the first measurement (5) is not allowed",
        auciv_pbext_no_t0_reason,
        sep = "; "
      ),
      4
    )
  )
  expect_equal(
    unname(exclude[c("aucivpbext.int.last", "aucivpbext.int.all")]),
    rep(auciv_pbext_no_t0_reason, 2)
  )
  # The AUCs that c0 makes calculable are not excluded.
  expect_true(all(is.na(exclude[setdiff(params_352, pbext)])))
})

test_that("a measured zero at time 0 gives the same IV parameters (#352)", {
  no_t0 <- nca_352(d_iv_352)
  with_t0 <- nca_352(d_iv_352_t0)
  ivparams <- setdiff(params_352, grep("^aucivpbext", params_352, value = TRUE))
  expect_equal(
    stats::setNames(no_t0$PPORRES, no_t0$PPTESTCD)[ivparams],
    stats::setNames(with_t0$PPORRES, with_t0$PPTESTCD)[ivparams]
  )
  # The percent back-extrapolated is calculable only when the AUC without
  # back-extrapolation is.
  with_t0_value <- stats::setNames(with_t0$PPORRES, with_t0$PPTESTCD)
  expect_equal(unname(with_t0_value["aucivpbext.last"]), 14.62568, tolerance = 1e-6)
  expect_equal(unname(with_t0_value["aucivpbext.all"]), 14.62568, tolerance = 1e-6)
  expect_equal(unname(with_t0_value["aucivpbext.int.last"]), 14.62568, tolerance = 1e-6)
  expect_equal(unname(with_t0_value["aucivpbext.int.all"]), 14.62568, tolerance = 1e-6)
  expect_equal(unname(with_t0_value["aucivpbext.inf.obs"]), 12.75187, tolerance = 1e-6)
  expect_equal(unname(with_t0_value["aucivpbext.inf.pred"]), 12.81940, tolerance = 1e-6)
})

test_that("pk.calc.auxciv calculates the AUXC from c0 when auxc is NA", {
  conc <- c(4, 2, 1, 0.45)
  time <- c(5, 15, 30, 60)
  c0 <- 5.656854
  # Identical to calculating on the profile with c0 measured at time 0
  expect_equal(
    pk.calc.auciv(conc = conc, time = time, c0 = c0, auc = NA_real_, auc.type = "AUClast"),
    structure(
      pk.calc.auc.last(conc = c(c0, conc), time = c(0, time)),
      exclude = "DO NOT EXCLUDE"
    ),
    ignore_attr = "method"
  )
  expect_equal(
    pk.calc.aumciv(conc = conc, time = time, c0 = c0, aumc = NA_real_, auc.type = "AUClast"),
    structure(
      pk.calc.aumc.last(conc = c(c0, conc), time = c(0, time)),
      exclude = "DO NOT EXCLUDE"
    ),
    ignore_attr = "method"
  )
  lambda.z <- 0.03221489
  expect_equal(
    pk.calc.auciv(
      conc = conc, time = time, c0 = c0, auc = NA_real_,
      auc.type = "AUCinf", lambda.z = lambda.z, clast = 0.45
    ),
    structure(
      pk.calc.auc.inf.obs(
        conc = c(c0, conc), time = c(0, time),
        clast.obs = 0.45, lambda.z = lambda.z
      ),
      exclude = "DO NOT EXCLUDE"
    ),
    ignore_attr = "method"
  )
})

test_that("pk.calc.auxciv replaces the conc.origin segment when auxc is calculated", {
  conc <- c(4, 2, 1, 0.45)
  time <- c(5, 15, 30, 60)
  c0 <- 5.656854
  # aucint.last extrapolates back to time 0 with conc.origin = 0
  auc_origin0 <- pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf, time.dose = NULL)
  expect_equal(
    pk.calc.auciv(conc = conc, time = time, c0 = c0, auc = auc_origin0),
    pk.calc.auc.last(conc = c(c0, conc), time = c(0, time)),
    ignore_attr = TRUE
  )
})

test_that("pk.calc.auxciv reports why it could not calculate", {
  expect_warning(
    expect_warning(
      expect_equal(
        pk.calc.auciv(conc = numeric(), time = numeric(), c0 = 1, auc = 1),
        structure(NA_real_, exclude = "No data for AUC calculation")
      ),
      regexp = "No concentration data given"
    ),
    regexp = "No time data given"
  )
  expect_equal(
    pk.calc.auciv(conc = c(4, 2), time = c(5, 15), c0 = NA, auc = 1, auc.type = "AUClast"),
    structure(NA_real_, exclude = "c0 is not calculated")
  )
})


test_that("pk.calc.auciv_pbext requires a measured concentration at time 0", {
  expect_equal(
    pk.calc.auciv_pbext(conc = c(4, 2), time = c(5, 15), auc = 81, auciv = 95),
    structure(NA_real_, exclude = auciv_pbext_no_t0_reason)
  )
  # An NA at time 0 is not a measurement
  expect_equal(
    pk.calc.auciv_pbext(conc = c(NA, 4, 2), time = c(0, 5, 15), auc = 81, auciv = 95),
    structure(NA_real_, exclude = auciv_pbext_no_t0_reason)
  )
  # A BLQ (zero) at time 0 is a measurement
  expect_equal(
    pk.calc.auciv_pbext(conc = c(0, 4, 2), time = c(0, 5, 15), auc = 81, auciv = 95),
    100 * (1 - 81/95)
  )
})

# ============================================================================
# Sparse IV bolus AUC and AUMC
# ============================================================================
# Serial sacrifice after an IV bolus, without a sample at time 0
d_sparse_iv <-
  data.frame(
    time = rep(c(0.25, 0.5, 1, 2, 4, 8, 24), each = 4),
    conc =
      c(9.1, 10.4, 8.7, 9.9,  8.8, 9.5, 8.1, 9.2,  8.2, 7.6, 8.9, 7.9,
        6.4, 7.1, 6.0, 6.9,  4.6, 4.1, 5.0, 4.3,  2.1, 1.8, 2.3, 1.9,
        0.10, 0.08, 0.12, 0.09)
  )
d_sparse_iv$subject <- seq_len(nrow(d_sparse_iv))

# The sparse IV AUC (or AUMC) as a function of the time-point means:  C0 from
# the log-linear back-extrapolation of the first two means, the linear
# trapezoidal rule from time 0, and, with half-life points `idx_hl`, the
# extrapolation with lambda.z refit to their log means
sparse_iv_from_means <- function(means, times, idx_hl, moment) {
  c0 <- means[1]*(means[1]/means[2])^(times[1]/(times[2] - times[1]))
  all_times <- c(0, times)
  values <- c(c0, means)
  if (moment) {
    values <- all_times*values
  }
  ret <- sum(diff(all_times)*(values[-1] + values[-length(values)])/2)
  if (length(idx_hl) > 0) {
    lambda_z <- -unname(stats::coef(stats::lm(log(means[idx_hl]) ~ times[idx_hl]))[2])
    tlast <- times[length(times)]
    clast <- means[length(means)]
    ret <- ret + if (moment) tlast*clast/lambda_z + clast/lambda_z^2 else clast/lambda_z
  }
  ret
}

# The serial-sacrifice standard error from the numeric gradient of
# sparse_iv_from_means()
sparse_iv_numeric_se <- function(d, idx_hl, moment) {
  means <- unname(tapply(d$conc, d$time, mean))
  times <- sort(unique(d$time))
  gradient <- numeric(length(means))
  for (j in seq_along(means)) {
    h <- 1e-6*means[j]
    up <- down <- means
    up[j] <- up[j] + h
    down[j] <- down[j] - h
    gradient[j] <-
      (sparse_iv_from_means(up, times, idx_hl, moment) - sparse_iv_from_means(down, times, idx_hl, moment))/(2*h)
  }
  s2 <- unname(tapply(d$conc, d$time, stats::var))
  n <- unname(tapply(d$conc, d$time, length))
  sqrt(sum(gradient^2*s2/n))
}

test_that("sparse IV bolus AUClast back-extrapolates C0 with its uncertainty", {
  result <- pk.calc.aucivlast_sparse(conc = d_sparse_iv$conc, time = d_sparse_iv$time, subject = d_sparse_iv$subject)
  means <- unname(tapply(d_sparse_iv$conc, d_sparse_iv$time, mean))
  times <- sort(unique(d_sparse_iv$time))
  expect_equal(names(result), c("aucivlast", "aucivlast_se", "aucivlast_df"))
  expect_equal(result$aucivlast, sparse_iv_from_means(means, times, integer(), FALSE))
  expect_equal(result$aucivlast_se, sparse_iv_numeric_se(d_sparse_iv, integer(), FALSE), tolerance = 1e-6)
  expect_false(is.na(result$aucivlast_df))
  expect_equal(attr(result, "method")[3], "Sparse C0: logslope on the mean profile")
  # C0 is the c0 parameter of the mean profile
  expect_equal(
    result$aucivlast - sum(diff(times)*(means[-1] + means[-length(means)])/2),
    times[1]*(pk.calc.c0(conc = means, time = times) + means[1])/2
  )
})

test_that("sparse IV bolus AUCinf,obs adds the uncertainty of C0 and lambda.z", {
  means <- unname(tapply(d_sparse_iv$conc, d_sparse_iv$time, mean))
  times <- sort(unique(d_sparse_iv$time))
  hl <- pk.calc.half.life(conc = means, time = times)
  idx_hl <- which(times >= hl$lambda.z.time.first & times <= hl$lambda.z.time.last)
  args <-
    list(
      conc = d_sparse_iv$conc, time = d_sparse_iv$time, subject = d_sparse_iv$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points
    )
  auc <- do.call(pk.calc.aucivinf.obs_sparse, args)
  aumc <- do.call(pk.calc.aumcivinf.obs_sparse, args)
  expect_equal(auc$aucivinf.obs, sparse_iv_from_means(means, times, idx_hl, FALSE))
  expect_equal(auc$aucivinf.obs_se, sparse_iv_numeric_se(d_sparse_iv, idx_hl, FALSE), tolerance = 1e-6)
  expect_equal(aumc$aumcivinf.obs, sparse_iv_from_means(means, times, idx_hl, TRUE))
  expect_equal(aumc$aumcivinf.obs_se, sparse_iv_numeric_se(d_sparse_iv, idx_hl, TRUE), tolerance = 1e-6)
  expect_equal(
    attr(auc, "method")[3:4],
    c("Sparse C0: logslope on the mean profile", "Sparse SE: delta method for lambda.z")
  )
})

test_that("C0 does not change the sparse IV bolus AUMC", {
  # The AUMC from time 0 to the first sample is t1^2 ybar_1/2 with the linear
  # trapezoidal rule, so it equals the sparse AUMC with any known
  # concentration at time 0
  result <- pk.calc.aumcivlast_sparse(conc = d_sparse_iv$conc, time = d_sparse_iv$time, subject = d_sparse_iv$subject)
  known_zero <-
    pk.calc.aumclast_sparse(
      conc = c(0, d_sparse_iv$conc), time = c(0, d_sparse_iv$time), subject = c(NA, d_sparse_iv$subject)
    )
  expect_equal(result$aumcivlast, known_zero$aumclast)
  expect_equal(result$aumcivlast_se, known_zero$aumclast_se)
  expect_equal(result$aumcivlast_df, known_zero$aumclast_df)
})

test_that("sparse IV bolus C0 falls back to C1 when the first means rise", {
  d_rise <- d_sparse_iv
  # The second mean is above the first, so logslope does not apply
  d_rise$conc[d_rise$time == 0.5] <- d_rise$conc[d_rise$time == 0.5] + 2
  result <- pk.calc.aucivlast_sparse(conc = d_rise$conc, time = d_rise$time, subject = d_rise$subject)
  means <- unname(tapply(d_rise$conc, d_rise$time, mean))
  times <- sort(unique(d_rise$time))
  w <- c(0, diff(times)/2) + c(diff(times)/2, 0)
  # C0 = ybar_1, so the first mean also carries the weight of the trapezoid
  # from time 0:  t1/2 as its own end and t1/2 through C0
  g <- w
  g[1] <- g[1] + times[1]
  s2 <- unname(tapply(d_rise$conc, d_rise$time, stats::var))
  expect_equal(result$aucivlast, sum(w*means) + times[1]*means[1])
  expect_equal(result$aucivlast_se, sqrt(sum(g^2*s2/4)))
  expect_equal(attr(result, "method")[3], "Sparse C0: c1 on the mean profile")
})

test_that("a zero at time 0 does not become the sparse IV bolus C0", {
  # As for pk.calc.c0(), an imputed (or measured) zero at time 0 is not C0, so
  # the result is the same as without a time-0 concentration
  expected <- pk.calc.aucivlast_sparse(conc = d_sparse_iv$conc, time = d_sparse_iv$time, subject = d_sparse_iv$subject)
  imputed <-
    pk.calc.aucivlast_sparse(
      conc = c(0, d_sparse_iv$conc), time = c(0, d_sparse_iv$time), subject = c(NA, d_sparse_iv$subject)
    )
  measured <-
    pk.calc.aucivlast_sparse(
      conc = c(0, 0, d_sparse_iv$conc), time = c(0, 0, d_sparse_iv$time), subject = c(101, 102, d_sparse_iv$subject)
    )
  expect_equal(imputed, expected)
  expect_equal(measured, expected)
  # Through pk.nca() with the start_conc0 imputation
  d_intervals <- data.frame(start = 0, end = Inf, aucivlast = TRUE)
  d_dose <- data.frame(time = 0, dose = 100)
  res <-
    as.data.frame(suppressMessages(suppressWarnings(pk.nca(PKNCAdata(
      PKNCAconc(d_sparse_iv, conc ~ time | subject, sparse = TRUE),
      PKNCAdose(d_dose, dose ~ time, route = "intravascular"),
      intervals = d_intervals, impute = "start_conc0"
    )))))
  expect_equal(res$PPORRES[res$PPTESTCD == "aucivlast"], expected$aucivlast)
  expect_equal(res$PPORRES[res$PPTESTCD == "aucivlast_se"], expected$aucivlast_se)
})

test_that("a trough at time 0 below the next mean does not become the sparse IV bolus C0", {
  # As for pk.calc.c0(), a mean at time 0 at or below the next one is the
  # trough before the dose, so C0 is back-extrapolated as without it
  expected <- pk.calc.aucivlast_sparse(conc = d_sparse_iv$conc, time = d_sparse_iv$time, subject = d_sparse_iv$subject)
  d_trough <- rbind(data.frame(time = 0, conc = c(2.1, 1.9, 2.2, 1.8), subject = 101:104), d_sparse_iv)
  result <- pk.calc.aucivlast_sparse(conc = d_trough$conc, time = d_trough$time, subject = d_trough$subject)
  expect_equal(result, expected)
})

test_that("a sparse IV bolus with a measured time 0 uses it", {
  d_zero <- rbind(data.frame(time = 0, conc = c(12.1, 11.4, 12.8, 11.9), subject = 101:104), d_sparse_iv)
  result <- pk.calc.aucivlast_sparse(conc = d_zero$conc, time = d_zero$time, subject = d_zero$subject)
  auclast <- pk.calc.auclast_sparse(conc = d_zero$conc, time = d_zero$time, subject = d_zero$subject)
  expect_equal(unname(unlist(result)), unname(unlist(auclast)))
  expect_false(any(grepl("Sparse C0", attr(result, "method"), fixed = TRUE)))
})

test_that("every IV AUC and AUMC calculates for sparse IV bolus data", {
  all_cols <- get.interval.cols()
  # The back-extrapolated percentage needs a measured time 0 (tested above)
  iv_params <- grep("^au[mc]*civ", names(all_cols), value = TRUE)
  iv_params <- expect_registry_members(
    iv_params[!grepl("pbext|_(se|df)$", iv_params)],
    required = c("aucivlast", "aumcivlast")
  )
  d_intervals <- data.frame(start = 0, end = 24)
  d_intervals[iv_params] <- TRUE
  d_dose <- data.frame(time = 0, dose = 100)
  res_sparse <-
    as.data.frame(suppressMessages(suppressWarnings(pk.nca(PKNCAdata(
      PKNCAconc(d_sparse_iv, conc ~ time | subject, sparse = TRUE),
      PKNCAdose(d_dose, dose ~ time, route = "intravascular"),
      intervals = d_intervals, options = list(auc.method = "linear")
    )))))
  d_mean <- stats::aggregate(conc ~ time, d_sparse_iv, mean)
  d_mean$subject <- 1
  res_mean <-
    as.data.frame(suppressMessages(suppressWarnings(pk.nca(PKNCAdata(
      PKNCAconc(d_mean, conc ~ time | subject),
      PKNCAdose(cbind(d_dose, subject = 1), dose ~ time | subject, route = "intravascular"),
      intervals = d_intervals, options = list(auc.method = "linear")
    )))))
  for (current_param in iv_params) {
    value_sparse <- res_sparse$PPORRES[res_sparse$PPTESTCD == current_param]
    value_mean <- res_mean$PPORRES[res_mean$PPTESTCD == current_param]
    expect_false(is.na(value_sparse), info = current_param)
    # The sparse estimators use the linear trapezoidal rule on the mean profile
    expect_equal(value_sparse, value_mean, tolerance = 1e-6, info = current_param)
    # Parameters with a sparse estimator report its standard error
    if (!is.na(all_cols[[current_param]]$FUN_sparse %||% NA)) {
      expect_false(is.na(res_sparse$PPORRES[res_sparse$PPTESTCD == paste0(current_param, "_se")]), info = current_param)
      expect_false(is.na(res_sparse$PPORRES[res_sparse$PPTESTCD == paste0(current_param, "_df")]), info = current_param)
    }
  }
})

# ============================================================================
# IV interval AUCs and AUMCs after a later dose
# ============================================================================

# Two IV bolus doses (at 0 and 12) of a one-compartment drug with C0 = 10 per
# dose and k = 0.2, sampled after each dose and at the second dose (predose)
iv_md_k <- 0.2
iv_md_time <- c(0.5, 1, 2, 4, 8, 12, 12.5, 13, 14, 16, 20, 24)
iv_md_conc <-
  10*exp(-iv_md_k*iv_md_time) +
  ifelse(iv_md_time > 12, 10*exp(-iv_md_k*(iv_md_time - 12)), 0)
iv_md_true_conc <- function(t) {
  10*exp(-iv_md_k*t) + ifelse(t >= 12, 10*exp(-iv_md_k*(t - 12)), 0)
}
iv_md_true_moment <- function(t) t*iv_md_true_conc(t)

test_that("aucivint.* and aumcivint.* back-extrapolate C0 of the dose that starts the interval", {
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(conc = iv_md_conc, time = iv_md_time), conc~time),
      PKNCAdose(data.frame(dose = 100, time = c(0, 12)), dose~time, route = "intravascular"),
      intervals =
        data.frame(
          start = c(0, 12), end = c(12, 24),
          aucint.last = TRUE, aucivint.last = TRUE, aucivint.all = TRUE,
          aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE,
          aumcint.last = TRUE, aumcivint.last = TRUE, aumcivint.all = TRUE
        )
    )
  # interp.extrap.conc.dose() warns about the later dose; that is not what is
  # tested here
  r <- as.data.frame(suppressWarnings(pk.nca(o_data)))
  value_of <- function(param, start) r$PPORRES[r$PPTESTCD == param & r$start == start]
  # The samples are exact and the elimination is monoexponential, so the
  # log-down trapezoids give the true areas
  true_auc <- c(integrate(iv_md_true_conc, 0, 12)$value, integrate(iv_md_true_conc, 12, 24)$value)
  # The AUMC weights by the time since the start of the interval
  true_aumc <-
    c(
      integrate(iv_md_true_moment, 0, 12)$value,
      integrate(function(t) (t - 12)*iv_md_true_conc(t), 12, 24)$value
    )
  for (i in 1:2) {
    start <- c(0, 12)[i]
    for (param in c("aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred")) {
      expect_equal(value_of(param, start), true_auc[i], tolerance = 1e-6, info = paste(param, start))
    }
    for (param in c("aumcivint.last", "aumcivint.all")) {
      expect_equal(value_of(param, start), true_aumc[i], tolerance = 1e-6, info = paste(param, start))
    }
  }
  # Without the back-extrapolation, the second interval starts from the trough
  expect_equal(value_of("aucint.last", 12), 47.0928367, tolerance = 1e-6)
})

test_that("pk.calc.auciv.int needs an IV bolus at the start of the interval", {
  args <-
    list(
      conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
      time.dose = c(0, 12), duration.dose = c(0, 0)
    )
  expect_equal(
    do.call(pk.calc.auciv.int, c(args, list(route = c("intravascular", "extravascular")))),
    structure(
      NA_real_,
      exclude = "The first dose in the interval is not an IV dose",
      exclude_unused_args = "lambda.z"
    )
  )
  # An infusion starts from the concentration before it, integrating directly
  # without C0 back-extrapolation
  args_infusion <- args
  args_infusion$duration.dose <- c(0, 1)
  expect_equal(
    as.numeric(do.call(
      pk.calc.auciv.int, c(args_infusion, list(route = "intravascular"))
    )),
    as.numeric(pk.calc.aucint.last(
      conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
      time.dose = c(0, 12), route = "intravascular", duration.dose = c(0, 1)
    )),
    tolerance = 1e-12
  )
  # An IV dose without a duration is neither a known bolus nor a known infusion
  args_no_duration <- args
  args_no_duration$duration.dose <- c(0, NA)
  expect_equal(
    do.call(pk.calc.auciv.int, c(args_no_duration, list(route = "intravascular"))),
    structure(
      NA_real_,
      exclude = "dose duration is missing",
      exclude_unused_args = "lambda.z"
    )
  )
  # Without dose times, the bolus cannot be found
  expect_equal(
    do.call(pk.calc.auciv.int, c(modifyList(args, list(time.dose = NA_real_, duration.dose = 0)), list(route = "intravascular"))),
    structure(
      NA_real_,
      exclude = "dose time is missing",
      exclude_unused_args = "lambda.z"
    )
  )
  # No concentration after the dose within the interval
  expect_equal(
    pk.calc.auciv.int(
      conc = iv_md_conc[iv_md_time <= 12], time = iv_md_time[iv_md_time <= 12],
      start = 12, end = 24, time.dose = c(0, 12), route = "intravascular",
      duration.dose = 0
    ),
    structure(
      NA_real_,
      exclude = "No concentration after the IV bolus dose in the interval",
      exclude_unused_args = "lambda.z"
    )
  )
  res_bolus <- pk.calc.auciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = "intravascular", duration.dose = c(0, 0)
  )
  expect_equal(
    as.numeric(res_bolus),
    integrate(iv_md_true_conc, 12, 24)$value,
    tolerance = 1e-6
  )
})

test_that("aucivint replaces the segment the AUCint integrates when the first sample after the dose is BLQ", {
  conc_blq <- iv_md_conc
  conc_blq[iv_md_time == 12.5] <- 0
  args <-
    list(
      conc = conc_blq, time = iv_md_time, start = 12, end = 24,
      time.dose = c(0, 12), route = "intravascular", duration.dose = 0
    )
  auc <- do.call(pk.calc.aucint.last, args)
  # The AUCint drops the BLQ sample in the middle of the profile, so its first
  # segment after the dose ends at 13; C0 is back-extrapolated from 13 and 14
  conc_13 <- conc_blq[iv_md_time == 13]
  conc_14 <- conc_blq[iv_md_time == 14]
  c0 <- conc_13*(conc_13/conc_14)
  expected <-
    auc -
    do.call(pk.calc.aucint.last, modifyList(args, list(end = 13))) +
    pk.calc.auc.last(conc = c(c0, conc_13), time = c(0, 1))
  expect_equal(
    as.numeric(do.call(pk.calc.auciv.int, args)),
    as.numeric(expected)
  )
  expect_gt(as.numeric(expected), as.numeric(auc))
})

test_that("aucivint for an interval starting at an IV infusion is the AUCint", {
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(conc = iv_md_conc, time = iv_md_time), conc~time),
      PKNCAdose(
        data.frame(dose = 100, time = c(0, 12), duration = 0.5),
        dose~time, route = "intravascular", duration = "duration"
      ),
      intervals =
        data.frame(
          start = c(0, 12), end = c(12, 24),
          aucint.last = TRUE, aumcint.last = TRUE, aucivint.last = TRUE, aumcivint.last = TRUE,
          mrt.ivint.last = TRUE, vss.ivint.last = TRUE, kel.ivint.last = TRUE
        )
    )
  r <- as.data.frame(suppressWarnings(pk.nca(o_data)))
  value_of <- function(param, start) r$PPORRES[r$PPTESTCD == param & r$start == start]
  for (start in c(0, 12)) {
    expect_equal(value_of("aucivint.last", start), value_of("aucint.last", start))
    expect_equal(value_of("aumcivint.last", start), value_of("aumcint.last", start))
  }
  # The infusion-capable parameters calculated from them, from the second
  # interval's own samples with time measured from its start (the 0.5 hour
  # infusion shortens the MRT by half its duration)
  mask_second <- iv_md_time >= 12
  auc_second <- as.numeric(pk.calc.auc.last(conc = iv_md_conc[mask_second], time = iv_md_time[mask_second] - 12))
  aumc_second <- as.numeric(pk.calc.aumc.last(conc = iv_md_conc[mask_second], time = iv_md_time[mask_second] - 12))
  mrt_second <- aumc_second/auc_second - 0.5/2
  expect_equal(value_of("mrt.ivint.last", 12), mrt_second)
  expect_equal(value_of("mrt.ivint.last", 12), 3.753407, tolerance = 1e-6)
  expect_equal(value_of("vss.ivint.last", 12), mrt_second*100/auc_second)
  expect_equal(value_of("kel.ivint.last", 12), 1/mrt_second)
})

test_that("the IV AUC corrections refuse a c0 or AUXC that they cannot use, naming the argument", {
  conc <- c(10, 6, 4, 2, 1)
  time <- c(0, 1, 2, 4, 8)
  expect_error(
    pk.calc.auciv(conc = conc, time = time, c0 = numeric(0), auc = 20),
    class = "pknca_error_c0_invalid",
    regexp = "Assertion on 'c0' failed: Must be one number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auciv(conc = conc, time = time, c0 = 12, auc = "20"),
    class = "pknca_error_auxc_invalid",
    regexp = "Assertion on 'auc' failed: Must be a number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.aumciv(conc = conc, time = time, c0 = 12, aumc = list(20)),
    class = "pknca_error_auxc_invalid",
    regexp = "Assertion on 'aumc' failed",
    fixed = TRUE
  )
  # What gave a value still gives it:  no data is NA whatever c0 is, and a
  # vector AUC is used as before
  expect_true(is.na(pk.calc.auciv(numeric(0), numeric(0), c0 = c(1, 2), auc = 3, check = FALSE)))
  expect_equal(
    as.numeric(pk.calc.auciv(conc = conc, time = time, c0 = 12, auc = c(20, 30))),
    as.numeric(pk.calc.auciv(conc = conc, time = time, c0 = 12, auc = 20)) + c(0, 10)
  )
  expect_equal(
    as.numeric(pk.calc.auciv(conc = conc, time = time, c0 = TRUE, auc = 20)),
    as.numeric(pk.calc.auciv(conc = conc, time = time, c0 = 1, auc = 20))
  )
})

test_that("aucivint.inf.* replace the segment that aucint.inf.* integrated, so they equal aucivint.last at a sample", {
  # IV bolus doses at 0 and 24 hours; the interval ends at the 48-hour sample,
  # so nothing is extrapolated after it, but aucint.inf.* estimate the start
  # concentration with the half-life of the profile before the dose
  t <- c(0, 1, 2, 4, 8, 12, 23.95, 25, 26, 28, 32, 36, 47.9, 48)
  d_conc <- data.frame(id = 1, time = t, conc = 10 * (exp(-0.1 * t) - exp(-t)) + 0.5)
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  pairs <-
    c(
      aucivint.inf.obs = "aucivint.last", aucivint.inf.pred = "aucivint.last",
      aumcivint.inf.obs = "aumcivint.last", aumcivint.inf.pred = "aumcivint.last",
      cl.ivint.inf.obs = "cl.ivint.last", cl.ivint.inf.pred = "cl.ivint.last",
      kel.ivint.inf.obs = "kel.ivint.last", mrt.ivint.inf.obs = "mrt.ivint.last",
      vss.ivint.inf.obs = "vss.ivint.last", vz.ivint.inf.obs = "vz.ivint.last",
      cav.ivint.inf.obs = "cav.ivint.last", thalf.eff.ivint.inf.obs = "thalf.eff.ivint.last"
    )
  intervals <- data.frame(start = 24, end = 48, aucint.last = TRUE, aucint.inf.obs = TRUE)
  for (p in c(names(pairs), unname(pairs))) {
    intervals[[p]] <- TRUE
  }
  res <-
    suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
      intervals = intervals
    ))))
  values <- stats::setNames(res$PPORRES, res$PPTESTCD)
  # The AUCint forms differ at the start:  0 for last, the half-life
  # estimate for inf
  expect_equal(values[["aucint.last"]], 19.7382402957, tolerance = 1e-9)
  expect_equal(values[["aucint.inf.obs"]], 20.4427828950, tolerance = 1e-9)
  for (p in names(pairs)) {
    expect_equal(values[[p]], values[[pairs[[p]]]], tolerance = 1e-12, info = p)
  }
  expect_equal(values[["aucivint.inf.obs"]], 20.4397556508, tolerance = 1e-9)
  expect_equal(values[["cl.ivint.inf.obs"]], 4.8924263924, tolerance = 1e-9)
  expect_equal(values[["mrt.ivint.inf.obs"]], 10.2673293571, tolerance = 1e-9)
  expect_equal(values[["vss.ivint.inf.obs"]], 50.2321531261, tolerance = 1e-9)
})

# pk.nca() results by parameter for one IV interval, with the exclusion reasons
auciv_inf_results <- function(d_conc, d_dose, intervals, route = "intravascular", duration = 0) {
  d_dose$dur <- duration
  res <-
    suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(d_dose, dose ~ time | id, route = route, duration = "dur"),
      intervals = intervals
    ))))
  list(value = stats::setNames(res$PPORRES, res$PPTESTCD), exclude = stats::setNames(res$exclude, res$PPTESTCD))
}

test_that("aucivint.inf.* give each reason for exclusion once, and none for the half-life it does not use", {
  # Too few points for a half-life, and an interval that ends at the last
  # sample, so aucint.inf.obs does not need one
  d_conc <- data.frame(id = 1, time = c(0, 1, 2), conc = c(0, 5, 3))
  d_dose <- data.frame(id = 1, time = 0, dose = 10)
  intervals <-
    data.frame(
      start = 0, end = 2, lambda.z = TRUE, aucint.inf.obs = TRUE, aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE,
      cl.ivint.inf.obs = TRUE, vz.ivint.inf.obs = TRUE, vz.ivint.inf.pred = TRUE
    )
  # Extravascular:  NA for the interval's own reason, which the half-life does
  # not change; what is calculated from it adds the half-life's reason once
  res_ev <- auciv_inf_results(d_conc, d_dose, intervals, route = "extravascular")
  reason_halflife <- res_ev$exclude[["lambda.z"]]
  expect_match(reason_halflife, "^Too few points for half-life calculation")
  for (param in c("aucivint.inf.obs", "aucivint.inf.pred")) {
    expect_true(is.na(res_ev$value[[param]]), info = param)
    expect_equal(
      res_ev$exclude[[param]],
      "The first dose in the interval is not an IV dose",
      info = param
    )
  }
  for (param in c("vz.ivint.inf.obs", "vz.ivint.inf.pred")) {
    expect_equal(
      res_ev$exclude[[param]],
      paste("The first dose in the interval is not an IV dose", reason_halflife, sep = "; "),
      info = param
    )
  }
  # An infusion:  the AUCint unchanged, which does not use the half-life, and
  # not excluded for it
  res_inf <- auciv_inf_results(d_conc, d_dose, intervals, duration = 1)
  expect_equal(res_inf$value[["aucivint.inf.obs"]], res_inf$value[["aucint.inf.obs"]])
  expect_true(is.na(res_inf$exclude[["aucivint.inf.obs"]]))
  expect_true(is.na(res_inf$exclude[["cl.ivint.inf.obs"]]))
})

test_that("aucivint.inf.* report how the AUCint they start from handled the region after Tlast", {
  # A bolus with nothing measured at the dose, the half-life usable or every
  # point excluded from it, and an interval ending at the last sample or 24
  # after it
  t <- c(0.5, 1, 2, 4, 8, 12, 24)
  params_inf <- c("aucivint.inf.obs", "aucivint.inf.pred", "aumcivint.inf.obs", "aumcivint.inf.pred")
  params <- c("aucivint.last", "aumcivint.last", "aucint.inf.obs", params_inf)
  # One dose, interval from 0; and doses at 0 and 24, interval from 24, with
  # the trough at 24 not measured, so it is estimated from the first profile
  d_conc_single <- data.frame(id = 1, time = t, conc = 10 * exp(-0.15 * t))
  t_multiple <- c(t, 24 + t)
  d_conc_multiple <-
    data.frame(
      id = 1, time = t_multiple,
      conc = 10 * exp(-0.15 * t_multiple) + ifelse(t_multiple > 24, 10 * exp(-0.15 * (t_multiple - 24)), 0)
    )
  d_conc_multiple <- d_conc_multiple[d_conc_multiple$time != 24, ]
  cases <-
    list(
      single = list(conc = d_conc_single, dose_time = 0, start = 0),
      multiple = list(conc = d_conc_multiple, dose_time = c(0, 24), start = 24)
    )
  nca_case <- function(current, end, excl) {
    current$conc$excl <- excl
    intervals <- data.frame(start = current$start, end = current$start + end)
    for (param in params) {
      intervals[[param]] <- TRUE
    }
    res <-
      suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
        PKNCAconc(current$conc, conc ~ time | id, exclude_half.life = "excl"),
        PKNCAdose(data.frame(id = 1, time = current$dose_time, dose = 100), dose ~ time | id, route = "intravascular"),
        intervals = intervals
      ))))
    list(
      value = stats::setNames(res$PPORRES, res$PPTESTCD),
      method = stats::setNames(res$PPANMETH, res$PPTESTCD),
      exclude = stats::setNames(res$exclude, res$PPTESTCD)
    )
  }
  for (case in names(cases)) {
    # The half-life enters:  the tail is extrapolated with it
    with_hl <- nca_case(cases[[case]], end = 48, excl = FALSE)
    # The half-life is needed and not estimable:  the tail is AUCall, which is
    # AUClast with nothing measured after Tlast
    fallback <- nca_case(cases[[case]], end = 48, excl = TRUE)
    # The half-life is not needed:  the interval ends at the last sample
    not_needed <- nca_case(cases[[case]], end = 24, excl = TRUE)
    for (param in params_inf) {
      info <- paste(case, param)
      last_param <- if (startsWith(param, "aumc")) "aumcivint.last" else "aucivint.last"
      expect_gt(with_hl$value[[param]], with_hl$value[[last_param]])
      expect_match(with_hl$method[[param]], "Extrapolation: half-life", fixed = TRUE, info = info)
      expect_equal(with_hl$exclude[[param]], NA_character_, info = info)
      expect_equal(fallback$value[[param]], fallback$value[[last_param]], info = info)
      expect_match(
        fallback$method[[param]], "Extrapolation: AUCall (half-life not estimable)",
        fixed = TRUE, info = info
      )
      expect_equal(fallback$exclude[[param]], NA_character_, info = info)
      expect_equal(not_needed$value[[param]], not_needed$value[[last_param]], info = info)
      expect_match(not_needed$method[[param]], "Extrapolation: none", fixed = TRUE, info = info)
      expect_equal(not_needed$exclude[[param]], NA_character_, info = info)
    }
    # The method is the one of the AUCint the IV form starts from
    expect_equal(fallback$method[["aucivint.inf.obs"]], fallback$method[["aucint.inf.obs"]], info = case)
  }
  # The values, from the probe of each case
  expect_equal(
    nca_case(cases$single, end = 48, excl = TRUE)$value[["aucivint.inf.obs"]],
    64.84509, tolerance = 1e-6
  )
  expect_equal(
    nca_case(cases$multiple, end = 48, excl = TRUE)$value[["aucivint.inf.obs"]],
    66.61689, tolerance = 1e-6
  )
})

test_that("aucivint.inf.* say the half-life only when it enters their value", {
  # Doses at 0 and 24 with the trough at 24 not measured:  aucint.inf.obs
  # estimates its start with the half-life, and the IV form replaces that start
  # with C0, so over an interval ending at the last sample the half-life does
  # not enter the IV form's value
  t <- c(0.5, 1, 2, 4, 8, 12, 23.9, 24.5, 25, 26, 28, 32, 36, 48)
  conc <- 10 * exp(-0.15 * t) + ifelse(t > 24, 10 * exp(-0.15 * (t - 24)), 0)
  params <- c("aucint.inf.obs", "aucivint.last", "aucivint.inf.obs", "aumcivint.last", "aumcivint.inf.obs")
  intervals <- data.frame(start = 24, end = 48)
  for (param in params) {
    intervals[[param]] <- TRUE
  }
  res <-
    pk.nca(PKNCAdata(
      PKNCAconc(data.frame(id = 1, time = t, conc = conc), conc ~ time | id),
      PKNCAdose(data.frame(id = 1, time = c(0, 24), dose = 100), dose ~ time | id, route = "intravascular"),
      intervals = intervals
    ))
  d_res <- as.data.frame(exclude(res, FUN = exclude_nca_span.ratio(1000)))
  value <- stats::setNames(d_res$PPORRES, d_res$PPTESTCD)
  method <- stats::setNames(d_res$PPANMETH, d_res$PPTESTCD)
  excl <- stats::setNames(d_res$exclude, d_res$PPTESTCD)
  expect_match(method[["aucint.inf.obs"]], "Extrapolation: half-life", fixed = TRUE)
  expect_equal(excl[["half.life"]], "span.ratio < 1000")
  expect_equal(excl[["aucint.inf.obs"]], NA_character_)
  expect_equal(value[["aucivint.inf.obs"]], value[["aucivint.last"]])
  expect_equal(value[["aucivint.inf.obs"]], 66.61689, tolerance = 1e-6)
  expect_equal(value[["aumcivint.inf.obs"]], value[["aumcivint.last"]])
  for (param in c("aucivint.inf.obs", "aumcivint.inf.obs")) {
    expect_match(method[[param]], "Extrapolation: none", fixed = TRUE, info = param)
    expect_equal(excl[[param]], NA_character_, info = param)
  }
})

test_that("half-life QC exclusions never exclude aucivint.inf.* or parameters derived only from them", {
  # A bolus with a usable half-life, over an interval ending at the last sample
  # (no extrapolation) and one ending after it (the half-life extrapolates)
  t <- c(0.5, 1, 2, 4, 8, 12, 24)
  intervals <-
    data.frame(
      start = 0, end = c(24, 48),
      aucint.inf.obs = TRUE, aucivint.inf.obs = TRUE,
      aumcivint.inf.obs = TRUE, cl.ivint.inf.obs = TRUE,
      cav.ivint.inf.obs = TRUE, mrt.ivint.inf.obs = TRUE,
      vss.ivint.inf.obs = TRUE, vz.ivint.inf.obs = TRUE
    )
  res <-
    pk.nca(PKNCAdata(
      PKNCAconc(data.frame(id = 1, time = t, conc = 10 * exp(-0.15 * t)), conc ~ time | id),
      PKNCAdose(data.frame(id = 1, time = 0, dose = 100), dose ~ time | id, route = "intravascular"),
      intervals = intervals
    ))
  # A span ratio no half-life meets
  d_excl <- as.data.frame(exclude(res, FUN = exclude_nca_span.ratio(1000)))
  for (param in c("half.life", "vz.ivint.inf.obs")) {
    excl <- d_excl$exclude[d_excl$PPTESTCD %in% param]
    names(excl) <- d_excl$end[d_excl$PPTESTCD %in% param]
    expect_equal(excl[["24"]], "span.ratio < 1000", info = param)
    expect_equal(excl[["48"]], "span.ratio < 1000", info = param)
  }
  for (param in c(
    "aucint.inf.obs", "aucivint.inf.obs", "aumcivint.inf.obs",
    "cl.ivint.inf.obs", "cav.ivint.inf.obs", "mrt.ivint.inf.obs", "vss.ivint.inf.obs"
  )) {
    excl <- d_excl$exclude[d_excl$PPTESTCD %in% param]
    names(excl) <- d_excl$end[d_excl$PPTESTCD %in% param]
    expect_true(is.na(excl[["24"]]), info = param)
    expect_true(is.na(excl[["48"]]), info = param)
  }
})

test_that("aucivint.inf.* extrapolate the tail as aucint.inf.* do, and without a half-life equal the last form at a sample", {
  # A bolus with nothing measured at the dose:  C0 is back-extrapolated
  t <- c(0.5, 1, 2, 4, 8, 12, 24)
  d_conc <- data.frame(id = 1, time = t, conc = 10 * exp(-0.15 * t))
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  intervals_tail <-
    data.frame(start = 0, end = 48, aucint.last = TRUE, aucint.inf.obs = TRUE, aucivint.last = TRUE, aucivint.inf.obs = TRUE)
  res_tail <- auciv_inf_results(d_conc, d_dose, intervals_tail)
  # The same tail beyond the last sample
  expect_equal(
    res_tail$value[["aucivint.inf.obs"]] - res_tail$value[["aucivint.last"]],
    res_tail$value[["aucint.inf.obs"]] - res_tail$value[["aucint.last"]],
    tolerance = 1e-10
  )
  expect_gt(res_tail$value[["aucivint.inf.obs"]], res_tail$value[["aucivint.last"]])
  # No usable half-life (two points), over an interval that ends at a sample:
  # the inf form is the last form, not excluded
  d_two <- data.frame(id = 1, time = c(0.5, 1, 24), conc = c(10, 9, 1))
  intervals_sample <-
    data.frame(start = 0, end = 24, aucivint.last = TRUE, aucivint.inf.obs = TRUE)
  res_two <- auciv_inf_results(d_two, d_dose, intervals_sample)
  expect_equal(res_two$value[["aucivint.inf.obs"]], res_two$value[["aucivint.last"]], tolerance = 1e-12)
  expect_true(is.na(res_two$exclude[["aucivint.inf.obs"]]))
})

test_that("pk.calc.auciv.int() defaults to AUClast and pk.calc.auxciv.int() requires fun_auxcint", {
  t <- c(0, 1, 2, 4, 8, 12, 23.95, 25, 26, 28, 32, 36, 47.9, 48)
  conc <- 10 * (exp(-0.1 * t) - exp(-t)) + 0.5
  default_call <- pk.calc.auciv.int(conc, t, start = 24, end = 48, time.dose = c(0, 24), route = "intravascular")
  expect_equal(
    default_call,
    pk.calc.auciv.int(conc, t, start = 24, end = 48, time.dose = c(0, 24), route = "intravascular", auc.type = "AUClast")
  )
  expect_equal(as.numeric(default_call), 20.4397556508, tolerance = 1e-9)
  expect_error(
    pk.calc.auxciv.int(
      conc, t, start = 24, end = 48, time.dose = c(0, 24), route = "intravascular",
      auc.type = "AUCinf", lambda.z = 0.1, clast = 0.5
    ),
    class = "pknca_error_auxciv_fun_invalid"
  )
  expect_error(
    pk.calc.auxciv.int(
      conc, t, start = 24, end = 48, time.dose = c(0, 24), route = "intravascular",
      fun_auxcint = NULL
    ),
    class = "pknca_error_auxciv_fun_invalid"
  )
  expect_error(
    pk.calc.auxciv(
      conc, t, start = 24, end = 48, time.dose = c(0, 24), route = "intravascular"
    ),
    class = "pknca_error_auxciv_fun_invalid"
  )
})

test_that("the IV interval AUC to infinity validates lambda.z and ignores NA within the data", {
  conc <- c(0, 2, 4, 3, 2, 1, 0.5)
  time <- c(0, 0.5, 1, 2, 4, 8, 12)
  # Within the data (end <= tlast), lambda.z = NA gives the same value as
  # AUClast with C0 in place; invalid lambda.z types/lengths are rejected
  # whether or not extrapolation runs.
  expected_8 <- as.numeric(pk.calc.auciv.int(
    conc, time, start = 0, end = 8, time.dose = 0, route = "intravascular"
  ))
  for (lambda_z in list(0.2, NA_real_)) {
    expect_equal(
      as.numeric(
        pk.calc.auciv.int(
          conc, time, start = 0, end = 8, time.dose = 0, route = "intravascular",
          auc.type = "AUCinf", lambda.z = lambda_z, clast = 1
        )
      ),
      expected_8
    )
  }
  for (lambda_z in list("bad", numeric(0), logical(0), as.Date("2020-01-01"))) {
    expect_error(
      pk.calc.auciv.int(
        conc, time, start = 0, end = 8, time.dose = 0, route = "intravascular",
        auc.type = "AUCinf", lambda.z = lambda_z, clast = 1
      ),
      class = "pknca_error_lambdaz_invalid"
    )
    expect_error(
      pk.calc.auciv.int(
        conc, time, start = 0, end = 24, time.dose = 0, route = "intravascular",
        auc.type = "AUCinf", lambda.z = lambda_z, clast = 1
      ),
      class = "pknca_error_lambdaz_invalid"
    )
    expect_error(
      pk.calc.aucint(
        conc, time, start = 0, end = 8, auc.type = "AUCinf", lambda.z = lambda_z
      ),
      class = "pknca_error_lambdaz_invalid"
    )
    expect_error(
      pk.calc.aucint(
        conc, time, start = 0, end = 24, auc.type = "AUCinf", lambda.z = lambda_z
      ),
      class = "pknca_error_lambdaz_invalid"
    )
  }
})

test_that("pk.calc.auxciv() forwards options to the [0, t1] segment", {
  d <- data.frame(subject = 1, time = c(0, 1, 2, 4), conc = c(0, 10, 5, 2.5))
  co <- PKNCAconc(d, conc ~ time | subject)
  do <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 100, route = "intravascular"),
    dose ~ time | subject,
    route = "route"
  )
  intervals <- data.frame(
    start = 0, end = Inf,
    auclast = TRUE, aucivlast = TRUE,
    aumclast = TRUE, aumcivlast = TRUE
  )

  # Linear trapezoidal rule via PKNCAdata options:
  # c0 = 20; [0, 1] linear AUC = 15 (vs 5 with conc(0) = 0),
  # [1, 2] = 7.5, [2, 4] = 7.5 => auclast = 20, aucivlast = 30.
  # [0, 1] linear AUMC = (0 * c0 + 1 * 10) / 2 = 5 (unchanged by c0),
  # [1, 2] = 10, [2, 4] = 20 => aumclast = 35, aumcivlast = 35.
  res_lin <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    co, do, intervals = intervals, options = list(auc.method = "linear")
  ))))
  val_lin <- stats::setNames(res_lin$PPORRES, res_lin$PPTESTCD)
  meth_lin <- stats::setNames(res_lin$PPANMETH, res_lin$PPTESTCD)
  expect_equal(val_lin[["aucivlast"]], 30, tolerance = 1e-10)
  expect_equal(val_lin[["aumcivlast"]], 35, tolerance = 1e-10)
  expect_equal(meth_lin[["aucivlast"]], "AUC: linear")
  expect_equal(meth_lin[["aumcivlast"]], "AUC: linear")

  # Default "lin up/log down":
  # [0, 1] with c0 = 20 -> 10 (log): AUC = 10 / log(2),
  #   AUMC = 10 / log(2)^2 - 10 / log(2).
  # [1, 2] (log): AUC = 5 / log(2), AUMC = 5 / log(2)^2.
  # [2, 4] (log): AUC = 5 / log(2), AUMC = 10 / log(2)^2.
  expected_auciv_lupld <- 20 / log(2)
  expected_aumciv_lupld <- 25 / log(2)^2 - 10 / log(2)
  res_def <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    co, do, intervals = intervals,
    options = list(auc.method = "lin up/log down")
  ))))
  val_def <- stats::setNames(res_def$PPORRES, res_def$PPTESTCD)
  meth_def <- stats::setNames(res_def$PPANMETH, res_def$PPTESTCD)
  expect_equal(val_def[["aucivlast"]], expected_auciv_lupld, tolerance = 1e-10)
  expect_equal(val_def[["aumcivlast"]], expected_aumciv_lupld, tolerance = 1e-10)
  expect_equal(meth_def[["aucivlast"]], "AUC: lin up/log down")
  expect_equal(meth_def[["aumcivlast"]], "AUC: lin up/log down")

  # Direct calls with options agree with pk.nca()
  auciv_direct <- pk.calc.auciv(
    conc = d$conc, time = d$time, c0 = 20, auc = 20,
    options = list(auc.method = "linear")
  )
  aumciv_direct <- pk.calc.aumciv(
    conc = d$conc, time = d$time, c0 = 20, aumc = 35,
    options = list(auc.method = "linear")
  )
  expect_equal(as.numeric(auciv_direct), val_lin[["aucivlast"]], tolerance = 1e-10)
  expect_equal(attr(auciv_direct, "method"), "AUC: linear")
  expect_equal(as.numeric(aumciv_direct), val_lin[["aumcivlast"]], tolerance = 1e-10)
  expect_equal(attr(aumciv_direct, "method"), "AUC: linear")

  # No time 0 in data with non-NA auxc (conc.origin = 0 segment replaced)
  conc_no0 <- c(10, 5, 2.5)
  time_no0 <- c(1, 2, 4)
  auciv_no0_lin <- pk.calc.auciv(
    conc = conc_no0, time = time_no0, c0 = 20, auc = 20,
    options = list(auc.method = "linear")
  )
  aumciv_no0_lin <- pk.calc.aumciv(
    conc = conc_no0, time = time_no0, c0 = 20, aumc = 35,
    options = list(auc.method = "linear")
  )
  expect_equal(as.numeric(auciv_no0_lin), 30, tolerance = 1e-10)
  expect_equal(attr(auciv_no0_lin, "method"), "AUC: linear")
  expect_equal(as.numeric(aumciv_no0_lin), 35, tolerance = 1e-10)
  expect_equal(attr(aumciv_no0_lin, "method"), "AUC: linear")

  auciv_no0_lupld <- pk.calc.auciv(
    conc = conc_no0, time = time_no0, c0 = 20, auc = 5 + 10 / log(2),
    options = list(auc.method = "lin up/log down")
  )
  aumciv_no0_lupld <- pk.calc.aumciv(
    conc = conc_no0, time = time_no0, c0 = 20, aumc = 5 + 15 / log(2)^2,
    options = list(auc.method = "lin up/log down")
  )
  expect_equal(as.numeric(auciv_no0_lupld), expected_auciv_lupld, tolerance = 1e-10)
  expect_equal(as.numeric(aumciv_no0_lupld), expected_aumciv_lupld, tolerance = 1e-10)

  # Explicit method formal takes precedence over options
  auciv_override <- pk.calc.auciv(
    conc = d$conc, time = d$time, c0 = 20, auc = 20,
    method = "linear", options = list(auc.method = "lin up/log down")
  )
  expect_equal(as.numeric(auciv_override), 30, tolerance = 1e-10)
  expect_equal(attr(auciv_override, "method"), "AUC: linear")

  # Degenerate inputs with options
  expect_warning(
    expect_warning(
      expect_equal(
        pk.calc.auciv(
          conc = numeric(0), time = numeric(0), c0 = 20, auc = 5,
          options = list(auc.method = "linear")
        ),
        structure(NA_real_, exclude = "No data for AUC calculation")
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_warning(
    expect_equal(
      pk.calc.auciv(
        conc = c(NA_real_, NA_real_), time = c(0, 1), c0 = 20, auc = 5,
        options = list(auc.method = "linear")
      ),
      structure(NA_real_, exclude = "No data for AUC calculation")
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  auciv_single <- pk.calc.auciv(
    conc = 10, time = 1, c0 = 20, auc = 5,
    options = list(auc.method = "linear")
  )
  expect_equal(as.numeric(auciv_single), 15, tolerance = 1e-10)
  expect_equal(attr(auciv_single, "method"), "AUC: linear")
})

test_that("pk.calc.auciv.int() takes C0 only from a concentration measured at the start", {
  conc <- c(80, 64, 41, 17, 3.4, 0.7)
  time <- c(0.25, 0.5, 1, 2, 4, 8)
  # Back-extrapolated from the first two samples:  80 * 80 / 64
  expected <-
    as.numeric(pk.calc.auc.last(conc = c(100, conc), time = c(0, time)))
  time_start <- c(0, time)
  # A predose trough carried to the start of the first dose is not C0
  conc_trough <- c(2, conc)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_trough, time = time_start, start = 0, end = 8, time.dose = 0,
      route = "intravascular", duration.dose = 0,
      conc.measured = conc_trough, time.measured = c(-0.1, time)
    )),
    expected
  )
  # A predose sample above the first one after the dose, carried to the start,
  # is not C0 either; without the measured concentrations, it is taken as
  # measured, and as C0
  conc_high <- c(90, conc)
  auc_high <-
    pk.calc.aucint.last(conc = conc_high, time = time_start, start = 0, end = 8)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_high, time = time_start, start = 0, end = 8, time.dose = 0,
      route = "intravascular", duration.dose = 0,
      conc.measured = conc_high, time.measured = c(-0.1, time)
    )),
    expected
  )
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_high, time = time_start, start = 0, end = 8, time.dose = 0,
      route = "intravascular", duration.dose = 0
    )),
    as.numeric(auc_high)
  )
  # A measured C0 that imputation set to 0 is still C0
  conc_zero <- c(0, conc)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_zero, time = time_start, start = 0, end = 8, time.dose = 0,
      route = "intravascular", duration.dose = 0,
      conc.measured = c(100, conc), time.measured = time_start
    )),
    expected
  )
})

test_that("the IV interval AUC and AUMC agree with aucivlast and aumcivlast under every start imputation", {
  d_conc <- data.frame(
    id = 1,
    time = c(-0.1, 0.25, 0.5, 1, 2, 4, 8),
    conc = c(2, 80, 64, 41, 17, 3.4, 0.7)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <-
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0)
  expected_auc <-
    as.numeric(pk.calc.auc.last(
      conc = c(100, d_conc$conc[-1]), time = c(0, d_conc$time[-1])
    ))
  for (current_impute in c(NA, "start_conc0", "start_predose", "start_cmin", "start_predose,start_cmin")) {
    intervals <-
      data.frame(
        start = 0, end = 8, aucivlast = TRUE, aucivint.last = TRUE,
        aumcivlast = TRUE, aumcivint.last = TRUE, impute = current_impute
      )
    res <-
      as.data.frame(suppressWarnings(pk.nca(
        PKNCAdata(o_conc, o_dose, intervals = intervals, impute = "impute")
      )))
    value <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(value[["aucivint.last"]], expected_auc, info = current_impute)
    expect_equal(value[["aucivlast"]], expected_auc, info = current_impute)
    expect_equal(value[["aumcivint.last"]], value[["aumcivlast"]], info = current_impute)
  }
})

test_that("c0 and the IV AUCs compare the concentration at the dose time with the next one after BLQ cleaning", {
  # The zero at 0.5 is BLQ in the middle of the profile, which the default
  # rules drop, so 10 is compared with 30:  it is the trough, and C0 is
  # back-extrapolated from 30 and 20 (30 * 30 / 20)
  d_conc <- data.frame(id = 1, time = c(0, 0.5, 1, 2), conc = c(10, 0, 30, 20))
  d_dose <- data.frame(id = 1, time = 0, dose = 1)
  res <-
    as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0),
      intervals =
        data.frame(
          start = 0, end = 2, c0 = TRUE, aucivlast = TRUE, aucivint.last = TRUE,
          aumcivlast = TRUE, aumcivint.last = TRUE
        )
    ))))
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  expect_equal(value[["c0"]], 45)
  expect_equal(value[["aucivint.last"]], value[["aucivlast"]])
  expect_equal(value[["aumcivint.last"]], value[["aumcivlast"]])
})

test_that("pk.calc.auciv.int() and pk.calc.aumciv.int() treat NULL route and duration.dose as defaults", {
  # Based on the two-dose IV bolus profile iv_md_conc / iv_md_time on [12, 24]
  # duration.dose = NULL gives the default 0 (IV bolus)
  auciv_dur0 <- pk.calc.auciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = "intravascular", duration.dose = 0
  )
  auciv_dur_null <- pk.calc.auciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = "intravascular", duration.dose = NULL
  )
  expect_equal(auciv_dur_null, auciv_dur0)
  expect_equal(as.numeric(auciv_dur_null), 49.5885126475, tolerance = 1e-9)

  aumciv_dur0 <- pk.calc.aumciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = "intravascular", duration.dose = 0
  )
  aumciv_dur_null <- pk.calc.aumciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = "intravascular", duration.dose = NULL
  )
  expect_equal(aumciv_dur_null, aumciv_dur0)
  expect_equal(as.numeric(aumciv_dur_null), 188.573943035, tolerance = 1e-9)

  # route = NULL gives the default "extravascular" (not an IV dose)
  expected_ev <- structure(
    NA_real_,
    exclude = "The first dose in the interval is not an IV dose",
    exclude_unused_args = "lambda.z"
  )
  auciv_route_ev <- pk.calc.auciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = "extravascular", duration.dose = 0
  )
  auciv_route_null <- pk.calc.auciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = NULL, duration.dose = 0
  )
  expect_equal(auciv_route_null, auciv_route_ev)
  expect_equal(auciv_route_null, expected_ev)
  expect_equal(
    pk.calc.auciv.int(
      conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
      time.dose = c(0, 12), route = NULL, duration.dose = NULL
    ),
    expected_ev
  )

  aumciv_route_ev <- pk.calc.aumciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = "extravascular", duration.dose = 0
  )
  aumciv_route_null <- pk.calc.aumciv.int(
    conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
    time.dose = c(0, 12), route = NULL, duration.dose = 0
  )
  expect_equal(aumciv_route_null, aumciv_route_ev)
  expect_equal(aumciv_route_null, expected_ev)
  expect_equal(
    pk.calc.aumciv.int(
      conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
      time.dose = c(0, 12), route = NULL, duration.dose = NULL
    ),
    expected_ev
  )

  # Degenerate inputs with NULL route and duration.dose
  expect_equal(
    pk.calc.auciv.int(
      conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
      time.dose = numeric(0), route = NULL, duration.dose = NULL
    ),
    structure(
      NA_real_,
      exclude = "dose time is missing",
      exclude_unused_args = "lambda.z"
    )
  )
  expect_equal(
    pk.calc.aumciv.int(
      conc = iv_md_conc, time = iv_md_time, start = 12, end = 24,
      time.dose = NA_real_, route = NULL, duration.dose = NULL
    ),
    structure(
      NA_real_,
      exclude = "dose time is missing",
      exclude_unused_args = "lambda.z"
    )
  )
  expect_equal(
    pk.calc.auciv.int(
      conc = 10, time = 1, start = 0, end = 1, time.dose = 0,
      route = "intravascular", duration.dose = NULL
    ),
    structure(
      10,
      method = c(
        "AUC: lin up/log down",
        "Interpolation: dose-aware",
        "Extrapolation: none"
      ),
      exclude_unused_args = "lambda.z"
    )
  )
  expect_equal(
    pk.calc.aumciv.int(
      conc = 10, time = 1, start = 0, end = 1, time.dose = 0,
      route = "intravascular", duration.dose = NULL
    ),
    structure(
      5,
      method = c(
        "AUC: lin up/log down",
        "Interpolation: dose-aware",
        "Extrapolation: none"
      ),
      exclude_unused_args = "lambda.z"
    )
  )
})

test_that("pk.calc.auciv() returns NA when data starts before time 0 without time 0", {
  expect_equal(
    pk.calc.auciv(conc = c(0, 5, 2), time = c(-1, 1, 2), c0 = 10, auc = 10),
    structure(NA_real_, exclude = "No time 0 in data")
  )
})

test_that("pk.calc.auciv.int() returns NA when measured concentrations give NA c0", {
  expect_equal(
    pk.calc.auciv.int(
      conc = c(0, 5, 2),
      time = c(0, 1, 2),
      conc.measured = c(NA_real_, NA_real_, NA_real_),
      time.measured = c(0, 1, 2),
      start = 0,
      end = 2,
      time.dose = 0,
      route = "intravascular",
      duration.dose = 0
    ),
    structure(
      NA_real_,
      exclude = "c0 is not calculated",
      exclude_unused_args = "lambda.z"
    )
  )
})

test_that("pk.calc.auciv_pbext() skips input cleaning when check is FALSE", {
  expect_equal(
    pk.calc.auciv_pbext(
      conc = c(0, 4, 2),
      time = c(0, 1, 2),
      auc = 5,
      auciv = 8,
      check = FALSE
    ),
    37.5
  )
})

test_that("pk.calc.auxciv() handles a single sample at time 0 and negative times before time 0", {
  one_conc_na <- structure(
    NA_real_,
    exclude = "AUC cannot be calculated with only one measured concentration"
  )

  # Single sample at time 0
  expect_equal(
    pk.calc.auciv(conc = 9, time = 0, c0 = 9, auc = NA_real_),
    one_conc_na
  )
  expect_equal(
    pk.calc.auciv(conc = 9, time = 0, c0 = 9, auc = 5),
    one_conc_na
  )
  expect_equal(
    pk.calc.auciv(conc = 9, time = 0, c0 = 9, auc = NA_real_, check = FALSE),
    one_conc_na
  )
  expect_equal(
    pk.calc.aumciv(conc = 9, time = 0, c0 = 9, aumc = NA_real_),
    one_conc_na
  )

  # Time 0 followed only by NA (dropped during cleaning)
  expect_equal(
    pk.calc.auciv(conc = c(9, NA_real_), time = c(0, 1), c0 = 9, auc = NA_real_),
    one_conc_na
  )
  expect_equal(
    pk.calc.aumciv(conc = c(9, NA_real_), time = c(0, 1), c0 = 9, aumc = NA_real_),
    one_conc_na
  )

  # Negative time followed by time 0 with no sample after time 0
  expect_equal(
    pk.calc.auciv(conc = c(0, 9), time = c(-1, 0), c0 = 9, auc = 0),
    one_conc_na
  )

  # Negative time before time 0: [0, 1] segment is replaced with c0
  # Default lin up/log down:
  #   auxc_first  (5 -> 4 on [0, 1]) = (5 - 4) / log(5 / 4)
  #   auxc_second (6 -> 4 on [0, 1]) = (6 - 4) / log(6 / 4)
  expected_log <- 7.957 + 2 / log(6 / 4) - 1 / log(5 / 4)
  res_neg <- pk.calc.auciv(
    conc = c(0, 5, 4, 3), time = c(-1, 0, 1, 2), c0 = 6, auc = 7.957
  )
  expect_equal(as.numeric(res_neg), expected_log, tolerance = 1e-12)
  expect_equal(as.numeric(res_neg), 8.408186807028, tolerance = 1e-12)
  expect_equal(attr(res_neg, "method"), "AUC: lin up/log down")

  # Linear trapezoidal rule: [0, 1] changes from (5 + 4)/2 = 4.5 to (6 + 4)/2 = 5
  res_neg_lin <- pk.calc.auciv(
    conc = c(0, 5, 4, 3), time = c(-1, 0, 1, 2), c0 = 6, auc = 7.957,
    method = "linear"
  )
  expect_equal(as.numeric(res_neg_lin), 8.457, tolerance = 1e-12)
  expect_equal(attr(res_neg_lin, "method"), "AUC: linear")

  # AUMC with negative time before time 0 (log AUMC on [0, 1]):
  #   aumc_first  (5 -> 4) = -4 / log(5 / 4) + 1 / log(5 / 4)^2
  #   aumc_second (6 -> 4) = -4 / log(6 / 4) + 2 / log(6 / 4)^2
  expected_aumc <-
    7.09 +
    (-4 / log(6 / 4) + 2 / log(6 / 4)^2) -
    (-4 / log(5 / 4) + 1 / log(5 / 4)^2)
  res_aumc_neg <- pk.calc.aumciv(
    conc = c(0, 5, 4, 3), time = c(-1, 0, 1, 2), c0 = 6, aumc = 7.09
  )
  expect_equal(as.numeric(res_aumc_neg), expected_aumc, tolerance = 1e-12)
})

test_that("pk.nca() with automatic IV bolus intervals handles a subject sampled only at time 0", {
  d_conc_1 <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 4, 8),
    conc = c(10, 8, 6, 3, 1)
  )
  d_conc_2 <- data.frame(
    subject = 2,
    time = c(0, 1),
    conc = c(9, NA_real_)
  )
  d_conc_both <- rbind(d_conc_1, d_conc_2)
  d_dose_1 <- data.frame(subject = 1, time = 0, dose = 100)
  d_dose_both <- data.frame(subject = c(1, 2), time = c(0, 0), dose = c(100, 100))

  o_data_1 <- PKNCAdata(
    PKNCAconc(d_conc_1, conc ~ time | subject),
    PKNCAdose(d_dose_1, dose ~ time | subject, route = "intravascular")
  )
  o_data_both <- PKNCAdata(
    PKNCAconc(d_conc_both, conc ~ time | subject),
    PKNCAdose(d_dose_both, dose ~ time | subject, route = "intravascular")
  )

  res_1 <- as.data.frame(pk.nca(o_data_1))
  res_both <- as.data.frame(suppressWarnings(pk.nca(o_data_both)))

  # Subject 1's results are identical whether subject 2 is present or not
  res_both_1 <- res_both[res_both$subject == 1, , drop = FALSE]
  rownames(res_both_1) <- NULL
  rownames(res_1) <- NULL
  expect_equal(res_both_1, res_1)

  # Subject 2 returns C0 and NA with exclusion reasons for the IV AUC parameters
  res_both_2 <- res_both[res_both$subject == 2, , drop = FALSE]
  vals_2 <- stats::setNames(res_both_2$PPORRES, res_both_2$PPTESTCD)
  excl_2 <- stats::setNames(res_both_2$exclude, res_both_2$PPTESTCD)
  expect_equal(vals_2[["c0"]], 9)
  expect_true(is.na(excl_2[["c0"]]))
  expect_equal(vals_2[["cmax"]], 9)
  expect_equal(vals_2[["tmax"]], 0)
  expect_true(is.na(vals_2[["aucivlast"]]))
  expect_equal(
    excl_2[["aucivlast"]],
    "AUC cannot be calculated with only one measured concentration"
  )
  expect_true(is.na(vals_2[["aucivinf.obs"]]))
  expect_match(
    excl_2[["aucivinf.obs"]],
    "AUC cannot be calculated with only one measured concentration",
    fixed = TRUE
  )
  expect_true(is.na(vals_2[["aucivpbext.inf.obs"]]))
  expect_false(is.na(excl_2[["aucivpbext.inf.obs"]]))
  expect_true(is.na(vals_2[["aucivpext.inf.obs"]]))
  expect_false(is.na(excl_2[["aucivpext.inf.obs"]]))
  expect_true(is.na(vals_2[["cl.iv.inf.obs"]]))
  expect_false(is.na(excl_2[["cl.iv.inf.obs"]]))
})

test_that("pk.calc.auxciv() checks c0 and auxc values before the single-sample early return", {
  one_conc_na <- structure(
    NA_real_,
    exclude = "AUC cannot be calculated with only one measured concentration"
  )

  # Invalid c0 or auc/aumc values error with the same classes as when a sample
  # follows time 0
  expect_error(
    pk.calc.auciv(conc = 9, time = 0, c0 = "a", auc = 5),
    class = "pknca_error_c0_invalid",
    regexp = "Assertion on 'c0' failed: Must be one number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auciv(conc = 9, time = 0, c0 = 9, auc = "a"),
    class = "pknca_error_auxc_invalid",
    regexp = "Assertion on 'auc' failed: Must be a number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auciv(conc = 9, time = 0, c0 = 9, auc = list(1)),
    class = "pknca_error_auxc_invalid",
    regexp = "Assertion on 'auc' failed: Must be a number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.aumciv(conc = 9, time = 0, c0 = "a", aumc = 5),
    class = "pknca_error_c0_invalid",
    regexp = "Assertion on 'c0' failed: Must be one number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.aumciv(conc = 9, time = 0, c0 = 9, aumc = "a"),
    class = "pknca_error_auxc_invalid",
    regexp = "Assertion on 'aumc' failed: Must be a number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.aumciv(conc = 9, time = 0, c0 = 9, aumc = list(1)),
    class = "pknca_error_auxc_invalid",
    regexp = "Assertion on 'aumc' failed: Must be a number (or NA).",
    fixed = TRUE
  )

  # Same checks when a predose or NA row leaves no sample after time 0
  expect_error(
    pk.calc.auciv(conc = c(0, 9), time = c(-1, 0), c0 = "a", auc = 0),
    class = "pknca_error_c0_invalid"
  )
  expect_error(
    pk.calc.auciv(conc = c(9, NA_real_), time = c(0, 1), c0 = 9, auc = "a"),
    class = "pknca_error_auxc_invalid"
  )

  # Omitted auc/aumc (as well as NA) is allowed when no sample follows time 0,
  # while an invalid c0 still errors
  expect_equal(pk.calc.auciv(conc = 9, time = 0, c0 = 9), one_conc_na)
  expect_equal(pk.calc.aumciv(conc = 9, time = 0, c0 = 9), one_conc_na)
  expect_error(
    pk.calc.auciv(conc = 9, time = 0, c0 = "a"),
    class = "pknca_error_c0_invalid"
  )
  expect_error(
    pk.calc.aumciv(conc = 9, time = 0, c0 = "a"),
    class = "pknca_error_c0_invalid"
  )

  # A numeric vector auc/aumc is accepted (as when a sample follows) and returns
  # NA with the single-sample reason
  expect_equal(
    pk.calc.auciv(conc = 9, time = 0, c0 = 9, auc = c(1, 2)),
    one_conc_na
  )
  expect_equal(
    pk.calc.aumciv(conc = 9, time = 0, c0 = 9, aumc = c(1, 2)),
    one_conc_na
  )
})

test_that("pk.calc.auciv.int cleans BLQ per dose profile for washout and post-bolus IV samples", {
  # Two IV bolus doses at 0 and 12 with complete washout (zeros at 8 and 12)
  # before dose 2; linear trapezoidal rule.
  time_wo <- c(0, 1, 4, 8, 12, 12.5, 13, 14, 16)
  conc_wo <- c(10, 5, 2, 0, 0, 16, 8, 4, 1)
  doses_iv <- c(0, 12)
  opts_lin <- list(auc.method = "linear")

  # Dose 2: (12, 0) is kept, c0 = 16 * (16 / 8) = 32;
  # aucint.last(12, 16) = 4 + 6 + 6 + 5 = 21;
  # aucivint.last(12, 16) = 21 - 4 + 0.5 * (32 + 16) / 2 = 29.
  auc_wo <- pk.calc.aucint.last(
    conc = conc_wo, time = time_wo, start = 12, end = 16,
    time.dose = doses_iv, route = "intravascular", duration.dose = 0,
    options = opts_lin
  )
  expect_equal(as.numeric(auc_wo), 21)
  auciv_wo <- pk.calc.auciv.int(
    conc = conc_wo, time = time_wo, start = 12, end = 16,
    time.dose = doses_iv, route = "intravascular", duration.dose = 0,
    options = opts_lin
  )
  expect_equal(as.numeric(auciv_wo), 29)

  # Through pk.nca(): aucint.last = 21, aucivint.last = 29, aucivint.inf.obs = 29
  o_wo <- PKNCAdata(
    PKNCAconc(data.frame(id = 1, time = time_wo, conc = conc_wo), conc ~ time | id),
    PKNCAdose(
      data.frame(id = 1, time = doses_iv, dose = 100),
      dose ~ time | id,
      route = "intravascular"
    ),
    intervals = data.frame(
      start = 12, end = 16,
      aucint.last = TRUE, aucivint.last = TRUE, aucivint.inf.obs = TRUE
    ),
    options = opts_lin
  )
  res_wo <- as.data.frame(pk.nca(o_wo))
  val_wo <- stats::setNames(res_wo$PPORRES, res_wo$PPTESTCD)
  expect_equal(val_wo[["aucint.last"]], 21)
  expect_equal(val_wo[["aucivint.last"]], 29)
  expect_equal(val_wo[["aucivint.inf.obs"]], 29)

  # Post-bolus sample at dose 2 (conc(12) = 32 > conc(12.5) = 16) counts only
  # for dose 2: dose 1 keeps (8, 0) as last BLQ (aucint.all(0, 8) = 7.5 + 10.5
  # + 4 = 22), and dose 2 already starts from C0 = 32 (aucivint.last(12, 14) = 24).
  time_pb <- c(0, 1, 4, 8, 12, 12.5, 13, 14)
  conc_pb <- c(10, 5, 2, 0, 32, 16, 8, 4)
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_pb, time = time_pb, start = 0, end = 8,
      time.dose = doses_iv, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    22
  )
  auc_pb2 <- pk.calc.aucint.last(
    conc = conc_pb, time = time_pb, start = 12, end = 14,
    time.dose = doses_iv, route = "intravascular", duration.dose = 0,
    options = opts_lin
  )
  expect_equal(as.numeric(auc_pb2), 24)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_pb, time = time_pb, start = 12, end = 14,
      time.dose = doses_iv, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    24
  )
})

test_that("pk.calc.auciv.int excludes a post-bolus sample at the next IV bolus from earlier intervals", {
  time <- c(0, 2, 4, 20, 24, 26, 30)
  conc_zero <- c(100, 50, 25, 0, 90, 45, 20)
  conc_pos <- c(100, 50, 25, 4, 90, 45, 20)
  doses <- c(0, 24)
  lz <- log(2) / 4
  opts_lin <- list(auc.method = "linear")

  # Example 1 (0 at 20 h): aucivint.last = 225, aucivint.all = 425,
  # aucivint.inf.obs = 225 + 25 / lz * (1 - exp(-20 * lz)) (direct), 425 (pk.nca)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    225
  )
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      auc.type = "AUCall", options = opts_lin
    )),
    425
  )
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      auc.type = "AUCinf",
      lambda.z = lz, clast = 25, options = opts_lin
    )),
    225 + 25 / lz * (1 - exp(-20 * lz)),
    tolerance = 1e-10
  )

  o_zero <- PKNCAdata(
    PKNCAconc(data.frame(id = 1, time = time, conc = conc_zero), conc ~ time | id),
    PKNCAdose(
      data.frame(id = 1, time = doses, dose = 100),
      dose ~ time | id,
      route = "intravascular"
    ),
    intervals = data.frame(
      start = 0, end = 24,
      aucivint.last = TRUE, aucivint.all = TRUE, aucivint.inf.obs = TRUE
    ),
    options = opts_lin
  )
  expect_warning(
    res_zero <- as.data.frame(pk.nca(o_zero)),
    class = "pknca_warning_halflife_too_few_points"
  )
  val_zero <- stats::setNames(res_zero$PPORRES, res_zero$PPTESTCD)
  expect_equal(val_zero[["aucivint.last"]], 225)
  expect_equal(val_zero[["aucivint.all"]], 425)
  expect_equal(val_zero[["aucivint.inf.obs"]], 425)

  # Example 2 (4 at 20 h): aucivint.last = 457, aucivint.all = 457,
  # aucivint.inf.obs = 457 + 4 / lz * (1 - exp(-4 * lz))
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    457
  )
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      auc.type = "AUCinf",
      lambda.z = lz, clast = 4, options = opts_lin
    )),
    457 + 4 / lz * (1 - exp(-4 * lz)),
    tolerance = 1e-10
  )

  # C0 back-extrapolation for dose 1 does not borrow dose 2's post-bolus sample
  # (24, 90) (above both 50 and 45): with only (2, 50) in dose 1, C0 falls back
  # to C1 = 50 and auc_one = 50, auciv = 100.
  time_one <- c(2, 24, 26, 30)
  conc_one <- c(50, 90, 45, 20)
  auc_one <- pk.calc.aucint.last(
    conc = conc_one, time = time_one, start = 0, end = 24,
    time.dose = doses, route = "intravascular", duration.dose = 0,
    options = opts_lin
  )
  expect_equal(as.numeric(auc_one), 50)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_one, time = time_one, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    100
  )

  # Larger earlier dose whose sample is higher (100 > 90): (24, 90) stays
  # predose for dose 1, giving linear auc = 100 + (100 + 90)/2 * 22 = 2190 and
  # log-slope c0 = 100 * (100 / 90)^(2 / 22).
  conc_hi <- c(100, 90, 45, 20)
  auc_hi <- pk.calc.aucint.last(
    conc = conc_hi, time = time_one, start = 0, end = 24,
    time.dose = doses, route = "intravascular", duration.dose = 0,
    options = opts_lin
  )
  expect_equal(as.numeric(auc_hi), 2190)
  c0_hi <- 100 * (100 / 90)^(2 / 22)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_hi, time = time_one, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    2190 + c0_hi,
    tolerance = 1e-10
  )

  # With no post-dose sample in dose 1 before post-bolus (24, 90) (above both
  # 50 and 45), auciv.int reports no concentration after the IV bolus dose
  expect_equal(
    pk.calc.auciv.int(
      conc = c(50, 90, 45), time = c(0, 24, 26), start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      options = opts_lin
    ),
    structure(
      NA_real_,
      exclude = "No concentration after the IV bolus dose in the interval",
      exclude_unused_args = "lambda.z"
    )
  )

  # Infusion control: post-bolus rule does not apply (auciv.int returns auc)
  auc2_infusion <- pk.calc.aucint.last(
    conc = conc_pos, time = time, start = 0, end = 24,
    time.dose = doses, route = "intravascular", duration.dose = 1,
    options = opts_lin
  )
  expect_equal(as.numeric(auc2_infusion), 645)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 1,
      options = opts_lin
    )),
    645
  )

  # Through pk.nca() with default auc.method: aucivint.inf.obs and
  # aucivint.inf.pred match the same dataset without the post-bolus sample at 24.
  o_iv_def <- PKNCAdata(
    PKNCAconc(data.frame(id = 1, time = time, conc = conc_pos), conc ~ time | id),
    PKNCAdose(
      data.frame(id = 1, time = doses, dose = 100),
      dose ~ time | id,
      route = "intravascular"
    ),
    intervals = data.frame(
      start = 0, end = 24,
      aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE
    )
  )
  res_iv_def <- as.data.frame(pk.nca(o_iv_def))
  val_iv_def <- stats::setNames(res_iv_def$PPORRES, res_iv_def$PPTESTCD)
  expect_equal(val_iv_def[["aucivint.inf.obs"]], 412.218684528391, tolerance = 1e-8)
  expect_equal(val_iv_def[["aucivint.inf.pred"]], 411.905673542061, tolerance = 1e-8)

  # Invalid route or duration.dose length aborts with classed error
  expect_error(
    pk.calc.auciv.int(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = rep("intravascular", 3L), duration.dose = 0
    ),
    class = "pknca_error_route_dose_length"
  )
  expect_error(
    pk.calc.auciv.int(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = c(0, 0, 0)
    ),
    class = "pknca_error_duration_dose_length"
  )
})

test_that("pk.calc.auciv.int excludes a post-bolus sample at rounded interval end", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(100, 80, 60, 40, 95, 70, 50)
  expected_auc <- 1 / log(5 / 4) + 1 / log(4 / 3) + 2 / log(3 / 2)

  for (ts in vals) {
    for (td in vals) {
      for (iv_end in vals) {
        tag <- sprintf("ts=%a td=%a end=%a", ts, td, iv_end)
        time_vec <- c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5)
        res_iv <- pk.calc.auciv.int(
          conc = conc_base,
          time = time_vec,
          start = 0,
          end = iv_end,
          time.dose = c(0, td),
          route = "intravascular",
          duration.dose = 0
        )
        expect_equal(as.numeric(res_iv), expected_auc, tolerance = 1e-12, info = tag)
      }
    }
  }
})

test_that("pk.calc.auciv.int snaps sample and dose times consistently for infusion and bolus", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(10, 100, 80, 60, 40, 95, 70, 50)
  auc_second <- 2.5 / log(95 / 70) + 2 / log(70 / 50)
  auc_first_bolus <- 1 / log(5 / 4) + 1 / log(4 / 3) + 1 / log(3 / 2)
  auc_first_inf <- auc_first_bolus + 0.05 * (40 + 95) / 2

  for (dur in c(0.05, 0)) {
    for (win in c("after", "before")) {
      expected_val <- if (win == "after") {
        auc_second
      } else if (dur == 0) {
        auc_first_bolus
      } else {
        auc_first_inf
      }
      for (ts in vals) {
        for (td in vals) {
          for (tb in vals) {
            st <- if (win == "after") tb else 0.1
            en <- if (win == "after") 0.5 else tb
            time_vec <- c(0, 0.1, 0.15, 0.2, 0.25, ts, 0.4, 0.5)
            doses <- c(0, 0.1, td)
            res_iv <- pk.calc.auciv.int(
              conc = conc_base, time = time_vec, start = st, end = en,
              time.dose = doses, route = "intravascular", duration.dose = dur
            )
            expect_equal(as.numeric(res_iv), expected_val, tolerance = 1e-12)
          }
        }
      }
    }
  }

  # Direct call decides post-bolus on measured values even with conc.blq = "drop"
  t_blq <- c(0, 1, 11, 12, 13, 14)
  c_blq <- c(100, 50, 0, 30, 10, 5)
  res_iv_drop <- pk.calc.auciv.int(
    conc = c_blq, time = t_blq, start = 0, end = 12,
    time.dose = c(0, 12), route = "intravascular", duration.dose = 0,
    options = list(conc.blq = "drop")
  )
  expect_equal(as.numeric(res_iv_drop), 50 / log(2), tolerance = 1e-12)
})

test_that("pk.calc.auciv.int returns NA when all samples occur after the dose ending the interval", {
  res <- pk.calc.auciv.int(
    conc = c(10, 5),
    time = c(14, 18),
    start = 0,
    end = 12,
    time.dose = c(0, 12),
    route = "intravascular",
    duration.dose = 0
  )
  expect_true(is.na(as.numeric(res)))
  expect_identical(
    attr(res, "exclude"),
    "No concentration after the IV bolus dose in the interval"
  )
})

test_that("lin-log IV bolus AUC and AUMC use Tmax of the profile with C0 in place", {
  opts_ll <- list(auc.method = "lin-log")

  # Spec example: conc 5, 3, 10, 4, 2 at 0, 1, 2, 4, 6 h, C0 = 15.
  # With C0 = 15 in place, Tmax = 0 so every segment uses the log trapezoid.
  conc_ex <- c(5, 3, 10, 4, 2)
  time_ex <- c(0, 1, 2, 4, 6)
  c0_ex <- 15
  expected_auc <-
    1 * (15 - 3) / log(15 / 3) +
    1 * (10 - 3) / log(10 / 3) +
    2 * (10 - 4) / log(10 / 4) +
    2 * (4 - 2) / log(4 / 2)
  expect_equal(expected_auc, 32.13716421, tolerance = 1e-8)
  expected_aumc <- as.numeric(pk.calc.aumc.last(
    conc = c(c0_ex, conc_ex[-1]), time = time_ex, options = opts_ll
  ))

  auc_plain <- pk.calc.auc.last(conc = conc_ex, time = time_ex, options = opts_ll)
  aumc_plain <- pk.calc.aumc.last(conc = conc_ex, time = time_ex, options = opts_ll)
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = conc_ex, time = time_ex, c0 = c0_ex, auc = auc_plain,
      auc.type = "AUClast", options = opts_ll
    )),
    expected_auc,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = conc_ex, time = time_ex, c0 = c0_ex, auc = auc_plain,
      options = opts_ll
    )),
    expected_auc,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.aumciv(
      conc = conc_ex, time = time_ex, c0 = c0_ex, aumc = aumc_plain,
      auc.type = "AUClast", options = opts_ll
    )),
    expected_aumc,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.aumciv(
      conc = conc_ex, time = time_ex, c0 = c0_ex, aumc = aumc_plain,
      options = opts_ll
    )),
    expected_aumc,
    tolerance = 1e-12
  )
  # Same value with conc.measured supplying C0 = 15 through auciv.int / aumciv.int
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc_ex, time = time_ex, start = 0, end = 6,
      time.dose = 0, route = "intravascular",
      conc.measured = c(c0_ex, conc_ex[-1]), time.measured = time_ex,
      options = opts_ll
    )),
    expected_auc,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.aumciv.int(
      conc = conc_ex, time = time_ex, start = 0, end = 6,
      time.dose = 0, route = "intravascular",
      conc.measured = c(c0_ex, conc_ex[-1]), time.measured = time_ex,
      options = opts_ll
    )),
    expected_aumc,
    tolerance = 1e-12
  )

  # Back-extrapolated C0 = 15 > later peak 12 (Tmax moves from 2 to 0)
  time_dip <- c(0, 0.5, 1, 2, 4, 6, 8)
  conc_c0_max <- c(0, 9, 5.4, 12, 4, 2, 1)
  # C0 = 9 * (9 / 5.4) = 15
  expected_c0_max <- as.numeric(pk.calc.auc.last(
    conc = c(15, conc_c0_max[-1]), time = time_dip, options = opts_ll
  ))
  expected_aumc_c0_max <- as.numeric(pk.calc.aumc.last(
    conc = c(15, conc_c0_max[-1]), time = time_dip, options = opts_ll
  ))

  # Back-extrapolated C0 = 15 < later peak 20 (measured Tmax = 2 still decides)
  conc_c0_not_max <- c(0, 9, 5.4, 20, 4, 2, 1)
  expected_c0_not_max <- as.numeric(pk.calc.auc.last(
    conc = c(15, conc_c0_not_max[-1]), time = time_dip, options = opts_ll
  ))
  # Verify linear on [0, 0.5], [0.5, 1], [1, 2] and log on [2, 4], [4, 6], [6, 8]
  expect_equal(
    expected_c0_not_max,
    0.5 * (15 + 9) / 2 + 0.5 * (9 + 5.4) / 2 + 1 * (5.4 + 20) / 2 +
      2 * (20 - 4) / log(20 / 4) + 2 * (4 - 2) / log(4 / 2) +
      2 * (2 - 1) / log(2 / 1),
    tolerance = 1e-12
  )

  for (case in list(
    list(conc = conc_c0_max, exp_auc = expected_c0_max, exp_aumc = expected_aumc_c0_max),
    list(
      conc = conc_c0_not_max,
      exp_auc = expected_c0_not_max,
      exp_aumc = as.numeric(pk.calc.aumc.last(
        conc = c(15, conc_c0_not_max[-1]), time = time_dip, options = opts_ll
      ))
    )
  )) {
    o_conc <- PKNCAconc(
      data.frame(id = 1, time = time_dip, conc = case$conc), conc ~ time | id
    )
    o_dose <- PKNCAdose(
      data.frame(id = 1, time = 0, dose = 100),
      dose ~ time | id, route = "intravascular", duration = 0
    )
    res <- as.data.frame(pk.nca(PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(
        start = 0, end = 8,
        aucivlast = TRUE, aucivint.last = TRUE, aucivint.all = TRUE,
        aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE,
        aumcivlast = TRUE, aumcivint.last = TRUE
      ),
      options = opts_ll
    )))
    vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(vals[["aucivlast"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aucivint.last"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aucivint.all"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aucivint.inf.obs"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aucivint.inf.pred"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aumcivlast"]], case$exp_aumc, tolerance = 1e-12)
    expect_equal(vals[["aumcivint.last"]], case$exp_aumc, tolerance = 1e-12)
  }

  # Bolus is not the first dose (doses at 0 and 12; interval [12, 20])
  time_md <- c(0, 1, 2, 4, 12 + time_dip)
  conc_md_max <- c(0, 10, 5, 2, 1, conc_c0_max[-1])
  conc_md_not_max <- c(0, 10, 5, 2, 1, conc_c0_not_max[-1])
  for (case in list(
    list(conc = conc_md_max, exp_auc = expected_c0_max, exp_aumc = expected_aumc_c0_max),
    list(
      conc = conc_md_not_max,
      exp_auc = expected_c0_not_max,
      exp_aumc = as.numeric(pk.calc.aumc.last(
        conc = c(15, conc_c0_not_max[-1]), time = time_dip, options = opts_ll
      ))
    )
  )) {
    o_conc <- PKNCAconc(
      data.frame(id = 1, time = time_md, conc = case$conc), conc ~ time | id
    )
    o_dose <- PKNCAdose(
      data.frame(id = 1, time = c(0, 12), dose = c(100, 100)),
      dose ~ time | id, route = "intravascular", duration = 0
    )
    res <- as.data.frame(pk.nca(PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(
        start = 12, end = 20,
        aucivint.last = TRUE, aucivint.all = TRUE,
        aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE,
        aumcivint.last = TRUE
      ),
      options = opts_ll
    )))
    vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(vals[["aucivint.last"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aucivint.all"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aucivint.inf.obs"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aucivint.inf.pred"]], case$exp_auc, tolerance = 1e-12)
    expect_equal(vals[["aumcivint.last"]], case$exp_aumc, tolerance = 1e-12)
  }

  # Trailing BLQ: aucivint.all and aumcivint.all include the AUCall triangle
  time_blq <- c(time_dip, 10)
  conc_blq <- c(conc_c0_max, 0)
  o_conc_blq <- PKNCAconc(
    data.frame(id = 1, time = time_blq, conc = conc_blq), conc ~ time | id
  )
  o_dose_blq <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id, route = "intravascular", duration = 0
  )
  res_blq <- as.data.frame(pk.nca(PKNCAdata(
    o_conc_blq, o_dose_blq,
    intervals = data.frame(
      start = 0, end = 10,
      aucivlast = TRUE, aucivall = TRUE,
      aucivint.last = TRUE, aucivint.all = TRUE,
      aumcivlast = TRUE, aumcivall = TRUE,
      aumcivint.last = TRUE, aumcivint.all = TRUE
    ),
    options = opts_ll
  )))
  v_blq <- stats::setNames(res_blq$PPORRES, res_blq$PPTESTCD)
  # Triangle from (8, 1) to (10, 0): AUC = 1, AUMC = (10 - 8) * (8 * 1 + 0) / 2 = 8
  expect_equal(v_blq[["aucivall"]], expected_c0_max + 1, tolerance = 1e-12)
  expect_equal(v_blq[["aucivint.all"]], expected_c0_max + 1, tolerance = 1e-12)
  expect_equal(v_blq[["aumcivall"]], expected_aumc_c0_max + 8, tolerance = 1e-12)
  expect_equal(v_blq[["aumcivint.all"]], expected_aumc_c0_max + 8, tolerance = 1e-12)

  # Degenerate inputs under lin-log
  expect_equal(
    pk.calc.auciv(conc = 5, time = 0, c0 = 15, auc = NA_real_, options = opts_ll),
    structure(
      NA_real_,
      exclude = "AUC cannot be calculated with only one measured concentration"
    )
  )
  expect_equal(
    pk.calc.auciv(
      conc = c(0, 0, 0), time = c(0, 1, 2), c0 = 0, auc = 0,
      auc.type = "AUClast", options = opts_ll
    ),
    structure(0, exclude = "DO NOT EXCLUDE")
  )
  expect_equal(
    as.numeric(pk.calc.auxciv.int(
      conc = conc_c0_max, time = time_dip, start = 0, end = 8,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      fun_auxcint = pk.calc.aucint,
      options = opts_ll
    )),
    expected_c0_max,
    tolerance = 1e-12
  )
})

test_that("pk.calc.auxciv() adjusts the given AUXC and pk.calc.auxciv.int() integrates the C0 profile directly", {
  opts_lin <- list(auc.method = "linear")
  opts_ll <- list(auc.method = "lin-log")

  # 1. pk.calc.auciv.int() and pk.calc.aumciv.int() integrate the C0-adjusted
  # profile directly according to `auc.type`.
  # conc = 8, 4, 2, 1, 0 at 1, 2, 4, 6, 8 h -> c0 = 8 * (8 / 4) = 16.
  # With c0 = 16: [0,1]=12, [1,2]=6, [2,4]=6, [4,6]=3 -> AUClast = 27;
  #   AUCall adds [6,8]=1 -> 28;
  #   AUCinf (lz=0.3) adds (1/0.3)*(1-exp(-5.4)) -> 30.318277.
  conc1 <- c(8, 4, 2, 1, 0)
  time1 <- c(1, 2, 4, 6, 8)
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc1, time = time1, start = 0, end = 24,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    27,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc1, time = time1, start = 0, end = 24,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      auc.type = "AUCall", options = opts_lin
    )),
    28,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.auciv.int(
      conc = conc1, time = time1, start = 0, end = 24,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      auc.type = "AUCinf", lambda.z = 0.3, clast = 1,
      options = opts_lin
    )),
    27 + (1 / 0.3) * (1 - exp(-0.3 * 18)),
    tolerance = 1e-12
  )
  # Linear AUMC: [0,1] = 1*(0*C(0) + 1*8)/2 = 4 (unchanged by C0),
  # [1,2] = 8, [2,4] = 16, [4,6] = 14 -> AUMClast = 42, AUMCall = 48.
  expect_equal(
    as.numeric(pk.calc.aumciv.int(
      conc = conc1, time = time1, start = 0, end = 24,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      options = opts_lin
    )),
    42,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.aumciv.int(
      conc = conc1, time = time1, start = 0, end = 24,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      auc.type = "AUCall", options = opts_lin
    )),
    48,
    tolerance = 1e-12
  )

  # Hand-worked AUMC under lin-log where C0 moves Tmax from 2 to 0:
  # conc = 5, 3, 10, 4, 2 at 0, 1, 2, 4, 6 h, C0 = 15.
  # Without C0 (Tmax = 2): [0,1] lin = 1.5, [1,2] lin = 11.5;
  #   [2,4] log = 8/log(2.5) + 24/log(2.5)^2; [4,6] log = 8/log(2) + 8/log(2)^2.
  # With C0 = 15 (Tmax = 0): [0,1] log = -3/log(5) + 12/log(5)^2;
  #   [1,2] log = 17/log(10/3) - 7/log(10/3)^2; [2,4] and [4,6] unchanged.
  conc2 <- c(5, 3, 10, 4, 2)
  time2 <- c(0, 1, 2, 4, 6)
  aumc_post_2 <- 8 / log(2.5) + 24 / log(2.5)^2 + 8 / log(2) + 8 / log(2)^2
  aumc_orig_ll <- 1.5 + 11.5 + aumc_post_2
  aumc_c0_ll <-
    (-3 / log(5) + 12 / log(5)^2) +
    (17 / log(10 / 3) - 7 / log(10 / 3)^2) +
    aumc_post_2
  expect_equal(
    as.numeric(pk.calc.aumciv(
      conc = conc2, time = time2, c0 = 15, aumc = aumc_orig_ll,
      options = opts_ll
    )),
    aumc_c0_ll,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.aumciv.int(
      conc = conc2, time = time2, start = 0, end = 6,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      conc.measured = c(15, conc2[-1]), time.measured = time2,
      options = opts_ll
    )),
    aumc_c0_ll,
    tolerance = 1e-12
  )
  # Direct call without time.dose shifts with `aumc`
  expect_equal(
    as.numeric(pk.calc.aumciv(
      conc = conc2, time = time2, c0 = 15, aumc = aumc_orig_ll + 10,
      auc.type = "AUClast", options = opts_ll
    )),
    aumc_c0_ll + 10,
    tolerance = 1e-12
  )

  # 2. pk.calc.auciv() with auc.type = "AUCinf", lambda.z = 0.3, clast omitted:
  # Linear AUClast(5,3,10,4,2) = 4 + 6.5 + 14 + 6 = 30.5; tail = 2 / 0.3;
  # AUCinf = 30.5 + 20/3 = 111.5/3.  With C0 = 15: [0,1] adds +5 -> 126.5/3 (42.1667).
  auc2_inf_lin <- 30.5 + 2 / 0.3
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = conc2, time = time2, c0 = 15, auc = auc2_inf_lin,
      auc.type = "AUCinf", lambda.z = 0.3, options = opts_lin
    )),
    35.5 + 2 / 0.3,
    tolerance = 1e-12
  )
  # Without time = 0 and auc = NA, omitting clast falls back to observed clast = 2
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = conc2[-1], time = time2[-1], c0 = 15, auc = NA_real_,
      auc.type = "AUCinf", lambda.z = 0.3, options = opts_lin
    )),
    35.5 + 2 / 0.3,
    tolerance = 1e-12
  )

  # 3. pk.calc.auciv() respects `auc` (and preserves NA + exclude) even when
  # auc.type is given and time = 0 is measured
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = conc2, time = time2, c0 = 15, auc = 999,
      auc.type = "AUClast", options = opts_lin
    )),
    1004,
    tolerance = 1e-12
  )
  expect_equal(
    pk.calc.auciv(
      conc = conc2, time = time2, c0 = 15,
      auc = structure(NA_real_, exclude = "why"),
      auc.type = "AUClast", options = opts_lin
    ),
    structure(NA_real_, exclude = "why", method = "AUC: linear")
  )

  # 5. pk.calc.auciv() with check = FALSE and NA inside conc
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = c(5, 3, 10, NA, 2), time = c(0, 1, 2, 4, 6),
      c0 = 15, auc = 30, check = FALSE, options = opts_lin
    )),
    35,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = c(5, 3, 10, NA, 2), time = c(0, 1, 2, 4, 6),
      c0 = 15, auc = 30, check = FALSE
    )),
    30 + 12 / log(5) - 2 / log(5 / 3),
    tolerance = 1e-12
  )
  expect_equal(
    pk.calc.auciv(
      conc = c(NA_real_, NA_real_), time = c(0, 1),
      c0 = 15, auc = 30, check = FALSE
    ),
    structure(NA_real_, exclude = "No data for AUC calculation")
  )

  # conc.blq = "keep" with a BLQ point immediately after time = 0:
  # conc = 5, 0, 8, 4, 2 at 0, 0.25, 1, 2, 4, C0 = 15.
  # Linear AUClast = 0.625 + 3 + 6 + 6 = 15.625;
  # with C0 = 15, [0, 0.25] = 0.25 * (15 + 0) / 2 = 1.875 (+1.25) -> 16.875.
  conc_blq <- c(5, 0, 8, 4, 2)
  time_blq <- c(0, 0.25, 1, 2, 4)
  auc_blq <- pk.calc.auc.last(
    conc = conc_blq, time = time_blq,
    options = list(auc.method = "linear", conc.blq = "keep")
  )
  expect_equal(as.numeric(auc_blq), 15.625, tolerance = 1e-12)
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = conc_blq, time = time_blq, c0 = 15, auc = auc_blq,
      options = list(auc.method = "linear", conc.blq = "keep")
    )),
    16.875,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.auciv(
      conc = conc_blq, time = time_blq, c0 = 15, auc = auc_blq,
      method = "linear", conc.blq = "keep"
    )),
    16.875,
    tolerance = 1e-12
  )
})

test_that("pk.calc.auciv() and pk.calc.auciv.int() keep fallback exclude and method on NA half-life", {
  expect_equal(
    pk.calc.auciv(
      conc = c(10, 8, 4), time = c(0, 1, 2), c0 = 10, auc = NA_real_,
      auc.type = "AUCinf", lambda.z = NA_real_, clast = 4
    ),
    structure(
      NA_real_,
      exclude = "AUC is not calculated",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
  expect_equal(
    pk.calc.auciv(
      conc = c(8, 4), time = c(1, 2), c0 = 10, auc = NA_real_,
      auc.type = "AUCinf", lambda.z = NA_real_, clast = 4
    ),
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
  expect_equal(
    pk.calc.auciv.int(
      conc = c(8, 4), time = c(1, 2), start = 0, end = Inf,
      time.dose = 0, route = "intravascular", duration.dose = 0,
      auc.type = "AUCinf", lambda.z = NA_real_, clast = 4
    ),
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE
    )
  )
})

test_that("pk.calc.auciv() and pk.calc.aumciv() with measured time 0 and NA auc/aumc attach fallback reason and skip AUClast", {
  conc <- c(10, 8, 4)
  time <- c(0, 1, 2)

  # Fallback reason and method attribute for auciv and aumciv
  expect_equal(
    pk.calc.aumciv(conc = conc, time = time, c0 = 10, aumc = NA_real_),
    structure(
      NA_real_,
      exclude = "AUC is not calculated",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
  expect_equal(
    pk.calc.auciv(
      conc = conc, time = time, c0 = 10, auc = NA_real_,
      options = list(auc.method = "linear")
    ),
    structure(
      NA_real_,
      exclude = "AUC is not calculated",
      exclude_fallback = TRUE,
      method = "AUC: linear"
    )
  )
  expect_equal(
    pk.calc.auciv(
      conc = conc, time = time, c0 = 10, auc = NA,
      method = "lin-log", check = FALSE
    ),
    structure(
      NA_real_,
      exclude = "AUC is not calculated",
      exclude_fallback = TRUE,
      method = "AUC: lin-log"
    )
  )
  expect_equal(
    pk.calc.auciv(
      conc = conc, time = time, c0 = 10,
      auc = structure(NA_real_, exclude = "")
    ),
    structure(
      NA_real_,
      exclude = "AUC is not calculated",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )

  # Existing exclude attribute (and fallback flag / method) on auc/aumc stays
  expect_equal(
    pk.calc.aumciv(
      conc = conc, time = time, c0 = 10,
      aumc = structure(NA_real_, exclude = "why"),
      options = list(auc.method = "linear")
    ),
    structure(NA_real_, exclude = "why", method = "AUC: linear")
  )
  expect_equal(
    pk.calc.auciv(
      conc = conc, time = time, c0 = 10,
      auc = structure(
        NA_real_,
        exclude = "the half-life is NA",
        exclude_fallback = TRUE,
        method = "AUC: linear"
      )
    ),
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: linear"
    )
  )

  # The two AUClast calculations are skipped when auc is NA
  expect_equal(
    pk.calc.auxciv(
      conc = conc, time = time, c0 = 10, auxc = NA_real_,
      fun_auxc_last = stop, fun_auxc = stop,
      options = list(auc.method = "linear")
    ),
    structure(
      NA_real_,
      exclude = "AUC is not calculated",
      exclude_fallback = TRUE,
      method = "AUC: linear"
    )
  )

  # Degenerate inputs with measured time 0 and auc = NA: all-zero profile does
  # not inherit DO NOT EXCLUDE; single point at time 0 keeps its own reason
  expect_equal(
    pk.calc.auciv(
      conc = c(0, 0, 0), time = c(0, 1, 2), c0 = 0, auc = NA_real_
    ),
    structure(
      NA_real_,
      exclude = "AUC is not calculated",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
  expect_equal(
    pk.calc.auciv(conc = 10, time = 0, c0 = 10, auc = NA_real_),
    structure(
      NA_real_,
      exclude = "AUC cannot be calculated with only one measured concentration"
    )
  )

  # pk.nca() on an IV bolus profile without a half-life keeps the input's own
  # exclude reason and PPANMETH (fallback reason does not appear)
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(10, 8, 4))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  co <- PKNCAconc(d_conc, conc ~ time | subject)
  do <- PKNCAdose(d_dose, dose ~ time | subject, route = "intravascular")
  intervals <- data.frame(
    start = 0, end = Inf,
    aucivinf.obs = TRUE, aucivinf.pred = TRUE,
    aumcivinf.obs = TRUE, aumcivinf.pred = TRUE
  )
  res <- suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
    co, do, intervals = intervals, options = list(auc.method = "linear")
  ))))
  expected_hl_excl <-
    "Too few points for half-life calculation (min.hl.points=3 with only 2 points)"
  for (param in c("aucivinf.obs", "aucivinf.pred", "aumcivinf.obs", "aumcivinf.pred")) {
    row <- res[res$PPTESTCD == param, , drop = FALSE]
    expect_true(is.na(row$PPORRES), info = param)
    expect_equal(row$exclude, expected_hl_excl, info = param)
    expect_equal(row$PPANMETH, "AUC: linear", info = param)
  }
})

test_that("pk.calc.auxciv.int() integrates the C0 profile directly without needing a predose trough", {
  # Positive predose sample (1, 10) with all-zero post-dose samples (13, 0) and
  # (14, 0) after an IV bolus at 12: c0 = 0 so the C0 profile is all zero.
  expected_zero <- structure(
    0,
    exclude = "DO NOT EXCLUDE",
    exclude_unused_args = c("lambda.z", "clast")
  )
  expect_identical(
    pk.calc.auciv.int(
      conc = c(10, 0, 0), time = c(1, 13, 14),
      start = 12, end = Inf, time.dose = c(0, 12),
      route = "intravascular", duration.dose = 0,
      auc.type = "AUCinf", lambda.z = NA
    ),
    expected_zero
  )
  expect_identical(
    pk.calc.aumciv.int(
      conc = c(10, 0, 0), time = c(1, 13, 14),
      start = 12, end = Inf, time.dose = c(0, 12),
      route = "intravascular", duration.dose = 0,
      auc.type = "AUCinf", lambda.z = NA
    ),
    expected_zero
  )

  # Two IV bolus doses with no concentration between them and none at start = 12:
  # the C0 profile starts from c0 = 12.5 at 12 and integrates cleanly without
  # needing to interpolate a predose trough at 12.
  res_last <- expect_no_warning(pk.calc.auciv.int(
    conc = c(10, 8, 4, 2), time = c(13, 14, 18, 24),
    start = 12, end = 24, time.dose = c(0, 12),
    route = "intravascular", duration.dose = 0
  ))
  expect_equal(
    as.numeric(res_last),
    as.numeric(pk.calc.auc.last(c(12.5, 10, 8, 4, 2), c(0, 1, 2, 6, 12))),
    tolerance = 1e-12
  )
  expect_identical(attr(res_last, "exclude_unused_args", exact = TRUE), "lambda.z")

  res_inf <- expect_no_warning(pk.calc.auciv.int(
    conc = c(10, 8, 4, 2), time = c(13, 14, 18, 24),
    start = 12, end = 36, time.dose = c(0, 12),
    route = "intravascular", duration.dose = 0,
    auc.type = "AUCinf", lambda.z = 0.2, clast = 2
  ))
  expect_equal(
    as.numeric(res_inf),
    as.numeric(pk.calc.auc.last(c(12.5, 10, 8, 4, 2), c(0, 1, 2, 6, 12))) +
      (2 / 0.2) * (1 - exp(-0.2 * 12)),
    tolerance = 1e-12
  )
  expect_null(attr(res_inf, "exclude_unused_args", exact = TRUE))
})

test_that("pk.calc.auciv_pbext honors conc.blq and conc.na in ... and rejects unknown args", {
  # conc.blq = "drop" drops time 0 (BLQ) so time 0 is absent -> NA
  expect_equal(
    pk.calc.auciv_pbext(
      c(0, 10, 5), 0:2, auc = 10, auciv = 20, conc.blq = "drop"
    ),
    structure(
      NA_real_,
      exclude = "Percent back-extrapolated requires a measured concentration at time 0"
    )
  )
  expect_equal(
    pk.calc.auciv_pbext(
      c(0, 10, 5), 0:2, auc = 10, auciv = 20, conc.blq = "keep"
    ),
    50
  )

  # conc.na = 5 keeps time 0 (imputed to 5), whereas conc.na = "drop" drops it
  expect_equal(
    pk.calc.auciv_pbext(
      c(NA_real_, 10, 5), 0:2, auc = 10, auciv = 20, conc.na = 5
    ),
    50
  )
  expect_equal(
    pk.calc.auciv_pbext(
      c(NA_real_, 10, 5), 0:2, auc = 10, auciv = 20, conc.na = "drop"
    ),
    structure(
      NA_real_,
      exclude = "Percent back-extrapolated requires a measured concentration at time 0"
    )
  )

  # Unknown or misspelled arguments in ... abort with suggestion
  err <- expect_error(
    pk.calc.auciv_pbext(
      c(0, 10, 5), 0:2, auc = 10, auciv = 20, conc_blq = "drop"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_match(conditionMessage(err), "did you mean `conc.blq`?", fixed = TRUE)

  expect_error(
    pk.calc.auciv_pbext(
      c(0, 10, 5), 0:2, auc = 10, auciv = 20, bogus_arg = 999
    ),
    class = "pknca_error_unknown_argument"
  )
})

# ============================================================================
# One rule for IV AUCs: bolus, infusion, steady state, multi-dose, BLQ, non-IV
# ============================================================================

auciv_test_analytic_conc <- function(t, dur, k = 0.15, t0 = 0) {
  s <- t - t0
  ifelse(
    s <= 0,
    0,
    if (dur == 0) {
      10 * exp(-k * s)
    } else {
      ifelse(
        s <= dur,
        10 * (1 - exp(-k * s)) / (k * dur),
        10 * (1 - exp(-k * dur)) / (k * dur) * exp(-k * (s - dur))
      )
    }
  )
}

auciv_test_run_profile <- function(times, conc, dose_times, dur, pars,
                                   start = 0, end = 24, dose = 100,
                                   route = "intravascular", options = list()) {
  d <- data.frame(ID = 1, t = times, c = conc)
  dd <- data.frame(ID = 1, t = dose_times, d = dose, dur = dur)
  iv <- data.frame(start = start, end = end)
  iv[pars] <- TRUE
  o <- suppressWarnings(PKNCAdata(
    PKNCAconc(d, c ~ t | ID),
    PKNCAdose(dd, d ~ t | ID, route = route, duration = "dur"),
    intervals = iv,
    options = options
  ))
  r <- as.data.frame(suppressMessages(suppressWarnings(pk.nca(o))))
  list(
    values = stats::setNames(r$PPORRES, r$PPTESTCD),
    exclude = stats::setNames(r$exclude, r$PPTESTCD)
  )
}

test_that("one rule for IV AUCs covers closed-form infusion, bolus, steady state, multi-dose, BLQ, and non-IV", {
  pars <- c(
    "auclast", "aucivlast", "aucall", "aucivall",
    "aucinf.obs", "aucivinf.obs", "aucinf.pred", "aucivinf.pred",
    "aumclast", "aumcivlast", "aumcall", "aumcivall",
    "aumcinf.obs", "aumcivinf.obs",
    "aucint.last", "aucivint.last", "aumcint.last", "aumcivint.last",
    "aucivpbext.last", "aucivpbext.all", "aucivpbext.inf.obs",
    "aucivpbext.int.last",
    "cl.last", "cl.iv.last", "cl.iv.inf.obs", "cl.ivint.last",
    "mrt.last", "mrt.iv.last", "mrt.iv.all", "mrt.iv.inf.obs",
    "mrt.ivint.last", "vss.iv.last", "vss.iv.all",
    "deg.fluc", "deg.fluc.iv"
  )
  t0 <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  tn <- t0[-1]
  t2 <- sort(c(t0, 24 + tn))

  # 1. Closed-form 2 h infusion with sample at t = 0
  r_inf0 <- auciv_test_run_profile(
    t0, auciv_test_analytic_conc(t0, 2), 0, 2, pars
  )$values
  expect_equal(r_inf0[["auclast"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf0[["aucivlast"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf0[["aucivall"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf0[["aucivinf.obs"]], 66.6022230988, tolerance = 1e-8)
  expect_equal(r_inf0[["aucivint.last"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf0[["aumcivlast"]], 446.7428920704, tolerance = 1e-8)
  expect_equal(r_inf0[["aucivpbext.last"]], 0)
  expect_equal(r_inf0[["aucivpbext.all"]], 0)
  expect_equal(r_inf0[["aucivpbext.inf.obs"]], 0)
  expect_equal(r_inf0[["aucivpbext.int.last"]], 0)
  expect_equal(r_inf0[["cl.iv.last"]], 1.5509189490, tolerance = 1e-8)
  expect_equal(r_inf0[["cl.iv.inf.obs"]], 1.5014513833, tolerance = 1e-8)
  expect_equal(r_inf0[["mrt.iv.last"]], 5.9286201664, tolerance = 1e-8)
  expect_equal(
    r_inf0[["mrt.iv.last"]],
    r_inf0[["aumcivlast"]] / r_inf0[["aucivlast"]] - 1,
    tolerance = 1e-12
  )
  expect_equal(r_inf0[["mrt.iv.last"]], r_inf0[["mrt.ivint.last"]], tolerance = 1e-12)
  expect_equal(r_inf0[["mrt.iv.all"]], 5.9286201664, tolerance = 1e-8)
  expect_equal(r_inf0[["mrt.iv.inf.obs"]], 6.6857605549, tolerance = 1e-8)
  expect_equal(r_inf0[["vss.iv.last"]], 9.1948093575, tolerance = 1e-8)
  expect_equal(r_inf0[["vss.iv.all"]], 9.1948093575, tolerance = 1e-8)
  expect_equal(r_inf0[["deg.fluc"]], 321.5759462230, tolerance = 1e-8)
  expect_equal(r_inf0[["deg.fluc.iv"]], r_inf0[["deg.fluc"]], tolerance = 1e-12)

  # 2. Closed-form 2 h infusion without a sample at t = 0
  r_inf_no0 <- auciv_test_run_profile(
    tn, auciv_test_analytic_conc(tn, 2), 0, 2, pars
  )$values
  expect_true(is.na(r_inf_no0[["auclast"]]))
  expect_equal(r_inf_no0[["aucivlast"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf_no0[["aucivall"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf_no0[["aucivinf.obs"]], 66.6022230988, tolerance = 1e-8)
  expect_equal(r_inf_no0[["aucivint.last"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf_no0[["mrt.iv.last"]], 5.9286201664, tolerance = 1e-8)
  expect_equal(r_inf_no0[["mrt.iv.last"]], r_inf_no0[["mrt.ivint.last"]], tolerance = 1e-12)
  expect_equal(r_inf_no0[["mrt.iv.all"]], 5.9286201664, tolerance = 1e-8)
  expect_equal(r_inf_no0[["vss.iv.last"]], 9.1948093575, tolerance = 1e-8)
  expect_equal(r_inf_no0[["aucivpbext.last"]], 0)

  # 3. Infusion at steady state with a trough at t = 0
  r_ss <- auciv_test_run_profile(
    t0, auciv_test_analytic_conc(t0, 2) + 1.5 * exp(-0.15 * t0), 0, 2, pars
  )$values
  expect_equal(r_ss[["auclast"]], 74.2075647340, tolerance = 1e-8)
  expect_equal(r_ss[["aucivlast"]], 74.2075647340, tolerance = 1e-8)
  expect_equal(r_ss[["aucivall"]], 74.2075647340, tolerance = 1e-8)
  expect_equal(r_ss[["aucivinf.obs"]], 76.6051230594, tolerance = 1e-8)
  expect_equal(r_ss[["aucivpbext.last"]], 0)
  expect_equal(r_ss[["mrt.iv.last"]], 5.8051726586, tolerance = 1e-8)
  expect_equal(
    r_ss[["mrt.iv.last"]],
    r_ss[["aumcivlast"]] / r_ss[["aucivlast"]] - 1,
    tolerance = 1e-12
  )
  expect_equal(r_ss[["mrt.iv.last"]], r_ss[["mrt.ivint.last"]], tolerance = 1e-12)
  expect_equal(r_ss[["deg.fluc"]], 303.7206115518, tolerance = 1e-8)
  expect_equal(r_ss[["deg.fluc.iv"]], r_ss[["deg.fluc"]], tolerance = 1e-12)

  # 4. Single IV bolus (unchanged from previous values; deg.fluc.iv matches
  # former deg.fluc) and BLQ at t = 0 (with keep and drop)
  r_bolus <- auciv_test_run_profile(
    tn, auciv_test_analytic_conc(tn, 0), 0, 0, pars
  )$values
  expect_equal(r_bolus[["aucivlast"]], 64.8450851702, tolerance = 1e-8)
  expect_equal(r_bolus[["aucivall"]], 64.8450851702, tolerance = 1e-8)
  expect_equal(r_bolus[["aucivinf.obs"]], 200 / 3, tolerance = 1e-8)
  expect_equal(r_bolus[["aucivint.last"]], 64.8450851702, tolerance = 1e-8)
  expect_equal(r_bolus[["aumcivlast"]], 388.5826118855, tolerance = 1e-8)
  expect_equal(r_bolus[["cl.iv.last"]], 1.5421369212, tolerance = 1e-8)
  expect_equal(r_bolus[["cl.iv.inf.obs"]], 1.5, tolerance = 1e-8)
  expect_equal(r_bolus[["mrt.iv.last"]], 5.9924759273, tolerance = 1e-8)
  expect_equal(r_bolus[["mrt.iv.inf.obs"]], 20 / 3, tolerance = 1e-8)
  expect_equal(r_bolus[["mrt.iv.last"]], r_bolus[["mrt.ivint.last"]], tolerance = 1e-12)
  expect_equal(r_bolus[["vss.iv.last"]], 9.2412183769, tolerance = 1e-8)
  expect_equal(r_bolus[["deg.fluc.iv"]], 333.2569349926, tolerance = 1e-8)

  r_bolus_blq0 <- auciv_test_run_profile(
    t0, c(0, auciv_test_analytic_conc(tn, 0)), 0, 0, pars
  )$values
  expect_equal(r_bolus_blq0[["aucivlast"]], 64.8450851702, tolerance = 1e-8)
  expect_equal(r_bolus_blq0[["aucivpbext.last"]], 3.8518604595, tolerance = 1e-8)
  expect_equal(r_bolus_blq0[["deg.fluc.iv"]], 343.3697960832, tolerance = 1e-8)

  r_inf_blq_drop <- auciv_test_run_profile(
    t0, auciv_test_analytic_conc(t0, 2), 0, 2,
    c("aucivlast", "aucivint.last"),
    options = list(conc.blq = "drop")
  )$values
  expect_equal(r_inf_blq_drop[["aucivlast"]], 64.4779019979, tolerance = 1e-8)
  expect_equal(r_inf_blq_drop[["aucivint.last"]], 64.4779019979, tolerance = 1e-8)

  r_bolus_blq_drop <- auciv_test_run_profile(
    t0, c(0, auciv_test_analytic_conc(tn, 0)), 0, 0,
    c("aucivlast", "aucivint.last"),
    options = list(conc.blq = "drop")
  )$values
  expect_equal(r_bolus_blq_drop[["aucivlast"]], 64.8450851702, tolerance = 1e-8)
  expect_equal(r_bolus_blq_drop[["aucivint.last"]], 64.8450851702, tolerance = 1e-8)

  # 5. Two boluses (back-extrapolates after each bolus)
  r_2b <- auciv_test_run_profile(
    t2,
    auciv_test_analytic_conc(t2, 0) + auciv_test_analytic_conc(t2, 0, t0 = 24),
    c(0, 24), 0, pars, end = 48
  )$values
  expect_equal(r_2b[["aucivlast"]], 131.4619794496, tolerance = 1e-8)
  expect_equal(r_2b[["aucivall"]], 131.4619794496, tolerance = 1e-8)
  expect_equal(r_2b[["aucivint.last"]], 131.4619794496, tolerance = 1e-8)
  expect_equal(r_2b[["aucivinf.obs"]], 400 / 3, tolerance = 1e-8)
  expect_equal(r_2b[["cl.iv.inf.obs"]], 1.5, tolerance = 1e-8)
  expect_equal(r_2b[["mrt.iv.last"]], 6.1542086914, tolerance = 1e-8)
  expect_equal(r_2b[["mrt.iv.last"]], r_2b[["mrt.ivint.last"]], tolerance = 1e-12)
  expect_equal(r_2b[["mrt.iv.inf.obs"]], 20 / 3, tolerance = 1e-8)
  expect_equal(r_2b[["vss.iv.last"]], 9.3627202590, tolerance = 1e-8)

  # 6. Two infusions (plain AUC, zero back-extrapolation)
  r_2i <- auciv_test_run_profile(
    t2,
    auciv_test_analytic_conc(t2, 2) + auciv_test_analytic_conc(t2, 2, t0 = 24),
    c(0, 24), 2, pars, end = 48
  )$values
  expect_equal(r_2i[["aucivlast"]], 131.0226967814, tolerance = 1e-8)
  expect_equal(r_2i[["aucivlast"]], r_2i[["auclast"]], tolerance = 1e-12)
  expect_equal(r_2i[["aucivint.last"]], 131.0226967814, tolerance = 1e-8)
  expect_equal(r_2i[["aucivpbext.last"]], 0)
  expect_equal(r_2i[["mrt.iv.last"]], 6.1030684024, tolerance = 1e-8)
  expect_equal(r_2i[["mrt.iv.last"]], r_2i[["mrt.ivint.last"]], tolerance = 1e-12)
  expect_equal(r_2i[["deg.fluc.iv"]], r_2i[["deg.fluc"]], tolerance = 1e-12)

  # 7. Loading bolus at t = 0 followed by 2 h infusion at t = 24
  r_li <- auciv_test_run_profile(
    t2,
    auciv_test_analytic_conc(t2, 0) + auciv_test_analytic_conc(t2, 2, t0 = 24),
    c(0, 24), c(0, 2), pars, end = 48
  )$values
  expect_equal(r_li[["aucivlast"]], 131.0953245288, tolerance = 1e-8)
  expect_equal(r_li[["aucivall"]], 131.0953245288, tolerance = 1e-8)
  expect_equal(r_li[["aucivint.last"]], 131.0953245288, tolerance = 1e-8)
  expect_equal(r_li[["mrt.iv.last"]], 6.0814589990, tolerance = 1e-8)
  expect_equal(r_li[["mrt.iv.last"]], r_li[["mrt.ivint.last"]], tolerance = 1e-12)
  expect_equal(r_li[["vss.iv.last"]], 9.2779190376, tolerance = 1e-8)
  expect_equal(r_li[["vss.iv.all"]], 9.2779190376, tolerance = 1e-8)

  # 8. Two boluses with middle BLQ at t = 12 and t = 24
  r_mid_blq <- auciv_test_run_profile(
    c(0, 1, 4, 12, 24, 25, 28, 36),
    c(0, 8, 2, 0, 0, 10, 4, 1),
    c(0, 24), c(0, 0),
    c("aucivlast", "aucivall", "aucivint.last"),
    end = 36
  )$values
  expect_equal(r_mid_blq[["aucivlast"]], 79.8055693412, tolerance = 1e-8)
  expect_equal(r_mid_blq[["aucivall"]], 79.8055693412, tolerance = 1e-8)
  expect_equal(r_mid_blq[["aucivint.last"]], 79.8055693412, tolerance = 1e-8)

  # 9. Extravascular (non-IV) dose returns NA as aucivint.* does
  r_ev <- auciv_test_run_profile(
    t0, auciv_test_analytic_conc(t0, 2), 0, 0,
    c("aucivlast", "aucivall", "aucivinf.obs", "aucivint.last",
      "aumcivlast", "aumcivall", "aumcivinf.obs"),
    route = "extravascular"
  )
  for (p in c("aucivlast", "aucivall", "aucivinf.obs", "aucivint.last",
              "aumcivlast", "aumcivall", "aumcivinf.obs")) {
    expect_identical(unname(r_ev$values[[p]]), NA_real_, info = p)
    expect_identical(
      unname(r_ev$exclude[[p]]),
      "The first dose in the interval is not an IV dose",
      info = p
    )
  }

  # 10. Degenerate inputs in dosing mode: empty, all-NA, single point, missing duration
  expect_identical(
    pk.calc.auciv(
      conc = numeric(0), time = numeric(0), auc = NA_real_,
      start = 0, end = 24, time.dose = 0, route = "intravascular",
      duration.dose = 2
    ),
    structure(
      NA_real_,
      exclude = "no concentration data before the dose after the interval",
      exclude_unused_args = "lambda.z",
      method = "AUC: lin up/log down"
    )
  )
  expect_identical(
    pk.calc.auciv(
      conc = c(NA_real_, NA_real_), time = c(1, 2), auc = NA_real_,
      start = 0, end = 24, time.dose = 0, route = "intravascular",
      duration.dose = 0
    ),
    structure(
      NA_real_,
      exclude = "No concentration after the IV bolus dose in the interval",
      exclude_unused_args = "lambda.z"
    )
  )
  expect_identical(
    pk.calc.auciv(
      conc = c(0, 8, 4), time = c(0, 1, 2), auc = 10,
      start = 0, end = 24, time.dose = 0, route = "intravascular",
      duration.dose = NA_real_
    ),
    structure(
      NA_real_,
      exclude = "dose duration is missing",
      exclude_unused_args = "lambda.z"
    )
  )
  expect_identical(
    pk.calc.aumciv(
      conc = 10, time = 0, aumc = NA_real_,
      start = 0, end = 24, time.dose = 0, route = "intravascular",
      duration.dose = 0
    ),
    structure(
      NA_real_,
      exclude = "AUC cannot be calculated with only one measured concentration",
      exclude_unused_args = "lambda.z",
      method = "AUC: lin up/log down"
    )
  )
})

auciv_test_two_bolus_conc <- function(t) {
  10 * exp(-0.15 * t) + ifelse(t > 24, 10 * exp(-0.15 * (t - 24)), 0)
}

test_that("IV AUCs extrapolate a gap before a later IV bolus with lambda.z and return NA without a half-life", {
  pars_no_inf <- c(
    "aucivlast", "aucivall", "aucivint.last", "aucivint.all",
    "aumcivlast", "aumcivall", "aumcivint.last", "aumcivint.all"
  )
  pars_auc_fin <- c(
    "aucivlast", "aucivall", "aucivint.last", "aucivint.all", "aucivint.inf.obs"
  )
  pars_aumc_fin <- c(
    "aumcivlast", "aumcivall", "aumcivint.last", "aumcivint.all",
    "aumcivint.inf.obs"
  )
  pars_inf <- c(
    "aucivinf.obs", "aucivint.inf.obs", "aumcivinf.obs", "aumcivint.inf.obs"
  )
  pars <- c(pars_no_inf, pars_inf)
  a <- c(1, 2, 4, 8, 12)
  b <- c(25, 26, 28, 32, 36, 48)
  expected_auc_0_48 <- 131.4619794496
  expected_aumc_0_48 <- 2386.5882099127
  expected_auc_inf <- 400 / 3
  expected_aumc_inf <- 2488.8888888889
  reason_24 <- paste0(
    "No concentration directly before the IV bolus dose at 24, ",
    "and no half-life to extrapolate to it"
  )

  # Sample at 24 h (predose trough): all estimators match truth without using
  # half-life for the gap
  t24 <- c(a, 24, b)
  r24 <- auciv_test_run_profile(
    t24, auciv_test_two_bolus_conc(t24), c(0, 24), 0, pars, end = 48
  )
  for (p in pars_auc_fin) {
    expect_equal(r24$values[[p]], expected_auc_0_48, tolerance = 1e-8, info = p)
  }
  for (p in pars_aumc_fin) {
    expect_equal(r24$values[[p]], expected_aumc_0_48, tolerance = 1e-6, info = p)
  }
  expect_equal(r24$values[["aucivinf.obs"]], expected_auc_inf, tolerance = 1e-8)
  expect_equal(r24$values[["aumcivinf.obs"]], expected_aumc_inf, tolerance = 1e-6)

  # Table of spec item 1: samples ending at 23.9, 23, and 12 h before the bolus
  # at 24 h, plus a post-bolus sample at 24 h; every estimator extrapolates the
  # gap with lambda.z and gives the exact same AUC and AUMC as at 24 h
  gap_cases <- list(
    at23.9 = list(
      t = c(a, 23.9, b),
      c = auciv_test_two_bolus_conc(c(a, 23.9, b))
    ),
    at23 = list(
      t = c(a, 23, b),
      c = auciv_test_two_bolus_conc(c(a, 23, b))
    ),
    at12 = list(
      t = c(a, b),
      c = auciv_test_two_bolus_conc(c(a, b))
    ),
    post24 = list(
      t = t24,
      c = 10 * exp(-0.15 * t24) +
        ifelse(t24 >= 24, 10 * exp(-0.15 * (t24 - 24)), 0)
    )
  )
  for (nm in names(gap_cases)) {
    res <- auciv_test_run_profile(
      gap_cases[[nm]]$t, gap_cases[[nm]]$c, c(0, 24), 0, pars, end = 48
    )
    for (p in pars_auc_fin) {
      expect_equal(
        res$values[[p]], expected_auc_0_48,
        tolerance = 1e-8, info = paste(nm, p)
      )
      expect_identical(unname(res$exclude[[p]]), NA_character_, info = paste(nm, p))
    }
    for (p in pars_aumc_fin) {
      expect_equal(
        res$values[[p]], expected_aumc_0_48,
        tolerance = 1e-6, info = paste(nm, p)
      )
      expect_identical(unname(res$exclude[[p]]), NA_character_, info = paste(nm, p))
    }
    expect_equal(
      res$values[["aucivinf.obs"]], expected_auc_inf,
      tolerance = 1e-8, info = nm
    )
    expect_equal(
      res$values[["aumcivinf.obs"]], expected_aumc_inf,
      tolerance = 1e-6, info = nm
    )
  }

  # Interval starting between two IV boluses (12 to 48 h, doses at 0 and 24 h):
  # the first dose inside [12, 48) is the IV bolus at 24 h, so all IV
  # estimators calculate 75.8152387 with predose at 24, post-bolus at 24 (via
  # half-life), and no sample at 24 (via half-life).
  expected_auc_12_48 <- 75.8152387109
  expected_aumc_12_48 <- 1238.0663532577
  r_from12 <- auciv_test_run_profile(
    t24, auciv_test_two_bolus_conc(t24), c(0, 24), 0, pars, start = 12, end = 48
  )
  r_from12_pb <- auciv_test_run_profile(
    t24,
    10 * exp(-0.15 * t24) + ifelse(t24 >= 24, 10 * exp(-0.15 * (t24 - 24)), 0),
    c(0, 24), 0, pars, start = 12, end = 48
  )
  r_from12_gap <- auciv_test_run_profile(
    c(a, b), auciv_test_two_bolus_conc(c(a, b)), c(0, 24), 0, pars,
    start = 12, end = 48
  )
  for (res_case in list(r_from12, r_from12_pb, r_from12_gap)) {
    for (p in pars_auc_fin) {
      expect_equal(res_case$values[[p]], expected_auc_12_48, tolerance = 1e-6, info = p)
      expect_identical(unname(res_case$exclude[[p]]), NA_character_, info = p)
    }
    for (p in pars_aumc_fin) {
      expect_equal(res_case$values[[p]], expected_aumc_12_48, tolerance = 1e-4, info = p)
      expect_identical(unname(res_case$exclude[[p]]), NA_character_, info = p)
    }
  }

  # Without a dose inside [start, end) (dose at 0, interval 12 to 24): NA with
  # "No IV dose in the interval"
  r_no_iv <- auciv_test_run_profile(
    t24, auciv_test_two_bolus_conc(t24), 0, 0, pars, start = 12, end = 24
  )
  for (p in pars) {
    expect_identical(unname(r_no_iv$values[[p]]), NA_real_, info = p)
    expect_identical(
      unname(r_no_iv$exclude[[p]]),
      "No IV dose in the interval",
      info = p
    )
  }

  # Extravascular dose at 0 followed by IV bolus at 24 in [0, 48): first dose
  # in the interval is not an IV dose
  r_ev_first <- auciv_test_run_profile(
    t24, auciv_test_two_bolus_conc(t24), c(0, 24), c(0, 0), pars,
    start = 0, end = 48, route = c("extravascular", "intravascular")
  )
  for (p in pars) {
    expect_identical(unname(r_ev_first$values[[p]]), NA_real_, info = p)
    expect_identical(
      unname(r_ev_first$exclude[[p]]),
      "The first dose in the interval is not an IV dose",
      info = p
    )
  }

  # Infusion at 0 (dur 2) followed by bolus at 24 without sample at 24:
  # all finite-interval AUC/AUMC estimators match *.inf.*
  t_ib <- c(0, 1, 2, 3, 4, 8, 12, 25, 26, 28, 32, 36, 48)
  c_ib <- auciv_test_analytic_conc(t_ib, 2) +
    auciv_test_analytic_conc(t_ib, 0, t0 = 24)
  r_ib <- auciv_test_run_profile(
    t_ib, c_ib, c(0, 24), c(2, 0), pars, end = 48
  )
  for (p in pars_auc_fin) {
    expect_equal(r_ib$values[[p]], 131.3458246794, tolerance = 1e-6, info = p)
    expect_equal(r_ib$values[[p]], r_ib$values[["aucivint.inf.obs"]], tolerance = 1e-12, info = p)
  }
  for (p in pars_aumc_fin) {
    expect_equal(r_ib$values[[p]], 2454.13877087, tolerance = 1e-4, info = p)
    expect_equal(r_ib$values[[p]], r_ib$values[["aumcivint.inf.obs"]], tolerance = 1e-12, info = p)
  }
  expect_equal(r_ib$values[["aucivinf.obs"]], 133.2254203897, tolerance = 1e-6)
  expect_equal(r_ib$values[["aumcivinf.obs"]], 2556.89205543, tolerance = 1e-4)

  # Bolus at 2 during 0-4 h infusion without sample at 2:
  # all finite-interval AUC/AUMC estimators extrapolate to 2 with lambda.z
  t_bd <- c(0, 0.5, 1, 2.25, 3, 4, 5, 6, 8, 12, 24)
  c_bd <- auciv_test_analytic_conc(t_bd, 4) +
    auciv_test_analytic_conc(t_bd, 0, t0 = 2)
  r_bd <- auciv_test_run_profile(
    t_bd, c_bd, c(0, 2), c(4, 0), pars, end = 24
  )
  for (p in pars_auc_fin) {
    expect_equal(r_bd$values[[p]], 127.1870435281, tolerance = 1e-6, info = p)
    expect_equal(r_bd$values[[p]], r_bd$values[["aucivint.inf.obs"]], tolerance = 1e-12, info = p)
  }
  for (p in pars_aumc_fin) {
    expect_equal(r_bd$values[[p]], 1001.79753835, tolerance = 1e-4, info = p)
    expect_equal(r_bd$values[[p]], r_bd$values[["aumcivint.inf.obs"]], tolerance = 1e-12, info = p)
  }
  expect_equal(r_bd$values[["aucivinf.obs"]], 132.1417597435, tolerance = 1e-6)
  expect_equal(r_bd$values[["aumcivinf.obs"]], 1153.74574636, tolerance = 1e-4)

  # Gap before second bolus with no half-life (only 2 points after 24 h):
  # NA with the missing-prebolus reason (plus the half-life failure reason in
  # pk.nca(), and the exact standalone reason in direct calls)
  t_nohl <- c(1, 2, 4, 8, 12, 25, 26)
  c_nohl <- auciv_test_two_bolus_conc(t_nohl)
  r_nohl <- auciv_test_run_profile(
    t_nohl, c_nohl, c(0, 24), 0, pars, end = 48
  )
  expected_nohl_exc <- paste0(
    "Too few points for half-life calculation (min.hl.points=3 with only 1 points); ",
    reason_24
  )
  for (p in pars) {
    expect_identical(unname(r_nohl$values[[p]]), NA_real_, info = p)
    expect_identical(unname(r_nohl$exclude[[p]]), expected_nohl_exc, info = p)
  }
  # Direct call with lambda.z = NA or non-positive gives the exact standalone reason
  for (bad_lz in list(NA_real_, 0, -0.1)) {
    direct_nohl <- pk.calc.auciv(
      conc = c_nohl, time = t_nohl, auc = NA_real_,
      start = 0, end = 48, time.dose = c(0, 24),
      route = c("intravascular", "intravascular"), duration.dose = c(0, 0),
      lambda.z = bad_lz
    )
    expect_identical(as.numeric(direct_nohl), NA_real_)
    expect_identical(attr(direct_nohl, "exclude", exact = TRUE), reason_24)
  }

  # BLQ at end of piece before second bolus (last sample before 24 is 0 at 12):
  # concentration before bolus is 0 and nothing is missing, even without a
  # half-life
  t_blq <- c(1, 2, 4, 12, 25, 26, 28, 32, 36, 48)
  c_blq <- c(8, 4, 2, 0, 10, 8, 5, 2.5, 1.2, 0.3)
  r_blq <- auciv_test_run_profile(
    t_blq, c_blq, c(0, 24), 0, pars, end = 48,
    options = list(auc.method = "linear")
  )
  for (p in c("aucivlast", "aucivall", "aucivint.last", "aucivint.all")) {
    expect_equal(r_blq$values[[p]], 96.65, tolerance = 1e-10, info = p)
  }
  for (p in c("aumcivlast", "aumcivall", "aumcivint.last", "aumcivint.all")) {
    expect_equal(r_blq$values[[p]], 1944, tolerance = 1e-10, info = p)
  }
  expect_equal(r_blq$values[["aucivinf.obs"]], 98.8185576014, tolerance = 1e-8)
  expect_equal(r_blq$values[["aumcivinf.obs"]], 2063.76623844, tolerance = 1e-6)

  # Same BLQ before second bolus with only 2 points after 24 h (no half-life):
  # non-inf estimators still succeed with no half-life exclusion (half-life
  # itself warns as for aucint.inf.*).
  # Piece 1 (bolus at 0, c0 = 16): linear AUC = 32, AUMC = 60.
  # Piece 2 (bolus at 24, c0 = 12.5): linear AUC = 20.25, AUMC = 504.
  t_blq_nohl <- c(1, 2, 4, 12, 25, 26)
  c_blq_nohl <- c(8, 4, 2, 0, 10, 8)
  iv_blq_nohl <- data.frame(start = 0, end = 26)
  iv_blq_nohl[pars_no_inf] <- TRUE
  blq_warns <- collect_conditions(
    pk.nca(suppressWarnings(PKNCAdata(
      PKNCAconc(data.frame(id = 1, t = t_blq_nohl, c = c_blq_nohl), c ~ t | id),
      PKNCAdose(data.frame(id = 1, t = c(0, 24), d = 100), d ~ t | id, route = "intravascular"),
      intervals = iv_blq_nohl,
      options = list(auc.method = "linear")
    ))),
    "warning"
  )
  expect_true(any(vapply(
    blq_warns$conditions, inherits, logical(1),
    what = "pknca_warning_halflife_too_few_points"
  )))
  res_blq_nohl <- as.data.frame(blq_warns$value, filter_requested = TRUE)
  val_blq_nohl <- stats::setNames(res_blq_nohl$PPORRES, res_blq_nohl$PPTESTCD)
  exc_blq_nohl <- stats::setNames(res_blq_nohl$exclude, res_blq_nohl$PPTESTCD)
  for (p in c("aucivlast", "aucivall", "aucivint.last", "aucivint.all")) {
    expect_equal(val_blq_nohl[[p]], 52.25, tolerance = 1e-10, info = p)
    expect_identical(unname(exc_blq_nohl[[p]]), NA_character_, info = p)
  }
  for (p in c("aumcivlast", "aumcivall", "aumcivint.last", "aumcivint.all")) {
    expect_equal(val_blq_nohl[[p]], 564, tolerance = 1e-10, info = p)
    expect_identical(unname(exc_blq_nohl[[p]]), NA_character_, info = p)
  }
})

auciv_test_run_hl_guard <- function(times, conc, dose_t, dur, end,
                                    params, exclude_hl = FALSE,
                                    lloq = NULL, options = list()) {
  d_c <- data.frame(id = 1L, time = times, conc = conc)
  if (exclude_hl) {
    d_c$excl_hl <- TRUE
  }
  d_d <- data.frame(id = 1L, time = dose_t, dose = 100, dur = dur)
  iv <- data.frame(start = 0, end = end)
  iv[params] <- TRUE
  conc_args <- list(data = d_c, formula = conc ~ time | id)
  if (exclude_hl) {
    conc_args$exclude_half.life <- "excl_hl"
  }
  if (!is.null(lloq)) {
    conc_args$lloq <- lloq
  }
  o_conc <- do.call(PKNCAconc, conc_args)
  o_dose <- PKNCAdose(
    d_d, dose ~ time | id, route = "intravascular", duration = "dur"
  )
  o_data <- suppressWarnings(PKNCAdata(
    o_conc, o_dose, intervals = iv, options = options
  ))
  pk.nca(o_data)
}

test_that("an unused half-life does not affect IV AUCs, derived parameters, methods, or exclusions", {
  check_params <- c(
    "aucivlast", "aucivall", "aucivint.last", "aucivint.all",
    "aumcivlast", "aumcivall", "aumcivint.last", "aumcivint.all",
    "cl.iv.last", "mrt.iv.last", "vss.iv.last", "cav.iv.last", "deg.fluc.iv",
    "cl.ivint.last", "mrt.ivint.last", "vss.ivint.last", "cav.ivint.last"
  )
  all_params <- c(check_params, "half.life", "span.ratio", "r.squared", "tmax")
  a <- c(1, 2, 4, 8, 12)
  b <- c(25, 26, 28, 32, 36, 48)
  c_1b <- auciv_test_analytic_conc(c(1, 2, 4, 8, 12, 24), 0)
  c_1b[5L] <- c_1b[5L] * 1.25
  c_1i <- auciv_test_analytic_conc(c(0, 1, 2, 4, 8, 12, 24), 2)
  c_1i[6L] <- c_1i[6L] * 1.25
  t_2b <- c(a, 24, b)
  c_2b <- auciv_test_two_bolus_conc(t_2b)
  c_2b[t_2b == 36] <- c_2b[t_2b == 36] * 1.25
  scenarios <- list(
    one_bolus = list(
      t = c(1, 2, 4, 8, 12, 24),
      c = c_1b,
      td = 0, dur = 0, end = 24
    ),
    infusion = list(
      t = c(0, 1, 2, 4, 8, 12, 24),
      c = c_1i,
      td = 0, dur = 2, end = 24
    ),
    two_boluses_with_trough = list(
      t = t_2b,
      c = c_2b,
      td = c(0, 24), dur = c(0, 0), end = 48
    )
  )

  for (nm in names(scenarios)) {
    sc <- scenarios[[nm]]
    # 1. Values, exclusions, and methods of requested parameters are identical
    #    with and without a calculable half-life (half.life itself warns when
    #    every point is excluded, as for aucint.inf.*).
    res_ok <- suppressWarnings(auciv_test_run_hl_guard(
      sc$t, sc$c, sc$td, sc$dur, sc$end, check_params, exclude_hl = FALSE
    ))
    c_nohl <- collect_conditions(
      auciv_test_run_hl_guard(
        sc$t, sc$c, sc$td, sc$dur, sc$end, check_params, exclude_hl = TRUE
      ),
      "warning"
    )
    expect_true(
      any(vapply(
        c_nohl$conditions, inherits, logical(1),
        what = "pknca_warning_halflife_too_few_points"
      )),
      info = nm
    )
    res_nohl <- c_nohl$value
    df_ok <- as.data.frame(res_ok, filter_requested = TRUE)
    df_nohl <- as.data.frame(res_nohl, filter_requested = TRUE)
    expect_equal(df_nohl$PPORRES, df_ok$PPORRES, info = nm)
    expect_identical(df_nohl$exclude, df_ok$exclude, info = nm)
    expect_identical(df_nohl$PPANMETH, df_ok$PPANMETH, info = nm)
    expect_true(all(is.na(df_ok$exclude)), info = nm)
    expect_false(
      any(grepl("Extrapolation: half-life", df_ok$PPANMETH, fixed = TRUE)),
      info = nm
    )

    # 2. Half-life QC rules exclude half.life without excluding check_params
    #    (both log-linear and Tobit rules), whereas exclude_nca_tmax_early()
    #    with a triggering limit excludes both half.life and check_params.
    res_full <- suppressWarnings(auciv_test_run_hl_guard(
      sc$t, sc$c, sc$td, sc$dur, sc$end, all_params, exclude_hl = FALSE
    ))
    hl_rules <- list(
      exclude_nca_span.ratio(min.span.ratio = 100),
      exclude_nca_min.hl.r.squared(min.hl.r.squared = 1),
      exclude_nca_min.hl.adj.r.squared(min.hl.adj.r.squared = 1)
    )
    for (rule in hl_rules) {
      ex_df <- as.data.frame(exclude(res_full, FUN = rule))
      expect_false(
        is.na(ex_df$exclude[ex_df$PPTESTCD == "half.life"]),
        info = nm
      )
      ex_chk <- ex_df[ex_df$PPTESTCD %in% check_params, , drop = FALSE]
      expect_true(all(is.na(ex_chk$exclude)), info = nm)
    }
    ex_tmax <- as.data.frame(exclude(
      res_full, FUN = exclude_nca_tmax_early(tmax_early = sc$end)
    ))
    expect_false(
      is.na(ex_tmax$exclude[ex_tmax$PPTESTCD == "half.life"]),
      info = nm
    )
    expect_true(
      all(!is.na(ex_tmax$exclude[ex_tmax$PPTESTCD %in% check_params])),
      info = nm
    )

    # Tobit half-life QC rules also exclude half.life and leave check_params untouched
    res_tobit <- suppressWarnings(auciv_test_run_hl_guard(
      sc$t, sc$c, sc$td, sc$dur, sc$end, all_params, exclude_hl = FALSE,
      lloq = 0.01, options = list(hl_method = "tobit")
    ))
    for (rule in list(
      exclude_nca_max.hl.tobit.residual(0),
      exclude_nca_max.hl.adj.tobit.residual(0)
    )) {
      ex_df <- as.data.frame(exclude(res_tobit, FUN = rule))
      expect_false(
        is.na(ex_df$exclude[ex_df$PPTESTCD == "half.life"]),
        info = nm
      )
      ex_chk <- ex_df[ex_df$PPTESTCD %in% check_params, , drop = FALSE]
      expect_true(all(is.na(ex_chk$exclude)), info = nm)
    }

    # 3. Filtering out half-life judging rows produces no missing-parameter
    #    warning for check_params
    res_filtered <- res_ok
    res_filtered$result <- res_filtered$result[
      !(res_filtered$result$PPTESTCD %in% c(
        "half.life", "span.ratio", "r.squared", "adj.r.squared",
        "tobit.residual", "adj.tobit.residual"
      )),
      ,
      drop = FALSE
    ]
    for (rule in list(
      exclude_nca_span.ratio(2),
      exclude_nca_min.hl.r.squared(0.9),
      exclude_nca_min.hl.adj.r.squared(0.9)
    )) {
      expect_no_warning(exclude(res_filtered, FUN = rule))
    }
  }

  # 4. When half-life WAS used (two boluses with a gap at 12..24 h),
  #    PPANMETH records "Extrapolation: half-life", while half-life QC rules
  #    still leave the IV AUCs to last/all and parameters calculated only from
  #    them untouched (as for aucint.* and aucivint.*), and filtering out
  #    span.ratio gives no missing-parameter warning for them.
  t_gap <- c(a, b)
  c_gap <- auciv_test_two_bolus_conc(t_gap)
  c_gap[t_gap == 36] <- c_gap[t_gap == 36] * 1.25
  res_gap <- suppressWarnings(auciv_test_run_hl_guard(
    t_gap, c_gap, c(0, 24), c(0, 0), 48, all_params, exclude_hl = FALSE
  ))
  df_gap <- as.data.frame(res_gap)
  for (p in c(
    "aucivlast", "aucivall", "aucivint.last", "aucivint.all",
    "aumcivlast", "aumcivall", "aumcivint.last", "aumcivint.all"
  )) {
    expect_match(
      df_gap$PPANMETH[df_gap$PPTESTCD == p],
      "Extrapolation: half-life",
      fixed = TRUE,
      info = p
    )
  }
  gap_rules <- list(
    list(fun = exclude_nca_span.ratio(min.span.ratio = 100), reason = "span.ratio < 100"),
    list(fun = exclude_nca_min.hl.r.squared(min.hl.r.squared = 1), reason = "r.squared < 1"),
    list(fun = exclude_nca_min.hl.adj.r.squared(min.hl.adj.r.squared = 1), reason = "adj.r.squared < 1")
  )
  for (gr in gap_rules) {
    ex_df <- as.data.frame(exclude(res_gap, FUN = gr$fun))
    ex_map <- stats::setNames(ex_df$exclude, ex_df$PPTESTCD)
    expect_identical(unname(ex_map[["half.life"]]), gr$reason)
    for (p in check_params) {
      expect_identical(unname(ex_map[[p]]), NA_character_, info = paste(gr$reason, p))
    }
  }

  # Tobit half-life QC rules also leave check_params untouched on a gap profile
  res_gap_tobit <- suppressWarnings(auciv_test_run_hl_guard(
    t_gap, c_gap, c(0, 24), c(0, 0), 48, all_params, exclude_hl = FALSE,
    lloq = 0.01, options = list(hl_method = "tobit")
  ))
  for (rule in list(
    exclude_nca_max.hl.tobit.residual(0),
    exclude_nca_max.hl.adj.tobit.residual(0)
  )) {
    ex_df <- as.data.frame(exclude(res_gap_tobit, FUN = rule))
    ex_chk <- ex_df[ex_df$PPTESTCD %in% check_params, , drop = FALSE]
    expect_true(all(is.na(ex_chk$exclude)))
    expect_false(is.na(ex_df$exclude[ex_df$PPTESTCD == "half.life"]))
  }

  # Filtering out span.ratio when only check_params are requested gives no
  # missing-parameter warning
  res_gap_only <- suppressWarnings(auciv_test_run_hl_guard(
    t_gap, c_gap, c(0, 24), c(0, 0), 48, check_params, exclude_hl = FALSE
  ))
  res_gap_only$result <- res_gap_only$result[
    res_gap_only$result$PPTESTCD != "span.ratio", , drop = FALSE
  ]
  expect_no_warning(exclude(res_gap_only, FUN = exclude_nca_span.ratio(2)))
})

test_that("direct pk.calc.auciv() and pk.calc.aumciv() validate mode, c0, and dots", {
  t_d <- c(1, 2, 4, 8)
  c_d <- c(8, 6, 3, 1)

  # start, end, route, or duration.dose without time.dose abort naming them
  expect_error(
    pk.calc.auciv(c_d, t_d, c0 = 10, auc = 20, start = 0),
    regexp = "`start` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_error(
    pk.calc.auciv(c_d, t_d, c0 = 10, auc = 20, end = 8),
    regexp = "`end` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_error(
    pk.calc.auciv(c_d, t_d, c0 = 10, auc = 20, route = "intravascular"),
    regexp = "`route` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_error(
    pk.calc.auciv(c_d, t_d, c0 = 10, auc = 20, duration.dose = 0),
    regexp = "`duration\\.dose` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_error(
    pk.calc.aumciv(c_d, t_d, c0 = 10, aumc = 20, start = 0, route = "intravascular"),
    regexp = "`start`, `route` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )

  # Non-NA c0 with time.dose aborts
  expect_error(
    pk.calc.auciv(
      c_d, t_d, c0 = 10, auc = NA_real_, time.dose = 0, route = "intravascular"
    ),
    class = "pknca_error_auciv_c0_with_time_dose"
  )
  expect_error(
    pk.calc.aumciv(
      c_d, t_d, c0 = 10, aumc = NA_real_, time.dose = 0, route = "intravascular"
    ),
    class = "pknca_error_auciv_c0_with_time_dose"
  )

  # Unknown dots with time.dose abort via assert_unknown_dots()
  expect_error(
    pk.calc.auciv(
      c_d, t_d, auc = NA_real_, time.dose = 0, route = "intravascular",
      conc.blgg = "keep"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    pk.calc.aumciv(
      c_d, t_d, aumc = NA_real_, time.dose = 0, route = "intravascular",
      bogus = 1
    ),
    class = "pknca_error_unknown_argument"
  )

  # method, conc.blq, and conc.na in ... take precedence over options
  val_lin_dots <- pk.calc.auciv(
    c_d, t_d, auc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, method = "linear",
    options = list(auc.method = "lin-log")
  )
  val_lin_opt <- pk.calc.auciv(
    c_d, t_d, auc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, options = list(auc.method = "linear")
  )
  expect_equal(as.numeric(val_lin_dots), 100 / 3, tolerance = 1e-10)
  expect_equal(val_lin_dots, val_lin_opt)
  expect_identical(attr(val_lin_dots, "method"), "AUC: linear")

  t_blq <- c(0, 1, 2, 4, 8)
  c_blq <- c(0, 8, 0, 2, 1)
  val_blq_keep <- pk.calc.auciv(
    c_blq, t_blq, auc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, method = "linear", conc.blq = "keep",
    options = list(conc.blq = "drop")
  )
  val_blq_opt <- pk.calc.auciv(
    c_blq, t_blq, auc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, method = "linear",
    options = list(conc.blq = "keep")
  )
  expect_equal(val_blq_keep, val_blq_opt)
  val_blq_drop <- pk.calc.auciv(
    c_blq, t_blq, auc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, method = "linear", conc.blq = "drop"
  )
  expect_false(isTRUE(all.equal(as.numeric(val_blq_keep), as.numeric(val_blq_drop))))

  c_na <- c(0, 8, NA_real_, 2, 1)
  val_na_0 <- pk.calc.auciv(
    c_na, t_blq, auc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, method = "linear", conc.na = 0,
    conc.blq = "keep", options = list(conc.na = "drop")
  )
  expect_equal(val_na_0, val_blq_keep)

  val_aumc_lin <- pk.calc.aumciv(
    c_d, t_d, aumc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, method = "linear",
    options = list(auc.method = "lin-log")
  )
  val_aumc_opt <- pk.calc.aumciv(
    c_d, t_d, aumc = NA_real_, time.dose = 0, route = "intravascular",
    duration.dose = 0, end = 8, options = list(auc.method = "linear")
  )
  expect_equal(val_aumc_lin, val_aumc_opt)
})

test_that("intervals starting before a single IV bolus or infusion integrate the pre-dose region cleanly", {
  auc_pars <- c(
    "aucivlast", "aucivall", "aucivinf.obs",
    "aucivint.last", "aucivint.all", "aucivint.inf.obs"
  )
  aumc_pars <- c(
    "aumcivlast", "aumcivall", "aumcivinf.obs",
    "aumcivint.last", "aumcivint.all", "aumcivint.inf.obs"
  )

  # Single bolus at 2 h in [0, 24), with and without a 0 sample at 0 h:
  # AUC equals the bolus at 0 h over 22 h, and mrt.iv equals it too
  t_ref <- c(1, 2, 4, 8, 12, 22)
  c_ref <- 10 * exp(-0.15 * t_ref)
  r_ref <- auciv_test_run_profile(
    t_ref, c_ref, 0, 0, c(auc_pars, aumc_pars, "mrt.iv.last", "mrt.iv.inf.obs"),
    start = 0, end = 22
  )
  r_no0 <- auciv_test_run_profile(
    t_ref + 2, c_ref, 2, 0, c(auc_pars, aumc_pars, "mrt.iv.last", "mrt.iv.inf.obs"),
    start = 0, end = 24
  )
  r_w0 <- auciv_test_run_profile(
    c(0, t_ref + 2), c(0, c_ref), 2, 0,
    c(auc_pars, aumc_pars, "mrt.iv.last", "mrt.iv.inf.obs"),
    start = 0, end = 24
  )
  for (p in auc_pars) {
    expect_equal(r_no0$values[[p]], r_ref$values[[p]], tolerance = 1e-12, info = p)
    expect_equal(r_w0$values[[p]], r_ref$values[[p]], tolerance = 1e-12, info = p)
    expect_identical(unname(r_no0$exclude[[p]]), NA_character_, info = p)
    expect_identical(unname(r_w0$exclude[[p]]), NA_character_, info = p)
  }
  expect_equal(r_no0$values[["mrt.iv.last"]], r_ref$values[["mrt.iv.last"]], tolerance = 1e-12)
  expect_equal(r_w0$values[["mrt.iv.last"]], r_ref$values[["mrt.iv.last"]], tolerance = 1e-12)
  expect_equal(r_no0$values[["mrt.iv.inf.obs"]], r_ref$values[["mrt.iv.inf.obs"]], tolerance = 1e-12)
  expect_equal(r_w0$values[["mrt.iv.inf.obs"]], r_ref$values[["mrt.iv.inf.obs"]], tolerance = 1e-12)

  # Without an earlier dose, no half-life is needed even with only 2 post-bolus
  # samples (too few for half-life)
  r_nohl <- auciv_test_run_profile(
    c(3, 4), 10 * exp(-0.15 * c(1, 2)), 2, 0,
    c("aucivlast", "aucivall", "aucivint.last", "aucivint.all"),
    start = 0, end = 4
  )
  expected_2pt <- 10 * (1 - exp(-0.3)) / 0.15
  for (p in c("aucivlast", "aucivall", "aucivint.last", "aucivint.all")) {
    expect_equal(r_nohl$values[[p]], expected_2pt, tolerance = 1e-8, info = p)
    expect_identical(unname(r_nohl$exclude[[p]]), NA_character_, info = p)
  }

  # Single infusion starting at 3 h in [0, 24): equals plain AUC and AUMC
  t_inf <- c(0, 3, 4, 5, 6, 8, 12, 24)
  c_inf <- auciv_test_analytic_conc(t_inf, 2, t0 = 3)
  r_inf <- auciv_test_run_profile(
    t_inf, c_inf, 3, 2,
    c(
      "auclast", "aucall", "aucinf.obs", "aumclast", "aumcall", "aumcinf.obs",
      "aucint.last", "aucint.all", "aucint.inf.obs",
      "aumcint.last", "aumcint.all", "aumcint.inf.obs",
      auc_pars, aumc_pars
    ),
    start = 0, end = 24
  )
  plain_pairs <- c(
    aucivlast = "auclast", aucivall = "aucall", aucivinf.obs = "aucinf.obs",
    aucivint.last = "aucint.last", aucivint.all = "aucint.all",
    aucivint.inf.obs = "aucint.inf.obs",
    aumcivlast = "aumclast", aumcivall = "aumcall", aumcivinf.obs = "aumcinf.obs",
    aumcivint.last = "aumcint.last", aumcivint.all = "aumcint.all",
    aumcivint.inf.obs = "aumcint.inf.obs"
  )
  for (iv_p in names(plain_pairs)) {
    expect_equal(
      r_inf$values[[iv_p]],
      r_inf$values[[plain_pairs[[iv_p]]]],
      tolerance = 1e-12,
      info = iv_p
    )
  }

  # Positive baseline before a single bolus at 2 h without an earlier dose:
  # concentration directly before the bolus is 0 when unmeasured (no half-life
  # needed)
  r_base <- pk.calc.auciv.int(
    conc = c(1, 10 * exp(-0.15), 10 * exp(-0.3)),
    time = c(0, 3, 4),
    start = 0, end = 4, time.dose = 2, route = "intravascular",
    duration.dose = 0, options = list(auc.method = "linear"),
    auc.type = "AUCinf", lambda.z = NA
  )
  # Piece 1 [0, 2]: linear triangle (1 + 0)/2 * 2 = 1;
  # Piece 2 [2, 4]: C0 = 10, linear trapezoids (10 + c3)/2 + (c3 + c4)/2
  c3 <- 10 * exp(-0.15)
  c4 <- 10 * exp(-0.3)
  expect_equal(
    as.numeric(r_base),
    1 + (10 + c3) / 2 + (c3 + c4) / 2,
    tolerance = 1e-10
  )

  # Gap before a later bolus in [12, 48) without a half-life returns NA with
  # the pre-bolus exclusion reason
  res_gap_nohl <- pk.calc.auciv(
    conc = auciv_test_two_bolus_conc(c(1, 2, 4, 8, 12, 25, 26)),
    time = c(1, 2, 4, 8, 12, 25, 26),
    start = 12, end = 48, time.dose = c(0, 24),
    route = c("intravascular", "intravascular"), duration.dose = c(0, 0),
    lambda.z = NA
  )
  expect_identical(
    res_gap_nohl,
    structure(
      NA_real_,
      exclude = paste0(
        "No concentration directly before the IV bolus dose at 24, ",
        "and no half-life to extrapolate to it"
      ),
      exclude_unused_args = "clast",
      method = "AUC: lin up/log down"
    )
  )
})

test_that("pk.calc.auciv_pbext() classifies doses in dosing mode and rejects missing time.dose", {
  pb_pars <- c(
    "aucivpbext.last", "aucivpbext.all",
    "aucivpbext.inf.obs", "aucivpbext.inf.pred",
    "aucivpbext.int.last", "aucivpbext.int.all"
  )
  single_bolus_reason <- paste0(
    "The percent back-extrapolated is calculated only for a single ",
    "IV bolus at the start of the interval"
  )

  # 1. Two infusions with a BLQ sample at the second dose: 0 with no warning
  t_2i <- c(0, 0.5, 1, 2, 3, 4, 8, 12, 24, 24.5, 25, 26, 27, 28, 32, 36, 48)
  c_2i <- auciv_test_analytic_conc(t_2i, 2, t0 = 0) +
    auciv_test_analytic_conc(t_2i, 2, t0 = 24)
  c_2i[t_2i == 24] <- 0
  r_2i <- auciv_test_run_profile(t_2i, c_2i, c(0, 24), c(2, 2), pb_pars, end = 48)
  for (p in pb_pars) {
    expect_equal(unname(r_2i$values[[p]]), 0, info = p)
    expect_identical(unname(r_2i$exclude[[p]]), NA_character_, info = p)
  }

  # 2. Bolus at 2 h in 0 to 24 h: NA with single-bolus reason
  t_late <- c(0, 2.5, 3, 4, 6, 10, 14, 24)
  c_late <- auciv_test_analytic_conc(t_late, 0, t0 = 2)
  r_late <- auciv_test_run_profile(t_late, c_late, 2, 0, pb_pars, end = 24)
  for (p in pb_pars) {
    expect_identical(unname(r_late$values[[p]]), NA_real_, info = p)
    expect_identical(unname(r_late$exclude[[p]]), single_bolus_reason, info = p)
  }

  # 3. Two boluses with a gap: NA with single-bolus reason
  t_2bg <- c(0, 0.5, 1, 2, 4, 8, 12, 24.5, 25, 26, 28, 36, 48)
  c_2bg <- auciv_test_analytic_conc(t_2bg, 0, t0 = 0) +
    auciv_test_analytic_conc(t_2bg, 0, t0 = 24)
  r_2bg <- auciv_test_run_profile(t_2bg, c_2bg, c(0, 24), c(0, 0), pb_pars, end = 48)
  for (p in pb_pars) {
    expect_identical(unname(r_2bg$values[[p]]), NA_real_, info = p)
    expect_identical(unname(r_2bg$exclude[[p]]), single_bolus_reason, info = p)
  }

  # 4. Two boluses without a gap (pre-bolus sample at 24): NA with single-bolus reason
  t_2bn <- c(0, 0.5, 1, 2, 4, 8, 12, 24, 24.5, 25, 26, 28, 36, 48)
  c_2bn <- auciv_test_analytic_conc(t_2bn, 0, t0 = 0) +
    auciv_test_analytic_conc(t_2bn, 0, t0 = 24)
  c_2bn[t_2bn == 24] <- auciv_test_analytic_conc(24, 0, t0 = 0)
  r_2bn <- auciv_test_run_profile(t_2bn, c_2bn, c(0, 24), c(0, 0), pb_pars, end = 48)
  for (p in pb_pars) {
    expect_identical(unname(r_2bn$values[[p]]), NA_real_, info = p)
    expect_identical(unname(r_2bn$exclude[[p]]), single_bolus_reason, info = p)
  }

  # 5. One infusion (with and without t = 0): 0 when auciv is calculated
  t_1i <- c(0, 0.5, 1, 2, 3, 4, 6, 8, 12, 24)
  c_1i <- auciv_test_analytic_conc(t_1i, 2, t0 = 0)
  r_1i <- auciv_test_run_profile(t_1i, c_1i, 0, 2, pb_pars, end = 24)
  r_1i_no0 <- auciv_test_run_profile(t_1i[-1L], c_1i[-1L], 0, 2, pb_pars, end = 24)
  for (p in pb_pars) {
    expect_equal(unname(r_1i$values[[p]]), 0, info = p)
    expect_identical(unname(r_1i$exclude[[p]]), NA_character_, info = p)
    expect_equal(unname(r_1i_no0$values[[p]]), 0, info = p)
    expect_identical(unname(r_1i_no0$exclude[[p]]), NA_character_, info = p)
  }

  # 6. One bolus at the start of the interval: unchanged
  t_1b <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  c_1b <- auciv_test_analytic_conc(t_1b, 0, t0 = 0)
  c_1b_blq <- c_1b
  c_1b_blq[1L] <- 0
  r_1b <- auciv_test_run_profile(t_1b, c_1b_blq, 0, 0, pb_pars, end = 24)
  expect_equal(unname(r_1b$values[["aucivpbext.last"]]), 3.8518604595, tolerance = 1e-8)
  expect_equal(unname(r_1b$values[["aucivpbext.int.last"]]), 3.8518604595, tolerance = 1e-8)
  expect_equal(unname(r_1b$values[["aucivpbext.inf.obs"]]), 3.7466132934, tolerance = 1e-8)
  expect_identical(unname(r_1b$exclude[["aucivpbext.last"]]), NA_character_)

  # 7. Doses for which the IV AUC is NA keep the IV AUC reason
  r_ev <- auciv_test_run_profile(
    t_1b, c_1b_blq, 0, 0, "aucivpbext.last", route = "extravascular", end = 24
  )
  expect_identical(unname(r_ev$values[["aucivpbext.last"]]), NA_real_)
  expect_identical(
    unname(r_ev$exclude[["aucivpbext.last"]]),
    "The first dose in the interval is not an IV dose"
  )
  r_nodose <- auciv_test_run_profile(
    t_1b, c_1b_blq, 0, 0, "aucivpbext.last", start = 4, end = 24
  )
  expect_identical(unname(r_nodose$values[["aucivpbext.last"]]), NA_real_)
  expect_identical(
    unname(r_nodose$exclude[["aucivpbext.last"]]),
    "No IV dose in the interval"
  )

  # 8. Direct calls: start/route/etc. without time.dose abort; dosing mode
  #    handles non-zero start, NA auciv on infusion, and empty/NA inputs
  expect_error(
    pk.calc.auciv_pbext(c(0, 10, 5), c(0, 1, 2), auc = 10, auciv = 20, start = 0),
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_error(
    pk.calc.auciv_pbext(
      c(0, 10, 5), c(0, 1, 2), auc = 10, auciv = 20, route = "intravascular"
    ),
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_equal(
    pk.calc.auciv_pbext(
      conc = c(0, 10, 5), time = c(24, 25, 26), auc = 10, auciv = 20,
      start = 24, end = 48, time.dose = c(0, 24),
      route = "intravascular", duration.dose = 0
    ),
    50
  )
  expect_identical(
    as.numeric(pk.calc.auciv_pbext(
      conc = c(0, 10, 5), time = c(0, 1, 2), auc = 10, auciv = NA_real_,
      start = 0, end = 24, time.dose = 0,
      route = "intravascular", duration.dose = 2
    )),
    NA_real_
  )
  expect_identical(
    pk.calc.auciv_pbext(
      conc = numeric(0), time = numeric(0), auc = NA_real_, auciv = NA_real_,
      start = 0, end = 24, time.dose = 0,
      route = "intravascular", duration.dose = 0, check = FALSE
    ),
    structure(NA_real_, exclude = auciv_pbext_no_t0_reason)
  )
})

test_that("no concentration between an earlier dose and a later IV bolus reports the between-dose reason", {
  # Bolus at 0, 2 h infusion at 20 h, bolus at 24 h, no sample in (20, 24]:
  # half-life is calculable (lambda.z = 0.15) but there is nothing after 20 to
  # extrapolate from.
  t20 <- c(0, 0.5, 1, 2, 4, 8, 12, 24.5, 25, 26, 28, 36, 48)
  c20 <- auciv_test_analytic_conc(t20, 0, t0 = 0) +
    auciv_test_analytic_conc(t20, 2, t0 = 20) +
    auciv_test_analytic_conc(t20, 0, t0 = 24)
  pars_t20 <- c(
    "lambda.z", "aucivlast", "aucivall", "aucivinf.obs",
    "aucivint.last", "aucivint.inf.obs", "aumcivlast", "mrt.iv.last"
  )
  r_t20 <- auciv_test_run_profile(
    t20, c20, c(0, 20, 24), c(0, 2, 0), pars_t20, end = 48
  )
  expect_equal(unname(r_t20$values[["lambda.z"]]), 0.15, tolerance = 1e-6)
  expected_reason <-
    "No concentration between the dose at 20 and the IV bolus dose at 24"
  for (p in setdiff(pars_t20, "lambda.z")) {
    expect_identical(unname(r_t20$values[[p]]), NA_real_, info = p)
    expect_identical(unname(r_t20$exclude[[p]]), expected_reason, info = p)
  }

  # Adding a sample at 21 h provides a point after the dose at 20 h to
  # extrapolate to the bolus at 24 h
  u20 <- sort(c(t20, 21))
  cu20 <- auciv_test_analytic_conc(u20, 0, t0 = 0) +
    auciv_test_analytic_conc(u20, 2, t0 = 20) +
    auciv_test_analytic_conc(u20, 0, t0 = 24)
  r_u20 <- auciv_test_run_profile(
    u20, cu20, c(0, 20, 24), c(0, 2, 0), c("lambda.z", "aucivlast"), end = 48
  )
  expect_equal(
    unname(r_u20$values[["aucivlast"]]),
    206.278518576673,
    tolerance = 1e-8
  )
  expect_identical(unname(r_u20$exclude[["aucivlast"]]), NA_character_)
})

test_that("pk.nca returns zero for an all-BLQ piece before a later IV bolus", {
  # IV infusion at t = 0 followed by IV bolus at t = 4; all samples before t = 4
  # are BLQ so [0, 4] contributes 0 and [4, 12] integrates from C0 = 160.
  d_conc <- data.frame(
    Subject = 1,
    time = c(0, 1, 2, 5, 6, 8, 10),
    conc = c(0, 0, 0, 80, 40, 10, 2.5)
  )
  d_dose <- data.frame(
    Subject = 1,
    time = c(0, 4),
    dose = c(100, 100),
    route = c("intravascular", "intravascular"),
    dur = c(1, 0)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  o_dose <- PKNCAdose(
    d_dose, dose ~ time | Subject,
    route = "route", duration = "dur"
  )
  ivl <- data.frame(
    start = 0, end = 12,
    aucivlast = TRUE, aucivint.last = TRUE, aumcivlast = TRUE
  )

  for (blq_opt in list(list(first = "keep", middle = "drop", last = "keep"), "drop")) {
    o_data <- PKNCAdata(
      o_conc, o_dose,
      intervals = ivl,
      options = list(auc.method = "linear", conc.blq = blq_opt)
    )
    o_res <-
      if (identical(blq_opt, "drop")) {
        # Dropping the t = 0 BLQ warns on plain auclast/aumclast dependencies
        suppressWarnings(
          pk.nca(o_data),
          classes = "pknca_warning_auc_before_first"
        )
      } else {
        pk.nca(o_data)
      }
    df <- as.data.frame(o_res)
    vals <- stats::setNames(df$PPORRES, df$PPTESTCD)
    excls <- stats::setNames(df$exclude, df$PPTESTCD)
    expect_equal(unname(vals[["aucivlast"]]), 242.5, tolerance = 1e-12)
    expect_equal(unname(vals[["aucivint.last"]]), 242.5, tolerance = 1e-12)
    expect_equal(unname(vals[["aumcivlast"]]), 1265, tolerance = 1e-12)
    expect_identical(unname(excls[["aucivlast"]]), NA_character_)
    expect_identical(unname(excls[["aucivint.last"]]), NA_character_)
    expect_identical(unname(excls[["aumcivlast"]]), NA_character_)
    if (is.list(blq_opt)) {
      # Plain AUMClast connects (2, 0) to (5, 400) rather than (4, 640)
      expect_equal(unname(vals[["aumclast"]]), 1345, tolerance = 1e-12)
    }
  }
})

test_that("pk.calc.aucivlast_sparse handles all-NA and empty concentrations on an IV infusion", {
  expect_warning(
    res_na <- pk.calc.aucivlast_sparse(
      conc = c(NA_real_, NA_real_),
      time = c(1, 2),
      subject = 1:2,
      start = 0, end = 12,
      time.dose = 0, route = "intravascular", duration.dose = 1
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_identical(as.numeric(res_na$aucivlast), NA_real_)
  expect_identical(as.numeric(res_na$aucivlast_se), NA_real_)
  expect_identical(as.numeric(res_na$aucivlast_df), NA_real_)
  expect_identical(
    attr(res_na, "exclude", exact = TRUE),
    "No data for AUC calculation"
  )

  expect_warning(
    expect_warning(
      res_empty <- pk.calc.aucivlast_sparse(
        conc = numeric(0),
        time = numeric(0),
        subject = integer(0),
        start = 0, end = 12,
        time.dose = 0, route = "intravascular", duration.dose = 1
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_identical(as.numeric(res_empty$aucivlast), NA_real_)
  expect_identical(as.numeric(res_empty$aucivlast_se), NA_real_)
  expect_identical(as.numeric(res_empty$aucivlast_df), NA_real_)
  expect_identical(
    attr(res_empty, "exclude", exact = TRUE),
    "No data for AUC calculation"
  )
})

test_that("IV AUC registration helpers reproduce the registered interval columns", {
  local_interval_cols()
  orig <- get.interval.cols()

  add_auciv_col(
    "aucivlast", "auc", FALSE, "AUClast", "auclast", "AUClast (IV dosing)",
    "AUClast, IV back-extrap C0", "AUCLST", "AUC to Last Nonzero Conc",
    fun_sparse = "pk.calc.aucivlast_sparse", tier = "common",
    formula = orig[["aucivlast"]]$formula
  )
  add_auciv_col(
    "aucivinf.obs", "auc", FALSE, "AUCinf", "aucinf.obs",
    "AUCinf,obs (IV dosing)", "AUCinf,obs, IV back-extrap C0",
    "AUCIFO", "AUC Infinity Obs", clast_param = "clast.obs",
    fun_sparse = "pk.calc.aucivinf.obs_sparse", tier = "common",
    formula = orig[["aucivinf.obs"]]$formula
  )
  add_auciv_col(
    "aucivint.last", "auc", TRUE, "AUClast", "aucint.last",
    "AUCint,last (IV dosing)", "AUCint,last, IV back-extrap C0",
    "AUCINT", "AUC from T1 to T2",
    formula = orig[["aucivint.last"]]$formula
  )
  add_auciv_col(
    "aucivint.all", "auc", TRUE, "AUCall", "aucint.all",
    "AUCint,all (IV dosing)", "AUCint,all, IV back-extrap C0",
    "AUCINT", "AUC from T1 to T2",
    formula = orig[["aucivint.all"]]$formula
  )
  add_auciv_col(
    "aumcivint.inf.obs", "aumc", TRUE, "AUCinf", "aumcint.inf.obs",
    "AUMCint,inf,obs (IV dosing)", "AUMCint,inf,obs, IV back-extrap C0",
    "AUMIVIIO", "AUMCint,inf,obs (IV dosing)", clast_param = "clast.obs"
  )
  add_auciv_sparse_companions(
    "aucivlast", "auc", "AUClast", "AUClast", "AUCIVLSE", "AUCIVLDF",
    auxciv_se_note_auc
  )
  add_auciv_pbext_col(
    "last", "last", "AUClast", "auclast", "aucivlast", "AUCIVPLT",
    "AUCbext (based on AUClast)", orig[["aucivpbext.last"]]$formula
  )

  after <- get.interval.cols()
  checked <- c(
    "aucivlast", "aucivlast_se", "aucivlast_df",
    "aucivinf.obs", "aucivint.last", "aucivint.all",
    "aumcivint.inf.obs", "aucivpbext.last"
  )
  for (nm in checked) {
    expect_identical(after[[nm]], orig[[nm]], info = nm)
  }
})
