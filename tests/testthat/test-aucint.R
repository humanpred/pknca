
# ============================================================================
# Basic Error Handling Tests
# ============================================================================
test_that("AUCint gives errors appropriately", {
  expect_error(
    pk.calc.aucint(conc = 1, time = 1),
    regexp = "One of `interval` or `start` and `end` must be given"
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, end = 1),
    regexp = "Both `start` and `end` or neither must be given"
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, start = 1),
    regexp = "Both `start` and `end` or neither must be given"
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, start = 1:2, end = 1),
    regexp = "Assertion on 'start' failed: Must have length 1."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, start = 1, end = 1:2),
    regexp = "Assertion on 'end' failed: Must have length 1."
  )
  
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, start = "A", end = 1),
    regexp = "Assertion on 'start' failed: Must be of type 'number', not 'character'."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, start = factor("A"), end = 1),
    regexp = "Assertion on 'start' failed: Must be of type 'number', not 'factor'."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, start = Inf, end = 1),
    regexp = "Assertion on 'start' failed: Must be finite."
  )
  
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, end = "A", start = 1),
    regexp = "Assertion on 'end' failed: Must be of type 'number', not 'character'."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, end = factor("A"), start = 1),
    regexp = "Assertion on 'end' failed: Must be of type 'number', not 'factor'."
  )
  
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, interval = 1:3),
    regexp = "Assertion on 'interval' failed: Must have length 2, but has length 3."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, interval = c("A", "B")),
    regexp = "Assertion on 'interval' failed: Must be of type 'numeric', not 'character'."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, interval = factor(c("A", "B"))),
    regexp = "Assertion on 'interval' failed: Must be of type 'numeric', not 'factor'."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, interval = c(Inf, 1)),
    regexp = "Assertion on 'interval' failed: Must be sorted."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, interval = c(-Inf, 1)),
    regexp = "Assertion on 'interval\\[1\\]' failed: Must be finite."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, interval = c(1, 1)),
    regexp = "Assertion on 'interval' failed: Contains duplicated values, position 2."
  )
  expect_error(
    pk.calc.aucint(conc = 1, time = 1, interval = c(1, 0)),
    regexp = "Assertion on 'interval' failed: Must be sorted."
  )
})

# ============================================================================
# Basic Equivalence Tests (no interpolation/extrapolation)
# ============================================================================
test_that("AUCint gives the same value when no interpolation/extrapolation is required", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ),
    info = "No interpolation/extrapolation is equivalent to normal AUC",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      start = 0, end = 3
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ),
    info = "Giving interval and start+end are the same, no interp/extrap (test 1)",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      start = 0, end = 2
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 2)
    ),
    info = "Giving interval and start+end are the same, no interp/extrap (test 2)",
    ignore_attr = "method"
  )
})

# ============================================================================
# Warning and NA Handling Tests
# ============================================================================
test_that("AUCint falls back to AUCall over a dose when the half-life is not estimable (#508)", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)

  over_dose <-
    pk.calc.aucint(
      conc = concdata$conc,
      time = concdata$time,
      interval = c(0, 4),
      time.dose = 1.5,
      lambda.z = NA,
      auc.type = "AUCinf"
    )
  # The dose at 1.5 is within the interval, so nothing is estimated there and
  # the measured concentrations on either side of it are integrated.  With no
  # half-life to extrapolate with, the region after tlast is AUCall, which is
  # AUClast because nothing was measured after tlast.
  expect_equal(
    as.numeric(over_dose),
    as.numeric(
      pk.calc.auc(
        conc = concdata$conc, time = concdata$time,
        interval = c(0, 3), auc.type = "AUCall"
      )
    )
  )
  expect_equal(
    attr(over_dose, "method"),
    c(
      "AUC: lin up/log down",
      "Interpolation: dose-aware",
      "Extrapolation: AUCall (half-life not estimable)"
    )
  )
  # The half-life was not used, so an exclusion of it does not reach the result
  expect_equal(attr(over_dose, "exclude"), "DO NOT EXCLUDE")
})

test_that("AUCint gives a warning and NA when it cannot interpolate or extrapolate a value", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)

  expect_warning(
    expect_warning(
      before_time <-
        pk.calc.aucint(
          conc = concdata$conc,
          time = concdata$time,
          interval = c(-1, 4),
          time.dose = c(-1.5, -0.5),
          lambda.z = 1,
          auc.type = "AUCinf"
        ),
      regexp = "Some interpolated/extrapolated concentration values are missing Time points with missing data are:  -1",
      info = "warned when the start of the interval falls between two doses"
    ),
    regexp = "Cannot interpolate between two doses or after a dose without a concentration after the first dose"
  )
  expect_equal(
    before_time,
    structure(
      NA_real_,
      exclude = paste(
        "Some interpolated/extrapolated concentration values are missing",
        "Time points with missing data are: ",
        "-1"
      )
    ),
    info = "When you cannot interpolate a point, you get NA with a reason"
  )

  expect_warning(
    expect_warning(
      before_time_na_lz <-
        pk.calc.aucint.last(
          conc = concdata$conc,
          time = concdata$time,
          interval = c(-1, 4),
          time.dose = c(-1.5, -0.5)
        ),
      class = "pknca_warning_missing_interpolated_concentrations",
      regexp = "may be due to interpolating or extrapolating over a dose with lambda\\.z=NA.*-1"
    ),
    class = "pknca_warning_interp_extrap_conc_dose"
  )
  expect_equal(
    before_time_na_lz,
    structure(
      NA_real_,
      exclude = paste(
        "Some interpolated/extrapolated concentration values are missing",
        "(may be due to interpolating or extrapolating over a dose with lambda.z=NA).",
        "Time points with missing data are: ",
        "-1"
      )
    )
  )
})

# ============================================================================
# AUC Type Tests (AUClast, AUCall, AUCinf)
# ============================================================================
test_that("AUCint respects auc.type and does the correct calculations for each AUC type", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  concdata_blq <- data.frame(conc = c(8, 4, 2, 1, 0), time = 0:4)
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3), auc.type = "AUClast"
    ),
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ),
    info = "Default AUC type is AUClast"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 4), auc.type = "AUCinf", clast = 1, lambda.z = log(2)
    ),
    pk.calc.auc(
      conc = c(concdata$conc, 0.5), time = c(concdata$time, 4),
      interval = c(0, 4)
    ),
    info = "AUCinf is traced",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 4), auc.type = "AUCinf", clast = 2, lambda.z = log(2)
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ) +
      pk.calc.auc(
        conc = c(2, 1), time = c(3, 4),
        interval = c(3, 4)
      ),
    info = "AUCinf is traced with clast respected",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 4), auc.type = "AUCinf", clast = 1, lambda.z = log(2) * 2
    ),
    pk.calc.auc(
      conc = c(concdata$conc, 0.25), time = c(concdata$time, 4),
      interval = c(0, 4)
    ),
    info = "AUCinf is traced with lambda.z respected",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 4), auc.type = "AUCinf", clast = 2, lambda.z = 2 * log(2)
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ) +
      pk.calc.auc(
        conc = c(2, 0.5), time = c(3, 4),
        interval = c(3, 4)
      ),
    info = "AUCinf is traced with clast and lambda.z respected",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3), auc.type = "AUCall"
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3), auc.type = "AUCall"
    ),
    info = "AUCall is the same as AUClast when no BLQ follow tlast (both AUCall)",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3), auc.type = "AUCall"
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3), auc.type = "AUClast"
    ),
    info = "AUCall is the same as AUClast when no BLQ follow tlast (test AUClast)",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 4), auc.type = "AUCall"
    ),
    pk.calc.auc(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 4), auc.type = "AUCall"
    ),
    info = "AUCall is the same the normal calculation when no interpolation/extrapolation happens",
    ignore_attr = "method"
  )
  
  # [3, 3.5] is a sub-segment of the observed [3, 4] AUCall triangle (1 -> 0),
  # so it integrates linearly (0.5 * (1 + 0.5) / 2 = 0.375) rather than as a
  # log-down AUClast segment.
  expect_equal(
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 3.5), auc.type = "AUCall"
    ),
    pk.calc.auc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3), auc.type = "AUClast"
    ) + 0.375,
    info = "AUCall traces correctly",
    ignore_attr = "method"
  )
})

# ============================================================================
# Dose Handling Tests
# ============================================================================
test_that("aucint respects doses", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  concdata_blq <- data.frame(conc = c(8, 4, 2, 1, 0), time = 0:4)
  time.dose_at <- 1
  time.dose_after_all <- 4.5
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 4), auc.type = "AUCall", time.dose = time.dose_at
    ),
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 4), auc.type = "AUCall"
    ),
    info = "Calculation with dosing at the same time as an observation causes no change.",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 4), auc.type = "AUCall", time.dose = time.dose_after_all
    ),
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 4), auc.type = "AUCall"
    ),
    info = "Calculation with dosing at a time after all observations causes no change.",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      time.dose = 5,
      interval = c(0, 4), auc.type = "AUCall"
    ),
    pk.calc.aucint(
      conc = concdata_blq$conc, time = concdata_blq$time,
      interval = c(0, 4), auc.type = "AUCall"
    ),
    info = "Calculation with dosing at a time after all observations causes no change.",
    ignore_attr = "method"
  )
})

# ============================================================================
# Infinite Interval Tests
# ============================================================================
test_that("aucint works with infinite intervals", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  expect_equal(
    pk.calc.aucint.last(conc = concdata$conc, time = concdata$time, start = 0, end = Inf),
    pk.calc.auc.last(conc = concdata$conc, time = concdata$time),
    info = "Simple AUClast = aucint.last",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint.all(conc = concdata$conc, time = concdata$time, start = 0, end = Inf),
    pk.calc.auc.all(conc = concdata$conc, time = concdata$time),
    info = "Simple AUCall = aucint.all",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint.inf.obs(
      conc = concdata$conc, time = concdata$time,
      start = 0, end = Inf,
      clast.obs = 1, lambda.z = log(2)
    ),
    pk.calc.auc.inf.obs(
      conc = concdata$conc, time = concdata$time,
      clast.obs = 1, lambda.z = log(2)
    ),
    info = "Simple AUCinf.obs = aucint.inf.obs",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aucint.inf.pred(
      conc = concdata$conc, time = concdata$time,
      start = 0, end = Inf,
      clast.pred = 2, lambda.z = log(2)
    ),
    pk.calc.auc.inf.pred(
      conc = concdata$conc, time = concdata$time,
      clast.pred = 2, lambda.z = log(2)
    ),
    info = "Simple AUCinf.pred = aucint.inf.pred",
    ignore_attr = "method"
  )
})

test_that("aucint.inf.pred works when the interval ends at infinity (#620)", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  lambda_z <- log(2)
  clast_pred <- 2
  clast_obs <- 1
  # Starting at 0.5 requires an interpolated concentration, which is the path
  # where the clast.pred concentration is added a second time at tlast.  With
  # nothing after tlast in the interval, that duplicate made tlast ambiguous.
  conc_start <- 8 * 2^-0.5
  # lin up/log down (the default) with a monotonically decreasing profile: the
  # log trapezoid for each segment plus clast.pred/lambda.z after tlast
  expected_pred <-
    (conc_start - 4) / log(conc_start / 4) * 0.5 +
    (4 - 2) / log(4 / 2) +
    (2 - 1) / log(2 / 1) +
    clast_pred / lambda_z
  auc_pred <-
    pk.calc.aucint.inf.pred(
      conc = concdata$conc, time = concdata$time,
      start = 0.5, end = Inf,
      clast.pred = clast_pred, lambda.z = lambda_z
    )
  expect_equal(as.numeric(auc_pred), expected_pred)
  expect_equal(
    attr(auc_pred, "method"),
    c(
      "AUC: lin up/log down",
      "Interpolation: not dose-aware (no dosing data)",
      "Extrapolation: half-life"
    )
  )

  # AUCinf,obs and AUCinf,pred differ only by the extrapolated tail
  auc_obs <-
    pk.calc.aucint.inf.obs(
      conc = concdata$conc, time = concdata$time,
      start = 0.5, end = Inf,
      clast.obs = clast_obs, lambda.z = lambda_z
    )
  expect_equal(as.numeric(auc_obs) - as.numeric(auc_pred), (clast_obs - clast_pred) / lambda_z)

  # An interval that ends far after tlast converges to the infinite interval
  expect_equal(
    as.numeric(
      pk.calc.aucint.inf.pred(
        conc = concdata$conc, time = concdata$time,
        start = 0.5, end = 200,
        clast.pred = clast_pred, lambda.z = lambda_z
      )
    ),
    expected_pred
  )

  # The same holds for AUMC
  aumc_pred <-
    pk.calc.aumcint.inf.pred(
      conc = concdata$conc, time = concdata$time,
      start = 0.5, end = Inf,
      clast.pred = clast_pred, lambda.z = lambda_z
    )
  aumc_obs <-
    pk.calc.aumcint.inf.obs(
      conc = concdata$conc, time = concdata$time,
      start = 0.5, end = Inf,
      clast.obs = clast_obs, lambda.z = lambda_z
    )
  # The AUMC weights by the time since the start of the interval
  tlast_since_start <- 3 - 0.5
  expect_equal(
    as.numeric(aumc_obs) - as.numeric(aumc_pred),
    (clast_obs - clast_pred) * tlast_since_start / lambda_z + (clast_obs - clast_pred) / lambda_z^2
  )
})

test_that("PKNCAdata rejects aucint.inf.obs and aucint.inf.pred with an infinite interval end", {
  d_conc <- data.frame(subject = 1, time = c(1, 2, 4, 8), conc = c(50, 40, 8, 2))
  d_dose <- data.frame(subject = 1, dose = 100, time = 0)
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  o_dose <- PKNCAdose(d_dose, dose~time|subject)
  err <-
    expect_error(
      PKNCAdata(
        o_conc, o_dose,
        intervals =
          data.frame(
            start = 0, end = Inf,
            aucint.inf.obs = TRUE, aucint.inf.pred = TRUE,
            lambda.z = TRUE, clast.obs = TRUE, clast.pred = TRUE
          )
      ),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aucint.inf.obs: use aucinf.obs instead",
      "  aucint.inf.pred: use aucinf.pred instead",
      sep = "\n"
    )
  )
})

# ============================================================================
# Check Argument Tests
# ============================================================================
test_that("aucint respects the check argument", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  expect_equal(
    pk.calc.aucint.last(conc = concdata$conc, time = concdata$time, start = 0, end = Inf),
    pk.calc.aucint.last(conc = concdata$conc, time = concdata$time, start = 0, end = Inf, check = FALSE)
  )
  
  baddata <- data.frame(
    conc = c(8, 4, 2, NA),
    time = c(0:2, NA)
  )
  expect_error(
    pk.calc.aucint.last(conc = baddata$conc, time = baddata$time, start = 0, end = Inf, check = FALSE)
  )
})

# ============================================================================
# All-Zero Concentration Tests
# ============================================================================
test_that("aucint works for all zero concentrations with interpolated or extrapolated concentrations", {
  expect_equal(
    pk.calc.aucint(conc = c(0, 0, 0, 0), time = 0:3, interval = c(0, 4)),
    structure(0, exclude = "DO NOT EXCLUDE")
  )
  
  expect_equal(
    pk.calc.aucint(conc = c(0, 0, 0, 0), time = 0:3, interval = c(0, 2.5)),
    structure(0, exclude = "DO NOT EXCLUDE")
  )
})

# ============================================================================
# Logarithmic Extrapolation Tests (#203)
# ============================================================================
test_that("aucint uses log extrapolation regardless of the interpolation method (#203)", {
  d_conc <-
    data.frame(
      conc = c(0, 1, 2, 0.75, 0.5, 0.2),
      time = c(0, 1, 2, 3, 4, 5)
    )
  lambda_z <- 0.661
  clast <- d_conc$conc[nrow(d_conc)]
  ctau_extrap <- clast*exp(-lambda_z*(6-5))
  
  aucinf_obs5_lin <-
    pk.calc.aucint.inf.obs(
      conc = d_conc$conc,
      time = d_conc$time,
      start = 0, end = 5,
      clast.obs = clast,
      lambda.z = lambda_z,
      options = list(auc.method="linear")
    )
  aucinf_obs6_lin <-
    pk.calc.aucint.inf.obs(
      conc = d_conc$conc,
      time = d_conc$time,
      start = 0, end = 6,
      clast.obs = clast,
      lambda.z = lambda_z,
      options = list(auc.method="linear")
    )
  aucinf_obs5_log <-
    pk.calc.aucint.inf.obs(
      conc = d_conc$conc,
      time = d_conc$time,
      start = 0, end = 5,
      clast.obs = clast,
      lambda.z = lambda_z,
      options = list(auc.method="lin up/log down")
    )
  aucinf_obs6_log <-
    pk.calc.aucint.inf.obs(
      conc = d_conc$conc,
      time = d_conc$time,
      start = 0, end = 6,
      clast.obs = clast,
      lambda.z = lambda_z,
      options = list(auc.method="lin up/log down")
    )
  
  # These are two ways of saying the same thing, the first is simpler logically,
  # the second is more directly mathematical.
  expect_equal(
    aucinf_obs6_lin - aucinf_obs5_lin,
    aucinf_obs6_log - aucinf_obs5_log,
    ignore_attr = TRUE
  )
  expect_equal(
    aucinf_obs6_lin,
    structure(
      as.numeric(aucinf_obs5_lin) + (6-5)*(clast-ctau_extrap)/log(clast/ctau_extrap),
      method =
        c(
          "AUC: linear",
          "Interpolation: not dose-aware (no dosing data)",
          "Extrapolation: half-life"
        )
    )
  )
})

# ============================================================================
# Half-Life NA Handling Tests (#450)
# ============================================================================
test_that("aucint.inf.pred is calculated without a half-life when it only interpolates (#450, #270)", {
  d_conc <-
    data.frame(
      time = c(0.00, 1.08, 2.08, 4.08, 6.08, 8.08, 13.90),
      conc = c(0.4, 0.8, 1.6, 1.9, 1.7, 1.2, 0.3)
    )
  intervals <- data.frame(start = 0, end = 12, aucint.inf.pred = TRUE)
  o_conc <- PKNCAconc(d_conc, conc ~ time)
  o_data <- PKNCAdata(o_conc, intervals = intervals)
  expect_warning(
    o_nca <- suppressMessages(pk.nca(o_data)),
    regexp = "Too few points for half-life calculation"
  )
  res <- as.data.frame(o_nca)
  row <- res[res$PPTESTCD %in% "aucint.inf.pred", ]
  # The interval ends before tlast (13.9), so the AUCinf extrapolation is never
  # reached and the missing half-life does not matter
  expect_equal(
    as.numeric(row$PPORRES),
    as.numeric(
      pk.calc.aucint.last(conc = d_conc$conc, time = d_conc$time, start = 0, end = 12)
    )
  )
  expect_true(grepl("Extrapolation: none", row$PPANMETH, fixed = TRUE))
  expect_equal(row$exclude, NA_character_)
})

test_that("aucint.inf.* falls back to AUCall when the half-life is not estimable (#508)", {
  # Concentrations rise to the end of the profile, so there is no terminal phase
  # to fit, and the interval reaches past tlast so the tail has to be
  # extrapolated somehow
  d_conc <- data.frame(time = 0:4, conc = c(0.4, 0.8, 1.6, 1.9, 0))
  intervals <-
    data.frame(
      start = 0, end = 5,
      aucint.inf.obs = TRUE, aucint.inf.pred = TRUE, aucint.all = TRUE
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time)
  o_data <- PKNCAdata(o_conc, intervals = intervals)
  expect_warning(
    o_nca <- suppressMessages(pk.nca(o_data)),
    regexp = "Too few points for half-life calculation"
  )
  res <- as.data.frame(o_nca)
  auc_all <- as.numeric(res$PPORRES[res$PPTESTCD %in% "aucint.all"])
  for (param in c("aucint.inf.obs", "aucint.inf.pred")) {
    row <- res[res$PPTESTCD %in% param, ]
    expect_equal(as.numeric(row$PPORRES), auc_all, info = param)
    expect_true(
      grepl("Extrapolation: AUCall (half-life not estimable)", row$PPANMETH, fixed = TRUE),
      info = param
    )
    # Nothing that was excluded went into the result (#270)
    expect_equal(row$exclude, NA_character_, info = param)
  }
})

