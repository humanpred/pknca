test_that("pk.calc.auxc", {
  # Verify input checks

  expect_error(
    pk.calc.auxc(conc=1:2, time=0:1, interval=2:1, method="linear"),
    regexp="Assertion on 'interval' failed: Must be sorted."
  )
  expect_warning(
    pk.calc.auxc(conc=1:2, time=2:3, interval=c(1, 3),
                 method="linear"),
    regexp="Requesting an AUC range starting \\(1\\) before the first measurement \\(2\\) is not allowed",
    info="AUC should start at or after the first measurement and should be before the last measurement"
  )
  expect_warning(
    v1 <- pk.calc.auxc(
      conc=1:2, time=2:3, interval=c(1, 3),
      method="linear"),
    info="Starting before the beginning time returns NA (not an error)"
  )
  expect_equal(
    v1,
    structure(NA_real_, exclude = 'Requesting an AUC range starting (1) before the first measurement (2) is not allowed'),
    info="Starting before the beginning time returns NA (not an error)"
  )

  # All concentrations are NA, return NA
  expect_warning(
    v2 <- pk.calc.auxc(conc=c(NA, NA), time=2:3, interval=c(1, 3), method="linear"),
    regexp = "All concentration data are missing"
  )
  expect_equal(
    v2,
    structure(NA_real_, exclude="No data for AUC calculation"),
    info="All concentrations NA is NA"
  )
  # All concentrations are 0, return 0
  expect_equal(
    pk.calc.auxc(
      conc=c(0, 0), time=2:3, interval=c(2, 3),
      method="linear"
    ),
    structure(0, exclude="DO NOT EXCLUDE"),
    info="All zeros is zero"
  )
  # Concentrations mix 0 and NA, return 0
  expect_equal(
    pk.calc.auxc(
      conc=c(NA, 0, NA, 0, NA), time=2:6, interval=c(1, 3),
      method="linear"
    ),
    structure(0, exclude="DO NOT EXCLUDE"),
    info="Mixed zeros and NA is still zero."
  )
  # Invalid integration method
  expect_error(
    pk.calc.auxc(conc=c(NA, 0, NA), time=2:4, interval=c(1, 3),
                 method="foo"),
    info="Invalid integration methods are caught."
  )
})

test_that("pk.calc.auc: Linear AUC when the conc at the end of the interval is above LOQ", {
  # lambda.z is unused
  tests <- list(
    AUCinf = structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: linear"
    ),
    AUClast = structure(1.5, method = "AUC: linear"),
    AUCall = structure(1.5, method = "AUC: linear")
  )
  for (t in names(tests)) {
    # Note: using this structure ensures that there will not be
    # excessive warnings during testing.
    if (t == "AUCinf") {
      runner <- expect_warning
    } else {
      runner <- identity
    }
    runner(v1 <- pk.calc.auc(conc=c(0, 1, 1),
                             time=0:2,
                             interval=c(0, 2),
                             lambda.z=NA,
                             auc.type=t,
                             method="linear"))
    expect_equal(v1, tests[[t]], info=t)
  }
})

test_that("pk.calc.auc: Linear AUC when the conc at the end of the interval is BLQ, lambda.z missing", {
  # lambda.z is used to extrapolate to the end of the interval.
  # Since lambda.z is NA, the result is NA.
  tests <- list(
    AUCinf = structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: linear"
    ),
    AUClast = structure(0.5, method = "AUC: linear"),
    AUCall = structure(1, method = "AUC: linear")
  )
  for (t in names(tests)) {
    # Note: using this structure ensures that there will not be
    # excessive warnings during testing.
    if (t == "AUCinf") {
      runner <- expect_warning
    } else {
      runner <- identity
    }
    runner(v1 <- pk.calc.auc(conc=c(0, 1, 0),
                             time=0:2,
                             interval=c(0, 2),
                             lambda.z=NA,
                             auc.type=t,
                             method="linear"))
    expect_equal(v1, tests[[t]], info=t)
  }
})

test_that("pk.calc.auc: Linear AUC when the conc at the end of the interval is BLQ, lambda.z given", {
  # The same when lambda.z is given
  tests <- list(AUCinf=structure(1.5, method="AUC: linear"),
                AUClast=structure(0.5, method="AUC: linear"),
                AUCall=structure(1, method="AUC: linear"))
  for (t in names(tests)) {
    # Note: using this structure ensures that there will not be
    # excessive warnings during testing.
    if (t == "AUCinf") {
      runner <- expect_warning
    } else {
      runner <- identity
    }
    runner(v1 <- pk.calc.auc(conc=c(0, 1, 0),
                             time=0:2,
                             interval=c(0, 2),
                             lambda.z=1,
                             auc.type=t,
                             method="linear"))
    expect_equal(v1, tests[[t]], info=t)
  }
})

test_that("pk.calc.auc: Linear AUC when when there are multiple BLQ values at the end, lambda.z given", {
  tests <- list(AUCinf=structure(1.5, method="AUC: linear"),
                AUClast=structure(0.5, method="AUC: linear"),
                AUCall=structure(1, method="AUC: linear"))
  for (t in names(tests)) {
    # Note: using this structure ensures that there will not be
    # excessive warnings during testing.
    if (t == "AUCinf") {
      runner <- expect_warning
    } else {
      runner <- identity
    }
    runner(v1 <- pk.calc.auc(conc=c(0, 1, rep(0, 5)),
                             time=0:6,
                             interval=c(0, 6),
                             lambda.z=1,
                             auc.type=t,
                             method="linear"))
    expect_equal(v1, tests[[t]], info=t)
  }
})

test_that("pk.calc.auc: Confirm that center BLQ points are dropped, kept, or imputed correctly", {
  # Do this with both "linear" and "lin up/log down"
  tests <- list(
    "linear"=list(
      AUCinf=structure(1+1+0.5+1.5+1.5+1, method="AUC: linear"),
      AUClast=structure(1+1+0.5+1.5+1.5, method="AUC: linear"),
      AUCall=structure(1+1+0.5+1.5+1.5, method="AUC: linear")),
    "lin up/log down"=list(
      AUCinf=structure(1+1+0.5+1.5+1/log(2)+1, method="AUC: lin up/log down"),
      AUClast=structure(1+1+0.5+1.5+1/log(2), method="AUC: lin up/log down"),
      AUCall=structure(1+1+0.5+1.5+1/log(2), method="AUC: lin up/log down")))
  for (t in names(tests)) {
    for (n in names(tests[[t]])) {
      # Note: using this structure ensures that there will not be
      # excessive warnings during testing.
      if (n == "AUCinf") {
        runner <- expect_warning
      } else {
        runner <- identity
      }
      runner(v1 <- pk.calc.auc(conc=c(0, 2, 0, 1, 2, 1),
                               time=0:5,
                               interval=c(0, 5),
                               lambda.z=1,
                               auc.type=n,
                               conc.blq="keep",
                               method=t))
      expect_equal(v1, tests[[t]][[n]], info=paste(t, n))
    }
  }
})

test_that("pk.calc.auc: Confirm BLQ in the middle or end are calculated correctly", {
  # AUCall looks different when there are BLQs at the end
  tests <- list(
    "linear"=list(
      AUCinf=structure(1+1+0.5+1.5+1.5+1, method="AUC: linear"),
      AUClast=structure(1+1+0.5+1.5+1.5, method="AUC: linear"),
      AUCall=structure(1+1+0.5+1.5+1.5+0.5, method="AUC: linear")),
    "lin up/log down"=list(
      AUCinf=structure(1+1+0.5+1.5+1/log(2)+1, method="AUC: lin up/log down"),
      AUClast=structure(1+1+0.5+1.5+1/log(2), method="AUC: lin up/log down"),
      AUCall=structure(1+1+0.5+1.5+1/log(2)+0.5, method="AUC: lin up/log down")))
  for (t in names(tests)) {
    for (n in names(tests[[t]])) {
      # Note: using this structure ensures that there will not be
      # excessive warnings during testing.
      if (n == "AUCinf") {
        runner <- expect_warning
      } else {
        runner <- identity
      }
      runner(v1 <- pk.calc.auc(conc=c(0, 2, 0, 1, 2, 1, 0, 0),
                               time=0:7,
                               interval=c(0, 7),
                               lambda.z=1,
                               auc.type=n,
                               conc.blq="keep",
                               method=t))
      expect_equal(v1, tests[[t]][[n]], info=paste(t, n))
    }
  }

  # When BLQ in the middle and end are dropped, you get different
  # answers.  (Note that first BLQ dropping would cause errors due to
  # starting times differing, so not tested here.)
  tests <- list(
    "linear"=list(
      AUCinf=structure(1+3+1.5+1.5+1, method="AUC: linear"),
      AUClast=structure(1+3+1.5+1.5, method="AUC: linear"),
      AUCall=structure(1+3+1.5+1.5+0.5, method="AUC: linear")),
    "lin up/log down"=list(
      AUCinf=structure(1+2/log(2)+1.5+1/log(2)+1, method="AUC: lin up/log down"),
      AUClast=structure(1+2/log(2)+1.5+1/log(2), method="AUC: lin up/log down"),
      AUCall=structure(1+2/log(2)+1.5+1/log(2)+0.5, method="AUC: lin up/log down")))
  for (t in names(tests)) {
    for (n in names(tests[[t]])) {
      # Note: using this structure ensures that there will not be
      # excessive warnings during testing.
      if (n == "AUCinf") {
        runner <- expect_warning
      } else {
        runner <- identity
      }
      runner(v1 <- pk.calc.auc(conc=c(0, 2, 0, 1, 2, 1, 0, 0),
                               time=0:7,
                               interval=c(0, 7),
                               lambda.z=1,
                               auc.type=n,
                               conc.blq=list(
                                 first="keep",
                                 middle="drop",
                                 last="keep"),
                               method=t))
      expect_equal(v1,
                   tests[[t]][[n]],
                   info=paste(t, n))
    }
  }
})

