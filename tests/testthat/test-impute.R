test_that("PKNCA_impute_method_start_conc0", {
  # Time 0 is replaced
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = 1:3, time = 0:2),
    data.frame(conc = c(0, 2:3), time = 0:2)
  )
  # Time 0 is added
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = 2:3, time = 1:2),
    data.frame(conc = c(0, 2:3), time = 0:2),
    ignore_attr = TRUE
  )
  # Time 0 is inserted
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = 1:3, time = c(-1, 1:2)),
    data.frame(conc = c(1, 0, 2:3), time = -1:2),
    ignore_attr = TRUE
  )
})

test_that("PKNCA_impute_method_start_conc0 with degenerate data (#361)", {
  # All concentrations missing: the start concentration is still set to 0 and
  # the missing values are left alone
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = rep(NA_real_, 3), time = 0:2),
    data.frame(conc = c(0, NA, NA), time = 0:2)
  )
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = rep(NA_real_, 3), time = 1:3),
    data.frame(conc = c(0, NA, NA, NA), time = 0:3),
    ignore_attr = TRUE
  )
  # All times missing: no time matches the start, so a start row is added and
  # the unknown times sort to the end
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = 1:3, time = rep(NA_real_, 3)),
    data.frame(conc = c(0, 1:3), time = c(0, NA, NA, NA)),
    ignore_attr = TRUE
  )
  # All concentrations zero: setting the start to 0 is a no-op
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = rep(0, 3), time = 0:2),
    data.frame(conc = rep(0, 3), time = 0:2)
  )
  # All concentrations zero without a start time: a zero row is still added
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = rep(0, 3), time = 1:3),
    data.frame(conc = rep(0, 4), time = 0:3),
    ignore_attr = TRUE
  )
})

test_that("start_conc0 intentionally replaces an existing start concentration with 0 (#578)", {
  # A nonzero concentration at the start time is forced to 0
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = c(5, 2, 3), time = 0:2),
    data.frame(conc = c(0, 2, 3), time = 0:2)
  )
  # The replacement also occurs at a nonzero start time
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = 1:3, time = 0:2, start = 1),
    data.frame(conc = c(1, 0, 3), time = 0:2)
  )
})

test_that("start_predose,start_conc0 collapses to start_conc0 by design (#578)", {
  # A predose sample within max_shift (5% of the 0-24 interval, so within 1.2)
  d_conc <-
    data.frame(
      subject = 1,
      time = c(-0.5, 1, 2, 4, 8, 12, 24),
      conc = c(2, 5, 4, 3, 2.5, 2, 1)
    )
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE)
  get_auclast <- function(impute) {
    o_data <- suppressMessages(PKNCAdata(o_conc, intervals = d_intervals, impute = impute))
    d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
    d_res$PPORRES[d_res$PPTESTCD == "auclast"]
  }
  auclast_chain <- get_auclast("start_predose,start_conc0")
  auclast_conc0 <- get_auclast("start_conc0")
  auclast_predose <- get_auclast("start_predose")
  # start_conc0 replaces the concentration that start_predose shifted to the
  # start time, so the chain gives the same result as start_conc0 alone
  expect_equal(auclast_chain, auclast_conc0)
  expect_equal(
    auclast_chain,
    as.numeric(pk.calc.auc.last(
      conc = c(0, 5, 4, 3, 2.5, 2, 1),
      time = c(0, 1, 2, 4, 8, 12, 24)
    ))
  )
  # start_predose alone carries the predose concentration to the start time
  expect_equal(
    auclast_predose,
    as.numeric(pk.calc.auc.last(
      conc = c(2, 5, 4, 3, 2.5, 2, 1),
      time = c(0, 1, 2, 4, 8, 12, 24)
    ))
  )
  expect_true(auclast_predose != auclast_conc0)
})

test_that("PKNCA_impute_method_start_predose", {
  # No modification if no predose samples
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 1:3, time = 1:3, conc.group = 1:3, time.group = 1:3, start = 0, end = 24),
    data.frame(conc = 1:3, time = 1:3)
  )
  # No modification if time 0 is already present
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 1:3, time = 0:2, conc.group = 1:3, time.group = 0:2, start = 0, end = 24),
    data.frame(conc = 1:3, time = 0:2)
  )
  # Shift happens when time is within max_shift
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 2:3, time = 1:2, conc.group = 1:3, time.group = c(-1, 1:2), start = 0, end = 24),
    data.frame(conc = 1:3, time = 0:2)
  )
  # Shift happens when time is equal to max_shift
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 2:3, time = 1:2, conc.group = 1:3, time.group = c(-1.2, 1:2), start = 0, end = 24),
    data.frame(conc = 1:3, time = 0:2)
  )
  # Shift occurs to a new start
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 2:3, time = 1:2, conc.group = 1:3, time.group = c(-0.3, 1:2), start = 0.5, end = 24),
    data.frame(conc = 1:3, time = c(0.5, 1:2))
  )
  # Shift does not when time is more than max_shift
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 2:3, time = 1:2, conc.group = 1:3, time.group =c(-3, 1:2), start = 0, end = 24),
    data.frame(conc = 2:3, time = 1:2)
  )
  # max_shift overrides the start/end automation
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 2:3, time = 1:2, conc.group = 1:3, time.group = c(-3, 1:2), max_shift = 3, start = 0, end = 24),
    data.frame(conc = 1:3, time = 0:2)
  )
  # shift automation works reasonably even when the end is infinite
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 2:4, time = c(1:2, 24), conc.group = 1:4, time.group = c(-1.25, 1:2, 24), start = 0, end = Inf),
    data.frame(conc = 2:4, time = c(1:2, 24))
  )
  expect_equal(
    PKNCA_impute_method_start_predose(conc = 2:4, time = c(1:2, 24), conc.group = 1:4, time.group = c(-1.2, 1:2, 24), start = 0, end = Inf),
    data.frame(conc = 1:4, time = c(0:2, 24))
  )
})

test_that("start_predose measures max_shift back from the interval start, not from time 0", {
  # The window is 5% of the 24-hour interval, so 1.2 hours before the start
  for (start in c(0, 24)) {
    # Inside the window:  0.5 hours before the start is shifted to the start
    expect_equal(
      PKNCA_impute_method_start_predose(
        conc = 2:3, time = start + 1:2, start = start, end = start + 24,
        conc.group = 1:3, time.group = start + c(-0.5, 1:2)
      ),
      data.frame(conc = 1:3, time = start + 0:2),
      info = paste("start", start)
    )
    # Outside the window:  10 hours before the start is not shifted
    expect_equal(
      PKNCA_impute_method_start_predose(
        conc = 2:3, time = start + 1:2, start = start, end = start + 24,
        conc.group = 1:3, time.group = start + c(-10, 1:2)
      ),
      data.frame(conc = 2:3, time = start + 1:2),
      info = paste("start", start)
    )
    # A given max_shift is measured from the start, too
    expect_equal(
      PKNCA_impute_method_start_predose(
        conc = 2:3, time = start + 1:2, start = start, end = start + 24,
        conc.group = 1:3, time.group = start + c(-10, 1:2), max_shift = 10
      ),
      data.frame(conc = 1:3, time = start + 0:2),
      info = paste("start", start)
    )
    # With an infinite end, the window is 5% of the time from the start to the
    # last sample (24 hours here)
    expect_equal(
      PKNCA_impute_method_start_predose(
        conc = 2:4, time = start + c(1:2, 24), start = start, end = Inf,
        conc.group = 1:4, time.group = start + c(-2, 1:2, 24)
      ),
      data.frame(conc = 2:4, time = start + c(1:2, 24)),
      info = paste("start", start)
    )
    # start_predose_conc0 falls back to start_conc0 when the predose sample is
    # outside the window
    expect_equal(
      PKNCA_impute_method_start_predose_conc0(
        conc = 2:3, time = start + 1:2, start = start, end = start + 24,
        conc.group = 1:3, time.group = start + c(-10, 1:2)
      ),
      PKNCA_impute_method_start_conc0(conc = 2:3, time = start + 1:2, start = start),
      info = paste("start", start)
    )
  }
  # An interval starting before time 0:  the window is 0.05*25 = 1.25 hours, so
  # a sample 1 hour before the start is shifted
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 2:3, time = 1:2, start = -1, end = 24,
      conc.group = 1:3, time.group = c(-2, 1:2)
    ),
    data.frame(conc = 1:3, time = c(-1, 1:2))
  )
})

test_that("pk.nca() gives the same start_predose result for an interval starting at 0 or 24", {
  # The predose sample is 12 hours before the start of the interval, outside
  # the 1.2-hour window
  d_conc <- data.frame(id = 1, time = c(-12, 1, 2, 4, 8, 12, 24), conc = c(2.5, 7, 9, 7, 5, 3, 1.2))
  d_res <- list()
  for (start in c(0, 24)) {
    d_conc_shifted <- d_conc
    d_conc_shifted$time <- d_conc$time + start
    intervals <- data.frame(start = start, end = start + 24, cstart = TRUE, auclast = TRUE, impute = "start_predose")
    o_data <- PKNCAdata(PKNCAconc(d_conc_shifted, conc ~ time | id), intervals = intervals)
    d_res[[as.character(start)]] <- suppressWarnings(as.data.frame(pk.nca(o_data)))
  }
  expect_equal(d_res[["0"]]$PPTESTCD, c("auclast", "cstart"))
  expect_equal(d_res[["24"]]$PPORRES, d_res[["0"]]$PPORRES)
  expect_equal(d_res[["24"]]$exclude, d_res[["0"]]$exclude)
  # Nothing is shifted to the start, so there is no start concentration and
  # AUClast cannot start at the interval start
  expect_equal(d_res[["24"]]$PPORRES, c(NA_real_, NA_real_))

  # A predose sample 0.5 hours before the start is shifted, so cstart is that
  # sample and AUClast starts from it at the interval start
  d_conc_inside <- data.frame(id = 1, time = c(23.5, 25, 26, 28, 32, 36, 48), conc = c(2.5, 7, 9, 7, 5, 3, 1.2))
  intervals <- data.frame(start = 24, end = 48, cstart = TRUE, auclast = TRUE, impute = "start_predose")
  d_res_inside <-
    as.data.frame(pk.nca(PKNCAdata(PKNCAconc(d_conc_inside, conc ~ time | id), intervals = intervals)))
  expect_equal(d_res_inside$PPORRES[d_res_inside$PPTESTCD == "cstart"], 2.5)
  expect_equal(
    d_res_inside$PPORRES[d_res_inside$PPTESTCD == "auclast"],
    as.numeric(pk.calc.auc.last(conc = c(2.5, 7, 9, 7, 5, 3, 1.2), time = c(0, 1, 2, 4, 8, 12, 24)))
  )
})

test_that("PKNCA_impute_method_start_predose with degenerate data (#361)", {
  # All concentrations missing: a missing predose concentration is not shifted,
  # so no missing value is added at the start time
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = rep(NA_real_, 2), time = 1:2,
      conc.group = rep(NA_real_, 3), time.group = c(-1, 1:2),
      start = 0, end = 24
    ),
    data.frame(conc = rep(NA_real_, 2), time = 1:2)
  )
  # A missing concentration at the nearest predose time falls back to the most
  # recent measured predose sample (max_shift here is 0.05*24 = 1.2)
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 3:4, time = 1:2,
      conc.group = c(5, NA, 3, 4), time.group = c(-1, -0.5, 1, 2),
      start = 0, end = 24
    ),
    data.frame(conc = c(5, 3, 4), time = 0:2)
  )
  # The fallback is still bound by max_shift: the measured sample at -2 is too
  # far back to shift, even though the nearer sample at -0.5 is missing
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 3:4, time = 1:2,
      conc.group = c(5, NA, 3, 4), time.group = c(-2, -0.5, 1, 2),
      start = 0, end = 24
    ),
    data.frame(conc = 3:4, time = 1:2)
  )
  # max_shift is measured against the sample that is actually shifted, so
  # raising it lets the fallback through
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 3:4, time = 1:2,
      conc.group = c(5, NA, 3, 4), time.group = c(-2, -0.5, 1, 2),
      start = 0, end = 24, max_shift = 2
    ),
    data.frame(conc = c(5, 3, 4), time = 0:2)
  )
  # With duplicate predose times, only the measured concentrations are shifted
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 3:4, time = 1:2,
      conc.group = c(NA, 2, 3, 4), time.group = c(-1, -1, 1, 2),
      start = 0, end = 24
    ),
    data.frame(conc = c(2, 3, 4), time = 0:2)
  )
  # All times missing: nothing is known to be predose, so the data are
  # unchanged (previously this stopped with "missing value where TRUE/FALSE
  # needed")
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 1:2, time = rep(NA_real_, 2),
      conc.group = 1:3, time.group = rep(NA_real_, 3),
      start = 0, end = 24
    ),
    data.frame(conc = 1:2, time = rep(NA_real_, 2))
  )
  # The same holds when max_shift must be derived from the times
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 1:2, time = rep(NA_real_, 2),
      conc.group = 1:3, time.group = rep(NA_real_, 3),
      start = 0, end = Inf
    ),
    data.frame(conc = 1:2, time = rep(NA_real_, 2))
  )
  # A missing time alongside a usable predose sample is neither selected as the
  # predose sample nor carried along with the one that is
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = 3:4, time = 1:2,
      conc.group = c(5, 2, 3, 4), time.group = c(NA, -1, 1, 2),
      start = 0, end = 24
    ),
    data.frame(conc = c(2, 3, 4), time = 0:2)
  )
  # All concentrations zero: the zero predose value is shifted
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = c(0, 0), time = 1:2,
      conc.group = rep(0, 3), time.group = c(-1, 1:2),
      start = 0, end = 24
    ),
    data.frame(conc = rep(0, 3), time = 0:2)
  )
})