test_that("all interval AUC/AUMC variants and derived parameters use the exact AUCall fallback when half-life is not estimable", {
  # Extravascular profile: rising to Tmax = 3 with BLQ at 4, so half-life is
  # not estimable and AUCall adds a non-zero triangle over [3, 4] (AUClast = 5,
  # AUCall = 7; AUMClast = 11, AUMCall = 17).
  d_conc_ev <- data.frame(subject = 1, time = c(0, 1, 2, 3, 4), conc = c(0, 1, 2, 4, 0))
  d_dose_ev <- data.frame(subject = 1, time = 0, dose = 100)
  intervals_ev <-
    data.frame(
      start = 0, end = 5,
      aucint.inf.obs = TRUE, aucint.inf.pred = TRUE,
      aumcint.inf.obs = TRUE, aumcint.inf.pred = TRUE,
      cl.int.inf.obs = TRUE, cl.int.inf.pred = TRUE,
      cav.int.inf.obs = TRUE, cav.int.inf.pred = TRUE,
      mrt.int.inf.obs = TRUE, mrt.int.inf.pred = TRUE,
      vss.int.inf.obs = TRUE, vss.int.inf.pred = TRUE,
      kel.int.inf.obs = TRUE, kel.int.inf.pred = TRUE,
      thalf.eff.int.inf.obs = TRUE, thalf.eff.int.inf.pred = TRUE,
      vz.int.inf.obs = TRUE, vz.int.inf.pred = TRUE
    )
  res_ev <-
    suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_conc_ev, conc ~ time | subject),
      PKNCAdose(d_dose_ev, dose ~ time | subject),
      intervals = intervals_ev
    ))))
  ev_val <- stats::setNames(res_ev$PPORRES, res_ev$PPTESTCD)
  ev_excl <- stats::setNames(res_ev$exclude, res_ev$PPTESTCD)
  ev_meth <- stats::setNames(res_ev$PPANMETH, res_ev$PPTESTCD)

  # Exact analytic AUCall fallback values for (0,0)-(1,1)-(2,2)-(3,4)-(4,0) on [0, 5]
  expected_ev <-
    c(
      aucint.inf.obs = 7,
      aucint.inf.pred = 7,
      aumcint.inf.obs = 17,
      aumcint.inf.pred = 17,
      cl.int.inf.obs = 100 / 7,
      cl.int.inf.pred = 100 / 7,
      cav.int.inf.obs = 7 / 5,
      cav.int.inf.pred = 7 / 5,
      mrt.int.inf.obs = 17 / 7,
      mrt.int.inf.pred = 17 / 7,
      vss.int.inf.obs = (100 / 7) * (17 / 7),
      vss.int.inf.pred = (100 / 7) * (17 / 7),
      kel.int.inf.obs = 7 / 17,
      kel.int.inf.pred = 7 / 17,
      thalf.eff.int.inf.obs = log(2) * 17 / 7,
      thalf.eff.int.inf.pred = log(2) * 17 / 7
    )
  for (param in names(expected_ev)) {
    expect_equal(ev_val[[param]], expected_ev[[param]], tolerance = 1e-12, info = param)
    expect_equal(ev_excl[[param]], NA_character_, info = param)
  }
  for (param in c("aucint.inf.obs", "aucint.inf.pred", "aumcint.inf.obs", "aumcint.inf.pred")) {
    expect_match(ev_meth[[param]], "Extrapolation: AUCall (half-life not estimable)", fixed = TRUE, info = param)
  }
  # vz.* depends directly on lambda.z and stays NA
  expect_true(is.na(ev_val[["vz.int.inf.obs"]]))
  expect_true(is.na(ev_val[["vz.int.inf.pred"]]))

  # IV bolus profile: declining first two points so C0 is back-extrapolated,
  # only 2 points after Tmax so half-life is not estimable, and BLQ at t = 4.
  d_conc_iv <- data.frame(subject = 1, time = c(0.5, 1, 2, 4), conc = c(10, 8, 9, 0))
  d_dose_iv <- data.frame(subject = 1, time = 0, dose = 100)
  intervals_iv <-
    data.frame(
      start = 0, end = 6,
      aucivint.all = TRUE, aumcivint.all = TRUE,
      aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE,
      aumcivint.inf.obs = TRUE, aumcivint.inf.pred = TRUE,
      cl.ivint.inf.obs = TRUE, cl.ivint.inf.pred = TRUE,
      cav.ivint.inf.obs = TRUE, cav.ivint.inf.pred = TRUE,
      mrt.ivint.inf.obs = TRUE, mrt.ivint.inf.pred = TRUE,
      vss.ivint.inf.obs = TRUE, vss.ivint.inf.pred = TRUE,
      kel.ivint.inf.obs = TRUE, kel.ivint.inf.pred = TRUE,
      thalf.eff.ivint.inf.obs = TRUE, thalf.eff.ivint.inf.pred = TRUE,
      vz.ivint.inf.obs = TRUE, vz.ivint.inf.pred = TRUE
    )
  res_iv <-
    suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_conc_iv, conc ~ time | subject),
      PKNCAdose(d_dose_iv, dose ~ time | subject, route = "intravascular"),
      intervals = intervals_iv
    ))))
  iv_val <- stats::setNames(res_iv$PPORRES, res_iv$PPTESTCD)
  iv_excl <- stats::setNames(res_iv$exclude, res_iv$PPTESTCD)
  iv_meth <- stats::setNames(res_iv$PPANMETH, res_iv$PPTESTCD)

  # AUCall and AUMCall with lin up/log down from C0 = 12.5 (back-extrapolated
  # from 10 and 8): log-down segments 0-0.5 and 0.5-1 with k = log(1.25)/0.5,
  # linear 1-2, and the AUCall triangle 2-4 to the BLQ point.  The linear AUMC
  # is the trapezoid of t*C.
  k_iv <- log(1.25) / 0.5
  auciv_all <- (12.5 - 10) / k_iv + (10 - 8) / k_iv + (8 + 9) / 2 + 9 * 2 / 2
  aumciv_all <-
    (12.5 * 0 - 10 * 0.5) / k_iv + (12.5 - 10) / k_iv^2 +
    (10 * 0.5 - 8 * 1) / k_iv + (10 - 8) / k_iv^2 +
    (8 * 1 + 9 * 2) / 2 +
    (9 * 2 + 0 * 4) / 2 * 2
  expect_equal(iv_val[["aucivint.all"]], auciv_all, tolerance = 1e-12)
  expect_equal(iv_val[["aumcivint.all"]], aumciv_all, tolerance = 1e-12)
  expected_iv <-
    c(
      aucivint.inf.obs = auciv_all,
      aucivint.inf.pred = auciv_all,
      aumcivint.inf.obs = aumciv_all,
      aumcivint.inf.pred = aumciv_all,
      cl.ivint.inf.obs = 100 / auciv_all,
      cl.ivint.inf.pred = 100 / auciv_all,
      cav.ivint.inf.obs = auciv_all / 6,
      cav.ivint.inf.pred = auciv_all / 6,
      mrt.ivint.inf.obs = aumciv_all / auciv_all,
      mrt.ivint.inf.pred = aumciv_all / auciv_all,
      vss.ivint.inf.obs = (100 / auciv_all) * (aumciv_all / auciv_all),
      vss.ivint.inf.pred = (100 / auciv_all) * (aumciv_all / auciv_all),
      kel.ivint.inf.obs = auciv_all / aumciv_all,
      kel.ivint.inf.pred = auciv_all / aumciv_all,
      thalf.eff.ivint.inf.obs = log(2) * aumciv_all / auciv_all,
      thalf.eff.ivint.inf.pred = log(2) * aumciv_all / auciv_all
    )
  for (param in names(expected_iv)) {
    expect_equal(iv_val[[param]], expected_iv[[param]], tolerance = 1e-12, info = param)
    expect_equal(iv_excl[[param]], NA_character_, info = param)
  }
  for (param in c("aucivint.inf.obs", "aucivint.inf.pred", "aumcivint.inf.obs", "aumcivint.inf.pred")) {
    expect_match(iv_meth[[param]], "Extrapolation: AUCall (half-life not estimable)", fixed = TRUE, info = param)
  }
  expect_true(is.na(iv_val[["vz.ivint.inf.obs"]]))
  expect_true(is.na(iv_val[["vz.ivint.inf.pred"]]))

  # Requesting interval AUCs/AUMCs with end = Inf in PKNCAdata() is refused
  intervals_inf <-
    data.frame(
      start = 0, end = Inf,
      aucint.inf.obs = TRUE, aucint.inf.pred = TRUE,
      aumcint.inf.obs = TRUE, aumcint.inf.pred = TRUE,
      aucivint.inf.obs = TRUE, aucivint.inf.pred = TRUE,
      aumcivint.inf.obs = TRUE, aumcivint.inf.pred = TRUE
    )
  err_inf <-
    expect_error(
      PKNCAdata(
        PKNCAconc(d_conc_iv, conc ~ time | subject),
        PKNCAdose(d_dose_iv, dose ~ time | subject, route = "intravascular"),
        intervals = intervals_inf
      ),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err_inf),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aucint.inf.obs: use aucinf.obs instead",
      "  aucint.inf.pred: use aucinf.pred instead",
      "  aumcint.inf.obs: use aumcinf.obs instead",
      "  aumcint.inf.pred: use aumcinf.pred instead",
      "  aucivint.inf.obs: use aucivinf.obs instead",
      "  aucivint.inf.pred: use aucivinf.pred instead",
      "  aumcivint.inf.obs: use aumcivinf.obs instead",
      "  aumcivint.inf.pred: use aumcivinf.pred instead",
      sep = "\n"
    )
  )
  # Direct calls with an infinite end and NA half-life stay NA
  direct_inf <-
    pk.calc.aucint.inf.obs(
      conc = d_conc_iv$conc, time = d_conc_iv$time,
      start = 0, end = Inf, lambda.z = NA_real_, clast.obs = 10
    )
  expect_true(is.na(direct_inf))
  expect_equal(attr(direct_inf, "exclude"), "the half-life is NA")
})
# ============================================================================
# AUMC Tests (parallel to AUC tests)
# ============================================================================
test_that("AUMCint functions work analogously to AUCint", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  # Test that aumcint.last works
  expect_true(
    is.numeric(pk.calc.aumcint.last(conc = concdata$conc, time = concdata$time, start = 0, end = Inf))
  )
  
  # Test that aumcint.all works
  expect_true(
    is.numeric(pk.calc.aumcint.all(conc = concdata$conc, time = concdata$time, start = 0, end = Inf))
  )
  
  # Test that aumcint.inf.obs works with lambda.z and clast
  expect_true(
    is.numeric(
      pk.calc.aumcint.inf.obs(
        conc = concdata$conc, time = concdata$time,
        start = 0, end = Inf,
        clast.obs = 1, lambda.z = log(2)
      )
    )
  )
  
  # Test that aumcint.inf.pred works with lambda.z and clast
  expect_true(
    is.numeric(
      pk.calc.aumcint.inf.pred(
        conc = concdata$conc, time = concdata$time,
        start = 0, end = Inf,
        clast.pred = 2, lambda.z = log(2)
      )
    )
  )
})

test_that("AUMCint gives the same value when no interpolation/extrapolation is required", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  expect_equal(
    pk.calc.aumcint(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ),
    pk.calc.aumc(
      conc = concdata$conc, time = concdata$time,
      interval = c(0, 3)
    ),
    info = "No interpolation/extrapolation is equivalent to normal AUMC",
    ignore_attr = "method"
  )
})

test_that("aumcint works with infinite intervals", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  expect_equal(
    pk.calc.aumcint.last(conc = concdata$conc, time = concdata$time, start = 0, end = Inf),
    pk.calc.aumc.last(conc = concdata$conc, time = concdata$time),
    info = "Simple AUMClast = aumcint.last",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aumcint.all(conc = concdata$conc, time = concdata$time, start = 0, end = Inf),
    pk.calc.aumc.all(conc = concdata$conc, time = concdata$time),
    info = "Simple AUMCall = aumcint.all",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aumcint.inf.obs(
      conc = concdata$conc, time = concdata$time,
      start = 0, end = Inf,
      clast.obs = 1, lambda.z = log(2)
    ),
    pk.calc.aumc.inf.obs(
      conc = concdata$conc, time = concdata$time,
      clast.obs = 1, lambda.z = log(2)
    ),
    info = "Simple AUMCinf.obs = aumcint.inf.obs",
    ignore_attr = "method"
  )
  
  expect_equal(
    pk.calc.aumcint.inf.pred(
      conc = concdata$conc, time = concdata$time,
      start = 0, end = Inf,
      clast.pred = 2, lambda.z = log(2)
    ),
    pk.calc.aumc.inf.pred(
      conc = concdata$conc, time = concdata$time,
      clast.pred = 2, lambda.z = log(2)
    ),
    info = "Simple AUMCinf.pred = aumcint.inf.pred",
    ignore_attr = "method"
  )
})

# ============================================================================
# Wrapper Function Tests (pk.calc.auxcint)
# ============================================================================
test_that("pk.calc.auxcint wrapper correctly delegates to AUC and AUMC functions", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  # Test that aucint uses auxcint with AUC integration functions
  auc_direct <- pk.calc.aucint(
    conc = concdata$conc, time = concdata$time,
    interval = c(0, 3)
  )
  
  auc_via_auxcint <- pk.calc.auxcint(
    conc = concdata$conc, time = concdata$time,
    interval = c(0, 3),
    fun_linear = aucintegrate_linear,
    fun_log = aucintegrate_log,
    fun_inf = aucintegrate_inf
  )
  
  expect_equal(auc_direct, auc_via_auxcint,
               info = "aucint should use auxcint wrapper with AUC integration functions"
  )
  
  # Test that aumcint uses auxcint with AUMC integration functions
  aumc_direct <- pk.calc.aumcint(
    conc = concdata$conc, time = concdata$time,
    interval = c(0, 3)
  )
  
  aumc_via_auxcint <- pk.calc.auxcint(
    conc = concdata$conc, time = concdata$time,
    interval = c(0, 3),
    fun_linear = aumcintegrate_linear,
    fun_log = aumcintegrate_log,
    fun_inf = aumcintegrate_inf
  )
  
  expect_equal(aumc_direct, aumc_via_auxcint,
               info = "aumcint should use auxcint wrapper with AUMC integration functions"
  )
})

# ============================================================================
# Dose-Aware vs Non-Dose-Aware Wrapper Function Tests
# ============================================================================
test_that("Dose-aware and non-dose-aware wrapper functions work correctly", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  # Test aucint.last (no dose)
  auc_no_dose <- pk.calc.aucint.last(
    conc = concdata$conc, time = concdata$time,
    start = 0, end = 4
  )
  expect_true(is.numeric(auc_no_dose))
  
  # Test aucint.last with dose at observation time
  auc_with_dose <- pk.calc.aucint.last(
    conc = concdata$conc, time = concdata$time,
    start = 0, end = 4,
    time.dose = 0  # Dose at observation time
  )
  expect_equal(auc_no_dose, auc_with_dose,
               ignore_attr = "method",
               info = "Dose at observation time should not affect AUC"
  )
  
  # Test aumcint.last (no dose)
  aumc_no_dose <- pk.calc.aumcint.last(
    conc = concdata$conc, time = concdata$time,
    start = 0, end = 4
  )
  expect_true(is.numeric(aumc_no_dose))
  
  # Test aumcint.all
  aumc_all <- pk.calc.aumcint.all(
    conc = concdata$conc, time = concdata$time,
    start = 0, end = 4
  )
  expect_true(is.numeric(aumc_all))
})

# ============================================================================
# Integration Function Tests
# ============================================================================
test_that("Integration functions are passed correctly through wrapper", {
  concdata <- data.frame(conc = c(8, 4, 2, 1), time = 0:3)
  
  # Test that auxcint can be called directly with different integration functions
  auc_result <- pk.calc.auxcint(
    conc = concdata$conc, time = concdata$time,
    interval = c(0, 3),
    fun_linear = aucintegrate_linear,
    fun_log = aucintegrate_log,
    fun_inf = aucintegrate_inf
  )
  
  aumc_result <- pk.calc.auxcint(
    conc = concdata$conc, time = concdata$time,
    interval = c(0, 3),
    fun_linear = aumcintegrate_linear,
    fun_log = aumcintegrate_log,
    fun_inf = aumcintegrate_inf
  )
  
  # AUC and AUMC should be different
  expect_false(auc_result == aumc_result)
  
  # Both should be positive numeric values
  expect_true(is.numeric(auc_result) && auc_result > 0)
  expect_true(is.numeric(aumc_result) && aumc_result > 0)
})

test_that("the *int.inf.* descriptions name the AUCinf extrapolation they use (#582)", {
  cols <- get.interval.cols()
  # The parameters themselves, not their deprecated names
  cols <- cols[!names(cols) %in% names(parameter_renames())]
  auc_inf <- grep("^aucint[.]inf[.]", names(cols), value = TRUE)
  aumc_inf <- grep("^aumcint[.]inf[.]", names(cols), value = TRUE)
  expect_equal(length(auc_inf), 2)
  expect_equal(length(aumc_inf), 2)
  auc_desc <- vapply(cols[auc_inf], FUN = function(x) x$desc, FUN.VALUE = character(1))
  aumc_desc <- vapply(cols[aumc_inf], FUN = function(x) x$desc, FUN.VALUE = character(1))
  expect_true(all(grepl("AUCinf,", auc_desc, fixed = TRUE)))
  expect_true(all(grepl("AUMCinf,", aumc_desc, fixed = TRUE)))
})

test_that("the `.dose` interval parameters are deprecated names of the dose-aware parameters (#539)", {
  current <-
    c(
      "aucint.last", "aucint.all", "aucint.inf.obs", "aucint.inf.pred",
      "aumcint.last", "aumcint.all", "aumcint.inf.obs", "aumcint.inf.pred"
    )
  historical <- paste0(current, ".dose")
  renames <- pknca_parameter_renames()
  expect_equal(renames$current[match(historical, renames$historical)], current)

  # Each name gives the same value as the parameter it now names, under the
  # name that was requested
  d_conc <- data.frame(conc = c(0, 4, 3, 2, 1, 0.5, 0.25), time = c(0, 1, 2, 4, 8, 12, 24))
  d_dose <- data.frame(dose = 1, time = 0)
  intervals <- data.frame(start = 0, end = 30)
  intervals[c(current, historical)] <- TRUE
  # The warning is given once per session for each set of deprecated names
  rlang::reset_warning_verbosity(
    paste(c("pknca_deprecated_renamed", sort(historical)), collapse = "_")
  )
  expect_warning(
    o_data <- PKNCAdata(PKNCAconc(d_conc, conc~time), PKNCAdose(d_dose, dose~time), intervals = intervals),
    class = "pknca_warning_deprecated_parameter"
  )
  result <- as.data.frame(pk.nca(o_data))
  value <- setNames(result$PPORRES, result$PPTESTCD)
  expect_equal(unname(value[historical]), unname(value[current]))
  expect_true(all(is.finite(value[historical])))
})

test_that("a missing dose time gives NA rather than interpolating at NA (#367, #539)", {
  conc <- 2^(0:-5)
  time <- 0:5
  # Every dose time unknown is what an analysis with no dosing data gives, so
  # the calculation falls back to not being dose-aware
  expect_equal(
    pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf, time.dose = NA_real_),
    pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf)
  )
  expect_equal(
    pk.calc.aumcint.last(conc = conc, time = time, start = 0, end = Inf, time.dose = NA_real_),
    pk.calc.aumcint.last(conc = conc, time = time, start = 0, end = Inf)
  )
  # Several unknown dose times are no more placeable than one
  expect_equal(
    pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf, time.dose = rep(NA_real_, 3)),
    pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf)
  )
  # One unknown dose time among known ones is a dose that cannot be placed
  expect_warning(
    auc_partial_na_dose <-
      pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf, time.dose = c(0, NA_real_)),
    regexp = "time.dose is NA"
  )
  expect_equal(auc_partial_na_dose, structure(NA_real_, exclude = "dose time is missing"))
  # A known dose time is still used
  expect_equal(
    pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf, time.dose = 0),
    pk.calc.aucint.last(conc = conc, time = time, start = 0, end = Inf),
    ignore_attr = "method"
  )
})

