# PKNCAdata() keeps date-time inputs, and pk.nca() converts them; this is that
# conversion, without its warnings (tested where they are expected)
converted <- function(o_data) {
  pknca_datetime_convert(o_data, warn = FALSE)
}

# Two subjects in one study part, the second dosed 30 minutes after the first,
# with the same relative sampling times (0, 1, 2, 4, 8, 24 hours)
datetime_test_data <- function(tz = "UTC") {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = tz)
  rel_hr <- c(0, 1, 2, 4, 8, 24)
  offset_s <- c(0, 1800)
  d_conc <-
    data.frame(
      part = "A",
      subject = rep(1:2, each = length(rel_hr)),
      time = t0 + rep(rel_hr * 3600, 2) + rep(offset_s, each = length(rel_hr)),
      time_hr = rep(rel_hr, 2),
      conc = c(0, 5, 8, 6, 3, 1, 0, 4, 7, 5, 2, 0.5)
    )
  d_dose <- data.frame(part = "A", subject = 1:2, time = t0 + offset_s, time_hr = 0, dose = 100)
  list(conc = d_conc, dose = d_dose, t0 = t0)
}

test_that("POSIXct times become numeric time relative to each subject's first dose", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_test_data()
  o_conc <- PKNCAconc(d$conc, conc~time|part+subject, concu = "ng/mL", timeu_pref = "hr")
  o_dose <- PKNCAdose(d$dose, dose~time|part+subject, doseu = "mg")
  # The objects keep the date-times
  expect_s3_class(o_conc$data$time, "POSIXct")
  expect_equal(o_conc$units$timeu, "hr", ignore_attr = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose)
  expect_equal(converted(o_data)$conc$data$time, d$conc$time_hr)
  expect_equal(converted(o_data)$dose$data$time, c(0, 0))
  expect_equal(converted(o_data)$conc$units$timeu, "hr", ignore_attr = TRUE)
  expect_equal(converted(o_data)$conc$units$timeu_pref, "hr", ignore_attr = TRUE)
  expect_equal(
    converted(o_data)$time_reference,
    data.frame(part = "A", subject = 1:2, time_reference = d$dose$time, time_reference_type = "first_dose")
  )
  # The automatic single-dose interval runs from the dose to infinity, so
  # neither bound is a time that could be in the wrong unit
  expect_equal(converted(o_data)$intervals$start, c(0, 0))
  expect_equal(converted(o_data)$intervals$end, c(Inf, Inf))
  # With a second dose a day later, the automatic bounds are finite, and they
  # are in the preferred time unit rather than the seconds the date-times
  # differ by
  # The 24 hour sample is the second day's predose sample, so the second day
  # adds only the times after it
  rel_day2 <- c(25, 26, 28, 32, 48)
  d_conc_md <-
    rbind(
      d$conc,
      data.frame(
        part = "A",
        subject = rep(1:2, each = length(rel_day2)),
        time = d$t0 + rep(rel_day2 * 3600, 2) + rep(c(0, 1800), each = length(rel_day2)),
        time_hr = rep(rel_day2, 2),
        conc = c(4, 7, 5, 2, 0.5, 3, 6, 4, 1.5, 0.4)
      )
    )
  d_dose_md <-
    rbind(d$dose, transform(d$dose, time = time + 24*3600, time_hr = 24))
  o_data_md <-
    PKNCAdata(
      PKNCAconc(d_conc_md, conc~time|part+subject, concu = "ng/mL", timeu_pref = "hr"),
      PKNCAdose(d_dose_md, dose~time|part+subject, doseu = "mg")
    )
  expect_equal(converted(o_data_md)$intervals$start, c(0, 24, 0, 24))
  expect_equal(converted(o_data_md)$intervals$end, c(24, 48, 24, 48))

  # The results are those of the equivalent numeric-time analysis
  o_conc_num <- PKNCAconc(d$conc, conc~time_hr|part+subject, concu = "ng/mL", timeu = "hr")
  o_dose_num <- PKNCAdose(d$dose, dose~time_hr|part+subject, doseu = "mg")
  o_nca <- pk.nca(o_data)
  o_nca_num <- pk.nca(PKNCAdata(o_conc_num, o_dose_num))
  expect_equal(as.data.frame(o_nca), as.data.frame(o_nca_num))
  expect_equal(
    as.data.frame(o_nca)$PPORRESU[as.data.frame(o_nca)$PPTESTCD == "tmax"],
    c("hr", "hr")
  )
})

test_that("Without units, POSIXct times are in hours", {
  d <- datetime_test_data()
  o_conc <- PKNCAconc(d$conc, conc~time|part+subject)
  # No time unit is set, so the analysis has no units
  expect_null(o_conc$units$timeu)
  expect_no_warning(o_data <- PKNCAdata(o_conc, PKNCAdose(d$dose, dose~time|part+subject)))
  expect_equal(converted(o_data)$conc$data$time, d$conc$time_hr)
  expect_null(converted(o_data)$conc$units$timeu)
  # One automatic interval per subject, from the dose to infinity.  The
  # conversion to hours is the concentration times just above; the interval
  # bounds are 0 and infinity in any unit.
  expect_equal(converted(o_data)$intervals$start, c(0, 0))
  expect_equal(converted(o_data)$intervals$end, c(Inf, Inf))
})

test_that("timeu alone gives the unit for date-time input", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_test_data()
  o_conc <- PKNCAconc(d$conc, conc~time|part+subject, timeu = "min")
  expect_equal(o_conc$units$timeu, "min", ignore_attr = TRUE)
  # The generated interval runs from the dose to infinity, so it assumes no
  # time unit and there is nothing to warn about
  expect_no_warning(
    o_data <- PKNCAdata(o_conc, PKNCAdose(d$dose, dose~time|part+subject))
  )
  expect_equal(converted(o_data)$conc$data$time, d$conc$time_hr * 60)
  expect_equal(converted(o_data)$conc$units$timeu, "min", ignore_attr = TRUE)
})

test_that("timeu_pref takes precedence over timeu for date-time input", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_test_data()
  o_conc <- PKNCAconc(d$conc, conc~time|part+subject, concu = "ng/mL", timeu = "min", timeu_pref = "hr")
  # Date-times have no original unit to convert from, so timeu becomes timeu_pref
  expect_equal(o_conc$units$timeu, "hr", ignore_attr = TRUE)
  expect_equal(o_conc$units$timeu_pref, "hr", ignore_attr = TRUE)
  o_data <- PKNCAdata(o_conc, PKNCAdose(d$dose, dose~time|part+subject, doseu = "mg"))
  expect_equal(converted(o_data)$conc$data$time, d$conc$time_hr)
  d_nca <- as.data.frame(pk.nca(o_data))
  expect_equal(unique(d_nca$PPORRESU[d_nca$PPTESTCD == "tmax"]), "hr")
  expect_equal(d_nca$PPORRES[d_nca$PPTESTCD == "tmax"], c(2, 2))
})

test_that("The unit for date-time input must be one time unit value", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_test_data()
  d$conc$timeu_col <- "hr"
  expect_error(
    PKNCAconc(d$conc, conc~time|part+subject, timeu = "timeu_col"),
    class = "pknca_error_datetime_timeu"
  )
  expect_error(
    PKNCAconc(d$conc, conc~time|part+subject, timeu_pref = "mg"),
    regexp = "must be a time unit",
    class = "pknca_error_datetime_time_unit"
  )
  # A numeric time is unaffected
  expect_equal(PKNCAconc(d$conc, conc~time_hr|part+subject, timeu = "hr")$units$timeu, "hr", ignore_attr = TRUE)
})

test_that("Date times are 08:00, with a warning", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- data.frame(subject = 1, time = as.Date("2024-01-01") + 0:3, conc = c(0, 4, 2, 1))
  d_dose <- data.frame(subject = 1, time = as.Date("2024-01-01"), dose = 1)
  expect_warning(
    o_conc <- PKNCAconc(d_conc, conc~time|subject, timeu_pref = "day"),
    class = "pknca_warning_date_assumed_time"
  )
  expect_warning(
    o_dose <- PKNCAdose(d_dose, dose~time|subject),
    class = "pknca_warning_date_assumed_time"
  )
  expect_no_warning(o_data <- PKNCAdata(o_conc, o_dose))
  expect_equal(converted(o_data)$conc$data$time, 0:3)
  expect_equal(converted(o_data)$time_reference$time_reference, as.POSIXct("2024-01-01 08:00", tz = "UTC"))

  # A Date takes the time zone of the date-times it is paired with, so 08:00
  # is local 08:00:  2 hours after a 06:00 dose.
  d_dose_dt <- data.frame(subject = 1, time = as.POSIXct("2024-01-01 06:00", tz = "America/New_York"), dose = 1)
  o_data_tz <-
    PKNCAdata(
      o_conc, PKNCAdose(d_dose_dt, dose~time|subject),
      intervals = data.frame(start = 0, end = 3, cmax = TRUE)
    )
  expect_equal(converted(o_data_tz)$conc$data$time, 0:3 + 2/24)
})

test_that("Numeric and date-time times cannot be mixed", {
  d <- datetime_test_data()
  o_conc_dt <- PKNCAconc(d$conc, conc~time|part+subject)
  o_conc_num <- PKNCAconc(d$conc, conc~time_hr|part+subject)
  o_dose_dt <- PKNCAdose(d$dose, dose~time|part+subject)
  o_dose_num <- PKNCAdose(d$dose, dose~time_hr|part+subject)
  expect_error(PKNCAdata(o_conc_dt, o_dose_num), class = "pknca_error_datetime_mixed")
  expect_error(PKNCAdata(o_conc_num, o_dose_dt), class = "pknca_error_datetime_mixed")
  # Numeric with numeric is unaffected and has no time reference
  expect_null(PKNCAdata(o_conc_num, o_dose_num)$time_reference)
})

test_that("Date-times with different time zones are an error", {
  d <- datetime_test_data(tz = "UTC")
  d_dose <- d$dose
  d_dose$time <- as.POSIXct(format(d_dose$time), tz = "America/New_York")
  expect_error(
    PKNCAdata(
      PKNCAconc(d$conc, conc~time|part+subject),
      PKNCAdose(d_dose, dose~time|part+subject)
    ),
    class = "pknca_error_datetime_mixed_tz"
  )
})

