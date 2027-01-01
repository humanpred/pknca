test_that("time.above expected errors", {
  expect_error(
    pk.calc.time_above(conc=c(1, 1), time=c(1, 2), conc_above="X", method="linear"),
    regexp="Must be of type 'number'"
  )
  expect_error(
    pk.calc.time_above(conc=c(1, 1), time=c(1, 2), conc_above=1:2, method="linear"),
    regexp='Must have length 1'
  )
  expect_error(
    pk.calc.time_above(conc=c(1, 1), time=c(1, 2), conc_above=NA, method="linear"),
    regexp='May not be NA'
  )
  expect_error(
    pk.calc.time_above(time="X", conc_above=5, method="linear"),
    regexp='conc must be given'
  )
  expect_error(
    pk.calc.time_above(conc="X", conc_above=5, method="linear"),
    regexp='time must be given'
  )
  expect_error(
    pk.calc.time_above(conc="X", time="X", conc_above=5, method="linear"),
    regexp="Assertion on 'conc' failed: Must be of type 'numeric', not 'character'."
  )
  expect_error(
    pk.calc.time_above(conc=5, time="X", conc_above=5, method="linear"),
    regexp="Assertion on 'time' failed: Must be of type 'numeric', not 'character'."
  )
  expect_error(
    pk.calc.time_above(conc=5, time=5, conc_above=5, method="foo"),
    regexp='should be one of'
  )
})

test_that("time.above simple scenarios", {
  expect_equal(
    pk.calc.time_above(conc=5, time=5, conc_above=5, method="linear"),
    structure(NA_real_, exclude="Too few measured concentrations to assess time.above")
  )
})

test_that("time.above linear", {
  expect_equal(
    pk.calc.time_above(conc=c(5, 5), time=1:2, conc_above=5, method="linear"),
    1,
    info="All above, single period"
  )
  expect_equal(
    pk.calc.time_above(conc=c(5, 6, 5), time=1:3, conc_above=5, method="linear"),
    2,
    info="All above, multiple periods"
  )
  expect_equal(
    pk.calc.time_above(conc=c(4, 4), time=1:2, conc_above=5, method="linear"),
    0,
    info="All below, single period"
  )
  expect_equal(
    pk.calc.time_above(conc=c(5, 4, 5), time=1:3, conc_above=5, method="linear"),
    0,
    info="Some equal to conc_above, but all below"
  )
  expect_equal(
    pk.calc.time_above(conc=c(6, 4, 5), time=1:3, conc_above=5, method="linear"),
    0.5
  )
  expect_equal(
    pk.calc.time_above(conc=c(6, NA, 5), time=1:3, conc_above=5, method="linear"),
    2,
    info="NA is ignored"
  )
})

test_that("time.above with 'lin up/log down'", {
  expect_equal(
    pk.calc.time_above(conc=c(6, 4, 5), time=1:3, conc_above=5, method='lin up/log down'),
    (log(6) - log(5))/(log(6) - log(4))
  )
  expect_equal(
    pk.calc.time_above(conc=c(6, 4, 5), time=(1:3)*2, conc_above=5, method='lin up/log down'),
    (log(6) - log(5))/(log(6) - log(4))*2
  )

  expect_equal(
    pk.calc.time_above(conc=c(6, 4, 6), time=1:3, conc_above=5, method='lin up/log down'),
    (log(6) - log(5))/(log(6) - log(4)) + 0.5
  )
  expect_equal(
    pk.calc.time_above(conc=c(6, 4, 6, 0), time=1:4, conc_above=5, method='lin up/log down'),
    (log(6) - log(5))/(log(6) - log(4)) + 0.5 + 1/6
  )
  expect_equal(
    pk.calc.time_above(conc=c(6, 0, 6, 0), time=1:4, conc_above=5, method='lin up/log down'),
    2 + 1/6
  )
  expect_equal(
    pk.calc.time_above(
      conc=c(6, 0, 6, 0), time=1:4, conc_above=5,
      method='lin up/log down', options=list(conc.blq="keep")
    ),
    1/6 + 1/6 + 1/6
  )
})

