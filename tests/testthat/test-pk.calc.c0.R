test_that("pk.calc.c0", {
  # Input checks
  expect_error(
    pk.calc.c0(5:1, 4:0),
    regexp="Assertion on 'time' failed: Must be sorted."
  )
  expect_error(
    pk.calc.c0(5:1, 0:4, time.dose = "1"),
    regexp = "Must be of type 'number'"
  )
  expect_error(pk.calc.c0(5:1, 0:4, method="blah"),
               regexp="should be one of",
               info="method must be valid")
  expect_warning(
    c0_na_time_dose <- pk.calc.c0(conc = 0:3, time = 0:3, time.dose = NA_real_),
    regexp = "time.dose is NA"
  )
  expect_equal(
    c0_na_time_dose,
    structure(NA_real_, exclude = "dose time is missing")
  )
  expect_warning(
    c0_late_time_dose <- pk.calc.c0(5:1, 0:4, time.dose=30),
    regexp="time.dose is after all available data"
  )
  expect_equal(
    c0_late_time_dose,
    structure(NA_real_, exclude = "dose time is after all available concentration data")
  )

  # Simple calculations
  expect_equal(pk.calc.c0(5:1, 0:4), 5,
               info="When there is a nonzero concentration at the default time of dosing")
  expect_equal(pk.calc.c0(5:1, 0:4, time.dose=1), 4,
               info="When there is a nonzero concentration at the nondefault time of dosing")
  # It will fall through to subsequent methods if applicable
  expect_equal(pk.calc.c0(c(0, 2, 1, 0.5), 0:3),
               pk.calc.c0.method.logslope(c(0, 2, 1, 0.5), 0:3),
               info="Falls through to second method")
  expect_equal(pk.calc.c0(c(0, 2, 0, 0), 0:3),
               pk.calc.c0.method.c1(c(0, 2, 0, 0), 0:3),
               info="Falls through to third method")
  expect_equal(pk.calc.c0(c(0, 2, 1, 0.5), 0:3, method="c1"),
               pk.calc.c0.method.c1(c(0, 2, 1, 0.5), 0:3),
               info="Respects method order")

})

test_that("pk.calc.c0.method.logslope", {
  expect_equal(pk.calc.c0.method.logslope(c(0, 2, 1, 0.5), 0:3), 4)
  expect_equal(pk.calc.c0.method.logslope(c(0, 2, 0, 0), 0:3), NA,
               info="returns NA when C2 is 0")
  expect_equal(pk.calc.c0.method.logslope(c(0, 2, 0, 0.5), 0:3), NA,
               info="returns NA when C2 is 0, even when subsequent are > 0")
  expect_equal(pk.calc.c0.method.logslope(c(0, 2, NA, 0.5), 0:3), 4,
               info="ignores missing concentrations")
  expect_equal(pk.calc.c0.method.logslope(c(0, 2, NA, 0.5), 2:5, time.dose=2), 4,
               info="handles nonzero time.dose")
  expect_equal(pk.calc.c0.method.logslope(c(2, NA, 0.5), 3:5, time.dose=2), 4,
               info="works when time.dose isn't an observed time")
})