test_that("Without dose data, each subject's first concentration is the reference", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_test_data()
  # The first sample of subject 2 is excluded, so its reference is its second
  d$conc$excl <- NA_character_
  d$conc$excl[7] <- "Sample hemolyzed"
  o_conc <- PKNCAconc(d$conc, conc~time|part+subject, exclude = "excl", timeu_pref = "hr")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 24, cmax = TRUE))
  expect_equal(
    converted(o_data)$time_reference,
    data.frame(
      part = "A", subject = 1:2,
      time_reference = d$conc$time[c(1, 8)],
      time_reference_type = "first_conc"
    )
  )
  expect_equal(converted(o_data)$conc$data$time, c(0, 1, 2, 4, 8, 24, -1, 0, 1, 3, 7, 23))
  expect_output(
    print(converted(o_data)),
    regexp = "; 2 of 2 groups have no dose and use the first concentration.",
    fixed = TRUE
  )
  # Analytes (groups right of the "/") share their subject's reference
  d_conc_analyte <- rbind(cbind(d$conc, analyte = "parent"), cbind(d$conc, analyte = "metabolite"))
  o_data_analyte <-
    PKNCAdata(
      PKNCAconc(d_conc_analyte, conc~time|part+subject/analyte, exclude = "excl", timeu_pref = "hr"),
      intervals = data.frame(start = 0, end = 24, cmax = TRUE)
    )
  expect_equal(converted(o_data_analyte)$time_reference, converted(o_data)$time_reference)
  # A subject whose concentrations are all excluded uses its first one
  d$conc$excl[1:6] <- "Not dosed"
  o_data_all_excl <-
    PKNCAdata(
      PKNCAconc(d$conc, conc~time|part+subject, exclude = "excl", timeu_pref = "hr"),
      intervals = data.frame(start = 0, end = 24, cmax = TRUE)
    )
  expect_equal(converted(o_data_all_excl)$time_reference$time_reference, d$conc$time[c(1, 8)])
})

test_that("Subjects without an included dose use their first concentration, with a warning", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_test_data()
  o_conc <- PKNCAconc(d$conc, conc~time|part+subject, concu = "ng/mL", timeu_pref = "hr")
  expected_reference <-
    data.frame(
      part = "A", subject = 1:2,
      time_reference = d$conc$time[c(1, 7)],
      time_reference_type = c("first_dose", "first_conc")
    )
  # Automatic intervals need a dose for every subject, so they are given
  intervals <- data.frame(start = 0, end = 24, cmax = TRUE)
  # PKNCAdata() only checks the data; the warning comes with the conversion in
  # pk.nca()
  expect_no_warning(
    o_data <- PKNCAdata(o_conc, PKNCAdose(d$dose[1, ], dose~time|part+subject), intervals = intervals)
  )
  expect_warning(
    pknca_datetime_convert(o_data),
    regexp = "part=A, subject=2",
    class = "pknca_warning_datetime_first_conc_reference"
  )
  expect_warning(
    pk.nca(o_data),
    class = "pknca_warning_datetime_first_conc_reference"
  )
  expect_equal(converted(o_data)$time_reference, expected_reference)
  # A subject whose only dose is excluded
  d_dose_excl <- d$dose
  d_dose_excl$excl <- c(NA, "Not given")
  o_data_excl <-
    PKNCAdata(o_conc, PKNCAdose(d_dose_excl, dose~time|part+subject, exclude = "excl"), intervals = intervals)
  expect_warning(
    pknca_datetime_convert(o_data_excl),
    class = "pknca_warning_datetime_first_conc_reference"
  )
  expect_equal(converted(o_data_excl)$time_reference, expected_reference)
  # Subject 2's first sample was at its (excluded) dose time
  expect_equal(converted(o_data_excl)$dose$data$time, c(0, 0))
  # Dose data without dose times give every subject its first concentration
  o_data_no_time <-
    PKNCAdata(
      o_conc, PKNCAdose(d$dose, dose~.|part+subject),
      intervals = data.frame(start = 0, end = 24, cmax = TRUE)
    )
  expect_warning(
    pknca_datetime_convert(o_data_no_time),
    regexp = "subject=1; part=A, subject=2",
    class = "pknca_warning_datetime_first_conc_reference"
  )
  expect_equal(converted(o_data_no_time)$time_reference$time_reference_type, c("first_conc", "first_conc"))
  # CDISC results carry the first-concentration reference as PPRFTDTC
  o_nca <- suppressWarnings(pk.nca(o_data))
  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(
    unique(d_cdisc$PPRFTDTC[d_cdisc$subject == 2]),
    lubridate::format_ISO8601(d$conc$time[7], precision = "ymdhms")
  )
})

test_that("Without doses, the reference is per period in a crossover", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_conc <-
    data.frame(
      subject = rep(1:2, each = 4),
      period = rep(rep(1:2, each = 2), 2),
      time = t0 + c(0, 2, 168, 170, 1, 3, 169, 171) * 3600,
      conc = c(0, 5, 0, 4, 0, 6, 0, 3)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|period+subject, timeu_pref = "hr"),
      intervals = data.frame(start = 0, end = 24, cmax = TRUE)
    )
  expect_equal(converted(o_data)$conc$data$time, rep(c(0, 2), 4))
  expect_equal(converted(o_data)$time_reference$time_reference_type, rep("first_conc", 4))
})

test_that("The reference is the first included dose within the shared groups", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  # Two study parts one week apart, with two doses 12 hours apart in each part
  d_conc <-
    data.frame(
      subject = 1,
      part = rep(c("SAD", "MAD"), each = 3),
      time = t0 + c(0, 1, 13, 168, 169, 181) * 3600,
      conc = c(0, 3, 4, 0, 3, 4)
    )
  d_dose <-
    data.frame(
      subject = 1,
      part = rep(c("SAD", "MAD"), each = 2),
      time = t0 + c(0, 12, 168, 180) * 3600,
      dose = 1,
      excl = c(NA, NA, "Vomited", NA)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|part+subject, concu = "ng/mL", timeu_pref = "hr"),
      PKNCAdose(d_dose, dose~time|part+subject, exclude = "excl"),
      intervals = data.frame(start = 0, end = 12, cmax = TRUE)
    )
  expect_equal(converted(o_data)$conc$data$time, c(0, 1, 13, -12, -11, 1))
  expect_equal(converted(o_data)$dose$data$time, c(0, 12, -12, 0))
  expect_equal(
    converted(o_data)$time_reference,
    data.frame(
      part = c("MAD", "SAD"), subject = 1, time_reference = t0 + c(180, 0) * 3600,
      time_reference_type = "first_dose"
    )
  )
  # Manually-given intervals are relative to the reference:  0 to 12 hours holds
  # only the concentration 1 hour after the MAD reference and the concentrations
  # at 0 and 1 hour after the SAD reference.
  o_nca <- pk.nca(o_data)
  d_nca <- as.data.frame(o_nca)
  expect_equal(d_nca$part[d_nca$PPTESTCD == "cmax"], c("MAD", "SAD"))
  expect_equal(d_nca$PPORRES[d_nca$PPTESTCD == "cmax"], c(4, 3))
})

test_that("A dose formula without the subject is an error, not a pooled reference", {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  # Crossover:  pooling one reference per period would put every subject's
  # times relative to whichever subject was dosed first.
  d_conc <-
    data.frame(
      subject = rep(1:2, each = 2),
      period = 1,
      time = t0 + c(0, 3600, 1800, 5400),
      conc = c(0, 2, 0, 2.5)
    )
  d_dose <- data.frame(subject = 1:2, period = 1, time = t0 + c(0, 1800), dose = 1)
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|period+subject),
      PKNCAdose(d_dose, dose~time|period)
    ),
    regexp = "conc ~ time | period + subject; dose formula: dose ~ time | period",
    fixed = TRUE,
    class = "pknca_error_datetime_subject_not_grouped"
  )
  # A subject given by name rather than as a group is required, too
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|period, subject = "subject"),
      PKNCAdose(d_dose, dose~time|period)
    ),
    class = "pknca_error_datetime_subject_not_grouped"
  )
})

test_that("Each crossover subject's reference is its own dose", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  # Subject 2 is dosed 30 minutes after subject 1 in each period; periods are
  # one week apart.
  d_conc <-
    data.frame(
      subject = rep(1:2, each = 4),
      period = rep(rep(1:2, each = 2), 2),
      time = t0 + c(0, 2, 168, 170, 0.5, 2.5, 168.5, 170.5) * 3600,
      conc = c(0, 5, 0, 4, 0, 6, 0, 3)
    )
  d_dose <-
    data.frame(
      subject = rep(1:2, each = 2),
      period = rep(1:2, 2),
      time = t0 + c(0, 168, 0.5, 168.5) * 3600,
      dose = 1
    )
  # With the period in the dose formula, the reference is per period
  o_data_period <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|period+subject, timeu_pref = "hr"),
      PKNCAdose(d_dose, dose~time|period+subject)
    )
  expect_equal(converted(o_data_period)$conc$data$time, rep(c(0, 2), 4))
  expect_equal(converted(o_data_period)$time_reference$time_reference, t0 + c(0, 0.5, 168, 168.5) * 3600)
  # With only the subject in the dose formula, the reference is each subject's
  # period-1 dose
  o_data_subject <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|period+subject, timeu_pref = "hr"),
      PKNCAdose(d_dose, dose~time|subject),
      intervals = data.frame(start = c(0, 168), end = c(24, 192), cmax = TRUE)
    )
  expect_equal(converted(o_data_subject)$conc$data$time, rep(c(0, 2, 168, 170), 2))
  expect_equal(
    converted(o_data_subject)$time_reference,
    data.frame(subject = 1:2, time_reference = t0 + c(0, 0.5) * 3600, time_reference_type = "first_dose")
  )
})

test_that("Sparse date-time data take one reference per group", {
  # PKNCA requires every subject in a sparse group to share the group's dosing,
  # so the reference is the group's dose, or without doses the group's first
  # sample (not each animal's first sample).
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_conc <-
    data.frame(
      treatment = rep(c("A", "B"), each = 4),
      id = rep(1:4, each = 2),
      time = t0 + c(0, 3600, 1800, 5400, 7200, 10800, 9000, 12600),
      conc = c(0, 2, 1, 2.5, 0, 2, 1, 2.5)
    )
  d_dose <- data.frame(treatment = c("A", "B"), time = t0 + c(0, 7200), dose = 1)
  o_conc <- PKNCAconc(d_conc, conc~time|treatment, subject = "id", sparse = TRUE)
  o_data <-
    PKNCAdata(
      o_conc, PKNCAdose(d_dose, dose~time|treatment),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE)
    )
  expect_equal(converted(o_data)$conc$data_sparse$time, rep(c(0, 1, 0.5, 1.5), 2))
  expect_equal(
    converted(o_data)$time_reference,
    data.frame(treatment = c("A", "B"), time_reference = t0 + c(0, 7200), time_reference_type = "first_dose")
  )
  o_data_no_dose <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 2, cmax = TRUE))
  expect_equal(converted(o_data_no_dose)$conc$data_sparse$time, rep(c(0, 1, 0.5, 1.5), 2))
  expect_equal(converted(o_data_no_dose)$time_reference$time_reference_type, c("first_conc", "first_conc"))
})