test_that("time.above with 'lin up/log down' falls back to linear for negative concentrations (#697)", {
  expect_warning(
    res_cross <- pk.calc.time_above(
      conc = c(1, -2, 3, -1),
      time = 0:3,
      conc_above = 0,
      method = "lin up/log down"
    ),
    regexp = "Negative concentrations found"
  )
  expect_equal(res_cross, 1/3 + 3/5 + 3/4)
  expect_equal(
    res_cross,
    suppressWarnings(pk.calc.time_above(
      conc = c(1, -2, 3, -1),
      time = 0:3,
      conc_above = 0,
      method = "linear"
    ))
  )

  expect_warning(
    res_neg <- pk.calc.time_above(
      conc = c(-1, -3),
      time = 0:1,
      conc_above = -2,
      method = "lin up/log down"
    ),
    regexp = "Negative concentrations found"
  )
  expect_equal(res_neg, 0.5)

  expect_warning(
    res_mixed <- pk.calc.time_above(
      conc = c(6, 4, 6, -2),
      time = 1:4,
      conc_above = 5,
      method = "lin up/log down"
    ),
    regexp = "Negative concentrations found"
  )
  expect_equal(
    res_mixed,
    (log(6) - log(5)) / (log(6) - log(4)) + 0.5 + 1/8
  )
})

test_that("time.above with 'lin-log'", {
  # Profile with a pre-Tmax decline (6 -> 4) and a post-Tmax decline (8 -> 4),
  # where all three methods give distinct exact values.
  conc_sep <- c(0, 6, 4, 8, 4)
  time_sep <- 0:4
  expect_equal(
    pk.calc.time_above(conc = conc_sep, time = time_sep, conc_above = 5, method = "linear"),
    1/6 + 0.5 + 0.75 + 0.75
  )
  expect_equal(
    pk.calc.time_above(conc = conc_sep, time = time_sep, conc_above = 5, method = "lin-log"),
    1/6 + 0.5 + 0.75 + (log(8) - log(5)) / (log(8) - log(4))
  )
  expect_equal(
    pk.calc.time_above(conc = conc_sep, time = time_sep, conc_above = 5, method = "lin up/log down"),
    1/6 + (log(6) - log(5)) / (log(6) - log(4)) + 0.75 + (log(8) - log(5)) / (log(8) - log(4))
  )

  # A rise after Tmax (4 -> 6) uses log interpolation under lin-log, matching
  # choose_interval_method(), interp.extrap.conc(), and pk.calc.aucabove().
  expect_equal(
    pk.calc.time_above(conc = c(0, 8, 4, 6, 4), time = 0:4, conc_above = 5, method = "lin-log"),
    3/8 + (log(8) - log(5)) / (log(8) - log(4)) + 2 * (log(6) - log(5)) / (log(6) - log(4))
  )

  # Tied Tmax honors options$first.tmax via choose_interval_method().
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 4, 6), time = 1:3, conc_above = 5,
      method = "lin-log", options = list(first.tmax = TRUE)
    ),
    2 * (log(6) - log(5)) / (log(6) - log(4))
  )
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 4, 6), time = 1:3, conc_above = 5,
      method = "lin-log", options = list(first.tmax = FALSE)
    ),
    1
  )

  # Trailing BLQ uses linear interpolation down to 0 under lin-log.
  expect_equal(
    pk.calc.time_above(conc = c(0, 6, 4, 6, 0), time = 0:4, conc_above = 5, method = "lin-log"),
    1/6 + 2 * (log(6) - log(5)) / (log(6) - log(4)) + 1/6
  )

  # Negative concentrations fall back to linear under lin-log without NaN.
  expect_warning(
    res_neg <- pk.calc.time_above(
      conc = c(6, 4, 6, -2), time = 1:4, conc_above = 5, method = "lin-log"
    ),
    class = "pknca_warning_negative_concentration"
  )
  expect_equal(
    res_neg,
    2 * (log(6) - log(5)) / (log(6) - log(4)) + 1/8
  )

  # Consistency with interp.extrap.conc(..., auc.type = "AUCall") across all
  # three methods on a multi-crossing profile.
  conc_multi <- c(0, 6, 1, 8, 5, 3, 7, 2, 0.5, 0)
  time_multi <- c(0, 1, 2, 4, 5, 8, 9, 12, 16, 24)
  width <- 0.001
  time_mid <- seq(width / 2, 24, by = width)
  for (m in c("linear", "lin up/log down", "lin-log")) {
    conc_mid <- interp.extrap.conc(
      conc = conc_multi, time = time_multi, time.out = time_mid,
      method = m, auc.type = "AUCall"
    )
    expect_equal(
      pk.calc.time_above(conc = conc_multi, time = time_multi, conc_above = 4.5, method = m),
      sum(as.numeric(conc_mid) >= 4.5) * width,
      tolerance = 2e-3,
      info = m
    )
  }
})

