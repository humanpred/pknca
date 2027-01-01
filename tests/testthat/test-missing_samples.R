test_that("pknca_missing_samples reports absent rows and NA concentrations against the group's schedule", {
  o_conc <- PKNCAconc(tmax_coverage_conc(), conc ~ time | subject, time.nominal = "time_nominal")
  expect_equal(
    pknca_missing_samples(o_conc),
    rbind(
      data.frame(subject = 5, time_nominal = 1, reason = "NA concentration"),
      data.frame(subject = 6, time_nominal = 0.5, reason = "no row"),
      data.frame(subject = 6, time_nominal = 1, reason = "no row"),
      data.frame(subject = 6, time_nominal = 2, reason = "no row"),
      data.frame(subject = 6, time_nominal = 4, reason = "no row")
    )
  )
})

test_that("pknca_missing_samples gives the same answer for PKNCAconc, PKNCAdata, and PKNCAresults objects", {
  o_nca <- tmax_coverage_results()
  expected <- pknca_missing_samples(as_PKNCAconc(o_nca))
  expect_equal(nrow(expected), 5)
  expect_equal(pknca_missing_samples(as_PKNCAdata(o_nca)), expected)
  expect_equal(pknca_missing_samples(o_nca), expected)
})

test_that("pknca_missing_samples uses each group's own schedule", {
  d_conc <-
    rbind(
      data.frame(treatment = "A", subject = 1, time_nominal = c(0, 1, 2), time = c(0, 1, 2), conc = c(0, 2, 1)),
      data.frame(treatment = "A", subject = 2, time_nominal = c(0, 2), time = c(0, 2), conc = c(0, 1)),
      data.frame(treatment = "B", subject = 1, time_nominal = c(0, 4), time = c(0, 4), conc = c(0, 2)),
      data.frame(treatment = "B", subject = 2, time_nominal = c(0, 4), time = c(0, 4), conc = c(0, 3))
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + subject, time.nominal = "time_nominal")
  # Treatment B has no 1-hour sample in its schedule, and treatment A has no
  # 4-hour sample in its schedule
  expect_equal(
    pknca_missing_samples(o_conc),
    data.frame(treatment = "A", subject = 2, time_nominal = 1, reason = "no row")
  )
})

