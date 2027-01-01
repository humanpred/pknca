test_that("clean.conc.na", {
  # Check that it gives errors for invalid conc.na values
  expect_error(clean.conc.na(conc=1, time=1, conc.na="foo"),
               regexp="conc.na must either be a finite number or the text 'drop'")

  # It drops NA values if requested (even if they are the only value)
  expect_warning(v1 <-
    clean.conc.na(conc = NA_real_, time=1, conc.na="drop"))
  expect_equal(v1,
               data.frame(conc=numeric(), time=numeric()))
  expect_warning(v2 <-
    clean.conc.na(conc=as.numeric(c(NA, NA)), time=1:2,
                  conc.na="drop"))
  expect_equal(v2,
               data.frame(conc=numeric(), time=numeric()))
  expect_equal(clean.conc.na(conc=c(1, NA), time=1:2, conc.na="drop"),
               data.frame(conc=1, time=1))
  expect_equal(clean.conc.na(conc=c(1, NA, 2), time=1:3, conc.na="drop"),
               data.frame(conc=1:2, time=c(1, 3)),
               ignore_attr=TRUE)

  # It also works with a number as the conc.na value
  expect_warning(v3 <-
    clean.conc.na(conc = NA_real_, time = 1, conc.na = 5))
  expect_equal(v3,
               data.frame(conc=5, time=1))
  expect_warning(v4 <-
    clean.conc.na(conc=c(NA, NA), time=1:2, conc.na=5))
  expect_equal(v4,
               data.frame(conc=c(5, 5), time=1:2))
  expect_equal(clean.conc.na(conc=c(1, NA), time=1:2, conc.na=5),
               data.frame(conc=c(1, 5), time=1:2))
  expect_equal(clean.conc.na(conc=c(1, NA, 2), time=1:3, conc.na=5),
               data.frame(conc=c(1, 5, 2), time=1:3))

  # It doesn't touch BLQ
  expect_equal(clean.conc.na(conc=0, time=1, conc.na="drop"),
               data.frame(conc=0, time=1))
  expect_equal(clean.conc.na(conc=c(0, 0), time=1:2, conc.na="drop"),
               data.frame(conc=c(0, 0), time=1:2))
  expect_equal(clean.conc.na(conc=c(1, 0), time=1:2, conc.na="drop"),
               data.frame(conc=c(1, 0), time=1:2))
  expect_equal(clean.conc.na(conc=c(1, 0, 2), time=1:3, conc.na="drop"),
               data.frame(conc=c(1, 0, 2), time=1:3))

  # Additional arguments are returned into the data frame and
  # filtered if NA conc goes with them.
  expect_equal(
    clean.conc.na(
      conc=1:3,
      time=1:3,
      extra=c("a", "b", "c"),
      conc.na="drop"
    ),
    data.frame(
      conc=1:3,
      time=1:3,
      extra=c("a", "b", "c")
    )
  )
  expect_equal(
    clean.conc.na(
      conc=c(1, NA, 2),
      time=1:3,
      extra=c("a", "b", "c"),
      conc.na="drop"
    ),
    data.frame(
      conc=1:2,
      time=c(1, 3),
      extra=c("a", "c")
    ),
    ignore_attr=TRUE
  )
})

test_that("clean.conc.blq", {
  # If there are no BLQ values or NA values, it does nothing
  d.test <- data.frame(conc=1, time=1)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na="drop"),
               d.test)

  # If there are NA values, it runs conc.na on those and returns that
  d.test <- data.frame(conc=c(1, NA), time=1:2)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na="drop"),
               clean.conc.na(d.test$conc, d.test$time, conc.na="drop"))

  # If there are BLQ values at the beginning, drops those if given a
  # simple drop
  d.test <- data.frame(conc=c(0, 1), time=1:2)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na="drop"),
               d.test[2,])
  # It leaves beginning BLQs if instructed with a list.
  d.test <- data.frame(conc=c(0, 1), time=1:2)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                              conc.blq=list(
                                first="keep",
                                middle="drop",
                                last="drop"),
                              conc.na="drop"),
               d.test)

  # Errors in how to handle first/middle/last rules are caught.
  d.test <- data.frame(conc=c(0, 1), time=1:2)
  expect_error(clean.conc.blq(d.test$conc, d.test$time,
                              conc.blq=list(
                                first="foo",
                                middle="drop",
                                last="drop"),
                              conc.na="drop"),
               regexp="conc.blq must either be a finite number or the text 'drop' or 'keep'")
  expect_error(clean.conc.blq(d.test$conc, d.test$time,
                              conc.blq=list(
                                first="keep",
                                middle="foo",
                                last="drop"),
                              conc.na="drop"),
               regexp="conc.blq must either be a finite number or the text 'drop' or 'keep'")
  expect_error(clean.conc.blq(d.test$conc, d.test$time,
                              conc.blq=list(
                                first="keep",
                                middle="drop",
                                last="foo"),
                              conc.na="drop"),
               regexp="conc.blq must either be a finite number or the text 'drop' or 'keep'")

  # If there are BLQ values at the end, it drops them if the
  # instructions are generic drop.
  d.test <- data.frame(conc=c(1, 0), time=1:2)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na="drop"),
               d.test[1,])
  # And it keeps them if instructed with a list.
  d.test <- data.frame(conc=c(1, 0), time=1:2)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                              conc.blq=list(
                                first="drop",
                                middle="drop",
                                last="keep"),
                              conc.na="drop"),
               d.test)

  # If there are BLQ values at the beginning and end, it drops those
  # if given a single instruction.
  d.test <- data.frame(conc=c(0, 1, 0), time=1:3)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na="drop"),
               d.test[2,])

  # If all values are BLQ, drops all rows
  d.test <- data.frame(conc=0, time=1:3)
  expect_equal(
    clean.conc.blq(d.test$conc, d.test$time,
                   conc.blq="drop", conc.na="drop"),
    d.test[logical(),]
  )

  # If there are BLQ values in the middle, it drops or keeps those or
  # sets them to a number
  d.test <- data.frame(conc=c(1, 0, 2), time=1:3)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na="drop"),
               d.test[-2,])

  d.test <- data.frame(conc=c(1, 0, 2), time=1:3)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="keep", conc.na="drop"),
               d.test)

  d.test <- data.frame(conc=c(1, 0, 2), time=1:3)
  d.result <- data.frame(conc=c(1, 0.5, 2), time=1:3)
  expect_equal(
    clean.conc.blq(
      d.test$conc, d.test$time,
      conc.blq=0.5, conc.na="drop"
    ),
    d.result
  )
  expect_equal(
    clean.conc.blq(
      d.test$conc, d.test$time,
      conc.blq=list(first=0, middle=0.5, last=0), conc.na="drop"
    ),
    d.result,
    info="fix related item to #145"
  )

  # If there are BLQ values at the beginning, middle, and end, it
  # only drops all of them or drops them selectively as instructed.
  d.test <- data.frame(conc=c(0, 1, 0, 2, 0), time=1:5)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na="drop"),
               d.test[c(2, 4),])
  for (first in c("drop", "keep")) {
    for (middle in c("drop", "keep")) {
      for (last in c("drop", "keep")) {
        expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                    conc.blq=list(
                                      first=first,
                                      middle=middle,
                                      last=last),
                                    conc.na=0),
                     d.test[c(first %in% "keep",
                              TRUE,
                              middle %in% "keep",
                              TRUE,
                              last %in% "keep"),],
                     info=paste(first, middle, last))
      }
    }
  }

  # When conc.na is 0, it drops those.
  d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na=0),
               d.test[c(2, 4),])

  # When conc.na is a number, it keeps those
  d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5)
  d.result <- data.frame(conc=c(0, 1, 0.5, 2, 0), time=1:5)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                                conc.blq="drop", conc.na=0.5),
               d.result[2:4,])

  # It passes additional to be part of the output data frame
  d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5, more=6:10)
  d.result <- data.frame(conc=c(0, 1, 0.5, 2, 0), time=1:5, more=6:10)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                              more=d.test$more,
                              conc.blq="drop", conc.na=0.5),
               d.result[2:4,])
  d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5, more=6:10)
  expect_equal(clean.conc.blq(d.test$conc, d.test$time,
                              more=d.test$more,
                              conc.blq="drop", conc.na="drop"),
               d.test[c(2,4),])


    # If there are BLQ values before tmax, drops those if given a simple drop
    d.test <- data.frame(conc=c(0, 1), time=1:2)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na="drop"),
      d.test[2, ]
    )

    # If there are BLQ values after tmax, drops those if given a simple drop
    d.test <- data.frame(conc=c(1, 0), time=1:2)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na="drop"),
      d.test[1,]
    )

    # If there are BLQ values before and after tmax, drops those if given a single instruction
    d.test <- data.frame(conc=c(0, 1, 0), time=1:3)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na="drop"
      ),
      d.test[2,]
    )

    # If all values are BLQ, drops all rows
    d.test <- data.frame(conc=0, time=1:3)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na="drop"
      ),
      d.test[logical(),]
    )

    # If there are BLQ values in the middle, it drops or keeps those or sets them to a number
    d.test <- data.frame(conc=c(1, 0, 2), time=1:3)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na="drop"
      ),
      d.test[-2,]
    )

    d.test <- data.frame(conc=c(1, 0, 2), time=1:3)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="keep", after.tmax="keep"), conc.na="drop"
      ),
      d.test
    )

    d.test <- data.frame(conc=c(1, 0, 2), time=1:3)
    d.result <- data.frame(conc=c(1, 0.5, 2), time=1:3)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax=0.5, after.tmax=0.5), conc.na="drop"
      ),
      d.result
    )

    # If there are BLQ values before and after tmax, it only drops all of them
    # or drops them selectively as instructed
    d.test <- data.frame(conc=c(0, 1, 0, 2, 0), time=1:5)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na="drop"
      ),
      d.test[c(2, 4),]
    )
    for (before.tmax in c("drop", "keep")) {
      for (after.tmax in c("drop", "keep")) {
        expect_equal(
          clean.conc.blq(
            d.test$conc, d.test$time,
            conc.blq=list(before.tmax=before.tmax, after.tmax=after.tmax),
            conc.na=0
          ),
          d.test[
            c(before.tmax %in% "keep",
              TRUE,
              before.tmax %in% "keep",
              TRUE,
              after.tmax %in% "keep"),],
          info=paste(before.tmax, after.tmax)
        )
      }
    }

    # When conc.na is 0, it drops those
    d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na=0
      ),
      d.test[c(2, 4),]
    )

    # When conc.na is a number, it keeps those
    d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5)
    d.result <- data.frame(conc=c(0, 1, 0.5, 2, 0), time=1:5)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na=0.5
      ),
      d.result[2:4,]
    )

    # It passes additional to be part of the output data frame
    d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5, more=6:10)
    d.result <- data.frame(conc=c(0, 1, 0.5, 2, 0), time=1:5, more=6:10)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        more=d.test$more,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na=0.5
      ),
      d.result[2:4,]
    )
    d.test <- data.frame(conc=c(0, 1, NA, 2, 0), time=1:5, more=6:10)
    expect_equal(
      clean.conc.blq(
        d.test$conc, d.test$time,
        more=d.test$more,
        conc.blq=list(before.tmax="drop", after.tmax="drop"), conc.na="drop"
      ),
      d.test[c(2,4),]
    )
})