test_that("pk.calc.auc: When AUCinf is requested with NA for lambda.z, the result is NA", {
  tests <- list(
    "linear"=list(
      AUCinf=structure(
        NA_real_,
        exclude="the half-life is NA",
        exclude_fallback=TRUE,
        method="AUC: linear"
      ),
      AUClast=structure(1+3+1.5+1.5, method="AUC: linear"),
      AUCall=structure(1+3+1.5+1.5+0.5, method="AUC: linear")),
    "lin up/log down"=list(
      AUCinf=structure(
        NA_real_,
        exclude="the half-life is NA",
        exclude_fallback=TRUE,
        method="AUC: lin up/log down"
      ),
      AUClast=structure(1+2/log(2)+1.5+1/log(2), method="AUC: lin up/log down"),
      AUCall=structure(1+2/log(2)+1.5+1/log(2)+0.5, method="AUC: lin up/log down")))
  for (t in names(tests)) {
    for (n in names(tests[[t]])) {
      # Note: using this structure ensures that there will not be
      # excessive warnings during testing.
      if (n == "AUCinf") {
        runner <- expect_warning
      } else {
        runner <- identity
      }
      runner(v1 <- pk.calc.auc(conc=c(0, 2, 0, 1, 2, 1, 0, 0),
                               time=0:7,
                               interval=c(0, 7),
                               lambda.z=NA,
                               auc.type=n,
                               conc.blq=list(
                                 first="keep",
                                 middle="drop",
                                 last="keep"),
                               method=t))
      expect_equal(v1,
                   tests[[t]][[n]],
                   info=paste(t, n))
    }
  }
})

# Test NA at the beginning is in "Confirm error with NA at the same time as
# the beginning of the interval" below

test_that("pk.calc.auc: Test NA at the end", {
  # Test NA at the end
  tests <- list(
    "linear"=list(
      AUCinf=structure(
        NA_real_,
        exclude="the half-life is NA",
        exclude_fallback=TRUE,
        method="AUC: linear"
      ),
      AUClast=structure(1+3+1.5+1.5, method="AUC: linear"),
      AUCall=structure(1+3+1.5+1.5+1, method="AUC: linear")),
    "lin up/log down"=list(
      AUCinf=structure(
        NA_real_,
        exclude="the half-life is NA",
        exclude_fallback=TRUE,
        method="AUC: lin up/log down"
      ),
      AUClast=structure(1+2/log(2)+1.5+1/log(2), method="AUC: lin up/log down"),
      AUCall=structure(1+2/log(2)+1.5+1/log(2)+1, method="AUC: lin up/log down")))
  for (t in names(tests))
    for (n in names(tests[[t]])) {
      # Note: using this structure ensures that there will not be
      # excessive warnings during testing.
      if (n == "AUCinf") {
        runner <- expect_warning
      } else {
        runner <- identity
      }
      runner(v1 <- pk.calc.auc(conc=c(0, 2, 0, 1, 2, 1, NA, 0),
                               time=0:7,
                               interval=c(0, 7),
                               lambda.z=NA,
                               auc.type=n,
                               conc.blq=list(
                                 first="keep",
                                 middle="drop",
                                 last="keep"),
                               method=t))
      expect_equal(v1,
                   tests[[t]][[n]],
                   info=paste(t, n))
    }
})

test_that("pk.calc.auc: interpolation of times within the time interval", {
  tests <- list(
    "linear"=list(
      AUCinf=structure(1+3+1.5+1.5+1, method="AUC: linear"),
      AUClast=structure(1+3+1.5+1.5, method="AUC: linear"),
      AUCall=structure(1+3+1.5+1.5+0.75, method="AUC: linear")),
    "lin up/log down"=list(
      AUCinf=structure(1+2/log(2)+1.5+1/log(2)+1, method="AUC: lin up/log down"),
      AUClast=structure(1+2/log(2)+1.5+1/log(2), method="AUC: lin up/log down"),
      # [5, 6] lies inside the observed Tlast-to-BLQ AUCall triangle [5, 7], so
      # it integrates linearly (0.75) under lin up/log down as well as linear.
      AUCall=structure(1+2/log(2)+1.5+1/log(2)+0.75, method="AUC: lin up/log down")))
  for (t in names(tests)) {
    for (n in names(tests[[t]])) {
      # Note: using this structure ensures that there will not be
      # excessive warnings during testing.
      if (n == "AUCinf") {
        runner <- expect_warning
      } else {
        runner <- identity
      }
      runner(v1 <- pk.calc.auc(conc=c(0, 2, 0, 1, 2, 1, 0),
                               time=c(0:5, 7),
                               interval=c(0, 6),
                               lambda.z=1,
                               auc.type=n,
                               conc.blq=list(
                                 first="keep",
                                 middle="drop",
                                 last="keep"),
                               method=t))
      expect_equal(v1,
                   tests[[t]][[n]],
                   info=paste(t, n))
    }
  }
})

test_that("pk.calc.auc: warning with beginning of interval before the beginning of time", {
  na_before_start <-
    structure(
      NA_real_,
      exclude = 'Requesting an AUC range starting (-1) before the first measurement (0) is not allowed'
    )
  tests <-
    list(
      "linear"=
        list(
          AUCinf=na_before_start,
          AUClast=na_before_start,
          AUCall=na_before_start
        ),
      "lin up/log down"=
        list(
          AUCinf=na_before_start,
          AUClast=na_before_start,
          AUCall=na_before_start
        )
    )
  for (t in names(tests)) {
    for (n in names(tests[[t]])) {
      # Note: using this structure ensures that there will not be
      # excessive warnings during testing.
      expect_warning(
        v1 <- pk.calc.auc(conc=c(0, 2, 0, 1, 2, 1, 0),
                          time=c(0:5, 7),
                          interval=c(-1, Inf),
                          lambda.z=1,
                          auc.type=n,
                          conc.blq=list(
                            first="keep",
                            middle="drop",
                            last="keep"),
                          method=t),
        class="pknca_warning_auc_before_first"
      )
      expect_equal(v1,
                   tests[[t]][[n]],
                   info=paste(t, n))
    }
  }
})

test_that("pk.calc.auc: warning with beginning of interval before the beginning of time", {
  # Requesting an AUC interval that starts after the last measurement
  # results in a warning, but will provide an answer (to be tested
  # elsewhere).
  expect_warning(pk.calc.auc(conc=1:2, time=0:1, interval=2:3,
                             method="linear"),
                 regexp="AUC start time \\(2\\) is after the maximum observed time \\(1\\)")

  # Confirm error with NA at the same time as the beginning of the interval
  na_before_start <-
    structure(
      NA_real_,
      exclude = 'Requesting an AUC range starting (0) before the first measurement (1) is not allowed'
    )
  tests <-
    list(
      "linear"=
        list(
          AUCinf=na_before_start,
          AUClast=na_before_start,
          AUCall=na_before_start
        ),
      "lin up/log down"=
        list(
          AUCinf=na_before_start,
          AUClast=na_before_start,
          AUCall=na_before_start
        )
    )
  for (t in names(tests))
    for (n in names(tests[[t]])) {
      expect_warning(
        v1 <- pk.calc.auc(conc=c(NA, 2, 0, 1, 2, 1, 0),
                          time=c(0:5, 7),
                          interval=c(0, Inf),
                          lambda.z=1,
                          auc.type=n,
                          conc.blq=list(
                            first="keep",
                            middle="drop",
                            last="keep"),
                          method=t),
        class = "pknca_warning_auc_before_first"
      )
      expect_equal(v1,
                   tests[[t]][[n]],
                   info=paste(t, n))
    }

  # Confirm error with concentration and time not of equal lengths
  expect_error(
    pk.calc.auc(conc=c(1, 2, 3), time=c(1, 2)),
    regexp="Assertion on 'conc' failed: Must have length 2, but has length 3."
  )

  # Confirm error with time not monotonically increasing (less than)
  expect_error(
    pk.calc.auc(conc = c(1, 2, 3), time = c(1, 2, 1)),
    regexp = "Assertion on 'time' failed: Contains duplicated values, position 3."
  )

  # Confirm error with time not monotonically increasing (equal)
  expect_error(
    pk.calc.auc(conc = c(1, 2, 3), time = c(1, 2, 2)),
    regexp = "Assertion on 'time' failed: Contains duplicated values, position 3."
  )

  # Confirm that AUC method checking works
  expect_error(pk.calc.auc(conc=c(1, 2, 3), time=c(1, 2, 3), method="wrong"),
               regexp='should be one of',
               info="Method names are confirmed for pk.calc.auc")

  # Confirm that everything works even when check is FALSE
  expect_equal(
    pk.calc.auc.inf(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, Inf),
                    lambda.z=1,
                    check=FALSE,
                    method="linear"),
    pk.calc.auc.inf(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, Inf),
                    lambda.z=1,
                    method="linear"))
})