test_that("pk.nca calculates the interval parameters without dose data (#367, #539)", {
  d_conc <- data.frame(conc = 2^(0:-5), time = 0:5)
  o_conc <- PKNCAconc(d_conc, conc~time)
  int_params <- c("aucint.last", "aucint.all", "aumcint.last", "aumcint.all")
  d_interval <- data.frame(start = 0, end = 5)
  d_interval[int_params] <- TRUE
  o_data <- PKNCAdata(o_conc, intervals = d_interval)
  suppressMessages(suppressWarnings(o_nca <- pk.nca(o_data)))
  res <- as.data.frame(o_nca)
  # Dose awareness is the only method now, with a fallback when there are no
  # dose times to be aware of, so nothing is left uncalculated and the method
  # column says which was used
  expect_equal(sort(res$PPTESTCD), sort(int_params))
  expect_false(anyNA(res$PPORRES))
  expect_equal(res$exclude, rep(NA_character_, length(int_params)))
  expect_true(
    all(grepl("Interpolation: not dose-aware (no dosing data)", res$PPANMETH, fixed = TRUE))
  )
  # lin up/log down (the default) with conc halving every hour: each 1-hour
  # segment contributes (conc_k - conc_k/2)/log(2)
  expect_equal(
    as.numeric(res$PPORRES[res$PPTESTCD %in% "aucint.last"]),
    sum(2^(-1:-5)) / log(2)
  )
})

test_that("AUCint does not reach past the doses around the interval (#508)", {
  # Measurable through 7.59 hr, below the limit of quantification after that,
  # dosed again at 24.1 hr, and measurable again after that dose.  Integrating
  # 0 to 24 must not interpolate from 7.59 hr up to the 24.654 hr measurement,
  # which belongs to the next profile.
  d_conc <-
    data.frame(
      subject = 1,
      time = c(0, 0.5, 1, 2, 4, 7.59, 12, 16, 24, 24.654, 26, 30),
      conc = c(0, 3.5, 3.0, 2.4, 1.5, 0.8, 0, 0, 0, 1.2, 3.0, 1.8)
    )
  d_dose <- data.frame(subject = 1, time = c(0, 24.1), dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <-
    data.frame(
      start = 0, end = 24,
      auclast = TRUE, aucall = TRUE,
      aucint.last = TRUE, aucint.all = TRUE,
      aucint.inf.obs = TRUE,
      clast.obs = TRUE, lambda.z = TRUE
    )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)
  res <- as.data.frame(pk.nca(o_data))
  value <- function(x) as.numeric(res$PPORRES[res$PPTESTCD %in% x])

  # With the interval covering the whole dosing interval, each AUCint is the
  # AUC parameter whose extrapolation it uses
  expect_equal(value("aucint.last"), value("auclast"))
  expect_equal(value("aucint.all"), value("aucall"))
  # AUCinf extrapolates from clast with the half-life to the end of the interval
  expect_equal(
    value("aucint.inf.obs"),
    value("auclast") +
      value("clast.obs") / value("lambda.z") * (1 - exp(-value("lambda.z") * (24 - 7.59)))
  )
  expect_true(
    all(grepl("Interpolation: dose-aware", res$PPANMETH[res$PPTESTCD %in% "aucint.last"], fixed = TRUE))
  )
})

test_that("AUCint uses the profile the interval falls in, not the one before it (#508)", {
  # The second dosing interval only: measurements from the first must not be
  # interpolated into it
  conc <- c(0, 4, 2, 1, 0, 8, 4, 2)
  time <- c(0, 1, 2, 3, 4, 25, 26, 27)
  time.dose <- c(0, 24)
  second <-
    pk.calc.aucint.last(
      conc = conc, time = time, start = 24, end = 27, time.dose = time.dose
    )
  # Nothing was measured between the 4 hr sample and the dose at 24 hr, so the
  # concentration at the start of the interval is the pre-dose zero
  expect_equal(
    as.numeric(second),
    as.numeric(
      pk.calc.auc(
        conc = c(0, 8, 4, 2), time = c(24, 25, 26, 27),
        interval = c(24, 27), auc.type = "AUClast"
      )
    )
  )
})

test_that("AUCint is NA when nothing was measured before the dose after the interval (#508)", {
  # Every measurement is after the dose that follows the interval, so none of
  # them belongs to the profile being integrated
  expect_equal(
    pk.calc.aucint.last(
      conc = c(8, 4, 2), time = c(13, 14, 16),
      start = 0, end = 12, time.dose = c(0, 12)
    ),
    structure(
      NA_real_,
      exclude = "no concentration data before the dose after the interval"
    )
  )
})

test_that("aucint.inf.* is NA over an infinite interval without a half-life (#508)", {
  conc <- c(8, 4, 2, 1)
  time <- 0:3
  # An unbounded tail cannot fall back to AUCall, so there is nothing to report
  expect_equal(
    pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 0, end = Inf,
      clast.obs = 1, lambda.z = NA
    ),
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE
    )
  )
  expect_equal(
    pk.calc.aucint.inf.pred(
      conc = conc, time = time, start = 0, end = Inf,
      clast.pred = NA_real_, lambda.z = NA
    ),
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE
    )
  )
})

test_that("aucint is zero over an interval that is entirely after Tlast", {
  auc <-
    pk.calc.aucint.last(
      conc = c(0, 8, 4, 2, 0, 0, 0), time = 0:6,
      start = 4.5, end = 6
    )
  expect_equal(as.numeric(auc), 0)
  expect_true("Extrapolation: AUClast" %in% attr(auc, "method"))
})

test_that("a dose within the interval is integrated across, not estimated at (#508)", {
  # q12h with a gap around each dose, so there is no trough measurement to
  # integrate to.  Nothing is estimated inside the interval: the measured
  # concentrations on either side of the dose are integrated, which is what
  # auclast and aucall do over the same interval.
  d_conc <-
    data.frame(
      subject = 1,
      time = c(0, 1, 2, 6, 13, 14, 18, 25, 26, 30),
      conc = c(0, 10, 8, 4, 12, 9, 5, 13, 10, 6)
    )
  d_dose <- data.frame(subject = 1, time = c(0, 12, 24, 36), dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <-
    data.frame(
      start = 0, end = c(24, 36),
      auclast = TRUE, aucall = TRUE, aucint.last = TRUE, aucint.all = TRUE
    )
  res <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals))))
  value <- function(param, e) {
    as.numeric(res$PPORRES[res$PPTESTCD %in% param & res$end %in% e])
  }
  for (e in c(24, 36)) {
    expect_equal(value("aucint.last", e), value("auclast", e), info = paste("end =", e))
    expect_equal(value("aucint.all", e), value("aucall", e), info = paste("end =", e))
  }
})

test_that("a dose within the interval keeps the measured concentrations around it (#508)", {
  # Both profiles end with measurements below the limit of quantification.  The
  # dose at 12 hr is not a point to integrate to, so the interval is integrated
  # against one Tlast the way auclast and aucall are.
  d_conc <-
    data.frame(
      subject = 1,
      time = c(0, 1, 2, 6, 10, 12, 13, 14, 18, 22, 24),
      conc = c(0, 10, 8, 4, 0, 0, 12, 9, 5, 0, 0)
    )
  d_dose <- data.frame(subject = 1, time = c(0, 12, 24), dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <-
    data.frame(
      start = c(0, 12, 0), end = c(12, 24, 24),
      auclast = TRUE, aucall = TRUE, aucint.last = TRUE, aucint.all = TRUE
    )
  res <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals)))
  value <- function(param, s, e) {
    as.numeric(res$PPORRES[res$PPTESTCD %in% param & res$start %in% s & res$end %in% e])
  }
  # Each single-dose interval matches auclast and aucall.  Across [0, 24],
  # aucint.* cleans BLQ per dose profile so the 10 h and 12 h zeros end dose 1
  # and are kept (lin up/log down):
  #   [0, 12]: 5 + 2/log(1.25) + 16/log(2) = 37.0459609193 (last), + 8 = 45.0459609193 (all)
  #   [12, 24]: 6 + 3/log(4/3) + 16/log(1.8) = 43.6489600894 (last), + 10 = 53.6489600894 (all)
  #   [0, 24]: aucint.last = 45.0459609193 + 43.6489600894 = 88.6949210087
  #            aucint.all  = 45.0459609193 + 53.6489600894 = 98.6949210087
  # whereas auclast(0, 24) drops the 10 h and 12 h zeros (130.6949210087).
  for (i in seq_len(2)) {
    s <- c(0, 12)[i]
    e <- c(12, 24)[i]
    expect_equal(value("aucint.last", s, e), value("auclast", s, e), info = paste("end =", e))
    expect_equal(value("aucint.all", s, e), value("aucall", s, e), info = paste("end =", e))
  }
  expected_0_12_all <- 5 + 2 / log(10 / 8) + 16 / log(8 / 4) + 8
  expected_12_24_last <- 6 + 3 / log(12 / 9) + 16 / log(9 / 5)
  expect_equal(
    value("aucint.last", 0, 24),
    expected_0_12_all + expected_12_24_last,
    tolerance = 1e-10
  )
  expect_equal(
    value("aucint.all", 0, 24),
    expected_0_12_all + expected_12_24_last + 10,
    tolerance = 1e-10
  )
  expect_equal(
    value("auclast", 0, 24),
    expected_0_12_all - 8 + 56 - 6 + expected_12_24_last,
    tolerance = 1e-10
  )
})

test_that("the trough before a dose is extrapolated from the profile before it (#508)", {
  # The second dosing interval, with no pre-dose sample at 24 hr.  The
  # concentration there comes from the first profile's own Clast, not from the
  # Clast of the interval being calculated.
  conc <- c(0, 10, 6, 3, 1.5, 12, 7, 4)
  time <- c(0, 1, 2, 6, 12, 25, 26, 30)
  lambda_z <- log(2) / 6
  expect_equal(
    interp.extrap.conc.dose(
      conc = conc, time = time, time.out = 24, time.dose = c(0, 24),
      route.dose = "extravascular", duration.dose = 0, out.after = FALSE,
      auc.type = "AUCinf", clast = 4, lambda.z = lambda_z
    ),
    structure(1.5 * exp(-lambda_z * (24 - 12)), Method = "Extrapolation")
  )
})

test_that("pk.nca is not dose-aware when every dose time is NA (#539)", {
  # A one-sided dose formula gives dose amounts with no dose times
  d_conc <- data.frame(subject = 1, time = 0:5, conc = 2^(0:-5))
  d_dose <- data.frame(subject = 1, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ . | subject)
  o_data <-
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = 5, aucint.last = TRUE)
    )
  res <- as.data.frame(suppressMessages(suppressWarnings(pk.nca(o_data))))
  # lin up/log down (the default) with conc halving every hour: each 1-hour
  # segment contributes (conc_k - conc_k/2)/log(2)
  expect_equal(as.numeric(res$PPORRES), sum(2^(-1:-5)) / log(2))
  expect_true(
    grepl("Interpolation: not dose-aware (no dosing data)", res$PPANMETH, fixed = TRUE)
  )
  expect_equal(res$exclude, NA_character_)
})

test_that("aucint.inf.* estimate the concentration at start the same way wherever the interval ends", {
  # Doses at 0 and 12 with no sample at 12:  the concentration at 12 is
  # extrapolated with the half-life from the last measurement before the dose
  # at 12, whether the interval ends before Tlast (24) or at infinity.
  conc <- c(0, 5, 4, 3, 2, 5.5, 4.5, 3.2, 2.1, 1.1)
  time <- c(0, 1, 2, 4, 8, 13, 14, 16, 20, 24)
  lambda_z <- 0.15
  conc_start <- 2 * exp(-lambda_z * (12 - 8))
  for (fun in c("pk.calc.aucint.inf.obs", "pk.calc.aucint.inf.pred")) {
    args <- list(conc = conc, time = time, time.dose = c(0, 12), lambda.z = lambda_z)
    if (fun == "pk.calc.aucint.inf.obs") {
      args$clast.obs <- 1.1
    } else {
      args$clast.pred <- 1.1
    }
    auc_24 <- do.call(fun, c(args, list(start = 12, end = 24)))
    auc_inf <- do.call(fun, c(args, list(start = 12, end = Inf)))
    auc_12_20 <- do.call(fun, c(args, list(start = 12, end = 20)))
    auc_20_inf <- do.call(fun, c(args, list(start = 20, end = Inf)))
    # The concentration rises from 12 to 13, so that segment is linear
    expect_equal(
      as.numeric(auc_24),
      as.numeric(pk.calc.aucint.last(conc = conc, time = time, start = 12, end = 24, time.dose = c(0, 12))) +
        conc_start / 2,
      info = fun
    )
    expect_equal(as.numeric(auc_inf), as.numeric(auc_12_20) + as.numeric(auc_20_inf), info = fun)
    # The half-life was used, so the method says so and an exclusion of the
    # half-life applies
    expect_equal(attr(auc_24, "method")[3], "Extrapolation: half-life", info = fun)
    expect_null(attr(auc_24, "exclude"), info = fun)
  }
  # The same holds for AUMC.  Each AUMC is weighted by the time since the start
  # of its own interval, so the part after 20 is shifted back to 12.
  args <- list(conc = conc, time = time, time.dose = c(0, 12), lambda.z = lambda_z, clast.obs = 1.1)
  auc_20_inf <- do.call(pk.calc.aucint.inf.obs, c(args, list(start = 20, end = Inf)))
  expect_equal(
    as.numeric(do.call(pk.calc.aumcint.inf.obs, c(args, list(start = 12, end = Inf)))),
    as.numeric(do.call(pk.calc.aumcint.inf.obs, c(args, list(start = 12, end = 20)))) +
      as.numeric(do.call(pk.calc.aumcint.inf.obs, c(args, list(start = 20, end = Inf)))) +
      (20 - 12) * as.numeric(auc_20_inf)
  )
})

test_that("aucint.inf.* do not use the half-life for an interpolated start before Tlast", {
  # The start (1.5) is between measurements of one profile, so it is
  # interpolated, and the result does not depend on the half-life (#270)
  conc <- c(0, 5, 4, 3, 2, 5.5, 4.5, 3.2, 2.1, 1.1)
  time <- c(0, 1, 2, 4, 8, 13, 14, 16, 20, 24)
  auc <-
    pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 1.5, end = 16, time.dose = c(0, 12),
      lambda.z = 0.15, clast.obs = 1.1
    )
  expect_equal(
    as.numeric(auc),
    as.numeric(pk.calc.aucint.last(conc = conc, time = time, start = 1.5, end = 16, time.dose = c(0, 12)))
  )
  expect_equal(attr(auc, "method")[3], "Extrapolation: none")
  expect_equal(attr(auc, "exclude"), "DO NOT EXCLUDE")
})

test_that("lin-log aucint.inf.pred over an interval ending after Tlast is calculated (#720)", {
  d <- data.frame(
    ID = 1, time = c(0, 1, 2, 4, 8, 12, 24, 48),
    conc = c(0, 10, 8, 6, 4, 2.5, 1, 0.2)
  )
  o <- PKNCAdata(
    PKNCAconc(d, conc ~ time | ID),
    PKNCAdose(data.frame(ID = 1, time = 0, dose = 1), dose ~ time | ID),
    intervals = data.frame(start = 0, end = 72, aucint.inf.pred = TRUE),
    options = list(auc.method = "lin-log")
  )
  r <- as.data.frame(pk.nca(o))
  # Same as "lin up/log down": the profile only falls after Tmax
  expect_equal(r$PPORRES[r$PPTESTCD == "aucint.inf.pred"], 94.23102, tolerance = 1e-6)
})

test_that("aucint over an IV multiple-dose interval ending at the next dose does not warn", {
  conc <- c(9, 8, 6, 4, 2.8)
  time <- c(0.5, 1, 2, 4, 6)
  expect_no_warning(
    pk.calc.aucint.last(
      conc = conc, time = time, start = 0, end = 12,
      time.dose = c(0, 12), route = "intravascular", duration.dose = 0
    )
  )
})

test_that("the AUMC over an interval is weighted by the time since its start", {
  conc <- c(0, 5, 4, 3, 2, 1, 5.5, 4.5, 3.2, 2.1, 1.1)
  time <- c(0, 1, 2, 4, 8, 12, 13, 14, 16, 20, 24)
  # The second dosing interval alone, with time measured from its start
  aumc_second <- as.numeric(pk.calc.aumc(conc = conc[6:11], time = time[6:11] - 12))
  expect_equal(
    as.numeric(pk.calc.aumcint.last(conc = conc, time = time, start = 12, end = 24)),
    aumc_second
  )
  # The same profile with every time shifted gives the same AUMC
  expect_equal(
    as.numeric(pk.calc.aumcint.last(conc = conc, time = time + 100, start = 112, end = 124)),
    aumc_second
  )
  # Extrapolation to infinity takes Tlast from the start of the interval too
  lambda.z <- 0.1
  expect_equal(
    as.numeric(
      pk.calc.aumcint.inf.obs(
        conc = conc, time = time, start = 12, end = Inf, lambda.z = lambda.z, clast.obs = 1.1
      )
    ),
    as.numeric(pk.calc.aumc(conc = conc[6:11], time = time[6:11] - 12, lambda.z = lambda.z, auc.type = "AUCinf"))
  )
  # The AUC does not depend on the time origin
  expect_equal(
    as.numeric(pk.calc.aucint.last(conc = conc, time = time, start = 12, end = 24)),
    as.numeric(pk.calc.auc(conc = conc[6:11], time = time[6:11] - 12))
  )
})

test_that("the AUMC over an interval is weighted from its start when the start and end are interpolated or extrapolated", {
  conc <- c(0, 5, 4, 3, 2, 1, 5.5, 4.5, 3.2, 2.1, 1.1)
  time <- c(0, 1, 2, 4, 8, 12, 13, 14, 16, 20, 24)
  # Neither 10 nor 22 is a sample time, so both are interpolated (linearly,
  # with the linear trapezoidal rule)
  options <- list(auc.method = "linear")
  conc_10 <- 2 + (1 - 2) * (10 - 8) / (12 - 8)
  conc_22 <- 2.1 + (1.1 - 2.1) * (22 - 20) / (24 - 20)
  time_within <- c(10, 12, 13, 14, 16, 20, 22)
  conc_within <- c(conc_10, 1, 5.5, 4.5, 3.2, 2.1, conc_22)
  expect_equal(
    as.numeric(pk.calc.aumcint.last(conc = conc, time = time, start = 10, end = 22, options = options)),
    as.numeric(pk.calc.aumc(conc = conc_within, time = time_within - 10, method = "linear"))
  )
  # The `interval` calling form is the same
  expect_equal(
    pk.calc.aumcint.last(conc = conc, time = time, interval = c(10, 22), options = options),
    pk.calc.aumcint.last(conc = conc, time = time, start = 10, end = 22, options = options)
  )
  # An end after Tlast (24) is extrapolated with the half-life, and the
  # extrapolated segment from 24 to 30 is the integral of
  # (t - start) * clast * exp(-k * (t - 24))
  k <- 0.15
  start <- 12
  a <- 24 - start
  b <- 30 - start
  tail_aumc <- 1.1 / k * (a - b * exp(-k * (b - a))) + 1.1 / k^2 * (1 - exp(-k * (b - a)))
  expect_equal(
    as.numeric(
      pk.calc.aumcint.inf.obs(
        conc = conc, time = time, start = start, end = 30, lambda.z = k, clast.obs = 1.1
      )
    ),
    as.numeric(pk.calc.aumc(conc = conc[6:11], time = time[6:11] - start)) + tail_aumc
  )
})

test_that("aucint refuses a lambda.z or clast that it cannot use, naming the argument", {
  conc <- c(0, 6, 8, 6, 4, 2, 1)
  time <- c(0, 1, 2, 4, 8, 12, 24)
  expect_error(
    pk.calc.aucint.inf.obs(conc = conc, time = time, start = 0, end = 30, clast.obs = 1, lambda.z = numeric(0)),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z' failed: Must have length 1, but has length 0.",
    fixed = TRUE
  )
  expect_error(
    pk.calc.aucint.inf.obs(conc = conc, time = time, start = 0, end = 30, clast.obs = numeric(0), lambda.z = 0.1),
    class = "pknca_error_clast_invalid",
    regexp = "Assertion on 'clast.obs' failed: Must be one number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.aucint.inf.pred(conc = conc, time = time, start = 0, end = 30, clast.pred = c(1, 2), lambda.z = 0.1),
    class = "pknca_error_clast_invalid",
    regexp = "Assertion on 'clast.pred' failed",
    fixed = TRUE
  )
  # A missing lambda.z is not an error:  within the data the AUC is AUClast
  expected_last <- as.numeric(pk.calc.aucint.last(conc = conc, time = time, start = 0, end = 24))
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(conc = conc, time = time, start = 0, end = 24, clast.obs = 1, lambda.z = NA)),
    expected_last
  )
  # What gave a value still gives it:  AUClast does not use lambda.z
  expect_equal(
    as.numeric(pk.calc.aucint(conc = conc, time = time, start = 0, end = 24, auc.type = "AUClast", lambda.z = c(0.1, 0.2))),
    expected_last
  )
  expect_equal(
    as.numeric(pk.calc.aucint(conc = conc, time = time, start = 0, end = 24, auc.type = "AUClast", lambda.z = numeric(0))),
    expected_last
  )
})