test_that("start_predose does not fabricate a start concentration from a missing predose sample (#361)", {
  # With conc.na = 0 a shifted missing predose value becomes a measured zero at
  # the start time.  auclast was then reported as 51.17835 from a measurement
  # that was never made; it must instead be missing because the interval starts
  # before the first real measurement.
  d_conc <-
    data.frame(
      subject = 1,
      time = c(-0.5, 1, 2, 4, 8, 12, 24),
      conc = c(NA, 5, 4, 3, 2.5, 2, 1)
    )
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  o_data <-
    suppressMessages(PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = 24, auclast = TRUE),
      impute = "start_predose",
      options = list(conc.na = 0)
    ))
  expect_warning(
    d_res <- as.data.frame(pk.nca(o_data)),
    regexp = "Requesting an AUC range starting .0. before the first measurement .1. is not allowed"
  )
  expect_equal(d_res$PPORRES[d_res$PPTESTCD == "auclast"], NA_real_)
})

test_that("PKNCA_impute_method_start_cmin", {
  # No imputation when start is in the data
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = 1:3, time = 0:2, start = 0, end = 24),
    data.frame(conc = 1:3, time = 0:2)
  )
  # impute when start is not in the data
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = 1:3, time = 1:3, start = 0, end = 24),
    data.frame(conc = c(1, 1:3), time = 0:3),
    ignore_attr = TRUE
  )
  # data outside the interval are ignored (before interval)
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = 1:3, time = 1:3, start = 1.5, end = 24),
    data.frame(conc = c(1, 2, 2:3), time = c(1, 1.5, 2:3)),
    ignore_attr = TRUE
  )
  # data outside the interval are ignored (after interval)
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = c(1:3, 0.5), time = c(1:3, 25), start = 1.5, end = 24),
    data.frame(conc = c(1, 2, 2:3, 0.5), time = c(1, 1.5, 2:3, 25)),
    ignore_attr = TRUE
  )

})

test_that("PKNCA_impute_method_start_cmin with degenerate data (#361)", {
  # All concentrations missing: there is no minimum to impute, so the data are
  # unchanged
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = rep(NA_real_, 3), time = 1:3, start = 0, end = 24),
    data.frame(conc = rep(NA_real_, 3), time = 1:3)
  )
  # All times missing: no concentration is known to be within the interval, so
  # the data are unchanged
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = 1:3, time = rep(NA_real_, 3), start = 0, end = 24),
    data.frame(conc = 1:3, time = rep(NA_real_, 3))
  )
  # A missing time is ignored when finding the minimum within the interval, and
  # the row with the unknown time sorts to the end
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = c(0.5, 1:3), time = c(NA, 1:3), start = 0, end = 24),
    data.frame(conc = c(1, 1:3, 0.5), time = c(0, 1:3, NA)),
    ignore_attr = TRUE
  )
  # All concentrations zero: zero is the minimum and is imputed at the start
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = rep(0, 3), time = 1:3, start = 0, end = 24),
    data.frame(conc = rep(0, 4), time = 0:3),
    ignore_attr = TRUE
  )
})

test_that("PKNCA_impute_method_end_conc_drop", {
  # A concentration exactly at the end is dropped
  expect_equal(
    PKNCA_impute_method_end_conc_drop(conc = c(10, 5, 1), time = c(0, 12, 24), end = 24),
    data.frame(conc = c(10, 5), time = c(0, 12)),
    ignore_attr = TRUE
  )
  # No modification when nothing sits exactly at the end
  expect_equal(
    PKNCA_impute_method_end_conc_drop(conc = c(10, 5, 1), time = c(0, 12, 23), end = 24),
    data.frame(conc = c(10, 5, 1), time = c(0, 12, 23))
  )
  # Only the end point is dropped, earlier points are untouched
  expect_equal(
    PKNCA_impute_method_end_conc_drop(conc = c(10, 8, 6, 100), time = c(0, 1, 2, 24), end = 24),
    data.frame(conc = c(10, 8, 6), time = c(0, 1, 2)),
    ignore_attr = TRUE
  )
  # Works through the impute column of pk.nca: the boundary point (a foreign
  # spike mimicking the next dose's C0) is removed for that interval only.
  clean <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 12, 24),
    conc = c(10, 8, 6.5, 4, 2, 1, 0.5)
  )
  spiked <- clean
  spiked$conc[spiked$time == 24] <- 100
  dose <- data.frame(ID = 1, time = 0, dose = 100)
  
  make_tmax <- function(conc_df, impute) {
    o_conc <- PKNCAconc(conc_df, formula = conc~time|ID)
    o_dose <- PKNCAdose(dose, formula = dose~time|ID, route = "intravascular")
    intervals <- data.frame(start = 0, end = 24, tmax = TRUE)
    if (!is.null(impute)) intervals$impute <- impute
    o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)
    res <- as.data.frame(pk.nca(o_data))
    res$PPORRES[res$PPTESTCD == "tmax"]
  }
  
  # Without imputation the boundary spike wins tmax (== end)
  expect_equal(make_tmax(spiked, NULL), 24)
  # With the drop imputation the spike is removed and tmax returns to 0
  expect_equal(make_tmax(spiked, "end_conc_drop"), 0)
  # Applying the imputation to clean data (no boundary point) is a no-op
  expect_equal(
    make_tmax(clean, "end_conc_drop"),
    make_tmax(clean, NULL)
  )
})

test_that("PKNCA_impute_method_end_conc_drop with degenerate data (#361)", {
  # All concentrations missing: the row at the end is still dropped
  expect_equal(
    PKNCA_impute_method_end_conc_drop(conc = rep(NA_real_, 3), time = c(0, 12, 24), end = 24),
    data.frame(conc = rep(NA_real_, 2), time = c(0, 12)),
    ignore_attr = TRUE
  )
  # All times missing: no time is known to be at the end, so nothing is dropped
  expect_equal(
    PKNCA_impute_method_end_conc_drop(conc = 1:3, time = rep(NA_real_, 3), end = 24),
    data.frame(conc = 1:3, time = rep(NA_real_, 3))
  )
  # All concentrations zero: the row at the end is still dropped
  expect_equal(
    PKNCA_impute_method_end_conc_drop(conc = rep(0, 3), time = c(0, 12, 24), end = 24),
    data.frame(conc = rep(0, 2), time = c(0, 12)),
    ignore_attr = TRUE
  )
})

test_that("PKNCA_impute_fun_list", {
  expect_equal(
    PKNCA_impute_fun_list(NA_character_),
    list(NA_character_)
  )
  # an empty string is the same as NA
  expect_equal(
    PKNCA_impute_fun_list(NA_character_),
    PKNCA_impute_fun_list("")
  )
  # logical NA works the same as character NA
  expect_equal(
    PKNCA_impute_fun_list(NA_character_),
    PKNCA_impute_fun_list(NA)
  )
  # Non-character input (other than all NA) is an error
  expect_error(
    PKNCA_impute_fun_list(1),
    regexp = "non-character argument"
  )
  # One imputation method works
  expect_equal(
    PKNCA_impute_fun_list("start_conc0"),
    list("PKNCA_impute_method_start_conc0")
  )
  # Two imputation methods detect errors correctly
  expect_error(
    PKNCA_impute_fun_list("start_conc0,foo"),
    regexp = "The following imputation functions were not found: PKNCA_impute_method_foo"
  )
  # Two imputation methods work
  expect_equal(
    PKNCA_impute_fun_list("start_conc0,start_predose"),
    list(c("PKNCA_impute_method_start_conc0", "PKNCA_impute_method_start_predose"))
  )
  # A vector of different imputation methods works
  expect_equal(
    PKNCA_impute_fun_list(c(NA, NA_character_, "", "start_conc0,start_predose", "start_conc0")),
    list(
      NA_character_,
      NA_character_,
      NA_character_,
      c("PKNCA_impute_method_start_conc0", "PKNCA_impute_method_start_predose"),
      "PKNCA_impute_method_start_conc0"
    )
  )
})

test_that("PKNCA_impute_fun_list_paste", {
  expect_equal(
    PKNCA_impute_fun_list_paste("A"),
    "PKNCA_impute_method_A"
  )
  expect_equal(
    PKNCA_impute_fun_list_paste("PKNCA_impute_method_A"),
    "PKNCA_impute_method_A"
  )
  expect_equal(
    PKNCA_impute_fun_list_paste(NA_character_),
    NA_character_
  )
  expect_equal(
    PKNCA_impute_fun_list_paste(c("PKNCA_impute_method_A", "A", NA)),
    c("PKNCA_impute_method_A", "PKNCA_impute_method_A", NA_character_)
  )
})

test_that("PKNCAdata moves imputation to the intervals column, as applicable", {
  d_conc <- generate.conc(nsub = 1, ntreat = 1, time.points = 1:3, nstudies = 1)
  o_conc <- PKNCAconc(conc~time, data = d_conc)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 3, auclast = TRUE))
  # No imputation creates no imputation instructions
  expect_equal(o_data$impute, NA_character_)

  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 3, auclast = TRUE), impute = "PKNCA_impute_method_start_conc0")
  expect_equal(o_data$impute, "PKNCA_impute_method_start_conc0")
  pk.nca(o_data)

  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 3, auclast = TRUE), impute = "start_conc0")
  expect_equal(o_data$impute, "start_conc0")
})

# Putting it all together
test_that("pk.nca with imputation", {
  d_conc <- as.data.frame(datasets::Theoph)[!datasets::Theoph$Time == 0, ]
  conc_obj <- PKNCAconc(d_conc, conc~Time|Subject)
  d_dose <- unique(datasets::Theoph[datasets::Theoph$Time == 0,
                                    c("Dose", "Time", "Subject")])
  dose_obj <- PKNCAdose(d_dose, Dose~Time|Subject)
  # Automatically generated intervals now carry the imputation that
  # pknca_interval_table() chooses for their context, so the interval is given
  # explicitly here to have one with no imputation at all to compare against.
  data_obj_noimpute <-
    PKNCAdata(conc_obj, dose_obj, intervals = data.frame(start = 0, end = 24, auclast = TRUE))
  data_obj_impute <- PKNCAdata(conc_obj, dose_obj, impute = "start_predose,start_conc0")
  suppressWarnings(nca_obj_noimpute <- pk.nca(data_obj_noimpute))
  nca_obj_impute <- pk.nca(data_obj_impute)

  # By interval imputation works
  d_intervals <-
    data.frame(
      start=0, end=c(24, 24.1),
      auclast=TRUE,
      impute=c(NA, "start_conc0")
    )

  data_obj_manualimpute <- PKNCAdata(conc_obj, dose_obj, intervals = d_intervals, impute = "impute")
  suppressWarnings(nca_obj_manualimpute <- pk.nca(data_obj_manualimpute))

  auclast_noimpute <- as.data.frame(nca_obj_noimpute)
  auclast_noimpute <- auclast_noimpute$PPORRES[auclast_noimpute$PPTESTCD %in% "auclast"]
  expect_true(all(is.na(auclast_noimpute)))
  auclast_impute <- as.data.frame(nca_obj_impute)
  auclast_impute <- auclast_impute$PPORRES[auclast_impute$PPTESTCD %in% "auclast"]
  expect_true(!any(is.na(auclast_impute)))

  auclast_manualimpute <- as.data.frame(nca_obj_manualimpute)
  auclast_manualimpute_24 <- auclast_manualimpute$PPORRES[auclast_manualimpute$PPTESTCD %in% "auclast" & auclast_manualimpute$end %in% 24]
  auclast_manualimpute_24.1 <- auclast_manualimpute$PPORRES[auclast_manualimpute$PPTESTCD %in% "auclast" & auclast_manualimpute$end %in% 24.1]
  expect_true(all(is.na(auclast_manualimpute_24)))
  expect_true(!any(is.na(auclast_manualimpute_24.1)))
})