test_that("pknca_missing_samples reports excluded samples, and a sample is usable when any row at the time is", {
  d_conc <-
    rbind(
      data.frame(subject = 1, time_nominal = c(0, 1, 2), time = c(0, 1, 2), conc = c(0, 2, 1), excl = c(NA, "Swap", NA)),
      data.frame(subject = 2, time_nominal = c(0, 1, 2), time = c(0, 1, 2), conc = c(0, NA, 1), excl = c(NA, "Lost", NA)),
      # A repeat sample at 1 hour replaces the excluded one
      data.frame(subject = 3, time_nominal = c(0, 1, 1, 2), time = c(0, 1, 1.1, 2), conc = c(0, 2, 2.1, 1), excl = c(NA, "Swap", NA, NA))
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", exclude = "excl")
  expect_equal(
    pknca_missing_samples(o_conc),
    rbind(
      data.frame(subject = 1, time_nominal = 1, reason = "excluded"),
      # An NA concentration is reported as such, whether or not it is excluded
      data.frame(subject = 2, time_nominal = 1, reason = "NA concentration")
    )
  )
})

test_that("pknca_missing_samples ignores unscheduled samples and returns no rows when nothing is missing", {
  d_conc <-
    rbind(
      data.frame(subject = 1, time_nominal = c(0, 1, 2), time = c(0, 1, 2), conc = c(0, 2, 1)),
      data.frame(subject = 2, time_nominal = c(0, 1, 2, NA), time = c(0, 1, 2, 3), conc = c(0, 3, 1, 0.5))
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal")
  expect_equal(
    pknca_missing_samples(o_conc),
    data.frame(subject = numeric(), time_nominal = numeric(), reason = character())
  )
})

test_that("pknca_missing_samples works without groups", {
  d_conc <- data.frame(time_nominal = c(0, 1, 2), time = c(0, 1, 2), conc = c(0, NA, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time, time.nominal = "time_nominal")
  expect_equal(
    pknca_missing_samples(o_conc),
    data.frame(time_nominal = 1, reason = "NA concentration")
  )
  # One group column and no subject column beside it
  d_conc$study <- "S1"
  o_conc_study <- PKNCAconc(d_conc, conc ~ time | study, time.nominal = "time_nominal")
  expect_equal(
    pknca_missing_samples(o_conc_study),
    data.frame(study = "S1", time_nominal = 1, reason = "NA concentration")
  )
})

test_that("pknca_missing_samples needs nominal times", {
  o_conc <- PKNCAconc(tmax_coverage_conc(), conc ~ time | subject)
  expect_error(
    pknca_missing_samples(o_conc),
    class = "pknca_error_missing_samples_no_time_nominal"
  )
  d_conc <- tmax_coverage_conc()
  d_conc$time_nominal <- NA_real_
  o_conc_na <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal")
  expect_error(
    pknca_missing_samples(o_conc_na),
    regexp = "the nominal time column ('time_nominal') has no values",
    fixed = TRUE,
    class = "pknca_error_missing_samples_no_nominal_values"
  )
  expect_error(pknca_missing_samples(tmax_coverage_conc()), regexp = "Must inherit from class")
})

test_that("pknca_missing_samples reports only existing rows for sparse data", {
  d_conc <-
    rbind(
      data.frame(subject = 1, time_nominal = c(0, 2), time = c(0, 2), conc = c(0, 2)),
      data.frame(subject = 2, time_nominal = c(1, 4), time = c(1, 4), conc = c(NA, 1)),
      data.frame(subject = 3, time_nominal = c(0, 4), time = c(0, 4), conc = c(0, 1.5))
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "time_nominal", sparse = TRUE)
  expect_message(
    result <- pknca_missing_samples(o_conc),
    class = "pknca_message_missing_samples_sparse"
  )
  expect_equal(result, data.frame(subject = 2, time_nominal = 1, reason = "NA concentration"))
})

test_that("pknca_missing_samples does not report groups whose nominal times restart at each dose", {
  d_restart <- restart_conc(peaks = c(1, 1, 2))
  # Subject 3 misses the 2-hour sample after the second dose, which the first
  # dose's 2-hour sample would otherwise fill
  d_restart <- d_restart[!(d_restart$subject == 3 & d_restart$time == 26), ]
  o_conc <- PKNCAconc(d_restart, conc ~ time | subject, time.nominal = "time_nominal")
  expect_warning(
    result <- pknca_missing_samples(o_conc),
    regexp = "Missing samples are not reported for the data:  the nominal times of 3 subject(s) go back to the start of the schedule while the actual times increase, as when the nominal times restart at each dose",
    fixed = TRUE,
    class = "pknca_warning_missing_samples_nominal_restart"
  )
  expect_equal(result, data.frame(subject = numeric(), time_nominal = numeric(), reason = character()))

  # Only the group with restarting nominal times is left out
  d_restart$treatment <- "A"
  d_once <- tmax_coverage_conc()
  d_once$treatment <- "B"
  o_conc_two <- PKNCAconc(rbind(d_restart, d_once), conc ~ time | treatment + subject, time.nominal = "time_nominal")
  result_two <-
    withCallingHandlers(
      pknca_missing_samples(o_conc_two),
      pknca_warning_missing_samples_nominal_restart = function(w) {
        expect_equal(w$group, data.frame(treatment = "A"))
        expect_match(conditionMessage(w), "Missing samples are not reported for treatment=A:", fixed = TRUE)
        invokeRestart("muffleWarning")
      }
    )
  expect_equal(
    result_two,
    cbind(treatment = "B", pknca_missing_samples(PKNCAconc(tmax_coverage_conc(), conc ~ time | subject, time.nominal = "time_nominal")))
  )
})

test_that("pknca_nominal_restart_keys finds decreasing nominal times and allows repeats", {
  d_conc <-
    rbind(
      # Repeated samples at one nominal time, and two samples at one actual time
      data.frame(subject = 1, time = c(0, 1, 1.1, 2, 2), time_nominal = c(0, 1, 1, 2, 3)),
      # A restart
      data.frame(subject = 2, time = c(0, 1, 24, 25), time_nominal = c(0, 1, 0, 1)),
      # Missing times are ignored
      data.frame(subject = 3, time = c(0, NA, 2), time_nominal = c(0, 5, NA))
    )
  expect_equal(
    pknca_nominal_restart_keys(d_conc, id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"),
    pknca_interval_group_key(data.frame(subject = 2), "subject")
  )
  expect_equal(
    pknca_nominal_restart_keys(d_conc[1, ], id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"),
    character()
  )
  # Without subject columns, the data are one subject
  expect_equal(
    pknca_nominal_restart_keys(d_conc[d_conc$subject == 2, ], id_cols = character(), actual_col = "time", nominal_col = "time_nominal"),
    ""
  )
  # Empty and all-NA nominal inputs
  expect_equal(
    pknca_nominal_restart_keys(d_conc[0, ], id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"),
    character()
  )
  expect_equal(
    pknca_nominal_restart_keys(
      data.frame(subject = 1, time = c(0, 1), time_nominal = c(NA_real_, NA_real_)),
      id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"
    ),
    character()
  )
  # All non-positive nominal times use min(nominal) as schedule start
  d_nonpos <-
    rbind(
      data.frame(subject = 1, time = c(1, 2, 3), time_nominal = c(-3, -1, -2)),
      data.frame(subject = 2, time = c(1, 2, 3), time_nominal = c(-3, -1, -3))
    )
  expect_equal(
    pknca_nominal_restart_keys(d_nonpos, id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"),
    pknca_interval_group_key(data.frame(subject = 2), "subject")
  )
  # Factor id_cols with unused levels, literal "NA", and missing NA stay
  # separate regardless of locale collation
  d_fac <-
    rbind(
      data.frame(subject = factor(c("S1", "S1", "S1"), levels = c("S1", "S2", "NA", "Unused")),
                 time = c(0, 1, 2), time_nominal = c(0, 1, 2)),
      data.frame(subject = factor(c("S2", "S2", "S2"), levels = c("S1", "S2", "NA", "Unused")),
                 time = c(0, 1, 24), time_nominal = c(0, 1, 0)),
      data.frame(subject = factor(c("NA", "NA", "NA"), levels = c("S1", "S2", "NA", "Unused")),
                 time = c(0, 1, 2), time_nominal = c(0, 1, 2)),
      data.frame(subject = factor(c(NA, NA, NA), levels = c("S1", "S2", "NA", "Unused")),
                 time = c(0, 1, 24), time_nominal = c(0, 1, 0))
    )
  expect_equal(
    pknca_nominal_restart_keys(d_fac, id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"),
    pknca_interval_group_key(data.frame(subject = c("S2", NA)), "subject")
  )
  # More than 10 groups verify numeric integer key_id indexing in tapply
  d_many <-
    data.frame(
      subject = rep(seq_len(12L), each = 3L),
      time = rep(c(0, 1, 24), times = 12L),
      time_nominal = rep(c(0, 1, 24), times = 12L)
    )
  d_many$time_nominal[d_many$subject %in% c(2L, 11L) & d_many$time == 24] <- 0
  expect_equal(
    pknca_nominal_restart_keys(d_many, id_cols = "subject", actual_col = "time", nominal_col = "time_nominal"),
    pknca_interval_group_key(data.frame(subject = c(2L, 11L)), "subject")
  )
})

test_that("pknca_missing_samples nominal restart warning carries one empty group row when there are no non-subject group columns", {
  d_restart <- restart_conc(peaks = c(1, 1, 2))
  o_conc_subj <- PKNCAconc(
    tibble::as_tibble(d_restart),
    conc ~ time | subject,
    time.nominal = "time_nominal"
  )
  w_subj <- rlang::catch_cnd(
    pknca_missing_samples(o_conc_subj),
    classes = "pknca_warning_missing_samples_nominal_restart"
  )
  expect_s3_class(w_subj, "pknca_warning_missing_samples_nominal_restart")
  expect_identical(w_subj$group, data.frame(row.names = 1L))

  d_one <- d_restart[d_restart$subject == 1, c("time", "time_nominal", "conc")]
  o_conc_none <- PKNCAconc(d_one, conc ~ time, time.nominal = "time_nominal")
  w_none <- rlang::catch_cnd(
    pknca_missing_samples(o_conc_none),
    classes = "pknca_warning_missing_samples_nominal_restart"
  )
  expect_s3_class(w_none, "pknca_warning_missing_samples_nominal_restart")
  expect_identical(w_none$group, data.frame(row.names = 1L))
  expect_warning(
    res_none <- pknca_missing_samples(o_conc_none),
    class = "pknca_warning_missing_samples_nominal_restart"
  )
  expect_identical(nrow(res_none), 0L)
})