test_that("pk.calc.auc.last", {
  expect_equal(
    pk.calc.auc.last(conc=c(0, 1, 1, 0),
                     time=0:3,
                     interval=c(0, 3),
                     method="linear"),
    pk.calc.auc(conc=c(0, 1, 1, 0),
                time=0:3,
                interval=c(0, 3),
                auc.type="AUClast",
                method="linear"))
  expect_error(
    pk.calc.auc.last(conc=c(0, 1, 1, 0),
                     time=0:3,
                     interval=c(0, 3),
                     auc.type="foo",
                     method="linear"),
    regexp="auc.type cannot be changed when calling pk.calc.auc.last, please use pk.calc.auc")
})

test_that("pk.calc.auc.inf", {
  # Just ensuring that it is a simple wrapper.  Computation testing
  # is done elsewhere.
  expect_equal(
    pk.calc.auc.inf(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, Inf),
                    lambda.z=1,
                    method="linear"),
    pk.calc.auc(conc=c(0, 1, 1, 0),
                time=0:3,
                interval=c(0, Inf),
                lambda.z=1,
                auc.type="AUCinf",
                method="linear"))
  expect_error(
    pk.calc.auc.inf(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    auc.type="foo",
                    method="linear"),
    regexp="auc.type cannot be changed when calling pk.calc.auc.inf, please use pk.calc.auc")
})