test_that("clean_conc_blq_by_profile matches clean.conc.blq without dose splits", {
  conc <- c(0, 50, 0, 10, 0)
  time <- c(0, 1, 2, 4, 8)
  # Without time.dose, with NA/empty time.dose, or with one dose at or before
  # the earliest sample, the profile is not split.
  expected <- clean.conc.blq(conc = conc, time = time)
  expect_equal(
    clean_conc_blq_by_profile(conc = conc, time = time),
    expected
  )
  expect_equal(
    clean_conc_blq_by_profile(conc = conc, time = time, time.dose = NULL),
    expected
  )
  expect_equal(
    clean_conc_blq_by_profile(conc = conc, time = time, time.dose = NA),
    expected
  )
  expect_equal(
    clean_conc_blq_by_profile(conc = conc, time = time, time.dose = numeric(0)),
    expected
  )
  expect_equal(
    clean_conc_blq_by_profile(conc = conc, time = time, time.dose = 0),
    expected
  )
  expect_equal(
    clean_conc_blq_by_profile(conc = conc, time = time, time.dose = -1),
    expected
  )

  # Single dose at time 0 with before.tmax/after.tmax and nonzero C0 matches
  # clean.conc.blq() exactly.
  rule_tmax <- list(before.tmax = "drop", after.tmax = "keep")
  expect_equal(
    clean_conc_blq_by_profile(
      conc = c(0, 50, 0),
      time = c(0, 1, 24),
      time.dose = 0,
      conc.blq = rule_tmax
    ),
    clean.conc.blq(conc = c(0, 50, 0), time = c(0, 1, 24), conc.blq = rule_tmax)
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = c(10, 0, 5),
      time = c(0, 1, 2),
      time.dose = 0
    ),
    clean.conc.blq(conc = c(10, 0, 5), time = c(0, 1, 2))
  )
  rule_last <- list(first = "keep", middle = "drop", last = "drop")
  expect_equal(
    clean_conc_blq_by_profile(
      conc = c(10, 0, 0),
      time = c(0, 1, 2),
      time.dose = 0,
      conc.blq = rule_last
    ),
    clean.conc.blq(conc = c(10, 0, 0), time = c(0, 1, 2), conc.blq = rule_last)
  )
})

test_that("clean_conc_blq_by_profile cleans per dose profile with predose ending prior dose", {
  # Multi-dose profile with washout before the second dose at 24 h
  conc <- c(0, 8, 2, 0, 0, 8, 4, 2, 1)
  time <- c(0, 1, 4, 12, 24, 25, 28, 36, 48)
  expect_equal(
    clean_conc_blq_by_profile(conc = conc, time = time, time.dose = c(0, 24)),
    data.frame(conc = conc, time = time)
  )

  # Samples strictly before the first dose form a pre-first-dose profile ending
  # at the first dose time.
  expect_equal(
    clean_conc_blq_by_profile(
      conc = c(2, 0, 50, 0, 60),
      time = c(-1, 0, 2, 24, 26),
      time.dose = c(0, 24)
    ),
    data.frame(conc = c(2, 0, 50, 0, 60), time = c(-1, 0, 2, 24, 26))
  )

  # First, middle, and last BLQ inside each of two doses, across conc.blq forms
  conc_fml <- c(0, 0, 50, 0, 20, 0, 0, 60, 0, 30, 0)
  time_fml <- c(0, 1, 2, 6, 12, 24, 25, 26, 30, 36, 48)
  doses_fml <- c(0, 24, 48)

  # Default: first = "keep", middle = "drop", last = "keep" drops rows 4 and 9
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml
    ),
    structure(
      data.frame(conc = conc_fml[-c(4L, 9L)], time = time_fml[-c(4L, 9L)]),
      row.names = c(1:3, 5:8, 10:11)
    )
  )
  # Scalar "keep", "drop", and numeric
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml,
      conc.blq = "keep"
    ),
    data.frame(conc = conc_fml, time = time_fml)
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml,
      conc.blq = "drop"
    ),
    structure(
      data.frame(conc = c(50, 20, 60, 30), time = c(2, 12, 26, 36)),
      row.names = c(3L, 5L, 8L, 10L)
    )
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml,
      conc.blq = 0.5
    ),
    data.frame(
      conc = c(0.5, 0.5, 50, 0.5, 20, 0.5, 0.5, 60, 0.5, 30, 0.5),
      time = time_fml
    )
  )
  # List first/middle/last with distinct numeric values per position
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml,
      conc.blq = list(first = 0.1, middle = 0.2, last = 0.3)
    ),
    data.frame(
      conc = c(0.1, 0.1, 50, 0.2, 20, 0.3, 0.1, 60, 0.2, 30, 0.3),
      time = time_fml
    )
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml,
      conc.blq = list(first = "drop", middle = "keep", last = "drop")
    ),
    structure(
      data.frame(
        conc = c(50, 0, 20, 60, 0, 30),
        time = c(2, 6, 12, 26, 30, 36)
      ),
      row.names = c(3:5, 8:10)
    )
  )
  # List before.tmax/after.tmax evaluated per dose profile
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml,
      conc.blq = list(before.tmax = "drop", after.tmax = "keep")
    ),
    structure(
      data.frame(
        conc = conc_fml[-c(1L, 2L, 7L)],
        time = time_fml[-c(1L, 2L, 7L)]
      ),
      row.names = c(3:6, 8:11)
    )
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_fml,
      time = time_fml,
      time.dose = doses_fml,
      conc.blq = list(before.tmax = 0.1, after.tmax = 0.2)
    ),
    data.frame(
      conc = c(0.1, 0.1, 50, 0.2, 20, 0.2, 0.1, 60, 0.2, 30, 0.2),
      time = time_fml
    )
  )
})