test_that("time.above with 'lin-log' works through pk.nca()", {
  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 6, 4, 2, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  co <- PKNCAconc(d_conc, conc ~ time | subject)
  do <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <- data.frame(start = 0, end = Inf, time.above = TRUE, conc_above = 5)
  res_linlog <- as.data.frame(pk.nca(PKNCAdata(
    co, do, intervals = intervals, options = list(auc.method = "lin-log")
  )))
  expect_equal(
    res_linlog$PPORRES,
    1/6 + (log(6) - log(5)) / (log(6) - log(4))
  )

  # Profile where all three methods differ through pk.nca().
  co_sep <- PKNCAconc(
    data.frame(subject = 1, time = 0:4, conc = c(0, 6, 4, 8, 4)),
    conc ~ time | subject
  )
  expected_by_method <- c(
    "linear" = 1/6 + 0.5 + 0.75 + 0.75,
    "lin-log" = 1/6 + 0.5 + 0.75 + (log(8) - log(5)) / (log(8) - log(4)),
    "lin up/log down" = 1/6 + (log(6) - log(5)) / (log(6) - log(4)) +
      0.75 + (log(8) - log(5)) / (log(8) - log(4))
  )
  for (m in names(expected_by_method)) {
    res_m <- as.data.frame(pk.nca(PKNCAdata(
      co_sep, do, intervals = intervals, options = list(auc.method = m)
    )))
    expect_equal(res_m$PPORRES, unname(expected_by_method[[m]]), info = m)
  }
})

test_that("time.above honors conc.blq and conc.na options", {
  # Default conc.blq drops the middle zero and keeps the trailing zero.
  expect_equal(
    pk.calc.time_above(conc = c(6, 0, 6, 0), time = 1:4, conc_above = 5),
    2 + 1/6
  )
  expect_equal(
    pk.calc.time_above(conc = c(6, 0, 6, 0), time = 1:4, conc_above = 5),
    pk.calc.time_above(conc = c(6, 6, 0), time = c(1, 3, 4), conc_above = 5)
  )
  # conc.blq = "drop" drops both middle and trailing zeros.
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 0, 6, 0), time = 1:4, conc_above = 5,
      options = list(conc.blq = "drop")
    ),
    2
  )
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 0, 6, 0), time = 1:4, conc_above = 5,
      conc.blq = "drop"
    ),
    pk.calc.time_above(conc = c(6, 6), time = c(1, 3), conc_above = 5)
  )
  # conc.blq = "keep" keeps all zeros.
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 0, 6, 0), time = 1:4, conc_above = 5,
      options = list(conc.blq = "keep")
    ),
    0.5
  )
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 0, 6, 0), time = 1:4, conc_above = 5,
      conc.blq = "keep"
    ),
    0.5
  )
  # Numeric BLQ replacement.
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 0, 6, 0), time = 1:4, conc_above = 5,
      method = "linear", options = list(conc.blq = 4)
    ),
    1.5
  )

  # conc.na = 0 vs conc.na = "drop" on a trailing NA (default last = "keep").
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 6, NA), time = 1:3, conc_above = 5,
      options = list(conc.na = "drop")
    ),
    1
  )
  expect_equal(
    pk.calc.time_above(
      conc = c(6, 6, NA), time = 1:3, conc_above = 5,
      options = list(conc.na = 0)
    ),
    1 + 1/6
  )
  # conc.na = 0 vs conc.na = "drop" on a middle NA when conc.blq = "keep".
  expect_equal(
    pk.calc.time_above(
      conc = c(6, NA, 6, 0), time = 1:4, conc_above = 5,
      options = list(conc.na = "drop", conc.blq = "keep")
    ),
    2 + 1/6
  )
  expect_equal(
    pk.calc.time_above(
      conc = c(6, NA, 6, 0), time = 1:4, conc_above = 5,
      options = list(conc.na = 0, conc.blq = "keep")
    ),
    0.5
  )
  # Numeric conc.na replacement with default conc.blq.
  expect_equal(
    pk.calc.time_above(
      conc = c(6, NA, 6, 0), time = 1:4, conc_above = 5,
      method = "linear", options = list(conc.na = 4)
    ),
    0.5 + 0.5 + 1/6
  )

  # Through pk.nca(): conc.blq option propagates to time.above.
  co <- PKNCAconc(
    data.frame(subject = 1, time = 1:4, conc = c(6, 0, 6, 0)),
    conc ~ time | subject
  )
  do <- PKNCAdose(data.frame(subject = 1, time = 0, dose = 10), dose ~ time | subject)
  intervals <- data.frame(start = 0, end = Inf, time.above = TRUE, conc_above = 5)
  res_default <- as.data.frame(pk.nca(PKNCAdata(co, do, intervals = intervals)))
  res_keep <- as.data.frame(pk.nca(PKNCAdata(
    co, do, intervals = intervals, options = list(conc.blq = "keep")
  )))
  expect_equal(res_default$PPORRES, 2 + 1/6)
  expect_equal(res_keep$PPORRES, 0.5)
})