test_that("pk.calc.c0.method.logslope requires c2 > 0 and handles degenerate inputs", {
  # Negative c2 with c1 > c2 returns NA with only the negative-conc warning
  # (no NaN and no base 'NaNs produced' warning)
  expect_warning(
    res_neg <- pk.calc.c0.method.logslope(c(0, 10, -2), 0:2),
    class = "pknca_warning_negative_concentration"
  )
  expect_identical(res_neg, NA)
  expect_no_warning(
    expect_identical(
      pk.calc.c0.method.logslope(c(0, 10, -2), 0:2, check = FALSE),
      NA
    )
  )
  # Both c1 and c2 negative, or c1 = 0 and c2 < 0
  expect_no_warning(
    expect_identical(
      pk.calc.c0.method.logslope(c(0, -1, -2), 0:2, check = FALSE),
      NA
    )
  )
  expect_no_warning(
    expect_identical(
      pk.calc.c0.method.logslope(c(0, 0, -2), 0:2, check = FALSE),
      NA
    )
  )
  # Through pk.calc.c0() with default methods, logslope returns NA cleanly and
  # falls through to c1 without a base 'NaNs produced' warning
  expect_warning(
    res_c0 <- pk.calc.c0(c(0, 10, -2), 0:2),
    class = "pknca_warning_negative_concentration"
  )
  expect_equal(res_c0, 10)
  # Zero c2 returns NA, and an ordinary positive decreasing pair is unchanged
  expect_identical(pk.calc.c0.method.logslope(c(0, 10, 0), 0:2), NA)
  expect_equal(pk.calc.c0.method.logslope(c(0, 10, 5), 0:2), 20)
  # Degenerate inputs: empty, all NA, and single point
  expect_warning(
    expect_warning(
      res_empty <- pk.calc.c0.method.logslope(numeric(0), numeric(0)),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_identical(res_empty, NA)
  expect_warning(
    res_na <- pk.calc.c0.method.logslope(c(NA_real_, NA_real_), 0:1),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_identical(res_na, NA)
  expect_identical(pk.calc.c0.method.logslope(10, 1), NA)
})

test_that("pk.calc.c0.method.c0", {
  expect_equal(pk.calc.c0.method.c0(c(0, 2, 1, 0.5), 0:3), NA)
  expect_equal(pk.calc.c0.method.c0(c(2, NA, 0.5), 3:5, time.dose=3), 2,
               info="works when time.dose matches a nonzero conc")
})

test_that("pk.calc.c0.method.c1", {
  expect_equal(pk.calc.c0.method.c1(c(0, 2, 1, 0.5), 0:3), 2)
  expect_equal(pk.calc.c0.method.c1(c(2, NA, 0.5), 3:5, time.dose=3), 0.5,
               info="works when time.dose matches a nonzero conc and skips over NA")
  expect_equal(pk.calc.c0.method.c1(c(2, NA, 0.5), 3:5, time.dose=30), NA,
               info="returns NA when time.dose is after the last measurement")
  expect_warning(
    v1 <- pk.calc.c0.method.c1(rep(NA, 3), 3:5, time.dose=1),
    regexp="All concentration data are missing"
  )
  expect_equal(v1, NA,
               info="returns NA when all inputs are NA")
})

test_that("pk.calc.c0.method.set0", {
  expect_equal(pk.calc.c0.method.set0(), 0)
  expect_equal(pk.calc.c0.method.set0(1, 1), 0)
})

test_that("pk.calc.c0.method.cmin", {
  expect_equal(pk.calc.c0.method.cmin(c(0, 2, 1, 0.5), 0:3), 0)
  expect_equal(pk.calc.c0.method.cmin(c(2, NA, 0.5), 3:5, time.dose=3), 0.5)
})

test_that("pk.calc.c0 with no measured concentration is NA in the default order", {
  # Every method but set0 needs a measurement, and set0 would make up a C0 of 0
  expect_warning(
    expect_equal(pk.calc.c0(conc = c(NA, NA, NA), time = 0:2), structure(NA_real_, exclude = "All concentrations are missing")),
    class = "pknca_warning_all_concentration_missing"
  )
  # A lone missing concentration at the dose time
  expect_warning(
    expect_equal(pk.calc.c0(conc = NA_real_, time = 0), structure(NA_real_, exclude = "All concentrations are missing")),
    class = "pknca_warning_all_concentration_missing"
  )
  # With set0 listed explicitly, it is used
  expect_warning(
    expect_equal(pk.calc.c0(conc = c(NA, NA), time = 0:1, method = "set0"), 0),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_warning(
    expect_equal(
      pk.calc.c0(conc = c(NA, NA), time = 0:1, method = c("c0", "logslope", "c1", "cmin", "set0")),
      0
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  # One measured concentration is enough for the default order:  c1 uses it
  # after the missing one at the dose time, and a measured zero at the dose time
  # is C0 through cmin
  expect_equal(pk.calc.c0(conc = c(NA, 5), time = 0:1), 5)
  expect_equal(pk.calc.c0(conc = c(0, NA), time = 0:1), 0)
})

test_that("c0 through pk.nca with no measured concentration is NA", {
  d_conc <- data.frame(id = 1, time = 0:2, conc = NA_real_)
  d_dose <- data.frame(id = 1, time = 0, dose = 1)
  expect_warning(
    o_data <-
      PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | id),
        PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
        intervals = data.frame(start = 0, end = 2, c0 = TRUE)
      ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_warning(
    res <- as.data.frame(suppressMessages(pk.nca(o_data))),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(res$PPTESTCD, "c0")
  expect_equal(res$PPORRES, NA_real_)
  expect_equal(res$exclude, "All concentrations are missing")
})

test_that("pk.calc.c0 with no measured concentration and check = FALSE is NA without a warning", {
  # The all-missing warning comes from the checks of the inputs
  expect_no_warning(
    expect_equal(pk.calc.c0(conc = c(NA, NA), time = c(13, 16), time.dose = 12, check = FALSE), structure(NA_real_, exclude = "All concentrations are missing"))
  )
  expect_equal(pk.calc.c0(conc = c(NA, NA), time = c(13, 16), time.dose = 12, method = "set0", check = FALSE), 0)
})

test_that("aucivint is unchanged when every concentration after the bolus is missing", {
  # pk.calc.auciv.int() calls pk.calc.c0() in the default order on the
  # concentrations after the bolus once they are cleaned, and cleaning drops
  # missing ones (or replaces them with a number), so it never sees an
  # all-missing profile:  the interval has no concentration after the bolus
  conc <- c(0, 20, 16, 13, 8, 5, NA, NA, NA)
  time <- c(0, 1, 2, 4, 8, 12, 13, 16, 24)
  expect_equal(
    pk.calc.auciv.int(
      conc = conc, time = time, start = 12, end = 24, time.dose = c(0, 12),
      route = "intravascular", duration.dose = 0
    ),
    structure(
      NA_real_,
      exclude = "No concentration after the IV bolus dose in the interval",
      exclude_unused_args = "lambda.z"
    )
  )
})

test_that("pk.calc.c0 is NA with a reason for more than one dose time", {
  expect_equal(
    pk.calc.c0(5:1, 0:4, time.dose = c(0, 2)),
    structure(NA_real_, exclude = "More than one dose in the interval (use one interval per dose)")
  )
  expect_equal(
    pk.calc.c0(5:1, 0:4, time.dose = c(NA_real_, NA_real_)),
    structure(NA_real_, exclude = "More than one dose in the interval (use one interval per dose)")
  )
  # The other inputs are still checked
  expect_error(
    pk.calc.c0(5:1, 0:4, time.dose = c("0", "2")),
    class = "pknca_error_time_dose_invalid"
  )
  expect_error(
    pk.calc.c0(5:1, 0:4, time.dose = c(0, 2), method = "blah"),
    regexp = "should be one of"
  )
  expect_error(
    pk.calc.c0(5:1, 4:0, time.dose = c(0, 2)),
    regexp = "Must be sorted"
  )
})

test_that("pk.calc.c0 signals a classed error for an invalid time.dose", {
  expect_error(
    pk.calc.c0(5:1, 0:4, time.dose = numeric(0)),
    class = "pknca_error_time_dose_invalid",
    regexp = "Must have length 1"
  )
  expect_error(
    pk.calc.c0(5:1, 0:4, time.dose = "1"),
    class = "pknca_error_time_dose_invalid",
    regexp = "Must be of type 'number'"
  )
})

test_that("pk.nca() gives c0 NA with a reason for a two-dose interval and calculates the others", {
  d_conc <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 12, 13, 16, 24),
    conc = c(20, 14, 10, 6, 3, 1.5, 18, 9, 2)
  )
  d_dose <- data.frame(ID = 1, time = c(0, 12), dose = c(50, 50))
  o_conc <- PKNCAconc(d_conc, conc ~ time | ID)
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID, route = "intravascular", duration = 0)
  res <- as.data.frame(pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = c(0, 12), end = c(24, 24), c0 = TRUE)
  )))
  expect_equal(res$start, c(0, 12))
  # The concentration measured at the second dose (1.5) is below the one after
  # it, so it is the trough, and C0 is back-extrapolated from 18 and 9
  expect_equal(res$PPORRES, c(NA, 18 * 2^(1 / 3)))
  expect_equal(res$exclude, c("More than one dose in the interval (use one interval per dose)", NA))
})

test_that("pk.calc.c0 takes a concentration at the dose time as C0 only when it is above the next one", {
  # A trough measured at the dose time, below the concentration after the bolus
  expect_equal(pk.calc.c0(c(2, 80, 64, 41), c(0, 0.25, 0.5, 1)), 100)
  expect_equal(pk.calc.c0.method.c0_above_c1(c(2, 80, 64, 41), c(0, 0.25, 0.5, 1)), NA)
  # Equal to the next one is not above it
  expect_equal(pk.calc.c0.method.c0_above_c1(c(80, 80, 64), c(0, 0.25, 0.5)), NA)
  # Above the next one, it is C0
  expect_equal(pk.calc.c0(c(90, 80, 64, 41), c(0, 0.25, 0.5, 1)), 90)
  expect_equal(pk.calc.c0.method.c0_above_c1(c(90, 80, 64), c(0, 0.25, 0.5)), 90)
  # With nothing measured after the dose time there is nothing to compare
  expect_equal(pk.calc.c0.method.c0_above_c1(c(5, 90), c(-1, 0)), NA)
  expect_equal(pk.calc.c0.method.c0_above_c1(c(90, NA), c(0, 1)), NA)
  # A zero at the dose time is not C0
  expect_equal(pk.calc.c0.method.c0_above_c1(c(0, 80, 64), c(0, 0.25, 0.5)), NA)
  # The input checks
  expect_error(
    pk.calc.c0.method.c0_above_c1(5:1, 4:0),
    regexp = "Must be sorted"
  )
  # The c0 method, given explicitly, takes any nonzero concentration there
  expect_equal(pk.calc.c0(c(2, 80, 64), c(0, 0.25, 0.5), method = "c0"), 2)
  expect_error(
    pk.calc.c0(c(2, 80, 64), c(0, 0.25, 0.5), method = "blah"),
    regexp = "should be one of"
  )
})

test_that("pk.calc.c0 applies the BLQ and missing-value rules before its methods", {
  # The BLQ zero after the dose is dropped by the default rule for BLQ values in
  # the middle of the profile, so 10 is compared with 30
  expect_equal(pk.calc.c0(c(10, 0, 30, 20), c(0, 0.5, 1, 2)), 45)
  # Keeping BLQ values in the middle, 10 is above the zero after it
  expect_equal(
    pk.calc.c0(
      c(10, 0, 30, 20), c(0, 0.5, 1, 2),
      options = list(conc.blq = list(first = "keep", middle = "keep", last = "keep"))
    ),
    10
  )
  # A missing concentration after the dose is skipped
  expect_equal(pk.calc.c0(c(2, NA, 80, 64), c(0, 0.1, 0.25, 0.5)), 100)
})

test_that("pk.calc.c0 compares shifted times against time.dose with time_same", {
  t_shifted <- c(0.1 + 0.2, 1.1, 2.1) - 0.1
  expect_equal(
    pk.calc.c0(c(100, 50, 60), t_shifted, time.dose = 0.2, method = "c0"),
    100
  )
  expect_equal(
    pk.calc.c0(c(100, 50, 60), t_shifted, time.dose = 0.2, method = "c1"),
    50
  )
  expect_equal(
    pk.calc.c0(c(10, 80, 40), t_shifted, time.dose = 0.2, method = "logslope"),
    80 * (80 / 40)^0.8,
    tolerance = 1e-12
  )

  # Single sample at (24 + 0.2) - 24 matches time.dose = 0.2 without warning
  expect_no_warning(
    c0_single <- pk.calc.c0(
      conc = 10,
      time = (24 + 0.2) - 24,
      time.dose = 0.2,
      method = "c0"
    )
  )
  expect_equal(c0_single, 10)

  # Through pk.nca() with interval start 0.1, bolus dose at 0.3, trough at 0.1 + 0.2
  d_conc <- data.frame(
    ID = 1,
    time = c(0.1 + 0.2, 1.3, 2.3),
    conc = c(10, 80, 40)
  )
  d_dose <- data.frame(
    ID = 1,
    time = 0.3,
    dose = 100,
    duration = 0,
    route = "intravascular"
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | ID),
    PKNCAdose(d_dose, dose ~ time | ID, route = "route", duration = "duration"),
    intervals = data.frame(start = 0.1, end = 4.1, c0 = TRUE),
    options = list(progress = FALSE)
  )
  res <- as.data.frame(pk.nca(o_data))
  expect_equal(res$PPORRES[res$PPTESTCD == "c0"], 160, tolerance = 1e-12)

  # Degenerate inputs for c0 methods
  expect_identical(pk.calc.c0.method.c0(numeric(0), numeric(0), check = FALSE), NA)
  expect_identical(pk.calc.c0.method.c1(numeric(0), numeric(0), check = FALSE), NA)
  expect_identical(pk.calc.c0.method.logslope(numeric(0), numeric(0), check = FALSE), NA)
  expect_identical(pk.calc.c0.method.c0(NA_real_, 0, time.dose = 0, check = FALSE), NA)
  expect_identical(pk.calc.c0.method.c1(10, 0, time.dose = 0, check = FALSE), NA)
})