test_that("start_conc0 imputation works (fix #257)", {
  d <- data.frame(time=c(0.08, 1, 2, 3, 4),
                  conc=c(1, 0.5, 0.4, 0.3, 0.2),
                  subject=1)
  myconc <- PKNCAconc(data=d, conc~time|subject)
  mydata <-
    PKNCAdata(
      myconc,
      intervals=
        data.frame(
          start=0, end=5,
          impute="start_conc0",
          cmax        = TRUE,
          tmax        = TRUE,
          aucinf.obs  = TRUE,
          aucint.last = TRUE,
          auclast     = TRUE
        )
    )
  suppressMessages(suppressWarnings(
    myres <- pk.nca(mydata)
  ))
  df_myres <- as.data.frame(myres)
  expect_false(is.na(df_myres$PPORRES[df_myres$PPTESTCD == "auclast"]))
})

test_that("PKNCA_impute_fun_list errors when imputation name resolves to a non-function", {
  # The lookup searches namespaces and the search path, not local frames, so
  # place non-function bindings in .GlobalEnv where lookup reaches them.
  bindings <- list(
    character = "A",
    notafun_cov_test = 42L
  )
  full_names <- paste0("PKNCA_impute_method_", names(bindings))
  withr::defer(
    rm(list = intersect(full_names, ls(envir = .GlobalEnv)), envir = .GlobalEnv)
  )
  for (i in seq_along(bindings)) {
    assign(full_names[i], bindings[[i]], envir = .GlobalEnv)
    expect_error(
      PKNCA_impute_fun_list(names(bindings)[i]),
      class = "pknca_error_impute_funs_not_found",
      regexp = paste0(
        "The following imputation functions were not found: ",
        full_names[i]
      )
    )
  }
})

test_that("get_impute_method", {
  ivals <- data.frame(start = 0, end = 24, impute = "start_conc0")
  
  # impute names a column in intervals directly
  expect_equal(
    get_impute_method(intervals = data.frame(start = 0, end = 24, myimpute = "start_conc0"), impute = "myimpute"),
    "start_conc0"
  )
  # impute is NA and a generic "impute" column exists
  expect_equal(
    get_impute_method(intervals = ivals, impute = NA),
    "start_conc0"
  )
  # impute is NA and no "impute" column exists -- returns NA itself
  expect_equal(
    get_impute_method(intervals = data.frame(start = 0, end = 24), impute = NA_character_),
    NA_character_
  )
  
  # the checkmate::assert_scalar() tightening 
  expect_error(
    get_impute_method(intervals = ivals, impute = list("start_conc0")),
    regexp = "Assertion on 'impute' failed: Must be of type 'atomic scalar', not 'list'.",
    fixed = TRUE
  )
})

# start_predose_conc0 is specified as "start_predose when it applies, and
# start_conc0 otherwise", so each case is checked against the method it should
# be equivalent to rather than against a literal.

test_that("PKNCA_impute_method_start_predose_conc0 shifts a predose sample", {
  args <-
    list(
      conc = c(1, 2), time = c(1, 2), start = 0, end = 24,
      conc.group = c(5, 1, 2), time.group = c(-0.5, 1, 2)
    )
  expect_equal(
    do.call(PKNCA_impute_method_start_predose_conc0, args),
    do.call(PKNCA_impute_method_start_predose, args)
  )
  expect_equal(
    do.call(PKNCA_impute_method_start_predose_conc0, args),
    data.frame(conc = c(5, 1, 2), time = c(0, 1, 2))
  )
})

test_that("PKNCA_impute_method_start_predose_conc0 keeps a measured start concentration", {
  # This is the difference from start_conc0:  a concentration measured at the
  # time of an IV bolus dose is the C0 for that dose
  args <-
    list(
      conc = c(9, 1, 2), time = c(0, 1, 2), start = 0, end = 24,
      conc.group = c(9, 1, 2), time.group = c(0, 1, 2)
    )
  expect_equal(
    do.call(PKNCA_impute_method_start_predose_conc0, args),
    data.frame(conc = c(9, 1, 2), time = c(0, 1, 2))
  )
  # start_conc0 would have replaced it
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = c(9, 1, 2), time = c(0, 1, 2), start = 0),
    data.frame(conc = c(0, 1, 2), time = c(0, 1, 2))
  )
})

test_that("PKNCA_impute_method_start_predose_conc0 falls back to start_conc0", {
  fallback <-
    list(
      # No predose sample at all
      list(
        conc = c(1, 2), time = c(1, 2), start = 0, end = 24,
        conc.group = c(1, 2), time.group = c(1, 2)
      ),
      # A predose sample farther back than max_shift (5% of 0-24, so 1.2)
      list(
        conc = c(1, 2), time = c(1, 2), start = 0, end = 24,
        conc.group = c(5, 1, 2), time.group = c(-5, 1, 2)
      ),
      # A predose sample with a missing concentration carries nothing to shift
      list(
        conc = c(1, 2), time = c(1, 2), start = 0, end = 24,
        conc.group = c(NA, 1, 2), time.group = c(-0.5, 1, 2)
      )
    )
  for (args in fallback) {
    expect_equal(
      do.call(PKNCA_impute_method_start_predose_conc0, args),
      PKNCA_impute_method_start_conc0(
        conc = args$conc, time = args$time, start = args$start
      )
    )
  }
})

test_that("PKNCA_impute_method_start_predose_conc0 with degenerate data (#361)", {
  degenerate <-
    list(
      list(
        conc = numeric(), time = numeric(), start = 0, end = 24,
        conc.group = numeric(), time.group = numeric()
      ),
      list(
        conc = NA_real_, time = 1, start = 0, end = 24,
        conc.group = NA_real_, time.group = 1
      )
    )
  for (args in degenerate) {
    expect_equal(
      do.call(PKNCA_impute_method_start_predose_conc0, args),
      PKNCA_impute_method_start_conc0(
        conc = args$conc, time = args$time, start = args$start
      )
    )
  }
})

test_that("start_predose_conc0 is usable as an impute method by name", {
  d_conc <-
    data.frame(
      subject = 1,
      time = c(-0.5, 1, 2, 4, 8, 12, 24),
      conc = c(2, 5, 4, 3, 2.5, 2, 1)
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE)
  get_auclast <- function(impute) {
    o_data <- suppressMessages(PKNCAdata(o_conc, intervals = d_intervals, impute = impute))
    d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
    d_res$PPORRES[d_res$PPTESTCD == "auclast"]
  }
  # With a predose sample available it matches start_predose, and differs from
  # start_conc0, which would zero the shifted concentration
  expect_equal(get_auclast("start_predose_conc0"), get_auclast("start_predose"))
  expect_false(isTRUE(all.equal(
    get_auclast("start_predose_conc0"), get_auclast("start_conc0")
  )))
})

test_that("start_predose_conc0 falls back to 0 within pk.nca when there is no predose sample", {
  d_conc <-
    data.frame(
      subject = 1,
      time = c(1, 2, 4, 8, 12, 24),
      conc = c(5, 4, 3, 2.5, 2, 1)
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE)
  get_auclast <- function(impute) {
    o_data <- suppressMessages(PKNCAdata(o_conc, intervals = d_intervals, impute = impute))
    d_res <- as.data.frame(suppressMessages(pk.nca(o_data)))
    d_res$PPORRES[d_res$PPTESTCD == "auclast"]
  }
  expect_equal(get_auclast("start_predose_conc0"), get_auclast("start_conc0"))
})

test_that("PKNCA_impute_fun_list splits and expands imputation strings", {
  expect_equal(
    PKNCA_impute_fun_list(c("start_predose,start_conc0", "start_cmin end_conc_drop", NA, "")),
    list(
      c("PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_conc0"),
      c("PKNCA_impute_method_start_cmin", "PKNCA_impute_method_end_conc_drop"),
      NA_character_,
      NA_character_
    )
  )
  expect_error(
    PKNCA_impute_fun_list("start_misspelled"),
    regexp = "PKNCA_impute_method_start_misspelled",
    class = "pknca_error_impute_funs_not_found"
  )
})

test_that("assert_impute_method resolves and validates imputation specifications", {
  # A string of methods
  expect_equal(assert_impute_method("start_predose,start_conc0"), "start_predose,start_conc0")
  expect_invisible(assert_impute_method("start_conc0"))
  # No imputation
  expect_equal(assert_impute_method(NA_character_), NA_character_)
  # A column of the intervals
  intervals <- data.frame(start = 0, end = c(24, 48), method = c("start_conc0", NA))
  expect_equal(assert_impute_method("method", intervals = intervals), c("start_conc0", NA))
  # The "impute" column of the intervals is used for NA
  intervals_impute <- data.frame(start = 0, end = 24, impute = "start_cmin")
  expect_equal(assert_impute_method(NA, intervals = intervals_impute), "start_cmin")
  # Unknown methods, including within a column, are an error
  expect_error(
    assert_impute_method("start_misspelled"),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_error(
    assert_impute_method("method", intervals = data.frame(start = 0, end = 24, method = "bad_method")),
    class = "pknca_error_impute_funs_not_found"
  )
  # A misspelled method string is an error even where no interval uses it:
  # every row has its own method, or there are no intervals
  expect_error(
    assert_impute_method("bad_method", intervals = intervals_impute),
    regexp = "bad_method",
    class = "pknca_error_impute_funs_not_found"
  )
  expect_error(
    assert_impute_method("bad_method", intervals = intervals_impute[0, ]),
    regexp = "bad_method",
    class = "pknca_error_impute_funs_not_found"
  )
  # Specifications must be scalars
  expect_error(assert_impute_method(c("start_conc0", "start_cmin")), regexp = "impute")
})

test_that("every exported imputation method is registered, and only those", {
  methods <- pknca_impute_methods()
  exported <- sort(grep("^PKNCA_impute_method_", getNamespaceExports("PKNCA"), value = TRUE))
  expect_equal(sort(methods$fun), exported)
  expect_named(methods, c("method", "fun", "description", "drop_missing_start", "arguments"))
  expect_equal(methods$method, sort(methods$method))
  expect_equal(methods$fun, paste0("PKNCA_impute_method_", methods$method))
  # Every method resolves the way imputation strings are resolved
  expect_equal(
    PKNCA_impute_fun_list(methods$method),
    as.list(methods$fun)
  )
  for (idx in seq_len(nrow(methods))) {
    expect_true(nzchar(methods$description[idx]), info = methods$method[idx])
    expect_equal(
      methods$arguments[[idx]]$argument,
      as.character(names(formals(getExportedValue("PKNCA", methods$fun[idx])))),
      info = methods$method[idx]
    )
  }
})

test_that("pknca_impute_methods gives names, descriptions, and arguments", {
  methods <- pknca_impute_methods()
  expect_equal(
    methods$method,
    c("end_conc_drop", "start_cmin", "start_conc0", "start_predose", "start_predose_conc0")
  )
  start_conc0 <- methods[methods$method == "start_conc0", ]
  expect_equal(start_conc0$fun, "PKNCA_impute_method_start_conc0")
  expect_match(start_conc0$description, "^Set the concentration at the start time to 0")
  expect_equal(
    start_conc0$arguments[[1]],
    data.frame(
      argument = c("conc", "time", "start", "...", "options"),
      default = c(NA, NA, "0", NA, "list()")
    )
  )
  start_predose <- methods[methods$method == "start_predose", ]
  expect_equal(
    start_predose$arguments[[1]]$default[start_predose$arguments[[1]]$argument == "max_shift"],
    "NA_real_"
  )
})

test_that("pknca_register_impute_method checks what it registers", {
  expect_error(pknca_register_impute_method(fun = "not_a_method", description = "x"))
  expect_error(pknca_register_impute_method(fun = "PKNCA_impute_method_x", description = ""))
  expect_error(pknca_register_impute_method(fun = "PKNCA_impute_method_x", description = "x", details = ""))
})

test_that("pknca_register_impute_method stores a valid registration in .PKNCAEnv", {
  saved <- get("impute_methods", envir = PKNCA:::.PKNCAEnv)
  withr::defer(assign("impute_methods", saved, envir = PKNCA:::.PKNCAEnv))

  ret <- withVisible(
    pknca_register_impute_method(
      fun = "PKNCA_impute_method_test_reg",
      description = "Test method description.",
      details = "Test method details.",
      drop_missing_start = TRUE
    )
  )
  expect_false(ret$visible)
  expect_null(ret$value)

  entry <- get("impute_methods", envir = PKNCA:::.PKNCAEnv)[["PKNCA_impute_method_test_reg"]]
  expect_identical(
    entry,
    list(
      description = "Test method description.",
      details = "Test method details.",
      drop_missing_start = TRUE
    )
  )
  expect_true(impute_method_drops_missing_start("PKNCA_impute_method_test_reg"))
})

test_that("an unregistered user-defined imputation method still works by name", {
  # Registration describes PKNCA's own methods; a user's method is found by
  # its function name, as before, wherever PKNCA can see it (here, the global
  # environment)
  user_method <- function(conc, time, start, ..., options = list()) {
    ret <- data.frame(conc = conc, time = time)
    if (!any(time %in% start)) {
      ret <- rbind(data.frame(conc = 10, time = start), ret)
    }
    ret
  }
  local_global_fun("PKNCA_impute_method_start_user10", user_method)

  # It is not in the registry, and the registry still lists only PKNCA's own
  # exported methods
  methods <- pknca_impute_methods()
  expect_false("start_user10" %in% methods$method)
  expect_equal(
    sort(methods$fun),
    sort(grep("^PKNCA_impute_method_", getNamespaceExports("PKNCA"), value = TRUE))
  )
  # It resolves by name, alone or chained with a registered method
  expect_equal(PKNCA_impute_fun_list("start_user10"), list("PKNCA_impute_method_start_user10"))
  expect_equal(
    PKNCA_impute_fun_list("start_user10,end_conc_drop"),
    list(c("PKNCA_impute_method_start_user10", "PKNCA_impute_method_end_conc_drop"))
  )
  expect_equal(assert_impute_method("start_user10"), "start_user10")
  # pk.nca() uses it
  o_conc <- PKNCAconc(data.frame(conc = c(4, 2), time = 1:2, subject = 1), conc~time|subject)
  o_data <-
    PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = 2, auclast = TRUE),
      impute = "start_user10"
    )
  d_nca <- as.data.frame(pk.nca(o_data))
  expect_equal(
    d_nca$PPORRES[d_nca$PPTESTCD == "auclast"],
    pk.calc.auc.last(conc = c(10, 4, 2), time = 0:2),
    ignore_attr = TRUE
  )
})