test_that("Sparse date-time data with subject in formula take one reference per group", {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  # Serial-sacrifice design: one sample per animal, no dose times
  d_sparse <- data.frame(
    treatment = rep(c("A", "B"), each = 3),
    id = 1:6,
    time = t0 + c(0, 1, 2, 2, 3, 4) * 3600,
    conc = c(0, 4, 2, 0, 8, 4)
  )
  o_conc_formula <- PKNCAconc(
    d_sparse, conc ~ time | treatment + id, sparse = TRUE
  )
  o_conc_arg <- PKNCAconc(
    d_sparse, conc ~ time | treatment, subject = "id", sparse = TRUE
  )
  expect_identical(
    pknca_datetime_ref_groups(o_conc_formula, NA, has_dose_time = FALSE),
    "treatment"
  )
  expect_identical(
    pknca_datetime_ref_groups(o_conc_formula, NA, has_dose_time = FALSE),
    pknca_datetime_ref_groups(o_conc_arg, NA, has_dose_time = FALSE)
  )

  intervals <- data.frame(start = 0, end = 2, auclast = TRUE, cmax = TRUE)
  o_data_formula <- PKNCAdata(o_conc_formula, intervals = intervals)
  o_data_arg <- PKNCAdata(o_conc_arg, intervals = intervals)

  conv_formula <- converted(o_data_formula)
  expect_equal(conv_formula$conc$data_sparse$time, c(0, 1, 2, 0, 1, 2))
  expect_equal(
    conv_formula$time_reference,
    data.frame(
      treatment = c("A", "B"),
      time_reference = t0 + c(0, 2) * 3600,
      time_reference_type = c("first_conc", "first_conc")
    )
  )

  # Linear trapezoidal AUClast by hand:
  # A: 0.5 * (0 + 4) * 1 + 0.5 * (4 + 2) * 1 = 5
  # B: 0.5 * (0 + 8) * 1 + 0.5 * (8 + 4) * 1 = 10
  res_formula <- as.data.frame(suppressMessages(pk.nca(o_data_formula)))
  res_arg <- as.data.frame(suppressMessages(pk.nca(o_data_arg)))
  expect_equal(
    res_formula$PPORRES[res_formula$treatment == "A" & res_formula$PPTESTCD == "auclast"],
    5
  )
  expect_equal(
    res_formula$PPORRES[res_formula$treatment == "B" & res_formula$PPTESTCD == "auclast"],
    10
  )
  expect_equal(
    res_formula$PPORRES[res_formula$treatment == "A" & res_formula$PPTESTCD == "cmax"],
    4
  )
  expect_equal(
    res_formula$PPORRES[res_formula$treatment == "B" & res_formula$PPTESTCD == "cmax"],
    8
  )
  expect_equal(res_formula, res_arg)

  # Subject as the only grouping column in the formula
  d_only_id <- d_sparse[d_sparse$treatment == "A", c("id", "time", "conc")]
  o_conc_id <- PKNCAconc(d_only_id, conc ~ time | id, sparse = TRUE)
  expect_identical(
    pknca_datetime_ref_groups(o_conc_id, NA, has_dose_time = FALSE),
    character(0)
  )
  o_data_id <- PKNCAdata(o_conc_id, intervals = intervals)
  expect_equal(converted(o_data_id)$conc$data_sparse$time, c(0, 1, 2))
  res_id <- as.data.frame(suppressMessages(pk.nca(o_data_id)))
  expect_equal(res_id$PPORRES[res_id$PPTESTCD == "auclast"], 5)

  # With dose times and subject in both formulas, subject is dropped so the
  # group shares one reference and dose mismatches across animals are detected
  d_dose_same <- data.frame(
    treatment = rep(c("A", "B"), each = 3),
    id = 1:6,
    time = t0 + rep(c(0, 2), each = 3) * 3600,
    dose = 10
  )
  o_dose_same <- PKNCAdose(d_dose_same, dose ~ time | treatment + id)
  expect_identical(
    pknca_datetime_ref_groups(o_conc_formula, o_dose_same, has_dose_time = TRUE),
    "treatment"
  )
  o_data_dose <- PKNCAdata(o_conc_formula, o_dose_same, intervals = intervals)
  expect_equal(
    converted(o_data_dose)$time_reference,
    data.frame(
      treatment = c("A", "B"),
      time_reference = t0 + c(0, 2) * 3600,
      time_reference_type = c("first_dose", "first_dose")
    )
  )
  d_dose_mismatch <- d_dose_same
  d_dose_mismatch$time[2] <- t0 + 1800
  o_data_mismatch <- PKNCAdata(
    o_conc_formula,
    PKNCAdose(d_dose_mismatch, dose ~ time | treatment + id),
    intervals = intervals
  )
  expect_error(
    pk.nca(o_data_mismatch),
    class = "pknca_error_sparse_dose_mismatch"
  )

  # Degenerate single-point sparse group with subject in formula
  d_single <- d_sparse[1, , drop = FALSE]
  o_conc_single <- PKNCAconc(
    d_single, conc ~ time | treatment + id, sparse = TRUE
  )
  o_data_single <- PKNCAdata(
    o_conc_single,
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  )
  expect_equal(converted(o_data_single)$conc$data_sparse$time, 0)
  expect_equal(
    converted(o_data_single)$time_reference,
    data.frame(
      treatment = "A",
      time_reference = t0,
      time_reference_type = "first_conc"
    )
  )
})

test_that("pknca_datetime_ref_groups() drops subject for sparse data and keeps it for dense data", {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  # Serial-sacrifice layout: one sample per animal
  d_serial <- data.frame(
    treatment = rep(c("A", "B"), each = 3),
    id = 1:6,
    time = t0 + c(0, 1, 2, 2, 3, 4) * 3600,
    conc = c(0, 4, 2, 0, 8, 4)
  )
  d_dose <- data.frame(
    treatment = rep(c("A", "B"), each = 3),
    id = 1:6,
    time = t0 + rep(c(0, 2), each = 3) * 3600,
    dose = 10
  )

  # Same formula with treatment + subject: subject is absent for sparse data
  # and present for dense data, both without and with dose times
  o_conc_sparse <- PKNCAconc(
    d_serial, conc ~ time | treatment + id, sparse = TRUE
  )
  o_conc_dense <- PKNCAconc(
    d_serial, conc ~ time | treatment + id, sparse = FALSE
  )
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + id)

  expect_identical(
    pknca_datetime_ref_groups(o_conc_sparse, NA, has_dose_time = FALSE),
    "treatment"
  )
  expect_identical(
    pknca_datetime_ref_groups(o_conc_dense, NA, has_dose_time = FALSE),
    c("treatment", "id")
  )
  expect_identical(
    pknca_datetime_ref_groups(o_conc_sparse, o_dose, has_dose_time = TRUE),
    "treatment"
  )
  expect_identical(
    pknca_datetime_ref_groups(o_conc_dense, o_dose, has_dose_time = TRUE),
    c("treatment", "id")
  )

  # Same formula with subject as the only grouping column
  d_only_id <- d_serial[d_serial$treatment == "A", c("id", "time", "conc")]
  o_id_sparse <- PKNCAconc(d_only_id, conc ~ time | id, sparse = TRUE)
  o_id_dense <- PKNCAconc(d_only_id, conc ~ time | id, sparse = FALSE)
  expect_identical(
    pknca_datetime_ref_groups(o_id_sparse, NA, has_dose_time = FALSE),
    character(0)
  )
  expect_identical(
    pknca_datetime_ref_groups(o_id_dense, NA, has_dose_time = FALSE),
    "id"
  )

  # Keeping the subject in the reference groups on single-sample-per-animal
  # data without dose times makes every animal its own reference, collapsing
  # all relative times to 0 and leaving auclast as NA
  intervals <- data.frame(start = 0, end = 2, auclast = TRUE, cmax = TRUE)
  o_data_dense <- PKNCAdata(o_conc_dense, intervals = intervals)
  conv_dense <- converted(o_data_dense)
  expect_equal(conv_dense$conc$data$time, rep(0, 6))
  expect_equal(
    conv_dense$time_reference,
    data.frame(
      treatment = d_serial$treatment,
      id = d_serial$id,
      time_reference = d_serial$time,
      time_reference_type = rep("first_conc", 6)
    )
  )
  res_dense <- as.data.frame(suppressMessages(pk.nca(o_data_dense)))
  expect_equal(
    res_dense$PPORRES[res_dense$PPTESTCD == "auclast"],
    rep(NA_real_, 6)
  )
})

test_that("Ungrouped date-time data use the single first dose", {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(time = t0 + c(0, 1, 2) * 3600, conc = c(0, 2, 1)), conc~time),
      PKNCAdose(data.frame(time = t0 + 3600, dose = 1), dose~time),
      intervals = data.frame(start = 0, end = 1, cmax = TRUE)
    )
  expect_equal(converted(o_data)$conc$data$time, c(-1, 0, 1))
  expect_equal(converted(o_data)$time_reference, data.frame(time_reference = t0 + 3600, time_reference_type = "first_dose"))
})

test_that("Numeric durations are in the time unit; difftime durations are converted", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_conc <-
    data.frame(subject = 1, time = t0 + c(0, 6, 12) * 3600, conc = c(0, 5, 2), dur = c(6, 6, 12), vol = 1)
  d_dose <- data.frame(subject = 1, time = t0, dose = 10, dur = 0.5)
  intervals <- data.frame(start = 0, end = 24, cmax = TRUE)
  # Numeric durations are already in the unit of the analysis (hours here)
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, duration = "dur", volume = "vol"),
      PKNCAdose(d_dose, dose~time|subject, route = "intravascular", duration = "dur"),
      intervals = intervals
    )
  expect_equal(converted(o_data)$conc$data$dur, c(6, 6, 12))
  expect_equal(converted(o_data)$dose$data$dur, 0.5)
  # difftime durations are converted exactly, here to days
  d_conc$dur <- as.difftime(c(6, 6, 12), units = "hours")
  d_dose$dur <- as.difftime(30, units = "mins")
  expect_no_warning(
    o_data_day <-
      PKNCAdata(
        PKNCAconc(d_conc, conc~time|subject, duration = "dur", volume = "vol", timeu_pref = "day"),
        PKNCAdose(d_dose, dose~time|subject, route = "intravascular", duration = "dur"),
        intervals = intervals
      )
  )
  expect_equal(converted(o_data_day)$conc$data$time, c(0, 0.25, 0.5))
  expect_equal(converted(o_data_day)$conc$data$dur, c(0.25, 0.25, 0.5))
  expect_equal(converted(o_data_day)$dose$data$dur, 0.5 / 24)
  # A scalar difftime duration works, too
  o_data_scalar <-
    PKNCAdata(
      PKNCAconc(d_conc[, c("subject", "time", "conc")], conc~time|subject),
      PKNCAdose(d_dose, dose~time|subject, route = "intravascular", duration = as.difftime(15, units = "mins")),
      intervals = intervals
    )
  expect_equal(converted(o_data_scalar)$dose$data$duration, 0.25)
  # Negative difftime durations are still invalid
  d_dose$dur <- as.difftime(-30, units = "mins")
  expect_error(
    PKNCAdose(d_dose, dose~time|subject, route = "intravascular", duration = "dur"),
    class = "pknca_error_dose_invalid_duration"
  )
})