test_that("pk.calc.c0 lets an exact match win over a nearby sample within tolerance", {
  expect_equal(pk.calc.c0(c(10, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0), 10)
  expect_equal(
    pk.calc.c0(c(10, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0, method = "c0"),
    10
  )
  expect_equal(
    pk.calc.c0(c(10, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0, method = "c1"),
    9
  )
  expect_equal(
    pk.calc.c0.method.c0(c(10, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0),
    10
  )
  expect_equal(
    pk.calc.c0.method.c1(c(10, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0),
    9
  )
  expect_equal(
    pk.calc.c0.method.c0_above_c1(c(10, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0),
    10
  )
  expect_equal(
    pk.calc.c0.method.logslope(c(10, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0),
    9 * (9 / 5)^(1e-9 / (1 - 1e-9)),
    tolerance = 1e-12
  )

  # A missing concentration at exact time.dose = 0 does not let 1e-9 snap to 0
  expect_equal(
    pk.calc.c0(c(NA, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0, method = "c0"),
    NA
  )
  expect_equal(
    pk.calc.c0(c(NA, 9, 5, 2), c(0, 1e-9, 1, 2), time.dose = 0),
    9 * (9 / 5)^(1e-9 / (1 - 1e-9)),
    tolerance = 1e-12
  )

  # Two near-matches without an exact match: only the closer snaps
  expect_equal(
    pk.calc.c0(
      c(10, 9, 5, 2),
      c(0.1 + 0.2, 0.3 + 1e-9, 1.3, 2.3) - 0.1,
      time.dose = 0.2
    ),
    10
  )
  # Symmetric tie on opposite sides of time.dose: neither snaps to time.dose
  expect_equal(
    pk.calc.c0(c(10, 9, 5, 2), c(-1e-9, 1e-9, 1, 2), time.dose = 0, method = "c0"),
    NA
  )
  expect_equal(
    pk.calc.c0(c(10, 9, 5, 2), c(-1e-9, 1e-9, 1, 2), time.dose = 0, method = "c1"),
    9
  )
})
