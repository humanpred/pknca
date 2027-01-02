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
    "hrs",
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

  valid_units <- c(
    "secs", "sec", "s",
    "mins", "min", "minute", "minutes",
    "hours", "hour", "hr", "h",
    "days", "day",
    "weeks", "week", "wk"
  )
  for (u in valid_units) {
    expect_s3_class(time_calc(e, o, units = u), "data.frame")
    expect_s3_class(time_calc(d_e, d_o, units = u), "data.frame")
    expect_identical(
      time_calc(c(0, 12), c(0.5, 13), units = u),
      expected_num
    )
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

mock_require_namespace_no_units <- function(package, ...) {
  !identical(package, "units")
}

mock_has_package_no_units <- function(pkg) {
  !identical(pkg, "units") && requireNamespace(pkg, quietly = TRUE)
}

base_difftime_time_calc <- function(time_event, time_obs, units) {
  first_event <- min(time_event, na.rm = TRUE)
  time_calc(
    time_event = as.numeric(difftime(time_event, first_event, units = units)),
    time_obs = as.numeric(difftime(time_obs, first_event, units = units))
  )
}

secs_unit_time_calc <- function(time_event, time_obs, hours_per_unit) {
  first_event <- min(time_event, na.rm = TRUE)
  time_calc(
    time_event =
      as.numeric(difftime(time_event, first_event, units = "secs")) /
        (3600 * hours_per_unit),
    time_obs =
      as.numeric(difftime(time_obs, first_event, units = "secs")) /
        (3600 * hours_per_unit)
  )
}

difftime_units_seen <- new.env(parent = emptyenv())

record_difftime_to_unit <- function(x, unit) {
  difftime_units_seen$units <- c(difftime_units_seen$units, units(x))
  as.numeric(x)
}

test_that("time_calc() matches pre-change fixture across classes, time zones, units, ties, NA, and empty inputs", {
  e_num <- c(0, 10, 10, 20, NA_real_)
  o_num <- c(-1, 0, 10, 15, 25, NA_real_)
  expected_num <- data.frame(
    event_number_before = c(NA_integer_, 1L, 3L, 3L, 4L, NA_integer_),
    event_number_after = c(1L, 1L, 2L, 4L, NA_integer_, NA_integer_),
    time_after_event = c(NA_real_, 0, 0, 5, 5, NA_real_),
    time_before_event = c(-1, 0, 0, -5, NA_real_, NA_real_),
    time_after_first = c(-1, 0, 10, 15, 25, NA_real_)
  )
  na_two <- data.frame(
    event_number_before = c(NA_integer_, NA_integer_),
    event_number_after = c(NA_integer_, NA_integer_),
    time_after_event = c(NA_real_, NA_real_),
    time_before_event = c(NA_real_, NA_real_),
    time_after_first = c(NA_real_, NA_real_)
  )
  empty_res <- data.frame(
    event_number_before = integer(0),
    event_number_after = integer(0),
    time_after_event = numeric(0),
    time_before_event = numeric(0),
    time_after_first = numeric(0)
  )

  expect_identical(time_calc(e_num, o_num), expected_num)
  expect_identical(time_calc(NA_real_, c(0, 1)), na_two)
  expect_warning(
    expect_identical(time_calc(numeric(0), c(0, 1)), na_two),
    class = "pknca_warning_time_calc_no_events"
  )
  expect_identical(time_calc(c(0, 10), numeric(0)), empty_res)

  e_utc <- as.POSIXct(
    c(
      "2024-03-09 08:00:00",
      "2024-03-09 20:00:00",
      "2024-03-09 20:00:00",
      "2024-03-10 08:00:00",
      NA
    ),
    tz = "UTC"
  )
  o_utc <- as.POSIXct(
    c(
      "2024-03-09 07:30:00",
      "2024-03-09 08:00:00",
      "2024-03-09 20:00:00",
      "2024-03-10 09:00:00",
      NA
    ),
    tz = "UTC"
  )
  e_ny <- as.POSIXct(
    c(
      "2024-03-09 08:00:00",
      "2024-03-10 08:00:00",
      "2024-03-10 08:00:00"
    ),
    tz = "America/New_York"
  )
  o_ny <- as.POSIXct(
    c(
      "2024-03-09 07:00:00",
      "2024-03-09 08:00:00",
      "2024-03-10 08:00:00",
      "2024-03-10 12:00:00",
      NA
    ),
    tz = "America/New_York"
  )
  e_dt <- as.difftime(c(0, 168, 168, 336, NA_real_), units = "hours")
  o_dt <- as.difftime(c(-84, 0, 42, 168, 420, NA_real_), units = "hours")

  utc_fixture <- list(
    secs = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 3600, NA_real_),
      time_before_event = c(-1800, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-1800, 0, 43200, 90000, NA_real_)
    ),
    mins = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 60, NA_real_),
      time_before_event = c(-30, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-30, 0, 720, 1500, NA_real_)
    ),
    hours = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 1, NA_real_),
      time_before_event = c(-0.5, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-0.5, 0, 12, 25, NA_real_)
    ),
    days = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 25 / 24 - 1, NA_real_),
      time_before_event = c(-0.5 / 24, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-0.5 / 24, 0, 0.5, 25 / 24, NA_real_)
    ),
    weeks = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 90000 / 604800 - 86400 / 604800, NA_real_),
      time_before_event = c(-1800 / 604800, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-1800 / 604800, 0, 43200 / 604800, 90000 / 604800, NA_real_)
    )
  )

  ny_fixture <- list(
    secs = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 3L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 14400, NA_real_),
      time_before_event = c(-3600, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-3600, 0, 82800, 97200, NA_real_)
    ),
    mins = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 3L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 240, NA_real_),
      time_before_event = c(-60, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-60, 0, 1380, 1620, NA_real_)
    ),
    hours = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 3L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 4, NA_real_),
      time_before_event = c(-1, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-1, 0, 23, 27, NA_real_)
    ),
    days = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 3L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 97200 / 86400 - 82800 / 86400, NA_real_),
      time_before_event = c(-3600 / 86400, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-3600 / 86400, 0, 82800 / 86400, 97200 / 86400, NA_real_)
    ),
    weeks = data.frame(
      event_number_before = c(NA_integer_, 1L, 3L, 3L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0, 97200 / 604800 - 82800 / 604800, NA_real_),
      time_before_event = c(-3600 / 604800, 0, 0, NA_real_, NA_real_),
      time_after_first = c(-3600 / 604800, 0, 82800 / 604800, 97200 / 604800, NA_real_)
    )
  )

  mixed_fixture <- list(
    secs = data.frame(
      event_number_before = c(1L, 1L, 2L),
      event_number_after = c(2L, 2L, NA_integer_),
      time_after_event = c(14400, 18000, 57600),
      time_before_event = c(-28800, -25200, NA_real_),
      time_after_first = c(14400, 18000, 100800)
    ),
    mins = data.frame(
      event_number_before = c(1L, 1L, 2L),
      event_number_after = c(2L, 2L, NA_integer_),
      time_after_event = c(240, 300, 960),
      time_before_event = c(-480, -420, NA_real_),
      time_after_first = c(240, 300, 1680)
    ),
    hours = data.frame(
      event_number_before = c(1L, 1L, 2L),
      event_number_after = c(2L, 2L, NA_integer_),
      time_after_event = c(4, 5, 16),
      time_before_event = c(-8, -7, NA_real_),
      time_after_first = c(4, 5, 28)
    ),
    days = data.frame(
      event_number_before = c(1L, 1L, 2L),
      event_number_after = c(2L, 2L, NA_integer_),
      time_after_event = c(14400 / 86400, 18000 / 86400, 100800 / 86400 - 43200 / 86400),
      time_before_event = c(14400 / 86400 - 43200 / 86400, 18000 / 86400 - 43200 / 86400, NA_real_),
      time_after_first = c(14400 / 86400, 18000 / 86400, 100800 / 86400)
    ),
    weeks = data.frame(
      event_number_before = c(1L, 1L, 2L),
      event_number_after = c(2L, 2L, NA_integer_),
      time_after_event = c(14400 / 604800, 18000 / 604800, 100800 / 604800 - 43200 / 604800),
      time_before_event = c(14400 / 604800 - 43200 / 604800, 18000 / 604800 - 43200 / 604800, NA_real_),
      time_after_first = c(14400 / 604800, 18000 / 604800, 100800 / 604800)
    )
  )

  dt_fixture <- list(
    secs = data.frame(
      event_number_before = c(NA_integer_, 1L, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 151200, 0, 302400, NA_real_),
      time_before_event = c(-302400, 0, -453600, 0, NA_real_, NA_real_),
      time_after_first = c(-302400, 0, 151200, 604800, 1512000, NA_real_)
    ),
    mins = data.frame(
      event_number_before = c(NA_integer_, 1L, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 2520, 0, 5040, NA_real_),
      time_before_event = c(-5040, 0, -7560, 0, NA_real_, NA_real_),
      time_after_first = c(-5040, 0, 2520, 10080, 25200, NA_real_)
    ),
    hours = data.frame(
      event_number_before = c(NA_integer_, 1L, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 42, 0, 84, NA_real_),
      time_before_event = c(-84, 0, -126, 0, NA_real_, NA_real_),
      time_after_first = c(-84, 0, 42, 168, 420, NA_real_)
    ),
    days = data.frame(
      event_number_before = c(NA_integer_, 1L, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 1.75, 0, 3.5, NA_real_),
      time_before_event = c(-3.5, 0, -5.25, 0, NA_real_, NA_real_),
      time_after_first = c(-3.5, 0, 1.75, 7, 17.5, NA_real_)
    ),
    weeks = data.frame(
      event_number_before = c(NA_integer_, 1L, 1L, 3L, 4L, NA_integer_),
      event_number_after = c(1L, 1L, 2L, 2L, NA_integer_, NA_integer_),
      time_after_event = c(NA_real_, 0, 0.25, 0, 0.5, NA_real_),
      time_before_event = c(-0.5, 0, -0.75, 0, NA_real_, NA_real_),
      time_after_first = c(-0.5, 0, 0.25, 1, 2.5, NA_real_)
    )
  )

  spelling_groups <- list(
    secs = c("secs", "sec", "s"),
    mins = c("mins", "min", "minute", "minutes"),
    hours = c("hours", "hour", "hr", "h"),
    days = c("days", "day"),
    weeks = c("weeks", "week", "wk")
  )
  na_ct <- as.POSIXct(NA_real_, origin = "1970-01-01", tz = "UTC")
  empty_ct <- as.POSIXct(character(0), tz = "UTC")
  na_dt <- as.difftime(NA_real_, units = "hours")
  empty_dt <- as.difftime(numeric(0), units = "hours")

  for (u in names(spelling_groups)) {
    for (unit_val in spelling_groups[[u]]) {
      expect_identical(time_calc(e_utc, o_utc, units = unit_val), utc_fixture[[u]])
      expect_identical(time_calc(e_ny, o_ny, units = unit_val), ny_fixture[[u]])
      expect_identical(
        time_calc(e_utc[1:2], o_ny[1:3], units = unit_val),
        mixed_fixture[[u]]
      )
      expect_identical(time_calc(na_ct, o_utc[1:2], units = unit_val), na_two)
      expect_warning(
        expect_identical(time_calc(empty_ct, o_utc[1:2], units = unit_val), na_two),
        class = "pknca_warning_time_calc_no_events"
      )
      expect_identical(time_calc(e_utc[1:2], empty_ct, units = unit_val), empty_res)

      expect_identical(time_calc(e_dt, o_dt, units = unit_val), dt_fixture[[u]])
      expect_identical(time_calc(na_dt, o_dt[1:2], units = unit_val), na_two)
      expect_warning(
        expect_identical(time_calc(empty_dt, o_dt[1:2], units = unit_val), na_two),
        class = "pknca_warning_time_calc_no_events"
      )
      expect_identical(time_calc(e_dt[1:2], empty_dt, units = unit_val), empty_res)
    }
  }
})