# auclast, aumclast, aucint.last, and aumcint.last for one subject's interval,
# with the imputation `impute` (NA for none)
aucint_impute_results <- function(d_conc, d_dose, start, end, impute) {
  d_interval <-
    data.frame(start = start, end = end, auclast = TRUE, aumclast = TRUE, aucint.last = TRUE, aumcint.last = TRUE)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_data <-
    if (is.null(d_dose)) {
      PKNCAdata(o_conc, intervals = d_interval, impute = impute)
    } else {
      PKNCAdata(o_conc, PKNCAdose(d_dose, dose ~ time | id), intervals = d_interval, impute = impute)
    }
  res <- as.data.frame(pk.nca(o_data))
  stats::setNames(res$PPORRES, res$PPTESTCD)[c("auclast", "aumclast", "aucint.last", "aumcint.last")]
}

test_that("aucint and aumcint use the interval's imputed concentration at its start", {
  # The trough is drawn 3 minutes before the dose, so nothing is measured at the
  # start of the interval
  d_conc <- data.frame(id = 1, time = c(-0.05, 1, 2, 4, 8, 12, 24), conc = c(1, 6, 8, 6, 4, 2.5, 1))
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  # The same profile with the trough at the start
  d_conc_at_start <- d_conc
  d_conc_at_start$time[1] <- 0
  expected_auc <- as.numeric(pk.calc.auc.last(conc = d_conc_at_start$conc, time = d_conc_at_start$time))
  expected_aumc <- as.numeric(pk.calc.aumc.last(conc = d_conc_at_start$conc, time = d_conc_at_start$time))
  for (current_impute in c("start_predose", "start_cmin", "start_predose,start_cmin")) {
    res <- aucint_impute_results(d_conc, d_dose, start = 0, end = 24, impute = current_impute)
    expect_equal(res[["aucint.last"]], expected_auc, tolerance = 1e-12, info = current_impute)
    expect_equal(res[["aucint.last"]], res[["auclast"]], tolerance = 1e-12, info = current_impute)
    expect_equal(res[["aumcint.last"]], expected_aumc, tolerance = 1e-12, info = current_impute)
    expect_equal(res[["aumcint.last"]], res[["aumclast"]], tolerance = 1e-12, info = current_impute)
  }
  # Without a dose table, the start is the imputed one rather than an
  # interpolation from the sample before it
  res_no_dose <- aucint_impute_results(d_conc, NULL, start = 0, end = 24, impute = "start_predose")
  expect_equal(res_no_dose[["aucint.last"]], expected_auc, tolerance = 1e-12)

  # Without imputation, the group's data are used as they are:  the dose-aware
  # estimate at the start.  auclast and aumclast each warn that the interval
  # starts before the first measurement.
  expect_warning(
    expect_warning(
      res_none <- aucint_impute_results(d_conc, d_dose, start = 0, end = 24, impute = NA_character_),
      class = "pknca_warning_auc_before_first"
    ),
    class = "pknca_warning_auc_before_first"
  )
  expect_equal(
    res_none[["aucint.last"]],
    as.numeric(pk.calc.aucint.last(conc = d_conc$conc, time = d_conc$time, start = 0, end = 24, time.dose = 0)),
    tolerance = 1e-12
  )
  expect_true(is.na(res_none[["auclast"]]))
})

test_that("aucint uses the imputed start at steady state and the data after the interval for its end", {
  d_conc <-
    data.frame(
      id = 1,
      time = c(0, 1, 2, 4, 8, 12, 23.95, 25, 26, 28, 32, 36, 48),
      conc = c(0, 6, 8, 6, 4, 2.5, 1, 7, 9, 7, 5, 3, 1.2)
    )
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  res <- aucint_impute_results(d_conc, d_dose, start = 24, end = 48, impute = "start_predose,start_cmin")
  expect_equal(res[["aucint.last"]], res[["auclast"]], tolerance = 1e-12)
  expect_equal(res[["aumcint.last"]], res[["aumclast"]], tolerance = 1e-12)
  # The interval ending between samples interpolates its end from the sample
  # after it, which is outside the imputed interval
  res_mid <- aucint_impute_results(d_conc, d_dose, start = 24, end = 30, impute = "start_predose")
  imputed_conc <- c(1, 7, 9, 7, 5)
  imputed_time <- c(24, 25, 26, 28, 32)
  expect_equal(
    res_mid[["aucint.last"]],
    as.numeric(pk.calc.aucint.last(conc = imputed_conc, time = imputed_time, start = 24, end = 30, time.dose = 24)),
    tolerance = 1e-12
  )
})

test_that("the group's data within the interval are replaced by the imputed data", {
  # The imputation adds the start, so the samples before it are not used
  ret <-
    impute_group_data(
      group = list(conc = c(5, 1, 6, 8, NA, 3), time = c(-1, -0.05, 1, 2, NA, 30), volume = NULL),
      imputed = list(conc = c(1, 6, 8), time = c(0, 1, 2), volume = NULL),
      start = 0, end = 24
    )
  expect_equal(ret, list(conc = c(1, 6, 8, 3, NA), time = c(0, 1, 2, 30, NA)))
  # So does an imputation that changes a measured start
  ret_changed <-
    impute_group_data(
      group = list(conc = c(5, 2, 6, 8), time = c(-1, 0, 1, 2)),
      imputed = list(conc = c(0, 6, 8), time = c(0, 1, 2)),
      start = 0, end = 24
    )
  expect_equal(ret_changed, list(conc = c(0, 6, 8), time = c(0, 1, 2)))
  # An imputation that leaves the start as measured, or has none, keeps them
  ret_same <-
    impute_group_data(
      group = list(conc = c(5, 2, 6, 8, 3), time = c(-1, 0, 1, 2, 24)),
      imputed = list(conc = c(2, 6, 8), time = c(0, 1, 2)),
      start = 0, end = 24
    )
  expect_equal(ret_same, list(conc = c(5, 2, 6, 8), time = c(-1, 0, 1, 2)))
  ret_none <-
    impute_group_data(
      group = list(conc = c(5, 6, 8, 3), time = c(-1, 1, 2, 24)),
      imputed = list(conc = c(6, 8), time = c(1, 2)),
      start = 0, end = 24
    )
  expect_equal(ret_none, list(conc = c(5, 6, 8), time = c(-1, 1, 2)))
  # The urine volume and collection duration follow their observation, and an
  # added observation has the values imputation gave it
  ret_urine <-
    impute_group_data(
      group = list(conc = c(4, 3, 2), time = c(6, 12, 30), volume = c(100, 200, 300), duration.conc = c(6, 6, 18)),
      imputed = list(conc = c(0, 4, 3), time = c(0, 6, 12), volume = c(0, 100, 200), duration.conc = c(NA, 6, 6)),
      start = 0, end = 24
    )
  expect_equal(
    ret_urine,
    list(conc = c(0, 4, 3, 2), time = c(0, 6, 12, 30), volume = c(0, 100, 200, 300), duration.conc = c(NA, 6, 6, 18))
  )
})

test_that("impute_group_data() needs one interval with start before end", {
  group <- list(conc = c(1, 6), time = c(0, 1))
  for (bounds in list(c(1, 1), c(NA, 24), c(0, NA), c(2, 1))) {
    expect_error(
      impute_group_data(group = group, imputed = group, start = bounds[1], end = bounds[2]),
      class = "pknca_error_internal_impute_group_interval",
      info = paste(bounds, collapse = " ")
    )
  }
})

# An interval's results by parameter, with every warning muffled.  The
# intervals compare AUCs on different bases on purpose, so that warning is
# muffled when the data object is built.
aucint_impute_params <- function(d_conc, d_dose, intervals, route = "extravascular") {
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_data <-
    withCallingHandlers(
      if (is.null(d_dose)) {
        PKNCAdata(o_conc, intervals = intervals)
      } else {
        PKNCAdata(o_conc, PKNCAdose(d_dose, dose ~ time | id, route = route), intervals = intervals)
      },
      pknca_warning_interval_inconsistent_parameters = rlang::cnd_muffle
    )
  res <- suppressWarnings(as.data.frame(pk.nca(o_data)))
  stats::setNames(res$PPORRES, res$PPTESTCD)
}

test_that("start_conc0 and start_predose_conc0 reach aucint, with or without dosing data", {
  # A positive sample 3 minutes before the dose
  d_conc <- data.frame(id = 1, time = c(-0.05, 1, 2, 4, 8, 12, 24), conc = c(0.3, 6, 8, 6, 4, 2.5, 1))
  d_dose <- data.frame(id = 1, time = 0, dose = 1)
  for (with_dose in c(FALSE, TRUE)) {
    for (current_impute in c("start_conc0", "start_predose_conc0")) {
      intervals <-
        data.frame(
          start = 0, end = 24, auclast = TRUE, aucint.last = TRUE, aucint.all = TRUE,
          aucint.inf.obs = TRUE, impute = current_impute
        )
      res <- aucint_impute_params(d_conc, if (with_dose) d_dose, intervals)
      info <- paste(current_impute, with_dose)
      expect_equal(res[["aucint.last"]], res[["auclast"]], tolerance = 1e-12, info = info)
      expect_equal(res[["aucint.all"]], res[["auclast"]], tolerance = 1e-12, info = info)
      # The interval ends at a sample, so nothing is extrapolated
      expect_equal(res[["aucint.inf.obs"]], res[["auclast"]], tolerance = 1e-12, info = info)
    }
  }
  # start_conc0 integrates from the imputed 0; start_predose_conc0 from the
  # predose sample, which is within the window
  expect_equal(
    aucint_impute_params(d_conc, NULL, data.frame(start = 0, end = 24, aucint.last = TRUE, impute = "start_conc0"))[["aucint.last"]],
    as.numeric(pk.calc.auc.last(conc = c(0, d_conc$conc[-1]), time = c(0, d_conc$time[-1]))),
    tolerance = 1e-12
  )
  expect_equal(
    aucint_impute_params(d_conc, NULL, data.frame(start = 0, end = 24, aucint.last = TRUE, impute = "start_conc0"))[["aucint.last"]],
    76.04494,
    tolerance = 1e-6
  )
  expect_equal(
    aucint_impute_params(d_conc, NULL, data.frame(start = 0, end = 24, aucint.last = TRUE, impute = "start_predose_conc0"))[["aucint.last"]],
    as.numeric(pk.calc.auc.last(conc = d_conc$conc, time = c(0, d_conc$time[-1]))),
    tolerance = 1e-12
  )
})

test_that("end_conc_drop ends the interval AUC at the last remaining sample", {
  d_conc <-
    data.frame(
      id = 1,
      time = c(0, 1, 2, 4, 8, 12, 23.95, 25, 26, 28, 32, 36, 48),
      conc = c(0, 6, 8, 6, 4, 2.5, 1, 7, 9, 7, 5, 3, 1.2)
    )
  d_dose <- data.frame(id = 1, time = c(0, 24, 48), dose = 100)
  intervals <- data.frame(start = 24, end = 48, aucint.last = TRUE, aucint.inf.obs = TRUE, half.life = TRUE)
  res_none <- aucint_impute_params(d_conc, d_dose, intervals)
  intervals$impute <- "end_conc_drop"
  res_drop <- aucint_impute_params(d_conc, d_dose, intervals)
  # Without imputation, the sample at 48 hours ends the interval
  expect_equal(res_none[["aucint.last"]], 90.42664941, tolerance = 1e-9)
  expect_equal(res_none[["aucint.inf.obs"]], 90.92444255, tolerance = 1e-9)
  # With it dropped, aucint.last ends at 36 hours and aucint.inf.obs
  # extrapolates from there to 48 hours with the half-life
  expect_equal(res_drop[["aucint.last"]], 66.85334538, tolerance = 1e-9)
  expect_equal(res_drop[["aucint.inf.obs"]], 87.72892125, tolerance = 1e-9)
  kept <- d_conc$time < 48
  expect_equal(
    res_drop[["aucint.last"]],
    as.numeric(pk.calc.aucint.last(conc = d_conc$conc[kept], time = d_conc$time[kept], start = 24, end = 48, time.dose = c(0, 24))),
    tolerance = 1e-12
  )
})

test_that("a user-defined imputation method reaches aucint as it reaches auclast", {
  user_method <- function(conc, time, start, ..., options = list()) {
    data.frame(conc = conc + 1, time = time)
  }
  local_global_fun("PKNCA_impute_method_add_one_aucint", user_method)
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8, 12, 24), conc = c(0, 6, 8, 6, 4, 2.5, 1))
  d_dose <- data.frame(id = 1, time = 0, dose = 1)
  res <-
    aucint_impute_params(
      d_conc, d_dose,
      data.frame(start = 0, end = 24, auclast = TRUE, aucint.last = TRUE, impute = "add_one_aucint")
    )
  expect_equal(res[["aucint.last"]], res[["auclast"]], tolerance = 1e-12)
  expect_equal(
    res[["aucint.last"]],
    as.numeric(pk.calc.auc.last(conc = d_conc$conc + 1, time = d_conc$time)),
    tolerance = 1e-12
  )
})

test_that("aumcint moves with an imputed start only where the first segment is logarithmic", {
  d_dose <- data.frame(id = 1, time = 0, dose = 1)
  intervals <-
    data.frame(start = 0, end = 24, aumclast = TRUE, aumcint.last = TRUE, impute = "start_predose")
  sample_times <- c(-0.05, 1, 2, 4, 8, 12, 24)
  after_dose <- c(6, 8, 6, 4, 2.5, 1)
  # The predose sample is carried to the start; the AUMC is weighted by the
  # time since the start, which is 0 there
  aumc_rising <-
    lapply(c(1, 3), function(predose) {
      aucint_impute_params(data.frame(id = 1, time = sample_times, conc = c(predose, after_dose)), d_dose, intervals)
    })
  aumc_falling <-
    lapply(c(7, 9), function(predose) {
      aucint_impute_params(data.frame(id = 1, time = sample_times, conc = c(predose, after_dose)), d_dose, intervals)
    })
  for (res in c(aumc_rising, aumc_falling)) {
    expect_equal(res[["aumcint.last"]], res[["aumclast"]], tolerance = 1e-12)
  }
  # Rising to the first sample, the segment is linear and the start does not
  # change the result
  expect_equal(aumc_rising[[1]][["aumcint.last"]], aumc_rising[[2]][["aumcint.last"]], tolerance = 1e-12)
  # Falling to it, the segment is logarithmic and the start does
  expect_false(isTRUE(all.equal(aumc_falling[[1]][["aumcint.last"]], aumc_falling[[2]][["aumcint.last"]])))
})

# An interval from 24 to 48 hours requesting `params` with the imputation
aucint_iv_intervals <- function(impute, params) {
  ret <- data.frame(start = 24, end = 48, impute = impute)
  for (p in params) {
    ret[[p]] <- TRUE
  }
  ret
}

test_that("the IV interval forms under each start imputation after an earlier IV bolus", {
  # The predose sample is 3 minutes before the second dose, and the
  # back-extrapolated C0 (1.4039) is below it (1.4117)
  t <- c(0, 1, 2, 4, 8, 12, 23.95, 25, 26, 28, 32, 36, 47.9, 48)
  d_conc <- data.frame(id = 1, time = t, conc = 10 * (exp(-0.1 * t) - exp(-t)) + 0.5)
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  # One AUC basis (AUClast), so the interval does not mix bases
  iv_params <-
    c(
      "aucivint.last", "aumcivint.last", "cl.ivint.last", "kel.ivint.last",
      "mrt.ivint.last", "vss.ivint.last", "vz.ivint.last", "cav.ivint.last"
    )
  inf_pairs <-
    c(
      aucivint.inf.obs = "aucivint.last", aucivint.inf.pred = "aucivint.last",
      cl.ivint.inf.obs = "cl.ivint.last", mrt.ivint.inf.obs = "mrt.ivint.last",
      vss.ivint.inf.obs = "vss.ivint.last", vz.ivint.inf.obs = "vz.ivint.last",
      kel.ivint.inf.obs = "kel.ivint.last", cav.ivint.inf.obs = "cav.ivint.last"
    )
  requested <- c("auclast", "aucint.last", "aucivpbext.int.last", iv_params, names(inf_pairs))
  res_none <- aucint_impute_params(d_conc, d_dose, aucint_iv_intervals(NA_character_, requested), route = "intravascular")
  expect_equal(res_none[["aucivint.last"]], 20.43976, tolerance = 1e-6)
  for (current_impute in c("start_predose", "start_cmin", "start_predose_conc0", "start_conc0")) {
    expect_no_error(
      res <- aucint_impute_params(d_conc, d_dose, aucint_iv_intervals(current_impute, requested), route = "intravascular")
    )
    expect_equal(res[["aucint.last"]], res[["auclast"]], tolerance = 1e-12, info = current_impute)
    # C0 replaces the start, so the IV forms do not depend on its imputation
    for (p in iv_params) {
      expect_equal(res[[p]], res_none[[p]], tolerance = 1e-12, info = paste(current_impute, p))
    }
    # The interval ends at a sample, so the inf forms equal the last forms
    for (p in names(inf_pairs)) {
      expect_equal(res[[p]], res[[inf_pairs[[p]]]], tolerance = 1e-12, info = paste(current_impute, p))
    }
  }
  # No concentration was measured at t = 24, so aucivpbext.int.last is NA with
  # the measured-t0 reason under every start imputation (and never emits
  # pknca_warning_auciv_pbext_negative from an imputed start above C0)
  for (current_impute in c("start_predose", "start_cmin", "start_predose_conc0", "start_conc0")) {
    o_data <-
      withCallingHandlers(
        PKNCAdata(
          PKNCAconc(d_conc, conc ~ time | id),
          PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
          intervals = aucint_iv_intervals(current_impute, requested)
        ),
        pknca_warning_interval_inconsistent_parameters = rlang::cnd_muffle
      )
    expect_no_warning(
      res <-
        withCallingHandlers(
          as.data.frame(pk.nca(o_data)),
          pknca_warning_interval_inconsistent_parameters = rlang::cnd_muffle
        )
    )
    expect_identical(
      res$PPORRES[res$PPTESTCD == "aucivpbext.int.last"],
      NA_real_,
      info = current_impute
    )
    expect_identical(
      res$exclude[res$PPTESTCD == "aucivpbext.int.last"],
      auciv_pbext_no_t0_reason,
      info = current_impute
    )
  }
})

test_that("end_conc_drop with samples after the end estimates the end from them", {
  # No dose at the end of the interval, and samples after it
  t <- c(0, 1, 2, 4, 8, 12, 16, 24, 30)
  d_conc <- data.frame(id = 1, time = t, conc = 10 * (exp(-0.1 * t) - exp(-t)) + 0.5)
  d_dose <- data.frame(id = 1, time = 0, dose = 1)
  intervals <- data.frame(start = 0, end = 12, auclast = TRUE, aucint.last = TRUE)
  res_none <- aucint_impute_params(d_conc, d_dose, intervals)
  intervals$impute <- "end_conc_drop"
  res_drop <- aucint_impute_params(d_conc, d_dose, intervals)
  expect_equal(res_none[["aucint.last"]], 64.75860278, tolerance = 1e-9)
  expect_equal(res_drop[["aucint.last"]], 64.83397983, tolerance = 1e-9)
  # auclast ends at the last remaining sample (8 hours)
  expect_equal(res_drop[["auclast"]], 47.92768249, tolerance = 1e-9)
  # The end is interpolated between the samples at 8 and 16 hours
  kept <- t != 12
  expect_equal(
    res_drop[["aucint.last"]],
    as.numeric(pk.calc.aucint.last(conc = d_conc$conc[kept], time = t[kept], start = 0, end = 12, time.dose = 0)),
    tolerance = 1e-12
  )
})