test_that("get_impute_method reads the intervals column and falls back to the argument", {
  two_rows <-
    data.frame(start = c(0, 24), end = c(24, 48), my_impute = c("start_conc0", "start_predose"))
  # A named column gives its values, one per interval
  expect_identical(
    get_impute_method(intervals = two_rows, impute = "my_impute"),
    c("start_conc0", "start_predose")
  )
  # The name wins over the generic "impute" column
  both <- cbind(two_rows, impute = c("a", "b"))
  expect_identical(
    get_impute_method(intervals = both, impute = "my_impute"),
    c("start_conc0", "start_predose")
  )
  expect_identical(
    get_impute_method(intervals = both, impute = "impute"),
    c("a", "b")
  )
  # NA or "" reads the generic "impute" column when there is one
  expect_identical(
    get_impute_method(intervals = both, impute = NA),
    c("a", "b")
  )
  expect_identical(
    get_impute_method(intervals = both, impute = NA_character_),
    c("a", "b")
  )
  expect_identical(
    get_impute_method(intervals = both, impute = ""),
    c("a", "b")
  )
  # NA or "" without an "impute" column is NA_character_ per row, even if
  # another column holds methods
  expect_identical(
    get_impute_method(intervals = two_rows, impute = NA),
    c(NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(intervals = two_rows, impute = NA_character_),
    c(NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(intervals = two_rows, impute = ""),
    c(NA_character_, NA_character_)
  )
  # Any other value without an "impute" column is the method for every row
  expect_identical(
    get_impute_method(intervals = two_rows, impute = "start_conc0"),
    c("start_conc0", "start_conc0")
  )
  expect_identical(
    get_impute_method(intervals = two_rows, impute = "start_predose,start_conc0"),
    c("start_predose,start_conc0", "start_predose,start_conc0")
  )
  # A column that is not character is an error, whether numeric or a factor
  expect_error(
    get_impute_method(intervals = data.frame(start = 0, end = 24, my_impute = 1), impute = "my_impute"),
    class = "pknca_error_interval_impute_not_character"
  )
  expect_error(
    get_impute_method(
      intervals = data.frame(start = 0, end = 24, my_impute = factor("start_conc0")),
      impute = "my_impute"
    ),
    class = "pknca_error_interval_impute_not_character"
  )
  expect_error(
    get_impute_method(
      intervals = data.frame(start = 0, end = 24, impute = 1),
      impute = "start_predose"
    ),
    class = "pknca_error_interval_impute_not_character"
  )
  # A column of only NA, even if logical, falls back to the argument or NA
  expect_identical(
    get_impute_method(intervals = cbind(two_rows, empty = NA), impute = "empty"),
    c(NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(intervals = cbind(two_rows, impute = NA), impute = NA),
    c(NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(intervals = cbind(two_rows, impute = NA), impute = "start_predose"),
    c("start_predose", "start_predose")
  )
  expect_identical(
    get_impute_method(intervals = cbind(two_rows, empty = NA_character_), impute = "empty"),
    c(NA_character_, NA_character_)
  )
  expect_error(
    get_impute_method(intervals = two_rows, impute = c("a", "b")),
    regexp = "Assertion on 'impute' failed: Must have length 1.",
    fixed = TRUE
  )
})

test_that("get_impute_method is exported", {
  expect_true("get_impute_method" %in% getNamespaceExports("PKNCA"))
})

test_that("impute naming an interval column runs pk.nca like the impute column", {
  d_conc <- data.frame(subject = 1, time = c(1, 2, 4, 8, 24), conc = c(10, 8, 5, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE, c0 = TRUE)
  intervals_impute <- cbind(intervals, impute = "start_conc0")
  intervals_named <- cbind(intervals, my_impute = "start_conc0")

  res_impute <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals_impute, impute = "impute"))
  res_named <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals_named, impute = "my_impute"))
  res_na <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals_impute))
  res_string <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals, impute = "start_conc0"))

  expect_identical(as.data.frame(res_named), as.data.frame(res_impute))
  expect_identical(as.data.frame(res_na), as.data.frame(res_impute))
  expect_identical(as.data.frame(res_string), as.data.frame(res_impute))
  # The imputation took effect: the AUC runs from an imputed 0 at the start
  df_named <- as.data.frame(res_named)
  expect_equal(
    df_named$PPORRES[df_named$PPTESTCD == "auclast"],
    pk.calc.auc.last(conc = c(0, d_conc$conc), time = c(0, d_conc$time), interval = c(0, 24)),
    ignore_attr = TRUE
  )
  expect_identical(
    PKNCAdata(o_conc, o_dose, intervals = intervals_named, impute = "my_impute")$impute,
    "my_impute"
  )
})

test_that("impute naming an interval column that does not exist is an error", {
  d_conc <- data.frame(subject = 1, time = c(1, 2, 4, 8, 24), conc = c(10, 8, 5, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <- data.frame(start = 0, end = 24, auclast = TRUE, other_impute = "start_conc0")
  # A column that the setting does not name is not an allowed column
  expect_error(
    PKNCAdata(o_conc, o_dose, intervals = intervals),
    class = "pknca_error_invalid_interval_columns",
    regexp = "other_impute"
  )
  # The name is not a column, so it is read as a method, which does not exist
  expect_error(
    PKNCAdata(
      o_conc, o_dose,
      intervals = intervals[, c("start", "end", "auclast")],
      impute = "my_impute"
    ),
    class = "pknca_error_impute_funs_not_found",
    regexp = "PKNCA_impute_method_my_impute"
  )
  # Hand-editing impute after PKNCAdata() is still caught by pk.nca()
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = intervals[, c("start", "end", "auclast")]
  )
  o_data$impute <- "my_impute"
  expect_error(
    pk.nca(o_data),
    class = "pknca_error_impute_funs_not_found",
    regexp = "PKNCA_impute_method_my_impute"
  )
})

test_that("an imputation column of only NA runs pk.nca like no imputation", {
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2, 4, 8, 24), conc = c(0, 10, 8, 5, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE)
  res_none <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals)))
  o_generic <- PKNCAdata(o_conc, o_dose, intervals = cbind(intervals, impute = NA))
  expect_identical(as.data.frame(pk.nca(o_generic)), res_none)
  o_named <-
    PKNCAdata(o_conc, o_dose, intervals = cbind(intervals, my_impute = NA), impute = "my_impute")
  expect_identical(as.data.frame(pk.nca(o_named)), res_none)
})

test_that("PKNCAdata keeps its element order with the impute setting", {
  d_conc <- data.frame(subject = 1, time = c(1, 2, 4), conc = c(10, 8, 5))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  intervals <- data.frame(start = 0, end = 4, cmax = TRUE, x = "start_conc0")
  expect_identical(
    names(PKNCAdata(o_conc, o_dose, intervals = intervals, impute = "x")),
    c("conc", "dose", "options", "intervals", "impute")
  )
  expect_identical(
    names(PKNCAdata(o_conc, o_dose, intervals = intervals[, 1:3], impute = "start_conc0")),
    c("conc", "dose", "options", "intervals", "impute")
  )
})

test_that("an imputation method that is not found says the setting may be a column", {
  expect_error(
    PKNCA_impute_fun_list("my_impute"),
    class = "pknca_error_impute_funs_not_found",
    regexp = "not found: .*my_impute.*or a column of the intervals"
  )
  expect_error(
    assert_impute_method(
      "my_impute",
      intervals = data.frame(start = 0, end = 24, other = "start_conc0")
    ),
    class = "pknca_error_impute_funs_not_found",
    regexp = "or a column of the intervals"
  )
})

test_that("get_impute_column names the column that get_impute_method reads", {
  two_rows <-
    data.frame(start = c(0, 24), end = c(24, 48), my_impute = c("start_conc0", "start_predose"))
  both <- cbind(two_rows, impute = c("a", "b"))
  # A name that is a column
  expect_identical(get_impute_column(two_rows, impute = "my_impute"), "my_impute")
  expect_identical(get_impute_column(both, impute = "my_impute"), "my_impute")
  expect_identical(get_impute_column(both, impute = "impute"), "impute")
  # NA or "" finds the "impute" column, if there is one
  expect_identical(get_impute_column(both, impute = NA), "impute")
  expect_identical(get_impute_column(both, impute = NA_character_), "impute")
  expect_identical(get_impute_column(both, impute = ""), "impute")
  expect_null(get_impute_column(two_rows, impute = NA))
  expect_null(get_impute_column(two_rows, impute = NA_character_))
  expect_null(get_impute_column(two_rows, impute = ""))
  # A method string still reads an existing "impute" column first, and NULL
  # when no "impute" column exists
  expect_null(get_impute_column(two_rows, impute = "start_conc0"))
  expect_identical(get_impute_column(both, impute = "start_conc0"), "impute")
  expect_null(get_impute_column(two_rows, impute = "start_predose,start_conc0"))
  # One row: the column is still told from a method string, and NA both ways
  one_row <- two_rows[1, ]
  one_row_both <- both[1, ]
  expect_identical(get_impute_column(one_row, impute = "my_impute"), "my_impute")
  expect_null(get_impute_column(one_row, impute = "start_conc0"))
  expect_identical(get_impute_column(one_row_both, impute = "start_conc0"), "impute")
  expect_identical(get_impute_column(one_row_both, impute = NA), "impute")
  expect_identical(get_impute_column(one_row_both, impute = NA_character_), "impute")
  expect_null(get_impute_column(one_row, impute = NA))
  expect_null(get_impute_column(one_row, impute = NA_character_))
  # Zero rows keep the columns, so every form reads as it does with rows
  zero_rows <- both[0, ]
  expect_identical(get_impute_column(zero_rows, impute = "my_impute"), "my_impute")
  expect_identical(get_impute_column(zero_rows, impute = "impute"), "impute")
  expect_identical(get_impute_column(zero_rows, impute = "start_conc0"), "impute")
  expect_null(get_impute_column(two_rows[0, ], impute = "start_conc0"))
  expect_identical(get_impute_column(zero_rows, impute = NA), "impute")
  expect_null(get_impute_column(two_rows[0, ], impute = NA))
  expect_null(get_impute_column(two_rows[0, ], impute = NA_character_))
  # It does not read the column, so a column that is not character still has a name
  expect_identical(get_impute_column(data.frame(start = 0, x = 1), impute = "x"), "x")
  expect_identical(get_impute_column(data.frame(start = 0, x = 1)[0, ], impute = "x"), "x")
  # The argument requirements are the ones of get_impute_method(), which relies
  # on get_impute_column() for them
  for (fun in list(get_impute_column, get_impute_method)) {
    expect_error(
      fun(two_rows, impute = NULL),
      regexp = "Assertion on 'impute' failed: Must be of type 'atomic scalar', not 'NULL'.",
      fixed = TRUE
    )
    expect_error(
      fun(two_rows, impute = c("a", "b")),
      regexp = "Assertion on 'impute' failed: Must have length 1.",
      fixed = TRUE
    )
    expect_error(
      fun(two_rows, impute = list("my_impute")),
      regexp = "Assertion on 'impute' failed: Must be of type 'atomic scalar', not 'list'.",
      fixed = TRUE
    )
    expect_error(
      fun(list(my_impute = "a"), impute = "my_impute"),
      regexp = "Assertion on 'intervals' failed: Must be of type 'data.frame', not 'list'.",
      fixed = TRUE
    )
  }
})