test_that("pk.calc.auc.inf.obs returns NA when lambda.z is NA", {
  expect_equal(
    pk.calc.auc.inf.obs(
      conc = c(0, 1, 1, 0.5),
      time = 0:3,
      clast.obs = 0.5,
      lambda.z = NA,
      interval = c(0, Inf),
      method = "linear"
    ),
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: linear"
    )
  )
  expect_equal(
    pk.calc.aumc.inf.pred(
      conc = c(0, 1, 4, 2),
      time = c(0, 1, 2, 4),
      clast.pred = NA_real_,
      lambda.z = NA_real_
    ),
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
  expect_equal(
    pk.calc.auc.inf.obs(
      conc = c(0, 1, 4, 2),
      time = c(0, 1, 2, 4),
      clast.obs = NA_real_,
      lambda.z = 0.5
    ),
    structure(
      NA_real_,
      exclude = "clast is NA",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
})

test_that("pk.calc.auc.all", {
  # Just ensuring that it is a simple wrapper.  Computation testing
  # is done elsewhere.
  expect_equal(
    pk.calc.auc.all(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    method="linear"),
    pk.calc.auc(conc=c(0, 1, 1, 0),
                time=0:3,
                interval=c(0, 3),
                auc.type="AUCall",
                method="linear"))
  expect_error(
    pk.calc.auc.all(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    auc.type="foo",
                    method="linear"),
    regexp="auc.type cannot be changed when calling pk.calc.auc.all, please use pk.calc.auc")
})

test_that("pk.calc.aumc", {
  expect_equal(
    pk.calc.aumc(
      conc=c(0, 1, 1, 0.5),
      time=0:3,
      interval=c(0, 3),
      method="linear"),
    structure(3.75, method="AUC: linear"))
  expect_equal(
    pk.calc.aumc(
      conc=c(0, 1, 1, 0.5),
      time=0:3,
      interval=c(0, 3),
      method="lin up/log down"),
    structure(2-0.5/log(0.5)+0.5/(log(0.5)^2), method="AUC: lin up/log down"))
  expect_equal(
    pk.calc.aumc(
      conc=c(0, 1, 1, 0.5),
      time=0:3,
      interval=c(0, Inf),
      auc.type="AUCinf",
      lambda.z=1,
      method="lin up/log down"),
    structure(2 - 0.5/log(0.5) + 0.5/(log(0.5)^2) + 1.5 + 0.5, method="AUC: lin up/log down"))
})


test_that("pk.calc.aumc.inf", {
  # Just ensuring that it is a simple wrapper.  Computation testing
  # is done elsewhere.
  expect_equal(
    pk.calc.aumc.inf(conc=c(0, 1, 1, 0),
                     time=0:3,
                     interval=c(0, Inf),
                     lambda.z=1,
                     method="linear"),
    pk.calc.aumc(conc=c(0, 1, 1, 0),
                 time=0:3,
                 interval=c(0, Inf),
                 lambda.z=1,
                 auc.type="AUCinf",
                 method="linear"))
  expect_error(
    pk.calc.aumc.inf(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    auc.type="foo",
                    method="linear"),
    regexp="auc.type cannot be changed when calling pk.calc.aumc.inf, please use pk.calc.aumc")
})

test_that("pk.calc.aumc.all", {
  # Just ensuring that it is a simple wrapper.  Computation testing
  # is done elsewhere.
  expect_equal(
    pk.calc.aumc.all(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    method="linear"),
    pk.calc.aumc(conc=c(0, 1, 1, 0),
                 time=0:3,
                 interval=c(0, 3),
                 auc.type="AUCall",
                 method="linear"))
  expect_error(
    pk.calc.aumc.all(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    auc.type="foo",
                    method="linear"),
    regexp="auc.type cannot be changed when calling pk.calc.aumc.all, please use pk.calc.aumc")
})

test_that("pk.calc.aumc.last", {
  # Just ensuring that it is a simple wrapper.  Computation testing
  # is done elsewhere.
  expect_equal(
    pk.calc.aumc.last(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    method="linear"),
    pk.calc.aumc(conc=c(0, 1, 1, 0),
                 time=0:3,
                 interval=c(0, 3),
                 auc.type="AUClast",
                 method="linear"))
  expect_error(
    pk.calc.aumc.last(conc=c(0, 1, 1, 0),
                    time=0:3,
                    interval=c(0, 3),
                    auc.type="foo",
                    method="linear"),
    regexp="auc.type cannot be changed when calling pk.calc.aumc.last, please use pk.calc.aumc")
})

test_that("pk.calc.auc.inf.pred", {
  expect_equal(
    pk.calc.auc.inf.pred(
      conc=c(0, 1, 1, 0),
      time=0:3,
      clast.pred=1,
      lambda.z=1,
      interval=c(0, Inf),
      method="linear"),
    pk.calc.auc.inf(
      conc=c(0, 1, 1, 0),
      time=0:3,
      clast=1,
      lambda.z=1,
      interval=c(0, Inf),
      method="linear"),
    info="pk.calc.auc.inf.pred is a simple wrapper around pk.calc.auc.inf")
})

test_that("pk.calc.aumc.inf.obs", {
  expect_equal(
    pk.calc.aumc.inf.obs(
      conc=c(0, 1, 1, 0),
      time=0:3,
      clast.obs=1,
      lambda.z=1,
      interval=c(0, Inf),
      method="linear"),
    pk.calc.aumc.inf(
      conc=c(0, 1, 1, 0),
      time=0:3,
      clast=1,
      lambda.z=1,
      interval=c(0, Inf),
      method="linear"),
    info="pk.calc.aumc.inf.obs is a simple wrapper around pk.calc.aumc.inf")
})

test_that("pk.calc.aumc.inf.pred", {
  expect_equal(
    pk.calc.aumc.inf.pred(
      conc=c(0, 1, 1, 0),
      time=0:3,
      clast.pred=1,
      lambda.z=1,
      interval=c(0, Inf),
      method="linear"),
    pk.calc.aumc.inf(
      conc=c(0, 1, 1, 0),
      time=0:3,
      clast=1,
      lambda.z=1,
      interval=c(0, Inf),
      method="linear"),
    info="pk.calc.aumc.inf.pred is a simple wrapper around pk.calc.aumc.inf")
})

test_that("AUC with a single concentration measured should return NA (fix #176)", {
  expect_equal(
    pk.calc.auc.last(conc = 1, time = 0),
    structure(
      NA_real_,
      exclude="AUC cannot be calculated with only one measured concentration"
    )
  )
  # One concentration measured with others missing is sill excluded
  expect_equal(
    pk.calc.auxc(
      conc=c(NA, 0, NA), time=2:4, interval=c(1, 3),
      method="linear"
    ),
    structure(
      NA_real_,
      exclude="AUC cannot be calculated with only one measured concentration"
    )
  )
})

test_that("lin-log integrates equal concentrations after Tmax linearly (#720)", {
  # 0-1 and 1-2 linear, 2-3 log
  expect_equal(
    pk.calc.auc.last(c(0, 10, 10, 5), 0:3, method = "lin-log"),
    5 + 10 + 5 / log(2),
    ignore_attr = TRUE
  )
})

test_that("log trapezoids are stable for nearly equal concentrations (#942)", {
  method <- "lin up/log down"
  conc <- c(1.5 + 2^-52, 1.5)
  expect_equal(
    pk.calc.auc.all(conc, 0:1, method = method),
    1.5, tolerance = 1e-14, ignore_attr = "method"
  )
  expect_equal(
    pk.calc.aumc.all(conc, 0:1, method = method),
    0.75, tolerance = 1e-14, ignore_attr = "method"
  )

  # Nearly equal concentrations at a time origin away from zero.  The AUMC
  # uses the linear trapezoid here, which differs from the log trapezoid by up
  # to about 3.34e-8 relative near the 1e-7 cutoff.
  conc <- c(5.0000005, 5)
  time <- c(24, 48)
  expect_equal(
    pk.calc.aumc(conc, time, interval = time, method = method),
    4320.0001919999963, tolerance = 1e-7, ignore_attr = "method"
  )
  expect_equal(
    pk.calc.aumcint(conc, time, interval = time, method = method),
    1440.000047999999, tolerance = 1e-7, ignore_attr = "method"
  )
})

test_that("a partial log step can round to a constant (#942)", {
  conc <- c(1 + 2^-52, 1)
  interval <- c(0.75, 1)
  expect_equal(
    pk.calc.auc(conc, 0:1, interval = interval, method = "lin up/log down"),
    1/4, tolerance = 1e-14, ignore_attr = "method"
  )
  expect_equal(
    pk.calc.aumc(conc, 0:1, interval = interval, method = "lin up/log down"),
    7/32, tolerance = 1e-14, ignore_attr = "method"
  )
})

test_that("an interval ending just after a sample is not NaN (#942)", {
  # 0.1 + 0.2 is slightly more than 0.3, so the last piece of the interval is a
  # log step between two equal concentrations
  conc <- c(0, 4, 2)
  time <- c(0, 0.3, 1)
  interval <- c(0, 0.1 + 0.2)
  method <- "lin up/log down"
  expect_equal(
    as.numeric(pk.calc.auc.last(conc, time, interval = interval, method = method)),
    0.6, tolerance = 1e-12
  )
  expect_equal(
    as.numeric(pk.calc.aumc.last(conc, time, interval = interval, method = method)),
    0.18, tolerance = 1e-12
  )
})

auc_test_check_iv_int_method <- function(fn, fn_name, method) {
  is_aumc <- identical(fn_name, "pk.calc.aumciv.int")
  base_fn <- if (is_aumc) pk.calc.aumcint.last else pk.calc.aucint.last
  auxc_arg <- if (is_aumc) "aumc" else "auc"
  base_val <- base_fn(
    conc = c(1, 3, 2, 1),
    time = c(-1, 0.5, 1, 2),
    start = 0,
    end = 2,
    time.dose = 0,
    route = "intravascular",
    method = method
  )
  call_args <- list(
    conc = c(1, 3, 2, 1),
    time = c(-1, 0.5, 1, 2),
    start = 0,
    end = 2,
    time.dose = 0,
    route = "intravascular",
    options = list(auc.method = method)
  )
  call_args[[auxc_arg]] <- base_val
  v_last <- do.call(fn, call_args)
  expect_equal(
    attr(v_last, "method"),
    c(
      paste0("AUC: ", method),
      "Interpolation: dose-aware",
      "Extrapolation: none"
    ),
    info = paste(fn_name, "AUClast with method", method)
  )

  call_args_inf <- call_args
  call_args_inf$end <- 3
  call_args_inf$auc.type <- "AUCinf"
  call_args_inf$lambda.z <- 1
  call_args_inf$clast <- 1
  call_args_inf[[auxc_arg]] <- 2
  v_inf <- do.call(fn, call_args_inf)
  expect_equal(
    attr(v_inf, "method"),
    c(
      paste0("AUC: ", method),
      "Interpolation: dose-aware",
      "Extrapolation: half-life"
    ),
    info = paste(fn_name, "AUCinf with method", method)
  )
}

auc_test_check_direct_method <- function(fn, fn_name, auc_args, method) {
  args_fun <- auc_args[intersect(names(auc_args), names(formals(fn)))]
  if (fn_name %in% c("pk.calc.aucint", "pk.calc.aumcint")) {
    # Generic interval wrappers forward interval bounds through `...`.
    args_fun$interval <- auc_args$interval
  }
  args_fun$method <- method
  v <- do.call(fn, args_fun)
  expected <-
    if (grepl("^pk\\.calc\\.au(m)?cint", fn_name)) {
      c(
        paste0("AUC: ", method),
        "Interpolation: not dose-aware (no dosing data)",
        "Extrapolation: none"
      )
    } else {
      paste0("AUC: ", method)
    }
  expect_equal(
    attr(v, "method"),
    expected,
    info = paste(fn_name, "with method", method)
  )
}

test_that("AUC and AUMC functions from pknca_auc_roots() set and propagate the method attribute", {
  all_cols <- get.interval.cols()
  roots <- expect_registry_members(
    PKNCA:::pknca_auc_roots(),
    required = c(
      "auclast", "aucint.last", "aucivlast", "aucivint.last",
      "aumclast", "aumcint.last", "aumcivlast", "aumcivint.last"
    )
  )
  root_funs <- expect_registry_members(
    unique(vapply(X = all_cols[roots], FUN = "[[", "FUN", FUN.VALUE = "")),
    required = c(
      "pk.calc.auc.last", "pk.calc.aucint.last", "pk.calc.auciv", "pk.calc.auciv.int",
      "pk.calc.aumc.last", "pk.calc.aumcint.last", "pk.calc.aumciv", "pk.calc.aumciv.int"
    )
  )
  auc_funs <- unique(c(
    "pk.calc.auc", "pk.calc.aumc", "pk.calc.aucint", "pk.calc.aumcint",
    root_funs
  ))
  auc_methods <- c("linear", "lin up/log down", "lin-log")
  auc_args <- list(
    conc = c(3, 2, 1),
    time = 0:2,
    interval = c(0, 2),
    start = 0,
    end = 2,
    lambda.z = 1,
    clast.pred = 1,
    clast.obs = 1,
    c0 = 4,
    auc = 2,
    aumc = 2
  )

  for (fn_name in auc_funs) {
    fn <- getExportedValue("PKNCA", fn_name)
    for (method in auc_methods) {
      if (fn_name %in% c("pk.calc.auciv.int", "pk.calc.aumciv.int")) {
        auc_test_check_iv_int_method(fn, fn_name, method)
      } else {
        auc_test_check_direct_method(fn, fn_name, auc_args, method)
      }
    }
  }
})

test_that("the sparse estimators report under the unified parameter names", {
  d_sparse <- sparse_example_conc(include_dose = FALSE)
  # A serial design (one sample per animal) so that the degrees of freedom are
  # calculable and no warning is raised
  subject <- seq_len(nrow(d_sparse))

  auc_unified <- pk.calc.auclast_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject)
  auc_legacy <- pk.calc.sparse_auclast(conc = d_sparse$conc, time = d_sparse$time, subject = subject)
  expect_equal(names(auc_unified), c("auclast", "auclast_se", "auclast_df"))
  expect_equal(as.numeric(unlist(auc_unified)), as.numeric(unlist(auc_legacy)))
  # The method annotation moves onto the data.frame, where pk.nca.interval()
  # reads it for PPANMETH
  expect_equal(
    attr(auc_unified, "method"),
    c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
  )
  expect_null(attr(auc_unified$auclast, "method"))

  aumc_unified <- pk.calc.aumclast_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject)
  aumc_legacy <- pk.calc.sparse_aumclast(conc = d_sparse$conc, time = d_sparse$time, subject = subject)
  expect_equal(names(aumc_unified), c("aumclast", "aumclast_se", "aumclast_df"))
  expect_equal(as.numeric(unlist(aumc_unified)), as.numeric(unlist(aumc_legacy)))
  expect_equal(
    attr(aumc_unified, "method"),
    c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
  )

  # AUCall and AUMCall wrap the same functions with auc.type = "AUCall"
  aucall_unified <- pk.calc.aucall_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject)
  aucall_direct <- pk.calc.sparse_auc(conc = d_sparse$conc, time = d_sparse$time, subject = subject, auc.type = "AUCall")
  expect_equal(names(aucall_unified), c("aucall", "aucall_se", "aucall_df"))
  expect_equal(as.numeric(unlist(aucall_unified)), as.numeric(unlist(aucall_direct)))
  expect_equal(attr(aucall_unified, "method"), c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ"))
  aumcall_unified <- pk.calc.aumcall_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject)
  aumcall_direct <- pk.calc.sparse_aumc(conc = d_sparse$conc, time = d_sparse$time, subject = subject, auc.type = "AUCall")
  expect_equal(names(aumcall_unified), c("aumcall", "aumcall_se", "aumcall_df"))
  expect_equal(as.numeric(unlist(aumcall_unified)), as.numeric(unlist(aumcall_direct)))

  # The estimators are linear-trapezoidal only, the same as the functions they
  # wrap
  expect_error(
    pk.calc.auclast_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject, method = "lin up/log down"),
    class = "pknca_error_sparse_auc_method"
  )
  expect_error(
    pk.calc.aumclast_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject, method = "lin up/log down"),
    class = "pknca_error_sparse_aumc_method"
  )
  expect_error(
    pk.calc.aucall_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject, method = "lin up/log down"),
    class = "pknca_error_sparse_auc_method"
  )
  expect_error(
    pk.calc.aumcall_sparse(conc = d_sparse$conc, time = d_sparse$time, subject = subject, method = "lin up/log down"),
    class = "pknca_error_sparse_aumc_method"
  )
})