test_that("aucint extrapolates from a BLQ value after Tlast that conc.blq replaces with a number", {
  conc <- c(0, 5, 9, 12, 10, 5, 1.6, 0)
  time <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  blq <- list(first = "keep", middle = "drop", last = 0.5)
  auclast <- pk.calc.auc(conc, time, interval = c(0, 24), auc.type = "AUClast", conc.blq = blq)
  expected <- as.numeric(auclast) + 0.5 / 0.1 * (1 - exp(-0.1 * 12))
  expect_equal(
    as.numeric(pk.calc.aucint(conc, time, interval = c(0, 36), auc.type = "AUCinf", lambda.z = 0.1, options = list(conc.blq = blq))),
    expected
  )
  expect_equal(
    as.numeric(pk.calc.aucint(conc, time, interval = c(0, 36), auc.type = "AUCinf", lambda.z = 0.1, conc.blq = blq)),
    expected
  )
  expect_equal(expected, 92.82142, tolerance = 1e-6)
  # Without clast.obs, the wrapper uses the Clast of the cleaned data
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(conc, time, start = 0, end = 36, lambda.z = 0.1, options = list(conc.blq = blq))),
    expected
  )
})

test_that("aucint after a later dose ignores earlier doses without concentrations", {
  # Doses at 0 and 12 have no concentrations; the interval ends just after the
  # dose at 48, so the end is interpolated from that dose
  d_conc <- data.frame(id = 1, time = c(23.9, 25, 28, 36, 47.9, 50, 54), conc = c(0.1, 4, 2, 1, 0.5, 3, 1.5))
  intervals <- data.frame(start = 24, end = 48.5, aucint.last = TRUE, impute = "start_predose")
  aucint_with_doses <- function(dose_times) {
    o_data <-
      PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | id),
        PKNCAdose(data.frame(id = 1, time = dose_times, dose = 1), dose ~ time | id),
        intervals = intervals, impute = "impute"
      )
    result <- as.data.frame(pk.nca(o_data))
    result$PPORRES[result$PPTESTCD == "aucint.last"]
  }
  expect_equal(aucint_with_doses(c(0, 12, 24, 48)), aucint_with_doses(c(24, 48)))
  expect_equal(aucint_with_doses(c(0, 12, 24, 48)), 31.20677, tolerance = 1e-6)
})

test_that("interval_auc_calc_params() holds every registered interval AUC and AUMC", {
  all_intervals <- get.interval.cols()
  funs <- vapply(X = all_intervals, FUN = interval_col_fun, FUN.VALUE = NA_character_)
  registered <- names(all_intervals)[grepl(x = funs, pattern = "^pk\\.calc\\.aum?c(iv)?\\.?int")]
  expect_setequal(interval_auc_calc_params(), registered)
  # 16 roots and the 8 historical .dose aliases of aucint.* and aumcint.*
  expect_length(interval_auc_calc_params(), 24)
})

test_that("aucint.inf.obs starting at tlast returns the extrapolated tail", {
  # start == tlast with end = Inf leaves one point in the interval, so only the
  # terminal tail clast / lambda.z contributes.
  for (method in c("lin up/log down", "linear", "lin-log")) {
    result_inf <- pk.calc.aucint.inf.obs(
      conc = c(8, 4, 2, 1),
      time = 0:3,
      start = 3,
      end = Inf,
      clast.obs = 1,
      lambda.z = log(2),
      method = method
    )
    expect_equal(as.numeric(result_inf), 1 / log(2), tolerance = 1e-8, info = method)
    expect_null(attr(result_inf, "exclude"), info = method)

    # start == tlast with a finite end integrates the exponential decay from
    # clast.obs at t = 3 to clast.obs * exp(-log(2) * 2) = 0.25 at t = 5.
    result_fin <- pk.calc.aucint.inf.obs(
      conc = c(8, 4, 2, 1),
      time = 0:3,
      start = 3,
      end = 5,
      clast.obs = 1,
      lambda.z = log(2),
      method = method
    )
    expect_equal(as.numeric(result_fin), 0.75 / log(2), tolerance = 1e-8, info = method)
    expect_null(attr(result_fin, "exclude"), info = method)
  }

  # Zero-length conc retains the empty-data NA result with its exclusion reason
  expect_warning(
    expect_warning(
      result_empty <- pk.calc.aucint.inf.obs(
        conc = numeric(0),
        time = numeric(0),
        start = 3,
        end = Inf,
        clast.obs = 1,
        lambda.z = log(2)
      ),
      class = "pknca_warning_no_time"
    ),
    class = "pknca_warning_no_concentration"
  )
  expect_identical(
    result_empty,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
})

test_that("an interval to infinity starting after tlast integrates the tail from its start", {
  conc <- c(0, 10, 4, 2)
  time <- c(0, 1, 2, 4)
  after <- pk.calc.aucint.inf.obs(conc, time, start = 6, end = Inf, clast.obs = 2, lambda.z = 0.2)
  expect_equal(as.numeric(after), 2 * exp(-0.4) / 0.2, tolerance = 1e-8)
  # The pieces add up to the whole
  before <- pk.calc.aucint.inf.obs(conc, time, start = 0, end = 6, clast.obs = 2, lambda.z = 0.2)
  whole <- pk.calc.aucint.inf.obs(conc, time, start = 0, end = Inf, clast.obs = 2, lambda.z = 0.2)
  expect_equal(as.numeric(before) + as.numeric(after), as.numeric(whole), tolerance = 1e-8)
  # The AUMC weights the time since the start of the interval
  aumc_after <- pk.calc.aumcint.inf.obs(c(8, 4, 2, 1), 0:3, start = 4, end = Inf, clast.obs = 1, lambda.z = log(2))
  expect_equal(as.numeric(aumc_after), 0.5 / log(2)^2, tolerance = 1e-8)
  # At tlast, the tail of aucint.inf.pred starts from clast.pred
  pred <- pk.calc.aucint.inf.pred(c(8, 4, 2, 1), 0:3, start = 3, end = Inf, clast.pred = 1.1, lambda.z = log(2))
  expect_equal(as.numeric(pred), 1.1 / log(2), tolerance = 1e-8)
  aumc_pred <- pk.calc.aumcint.inf.pred(c(8, 4, 2, 1), 0:3, start = 4, end = Inf, clast.pred = 1.1, lambda.z = log(2))
  expect_equal(as.numeric(aumc_pred), 1.1 * 0.5 / log(2)^2, tolerance = 1e-8)
  # The tail is the same whatever the integration method
  for (method in c("linear", "lin up/log down", "lin-log")) {
    expect_equal(
      as.numeric(pk.calc.aucint.inf.obs(conc, time, start = 6, end = Inf, clast.obs = 2, lambda.z = 0.2, method = method)),
      2 * exp(-0.4) / 0.2,
      tolerance = 1e-8,
      info = method
    )
  }
  # Concentrations below the limit after tlast do not move the tail
  blq_after <- pk.calc.aucint.inf.obs(c(0, 10, 6, 4, 0, 0), 0:5, start = 4.5, end = Inf, clast.obs = 4, lambda.z = 0.3)
  expect_equal(as.numeric(blq_after), 4 * exp(-0.3 * 1.5) / 0.3, tolerance = 1e-8)
})

test_that("pk.calc.aucint.* and pk.calc.aumcint.* return NA for all-NA and 0 for all-zero", {
  expect_warning(
    ref_na <- pk.calc.auc.last(c(NA_real_, NA_real_), c(0, 1)),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_identical(
    ref_na,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )

  cases <- list(
    list(fun = pk.calc.aucint.last, extra = list()),
    list(fun = pk.calc.aucint.all, extra = list()),
    list(
      fun = pk.calc.aucint.inf.obs,
      extra = list(lambda.z = 0.1, clast.obs = NA_real_)
    ),
    list(
      fun = pk.calc.aucint.inf.pred,
      extra = list(lambda.z = 0.1, clast.pred = NA_real_)
    ),
    list(fun = pk.calc.aumcint.last, extra = list()),
    list(fun = pk.calc.aumcint.all, extra = list()),
    list(
      fun = pk.calc.aumcint.inf.obs,
      extra = list(lambda.z = 0.1, clast.obs = NA_real_)
    ),
    list(
      fun = pk.calc.aumcint.inf.pred,
      extra = list(lambda.z = 0.1, clast.pred = NA_real_)
    )
  )

  for (case in cases) {
    # All-NA concentrations
    expect_warning(
      res_na <- do.call(
        case$fun,
        c(
          list(
            conc = c(NA_real_, NA_real_), time = c(0, 1), start = 0, end = 1
          ),
          case$extra
        )
      ),
      class = "pknca_warning_all_concentration_missing"
    )
    expect_identical(res_na, ref_na)

    # Single NA point
    expect_warning(
      res_single_na <- do.call(
        case$fun,
        c(list(conc = NA_real_, time = 0, start = 0, end = 1), case$extra)
      ),
      class = "pknca_warning_all_concentration_missing"
    )
    expect_identical(res_single_na, ref_na)

    # All-BLQ dropped by conc.blq = "drop"
    res_blq_drop <- do.call(
      case$fun,
      c(
        list(
          conc = c(0, 0), time = c(0, 1), start = 0, end = 1,
          conc.blq = "drop"
        ),
        case$extra
      )
    )
    expect_identical(res_blq_drop, ref_na)

    # All-NA with check = FALSE
    res_na_nocheck <- do.call(
      case$fun,
      c(
        list(
          conc = c(NA_real_, NA_real_), time = c(0, 1), start = 0, end = 1,
          check = FALSE
        ),
        case$extra
      )
    )
    expect_identical(res_na_nocheck, ref_na)

    # Control: all-zero concentrations still return 0 with "DO NOT EXCLUDE"
    res_zero <- do.call(
      case$fun,
      c(list(conc = c(0, 0), time = c(0, 1), start = 0, end = 1), case$extra)
    )
    expect_identical(res_zero, structure(0, exclude = "DO NOT EXCLUDE"))

    # Control: single zero point still returns 0 with "DO NOT EXCLUDE"
    res_single_zero <- do.call(
      case$fun,
      c(list(conc = 0, time = 0, start = 0, end = 1), case$extra)
    )
    expect_identical(res_single_zero, structure(0, exclude = "DO NOT EXCLUDE"))
  }
})

test_that("pk.nca returns NA with exclude reason for an all-NA subject on aucint", {
  d_conc <- data.frame(
    subject = c(1, 1, 1, 2, 2, 2),
    time = c(0, 1, 2, 0, 1, 2),
    conc = c(0, 5, 2, NA_real_, NA_real_, NA_real_)
  )
  d_dose <- data.frame(subject = c(1, 2), time = 0, dose = 100)
  conc_obj <- PKNCAconc(d_conc, conc ~ time | subject)
  dose_obj <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <- data.frame(
    start = 0, end = 2,
    auclast = TRUE, aucint.last = TRUE, aucint.all = TRUE
  )
  data_obj <- PKNCAdata(conc_obj, dose_obj, intervals = intervals)

  res_df <- suppressWarnings(as.data.frame(pk.nca(data_obj)))

  # Subject 1 is unaffected
  subj1 <- res_df[res_df$subject == 1, ]
  expected_s1 <- 2.5 + 3 / log(5 / 2)
  expect_equal(subj1$PPORRES, rep(expected_s1, 3), tolerance = 1e-8)
  expect_identical(subj1$exclude, rep(NA_character_, 3))

  # Subject 2 gets NA and the same exclusion reason across auclast and aucint.*
  subj2 <- res_df[res_df$subject == 2, ]
  expect_identical(subj2$PPORRES, rep(NA_real_, 3))
  expect_identical(subj2$exclude, rep("No data for AUC calculation", 3))
})

test_that("pk.nca aucint interpolates using the trough measured at the next dose", {
  # Steady-state profile with doses at 0 and 24 and trough measured at 24
  d_ss <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 4, 8, 12, 24),
    conc = c(3, 10, 8, 5, 3.5, 3.2, 3)
  )
  co_ss <- PKNCAconc(d_ss, conc ~ time | subject)
  do_ss <- PKNCAdose(
    data.frame(subject = 1, time = c(0, 24), dose = 100),
    dose ~ time | subject
  )
  res_ss <- as.data.frame(
    pk.nca(
      PKNCAdata(
        co_ss, do_ss,
        intervals = data.frame(start = 0, end = c(12, 18, 24), aucint.last = TRUE)
      )
    )
  )
  # Hand calculation (lin up/log down):
  # [0, 12] = 6.5 + 2/log(10/8) + 6/log(8/5) + 6/log(5/3.5) + 1.2/log(3.5/3.2)
  expected_0_12 <-
    6.5 + 2 / log(10 / 8) + 6 / log(8 / 5) + 6 / log(5 / 3.5) + 1.2 / log(3.5 / 3.2)
  # Segment [12, 24] log-down from 3.2 to 3 at t = 18: c18 = sqrt(3.2 * 3)
  c18 <- 3.2 * (3 / 3.2)^((18 - 12) / (24 - 12))
  expected_12_18 <- (3.2 - c18) * (18 - 12) / log(3.2 / c18)
  expected_0_18 <- expected_0_12 + expected_12_18
  # [0, 24] ends at the next dose, at the measured trough
  expected_0_24 <- expected_0_12 + (3.2 - 3) * (24 - 12) / log(3.2 / 3)

  expect_equal(
    res_ss$PPORRES[res_ss$end == 12],
    expected_0_12,
    tolerance = 1e-10
  )
  expect_equal(
    res_ss$PPORRES[res_ss$end == 18],
    expected_0_18,
    tolerance = 1e-10
  )
  expect_equal(
    res_ss$PPORRES[res_ss$end == 24],
    expected_0_24,
    tolerance = 1e-10
  )

  # Multiple doses at 0 and 8 with trough measured at 8
  d_md <- data.frame(
    subject = 1,
    time = c(0, 1, 4, 8, 9, 12),
    conc = c(0, 10, 2, 1, 12, 3)
  )
  co_md <- PKNCAconc(d_md, conc ~ time | subject)
  do_md <- PKNCAdose(
    data.frame(subject = 1, time = c(0, 8), dose = 100),
    dose ~ time | subject
  )
  res_md <- as.data.frame(
    pk.nca(
      PKNCAdata(
        co_md, do_md,
        intervals = data.frame(start = 0, end = c(4, 6, 8), aucint.last = TRUE)
      )
    )
  )
  # Linear up from 0 to 10, then log down from 10 at 1 to 2 at 4
  expected_0_4 <- 5 + 24 / log(5)
  # Log down from 2 at 4 to the trough of 1 at 8, which is sqrt(2) at 6
  expected_0_6 <- expected_0_4 + (2 - sqrt(2)) * 2 / log(2 / sqrt(2))
  expected_0_8 <- expected_0_4 + 4 / log(2)
  expect_equal(res_md$PPORRES[res_md$end == 4], expected_0_4, tolerance = 1e-10)
  expect_equal(res_md$PPORRES[res_md$end == 6], expected_0_6, tolerance = 1e-10)
  expect_equal(res_md$PPORRES[res_md$end == 8], expected_0_8, tolerance = 1e-10)
})

test_that("pk.calc.aucint.all is additive over partial intervals in the post-tlast triangle", {
  conc <- c(0, 2, 0, 1, 2, 1, 0)
  time <- c(0:5, 7)

  for (method in c("linear", "lin up/log down", "lin-log")) {
    auc_5_6 <- pk.calc.aucint.all(conc, time, start = 5, end = 6, method = method)
    auc_6_7 <- pk.calc.aucint.all(conc, time, start = 6, end = 7, method = method)
    auc_5_7 <- pk.calc.aucint.all(conc, time, start = 5, end = 7, method = method)
    auc_sub <- pk.calc.aucint.all(conc, time, start = 5.2, end = 6.4, method = method)

    expect_equal(as.numeric(auc_5_6), 0.75, tolerance = 1e-12, info = method)
    expect_equal(as.numeric(auc_6_7), 0.25, tolerance = 1e-12, info = method)
    expect_equal(as.numeric(auc_5_7), 1, tolerance = 1e-12, info = method)
    expect_equal(
      as.numeric(auc_5_6) + as.numeric(auc_6_7),
      as.numeric(auc_5_7),
      tolerance = 1e-12,
      info = method
    )
    expect_equal(as.numeric(auc_sub), 0.72, tolerance = 1e-12, info = method)

    # Additivity over a grid of split points inside the post-tlast triangle
    tri_grid <- c(5, 5.2, 5.75, 6, 6.4, 6.8, 7)
    tri_sum <- 0
    for (i in seq_len(length(tri_grid) - 1L)) {
      tri_sum <- tri_sum + as.numeric(
        pk.calc.aucint.all(
          conc, time,
          start = tri_grid[i], end = tri_grid[i + 1L],
          method = method
        )
      )
    }
    expect_equal(tri_sum, 1, tolerance = 1e-12, info = paste(method, "tri_grid"))
  }

  # Additivity over a grid spanning the full profile for local-rule methods
  full_grid <- c(0, 0.5, 1, 2, 3, 3.5, 4, 4.5, 5, 5.5, 6, 6.5, 7)
  for (method in c("linear", "lin up/log down")) {
    full_val <- as.numeric(
      pk.calc.aucint.all(conc, time, start = 0, end = 7, method = method)
    )
    grid_sum <- 0
    for (i in seq_len(length(full_grid) - 1L)) {
      grid_sum <- grid_sum + as.numeric(
        pk.calc.aucint.all(
          conc, time,
          start = full_grid[i], end = full_grid[i + 1L],
          method = method
        )
      )
    }
    expect_equal(grid_sum, full_val, tolerance = 1e-12, info = paste(method, "full_grid"))
  }

  # AUClast is unchanged: post-tlast segments contribute zero
  expect_equal(
    as.numeric(pk.calc.aucint.last(conc, time, start = 5, end = 6)),
    0
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(conc, time, start = 6, end = 7)),
    0
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(conc, time, start = 0, end = 6)),
    as.numeric(pk.calc.aucint.last(conc, time, start = 0, end = 5)),
    tolerance = 1e-12
  )

  # AUCinf fallback to AUCall when lambda.z is NA also integrates linearly
  expect_equal(
    as.numeric(
      pk.calc.aucint.inf.obs(conc, time, start = 5, end = 6, lambda.z = NA_real_)
    ),
    0.75,
    tolerance = 1e-12
  )

  # Dose-aware partial AUCall inside the first dose's post-tlast triangle
  conc_md <- c(0, 2, 1, 0, 0, 2, 1, 0)
  time_md <- c(0, 1, 2, 4, 6, 7, 8, 10)
  expect_equal(
    as.numeric(
      pk.calc.aucint.all(conc_md, time_md, start = 2, end = 3, time.dose = c(0, 6))
    ),
    0.75,
    tolerance = 1e-12
  )
  expect_equal(
    as.numeric(
      pk.calc.aucint.all(conc_md, time_md, start = 2.5, end = 3.5, time.dose = c(0, 6))
    ),
    0.5,
    tolerance = 1e-12
  )

  # Degenerate inputs for pk.calc.aucint.all
  expect_warning(
    expect_warning(
      aucint_empty <- pk.calc.aucint.all(numeric(), numeric(), start = 0, end = 1),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(
    aucint_empty,
    structure(
      NA_real_,
      exclude = "No data for AUC calculation"
    )
  )
  expect_warning(
    aucint_na <- pk.calc.aucint.all(c(NA_real_, NA_real_), c(0, 1), start = 0, end = 1),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(
    aucint_na,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(c(0, 0), c(0, 1), start = 0, end = 1)),
    0
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(1, 0, start = 0, end = 1)),
    0
  )
})

test_that("conc.blq given as an argument applies to the interval ends", {
  conc <- c(0, 65.38, 0, 59.89, 18.08, 0, 0)
  time <- c(0, 1, 2, 4, 6, 12, 24)
  by_argument <- pk.calc.aucint.last(conc, time, start = 1.5, end = 2.5, conc.blq = "keep", method = "linear")
  by_option <- pk.calc.aucint.last(conc, time, start = 1.5, end = 2.5, options = list(conc.blq = "keep"), method = "linear")
  # The interval is linear from 32.69 at 1.5 to 0 at 2 and 0 to 14.97 at 2.5
  expect_equal(as.numeric(by_argument), 0.5 * (65.38 / 2) / 2 + 0.5 * (59.89 / 4) / 2, tolerance = 1e-8)
  expect_equal(by_argument, by_option)
})

test_that("aucint interpolates between samples taken only at dose times", {
  d_conc <- data.frame(subject = 1, time = c(0, 8, 9, 12), conc = c(5, 4, 10, 6))
  d_dose <- data.frame(subject = 1, time = c(0, 8), dose = 100)
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(start = 0, end = c(4, 8), aucint.last = TRUE)
    )
  res <- as.data.frame(pk.nca(o_data))
  # Log down from 5 at 0 to the trough of 4 at 8, which is sqrt(20) at 4
  c4 <- sqrt(20)
  expect_equal(res$PPORRES[res$end == 4], (5 - c4) * 4 / log(5 / c4), tolerance = 1e-10)
  expect_equal(res$PPORRES[res$end == 8], 8 / log(5 / 4), tolerance = 1e-10)
})