test_that("get_impute_column is exported and agrees with get_impute_method", {
  expect_true("get_impute_column" %in% getNamespaceExports("PKNCA"))
  intervals <-
    data.frame(
      start = c(0, 24), end = c(24, 48),
      impute = c("start_conc0", "start_predose"), other = c("start_cmin", "start_conc0")
    )
  for (setting in list("impute", "other", NA, NA_character_)) {
    column <- get_impute_column(intervals, impute = setting)
    expect_identical(
      get_impute_method(intervals, impute = setting),
      intervals[[column]]
    )
  }
  expect_identical(get_impute_column(intervals, impute = "other"), "other")
  expect_identical(get_impute_column(intervals, impute = NA), "impute")
  # When "impute" is present and non-empty, column values beat a method string
  for (setting in list("start_predose", "nothing_here", "start_predose,start_conc0")) {
    expect_identical(get_impute_column(intervals, impute = setting), "impute")
    expect_identical(
      get_impute_method(intervals, impute = setting),
      intervals$impute
    )
  }
  no_impute <- intervals[c("start", "end", "other")]
  for (setting in list("start_predose", "nothing_here", "start_predose,start_conc0")) {
    expect_null(get_impute_column(no_impute, impute = setting))
    expect_identical(
      get_impute_method(no_impute, impute = setting),
      rep(as.character(setting), nrow(no_impute))
    )
  }
  expect_null(get_impute_column(no_impute, impute = NA))
  expect_identical(get_impute_method(no_impute, impute = NA), c(NA_character_, NA_character_))
})

test_that("get_impute_column and get_impute_method on a zero-row table", {
  intervals <-
    data.frame(
      start = 0, end = 24, impute = "start_conc0", other = "start_cmin", numeric = 1
    )[0, ]
  # One value per row means character(0) on a zero-row table in every case
  expect_identical(get_impute_method(intervals, impute = "other"), character(0))
  expect_identical(get_impute_method(intervals, impute = NA), character(0))
  expect_identical(get_impute_method(intervals, impute = "start_predose"), character(0))
  expect_identical(
    get_impute_method(intervals[c("start", "end")], impute = "start_predose"),
    character(0)
  )
  expect_identical(
    get_impute_method(intervals[c("start", "end")], impute = NA),
    character(0)
  )
  # A column that is not character is refused even without rows
  expect_error(
    get_impute_method(intervals, impute = "numeric"),
    class = "pknca_error_interval_impute_not_character"
  )
})

test_that("PKNCA_impute_fun_list ignores leading and trailing separators", {
  expect_equal(
    PKNCA_impute_fun_list(c(" ", " , ", " start_conc0", "start_predose, start_conc0 ,")),
    list(
      NA_character_,
      NA_character_,
      "PKNCA_impute_method_start_conc0",
      c("PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_conc0")
    )
  )
})

# A missing concentration at the start time ####

test_that("start imputations with a missing concentration at the start time", {
  conc <- c(NA, 40, 80)
  time <- c(0, 1, 2)
  # start_conc0 sets the start concentration to 0, missing or not
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = conc, time = time, start = 0),
    data.frame(conc = c(0, 40, 80), time = c(0, 1, 2))
  )
  # In an imputation chain (as pk.nca() runs it with conc.na "drop"),
  # start_cmin, start_predose, and start_predose_conc0 treat the row as no
  # measurement, so they impute the start as they do when there is no row:
  # each gives what it gives for the same data without the row
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = conc, time = time, start = 0, end = 2),
    data.frame(conc = c(40, 40, 80), time = c(0, 1, 2)),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = conc, time = time, start = 0, end = 2),
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = conc[-1], time = time[-1], start = 0, end = 2),
    ignore_attr = "row.names"
  )
  # The predose sample (at -0.05) is shifted to the start
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose",
      conc = conc, time = time, start = 0, end = 2,
      conc.group = c(5, conc), time.group = c(-0.05, time)
    ),
    data.frame(conc = c(5, 40, 80), time = c(0, 1, 2)),
    ignore_attr = "row.names"
  )
  # Without a predose sample, start_predose adds nothing and the missing row is
  # dropped, as for no row
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose",
      conc = conc, time = time, start = 0, end = 2,
      conc.group = conc, time.group = time
    ),
    data.frame(conc = c(40, 80), time = c(1, 2)),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose_conc0",
      conc = conc, time = time, start = 0, end = 2,
      conc.group = conc, time.group = time
    ),
    data.frame(conc = c(0, 40, 80), time = c(0, 1, 2)),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose_conc0",
      conc = conc, time = time, start = 0, end = 2,
      conc.group = c(5, conc), time.group = c(-0.05, time)
    ),
    data.frame(conc = c(5, 40, 80), time = c(0, 1, 2)),
    ignore_attr = "row.names"
  )
  # A measured start concentration is kept
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose_conc0",
      conc = c(7, 40, 80), time = time, start = 0, end = 2,
      conc.group = c(7, 40, 80), time.group = time
    ),
    data.frame(conc = c(7, 40, 80), time = c(0, 1, 2))
  )
})

# auclast from 0 to Inf of one single-dose profile with the imputation `impute`
impute_test_auclast <- function(d_conc, impute) {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(data.frame(id = 1, time = 0, dose = 100), dose ~ time | id),
      intervals = data.frame(start = 0, end = Inf, auclast = TRUE, cmax = TRUE),
      impute = impute
    )
  res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  res$PPORRES[res$PPTESTCD == "auclast"]
}

test_that("pk.nca with start_predose_conc0 and a missing concentration at the start time", {
  d_conc <-
    data.frame(
      id = 1, time = c(0, 0.25, 0.5, 1, 2, 4, 8, 12),
      conc = c(NA, 40, 80, 130, 200, 240, 150, 60)
    )
  # Without the time-0 row, and with it at 0
  expect_equal(impute_test_auclast(d_conc[-1, ], "start_predose_conc0"), 1836.33993274182)
  expect_equal(impute_test_auclast(transform(d_conc, conc = c(0, conc[-1])), "start_predose_conc0"), 1836.33993274182)
  expect_equal(impute_test_auclast(d_conc, "start_conc0"), 1836.33993274182)
  # A missing concentration at time 0 is no measurement, as an absent row is
  expect_equal(impute_test_auclast(d_conc, "start_predose_conc0"), 1836.33993274182)
  # start_cmin imputes Cmin of the interval (40), as without the row
  expect_equal(impute_test_auclast(d_conc, "start_cmin"), impute_test_auclast(d_conc[-1, ], "start_cmin"))
  expect_equal(impute_test_auclast(d_conc, "start_cmin"), 1836.33993274182 + 0.25 * 40 / 2)
})

test_that("pk.nca with chains of start imputations and a missing concentration at the start time", {
  d_conc <-
    data.frame(
      id = 1, time = c(0, 0.25, 0.5, 1, 2, 4, 8, 12),
      conc = c(NA, 40, 80, 130, 200, 240, 150, 60)
    )
  # start_predose drops the missing row and has no predose sample to shift, so
  # start_conc0 adds 0 and start_cmin adds Cmin (40), as without the row
  expect_equal(impute_test_auclast(d_conc, "start_predose,start_conc0"), 1836.33993274182)
  expect_equal(impute_test_auclast(d_conc[-1, ], "start_predose,start_conc0"), 1836.33993274182)
  expect_equal(impute_test_auclast(d_conc, "start_predose,start_cmin"), 1836.33993274182 + 0.25 * 40 / 2)
  expect_equal(impute_test_auclast(d_conc[-1, ], "start_predose,start_cmin"), 1836.33993274182 + 0.25 * 40 / 2)
  # The start observation of each chain takes the values of an added one, not
  # those of the missing row (duration 9, both half-life flags, lloq 9), with and
  # without a predose sample to shift
  args <-
    list(
      conc = c(NA, 40, 80), time = c(0, 1, 2), volume = c(NA, NA, NA), duration.conc = c(9, 1, 1),
      include_half.life = c(TRUE, FALSE, TRUE), exclude_half.life = c(TRUE, FALSE, FALSE), lloq = c(9, 1, 1)
    )
  added <- list(volume = 0, duration.conc = NA_real_, include_half.life = NA, exclude_half.life = NA, lloq = 1)
  chains <-
    list(
      c("PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_conc0"),
      c("PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_cmin")
    )
  for (current in chains) {
    for (predose in c(TRUE, FALSE)) {
      result <- do.call(impute_test_obs_chain, c(list(impute_funs = current, predose = predose, end = 2), args))
      expect_equal(
        as.list(result[1, c("volume", "duration.conc", "include_half.life", "exclude_half.life", "lloq")]),
        added,
        info = paste(c(current, predose), collapse = " ")
      )
    }
  }
})

test_that("a missing start time identifies no row with a missing concentration", {
  # A missing start is invalid:  the row with a missing time and concentration
  # is not taken to be at the start
  d <- data.frame(conc = c(NA, 1, NA), time = c(NA, 1, 2))
  expect_equal(impute_drop_missing_start(d, start = NA), d)
  expect_equal(
    impute_drop_missing_start(d, start = 2),
    d[1:2, ]
  )
  expect_equal(
    impute_drop_missing_start(data.frame(conc = numeric(0), time = numeric(0)), start = 0),
    data.frame(conc = numeric(0), time = numeric(0))
  )
})

test_that("start imputations with a missing and a measured concentration at the start time", {
  # The measured start concentration (7) stays, and nothing is imputed
  conc <- c(NA, 7, 40, 80)
  time <- c(0, 0, 1, 2)
  expected <- data.frame(conc = c(7, 40, 80), time = c(0, 1, 2))
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = conc, time = time, start = 0, end = 2),
    expected,
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose",
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-0.05, time)
    ),
    expected,
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose_conc0",
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-0.05, time)
    ),
    expected,
    ignore_attr = "row.names"
  )
  # The measured start observation keeps its own values (volume 3, lloq 3),
  # not those of the missing one (duration 9, lloq 9)
  methods <- c("PKNCA_impute_method_start_cmin", "PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_predose_conc0")
  for (current in methods) {
    expect_equal(
      impute_test_obs_chain(
        impute_funs = current, conc = conc, time = time,
        volume = c(NA, NA, NA, NA), duration.conc = c(9, 3, 1, 1),
        include_half.life = c(TRUE, FALSE, TRUE, TRUE), exclude_half.life = c(TRUE, FALSE, FALSE, FALSE),
        lloq = c(9, 3, 1, 1), predose = TRUE, end = 2
      ),
      data.frame(
        conc = c(7, 40, 80), time = c(0, 1, 2), volume = rep(NA_real_, 3), duration.conc = c(3, 1, 1),
        include_half.life = c(FALSE, TRUE, TRUE), exclude_half.life = c(FALSE, FALSE, FALSE), lloq = c(3, 1, 1)
      ),
      ignore_attr = "row.names",
      info = current
    )
  }
})