test_that("difftime durations with numeric time need a time unit", {
  d_conc <- data.frame(subject = 1, time = c(0, 6, 12), conc = c(0, 5, 2))
  d_dose <- data.frame(subject = 1, time = 0, dose = 10, dur = as.difftime(30, units = "mins"))
  o_dose <- PKNCAdose(d_dose, dose~time|subject, route = "intravascular", duration = "dur")
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, timeu = "hr"), o_dose,
      intervals = data.frame(start = 0, end = 12, cmax = TRUE)
    )
  expect_equal(converted(o_data)$dose$data$dur, 0.5)
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject), o_dose,
      intervals = data.frame(start = 0, end = 12, cmax = TRUE)
    ),
    class = "pknca_error_difftime_duration_unit"
  )

  # A single time unit supplied via a column converts difftime durations too
  d_conc_hr <- transform(d_conc, timeu_col = "hr")
  o_data_col_hr <-
    PKNCAdata(
      PKNCAconc(d_conc_hr, conc~time|subject, timeu = "timeu_col"), o_dose,
      intervals = data.frame(start = 0, end = 12, cmax = TRUE)
    )
  expect_equal(converted(o_data_col_hr)$dose$data$dur, 0.5)

  # Mixed time units in the timeu column cannot be used for conversion
  d_conc_mix <- transform(d_conc, timeu_col = c("hr", "min", "hr"))
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc_mix, conc~time|subject, timeu = "timeu_col"), o_dose,
      intervals = data.frame(start = 0, end = 12, cmax = TRUE)
    ),
    class = "pknca_error_difftime_duration_unit"
  )

  skip_if_not_installed("units")
  d_conc_min <- data.frame(
    subject = 1, time = c(0, 60, 120), conc = c(0, 5, 2), timeu_col = "min"
  )
  o_data_col_min <-
    PKNCAdata(
      PKNCAconc(d_conc_min, conc~time|subject, timeu = "timeu_col"), o_dose,
      intervals = data.frame(start = 0, end = 120, cmax = TRUE)
    )
  expect_equal(converted(o_data_col_min)$dose$data$dur, 30)
})

test_that("Elapsed time crosses a daylight saving time change correctly", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Clocks moved forward one hour at 2024-03-10 02:00 in New York
  t0 <- as.POSIXct("2024-03-09 08:00:00", tz = "America/New_York")
  d_conc <-
    data.frame(
      subject = 1,
      time = as.POSIXct(c("2024-03-09 08:00:00", "2024-03-10 08:00:00"), tz = "America/New_York"),
      conc = c(0, 1)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, timeu_pref = "hr"),
      PKNCAdose(data.frame(subject = 1, time = t0, dose = 1), dose~time|subject)
    )
  expect_equal(converted(o_data)$conc$data$time, c(0, 23))
})

test_that("The nominal time is not converted", {
  d <- datetime_test_data()
  o_data <-
    PKNCAdata(
      PKNCAconc(d$conc, conc~time|part+subject, time.nominal = "time_hr"),
      PKNCAdose(d$dose, dose~time|part+subject)
    )
  expect_equal(converted(o_data)$conc$data$time_hr, d$conc$time_hr)
})

test_that("CDISC results carry the reference date-time as PPRFTDTC", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_test_data(tz = "America/New_York")
  # The dose unit is needed because the automatic interval asks for a
  # clearance, which is dose over time times concentration
  o_nca <-
    pk.nca(PKNCAdata(
      PKNCAconc(d$conc, conc~time|part+subject, concu = "ng/mL", timeu_pref = "hr"),
      PKNCAdose(d$dose, dose~time|part+subject, doseu = "mg")
    ))
  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(
    unique(d_cdisc[, c("subject", "PPRFTDTC")]),
    data.frame(subject = 1:2, PPRFTDTC = c("2024-03-01T08:00:00", "2024-03-01T08:30:00")),
    ignore_attr = TRUE
  )
  # The long format is unchanged, and numeric-time results have no PPRFTDTC
  expect_false("PPRFTDTC" %in% names(as.data.frame(o_nca)))
  o_nca_num <-
    pk.nca(PKNCAdata(
      PKNCAconc(d$conc, conc~time_hr|part+subject),
      PKNCAdose(d$dose, dose~time_hr|part+subject)
    ))
  expect_false("PPRFTDTC" %in% names(as.data.frame(o_nca_num, out_format = "cdisc")))
})

test_that("print.PKNCAdata reports the date-time reference", {
  d <- datetime_test_data()
  o_data <-
    suppressWarnings(PKNCAdata(
      PKNCAconc(d$conc, conc~time|part+subject),
      PKNCAdose(d$dose, dose~time|part+subject)
    ))
  expect_output(
    print(o_data),
    regexp = "Times are date-times; pk.nca() makes them relative to the first dose (or first concentration) within each part+subject.",
    fixed = TRUE
  )
  # The data the calculation used are numeric, with the reference
  expect_output(
    print(converted(o_data)),
    regexp = "Times are relative to the first dose within each part+subject (date-time input).",
    fixed = TRUE
  )
})

test_that("superposition() requires numeric times", {
  d <- datetime_test_data()
  expect_error(
    superposition(PKNCAconc(d$conc, conc~time|part+subject), tau = 24),
    class = "pknca_error_datetime_superposition"
  )
})

test_that("PPRFTDTC is an ISO 8601 date-time in the data's time zone", {
  # The reference 08:00 in New York is reported as 08:00, without an offset
  d <- datetime_test_data(tz = "America/New_York")
  o_nca <-
    pk.nca(PKNCAdata(
      PKNCAconc(d$conc, conc~time|part+subject),
      PKNCAdose(d$dose, dose~time|part+subject)
    ))
  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(sort(unique(d_cdisc$PPRFTDTC)), c("2024-03-01T08:00:00", "2024-03-01T08:30:00"))
})

# Two subjects without dosing data; each subject's reference is its first
# sample (08:00 and 09:00), with samples 0, 1, 2, 4, and 8 hours later.
datetime_interval_data <- function() {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  rel <- c(0, 1, 2, 4, 8)
  d_conc <-
    data.frame(
      subject = rep(1:2, each = 5),
      time = t0 + c(rel, rel + 1) * 3600,
      conc = rep(c(1, 4, 6, 3, 1), 2)
    )
  list(
    t0 = t0,
    o_conc = PKNCAconc(d_conc, conc~time|subject, concu = "ng/mL", timeu_pref = "hr")
  )
}

test_that("An absolute date-time window gives each subject its own relative interval", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_interval_data()
  intervals <- data.frame(start = d$t0 + 2 * 3600, end = d$t0 + 4 * 3600, aucint.last = TRUE)
  o_data <- PKNCAdata(d$o_conc, intervals = intervals)
  # One row per subject:  10:00 to 12:00 is 2 to 4 hours after subject 1's
  # reference and 1 to 3 hours after subject 2's
  expect_equal(converted(o_data)$intervals$subject, 1:2)
  expect_equal(converted(o_data)$intervals$start, c(2, 1))
  expect_equal(converted(o_data)$intervals$end, c(4, 3))
  expect_equal(converted(o_data)$intervals$interval_time_kind, c("datetime", "datetime"))
  d_nca <- as.data.frame(pk.nca(o_data))
  # Linear-up/log-down by hand.  Subject 1:  6 to 3 over 2 to 4 hours (log).
  # Subject 2:  4 to 6 over 1 to 2 hours (linear), then 6 at 2 hours to the
  # log-interpolated concentration at 3 hours (log).
  conc_3 <- 6 * (3/6)^(1/2)
  expected <-
    c(
      (6 - 3) * 2 / log(6/3),
      (4 + 6) / 2 + (6 - conc_3) / log(6/conc_3)
    )
  expect_equal(d_nca$PPORRES[d_nca$PPTESTCD == "aucint.last"], expected, tolerance = 1e-10)
})

test_that("Grouped date-time interval rows use their group's reference", {
  d <- datetime_interval_data()
  intervals <-
    data.frame(
      subject = 1:2,
      start = d$t0 + c(2, 3) * 3600,
      end = d$t0 + c(4, 5) * 3600,
      cmax = TRUE
    )
  o_data <- PKNCAdata(d$o_conc, intervals = intervals)
  expect_equal(converted(o_data)$intervals$subject, 1:2)
  expect_equal(converted(o_data)$intervals$start, c(2, 2))
  expect_equal(converted(o_data)$intervals$end, c(4, 4))
  # A row for a group with no time reference is an error
  expect_error(
    PKNCAdata(d$o_conc, intervals = data.frame(subject = 3L, start = d$t0, end = d$t0 + 3600, cmax = TRUE)),
    regexp = "rows 1 match no group",
    class = "pknca_error_interval_datetime_no_reference"
  )
})

test_that("Date interval bounds are 08:00, with a warning", {
  d <- datetime_interval_data()
  intervals <- data.frame(start = as.Date("2024-03-01"), end = as.Date("2024-03-02"), cmax = TRUE)
  o_data <- PKNCAdata(d$o_conc, intervals = intervals)
  # The object keeps the Dates, and the conversion warns
  expect_s3_class(o_data$intervals$start, "Date")
  expect_warning(
    expect_warning(
      pknca_datetime_convert(o_data),
      regexp = "The interval time column ('start') is a Date",
      fixed = TRUE,
      class = "pknca_warning_date_assumed_time"
    ),
    regexp = "The interval time column ('end') is a Date",
    fixed = TRUE,
    class = "pknca_warning_date_assumed_time"
  )
  # 08:00 on each date, relative to references at 08:00 and 09:00
  expect_equal(converted(o_data)$intervals$start, c(0, -1))
  expect_equal(converted(o_data)$intervals$end, c(24, 23))
})