test_that("aucint uses linear integration across negative concentrations and matches pieces to whole", {
  conc <- c(0, 10, -2, 4, 2)
  time <- c(0, 1, 2, 4, 8)
  # Step (1, 10) -> (2, -2) is linear (area 4), with midpoint (1.5, 4).
  # Partial pieces [1, 1.5] (area 3.5) and [1.5, 2] (area 0.5) stay linear and
  # sum to [1, 2].
  for (method in c("lin up/log down", "lin-log")) {
    expect_warning(
      part1 <- pk.calc.aucint.last(
        conc = conc, time = time, start = 1, end = 1.5, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_warning(
      part2 <- pk.calc.aucint.last(
        conc = conc, time = time, start = 1.5, end = 2, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_warning(
      whole <- pk.calc.aucint.last(
        conc = conc, time = time, start = 1, end = 2, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(part1), 3.5, info = method)
    expect_equal(as.numeric(part2), 0.5, info = method)
    expect_equal(as.numeric(whole), 4, info = method)
  }

  # Extrapolated segment from a negative clast uses linear integration (never log)
  c_end <- -2 * exp(-0.1 * 2)
  expect_warning(
    extrap_neg <- pk.calc.aucint.inf.obs(
      conc = c(0, 10, -2), time = c(0, 1, 2),
      start = 0, end = 4, lambda.z = 0.1, clast.obs = -2,
      method = "lin up/log down"
    ),
    class = "pknca_warning_negative_concentration"
  )
  # (0,0)->(1,10) = 5, (1,10)->(2,-2) = 4, (2,-2)->(4, c_end) = 2 * (-2 + c_end) / 2
  expect_equal(as.numeric(extrap_neg), 5 + 4 + (-2 + c_end), tolerance = 1e-10)
})

test_that("pk.calc.aucint() and pk.calc.aumcint() treat NULL route and duration.dose as defaults", {
  auc_default <- pk.calc.aucint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0
  )
  auc_route_null <- pk.calc.aucint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, route = NULL
  )
  auc_dur_null <- pk.calc.aucint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, duration.dose = NULL
  )
  auc_both_null <- pk.calc.aucint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, route = NULL, duration.dose = NULL
  )
  expect_equal(auc_route_null, auc_default)
  expect_equal(auc_dur_null, auc_default)
  expect_equal(auc_both_null, auc_default)
  expect_equal(as.numeric(auc_route_null), 2.442695, tolerance = 1e-6)
  expect_equal(as.numeric(auc_dur_null), 2.442695, tolerance = 1e-6)
  expect_equal(as.numeric(auc_both_null), 2.442695, tolerance = 1e-6)

  aumc_default <- pk.calc.aumcint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0
  )
  aumc_route_null <- pk.calc.aumcint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, route = NULL
  )
  aumc_dur_null <- pk.calc.aumcint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, duration.dose = NULL
  )
  aumc_both_null <- pk.calc.aumcint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, route = NULL, duration.dose = NULL
  )
  expect_equal(aumc_route_null, aumc_default)
  expect_equal(aumc_dur_null, aumc_default)
  expect_equal(aumc_both_null, aumc_default)
  expect_equal(as.numeric(aumc_route_null), 3.081369, tolerance = 1e-6)
  expect_equal(as.numeric(aumc_dur_null), 3.081369, tolerance = 1e-6)
  expect_equal(as.numeric(aumc_both_null), 3.081369, tolerance = 1e-6)

  # Intravascular route with duration.dose = NULL gives the default 0
  auc_iv_dur0 <- pk.calc.aucint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, route = "intravascular", duration.dose = 0
  )
  auc_iv_dur_null <- pk.calc.aucint(
    conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
    time.dose = 0, route = "intravascular", duration.dose = NULL
  )
  expect_equal(auc_iv_dur_null, auc_iv_dur0)
  expect_equal(as.numeric(auc_iv_dur_null), 2.442695, tolerance = 1e-6)

  # Wrapper forwarding NULL route and duration.dose
  expect_equal(
    pk.calc.aucint.last(
      conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
      time.dose = 0, route = NULL, duration.dose = NULL
    ),
    auc_default
  )

  # Degenerate inputs with NULL route and duration.dose
  expect_warning(
    expect_warning(
      auc_empty <- pk.calc.aucint(
        conc = numeric(), time = numeric(), start = 0, end = 3,
        time.dose = 0, route = NULL, duration.dose = NULL
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(
    auc_empty,
    structure(
      NA_real_,
      exclude = "no concentration data before the dose after the interval"
    )
  )
  expect_warning(
    auc_na <- pk.calc.aucint(
      conc = c(NA_real_, NA_real_), time = c(0, 1), start = 0, end = 3,
      time.dose = 0, route = NULL, duration.dose = NULL
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(
    auc_na,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_equal(
    as.numeric(
      pk.calc.aucint(
        conc = 1, time = 1, start = 1, end = 3,
        time.dose = 0, route = NULL, duration.dose = NULL
      )
    ),
    0
  )
  expect_equal(
    pk.calc.aucint(
      conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
      time.dose = numeric(0), route = NULL, duration.dose = NULL
    ),
    pk.calc.aucint(
      conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
      time.dose = numeric(0)
    )
  )
  expect_equal(
    pk.calc.aucint(
      conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
      time.dose = NA_real_, route = NULL, duration.dose = NULL
    ),
    pk.calc.aucint(
      conc = c(0, 2, 1), time = c(0, 1, 2), start = 0, end = 3,
      time.dose = NA_real_
    )
  )
})

test_that("NULL route and duration.dose map to extravascular and duration 0 when they affect the result", {
  conc <- c(0, 2, 1, 0.5)
  time <- c(0, 1, 2, 4)

  # AUCint: route = NULL maps to "extravascular", not "intravascular";
  # duration.dose = NULL under intravascular maps to 0, not a positive infusion
  auc_default <- pk.calc.aucint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5)
  )
  auc_ev <- pk.calc.aucint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = "extravascular"
  )
  auc_route_null <- pk.calc.aucint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = NULL
  )
  auc_iv <- pk.calc.aucint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = "intravascular"
  )
  auc_iv_dur05 <- pk.calc.aucint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = "intravascular", duration.dose = 0.5
  )
  auc_iv_dur_null <- pk.calc.aucint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = "intravascular", duration.dose = NULL
  )

  expect_equal(auc_ev, auc_default)
  expect_equal(auc_route_null, auc_default)
  expect_equal(as.numeric(auc_default), 2.907787, tolerance = 1e-6)
  expect_equal(as.numeric(auc_ev), 2.907787, tolerance = 1e-6)
  expect_equal(as.numeric(auc_route_null), 2.907787, tolerance = 1e-6)
  expect_equal(as.numeric(auc_iv), 3.164043, tolerance = 1e-6)
  expect_equal(as.numeric(auc_iv_dur05), 2.907787, tolerance = 1e-6)
  expect_equal(auc_iv_dur_null, auc_iv)
  expect_equal(as.numeric(auc_iv_dur_null), 3.164043, tolerance = 1e-6)
  expect_false(isTRUE(all.equal(as.numeric(auc_route_null), as.numeric(auc_iv))))
  expect_false(isTRUE(all.equal(as.numeric(auc_iv_dur_null), as.numeric(auc_iv_dur05))))

  # AUMCint: same distinction for route = NULL and duration.dose = NULL
  aumc_default <- pk.calc.aumcint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5)
  )
  aumc_route_null <- pk.calc.aumcint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = NULL
  )
  aumc_iv <- pk.calc.aumcint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = "intravascular"
  )
  aumc_iv_dur05 <- pk.calc.aumcint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = "intravascular", duration.dose = 0.5
  )
  aumc_iv_dur_null <- pk.calc.aumcint(
    conc = conc, time = time, start = 0, end = 3, time.dose = c(0, 2.5),
    route = "intravascular", duration.dose = NULL
  )

  expect_equal(aumc_route_null, aumc_default)
  expect_equal(as.numeric(aumc_default), 4.178107814, tolerance = 1e-6)
  expect_equal(as.numeric(aumc_route_null), 4.178107814, tolerance = 1e-6)
  expect_equal(as.numeric(aumc_iv), 4.843400992, tolerance = 1e-6)
  expect_equal(as.numeric(aumc_iv_dur05), 4.178107814, tolerance = 1e-6)
  expect_equal(aumc_iv_dur_null, aumc_iv)
  expect_equal(as.numeric(aumc_iv_dur_null), 4.843400992, tolerance = 1e-6)
  expect_false(isTRUE(all.equal(as.numeric(aumc_route_null), as.numeric(aumc_iv))))
  expect_false(isTRUE(all.equal(as.numeric(aumc_iv_dur_null), as.numeric(aumc_iv_dur05))))
})

test_that("pk.calc.aucint cleans BLQ per dose profile rather than dropping inter-dose washout zeros", {
  # Two doses at 0 and 24 with complete washout (zeros at 12 and 24) before dose 2
  conc <- c(0, 8, 2, 0, 0, 8, 4, 2, 1)
  time <- c(0, 1, 4, 12, 24, 25, 28, 36, 48)
  doses <- c(0, 24)
  lz <- log(2) / 8

  # Direct call: (24, 0) is kept as the end of dose 1 and starts [24, 48],
  # giving 4 + 18 + 24 + 18 = 64 with no half-life extrapolation.
  res_direct <- pk.calc.aucint.inf.obs(
    conc = conc,
    time = time,
    start = 24,
    end = 48,
    lambda.z = lz,
    clast.obs = 1,
    time.dose = doses,
    method = "linear"
  )
  expect_equal(as.numeric(res_direct), 64)
  expect_equal(
    attr(res_direct, "method"),
    c("AUC: linear", "Interpolation: dose-aware", "Extrapolation: none")
  )
  expect_equal(
    as.numeric(res_direct),
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc[5:9],
      time = time[5:9],
      start = 24,
      end = 48,
      lambda.z = lz,
      clast.obs = 1,
      time.dose = 24,
      method = "linear"
    ))
  )

  # Through pk.nca(): aucint.inf.obs over [24, 48] is 64
  o_data <- PKNCAdata(
    PKNCAconc(data.frame(subject = 1, time = time, conc = conc), conc ~ time | subject),
    PKNCAdose(data.frame(subject = 1, time = doses, dose = 100), dose ~ time | subject),
    intervals = data.frame(start = 24, end = 48, aucint.inf.obs = TRUE),
    options = list(auc.method = "linear")
  )
  res_nca <- as.data.frame(pk.nca(o_data))
  expect_equal(res_nca$PPORRES[res_nca$PPTESTCD == "aucint.inf.obs"], 64)

  # First dose intervals: (12, 0) is kept as last BLQ of dose 1
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc, time = time, start = 0, end = 24,
      time.dose = doses, method = "linear"
    )),
    19
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc, time = time, start = 0, end = 24,
      time.dose = doses, method = "linear"
    )),
    27
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc, time = time, start = 4, end = 8,
      time.dose = doses, method = "linear"
    )),
    6
  )

  # Three doses with washout after each (linear):
  #   dose 1 [0, 24]: last = 19, all = 27
  #   dose 2 [24, 48]: last = 46, all = 58
  #   dose 3 [48, 72]: last = 22, all = 38
  time_3d <- c(0, 1, 4, 12, 24, 25, 28, 36, 48, 49, 52, 60, 72)
  conc_3d <- c(0, 8, 2, 0, 0, 8, 4, 2, 0, 8, 4, 0, 0)
  doses_3d <- c(0, 24, 48)
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_3d, time = time_3d, start = 0, end = 24,
      time.dose = doses_3d, method = "linear"
    )),
    27
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_3d, time = time_3d, start = 24, end = 48,
      time.dose = doses_3d, method = "linear"
    )),
    58
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_3d, time = time_3d, start = 48, end = 72,
      time.dose = doses_3d, method = "linear"
    )),
    38
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_3d, time = time_3d, start = 0, end = 72,
      time.dose = doses_3d, method = "linear"
    )),
    123
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_3d, time = time_3d, start = 0, end = 72,
      time.dose = doses_3d, method = "linear"
    )),
    107
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc_3d, time = time_3d, start = 48, end = 72,
      lambda.z = lz, clast.obs = 4, time.dose = doses_3d, method = "linear"
    )),
    22 + 4 / lz * (1 - exp(-lz * 20)),
    tolerance = 1e-10
  )

  # Every conc.blq form on the two-dose profile over [24, 48] (linear)
  extrap_24_half <- 2 * exp(-lz * 20) / 2
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear", conc.blq = "keep"
    )),
    64
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear", conc.blq = "drop"
    )),
    64 + extrap_24_half,
    tolerance = 1e-10
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear", conc.blq = 0.5
    )),
    64.25
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear",
      conc.blq = list(first = "keep", middle = "drop", last = "drop")
    )),
    64 + extrap_24_half,
    tolerance = 1e-10
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear",
      conc.blq = list(first = "drop", middle = "keep", last = "keep")
    )),
    64
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear",
      conc.blq = list(first = 0.1, middle = 0.2, last = 0.3)
    )),
    64.15
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear",
      conc.blq = list(before.tmax = "drop", after.tmax = "keep")
    )),
    64
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear",
      conc.blq = list(before.tmax = "keep", after.tmax = "drop")
    )),
    64 + extrap_24_half,
    tolerance = 1e-10
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc, time = time, start = 24, end = 48,
      lambda.z = lz, clast.obs = 1, time.dose = doses,
      method = "linear",
      conc.blq = list(before.tmax = 0.1, after.tmax = 0.2)
    )),
    64.1
  )

  # A true middle BLQ within dose 2 is still dropped under default rules while
  # the predose zero at 24 is kept.
  conc_mid2 <- c(0, 8, 2, 0, 0, 8, 4, 0, 2, 1)
  time_mid2 <- c(0, 1, 4, 12, 24, 25, 28, 32, 36, 48)
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_mid2, time = time_mid2, start = 24, end = 48,
      time.dose = doses, method = "linear"
    )),
    64
  )

  # Without time.dose or with a single dose at or before the first sample,
  # results match non-dose-aware cleaning.
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc, time = time, start = 0, end = 48, method = "linear"
    )),
    as.numeric(pk.calc.aucint.last(
      conc = conc, time = time, start = 0, end = 48,
      time.dose = 0, method = "linear"
    ))
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc, time = time, start = 0, end = 48, method = "linear"
    )),
    as.numeric(pk.calc.aucint.last(
      conc = conc, time = time, start = 0, end = 48,
      time.dose = -1, method = "linear"
    ))
  )
})

test_that("pk.calc.aucint excludes a post-bolus sample at the next IV bolus from the earlier dose", {
  # Two IV bolus doses at 0 and 24 (linear); (24, 90) > (26, 45) is post-bolus
  time <- c(0, 2, 4, 20, 24, 26, 30)
  conc_zero <- c(100, 50, 25, 0, 90, 45, 20)
  conc_pos <- c(100, 50, 25, 4, 90, 45, 20)
  doses <- c(0, 24)
  lz <- log(2) / 4

  # Example 1 (conc = 0 at 20 h):
  #   Dose 1 own samples (0,100), (2,50), (4,25), (20,0):
  #   AUClast = 150 + 75 = 225; AUCall = 225 + 200 = 425;
  #   AUCinf,obs = 225 + 25 / lz * (1 - exp(-20 * lz)).
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    225
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear", check = FALSE
    )),
    225
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    425
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      lambda.z = lz, clast.obs = 25, method = "linear"
    )),
    225 + 25 / lz * (1 - exp(-20 * lz)),
    tolerance = 1e-10
  )

  # Through pk.nca(): post-bolus (24, 90) is left out of [0, 24] for all
  # parameters, so auclast = 225, aucint.last = 225, aucint.all = 425, and
  # aucint.inf.obs = 425 (lambda.z NA falls back to AUCall).
  o_zero <- PKNCAdata(
    PKNCAconc(data.frame(id = 1, time = time, conc = conc_zero), conc ~ time | id),
    PKNCAdose(
      data.frame(id = 1, time = doses, dose = 100),
      dose ~ time | id,
      route = "intravascular"
    ),
    intervals = data.frame(
      start = 0, end = 24,
      auclast = TRUE, aucint.last = TRUE, aucint.all = TRUE,
      aucint.inf.obs = TRUE
    ),
    options = list(auc.method = "linear")
  )
  expect_warning(
    res_zero <- as.data.frame(pk.nca(o_zero)),
    class = "pknca_warning_halflife_too_few_points"
  )
  val_zero <- stats::setNames(res_zero$PPORRES, res_zero$PPTESTCD)
  expect_equal(val_zero[["aucint.last"]], 225)
  expect_equal(val_zero[["aucint.all"]], 425)
  expect_equal(val_zero[["aucint.inf.obs"]], 425)
  expect_equal(val_zero[["auclast"]], 225)

  # Example 2 (conc = 4 at 20 h):
  #   Dose 1 own samples (0,100), (2,50), (4,25), (20,4):
  #   AUClast = AUCall = 150 + 75 + 232 = 457;
  #   AUCinf,obs = 457 + 4 / lz * (1 - exp(-4 * lz)).
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    457
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    457
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      lambda.z = lz, clast.obs = 4, method = "linear"
    )),
    457 + 4 / lz * (1 - exp(-4 * lz)),
    tolerance = 1e-10
  )

  # Through pk.nca(): post-bolus (24, 90) is left out of [0, 24] for all
  # parameters, so auclast = 457, aucint.last = 457, aucint.all = 457, and
  # aucint.inf.obs extrapolates from dose 1's Clast (4) with dose 1's lambda.z.
  o_pos <- PKNCAdata(
    PKNCAconc(data.frame(id = 1, time = time, conc = conc_pos), conc ~ time | id),
    PKNCAdose(
      data.frame(id = 1, time = doses, dose = 100),
      dose ~ time | id,
      route = "intravascular"
    ),
    intervals = data.frame(
      start = 0, end = 24,
      auclast = TRUE, aucint.last = TRUE, aucint.all = TRUE,
      aucint.inf.obs = TRUE
    ),
    options = list(auc.method = "linear")
  )
  res_pos <- as.data.frame(pk.nca(o_pos))
  val_pos <- stats::setNames(res_pos$PPORRES, res_pos$PPTESTCD)
  lz_pos <- val_pos[["lambda.z"]]
  expect_equal(val_pos[["aucint.last"]], 457)
  expect_equal(val_pos[["aucint.all"]], 457)
  expect_equal(
    val_pos[["aucint.inf.obs"]],
    457 + 4 / lz_pos * (1 - exp(-4 * lz_pos)),
    tolerance = 1e-10
  )
  expect_equal(val_pos[["auclast"]], 457)

  # Default auc.method ("lin up/log down") through pk.nca(): aucint.inf.obs and
  # aucint.inf.pred match the same dataset without the post-bolus sample at 24.
  o_pos_def <- PKNCAdata(
    PKNCAconc(data.frame(id = 1, time = time, conc = conc_pos), conc ~ time | id),
    PKNCAdose(
      data.frame(id = 1, time = doses, dose = 100),
      dose ~ time | id,
      route = "intravascular"
    ),
    intervals = data.frame(
      start = 0, end = 24,
      aucint.inf.obs = TRUE, aucint.inf.pred = TRUE
    )
  )
  res_pos_def <- as.data.frame(pk.nca(o_pos_def))
  val_pos_def <- stats::setNames(res_pos_def$PPORRES, res_pos_def$PPTESTCD)
  expect_equal(val_pos_def[["aucint.inf.obs"]], 412.218684528391, tolerance = 1e-8)
  expect_equal(val_pos_def[["aucint.inf.pred"]], 411.905673542061, tolerance = 1e-8)

  # Dose inside the interval [0, 48] or [22, 48]: the piece before the post-bolus
  # sample is integrated as if the interval ended at the bolus, so areas add up.
  # Dose 1 (conc_zero): AUClast(0,24) = 225, AUCall(0,24) = 425.
  # Dose 1 (conc_pos): AUClast(0,24) = 457, AUCinf(0,24) = 468.541560,
  #   AUCinf(22,24) = 4.780671.
  # Dose 2: AUClast(24,48) = 265, AUCinf(24,48) = 375.314906.
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_zero, time = time, start = 0, end = 48,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    490
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_zero, time = time, start = 0, end = 48,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    690
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_pos, time = time, start = 0, end = 48,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    722
  )
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = conc_pos, time = time, start = 0, end = 48,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    722
  )
  auc_0_24 <- 457 + 4 / lz * (1 - exp(-4 * lz))
  auc_24_48 <- 265 + 20 / lz * (1 - exp(-18 * lz))
  auc_22_24 <- 4 * exp(-2 * lz) / lz * (1 - exp(-2 * lz))
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc_pos, time = time, start = 0, end = 48,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      lambda.z = lz, clast.obs = 20, method = "linear"
    )),
    auc_0_24 + auc_24_48,
    tolerance = 1e-10
  )
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc_pos, time = time, start = 22, end = 48,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      lambda.z = lz, clast.obs = 20, method = "linear"
    )),
    auc_22_24 + auc_24_48,
    tolerance = 1e-10
  )
  # AUMC over [0, 48] weights both pieces from interval[1] = 0
  aumc_0_24 <- as.numeric(pk.calc.aumcint.inf.obs(
    conc = conc_pos, time = time, start = 0, end = 24,
    time.dose = doses, route = "intravascular", duration.dose = 0,
    lambda.z = lz, clast.obs = 4, method = "linear"
  ))
  aumc_24_48 <- as.numeric(pk.calc.aumcint.inf.obs(
    conc = conc_pos, time = time, start = 24, end = 48,
    time.dose = doses, route = "intravascular", duration.dose = 0,
    lambda.z = lz, clast.obs = 20, method = "linear"
  ))
  expect_equal(
    as.numeric(pk.calc.aumcint.inf.obs(
      conc = conc_pos, time = time, start = 0, end = 48,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      lambda.z = lz, clast.obs = 20, method = "linear"
    )),
    aumc_0_24 + aumc_24_48 + 24 * auc_24_48,
    tolerance = 1e-10
  )
  # Interval ending between (24, 90) and (26, 45) still interpolates from (24, 90)
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_pos, time = time, start = 0, end = 25,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    457 + (90 + 67.5) / 2,
    tolerance = 1e-10
  )

  # Single IV bolus dose at the earliest sample: no earlier dose exists
  expect_equal(
    as.numeric(pk.calc.aucint.all(
      conc = c(15, 0, 0, 0, 12, 6), time = c(5, 19, 20, 21, 32, 39),
      start = 24, end = 48, time.dose = 5,
      route = "intravascular", duration.dose = 0
    )),
    (12 * 2^(8 / 7) - 12) / log(2^(8 / 7)) * 8 + (12 - 6) / log(2) * 7,
    tolerance = 1e-10
  )

  # Duplicated IV bolus dose times match unique dose times
  expect_equal(
    as.numeric(pk.calc.aucint.inf.obs(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = c(0, 24, 24), route = "intravascular", duration.dose = 0,
      lambda.z = lz, clast.obs = 4, method = "linear"
    )),
    auc_0_24,
    tolerance = 1e-10
  )

  # Invalid route or duration.dose length aborts with classed error
  expect_error(
    pk.calc.aucint.last(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = rep("intravascular", 3L), duration.dose = 0
    ),
    class = "pknca_error_route_dose_length"
  )
  expect_error(
    pk.calc.aucint.last(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = c(0, 0, 0)
    ),
    class = "pknca_error_duration_dose_length"
  )

  # IV infusion (duration.dose > 0): post-bolus rule does not apply.
  # Example 1 drops (20, 0) as middle BLQ -> 225 + (25+90)/2 * 20 = 1375.
  # Example 2 integrates (20, 4) -> (24, 90) -> 457 + (4+90)/2 * 4 = 645.
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_zero, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 1,
      method = "linear"
    )),
    1375
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = conc_pos, time = time, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 1,
      method = "linear"
    )),
    645
  )

  # Degenerate: only a post-bolus sample at window_end leaves no earlier data
  expect_equal(
    pk.calc.aucint.last(
      conc = c(90, 45, 20), time = c(24, 26, 30), start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    ),
    structure(
      NA_real_,
      exclude = "no concentration data before the dose after the interval"
    )
  )

  # Falling metabolite (14 < 20) and equal-to-previous (14 == 14) at an IV
  # bolus stay predose: [0, 24] includes t = 24 and [0, 30] does not split.
  t_met <- c(0, 1, 4, 12, 24, 24.5, 30)
  c_met <- c(0, 5, 12, 20, 14, 13.5, 17)
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = c_met, time = t_met, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    2.5 + 25.5 + 128 + 204
  )
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = c_met, time = t_met, start = 0, end = 30,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    2.5 + 25.5 + 128 + 204 + (14 + 13.5) / 2 * 0.5 + (13.5 + 17) / 2 * 5.5
  )
  c_eq <- c(0, 5, 12, 14, 14, 13.5, 10)
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = c_eq, time = t_met, start = 0, end = 24,
      time.dose = doses, route = "intravascular", duration.dose = 0,
      method = "linear"
    )),
    300
  )
})