test_that("start imputations with a missing start concentration and a predose sample too early to shift", {
  # The predose sample at -1 is beyond max_shift (0.05 * 2 = 0.1), so it is not
  # shifted:  each method gives what it gives without the missing row
  conc <- c(NA, 40, 80)
  time <- c(0, 1, 2)
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose",
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-1, time)
    ),
    impute_test_chain("PKNCA_impute_method_start_predose",
      conc = conc[-1], time = time[-1], start = 0, end = 2, conc.group = c(5, conc[-1]), time.group = c(-1, time[-1])
    ),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose",
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-1, time)
    ),
    data.frame(conc = c(40, 80), time = c(1, 2)),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose_conc0",
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-1, time)
    ),
    impute_test_chain("PKNCA_impute_method_start_predose_conc0",
      conc = conc[-1], time = time[-1], start = 0, end = 2, conc.group = c(5, conc[-1]), time.group = c(-1, time[-1])
    ),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_predose_conc0",
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-1, time)
    ),
    data.frame(conc = c(0, 40, 80), time = c(0, 1, 2)),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = conc, time = time, start = 0, end = 2),
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = conc[-1], time = time[-1], start = 0, end = 2),
    ignore_attr = "row.names"
  )
  # With the per-observation values, each is also the result without the row
  args <-
    list(
      conc = conc, time = time, volume = c(NA, NA, NA), duration.conc = c(9, 1, 1),
      include_half.life = c(TRUE, FALSE, TRUE), exclude_half.life = c(TRUE, FALSE, FALSE), lloq = c(9, 1, 1)
    )
  args_absent <- lapply(X = args, FUN = `[`, -1)
  methods <- c("PKNCA_impute_method_start_cmin", "PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_predose_conc0")
  for (current in methods) {
    expect_equal(
      do.call(impute_test_obs_chain, c(list(impute_funs = current, predose = TRUE, predose_time = -1, end = 2), args)),
      do.call(impute_test_obs_chain, c(list(impute_funs = current, predose = TRUE, predose_time = -1, end = 2), args_absent)),
      ignore_attr = "row.names",
      info = current
    )
  }
  expect_equal(
    do.call(
      impute_test_obs_chain,
      c(list(impute_funs = "PKNCA_impute_method_start_predose_conc0", predose = TRUE, predose_time = -1, end = 2), args)
    ),
    data.frame(
      conc = c(0, 40, 80), time = c(0, 1, 2), volume = c(0, NA, NA), duration.conc = c(NA, 1, 1),
      include_half.life = c(NA, FALSE, TRUE), exclude_half.life = c(NA, FALSE, FALSE), lloq = c(1, 1, 1)
    ),
    ignore_attr = "row.names"
  )
})

test_that("start_cmin with every concentration missing imputes nothing", {
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = c(NA, NA, NA), time = c(0, 1, 2), start = 0, end = 2),
    data.frame(conc = c(NA, NA), time = c(1, 2)),
    ignore_attr = "row.names"
  )
  expect_equal(
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = c(NA, NA, NA), time = c(0, 1, 2), start = 0, end = 2),
    impute_test_chain("PKNCA_impute_method_start_cmin", conc = c(NA, NA), time = c(1, 2), start = 0, end = 2),
    ignore_attr = "row.names"
  )
  # The rows left keep their own values
  expect_equal(
    impute_test_obs_chain(
      impute_funs = "PKNCA_impute_method_start_cmin", conc = c(NA, NA, NA), time = c(0, 1, 2),
      volume = c(NA, NA, NA), duration.conc = c(9, 1, 2), include_half.life = c(TRUE, FALSE, TRUE),
      exclude_half.life = c(TRUE, FALSE, FALSE), lloq = c(9, 1, 2), predose = FALSE, end = 2
    ),
    data.frame(
      conc = c(NA, NA), time = c(1, 2), volume = c(NA_real_, NA_real_), duration.conc = c(1, 2),
      include_half.life = c(FALSE, TRUE), exclude_half.life = c(FALSE, FALSE), lloq = c(1, 2)
    ),
    ignore_attr = "row.names"
  )
})

test_that("start imputations with zero rows", {
  # Nothing to impute from:  start_cmin and start_predose add nothing, and
  # start_predose_conc0 (like start_conc0) adds 0 at the start
  empty <- data.frame(conc = numeric(0), time = numeric(0))
  expect_equal(PKNCA_impute_method_start_cmin(conc = numeric(0), time = numeric(0), start = 0, end = 2), empty)
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = numeric(0), time = numeric(0), start = 0, end = 2, conc.group = numeric(0), time.group = numeric(0)
    ),
    empty
  )
  expect_equal(
    PKNCA_impute_method_start_predose_conc0(
      conc = numeric(0), time = numeric(0), start = 0, end = 2, conc.group = numeric(0), time.group = numeric(0)
    ),
    data.frame(time = 0, conc = 0)
  )
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = numeric(0), time = numeric(0), start = 0),
    data.frame(time = 0, conc = 0)
  )
  # The added start observation takes the fill values
  expect_equal(
    impute_test_obs_chain(
      impute_funs = "PKNCA_impute_method_start_predose_conc0", conc = numeric(0), time = numeric(0),
      volume = numeric(0), duration.conc = numeric(0), include_half.life = logical(0),
      exclude_half.life = logical(0), lloq = numeric(0), predose = FALSE, end = 2
    ),
    data.frame(
      conc = 0, time = 0, volume = 0, duration.conc = NA_real_,
      include_half.life = NA, exclude_half.life = NA, lloq = NA_real_
    ),
    ignore_attr = "row.names"
  )
})

test_that("the registered methods that drop a missing start give the result without that row", {
  methods <- pknca_impute_methods()
  # The four start methods declare it in their registration
  expect_equal(
    methods$method[methods$drop_missing_start],
    c("start_cmin", "start_conc0", "start_predose", "start_predose_conc0")
  )
  # Every method that declares it gives, with its per-observation values, the
  # result for the data without the row, with and without a predose sample;
  # its documentation says so
  args <-
    list(
      conc = c(NA, 40, 80), time = c(0, 1, 2), volume = c(NA, NA, NA), duration.conc = c(9, 1, 1),
      include_half.life = c(TRUE, FALSE, TRUE), exclude_half.life = c(TRUE, FALSE, FALSE), lloq = c(9, 1, 1)
    )
  args_absent <- lapply(X = args, FUN = `[`, -1)
  for (current in methods$fun[methods$drop_missing_start]) {
    for (predose in c(TRUE, FALSE)) {
      expect_equal(
        do.call(impute_test_obs_chain, c(list(impute_funs = current, predose = predose, end = 2), args)),
        do.call(impute_test_obs_chain, c(list(impute_funs = current, predose = predose, end = 2), args_absent)),
        ignore_attr = "row.names",
        info = paste(current, predose)
      )
    }
    expect_true(
      grepl("it is dropped, with its other per-observation values", pknca_rd_impute_method(current), fixed = TRUE),
      info = current
    )
  }
  # A method that does not declare it gets no such sentence
  expect_false(grepl("it is dropped", pknca_rd_impute_method("PKNCA_impute_method_end_conc_drop"), fixed = TRUE))
  expect_false(impute_method_drops_missing_start("PKNCA_impute_method_not_registered"))
  expect_error(
    pknca_register_impute_method(fun = "PKNCA_impute_method_x", description = "x", drop_missing_start = NA),
    regexp = "drop_missing_start"
  )
})

test_that("a start method called directly leaves a missing start concentration to its caller", {
  # Dropping a missing start row is pk.nca()'s work (impute_conc_time()), with
  # conc.na "drop"; a direct call sees a row at the start, as it is given
  conc <- c(NA, 40, 80)
  time <- c(0, 1, 2)
  expect_equal(
    PKNCA_impute_method_start_cmin(conc = conc, time = time, start = 0, end = 2),
    data.frame(conc = conc, time = time)
  )
  expect_equal(
    PKNCA_impute_method_start_predose(
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-0.05, time)
    ),
    data.frame(conc = conc, time = time)
  )
  expect_equal(
    PKNCA_impute_method_start_predose_conc0(
      conc = conc, time = time, start = 0, end = 2, conc.group = c(5, conc), time.group = c(-0.05, time)
    ),
    data.frame(conc = conc, time = time)
  )
  # start_conc0 sets the start concentration to 0 in place
  expect_equal(
    PKNCA_impute_method_start_conc0(conc = conc, time = time, start = 0),
    data.frame(conc = c(0, 40, 80), time = time)
  )
  # In a chain with a numeric conc.na, the methods see the row as well
  for (current in c("PKNCA_impute_method_start_cmin", "PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_predose_conc0")) {
    expect_equal(
      impute_test_chain(current, conc = conc, time = time, end = 2, conc.group = c(5, conc), time.group = c(-0.05, time), drop_missing_start = FALSE),
      data.frame(conc = conc, time = time),
      info = current
    )
  }
})

# Every result of pk.nca() for one single-dose profile with the imputation
# `impute` and the conc.na option `conc_na`, as a named list of the values and
# of the exclusions
impute_test_nca_all <- function(d_conc, impute, conc_na) {
  params <- c("auclast", "aumclast", "cmax", "tmax", "cstart", "c0", "aucabove.predose.all", "cl.last", "count.conc")
  intervals <- data.frame(start = 0, end = Inf)
  intervals[params] <- TRUE
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(data.frame(id = 1, time = 0, dose = 100), dose ~ time | id),
      intervals = intervals, impute = impute, options = list(conc.na = conc_na)
    )
  res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  list(value = stats::setNames(res$PPORRES, res$PPTESTCD), exclude = stats::setNames(res$exclude, res$PPTESTCD))
}

test_that("a numeric conc.na is the value of a missing start concentration, so the start methods see the row", {
  d_conc <- data.frame(id = 1, time = c(0, 0.25, 0.5, 1, 2, 4, 8, 12), conc = c(NA, 40, 80, 130, 200, 240, 150, 60))
  d_predose <- rbind(data.frame(id = 1, time = -0.5, conc = 5), d_conc)
  chains <-
    c(
      NA_character_, "start_conc0", "start_cmin", "start_predose", "start_predose_conc0",
      "start_predose,start_conc0", "start_predose,start_cmin"
    )
  # At conc.na = 0 the start methods see the row, so nothing is shifted or
  # added, and the AUCs start from the 0 that conc.na gives it
  for (current in chains) {
    for (with_predose in c(FALSE, TRUE)) {
      info <- paste(current, with_predose)
      res <- impute_test_nca_all(if (with_predose) d_predose else d_conc, impute = current, conc_na = 0)
      expect_equal(unname(res$value["auclast"]), 1836.33993274182, info = info)
      expect_equal(unname(res$value["aumclast"]), 9961.67899437913, info = info)
      expect_equal(unname(res$value["cl.last"]), 0.0544561484597739, info = info)
      expect_equal(unname(res$value["c0"]), 40, info = info)
      if (current %in% c("start_conc0", "start_predose,start_conc0")) {
        # start_conc0 sets the missing start concentration to 0
        expect_equal(unname(res$value[c("count.conc", "cstart", "aucabove.predose.all")]), c(8, 0, 1836.33993274182), info = info)
      } else {
        expect_equal(unname(res$value[c("count.conc", "cstart", "aucabove.predose.all")]), c(7, NA, NA), info = info)
        # The predose concentration it is above is cstart, which is missing;
        # its reason comes first, as for any result calculated from it
        expect_equal(
          unname(res$exclude["aucabove.predose.all"]),
          "No non-missing concentration at the start of the interval; Missing concentration to be above",
          info = info
        )
      }
    }
  }
  # At conc.na "drop", the missing row is no row (start_predose without a
  # predose sample has nothing to add, so the AUC is not calculable)
  expect_equal(unname(impute_test_nca_all(d_conc, "start_cmin", "drop")$value["auclast"]), 1836.33993274182 + 0.25 * 40 / 2)
  expect_equal(unname(impute_test_nca_all(d_conc, "start_predose", "drop")$value["auclast"]), NA_real_)
  expect_equal(unname(impute_test_nca_all(d_predose, "start_predose", "drop")$value["auclast"]), 1836.96493274182, tolerance = 1e-9)
})