test_that("An infinite interval end stays infinite; an infinite start is an error", {
  d <- datetime_interval_data()
  start <- d$t0 + 2 * 3600
  o_data_num <- PKNCAdata(d$o_conc, intervals = data.frame(start = start, end = Inf, cmax = TRUE))
  expect_equal(converted(o_data_num)$intervals$start, c(2, 1))
  expect_equal(converted(o_data_num)$intervals$end, c(Inf, Inf))
  # A POSIXct Inf end behaves exactly like a numeric Inf end
  o_data_posix <-
    PKNCAdata(d$o_conc, intervals = data.frame(start = start, end = .POSIXct(Inf, tz = "UTC"), cmax = TRUE))
  expect_equal(converted(o_data_posix)$intervals, converted(o_data_num)$intervals)
  expect_equal(as.data.frame(pk.nca(o_data_posix)), as.data.frame(pk.nca(o_data_num)))
  expect_error(
    PKNCAdata(
      d$o_conc,
      intervals = data.frame(start = .POSIXct(-Inf, tz = "UTC"), end = d$t0, cmax = TRUE)
    ),
    class = "pknca_error_interval_datetime_start_infinite"
  )
})

test_that("Date-time intervals must pair with date-time bounds and date-time data", {
  d <- datetime_interval_data()
  expect_error(
    PKNCAdata(d$o_conc, intervals = data.frame(start = d$t0, end = 24, cmax = TRUE)),
    class = "pknca_error_interval_datetime_mixed"
  )
  expect_error(
    PKNCAdata(d$o_conc, intervals = data.frame(start = 0, end = d$t0 + 3600, cmax = TRUE)),
    class = "pknca_error_interval_datetime_mixed"
  )
  o_conc_num <- PKNCAconc(data.frame(subject = 1, time = 0:2, conc = c(1, 2, 1)), conc~time|subject)
  expect_error(
    PKNCAdata(o_conc_num, intervals = data.frame(start = d$t0, end = d$t0 + 3600, cmax = TRUE)),
    class = "pknca_error_interval_datetime_numeric_data"
  )
  expect_error(
    PKNCAdata(
      d$o_conc,
      intervals =
        data.frame(
          start = as.POSIXct("2024-03-01 10:00", tz = "America/New_York"),
          end = as.POSIXct("2024-03-01 12:00", tz = "America/New_York"),
          cmax = TRUE
        )
    ),
    class = "pknca_error_datetime_mixed_tz"
  )
  # A subject named outside the groups cannot carry its reference into the
  # intervals
  t0 <- d$t0
  d_conc_ungrouped <- data.frame(id = 1:2, period = 1, time = t0 + c(0, 3600), conc = 1)
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc_ungrouped, conc~time|period, subject = "id", timeu_pref = "hr"),
      intervals = data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
    ),
    class = "pknca_error_interval_datetime_groups"
  )
})

test_that("PKNCAdata() keeps date-times, and pk.nca() converts them", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- datetime_interval_data()
  intervals_dt <- data.frame(start = d$t0 + 2 * 3600, end = d$t0 + 4 * 3600, aucint.last = TRUE)
  o_data_constructed <- PKNCAdata(d$o_conc, intervals = intervals_dt)
  # The object keeps the date-times and has no time reference
  expect_s3_class(o_data_constructed$conc$data$time, "POSIXct")
  expect_s3_class(o_data_constructed$intervals$start, "POSIXct")
  expect_null(o_data_constructed$time_reference)
  o_nca_constructed <- pk.nca(o_data_constructed)
  expected <- as.data.frame(o_nca_constructed)
  # The results keep the converted data that the calculation used
  expect_equal(o_nca_constructed$data$conc$data$time, rep(c(0, 1, 2, 4, 8), 2))
  expect_equal(o_nca_constructed$data$intervals$start, c(2, 1))
  expect_equal(o_nca_constructed$data$time_reference$time_reference_type, c("first_conc", "first_conc"))
  o_data <- PKNCAdata(d$o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  # Through set_intervals(), which keeps the date-times
  o_data_set <- set_intervals(o_data, intervals_dt)
  expect_s3_class(o_data_set$intervals$start, "POSIXct")
  expect_equal(as.data.frame(pk.nca(o_data_set)), expected)
  # Through direct assignment
  o_data_direct <- o_data
  o_data_direct$intervals <- intervals_dt
  o_nca_direct <- pk.nca(o_data_direct)
  expect_equal(as.data.frame(o_nca_direct), expected)
  # Rerunning the calculation on the results' (converted) data changes nothing
  expect_equal(as.data.frame(pk.nca(o_nca_direct$data)), expected)
  # Directly assigned intervals are checked, too
  o_data_bad <- o_data
  o_data_bad$intervals <- data.frame(start = d$t0, end = 24, cmax = TRUE)
  expect_error(pk.nca(o_data_bad), class = "pknca_error_interval_datetime_mixed")
})

test_that("Converting intervals is idempotent and marks relative rows", {
  d <- datetime_interval_data()
  o_data <-
    PKNCAdata(d$o_conc, intervals = data.frame(start = d$t0, end = d$t0 + 3600, cmax = TRUE))
  o_data_numeric <- converted(o_data)
  expect_equal(converted(o_data_numeric), o_data_numeric)
  expect_equal(
    pknca_interval_times_to_numeric(o_data_numeric$intervals, o_data_numeric),
    o_data_numeric$intervals
  )
  # Numeric intervals without a kind column are unchanged
  numeric_intervals <- data.frame(start = 0, end = 1, cmax = TRUE)
  expect_equal(pknca_interval_times_to_numeric(numeric_intervals, o_data_numeric), numeric_intervals)
  # Rows added later without a kind are relative
  added <- rbind(o_data_numeric$intervals, o_data_numeric$intervals[1, ])
  added$interval_time_kind[3] <- NA
  expect_equal(
    pknca_interval_times_to_numeric(added, o_data_numeric)$interval_time_kind,
    c("datetime", "datetime", "relative")
  )
})

test_that("Temporary columns do not collide with interval columns", {
  d <- datetime_interval_data()
  # "tau" is the last allowed column name alphabetically here
  intervals <- data.frame(start = d$t0, end = d$t0 + 3600, cmax = TRUE, tau = 24)
  o_data_numeric <- converted(PKNCAdata(d$o_conc, intervals = intervals))
  expect_equal(o_data_numeric$intervals$tau, c(24, 24))
  expect_false(any(grepl("X$", names(o_data_numeric$intervals))))
})

test_that("Numeric interval starts must be finite and ends must follow them", {
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(subject = 1, time = 0:2, conc = c(1, 2, 1)), conc~time|subject),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE)
    )
  check <- function(start, end) {
    assert_intervals(data.frame(start = start, end = end, cmax = TRUE), o_data)
  }
  # An infinite end is how an interval to infinity is given
  expect_equal(check(start = 0, end = Inf)$end, Inf)
  expect_error(
    check(start = NA_real_, end = 1),
    class = "pknca_error_interval_na_start"
  )
  expect_error(check(start = Inf, end = Inf), regexp = "intervals$start", fixed = TRUE)
  expect_error(check(start = -Inf, end = 1), regexp = "intervals$start", fixed = TRUE)
  expect_error(
    check(start = NaN, end = 1),
    class = "pknca_error_interval_na_start"
  )
  expect_error(
    check(start = "0", end = 1),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'start'"
  )
  expect_error(
    check(start = 0, end = "1"),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'end'"
  )
  expect_error(
    check(start = c(0, 0, 0), end = c(1, NA, NaN)),
    class = "pknca_error_interval_na_end"
  )
  expect_error(
    check(start = c(0, 0, 0), end = c(1, -Inf, -Inf)),
    regexp = "rows: 2, 3",
    class = "pknca_error_interval_end_invalid"
  )
  expect_error(check(start = 0, end = -Inf), class = "pknca_error_interval_end_invalid")
  expect_error(
    check(start = c(0, 2, 3), end = c(1, 2, 1)),
    regexp = "rows: 2, 3",
    class = "pknca_error_interval_end_not_after_start"
  )
})

test_that("Date-time interval ends follow the same rules as numeric ones", {
  d <- datetime_interval_data()
  o_data <- PKNCAdata(d$o_conc, intervals = data.frame(start = d$t0, end = d$t0 + 3600, cmax = TRUE))
  check <- function(start, end) {
    assert_intervals(data.frame(start = start, end = end, cmax = TRUE), o_data)
  }
  expect_equal(check(start = d$t0, end = .POSIXct(Inf, tz = "UTC"))$end, .POSIXct(Inf, tz = "UTC"))
  expect_equal(check(start = d$t0, end = Inf)$end, Inf)
  expect_error(
    check(start = d$t0, end = as.POSIXct(NA, tz = "UTC")),
    class = "pknca_error_interval_na_end"
  )
  expect_error(
    check(start = d$t0, end = .POSIXct(-Inf, tz = "UTC")),
    class = "pknca_error_interval_end_invalid"
  )
  expect_error(
    check(start = d$t0 + c(0, 3600), end = d$t0 + c(3600, 3600)),
    regexp = "rows: 2",
    class = "pknca_error_interval_end_not_after_start"
  )
  # A Date is 08:00, so the date of a 09:00 start ends before it
  expect_error(
    check(start = d$t0 + 3600, end = as.Date("2024-03-01")),
    class = "pknca_error_interval_end_not_after_start"
  )
})

test_that("pknca_difftime_to_unit converts a difftime to a number in a time unit", {
  # Hours are an identity (and need no units package)
  expect_identical(pknca_difftime_to_unit(as.difftime(c(1, 2.5, 24), units = "hours"), "hr"), c(1, 2.5, 24))
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Minutes, in either direction
  expect_equal(pknca_difftime_to_unit(as.difftime(90, units = "mins"), "hr"), 1.5)
  expect_equal(pknca_difftime_to_unit(as.difftime(90, units = "mins"), "min"), 90)
  expect_equal(pknca_difftime_to_unit(as.difftime(1.5, units = "hours"), "min"), 90)
  # Days, in either direction
  expect_equal(pknca_difftime_to_unit(as.difftime(2, units = "days"), "hr"), 48)
  expect_equal(pknca_difftime_to_unit(as.difftime(36, units = "hours"), "day"), 1.5)
  expect_equal(pknca_difftime_to_unit(as.difftime(1, units = "weeks"), "day"), 7)
  # Seconds
  expect_equal(pknca_difftime_to_unit(as.difftime(7200, units = "secs"), "hr"), 2)
  expect_equal(pknca_difftime_to_unit(as.difftime(7200, units = "secs"), "min"), 120)
  # The difference of two date-times
  start <- as.POSIXct("2026-10-05 08:00:00", tz = "UTC")
  end <- as.POSIXct("2026-10-05 20:30:00", tz = "UTC")
  expect_equal(pknca_difftime_to_unit(difftime(end, start), "hr"), 12.5)
  expect_equal(pknca_difftime_to_unit(difftime(end, start), "min"), 750)
  # The result is a plain number
  ret <- pknca_difftime_to_unit(as.difftime(90, units = "mins"), "hr")
  expect_true(is.numeric(ret))
  expect_null(attributes(ret))
})