test_that("clean_conc_blq_by_profile handles groups, per-group doses, unsorted input, and extra cols", {
  # Per-subject dose schedules with unsorted times and a user column named .row
  conc <- c(60, 0, 50, 0, 4, 0, 30, 0, 5)
  time <- c(26, 24, 2, 0, 48, 36, 14, 12, 60)
  subject <- c(1, 1, 1, 1, 1, 2, 2, 2, 2)
  dosing <- data.frame(
    subject = c("1", "1", "1", "2", "2", "2"),
    time = c(0, 24, 48, 12, 36, 60)
  )
  res <- clean_conc_blq_by_profile(
    conc = conc,
    time = time,
    .row = seq_along(conc) * 10L,
    time.dose = dosing,
    groups = list(subject = subject)
  )
  expect_equal(
    res,
    data.frame(
      conc = conc,
      time = time,
      subject = subject,
      .row = seq_along(conc) * 10L
    )
  )

  # NA and literal "NA" keys stay distinct in per-group dosing lookup
  res_na <- clean_conc_blq_by_profile(
    conc = c(0, 50, 0, 60, 0, 50, 0, 60),
    time = c(0, 2, 24, 26, 0, 2, 24, 26),
    time.dose = data.frame(subject = c("NA", "NA"), time = c(0, 24)),
    groups = list(subject = c(NA, NA, NA, NA, "NA", "NA", "NA", "NA"))
  )
  # NA subject has no doses in time.dose, so row 3 (24, 0) is middle and
  # dropped; literal "NA" subject has doses at 0 and 24, so row 7 is kept.
  expect_equal(
    res_na,
    structure(
      data.frame(
        conc = c(0, 50, 60, 0, 50, 0, 60),
        time = c(0, 2, 26, 0, 2, 24, 26),
        subject = c(NA, NA, NA, "NA", "NA", "NA", "NA")
      ),
      row.names = c(1:2, 4:8)
    )
  )
})

test_that("clean_conc_blq_by_profile handles degenerate inputs and invalid time.dose", {
  # Empty input preserves column types and factor levels
  subj_empty <- factor(character(0), levels = c("1", "2"))
  expect_equal(
    clean_conc_blq_by_profile(
      conc = numeric(0),
      time = numeric(0),
      time.dose = c(0, 24),
      groups = list(subject = subj_empty)
    ),
    data.frame(conc = numeric(0), time = numeric(0), subject = subj_empty)
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = numeric(0),
      time = numeric(0),
      time.dose = data.frame(subject = character(0), time = numeric(0)),
      groups = list(subject = subj_empty)
    ),
    data.frame(conc = numeric(0), time = numeric(0), subject = subj_empty)
  )
  # Single point, all-NA conc, all-zero conc, all-NA time in blq_dose_cuts
  expect_equal(
    clean_conc_blq_by_profile(conc = 0, time = 0, time.dose = c(0, 24)),
    data.frame(conc = 0, time = 0)
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = c(NA_real_, NA_real_),
      time = c(0, 24),
      time.dose = c(0, 24)
    ),
    data.frame(conc = numeric(0), time = numeric(0))
  )
  expect_equal(
    blq_dose_cuts(time = c(NA_real_, NA_real_), time.dose = c(0, 24)),
    numeric(0)
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = c(0, 50, 0, 60),
      time = c(0, 2, 24, 26),
      time.dose = data.frame(subject = c("1", "1"), time = c(NA, NA)),
      groups = list(subject = rep("1", 4))
    ),
    structure(
      data.frame(
        conc = c(0, 50, 60),
        time = c(0, 2, 26),
        subject = rep("1", 3)
      ),
      row.names = c(1L, 2L, 4L)
    )
  )

  # Invalid time.dose raises pknca_error_blq_time_dose_invalid
  expect_error(
    clean_conc_blq_by_profile(conc = 1, time = 0, time.dose = "bad"),
    class = "pknca_error_blq_time_dose_invalid"
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = numeric(0),
      time = numeric(0),
      time.dose = "bad"
    ),
    class = "pknca_error_blq_time_dose_invalid"
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = 1,
      time = 0,
      time.dose = data.frame(subject = "1"),
      groups = list(subject = "1")
    ),
    class = "pknca_error_blq_time_dose_invalid"
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = 1,
      time = 0,
      time.dose = data.frame(subject = "1", time = "bad"),
      groups = list(subject = "1")
    ),
    class = "pknca_error_blq_time_dose_invalid"
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = 1,
      time = 0,
      time.dose = data.frame(time = 0),
      groups = list(subject = "1")
    ),
    class = "pknca_error_blq_time_dose_invalid"
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = numeric(0),
      time = numeric(0),
      time.dose = data.frame(other = character(0), time = numeric(0)),
      groups = list(subject = character(0))
    ),
    class = "pknca_error_blq_time_dose_invalid"
  )
})