test_that("time_calc() agrees with pknca_difftime_to_unit() from datetime.R", {
  e_utc <- as.POSIXct(
    c("2024-03-09 08:00:00", "2024-03-09 20:00:00"),
    tz = "UTC"
  )
  o_utc <- as.POSIXct(
    c("2024-03-09 07:44:00", "2024-03-09 09:00:00", "2024-03-10 09:00:00"),
    tz = "UTC"
  )
  e_ny <- as.POSIXct(
    c("2024-03-09 08:00:00", "2024-03-10 08:00:00"),
    tz = "America/New_York"
  )
  o_ny <- as.POSIXct(
    c("2024-03-09 07:00:00", "2024-03-10 12:30:00"),
    tz = "America/New_York"
  )
  d_e <- as.difftime(c(0, 5, 16), units = "hours")
  d_o <- as.difftime(c(-1, 5, 25), units = "hours")

  # Hours work without the Suggested units package
  for (u in c("hours", "hr")) {
    expect_identical(
      time_calc(e_utc, o_utc, units = u),
      time_calc(
        pknca_difftime_to_unit(difftime(e_utc, e_utc[1], units = "secs"), "hr"),
        pknca_difftime_to_unit(difftime(o_utc, e_utc[1], units = "secs"), "hr")
      )
    )
    expect_identical(
      time_calc(d_e, d_o, units = u),
      time_calc(
        pknca_difftime_to_unit(d_e, "hr"),
        pknca_difftime_to_unit(d_o, "hr")
      )
    )
  }

  skip_if_not_installed("units", minimum_version = "1.1-0")
  unit_pairs <- c(
    secs = "sec", mins = "min", hours = "hr", days = "day", weeks = "week"
  )
  for (u in names(unit_pairs)) {
    dt_u <- unit_pairs[[u]]
    for (unit_val in c(u, dt_u)) {
      expect_identical(
        time_calc(e_utc, o_utc, units = unit_val),
        time_calc(
          pknca_difftime_to_unit(difftime(e_utc, e_utc[1], units = "secs"), dt_u),
          pknca_difftime_to_unit(difftime(o_utc, e_utc[1], units = "secs"), dt_u)
        )
      )
      expect_identical(
        time_calc(e_ny, o_ny, units = unit_val),
        time_calc(
          pknca_difftime_to_unit(difftime(e_ny, e_ny[1], units = "secs"), dt_u),
          pknca_difftime_to_unit(difftime(o_ny, e_ny[1], units = "secs"), dt_u)
        )
      )
      expect_identical(
        time_calc(d_e, d_o, units = unit_val),
        time_calc(
          pknca_difftime_to_unit(d_e, dt_u),
          pknca_difftime_to_unit(d_o, dt_u)
        )
      )
    }
  }
})