test_that("time.above handles degenerate inputs", {
  na_too_few <- structure(
    NA_real_,
    exclude = "Too few measured concentrations to assess time.above"
  )
  expect_warning(
    expect_warning(
      res_empty <- pk.calc.time_above(
        conc = numeric(), time = numeric(), conc_above = 5, method = "lin-log"
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(res_empty, na_too_few)

  expect_warning(
    res_na <- pk.calc.time_above(
      conc = c(NA_real_, NA_real_), time = 1:2, conc_above = 5, method = "lin-log"
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(res_na, na_too_few)

  expect_equal(
    pk.calc.time_above(conc = c(6, NA_real_), time = 1:2, conc_above = 5, method = "lin-log"),
    na_too_few
  )
  expect_equal(
    pk.calc.time_above(
      conc = c(0, 0), time = 1:2, conc_above = 5,
      method = "lin-log", options = list(conc.blq = "drop")
    ),
    na_too_few
  )
  expect_equal(
    pk.calc.time_above(conc = c(0, 0), time = 1:2, conc_above = 5, method = "lin-log"),
    0
  )
  expect_equal(
    pk.calc.time_above(conc = c(0, 0), time = 1:2, conc_above = 0, method = "lin-log"),
    1
  )
  expect_equal(
    pk.calc.time_above(conc = c(0, 0), time = 1:2, conc_above = -1, method = "lin-log"),
    1
  )
})

test_that("time above with check = FALSE skips a missing concentration", {
  expect_equal(
    pk.calc.time_above(c(6, NA, 6, 0), 1:4, conc_above = 5, check = FALSE, method = "linear"),
    2 + 1 / 6
  )
})

test_that("time above counts a fall to a negative concentration", {
  expect_equal(
    suppressWarnings(pk.calc.time_above(c(3, -1), c(23, 26), conc_above = 2, method = "lin up/log down")),
    (3 - 2) / 4 * 3
  )
})

test_that("pk.calc.time_above rejects unknown arguments in ...", {
  err <- expect_error(
    pk.calc.time_above(c(0, 10, 2, 0.5), 0:3, conc_above = 1, methd = "linear"),
    class = "pknca_error_unknown_argument"
  )
  expect_match(conditionMessage(err), "did you mean `method`?", fixed = TRUE)

  expect_error(
    pk.calc.time_above(c(0, 10, 2, 0.5), 0:3, conc_above = 1, auc.method = "linear"),
    class = "pknca_error_unknown_argument"
  )
  expect_error(
    pk.calc.time_above(c(0, 10, 2, 0.5), 0:3, conc_above = 1, "linear"),
    class = "pknca_error_unknown_argument"
  )
})