test_that("clean_conc_blq_by_profile shares predose samples across adjacent doses except post-bolus IV samples", {
  # A positive predose sample at a dose time starts the next dose's profile, so
  # a BLQ immediately after the dose is "middle" and dropped under default rules.
  conc_trough <- c(0, 10, 4, 2, 0, 12, 6)
  time_trough <- c(0, 1, 4, 12, 12.5, 13, 14)
  for (rt in c("extravascular", "intravascular")) {
    expect_equal(
      clean_conc_blq_by_profile(
        conc = conc_trough,
        time = time_trough,
        time.dose = c(0, 12),
        route = rt,
        duration.dose = 0
      ),
      structure(
        data.frame(conc = conc_trough[-5L], time = time_trough[-5L]),
        row.names = c(1:4, 6:7)
      ),
      info = rt
    )
  }

  # After an IV bolus, a sample at the dose time strictly above the next cleaned
  # sample counts only for the new dose, so a trailing zero of the earlier dose
  # stays "last" and is kept.
  conc_iv_post <- c(10, 8, 4, 0, 15, 10, 6)
  time_iv_post <- c(0, 1, 4, 8, 12, 12.5, 13)
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_iv_post,
      time = time_iv_post,
      time.dose = c(0, 12),
      route = "intravascular",
      duration.dose = 0
    ),
    data.frame(conc = conc_iv_post, time = time_iv_post)
  )

  # Same concentrations for extravascular, an IV infusion (duration > 0), or
  # unknown duration (NA): the sample at 12 is predose and drops (8, 0) as middle.
  expected_dropped_8 <- structure(
    data.frame(conc = conc_iv_post[-4L], time = time_iv_post[-4L]),
    row.names = c(1:3, 5:7)
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_iv_post,
      time = time_iv_post,
      time.dose = c(0, 12),
      route = "extravascular",
      duration.dose = 0
    ),
    expected_dropped_8
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_iv_post,
      time = time_iv_post,
      time.dose = c(0, 12),
      route = "intravascular",
      duration.dose = 1
    ),
    expected_dropped_8
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_iv_post,
      time = time_iv_post,
      time.dose = c(0, 12),
      route = "intravascular",
      duration.dose = NA_real_
    ),
    expected_dropped_8
  )

  # IV bolus with sample at dose time equal to or below the next sample is
  # predose and counts for both doses (dropping (8, 0) as middle).
  for (c12 in c(10, 5)) {
    conc_le <- c(10, 8, 4, 0, c12, 10, 6)
    expect_equal(
      clean_conc_blq_by_profile(
        conc = conc_le,
        time = time_iv_post,
        time.dose = c(0, 12),
        route = "intravascular",
        duration.dose = 0
      ),
      structure(
        data.frame(conc = conc_le[-4L], time = time_iv_post[-4L]),
        row.names = c(1:3, 5:7)
      ),
      info = paste("c12 =", c12)
    )
  }

  # IV bolus with a measured BLQ right after the dose: post-bolus is decided on
  # measured values (BLQ = 0), so (12, 10) exceeds both (8, 0) and (12.5, 0)
  # and belongs to dose 2, keeping (8, 0) as trailing BLQ of dose 1 while
  # dropping (12.5, 0) as middle BLQ of dose 2.
  conc_mid_blq <- c(10, 8, 4, 0, 10, 0, 30, 20)
  time_mid_blq <- c(0, 1, 4, 8, 12, 12.5, 13, 14)
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_mid_blq,
      time = time_mid_blq,
      time.dose = c(0, 12),
      route = "intravascular",
      duration.dose = 0
    ),
    structure(
      data.frame(conc = conc_mid_blq[-6L], time = time_mid_blq[-6L]),
      row.names = c(1:5, 7:8)
    )
  )

  # Three IV bolus doses processed right-to-left: dose 3 at 24 has post-bolus
  # (24, 15) > (25, 10), keeping (12.5, 0) as last of dose 2 so (12, 10) > 0 is
  # also post-bolus and keeps (8, 0) as last of dose 1.
  conc_3iv <- c(10, 8, 4, 0, 10, 0, 15, 10)
  time_3iv <- c(0, 1, 4, 8, 12, 12.5, 24, 25)
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_3iv,
      time = time_3iv,
      time.dose = c(0, 12, 24),
      route = "intravascular",
      duration.dose = 0
    ),
    data.frame(conc = conc_3iv, time = time_3iv)
  )

  # NULL duration.dose defaults to 0; invalid route/duration.dose lengths error.
  expect_equal(
    clean_conc_blq_by_profile(
      conc = conc_iv_post,
      time = time_iv_post,
      time.dose = c(0, 12),
      route = "intravascular",
      duration.dose = NULL
    ),
    data.frame(conc = conc_iv_post, time = time_iv_post)
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = conc_iv_post,
      time = time_iv_post,
      time.dose = c(0, 12),
      route = c("intravascular", "intravascular", "intravascular"),
      duration.dose = 0
    ),
    class = "pknca_error_route_dose_length"
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = conc_iv_post,
      time = time_iv_post,
      time.dose = c(0, 12),
      route = "intravascular",
      duration.dose = c(0, 0, 0)
    ),
    class = "pknca_error_duration_dose_length"
  )
})

test_that("post_bolus_sample_mask identifies post-injection samples after cleaning and directly", {
  time_2d <- c(0, 2, 4, 20, 24, 26, 30)
  conc_zero <- c(100, 50, 25, 0, 90, 45, 20)
  conc_pos <- c(100, 50, 25, 4, 90, 45, 20)
  doses <- c(0, 24)
  # Dose 1 at t = 0 is the earliest event (no earlier dose or sample), so only
  # dose 2 at t = 24 is marked post-bolus.
  expected_pb <- c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE)

  for (cc in list(conc_zero, conc_pos)) {
    cleaned <- clean_conc_blq_by_profile(
      conc = cc,
      time = time_2d,
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0
    )
    expect_equal(cleaned, data.frame(conc = cc, time = time_2d))
    expect_identical(
      post_bolus_sample_mask(
        conc = cleaned$conc,
        time = cleaned$time,
        time.dose = doses,
        route = "intravascular",
        duration.dose = 0
      ),
      expected_pb
    )
  }

  # Infusion and extravascular doses never mark samples as post-bolus
  expect_identical(
    post_bolus_sample_mask(
      conc = conc_pos,
      time = time_2d,
      time.dose = doses,
      route = "intravascular",
      duration.dose = 1
    ),
    rep(FALSE, length(time_2d))
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = conc_pos,
      time = time_2d,
      time.dose = doses,
      route = "extravascular",
      duration.dose = 0
    ),
    rep(FALSE, length(time_2d))
  )

  # Mixed routes/durations: bolus at 0 (earliest event), infusion at 24 -> none
  expect_identical(
    post_bolus_sample_mask(
      conc = conc_pos,
      time = time_2d,
      time.dose = doses,
      route = "intravascular",
      duration.dose = c(0, 1)
    ),
    rep(FALSE, length(time_2d))
  )

  # Dose without samples between two bolus doses still bounds the earlier dose
  expect_identical(
    post_bolus_sample_mask(
      conc = c(50, 80, 10),
      time = c(0, 10, 20),
      time.dose = c(0, 5, 10),
      route = "intravascular",
      duration.dose = 0,
      include_first = TRUE
    ),
    c(FALSE, TRUE, FALSE)
  )
  # When the earlier dose's sample is higher, the sample at 10 stays predose
  expect_identical(
    post_bolus_sample_mask(
      conc = c(100, 50, 10),
      time = c(0, 10, 20),
      time.dose = c(0, 5, 10),
      route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE, FALSE)
  )

  # Predose sample before the first IV bolus dose
  expect_identical(
    post_bolus_sample_mask(
      conc = c(0, 100, 50),
      time = c(-1, 0, 1),
      time.dose = 0,
      route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, TRUE, FALSE)
  )

  # Tied times: two nonzero concentrations at a bolus dose are ambiguous (FALSE)
  expect_identical(
    post_bolus_sample_mask(
      conc = c(100, 90, 80, 40),
      time = c(0, 12, 12, 14),
      time.dose = c(0, 12),
      route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE, FALSE, FALSE)
  )

  # Predose sample at bolus time (<= next sample) is not post-bolus
  conc_predose <- c(10, 50, 25, 4, 45, 45, 20)
  expect_identical(
    post_bolus_sample_mask(
      conc = conc_predose,
      time = time_2d,
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0
    ),
    rep(FALSE, length(time_2d))
  )

  # Backwards propagation: when dose 1 has no sample in (0, 24), post-bolus
  # (24, 90) (above both 50 and 45) is excluded from dose 1, so (0, 50) has no
  # next sample; when dose 1's sample is higher (100 > 90), (24, 90) stays predose
  expect_identical(
    post_bolus_sample_mask(
      conc = c(50, 90, 45),
      time = c(0, 24, 26),
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0,
      include_first = TRUE
    ),
    c(FALSE, TRUE, FALSE)
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = c(100, 90, 45),
      time = c(0, 24, 26),
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE, FALSE)
  )

  # Unsorted input preserves input row order
  perm <- c(5L, 2L, 7L, 1L, 4L, 6L, 3L)
  expect_identical(
    post_bolus_sample_mask(
      conc = conc_pos[perm],
      time = time_2d[perm],
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0
    ),
    expected_pb[perm]
  )

  # Single dose at earliest sample (no earlier dose or sample -> FALSE)
  expect_identical(
    post_bolus_sample_mask(
      conc = c(100, 50),
      time = c(0, 2),
      time.dose = 0,
      route = "intravascular",
      duration.dose = NULL
    ),
    c(FALSE, FALSE)
  )

  # Invalid route or duration.dose length aborts rather than returning FALSE
  expect_error(
    post_bolus_sample_mask(
      conc = conc_pos, time = time_2d, time.dose = doses,
      route = rep("intravascular", 3L), duration.dose = 0
    ),
    class = "pknca_error_route_dose_length"
  )
  expect_error(
    post_bolus_sample_mask(
      conc = conc_pos, time = time_2d, time.dose = doses,
      route = "intravascular", duration.dose = c(0, 0, 0)
    ),
    class = "pknca_error_duration_dose_length"
  )
  expect_error(
    blq_iv_bolus_times(c(0, 24), route = character(0)),
    class = "pknca_error_route_dose_length"
  )
  expect_error(
    blq_iv_bolus_times(c(0, 24), route = "intravascular", duration.dose = numeric(0)),
    class = "pknca_error_duration_dose_length"
  )

  # Degenerate inputs for group_post_bolus_times()
  expect_identical(group_post_bolus_times(NULL, NULL), numeric(0))
  expect_identical(
    group_post_bolus_times(
      data.frame(conc = numeric(0), time = numeric(0)),
      data.frame(time = c(0, 24), route = "intravascular", duration = 0)
    ),
    numeric(0)
  )
  expect_identical(
    group_post_bolus_times(
      data.frame(conc = c(NA_real_, NA_real_), time = c(NA_real_, NA_real_)),
      data.frame(time = c(0, 24), route = "intravascular", duration = 0)
    ),
    numeric(0)
  )
  expect_identical(
    group_post_bolus_times(
      data.frame(conc = 100, time = 0),
      data.frame(time = 0, route = "intravascular", duration = 0)
    ),
    numeric(0)
  )

  # Degenerate inputs: empty, all-NA, partial-NA time, single point, NULL args
  expect_identical(
    post_bolus_sample_mask(
      conc = numeric(0),
      time = numeric(0),
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0
    ),
    logical(0)
  )
  expect_identical(
    clean_conc_blq_by_profile(
      conc = numeric(0),
      time = numeric(0),
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0
    ),
    data.frame(conc = numeric(0), time = numeric(0))
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = c(NA_real_, NA_real_),
      time = c(NA_real_, NA_real_),
      time.dose = doses,
      route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE)
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = c(100, 50),
      time = c(0, NA_real_),
      time.dose = 0,
      route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE)
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = 100,
      time = 0,
      time.dose = 0,
      route = "intravascular",
      duration.dose = 0
    ),
    FALSE
  )
  expect_identical(
    post_bolus_sample_mask(conc = conc_pos, time = time_2d, time.dose = NULL),
    rep(FALSE, length(time_2d))
  )
})