test_that("time_calc() on POSIXct agrees with base difftime()", {
  e_utc <- as.POSIXct(
    c(
      "2024-03-09 08:00:00",
      "2024-03-09 20:17:00",
      "2024-03-10 08:00:00",
      NA
    ),
    tz = "UTC"
  )
  o_utc <- as.POSIXct(
    c(
      "2024-03-09 07:43:17",
      "2024-03-09 08:00:00",
      "2024-03-09 09:07:23",
      "2024-03-10 09:13:41",
      NA
    ),
    tz = "UTC"
  )
  e_ny <- as.POSIXct(
    c("2024-03-09 08:00:00", "2024-03-10 08:15:00"),
    tz = "America/New_York"
  )
  o_ny <- as.POSIXct(
    c("2024-03-09 07:05:13", "2024-03-10 12:37:49", NA),
    tz = "America/New_York"
  )

  # Hours divide seconds by 3600 * 1 directly, matching base difftime() bit for bit.
  ref_utc_hr <- base_difftime_time_calc(e_utc, o_utc, units = "hours")
  ref_ny_hr <- base_difftime_time_calc(e_ny, o_ny, units = "hours")
  for (u in c("hours", "hr")) {
    expect_identical(time_calc(e_utc, o_utc, units = u), ref_utc_hr)
    expect_identical(time_calc(e_ny, o_ny, units = u), ref_ny_hr)
  }

  # With the units package installed, pknca_difftime_to_unit() converts via
  # pknca_hours_factor(unit), which represents 1/60 or 1/3600 in binary
  # floating point before multiplying by 3600; dividing by that product can
  # differ by an ULP from base difftime()'s direct division by 60 or 1.
  subhour_pairs <- list(
    mins = c("mins", "min"),
    secs = c("secs", "sec")
  )
  for (base_u in names(subhour_pairs)) {
    ref_utc <- base_difftime_time_calc(e_utc, o_utc, units = base_u)
    ref_ny <- base_difftime_time_calc(e_ny, o_ny, units = base_u)
    for (u in subhour_pairs[[base_u]]) {
      expect_equal(
        time_calc(e_utc, o_utc, units = u),
        ref_utc,
        tolerance = 4 * .Machine$double.eps
      )
      expect_equal(
        time_calc(e_ny, o_ny, units = u),
        ref_ny,
        tolerance = 4 * .Machine$double.eps
      )
    }
  }
})

