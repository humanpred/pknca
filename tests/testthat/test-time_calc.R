test_that("Numeric time_calc() is successful with all scalar combinations of number and NA and numeric order.", {
  expect_equal(
    time_calc(time_event=0, time_obs=0),
    data.frame(
      event_number_before=1,
      event_number_after=1,
      time_after_event=0,
      time_before_event=0,
      time_after_first=0
    )
  )
  expect_equal(
    time_calc(time_event=1, time_obs=0),
    data.frame(
      event_number_before=NA_integer_,
      event_number_after=1,
      time_after_event=NA_real_,
      time_before_event=-1,
      time_after_first=-1
    )
  )
  expect_equal(
    time_calc(time_event=0, time_obs=1),
    data.frame(
      event_number_before=1,
      event_number_after=NA_integer_,
      time_after_event=1,
      time_before_event=NA_real_,
      time_after_first=1
    )
  )
  expect_equal(
    time_calc(time_event=NA_real_, time_obs=1),
    data.frame(
      event_number_before=NA_integer_,
      event_number_after=NA_integer_,
      time_after_event=NA_real_,
      time_before_event=NA_real_,
      time_after_first=NA_real_
    )
  )
  expect_equal(
    time_calc(time_event=0, time_obs=NA_real_),
    data.frame(
      event_number_before=NA_integer_,
      event_number_after=NA_integer_,
      time_after_event=NA_real_,
      time_before_event=NA_real_,
      time_after_first=NA_real_
    )
  )
  expect_equal(
    time_calc(time_event=NA_real_, time_obs=NA_real_),
    data.frame(
      event_number_before=NA_integer_,
      event_number_after=NA_integer_,
      time_after_event=NA_real_,
      time_before_event=NA_real_,
      time_after_first=NA_real_
    )
  )
  expect_error(
    time_calc(
      time_event=5,
      time_obs=as.difftime(5, units="hours")
    ),
    regexp="Both `time_event` and `time_obs` must be the same class (numeric).",
    fixed=TRUE
  )
  expect_warning(
    expect_equal(
      time_calc(time_event=numeric(0), time_obs=1),
      time_calc(time_event=NA_real_, time_obs=1)
    ),
    regexp="No events provided",
    fixed=TRUE
  )
})

test_that("Numeric time_calc() is successful with all vector combinations of number and NA and numeric order.", {
  expect_equal(
    time_calc(time_event=c(0, 10, 20), time_obs=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)),
    data.frame(
      event_number_before=c(NA_integer_, 1, 1, 1, 2, 2, 2, 3, 3),
      event_number_after=c(1, 1, 2, 2, 2, 3, 3, 3, NA_integer_),
      time_after_event=c(NA_real_, 0, 1, 9, 0, 1, 9, 0, 1),
      time_before_event=c(-1, 0, -9, -1, 0, -9, -1, 0, NA_real_),
      time_after_first=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)
    )
  )
  expect_equal(
    time_calc(time_event=c(0, 10, 10, 20), time_obs=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)),
    data.frame(
      event_number_before=c(NA_integer_, 1, 1, 1, 3, 3, 3, 4, 4),
      event_number_after=c(1, 1, 2, 2, 2, 4, 4, 4, NA_integer_),
      time_after_event=c(NA_real_, 0, 1, 9, 0, 1, 9, 0, 1),
      time_before_event=c(-1, 0, -9, -1, 0, -9, -1, 0, NA_real_),
      time_after_first=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)
    ),
    info = paste(
      "Duplicated events are counted as the last for event_number_before",
      "and the first for event_number_after."
    )
  )
  expect_equal(
    time_calc(time_event=c(0, 10, 10, 20, NA_real_), time_obs=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)),
    data.frame(
      event_number_before=c(NA_integer_, 1, 1, 1, 3, 3, 3, 4, 4),
      event_number_after=c(1, 1, 2, 2, 2, 4, 4, 4, NA_integer_),
      time_after_event=c(NA_real_, 0, 1, 9, 0, 1, 9, 0, 1),
      time_before_event=c(-1, 0, -9, -1, 0, -9, -1, 0, NA_real_),
      time_after_first=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)
    ),
    info="NA time_event is ignored."
  )
  expect_equal(
    time_calc(time_event=c(0, 10, NA_real_, 10, 20), time_obs=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)),
    data.frame(
      event_number_before=c(NA_integer_, 1, 1, 1, 4, 4, 4, 5, 5),
      event_number_after=c(1, 1, 2, 2, 2, 5, 5, 5, NA_integer_),
      time_after_event=c(NA_real_, 0, 1, 9, 0, 1, 9, 0, 1),
      time_before_event=c(-1, 0, -9, -1, 0, -9, -1, 0, NA_real_),
      time_after_first=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)
    ),
    info="NA time_event is counted correctly in the middle."
  )
  expect_error(
    time_calc(time_event=c(10, 0), time_obs=c(-1, 0, 1, 9, 10, 11, 19, 20, 21)),
    regexp="`time_event` must be sorted."
  )
})