test_that("pknca_difftime_to_unit keeps NA and the length of x", {
  expect_identical(
    pknca_difftime_to_unit(as.difftime(c(1, NA, 3), units = "hours"), "hr"),
    c(1, NA, 3)
  )
  expect_identical(pknca_difftime_to_unit(as.difftime(NA_real_, units = "hours"), "hr"), NA_real_)
  expect_identical(pknca_difftime_to_unit(as.difftime(numeric(0), units = "hours"), "hr"), numeric(0))
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_equal(
    pknca_difftime_to_unit(as.difftime(c(60, NA, 120), units = "mins"), "day"),
    c(1/24, NA, 1/12)
  )
  expect_identical(pknca_difftime_to_unit(as.difftime(numeric(0), units = "mins"), "day"), numeric(0))
})

test_that("pknca_difftime_to_unit refuses what it cannot convert", {
  one_hour <- as.difftime(1, units = "hours")
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # A unit that is not a time unit
  expect_error(
    pknca_difftime_to_unit(one_hour, "not_a_unit"),
    class = "pknca_error_difftime_unit",
    regexp = "not 'not_a_unit'"
  )
  expect_error(
    pknca_difftime_to_unit(one_hour, "mg"),
    class = "pknca_error_difftime_unit",
    regexp = "not 'mg'"
  )
  # An invalid unit, even for a zero-length x
  zero_length <- as.difftime(numeric(0), units = "hours")
  for (unit in list(NA_character_, c("hr", "min"), character(0), 1, NULL)) {
    expect_error(pknca_difftime_to_unit(one_hour, unit), class = "pknca_error_difftime_unit")
    expect_error(pknca_difftime_to_unit(zero_length, unit), class = "pknca_error_difftime_unit")
  }
  expect_error(pknca_difftime_to_unit(zero_length, "not_a_unit"), class = "pknca_error_difftime_unit")
  # A number has no unit to convert from
  expect_error(
    pknca_difftime_to_unit(1, "hr"),
    class = "pknca_error_difftime_not_difftime",
    regexp = "not numeric"
  )
  expect_error(
    pknca_difftime_to_unit(as.POSIXct("2026-10-05", tz = "UTC"), "hr"),
    class = "pknca_error_difftime_not_difftime"
  )
  expect_error(pknca_difftime_to_unit(NULL, "hr"), class = "pknca_error_difftime_not_difftime")
})

mock_datetime_no_units <- function(pkg) {
  !identical(pkg, "units") && requireNamespace(pkg, quietly = TRUE)
}

test_that("pknca_difftime_to_unit converts all base-R spellings with and without units", {
  x_mins <- as.difftime(c(-30, 0, 90, NA_real_), units = "mins")
  x_hrs <- as.difftime(c(1, 2.5, 24), units = "hours")
  expected_mins <- list(
    secs = c(-1800, 0, 5400, NA_real_),
    mins = c(-30, 0, 90, NA_real_),
    hours = c(-0.5, 0, 1.5, NA_real_),
    days = c(-30 / 1440, 0, 90 / 1440, NA_real_),
    weeks = c(-30 / 10080, 0, 90 / 10080, NA_real_)
  )
  spelling_groups <- list(
    secs = c("secs", "sec", "s"),
    mins = c("mins", "min", "minute", "minutes"),
    hours = c("hours", "hour", "hr", "h"),
    days = c("days", "day"),
    weeks = c("weeks", "week", "wk")
  )
  all_spellings <- unlist(spelling_groups, use.names = FALSE)

  with_units_mins <- list()
  with_units_hrs <- list()
  with_units_hours_factor <- list()
  for (u in all_spellings) {
    with_units_mins[[u]] <- pknca_difftime_to_unit(x_mins, u)
    with_units_hrs[[u]] <- pknca_difftime_to_unit(x_hrs, u)
    with_units_hours_factor[[u]] <- pknca_hours_factor(u)
  }

  # With units installed, non-difftime udunits time units remain supported.
  if (requireNamespace("units", quietly = TRUE) &&
      utils::packageVersion("units") >= "1.1-0") {
    expect_equal(
      pknca_difftime_to_unit(as.difftime(1.5, units = "secs"), "ms"),
      1500
    )
    expect_equal(pknca_hours_factor("ms"), 1 / 3600000)
  }

  local_mocked_bindings(
    pknca_has_package = mock_datetime_no_units
  )
  for (base_u in names(spelling_groups)) {
    for (u in spelling_groups[[base_u]]) {
      res_mins <- pknca_difftime_to_unit(x_mins, u)
      res_hrs <- pknca_difftime_to_unit(x_hrs, u)
      expect_equal(
        res_mins,
        expected_mins[[base_u]],
        tolerance = 4 * .Machine$double.eps
      )
      expect_null(attributes(res_mins))
      expect_equal(
        res_mins,
        with_units_mins[[u]],
        tolerance = 4 * .Machine$double.eps
      )
      expect_equal(
        res_hrs,
        with_units_hrs[[u]],
        tolerance = 4 * .Machine$double.eps
      )
      expect_identical(pknca_hours_factor(u), with_units_hours_factor[[u]])
    }
  }

  # Degenerate inputs (empty, NA, single point) without the units package
  expect_identical(
    pknca_difftime_to_unit(as.difftime(numeric(0), units = "mins"), "minute"),
    numeric(0)
  )
  expect_identical(
    pknca_difftime_to_unit(as.difftime(NA_real_, units = "hours"), "wk"),
    NA_real_
  )
  expect_identical(
    pknca_difftime_to_unit(as.difftime(120, units = "secs"), "min"),
    2
  )

  # Unknown spellings without the units package give a classed error listing
  # the accepted spellings and minimum units version.
  for (bad in c("not_a_unit", "ms", "hrs", "fortnight")) {
    expect_error(
      pknca_difftime_to_unit(as.difftime(90, units = "mins"), bad),
      class = "pknca_error_difftime_unit",
      regexp = "version 1\\.1-0 or later.*\"secs\".*\"minutes\".*\"wk\""
    )
    expect_identical(pknca_hours_factor(bad), NA_real_)
  }
})

test_that("PKNCAconc(timeu = NA_character_) yields NA time unit during interval selection", {
  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 24, 25, 26, 28),
    conc = c(0, 5, 4, 2, 1, 6, 5, 3)
  )
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = c(10, 10))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id, timeu = NA_character_)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  o_data <- PKNCAdata(o_conc, o_dose)
  expect_equal(o_data$intervals$start, c(0, 24))
  expect_equal(o_data$intervals$end, c(24, Inf))
})

test_that("date-time PKNCA workflow works without the units package for base-R spellings", {
  d <- datetime_test_data()
  spellings <- c(
    "secs", "sec", "s",
    "mins", "min", "minute", "minutes",
    "hours", "hour", "hr", "h",
    "days", "day",
    "weeks", "week", "wk"
  )
  expected_scale <- c(
    secs = 3600, sec = 3600, s = 3600,
    mins = 60, min = 60, minute = 60, minutes = 60,
    hours = 1, hour = 1, hr = 1, h = 1,
    days = 1 / 24, day = 1 / 24,
    weeks = 1 / 168, week = 1 / 168, wk = 1 / 168
  )

  local_mocked_bindings(
    pknca_has_package = mock_datetime_no_units
  )
  o_dose <- PKNCAdose(d$dose, dose ~ time | part + subject)
  for (u in spellings) {
    o_conc <- PKNCAconc(d$conc, conc ~ time | part + subject, timeu = u)
    o_data <- PKNCAdata(
      o_conc,
      o_dose,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE, tmax = TRUE)
    )
    expect_equal(
      converted(o_data)$conc$data$time,
      d$conc$time_hr * expected_scale[[u]],
      tolerance = 4 * .Machine$double.eps
    )
  }

  # Full pk.nca() + CDISC PPRFTDTC works in minutes without the units package
  o_conc_min <- PKNCAconc(
    d$conc,
    conc ~ time | part + subject,
    concu = "ng/mL",
    timeu = "mins"
  )
  o_data_min <- PKNCAdata(
    o_conc_min,
    o_dose,
    intervals = data.frame(start = 0, end = 1440, cmax = TRUE, tmax = TRUE)
  )
  o_nca_min <- pk.nca(o_data_min)
  d_res <- as.data.frame(o_nca_min)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD == "tmax"], c(120, 120))
  expect_identical(d_res$PPORRESU[d_res$PPTESTCD == "tmax"], c("mins", "mins"))
  d_cdisc <- as.data.frame(o_nca_min, out_format = "cdisc")
  expect_equal(
    sort(unique(d_cdisc$PPRFTDTC)),
    c("2024-03-01T08:00:00", "2024-03-01T08:30:00")
  )

  # difftime duration with numeric times and timeu works without units
  d_conc_num <- data.frame(subject = 1, time = c(0, 60, 120), conc = c(0, 5, 2))
  d_dose_num <- data.frame(
    subject = 1,
    time = 0,
    dose = 10,
    dur = as.difftime(0.5, units = "hours")
  )
  o_data_dur <- PKNCAdata(
    PKNCAconc(d_conc_num, conc ~ time | subject, timeu = "minutes"),
    PKNCAdose(
      d_dose_num,
      dose ~ time | subject,
      route = "intravascular",
      duration = "dur"
    ),
    intervals = data.frame(start = 0, end = 120, cmax = TRUE)
  )
  expect_equal(converted(o_data_dur)$dose$data$dur, 30)

  # Unknown timeu for date-time column or difftime duration aborts with a
  # classed error listing the accepted spellings and minimum units version
  expect_error(
    PKNCAconc(d$conc, conc ~ time | part + subject, timeu = "ms"),
    class = "pknca_error_datetime_time_unit",
    regexp = "version 1\\.1-0 or later.*\"secs\".*\"minutes\".*\"wk\""
  )
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc_num, conc ~ time | subject, timeu = "ms"),
      PKNCAdose(
        d_dose_num,
        dose ~ time | subject,
        route = "intravascular",
        duration = "dur"
      ),
      intervals = data.frame(start = 0, end = 120, cmax = TRUE)
    ),
    class = "pknca_error_difftime_duration_unit",
    regexp = "version 1\\.1-0 or later.*\"secs\".*\"minutes\".*\"wk\""
  )
})