test_that("time_calc() with the units package matches single-division secs conversion", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  e_utc <- as.POSIXct(
    c(
      "2024-03-09 08:00:00",
      "2024-03-09 20:17:00",
      "2024-03-10 08:00:00",
      NA
    ),
    tz = "UTC"
  )
  o_utc <- as.POSIXct(
    c(
      "2024-03-09 07:43:17",
      "2024-03-09 08:00:57",
      "2024-03-09 08:00:59",
      "2024-03-09 09:07:23",
      "2024-03-10 09:13:41",
      NA
    ),
    tz = "UTC"
  )
  e_ny <- as.POSIXct(
    c("2024-03-09 08:00:00", "2024-03-10 08:15:00"),
    tz = "America/New_York"
  )
  o_ny <- as.POSIXct(
    c(
      "2024-03-09 07:05:13",
      "2024-03-09 08:00:57",
      "2024-03-10 12:37:49",
      NA
    ),
    tz = "America/New_York"
  )

  # Explicitly check "hr" against single division by 3600 * 1
  first_utc <- min(e_utc, na.rm = TRUE)
  first_ny <- min(e_ny, na.rm = TRUE)
  expect_identical(
    time_calc(e_utc, o_utc, units = "hr"),
    time_calc(
      time_event = as.numeric(difftime(e_utc, first_utc, units = "secs")) / (3600 * 1),
      time_obs = as.numeric(difftime(o_utc, first_utc, units = "secs")) / (3600 * 1)
    )
  )
  expect_identical(
    time_calc(e_ny, o_ny, units = "hr"),
    time_calc(
      time_event = as.numeric(difftime(e_ny, first_ny, units = "secs")) / (3600 * 1),
      time_obs = as.numeric(difftime(o_ny, first_ny, units = "secs")) / (3600 * 1)
    )
  )

  # Every accepted spelling matches single-division secs conversion
  spelling_groups <- list(
    secs = c("secs", "sec", "s"),
    mins = c("mins", "min", "minute", "minutes"),
    hours = c("hours", "hour", "hr", "h"),
    days = c("days", "day"),
    weeks = c("weeks", "week", "wk")
  )
  hours_per_unit <- c(
    secs = 1 / 3600,
    mins = 1 / 60,
    hours = 1,
    days = 24,
    weeks = 168
  )
  for (base_u in names(spelling_groups)) {
    hpu <- hours_per_unit[[base_u]]
    ref_utc <- secs_unit_time_calc(e_utc, o_utc, hours_per_unit = hpu)
    ref_ny <- secs_unit_time_calc(e_ny, o_ny, hours_per_unit = hpu)
    for (u in spelling_groups[[base_u]]) {
      expect_identical(time_calc(e_utc, o_utc, units = u), ref_utc)
      expect_identical(time_calc(e_ny, o_ny, units = u), ref_ny)
    }
  }

  # Degenerate POSIXct inputs (empty, NA, single point) with units installed
  empty_ct <- as.POSIXct(character(0), tz = "UTC")
  na_ct <- as.POSIXct(NA_real_, origin = "1970-01-01", tz = "UTC")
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
  single_row <- data.frame(
    event_number_before = 1L,
    event_number_after = 1L,
    time_after_event = 0,
    time_before_event = 0,
    time_after_first = 0
  )
  expect_identical(time_calc(e_utc, empty_ct, units = "hr"), empty_res)
  expect_identical(time_calc(na_ct, o_utc[1], units = "hr"), na_row)
  expect_identical(time_calc(e_utc[1], e_utc[1], units = "hr"), single_row)
  expect_warning(
    expect_identical(time_calc(empty_ct, o_utc[1], units = "hr"), na_row),
    class = "pknca_warning_time_calc_no_events"
  )

  # time_calc.POSIXt() passes difftime in "secs" when units is installed
  # (no round-trip conversion) and in the mapped unit when units is absent.
  local_mocked_bindings(
    pknca_difftime_to_unit = record_difftime_to_unit
  )
  for (base_u in names(spelling_groups)) {
    for (u in spelling_groups[[base_u]]) {
      difftime_units_seen$units <- character(0)
      time_calc(e_utc[1:2], o_utc[1:2], units = u)
      expect_identical(difftime_units_seen$units, c("secs", "secs"))
    }
  }
  local_mocked_bindings(
    pknca_has_package = mock_has_package_no_units
  )
  for (base_u in names(spelling_groups)) {
    for (u in spelling_groups[[base_u]]) {
      difftime_units_seen$units <- character(0)
      time_calc(e_utc[1:2], o_utc[1:2], units = u)
      expect_identical(difftime_units_seen$units, c(base_u, base_u))
    }
  }
  difftime_units_seen$units <- character(0)
})