test_that("POSIXt objects work", {
  expect_equal(
    time_calc(
      time_event=as.POSIXlt("2019-07-30 06:16"),
      time_obs=as.POSIXct("2019-07-30 06:00"),
      units="hours"
    ),
    data.frame(
      event_number_before=NA_integer_,
      event_number_after=1L,
      time_after_event=NA_real_,
      time_before_event=-16/60,
      time_after_first=-16/60
    ),
    info="Mixed POSIXlt and POSIXct inputs work"
  )
  expect_equal(
    time_calc(
      time_event=as.POSIXlt("2019-07-30 06:16"),
      time_obs=as.POSIXct("2019-07-30 06:00"),
      units="days"
    ),
    data.frame(
      event_number_before=NA_integer_,
      event_number_after=1L,
      time_after_event=NA_real_,
      time_before_event=-16/1440,
      time_after_first=-16/1440
    ),
    info="Units are respected"
  )
  expect_error(
    time_calc(
      time_event=as.POSIXlt("2019-07-30 06:16"),
      time_obs=5,
      units="hours"
    ),
    regexp="Both `time_event` and `time_obs` must be the same class (POSIXt).",
    fixed=TRUE
  )
  expect_error(
    time_calc(
      time_event=as.POSIXlt("2019-07-30 06:16"),
      time_obs=as.POSIXct("2019-07-30 06:00")
    ),
    regexp="`units` must be provided.",
    fixed=TRUE
  )
})

test_that("difftime", {
  expect_error(
    time_calc(
      time_event=as.difftime(5, units="hours"),
      time_obs=as.difftime(5, units="hours")
    ),
    regexp="`units` must be provided.",
    fixed=TRUE
  )
  expect_error(
    time_calc(
      time_event=as.difftime(5, units="hours"),
      time_obs=5,
      units="hours"
    ),
    regexp="Both `time_event` and `time_obs` must be the same class (difftime).",
    fixed=TRUE
  )
  expect_equal(
    time_calc(
      time_event=as.difftime(5, units="hours"),
      time_obs=as.difftime(5, units="hours"),
      units="hours"
    ),
    time_calc(
      time_event=5,
      time_obs=5
    )
  )
  expect_equal(
    time_calc(
      time_event=as.difftime(5, units="hours"),
      time_obs=as.difftime(5, units="hours"),
      units="days"
    ),
    time_calc(
      time_event=5/24,
      time_obs=5/24
    ),
    info="Units are not inherited from the difftime object."
    # because they could differ, and the default automatic selection may not
    # match the user's desire.
  )
})

test_that("time_calc() validates units and rejects 'auto'", {
  e <- as.POSIXct(c("2024-01-01 00:00", "2024-01-01 12:00"), tz = "UTC")
  o <- as.POSIXct(
    c("2024-01-01 00:30", "2024-01-01 13:00", "2024-01-03 00:00"),
    tz = "UTC"
  )
  expect_error(
    time_calc(e, o, units = "auto"),
    class = "pknca_error_time_calc_units"
  )
  expect_equal(
    time_calc(e, o, units = "mins"),
    data.frame(
      event_number_before = c(1L, 2L, 2L),
      event_number_after = c(2L, NA_integer_, NA_integer_),
      time_after_event = c(30, 60, 2160),
      time_before_event = c(-690, NA_real_, NA_real_),
      time_after_first = c(30, 780, 2880)
    )
  )
  expect_error(
    time_calc(e, o, units = "bogus"),
    class = "pknca_error_time_calc_units"
  )
  expect_error(
    time_calc(e, o, units = NULL),
    class = "pknca_error_time_calc_posixt_missing_units"
  )

  d_e <- as.difftime(c(0, 12), units = "hours")
  d_o <- as.difftime(c(0.5, 13), units = "hours")
  expect_error(
    time_calc(d_e, d_o, units = "auto"),
    class = "pknca_error_time_calc_units"
  )
  expect_error(
    time_calc(d_e, d_o, units = "bogus"),
    class = "pknca_error_time_calc_units"
  )
  expect_error(
    time_calc(d_e, d_o, units = NULL),
    class = "pknca_error_time_calc_difftime_missing_units"
  )

  expect_error(
    time_calc(c(0, 12), c(0.5, 13), units = "auto"),
    class = "pknca_error_time_calc_units"
  )
  expect_error(
    time_calc(c(0, 12), c(0.5, 13), units = "bogus"),
    class = "pknca_error_time_calc_units"
  )
  expected_num <- data.frame(
    event_number_before = c(1L, 2L),
    event_number_after = c(2L, NA_integer_),
    time_after_event = c(0.5, 1),
    time_before_event = c(-11.5, NA_real_),
    time_after_first = c(0.5, 13)
  )
  expect_identical(
    time_calc(c(0, 12), c(0.5, 13), units = "hours"),
    expected_num
  )
  expect_identical(
    time_calc(c(0, 12), c(0.5, 13), units = "hours"),
    time_calc(c(0, 12), c(0.5, 13))
  )

  bad_units <- list(
    "hr",
    "",
    NA_character_,
    character(0),
    c("secs", "mins"),
    1,
    factor("hours")
  )
  for (u in bad_units) {
    expect_error(
      time_calc(e, o, units = u),
      class = "pknca_error_time_calc_units"
    )
    expect_error(
      time_calc(d_e, d_o, units = u),
      class = "pknca_error_time_calc_units"
    )
    expect_error(
      time_calc(c(0, 12), c(0.5, 13), units = u),
      class = "pknca_error_time_calc_units"
    )
  }

  for (u in c("secs", "mins", "hours", "days", "weeks")) {
    expect_s3_class(time_calc(e, o, units = u), "data.frame")
    expect_s3_class(time_calc(d_e, d_o, units = u), "data.frame")
  }
})