test_that("pk.calc.aucint cleans the whole profile when no sample lies between the prior dose and interval start", {
  # Doses at 2 (IV bolus), 5 (IV bolus), 8 (extravascular); conc.blq = "drop"
  # drops (9, 0), leaving (7, 5) before dose 8 and (16, 9) after it.  AUClast
  # extrapolates 0 at dose 8, interpolates linearly to 5.625 at 13, integrates
  # [13, 16] = 3 * (5.625 + 9) / 2 = 21.9375, and adds 0 on [16, 17].
  res <- pk.calc.aucint(
    conc = c(20, NA, NA, 1, 5, 0, 9),
    time = c(1, 4, 5, 6, 7, 9, 16),
    interval = c(13, 17),
    auc.type = "AUClast",
    time.dose = c(2, 5, 8),
    route = c("intravascular", "intravascular", "extravascular"),
    duration.dose = c(0, 0, 0),
    conc.blq = "drop"
  )
  expect_equal(as.numeric(res), 21.9375, tolerance = 1e-12)
  expect_null(attr(res, "exclude"))

  # AUCinf with an earlier dose before the interval and no sample in [1, 9)
  # extrapolates (0, 5) to dose 1 with lambda.z = 0.2 -> c(1) = 5*exp(-0.2),
  # log-down to (11, 1) (after (9, 0) is dropped) gives c(5) = c1 * (1/c1)^0.4.
  c1 <- 5 * exp(-0.2)
  c5 <- c1 * (1 / c1)^0.4
  expected_inf <- (c5 - 1) * (11 - 5) / log(c5 / 1)
  res_inf <- pk.calc.aucint(
    conc = c(5, 0, 1, 2, 5),
    time = c(0, 9, 11, 13, 15),
    interval = c(5, 11),
    auc.type = "AUCinf",
    time.dose = c(1, 15),
    route = c("extravascular", "intravascular"),
    duration.dose = c(0, 1),
    lambda.z = 0.2,
    conc.blq = "drop"
  )
  expect_equal(as.numeric(res_inf), expected_inf, tolerance = 1e-10)
  expect_null(attr(res_inf, "exclude"))

  # Dropping all BLQ samples before the dose after the interval reports no data
  # before that dose
  res_empty_win <- pk.calc.aucint(
    conc = c(0, 0, 1, 0, 0, 9),
    time = c(3, 7, 10, 11, 14, 15),
    interval = c(0, 2),
    auc.type = "AUCall",
    time.dose = 8,
    route = "intravascular",
    duration.dose = 1,
    lambda.z = 0.2,
    conc.blq = "drop"
  )
  expect_identical(
    res_empty_win,
    structure(
      NA_real_,
      exclude = "no concentration data before the dose after the interval"
    )
  )
})

test_that("pk.calc.aucint forwards conc.origin and rejects unknown arguments", {
  # Without dosing data, conc.origin = 5 matches time.dose = 0:
  # [0, 1] log down 5 -> 1 (4 / log(5)), [1, 2] lin up 1 -> 2 (1.5),
  # [2, 3] log down 2 -> 1 (1 / log(2)).
  expected_auc <- 4 / log(5) + 1.5 + 1 / log(2)
  auc_no_dose <- pk.calc.aucint.last(
    conc = c(1, 2, 1), time = 1:3, start = 0, end = 3, conc.origin = 5
  )
  auc_with_dose <- pk.calc.aucint.last(
    conc = c(1, 2, 1), time = 1:3, start = 0, end = 3,
    conc.origin = 5, time.dose = 0
  )
  expect_equal(as.numeric(auc_no_dose), expected_auc, tolerance = 1e-12)
  expect_equal(as.numeric(auc_with_dose), expected_auc, tolerance = 1e-12)

  # conc.origin = NA gives NA with warning and reason both with and without
  # dosing data
  expected_na_origin <- structure(
    NA_real_,
    exclude = paste(
      "Some interpolated/extrapolated concentration values are missing",
      "(may be due to interpolating or extrapolating over a dose with lambda.z=NA).",
      "Time points with missing data are: ",
      "0"
    )
  )
  expect_warning(
    res_na_nodose <- pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, start = 0, end = 3, conc.origin = NA
    ),
    class = "pknca_warning_missing_interpolated_concentrations"
  )
  expect_identical(res_na_nodose, expected_na_origin)
  expect_warning(
    res_na_dose <- pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, start = 0, end = 3,
      conc.origin = NA, time.dose = 0
    ),
    class = "pknca_warning_missing_interpolated_concentrations"
  )
  expect_identical(res_na_dose, expected_na_origin)

  # Misspelled, unrelated, unnamed, and duplicate arguments abort whether or
  # not boundaries are missing
  err_typo_miss <- expect_error(
    pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, start = 0, end = 3, conc.orign = 5
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_typo_miss),
    "Unknown argument(s): conc.orign (did you mean conc.origin?)."
  )
  err_typo_in <- expect_error(
    pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, start = 1, end = 3, conc.orign = 5
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_typo_in),
    "Unknown argument(s): conc.orign (did you mean conc.origin?)."
  )
  err_unrel <- expect_error(
    pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, start = 1, end = 3, bad_arg = 5
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(conditionMessage(err_unrel), "Unknown argument(s): bad_arg.")
  err_unnamed <- expect_error(
    pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, interval = NULL, start = 1, end = 3,
      clast = 1, lambda.z = NA, time.dose = NULL,
      route = "extravascular", duration.dose = 0,
      method = NULL, conc.blq = NULL, conc.na = NULL, check = TRUE, 99
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unnamed),
    "Unknown argument(s): (unnamed)."
  )
  err_dup <- expect_error(
    pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, start = 1, end = 3,
      conc.origin = 1, conc.origin = 2
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dup),
    "Duplicate argument(s): conc.origin."
  )
  expect_error(
    pk.calc.aucint.last(
      conc = c(1, 2, 1), time = 1:3, start = 1, end = 3, conc.origin = "A"
    ),
    class = "pknca_error_conc_origin_invalid"
  )
})

test_that("pk.calc.aucint matches rounded sample, bolus, and interval end times", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(100, 80, 60, 40, 95, 70, 50)
  expected_first <- 1 / log(5 / 4) + 1 / log(4 / 3) + 2 / log(3 / 2)
  expected_second <- 2.5 / log(95 / 70) + 2 / log(70 / 50)

  for (ts in vals) {
    for (td in vals) {
      for (iv_end in vals) {
        tag <- sprintf("ts=%a td=%a end=%a", ts, td, iv_end)
        auc_first <- pk.calc.aucint.last(
          conc = conc_base,
          time = c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5),
          interval = c(0, iv_end),
          time.dose = c(0, td),
          route = "intravascular",
          duration.dose = 0
        )
        expect_equal(as.numeric(auc_first), expected_first, tolerance = 1e-12, info = tag)
      }
      # Interval spanning the bolus splits cleanly regardless of rounding
      auc_span <- pk.calc.aucint.last(
        conc = conc_base,
        time = c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5),
        interval = c(0, 0.5),
        time.dose = c(0, td),
        route = "intravascular",
        duration.dose = 0
      )
      expect_equal(
        as.numeric(auc_span),
        expected_first + expected_second,
        tolerance = 1e-12
      )
    }
  }

  # Two distinct samples within tolerance: exact match wins.
  auc_two <- pk.calc.aucint.last(
    conc = c(100, 80, 60, 40, 20, 95, 70, 50),
    time = c(0, 0.05, 0.1, 0.2, 0.3 - 1e-9, 0.3, 0.4, 0.5),
    interval = c(0, 0.3),
    time.dose = c(0, 0.3),
    route = "intravascular",
    duration.dose = 0
  )
  expected_two <- expected_first + (0.1 - 1e-9) * (40 - 20) / log(40 / 20)
  expect_equal(as.numeric(auc_two), expected_two, tolerance = 1e-12)
})

test_that("pk.calc.aucint snaps sample and dose times consistently across all routes", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(10, 100, 80, 60, 40, 95, 70, 50)
  auc_second <- 2.5 / log(95 / 70) + 2 / log(70 / 50)
  auc_first_bolus <- 1 / log(5 / 4) + 1 / log(4 / 3) + 1 / log(3 / 2)
  auc_first_predose <- auc_first_bolus + 0.05 * (40 + 95) / 2

  cases <- data.frame(
    route = c(
      "extravascular", "extravascular",
      "intravascular", "intravascular",
      "intravascular", "intravascular"
    ),
    duration = c(0, 0, 0.05, 0.05, 0, 0),
    window = c("after", "before", "after", "before", "after", "before"),
    expected = c(
      auc_second, auc_first_predose,
      auc_second, auc_first_predose,
      auc_second, auc_first_bolus
    ),
    stringsAsFactors = FALSE
  )

  for (i in seq_len(nrow(cases))) {
    rt <- rep(cases$route[i], 3L)
    dur <- rep(cases$duration[i], 3L)
    for (ts in vals) {
      for (td in vals) {
        for (tb in vals) {
          st <- if (cases$window[i] == "after") tb else 0.1
          en <- if (cases$window[i] == "after") 0.5 else tb
          tag <- sprintf(
            "%s dur=%g %s ts=%a td=%a tb=%a",
            cases$route[i], cases$duration[i], cases$window[i], ts, td, tb
          )
          res <- pk.calc.aucint.last(
            conc = conc_base,
            time = c(0, 0.1, 0.15, 0.2, 0.25, ts, 0.4, 0.5),
            start = st,
            end = en,
            time.dose = c(0, 0.1, td),
            route = rt,
            duration.dose = dur
          )
          expect_equal(
            as.numeric(res), cases$expected[i], tolerance = 1e-12, info = tag
          )
        }
      }
    }
  }

  # Direct call decides post-bolus on measured values regardless of conc.blq
  # or conc.na: (12, 30) > (11, 0) and (12, 30) > (13, 10) -> excluded from [0, 12]
  t_blq <- c(0, 1, 11, 12, 13, 14)
  c_blq <- c(100, 50, 0, 30, 10, 5)
  expected_50 <- 50 / log(2)
  for (blq_opt in list(NULL, "drop", "keep")) {
    res_blq <- pk.calc.aucint.last(
      conc = c_blq, time = t_blq, start = 0, end = 12,
      time.dose = c(0, 12), route = "intravascular", duration.dose = 0,
      conc.blq = blq_opt
    )
    expect_equal(as.numeric(res_blq), expected_50, tolerance = 1e-12)
  }

  # Missing value before bolus is skipped even when conc.na = 0: prev measured
  # is (1, 50) > 30, so (12, 30) stays predose in [0, 12].
  c_na_before <- c(100, 50, NA_real_, 30, 10, 5)
  expected_predose <- 50 / log(2) + 11 * (50 - 30) / log(50 / 30)
  expect_equal(
    as.numeric(pk.calc.aucint.last(
      conc = c_na_before, time = t_blq, start = 0, end = 12,
      time.dose = c(0, 12), route = "intravascular", duration.dose = 0,
      conc.na = 0
    )),
    expected_predose,
    tolerance = 1e-12
  )
})