test_that("pknca_difftime_to_unit is exported", {
  expect_true("pknca_difftime_to_unit" %in% getNamespaceExports("PKNCA"))
})

test_that("Date-time references join ordered factor groups whose levels differ", {
  ord <- function(x, levels) factor(x, levels = levels, ordered = TRUE)
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_conc <-
    data.frame(
      subject = ord(rep(c("a", "b"), each = 4), c("b", "a")),
      time = t0 + rep(c(0, 1, 2, 4), 2) * 3600 + rep(c(0, 1800), each = 4),
      conc = c(0, 4, 2, 1, 0, 3, 2, 1)
    )
  d_dose <- data.frame(subject = ord(c("a", "b"), c("c", "b", "a")), time = t0 + c(0, 1800), dose = 10)
  intervals <-
    data.frame(
      subject = ord(c("a", "b"), c("a", "b", "d")),
      start = t0 + c(0, 1800), end = t0 + c(2, 4) * 3600 + c(0, 1800),
      cmax = TRUE
    )
  o_data <- PKNCAdata(PKNCAconc(d_conc, conc~time|subject), PKNCAdose(d_dose, dose~time|subject), intervals = intervals)
  expect_equal(converted(o_data)$intervals$start, c(0, 0))
  expect_equal(converted(o_data)$intervals$end, c(2, 4))
  expect_equal(as.data.frame(pk.nca(o_data))$PPORRES, c(4, 3))
  # The first-concentration reference of a subject without a dose
  o_data_one_dose <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(d_dose[1, ], dose~time|subject),
      intervals = intervals
    )
  expect_equal(converted(o_data_one_dose)$intervals$end, c(2, 4))
})

test_that("Date-time times with units but no timeu default to hr in units table", {
  t0 <- as.POSIXct("2024-01-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(
    Subject = 1,
    datetime = t0 + 3600 * c(0, 1, 2, 4, 8, 12),
    conc = c(0, 10, 8, 5, 2.5, 1.2)
  )
  d_dose <- data.frame(Subject = 1, datetime = t0, Dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ datetime | Subject, concu = "mg/L")
  o_dose <- PKNCAdose(d_dose, Dose ~ datetime | Subject, doseu = "mg")
  intervals <- data.frame(
    start = t0, end = t0 + 12 * 3600,
    cmax = TRUE, auclast = TRUE, tmax = TRUE, Subject = 1
  )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)
  u <- pknca_units_table(o_data)
  expect_identical(u$PPORRESU[u$PPTESTCD == "auclast"], "hr*mg/L")
  expect_identical(u$PPORRESU[u$PPTESTCD == "tmax"], "hr")
  expect_identical(u$PPORRESU[u$PPTESTCD == "cmax"], "mg/L")

  expect_no_error(o_nca <- pk.nca(o_data))
  d_nca <- as.data.frame(o_nca)
  expect_identical(d_nca$PPORRESU[d_nca$PPTESTCD == "auclast"], "hr*mg/L")
  expect_identical(d_nca$PPORRESU[d_nca$PPTESTCD == "tmax"], "hr")
  expect_identical(d_nca$PPORRESU[d_nca$PPTESTCD == "cmax"], "mg/L")
  expect_equal(d_nca$PPORRES[d_nca$PPTESTCD == "tmax"], 1)
  expect_equal(d_nca$PPORRES[d_nca$PPTESTCD == "cmax"], 10)

  # Rebuilding units from the converted data kept on PKNCAresults preserves hr
  u_converted <- pknca_units_table(as_PKNCAdata(o_nca))
  expect_identical(u_converted$PPORRESU[u_converted$PPTESTCD == "auclast"], "hr*mg/L")
  expect_identical(u_converted$PPORRESU[u_converted$PPTESTCD == "tmax"], "hr")
})

test_that("Date input with units but no timeu uses hr to match conversion", {
  d_conc <- data.frame(
    Subject = 1,
    date = as.Date("2024-01-01") + 0:3,
    conc = c(0, 10, 5, 2)
  )
  d_dose <- data.frame(Subject = 1, date = as.Date("2024-01-01"), Dose = 100)
  expect_warning(
    o_conc <- PKNCAconc(d_conc, conc ~ date | Subject, concu = "mg/L"),
    class = "pknca_warning_date_assumed_time"
  )
  expect_warning(
    o_dose <- PKNCAdose(d_dose, Dose ~ date | Subject, doseu = "mg"),
    class = "pknca_warning_date_assumed_time"
  )
  intervals <- data.frame(
    start = 0, end = 72,
    cmax = TRUE, auclast = TRUE, tmax = TRUE, Subject = 1
  )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)
  u <- pknca_units_table(o_data)
  expect_identical(u$PPORRESU[u$PPTESTCD == "auclast"], "hr*mg/L")
  expect_identical(u$PPORRESU[u$PPTESTCD == "tmax"], "hr")

  expect_no_error(o_nca <- pk.nca(o_data))
  d_nca <- as.data.frame(o_nca)
  expect_identical(d_nca$PPORRESU[d_nca$PPTESTCD == "auclast"], "hr*mg/L")
  expect_identical(d_nca$PPORRESU[d_nca$PPTESTCD == "tmax"], "hr")
  expect_equal(d_nca$PPORRES[d_nca$PPTESTCD == "tmax"], 24)

  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_warning(
    o_conc_day <- PKNCAconc(
      d_conc, conc ~ date | Subject, concu = "mg/L", timeu = "day"
    ),
    class = "pknca_warning_date_assumed_time"
  )
  intervals_day <- data.frame(
    start = 0, end = 3,
    cmax = TRUE, auclast = TRUE, tmax = TRUE, Subject = 1
  )
  o_data_day <- PKNCAdata(o_conc_day, o_dose, intervals = intervals_day)
  u_day <- pknca_units_table(o_data_day)
  expect_identical(u_day$PPORRESU[u_day$PPTESTCD == "auclast"], "day*mg/L")
  expect_identical(u_day$PPORRESU[u_day$PPTESTCD == "tmax"], "day")
  d_nca_day <- as.data.frame(pk.nca(o_data_day))
  expect_equal(d_nca_day$PPORRES[d_nca_day$PPTESTCD == "tmax"], 1)
})

test_that("Explicit timeu wins over default hr for date-time input", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  t0 <- as.POSIXct("2024-01-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(
    Subject = 1,
    datetime = t0 + 3600 * c(0, 1, 2, 4, 8, 12),
    conc = c(0, 10, 8, 5, 2.5, 1.2)
  )
  d_dose <- data.frame(Subject = 1, datetime = t0, Dose = 100)
  o_conc <- PKNCAconc(
    d_conc, conc ~ datetime | Subject, concu = "mg/L", timeu = "min"
  )
  o_dose <- PKNCAdose(d_dose, Dose ~ datetime | Subject, doseu = "mg")
  intervals <- data.frame(
    start = t0, end = t0 + 12 * 3600,
    cmax = TRUE, auclast = TRUE, tmax = TRUE, Subject = 1
  )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)
  u <- pknca_units_table(o_data)
  expect_identical(u$PPORRESU[u$PPTESTCD == "auclast"], "min*mg/L")
  expect_identical(u$PPORRESU[u$PPTESTCD == "tmax"], "min")

  d_nca <- as.data.frame(pk.nca(o_data))
  expect_identical(d_nca$PPORRESU[d_nca$PPTESTCD == "auclast"], "min*mg/L")
  expect_identical(d_nca$PPORRESU[d_nca$PPTESTCD == "tmax"], "min")
  expect_equal(d_nca$PPORRES[d_nca$PPTESTCD == "tmax"], 60)
})

test_that("Numeric times without timeu keep NA time units", {
  d_conc <- data.frame(
    Subject = 1,
    time = c(0, 1, 2, 4, 8, 12),
    conc = c(0, 10, 8, 5, 2.5, 1.2)
  )
  d_dose <- data.frame(Subject = 1, time = 0, Dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject, concu = "mg/L")
  o_dose <- PKNCAdose(d_dose, Dose ~ time | Subject, doseu = "mg")
  intervals <- data.frame(
    start = 0, end = 12,
    cmax = TRUE, auclast = TRUE, tmax = TRUE, Subject = 1
  )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)
  u <- pknca_units_table(o_data)
  expect_identical(u$PPORRESU[u$PPTESTCD == "auclast"], NA_character_)
  expect_identical(u$PPORRESU[u$PPTESTCD == "tmax"], NA_character_)
  expect_identical(u$PPORRESU[u$PPTESTCD == "cmax"], "mg/L")
  expect_error(pk.nca(o_data), class = "pknca_error_units_partial_missing")
})

test_that("Date-time default hr handles no units, dose-only, sparse, and single-point data", {
  t0 <- as.POSIXct("2024-01-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(
    Subject = 1,
    datetime = t0 + 3600 * c(0, 1, 2),
    conc = c(0, 10, 5)
  )
  d_dose <- data.frame(Subject = 1, datetime = t0, Dose = 100)
  intervals <- data.frame(start = 0, end = 2, cmax = TRUE, tmax = TRUE)

  # No units at all: no units table is generated
  o_data_none <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ datetime | Subject),
    PKNCAdose(d_dose, Dose ~ datetime | Subject),
    intervals = intervals
  )
  expect_null(o_data_none$units)
  expect_null(pknca_units_table(o_data_none))

  # Dose-only units: timeu still defaults to hr
  o_data_doseu <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ datetime | Subject),
    PKNCAdose(d_dose, Dose ~ datetime | Subject, doseu = "mg"),
    intervals = intervals
  )
  u_doseu <- pknca_units_table(o_data_doseu)
  expect_identical(u_doseu$PPORRESU[u_doseu$PPTESTCD == "tmax"], "hr")
  expect_identical(u_doseu$PPORRESU[u_doseu$PPTESTCD == "totdose"], "mg")
  expect_identical(u_doseu$PPORRESU[u_doseu$PPTESTCD == "cmax"], NA_character_)

  # Single concentration point without dose
  d_single <- data.frame(Subject = 1, datetime = t0, conc = 5)
  o_data_single <- PKNCAdata(
    PKNCAconc(d_single, conc ~ datetime | Subject, concu = "mg/L"),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE, tmax = TRUE)
  )
  u_single <- pknca_units_table(o_data_single)
  expect_identical(u_single$PPORRESU[u_single$PPTESTCD == "tmax"], "hr")
  expect_identical(u_single$PPORRESU[u_single$PPTESTCD == "auclast"], "hr*mg/L")
  expect_identical(u_single$PPORRESU[u_single$PPTESTCD == "cmax"], "mg/L")

  # Sparse data with date-time and concu only
  d_sparse <- data.frame(
    treatment = "A",
    id = 1:3,
    datetime = t0 + 3600 * c(0, 1, 2),
    conc = c(0, 10, 5)
  )
  o_data_sparse <- PKNCAdata(
    PKNCAconc(
      d_sparse, conc ~ datetime | treatment,
      subject = "id", sparse = TRUE, concu = "mg/L"
    ),
    intervals = data.frame(start = 0, end = 2, auclast = TRUE, tmax = TRUE)
  )
  u_sparse <- pknca_units_table(o_data_sparse)
  expect_identical(u_sparse$PPORRESU[u_sparse$PPTESTCD == "auclast"], "hr*mg/L")
  expect_identical(u_sparse$PPORRESU[u_sparse$PPTESTCD == "tmax"], "hr")
})