test_that("a user's imputation method and end_conc_drop receive a missing start row unchanged", {
  local_global_fun("PKNCA_impute_method_test_user_record", impute_test_user_record)
  conc <- c(NA, 40, 80)
  time <- c(0, 1, 2)
  # Alone
  expect_equal(
    impute_test_chain("PKNCA_impute_method_test_user_record", conc = conc, time = time, end = 2),
    data.frame(conc = conc, time = time)
  )
  expect_equal(impute_test_user_seen$conc, conc)
  # First in a chain before a PKNCA start method, which then treats the row as
  # absent
  impute_test_user_seen$conc <- NULL
  expect_equal(
    impute_test_chain(
      c("PKNCA_impute_method_test_user_record", "PKNCA_impute_method_start_cmin"),
      conc = conc, time = time, end = 2
    ),
    data.frame(conc = c(40, 40, 80), time = time),
    ignore_attr = "row.names"
  )
  expect_equal(impute_test_user_seen$conc, conc)
  # Through pk.nca()
  impute_test_user_seen$conc <- NULL
  d_conc <- data.frame(id = 1, time = c(0, 0.25, 0.5, 1, 2, 4, 8, 12), conc = c(NA, 40, 80, 130, 200, 240, 150, 60))
  impute_test_nca_all(d_conc, impute = "test_user_record", conc_na = "drop")
  expect_equal(impute_test_user_seen$conc, d_conc$conc)
  # end_conc_drop keeps the missing start row
  expect_equal(
    impute_test_chain("PKNCA_impute_method_end_conc_drop", conc = conc, time = time, end = 2),
    data.frame(conc = c(NA, 40), time = c(0, 1)),
    ignore_attr = "row.names"
  )
  # and its results are those for the data without the row
  with_row <- impute_test_nca_all(d_conc, impute = "end_conc_drop", conc_na = "drop")
  without_row <- impute_test_nca_all(d_conc[-1, ], impute = "end_conc_drop", conc_na = "drop")
  expect_equal(with_row, without_row)
})

test_that("impute_split_column() names the imputation column only when methods split an interval", {
  ints <- data.frame(start = 0, end = c(Inf, Inf, 24), impute = c("start_conc0", NA, NA))
  expect_equal(impute_split_column(ints, impute = NA_character_), "impute")
  expect_equal(impute_split_column(ints[2:3, ], impute = NA_character_), character(0))
  # The same methods written differently do not split the interval
  ints_same <- data.frame(start = 0, end = Inf, imp = c("start_conc0,start_predose", "start_conc0 start_predose"))
  expect_equal(impute_split_column(ints_same, impute = "imp"), character(0))
  ints_na <- data.frame(start = 0, end = Inf, imp = c(NA, ""))
  expect_equal(impute_split_column(ints_na, impute = "imp"), character(0))
  # A named imputation column, and groups that keep intervals apart
  ints_grp <- data.frame(treatment = c("a", "b"), start = 0, end = Inf, imp = c("start_conc0", NA))
  expect_equal(impute_split_column(ints_grp, impute = "imp"), character(0))
  ints_grp$treatment <- "a"
  expect_equal(impute_split_column(ints_grp, impute = "imp"), "imp")
  # No imputation column, or a single row
  expect_equal(impute_split_column(data.frame(start = 0, end = Inf), impute = "start_conc0"), character(0))
  expect_equal(impute_split_column(ints[1, ], impute = NA_character_), character(0))
  expect_equal(impute_split_column(ints, impute = NULL), "impute")
  # Fallback method string: splits when resolved methods differ, not when equal
  ints_fb <- data.frame(start = 0, end = c(24, 24), impute = c("start_conc0", NA))
  expect_equal(impute_split_column(ints_fb, impute = "start_predose"), "impute")
  expect_equal(impute_split_column(ints_fb, impute = "start_conc0"), character(0))
})