test_that("time_calc() handles zero-length observations and NA/empty events", {
  empty_res <- data.frame(
    event_number_before = integer(0),
    event_number_after = integer(0),
    time_after_event = numeric(0),
    time_before_event = numeric(0),
    time_after_first = numeric(0)
  )
  na_row <- data.frame(
    event_number_before = NA_integer_,
    event_number_after = NA_integer_,
    time_after_event = NA_real_,
    time_before_event = NA_real_,
    time_after_first = NA_real_
  )

  expect_no_warning(
    expect_identical(time_calc(NA_real_, numeric(0)), empty_res)
  )
  expect_no_warning(
    expect_identical(time_calc(0, numeric(0)), empty_res)
  )
  expect_no_warning(
    expect_warning(
      expect_identical(time_calc(numeric(0), numeric(0)), empty_res),
      class = "pknca_warning_time_calc_no_events"
    )
  )

  obs_ct <- as.POSIXct("2024-01-01 00:00", tz = "UTC")
  empty_ct <- as.POSIXct(character(0), tz = "UTC")
  na_ct <- as.POSIXct(NA_real_, origin = "1970-01-01", tz = "UTC")
  empty_lt <- as.POSIXlt(character(0), tz = "UTC")
  na_lt <- as.POSIXlt(NA_real_, origin = "1970-01-01", tz = "UTC")

  expect_no_warning(
    expect_identical(
      time_calc(na_ct, obs_ct, units = "hours"),
      na_row
    )
  )
  expect_no_warning(
    expect_identical(
      time_calc(na_lt, obs_ct, units = "hours"),
      na_row
    )
  )
  expect_no_warning(
    expect_warning(
      expect_identical(
        time_calc(empty_ct, obs_ct, units = "hours"),
        na_row
      ),
      class = "pknca_warning_time_calc_no_events"
    )
  )
  expect_no_warning(
    expect_warning(
      expect_identical(
        time_calc(empty_lt, obs_ct, units = "hours"),
        na_row
      ),
      class = "pknca_warning_time_calc_no_events"
    )
  )
  expect_no_warning(
    expect_identical(
      time_calc(obs_ct, empty_ct, units = "hours"),
      empty_res
    )
  )
  expect_no_warning(
    expect_identical(
      time_calc(na_ct, empty_ct, units = "hours"),
      empty_res
    )
  )
  expect_no_warning(
    expect_warning(
      expect_identical(
        time_calc(empty_ct, empty_ct, units = "hours"),
        empty_res
      ),
      class = "pknca_warning_time_calc_no_events"
    )
  )

  empty_dt <- as.difftime(numeric(0), units = "hours")
  na_dt <- as.difftime(NA_real_, units = "hours")
  one_dt <- as.difftime(1, units = "hours")
  expect_no_warning(
    expect_identical(
      time_calc(na_dt, empty_dt, units = "hours"),
      empty_res
    )
  )
  expect_no_warning(
    expect_warning(
      expect_identical(
        time_calc(empty_dt, one_dt, units = "hours"),
        na_row
      ),
      class = "pknca_warning_time_calc_no_events"
    )
  )
  expect_no_warning(
    expect_warning(
      expect_identical(
        time_calc(empty_dt, empty_dt, units = "hours"),
        empty_res
      ),
      class = "pknca_warning_time_calc_no_events"
    )
  )
})

test_that("time_calc() tie case picks last before and first after", {
  expect_equal(
    time_calc(c(0, 10, 10, 20), 10),
    data.frame(
      event_number_before = 3L,
      event_number_after = 2L,
      time_after_event = 0,
      time_before_event = 0,
      time_after_first = 10
    )
  )
})