test_that("group_post_bolus_times includes the first IV bolus dose while post_bolus_sample_mask defaults to skipping it", {
  d_conc <- data.frame(conc = c(90, 60, 40, 18), time = c(0, 1, 2, 4))
  d_dose <- data.frame(time = 0, route = "intravascular", duration = 0)

  # Interval rule includes the first IV bolus when C(0) > C(1)
  expect_identical(group_post_bolus_times(d_conc, d_dose), 0)
  expect_identical(
    post_bolus_sample_mask(
      conc = d_conc$conc, time = d_conc$time, time.dose = 0,
      route = "intravascular", duration.dose = 0, include_first = TRUE
    ),
    c(TRUE, FALSE, FALSE, FALSE)
  )
  # Cleaning and interpolation default (include_first = FALSE) keeps the exception
  expect_identical(
    post_bolus_sample_mask(
      conc = d_conc$conc, time = d_conc$time, time.dose = 0,
      route = "intravascular", duration.dose = 0
    ),
    c(FALSE, FALSE, FALSE, FALSE)
  )

  # Trough at first bolus (<= next sample), infusion, and oral give numeric(0)
  d_trough <- data.frame(conc = c(50, 60, 40, 18), time = c(0, 1, 2, 4))
  expect_identical(group_post_bolus_times(d_trough, d_dose), numeric(0))
  expect_identical(
    group_post_bolus_times(
      d_conc, data.frame(time = 0, route = "intravascular", duration = 1)
    ),
    numeric(0)
  )
  expect_identical(
    group_post_bolus_times(
      d_conc, data.frame(time = 0, route = "extravascular", duration = 0)
    ),
    numeric(0)
  )

  # Measured BLQ (0) after first bolus counts as 0: both 90 > 0 and 50 > 0
  expect_identical(
    group_post_bolus_times(
      data.frame(conc = c(90, 0, 60, 18), time = c(0, 1, 2, 4)), d_dose
    ),
    0
  )
  expect_identical(
    group_post_bolus_times(
      data.frame(conc = c(50, 0, 60, 18), time = c(0, 1, 2, 4)), d_dose
    ),
    0
  )
})

test_that("clean.conc.blq preserves extra columns, row names, named vectors, and types", {
  # Named conc vector falls through to data.frame() and preserves row names
  c_named <- c(a = 0, b = 10, c = 0, d = 5)
  res_named <- clean.conc.blq(c_named, 0:3)
  expect_identical(
    res_named,
    data.frame(conc = c_named, time = 0:3)[c(1L, 2L, 4L), , drop = FALSE]
  )
  expect_identical(rownames(res_named), c("a", "b", "d"))

  # Extra columns (including factor and recycled scalar) and integer row names
  fac <- factor(c("x", "y", "x", "y"), levels = c("x", "y", "z"))
  res_extra <- clean.conc.blq(
    c(0L, 10L, 0L, 5L), 0:3, f = fac, flag = TRUE, conc.blq = 0.5
  )
  expect_identical(
    res_extra,
    data.frame(conc = c(0.5, 10, 0.5, 5), time = 0:3, f = fac, flag = TRUE)
  )
  res_drop <- clean.conc.blq(
    c(0L, 10L, 0L, 5L), 0:3, f = fac, flag = TRUE
  )
  expect_identical(
    res_drop,
    data.frame(conc = c(0L, 10L, 0L, 5L), time = 0:3, f = fac, flag = TRUE)[
      c(1L, 2L, 4L), , drop = FALSE
    ]
  )
  expect_identical(attr(res_drop, "row.names"), c(1L, 2L, 4L))

  # Empty and all-dropped keep exact data.frame structure and row names
  expect_identical(
    clean.conc.blq(numeric(0), numeric(0), check = FALSE),
    data.frame(conc = numeric(0), time = numeric(0))
  )
  expect_identical(
    clean.conc.blq(c(0, 0), c(0, 1), conc.blq = "drop"),
    data.frame(conc = c(0, 0), time = c(0, 1))[logical(0), , drop = FALSE]
  )

  # Integer conc promotes to double when conc.na or conc.blq has a double rule
  # even if no NA or BLQ row is modified, matching clean.conc.na().
  expect_identical(
    typeof(clean.conc.blq(1:3, 1:3, conc.na = 0)$conc),
    "double"
  )
  expect_identical(
    typeof(clean.conc.blq(integer(0), numeric(0), conc.na = 0, check = FALSE)$conc),
    "double"
  )
  expect_identical(
    typeof(clean.conc.blq(1:3, 1:3, conc.blq = 0.5)$conc),
    "double"
  )
  expect_identical(
    typeof(clean.conc.blq(
      1:3, 1:3, conc.blq = list(first = 0.5, middle = "drop", last = "keep")
    )$conc),
    "double"
  )
  expect_identical(
    typeof(clean.conc.blq(integer(0), numeric(0), conc.blq = 0.5, check = FALSE)$conc),
    "integer"
  )
  expect_identical(
    typeof(clean.conc.blq(1:3, 1:3, conc.blq = "drop", conc.na = "drop")$conc),
    "integer"
  )
})