test_that("AUCinf and AUMCinf refuse a clast or lambda.z that they cannot use, naming the argument", {
  conc <- c(0, 6, 8, 6, 4, 2, 1)
  time <- c(0, 1, 2, 4, 8, 12, 24)
  expect_error(
    pk.calc.auc.inf.obs(conc, time, clast.obs = numeric(0), lambda.z = 0.1),
    class = "pknca_error_clast_invalid",
    regexp = "Assertion on 'clast.obs' failed: Must be one number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auc.inf.pred(conc, time, clast.pred = "1", lambda.z = 0.1),
    class = "pknca_error_clast_invalid",
    regexp = "Assertion on 'clast.pred' failed",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auc(conc, time, interval = c(0, Inf), auc.type = "AUCinf", lambda.z = 0.1, clast = list(1)),
    class = "pknca_error_clast_invalid",
    regexp = "Assertion on 'clast' failed",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auc.inf.obs(conc, time, clast.obs = 1, lambda.z = numeric(0)),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z' failed: Must have length 1, but has length 0.",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auc(conc, time, interval = c(0, Inf), auc.type = "AUCinf", lambda.z = "0.1"),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z' failed: Must be numeric (or NA).",
    fixed = TRUE
  )
  expect_error(pk.calc.aumc.inf.obs(conc, time, clast.obs = numeric(0), lambda.z = 0.1), class = "pknca_error_clast_invalid")
  expect_error(pk.calc.aumc.inf.pred(conc, time, clast.pred = 1, lambda.z = numeric(0)), class = "pknca_error_lambdaz_invalid")
  expect_error(
    pk.calc.auc(conc, time, interval = c(0, 24), check = c(TRUE, TRUE)),
    class = "pknca_error_check_invalid",
    regexp = "Assertion on 'check' failed: Must be TRUE or FALSE (one value, not NA).",
    fixed = TRUE
  )
  # What gave a value still gives it:  an argument that the calculation does
  # not use is not checked, and a vector is used as before
  expected_last <- as.numeric(pk.calc.auc.last(conc, time))
  expect_equal(as.numeric(pk.calc.auc.last(conc, time, clast = c(1, 2))), expected_last)
  expect_equal(as.numeric(pk.calc.auc(conc, time, interval = c(0, 24), lambda.z = numeric(0))), expected_last)
  expect_equal(as.numeric(pk.calc.auc(conc, time, interval = c(0, 24), lambda.z = c(0.1, 0.2))), expected_last)
  expect_error(
    pk.calc.auc.inf.obs(conc, time, clast.obs = TRUE, lambda.z = 0.1),
    class = "pknca_error_clast_invalid",
    regexp = "Assertion on 'clast.obs' failed: Must be one number (or NA).",
    fixed = TRUE
  )
  expect_error(
    pk.calc.auc.inf.obs(conc, time, clast.obs = 1, lambda.z = TRUE),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z' failed: Must be numeric (or NA).",
    fixed = TRUE
  )
  expect_equal(
    as.numeric(pk.calc.auc.inf.obs(conc, time, clast.obs = 1, lambda.z = 0.1)),
    expected_last + 1/0.1
  )
})

test_that("an argument that the calculation does not use is not checked, whatever it is", {
  conc <- c(0, 6, 8, 6, 4, 2, 1)
  time <- c(0, 1, 2, 4, 8, 12, 24)
  a_date <- as.Date("2020-01-01")
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(0, 12), lambda.z = a_date, clast = a_date)),
    as.numeric(pk.calc.auc(conc, time, interval = c(0, 12)))
  )
  expect_equal(
    as.numeric(pk.calc.aucint(conc, time, interval = c(0, 8), lambda.z = a_date, clast = a_date)),
    as.numeric(pk.calc.aucint(conc, time, interval = c(0, 8)))
  )
  # An interval that does not start at an IV bolus is NA before the AUC is used
  for (bad in list("0.1", list(0.1))) {
    expect_true(is.na(pk.calc.auciv.int(conc, time, start = 0, end = 8, time.dose = 0, auc = bad)))
    expect_true(is.na(pk.calc.aumciv.int(conc, time, start = 0, end = 8, time.dose = 0, aumc = bad)))
  }
})

test_that("AUCinf and AUMCinf extrapolate from a BLQ value after Tlast that conc.blq replaces with a number", {
  conc <- c(0, 5, 9, 12, 10, 5, 1.6, 0)
  time <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  o <- list(conc.blq = list(first = "keep", middle = "drop", last = 0.5))
  auclast <- pk.calc.auc(conc, time, interval = c(0, Inf), auc.type = "AUClast", options = o)
  aumclast <- pk.calc.aumc(conc, time, interval = c(0, Inf), auc.type = "AUClast", options = o)
  expect_equal(as.numeric(auclast), 89.32739, tolerance = 1e-6)
  # The tail starts from the replaced value (0.5 at 24) where AUClast ends
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(0, Inf), auc.type = "AUCinf", lambda.z = 0.1, options = o)),
    as.numeric(auclast) + 0.5 / 0.1
  )
  expect_equal(
    as.numeric(pk.calc.aumc(conc, time, interval = c(0, Inf), auc.type = "AUCinf", lambda.z = 0.1, options = o)),
    as.numeric(aumclast) + 0.5 * 24 / 0.1 + 0.5 / 0.1^2
  )
  # A given clast is used as given
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(0, Inf), auc.type = "AUCinf", lambda.z = 0.1, clast = 1, options = o)),
    as.numeric(auclast) + 1 / 0.1
  )
  # With the default options, the BLQ value is kept as 0 and the tail starts at 12
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(0, Inf), auc.type = "AUCinf", lambda.z = 0.1)),
    93.97891,
    tolerance = 1e-6
  )
})

test_that("an all-missing profile gives no AUC with check = FALSE, as with check = TRUE", {
  no_data <- structure(NA_real_, exclude = "No data for AUC calculation")
  expect_equal(pk.calc.auc.last(c(NA_real_, NA_real_), c(0, 1), check = FALSE), no_data)
  expect_equal(pk.calc.auc.all(c(NA_real_, NA_real_), c(0, 1), check = FALSE), no_data)
  expect_equal(pk.calc.aumc.last(c(NA_real_, NA_real_), c(0, 1), check = FALSE), no_data)
  # The interval AUC gives the same
  expect_equal(pk.calc.aucint.last(c(NA_real_, NA_real_), c(0, 1), start = 0, end = 1, check = FALSE), no_data)
  # Zeros with a missing value are still zero
  expect_equal(
    pk.calc.auc.last(c(0, NA_real_, 0), c(0, 1, 2), check = FALSE),
    structure(0, exclude = "DO NOT EXCLUDE")
  )
})

test_that("pk.calc.auc() keeps data time-sorted when start is an observed time", {
  conc <- c(0, 1, 10, 2, 1)
  time <- c(0, 1, 2, 4, 8)

  # Start at an observed time with no sample strictly between start and end
  auc_2_3 <- pk.calc.auc(conc, time, interval = c(2, 3))
  aucint_2_3 <- pk.calc.aucint.last(conc, time, start = 2, end = 3)
  expect_equal(as.numeric(auc_2_3), as.numeric(aucint_2_3))
  expect_equal(as.numeric(auc_2_3), 6.8693, tolerance = 1e-4)

  # Cases that already agreed stay in agreement with pk.calc.aucint.last()
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(1.5, 3))),
    as.numeric(pk.calc.aucint.last(conc, time, start = 1.5, end = 3))
  )
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(1.5, 3))),
    10.7443,
    tolerance = 1e-4
  )
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(2, 8))),
    as.numeric(pk.calc.aucint.last(conc, time, start = 2, end = 8))
  )
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(2, 8))),
    15.7121,
    tolerance = 1e-4
  )
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(0, 3))),
    as.numeric(pk.calc.aucint.last(conc, time, start = 0, end = 3))
  )
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(0, 3))),
    12.8693,
    tolerance = 1e-4
  )

  # options are forwarded to boundary interpolation
  expect_equal(
    as.numeric(
      pk.calc.auc(conc, time, interval = c(2, 3), options = list(auc.method = "linear"))
    ),
    8
  )

  # Grid of (start, end) pairs with start at every observed time
  ends <- c(0.5, 1, 1.5, 2, 3, 4, 6, 8, 10)
  for (m in c("linear", "lin up/log down", "lin-log")) {
    for (a in time) {
      for (b in ends[ends > a]) {
        expect_equal(
          as.numeric(pk.calc.auc(conc, time, interval = c(a, b), method = m)),
          as.numeric(pk.calc.aucint.last(conc, time, start = a, end = b, method = m)),
          tolerance = 1e-12,
          info = sprintf("method=%s interval=[%g, %g]", m, a, b)
        )
      }
    }
  }
})