test_that("get_impute_method resolves column then argument per row with NA/'' fallback", {
  # Column value wins over argument
  expect_identical(
    get_impute_method(
      data.frame(start = 0, end = 24, impute = "start_conc0"),
      impute = "start_predose"
    ),
    "start_conc0"
  )
  # Column NA falls back to argument
  expect_identical(
    get_impute_method(
      data.frame(start = 0, end = 24, impute = NA_character_),
      impute = "start_predose"
    ),
    "start_predose"
  )
  expect_identical(
    get_impute_method(
      data.frame(start = 0, end = 24, impute = NA),
      impute = "start_predose"
    ),
    "start_predose"
  )
  # Column "" falls back to argument
  expect_identical(
    get_impute_method(
      data.frame(start = 0, end = 24, impute = ""),
      impute = "start_predose"
    ),
    "start_predose"
  )
  # Argument NA or "" with column present uses the column (empty rows -> NA)
  ivals_mixed <-
    data.frame(
      start = c(0, 24, 48),
      end = c(24, 48, 72),
      impute = c("start_conc0", NA, "")
    )
  expect_identical(
    get_impute_method(ivals_mixed, impute = NA),
    c("start_conc0", NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(ivals_mixed, impute = ""),
    c("start_conc0", NA_character_, NA_character_)
  )
  # Both NA / "" gives NA_character_ per row
  expect_identical(
    get_impute_method(
      data.frame(start = c(0, 24), end = c(24, 48), impute = c(NA_character_, "")),
      impute = NA
    ),
    c(NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(
      data.frame(start = c(0, 24), end = c(24, 48), impute = c(NA_character_, "")),
      impute = ""
    ),
    c(NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(
      data.frame(start = c(0, 24), end = c(24, 48)),
      impute = NA
    ),
    c(NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(
      data.frame(start = c(0, 24), end = c(24, 48)),
      impute = ""
    ),
    c(NA_character_, NA_character_)
  )
  # Mixed rows (some set, some NA, some "") with a method argument
  expect_identical(
    get_impute_method(ivals_mixed, impute = "start_predose"),
    c("start_conc0", "start_predose", "start_predose")
  )
  # Naming a column selects that column with no fallback method string
  ivals_named <-
    data.frame(
      start = c(0, 24, 48),
      end = c(24, 48, 72),
      impute = c("a", "b", "c"),
      my_col = c("start_cmin", NA, "")
    )
  expect_identical(
    get_impute_method(ivals_named, impute = "my_col"),
    c("start_cmin", NA_character_, NA_character_)
  )
  expect_identical(
    get_impute_method(ivals_mixed, impute = "impute"),
    c("start_conc0", NA_character_, NA_character_)
  )
})

test_that("pk.nca applies per-row fallback from intervals column to PKNCAdata impute argument", {
  # Three dosing windows, each with a predose sample 0.1 h before the dose
  # (within 5% of 4 h = 0.2 h) and no sample at the dose time:
  #   start_conc0   -> (0, 0), (1, 10), (4, 4) -> linear AUC = 5 + 21 = 26
  #   start_predose -> (0, 4), (1, 10), (4, 4) -> linear AUC = 7 + 21 = 28
  d_conc <- data.frame(
    subject = 1,
    time = c(-0.1, 1, 4, 23.9, 25, 28, 47.9, 49, 52),
    conc = c(4, 10, 4, 4, 10, 4, 4, 10, 4)
  )
  d_dose <- data.frame(subject = 1, time = c(0, 24, 48), dose = c(100, 100, 100))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  d_intervals <- data.frame(
    start = c(0, 24, 48),
    end = c(4, 28, 52),
    aucint.last = TRUE,
    impute = c("start_conc0", NA, "")
  )
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = d_intervals,
    impute = "start_predose",
    options = list(auc.method = "linear")
  )
  res <- as.data.frame(pk.nca(o_data))
  auc_rows <- res[res$PPTESTCD == "aucint.last", ]
  auc_rows <- auc_rows[order(auc_rows$start), ]
  expect_equal(auc_rows$PPORRES, c(26, 28, 28))
})

test_that("PKNCAdata generated intervals follow Q4 imputation rules", {
  # Repeated-dose profile with predose sample at -0.5 h (conc = 4) and no
  # sample at t = 0:
  #   start_conc0         -> linear AUC 0-24 = 5 + 27 + 28 + 20 + 36 = 116
  #   start_predose_conc0 -> linear AUC 0-24 = 7 + 27 + 28 + 20 + 36 = 118
  d_conc <- data.frame(
    subject = 1,
    time = c(-0.5, 1, 4, 8, 12, 24),
    conc = c(4, 10, 8, 6, 4, 2)
  )
  d_dose_single <- data.frame(subject = 1, time = 0, dose = 100)
  d_dose_two <- data.frame(subject = 1, time = c(0, 24), dose = c(100, 100))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose_single <- PKNCAdose(d_dose_single, dose ~ time | subject)
  o_dose_two <- PKNCAdose(d_dose_two, dose ~ time | subject)

  # Single dose with impute = NA or "" gets builder default "start_predose_conc0"
  for (arg in list(NA, NA_character_, "", NULL)) {
    d_single <- PKNCAdata(
      o_conc, o_dose_single,
      impute = arg,
      options = list(auc.method = "linear")
    )
    expect_identical(d_single$impute, NA_character_)
    expect_identical(d_single$intervals$impute, "start_predose_conc0")
    expect_identical(
      get_impute_method(d_single$intervals, d_single$impute),
      "start_predose_conc0"
    )
    res_single <- as.data.frame(pk.nca(d_single))
    expect_equal(
      res_single$PPORRES[res_single$PPTESTCD == "auclast"],
      118
    )
  }

  # Method string leaves generated intervals without a column default so the
  # argument applies to every generated interval
  d_two_conc0 <- PKNCAdata(
    o_conc, o_dose_two,
    impute = "start_conc0",
    options = list(auc.method = "linear")
  )
  expect_identical(d_two_conc0$impute, "start_conc0")
  expect_false("impute" %in% names(d_two_conc0$intervals))
  expect_identical(
    get_impute_method(d_two_conc0$intervals, d_two_conc0$impute),
    "start_conc0"
  )
  res_two_conc0 <- as.data.frame(pk.nca(d_two_conc0))
  expect_equal(
    res_two_conc0$PPORRES[res_two_conc0$PPTESTCD == "aucint.inf.obs"],
    116
  )

  # Same two-dose data with impute = NA uses the builder default
  # "start_predose_conc0" -> 118
  d_two_na <- PKNCAdata(
    o_conc, o_dose_two,
    impute = NA,
    options = list(auc.method = "linear")
  )
  expect_identical(d_two_na$intervals$impute, "start_predose_conc0")
  res_two_na <- as.data.frame(pk.nca(d_two_na))
  expect_equal(
    res_two_na$PPORRES[res_two_na$PPTESTCD == "aucint.inf.obs"],
    118
  )

  # User-supplied intervals column beats a method-string argument
  d_user <- PKNCAdata(
    o_conc, o_dose_two,
    intervals = data.frame(
      start = 0, end = 24, aucint.inf.obs = TRUE, impute = "start_predose"
    ),
    impute = "start_conc0",
    options = list(auc.method = "linear")
  )
  res_user <- as.data.frame(pk.nca(d_user))
  expect_equal(
    res_user$PPORRES[res_user$PPTESTCD == "aucint.inf.obs"],
    118
  )
})

test_that("pknca_interval_table and choose.auc.intervals treat empty-string impute like NA", {
  expect_false(
    "impute" %in% names(pknca_interval_table(0, 24, dosing = "single", impute = ""))
  )
  expect_false(
    "impute" %in% names(choose.auc.intervals(c(0, 1, 2, 4), 0, impute = NA))
  )
  expect_false(
    "impute" %in% names(choose.auc.intervals(c(0, 1, 2, 4), 0, impute = ""))
  )
  expect_identical(
    choose.auc.intervals(c(0, 1, 2, 4), 0, impute = NULL)$impute,
    "start_predose_conc0"
  )
})

test_that("interval_keep_cols() resolves keep_interval_cols through PKNCA.choose.option()", {
  local_pknca_options(.default = TRUE)

  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  iv_plain <- data.frame(start = 0, end = 2, cmax = TRUE)
  iv_visit <- data.frame(start = 0, end = 2, cmax = TRUE, visit = "Day1")
  iv_split <- data.frame(
    start = c(0, 0),
    end = c(2, 2),
    cmax = c(TRUE, TRUE),
    visit = c("Day1", "Day1"),
    impute = c("start_conc0", NA_character_)
  )

  # Default global NULL and no imputation split gives NULL
  expect_null(interval_keep_cols(PKNCAdata(o_conc, intervals = iv_plain)))

  # Global keep_interval_cols is picked up when data$options does not set it
  PKNCA.options(keep_interval_cols = "visit")
  o_data_global <- PKNCAdata(o_conc, intervals = iv_visit)
  expect_identical(interval_keep_cols(o_data_global), "visit")

  # Global keep_interval_cols combines with an imputation split column
  o_data_split <- PKNCAdata(o_conc, intervals = iv_split)
  expect_identical(interval_keep_cols(o_data_split), c("visit", "impute"))

  # Per-data keep_interval_cols overrides the global setting (including NULL)
  iv_arm <- data.frame(start = 0, end = 2, cmax = TRUE, arm = "A")
  o_data_arm <- PKNCAdata(
    o_conc,
    intervals = iv_arm,
    options = list(keep_interval_cols = "arm")
  )
  expect_identical(interval_keep_cols(o_data_arm), "arm")
  o_data_null <- PKNCAdata(
    o_conc,
    intervals = iv_plain,
    options = list(keep_interval_cols = NULL)
  )
  expect_null(interval_keep_cols(o_data_null))
})

test_that("impute_method_split() splits specifications and honors empty_na", {
  mixed <- c("", NA_character_, "m0", "m0,m1", " m0 , m1 ", " , ")
  expect_identical(
    impute_method_split(mixed),
    list(
      NA_character_,
      NA_character_,
      "m0",
      c("m0", "m1"),
      c("m0", "m1"),
      NA_character_
    )
  )
  expect_identical(
    impute_method_split(mixed, empty_na = FALSE),
    list(
      character(0),
      character(0),
      "m0",
      c("m0", "m1"),
      c("m0", "m1"),
      character(0)
    )
  )
  # Logical NA inputs
  expect_identical(impute_method_split(NA), list(NA_character_))
  expect_identical(impute_method_split(NA, empty_na = FALSE), list(character(0)))
  expect_identical(
    impute_method_split(c(NA, NA)),
    list(NA_character_, NA_character_)
  )
  expect_identical(
    impute_method_split(c(NA, NA), empty_na = FALSE),
    list(character(0), character(0))
  )
  # Leading/trailing separators and space-separated methods
  expect_identical(
    impute_method_split(c(" m0", "m0,", ", m0 ,", "m0 m1"), empty_na = FALSE),
    list("m0", "m0", "m0", c("m0", "m1"))
  )
  # Empty input
  expect_identical(impute_method_split(character(0)), list())
  expect_identical(impute_method_split(character(0), empty_na = FALSE), list())
  # Invalid inputs
  expect_error(
    impute_method_split(1),
    regexp = "non-character argument"
  )
  expect_error(
    impute_method_split(1, empty_na = FALSE),
    regexp = "non-character argument"
  )
  expect_error(
    impute_method_split("m0", empty_na = NA),
    regexp = "empty_na"
  )
})

test_that("is_impute_empty treats NULL, NA, and empty string as empty", {
  expect_true(PKNCA:::is_impute_empty(NULL))
  expect_identical(
    PKNCA:::is_impute_empty(c(NA_character_, "", "start_conc0")),
    c(TRUE, TRUE, FALSE)
  )
})

impute_test_start_const <- function(conc, time, start = 0, ..., options = list()) {
  ret <- data.frame(conc = conc, time = time)
  if (!any(ret$time %in% start)) {
    ret <- rbind(data.frame(conc = 5, time = start), ret)
  }
  ret
}

test_that("PKNCAdata() validates imputation method names via assert_impute_method()", {
  d_conc <- data.frame(
    subject = rep(1:2, each = 5L),
    time = rep(c(1, 2, 4, 8, 12), 2L),
    conc = rep(c(10, 8, 5, 3, 1), 2L)
  )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  iv_plain <- data.frame(start = 0, end = 12, auclast = TRUE)

  # Misspelled method string in impute argument (manual and auto intervals)
  err_arg <- expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv_plain, impute = "start_cnoc0"),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_match(
    conditionMessage(err_arg),
    "PKNCA_impute_method_start_cnoc0",
    fixed = TRUE
  )
  expect_error(
    PKNCAdata(o_conc, o_dose, impute = "start_cnoc0"),
    regexp = "PKNCA_impute_method_start_cnoc0",
    class = "pknca_error_impute_funs_not_found"
  )

  # Comma- and space-separated method lists: valid succeeds, one typo fails
  expect_s3_class(
    PKNCAdata(
      o_conc, o_dose,
      intervals = iv_plain,
      impute = "start_predose,start_conc0"
    ),
    "PKNCAdata"
  )
  expect_s3_class(
    PKNCAdata(
      o_conc, o_dose,
      intervals = iv_plain,
      impute = "start_predose start_conc0"
    ),
    "PKNCAdata"
  )
  expect_error(
    PKNCAdata(
      o_conc, o_dose,
      intervals = iv_plain,
      impute = "start_predose,start_cnoc0"
    ),
    regexp = "PKNCA_impute_method_start_cnoc0",
    class = "pknca_error_impute_funs_not_found"
  )
  expect_error(
    PKNCAdata(
      o_conc, o_dose,
      intervals = iv_plain,
      impute = "start_predose start_cnoc0"
    ),
    regexp = "PKNCA_impute_method_start_cnoc0",
    class = "pknca_error_impute_funs_not_found"
  )

  # NA, NA_character_, "", NULL pass with no column or a valid impute column
  for (empty_imp in list(NA, NA_character_, "", NULL)) {
    expect_s3_class(
      PKNCAdata(o_conc, o_dose, intervals = iv_plain, impute = empty_imp),
      "PKNCAdata"
    )
    expect_s3_class(
      PKNCAdata(
        o_conc, o_dose,
        intervals = cbind(iv_plain, impute = "start_conc0"),
        impute = empty_imp
      ),
      "PKNCAdata"
    )
    # Misspelled method in the "impute" column fails even when impute is empty
    expect_error(
      PKNCAdata(
        o_conc, o_dose,
        intervals = cbind(iv_plain, impute = "start_cnoc0"),
        impute = empty_imp
      ),
      regexp = "PKNCA_impute_method_start_cnoc0",
      class = "pknca_error_impute_funs_not_found"
    )
  }

  # Named custom column: valid (with NA/""/comma list) passes; misspelled fails
  iv_col_ok <- data.frame(
    start = c(0, 12, 24),
    end = c(12, 24, 36),
    auclast = TRUE,
    my_imp = c("start_predose,start_conc0", NA, "")
  )
  expect_s3_class(
    PKNCAdata(o_conc, o_dose, intervals = iv_col_ok, impute = "my_imp"),
    "PKNCAdata"
  )
  iv_col_bad <- data.frame(
    start = c(0, 12),
    end = c(12, 24),
    auclast = TRUE,
    my_imp = c("start_conc0", "start_predose,start_cnoc0")
  )
  expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv_col_bad, impute = "my_imp"),
    regexp = "PKNCA_impute_method_start_cnoc0",
    class = "pknca_error_impute_funs_not_found"
  )

  # Misspelled fallback argument fails even when every row sets its own method
  expect_error(
    PKNCAdata(
      o_conc, o_dose,
      intervals = cbind(iv_plain, impute = "start_conc0"),
      impute = "start_cnoc0"
    ),
    regexp = "PKNCA_impute_method_start_cnoc0",
    class = "pknca_error_impute_funs_not_found"
  )

  # Duplicate misspelled names across multiple rows are reported once
  iv_dup_bad <- data.frame(
    start = c(0, 12),
    end = c(12, 24),
    auclast = TRUE,
    impute = c("start_cnoc0", "start_cnoc0")
  )
  err_dup <- expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv_dup_bad),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_identical(
    conditionMessage(err_dup),
    paste0(
      "The following imputation functions were not found: ",
      "PKNCA_impute_method_start_cnoc0 (did you mean start_conc0?).  ",
      "The imputation setting must be an imputation method or a column ",
      "of the intervals, and any custom imputation method must be ",
      "defined before PKNCAdata() is called."
    )
  )

  # Multiple suggestions, mixed typo + unrelated, full prefix, and empty suffix
  err_prefix <- expect_error(
    PKNCA_impute_fun_list("start"),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_identical(
    conditionMessage(err_prefix),
    paste0(
      "The following imputation functions were not found: ",
      "PKNCA_impute_method_start (did you mean start_cmin or start_conc0 ",
      "or start_predose or start_predose_conc0?).  ",
      "The imputation setting must be an imputation method or a column ",
      "of the intervals, and any custom imputation method must be ",
      "defined before PKNCAdata() is called."
    )
  )
  err_mixed <- expect_error(
    PKNCA_impute_fun_list("start_cnoc0,user_not_yet_defined"),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_identical(
    conditionMessage(err_mixed),
    paste0(
      "The following imputation functions were not found: ",
      "PKNCA_impute_method_start_cnoc0 (did you mean start_conc0?), ",
      "PKNCA_impute_method_user_not_yet_defined.  ",
      "The imputation setting must be an imputation method or a column ",
      "of the intervals, and any custom imputation method must be ",
      "defined before PKNCAdata() is called."
    )
  )
  err_full <- expect_error(
    PKNCA_impute_fun_list("PKNCA_impute_method_end_conc"),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_identical(
    conditionMessage(err_full),
    paste0(
      "The following imputation functions were not found: ",
      "PKNCA_impute_method_end_conc (did you mean end_conc_drop?).  ",
      "The imputation setting must be an imputation method or a column ",
      "of the intervals, and any custom imputation method must be ",
      "defined before PKNCAdata() is called."
    )
  )
  err_bare_prefix <- expect_error(
    PKNCA_impute_fun_list("PKNCA_impute_method_"),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_identical(
    conditionMessage(err_bare_prefix),
    paste0(
      "The following imputation functions were not found: ",
      "PKNCA_impute_method_.  ",
      "The imputation setting must be an imputation method or a column ",
      "of the intervals, and any custom imputation method must be ",
      "defined before PKNCAdata() is called."
    )
  )

  # set_intervals() and assert_intervals() enforce the same check
  o_data_ok <- PKNCAdata(o_conc, o_dose, intervals = iv_plain)
  expect_error(
    set_intervals(o_data_ok, cbind(iv_plain, impute = "start_cnoc0")),
    regexp = "PKNCA_impute_method_start_cnoc0",
    class = "pknca_error_impute_funs_not_found"
  )
  expect_error(
    assert_intervals(cbind(iv_plain, impute = "start_cnoc0"), o_data_ok),
    regexp = "PKNCA_impute_method_start_cnoc0",
    class = "pknca_error_impute_funs_not_found"
  )
})

test_that("PKNCAdata() finds user imputation methods in globalenv and attached packages", {
  d_conc <- data.frame(subject = 1L, time = c(1, 2, 4), conc = c(10, 8, 4))
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  iv <- data.frame(start = 0, end = 4, auclast = TRUE)
  expected_auc <- as.numeric(
    pk.calc.auc.last(
      conc = c(5, 10, 8, 4),
      time = c(0, 1, 2, 4),
      options = list(auc.method = "linear")
    )
  )

  # Undefined method is refused at PKNCAdata() even if defined later, and the
  # error message says custom methods must be defined before PKNCAdata()
  err_late <- expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv, impute = "user_not_yet_defined"),
    class = "pknca_error_impute_funs_not_found"
  )
  expect_identical(
    conditionMessage(err_late),
    paste0(
      "The following imputation functions were not found: ",
      "PKNCA_impute_method_user_not_yet_defined.  ",
      "The imputation setting must be an imputation method or a column ",
      "of the intervals, and any custom imputation method must be ",
      "defined before PKNCAdata() is called."
    )
  )

  # Method in .GlobalEnv works in PKNCAdata() (argument and column) and pk.nca()
  local_global_fun("PKNCA_impute_method_user_global_test", impute_test_start_const)

  o_glob <- PKNCAdata(
    o_conc, o_dose,
    intervals = iv,
    impute = "user_global_test",
    options = list(auc.method = "linear")
  )
  res_glob <- as.data.frame(pk.nca(o_glob))
  expect_equal(res_glob$PPORRES, expected_auc)

  o_glob_col <- PKNCAdata(
    o_conc, o_dose,
    intervals = cbind(iv, impute = "user_global_test"),
    options = list(auc.method = "linear")
  )
  expect_equal(as.data.frame(pk.nca(o_glob_col))$PPORRES, expected_auc)

  # Method in an attached environment/package on the search path is found too
  pkg_env <- list(PKNCA_impute_method_user_pkg_test = impute_test_start_const)
  attach(pkg_env, name = "pknca_test_impute_pkg")
  withr::defer(detach("pknca_test_impute_pkg", character.only = TRUE))

  o_pkg <- PKNCAdata(
    o_conc, o_dose,
    intervals = iv,
    impute = "user_pkg_test",
    options = list(auc.method = "linear")
  )
  expect_equal(as.data.frame(pk.nca(o_pkg))$PPORRES, expected_auc)

  # Non-function in .GlobalEnv does not pass PKNCAdata()
  assign("PKNCA_impute_method_user_nonfun_test", 123, envir = globalenv())
  withr::defer(rm("PKNCA_impute_method_user_nonfun_test", envir = globalenv()))
  expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv, impute = "user_nonfun_test"),
    regexp = "PKNCA_impute_method_user_nonfun_test",
    class = "pknca_error_impute_funs_not_found"
  )
})