test_that("group_post_bolus_times skips collection data and post_bolus_sample_mask honors precomputed times", {
  d_dose <- data.frame(time = c(0, 24), route = "intravascular", duration = 0)
  d_base <- data.frame(
    conc = c(50, 20, 10, 15, 3),
    time = c(0, 6, 12, 24, 36)
  )
  expect_identical(group_post_bolus_times(d_base, d_dose), c(0, 24))
  # Monotonically falling profile keeps (24, 5) as predose (5 <= 10)
  d_fall <- data.frame(
    conc = c(50, 20, 10, 5, 3),
    time = c(0, 6, 12, 24, 36)
  )
  expect_identical(group_post_bolus_times(d_fall, d_dose), 0)

  # Volume (including 0) or positive duration marks collection data -> none
  expect_identical(
    group_post_bolus_times(cbind(d_base, volume = 100), d_dose),
    numeric(0)
  )
  expect_identical(
    group_post_bolus_times(cbind(d_base, volume = c(NA, 0, NA, NA, NA)), d_dose),
    numeric(0)
  )
  expect_identical(
    group_post_bolus_times(cbind(d_base, duration = c(6, 6, 12, 12, 12)), d_dose),
    numeric(0)
  )
  expect_identical(
    group_post_bolus_times(
      d_base, d_dose, data_sparse_conc = cbind(d_base, volume = 100)
    ),
    numeric(0)
  )
  # All-NA volume and zero duration are point-in-time samples
  expect_identical(
    group_post_bolus_times(cbind(d_base, volume = NA_real_, duration = 0), d_dose),
    c(0, 24)
  )

  # Precomputed post_bolus_times overrides concentration comparison
  expect_identical(
    post_bolus_sample_mask(
      conc = c(10, 5, 2.5, 2, 8, 4.5, 2),
      time = c(0, 2, 4, 20, 24, 26, 30),
      time.dose = c(0, 24), route = "intravascular", duration.dose = 0,
      post_bolus_times = 0
    ),
    rep(FALSE, 7L)
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = c(10, 5, 2.5, 2, 8, 4.5, 2),
      time = c(0, 2, 4, 20, 24, 26, 30),
      time.dose = c(0, 24), route = "intravascular", duration.dose = 0,
      include_first = TRUE, post_bolus_times = 0
    ),
    c(TRUE, rep(FALSE, 6L))
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = numeric(0), time = numeric(0),
      time.dose = c(0, 24), route = "intravascular", duration.dose = 0,
      post_bolus_times = 24
    ),
    logical(0)
  )
  expect_identical(
    post_bolus_sample_mask(
      conc = c(10, 5), time = c(0, 24),
      time.dose = numeric(0), route = "intravascular", duration.dose = 0,
      post_bolus_times = 24
    ),
    c(FALSE, FALSE)
  )
})

test_that("post_bolus_sample_mask requires concentration strictly above both neighbors", {
  doses <- c(0, 24)
  d_dose <- data.frame(time = doses, route = "intravascular", duration = 0)

  # Falling metabolite sharing parent IV bolus doses: 14 < 20 stays predose
  t_met <- c(0, 1, 4, 12, 24, 24.5, 30)
  c_met <- c(0, 5, 12, 20, 14, 13.5, 17)
  expect_identical(
    post_bolus_sample_mask(
      c_met, t_met, time.dose = doses, route = "intravascular",
      duration.dose = 0, include_first = TRUE
    ),
    rep(FALSE, length(t_met))
  )
  expect_identical(
    group_post_bolus_times(data.frame(conc = c_met, time = t_met), d_dose),
    numeric(0)
  )

  # Drug after a bolus: sample above both neighbors (95 > 20 and 95 > 60)
  c_drug <- c(100, 80, 50, 20, 95, 60, 30)
  expect_identical(
    post_bolus_sample_mask(
      c_drug, t_met, time.dose = doses, route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE)
  )
  expect_identical(
    group_post_bolus_times(data.frame(conc = c_drug, time = t_met), d_dose),
    c(0, 24)
  )

  # Sample strictly above next and equal to previous is not post-bolus
  c_eq <- c(0, 5, 12, 14, 14, 13.5, 10)
  expect_identical(
    post_bolus_sample_mask(
      c_eq, t_met, time.dose = doses, route = "intravascular",
      duration.dose = 0, include_first = TRUE
    ),
    rep(FALSE, length(t_met))
  )
  expect_identical(
    group_post_bolus_times(data.frame(conc = c_eq, time = t_met), d_dose),
    numeric(0)
  )

  # No previous measured sample (earliest sample or only NA before bolus):
  # only the next sample decides
  expect_identical(
    post_bolus_sample_mask(
      c(90, 60), c(0, 1), time.dose = 0, route = "intravascular",
      duration.dose = 0, include_first = TRUE
    ),
    c(TRUE, FALSE)
  )
  expect_identical(
    post_bolus_sample_mask(
      c(NA_real_, 90, 60), c(-2, 0, 1), time.dose = 0, route = "intravascular",
      duration.dose = 0, include_first = TRUE
    ),
    c(FALSE, TRUE, FALSE)
  )
  expect_identical(
    post_bolus_sample_mask(
      c(90, 90, 60), c(-2, 0, 1), time.dose = 0, route = "intravascular",
      duration.dose = 0, include_first = TRUE
    ),
    c(FALSE, FALSE, FALSE)
  )

  # Larger earlier dose whose sample is higher keeps the later bolus sample as
  # predose
  t_hi <- c(0, 4, 12, 20, 24, 26, 30)
  c_hi <- c(500, 300, 180, 120, 95, 60, 30)
  expect_identical(
    post_bolus_sample_mask(
      c_hi, t_hi, time.dose = doses, route = "intravascular",
      duration.dose = 0
    ),
    rep(FALSE, length(t_hi))
  )
  expect_identical(
    group_post_bolus_times(data.frame(conc = c_hi, time = t_hi), d_dose),
    0
  )

  # NA is skipped on both sides; BLQ counts as 0
  t_nb <- c(0, 12, 20, 24, 24.5, 25)
  c_na_hi <- c(0, 20, NA_real_, 14, 13.5, 10)
  expect_identical(
    post_bolus_sample_mask(
      c_na_hi, t_nb, time.dose = doses, route = "intravascular",
      duration.dose = 0
    ),
    rep(FALSE, length(t_nb))
  )
  expect_identical(
    group_post_bolus_times(data.frame(conc = c_na_hi, time = t_nb), d_dose),
    numeric(0)
  )
  # Even with conc.na = 0, NA at 20 h is skipped when deciding post-bolus, so
  # 14 < 20 stays predose and (20, 0) becomes a middle BLQ that default rules drop
  expect_equal(
    clean_conc_blq_by_profile(
      c_na_hi, t_nb, time.dose = doses, route = "intravascular",
      duration.dose = 0, conc.na = 0
    ),
    structure(
      data.frame(conc = c(0, 20, 14, 13.5, 10), time = t_nb[-3L]),
      row.names = c(1:2, 4:6)
    )
  )
  c_na_lo <- c(0, 5, NA_real_, 14, NA_real_, 13.5)
  expect_identical(
    post_bolus_sample_mask(
      c_na_lo, t_nb, time.dose = doses, route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE, FALSE, TRUE, FALSE, FALSE)
  )
  expect_identical(
    group_post_bolus_times(data.frame(conc = c_na_lo, time = t_nb), d_dose),
    24
  )
  # BLQ (0) immediately before bolus counts as 0: 14 > 0 and 14 > 13.5 -> post-bolus,
  # and clean_conc_blq_by_profile keeps (20, 0) as trailing BLQ of dose 1
  c_blq_prev <- c(100, 20, 0, 14, 13.5, 10)
  expect_identical(
    clean_conc_blq_by_profile(
      c_blq_prev, t_nb, time.dose = doses, route = "intravascular",
      duration.dose = 0
    ),
    data.frame(conc = c_blq_prev, time = t_nb)
  )
  expect_identical(
    group_post_bolus_times(data.frame(conc = c_blq_prev, time = t_nb), d_dose),
    c(0, 24)
  )
  # Under conc.blq = "drop", (20, 0) is still counted as 0 for the decision
  # (post-bolus at 24) and dropped during cleaning
  expect_equal(
    clean_conc_blq_by_profile(
      c_blq_prev, t_nb, time.dose = doses, route = "intravascular",
      duration.dose = 0, conc.blq = "drop"
    ),
    structure(
      data.frame(conc = c_blq_prev[-3L], time = t_nb[-3L]),
      row.names = c(1:2, 4:6)
    )
  )
  # Falling metabolite with a middle BLQ before dose 2: (24, 14) stays predose
  # because (12, 20) > 14, so (4, 0) is dropped as middle BLQ
  t_mblq <- c(0, 4, 12, 20, 24, 24.5)
  c_mblq <- c(10, 0, 20, NA_real_, 14, 13.5)
  expect_equal(
    clean_conc_blq_by_profile(
      c_mblq, t_mblq, time.dose = doses, route = "intravascular",
      duration.dose = 0
    ),
    structure(
      data.frame(conc = c(10, 20, 14, 13.5), time = c(0, 12, 24, 24.5)),
      row.names = c(1L, 3L, 5L, 6L)
    )
  )

  # Degenerate inputs for is_post_bolus_at_dose()
  expect_false(is_post_bolus_at_dose(numeric(0), numeric(0), d = 0))
  expect_false(is_post_bolus_at_dose(10, 0, d = 0))
  expect_false(is_post_bolus_at_dose(c(NA_real_, NA_real_), c(0, 1), d = 0))
  expect_false(is_post_bolus_at_dose(c(0, 5), c(0, 1), d = 0))
  expect_false(is_post_bolus_at_dose(c(10, 10, 5), c(0, 0, 1), d = 0))
})