test_that("time_calc() works without the units package for all accepted units", {
  e_utc <- as.POSIXct(
    c("2024-03-09 08:00:00", "2024-03-09 20:17:00"),
    tz = "UTC"
  )
  o_utc <- as.POSIXct(
    c("2024-03-09 07:43:17", "2024-03-09 20:17:00", "2024-03-10 09:13:41"),
    tz = "UTC"
  )
  d_e <- as.difftime(c(0, 12), units = "hours")
  d_o <- as.difftime(c(-1, 5, 25), units = "hours")
  spelling_groups <- list(
    secs = c("secs", "sec", "s"),
    mins = c("mins", "min", "minute", "minutes"),
    hours = c("hours", "hour", "hr", "h"),
    days = c("days", "day"),
    weeks = c("weeks", "week", "wk")
  )
  all_spellings <- unlist(spelling_groups, use.names = FALSE)

  with_units_posix <- list()
  with_units_dt <- list()
  for (u in all_spellings) {
    with_units_posix[[u]] <- time_calc(e_utc, o_utc, units = u)
    with_units_dt[[u]] <- time_calc(d_e, d_o, units = u)
  }

  local_mocked_bindings(
    pknca_has_package = mock_has_package_no_units
  )
  for (base_u in names(spelling_groups)) {
    ref_posix <- base_difftime_time_calc(e_utc, o_utc, units = base_u)
    ref_dt <- time_calc(
      time_event = as.numeric(d_e, units = base_u),
      time_obs = as.numeric(d_o, units = base_u)
    )
    for (u in spelling_groups[[base_u]]) {
      res_posix <- time_calc(e_utc, o_utc, units = u)
      res_dt <- time_calc(d_e, d_o, units = u)
      expect_identical(res_posix, ref_posix)
      expect_identical(res_dt, ref_dt)
      # "weeks" is not a power of two of seconds, so the units path can differ by ULPs.
      expect_equal(
        res_posix,
        with_units_posix[[u]],
        tolerance = 4 * .Machine$double.eps
      )
      expect_equal(
        res_dt,
        with_units_dt[[u]],
        tolerance = 4 * .Machine$double.eps
      )
    }
  }

  # Unknown spellings without the units package abort with a classed error
  # listing the accepted spellings.
  for (bad in c("bogus", "ms", "hrs", "auto")) {
    expect_error(
      time_calc(e_utc, o_utc, units = bad),
      class = "pknca_error_time_calc_units",
      regexp = "\"secs\".*\"minutes\".*\"wk\""
    )
    expect_error(
      time_calc(d_e, d_o, units = bad),
      class = "pknca_error_time_calc_units",
      regexp = "\"secs\".*\"minutes\".*\"wk\""
    )
  }

  # Degenerate inputs (empty, NA, single point) without the units package
  empty_ct <- as.POSIXct(character(0), tz = "UTC")
  na_ct <- as.POSIXct(NA_real_, origin = "1970-01-01", tz = "UTC")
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
  single_row <- data.frame(
    event_number_before = 1L,
    event_number_after = 1L,
    time_after_event = 0,
    time_before_event = 0,
    time_after_first = 0
  )
  expect_identical(time_calc(e_utc, empty_ct, units = "minute"), empty_res)
  expect_identical(time_calc(na_ct, o_utc[1], units = "s"), na_row)
  expect_identical(time_calc(e_utc[1], e_utc[1], units = "wk"), single_row)
  expect_warning(
    expect_identical(time_calc(empty_ct, o_utc[1], units = "h"), na_row),
    class = "pknca_warning_time_calc_no_events"
  )
})

test_that("pknca_has_package() reflects requireNamespace()", {
  local_mocked_bindings(
    requireNamespace = mock_require_namespace_no_units,
    .package = "base"
  )
  expect_false(pknca_has_package("units"))
  expect_true(pknca_has_package("stats"))
})