test_that("pk.calc.auxc() handles AUCinf with finite and post-tlast intervals", {
  # Truncated interval: clast and tlast both come from the subsetted profile
  # [0, 1] has conc = c(1, 2), time = c(0, 1):
  #   AUMClast = (1 - 0) * (1 * 0 + 2 * 1) / 2 = 1
  #   tail = clast * tlast / lambda.z + clast / lambda.z^2 = 2 * 1 / 1 + 2 / 1 = 4
  expect_warning(
    aumc_trunc <-
      pk.calc.aumc.inf.obs(
        c(1, 2, 1), 0:2,
        clast.obs = 1, interval = c(0, 1), lambda.z = 1
      ),
    class = "pknca_warning_aucinf_finite_interval"
  )
  expect_equal(as.numeric(aumc_trunc), 5)
  expect_warning(
    aumc_trunc_default <-
      pk.calc.aumc(
        c(1, 2, 1), 0:2,
        interval = c(0, 1), auc.type = "AUCinf", lambda.z = 1
      ),
    class = "pknca_warning_aucinf_finite_interval"
  )
  expect_equal(as.numeric(aumc_trunc_default), 5)
  expect_warning(
    auc_trunc <-
      pk.calc.auc.inf.obs(
        c(1, 2, 1), 0:2,
        clast.obs = 1, interval = c(0, 1), lambda.z = 1
      ),
    class = "pknca_warning_aucinf_finite_interval"
  )
  expect_equal(as.numeric(auc_trunc), 3.5)

  # Interval starting after tlast: forwards lambda.z and clast to both ends
  expect_warning(
    expect_warning(
      auc_post <-
        pk.calc.auc.inf.obs(
          c(1, 2), c(0, 1),
          clast.obs = 2, interval = c(2, 3), lambda.z = 1
        ),
      class = "pknca_warning_aucinf_finite_interval"
    ),
    class = "pknca_warning_auc_after_max_time"
  )
  expect_equal(as.numeric(auc_post), 2 * exp(-1), tolerance = 1e-12)
  expect_warning(
    expect_warning(
      auc_post_lin <-
        pk.calc.auc.inf.obs(
          c(1, 2), c(0, 1),
          clast.obs = 2, interval = c(2, 3), lambda.z = 1, method = "linear"
        ),
      class = "pknca_warning_aucinf_finite_interval"
    ),
    class = "pknca_warning_auc_after_max_time"
  )
  expect_equal(as.numeric(auc_post_lin), 2 * exp(-1), tolerance = 1e-12)
  expect_warning(
    auc_post_inf <-
      pk.calc.auc.inf.obs(
        c(1, 2), c(0, 1),
        clast.obs = 2, interval = c(2, Inf), lambda.z = 1
      ),
    class = "pknca_warning_auc_after_max_time"
  )
  expect_equal(as.numeric(auc_post_inf), 2 * exp(-1), tolerance = 1e-12)

  # clast.pred != clast.obs is forwarded to boundary extrapolation
  expect_warning(
    expect_warning(
      auc_pred_post <-
        pk.calc.auc.inf.pred(
          c(1, 2), c(0, 1),
          clast.pred = 1.5, interval = c(2, 3), lambda.z = 1
        ),
      class = "pknca_warning_aucinf_finite_interval"
    ),
    class = "pknca_warning_auc_after_max_time"
  )
  expect_equal(as.numeric(auc_pred_post), 1.5 * exp(-1), tolerance = 1e-12)
  expect_warning(
    auc_pred_finite <-
      pk.calc.auc.inf.pred(
        c(1, 2), c(0, 1),
        clast.pred = 1.5, interval = c(0, 4), lambda.z = 1, method = "linear"
      ),
    class = "pknca_warning_aucinf_finite_interval"
  )
  expect_equal(as.numeric(auc_pred_finite), 1.5 + 1.5, tolerance = 1e-12)

  # lambda.z = NA after tlast returns NA with an exclude reason, no error
  expect_warning(
    expect_warning(
      auc_na_lz <-
        pk.calc.auc.inf.obs(
          c(1, 2), c(0, 1),
          clast.obs = 2, interval = c(2, 3), lambda.z = NA
        ),
      class = "pknca_warning_aucinf_finite_interval"
    ),
    class = "pknca_warning_auc_after_max_time"
  )
  expect_equal(
    auc_na_lz,
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
  expect_warning(
    auc_na_lz_inf <-
      pk.calc.auc.inf.obs(
        c(1, 2), c(0, 1),
        clast.obs = 2, interval = c(2, Inf), lambda.z = NA
      ),
    class = "pknca_warning_auc_after_max_time"
  )
  expect_equal(
    auc_na_lz_inf,
    structure(
      NA_real_,
      exclude = "the half-life is NA",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )
  expect_warning(
    expect_warning(
      auc_na_clast <-
        pk.calc.auc.inf.obs(
          c(1, 2), c(0, 1),
          clast.obs = NA_real_, interval = c(2, 3), lambda.z = 1
        ),
      class = "pknca_warning_aucinf_finite_interval"
    ),
    class = "pknca_warning_auc_after_max_time"
  )
  expect_equal(
    auc_na_clast,
    structure(
      NA_real_,
      exclude = "clast is NA",
      exclude_fallback = TRUE,
      method = "AUC: lin up/log down"
    )
  )

  # Degenerate inputs with finite interval
  expect_warning(
    expect_warning(
      auc_empty <- pk.calc.auc(numeric(), numeric(), interval = c(0, 1)),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(
    auc_empty,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_equal(
    pk.calc.auc(1, 0, interval = c(0, 1)),
    structure(NA_real_, exclude = "AUC cannot be calculated with only one measured concentration")
  )
  expect_warning(
    auc_all_na <- pk.calc.auc(c(NA_real_, NA_real_), c(0, 1), interval = c(0, 1)),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(
    auc_all_na,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_warning(
    auc_sub_zero <-
      pk.calc.auc.inf.obs(
        c(0, 0, 5), c(0, 1, 2),
        clast.obs = 5, interval = c(0, 1), lambda.z = 1
      ),
    class = "pknca_warning_aucinf_finite_interval"
  )
  expect_equal(
    auc_sub_zero,
    structure(0, exclude = "DO NOT EXCLUDE", method = "AUC: lin up/log down")
  )
})

test_that("pk.calc.auc AUCall is additive over partial intervals in the post-tlast triangle", {
  conc <- c(0, 2, 0, 1, 2, 1, 0)
  time <- c(0:5, 7)

  for (method in c("linear", "lin up/log down", "lin-log")) {
    auc_5_6 <- pk.calc.auc(
      conc, time, interval = c(5, 6), auc.type = "AUCall", method = method
    )
    auc_6_7 <- pk.calc.auc(
      conc, time, interval = c(6, 7), auc.type = "AUCall", method = method
    )
    auc_5_7 <- pk.calc.auc(
      conc, time, interval = c(5, 7), auc.type = "AUCall", method = method
    )
    auc_sub <- pk.calc.auc(
      conc, time, interval = c(5.2, 6.4), auc.type = "AUCall", method = method
    )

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
        pk.calc.auc(
          conc, time,
          interval = c(tri_grid[i], tri_grid[i + 1L]),
          auc.type = "AUCall",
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
      pk.calc.auc(conc, time, interval = c(0, 7), auc.type = "AUCall", method = method)
    )
    grid_sum <- 0
    for (i in seq_len(length(full_grid) - 1L)) {
      grid_sum <- grid_sum + as.numeric(
        pk.calc.auc(
          conc, time,
          interval = c(full_grid[i], full_grid[i + 1L]),
          auc.type = "AUCall",
          method = method
        )
      )
    }
    expect_equal(grid_sum, full_val, tolerance = 1e-12, info = paste(method, "full_grid"))
  }

  # AUClast is unchanged: post-tlast segments contribute zero
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(5, 6), auc.type = "AUClast")),
    0
  )
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(6, 7), auc.type = "AUClast")),
    0
  )
  expect_equal(
    as.numeric(pk.calc.auc(conc, time, interval = c(0, 6), auc.type = "AUClast")),
    as.numeric(pk.calc.auc(conc, time, interval = c(0, 5), auc.type = "AUClast")),
    tolerance = 1e-12
  )

  # Degenerate inputs with auc.type = "AUCall"
  expect_warning(
    expect_warning(
      aucall_empty <- pk.calc.auc(
        numeric(), numeric(), interval = c(0, 1), auc.type = "AUCall"
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(
    aucall_empty,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_equal(
    pk.calc.auc(1, 0, interval = c(0, 1), auc.type = "AUCall"),
    structure(NA_real_, exclude = "AUC cannot be calculated with only one measured concentration")
  )
  expect_warning(
    aucall_na <- pk.calc.auc(
      c(NA_real_, NA_real_), c(0, 1), interval = c(0, 1), auc.type = "AUCall"
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(
    aucall_na,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_equal(
    as.numeric(pk.calc.auc(c(0, 0), c(0, 1), interval = c(0, 1), auc.type = "AUCall")),
    0
  )
})

test_that("AUCall equals AUClast when the last sample is above LOQ and adds only the BLQ triangle otherwise", {
  # Last sample above LOQ: c(0, 2, 1) at 0:2.
  # Linear: AUC = 1 + 1.5 = 2.5; AUMC = 0.5*(0 + 2) + 0.5*(2 + 2) = 3.
  # Log down on [1, 2]: AUC = 1 + 1/log(2); AUMC = 1 + 1/log(2)^2.
  conc_pos <- c(0, 2, 1)
  time_pos <- c(0, 1, 2)
  # BLQ after last above-LOQ sample: c(0, 2, 1, 0) at c(0, 1, 2, 4).
  # Post-Tlast triangle [2, 4]: AUC = 2 * 1 / 2 = 1; AUMC = 2 * (2*1 + 0) / 2 = 2.
  conc_blq <- c(0, 2, 1, 0)
  time_blq <- c(0, 1, 2, 4)

  methods <- c("linear", "lin up/log down", "lin-log")
  for (method in methods) {
    exp_auc_last <- if (method == "linear") 2.5 else 1 + 1 / log(2)
    exp_aumc_last <- if (method == "linear") 3 else 1 + 1 / log(2)^2
    tol <- if (method == "linear") 0 else 1e-12

    # Finite interval end past a positive last sample adds no area or moment
    for (end_t in c(2, 4, 40, Inf)) {
      expect_equal(
        as.numeric(pk.calc.auc(conc_pos, time_pos, interval = c(0, end_t), auc.type = "AUCall", method = method)),
        exp_auc_last,
        tolerance = tol,
        info = paste("auc", method, end_t)
      )
      expect_equal(
        as.numeric(pk.calc.auc.all(conc_pos, time_pos, interval = c(0, end_t), method = method)),
        exp_auc_last,
        tolerance = tol,
        info = paste("auc.all", method, end_t)
      )
      expect_equal(
        as.numeric(pk.calc.aumc(conc_pos, time_pos, interval = c(0, end_t), auc.type = "AUCall", method = method)),
        exp_aumc_last,
        tolerance = tol,
        info = paste("aumc", method, end_t)
      )
      expect_equal(
        as.numeric(pk.calc.aumc.all(conc_pos, time_pos, interval = c(0, end_t), method = method)),
        exp_aumc_last,
        tolerance = tol,
        info = paste("aumc.all", method, end_t)
      )
      expect_equal(
        as.numeric(pk.calc.aucint.all(conc_pos, time_pos, start = 0, end = end_t, method = method)),
        exp_auc_last,
        tolerance = tol,
        info = paste("aucint.all", method, end_t)
      )
      expect_equal(
        as.numeric(pk.calc.aumcint.all(conc_pos, time_pos, start = 0, end = end_t, method = method)),
        exp_aumc_last,
        tolerance = tol,
        info = paste("aumcint.all", method, end_t)
      )
    }

    # Additivity across an interval end past a positive last sample
    auc_part_1 <- as.numeric(pk.calc.auc.all(conc_pos, time_pos, interval = c(0, 1.5), method = method))
    auc_part_2 <- as.numeric(pk.calc.auc.all(conc_pos, time_pos, interval = c(1.5, 4), method = method))
    expect_equal(auc_part_1 + auc_part_2, exp_auc_last, tolerance = 1e-12, info = paste("additive", method))
    expect_equal(
      as.numeric(pk.calc.auc.all(conc_pos, time_pos, interval = c(2, 4), method = method)),
      0,
      info = paste("post-tlast zero", method)
    )

    # BLQ after the last above-LOQ value: adds only the [2, 4] triangle, not [4, 6]
    expect_equal(
      as.numeric(pk.calc.auc.all(conc_blq, time_blq, interval = c(0, 6), method = method)),
      exp_auc_last + 1,
      tolerance = tol,
      info = paste("auc.all blq", method)
    )
    expect_equal(
      as.numeric(pk.calc.aumc.all(conc_blq, time_blq, interval = c(0, 6), method = method)),
      exp_aumc_last + 2,
      tolerance = tol,
      info = paste("aumc.all blq", method)
    )
    expect_equal(
      as.numeric(pk.calc.aucint.all(conc_blq, time_blq, start = 0, end = 6, method = method)),
      exp_auc_last + 1,
      tolerance = tol,
      info = paste("aucint.all blq", method)
    )
    expect_equal(
      as.numeric(pk.calc.aumcint.all(conc_blq, time_blq, start = 0, end = 6, method = method)),
      exp_aumc_last + 2,
      tolerance = tol,
      info = paste("aumcint.all blq", method)
    )

    # Dropping trailing BLQs via conc.blq leaves the last sample above LOQ
    blq_drop_last <- list(first = "keep", middle = "drop", last = "drop")
    expect_equal(
      as.numeric(pk.calc.auc.all(conc_blq, time_blq, interval = c(0, 6), method = method, conc.blq = blq_drop_last)),
      exp_auc_last,
      tolerance = tol,
      info = paste("auc.all blq drop", method)
    )
    expect_equal(
      as.numeric(pk.calc.aumc.all(conc_blq, time_blq, interval = c(0, 6), method = method, conc.blq = blq_drop_last)),
      exp_aumc_last,
      tolerance = tol,
      info = paste("aumc.all blq drop", method)
    )
  }

  # IV back-extrapolation with AUCall and finite end past a positive last sample
  # c0 = 4 at t = 0, conc = c(2, 1) at t = c(1, 2): linear AUC = 3 + 1.5 = 4.5, AUMC = 1 + 2 = 3
  expect_equal(
    as.numeric(pk.calc.auciv(conc = c(2, 1), time = c(1, 2), c0 = 4, auc = NA, auc.type = "AUCall", interval = c(0, 4), method = "linear")),
    4.5
  )
  expect_equal(
    as.numeric(pk.calc.aumciv(conc = c(2, 1), time = c(1, 2), c0 = 4, aumc = NA, auc.type = "AUCall", interval = c(0, 4), method = "linear")),
    3
  )
})

test_that("interval AUCs add up across a fall to a BLQ sample within the profile", {
  conc <- c(0, 4, 0, 6)
  time <- 0:3
  for (fun_name in c("pk.calc.auc.all", "pk.calc.auc.last")) {
    auc_fun <- get(fun_name)
    first <- auc_fun(conc, time, interval = c(1, 1.5), method = "lin up/log down", conc.blq = "keep")
    second <- auc_fun(conc, time, interval = c(1.5, 2), method = "lin up/log down", conc.blq = "keep")
    whole <- auc_fun(conc, time, interval = c(1, 2), method = "lin up/log down", conc.blq = "keep")
    expect_equal(as.numeric(first), 1.5, info = fun_name)
    expect_equal(as.numeric(second), 0.5, info = fun_name)
    expect_equal(as.numeric(whole), 2, info = fun_name)
  }
  expect_equal(
    as.numeric(pk.calc.aucint.all(conc, time, start = 1, end = 1.5, method = "lin up/log down", conc.blq = "keep")),
    1.5
  )
})

test_that("an interval AUC of unchecked, unsorted data integrates without mapping", {
  expect_equal(
    as.numeric(pk.calc.auc(c(1, 2, 3, 2), c(3, 1, 2, 0), interval = c(0, 2.5), check = FALSE)),
    4.5
  )
})

test_that("negative concentrations use linear steps for lin up/log down and lin-log", {
  # Steps: (0,0)->(1,10) lin=5, (1,10)->(2,-2) lin=4, (2,-2)->(4,4) lin=2,
  # (4,4)->(8,2) log=8/log(2).
  expected_auclast <- 11 + 8 / log(2)
  # Moment steps: 5 + 3 + 12 + 32 / log(2)^2.
  expected_aumclast <- 20 + 32 / log(2)^2
  expected_mrt <- expected_aumclast / expected_auclast
  expected_cav <- expected_auclast / 8
  expected_deg_fluc <- 100 * (10 - (-2)) / expected_cav

  expect_warning(
    o_conc <- PKNCAconc(
      data.frame(
        subject = "1",
        time = c(0, 1, 2, 4, 8),
        conc = c(0, 10, -2, 4, 2)
      ),
      conc ~ time | subject
    ),
    class = "pknca_warning_negative_concentration"
  )
  o_dose <- PKNCAdose(
    data.frame(subject = "1", time = 0, dose = 100),
    dose ~ time | subject
  )
  ivl_finite <- data.frame(
    start = 0, end = 8,
    auclast = TRUE, mrt.last = TRUE, deg.fluc = TRUE
  )
  ivl_inf <- data.frame(
    start = 0, end = Inf,
    auclast = TRUE, mrt.last = TRUE, deg.fluc = TRUE
  )

  for (method in c("lin up/log down", "lin-log")) {
    # Finite interval: auclast, aumclast, mrt.last, cav.last, and deg.fluc are
    # all finite exact values with no exclusions.
    o_data_fin <- PKNCAdata(
      o_conc, o_dose,
      intervals = ivl_finite,
      options = list(auc.method = method)
    )
    suppressWarnings(
      expect_warning(
        res_fin_obj <- pk.nca(o_data_fin),
        class = "pknca_warning_negative_concentration"
      ),
      classes = "pknca_warning_negative_concentration"
    )
    res_fin <- as.data.frame(res_fin_obj)
    vals_fin <- stats::setNames(res_fin$PPORRES, res_fin$PPTESTCD)
    expect_equal(unname(vals_fin["auclast"]), expected_auclast, tolerance = 1e-10, info = method)
    expect_equal(unname(vals_fin["aumclast"]), expected_aumclast, tolerance = 1e-10, info = method)
    expect_equal(unname(vals_fin["mrt.last"]), expected_mrt, tolerance = 1e-10, info = method)
    expect_equal(unname(vals_fin["cav.last"]), expected_cav, tolerance = 1e-10, info = method)
    expect_equal(unname(vals_fin["deg.fluc"]), expected_deg_fluc, tolerance = 1e-10, info = method)
    expect_true(all(is.na(res_fin$exclude)), info = method)

    # Infinite interval: auclast, aumclast, and mrt.last are finite; cav.last is
    # 0 (auclast / Inf), so deg.fluc is NA with an explicit exclusion reason.
    o_data_inf <- suppressWarnings(
      PKNCAdata(
        o_conc, o_dose,
        intervals = ivl_inf,
        options = list(auc.method = method)
      ),
      classes = "pknca_warning_interval_inconsistent_parameters"
    )
    expect_warning(
      suppressWarnings(
        expect_warning(
          res_inf_obj <- suppressWarnings(
            pk.nca(o_data_inf),
            classes = "pknca_warning_interval_inconsistent_parameters"
          ),
          class = "pknca_warning_negative_concentration"
        ),
        classes = "pknca_warning_negative_concentration"
      ),
      class = "pknca_warning_cav_infinite_interval"
    )
    res_inf <- as.data.frame(res_inf_obj)
    vals_inf <- stats::setNames(res_inf$PPORRES, res_inf$PPTESTCD)
    excl_inf <- stats::setNames(res_inf$exclude, res_inf$PPTESTCD)
    expect_equal(unname(vals_inf["auclast"]), expected_auclast, tolerance = 1e-10, info = method)
    expect_equal(unname(vals_inf["aumclast"]), expected_aumclast, tolerance = 1e-10, info = method)
    expect_equal(unname(vals_inf["mrt.last"]), expected_mrt, tolerance = 1e-10, info = method)
    expect_equal(unname(vals_inf["cav.last"]), 0, info = method)
    expect_identical(
      unname(excl_inf["cav.last"]),
      "The interval has no finite end",
      info = method
    )
    expect_true(is.na(vals_inf["deg.fluc"]), info = method)
    expect_identical(
      unname(excl_inf["deg.fluc"]),
      "The interval has no finite end; Cav is zero",
      info = method
    )
  }

  # lin-log with a negative concentration after tmax (tmax = 1):
  # (0,0)->(1,10) lin=5, (1,10)->(2,6) log=4/log(10/6), (2,6)->(3,-2) lin=2,
  # (3,-2)->(4,4) lin=1, (4,4)->(6,6) log=4/log(6/4).
  expect_warning(
    auc_linlog <- pk.calc.auc.last(
      conc = c(0, 10, 6, -2, 4, 6),
      time = c(0, 1, 2, 3, 4, 6),
      method = "lin-log"
    ),
    class = "pknca_warning_negative_concentration"
  )
  expect_equal(
    as.numeric(auc_linlog),
    8 + 4 / log(10 / 6) + 4 / log(6 / 4),
    tolerance = 1e-10
  )

  # All-negative profile uses linear integration without NaN.
  for (method in c("lin up/log down", "lin-log")) {
    expect_warning(
      auc_allneg <- pk.calc.auc.last(
        conc = c(-1, -3),
        time = c(0, 1),
        method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(auc_allneg), -2, info = method)
  }
})

test_that("assert_fixed_auc_type guards fixed-auc.type wrappers", {
  expect_null(
    assert_fixed_auc_type(
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = "auc_last_type_override"
    )
  )
  expect_null(
    assert_fixed_auc_type(
      NA,
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = "auc_last_type_override"
    )
  )
  expect_null(
    assert_fixed_auc_type(
      method = "linear",
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = "auc_last_type_override"
    )
  )
  expect_error(
    assert_fixed_auc_type(
      auc.type = "AUCall",
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = "auc_last_type_override"
    ),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.auc\\.last, please use pk\\.calc\\.auc$",
    class = "pknca_error_auc_last_type_override"
  )
  expect_error(
    assert_fixed_auc_type(
      1,
      auc.type = NA,
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = "auc_last_type_override"
    ),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.auc\\.last, please use pk\\.calc\\.auc$",
    class = "pknca_error_auc_last_type_override"
  )
  expect_error(
    assert_fixed_auc_type(
      auc.type = NULL,
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = "auc_last_type_override"
    ),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.auc\\.last, please use pk\\.calc\\.auc$",
    class = "pknca_error_auc_last_type_override"
  )
  err_multi <- expect_error(
    assert_fixed_auc_type(
      auc.type = "AUCall",
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = c("auc_last_type_override", "auc_type_override")
    ),
    class = "pknca_error_auc_last_type_override"
  )
  expect_s3_class(err_multi, "pknca_error_auc_type_override")

  expect_error(
    assert_fixed_auc_type(
      auc.type = "AUCall",
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = character(0)
    ),
    regexp = "Must have length >= 1"
  )
  expect_error(
    assert_fixed_auc_type(
      auc.type = "AUCall",
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = NA_character_
    ),
    regexp = "Contains missing values"
  )
  expect_error(
    assert_fixed_auc_type(
      auc.type = "AUCall",
      .fun = "pk.calc.auc.last",
      .use_fun = "pk.calc.auc",
      .class_suffix = ""
    ),
    regexp = "All elements must have at least 1 characters"
  )

  expect_error(
    pk.calc.auc.last(conc = c(0, 1), time = 0:1, auc.type = "AUCall"),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.auc\\.last, please use pk\\.calc\\.auc$",
    class = "pknca_error_auc_last_type_override"
  )
  expect_error(
    pk.calc.auc.inf(conc = c(0, 1), time = 0:1, auc.type = "AUClast"),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.auc\\.inf, please use pk\\.calc\\.auc$",
    class = "pknca_error_auc_inf_type_override"
  )
  expect_error(
    pk.calc.auc.all(conc = c(0, 1), time = 0:1, auc.type = "AUClast"),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.auc\\.all, please use pk\\.calc\\.auc$",
    class = "pknca_error_auc_all_type_override"
  )
  expect_error(
    pk.calc.aumc.last(conc = c(0, 1), time = 0:1, auc.type = "AUCall"),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.aumc\\.last, please use pk\\.calc\\.aumc$",
    class = "pknca_error_aumc_last_type_override"
  )
  expect_error(
    pk.calc.aumc.inf(conc = c(0, 1), time = 0:1, auc.type = "AUClast"),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.aumc\\.inf, please use pk\\.calc\\.aumc$",
    class = "pknca_error_aumc_inf_type_override"
  )
  expect_error(
    pk.calc.aumc.all(conc = c(0, 1), time = 0:1, auc.type = "AUClast"),
    regexp = "^auc\\.type cannot be changed when calling pk\\.calc\\.aumc\\.all, please use pk\\.calc\\.aumc$",
    class = "pknca_error_aumc_all_type_override"
  )
})

test_that("unify_sparse_result() rejects inputs that are not three-column data.frames", {
  expect_error(
    PKNCA:::unify_sparse_result(list(1, 2, 3), name = "auclast", method = "m"),
    class = "pknca_error_internal_sparse_result_shape",
    regexp = "three-column data.frame"
  )
  expect_error(
    PKNCA:::unify_sparse_result(
      data.frame(a = 1, b = 2), name = "auclast", method = "m"
    ),
    class = "pknca_error_internal_sparse_result_shape",
    regexp = "three-column data.frame"
  )
})