test_that("blq_group_doses matches group keys by value across types and NA", {
  # Integer against double (including values where as.character() uses
  # scientific notation for double: 200000L -> "200000" vs 200000 -> "2e+05")
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = rep(200000, 3), time = c(0, 24, 48)),
      groups = list(subject = rep(200000L, 5)),
      rows_by_group = list(1:5)
    ),
    list(c(0, 24, 48))
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = rep(200000L, 3), time = c(0, 24, 48)),
      groups = list(subject = rep(200000, 5)),
      rows_by_group = list(1:5)
    ),
    list(c(0, 24, 48))
  )

  # Factor against character, character against factor, factor against factor
  # with different level orders, and factor against integer
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = c("a", "a", "b"), time = c(0, 24, 12)),
      groups = list(
        subject = factor(c("a", "a", "b", "b"), levels = c("b", "a"))
      ),
      rows_by_group = list(1:2, 3:4)
    ),
    list(c(0, 24), 12)
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(
        subject = factor(c("a", "a", "b"), levels = c("b", "a")),
        time = c(0, 24, 12)
      ),
      groups = list(subject = c("a", "a", "b", "b")),
      rows_by_group = list(1:2, 3:4)
    ),
    list(c(0, 24), 12)
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(
        subject = factor(c("b", "a", "a"), levels = c("b", "a", "c")),
        time = c(12, 0, 24)
      ),
      groups = list(
        subject = factor(c("a", "a", "b", "b"), levels = c("a", "b"))
      ),
      rows_by_group = list(1:2, 3:4)
    ),
    list(c(0, 24), 12)
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = c(10L, 10L, 20L), time = c(0, 24, 12)),
      groups = list(
        subject = factor(c("10", "10", "20", "20"), levels = c("20", "10"))
      ),
      rows_by_group = list(1:2, 3:4)
    ),
    list(c(0, 24), 12)
  )

  # Character against character and character against integer
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = c("S1", "S1", "S2"), time = c(0, 24, 6)),
      groups = list(subject = c("S1", "S1", "S2")),
      rows_by_group = list(1:2, 3L)
    ),
    list(c(0, 24), 6)
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = rep("200000", 2), time = c(0, 24)),
      groups = list(subject = rep(200000L, 3)),
      rows_by_group = list(1:3)
    ),
    list(c(0, 24))
  )

  # NA matches NA across types, and stays distinct from literal "NA"
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(
        subject = c(NA_real_, NA_real_, 200000),
        time = c(0, 24, 12)
      ),
      groups = list(subject = c(NA_integer_, NA_integer_, 200000L)),
      rows_by_group = list(1:2, 3L)
    ),
    list(c(0, 24), 12)
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(
        subject = c(NA_character_, "NA", "NA"),
        time = c(6, 0, 24)
      ),
      groups = list(subject = c(NA_character_, "NA", "NA")),
      rows_by_group = list(1L, 2:3)
    ),
    list(6, c(0, 24))
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = c("NA", "NA"), time = c(0, 24)),
      groups = list(subject = c(NA_character_, NA_character_)),
      rows_by_group = list(1:2)
    ),
    list(numeric(0))
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(
        subject = c(NA_character_, "a"),
        time = c(0, 24)
      ),
      groups = list(subject = factor(c(NA, "a"))),
      rows_by_group = list(1L, 2L)
    ),
    list(0, 24)
  )

  # Multi-column keys (subject + treatment) and unmatched combinations
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(
        subject = c(200000, 200000, 200000, 300000),
        treatment = c("A", "A", "B", "A"),
        time = c(0, 24, 12, 48)
      ),
      groups = list(
        subject = c(200000L, 200000L, 300000L),
        treatment = factor(c("A", "A", "B"), levels = c("B", "A"))
      ),
      rows_by_group = list(1:2, 3L)
    ),
    list(c(0, 24), numeric(0))
  )

  # Empty time.dose table and unmatched doses return empty numeric vectors
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = numeric(0), time = numeric(0)),
      groups = list(subject = c(200000L, 300000L)),
      rows_by_group = list(1L, 2L)
    ),
    list(numeric(0), numeric(0))
  )
  expect_equal(
    blq_group_doses(
      time.dose = data.frame(subject = 999999, time = 0),
      groups = list(subject = 200000L),
      rows_by_group = list(1L)
    ),
    list(numeric(0))
  )
})

test_that("post-bolus detection matches rounded times and keeps exact-match precedence", {
  t_noisy <- 0.1 + 0.2
  conc_base <- c(100, 80, 60, 40, 95, 70, 50)
  vals <- c(0.3, t_noisy)
  for (ts in vals) {
    for (td in vals) {
      d_conc <- data.frame(
        conc = conc_base,
        time = c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5)
      )
      d_dose <- data.frame(
        time = c(0, td),
        route = "intravascular",
        duration = 0
      )
      expect_identical(
        group_post_bolus_times(d_conc, d_dose),
        c(0, td)
      )
      expect_identical(
        post_bolus_sample_mask(
          conc = d_conc$conc,
          time = d_conc$time,
          time.dose = d_dose$time,
          route = "intravascular",
          duration.dose = 0
        ),
        c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE)
      )
    }
  }

  # BLQ before a post-bolus sample stays trailing BLQ even when sample time
  # (0.3) is strictly below rounded bolus time (0.1 + 0.2).
  cleaned_rev <- clean_conc_blq_by_profile(
    conc = c(100, 0, 95, 70),
    time = c(0, 0.2, 0.3, 0.4),
    time.dose = c(0, t_noisy),
    route = "intravascular",
    duration.dose = 0
  )
  expect_identical(
    cleaned_rev,
    data.frame(conc = c(100, 0, 95, 70), time = c(0, 0.2, 0.3, 0.4))
  )

  # Two distinct samples within tolerance: exact match wins.
  # Exact 0.3 is predose (20 < 40 and 20 < 95); 0.3 + 1e-9 stays after bolus.
  d_two_predose <- data.frame(
    conc = c(100, 40, 20, 95, 70),
    time = c(0, 0.2, 0.3, 0.3 + 1e-9, 0.4)
  )
  d_dose_exact <- data.frame(
    time = c(0, 0.3),
    route = "intravascular",
    duration = 0
  )
  expect_identical(group_post_bolus_times(d_two_predose, d_dose_exact), 0)
  expect_identical(
    post_bolus_sample_mask(
      conc = d_two_predose$conc,
      time = d_two_predose$time,
      time.dose = c(0, 0.3),
      route = "intravascular",
      duration.dose = 0
    ),
    rep(FALSE, 5L)
  )

  # Exact 0.3 is post-bolus (95 > 20 and 95 > 70); 0.3 - 1e-9 stays predose.
  d_two_pb <- data.frame(
    conc = c(100, 40, 20, 95, 70),
    time = c(0, 0.2, 0.3 - 1e-9, 0.3, 0.4)
  )
  expect_identical(group_post_bolus_times(d_two_pb, d_dose_exact), c(0, 0.3))
  expect_identical(
    post_bolus_sample_mask(
      conc = d_two_pb$conc,
      time = d_two_pb$time,
      time.dose = c(0, 0.3),
      route = "intravascular",
      duration.dose = 0
    ),
    c(FALSE, FALSE, FALSE, TRUE, FALSE)
  )

  # Sparse data: replicates snap independently within subject and pool at bolus.
  d_sparse_mixed <- data.frame(
    subject = rep(1:3, each = 7L),
    time = c(
      0, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5,
      0, 0.05, 0.1, 0.2, t_noisy, 0.4, 0.5,
      0, 0.05, 0.1, 0.2, t_noisy, 0.4, 0.5
    ),
    conc = c(
      conc_base - 1,
      conc_base,
      conc_base + 1
    )
  )
  d_mean_raw <- sparse_mean_profile(d_sparse_mixed)
  expect_identical(
    group_post_bolus_times(
      data_conc = d_mean_raw,
      data_dose = d_dose_exact,
      data_sparse_conc = d_sparse_mixed
    ),
    c(0, 0.3)
  )
})