test_that("pk.calc.aucint returns NA when dropping BLQ empties the piece before an inner IV bolus", {
  # t = 0 (BLQ) is below (12, 100) and (12, 100) is above (18, 50), so t = 12
  # is a post-bolus sample that splits [0, 24] at 12; conc.blq = "drop" leaves
  # the [0, 12] piece with no observations.
  res <- pk.calc.aucint.last(
    conc = c(0, 100, 50, 25),
    time = c(0, 12, 18, 24),
    interval = c(0, 24),
    time.dose = 12,
    route = "intravascular",
    duration.dose = 0,
    conc.blq = "drop"
  )
  expect_identical(
    res,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
})

test_that("pk.calc.aucint contributes zero for an all-BLQ piece before an inner IV bolus", {
  # Keeping BLQ leaves the [0, 12] piece before the inner post-bolus sample at
  # t = 12 with only zero concentrations, so that piece contributes 0 and the
  # total equals the [12, 24] piece weighted from the interval start (t = 0).
  res_lin <- pk.calc.aucint.last(
    conc = c(0, 100, 50, 25),
    time = c(0, 12, 18, 24),
    interval = c(0, 24),
    time.dose = 12,
    route = "intravascular",
    duration.dose = 0,
    method = "linear"
  )
  expect_equal(as.numeric(res_lin), 675)
  expect_identical(
    attr(res_lin, "method"),
    c(
      "AUC: linear",
      "Interpolation: dose-aware",
      "Extrapolation: none"
    )
  )
  expect_null(attr(res_lin, "exclude", exact = TRUE))

  res_log <- pk.calc.aucint.last(
    conc = c(0, 100, 50, 25),
    time = c(0, 12, 18, 24),
    interval = c(0, 24),
    time.dose = 12,
    route = "intravascular",
    duration.dose = 0
  )
  expect_equal(as.numeric(res_log), 450 / log(2), tolerance = 1e-12)

  res_aumc <- pk.calc.aumcint.last(
    conc = c(0, 100, 50, 25),
    time = c(0, 12, 18, 24),
    interval = c(0, 24),
    time.dose = 12,
    route = "intravascular",
    duration.dose = 0,
    method = "linear"
  )
  expect_equal(as.numeric(res_aumc), 10800)

  res_inf <- pk.calc.aucint.inf.obs(
    conc = c(0, 100, 50, 25),
    time = c(0, 12, 18, 24),
    interval = c(0, 30),
    time.dose = 12,
    route = "intravascular",
    duration.dose = 0,
    lambda.z = log(2) / 6,
    clast.obs = 25,
    method = "linear"
  )
  expect_equal(as.numeric(res_inf), 675 + 75 / log(2), tolerance = 1e-12)
  expect_identical(
    attr(res_inf, "method"),
    c(
      "AUC: linear",
      "Interpolation: dose-aware",
      "Extrapolation: half-life"
    )
  )

  res_multi_blq <- pk.calc.aucint.last(
    conc = c(0, 0, 100, 50, 25),
    time = c(0, 6, 12, 18, 24),
    interval = c(0, 24),
    time.dose = c(0, 12),
    route = "intravascular",
    duration.dose = 0,
    method = "linear"
  )
  expect_equal(as.numeric(res_multi_blq), 675)
})

# Top-level helpers for the paired auxc vs auxcint input-check table tests.
eval_with_expected_warnings <- function(fn, args, warn_classes, info) {
  n_warn <- length(warn_classes)
  if (n_warn == 0L) {
    expect_no_warning(res <- do.call(fn, args))
    return(res)
  }
  if (n_warn == 1L) {
    expect_warning(
      res <- do.call(fn, args),
      class = warn_classes[1L],
      info = info
    )
    return(res)
  }
  expect_warning(
    expect_warning(
      res <- do.call(fn, args),
      class = warn_classes[1L],
      info = info
    ),
    class = warn_classes[2L],
    info = info
  )
  res
}

expect_paired_auc_result <- function(fn, args, spec, info) {
  if (!is.na(spec$err)) {
    if (length(spec$warn) == 0L) {
      expect_no_warning(
        expect_error(do.call(fn, args), class = spec$err, info = info)
      )
    } else {
      expect_error(do.call(fn, args), class = spec$err, info = info)
    }
    return(invisible(NULL))
  }
  res <- eval_with_expected_warnings(fn, args, spec$warn, info = info)
  if (is.na(spec$val)) {
    expect_identical(as.numeric(res), NA_real_, info = info)
  } else {
    expect_equal(as.numeric(res), spec$val, tolerance = 1e-8, info = info)
  }
  if (is.na(spec$exclude)) {
    expect_null(attr(res, "exclude", exact = TRUE), info = info)
  } else {
    expect_identical(
      attr(res, "exclude", exact = TRUE),
      spec$exclude,
      info = info
    )
  }
  invisible(res)
}

build_paired_auc_args <- function(row, for_aucint) {
  args <- list(
    conc = row$conc,
    time = row$time,
    interval = row$interval,
    auc.type = row$auc_type,
    method = row$method,
    check = row$check
  )
  if (isTRUE(row$pass_lz)) {
    args["lambda.z"] <- list(row$lambda_z)
  }
  if (isTRUE(row$pass_clast)) {
    args["clast"] <- list(row$clast)
  }
  if (for_aucint && !is.null(row$time_dose)) {
    args$time.dose <- row$time_dose
  }
  args
}

test_that("pk.calc.auxc() and pk.calc.auxcint() align on bad, empty, single-point, snapped, and all-zero inputs", {
  one_pt_msg <-
    "AUC cannot be calculated with only one measured concentration"
  no_data_msg <- "No data for AUC calculation"
  hl_na_msg <- "the half-life is NA"
  clast_na_msg <- "clast is NA"
  dne_msg <- "DO NOT EXCLUDE"
  empty_warns <- c("pknca_warning_no_time", "pknca_warning_no_concentration")
  single_t0_warns <- c(
    "pknca_warning_missing_interpolated_concentrations",
    "pknca_warning_interp_extrap_conc_dose"
  )

  # One table driving both pk.calc.auc()/pk.calc.aumc() and
  # pk.calc.aucint()/pk.calc.aumcint() with exact value, exclude, and class.
  cases <- list(
    list(
      name = "single point at 2h keeps conc.origin triangle in aucint (AUC)",
      metric = "auc", conc = 4, time = 2, interval = c(0, 24),
      auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = 0,
      auxc = list(
        val = NA_real_, exclude = one_pt_msg, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 4, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "single point at 2h keeps conc.origin triangle in aumcint (AUMC)",
      metric = "aumc", conc = 4, time = 2, interval = c(0, 24),
      auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = 0,
      auxc = list(
        val = NA_real_, exclude = one_pt_msg, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 8, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "single point at 0h with dose at 0h gives NA with auclast reason (AUC)",
      metric = "auc", conc = 4, time = 0, interval = c(0, 24),
      auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = 0,
      auxc = list(
        val = NA_real_, exclude = one_pt_msg, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = one_pt_msg, err = NA_character_,
        warn = single_t0_warns
      )
    ),
    list(
      name = "single point at 0h with dose at 0h gives NA with auclast reason (AUMC)",
      metric = "aumc", conc = 4, time = 0, interval = c(0, 24),
      auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = 0,
      auxc = list(
        val = NA_real_, exclude = one_pt_msg, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = one_pt_msg, err = NA_character_,
        warn = single_t0_warns
      )
    ),
    list(
      name = "empty data without time.dose gives No data for AUC calculation (AUC)",
      metric = "auc", conc = numeric(), time = numeric(), interval = c(0, 2),
      auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = no_data_msg, err = NA_character_,
        warn = empty_warns
      ),
      auxcint = list(
        val = NA_real_, exclude = no_data_msg, err = NA_character_,
        warn = empty_warns
      )
    ),
    list(
      name = "empty data without time.dose gives No data for AUC calculation (AUMC)",
      metric = "aumc", conc = numeric(), time = numeric(), interval = c(0, 2),
      auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NA_real_,
      auxc = list(
        val = NA_real_, exclude = no_data_msg, err = NA_character_,
        warn = empty_warns
      ),
      auxcint = list(
        val = NA_real_, exclude = no_data_msg, err = NA_character_,
        warn = empty_warns
      )
    ),
    list(
      name = "AUCinf with lambda.z = NA and end = Inf carries half-life reason (AUC)",
      metric = "auc", conc = c(0, 2, 1), time = 0:2, interval = c(0, Inf),
      auc_type = "AUCinf", method = "linear", check = TRUE,
      pass_lz = TRUE, lambda_z = NA_real_, pass_clast = TRUE, clast = 1,
      time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "AUMCinf with lambda.z = NA and end = Inf carries half-life reason (AUMC)",
      metric = "aumc", conc = c(0, 2, 1), time = 0:2, interval = c(0, Inf),
      auc_type = "AUCinf", method = "linear", check = TRUE,
      pass_lz = TRUE, lambda_z = NA_real_, pass_clast = TRUE, clast = 1,
      time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "check = FALSE with NA and zero concentrations gives 0 (AUC)",
      metric = "auc", conc = c(0, NA_real_, 0), time = 0:2, interval = c(0, 2),
      auc_type = "AUClast", method = "linear", check = FALSE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      ),
      auxcint = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      )
    ),
    list(
      name = "check = FALSE with NA and zero concentrations gives 0 (AUMCinf)",
      metric = "aumc", conc = c(0, NA_real_, 0), time = 0:2, interval = c(0, 2),
      auc_type = "AUCinf", method = "linear", check = FALSE,
      pass_lz = TRUE, lambda_z = 0.5, pass_clast = TRUE, clast = NA_real_,
      time_dose = NULL,
      auxc = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      ),
      auxcint = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      )
    ),
    list(
      name = "check = NA aborts with pknca_error_check_invalid (AUC)",
      metric = "auc", conc = c(0, 4, 2), time = 0:2, interval = c(0, 2),
      auc_type = "AUClast", method = "linear", check = NA,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_check_invalid", warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_check_invalid", warn = character()
      )
    ),
    list(
      name = "check = NA aborts with pknca_error_check_invalid (AUMC)",
      metric = "aumc", conc = c(0, 4, 2), time = 0:2, interval = c(0, 2),
      auc_type = "AUClast", method = "linear", check = NA,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_check_invalid", warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_check_invalid", warn = character()
      )
    ),
    list(
      name = "lambda.z = 'bad' with end <= tlast aborts pknca_error_lambdaz_invalid",
      metric = "auc", conc = c(0, 4, 2, 1), time = c(0, 1, 2, 4),
      interval = c(0, 2), auc_type = "AUCinf", method = "linear", check = TRUE,
      pass_lz = TRUE, lambda_z = "bad", pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_lambdaz_invalid", warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_lambdaz_invalid", warn = character()
      )
    ),
    list(
      name = "clast = 'bad' with end <= tlast aborts pknca_error_clast_invalid",
      metric = "auc", conc = c(0, 4, 2, 1), time = c(0, 1, 2, 4),
      interval = c(0, 2), auc_type = "AUCinf", method = "linear", check = TRUE,
      pass_lz = TRUE, lambda_z = 0.5, pass_clast = TRUE, clast = "bad",
      time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_clast_invalid", warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = NA_character_,
        err = "pknca_error_clast_invalid", warn = character()
      )
    ),
    list(
      name = "clast = NA with usable lambda.z and end = Inf returns NA with reason (AUC)",
      metric = "auc", conc = c(0, 4, 2, 1), time = c(0, 1, 2, 4),
      interval = c(0, Inf), auc_type = "AUCinf", method = "linear",
      check = TRUE, pass_lz = TRUE, lambda_z = 0.5, pass_clast = TRUE,
      clast = NA_real_, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "clast = NA with usable lambda.z and end = 6 returns NA with reason (AUMC)",
      metric = "aumc", conc = c(0, 4, 2, 1), time = c(0, 1, 2, 4),
      interval = c(0, 6), auc_type = "AUCinf", method = "linear", check = TRUE,
      pass_lz = TRUE, lambda_z = 0.5, pass_clast = TRUE, clast = NA_real_,
      time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = "pknca_warning_aucinf_finite_interval"
      ),
      auxcint = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "rounded start time 1e-12 snaps to 0 (AUC)",
      metric = "auc", conc = c(0, 4, 2), time = c(1e-12, 1, 2),
      interval = c(0, 2), auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 5, exclude = NA_character_, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 5, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "rounded start time 1e-12 snaps to 0 (AUMC)",
      metric = "aumc", conc = c(0, 4, 2), time = c(1e-12, 1, 2),
      interval = c(0, 2), auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 6, exclude = NA_character_, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 6, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "rounded end time 2 + 1e-12 snaps to 2 (AUC)",
      metric = "auc", conc = c(0, 4, 2, 0), time = c(0, 1, 2 + 1e-12, 4),
      interval = c(0, 2), auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 5, exclude = NA_character_, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 5, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "exact start time 0 wins over 1e-12",
      metric = "auc", conc = c(0, 10, 4, 2), time = c(0, 1e-12, 1, 2),
      interval = c(0, 2), auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 10, exclude = NA_character_, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 10, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "exact end time 2 wins over 2 + 1e-12",
      metric = "auc", conc = c(0, 4, 2, 10), time = c(0, 1, 2, 2 + 1e-12),
      interval = c(0, 2), auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 5, exclude = NA_character_, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 5, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "all-zero trailing sub-interval sets DO NOT EXCLUDE (AUClast)",
      metric = "auc", conc = c(0, 2, 0, 0), time = c(0, 1, 2, 4),
      interval = c(2, 4), auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      ),
      auxcint = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      )
    ),
    list(
      name = "all-zero trailing sub-interval sets DO NOT EXCLUDE (AUCall)",
      metric = "auc", conc = c(0, 2, 0, 0), time = c(0, 1, 2, 4),
      interval = c(2, 4), auc_type = "AUCall", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      ),
      auxcint = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      )
    ),
    list(
      name = "all-zero leading sub-interval sets DO NOT EXCLUDE (AUMClast)",
      metric = "aumc", conc = c(0, 0, 5), time = c(0, 1, 2),
      interval = c(0, 1), auc_type = "AUClast", method = "linear", check = TRUE,
      pass_lz = FALSE, pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      ),
      auxcint = list(
        val = 0, exclude = dne_msg, err = NA_character_, warn = character()
      )
    ),
    list(
      name = "NA_character_ lambda.z past tlast gives NA with half-life reason (AUC)",
      metric = "auc", conc = c(4, 3, 2), time = 0:2,
      interval = c(3, Inf), auc_type = "AUCinf", method = "lin up/log down",
      check = TRUE, pass_lz = TRUE, lambda_z = NA_character_,
      pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = "pknca_warning_auc_after_max_time"
      ),
      auxcint = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "NA_complex_ lambda.z past tlast gives NA with half-life reason (AUMC)",
      metric = "aumc", conc = c(4, 3, 2), time = 0:2,
      interval = c(3, Inf), auc_type = "AUCinf", method = "lin up/log down",
      check = TRUE, pass_lz = TRUE, lambda_z = NA_complex_,
      pass_clast = FALSE, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = "pknca_warning_auc_after_max_time"
      ),
      auxcint = list(
        val = NA_real_, exclude = hl_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "NA_character_ clast past tlast gives NA with clast reason (AUC)",
      metric = "auc", conc = c(4, 3, 2), time = 0:2,
      interval = c(3, Inf), auc_type = "AUCinf", method = "lin up/log down",
      check = TRUE, pass_lz = TRUE, lambda_z = 0.5,
      pass_clast = TRUE, clast = NA_character_, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = "pknca_warning_auc_after_max_time"
      ),
      auxcint = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "NA_character_ clast over finite extrapolated interval gives NA with clast reason (AUC)",
      metric = "auc", conc = c(4, 3, 2), time = 0:2,
      interval = c(0, 4), auc_type = "AUCinf", method = "lin up/log down",
      check = TRUE, pass_lz = TRUE, lambda_z = 0.5,
      pass_clast = TRUE, clast = NA_character_, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = "pknca_warning_aucinf_finite_interval"
      ),
      auxcint = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "NA_integer_ clast over finite extrapolated interval gives NA with clast reason (AUMC)",
      metric = "aumc", conc = c(4, 3, 2), time = 0:2,
      interval = c(0, 4), auc_type = "AUCinf", method = "lin up/log down",
      check = TRUE, pass_lz = TRUE, lambda_z = 0.5,
      pass_clast = TRUE, clast = NA_integer_, time_dose = NULL,
      auxc = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = "pknca_warning_aucinf_finite_interval"
      ),
      auxcint = list(
        val = NA_real_, exclude = clast_na_msg, err = NA_character_,
        warn = character()
      )
    ),
    list(
      name = "integer lambda.z and clast give same result as double (AUC)",
      metric = "auc", conc = c(4, 3, 2), time = 0:2,
      interval = c(0, Inf), auc_type = "AUCinf", method = "linear",
      check = TRUE, pass_lz = TRUE, lambda_z = 1L,
      pass_clast = TRUE, clast = 2L, time_dose = NULL,
      auxc = list(
        val = 8, exclude = NA_character_, err = NA_character_,
        warn = character()
      ),
      auxcint = list(
        val = 8, exclude = NA_character_, err = NA_character_,
        warn = character()
      )
    )
  )

  # Every invalid lambda.z and clast value aborts with the same classed error
  # in both auxc and auxcint, whether or not the half-life is used.
  invalid_arg_cases <- list(
    list(arg = "lambda.z", val = -1, err = "pknca_error_numeric_between"),
    list(arg = "lambda.z", val = 0, err = "pknca_error_numeric_between"),
    list(arg = "lambda.z", val = Inf, err = "pknca_error_numeric_between"),
    list(arg = "lambda.z", val = -Inf, err = "pknca_error_numeric_between"),
    list(arg = "lambda.z", val = TRUE, err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = FALSE, err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = "bad", err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = numeric(0), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = logical(0), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = character(0), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = c(0.1, 0.2), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = c(NA, NA), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = NULL, err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = list(0.1), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = list(NA), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = factor("0.1"), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = factor(NA), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = as.Date("2020-01-01"), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = as.Date(NA), err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = 1 + 0i, err = "pknca_error_lambdaz_invalid"),
    list(arg = "lambda.z", val = raw(1), err = "pknca_error_lambdaz_invalid"),
    list(arg = "clast", val = TRUE, err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = FALSE, err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = "bad", err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = numeric(0), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = logical(0), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = character(0), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = c(1, 2), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = c(NA, NA), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = NULL, err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = list(1), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = list(NA), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = factor("1"), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = factor(NA), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = as.Date("2020-01-01"), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = as.Date(NA), err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = 1 + 0i, err = "pknca_error_clast_invalid"),
    list(arg = "clast", val = raw(1), err = "pknca_error_clast_invalid")
  )
  for (item in invalid_arg_cases) {
    for (int_end in c(2, Inf)) {
      for (metric in c("auc", "aumc")) {
        err_spec <- list(
          val = NA_real_, exclude = NA_character_,
          err = item$err, warn = character()
        )
        cases[[length(cases) + 1L]] <- list(
          name = sprintf(
            "invalid %s = %s over [0, %s] (%s)",
            item$arg, paste(deparse(item$val), collapse = ""), int_end, metric
          ),
          metric = metric, conc = c(4, 3, 2), time = 0:2,
          interval = c(0, int_end), auc_type = "AUCinf",
          method = "lin up/log down", check = TRUE,
          pass_lz = TRUE,
          lambda_z = if (item$arg == "lambda.z") item$val else 0.5,
          pass_clast = item$arg == "clast",
          clast = if (item$arg == "clast") item$val else NA_real_,
          time_dose = NULL,
          auxc = err_spec,
          auxcint = err_spec
        )
      }
    }
  }

  for (row in cases) {
    auxc_fn <- if (row$metric == "auc") pk.calc.auc else pk.calc.aumc
    auxcint_fn <- if (row$metric == "auc") pk.calc.aucint else pk.calc.aumcint
    expect_paired_auc_result(
      fn = auxc_fn,
      args = build_paired_auc_args(row, for_aucint = FALSE),
      spec = row$auxc,
      info = paste("auxc:", row$name)
    )
    expect_paired_auc_result(
      fn = auxcint_fn,
      args = build_paired_auc_args(row, for_aucint = TRUE),
      spec = row$auxcint,
      info = paste("auxcint:", row$name)
    )
  }

  # Wrapper check: clast.obs = NA_character_ returns NA with clast reason.
  expect_warning(
    res_obs_auc <- pk.calc.auc.inf.obs(
      conc = c(4, 3, 2), time = 0:2, interval = c(0, 4),
      lambda.z = 0.5, clast.obs = NA_character_
    ),
    class = "pknca_warning_aucinf_finite_interval"
  )
  expect_identical(as.numeric(res_obs_auc), NA_real_)
  expect_identical(attr(res_obs_auc, "exclude", exact = TRUE), clast_na_msg)
  res_obs_aucint <- expect_no_warning(
    pk.calc.aucint.inf.obs(
      conc = c(4, 3, 2), time = 0:2, interval = c(0, 4),
      lambda.z = 0.5, clast.obs = NA_character_
    )
  )
  expect_identical(as.numeric(res_obs_aucint), NA_real_)
  expect_identical(attr(res_obs_aucint, "exclude", exact = TRUE), clast_na_msg)

  # In pk.nca(), a single measured concentration at 2 h keeps aucint.last = 4
  # (and exclude_nca_count_conc_measured(min_count = 2) excludes it), whereas a
  # single measured concentration at 0 h gives aucint.last = NA with auclast's
  # reason.
  d_conc <- data.frame(
    subject = c(1L, 2L),
    time = c(2, 0),
    conc = c(4, 4)
  )
  d_dose <- data.frame(subject = c(1L, 2L), time = c(0, 0), dose = c(100, 100))
  d_int <- data.frame(
    start = 0, end = 24,
    auclast = TRUE, aucint.last = TRUE, count.conc.measured = TRUE
  )
  expect_warning(
    expect_warning(
      res_nca <- pk.nca(PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | subject),
        PKNCAdose(d_dose, dose ~ time | subject),
        intervals = d_int
      )),
      class = "pknca_warning_missing_interpolated_concentrations"
    ),
    class = "pknca_warning_interp_extrap_conc_dose"
  )
  df_nca <- as.data.frame(res_nca)
  s1_int <- df_nca[df_nca$subject == 1L & df_nca$PPTESTCD == "aucint.last", ]
  s2_int <- df_nca[df_nca$subject == 2L & df_nca$PPTESTCD == "aucint.last", ]
  expect_equal(s1_int$PPORRES, 4)
  expect_identical(s1_int$exclude, NA_character_)
  expect_identical(s2_int$PPORRES, NA_real_)
  expect_identical(s2_int$exclude, one_pt_msg)

  res_excl <- exclude(res_nca, FUN = exclude_nca_count_conc_measured(min_count = 2))
  df_excl <- as.data.frame(res_excl)
  s1_excl <- df_excl[df_excl$subject == 1L & df_excl$PPTESTCD == "aucint.last", ]
  expect_match(s1_excl$exclude, "count.conc.measured")
})

pknca_test_hl_na_clast_no_reason <- function(conc, time, ...) {
  data.frame(lambda.z = 0.5, clast.pred = NA_real_)
}

pknca_test_hl_na_clast_with_reason <- function(conc, time, ...) {
  structure(
    data.frame(lambda.z = 0.5, clast.pred = NA_real_),
    exclude = "Custom half-life clast failure"
  )
}

test_that("aucint.inf.pred in pk.nca() uses clast is NA only when no input gave a reason", {
  local_interval_cols()
  d_conc <- data.frame(subject = 1L, time = c(0, 1, 2, 4), conc = c(0, 1, 4, 2))
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  d_int <- data.frame(start = 0, end = 8, aucint.inf.pred = TRUE)

  fn_no_reason <- "pknca_test_hl_na_clast_no_reason_"
  local_global_fun(fn_no_reason, pknca_test_hl_na_clast_no_reason)
  hl_spec <- get.interval.cols()[["half.life"]]
  add.interval.col(
    name = "half.life",
    FUN = fn_no_reason,
    values = hl_spec$values,
    unit_type = hl_spec$unit_type,
    pretty_name = hl_spec$pretty_name,
    desc = hl_spec$desc,
    depends = hl_spec$depends,
    formalsmap = list()
  )
  res_no_reason <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = d_int
  )))
  row_no_reason <- res_no_reason[res_no_reason$PPTESTCD == "aucint.inf.pred", ]
  expect_identical(row_no_reason$PPORRES, NA_real_)
  expect_identical(row_no_reason$exclude, "clast is NA")

  fn_with_reason <- "pknca_test_hl_na_clast_with_reason_"
  local_global_fun(fn_with_reason, pknca_test_hl_na_clast_with_reason)
  add.interval.col(
    name = "half.life",
    FUN = fn_with_reason,
    values = hl_spec$values,
    unit_type = hl_spec$unit_type,
    pretty_name = hl_spec$pretty_name,
    desc = hl_spec$desc,
    depends = hl_spec$depends,
    formalsmap = list()
  )
  res_with_reason <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = d_int
  )))
  row_with_reason <-
    res_with_reason[res_with_reason$PPTESTCD == "aucint.inf.pred", ]
  expect_identical(row_with_reason$PPORRES, NA_real_)
  expect_identical(row_with_reason$exclude, "Custom half-life clast failure")
})