test_that("assert_interval_end_after_start() inherits from both error classes", {
  # Degenerate empty and single-row valid inputs return NULL invisibly
  expect_null(assert_interval_end_after_start(numeric(0), numeric(0)))
  expect_null(assert_interval_end_after_start(0, 1))
  expect_null(assert_interval_end_after_start(0, Inf))

  # Invalid end values (NA, NaN, -Inf) signal pknca_error_interval_end_invalid;
  # -Inf also inherits from pknca_error_interval_start_gte_end
  err_na <- expect_error(
    assert_interval_end_after_start(c(0, 0), c(NA_real_, NaN)),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1, 2"
  )
  expect_false(inherits(err_na, "pknca_error_interval_start_gte_end"))

  err_neg_inf <- expect_error(
    assert_interval_end_after_start(c(0, 0, 0), c(NA_real_, NaN, -Inf)),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1, 2, 3"
  )
  expect_s3_class(err_neg_inf, "pknca_error_interval_start_gte_end")

  err_neg_inf_only <- expect_error(
    assert_interval_end_after_start(0, -Inf),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_s3_class(err_neg_inf_only, "pknca_error_interval_start_gte_end")

  # difftime bounds compare in a common unit (seconds)
  expect_null(
    assert_interval_end_after_start(
      as.difftime(numeric(0), units = "mins"),
      as.difftime(numeric(0), units = "hours")
    )
  )
  expect_null(
    assert_interval_end_after_start(
      as.difftime(30, units = "mins"),
      as.difftime(1, units = "hours")
    )
  )
  expect_null(
    assert_interval_end_after_start(
      as.difftime(30, units = "mins"),
      as.difftime(Inf, units = "hours")
    )
  )
  expect_null(
    assert_interval_end_after_start(as.difftime(30, units = "mins"), Inf)
  )
  expect_null(
    assert_interval_end_after_start(as.difftime(30, units = "mins"), 60)
  )
  expect_null(
    assert_interval_end_after_start(0, as.difftime(1, units = "hours"))
  )

  err_dt_rev <- expect_error(
    assert_interval_end_after_start(
      as.difftime(1, units = "hours"),
      as.difftime(30, units = "mins")
    ),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "rows: 1"
  )
  expect_s3_class(err_dt_rev, "pknca_error_interval_start_gte_end")

  err_dt_eq <- expect_error(
    assert_interval_end_after_start(
      as.difftime(60, units = "mins"),
      as.difftime(1, units = "hours")
    ),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "rows: 1"
  )
  expect_s3_class(err_dt_eq, "pknca_error_interval_start_gte_end")

  err_dt_neg_inf <- expect_error(
    assert_interval_end_after_start(
      as.difftime(30, units = "mins"),
      as.difftime(-Inf, units = "hours")
    ),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_s3_class(err_dt_neg_inf, "pknca_error_interval_start_gte_end")

  err_dt_na <- expect_error(
    assert_interval_end_after_start(
      as.difftime(30, units = "mins"),
      as.difftime(NA_real_, units = "hours")
    ),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_false(inherits(err_dt_na, "pknca_error_interval_start_gte_end"))

  err_mixed_rev <- expect_error(
    assert_interval_end_after_start(2, as.difftime(1, units = "hours")),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "rows: 1"
  )
  expect_s3_class(err_mixed_rev, "pknca_error_interval_start_gte_end")

  # Out-of-order and equal bounds inherit from both classes
  err_eq <- expect_error(
    assert_interval_end_after_start(1, 1),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_eq, "pknca_error_interval_start_gte_end")

  err_lt <- expect_error(
    assert_interval_end_after_start(c(0, 2, 5), c(1, 2, 3)),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 2, 3"
  )
  expect_s3_class(err_lt, "pknca_error_interval_start_gte_end")

  # Date-time path via assert_intervals() carries both classes too
  d <- datetime_interval_data()
  o_data <- PKNCAdata(
    d$o_conc,
    intervals = data.frame(start = d$t0, end = d$t0 + 3600, cmax = TRUE)
  )
  err_dt <- expect_error(
    assert_intervals(
      data.frame(start = d$t0 + 3600, end = d$t0, cmax = TRUE),
      o_data
    ),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "rows: 1"
  )
  expect_s3_class(err_dt, "pknca_error_interval_start_gte_end")
})

test_that("POSIXct times without a tzone attribute use the session time zone", {
  t0 <- structure(
    as.numeric(as.POSIXct("2024-03-01 08:00:00", tz = "UTC")),
    class = c("POSIXct", "POSIXt")
  )
  expect_null(attr(t0, "tzone", exact = TRUE))
  expect_identical(PKNCA:::pknca_datetime_tz(t0), "")
  expect_identical(
    PKNCA:::pknca_datetime_tz(as.POSIXct("2024-03-01 08:00:00", tz = "UTC")),
    "UTC"
  )
  expect_identical(PKNCA:::pknca_datetime_tz(as.Date("2024-03-01")), NA_character_)

  d_conc <- data.frame(subject = 1, time = t0 + c(0, 3600, 7200), conc = c(0, 5, 2))
  d_dose <- data.frame(subject = 1, time = t0, dose = 100)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  )
  expect_equal(converted(o_data)$conc$data$time, c(0, 1, 2))
  expect_equal(as.data.frame(pk.nca(o_data))$PPORRES, 5)
})

test_that("Ungrouped date-time data without dose time warn without a group list", {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(time = t0 + c(0, 3600, 7200), conc = c(0, 5, 2))
  d_dose <- data.frame(dose = 100)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time),
    PKNCAdose(d_dose, dose ~ .),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  )
  expect_warning(
    conv <- pknca_datetime_convert(o_data, warn = TRUE),
    regexp = "^No included dose time is available for the concentration date-times; the first concentration is the time reference instead\\.$",
    class = "pknca_warning_datetime_first_conc_reference"
  )
  expect_equal(conv$conc$data$time, c(0, 1, 2))
  expect_equal(conv$time_reference$time_reference, t0)
  expect_equal(conv$time_reference$time_reference_type, "first_conc")
})

test_that("Excluding all dose times falls back to the first concentration reference", {
  empty_ref <- data.frame(
    subject = integer(0),
    time_reference = as.POSIXct(character(0), tz = "UTC")
  )
  expect_identical(PKNCA:::pknca_datetime_first(empty_ref, "subject"), empty_ref)

  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(
    subject = 1,
    time = t0 + c(3600, 7200, 10800),
    conc = c(0, 5, 2)
  )
  d_dose <- data.frame(subject = 1, time = t0, dose = 100, excl = "bad dose")
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject, exclude = "excl"),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  )
  expect_warning(
    conv <- pknca_datetime_convert(o_data, warn = TRUE),
    regexp = "subject=1",
    class = "pknca_warning_datetime_first_conc_reference"
  )
  expect_equal(conv$conc$data$time, c(0, 1, 2))
  expect_equal(conv$time_reference$time_reference, t0 + 3600)
  expect_equal(conv$time_reference$time_reference_type, "first_conc")
})

test_that("pknca_duration_to_numeric uses column timeu rather than timeu_pref", {
  withr::local_options(warnPartialMatchDollar = TRUE)
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 60, 120),
    conc = c(0, 10, 5),
    dur = as.difftime(c(0, 60, 60), units = "mins"),
    tu = "min",
    tu_na = NA_character_,
    stringsAsFactors = FALSE
  )
  d_dose <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    dur = as.difftime(30, units = "mins")
  )
  ivl <- data.frame(start = 0, end = 120, cmax = TRUE)

  o_conc <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    duration = "dur",
    timeu = "tu",
    timeu_pref = "hr"
  )
  o_dose <- PKNCAdose(
    d_dose,
    dose ~ time | subject,
    route = "intravascular",
    duration = "dur"
  )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = ivl)
  conv <- PKNCA:::pknca_duration_to_numeric(o_data)
  expect_equal(as.data.frame(as_PKNCAdose(conv))$dur, 30)
  expect_equal(as.data.frame(as_PKNCAconc(conv))$dur, c(0, 60, 60))

  # Degenerate all-NA timeu column with timeu_pref set must error, not use
  # timeu_pref
  o_conc_na <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "tu_na",
    timeu_pref = "hr"
  )
  expect_error(
    PKNCAdata(o_conc_na, o_dose, intervals = ivl),
    class = "pknca_error_difftime_duration_unit"
  )
})

test_that("pknca_datetime_time_unit reads exact timeu and ignores timeu_pref", {
  withr::local_options(warnPartialMatchDollar = TRUE)
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 60, 120),
    conc = c(0, 10, 5),
    tu = "min",
    stringsAsFactors = FALSE
  )
  o_conc_col_pref <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "tu",
    timeu_pref = "day"
  )
  expect_identical(PKNCA:::pknca_datetime_time_unit(o_conc_col_pref), "hr")

  o_conc_val_pref <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "min",
    timeu_pref = "day"
  )
  expect_identical(
    as.character(PKNCA:::pknca_datetime_time_unit(o_conc_val_pref)),
    "min"
  )

  o_conc_none <- PKNCAconc(d_conc, conc ~ time | subject)
  expect_identical(PKNCA:::pknca_datetime_time_unit(o_conc_none), "hr")

  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_dt <- data.frame(
    subject = 1L,
    time = t0 + c(0, 3600),
    conc = c(10, 5)
  )
  o_conc_dt <- PKNCAconc(d_dt, conc ~ time | subject, timeu_pref = "min")
  expect_identical(
    as.character(PKNCA:::pknca_datetime_time_unit(o_conc_dt)),
    "min"
  )
})