test_that("clean.conc.blq() and grouped path honor options$first.tmax over global", {
  local_pknca_options(.default = TRUE)

  time <- c(0, 1, 2, 3, 4, 6, 8, 12)
  conc <- c(0, 5, 0, 5, 2.5, 1.25, 0.6, 0.15)
  rule <- list(before.tmax = 0.5, after.tmax = 2)
  expected_true <- data.frame(
    conc = c(0.5, 5, 2, 5, 2.5, 1.25, 0.6, 0.15),
    time = time
  )
  expected_false <- data.frame(
    conc = c(0.5, 5, 0.5, 5, 2.5, 1.25, 0.6, 0.15),
    time = time
  )

  for (glob in c(TRUE, FALSE)) {
    PKNCA.options(first.tmax = glob)

    res_true <- clean.conc.blq(
      conc = conc,
      time = time,
      conc.blq = rule,
      options = list(first.tmax = TRUE)
    )
    res_false <- clean.conc.blq(
      conc = conc,
      time = time,
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    )
    res_default <- clean.conc.blq(
      conc = conc,
      time = time,
      conc.blq = rule
    )
    expect_equal(res_true, expected_true)
    expect_equal(res_false, expected_false)
    expect_equal(res_default, if (glob) expected_true else expected_false)

    # Grouped path gives the same rows as the one-profile path for both values,
    # both for a single profile and across multiple groups/doses.
    grp_true <- clean_conc_blq_by_profile(
      conc = conc,
      time = time,
      time.dose = 0,
      conc.blq = rule,
      options = list(first.tmax = TRUE)
    )
    grp_false <- clean_conc_blq_by_profile(
      conc = conc,
      time = time,
      time.dose = 0,
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    )
    grp_default <- clean_conc_blq_by_profile(
      conc = conc,
      time = time,
      time.dose = 0,
      conc.blq = rule
    )
    expect_equal(grp_true, expected_true)
    expect_equal(grp_false, expected_false)
    expect_equal(grp_default, if (glob) expected_true else expected_false)

    multi_conc <- c(conc, conc)
    multi_time <- c(time, time)
    multi_subj <- rep(c("A", "B"), each = length(time))
    grp_multi_true <- clean_conc_blq_by_profile(
      conc = multi_conc,
      time = multi_time,
      groups = list(subject = multi_subj),
      conc.blq = rule,
      options = list(first.tmax = TRUE)
    )
    grp_multi_false <- clean_conc_blq_by_profile(
      conc = multi_conc,
      time = multi_time,
      groups = list(subject = multi_subj),
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    )
    expect_equal(
      grp_multi_true[, c("conc", "time")],
      rbind(expected_true, expected_true),
      ignore_attr = "row.names"
    )
    expect_equal(
      grp_multi_false[, c("conc", "time")],
      rbind(expected_false, expected_false),
      ignore_attr = "row.names"
    )
  }

  # Usual first/middle/last and scalar paths do not read or validate first.tmax;
  # before.tmax/after.tmax validates first.tmax from options.
  PKNCA.options(default = TRUE)
  expect_equal(
    clean.conc.blq(
      conc = conc,
      time = time,
      conc.blq = list(first = "keep", middle = "drop", last = "keep"),
      options = list(first.tmax = "not_a_flag")
    ),
    data.frame(conc = conc[-3L], time = time[-3L]),
    ignore_attr = "row.names"
  )
  expect_error(
    clean.conc.blq(
      conc = conc,
      time = time,
      conc.blq = rule,
      options = list(first.tmax = "not_a_flag")
    ),
    class = "pknca_error_first_tmax_not_logical"
  )
  expect_error(
    clean_conc_blq_by_profile(
      conc = conc,
      time = time,
      conc.blq = rule,
      options = list(first.tmax = "not_a_flag")
    ),
    class = "pknca_error_first_tmax_not_logical"
  )

  # Degenerate inputs (empty, all-NA, single point) with before.tmax/after.tmax
  res_empty <- NULL
  expect_warning(
    expect_warning(
      res_empty <- clean.conc.blq(
        conc = numeric(0),
        time = numeric(0),
        conc.blq = rule,
        options = list(first.tmax = FALSE)
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(res_empty, data.frame(conc = numeric(0), time = numeric(0)))
  expect_equal(
    clean_conc_blq_by_profile(
      conc = numeric(0),
      time = numeric(0),
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    ),
    data.frame(conc = numeric(0), time = numeric(0))
  )
  expect_equal(
    suppressWarnings(clean.conc.blq(
      conc = c(NA_real_, NA_real_),
      time = c(0, 1),
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    )),
    data.frame(conc = numeric(0), time = numeric(0))
  )
  expect_equal(
    clean.conc.blq(
      conc = 0,
      time = 1,
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    ),
    data.frame(conc = 2, time = 1)
  )
  expect_equal(
    clean.conc.blq(
      conc = 5,
      time = 1,
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    ),
    data.frame(conc = 5, time = 1)
  )
  expect_equal(
    clean_conc_blq_by_profile(
      conc = 0,
      time = 1,
      conc.blq = rule,
      options = list(first.tmax = FALSE)
    ),
    data.frame(conc = 2, time = 1)
  )

  # Explicit first.tmax in pk.calc.half.life() wins over options during BLQ
  # cleaning.
  hl_explicit_false <- NULL
  expect_warning(
    hl_explicit_false <- pk.calc.half.life(
      conc = c(0, 10, 0, 10, 2),
      time = c(0, 1, 2, 3, 4),
      conc.blq = list(before.tmax = 1, after.tmax = 5),
      allow.tmax.in.half.life = TRUE,
      first.tmax = FALSE,
      options = list(first.tmax = TRUE)
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  hl_explicit_true <- pk.calc.half.life(
    conc = c(0, 10, 0, 10, 2),
    time = c(0, 1, 2, 3, 4),
    conc.blq = list(before.tmax = 1, after.tmax = 5),
    allow.tmax.in.half.life = TRUE,
    first.tmax = TRUE,
    options = list(first.tmax = FALSE)
  )
  expect_identical(hl_explicit_false$tmax, 3)
  expect_true(is.na(hl_explicit_false$half.life))
  expect_identical(hl_explicit_true$tmax, 1)
  expect_true(is.finite(hl_explicit_true$half.life))
})
