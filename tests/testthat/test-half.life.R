expected_empty_hl_ll <- function(tmax = NULL, tlast = NA_real_, exclude = NULL, method = NULL) {
  res <- data.frame(
    lambda.z = NA_real_,
    r.squared = NA_real_,
    adj.r.squared = NA_real_,
    lambda.z.corrxy = NA_real_,
    lambda.z.time.first = NA_real_,
    lambda.z.time.last = NA_real_,
    lambda.z.n.points = NA_integer_,
    clast.pred = NA_real_,
    half.life = NA_real_,
    span.ratio = NA_real_
  )
  if (!is.null(tmax)) {
    res$tmax <- tmax
  }
  res$tlast <- tlast
  if (!is.null(exclude)) {
    attr(res, "exclude") <- exclude
  }
  if (!is.null(method)) {
    attr(res, "method") <- method
  }
  res
}

test_that("pk.calc.half.life", {
  # Confirm that half-life is correctly calculated with a simple
  # exponential decay
  v1 <-
    pk.calc.half.life(conc=c(1, 0.5, 0.25),
                      time=c(0, 1, 2),
                      min.hl.points=3,
                      allow.tmax.in.half.life=TRUE,
                      adj.r.squared.factor=0.0001)$half.life
  expect_equal(v1, 1)

  # Ensure that when input data is not checked, the code works
  # correctly.
  v2 <-
    pk.calc.half.life(conc=c(1, 0.5, 0.25),
                      time=c(0, 1, 2),
                      min.hl.points=3,
                      allow.tmax.in.half.life=TRUE,
                      adj.r.squared.factor=0.0001,
                      check=FALSE)$half.life

  expect_equal(v2, 1)

  # Ensure that min.hl.points is respected
  expect_warning(pk.calc.half.life(conc=c(1, 0.5, 0.25),
                                   time=c(0, 1, 2),
                                   min.hl.points=4),
                 regexp="Too few points for half-life calculation")

  # Ensure that when there are more than one best models by adjusted
  # r-squared, the one with the most points is used.
  expect_warning(
    expect_equal(pk.calc.half.life(conc=c(1, 0.5, 0.25, 0.1251),
                                   time=c(0, 1, 2, 3),
                                   min.hl.points=3,
                                   allow.tmax.in.half.life=TRUE,
                                   adj.r.squared.factor=0.1,
                                   check=FALSE)$half.life,
                 1.000346,
                 tolerance=0.0001))

  # Ensure that the allow.tmax.in.half.life parameter is followed
  expect_equal(pk.calc.half.life(conc=c(1, 0.5, 0.25, 0.1251),
                                 time=c(0, 1, 2, 3),
                                 min.hl.points=3,
                                 allow.tmax.in.half.life=FALSE,
                                 check=FALSE)$half.life,
               1.000577,
               tolerance=0.00001)
  expect_warning(
    expect_equal(pk.calc.half.life(conc=c(1, 0.5, 0.25, 0.1251),
                                   time=c(0, 1, 2, 3),
                                   min.hl.points=3,
                                   allow.tmax.in.half.life=TRUE,
                                   adj.r.squared.factor=0.1,
                                   check=FALSE)$half.life,
                 1.000346,
                 tolerance=0.00001))


  # Make sure that when tmax and tlast are given that they are
  # automatically included and not recalculated
  expect_equal(pk.calc.half.life(conc=c(1, 0.5, 0.25, 0.1251),
                                 time=c(0, 1, 2, 3),
                                 min.hl.points=3,
                                 tmax=0,
                                 tlast=3,
                                 allow.tmax.in.half.life=TRUE,
                                 adj.r.squared.factor=0.01,
                                 check=FALSE),
               data.frame(lambda.z=0.6929073,
                          r.squared=0.9999999,
                          adj.r.squared=0.9999999,
                          lambda.z.corrxy = -1.000000,
                          lambda.z.time.first=0,
                          lambda.z.time.last=3,
                          lambda.z.n.points=4,
                          clast.pred=0.12507,
                          half.life=1.000346,
                          span.ratio=2.998962),
               tolerance=0.0001)
  # It only gives tlast or tmax if you don't give them as inputs.
  expect_equal(pk.calc.half.life(conc=c(1, 0.5, 0.25, 0.1251),
                                 time=c(0, 1, 2, 3),
                                 min.hl.points=3,
                                 tlast=3,
                                 allow.tmax.in.half.life=TRUE,
                                 adj.r.squared.factor=0.01,
                                 check=FALSE),
               data.frame(lambda.z=0.6929073,
                          r.squared=0.9999999,
                          adj.r.squared=0.9999999,
                          lambda.z.corrxy = -1.000000,
                          lambda.z.time.first=0,
                          lambda.z.time.last=3,
                          lambda.z.n.points=4,
                          clast.pred=0.12507,
                          half.life=1.000346,
                          span.ratio=2.998962,
                          tmax=0),
               tolerance=0.0001)
    expect_equal(pk.calc.half.life(conc=c(1, 0.5, 0.25, 0.1251),
                                 time=c(0, 1, 2, 3),
                                 min.hl.points=3,
                                 tmax=0,
                                 allow.tmax.in.half.life=TRUE,
                                 adj.r.squared.factor=0.01,
                                 check=FALSE),
               data.frame(lambda.z=0.6929073,
                          r.squared=0.9999999,
                          adj.r.squared=0.9999999,
                          lambda.z.corrxy = -1.000000,
                          lambda.z.time.first=0,
                          lambda.z.time.last=3,
                          lambda.z.n.points=4,
                          clast.pred=0.12507,
                          half.life=1.000346,
                          span.ratio=2.998962,
                          tlast=3),
               tolerance=0.0001)

})

test_that("half-life manual point selection", {
  expect_equal(
      pk.calc.half.life(conc=c(3, 1, 0.5, 0.13, 0.12, 0.113),
                        time=c(0, 1, 2, 3, 4, 5),
                        manually.selected.points=TRUE,
                        min.hl.points=3,
                        allow.tmax.in.half.life=FALSE,
                        check=FALSE)$half.life,
      1.00653,
      tolerance=0.0001,
      info="manual selection uses the given points as is")
  expect_true(
    pk.calc.half.life(conc=c(3, 1, 0.5, 0.13, 0.12, 0.113),
                      time=c(0, 1, 2, 3, 4, 5),
                      manually.selected.points=TRUE,
                      min.hl.points=3,
                      allow.tmax.in.half.life=FALSE,
                      check=FALSE)$half.life !=
      pk.calc.half.life(conc=c(3, 1, 0.5, 0.13, 0.12, 0.113),
                        time=c(0, 1, 2, 3, 4, 5),
                        min.hl.points=3,
                        allow.tmax.in.half.life=FALSE,
                        check=FALSE)$half.life,
    info="manual selection is different than automatic selection")
  expect_true(
    pk.calc.half.life(conc=c(3, 1, 0.5, 0.13, 0.12, 0.113),
                      time=c(0, 1, 2, 3, 4, 5),
                      manually.selected.points=TRUE,
                      min.hl.points=3,
                      tlast=20,
                      allow.tmax.in.half.life=FALSE,
                      check=FALSE)$clast.pred <
      pk.calc.half.life(conc=c(3, 1, 0.5, 0.13, 0.12, 0.113),
                        time=c(0, 1, 2, 3, 4, 5),
                        manually.selected.points=TRUE,
                        min.hl.points=3,
                        allow.tmax.in.half.life=FALSE,
                        check=FALSE)$clast.pred,
    info="manually-selected half-life respects tlast and generates a different clast.pred")
  expect_warning(
    manual_blq <-
      pk.calc.half.life(
        conc=rep(0, 6),
        time=c(0, 1, 2, 3, 4, 5),
        manually.selected.points=TRUE,
        min.hl.points=3,
        tlast=20,
        allow.tmax.in.half.life=FALSE,
        check=FALSE
      ),
    regexp="No data to manually fit for half-life (all concentrations may be 0 or excluded)",
    fixed=TRUE,
    info="All BLQ with manual point selection gives a warning"
  )
  expect_true(all(is.na(unlist(manual_blq))),
              info="All BLQ with manual point selection gives all NA results")

  excluded_result <- expected_empty_hl_ll(
    tmax = 3L,
    tlast = 3L,
    exclude = "Negative half-life estimated with manually-selected points",
    method = "Lambda z: Manual selection"
  )
  expect_equal(
    pk.calc.half.life(conc = 2^(1:3), time = 1:3, manually.selected.points = TRUE),
    excluded_result
  )
})

test_that("no half-life value is reported when a manual lambda.z is NA (#784)", {
  expect_no_warning(
    result <- pk.calc.half.life(conc = c(40, 75), time = c(0.5, 1), manually.selected.points = TRUE)
  )
  expect_equal(attr(result, "exclude"), "Negative half-life estimated with manually-selected points")
  fit_cols <- setdiff(names(result), c("tmax", "tlast"))
  expect_true(all(is.na(unlist(result[fit_cols]))))
  expect_equal(result$tlast, 1)
})

test_that("lambda.z.corrxy stays numeric when a single point gives no correlation", {
  expect_warning(
    single_point <- pk.calc.half.life(conc = 5, time = 1, manually.selected.points = TRUE),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_identical(single_point$lambda.z.corrxy, NA_real_)

  expect_no_warning(
    single_fit <- PKNCA:::fit_half_life(
      data = data.frame(log_conc = log(5), time = 1),
      tlast = 1
    )
  )
  expect_identical(single_fit$lambda.z.corrxy, NA_real_)
  expect_identical(single_fit$adj.r.squared, NA_real_)
})

expected_empty_manual_ll <- function(tmax_val, tlast_val) {
  expected_empty_hl_ll(
    tmax = tmax_val,
    tlast = tlast_val,
    exclude = "Too few points for half-life calculation (only 1 distinct time; at least 2 required)",
    method = "Lambda z: Manual selection"
  )
}

expected_empty_manual_tobit <- function(tmax_val, tlast_val, n_distinct = 1) {
  res <- data.frame(
    lambda.z = NA_real_,
    lambda.z.time.first = NA_real_,
    lambda.z.time.last = NA_real_,
    lambda.z.n.points = NA_integer_,
    lambda.z.n.points.blq = NA_integer_,
    clast.pred = NA_real_,
    half.life = NA_real_,
    span.ratio = NA_real_,
    tobit.residual = NA_real_,
    adj.tobit.residual = NA_real_,
    tmax = tmax_val,
    tlast = tlast_val
  )
  attr(res, "method") <- "Lambda z: Manual selection"
  attr(res, "exclude") <- sprintf(
    "Too few above-LLOQ points for Tobit half-life (only %g distinct %s; at least 2 required)",
    n_distinct, ngettext(n_distinct, "time", "times")
  )
  res
}

fail_if_fit_called <- function(...) {
  stop("half-life fitter must not be called with fewer than 2 distinct times")
}

test_that("manual log-linear half-life rejects fewer than 2 distinct times and fits 3 points with 2 tied", {
  # One point and two tied times must not call fit_half_life() / stats::.lm.fit()
  with_mocked_bindings(
    fit_half_life = fail_if_fit_called,
    {
      expect_warning(
        res_one <- pk.calc.half.life(conc = 30, time = 8, manually.selected.points = TRUE),
        class = "pknca_warning_halflife_too_few_points",
        regexp = "Too few points for half-life calculation \\(only 1 distinct time; at least 2 required\\)"
      )
      expect_equal(res_one, expected_empty_manual_ll(8, 8))

      expect_warning(
        res_tied <- pk.calc.half.life(
          conc = c(30, 15),
          time = c(8, 8),
          manually.selected.points = TRUE,
          check = FALSE
        ),
        class = "pknca_warning_halflife_too_few_points",
        regexp = "Too few points for half-life calculation \\(only 1 distinct time; at least 2 required\\)"
      )
      expect_equal(res_tied, expected_empty_manual_ll(8, 8))

      # Supplied tmax and tlast are dropped from the empty result
      expect_warning(
        res_supplied <- pk.calc.half.life(
          conc = 30,
          time = 8,
          tmax = 8,
          tlast = 8,
          manually.selected.points = TRUE
        ),
        class = "pknca_warning_halflife_too_few_points"
      )
      expected_no_tmax_tlast <- expected_empty_manual_ll(8, 8)
      expected_no_tmax_tlast$tmax <- NULL
      expected_no_tmax_tlast$tlast <- NULL
      expect_equal(res_supplied, expected_no_tmax_tlast)
    }
  )

  # Three points of which two are tied: 2 distinct times, fits normally
  expect_no_warning(
    res_three <- pk.calc.half.life(
      conc = c(8, 4, 2),
      time = c(1, 1, 2),
      manually.selected.points = TRUE,
      check = FALSE
    )
  )
  expected_three <- data.frame(
    lambda.z = 1.5 * log(2),
    r.squared = 0.75,
    adj.r.squared = 0.5,
    lambda.z.corrxy = -sqrt(0.75),
    lambda.z.time.first = 1,
    lambda.z.time.last = 2,
    lambda.z.n.points = 3L,
    clast.pred = 2,
    half.life = 2 / 3,
    span.ratio = 1.5,
    tmax = 1,
    tlast = 2
  )
  attr(expected_three, "method") <- "Lambda z: Manual selection"
  expect_equal(res_three, expected_three, tolerance = 1e-12)
  expect_null(attr(res_three, "exclude"))
})

test_that("manual Tobit half-life rejects fewer than 2 distinct above-LLOQ times and fits 3 points with 2 tied", {
  # Fewer than 2 distinct above-LLOQ times must not call fit_half_life_tobit()
  with_mocked_bindings(
    fit_half_life_tobit = fail_if_fit_called,
    {
      # One above-LLOQ point
      expect_warning(
        res_one <- pk.calc.half.life(
          conc = 30,
          time = 8,
          lloq = 1,
          hl_method = "tobit",
          manually.selected.points = TRUE
        ),
        class = "pknca_warning_halflife_too_few_points_tobit",
        regexp = "Too few above-LLOQ points for Tobit half-life \\(only 1 distinct time; at least 2 required\\)"
      )
      expect_equal(res_one, expected_empty_manual_tobit(8, 8, n_distinct = 1))

      # Two above-LLOQ points at the same time
      expect_warning(
        res_tied <- pk.calc.half.life(
          conc = c(30, 15),
          time = c(8, 8),
          lloq = 1,
          hl_method = "tobit",
          manually.selected.points = TRUE,
          check = FALSE
        ),
        class = "pknca_warning_halflife_too_few_points_tobit",
        regexp = "Too few above-LLOQ points for Tobit half-life \\(only 1 distinct time; at least 2 required\\)"
      )
      expect_equal(res_tied, expected_empty_manual_tobit(8, 8, n_distinct = 1))

      # Two above-LLOQ points at the same time plus a BLQ point at a later time:
      # distinct times are counted over above-LLOQ points only (1 < 2)
      expect_warning(
        res_tied_blq <- pk.calc.half.life(
          conc = c(30, 15, 0),
          time = c(8, 8, 12),
          lloq = 1,
          hl_method = "tobit",
          manually.selected.points = TRUE,
          check = FALSE
        ),
        class = "pknca_warning_halflife_too_few_points_tobit",
        regexp = "Too few above-LLOQ points for Tobit half-life \\(only 1 distinct time; at least 2 required\\)"
      )
      expect_equal(res_tied_blq, expected_empty_manual_tobit(8, 8, n_distinct = 1))

      # All BLQ points at distinct times: 0 distinct above-LLOQ times
      expect_warning(
        res_all_blq <- pk.calc.half.life(
          conc = c(0, 0),
          time = c(8, 12),
          lloq = 1,
          hl_method = "tobit",
          manually.selected.points = TRUE
        ),
        class = "pknca_warning_halflife_too_few_points_tobit",
        regexp = "Too few above-LLOQ points for Tobit half-life \\(only 0 distinct times; at least 2 required\\)"
      )
      na_missing <- structure(NA, exclude = "All concentrations are missing")
      expect_equal(res_all_blq, expected_empty_manual_tobit(na_missing, na_missing, n_distinct = 0))
    }
  )

  # Three above-LLOQ points of which two are tied: 2 distinct times, fits normally
  expect_no_warning(
    res_three <- pk.calc.half.life(
      conc = c(8, 4, 2),
      time = c(1, 1, 2),
      lloq = 0.5,
      hl_method = "tobit",
      manually.selected.points = TRUE,
      check = FALSE
    )
  )
  expected_three <- data.frame(
    lambda.z = 1.5 * log(2),
    lambda.z.time.first = 1,
    lambda.z.time.last = 2,
    lambda.z.n.points = 3L,
    lambda.z.n.points.blq = 0L,
    clast.pred = 2,
    half.life = 2 / 3,
    span.ratio = 1.5,
    tobit.residual = log(2) / sqrt(6),
    adj.tobit.residual = log(2) / sqrt(3),
    tmax = 1,
    tlast = 2
  )
  attr(expected_three, "method") <- "Lambda z: Manual selection"
  expect_equal(res_three, expected_three, tolerance = 1e-8)
  expect_null(attr(res_three, "exclude"))
})

test_that("two-point half-life succeeds (fix #114)", {
  expect_warning(
    expect_equal(
      pk.calc.half.life(
        conc=c(1, 0.5),
        time=c(0, 1),
        min.hl.points=2,
        allow.tmax.in.half.life=TRUE,
        check=FALSE
      ),
      data.frame(
        lambda.z=log(2),
        r.squared=1,
        adj.r.squared=NA_real_,
        lambda.z.corrxy = -1,
        lambda.z.time.first=0,
        lambda.z.time.last=1,
        lambda.z.n.points=2,
        clast.pred=0.5,
        half.life=1,
        span.ratio=1,
        tmax=0,
        tlast=1
      )
    ),
    class = "pknca_warning_halflife_2points"
  )
})

test_that("When tlast is excluded, lambda.z.time.last != tlast", {
  d_conc <- data.frame(
    conc = c(1, 0.5, 0.25, 0.1251, 0.05, 0),
    time = c(0, 1, 2, 3, 4, 5),
    exclude_hl = c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE),
    subject = 1
  )
  d_dose <- data.frame(dose = 1, time = 0, subject = 1)

  o_conc <- PKNCAconc(d_conc, formula = conc ~ time | subject, exclude_half.life = "exclude_hl")
  o_dose <- PKNCAdose(d_dose, formula = dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose)
  myresult <- pk.nca(o_data)
  expect_equal(
    myresult$result[myresult$result$PPTESTCD == "lambda.z.time.last",]$PPORRES,
    3
  )
})


test_that("lambda.z.time.first is after the absorption phase in infusion studies (shifts with duration)", {
  # Simulate an infusion with two different durations
  d_conc <- data.frame(
    conc = c(0.5, 1.0, 0.5, 0.12, 0.25, 0.05),
    time = 1:6,
    subject = 1
  )
  d_dose <- data.frame(
    dose = 1,
    time = 0,
    duration1 = 2,  # Duration for case 1
    duration2 = 3,  # Duration for case 2
    route = "intravascular",
    subject = 1
  )

  # First case: duration = 2, so lambda.z.time.first should be after 2
  o_data1 <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject, route = "route", duration = "duration1"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  res1 <- pk.nca(o_data1)
  lz_first1 <- res1$result$PPORRES[res1$result$PPTESTCD == "lambda.z.time.first"]
  expect_equal(lz_first1, 3)

  # Second case: duration = 4, so lambda.z.time.first should be after 3
  o_data2 <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject, route = "route", duration = "duration2"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  res2 <- pk.nca(o_data2)
  lz_first2 <- res2$result$PPORRES[res2$result$PPTESTCD == "lambda.z.time.first"]
  expect_equal(lz_first2, 4)

  # And the second case should be later than the first
  expect_true(lz_first2 > lz_first1)
})

test_that("for an interval with multiple doses lambda.z is calculated for the latest one", {
  # Simulate two infusions: one at time 0 (duration 2), one at time 4 (duration 2)
  d_conc <- data.frame(
    conc = c(0.5, 1.0, 0.99, 0.98, 0.97, 0.96,
             0.5, 1.0, 0.8, 0.5, 0.2, 0.1),
    time = 1:12,
    subject = 1
  )
  d_dose <- data.frame(
    dose = c(1, 1),
    time = c(6, 0),
    duration = c(2, 2),
    route = "intravascular",
    subject = 1
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject, route = "route", duration = "duration"),
    intervals = data.frame(start = c(0, 0, 6),
                           end = c(Inf, 6, 12),
                           half.life = TRUE)
  )
  res <- pk.nca(o_data)
  lzs <- res$result$PPORRES[res$result$PPTESTCD == "lambda.z"]
  # Lambda z for the first interval (0 to Inf) should be the same as for the third interval (6 to 12)
  expect_equal(lzs[1], lzs[3])
})

test_that("get_halflife_points method (1: PKNCAdata, 2: PKNCAresults)", {
  # Standard analysis ----
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  hl_points1 <- suppressMessages(get_halflife_points(o_data))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))

  # Visualize the results
  # d_all <- Theoph
  # d_all$hl_points2 <- hl_points2
  # ggplot(d_all, aes(x = Time, y = conc, colour = hl_points2, groups = Subject)) +
  #   geom_point() + geom_line()
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    hl_points2,
    c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE,
      TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE,
      FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE,
      FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, FALSE,
      FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE,
      FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE,
      TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, FALSE, TRUE, TRUE, TRUE)
  )

  # Other analyses that are dependent on half-life trigger the half-life calculation ----
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, aucinf.obs = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  hl_points1 <- suppressMessages(get_halflife_points(o_data))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))

  # Visualize the results
  # d_all <- Theoph
  # d_all$hl_points2 <- hl_points2
  # ggplot(d_all, aes(x = Time, y = conc, colour = hl_points2, groups = Subject)) +
  #   geom_point() + geom_line()
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    hl_points2,
    c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE,
      TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE,
      FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE,
      FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, FALSE,
      FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE,
      FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE,
      TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE,
      FALSE, FALSE, FALSE, TRUE, TRUE, TRUE)
  )


  # start != 0 (#470) ----
  o_data_nzstart <- PKNCAdata(o_conc, intervals = data.frame(start = 5, end = Inf, half.life = TRUE))
  o_nca_nzstart <- suppressMessages(pk.nca(o_data_nzstart))

  hl_points1_nzstart <- suppressMessages(get_halflife_points(o_data_nzstart))
  hl_points2_nzstart <- suppressMessages(get_halflife_points(o_nca_nzstart))
  # Find the specific rows that have differences
  expect_equal(hl_points1_nzstart, hl_points2_nzstart)
  expect_equal(which(!is.na(hl_points2_nzstart) & hl_points2 != hl_points2_nzstart), c(62, 63, 84))
  expect_true(all(is.na(hl_points2_nzstart[Theoph$Time < 5])))
  expect_true(!any(is.na(hl_points2_nzstart[Theoph$Time > 5])))

  # Setup for the remaining tests ----
  d_conc <- as.data.frame(Theoph[Theoph$Subject %in% Theoph$Subject[1], ])
  d_conc$incl <- c(FALSE, TRUE, rep(NA, 8), TRUE)
  d_conc$excl_txt <- c(NA, "x", rep(NA, 8), "x")
  d_conc$excl <- c(NA, TRUE, rep(NA, 6), TRUE, FALSE, TRUE)

  ## No modification/exclusion ----
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(suppressWarnings(pk.nca(o_data)))
  hl_points1 <- suppressMessages(get_halflife_points(o_data))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    hl_points1,
    c(rep(FALSE, 8), rep(TRUE, 3))
  )

  ## Test include_half.life ----
  # Selecting decreasing points (Time = 1.12 and 24.37) produces a valid fit
  d_conc$incl_valid <- c(FALSE, FALSE, FALSE, TRUE, rep(NA, 6), TRUE)
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject, include_half.life = "incl_valid")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(suppressWarnings(pk.nca(o_data)))

  hl_points1 <- suppressMessages(suppressWarnings(get_halflife_points(o_data)))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    hl_points1,
    c(FALSE, FALSE, FALSE, TRUE, rep(FALSE, 6), TRUE)
  )

  # Selecting increasing points (Time = 0.25, conc = 2.84 and Time = 24.37,
  # conc = 3.28) fails with a negative half-life, so no points are marked used.
  o_conc_neg <- PKNCAconc(d_conc, conc~Time|Subject, include_half.life = "incl")
  o_data_neg <- PKNCAdata(o_conc_neg, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca_neg <- suppressMessages(suppressWarnings(pk.nca(o_data_neg)))

  hl_points1_neg <- suppressMessages(suppressWarnings(get_halflife_points(o_data_neg)))
  hl_points2_neg <- suppressMessages(get_halflife_points(o_nca_neg))
  expect_equal(hl_points1_neg, hl_points2_neg)
  expect_equal(hl_points1_neg, rep(FALSE, 11))

  ## Test exclude ----
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject, exclude = "excl_txt")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  hl_points1 <- suppressMessages(get_halflife_points(o_data))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    hl_points2,
    # NA values indicate that the point was excluded from all calculations
    c(FALSE, NA, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, NA)
  )

  ## Test exclude_half.life ----
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject, exclude_half.life = "excl")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  hl_points1 <- suppressMessages(get_halflife_points(o_data))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    hl_points1,
    # NA values indicate that the point was excluded from all calculations
    c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, TRUE, FALSE)
  )

  ## Overlapping half-life calculations that use different points give an error ----
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_data <-
    PKNCAdata(
      o_conc,
      intervals =
        data.frame(
          start = 0, end = c(24, Inf),
          half.life = TRUE
        )
    )
  o_nca <- suppressMessages(suppressWarnings(pk.nca(o_data)))

  exp_error <- "Half-life calculations on the same rows used different points on the following rows: 8$"
  expect_error(suppressMessages(get_halflife_points(o_data)), regexp = exp_error)
  expect_error(suppressMessages(get_halflife_points(o_nca)), regexp = exp_error)

  ## Half-life points are selected right even if lambda.z.time.last != tlast (#448) ----
  d_conc <- data.frame(
    conc = c(1, 0.5, 0.25, 0.125, 0.07, 0, 0.01),
    time = c(0, 1, 2, 3, 4, 5, 6),
    exclude_hl = c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE),
    subject = 1
  )
  # without exclusion of Tlast
  o_conc <- PKNCAconc(d_conc, formula = conc ~ time | subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_points1 <- suppressMessages(get_halflife_points(o_data))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))
  # BLQ at time 5 is not used in the log-linear fit (lambda.z.n.points == 5)
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    d_conc$time[which(hl_points2)],
    c(1, 2, 3, 4, 6),
    info = "get_halflife_points uses lambda.z.time.last, not tlast"
  )
  ## with exclusion of Tlast ----
  o_conc <- PKNCAconc(d_conc, formula = conc ~ time | subject, exclude_half.life = "exclude_hl")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_points1 <- suppressMessages(get_halflife_points(o_data))
  hl_points2 <- suppressMessages(get_halflife_points(o_nca))
  # lambda.z.time.last should be 4, tlast is 6 and excluded
  expect_equal(hl_points1, hl_points2)
  expect_equal(
    d_conc$time[which(hl_points2)],
    1:4,
    info = "get_halflife_points uses lambda.z.time.last, not tlast"
  )
})

test_that("half-life has a exclude message when it cannot be calculated for flat data (#503)", {
  result <- suppressMessages(
    pk.calc.half.life(
      conc = c(1, 1, 1, 1),
      time = c(0, 1, 2, 3),
      min.hl.points = 3,
      allow.tmax.in.half.life = TRUE,
      adj.r.squared.factor = 0.0001,
      check = FALSE
    )
  )
  expect_equal(
    attr(result, "exclude"),
    "No point variability in concentrations for half-life calculation"
  )
})

test_that("half-life has an exclude message when no span survives selection (#583)", {
  # The rising tail (2, 2.2, 2.42) fits perfectly with lambda.z < 0 and anchors
  # the adjusted r-squared tolerance, so no span with lambda.z > 0 survives.
  result <- pk.calc.half.life(conc = c(0, 20, 10, 5, 2, 2.2, 2.42), time = 0:6)
  expect_equal(result$half.life, NA_real_)
  expect_equal(result$lambda.z, NA_real_)
  expect_equal(
    attr(result, "exclude"),
    "No valid terminal phase: no span with lambda.z > 0 within the adjusted r-squared tolerance of the best fit"
  )
})

test_that("the no-surviving-span exclude reason lands in the pk.nca() exclude column (#583)", {
  d_conc <- data.frame(conc = c(0, 20, 10, 5, 2, 2.2, 2.42), time = 0:6, subject = 1)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  res <- as.data.frame(o_nca)
  expect_equal(res$PPORRES[res$PPTESTCD %in% "half.life"], NA_real_)
  expect_equal(
    res$exclude[res$PPTESTCD %in% "half.life"],
    "No valid terminal phase: no span with lambda.z > 0 within the adjusted r-squared tolerance of the best fit"
  )

  # A normal successful fit carries no exclusion reason
  d_theoph <- as.data.frame(datasets::Theoph[datasets::Theoph$Subject %in% 1, ])
  o_conc_norm <- PKNCAconc(d_theoph, conc ~ Time | Subject)
  o_data_norm <- PKNCAdata(o_conc_norm, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca_norm <- suppressMessages(pk.nca(o_data_norm))
  res_norm <- as.data.frame(o_nca_norm)
  expect_equal(res_norm$PPORRES[res_norm$PPTESTCD %in% "half.life"], 14.30438, tolerance = 0.0001)
  expect_equal(res_norm$exclude[res_norm$PPTESTCD %in% "half.life"], NA_character_)
})

test_that("tobit half-life has an exclude message when no span has lambda.z > 0 (#583)", {
  # Concentrations rise after tmax, so every Tobit span fits lambda.z < 0
  result <- pk.calc.half.life(
    conc = c(10, 1, 1.12, 1.19, 1.33, 1.44),
    time = 0:5,
    lloq = 0.5,
    hl_method = "tobit",
    allow.tmax.in.half.life = FALSE,
    min.hl.points = 3
  )
  expect_equal(result$half.life, NA_real_)
  expect_equal(
    attr(result, "exclude"),
    "No valid terminal phase: no span with lambda.z > 0 within the adjusted Tobit residual tolerance of the best fit"
  )
})

# ---- Tobit half-life tests ----

test_that("fit_half_life_tobit_LL returns correct negative log-likelihood", {
  # All above-LLOQ in Olsen coordinates: alpha = a / sigma, beta = b / sigma, log_h = -log(sigma)
  log_conc <- log(c(1, 0.5, 0.25))
  time <- c(0, 1, 2)
  mask_blq <- c(FALSE, FALSE, FALSE)
  log_lloq <- rep(log(0.01), 3)
  a <- 0
  b <- log(2)
  sigma <- 0.01
  h <- 1 / sigma
  par <- c(alpha = a * h, beta = b * h, log_h = log(h))
  ll <- PKNCA:::fit_half_life_tobit_LL(par, log_conc, time, mask_blq, log_lloq)
  est <- a - b * time
  expected_ll <- -sum(dnorm(log_conc, mean = est, sd = sigma, log = TRUE))
  expect_equal(ll, expected_ll, tolerance = 1e-12)
})

test_that("fit_half_life_tobit_LL handles BLQ observations", {
  # One BLQ observation: uses pnorm for the censored point
  log_conc <- c(log(1), log(0.5), -Inf)
  time <- c(0, 1, 2)
  lloq_val <- 0.3
  mask_blq <- c(FALSE, FALSE, TRUE)
  log_lloq <- rep(log(lloq_val), 3)
  a <- 0
  b <- log(2)
  sigma <- 0.1
  h <- 1 / sigma
  par <- c(alpha = a * h, beta = b * h, log_h = log(h))
  ll <- PKNCA:::fit_half_life_tobit_LL(par, log_conc, time, mask_blq, log_lloq)
  est <- a - b * time
  expected_ll <- -(
    sum(dnorm(log_conc[!mask_blq], mean = est[!mask_blq], sd = sigma, log = TRUE)) +
    sum(pnorm(log_lloq[mask_blq], mean = est[mask_blq], sd = sigma, log.p = TRUE))
  )
  expect_equal(ll, expected_ll, tolerance = 1e-12)
})

test_that("fit_half_life_tobit_grad matches central finite differences with and without censoring", {
  fd_grad <- function(par, log_conc, time, mask_blq, log_lloq, eps = 1e-6) {
    out <- numeric(length(par))
    for (j in seq_along(par)) {
      step <- numeric(length(par))
      step[j] <- eps
      f_plus <- PKNCA:::fit_half_life_tobit_LL(par + step, log_conc, time, mask_blq, log_lloq)
      f_minus <- PKNCA:::fit_half_life_tobit_LL(par - step, log_conc, time, mask_blq, log_lloq)
      out[j] <- (f_plus - f_minus) / (2 * eps)
    }
    stats::setNames(out, names(par))
  }

  par_grid <- list(
    c(alpha = 0.5, beta = 0.2, log_h = 0.0),
    c(alpha = -1.2, beta = 0.7, log_h = log(5)),
    c(alpha = 3.0, beta = -0.3, log_h = log(0.4)),
    c(alpha = 0.0, beta = 1.5, log_h = log(20))
  )

  # Uncensored data
  time_u <- c(-2, -1, 0, 1, 2)
  log_conc_u <- c(1.1, 0.5, -0.1, -0.8, -1.3)
  mask_u <- rep(FALSE, 5)
  log_lloq_u <- rep(log(0.05), 5)
  for (par in par_grid) {
    g_ana <- PKNCA:::fit_half_life_tobit_grad(par, log_conc_u, time_u, mask_u, log_lloq_u)
    g_fd <- fd_grad(par, log_conc_u, time_u, mask_u, log_lloq_u)
    expect_equal(g_ana, g_fd, tolerance = 1e-6)
  }

  # Mixed uncensored and censored data (with varying LLOQ)
  time_m <- c(-2, -1, 0, 1, 2, 3)
  log_conc_m <- c(1.5, 0.9, 0.2, -0.4, -Inf, -Inf)
  mask_m <- c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE)
  log_lloq_m <- log(c(0.5, 0.5, 0.5, 0.5, 0.6, 0.3))
  for (par in par_grid) {
    g_ana <- PKNCA:::fit_half_life_tobit_grad(par, log_conc_m, time_m, mask_m, log_lloq_m)
    g_fd <- fd_grad(par, log_conc_m, time_m, mask_m, log_lloq_m)
    expect_equal(g_ana, g_fd, tolerance = 1e-6)
  }

  # All censored data
  mask_c <- rep(TRUE, 3)
  time_c <- c(-1, 0, 1)
  log_conc_c <- rep(-Inf, 3)
  log_lloq_c <- log(c(0.5, 0.4, 0.3))
  for (par in par_grid[1:2]) {
    g_ana <- PKNCA:::fit_half_life_tobit_grad(par, log_conc_c, time_c, mask_c, log_lloq_c)
    g_fd <- fd_grad(par, log_conc_c, time_c, mask_c, log_lloq_c)
    expect_equal(g_ana, g_fd, tolerance = 1e-6)
  }

  # Far lower tail (z < -60) uses asymptotic expansion cleanly and matches FD
  par_tail <- c(alpha = 0.0, beta = 0.0, log_h = log(50))
  g_tail <- PKNCA:::fit_half_life_tobit_grad(
    par_tail,
    log_conc = c(0.1, -0.1, -Inf),
    time = c(-1, 0, 1),
    mask_blq = c(FALSE, FALSE, TRUE),
    log_lloq = c(-2, -2, -1.5)
  )
  g_tail_fd <- fd_grad(
    par_tail,
    log_conc = c(0.1, -0.1, -Inf),
    time = c(-1, 0, 1),
    mask_blq = c(FALSE, FALSE, TRUE),
    log_lloq = c(-2, -2, -1.5)
  )
  expect_equal(g_tail, g_tail_fd, tolerance = 1e-5)

  # Extreme negative z where exp(dnorm - pnorm) would cancel or return NaN
  imr_extreme <- PKNCA:::tobit_inv_mills_ratio(c(-100, -1e10, -1e160))
  expect_true(all(is.finite(imr_extreme)))
  expect_equal(imr_extreme[1], 100.009998000999, tolerance = 1e-10)
  expect_equal(imr_extreme[2], 1e10, tolerance = 1e-12)
  expect_equal(imr_extreme[3], 1e160, tolerance = 1e-12)
})

test_that("fit_half_life_tobit_LL and grad handle degenerate inputs", {
  par <- c(alpha = 0.5, beta = 0.2, log_h = 0)
  # Empty vectors
  expect_equal(
    PKNCA:::fit_half_life_tobit_LL(par, numeric(0), numeric(0), logical(0), numeric(0)),
    0
  )
  expect_equal(
    PKNCA:::fit_half_life_tobit_grad(par, numeric(0), numeric(0), logical(0), numeric(0)),
    c(alpha = 0, beta = 0, log_h = 0)
  )
  # Single uncensored point
  expect_equal(
    PKNCA:::fit_half_life_tobit_LL(par, 0.5, 0, FALSE, -2),
    -dnorm(0, log = TRUE),
    tolerance = 1e-12
  )
  expect_equal(
    PKNCA:::fit_half_life_tobit_grad(par, 0.5, 0, FALSE, -2),
    c(alpha = 0, beta = 0, log_h = -1),
    tolerance = 1e-12
  )
  # Overflowing and underflowing log_h
  expect_equal(
    PKNCA:::fit_half_life_tobit_LL(c(0, 0, 1000), 0.5, 0, FALSE, -2),
    Inf
  )
  expect_equal(
    PKNCA:::fit_half_life_tobit_LL(c(0, 0, -1000), 0.5, 0, FALSE, -2),
    Inf
  )
  expect_true(all(is.na(
    PKNCA:::fit_half_life_tobit_grad(c(0, 0, 1000), 0.5, 0, FALSE, -2)
  )))
  expect_true(all(is.na(
    PKNCA:::fit_half_life_tobit_grad(c(0, 0, -1000), 0.5, 0, FALSE, -2)
  )))
})

test_that("fit_half_life_tobit recovers known parameters (all above-LLOQ)", {
  # Exact exponential decay with no noise: half-life should be 1
  conc <- c(1, 0.5, 0.25, 0.125)
  time <- c(0, 1, 2, 3)
  lloq <- rep(0.01, 4)
  data <- data.frame(
    log_conc = log(conc),
    time = time,
    log_lloq = log(lloq),
    mask_blq = conc < lloq
  )
  result <- PKNCA:::fit_half_life_tobit(data, tlast = 3)
  expect_equal(result$half.life, 1, tolerance = 1e-12)
  expect_equal(result$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(result$clast.pred, 0.125, tolerance = 1e-12)
  expect_equal(result$lambda.z.n.points, 4L)
  expect_equal(result$lambda.z.n.points.blq, 0L)
  expect_equal(result$tobit.residual, 0)
  expect_equal(result$adj.tobit.residual, 0)
})

test_that("fit_half_life_tobit matches OLS slope and MLE SD when no BLQ points", {
  time <- c(0, 1, 2, 4, 8, 12)
  conc <- c(51.4, 41.2, 38.9, 26.1, 15.8, 7.9)
  ols <- stats::lm(log(conc) ~ time)
  ols_lambda_z <- -unname(stats::coef(ols)[[2]])
  ols_sigma_mle <- sqrt(mean(stats::residuals(ols)^2))
  ols_clast_pred <- exp(unname(stats::predict(ols, newdata = data.frame(time = 12))))

  data <- data.frame(
    log_conc = log(conc),
    time = time,
    log_lloq = rep(log(0.1), length(time)),
    mask_blq = rep(FALSE, length(time))
  )
  fit <- PKNCA:::fit_half_life_tobit(data, tlast = 12)
  expect_equal(fit$lambda.z, ols_lambda_z, tolerance = 1e-8)
  expect_equal(fit$tobit.residual, ols_sigma_mle, tolerance = 1e-8)
  expect_equal(fit$clast.pred, ols_clast_pred, tolerance = 1e-8)

  # Through pk.calc.half.life() with manual selection
  res_man <- pk.calc.half.life(
    conc = conc, time = time, lloq = 0.1,
    hl_method = "tobit", manually.selected.points = TRUE
  )
  expect_equal(res_man$lambda.z, ols_lambda_z, tolerance = 1e-8)
  expect_equal(res_man$tobit.residual, ols_sigma_mle, tolerance = 1e-8)
  expect_equal(res_man$clast.pred, ols_clast_pred, tolerance = 1e-8)
})

test_that("Tobit half-life is invariant to time shifts of 0, 100, and 500 h", {
  base_time <- 0:5
  conc_exact <- 100 * exp(-0.2 * base_time)
  conc_noisy <- conc_exact * exp(c(0.03, -0.04, 0.02, -0.01, 0.03, -0.03))
  ols_noisy <- stats::lm(log(conc_noisy) ~ base_time)
  expected_noisy_lz <- -unname(stats::coef(ols_noisy)[[2]])

  for (shift in c(0, 100, 500)) {
    t_shifted <- base_time + shift
    # Noiseless exponential data
    res_exact <- pk.calc.half.life(
      conc = conc_exact, time = t_shifted, lloq = 0.01,
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
    )
    expect_equal(res_exact$lambda.z, 0.2, tolerance = 1e-6)
    expect_equal(res_exact$half.life, log(2) / 0.2, tolerance = 1e-6)
    expect_equal(res_exact$clast.pred, conc_exact[length(conc_exact)], tolerance = 1e-6)

    # Noisy data (exercises BFGS optimization at late times)
    res_noisy <- pk.calc.half.life(
      conc = conc_noisy, time = t_shifted, lloq = 0.01,
      hl_method = "tobit", manually.selected.points = TRUE
    )
    expect_equal(res_noisy$lambda.z, expected_noisy_lz, tolerance = 1e-6)
  }
})

test_that("Tobit half-life on censored data matches an independent Nelder-Mead reference", {
  # Independent MLE via Nelder-Mead in (a, b, log_sigma) on centred time
  ref_tobit_mle <- function(conc, time, lloq, start_par) {
    mask_blq <- conc < lloq
    log_conc <- log(pmax(conc, 0))
    log_lloq <- log(lloq)
    t_ref <- mean(time[!mask_blq])
    t_c <- time - t_ref
    nll <- function(p) {
      a <- p[1]
      b <- p[2]
      sigma <- exp(p[3])
      mu <- a - b * t_c
      -(
        sum(stats::dnorm(log_conc[!mask_blq], mean = mu[!mask_blq], sd = sigma, log = TRUE)) +
        sum(stats::pnorm(log_lloq[mask_blq], mean = mu[mask_blq], sd = sigma, log.p = TRUE))
      )
    }
    opt <- stats::optim(
      par = start_par,
      fn = nll,
      method = "Nelder-Mead",
      control = list(maxit = 10000, reltol = 1e-14)
    )
    list(
      convergence = opt$convergence,
      a = opt$par[1],
      lambda.z = opt$par[2],
      tobit.residual = exp(opt$par[3]),
      t_ref = t_ref
    )
  }

  # Censored profile with noisy above-LLOQ observations and 2 terminal BLQs
  time_1 <- c(0, 2, 4, 6, 8, 10, 12)
  conc_1 <- c(20.4, 13.1, 8.9, 5.2, 3.8, 0, 0)
  lloq_1 <- rep(2.5, length(time_1))
  ref_1 <- ref_tobit_mle(conc_1, time_1, lloq_1, c(log(8), 0.2, log(0.1)))
  expect_equal(ref_1$convergence, 0L)

  res_1 <- pk.calc.half.life(
    conc = conc_1, time = time_1, lloq = lloq_1,
    hl_method = "tobit", manually.selected.points = TRUE
  )
  expect_equal(res_1$lambda.z, ref_1$lambda.z, tolerance = 1e-6)
  expect_equal(res_1$half.life, log(2) / ref_1$lambda.z, tolerance = 1e-6)
  expect_equal(res_1$tobit.residual, ref_1$tobit.residual, tolerance = 1e-6)
  expect_equal(
    res_1$clast.pred,
    exp(ref_1$a - ref_1$lambda.z * (8 - ref_1$t_ref)),
    tolerance = 1e-6
  )

  # Same censored profile shifted by +500 h gives identical estimates
  res_1_shift <- pk.calc.half.life(
    conc = conc_1, time = time_1 + 500, lloq = lloq_1,
    hl_method = "tobit", manually.selected.points = TRUE
  )
  expect_equal(res_1_shift$lambda.z, ref_1$lambda.z, tolerance = 1e-6)
  expect_equal(res_1_shift$tobit.residual, ref_1$tobit.residual, tolerance = 1e-6)
  expect_equal(res_1_shift$clast.pred, res_1$clast.pred, tolerance = 1e-6)

  # 2 above-LLOQ points + 2 BLQ points (0 OLS residual df, finite interior MLE)
  time_2 <- c(0, 1, 2, 3)
  conc_2 <- c(1, 0.5, 0, 0)
  lloq_2 <- rep(0.1, 4)
  ref_2 <- ref_tobit_mle(conc_2, time_2, lloq_2, c(-0.4, 1.2, log(0.3)))
  expect_equal(ref_2$convergence, 0L)
  res_2 <- pk.calc.half.life(
    conc = conc_2, time = time_2, lloq = lloq_2,
    hl_method = "tobit", manually.selected.points = TRUE
  )
  expect_equal(res_2$lambda.z, ref_2$lambda.z, tolerance = 1e-6)
  expect_equal(res_2$tobit.residual, ref_2$tobit.residual, tolerance = 1e-6)
})

test_that("fit_half_life_tobit handles empty, single-point, and exact 2-point inputs", {
  # Empty data frame
  empty_df <- data.frame(
    log_conc = numeric(0),
    time = numeric(0),
    log_lloq = numeric(0),
    mask_blq = logical(0)
  )
  expect_warning(
    res_empty <- PKNCA:::fit_half_life_tobit(empty_df, tlast = NA_real_),
    class = "pknca_warning_tobit_too_few_points"
  )
  expect_true(is.na(res_empty$lambda.z))
  expect_true(is.na(res_empty$lambda.z.time.first))
  expect_equal(res_empty$lambda.z.n.points, 0L)

  # Single above-LLOQ point
  one_df <- data.frame(
    log_conc = log(1),
    time = 1,
    log_lloq = log(0.1),
    mask_blq = FALSE
  )
  expect_warning(
    res_one <- PKNCA:::fit_half_life_tobit(one_df, tlast = 1),
    class = "pknca_warning_tobit_too_few_points"
  )
  expect_true(is.na(res_one$lambda.z))

  # 2 above-LLOQ points with no BLQ (no OLS residual SD; exact boundary MLE)
  two_df <- data.frame(
    log_conc = log(c(1, 0.5)),
    time = c(0, 1),
    log_lloq = log(c(0.1, 0.1)),
    mask_blq = c(FALSE, FALSE)
  )
  expect_no_warning(res_two <- PKNCA:::fit_half_life_tobit(two_df, tlast = 1))
  expect_equal(res_two$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_two$tobit.residual, 0)
  expect_true(is.na(res_two$adj.tobit.residual))

  # Noiseless 3 above-LLOQ points + compatible BLQ strictly below the line
  comp_df <- data.frame(
    log_conc = c(log(c(1, 0.5, 0.25)), -Inf, -Inf),
    time = 0:4,
    log_lloq = rep(log(0.2), 5),
    mask_blq = c(FALSE, FALSE, FALSE, TRUE, TRUE)
  )
  expect_no_warning(res_comp <- PKNCA:::fit_half_life_tobit(comp_df, tlast = 2))
  expect_equal(res_comp$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_comp$tobit.residual, 0)
  expect_equal(res_comp$lambda.z.n.points.blq, 2L)
})

test_that("fit_half_life_tobit returns NA with warning on too few above-LLOQ points", {
  data <- data.frame(
    log_conc = log(c(0.05, 0.03)),
    time = c(1, 2),
    log_lloq = log(c(0.1, 0.1)),
    mask_blq = c(TRUE, TRUE)  # both BLQ
  )
  expect_warning(
    result <- PKNCA:::fit_half_life_tobit(data, tlast = 2),
    class = "pknca_warning_tobit_too_few_points"
  )
  expect_true(is.na(result$lambda.z))
  expect_true(is.na(result$half.life))
})

test_that("fit_half_life_tobit returns NA with warning on no variability", {
  data <- data.frame(
    log_conc = log(c(1, 1, 1)),
    time = c(0, 1, 2),
    log_lloq = log(c(0.1, 0.1, 0.1)),
    mask_blq = c(FALSE, FALSE, FALSE)
  )
  expect_warning(
    result <- PKNCA:::fit_half_life_tobit(data, tlast = 2),
    class = "pknca_warning_tobit_no_variability"
  )
  expect_true(is.na(result$lambda.z))
})

test_that("pk.calc.half.life hl_method='tobit' does not warn when an unchosen candidate window has no variability", {
  # Trailing 3 above-LLOQ points (t = 2, 3, 4) are identical (conc = 2); that
  # candidate window is skipped silently while the larger declining window
  # (t = 0..5) is selected.
  expect_no_warning(
    result <- pk.calc.half.life(
      conc = c(10, 5, 2, 2, 2, 0),
      time = 0:5,
      lloq = 0.5,
      hl_method = "tobit",
      allow.tmax.in.half.life = TRUE,
      min.hl.points = 3
    )
  )
  expect_equal(result$lambda.z, 0.541648890011, tolerance = 1e-6)
  expect_equal(result$half.life, 1.279698331045, tolerance = 1e-6)
  expect_equal(result$lambda.z.n.points, 6L)
  expect_equal(result$lambda.z.n.points.blq, 1L)
  expect_equal(result$lambda.z.time.first, 0)
})

test_that("pk.calc.half.life hl_method='tobit' requires lloq", {
  expect_error(
    pk.calc.half.life(
      conc = c(1, 0.5, 0.25),
      time = c(0, 1, 2),
      hl_method = "tobit"
    ),
    class = "pknca_error_lloq_required_tobit",
    regexp = "lloq must be provided"
  )
})

test_that("pk.calc.half.life hl_method='tobit' matches log-linear when no BLQ", {
  # Slightly noisy data (well above LLOQ) — Tobit and log-linear should agree closely.
  # Exact exponential data is avoided here because n_points == n_parameters in the
  # smallest window causes the optimizer's residual to degenerate toward 0.
  conc <- c(1.02, 0.49, 0.26, 0.123)   # ~2 % noise around exact decay
  time <- c(0, 1, 2, 3)
  lloq <- 0.01

  result_ll <- pk.calc.half.life(
    conc = conc, time = time,
    hl_method = "log-linear",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3
  )
  result_tobit <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3
  )
  ols_sigma_mle <- sqrt(mean(stats::residuals(stats::lm(log(conc) ~ time))^2))
  expect_equal(result_tobit$half.life, result_ll$half.life, tolerance = 1e-8)
  expect_equal(result_tobit$lambda.z, result_ll$lambda.z, tolerance = 1e-8)
  expect_equal(result_tobit$clast.pred, result_ll$clast.pred, tolerance = 1e-8)
  expect_equal(result_tobit$lambda.z.n.points, result_ll$lambda.z.n.points)
  expect_equal(result_tobit$lambda.z.time.first, result_ll$lambda.z.time.first)
  expect_equal(result_tobit$lambda.z.time.last, result_ll$lambda.z.time.last)
  # Tobit-specific columns present with exact values
  expect_equal(result_tobit$tobit.residual, ols_sigma_mle, tolerance = 1e-8)
  expect_equal(result_tobit$lambda.z.n.points.blq, 0L)
  # Log-linear-specific columns absent from Tobit result
  expect_null(result_tobit$r.squared)
  expect_null(result_tobit$adj.r.squared)
  expect_null(result_tobit$lambda.z.corrxy)
})

test_that("pk.calc.half.life hl_method='tobit' includes BLQ points and improves estimate", {
  # True exponential decay 2^(-t) has half-life = 1 (lambda.z = log(2)):
  # 1, 0.5, 0.25, 0.125, 0.0625, 0.03125 at t = 0..5.  With lloq = 0.08,
  # t = 4 and 5 are BLQ.  Upward noise near LLOQ at t = 3 (0.2 instead of 0.125)
  # biases log-linear upward when BLQ points are omitted; Tobit includes the
  # two BLQ points and estimates a half-life closer to 1.
  true_hl <- 1
  time <- 0:5
  lloq <- 0.08
  conc_obs <- c(1, 0.5, 0.25, 0.2, 0, 0)

  result_ll <- pk.calc.half.life(
    conc = conc_obs, time = time,
    hl_method = "log-linear",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3
  )
  result_tobit <- pk.calc.half.life(
    conc = conc_obs, time = time, lloq = lloq,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3
  )
  expect_equal(result_ll$lambda.z.n.points, 4L)
  expect_equal(result_tobit$lambda.z.n.points, 6L)
  expect_equal(result_tobit$lambda.z.n.points.blq, 2L)
  expect_equal(result_ll$half.life, 1.255369169267, tolerance = 1e-6)
  expect_equal(result_ll$lambda.z, 0.552146091786, tolerance = 1e-6)
  expect_equal(result_tobit$half.life, 1.117481949779, tolerance = 1e-6)
  expect_equal(result_tobit$lambda.z, 0.620275952285, tolerance = 1e-6)
  expect_lt(abs(result_tobit$half.life - true_hl), abs(result_ll$half.life - true_hl))
})

test_that("pk.calc.half.life hl_method='tobit' lambda.z.n.points counts all (including BLQ)", {
  conc_obs <- c(2, 1, 0.5, 0, 0)  # 3 above-LLOQ and 2 BLQ
  time <- 0:4
  lloq <- 0.1

  result <- pk.calc.half.life(
    conc = conc_obs, time = time, lloq = lloq,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3
  )
  # lambda.z.n.points includes both above-LLOQ and BLQ points
  expect_equal(result$lambda.z.n.points, 5L)
  expect_equal(result$lambda.z.n.points.blq, 2L)
  expect_equal(result$lambda.z.time.first, 0)
  expect_equal(result$lambda.z.time.last, 4)
  expect_equal(result$lambda.z, 1.034359699287, tolerance = 1e-6)
  expect_equal(result$half.life, 0.670121990481, tolerance = 1e-6)
})

test_that("pk.calc.half.life hl_method='tobit' warns with too few above-LLOQ points", {
  conc_obs <- c(1, 0, 0, 0)  # only 1 above LLOQ
  time <- c(0, 1, 2, 3)
  lloq <- 0.1

  expect_warning(
    result <- pk.calc.half.life(
      conc = conc_obs, time = time, lloq = lloq,
      hl_method = "tobit",
      allow.tmax.in.half.life = TRUE,
      min.hl.points = 3
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_true(is.na(result$lambda.z))
})

test_that("pk.calc.half.life hl_method='tobit' manually.selected.points works", {
  conc <- c(1, 0.5, 0.25, 0, 0)
  time <- c(0, 1, 2, 3, 4)
  lloq <- 0.1

  result <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit",
    manually.selected.points = TRUE,
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(result$lambda.z, 0.775965230301, tolerance = 1e-6)
  expect_equal(result$half.life, 0.893270926961, tolerance = 1e-6)
  expect_equal(result$tobit.residual, 0.078486332155, tolerance = 1e-6)
  expect_equal(result$adj.tobit.residual, 0.110996435395, tolerance = 1e-6)
  expect_equal(result$lambda.z.n.points, 5L)
  expect_equal(result$lambda.z.n.points.blq, 2L)
  expect_equal(result$lambda.z.time.first, 0)
  expect_equal(result$lambda.z.time.last, 4)
})

test_that("pk.calc.half.life hl_method='tobit' scalar lloq is broadcast correctly", {
  conc <- c(1, 0.5, 0.25, 0)
  time <- c(0, 1, 2, 3)
  # Single scalar lloq should work identically to a vector of the same value
  result_scalar <- pk.calc.half.life(
    conc = conc, time = time, lloq = 0.1,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 2
  )
  result_vec <- pk.calc.half.life(
    conc = conc, time = time, lloq = rep(0.1, 4),
    hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 2
  )
  expect_equal(result_scalar, result_vec)
  expect_equal(result_scalar$half.life, 0.893270927465, tolerance = 1e-6)
  expect_equal(result_scalar$lambda.z.n.points, 4L)
  expect_equal(result_scalar$lambda.z.n.points.blq, 1L)
})

test_that("pk.calc.half.life hl_method='tobit' global option is respected", {
  local_pknca_options(hl_method = "tobit")
  result <- pk.calc.half.life(
    conc = c(1.02, 0.49, 0.26, 0.123, 0.064),
    time = c(0, 1, 2, 3, 4),
    lloq = 0.01,
    allow.tmax.in.half.life = TRUE, min.hl.points = 3
  )
  expect_equal(result$lambda.z, 0.691957068156, tolerance = 1e-6)
  expect_equal(result$half.life, 1.001719922317, tolerance = 1e-6)
  expect_equal(result$tobit.residual, 0.023307888415, tolerance = 1e-6)
  expect_equal(result$lambda.z.n.points, 5L)
  expect_equal(result$lambda.z.n.points.blq, 0L)
  expect_null(result$r.squared)
})

test_that("pk.nca() wires the PKNCAconc lloq through to the Tobit half-life", {
  lloq <- 1.0
  conc_true <- c(10, 5, 2.5, 1.25, 0.5, 0.2)
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 3, 4, 5),
    # Observations below the LLOQ are reported as zero
    conc = ifelse(conc_true < lloq, 0, conc_true)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, lloq = lloq)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3)
  )
  res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  # Dose at time = 0 excludes t = 0 from the fit; passing time.dose = 0 aligns
  # the direct call so both fit the exact same 5 points (t = 1..5, 2 BLQ).
  direct <- pk.calc.half.life(
    conc = d_conc$conc, time = d_conc$time, lloq = lloq,
    time.dose = 0, duration.dose = 0,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
  )
  expect_equal(res$PPORRES[res$PPTESTCD == "half.life"], direct$half.life, tolerance = 1e-12)
  expect_equal(res$PPORRES[res$PPTESTCD == "half.life"], 1, tolerance = 1e-12)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z"], direct$lambda.z, tolerance = 1e-12)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z"], log(2), tolerance = 1e-12)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points"], direct$lambda.z.n.points)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points"], 5)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.time.first"], direct$lambda.z.time.first)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.time.first"], 1)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.time.last"], 5)
  # BLQ points were retained in the fit (the purpose of the Tobit method)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points.blq"], direct$lambda.z.n.points.blq)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points.blq"], 2)
})

test_that("pk.nca() accepts a per-observation lloq column for the Tobit half-life", {
  lloq <- 1.0
  conc_true <- c(10, 5, 2.5, 1.25, 0.5, 0.2)
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 3, 4, 5),
    conc = ifelse(conc_true < lloq, 0, conc_true),
    my_lloq = lloq
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, lloq = "my_lloq")
  expect_equal(o_conc$columns$lloq, "my_lloq")
  o_data <- PKNCAdata(
    o_conc, PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3)
  )
  res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  direct <- pk.calc.half.life(
    conc = d_conc$conc, time = d_conc$time, lloq = lloq,
    time.dose = 0, duration.dose = 0,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
  )
  expect_equal(res$PPORRES[res$PPTESTCD == "half.life"], direct$half.life, tolerance = 1e-12)
  expect_equal(res$PPORRES[res$PPTESTCD == "half.life"], 1, tolerance = 1e-12)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z"], direct$lambda.z, tolerance = 1e-12)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points"], direct$lambda.z.n.points)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points"], 5)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.time.first"], direct$lambda.z.time.first)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.time.first"], 1)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points.blq"], 2)
})

test_that("pk.calc.half.life log-linear result is unaffected by Tobit additions", {
  # Existing log-linear behaviour should be completely unchanged
  result <- pk.calc.half.life(
    conc = c(1, 0.5, 0.25),
    time = c(0, 1, 2),
    min.hl.points = 3,
    allow.tmax.in.half.life = TRUE,
    adj.r.squared.factor = 0.0001
  )
  expect_equal(result$half.life, 1)
  expect_false(is.na(result$r.squared))
  expect_false(is.na(result$adj.r.squared))
  expect_null(result$tobit.residual)
  expect_null(result$lambda.z.n.points.blq)
})

test_that("pk.calc.half.life drops explicit tmax/tlast when no concentration variability (#503)", {
  # Lines 259-260: ret$tmax and ret$tlast are nulled when sd=0 and tmax/tlast
  # are passed explicitly.
  result <- suppressMessages(
    pk.calc.half.life(
      conc = c(1, 1, 1, 1),
      time = c(0, 1, 2, 3),
      tmax = 0,
      tlast = 3,
      min.hl.points = 3,
      allow.tmax.in.half.life = TRUE,
      adj.r.squared.factor = 0.0001,
      check = FALSE
    )
  )
  expect_equal(attr(result, "exclude"), "No point variability in concentrations for half-life calculation")
  expect_null(result$tmax)
  expect_null(result$tlast)
})

test_that("pk.calc.half.life tobit uses allow.tmax.in.half.life=FALSE", {
  # Use data where tmax is at time=1 so excluding vs. including tmax flips
  # whether min.hl.points is met.
  conc <- c(0, 4, 2, 1, 0)
  time <- 0:4
  lloq <- 0.1
  # FALSE (strict >): keep time > 1 -> only 2 above-LLOQ points < min.hl.points=3
  expect_warning(
    pk.calc.half.life(conc, time, lloq = lloq, hl_method = "tobit",
                      allow.tmax.in.half.life = FALSE, min.hl.points = 3),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  # TRUE (>=): keep time >= 1 -> 3 above-LLOQ points meets min.hl.points=3 -> fits
  result_true <- pk.calc.half.life(conc, time, lloq = lloq, hl_method = "tobit",
                                   allow.tmax.in.half.life = TRUE, min.hl.points = 3)
  expect_equal(result_true$lambda.z, 1.290477946324, tolerance = 1e-6)
  expect_equal(result_true$half.life, 0.537124390645, tolerance = 1e-6)
  expect_equal(result_true$lambda.z.time.first, 1)
  expect_equal(result_true$lambda.z.n.points, 4L)
  expect_equal(result_true$lambda.z.n.points.blq, 1L)
})

test_that("pk.calc.half.life tobit with time.dose filters data_tobit", {
  # Automatic selection filters data_tobit to time > max(time.dose + duration.dose)
  conc <- c(4, 3, 2, 1)
  time <- c(1, 2, 3, 4)
  lloq <- 0.1
  # end.dose = time.dose + duration.dose = 0 + 4 = 4: all conc times <= 4
  # so data_tobit becomes empty after filtering time > 4
  expect_warning(
    result <- pk.calc.half.life(
      conc = conc, time = time, lloq = lloq,
      hl_method = "tobit",
      time.dose = 0, duration.dose = 4,
      allow.tmax.in.half.life = TRUE,
      check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_true(is.na(result$lambda.z))

  # With manually.selected.points = TRUE and empty data_tobit (all NA), we expect a warning
  expect_warning(
    result_empty <- pk.calc.half.life(
      conc = rep(NA_real_, 4), time = time, lloq = lloq,
      hl_method = "tobit",
      manually.selected.points = TRUE,
      check = FALSE
    ),
    class = "pknca_warning_no_halflife_data_tobit",
    regexp = "No data to manually fit for half-life"
  )
  expect_true(is.na(result_empty$lambda.z))
})

test_that("pk.calc.half.life tobit tie-breaking prefers largest window", {
  # When two windows tie on selection_criterion, the one with more points is
  # selected.
  # A huge finite LLOQ on row 1 makes it a BLQ row with pnorm(log(1e100))=1
  # (log-likelihood contribution 0 in double precision), so windows j=1 (6 rows)
  # and j=2 (5 rows) have tobit.residual values that are equal in double
  # precision.  A real BLQ row at the end prevents smaller windows from overfitting.
  conc <- c(100, 0.53, 0.24, 0.13, 0.076, 0.001)
  time <- 0:5
  lloq <- c(1e100, 0.005, 0.005, 0.005, 0.005, 0.005)

  # Verify the tie: fit with vs without the large-lloq row must give equal residual
  d <- data.frame(
    conc    = as.numeric(conc), time = as.numeric(time),
    lloq    = as.numeric(lloq),
    mask_blq = conc < lloq,
    log_lloq = log(lloq),
    log_conc = log(conc)
  )
  fit_j1 <- PKNCA:::fit_half_life_tobit(d,      tlast = 5)
  fit_j2 <- PKNCA:::fit_half_life_tobit(d[-1, ], tlast = 5)
  expect_equal(fit_j1$tobit.residual, fit_j2$tobit.residual,
               info = "large-lloq row contributes 0 to LL; residuals must be identical")

  # Tie-breaking must select window j=1 (6 rows) over j=2 (5 rows)
  result <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 2,
    tobit_n_points_penalty = 0
  )
  expect_false(is.na(result$lambda.z))
  expect_equal(result$lambda.z.n.points, 6L)
})

test_that("fit_half_life_tobit warns on optimization non-convergence", {
  # Force non-convergence by setting maxit = 1 via tobit_optim_control on a
  # single manual fit so optim() stops with convergence code 1 and returns NA.
  conc <- c(1.02, 0.49, 0.26, 0.123, 0.064)
  time <- c(0, 1, 2, 3, 4)
  lloq <- 0.01
  expect_warning(
    result <- pk.calc.half.life(
      conc = conc, time = time, lloq = lloq,
      hl_method = "tobit",
      manually.selected.points = TRUE,
      tobit_optim_control = list(maxit = 1)
    ),
    class = "pknca_warning_tobit_no_convergence"
  )
  expect_true(is.na(result$lambda.z))
  expect_true(is.na(result$half.life))
})

test_that("pk.calc.half.life tobit manually.selected.points sets exclude for negative half-life", {
  # Monotonically increasing concentrations → positive log-linear slope →
  # lambda.z = -slope < 0 → half.life = log(2)/lambda.z < 0 → line 374 reached.
  conc <- c(1, 2, 4, 8)
  time <- 0:3
  lloq <- rep(0.1, 4)
  result <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit",
    manually.selected.points = TRUE,
    min.hl.points = 2
  )
  expect_equal(
    attr(result, "exclude"),
    "Negative half-life estimated with manually-selected points"
  )
  fit_cols <- setdiff(names(result), c("tmax", "tlast"))
  expect_true(all(is.na(unlist(result[fit_cols]))))
  expect_true("lambda.z.n.points.blq" %in% fit_cols)
})

test_that("span.ratio is described as span over half-life, not the inverse (#582)", {
  # ret$span.ratio <- (max(data$time) - min(data$time))/ret$half.life
  expect_equal(get.interval.cols()[["span.ratio"]]$desc, "Ratio of lambda.z time span to half-life")
})

# Refit a half-life from the concentrations used, for testing get_halflife_fit()
halflife_fit_by_lm <- function(d) {
  fit <- stats::lm(log(conc) ~ Time, data = d)
  data.frame(
    Subject = as.character(d$Subject[1]),
    intercept = unname(stats::coef(fit)[1]),
    slope = unname(stats::coef(fit)[2]),
    time_first = min(d$Time),
    time_last = max(d$Time)
  )
}

test_that("get_halflife_fit method (1: PKNCAdata, 2: PKNCAresults)", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  hl_fit1 <- suppressMessages(get_halflife_fit(o_data))
  hl_fit2 <- suppressMessages(get_halflife_fit(o_nca))

  expect_equal(hl_fit1, hl_fit2)
  expect_named(hl_fit2, c("Subject", "start", "end", "intercept", "slope", "time_first", "time_last"))
  expect_equal(as.character(hl_fit2$Subject), c("6", "7", "8", "11", "3", "2", "4", "9", "12", "10", "1", "5"))
  expect_equal(
    hl_fit2$intercept,
    c(2.0334043955261, 2.28854976005424, 2.17040271754659, 2.1475943307927,
      2.52971150145858, 2.41123733696293, 2.59275546723663, 2.12464810390587,
      2.82449347826545, 2.65770546248091, 2.36878509420585, 2.55109229061238)
  )
  expect_equal(
    hl_fit2$slope,
    c(-0.0877957400561703, -0.0883364961379133, -0.0814505399453018,
      -0.0954585598642771, -0.102444314109434, -0.104086443688432,
      -0.0992870205306231, -0.0824586341803179, -0.110259489451627,
      -0.0749598237757766, -0.0484569969657748, -0.08661888398182)
  )
  expect_equal(
    hl_fit2$time_first,
    c(2.03, 6.98, 3.53, 9.03, 9, 7.03, 9.02, 8.8, 9.03, 9.38, 9.05, 7.02)
  )
  expect_equal(
    hl_fit2$time_last,
    c(23.85, 24.22, 24.12, 24.08, 24.17, 24.3, 24.65, 24.43, 24.15, 23.7, 24.37, 24.35)
  )

  # The slope is -lambda.z and the line goes through clast.pred at tlast
  d_res <- as.data.frame(o_nca)
  lambda_z <- d_res$PPORRES[d_res$PPTESTCD %in% "lambda.z"]
  clast_pred <- d_res$PPORRES[d_res$PPTESTCD %in% "clast.pred"]
  tlast <- d_res$PPORRES[d_res$PPTESTCD %in% "tlast"]
  expect_equal(hl_fit2$slope, -lambda_z)
  expect_equal(exp(hl_fit2$intercept + hl_fit2$slope*tlast), clast_pred)

  # Other analyses that depend on half-life trigger the half-life calculation
  o_data_auc <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, aucinf.obs = TRUE))
  expect_equal(suppressMessages(get_halflife_fit(o_data_auc)), hl_fit2)
})

test_that("get_halflife_fit times are on the concentration time scale, not interval-relative", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 5, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_fit <- suppressMessages(get_halflife_fit(o_nca))

  # Refit the points that get_halflife_points() reports were used, using the
  # original (unshifted) times, and confirm that the reported fit matches.
  d_used <- Theoph
  d_used$used <- suppressMessages(get_halflife_points(o_nca))
  d_used <- d_used[d_used$used %in% TRUE, ]
  refit <-
    lapply(
      split(d_used, droplevels(d_used$Subject)),
      halflife_fit_by_lm
    )
  refit <- do.call(rbind, refit)
  hl_fit_ordered <- hl_fit[order(as.character(hl_fit$Subject)), ]
  refit_ordered <- refit[order(as.character(refit$Subject)), ]

  expect_equal(hl_fit_ordered$intercept, refit_ordered$intercept)
  expect_equal(hl_fit_ordered$slope, refit_ordered$slope)
  expect_equal(hl_fit_ordered$time_first, refit_ordered$time_first)
  expect_equal(hl_fit_ordered$time_last, refit_ordered$time_last)
  # All times used are within the interval, so they must be at or after start
  expect_true(all(hl_fit$time_first >= 5))
})

test_that("get_halflife_fit gives one row per group and interval", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = c(0, 5), end = Inf, half.life = TRUE))
  hl_fit <- suppressMessages(get_halflife_fit(o_data))

  expect_equal(nrow(hl_fit), 24)
  expect_equal(sort(unique(hl_fit$start)), c(0, 5))
  # Subject 6 loses its two earliest points when the interval starts at 5, so
  # the two intervals must not give the same fit
  fit_6 <- hl_fit[hl_fit$Subject %in% "6", ]
  expect_equal(fit_6$time_first, c(2.03, 9.22))
  expect_false(isTRUE(all.equal(fit_6$slope[1], fit_6$slope[2])))
})

test_that("get_halflife_fit gives NA for excluded results", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_fit <- suppressMessages(get_halflife_fit(o_nca))
  hl_fit_excl <- suppressMessages(get_halflife_fit(exclude(o_nca, FUN = exclude_nca_span.ratio(2.5))))

  # The rows are kept so that the interval is still visible, but the whole fit
  # is NA rather than partially reported
  expect_equal(nrow(hl_fit_excl), nrow(hl_fit))
  expect_equal(as.character(hl_fit_excl$Subject[!is.na(hl_fit_excl$slope)]), c("6", "2"))
  mask_kept <- !is.na(hl_fit_excl$slope)
  expect_equal(hl_fit_excl$slope[mask_kept], hl_fit$slope[mask_kept])
  expect_equal(hl_fit_excl$intercept[mask_kept], hl_fit$intercept[mask_kept])
  expect_true(all(is.na(hl_fit_excl$intercept[!mask_kept])))
  expect_true(all(is.na(hl_fit_excl$time_first[!mask_kept])))
  expect_true(all(is.na(hl_fit_excl$time_last[!mask_kept])))
})

test_that("get_halflife_fit works with units", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject, concu = "mg/L", timeu = "hr")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  hl_fit_units <- suppressMessages(get_halflife_fit(o_data))

  o_conc_nounits <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data_nounits <- PKNCAdata(o_conc_nounits, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  hl_fit_nounits <- suppressMessages(get_halflife_fit(o_data_nounits))

  # The unit columns must not become grouping columns, and the fit is on the
  # original (not preferred) unit scale, so it is unchanged by adding units
  expect_equal(hl_fit_units, hl_fit_nounits)
})

test_that("get_halflife_fit gives NA fits when no half-life was calculated", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 24, cmax = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  fit <- get_halflife_fit(o_nca)
  expect_named(fit, c("Subject", "start", "end", "intercept", "slope", "time_first", "time_last"))
  expect_equal(nrow(fit), 12)
  expect_true(all(is.na(fit[, c("intercept", "slope", "time_first", "time_last")])))
  expect_equal(get_halflife_fit(o_data), fit)
})

test_that("get_halflife_curve spans the fit and lies on the fit line", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_fit <- suppressMessages(get_halflife_fit(o_nca))
  hl_curve <- suppressMessages(get_halflife_curve(o_nca))

  expect_named(hl_curve, c("Subject", "start", "end", "time", "conc"))
  expect_equal(nrow(hl_curve), 12*50)
  expect_false(any(is.na(hl_curve$conc)))

  # Without tout, the times span the concentrations used for the fit exactly
  curve_6 <- hl_curve[hl_curve$Subject %in% "6", ]
  expect_equal(nrow(curve_6), 50)
  expect_equal(min(curve_6$time), hl_fit$time_first[hl_fit$Subject %in% "6"])
  expect_equal(max(curve_6$time), hl_fit$time_last[hl_fit$Subject %in% "6"])
  # Equally-spaced
  expect_equal(diff(range(diff(curve_6$time))), 0)

  # Every concentration is on the line from get_halflife_fit()
  fit_by_row <- hl_fit[match(hl_curve$Subject, hl_fit$Subject), ]
  expect_equal(hl_curve$conc, exp(fit_by_row$intercept + fit_by_row$slope*hl_curve$time))

  # n is honored
  expect_equal(nrow(suppressMessages(get_halflife_curve(o_nca, n = 3))), 12*3)

  # A PKNCAdata object gives the same answer as a PKNCAresults object
  expect_equal(suppressMessages(get_halflife_curve(o_data)), hl_curve)
})

test_that("get_halflife_curve extrapolates later but not earlier by default", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  # Subject 6 uses 2.03 to 23.85, so 1 is before the fit and 36 is after it
  tout <- c(1, 12, 36)
  hl_curve <- suppressMessages(get_halflife_curve(o_nca, tout = tout))

  expect_equal(nrow(hl_curve), 12*3)
  expect_equal(hl_curve$time, rep(tout, times = 12))
  curve_6 <- hl_curve[hl_curve$Subject %in% "6", ]
  expect_true(is.na(curve_6$conc[curve_6$time == 1]))
  expect_equal(curve_6$conc[curve_6$time == 12], 2.66407129538531)
  expect_equal(curve_6$conc[curve_6$time == 36], 0.323925332013977)

  # Turning each extrapolation around
  curve_early <- suppressMessages(get_halflife_curve(o_nca, tout = tout, extrapolate_earlier = TRUE))
  curve_late <- suppressMessages(get_halflife_curve(o_nca, tout = tout, extrapolate_later = FALSE))
  expect_false(any(is.na(curve_early$conc)))
  expect_true(all(is.na(curve_late$conc[curve_late$time == 36])))
  # Times within the fit are not touched by either option
  expect_equal(curve_early$conc[curve_early$time == 12], hl_curve$conc[hl_curve$time == 12])
  expect_equal(curve_late$conc[curve_late$time == 12], hl_curve$conc[hl_curve$time == 12])
  # Extrapolating earlier continues the same line
  hl_fit <- suppressMessages(get_halflife_fit(o_nca))
  expect_equal(
    curve_early$conc[curve_early$time == 1],
    exp(hl_fit$intercept + hl_fit$slope*1)
  )
})

test_that("get_halflife_curve gives all concentrations for a full interval of times", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_curve <- suppressMessages(get_halflife_curve(o_nca, tout = c(12, 24, 36)))

  expect_equal(as.character(hl_curve$Subject), rep(c("6", "7", "8", "11", "3", "2", "4", "9", "12", "10", "1", "5"), each = 3))
  expect_equal(
    hl_curve$conc,
    c(2.66407129538531, 0.928956499986191, 0.323925332013977, 3.41614187104158,
      1.18349728123428, 0.410013947770227, 3.29694485521297, 1.24059333216816,
      0.46681757912529, 2.72397337067147, 0.866397814374815, 0.275569937957367,
      3.67069028209821, 1.07363271909938, 0.314024645757321, 3.19695889523329,
      0.916826240532077, 0.262928108516341, 4.06052071724696, 1.23351396023302,
      0.374719597815858, 3.11162312049232, 1.15678069450622, 0.430046160272315,
      4.48787629728025, 1.19514286606068, 0.318272246309765, 5.80191234098495,
      2.36001905194332, 0.959974849359743, 5.97330951016178, 3.33948688194781,
      1.86700063268603, 4.53427717527063, 1.6035807140397, 0.567118199227991)
  )
})

test_that("get_halflife_curve gives NA where there is no fit", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))
  o_nca_excl <- exclude(o_nca, FUN = exclude_nca_span.ratio(2.5))

  # Without tout there are no times to generate, so one NA row marks the group
  curve_n <- suppressMessages(get_halflife_curve(o_nca_excl))
  expect_equal(nrow(curve_n), 2*50 + 10)
  expect_equal(as.character(unique(curve_n$Subject[is.na(curve_n$time)])),
               c("7", "8", "11", "3", "4", "9", "12", "10", "1", "5"))
  expect_true(all(is.na(curve_n$conc[is.na(curve_n$time)])))
  expect_false(any(is.na(curve_n$conc[!is.na(curve_n$time)])))

  # With tout the times are known, so the rows are kept with an NA concentration
  curve_t <- suppressMessages(get_halflife_curve(o_nca_excl, tout = c(12, 24)))
  expect_equal(nrow(curve_t), 12*2)
  expect_false(any(is.na(curve_t$time)))
  expect_true(all(is.na(curve_t$conc[!curve_t$Subject %in% c("6", "2")])))
  expect_false(any(is.na(curve_t$conc[curve_t$Subject %in% c("6", "2")])))
})

test_that("get_halflife_curve validates its arguments", {
  o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  expect_error(get_halflife_curve(o_nca, n = 0), regexp = "Must be >= 1")
  expect_error(get_halflife_curve(o_nca, tout = c(1, NA)), regexp = "Contains missing values")
  expect_error(get_halflife_curve(o_nca, tout = Inf), regexp = "Must be finite")
  expect_error(get_halflife_curve(o_nca, tout = -Inf), regexp = "Must be finite")
  expect_error(get_halflife_curve(o_nca, tout = c(12, Inf)), regexp = "Must be finite")
  expect_error(get_halflife_curve(o_nca, tout = numeric(0)), regexp = "length >= 1")
  expect_error(get_halflife_curve(o_nca, tout = "A"), regexp = "Must be of type 'numeric'")
  expect_error(get_halflife_curve(o_nca, extrapolate_earlier = "yes"), regexp = "Must be of type 'logical flag'")
  expect_error(get_halflife_curve(o_nca, extrapolate_later = NA), regexp = "May not be NA")
})

test_that("get_halflife_fit and get_halflife_curve exclude secondary _ref and _ref_vary columns", {
  d_conc <- data.frame(
    subject = rep(1:2, each = 10),
    treatment = rep(rep(c("iv", "oral"), each = 5), 2),
    time = rep(c(0, 1, 2, 3, 4), 4),
    conc = rep(c(16, 8, 4, 2, 1, 0, 8, 4, 2, 1), 2)
  )
  d_dose <- data.frame(
    subject = rep(1:2, each = 2),
    treatment = rep(c("iv", "oral"), 2),
    time = 0,
    dose = 100,
    route = rep(c("intravascular", "extravascular"), 2)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment + subject, route = "route")
  intervals <- data.frame(
    treatment = c("iv", "oral"),
    start = 0,
    end = Inf,
    half.life = TRUE,
    aucinf.obs = TRUE,
    f.inf.obs = c(FALSE, TRUE)
  )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals, group_ref = data.frame(treatment = "iv"))
  o_nca <- suppressMessages(pk.nca(o_data))

  # Confirm the results table actually carries <group>_ref columns
  expect_true(all(c("treatment_ref", "subject_ref") %in% names(as.data.frame(o_nca))))

  fit_nca <- get_halflife_fit(o_nca)
  fit_data <- get_halflife_fit(o_data)
  expect_equal(fit_nca, fit_data)
  expect_named(
    fit_nca,
    c("treatment", "subject", "start", "end", "intercept", "slope", "time_first", "time_last")
  )
  expect_equal(nrow(fit_nca), 4)
  expect_equal(fit_nca$intercept, rep(log(16), 4), tolerance = 1e-12)
  expect_equal(fit_nca$slope, rep(-log(2), 4), tolerance = 1e-12)
  expect_equal(fit_nca$time_first, c(1, 2, 1, 2))
  expect_equal(fit_nca$time_last, rep(4, 4))

  curve_nca <- get_halflife_curve(o_nca, tout = c(2, 4, 6))
  expect_named(curve_nca, c("treatment", "subject", "start", "end", "time", "conc"))
  expect_equal(nrow(curve_nca), 12)
  expect_equal(curve_nca$conc, rep(c(4, 1, 0.25), 4), tolerance = 1e-12)

  # Parameter linkage columns (<param>_ref and <param>_ref_vary) kept via
  # keep_interval_cols are excluded from grouping as well.
  o_data_link <-
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(
        treatment = c("iv", "oral"),
        start = 0,
        end = Inf,
        half.life = TRUE,
        aucinf.obs = TRUE
      )
    )
  o_data_link <-
    interval_add_secondary(
      o_data_link,
      param = "f.inf.obs",
      target = data.frame(treatment = "oral"),
      reference = data.frame(treatment = "iv"),
      ref_vary = "treatment"
    )
  o_data_link$options$keep_interval_cols <- c("f.inf.obs_ref", "f.inf.obs_ref_vary")
  o_nca_link <- suppressMessages(pk.nca(o_data_link))
  expect_true(all(c("f.inf.obs_ref", "f.inf.obs_ref_vary") %in% names(as.data.frame(o_nca_link))))
  expect_equal(get_halflife_fit(o_nca_link), fit_nca)
  expect_equal(get_halflife_fit(o_data_link), fit_nca)
  expect_equal(get_halflife_curve(o_nca_link, tout = c(2, 4, 6)), curve_nca)

  # A user grouping column whose name ends in _ref (without a matching base
  # column or registered parameter) is kept as a grouping column.
  d_user_ref <- data.frame(
    study_ref = "S1",
    subject = 1,
    time = c(0, 1, 2, 3, 4),
    conc = c(0, 8, 4, 2, 1)
  )
  expect_warning(
    o_conc_uref <- PKNCAconc(d_user_ref, conc ~ time | study_ref + subject),
    class = "pknca_warning_group_col_ref_suffix"
  )
  o_data_uref <-
    PKNCAdata(
      o_conc_uref,
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
    )
  fit_uref <- get_halflife_fit(suppressMessages(pk.nca(o_data_uref)))
  expect_named(
    fit_uref,
    c("study_ref", "subject", "start", "end", "intercept", "slope", "time_first", "time_last")
  )
  expect_equal(fit_uref$study_ref, "S1")
  expect_equal(fit_uref$slope, -log(2), tolerance = 1e-12)
})

test_that("an interval split by imputation method keeps a fit for each method", {
  # aucinf.obs with start_conc0 and half.life without imputation:  both rows
  # calculate the half-life, and the results keep the imputation to tell them
  # apart even though the fits agree.
  d_conc <- data.frame(subject = 1, time = c(1, 2, 3, 4), conc = c(8, 4, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  int_split <- data.frame(
    start = c(0, 0),
    end = c(Inf, Inf),
    aucinf.obs = c(TRUE, FALSE),
    half.life = c(FALSE, TRUE),
    impute = c("start_conc0", NA_character_)
  )
  o_data <- PKNCAdata(o_conc, intervals = int_split)
  o_nca <- suppressMessages(pk.nca(o_data))
  # The results keep the column without changing the stored options, so a
  # later calculation on intervals that are not split does not keep it
  expect_null(o_nca$data$options$keep_interval_cols)
  expect_equal(interval_keep_cols(o_nca$data), "impute")
  o_data_unsplit <- as_PKNCAdata(o_nca)
  o_data_unsplit$intervals <- o_data_unsplit$intervals[2, ]
  expect_false("impute" %in% names(as.data.frame(suppressMessages(pk.nca(o_data_unsplit)))))
  res_hl <- as.data.frame(o_nca)
  res_hl <- res_hl[res_hl$PPTESTCD %in% "half.life", ]
  expect_equal(res_hl$impute, c("start_conc0", NA_character_))
  expect_equal(res_hl$PPORRES, c(1, 1))

  fit_nca <- get_halflife_fit(o_nca)
  expect_named(
    fit_nca,
    c("subject", "start", "end", "impute", "intercept", "slope", "time_first", "time_last")
  )
  expect_equal(fit_nca$impute, c("start_conc0", NA_character_))
  expect_equal(fit_nca$intercept, rep(log(16), 2), tolerance = 1e-12)
  expect_equal(fit_nca$slope, rep(-log(2), 2), tolerance = 1e-12)
  expect_equal(fit_nca$time_first, c(2, 2))
  expect_equal(fit_nca$time_last, c(4, 4))
  expect_equal(get_halflife_fit(o_data), fit_nca)

  curve_nca <- get_halflife_curve(o_nca, tout = c(1, 2, 4, 5))
  expect_equal(curve_nca$impute, rep(c("start_conc0", NA_character_), each = 4))
  expect_equal(curve_nca$conc, rep(c(NA_real_, 4, 1, 0.5), 2), tolerance = 1e-12)
  expect_equal(get_halflife_curve(o_data, tout = c(1, 2, 4, 5)), curve_nca)

  # Both fits used the same rows, so the points are reported once
  expect_equal(get_halflife_points(o_nca), c(FALSE, TRUE, TRUE, TRUE))
  expect_equal(get_halflife_points(o_data), c(FALSE, TRUE, TRUE, TRUE))

  # Rows with the same imputation method do not split the interval
  int_same <- int_split
  int_same$impute <- c("start_conc0", "start_conc0")
  o_nca_same <- suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = int_same)))
  expect_null(o_nca_same$data$options$keep_interval_cols)

  # The imputation changes the fit (start_predose moves the predose sample to
  # time 0 and allow.tmax.in.half.life lets it into the fit):  each method has
  # its own fit.
  d_diff <- data.frame(subject = 1, time = c(-0.1, 1, 2, 3), conc = c(16, 8, 4, 2))
  int_diff <- data.frame(
    start = c(0, 0),
    end = c(Inf, Inf),
    aucinf.obs = c(TRUE, FALSE),
    half.life = c(FALSE, TRUE),
    impute = c("start_predose", NA_character_)
  )
  o_data_diff <-
    PKNCAdata(
      PKNCAconc(d_diff, conc ~ time | subject),
      intervals = int_diff,
      options = list(allow.tmax.in.half.life = TRUE)
    )
  o_nca_diff <- suppressMessages(pk.nca(o_data_diff))
  fit_diff <- get_halflife_fit(o_nca_diff)
  expect_equal(fit_diff$impute, c("start_predose", NA_character_))
  expect_equal(fit_diff$time_first, c(0, 1))
  expect_equal(fit_diff$time_last, c(3, 3))
  expect_equal(fit_diff$intercept, c(log(16), log(16)), tolerance = 1e-12)
  expect_equal(get_halflife_fit(o_data_diff), fit_diff)

  # An interval of tlast only has no fit
  int_tlast <- data.frame(
    start = c(0, 0, 0),
    end = c(Inf, Inf, 3),
    tlast = c(TRUE, FALSE, TRUE),
    half.life = c(FALSE, TRUE, FALSE),
    impute = c("start_conc0", NA_character_, NA_character_)
  )
  o_nca_tlast <- suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = int_tlast)))
  fit_tlast <- get_halflife_fit(o_nca_tlast)
  expect_equal(fit_tlast$end, c(Inf, Inf, 3))
  expect_equal(fit_tlast$impute, c("start_conc0", NA_character_, NA_character_))
  expect_equal(fit_tlast$intercept, c(NA_real_, log(16), NA_real_), tolerance = 1e-12)
  expect_equal(fit_tlast$time_first, c(NA_real_, 2, NA_real_))
})

test_that("get_halflife_points() stops when half-life fits of the same rows disagree", {
  # The 0-Inf interval fits the slow phase (times 4 to 6) and the 0-4 interval
  # the fast one (times 2 to 4), so they disagree about times 2 and 3.
  d_conc <- data.frame(time = 1:6, conc = c(100, 50, 25, 12.5, 10, 8))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time),
      intervals = data.frame(start = 0, end = c(Inf, 4), half.life = TRUE)
    )
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_res <- as.data.frame(o_nca)
  expect_equal(
    hl_res$PPORRES[hl_res$PPTESTCD %in% "lambda.z.time.first"],
    c(4, 2)
  )
  expect_error(
    get_halflife_points(o_nca),
    regexp = "used different points on the following rows: 2, 3",
    class = "pknca_error_duplicate_halflife_rows"
  )
})

test_that("get_halflife_fit and get_halflife_curve handle degenerate inputs", {
  # Results without a half-life give NA fits
  d_conc <- data.frame(time = c(0, 1, 2, 3, 4), conc = c(0, 8, 4, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_nca <- suppressMessages(pk.nca(o_data))

  # No grouping columns (only start and end)
  fit_nogrp <- get_halflife_fit(o_nca)
  expect_named(fit_nogrp, c("start", "end", "intercept", "slope", "time_first", "time_last"))
  expect_equal(fit_nogrp$intercept, log(16), tolerance = 1e-12)
  expect_equal(fit_nogrp$slope, -log(2), tolerance = 1e-12)

  # Single-point tout and n = 1
  curve_one_t <- get_halflife_curve(o_nca, tout = 3)
  expect_equal(nrow(curve_one_t), 1)
  expect_equal(curve_one_t$time, 3)
  expect_equal(curve_one_t$conc, 2, tolerance = 1e-12)
  curve_one_n <- get_halflife_curve(o_nca, n = 1)
  expect_equal(nrow(curve_one_n), 1)
  expect_equal(curve_one_n$time, 2)
  expect_equal(curve_one_n$conc, 4, tolerance = 1e-12)

  # Empty results table
  o_nca_empty <- o_nca
  o_nca_empty$result <- o_nca_empty$result[0, , drop = FALSE]
  fit_empty <- get_halflife_fit(o_nca_empty)
  expect_named(fit_empty, c("start", "end", "intercept", "slope", "time_first", "time_last"))
  expect_equal(nrow(fit_empty), 0)

  # tlast-only results (no half.life calculated)
  o_nca_tlast <-
    suppressMessages(pk.nca(
      PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, tlast = TRUE))
    ))
  expect_equal(
    get_halflife_fit(o_nca_tlast),
    data.frame(start = 0, end = Inf, intercept = NA_real_, slope = NA_real_, time_first = NA_real_, time_last = NA_real_)
  )

  # Single concentration point (unestimable half-life -> all-NA fit row)
  d_one <- data.frame(subject = 1, time = 1, conc = 5)
  o_nca_one <-
    suppressWarnings(suppressMessages(pk.nca(
      PKNCAdata(
        PKNCAconc(d_one, conc ~ time | subject),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
      )
    )))
  fit_one <- get_halflife_fit(o_nca_one)
  expect_equal(nrow(fit_one), 1)
  expect_true(all(is.na(unlist(fit_one[, c("intercept", "slope", "time_first", "time_last")]))))
  curve_one_na <- get_halflife_curve(o_nca_one)
  expect_equal(nrow(curve_one_na), 1)
  expect_true(is.na(curve_one_na$time) && is.na(curve_one_na$conc))
  curve_one_na_t <- get_halflife_curve(o_nca_one, tout = 2)
  expect_equal(curve_one_na_t$time, 2)
  expect_true(is.na(curve_one_na_t$conc))
})

# Theophylline subject 6 is the case that separates the two criteria: the
# 3-point window has the best r-squared (0.99896) and the 7-point window the
# best adjusted r-squared, so each criterion picks a different window.
theoph_6_conc <- c(0, 1.29, 3.08, 6.44, 6.32, 5.53, 4.94, 4.02, 3.46, 2.78, 0.92)
theoph_6_time <- c(0, 0.27, 0.58, 1.15, 2.03, 3.57, 5, 7, 9.22, 12.1, 23.85)

test_that("r.squared.factor selects on unadjusted r-squared (#337)", {
  result_adj <- pk.calc.half.life(conc = theoph_6_conc, time = theoph_6_time)
  expect_equal(result_adj$lambda.z.n.points, 7)
  expect_equal(result_adj$lambda.z, 0.0877957400561703)
  expect_equal(result_adj$half.life, 7.89499786796582)

  result_r <-
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time, r.squared.factor = 0.0001
    )
  expect_equal(result_r$lambda.z.n.points, 3)
  expect_equal(result_r$lambda.z, 0.0915758250201391)
  expect_equal(result_r$half.life, 7.56910658907534)
  # The unadjusted criterion picks the window with the best r-squared, which is
  # not the window with the best adjusted r-squared
  expect_gt(result_r$r.squared, result_adj$r.squared)
  expect_gt(result_adj$adj.r.squared, result_r$adj.r.squared - 0.0001)
})

test_that("r.squared.factor works through the options argument and PKNCA.options() (#337)", {
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      options = list(r.squared.factor = 0.0001)
    )$lambda.z.n.points,
    3
  )

  local_pknca_options(r.squared.factor = 0.0001)
  expect_equal(
    pk.calc.half.life(conc = theoph_6_conc, time = theoph_6_time)$lambda.z.n.points,
    3
  )
})

test_that("r.squared.factor selection is used by pk.nca() (#337)", {
  d_conc <-
    data.frame(conc = theoph_6_conc, time = theoph_6_time, subject = 6)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <-
    PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
      options = list(r.squared.factor = 0.0001)
    )
  res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  expect_equal(res$PPORRES[res$PPTESTCD %in% "lambda.z.n.points"], 3)
  expect_equal(
    res$PPORRES[res$PPTESTCD %in% "half.life"],
    7.56910658907534
  )
})

test_that("giving one r-squared factor takes the other out of use (#337)", {
  # Giving r.squared.factor alone is enough; adj.r.squared.factor keeps its
  # non-NA default but is no longer what selects the points
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time, r.squared.factor = 0.0001
    )$lambda.z.n.points,
    3
  )
  # Giving both formals is an error
  expect_error(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = 0.0001, r.squared.factor = 0.0001
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )
  # ...and the same the other way around, over a global r-squared selection
  local_pknca_options(r.squared.factor = 0.0001)
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time, adj.r.squared.factor = 0.0001
    )$lambda.z.n.points,
    7
  )
  # An explicit NA hands the selection to the other factor
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time, r.squared.factor = NA
    )$lambda.z.n.points,
    7
  )
  PKNCA.options(adj.r.squared.factor = 0.0001)
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time, adj.r.squared.factor = NA
    )$lambda.z.n.points,
    3
  )
})

test_that("the r-squared factors are unused by Tobit and manual selection (#337)", {
  expect_silent(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time, lloq = 0.5,
      hl_method = "tobit", adj.r.squared.factor = NA, r.squared.factor = NA
    )
  )
  expect_equal(
    pk.calc.half.life(
      conc = c(10, 5, 2.5), time = c(0, 1, 2), manually.selected.points = TRUE,
      r.squared.factor = 0.0001
    )$half.life,
    1
  )
})

test_that("a one-sided r-squared factor in PKNCAdata() options is paired (#337)", {
  # PKNCAdata() and PKNCA.options() validate one option at a time, so the
  # request is paired where the options are merged for the run
  d_conc <- data.frame(conc = theoph_6_conc, time = theoph_6_time, subject = 6)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <-
    PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
      options = list(r.squared.factor = 0.0001)
    )
  o_nca <- suppressMessages(pk.nca(o_data))
  expect_equal(o_nca$data$options$adj.r.squared.factor, NA_real_)
  res <- as.data.frame(o_nca)
  expect_equal(res$PPORRES[res$PPTESTCD %in% "lambda.z.n.points"], 3)
})

test_that("pk.calc.half.life() formal r-squared factor beats options", {
  # On theoph_6: adj.r.squared.factor = 0.0002 picks 7 points (hl = 7.89499787),
  # while r.squared.factor = 0.0001 picks 3 points (hl = 7.56910659).
  res_adj <-
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = 0.0002,
      options = list(r.squared.factor = 0.0001)
    )
  expect_equal(res_adj$lambda.z.n.points, 7)
  expect_equal(res_adj$half.life, 7.89499786796582, tolerance = 1e-8)

  res_r2 <-
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      r.squared.factor = 0.0001,
      options = list(adj.r.squared.factor = 0.0002)
    )
  expect_equal(res_r2$lambda.z.n.points, 3)
  expect_equal(res_r2$half.life, 7.56910658907534, tolerance = 1e-8)

  # Formal tolerance also overrides both factors appearing in options
  res_adj_over_both <-
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = 0.0002,
      options = list(adj.r.squared.factor = 0.00001, r.squared.factor = 0.0001)
    )
  expect_equal(res_adj_over_both$lambda.z.n.points, 7)
  expect_equal(res_adj_over_both$half.life, 7.89499786796582, tolerance = 1e-8)

  # Formal tolerance overrides a different value of the same factor in options
  res_tight_adj <-
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = 0.00001,
      options = list(adj.r.squared.factor = 0.0001)
    )
  expect_equal(res_tight_adj$lambda.z.n.points, 3)

  # Explicit NULL for one formal leaves the other formal in charge
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = NULL, r.squared.factor = 0.0001,
      options = list(adj.r.squared.factor = 0.0002)
    )$lambda.z.n.points,
    3
  )
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = 0.0002, r.squared.factor = NULL,
      options = list(r.squared.factor = 0.0001)
    )$lambda.z.n.points,
    7
  )

  # Formal NA hands selection to the other factor, keeping its options tolerance
  # (r.squared.factor = 0.001 picks 7 points; the default 0.0001 picks 3)
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = NA,
      options = list(r.squared.factor = 0.001)
    )$lambda.z.n.points,
    7
  )
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = NA,
      options = list(adj.r.squared.factor = 0.0002)
    )$lambda.z.n.points,
    3
  )
  expect_equal(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      r.squared.factor = NA,
      options = list(r.squared.factor = 0.0001)
    )$lambda.z.n.points,
    7
  )
})

test_that("pk.calc.half.life() errors when both r-squared factor formals are given", {
  expect_error(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = 0.0002, r.squared.factor = 0.0001
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )
  expect_error(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = 0.0002, r.squared.factor = NA
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )
  expect_error(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = NA, r.squared.factor = 0.0001
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )
  expect_error(
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      adj.r.squared.factor = NA, r.squared.factor = NA
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )
})

test_that("two r-squared factors in options resolve in order and match pk.nca()", {
  d_conc <- data.frame(conc = theoph_6_conc, time = theoph_6_time, subject = 6)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  intervals <- data.frame(start = 0, end = Inf, half.life = TRUE)

  # r.squared.factor first, adj.r.squared.factor second -> adj.r.squared wins (7 points)
  opts_r2_then_adj <- list(r.squared.factor = 0.0001, adj.r.squared.factor = 0.0002)
  direct_adj <-
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      options = opts_r2_then_adj
    )
  o_nca_adj <-
    suppressMessages(pk.nca(
      PKNCAdata(o_conc, intervals = intervals, options = opts_r2_then_adj)
    ))
  df_nca_adj <- as.data.frame(o_nca_adj)

  expect_equal(o_nca_adj$data$options$adj.r.squared.factor, 0.0002)
  expect_equal(o_nca_adj$data$options$r.squared.factor, NA_real_)
  expect_equal(direct_adj$lambda.z.n.points, 7)
  expect_equal(df_nca_adj$PPORRES[df_nca_adj$PPTESTCD %in% "lambda.z.n.points"], 7)
  expect_equal(direct_adj$half.life, 7.89499786796582, tolerance = 1e-8)
  expect_equal(
    df_nca_adj$PPORRES[df_nca_adj$PPTESTCD %in% "half.life"],
    7.89499786796582,
    tolerance = 1e-8
  )

  # adj.r.squared.factor first, r.squared.factor second -> r.squared wins (3 points)
  opts_adj_then_r2 <- list(adj.r.squared.factor = 0.0002, r.squared.factor = 0.0001)
  direct_r2 <-
    pk.calc.half.life(
      conc = theoph_6_conc, time = theoph_6_time,
      options = opts_adj_then_r2
    )
  o_nca_r2 <-
    suppressMessages(pk.nca(
      PKNCAdata(o_conc, intervals = intervals, options = opts_adj_then_r2)
    ))
  df_nca_r2 <- as.data.frame(o_nca_r2)

  expect_equal(o_nca_r2$data$options$adj.r.squared.factor, NA_real_)
  expect_equal(o_nca_r2$data$options$r.squared.factor, 0.0001)
  expect_equal(direct_r2$lambda.z.n.points, 3)
  expect_equal(df_nca_r2$PPORRES[df_nca_r2$PPTESTCD %in% "lambda.z.n.points"], 3)
  expect_equal(direct_r2$half.life, 7.56910658907534, tolerance = 1e-8)
  expect_equal(
    df_nca_r2$PPORRES[df_nca_r2$PPTESTCD %in% "half.life"],
    7.56910658907534,
    tolerance = 1e-8
  )
})

test_that("neither r-squared factor given uses PKNCA.options() defaults", {
  local_pknca_options(.default = TRUE)

  d_conc <- data.frame(conc = theoph_6_conc, time = theoph_6_time, subject = 6)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  intervals <- data.frame(start = 0, end = Inf, half.life = TRUE)

  direct_default <- pk.calc.half.life(conc = theoph_6_conc, time = theoph_6_time)
  df_nca_default <-
    as.data.frame(suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = intervals))))
  expect_equal(direct_default$lambda.z.n.points, 7)
  expect_equal(df_nca_default$PPORRES[df_nca_default$PPTESTCD %in% "lambda.z.n.points"], 7)
  expect_equal(direct_default$half.life, 7.89499786796582, tolerance = 1e-8)
  expect_equal(
    df_nca_default$PPORRES[df_nca_default$PPTESTCD %in% "half.life"],
    7.89499786796582,
    tolerance = 1e-8
  )

  # Global PKNCA.options() setting applies when neither formal nor options is given
  PKNCA.options(r.squared.factor = 0.0001)
  direct_global_r2 <- pk.calc.half.life(conc = theoph_6_conc, time = theoph_6_time)
  df_nca_global_r2 <-
    as.data.frame(suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = intervals))))
  expect_equal(direct_global_r2$lambda.z.n.points, 3)
  expect_equal(df_nca_global_r2$PPORRES[df_nca_global_r2$PPTESTCD %in% "lambda.z.n.points"], 3)
})

test_that("pk.calc.half.life() r-squared factor resolution handles degenerate inputs", {
  # Both formals still error on empty, all-NA, and single-point inputs
  expect_error(
    pk.calc.half.life(
      conc = numeric(), time = numeric(),
      adj.r.squared.factor = 0.0001, r.squared.factor = 0.0001
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )
  expect_error(
    pk.calc.half.life(
      conc = c(NA_real_, NA_real_), time = c(0, 1),
      adj.r.squared.factor = 0.0001, r.squared.factor = 0.0001
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )
  expect_error(
    pk.calc.half.life(
      conc = 10, time = 1,
      adj.r.squared.factor = 0.0001, r.squared.factor = 0.0001
    ),
    class = "pknca_error_halflife_both_r_squared_factors"
  )

  # Valid factor resolution proceeds cleanly to too-few-points warning on degenerate inputs
  expect_warning(
    res_empty <- pk.calc.half.life(
      conc = numeric(), time = numeric(),
      r.squared.factor = 0.0001,
      options = list(adj.r.squared.factor = 0.0002),
      check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_empty$half.life, NA_real_)

  suppressWarnings(expect_warning(
    res_na <- pk.calc.half.life(
      conc = c(NA_real_, NA_real_), time = c(0, 1),
      options = list(r.squared.factor = 0.0001, adj.r.squared.factor = 0.0002)
    ),
    class = "pknca_warning_halflife_too_few_points"
  ))
  expect_equal(res_na$half.life, NA_real_)

  expect_warning(
    res_single <- pk.calc.half.life(
      conc = 10, time = 1,
      adj.r.squared.factor = 0.0002,
      options = list(r.squared.factor = 0.0001)
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_single$half.life, NA_real_)
})

test_that("a 2-point fit is always the best unadjusted r-squared (#337)", {
  # The r-squared of a 2-point fit is exactly 1, so it anchors the tolerance and
  # wins whenever min.hl.points allows it.  The adjusted r-squared is NA for 2
  # points, which is why the default criterion picks 7 points here instead.
  expect_equal(
    suppressWarnings(
      pk.calc.half.life(
        conc = theoph_6_conc, time = theoph_6_time, min.hl.points = 2,
        r.squared.factor = 0.0001
      )
    )$lambda.z.n.points,
    2
  )
  expect_equal(
    suppressWarnings(
      pk.calc.half.life(conc = theoph_6_conc, time = theoph_6_time, min.hl.points = 2)
    )$lambda.z.n.points,
    7
  )
})

test_that("the no-surviving-span exclude reason names the r-squared in use (#337)", {
  result <-
    pk.calc.half.life(
      conc = c(0, 20, 10, 5, 2, 2.2, 2.42), time = 0:6, r.squared.factor = 0.0001
    )
  expect_equal(result$half.life, NA_real_)
  expect_equal(
    attr(result, "exclude"),
    "No valid terminal phase: no span with lambda.z > 0 within the r-squared tolerance of the best fit"
  )
})

test_that("max.hl.points limits the points that automatic selection may use (#638)", {
  # Every span of an exact exponential has an r-squared of 1, so selection
  # takes the most points it is allowed
  time <- 0:10
  conc <- exp(-0.2 * time)
  unrestricted <- pk.calc.half.life(conc = conc, time = time)
  expect_equal(unrestricted$lambda.z.n.points, 10)

  limited <- pk.calc.half.life(conc = conc, time = time, max.hl.points = 4)
  expect_equal(limited$lambda.z.n.points, 4)
  expect_equal(limited$lambda.z.time.first, 7)
  manual <-
    pk.calc.half.life(
      conc = conc[time >= 7], time = time[time >= 7], tmax = 0, tlast = 10,
      manually.selected.points = TRUE
    )
  expect_equal(limited$lambda.z, manual$lambda.z)
  expect_equal(limited$adj.r.squared, manual$adj.r.squared)

  # The same limit given as an option
  expect_equal(
    pk.calc.half.life(conc = conc, time = time, options = list(max.hl.points = 4)),
    limited
  )
  # A limit at or above the number of points changes nothing
  expect_equal(pk.calc.half.life(conc = conc, time = time, max.hl.points = 10), unrestricted)
})

test_that("max.hl.points must be more than min.hl.points (#638)", {
  time <- 0:10
  conc <- exp(-0.2 * time)
  expect_error(
    pk.calc.half.life(conc = conc, time = time, min.hl.points = 3, max.hl.points = 3),
    class = "pknca_error_max_hl_points_not_above_min"
  )
  expect_error(
    pk.calc.half.life(conc = conc, time = time, min.hl.points = 5, max.hl.points = 4),
    regexp = "max.hl.points (4) must be more than min.hl.points (5)",
    fixed = TRUE
  )
  expect_equal(
    pk.calc.half.life(conc = conc, time = time, min.hl.points = 3, max.hl.points = 4)$lambda.z.n.points,
    4
  )
})

test_that("min.hl.start.time keeps automatic selection from starting before it (#638)", {
  time <- 0:10
  conc <- exp(-0.2 * time)
  later <- pk.calc.half.life(conc = conc, time = time, min.hl.start.time = 5)
  expect_equal(later$lambda.z.time.first, 5)
  expect_equal(later$lambda.z.n.points, 6)
  manual <-
    pk.calc.half.life(
      conc = conc[time >= 5], time = time[time >= 5], tmax = 0, tlast = 10,
      manually.selected.points = TRUE
    )
  expect_equal(later$lambda.z, manual$lambda.z)
  # A start time between samples starts at the next sample
  expect_equal(
    pk.calc.half.life(conc = conc, time = time, min.hl.start.time = 4.5)$lambda.z.time.first,
    5
  )

  # The default of 0 does not restrict the points, even when times are negative
  unrestricted <- pk.calc.half.life(conc = conc, time = time)
  expect_equal(pk.calc.half.life(conc = conc, time = time, min.hl.start.time = 0), unrestricted)
  negative <- pk.calc.half.life(conc = conc, time = time - 20, min.hl.start.time = 0)
  expect_equal(negative$lambda.z.n.points, 10)
  expect_equal(negative$lambda.z, unrestricted$lambda.z)
})

test_that("min.hl.start.time that leaves too few points says so (#638)", {
  time <- 0:10
  conc <- exp(-0.2 * time)
  expect_warning(
    result <- pk.calc.half.life(conc = conc, time = time, min.hl.start.time = 9),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_true(is.na(result$lambda.z))
  expect_equal(
    attr(result, "exclude"),
    "Too few points for half-life calculation (min.hl.points=3 with only 2 points at or after min.hl.start.time=9)"
  )
})

test_that("max.hl.points and min.hl.start.time apply to the Tobit method (#638)", {
  # Points from time 6 on are BLQ; six points (times 0 to 5) are above the LLOQ
  time <- 0:7
  conc_true <- 10 * exp(-0.5 * time) * c(1, 1.02, 0.98, 1.01, 0.99, 1.03, 1, 1)
  lloq <- 0.6
  conc <- ifelse(conc_true < lloq, 0, conc_true)
  args <-
    list(
      lloq = lloq, hl_method = "tobit", allow.tmax.in.half.life = TRUE,
      tmax = 0, tlast = 5
    )
  # With at most 4 above-LLOQ points, the windows are those starting at time 2
  # or 3:  the same windows as for the data from time 2 on
  from_2 <- do.call(pk.calc.half.life, c(list(conc = conc[time >= 2], time = time[time >= 2]), args))
  limited <- do.call(pk.calc.half.life, c(list(conc = conc, time = time, max.hl.points = 4), args))
  expect_equal(limited, from_2)
  expect_lte(limited$lambda.z.n.points - limited$lambda.z.n.points.blq, 4)

  later <- do.call(pk.calc.half.life, c(list(conc = conc, time = time, min.hl.start.time = 2), args))
  expect_equal(later, from_2)
})

# The first time and number of points of the half-life that pk.nca() selects
# for an exact exponential, with the given options
nca_half_life_points <- function(options) {
  d_conc <- data.frame(subject = 1, time = 0:10, conc = exp(-0.2 * (0:10)))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
      options = options
    )
  res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  stats::setNames(res$PPORRES, res$PPTESTCD)[c("lambda.z.time.first", "lambda.z.n.points")]
}

test_that("pk.nca() uses max.hl.points and min.hl.start.time from the options (#638)", {
  expect_equal(
    nca_half_life_points(list(max.hl.points = 4)),
    c(lambda.z.time.first = 7, lambda.z.n.points = 4)
  )
  expect_equal(
    nca_half_life_points(list(min.hl.start.time = 5)),
    c(lambda.z.time.first = 5, lambda.z.n.points = 6)
  )
})

test_that("the Tobit half-life works for sparse data with the LLOQ of the mean profile", {
  # Time 0 is measured (zero) rather than imputed:  an imputed row does not yet
  # carry the LLOQ
  times <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  d_sparse <- data.frame(time = rep(times, each = 3))
  # Noise that differs between times, so the fit has a residual error
  d_sparse$conc <-
    ifelse(d_sparse$time == 0, 0, 10*exp(-0.2*d_sparse$time)*exp(sin(seq_len(nrow(d_sparse)))/4))
  d_sparse$subject <- seq_len(nrow(d_sparse))
  d_sparse$lloq <- 0.3
  # All of the 24-hour samples are BLQ
  d_sparse$conc[d_sparse$conc < d_sparse$lloq] <- 0
  d_intervals <- data.frame(start = 0, end = Inf, half.life = TRUE)
  res <-
    as.data.frame(suppressMessages(pk.nca(PKNCAdata(
      PKNCAconc(d_sparse, conc ~ time | subject, sparse = TRUE, lloq = "lloq"),
      intervals = d_intervals,
      options = list(hl_method = "tobit")
    ))))
  # The same as the Tobit fit to the mean profile, where the 24-hour mean is
  # zero (censored at the LLOQ)
  means <- tapply(d_sparse$conc, d_sparse$time, mean)
  means[["24"]] <- 0
  expected <- pk.calc.half.life(conc = unname(means), time = times, lloq = 0.3, hl_method = "tobit")
  expect_equal(res$PPORRES[res$PPTESTCD == "half.life"], expected$half.life)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z"], expected$lambda.z)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points"], expected$lambda.z.n.points)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points"], 5)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.time.first"], expected$lambda.z.time.first)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.time.first"], 2)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points.blq"], expected$lambda.z.n.points.blq)
  expect_equal(res$PPORRES[res$PPTESTCD == "lambda.z.n.points.blq"], 1)
  # Without an LLOQ, the Tobit half-life still needs one, including when the
  # LLOQ column has only missing values
  expect_error(
    suppressMessages(pk.nca(PKNCAdata(
      PKNCAconc(d_sparse, conc ~ time | subject, sparse = TRUE),
      intervals = d_intervals,
      options = list(hl_method = "tobit")
    ))),
    regexp = "lloq must be provided"
  )
  d_sparse$lloq <- NA_real_
  expect_error(
    suppressMessages(pk.nca(PKNCAdata(
      PKNCAconc(d_sparse, conc ~ time | subject, sparse = TRUE, lloq = "lloq"),
      intervals = d_intervals,
      options = list(hl_method = "tobit")
    ))),
    regexp = "lloq must be provided"
  )
})

test_that("a manual lambda.z that is not positive does not stop pk.nca() (issue 719)", {
  d_conc <-
    data.frame(
      ID = rep(1:2, each = 10),
      time = rep(c(0, 0.5, 1, 2, 4, 8, 12, 24, 36, 48), 2),
      conc = rep(c(0, 40, 75, 70, 60, 45, 30, 10, 3.5, 1.2), 2)
    )
  o_dose <- PKNCAdose(data.frame(ID = 1:2, time = 0, dose = 100), dose ~ time | ID)
  negative <- "Negative half-life estimated with manually-selected points"
  run <- function(include_hl, intervals,
                  suppress_classes = character()) {
    d_conc$include_hl <- include_hl
    o_conc <- PKNCAconc(d_conc, conc ~ time | ID, include_half.life = "include_hl")
    if (length(suppress_classes) == 0L) {
      expect_no_warning(
        out <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals)))
      )
      out
    } else {
      suppressWarnings(
        as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals))),
        classes = suppress_classes
      )
    }
  }

  rising <-
    run(
      include_hl = ifelse(d_conc$ID == 1, d_conc$time %in% c(0.5, 1), d_conc$time >= 8),
      intervals =
        data.frame(start = 0, end = Inf, half.life = TRUE, aucinf.obs = TRUE, cl.inf.obs = TRUE)
    )
  rising_1 <- rising[rising$ID == 1, ]
  for (param in c("lambda.z", "half.life", "span.ratio", "clast.pred", "aucinf.obs", "cl.inf.obs")) {
    expect_equal(rising_1$PPORRES[rising_1$PPTESTCD == param], NA_real_, info = param)
    expect_equal(rising_1$exclude[rising_1$PPTESTCD == param], negative, info = param)
  }
  rising_2 <- rising[rising$ID == 2, ]
  expect_true(all(rising_2$PPORRES[rising_2$PPTESTCD %in% c("aucinf.obs", "cl.inf.obs")] > 0))
  expect_true(all(is.na(rising_2$exclude)))

  one_point <-
    run(
      include_hl = d_conc$time >= 8,
      intervals =
        data.frame(
          start = 0, end = c(Inf, 10), half.life = c(TRUE, FALSE),
          aucinf.obs = c(TRUE, FALSE), aucint.inf.pred = c(FALSE, TRUE)
        ),
      suppress_classes = "pknca_warning_halflife_too_few_points"
    )
  expect_true(all(one_point$PPORRES[one_point$PPTESTCD == "aucinf.obs"] > 0))
  partial <- one_point[one_point$end == 10, ]
  expect_equal(
    unique(partial$exclude[partial$PPTESTCD == "lambda.z"]),
    "Too few points for half-life calculation (only 1 distinct time; at least 2 required)"
  )
  expect_equal(
    partial$PPORRES[partial$PPTESTCD == "aucint.inf.pred"],
    rep(530.99153016, 2),
    tolerance = 1e-8
  )
})

test_that("half-life refuses a tmax or tlast that is not one number, and a missing tmax leaves no points", {
  conc <- c(0, 6, 8, 6, 4, 2, 1)
  time <- c(0, 1, 2, 4, 8, 12, 24)
  expect_error(pk.calc.half.life(conc, time, tmax = numeric(0)), class = "pknca_error_tmax_invalid")
  expect_error(pk.calc.half.life(conc, time, tmax = c(1, 2)), class = "pknca_error_tmax_invalid")
  expect_error(pk.calc.half.life(conc, time, tlast = numeric(0)), class = "pknca_error_tlast_invalid")
  # The terminal phase is after Tmax, so a missing Tmax leaves no point for it,
  # as when pk.nca() gives the Tmax of an interval with no measurement
  expect_warning(
    ret <- pk.calc.half.life(conc, time, tmax = NA),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(attr(ret, "exclude"), "Too few points for half-life calculation (min.hl.points=3 with only 0 points)")
  expect_true(is.na(ret$lambda.z))
  expect_true(is.na(ret$half.life))
  expect_null(ret$tmax)
  # A missing tlast does not stop the fit; clast.pred is missing
  ret_tlast <- pk.calc.half.life(conc, time, tlast = NA)
  expect_equal(ret_tlast$lambda.z, pk.calc.half.life(conc, time)$lambda.z)
  expect_true(is.na(ret_tlast$clast.pred))
})

test_that("pk.calc.half.life() names the input it refuses and keeps what gave a value", {
  conc <- c(0, 6, 8, 6, 4, 2, 1)
  time <- c(0, 1, 2, 4, 8, 12, 24)
  expect_error(
    pk.calc.half.life(conc, time, tmax = c(1, 2)),
    class = "pknca_error_tmax_invalid",
    regexp = "Assertion on 'tmax' failed: Must have length 1.",
    fixed = TRUE
  )
  expect_error(
    pk.calc.half.life(conc, time, tlast = numeric(0)),
    class = "pknca_error_tlast_invalid",
    regexp = "Assertion on 'tlast' failed: Must have length 1.",
    fixed = TRUE
  )
  expect_error(
    pk.calc.half.life(conc, time, manually.selected.points = logical(0)),
    class = "pknca_error_manually_selected_points_invalid",
    regexp = "Assertion on 'manually.selected.points' failed: Must be TRUE or FALSE (one value, not NA).",
    fixed = TRUE
  )
  # What gave a value still gives it:  a logical or factor Tmax
  expected <- pk.calc.half.life(conc, time, tmax = 1, tlast = 24)
  expect_equal(pk.calc.half.life(conc, time, tmax = TRUE, tlast = 24)$lambda.z, expected$lambda.z)
  expect_no_error(pk.calc.half.life(conc, time, tmax = factor("2"), tlast = 24))
  # Equal concentrations return before manually.selected.points is used, so
  # an invalid value there still gives that result
  equal_conc <- pk.calc.half.life(conc = c(5, 5, 5, 5), time = 1:4, manually.selected.points = NA)
  expect_equal(equal_conc$half.life, NA_real_)
  expect_equal(attr(equal_conc, "exclude"), "No point variability in concentrations for half-life calculation")
})

test_that("pk.calc.half.life() excludes points at or before the end of the dose under automatic selection", {
  # Point at t = 2 (exact end of a 2-hour infusion) is excluded even with
  # allow.tmax.in.half.life = TRUE, for both log-linear and Tobit.
  res_ll <- pk.calc.half.life(
    conc = c(0, 10, 20, 10, 5, 2.5),
    time = 0:5,
    time.dose = 0,
    duration.dose = 2,
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_ll$tmax, 2)
  expect_equal(res_ll$tlast, 5)
  expect_equal(res_ll$lambda.z.time.first, 3)
  expect_equal(res_ll$lambda.z.time.last, 5)
  expect_equal(res_ll$lambda.z.n.points, 3L)
  expect_equal(res_ll$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_ll$half.life, 1, tolerance = 1e-12)

  res_tobit <- pk.calc.half.life(
    conc = c(0, 10, 20, 10, 5, 2.5, 0),
    time = 0:6,
    lloq = 0.5,
    hl_method = "tobit",
    time.dose = 0,
    duration.dose = 2,
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_tobit$tmax, 2)
  expect_equal(res_tobit$tlast, 5)
  expect_equal(res_tobit$lambda.z.time.first, 3)
  expect_equal(res_tobit$lambda.z.time.last, 6)
  expect_equal(res_tobit$lambda.z.n.points, 4L)
})

test_that("pk.calc.half.life() computes tmax and tlast before the end-of-dose filter", {
  # Infusion peak at end of infusion (t = 2): direct call reports tmax = 2 and
  # fits t = 3, 4, 5 even when allow.tmax.in.half.life = FALSE, matching pk.nca().
  res_direct <- pk.calc.half.life(
    conc = c(0, 10, 20, 10, 5, 2.5),
    time = 0:5,
    time.dose = 0,
    duration.dose = 2,
    allow.tmax.in.half.life = FALSE
  )
  expect_equal(res_direct$tmax, 2)
  expect_equal(res_direct$tlast, 5)
  expect_equal(res_direct$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_direct$half.life, 1, tolerance = 1e-12)
  expect_equal(res_direct$lambda.z.time.first, 3)
  expect_equal(res_direct$lambda.z.time.last, 5)
  expect_equal(res_direct$lambda.z.n.points, 3L)

  o_conc <- PKNCAconc(data.frame(conc = c(0, 10, 20, 10, 5, 2.5), time = 0:5), conc ~ time)
  o_dose <- PKNCAdose(
    data.frame(dose = 100, time = 0, duration = 2, route = "intravascular"),
    dose ~ time,
    route = "route",
    duration = "duration"
  )
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE, tmax = TRUE, tlast = TRUE),
    options = list(allow.tmax.in.half.life = FALSE)
  )
  res_nca <- as.data.frame(pk.nca(o_data), out_format = "wide")
  expect_equal(res_direct$tmax, res_nca$tmax)
  expect_equal(res_direct$tlast, res_nca$tlast)
  expect_equal(res_direct$lambda.z, res_nca$lambda.z, tolerance = 1e-12)

  # When the only positive concentrations occur at or before the end of dose,
  # tmax and tlast still reflect the pre-filter data.
  expect_warning(
    res_no_post <- pk.calc.half.life(
      conc = c(0, 10, 20, 0, 0),
      time = 0:4,
      time.dose = 0,
      duration.dose = 2
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_no_post$tmax, 2)
  expect_equal(res_no_post$tlast, 2)
  expect_true(is.na(res_no_post$lambda.z))
})

test_that("pk.calc.half.life() errors on manually selected points at or before the end of the dose", {
  # Log-linear: IV bolus point at dose time (t = 0)
  expect_error(
    pk.calc.half.life(
      conc = c(20, 10, 5, 2.5),
      time = 0:3,
      time.dose = 0,
      duration.dose = 0,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 0.*\\(0\\)"
  )

  # Log-linear: infusion point at end of infusion (t = 2)
  expect_error(
    pk.calc.half.life(
      conc = c(20, 10, 5, 2.5),
      time = 2:5,
      time.dose = 0,
      duration.dose = 2,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 2.*\\(2\\)"
  )

  # Log-linear: only points that would enter the fit count (conc = 0 at t = 0 is
  # ignored, while conc > 0 at t = 1 and t = 2 are both named)
  expect_error(
    pk.calc.half.life(
      conc = c(0, 10, 20, 10, 5, 2.5),
      time = 0:5,
      time.dose = 0,
      duration.dose = 2,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at times 1, 2.*\\(2\\)"
  )

  # Log-linear: conc = 0 and conc = NA at or before end of dose do not error
  res_ignored <- pk.calc.half.life(
    conc = c(0, NA, 10, 5, 2.5),
    time = c(0, 2, 3, 4, 5),
    time.dose = 0,
    duration.dose = 2,
    manually.selected.points = TRUE
  )
  expect_equal(res_ignored$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_ignored$lambda.z.time.first, 3)
  expect_equal(res_ignored$lambda.z.n.points, 3L)

  # Tobit: IV bolus point at dose time (t = 0)
  expect_error(
    pk.calc.half.life(
      conc = c(20, 10, 5, 2.5, 0),
      time = 0:4,
      lloq = 0.5,
      hl_method = "tobit",
      time.dose = 0,
      duration.dose = 0,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 0.*\\(0\\)"
  )

  # Tobit: BLQ point (conc = 0) at dose time counts because BLQ enters Tobit fit
  expect_error(
    pk.calc.half.life(
      conc = c(0, 10, 5, 2.5, 0),
      time = 0:4,
      lloq = 0.5,
      hl_method = "tobit",
      time.dose = 0,
      duration.dose = 0,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 0.*\\(0\\)"
  )

  # Tobit: NA concentration at dose time does not enter the fit and does not error
  res_tobit_na <- pk.calc.half.life(
    conc = c(NA, 10, 5, 2.5, 0),
    time = 0:4,
    lloq = 0.5,
    hl_method = "tobit",
    time.dose = 0,
    duration.dose = 0,
    manually.selected.points = TRUE
  )
  expect_equal(res_tobit_na$lambda.z.time.first, 1)
  expect_equal(res_tobit_na$lambda.z.n.points, 4L)

  # Tobit: infusion point at end of infusion (t = 2)
  expect_error(
    pk.calc.half.life(
      conc = c(20, 10, 5, 2.5, 0),
      time = 2:6,
      lloq = 0.5,
      hl_method = "tobit",
      time.dose = 0,
      duration.dose = 2,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 2.*\\(2\\)"
  )
})

test_that("pk.nca() surfaces the manual end-of-dose error via include_half.life", {
  # IV bolus: selecting t = 0 (conc > 0) fails
  d_conc_bolus <- data.frame(
    conc = c(20, 10, 5, 2.5),
    time = 0:3,
    include_hl = c(TRUE, TRUE, TRUE, TRUE)
  )
  d_dose_bolus <- data.frame(dose = 100, time = 0, route = "intravascular")
  o_data_bolus <- PKNCAdata(
    PKNCAconc(d_conc_bolus, conc ~ time, include_half.life = "include_hl"),
    PKNCAdose(d_dose_bolus, dose ~ time, route = "route"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  expect_error(
    pk.nca(o_data_bolus),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 0.*\\(0\\)"
  )

  # IV infusion: selecting t = 2 (end of infusion) fails
  d_conc_inf <- data.frame(
    conc = c(0, 10, 20, 10, 5, 2.5),
    time = 0:5,
    include_hl = c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE)
  )
  d_dose_inf <- data.frame(dose = 100, time = 0, duration = 2, route = "intravascular")
  o_data_inf <- PKNCAdata(
    PKNCAconc(d_conc_inf, conc ~ time, include_half.life = "include_hl"),
    PKNCAdose(d_dose_inf, dose ~ time, route = "route", duration = "duration"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  expect_error(
    pk.nca(o_data_inf),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 2.*\\(2\\)"
  )
})

test_that("pk.calc.half.life() end-of-dose handling works on degenerate inputs", {
  # Empty input with time.dose given
  expect_warning(
    res_empty_auto <- pk.calc.half.life(
      conc = numeric(0),
      time = numeric(0),
      time.dose = 0,
      duration.dose = 2,
      check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_true(is.na(res_empty_auto$lambda.z))

  expect_warning(
    res_empty_manual <- pk.calc.half.life(
      conc = numeric(0),
      time = numeric(0),
      time.dose = 0,
      duration.dose = 2,
      manually.selected.points = TRUE,
      check = FALSE
    ),
    class = "pknca_warning_no_halflife_data"
  )
  expect_true(is.na(res_empty_manual$lambda.z))

  # All NA concentrations at or before end of dose do not trigger manual error
  expect_warning(
    res_na_manual <- pk.calc.half.life(
      conc = c(NA_real_, NA_real_),
      time = c(0, 2),
      time.dose = 0,
      duration.dose = 2,
      manually.selected.points = TRUE,
      check = FALSE
    ),
    class = "pknca_warning_no_halflife_data"
  )
  expect_true(is.na(res_na_manual$lambda.z))

  # Single positive point at end of dose triggers manual error
  expect_error(
    pk.calc.half.life(
      conc = 10,
      time = 2,
      time.dose = 0,
      duration.dose = 2,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 2.*\\(2\\)"
  )

  # Single positive point after end of dose does not trigger manual error
  expect_warning(
    res_single <- pk.calc.half.life(
      conc = 10,
      time = 3,
      time.dose = 0,
      duration.dose = 2,
      manually.selected.points = TRUE
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_single$tmax, 3)
  expect_equal(res_single$tlast, 3)
  expect_true(is.na(res_single$lambda.z))
  expect_equal(
    attr(res_single, "exclude"),
    "Too few points for half-life calculation (only 1 distinct time; at least 2 required)"
  )

  # NA or empty time.dose leaves points unfiltered
  res_na_dose <- pk.calc.half.life(
    conc = c(20, 10, 5),
    time = 0:2,
    time.dose = NA_real_,
    manually.selected.points = TRUE
  )
  expect_equal(res_na_dose$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_na_dose$lambda.z.time.first, 0)
})

test_that("pk.nca() excludes points at or before the last dose for extravascular and IV bolus dosing", {
  # With duration = 0, extravascular and IV bolus doses share the same
  # end-of-dose boundary, so both routes produce the same terminal window.
  for (route in c("extravascular", "intravascular")) {
    # Single dose at t = 0: even with allow.tmax.in.half.life = TRUE and a
    # positive concentration at t = 0 on the exact exponential line, t = 0 is
    # excluded.
    o_conc <- PKNCAconc(
      data.frame(subject = 1, conc = c(20, 10, 5, 2.5, 1.25), time = 0:4),
      conc ~ time | subject
    )
    o_dose <- PKNCAdose(
      data.frame(subject = 1, dose = 100, time = 0),
      dose ~ time | subject,
      route = route
    )
    o_data <- PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
      options = list(allow.tmax.in.half.life = TRUE)
    )
    o_nca <- pk.nca(o_data)
    res <- as.data.frame(o_nca, out_format = "wide")
    expect_equal(res$lambda.z.time.first, 1, info = route)
    expect_equal(res$lambda.z.time.last, 4, info = route)
    expect_equal(res$lambda.z.n.points, 4, info = route)
    expect_equal(res$half.life, 1, tolerance = 1e-12, info = route)
    expect_equal(get_halflife_points(o_nca), c(FALSE, TRUE, TRUE, TRUE, TRUE), info = route)

    # Two-dose interval [0, 24] with doses at t = 0 and t = 12: tmax is at
    # t = 1 (extravascular) or t = 0 (IV bolus), and the second dose at t = 12
    # excludes t = 12 even though conc at t = 12 sits on the terminal line.
    conc_t0 <- if (identical(route, "extravascular")) 0 else 160
    o_conc_2d <- PKNCAconc(
      data.frame(
        subject = 1,
        time = c(0, 1, 2, 4, 8, 12, 13, 14, 15, 16),
        conc = c(conc_t0, 100, 50, 25, 12.5, 40, 20, 10, 5, 2.5)
      ),
      conc ~ time | subject
    )
    o_dose_2d <- PKNCAdose(
      data.frame(subject = 1, dose = c(100, 100), time = c(0, 12)),
      dose ~ time | subject,
      route = route
    )
    o_nca_2d <- pk.nca(PKNCAdata(
      o_conc_2d, o_dose_2d,
      intervals = data.frame(start = 0, end = 24, half.life = TRUE)
    ))
    res_2d <- as.data.frame(o_nca_2d, out_format = "wide")
    expect_equal(res_2d$lambda.z.time.first, 13, info = route)
    expect_equal(res_2d$lambda.z.time.last, 16, info = route)
    expect_equal(res_2d$lambda.z.n.points, 4, info = route)
    expect_equal(res_2d$half.life, 1, tolerance = 1e-12, info = route)
    expect_equal(
      get_halflife_points(o_nca_2d),
      c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE),
      info = route
    )
  }
})

test_that("pk.nca() excludes points at or before the end of the last IV infusion", {
  # Single IV infusion from t = 0 to t = 2: with allow.tmax.in.half.life = TRUE,
  # the peak at the end of infusion (t = 2) is excluded.
  o_conc <- PKNCAconc(
    data.frame(subject = 1, conc = c(0, 10, 20, 10, 5, 2.5), time = 0:5),
    conc ~ time | subject
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 0),
    dose ~ time | subject,
    route = "intravascular",
    duration = 2
  )
  o_nca <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(res$lambda.z.time.first, 3)
  expect_equal(res$lambda.z.time.last, 5)
  expect_equal(res$lambda.z.n.points, 3)
  expect_equal(res$half.life, 1, tolerance = 1e-12)
  expect_equal(get_halflife_points(o_nca), c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE))

  # Infusion specified by rate (dose = 100, rate = 50 gives duration = 2)
  o_dose_rate <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 0),
    dose ~ time | subject,
    route = "intravascular",
    rate = 50
  )
  o_nca_rate <- pk.nca(PKNCAdata(
    o_conc, o_dose_rate,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res_rate <- as.data.frame(o_nca_rate, out_format = "wide")
  expect_equal(res_rate$lambda.z.time.first, 3)
  expect_equal(res_rate$lambda.z.time.last, 5)
  expect_equal(res_rate$lambda.z.n.points, 3)
  expect_equal(res_rate$half.life, 1, tolerance = 1e-12)
  expect_equal(get_halflife_points(o_nca_rate), c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE))

  # Two-dose interval [0, 24] with 2-hour infusions starting at t = 0 and
  # t = 12: tmax is at t = 2 (end of first infusion), and t = 14 (end of second
  # infusion) sits on the terminal exponential, so only the end of the last
  # infusion (12 + 2 = 14) excludes t = 14.
  o_conc_2d <- PKNCAconc(
    data.frame(
      subject = 1,
      time = c(0, 2, 4, 8, 12, 13, 14, 15, 16, 17),
      conc = c(0, 100, 50, 25, 10, 20, 40, 20, 10, 5)
    ),
    conc ~ time | subject
  )
  o_dose_2d <- PKNCAdose(
    data.frame(subject = 1, dose = c(100, 100), time = c(0, 12), duration = c(2, 2)),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_nca_2d <- pk.nca(PKNCAdata(
    o_conc_2d, o_dose_2d,
    intervals = data.frame(start = 0, end = 24, half.life = TRUE)
  ))
  res_2d <- as.data.frame(o_nca_2d, out_format = "wide")
  expect_equal(res_2d$lambda.z.time.first, 15)
  expect_equal(res_2d$lambda.z.time.last, 17)
  expect_equal(res_2d$lambda.z.n.points, 3)
  expect_equal(res_2d$half.life, 1, tolerance = 1e-12)
  expect_equal(
    get_halflife_points(o_nca_2d),
    c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE)
  )

  # Non-zero interval start [24, 48] with infusion from t = 24 to t = 26:
  # interval-relative lambda.z.time.first is after 2.
  o_conc_ss <- PKNCAconc(
    data.frame(subject = 1, conc = c(0, 10, 20, 10, 5, 2.5), time = 24:29),
    conc ~ time | subject
  )
  o_dose_ss <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 24),
    dose ~ time | subject,
    route = "intravascular",
    duration = 2
  )
  o_nca_ss <- pk.nca(PKNCAdata(
    o_conc_ss, o_dose_ss,
    intervals = data.frame(start = 24, end = 48, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res_ss <- as.data.frame(o_nca_ss, out_format = "wide")
  expect_equal(res_ss$lambda.z.time.first, 3)
  expect_equal(res_ss$lambda.z.n.points, 3)
  expect_equal(get_halflife_points(o_nca_ss), c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE))
})

test_that("the end of the last dose is the latest end over all doses", {
  # Two doses: a manual point after the first dose but before the second is
  # at or before the end of the last dose.
  expect_error(
    pk.calc.half.life(
      conc = c(10, 5, 2.5),
      time = c(10, 25, 26),
      time.dose = c(0, 24),
      duration.dose = 0,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 10 cannot be at or before the end of the last dose \\(24\\)"
  )

  # A dose with a missing duration ends no earlier than its dose time, so the
  # second dose (at 24, duration unknown) still bounds the fit.
  res_na_duration <- pk.calc.half.life(
    conc = c(16, 8, 4, 2, 1),
    time = 23:27,
    time.dose = c(0, 24),
    duration.dose = c(2, NA),
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_na_duration$lambda.z.time.first, 25)
  expect_equal(res_na_duration$lambda.z.n.points, 3L)
  expect_equal(res_na_duration$lambda.z, log(2), tolerance = 1e-12)

  # All durations missing:  the dose time is the end of the dose.
  expect_error(
    pk.calc.half.life(
      conc = c(20, 10, 5),
      time = 0:2,
      time.dose = 0,
      duration.dose = NA_real_,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 0 cannot be at or before the end of the last dose \\(0\\)"
  )

  # An empty time.dose leaves the points unfiltered.
  res_empty_dose <- pk.calc.half.life(
    conc = c(20, 10, 5),
    time = 0:2,
    time.dose = numeric(0),
    manually.selected.points = TRUE
  )
  expect_equal(res_empty_dose$lambda.z.time.first, 0)
  expect_equal(res_empty_dose$lambda.z, log(2), tolerance = 1e-12)
})

test_that("tmax at an IV bolus dose time does not remove the next point", {
  # tmax is the dose time (0), so with allow.tmax.in.half.life = FALSE the
  # first post-dose point (t = 1) stays eligible and all three are fit.
  res <- pk.calc.half.life(
    conc = c(20, 10, 5, 2.5),
    time = 0:3,
    time.dose = 0,
    duration.dose = 0,
    allow.tmax.in.half.life = FALSE
  )
  expect_equal(res$tmax, 0)
  expect_equal(res$lambda.z.time.first, 1)
  expect_equal(res$lambda.z.n.points, 3L)
  expect_equal(res$half.life, 1, tolerance = 1e-12)
})

test_that("Tobit automatic selection fits the same data as with the pre-dose points removed", {
  conc <- c(0, 10, 20, 10, 5, 2.5, 0)
  time <- 0:6
  after <- time > 2
  # Removing the points at or before the end of the infusion by hand gives the
  # same fit as letting the end-of-dose filter remove them.
  res_ref <- pk.calc.half.life(
    conc = conc[after], time = time[after], lloq = 0.5, hl_method = "tobit",
    allow.tmax.in.half.life = TRUE
  )
  for (allow_tmax in c(TRUE, FALSE)) {
    res <- pk.calc.half.life(
      conc = conc, time = time, lloq = 0.5, hl_method = "tobit",
      time.dose = 0, duration.dose = 2,
      allow.tmax.in.half.life = allow_tmax
    )
    # With allow.tmax.in.half.life = FALSE, tmax is the end of the infusion
    # (t = 2), so t = 3 is not mistaken for tmax and stays in the fit.
    expect_equal(res$tmax, 2)
    expect_equal(res$lambda.z.time.first, 3)
    expect_equal(res$lambda.z.n.points, 4L)
    expect_equal(res$lambda.z, res_ref$lambda.z, tolerance = 1e-8)
    expect_equal(res$half.life, res_ref$half.life, tolerance = 1e-8)
  }
})

test_that("pk.nca() surfaces the manual end-of-dose error for Tobit via include_half.life", {
  d_conc <- data.frame(
    conc = c(0, 10, 20, 10, 5, 2.5, 0),
    time = 0:6,
    lloq = 0.5,
    include_hl = c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE)
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time, lloq = "lloq", include_half.life = "include_hl"),
    PKNCAdose(
      data.frame(dose = 1, time = 0, duration = 2, route = "intravascular"),
      dose ~ time, route = "route", duration = "duration"
    ),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit")
  )
  expect_error(
    pk.nca(o_data),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 2 cannot be at or before the end of the last dose \\(2\\)"
  )
})

test_that("with check = FALSE, rows with a missing concentration or time are not fit", {
  res <- pk.calc.half.life(
    conc = c(20, NA, 5, 2.5, 1.25, 7),
    time = c(0:4, NA),
    check = FALSE
  )
  expect_equal(res$lambda.z.time.first, 2)
  expect_equal(res$lambda.z.time.last, 4)
  expect_equal(res$lambda.z.n.points, 3L)
  expect_equal(res$lambda.z, log(2), tolerance = 1e-12)
})

test_that("the manual end-of-dose error comes before the no-variability exclusion", {
  expect_error(
    pk.calc.half.life(
      conc = c(5, 5, 5),
      time = 0:2,
      time.dose = 0,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose"
  )
})

test_that("half.life summary uses arithmetic mean and standard deviation", {
  hl_summary <- PKNCA.set.summary()$half.life
  expect_equal(hl_summary$description, "arithmetic mean and standard deviation")
  # The functions are checked by their values rather than with
  # expect_identical(), since covr instruments the namespace functions but not
  # the copies stored in the summary settings.  With x = c(1, 2, 4), the
  # arithmetic and geometric statistics all differ.
  x <- c(1, 2, 4)
  expect_equal(hl_summary$point(x), 7/3, ignore_attr = TRUE)
  expect_equal(hl_summary$spread(x), sqrt(7/3), ignore_attr = TRUE)

  lz_summary <- PKNCA.set.summary()$lambda.z
  expect_equal(lz_summary$description, "geometric mean and geometric coefficient of variation")
  expect_equal(lz_summary$point(x), 2, ignore_attr = TRUE)
  expect_equal(lz_summary$spread(x), 100 * sqrt(exp(log(2)^2) - 1), ignore_attr = TRUE)
})

test_that("a dose still running at interval start bounds half-life in pk.nca()", {
  # Interval [24, 48] with a 6 h infusion at 20 h (ends at 26 h, relative time 2)
  # and no dose starting inside [24, 48].  Samples every hour from 24 to 36 sit
  # on an exact exponential (half-life = 1 h) from t = 26 onward.
  times <- 24:36
  concs <- ifelse(times < 26, 50 + 25 * (times - 24), 100 * 2^(-(times - 26)))
  o_conc <- PKNCAconc(
    data.frame(subject = 1, time = times, conc = concs),
    conc ~ time | subject
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 20, duration = 6),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_nca <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 24, end = 48, half.life = TRUE, totdose = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  # totdose is excluded ("Dose is missing"), and the wide format would split on
  # that, so read the values from the long format.
  res_long <- as.data.frame(o_nca)
  res <- as.list(stats::setNames(res_long$PPORRES, res_long$PPTESTCD))
  # Infusion ends at relative time 2, so the point at relative time 2 is
  # excluded even with allow.tmax.in.half.life = TRUE.
  expect_equal(res$tmax, 2)
  expect_equal(res$lambda.z.time.first, 3)
  expect_equal(res$lambda.z.time.last, 12)
  expect_equal(res$lambda.z.n.points, 10)
  expect_equal(res$half.life, 1, tolerance = 1e-12)
  expect_equal(get_halflife_points(o_nca), c(FALSE, FALSE, FALSE, rep(TRUE, 10)))
  # Other parameters keep only the interval's own doses (no dose starts in [24, 48]).
  expect_true(is.na(res$totdose))
  expect_equal(res_long$exclude[res_long$PPTESTCD == "totdose"], "Dose is missing")
})

test_that("include_half.life flagging a point during a spanning infusion raises a classed error", {
  times <- 24:36
  concs <- ifelse(times < 26, 50 + 25 * (times - 24), 100 * 2^(-(times - 26)))
  # Flag t = 25 (relative time 1, during the infusion ending at relative time 2)
  o_conc_during <- PKNCAconc(
    data.frame(
      subject = 1,
      time = times,
      conc = concs,
      include_hl = times %in% c(25, 27, 28, 29, 30)
    ),
    conc ~ time | subject,
    include_half.life = "include_hl"
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 20, duration = 6),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_data_during <- PKNCAdata(
    o_conc_during, o_dose,
    intervals = data.frame(start = 24, end = 48, half.life = TRUE)
  )
  expect_error(
    pk.nca(o_data_during),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 1 cannot be at or before the end of the last dose \\(2\\)"
  )

  # Flag t = 26 (relative time 2, exact end of the spanning infusion)
  o_conc_at_end <- PKNCAconc(
    data.frame(
      subject = 1,
      time = times,
      conc = concs,
      include_hl = times %in% c(26, 27, 28, 29, 30)
    ),
    conc ~ time | subject,
    include_half.life = "include_hl"
  )
  o_data_at_end <- PKNCAdata(
    o_conc_at_end, o_dose,
    intervals = data.frame(start = 24, end = 48, half.life = TRUE)
  )
  expect_error(
    pk.nca(o_data_at_end),
    class = "pknca_error_halflife_manual_before_end_of_dose",
    regexp = "at time 2 cannot be at or before the end of the last dose \\(2\\)"
  )
})

test_that("an earlier longer infusion bounds half-life past a shorter dose inside the interval", {
  # Dose 1: 10 h infusion at 20 h -> ends at 30 h (relative time 6 in [24, 48])
  # Dose 2: 1 h infusion at 25 h -> ends at 26 h (relative time 2 in [24, 48])
  # The latest end across all doses before 48 h is 30 h (relative time 6).
  times <- 24:36
  concs <- 100 * 2^(-(times - 24))
  o_conc <- PKNCAconc(
    data.frame(subject = 1, time = times, conc = concs),
    conc ~ time | subject
  )
  o_dose <- PKNCAdose(
    data.frame(
      subject = 1,
      dose = c(200, 50),
      time = c(20, 25),
      duration = c(10, 1)
    ),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_nca <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 24, end = 48, half.life = TRUE, totdose = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(res$lambda.z.time.first, 7)
  expect_equal(res$lambda.z.time.last, 12)
  expect_equal(res$lambda.z.n.points, 6)
  expect_equal(res$half.life, 1, tolerance = 1e-12)
  expect_equal(get_halflife_points(o_nca), c(rep(FALSE, 7), rep(TRUE, 6)))
  # totdose still counts only the dose starting inside [24, 48] (dose = 50).
  expect_equal(res$totdose, 50)
})

test_that("a dose exactly at the interval end does not bound the interval's half-life", {
  times <- 24:36
  concs <- ifelse(times < 26, 50 + 25 * (times - 24), 100 * 2^(-(times - 26)))
  o_conc <- PKNCAconc(
    data.frame(subject = 1, time = times, conc = concs),
    conc ~ time | subject
  )
  # Spanning infusion at 20 h (ends at 26 h, relative 2) plus a next-interval
  # dose at exactly 48 h (interval end): the dose at 48 h must not exclude the
  # interval's points, while the spanning infusion still sets the bound at 2.
  o_dose <- PKNCAdose(
    data.frame(
      subject = 1,
      dose = c(100, 100),
      time = c(20, 48),
      duration = c(6, 2)
    ),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_nca <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 24, end = 48, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(res$lambda.z.time.first, 3)
  expect_equal(res$lambda.z.time.last, 12)
  expect_equal(res$lambda.z.n.points, 10)
  expect_equal(res$half.life, 1, tolerance = 1e-12)

  # A single dose solely at the interval end (48 h) also imposes no bound on
  # [24, 48]:  the fit starts at tmax (relative time 2), the default rule, and
  # would have no points if the dose at 48 h counted.
  o_dose_end_only <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 48, duration = 0),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_nca_end_only <- pk.nca(PKNCAdata(
    o_conc, o_dose_end_only,
    intervals = data.frame(start = 24, end = 48, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res_end_only <- as.data.frame(o_nca_end_only, out_format = "wide")
  expect_equal(res_end_only$lambda.z.time.first, 2)
  expect_equal(res_end_only$lambda.z.n.points, 11)
  expect_equal(res_end_only$half.life, 1, tolerance = 1e-12)
})

test_that("an already-ended bolus or extravascular dose before interval start changes nothing", {
  times <- 24:36
  concs <- 100 * 2^(-(times - 24))
  o_conc <- PKNCAconc(
    data.frame(subject = 1, time = times, conc = concs),
    conc ~ time | subject
  )
  interval_df <- data.frame(start = 24, end = 48, half.life = TRUE)
  opts <- list(allow.tmax.in.half.life = TRUE)

  o_nca_nodose <- pk.nca(PKNCAdata(o_conc, intervals = interval_df, options = opts))
  res_nodose <- as.data.frame(o_nca_nodose)

  o_dose_bolus <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 20),
    dose ~ time | subject,
    route = "intravascular"
  )
  res_bolus <- as.data.frame(
    pk.nca(PKNCAdata(o_conc, o_dose_bolus, intervals = interval_df, options = opts))
  )

  o_dose_ev <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 20),
    dose ~ time | subject,
    route = "extravascular"
  )
  res_ev <- as.data.frame(
    pk.nca(PKNCAdata(o_conc, o_dose_ev, intervals = interval_df, options = opts))
  )

  expect_equal(res_bolus, res_nodose)
  expect_equal(res_ev, res_nodose)
  expect_equal(res_bolus$PPORRES[res_bolus$PPTESTCD == "lambda.z.time.first"], 0)
  expect_equal(res_bolus$PPORRES[res_bolus$PPTESTCD == "lambda.z.n.points"], 13)
  expect_equal(res_bolus$PPORRES[res_bolus$PPTESTCD == "half.life"], 1, tolerance = 1e-12)
})

test_that("hl_doses_before_end handles degenerate inputs", {
  expect_equal(
    hl_doses_before_end(numeric(0), numeric(0), start = 24, end = 48),
    list(time.dose = NA_real_, duration.dose = NA_real_)
  )
  expect_equal(
    hl_doses_before_end(NA_real_, NA_real_, start = 24, end = 48),
    list(time.dose = NA_real_, duration.dose = NA_real_)
  )
  expect_equal(
    hl_doses_before_end(20, 6, start = 24, end = 48),
    list(time.dose = -4, duration.dose = 6)
  )
  expect_equal(
    hl_doses_before_end(c(20, 48), NULL, start = 24, end = 48),
    list(time.dose = -4, duration.dose = 0)
  )
  expect_equal(
    hl_doses_before_end(c(0, 20), 6, start = 24, end = Inf),
    list(time.dose = c(-24, -4), duration.dose = c(6, 6))
  )
})

test_that("an intravascular dose with neither duration nor rate is a bolus for half-life", {
  # PKNCAdose() gives such a dose a duration of 0, so the boundary is the dose
  # time and the first sample after it (t = 1) enters the fit.
  o_conc <- PKNCAconc(
    data.frame(subject = 1, conc = c(20, 10, 5, 2.5, 1.25), time = 0:4),
    conc ~ time | subject
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 0),
    dose ~ time | subject,
    route = "intravascular"
  )
  o_nca <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(res$lambda.z.time.first, 1)
  expect_equal(res$lambda.z.n.points, 4)
  expect_equal(res$half.life, 1, tolerance = 1e-12)
})

test_that("the latest end of any dose in the interval bounds the half-life, not the last dose", {
  # A 10 h infusion at t = 0 ends after a bolus at t = 2, so t = 10 bounds the
  # fit; the bolus alone would allow t = 3 onward.
  o_conc <- PKNCAconc(
    data.frame(subject = 1, time = c(0, 3, 6, 10, 11, 12, 13), conc = 2^-(c(0, 3, 6, 10, 11, 12, 13) - 13)),
    conc ~ time | subject
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = c(0, 2), duration = c(10, 0)),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_nca <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 24, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(res$lambda.z.time.first, 11)
  expect_equal(res$lambda.z.time.last, 13)
  expect_equal(res$lambda.z.n.points, 3)
  expect_equal(res$half.life, 1, tolerance = 1e-12)
})

test_that("a dose still running at the start bounds the half-life of an interval to Inf", {
  times <- 24:36
  concs <- ifelse(times < 26, 50 + 25 * (times - 24), 100 * 2^(-(times - 26)))
  o_conc <- PKNCAconc(
    data.frame(subject = 1, time = times, conc = concs),
    conc ~ time | subject
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, dose = 100, time = 20, duration = 6),
    dose ~ time | subject,
    route = "intravascular",
    duration = "duration"
  )
  o_nca <- pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 24, end = Inf, half.life = TRUE),
    options = list(allow.tmax.in.half.life = TRUE)
  ))
  res <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(res$lambda.z.time.first, 3)
  expect_equal(res$lambda.z.time.last, 12)
  expect_equal(res$lambda.z.n.points, 10)
  expect_equal(res$half.life, 1, tolerance = 1e-12)
})

test_that("resolve_r_squared_factors() gives the factor in use and the other NA", {
  expect_equal(
    resolve_r_squared_factors(adj.r.squared.factor = 0.001, options = list(r.squared.factor = 0.01)),
    list(adj.r.squared.factor = 0.001, r.squared.factor = NA_real_)
  )
  expect_equal(
    resolve_r_squared_factors(r.squared.factor = 0.002, options = list(adj.r.squared.factor = 0.01)),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.002)
  )
  # A given NA hands selection to the other factor, with its tolerance from
  # options when there is one, or the standard one otherwise.
  expect_equal(
    resolve_r_squared_factors(adj.r.squared.factor = NA, options = list(r.squared.factor = 0.01)),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.01)
  )
  expect_equal(
    resolve_r_squared_factors(adj.r.squared.factor = NA),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.0001)
  )
  expect_equal(
    resolve_r_squared_factors(r.squared.factor = NA),
    list(adj.r.squared.factor = 0.0001, r.squared.factor = NA_real_)
  )
  # A given NA for the factor that options sets discards that options value.
  expect_equal(
    resolve_r_squared_factors(adj.r.squared.factor = NA, options = list(adj.r.squared.factor = 0.01)),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.0001)
  )
  expect_equal(
    resolve_r_squared_factors(),
    list(adj.r.squared.factor = 0.0001, r.squared.factor = NA_real_)
  )
})

test_that("resolve_r_squared_factors() refuses invalid values in the arguments and in options", {
  for (bad in list(0, 1, -0.5, 2)) {
    expect_error(
      resolve_r_squared_factors(adj.r.squared.factor = bad),
      class = "pknca_error_adj.r.squared.factor_out_of_bounds"
    )
    expect_error(
      resolve_r_squared_factors(r.squared.factor = bad),
      class = "pknca_error_r.squared.factor_out_of_bounds"
    )
  }
  expect_error(resolve_r_squared_factors(adj.r.squared.factor = "a"), regexp = "adj.r.squared.factor")
  expect_error(resolve_r_squared_factors(r.squared.factor = c(0.1, 0.2)), regexp = "r.squared.factor")
  # An invalid options value is an error even when an argument overrides it.
  expect_error(
    resolve_r_squared_factors(adj.r.squared.factor = 0.001, options = list(r.squared.factor = 5)),
    class = "pknca_error_r.squared.factor_out_of_bounds"
  )
})

test_that("the r-squared factors combine global options and the options argument", {
  local_pknca_options(r.squared.factor = 0.002)
  before <- PKNCA.options()
  expect_equal(
    resolve_r_squared_factors(options = list(adj.r.squared.factor = 0.003)),
    list(adj.r.squared.factor = 0.003, r.squared.factor = NA_real_)
  )
  expect_equal(
    resolve_r_squared_factors(),
    list(adj.r.squared.factor = NA_real_, r.squared.factor = 0.002)
  )
  # Resolving does not change the global options.
  suppressWarnings(
    pk.calc.half.life(
      conc = c(10, 5, 2.5, 1.25), time = 1:4,
      adj.r.squared.factor = 0.001, options = list(r.squared.factor = 0.01)
    )
  )
  expect_equal(PKNCA.options(), before)
})

test_that("pk.calc.half.life(hl_method = NULL) uses options and PKNCA.options()", {
  conc <- c(10, 5, 2.5, 1.25, 0, 0)
  time <- 0:5
  lloq <- 1.0
  ll_cols <- c(
    "lambda.z", "r.squared", "adj.r.squared", "lambda.z.corrxy",
    "lambda.z.time.first", "lambda.z.time.last", "lambda.z.n.points",
    "clast.pred", "half.life", "span.ratio", "tmax", "tlast"
  )
  tobit_cols <- c(
    "lambda.z", "lambda.z.time.first", "lambda.z.time.last",
    "lambda.z.n.points", "lambda.z.n.points.blq", "clast.pred",
    "half.life", "span.ratio", "tobit.residual", "adj.tobit.residual",
    "tmax", "tlast"
  )

  # Default global option ("log-linear"): both omitted and explicit NULL use log-linear
  res_missing_default <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq, allow.tmax.in.half.life = TRUE
  )
  res_null_default <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq, hl_method = NULL,
    allow.tmax.in.half.life = TRUE
  )
  expect_named(res_missing_default, ll_cols)
  expect_named(res_null_default, ll_cols)
  expect_equal(res_null_default$lambda.z.n.points, 4L)
  expect_equal(res_null_default$half.life, 1, tolerance = 1e-12)
  expect_equal(res_null_default, res_missing_default)

  # options = list(hl_method = "tobit"): both omitted and explicit NULL use Tobit
  res_missing_opts <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    options = list(hl_method = "tobit"),
    allow.tmax.in.half.life = TRUE
  )
  res_null_opts <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = NULL,
    options = list(hl_method = "tobit"),
    allow.tmax.in.half.life = TRUE
  )
  expect_named(res_missing_opts, tobit_cols)
  expect_named(res_null_opts, tobit_cols)
  expect_equal(res_null_opts$lambda.z.n.points, 6L)
  expect_equal(res_null_opts$lambda.z.n.points.blq, 2L)
  expect_equal(res_null_opts$half.life, 1, tolerance = 1e-6)
  expect_equal(res_null_opts, res_missing_opts)

  # Explicit argument overrides options
  res_explicit_ll <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "log-linear",
    options = list(hl_method = "tobit"),
    allow.tmax.in.half.life = TRUE
  )
  expect_named(res_explicit_ll, ll_cols)
  expect_equal(res_explicit_ll$lambda.z.n.points, 4L)
  expect_equal(res_explicit_ll$half.life, 1, tolerance = 1e-12)

  # Global PKNCA.options(hl_method = "tobit") is respected by both omitted and NULL
  local_pknca_options(hl_method = "tobit")

  res_missing_global <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq, allow.tmax.in.half.life = TRUE
  )
  res_null_global <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq, hl_method = NULL,
    allow.tmax.in.half.life = TRUE
  )
  expect_named(res_missing_global, tobit_cols)
  expect_named(res_null_global, tobit_cols)
  expect_equal(res_null_global$lambda.z.n.points, 6L)
  expect_equal(res_null_global$lambda.z.n.points.blq, 2L)
  expect_equal(res_null_global$half.life, 1, tolerance = 1e-6)
  expect_equal(res_null_global, res_missing_global)

  # options = list(hl_method = "log-linear") overrides global Tobit when hl_method = NULL
  res_opts_over_global <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = NULL,
    options = list(hl_method = "log-linear"),
    allow.tmax.in.half.life = TRUE
  )
  expect_named(res_opts_over_global, ll_cols)
  expect_equal(res_opts_over_global$lambda.z.n.points, 4L)

  # Explicit hl_method = "log-linear" overrides global Tobit
  res_arg_over_global <- pk.calc.half.life(
    conc = conc, time = time, hl_method = "log-linear",
    allow.tmax.in.half.life = TRUE
  )
  expect_named(res_arg_over_global, ll_cols)
  expect_equal(res_arg_over_global$lambda.z.n.points, 4L)
})

test_that("pk.calc.half.life() validates hl_method and handles degenerate inputs with hl_method = NULL", {
  conc <- c(10, 5, 2.5, 1.25)
  time <- 0:3
  expect_error(
    pk.calc.half.life(conc = conc, time = time, hl_method = "invalid"),
    regexp = 'should be one of "log-linear", "tobit"'
  )
  expect_error(
    pk.calc.half.life(conc = conc, time = time, hl_method = 1),
    regexp = "Assertion on 'hl_method' failed: Must be of type 'string', not 'double'",
    fixed = TRUE
  )
  expect_error(
    pk.calc.half.life(conc = conc, time = time, hl_method = NA_character_),
    regexp = "Assertion on 'hl_method' failed: May not be NA",
    fixed = TRUE
  )
  expect_error(
    pk.calc.half.life(conc = conc, time = time, hl_method = c("log-linear", "tobit")),
    regexp = "Assertion on 'hl_method' failed: Must have length 1",
    fixed = TRUE
  )
  expect_error(
    pk.calc.half.life(
      conc = conc, time = time, hl_method = NULL,
      options = list(hl_method = "invalid")
    ),
    regexp = 'should be one of "log-linear", "tobit"'
  )

  # Degenerate inputs with hl_method = NULL and Tobit option still use Tobit
  tobit_cols <- c(
    "lambda.z", "lambda.z.time.first", "lambda.z.time.last",
    "lambda.z.n.points", "lambda.z.n.points.blq", "clast.pred",
    "half.life", "span.ratio", "tobit.residual", "adj.tobit.residual",
    "tmax", "tlast"
  )
  expect_warning(
    res_empty <- pk.calc.half.life(
      conc = numeric(0), time = numeric(0), lloq = 0.1,
      hl_method = NULL, options = list(hl_method = "tobit"), check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_named(res_empty, tobit_cols)
  expect_equal(res_empty$half.life, NA_real_)

  expect_warning(
    res_na <- pk.calc.half.life(
      conc = c(NA_real_, NA_real_), time = c(0, 1), lloq = 0.1,
      hl_method = NULL, options = list(hl_method = "tobit"), check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_named(res_na, tobit_cols)
  expect_equal(res_na$half.life, NA_real_)

  expect_warning(
    res_single <- pk.calc.half.life(
      conc = 5, time = 1, lloq = 0.1,
      hl_method = NULL, options = list(hl_method = "tobit")
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_named(res_single, tobit_cols)
  expect_equal(res_single$half.life, NA_real_)
})

test_that("max.hl.points <= min.hl.points is ignored under manual selection", {
  conc <- c(10, 5, 2.5, 1.25)
  time <- 0:3

  # Automatic selection still errors for equal or reversed bounds, both methods
  expect_error(
    pk.calc.half.life(conc = conc, time = time, min.hl.points = 3, max.hl.points = 3),
    class = "pknca_error_max_hl_points_not_above_min"
  )
  expect_error(
    pk.calc.half.life(
      conc = c(conc, 0), time = 0:4, lloq = 1.0, hl_method = "tobit",
      min.hl.points = 5, max.hl.points = 4
    ),
    class = "pknca_error_max_hl_points_not_above_min"
  )

  # Manual selection (log-linear): max == min and max < min succeed without error
  res_eq <- pk.calc.half.life(
    conc = conc, time = time,
    manually.selected.points = TRUE,
    min.hl.points = 3, max.hl.points = 3
  )
  expect_equal(res_eq$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_eq$half.life, 1, tolerance = 1e-12)
  expect_equal(res_eq$lambda.z.n.points, 4L)
  expect_equal(res_eq$r.squared, 1, tolerance = 1e-12)

  res_lt <- pk.calc.half.life(
    conc = conc, time = time,
    manually.selected.points = TRUE,
    min.hl.points = 5, max.hl.points = 4
  )
  expect_equal(res_lt$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_lt$half.life, 1, tolerance = 1e-12)
  expect_equal(res_lt$lambda.z.n.points, 4L)

  # Same when passed through pk.calc.half.life(options = )
  res_opts <- pk.calc.half.life(
    conc = conc, time = time,
    manually.selected.points = TRUE,
    options = list(min.hl.points = 5, max.hl.points = 4)
  )
  expect_equal(res_opts, res_lt)

  # Global PKNCA.options() enforces max.hl.points > min.hl.points at set time
  expect_error(
    PKNCA.options(min.hl.points = 5, max.hl.points = 4),
    class = "pknca_error_max_hl_points_not_above_min"
  )

  # Manual selection (Tobit): max < min succeeds and returns Tobit columns
  res_tobit <- pk.calc.half.life(
    conc = c(conc, 0, 0), time = 0:5, lloq = 1.0,
    hl_method = "tobit",
    manually.selected.points = TRUE,
    min.hl.points = 5, max.hl.points = 4
  )
  expect_equal(res_tobit$half.life, 1, tolerance = 1e-6)
  expect_equal(res_tobit$lambda.z.n.points, 6L)
  expect_equal(res_tobit$lambda.z.n.points.blq, 2L)
  expect_null(res_tobit$r.squared)

  # PKNCAdata() enforces max.hl.points > min.hl.points when both are supplied,
  # while pk.nca() with include_half.life ignores merged max.hl.points <= min.hl.points
  d_conc <- data.frame(
    subject = 1,
    time = 0:4,
    conc = c(20, 10, 5, 2.5, 1.25),
    include_hl = c(FALSE, TRUE, TRUE, TRUE, TRUE)
  )
  expect_error(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject, include_half.life = "include_hl"),
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
      options = list(min.hl.points = 5, max.hl.points = 4)
    ),
    class = "pknca_error_max_hl_points_not_above_min"
  )
  local_pknca_options(min.hl.points = 5, max.hl.points = 6)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject, include_half.life = "include_hl"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(max.hl.points = 4)
  )
  res_nca <- as.data.frame(suppressMessages(pk.nca(o_data)), out_format = "wide")
  expect_equal(res_nca$half.life, 1, tolerance = 1e-12)
  expect_equal(res_nca$lambda.z.n.points, 4)
  PKNCA.options(default = TRUE)

  # Degenerate inputs under manual selection with max.hl.points <= min.hl.points
  expect_warning(
    res_empty <- pk.calc.half.life(
      conc = numeric(0), time = numeric(0),
      manually.selected.points = TRUE,
      min.hl.points = 5, max.hl.points = 4, check = FALSE
    ),
    class = "pknca_warning_no_halflife_data"
  )
  expect_equal(res_empty$half.life, NA_real_)

  expect_warning(
    res_na <- pk.calc.half.life(
      conc = c(NA_real_, NA_real_), time = c(0, 1),
      manually.selected.points = TRUE,
      min.hl.points = 5, max.hl.points = 4, check = FALSE
    ),
    class = "pknca_warning_no_halflife_data"
  )
  expect_equal(res_na$half.life, NA_real_)

  expect_warning(
    res_single <- pk.calc.half.life(
      conc = 5, time = 1,
      manually.selected.points = TRUE,
      min.hl.points = 5, max.hl.points = 4
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_single$half.life, NA_real_)
  expect_equal(
    attr(res_single, "exclude"),
    "Too few points for half-life calculation (only 1 distinct time; at least 2 required)"
  )
})

test_that("pk.calc.half.life() with check = FALSE drops NA conc/time in auto and manual selection", {
  conc_clean <- c(16, 4, 2, 1)
  time_clean <- c(0, 2, 3, 4)
  conc_with_na <- c(16, NA_real_, 4, 2, 1, 7)
  time_with_na <- c(0, 1, 2, 3, 4, NA_real_)

  # Log-linear automatic selection
  expect_no_warning(
    res_ll_auto_clean <- pk.calc.half.life(
      conc = conc_clean, time = time_clean,
      allow.tmax.in.half.life = TRUE, check = FALSE
    )
  )
  expect_no_warning(
    res_ll_auto_na <- pk.calc.half.life(
      conc = conc_with_na, time = time_with_na,
      allow.tmax.in.half.life = TRUE, check = FALSE
    )
  )
  expect_equal(res_ll_auto_na, res_ll_auto_clean)
  expect_equal(res_ll_auto_na$half.life, 1, tolerance = 1e-12)
  expect_equal(res_ll_auto_na$lambda.z.n.points, 4L)

  # Log-linear manual selection
  expect_no_warning(
    res_ll_man_clean <- pk.calc.half.life(
      conc = conc_clean, time = time_clean,
      manually.selected.points = TRUE, check = FALSE
    )
  )
  expect_no_warning(
    res_ll_man_na <- pk.calc.half.life(
      conc = conc_with_na, time = time_with_na,
      manually.selected.points = TRUE, check = FALSE
    )
  )
  expect_equal(res_ll_man_na, res_ll_man_clean)
  expect_equal(res_ll_man_na$half.life, 1, tolerance = 1e-12)
  expect_equal(res_ll_man_na$lambda.z.n.points, 4L)

  # Tobit automatic and manual selection (retaining BLQ zeros)
  conc_t_clean <- c(16, 4, 2, 1, 0, 0)
  time_t_clean <- c(0, 2, 3, 4, 5, 6)
  conc_t_na <- c(16, NA_real_, 4, 2, 1, 0, 0, 7)
  time_t_na <- c(0, 1, 2, 3, 4, 5, 6, NA_real_)

  expect_no_warning(
    res_t_auto_clean <- pk.calc.half.life(
      conc = conc_t_clean, time = time_t_clean, lloq = 0.5,
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, check = FALSE
    )
  )
  expect_no_warning(
    res_t_auto_na <- pk.calc.half.life(
      conc = conc_t_na, time = time_t_na, lloq = 0.5,
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, check = FALSE
    )
  )
  expect_equal(res_t_auto_na, res_t_auto_clean)
  expect_equal(res_t_auto_na$half.life, 1, tolerance = 1e-12)
  expect_equal(res_t_auto_na$lambda.z.n.points, 6L)
  expect_equal(res_t_auto_na$lambda.z.n.points.blq, 2L)

  expect_no_warning(
    res_t_man_clean <- pk.calc.half.life(
      conc = conc_t_clean, time = time_t_clean, lloq = 0.5,
      hl_method = "tobit", manually.selected.points = TRUE, check = FALSE
    )
  )
  expect_no_warning(
    res_t_man_na <- pk.calc.half.life(
      conc = conc_t_na, time = time_t_na, lloq = 0.5,
      hl_method = "tobit", manually.selected.points = TRUE, check = FALSE
    )
  )
  expect_equal(res_t_man_na, res_t_man_clean)
  expect_equal(res_t_man_na$half.life, 1, tolerance = 1e-12)
  expect_equal(res_t_man_na$lambda.z.n.points, 6L)
  expect_equal(res_t_man_na$lambda.z.n.points.blq, 2L)
})

test_that("pk.calc.half.life() drops negative concentrations before log() without warning", {
  # Log-linear automatic and manual selection with check = FALSE
  conc_clean <- c(16, 4, 2, 1)
  time_clean <- c(0, 2, 3, 4)
  conc_neg <- c(16, -2, 4, 2, -0.5, 1)
  time_neg <- c(0, 1, 2, 3, 3.5, 4)

  expect_no_warning(
    res_ll_auto <- pk.calc.half.life(
      conc = conc_neg, time = time_neg,
      allow.tmax.in.half.life = TRUE, check = FALSE
    )
  )
  expect_equal(
    res_ll_auto,
    pk.calc.half.life(
      conc = conc_clean, time = time_clean,
      allow.tmax.in.half.life = TRUE, check = FALSE
    )
  )
  expect_equal(res_ll_auto$half.life, 1, tolerance = 1e-12)
  expect_equal(res_ll_auto$lambda.z.n.points, 4L)

  expect_no_warning(
    res_ll_man <- pk.calc.half.life(
      conc = conc_neg, time = time_neg,
      manually.selected.points = TRUE, check = FALSE
    )
  )
  expect_equal(
    res_ll_man,
    pk.calc.half.life(
      conc = conc_clean, time = time_clean,
      manually.selected.points = TRUE, check = FALSE
    )
  )
  expect_equal(res_ll_man$half.life, 1, tolerance = 1e-12)
  expect_equal(res_ll_man$lambda.z.n.points, 4L)

  # Tobit automatic and manual selection with check = FALSE:  a negative
  # concentration is below the LLOQ, so it is the same censored observation as
  # a zero at that time, and log() gives no warning.
  conc_t_neg <- c(16, 8, -2, 2, 1, -0.5, 0)
  conc_t_zero <- c(16, 8, 0, 2, 1, 0, 0)
  time_t <- 0:6
  for (manual in c(FALSE, TRUE)) {
    expect_no_warning(
      res_t_neg <- pk.calc.half.life(
        conc = conc_t_neg, time = time_t, lloq = 0.5,
        hl_method = "tobit", allow.tmax.in.half.life = TRUE,
        manually.selected.points = manual, check = FALSE
      )
    )
    res_t_zero <- pk.calc.half.life(
      conc = conc_t_zero, time = time_t, lloq = 0.5,
      hl_method = "tobit", allow.tmax.in.half.life = TRUE,
      manually.selected.points = manual, check = FALSE
    )
    expect_equal(res_t_neg, res_t_zero)
    expect_equal(res_t_neg$lambda.z.n.points.blq, 3L)
  }
})

test_that("pk.calc.half.life() with check = FALSE handles degenerate NA and negative inputs", {
  # All-negative concentrations:  dropped for log-linear, and all below the
  # LLOQ (censored) for Tobit, which then has no point above it to start from.
  expect_warning(
    res_ll_auto_neg <- pk.calc.half.life(
      conc = c(-2, -1), time = c(0, 1), check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_ll_auto_neg$half.life, NA_real_)

  expect_warning(
    res_ll_man_neg <- pk.calc.half.life(
      conc = c(-2, -1), time = c(0, 1),
      manually.selected.points = TRUE, check = FALSE
    ),
    class = "pknca_warning_no_halflife_data"
  )
  expect_equal(res_ll_man_neg$half.life, NA_real_)

  expect_warning(
    res_t_auto_neg <- pk.calc.half.life(
      conc = c(-2, -1), time = c(0, 1), lloq = 0.5,
      hl_method = "tobit", check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_t_auto_neg$half.life, NA_real_)

  expect_warning(
    res_t_man_neg <- pk.calc.half.life(
      conc = c(-2, -1), time = c(0, 1), lloq = 0.5,
      hl_method = "tobit", manually.selected.points = TRUE, check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_t_man_neg$half.life, NA_real_)
  expect_equal(
    attr(res_t_man_neg, "exclude"),
    "Too few above-LLOQ points for Tobit half-life (only 0 distinct times; at least 2 required)"
  )

  # Empty and all-NA inputs under Tobit manual selection
  expect_warning(
    res_t_man_empty <- pk.calc.half.life(
      conc = numeric(0), time = numeric(0), lloq = 0.5,
      hl_method = "tobit", manually.selected.points = TRUE, check = FALSE
    ),
    class = "pknca_warning_no_halflife_data_tobit"
  )
  expect_equal(res_t_man_empty$half.life, NA_real_)

  expect_warning(
    res_t_man_na <- pk.calc.half.life(
      conc = c(NA_real_, NA_real_), time = c(0, 1), lloq = 0.5,
      hl_method = "tobit", manually.selected.points = TRUE, check = FALSE
    ),
    class = "pknca_warning_no_halflife_data_tobit"
  )
  expect_equal(res_t_man_na$half.life, NA_real_)

  # Single point under check = FALSE (positive and negative)
  expect_warning(
    res_t_single_neg <- pk.calc.half.life(
      conc = -1, time = 1, lloq = 0.5,
      hl_method = "tobit", manually.selected.points = TRUE, check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_t_single_neg$half.life, NA_real_)
  expect_equal(
    attr(res_t_single_neg, "exclude"),
    "Too few above-LLOQ points for Tobit half-life (only 0 distinct times; at least 2 required)"
  )

  expect_warning(
    res_t_single_pos <- pk.calc.half.life(
      conc = 5, time = 1, lloq = 0.5,
      hl_method = "tobit", manually.selected.points = TRUE, check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_t_single_pos$half.life, NA_real_)
  expect_equal(
    attr(res_t_single_pos, "exclude"),
    "Too few above-LLOQ points for Tobit half-life (only 1 distinct time; at least 2 required)"
  )
})

test_that("an invalid manually.selected.points is reported before the point-count bounds", {
  # The bounds check is skipped only for a valid manual selection, so with an
  # invalid manually.selected.points the bounds error comes first.
  expect_error(
    pk.calc.half.life(
      conc = c(10, 5, 2.5, 1.25), time = 1:4,
      manually.selected.points = NA,
      min.hl.points = 5, max.hl.points = 4
    ),
    class = "pknca_error_max_hl_points_not_above_min"
  )
})

test_that("pknca_warning_halflife_2points fires only when a 2-point fit with lambda.z > 0 is selected", {
  # 2 rising points (lambda.z < 0) with explicit tmax = 0: no 2-point warning
  expect_no_warning(
    res_rising_tmax <- pk.calc.half.life(
      conc = c(1, 2), time = c(0, 1), tmax = 0,
      min.hl.points = 2, allow.tmax.in.half.life = TRUE
    )
  )
  expected_no_phase_tmax <- expected_empty_hl_ll(
    tlast = 1,
    exclude = "No valid terminal phase: no span with lambda.z > 0 within the adjusted r-squared tolerance of the best fit"
  )
  expect_equal(res_rising_tmax, expected_no_phase_tmax)

  # 2 rising post-tmax points (lambda.z < 0) with computed tmax: no 2-point warning
  expect_no_warning(
    res_rising <- pk.calc.half.life(
      conc = c(3, 1, 2), time = c(0, 1, 2),
      min.hl.points = 2, allow.tmax.in.half.life = FALSE
    )
  )
  expected_no_phase <- expected_empty_hl_ll(
    tmax = 0,
    tlast = 2,
    exclude = "No valid terminal phase: no span with lambda.z > 0 within the adjusted r-squared tolerance of the best fit"
  )
  expect_equal(res_rising, expected_no_phase)

  # 2 flat post-tmax points (lambda.z == 0): no warnings
  expect_no_warning(
    res_flat <- pk.calc.half.life(
      conc = c(3, 1, 1), time = c(0, 1, 2),
      min.hl.points = 2, allow.tmax.in.half.life = FALSE
    )
  )
  expect_equal(res_flat, expected_no_phase)

  # 2 post-tmax points at tied times (lambda.z is NA): no warnings
  expect_no_warning(
    res_tied <- pk.calc.half.life(
      conc = c(3, 2, 1), time = c(0, 1, 1),
      min.hl.points = 2, allow.tmax.in.half.life = FALSE, check = FALSE
    )
  )
  expected_no_phase_tied <- expected_no_phase
  expected_no_phase_tied$tlast <- 1
  expect_equal(res_tied, expected_no_phase_tied)

  # 2 decaying points (lambda.z > 0): warns only pknca_warning_halflife_2points
  out_valid_2 <- collect_warnings(
    pk.calc.half.life(
      conc = c(1, 0.5), time = c(0, 1),
      min.hl.points = 2, allow.tmax.in.half.life = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_valid_2),
    "pknca_warning_halflife_2points"
  )
  res_valid_2 <- out_valid_2$value
  expect_equal(
    res_valid_2,
    data.frame(
      lambda.z = log(2),
      r.squared = 1,
      adj.r.squared = NA_real_,
      lambda.z.corrxy = -1,
      lambda.z.time.first = 0,
      lambda.z.time.last = 1,
      lambda.z.n.points = 2L,
      clast.pred = 0.5,
      half.life = 1,
      span.ratio = 1,
      tmax = 0,
      tlast = 1
    ),
    tolerance = 1e-12
  )

  # 3+ post-tmax points with r.squared.factor selecting a 2-point fit (lambda.z > 0):
  # warns only pknca_warning_halflife_2points with exact result
  out_r2_2pt <- collect_warnings(
    pk.calc.half.life(
      conc = c(10, 8, 2, 1), time = c(0, 1, 2, 3),
      min.hl.points = 2, r.squared.factor = 0.0001
    )
  )
  expect_identical(
    tss_test_warning_classes(out_r2_2pt),
    "pknca_warning_halflife_2points"
  )
  res_r2_2pt <- out_r2_2pt$value
  expect_equal(
    res_r2_2pt,
    data.frame(
      lambda.z = log(2),
      r.squared = 1,
      adj.r.squared = NA_real_,
      lambda.z.corrxy = -1,
      lambda.z.time.first = 2,
      lambda.z.time.last = 3,
      lambda.z.n.points = 2L,
      clast.pred = 1,
      half.life = 1,
      span.ratio = 1,
      tmax = 0,
      tlast = 3
    ),
    tolerance = 1e-12
  )

  # 3+ post-tmax points with r.squared.factor where the 2-point fit has lambda.z < 0:
  # anchors r.squared = 1, no valid terminal phase, no warnings
  expect_no_warning(
    res_r2_neg <- pk.calc.half.life(
      conc = c(10, 5, 1, 2), time = c(0, 1, 2, 3),
      min.hl.points = 2, r.squared.factor = 0.0001
    )
  )
  expect_equal(res_r2_neg$half.life, NA_real_)
  expect_equal(
    attr(res_r2_neg, "exclude"),
    "No valid terminal phase: no span with lambda.z > 0 within the r-squared tolerance of the best fit"
  )

  # 3+ post-tmax points on exact exponential with min.hl.points = 2 and r.squared.factor:
  # tie-breaker picks 3-point fit, so no warnings
  expect_no_warning(
    res_r2_3pt <- pk.calc.half.life(
      conc = c(8, 4, 2, 1), time = c(0, 1, 2, 3),
      min.hl.points = 2, r.squared.factor = 0.0001
    )
  )
  expect_equal(res_r2_3pt$lambda.z.n.points, 3L)
  expect_equal(res_r2_3pt$half.life, 1, tolerance = 1e-12)

  # Degenerate inputs (empty, NA, single point, and 2 rising points whose tmax
  # leaves 1 point) with min.hl.points = 2: warn too-few-points, never
  # pknca_warning_halflife_2points
  expect_warning(
    expect_no_warning(
      res_empty <- pk.calc.half.life(
        conc = numeric(0), time = numeric(0),
        min.hl.points = 2, check = FALSE
      ),
      class = "pknca_warning_halflife_2points"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_empty$half.life, NA_real_)

  expect_warning(
    expect_no_warning(
      res_na <- pk.calc.half.life(
        conc = c(NA_real_, NA_real_), time = c(0, 1),
        min.hl.points = 2, check = FALSE
      ),
      class = "pknca_warning_halflife_2points"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_na$half.life, NA_real_)

  expect_warning(
    expect_no_warning(
      res_single <- pk.calc.half.life(
        conc = 1, time = 0,
        min.hl.points = 2, allow.tmax.in.half.life = TRUE
      ),
      class = "pknca_warning_halflife_2points"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_single$half.life, NA_real_)

  expect_warning(
    expect_no_warning(
      res_rising_no_tmax <- pk.calc.half.life(
        conc = c(1, 2), time = c(0, 1),
        min.hl.points = 2, allow.tmax.in.half.life = TRUE
      ),
      class = "pknca_warning_halflife_2points"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_rising_no_tmax$half.life, NA_real_)
})

test_that("manual 2-point log-linear warns pknca_warning_adjr2_2points once; Tobit gives no warning", {
  # pknca_warning_halflife_2points is about automatic point selection and stays
  # silent for manual points, while a reported 2-point log-linear fit still
  # emits pknca_warning_adjr2_2points once because adj.r.squared is NA.
  out_manual <- collect_warnings(
    pk.calc.half.life(
      conc = c(10, 5), time = c(1, 2), manually.selected.points = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_manual),
    "pknca_warning_adjr2_2points"
  )
  res_manual <- out_manual$value
  expect_equal(res_manual$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_manual$r.squared, 1, tolerance = 1e-12)
  expect_equal(res_manual$lambda.z.n.points, 2L)
  expect_identical(res_manual$adj.r.squared, NA_real_)
  expect_equal(res_manual$half.life, 1, tolerance = 1e-12)

  out_manual_54 <- collect_warnings(
    pk.calc.half.life(c(5, 4), c(3, 4), manually.selected.points = TRUE)
  )
  expect_identical(
    tss_test_warning_classes(out_manual_54),
    "pknca_warning_adjr2_2points"
  )
  res_54 <- out_manual_54$value
  expect_equal(res_54$lambda.z, log(5 / 4), tolerance = 1e-12)
  expect_equal(res_54$lambda.z.n.points, 2L)
  expect_identical(res_54$adj.r.squared, NA_real_)
  expect_equal(res_54$half.life, log(2) / log(5 / 4), tolerance = 1e-12)

  # 3 input points with 1 BLQ dropped leaves a 2-point manual fit: warns once
  out_manual_blq <- collect_warnings(
    pk.calc.half.life(
      conc = c(5, 4, 0), time = c(3, 4, 5), manually.selected.points = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_manual_blq),
    "pknca_warning_adjr2_2points"
  )
  expect_equal(out_manual_blq$value$lambda.z.n.points, 2L)
  expect_identical(out_manual_blq$value$adj.r.squared, NA_real_)

  expect_no_warning(
    res_tobit <- pk.calc.half.life(
      conc = c(30, 15), time = c(8, 9), lloq = 1,
      hl_method = "tobit", manually.selected.points = TRUE
    )
  )
  expect_equal(res_tobit$lambda.z, log(2), tolerance = 1e-6)
  expect_equal(res_tobit$lambda.z.n.points, 2L)
  expect_identical(res_tobit$adj.tobit.residual, NA_real_)
})

test_that("two manual points at one time with one concentration report no variability", {
  expect_no_warning(
    res <- pk.calc.half.life(conc = c(30, 30), time = c(8, 8), manually.selected.points = TRUE, check = FALSE)
  )
  expect_equal(res$half.life, NA_real_)
  expect_equal(attr(res, "exclude"), "No point variability in concentrations for half-life calculation")
})

test_that("hl_too_few_points_exclusion() requires min.hl.points for automatic selection", {
  expect_error(hl_too_few_points_exclusion(n = 1, manual = FALSE), regexp = "min.hl.points")
  expect_warning(
    msg <- hl_too_few_points_exclusion(n = 1, manual = FALSE, min.hl.points = 3),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(msg, "Too few points for half-life calculation (min.hl.points=3 with only 1 points)")
})

test_that("pk.calc.half.life validates lloq when hl_method='tobit'", {
  conc <- c(8, 4, 2, 1)
  time <- c(0, 1, 2, 3)

  # NULL lloq
  expect_error(
    pk.calc.half.life(conc = conc, time = time, lloq = NULL, hl_method = "tobit"),
    class = "pknca_error_lloq_required_tobit"
  )

  # Non-numeric lloq (character, logical, factor, list, empty character)
  for (bad_type in list("0.1", c("0.1", NA, "0.1", "0.1"), TRUE, factor("a"), list(0.1), character(0))) {
    expect_error(
      pk.calc.half.life(conc = conc, time = time, lloq = bad_type, hl_method = "tobit"),
      class = "pknca_error_lloq_not_numeric"
    )
  }

  # Wrong length (not 1 and not length(conc))
  for (bad_len in list(c(0.1, 0.2), c(0.1, 0.2, 0.3), rep(0.1, 5), numeric(0))) {
    expect_error(
      pk.calc.half.life(conc = conc, time = time, lloq = bad_len, hl_method = "tobit"),
      class = "pknca_error_lloq_length"
    )
  }
  expect_error(
    pk.calc.half.life(conc = numeric(0), time = numeric(0), lloq = c(0.1, 0.2), hl_method = "tobit", check = FALSE),
    class = "pknca_error_lloq_length"
  )

  # Non-positive, infinite, or NaN values (scalar and vector)
  for (bad_val in list(0, -0.5, Inf, -Inf, NaN, c(0.1, 0, 0.1, 0.1), c(0.1, -1, 0.1, 0.1), c(0.1, Inf, 0.1, 0.1), c(0.1, NaN, 0.1, 0.1))) {
    expect_error(
      pk.calc.half.life(conc = conc, time = time, lloq = bad_val, hl_method = "tobit"),
      class = "pknca_error_lloq_not_positive"
    )
  }

  # lloq is ignored for log-linear half-life
  expect_no_error(
    res_ll <- pk.calc.half.life(
      conc = conc, time = time, lloq = -1,
      hl_method = "log-linear", allow.tmax.in.half.life = TRUE
    )
  )
  expect_equal(res_ll$lambda.z, log(2), tolerance = 1e-12)
})

test_that("pk.calc.half.life hl_method='tobit' handles NA lloq for measured and BLQ points", {
  conc <- c(8, 4, 2, 1)
  time <- c(0, 1, 2, 3)

  # Measured (> 0) concentrations with partial NA lloq: treated as above LLOQ, no warning
  expect_no_warning(
    res_partial <- pk.calc.half.life(
      conc = conc, time = time, lloq = c(0.1, NA, 0.1, NA),
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
    )
  )
  expect_equal(res_partial$lambda.z, log(2), tolerance = 1e-6)
  expect_equal(res_partial$half.life, 1, tolerance = 1e-6)
  expect_equal(res_partial$lambda.z.n.points, 4L)
  expect_equal(res_partial$lambda.z.n.points.blq, 0L)

  # All-NA lloq (scalar logical NA, scalar NA_real_, and vector NA) with measured concentrations
  for (na_lloq in list(NA, NA_real_, rep(NA, 4))) {
    expect_no_warning(
      res_all_na <- pk.calc.half.life(
        conc = conc, time = time, lloq = na_lloq,
        hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
      )
    )
    expect_equal(res_all_na$lambda.z, log(2), tolerance = 1e-6)
    expect_equal(res_all_na$lambda.z.n.points, 4L)
    expect_equal(res_all_na$lambda.z.n.points.blq, 0L)
  }

  # One terminal BLQ (0) with NA lloq: dropped with one classed warning stating count
  expect_warning(
    res_drop_one <- pk.calc.half.life(
      conc = c(8, 4, 2, 1, 0), time = c(0, 1, 2, 3, 4),
      lloq = c(0.1, 0.1, 0.1, 0.1, NA),
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
    ),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation without an LLOQ out of the Tobit half-life fit"
  )
  expect_equal(res_drop_one$lambda.z, log(2), tolerance = 1e-6)
  expect_equal(res_drop_one$half.life, 1, tolerance = 1e-6)
  expect_equal(res_drop_one$lambda.z.n.points, 4L)
  expect_equal(res_drop_one$lambda.z.n.points.blq, 0L)

  # Two terminal BLQ (0 and negative) with NA lloq: one warning per call naming 2 observations
  seen <- new.env(parent = emptyenv())
  seen$warnings <- character()
  res_drop_two <- withCallingHandlers(
    pk.calc.half.life(
      conc = c(8, 4, 2, 1, 0, -0.1), time = c(0, 1, 2, 3, 4, 5),
      lloq = c(0.1, 0.1, 0.1, 0.1, NA, NA),
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3,
      check = FALSE
    ),
    pknca_warning_tobit_lloq_na = function(w) {
      seen$warnings <- c(seen$warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  expect_equal(
    seen$warnings,
    "Leaving 2 BLQ observations without an LLOQ out of the Tobit half-life fit"
  )
  expect_equal(res_drop_two$lambda.z, log(2), tolerance = 1e-6)
  expect_equal(res_drop_two$lambda.z.n.points, 4L)
  expect_equal(res_drop_two$lambda.z.n.points.blq, 0L)

  # Mix of valid BLQ (with positive lloq) and BLQ with NA lloq: keeps the valid BLQ
  # and matches the fit with the NA-lloq BLQ omitted
  conc_mix <- c(10.2, 4.9, 2.6, 1.23, 0, 0)
  time_mix <- c(0, 1, 2, 3, 4, 5)
  expect_warning(
    res_mix <- pk.calc.half.life(
      conc = conc_mix, time = time_mix,
      lloq = c(1, 1, 1, 1, 1, NA),
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
    ),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  res_mix_ref <- pk.calc.half.life(
    conc = conc_mix[1:5], time = time_mix[1:5],
    lloq = rep(1, 5),
    hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
  )
  expect_equal(res_mix, res_mix_ref)
  expect_equal(res_mix$lambda.z.n.points.blq, 1L)

  # Orthogonal residuals c(0, d, -2d, d) around log(16) - log(2)*t on t = 1:4
  # give an exact analytical MLE of lambda.z = log(2) (half.life = 1) with a
  # finite nonzero residual SD so optim() converges cleanly at any time offset.
  conc_post <- exp(log(16) - log(2) * (1:4) + c(0, 0.05, -0.1, 0.05))

  # Predose / pre-Tmax BLQ with NA lloq does not enter the fit and does not warn
  expect_no_warning(
    res_predose <- pk.calc.half.life(
      conc = c(0, conc_post), time = c(0, 1, 2, 3, 4),
      time.dose = 0,
      lloq = c(NA, 0.1, 0.1, 0.1, 0.1),
      hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3
    )
  )
  expect_equal(res_predose$lambda.z, log(2), tolerance = 1e-8)
  expect_equal(res_predose$lambda.z.n.points, 4L)

  # Manual selection with NA lloq: measured kept, BLQ dropped with warning
  expect_warning(
    res_manual <- pk.calc.half.life(
      conc = c(conc_post, 0), time = c(1, 2, 3, 4, 5),
      lloq = c(0.1, NA, 0.1, NA, NA),
      hl_method = "tobit", manually.selected.points = TRUE
    ),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  expect_equal(res_manual$lambda.z, log(2), tolerance = 1e-8)
  expect_equal(res_manual$lambda.z.n.points, 4L)
  expect_equal(res_manual$lambda.z.n.points.blq, 0L)

  # Manual selection where all observations are BLQ with NA lloq
  expect_warning(
    expect_warning(
      res_manual_empty <- pk.calc.half.life(
        conc = c(0, 0), time = c(1, 2), lloq = NA,
        hl_method = "tobit", manually.selected.points = TRUE
      ),
      class = "pknca_warning_no_halflife_data_tobit"
    ),
    class = "pknca_warning_tobit_lloq_na"
  )
  expect_equal(res_manual_empty$lambda.z, NA_real_)
})

test_that("pk.calc.half.life hl_method='tobit' handles degenerate inputs with lloq", {
  # Empty input with scalar lloq or empty numeric lloq
  for (lloq_empty in list(0.1, numeric(0))) {
    expect_warning(
      res_empty <- pk.calc.half.life(
        conc = numeric(0), time = numeric(0), lloq = lloq_empty,
        hl_method = "tobit", check = FALSE
      ),
      class = "pknca_warning_halflife_too_few_points_tobit"
    )
    expect_equal(res_empty$lambda.z, NA_real_)
  }

  # All-NA concentrations with partial NA lloq
  expect_warning(
    res_na <- pk.calc.half.life(
      conc = c(NA_real_, NA_real_), time = c(0, 1), lloq = c(0.1, NA),
      hl_method = "tobit", check = FALSE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_na$lambda.z, NA_real_)

  # Single point with NA lloq
  expect_warning(
    res_one <- pk.calc.half.life(
      conc = 5, time = 1, lloq = NA,
      hl_method = "tobit", allow.tmax.in.half.life = TRUE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_one$lambda.z, NA_real_)

  # All-zero concentrations with NA lloq (automatic selection)
  expect_warning(
    res_zero <- pk.calc.half.life(
      conc = c(0, 0, 0), time = c(0, 1, 2), lloq = NA,
      hl_method = "tobit"
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_zero$lambda.z, NA_real_)
})

test_that("pk.nca() runs Tobit half-life with a PKNCAconc lloq column holding partial NAs", {
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  # Orthogonal residuals around log(16) - log(2)*t on t = 1:4 give exact MLE
  # lambda.z = log(2), half.life = 1, with nonzero residual SD.
  conc_post <- exp(log(16) - log(2) * (1:4) + c(0, 0.05, -0.1, 0.05))

  # Partial NA on measured rows and predose BLQ row: no warning, exact lambda.z
  d_conc_meas <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 3, 4),
    conc = c(0, conc_post),
    my_lloq = c(NA, 0.1, NA, 0.1, NA)
  )
  o_data_meas <- PKNCAdata(
    PKNCAconc(d_conc_meas, conc ~ time | subject, lloq = "my_lloq"),
    o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3)
  )
  expect_no_warning(
    res_meas <- as.data.frame(suppressMessages(pk.nca(o_data_meas)))
  )
  expect_equal(res_meas$PPORRES[res_meas$PPTESTCD == "lambda.z"], log(2), tolerance = 1e-8)
  expect_equal(res_meas$PPORRES[res_meas$PPTESTCD == "half.life"], 1, tolerance = 1e-8)
  expect_equal(res_meas$PPORRES[res_meas$PPTESTCD == "lambda.z.n.points"], 4)
  expect_equal(res_meas$PPORRES[res_meas$PPTESTCD == "lambda.z.n.points.blq"], 0)

  # Partial NA on a terminal BLQ row: warns pknca_warning_tobit_lloq_na and fits remaining points
  d_conc_blq <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 3, 4, 5),
    conc = c(0, conc_post, 0),
    my_lloq = c(0.1, 0.1, NA, 0.1, 0.1, NA)
  )
  o_data_blq <- PKNCAdata(
    PKNCAconc(d_conc_blq, conc ~ time | subject, lloq = "my_lloq"),
    o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3)
  )
  expect_warning(
    res_blq <- as.data.frame(suppressMessages(pk.nca(o_data_blq))),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  expect_equal(res_blq$PPORRES[res_blq$PPTESTCD == "lambda.z"], log(2), tolerance = 1e-8)
  expect_equal(res_blq$PPORRES[res_blq$PPTESTCD == "half.life"], 1, tolerance = 1e-8)
  expect_equal(res_blq$PPORRES[res_blq$PPTESTCD == "lambda.z.n.points"], 4)
  expect_equal(res_blq$PPORRES[res_blq$PPTESTCD == "lambda.z.n.points.blq"], 0)

  # Imputation (start_conc0) with varying LLOQ adds conc=0, lloq=NA at time=0;
  # Tobit half-life succeeds without a spurious warning
  d_conc_imp <- data.frame(
    subject = 1L,
    time = c(1, 2, 3, 4),
    conc = conc_post,
    my_lloq = c(0.5, 0.5, 0.1, 0.1)
  )
  o_data_imp <- PKNCAdata(
    PKNCAconc(d_conc_imp, conc ~ time | subject, lloq = "my_lloq"),
    o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    impute = "start_conc0",
    options = list(hl_method = "tobit", allow.tmax.in.half.life = TRUE, min.hl.points = 3)
  )
  expect_no_warning(
    res_imp <- as.data.frame(suppressMessages(pk.nca(o_data_imp)))
  )
  expect_equal(res_imp$PPORRES[res_imp$PPTESTCD == "lambda.z"], log(2), tolerance = 1e-8)
})

test_that("pk.calc.half.life() accepts units inputs in log-linear and Tobit methods", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Log-linear: exact exponential decay with half-life = 1 hr, tmax = 1 hr, tlast = 4 hr
  time_ll <- c(0, 1, 2, 3, 4)
  conc_ll <- c(0, 10, 5, 2.5, 1.25)
  time_ll_u <- units::set_units(time_ll, "hr")
  conc_ll_u <- units::set_units(conc_ll, "ng/mL")

  plain_ll <- pk.calc.half.life(conc = conc_ll, time = time_ll)
  expect_equal(plain_ll$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(plain_ll$half.life, 1, tolerance = 1e-12)
  expect_equal(plain_ll$clast.pred, 1.25, tolerance = 1e-12)
  expect_equal(plain_ll$tmax, 1)
  expect_equal(plain_ll$tlast, 4)

  res_ll_time_u <- pk.calc.half.life(conc = conc_ll, time = time_ll_u)
  res_ll_conc_u <- pk.calc.half.life(conc = conc_ll_u, time = time_ll)
  res_ll_both_u <- pk.calc.half.life(conc = conc_ll_u, time = time_ll_u)
  res_ll_nocheck_u <- pk.calc.half.life(conc = conc_ll_u, time = time_ll_u, check = FALSE)

  for (res in list(res_ll_time_u, res_ll_conc_u, res_ll_both_u, res_ll_nocheck_u)) {
    expect_equal(res, plain_ll)
    expect_false(any(vapply(res, inherits, logical(1), "units")))
  }

  # Manual selection with units in log-linear mode
  plain_ll_man <- pk.calc.half.life(
    conc = conc_ll[3:5], time = time_ll[3:5], manually.selected.points = TRUE
  )
  res_ll_man_u <- pk.calc.half.life(
    conc = conc_ll_u[3:5], time = time_ll_u[3:5], manually.selected.points = TRUE
  )
  expect_equal(res_ll_man_u, plain_ll_man)
  expect_equal(res_ll_man_u$half.life, 1, tolerance = 1e-12)
  expect_false(any(vapply(res_ll_man_u, inherits, logical(1), "units")))

  # Tobit: profile with terminal BLQ at t = 5
  time_t <- c(0, 1, 2, 3, 4, 5)
  conc_t <- c(0, exp(log(16) - log(2) * (1:4) + c(0, 0.05, -0.1, 0.05)), 0)
  time_t_u <- units::set_units(time_t, "hr")
  conc_t_u <- units::set_units(conc_t, "ng/mL")
  lloq_t_u <- units::set_units(0.5, "ng/mL")

  plain_t <- pk.calc.half.life(
    conc = conc_t, time = time_t, lloq = 0.5,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE
  )
  expect_equal(plain_t$lambda.z.n.points.blq, 1)

  res_t_time_u <- pk.calc.half.life(
    conc = conc_t, time = time_t_u, lloq = 0.5,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE
  )
  res_t_conc_u <- pk.calc.half.life(
    conc = conc_t_u, time = time_t, lloq = 0.5,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE
  )
  res_t_all_u <- pk.calc.half.life(
    conc = conc_t_u, time = time_t_u, lloq = lloq_t_u,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE
  )

  for (res in list(res_t_time_u, res_t_conc_u, res_t_all_u)) {
    expect_equal(res, plain_t)
    expect_false(any(vapply(res, inherits, logical(1), "units")))
  }

  # Manual selection with units in Tobit mode
  plain_t_man <- pk.calc.half.life(
    conc = conc_t[-1], time = time_t[-1], lloq = 0.5,
    hl_method = "tobit", manually.selected.points = TRUE
  )
  res_t_man_u <- pk.calc.half.life(
    conc = conc_t_u[-1], time = time_t_u[-1], lloq = lloq_t_u,
    hl_method = "tobit", manually.selected.points = TRUE
  )
  expect_equal(res_t_man_u, plain_t_man)
  expect_false(any(vapply(res_t_man_u, inherits, logical(1), "units")))
})

test_that("pk.calc.half.life() converts tmax and tlast to time's unit", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  time_ll <- c(0, 1, 2, 3, 4)
  conc_ll <- c(0, 10, 5, 2.5, 1.25)
  time_ll_hr <- units::set_units(time_ll, "hr")
  conc_ll_u <- units::set_units(conc_ll, "ng/mL")

  # Log-linear: tmax = 60 min (1 hr) and tlast = 240 min (4 hr) match plain tmax = 1, tlast = 4
  plain_ll <- pk.calc.half.life(conc = conc_ll, time = time_ll, tmax = 1, tlast = 4)
  res_ll_min <- pk.calc.half.life(
    conc = conc_ll_u,
    time = time_ll_hr,
    tmax = units::set_units(60, "min"),
    tlast = units::set_units(240, "min")
  )
  expect_equal(res_ll_min, plain_ll)
  expect_equal(res_ll_min$lambda.z, log(2), tolerance = 1e-12)
  expect_equal(res_ll_min$clast.pred, 1.25, tolerance = 1e-12)
  expect_equal(res_ll_min$lambda.z.time.first, 2)
  expect_equal(res_ll_min$lambda.z.time.last, 4)
  expect_false(any(vapply(res_ll_min, inherits, logical(1), "units")))

  # tmax = 120 min (2 hr) with allow.tmax.in.half.life = TRUE excludes t = 1 hr
  plain_ll_t2 <- pk.calc.half.life(
    conc = conc_ll, time = time_ll, tmax = 2, tlast = 4,
    allow.tmax.in.half.life = TRUE
  )
  res_ll_t2 <- pk.calc.half.life(
    conc = conc_ll_u,
    time = time_ll_hr,
    tmax = units::set_units(120, "min"),
    tlast = units::set_units(240, "min"),
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_ll_t2, plain_ll_t2)
  expect_equal(res_ll_t2$lambda.z.time.first, 2)
  expect_equal(res_ll_t2$lambda.z.n.points, 3)

  # Tobit: tmax = 60 min (1 hr) and tlast = 240 min (4 hr) match plain tmax = 1, tlast = 4
  time_t <- c(0, 1, 2, 3, 4, 5)
  conc_t <- c(0, exp(log(16) - log(2) * (1:4) + c(0, 0.05, -0.1, 0.05)), 0)
  plain_t <- pk.calc.half.life(
    conc = conc_t, time = time_t, tmax = 1, tlast = 4, lloq = 0.5,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE
  )
  res_t_min <- pk.calc.half.life(
    conc = units::set_units(conc_t, "ng/mL"),
    time = units::set_units(time_t, "hr"),
    tmax = units::set_units(60, "min"),
    tlast = units::set_units(240, "min"),
    lloq = units::set_units(0.5, "ng/mL"),
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_t_min, plain_t)
  expect_equal(res_t_min$lambda.z.n.points.blq, 1)
  expect_false(any(vapply(res_t_min, inherits, logical(1), "units")))

  # A units tmax with a plain-number time is refused; a plain-number tmax with
  # a units time is taken in time's unit
  expect_error(
    pk.calc.half.life(
      conc = conc_ll,
      time = time_ll,
      tmax = units::set_units(1, "hr"),
      tlast = units::set_units(4, "hr")
    ),
    class = "pknca_error_units_without_reference"
  )
  expect_equal(
    pk.calc.half.life(
      conc = conc_ll,
      time = time_ll_hr,
      tmax = 1,
      tlast = 4
    ),
    plain_ll
  )

  # Incompatible units between tmax/tlast and time fail loudly
  expect_error(
    pk.calc.half.life(
      conc = conc_ll,
      time = time_ll_hr,
      tmax = units::set_units(1, "kg")
    ),
    class = "pknca_error_units_incompatible"
  )
  expect_error(
    pk.calc.half.life(
      conc = conc_ll,
      time = time_ll_hr,
      tlast = units::set_units(4, "kg")
    ),
    class = "pknca_error_units_incompatible"
  )
})

test_that("pk.calc.half.life() Tobit converts lloq to conc's unit", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # conc at t = 5 is 0.8 ng/mL, which is below lloq = 1 ng/mL (= 0.001 mg/L),
  # whereas without unit conversion 0.8 > 0.001 would be treated as above LLOQ.
  time_t <- c(0, 1, 2, 3, 4, 5)
  conc_t <- c(0, 16, 8.4, 3.6, 2.1, 0.8)
  conc_ng_ml <- units::set_units(conc_t, "ng/mL")
  time_hr <- units::set_units(time_t, "hr")

  plain_1 <- pk.calc.half.life(
    conc = conc_t, time = time_t, lloq = 1,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE
  )
  expect_equal(plain_1$lambda.z.n.points.blq, 1)

  # Scalar lloq in mg/L (0.001 mg/L == 1 ng/mL)
  res_scalar_mgl <- pk.calc.half.life(
    conc = conc_ng_ml,
    time = time_hr,
    lloq = units::set_units(0.001, "mg/L"),
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_scalar_mgl, plain_1)
  expect_equal(res_scalar_mgl$lambda.z.n.points.blq, 1)
  expect_false(any(vapply(res_scalar_mgl, inherits, logical(1), "units")))

  # Vector lloq and partial-NA vector lloq in mg/L
  res_vec_mgl <- pk.calc.half.life(
    conc = conc_ng_ml,
    time = time_hr,
    lloq = units::set_units(rep(0.001, length(conc_t)), "mg/L"),
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_vec_mgl, plain_1)

  res_partial_na_mgl <- pk.calc.half.life(
    conc = conc_ng_ml,
    time = time_hr,
    lloq = units::set_units(c(NA, 0.001, NA, 0.001, 0.001, 0.001), "mg/L"),
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_partial_na_mgl, plain_1)

  # Incompatible units between lloq and conc fail loudly
  expect_error(
    pk.calc.half.life(
      conc = conc_ng_ml,
      time = time_hr,
      lloq = units::set_units(1, "hr"),
      hl_method = "tobit"
    ),
    class = "pknca_error_units_incompatible"
  )
})

test_that("pk.calc.half.life() handles degenerate units inputs", {
  skip_if_not_installed("units", minimum_version = "1.1-0")

  # Empty inputs (log-linear and Tobit)
  expect_warning(
    expect_warning(
      expect_warning(
        res_empty_ll <- pk.calc.half.life(
          conc = units::set_units(numeric(0), "ng/mL"),
          time = units::set_units(numeric(0), "hr")
        ),
        class = "pknca_warning_no_concentration"
      ),
      class = "pknca_warning_no_time"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_empty_ll$lambda.z, NA_real_)
  expect_false(any(vapply(res_empty_ll, inherits, logical(1), "units")))

  expect_warning(
    expect_warning(
      expect_warning(
        res_empty_t <- pk.calc.half.life(
          conc = units::set_units(numeric(0), "ng/mL"),
          time = units::set_units(numeric(0), "hr"),
          lloq = units::set_units(0.001, "mg/L"),
          hl_method = "tobit"
        ),
        class = "pknca_warning_no_concentration"
      ),
      class = "pknca_warning_no_time"
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_empty_t$lambda.z, NA_real_)
  expect_false(any(vapply(res_empty_t, inherits, logical(1), "units")))

  # All-NA concentrations (log-linear and Tobit)
  expect_warning(
    expect_warning(
      res_na_ll <- pk.calc.half.life(
        conc = units::set_units(c(NA_real_, NA_real_), "ng/mL"),
        time = units::set_units(c(0, 1), "hr")
      ),
      class = "pknca_warning_all_concentration_missing"
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_na_ll$lambda.z, NA_real_)
  expect_false(any(vapply(res_na_ll, inherits, logical(1), "units")))

  expect_warning(
    expect_warning(
      res_na_t <- pk.calc.half.life(
        conc = units::set_units(c(NA_real_, NA_real_), "ng/mL"),
        time = units::set_units(c(0, 1), "hr"),
        lloq = units::set_units(0.001, "mg/L"),
        hl_method = "tobit"
      ),
      class = "pknca_warning_all_concentration_missing"
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_na_t$lambda.z, NA_real_)
  expect_false(any(vapply(res_na_t, inherits, logical(1), "units")))

  # Single point (log-linear and Tobit)
  expect_warning(
    res_one_ll <- pk.calc.half.life(
      conc = units::set_units(5, "ng/mL"),
      time = units::set_units(1, "hr"),
      allow.tmax.in.half.life = TRUE
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_one_ll$lambda.z, NA_real_)
  expect_equal(res_one_ll$tmax, 1)
  expect_equal(res_one_ll$tlast, 1)
  expect_false(any(vapply(res_one_ll, inherits, logical(1), "units")))

  expect_warning(
    res_one_t <- pk.calc.half.life(
      conc = units::set_units(5, "ng/mL"),
      time = units::set_units(1, "hr"),
      lloq = units::set_units(0.001, "mg/L"),
      hl_method = "tobit",
      allow.tmax.in.half.life = TRUE
    ),
    class = "pknca_warning_halflife_too_few_points_tobit"
  )
  expect_equal(res_one_t$lambda.z, NA_real_)
  expect_equal(res_one_t$tmax, 1)
  expect_equal(res_one_t$tlast, 1)
  expect_false(any(vapply(res_one_t, inherits, logical(1), "units")))

  # NA tmax carrying units leaves no post-Tmax points
  expect_warning(
    res_na_tmax <- pk.calc.half.life(
      conc = units::set_units(c(0, 10, 5, 2.5, 1.25), "ng/mL"),
      time = units::set_units(c(0, 1, 2, 3, 4), "hr"),
      tmax = units::set_units(NA_real_, "min")
    ),
    class = "pknca_warning_halflife_too_few_points"
  )
  expect_equal(res_na_tmax$lambda.z, NA_real_)
  expect_false(any(vapply(res_na_tmax, inherits, logical(1), "units")))

  # Invalid length tmax / tlast with units still raise their classed errors
  expect_error(
    pk.calc.half.life(
      conc = units::set_units(c(0, 10, 5, 2.5, 1.25), "ng/mL"),
      time = units::set_units(c(0, 1, 2, 3, 4), "hr"),
      tmax = units::set_units(c(60, 120), "min")
    ),
    class = "pknca_error_tmax_invalid"
  )
  expect_error(
    pk.calc.half.life(
      conc = units::set_units(c(0, 10, 5, 2.5, 1.25), "ng/mL"),
      time = units::set_units(c(0, 1, 2, 3, 4), "hr"),
      tlast = units::set_units(numeric(0), "min")
    ),
    class = "pknca_error_tlast_invalid"
  )
})

test_that("pk.calc.half.life() converts dose times and min.hl.start.time to time's unit", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  time_plain <- 0:8
  conc_plain <- c(0, 20, 10, 5, 2.5, 1.25, 0.625, 0.3125, 0.15625)
  time_hr <- units::set_units(time_plain, "hr")
  conc_u <- units::set_units(conc_plain, "ng/mL")

  # A 3-hour infusion given as 180 min: no point at or before 3 hr
  plain_dose <- pk.calc.half.life(conc_plain, time_plain, time.dose = 0, duration.dose = 3)
  res_dose <- pk.calc.half.life(
    conc_u, time_hr,
    time.dose = units::set_units(0, "min"),
    duration.dose = units::set_units(180, "min")
  )
  expect_equal(res_dose, plain_dose)
  expect_equal(res_dose$lambda.z.time.first, 4)
  expect_equal(res_dose$lambda.z, log(2), tolerance = 1e-12)

  # A vector of dose times in minutes: the latest end (2 hr + 60 min) bounds the fit
  plain_doses <- pk.calc.half.life(conc_plain, time_plain, time.dose = c(0, 2), duration.dose = c(0, 1))
  res_doses <- pk.calc.half.life(
    conc_u, time_hr,
    time.dose = units::set_units(c(0, 120), "min"),
    duration.dose = units::set_units(c(0, 60), "min")
  )
  expect_equal(res_doses, plain_doses)
  expect_equal(res_doses$lambda.z.time.first, 4)

  # min.hl.start.time of 300 min is 5 hr
  plain_start <- pk.calc.half.life(conc_plain, time_plain, min.hl.start.time = 5)
  res_start <- pk.calc.half.life(conc_u, time_hr, min.hl.start.time = units::set_units(300, "min"))
  expect_equal(res_start, plain_start)
  expect_equal(res_start$lambda.z.time.first, 5)
})

test_that("pk.calc.half.life() refuses a units argument when its reference has no units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  conc <- c(0, 10, 5, 2.5, 1.25)
  time <- 0:4
  expect_error(
    pk.calc.half.life(conc, time, tmax = units::set_units(60, "min")),
    class = "pknca_error_units_without_reference",
    regexp = "`tmax` has units (min), so `time` must have units, too",
    fixed = TRUE
  )
  expect_error(
    pk.calc.half.life(conc, time, time.dose = units::set_units(0, "hr")),
    class = "pknca_error_units_without_reference"
  )
  expect_error(
    pk.calc.half.life(conc, time, lloq = units::set_units(0.1, "ng/mL"), hl_method = "tobit"),
    class = "pknca_error_units_without_reference",
    regexp = "`lloq` has units (ng mL-1), so `conc` must have units, too",
    fixed = TRUE
  )
  # A plain number with a units reference is taken in the reference's unit
  expect_equal(
    pk.calc.half.life(units::set_units(conc, "ng/mL"), units::set_units(time, "hr"), tmax = 1),
    pk.calc.half.life(conc, time, tmax = 1)
  )
})

test_that("adj.tobit.residual uses sqrt((n - 1) / (n - 2)) for n = 3, n = 10, and NA for n = 2", {
  # n = 3: residuals (0.1, -0.2, 0.1) are orthogonal to 1 and time, so OLS/Tobit
  # MLE SD is sqrt(0.02) and adj.tobit.residual = sqrt(0.02) * sqrt(2 / 1) = 0.2.
  t3 <- c(1, 2, 3)
  y3 <- c(0, -1, -2) + c(0.1, -0.2, 0.1)
  d3 <- data.frame(
    log_conc = y3,
    time = t3,
    log_lloq = rep(log(1e-6), 3),
    mask_blq = rep(FALSE, 3)
  )
  fit3 <- PKNCA:::fit_half_life_tobit(d3, tlast = 3)
  expect_equal(fit3$tobit.residual, sqrt(0.02), tolerance = 1e-7)
  expect_equal(fit3$adj.tobit.residual, 0.2, tolerance = 1e-7)

  # n = 10: symmetric residuals orthogonal to 1 and time, so sigma_mle = sqrt(0.008)
  # and adj.tobit.residual = sqrt(0.008) * sqrt(9 / 8) = sqrt(0.009).
  t10 <- 0:9
  e10 <- c(0.1, -0.1, -0.1, 0.1, 0, 0, 0.1, -0.1, -0.1, 0.1)
  y10 <- -0.5 * t10 + e10
  d10 <- data.frame(
    log_conc = y10,
    time = t10,
    log_lloq = rep(log(1e-6), 10),
    mask_blq = rep(FALSE, 10)
  )
  fit10 <- PKNCA:::fit_half_life_tobit(d10, tlast = 9)
  expect_equal(fit10$tobit.residual, sqrt(0.008), tolerance = 1e-7)
  expect_equal(fit10$adj.tobit.residual, sqrt(0.009), tolerance = 1e-7)

  # n = 2 at or before tlast (with BLQ points after tlast so sigma > 0): adj.tobit.residual is NA
  d2_blq <- data.frame(
    log_conc = c(log(c(1, 0.5)), -Inf, -Inf),
    time = 0:3,
    log_lloq = rep(log(0.1), 4),
    mask_blq = c(FALSE, FALSE, TRUE, TRUE)
  )
  fit2_blq <- PKNCA:::fit_half_life_tobit(d2_blq, tlast = 1)
  expect_true(is.finite(fit2_blq$tobit.residual))
  expect_true(is.na(fit2_blq$adj.tobit.residual))
})

test_that("fit_half_life_tobit() and pk.calc.half.life() handle tlast = NA", {
  # 3 above-LLOQ points + 1 BLQ point: with tlast = 2, n = 3 (factor sqrt(2));
  # with tlast = NA, all 4 window points are counted (factor sqrt(3/2)).
  t_blq <- c(0, 1, 2, 3)
  c_blq <- c(10, 4.5, 2.6, 0)
  d_blq <- data.frame(
    log_conc = log(pmax(c_blq, 0)),
    time = t_blq,
    log_lloq = rep(log(1), 4),
    mask_blq = c_blq < 1
  )
  fit_tlast2 <- PKNCA:::fit_half_life_tobit(d_blq, tlast = 2)
  fit_tlast_na <- PKNCA:::fit_half_life_tobit(d_blq, tlast = NA_real_)
  expect_equal(fit_tlast_na$lambda.z, fit_tlast2$lambda.z, tolerance = 1e-12)
  expect_equal(fit_tlast_na$tobit.residual, fit_tlast2$tobit.residual, tolerance = 1e-12)
  expect_equal(
    fit_tlast_na$adj.tobit.residual,
    fit_tlast2$tobit.residual * sqrt(3 / 2),
    tolerance = 1e-12
  )
  expect_true(is.na(fit_tlast_na$clast.pred))

  # Through pk.calc.half.life() with explicit tlast = NA
  res_tlast_na <- pk.calc.half.life(
    conc = c_blq,
    time = t_blq,
    tlast = NA_real_,
    lloq = 1,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3
  )
  expect_equal(res_tlast_na$lambda.z, fit_tlast_na$lambda.z, tolerance = 1e-12)
  expect_equal(res_tlast_na$adj.tobit.residual, fit_tlast_na$adj.tobit.residual, tolerance = 1e-12)
  expect_true(is.na(res_tlast_na$clast.pred))
  expect_null(attr(res_tlast_na, "exclude"))
})

test_that("Tobit selection uses adj.tobit.residual rather than raw tobit.residual", {
  # On times 1..4 with log_conc = (-0.5 + 0.35, -1.0 + 0.1, -1.5 - 0.2, -2.0 + 0.1):
  # - 3-point window (times 2..4): raw sigma = sqrt(0.02) = 0.141421, adj = 0.200000
  # - 4-point window (times 1..4): raw sigma = sqrt(0.0241875) = 0.155523, adj = sqrt(0.03628125) = 0.190476
  # Raw residual favors the 3-point window, whereas adj.tobit.residual selects the 4-point window.
  t_diff <- c(1, 2, 3, 4)
  y_diff <- c(-0.5 + 0.35, -1.0 + 0.1, -1.5 - 0.2, -2.0 + 0.1)
  c_diff <- exp(y_diff)

  d4 <- data.frame(log_conc = y_diff, time = t_diff, log_lloq = rep(log(1e-6), 4), mask_blq = rep(FALSE, 4))
  d3 <- d4[-1, , drop = FALSE]
  fit4 <- PKNCA:::fit_half_life_tobit(d4, tlast = 4)
  fit3 <- PKNCA:::fit_half_life_tobit(d3, tlast = 4)

  expect_equal(fit3$tobit.residual, sqrt(0.02), tolerance = 1e-7)
  expect_equal(fit4$tobit.residual, sqrt(0.0241875), tolerance = 1e-7)
  expect_lt(fit3$tobit.residual, fit4$tobit.residual)
  expect_equal(fit3$adj.tobit.residual, 0.2, tolerance = 1e-7)
  expect_equal(fit4$adj.tobit.residual, sqrt(0.03628125), tolerance = 1e-7)
  expect_lt(fit4$adj.tobit.residual, fit3$adj.tobit.residual)

  res <- pk.calc.half.life(
    conc = c_diff,
    time = t_diff,
    lloq = 1e-6,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3,
    tobit_n_points_penalty = 0
  )
  expect_equal(res$lambda.z.n.points, 4L)
  expect_equal(res$lambda.z.time.first, 1)
  expect_equal(res$adj.tobit.residual, sqrt(0.03628125), tolerance = 1e-7)
})

test_that("positive tobit_n_points_penalty favors a larger window than penalty 0", {
  # On times 1..4 with log_conc = (-0.5 + 0.45, -1.0 + 0.1, -1.5 - 0.2, -2.0 + 0.1):
  # - 3-point window: adj = 0.200000; criterion at penalty 0.5 = 0.2 / sqrt(3) = 0.115470
  # - 4-point window: adj = 0.212794; criterion at penalty 0.5 = 0.212794 / sqrt(4) = 0.106397
  # Penalty 0 selects 3 points; penalty 0.5 selects 4 points.
  t_pen <- c(1, 2, 3, 4)
  y_pen <- c(-0.5 + 0.45, -1.0 + 0.1, -1.5 - 0.2, -2.0 + 0.1)
  c_pen <- exp(y_pen)

  res_p0 <- pk.calc.half.life(
    conc = c_pen,
    time = t_pen,
    lloq = 1e-6,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3,
    tobit_n_points_penalty = 0
  )
  res_p05 <- pk.calc.half.life(
    conc = c_pen,
    time = t_pen,
    lloq = 1e-6,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 3,
    tobit_n_points_penalty = 0.5
  )
  expect_equal(res_p0$lambda.z.n.points, 3L)
  expect_equal(res_p0$lambda.z.time.first, 2)
  expect_equal(res_p05$lambda.z.n.points, 4L)
  expect_equal(res_p05$lambda.z.time.first, 1)
})

test_that("Tobit windows with NA adj.tobit.residual cannot be selected, and ties prefer larger windows", {
  # Only 2 points at or before tlast -> adj.tobit.residual is NA -> excluded
  res_two <- pk.calc.half.life(
    conc = c(1, 0.5, 0, 0),
    time = 0:3,
    lloq = 0.1,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 2
  )
  expect_true(is.na(res_two$lambda.z))
  expect_equal(
    attr(res_two, "exclude"),
    "No valid terminal phase: no Tobit span with a defined adj.tobit.residual"
  )

  # Exact exponential decay: 3-point and 4-point windows tie at adj.tobit.residual == 0,
  # and the 2-point window (adj.tobit.residual = NA) cannot be selected -> 4-point window wins.
  res_tie <- pk.calc.half.life(
    conc = c(8, 4, 2, 1, 0),
    time = 0:4,
    lloq = 0.6,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE,
    min.hl.points = 2
  )
  expect_equal(res_tie$lambda.z.n.points, 5L)
  expect_equal(res_tie$lambda.z.n.points.blq, 1L)
  expect_equal(res_tie$adj.tobit.residual, 0)
  expect_equal(res_tie$half.life, 1, tolerance = 1e-12)
})

test_that("interval registry carries formula metadata for Tobit columns and span.ratio", {
  cols <- get.interval.cols()
  for (nm in c("tobit.residual", "adj.tobit.residual", "lambda.z.n.points.blq")) {
    expect_true(is.character(cols[[nm]]$formula) && nzchar(cols[[nm]]$formula), info = nm)
    expect_true(is.character(cols[[nm]]$formula_note) && nzchar(cols[[nm]]$formula_note), info = nm)
  }
  expect_match(cols[["adj.tobit.residual"]]$formula, "sqrt\\{\\\\frac\\{n-1\\}\\{n-2\\}\\}")
  expect_match(cols[["span.ratio"]]$formula_note, "tobit", ignore.case = TRUE)
  expect_match(cols[["span.ratio"]]$formula_note, "above-LLOQ")
})

test_that("fit_half_life_tobit fits a finite residual SD when the exact-line boundary does not apply", {
  tobit_data <- function(conc, time, lloq) {
    data.frame(
      log_conc = log(pmax(conc, 0)), time = time,
      log_lloq = log(lloq), mask_blq = conc < lloq
    )
  }
  # 2 above-LLOQ points on a line, but the BLQ point at t = 2 is predicted at
  # 2.5, above its LLOQ of 1:  the fit is interior (independent Nelder-Mead
  # reference:  lambda.z 1.28482027, residual SD 0.30059512)
  fit_viol <- fit_half_life_tobit(tobit_data(c(10, 5, 0), 0:2, c(0.1, 0.1, 1)), tlast = 1)
  expect_equal(fit_viol$lambda.z, 1.28482027, tolerance = 1e-8)
  expect_equal(fit_viol$tobit.residual, 0.30059512, tolerance = 1e-7)

  # 3 points 1e-6 off a line are above the exact-line tolerance:  the fit is
  # the OLS line with the maximum-likelihood SD sqrt(RSS / n)
  conc_near <- c(10, 5, 2.5 * (1 + 1e-6))
  ols <- stats::lm(log(conc_near) ~ c(0, 1, 2))
  fit_near <- fit_half_life_tobit(tobit_data(conc_near, 0:2, rep(0.1, 3)), tlast = 2)
  expect_equal(fit_near$lambda.z, -unname(stats::coef(ols)[[2]]), tolerance = 1e-10)
  expect_equal(fit_near$tobit.residual, sqrt(mean(stats::residuals(ols)^2)), tolerance = 1e-6)
  expect_gt(fit_near$tobit.residual, 0)
})

test_that("fit_half_life_tobit refuses above-LLOQ points all at one time", {
  data <- data.frame(
    log_conc = log(c(10, 5)), time = c(1, 1),
    log_lloq = log(c(0.1, 0.1)), mask_blq = c(FALSE, FALSE)
  )
  expect_warning(
    fit <- fit_half_life_tobit(data, tlast = 1),
    class = "pknca_warning_tobit_too_few_points",
    regexp = "Too few distinct above-LLOQ times for Tobit half-life (at least 2 required)",
    fixed = TRUE
  )
  expect_equal(fit$lambda.z, NA_real_)
  expect_equal(fit$tobit.residual, NA_real_)
  expect_equal(fit$lambda.z.n.points, 2L)
})

test_that("select_half_life_fit() enforces tolerance-before-lambda.z-before-points for both directions", {
  # Maximize (log-linear style): tolerance including vs excluding a larger span
  cand_max <- data.frame(
    id = 1:3,
    crit = c(0.990, 0.999, 0.995),
    lambda.z = c(0.2, 0.3, 0.25),
    lambda.z.n.points = c(5L, 3L, 4L)
  )
  # Tolerance 0 selects exact best (id 2, crit 0.999); NA is not a tolerance
  expect_equal(
    PKNCA:::select_half_life_fit(cand_max, "crit", "maximize", tolerance = 0)$id,
    2L
  )
  expect_error(
    PKNCA:::select_half_life_fit(cand_max, "crit", "maximize", tolerance = NA),
    regexp = "tolerance"
  )
  # Tolerance 0.003 excludes id 3 (gap 0.004) -> id 2 wins
  expect_equal(
    PKNCA:::select_half_life_fit(cand_max, "crit", "maximize", tolerance = 0.003)$id,
    2L
  )
  # Tolerance 0.005 includes id 3 (gap 0.004, 4 pts) but not id 1 (gap 0.009) -> id 3 wins
  expect_equal(
    PKNCA:::select_half_life_fit(cand_max, "crit", "maximize", tolerance = 0.005)$id,
    3L
  )
  # Tolerance 0.01 includes all three -> id 1 (5 pts) wins
  expect_equal(
    PKNCA:::select_half_life_fit(cand_max, "crit", "maximize", tolerance = 0.01)$id,
    1L
  )

  # Minimize (Tobit style): tolerance including vs excluding a larger span
  cand_min <- data.frame(
    id = 1:3,
    crit = c(0.25, 0.10, 0.15),
    lambda.z = c(0.2, 0.3, 0.25),
    lambda.z.n.points = c(5L, 3L, 4L)
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_min, "crit", "minimize", tolerance = 0)$id,
    2L
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_min, "crit", "minimize", tolerance = 0.04)$id,
    2L
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_min, "crit", "minimize", tolerance = 0.06)$id,
    3L
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_min, "crit", "minimize", tolerance = 0.16)$id,
    1L
  )

  # Best candidate has lambda.z <= 0: anchors the tolerance before lambda.z > 0
  cand_anchor <- data.frame(
    id = 1:3,
    crit = c(0.00, 0.12, 0.20),
    lambda.z = c(-0.1, 0.2, 0.3),
    lambda.z.n.points = c(3L, 4L, 5L)
  )
  expect_equal(
    nrow(PKNCA:::select_half_life_fit(cand_anchor, "crit", "minimize", tolerance = 0)),
    0L
  )
  expect_equal(
    nrow(PKNCA:::select_half_life_fit(cand_anchor, "crit", "minimize", tolerance = 0.10)),
    0L
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_anchor, "crit", "minimize", tolerance = 0.15)$id,
    2L
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_anchor, "crit", "minimize", tolerance = 0.25)$id,
    3L
  )

  # Ties on criterion prefer most points; ties on both points and criterion return one row
  cand_tie <- data.frame(
    id = 1:3,
    crit = c(0.0, 0.0, 0.0),
    lambda.z = c(0.2, 0.3, 0.4),
    lambda.z.n.points = c(3L, 5L, 4L)
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_tie, "crit", "minimize", tolerance = 0)$id,
    2L
  )
  cand_same_n <- data.frame(
    id = 1:3,
    crit = c(0.12, 0.10, 0.10),
    lambda.z = c(0.2, 0.3, 0.4),
    lambda.z.n.points = c(4L, 4L, 4L)
  )
  chosen_same_n <- PKNCA:::select_half_life_fit(cand_same_n, "crit", "minimize", tolerance = 0.05)
  expect_equal(nrow(chosen_same_n), 1L)
  expect_equal(chosen_same_n$id, 2L)

  # All lambda.z <= 0 (negative, zero, NA) returns 0 rows
  cand_nonpos <- data.frame(
    id = 1:3,
    crit = c(0.1, 0.2, 0.3),
    lambda.z = c(-0.2, 0, NA_real_),
    lambda.z.n.points = c(3L, 4L, 5L)
  )
  expect_equal(
    nrow(PKNCA:::select_half_life_fit(cand_nonpos, "crit", "minimize", tolerance = 1)),
    0L
  )
  expect_equal(
    nrow(PKNCA:::select_half_life_fit(cand_nonpos, "crit", "maximize", tolerance = 1)),
    0L
  )

  # NA / non-finite criteria are dropped before finding the best criterion
  cand_na <- data.frame(
    id = 1:3,
    crit = c(NA_real_, 0.2, NaN),
    lambda.z = c(0.5, 0.3, 0.4),
    lambda.z.n.points = c(6L, 4L, 5L)
  )
  expect_equal(
    PKNCA:::select_half_life_fit(cand_na, "crit", "minimize", tolerance = 1)$id,
    2L
  )
  cand_all_na <- data.frame(
    id = 1:2,
    crit = c(NA_real_, NA_real_),
    lambda.z = c(0.5, 0.3),
    lambda.z.n.points = c(3L, 4L)
  )
  expect_equal(
    nrow(PKNCA:::select_half_life_fit(cand_all_na, "crit", "minimize", tolerance = 1)),
    0L
  )

  # Degenerate inputs: empty table and single row
  empty_cand <- cand_min[0, , drop = FALSE]
  expect_equal(
    nrow(PKNCA:::select_half_life_fit(empty_cand, "crit", "minimize", tolerance = 0)),
    0L
  )
  one_valid <- cand_min[2, , drop = FALSE]
  expect_equal(
    PKNCA:::select_half_life_fit(one_valid, "crit", "minimize", tolerance = 0)$id,
    2L
  )
  one_neg <- cand_nonpos[1, , drop = FALSE]
  expect_equal(
    nrow(PKNCA:::select_half_life_fit(one_neg, "crit", "minimize", tolerance = 1)),
    0L
  )
})

test_that("hl_candidate_start_rows() and filter_hl_candidates() handle log-linear, Tobit, and degenerate inputs", {
  # Degenerate inputs
  expect_identical(PKNCA:::hl_candidate_start_rows(logical(0), min.hl.points = 3, max.hl.points = Inf), integer(0))
  expect_identical(PKNCA:::hl_candidate_start_rows(c(TRUE), min.hl.points = 2, max.hl.points = Inf), integer(0))
  expect_identical(PKNCA:::hl_candidate_start_rows(c(FALSE, FALSE, FALSE), min.hl.points = 2, max.hl.points = Inf), integer(0))

  # Log-linear (all rows counted)
  expect_identical(PKNCA:::hl_candidate_start_rows(rep(TRUE, 5), min.hl.points = 3, max.hl.points = Inf), 1:3)
  expect_identical(PKNCA:::hl_candidate_start_rows(rep(TRUE, 6), min.hl.points = 3, max.hl.points = 4), 3:4)

  # Tobit (only above-LLOQ rows counted; windows may start at leading BLQ rows)
  counted_tobit <- c(TRUE, FALSE, TRUE, TRUE, FALSE)
  expect_identical(PKNCA:::hl_candidate_start_rows(counted_tobit, min.hl.points = 2, max.hl.points = 2), 2:3)
  expect_identical(PKNCA:::hl_candidate_start_rows(counted_tobit, min.hl.points = 2, max.hl.points = Inf), 1:3)

  # filter_hl_candidates() degenerate inputs (empty, NA tmax, single row)
  empty_df <- data.frame(time = numeric(0), conc = numeric(0))
  expect_equal(nrow(PKNCA:::filter_hl_candidates(empty_df, tmax = 1, allow.tmax.in.half.life = FALSE, min.hl.start.time = 0)), 0L)
  d_unsorted <- data.frame(time = c(4, 1, 3, 2), conc = c(1, 10, 2, 5))
  expect_equal(
    PKNCA:::filter_hl_candidates(d_unsorted, tmax = NA_real_, allow.tmax.in.half.life = TRUE, min.hl.start.time = 0),
    d_unsorted[0, , drop = FALSE]
  )
  filtered <- PKNCA:::filter_hl_candidates(d_unsorted, tmax = 1, allow.tmax.in.half.life = FALSE, min.hl.start.time = 2)
  expect_equal(filtered$time, c(2, 3, 4))
})

test_that("Tobit selection anchors on lambda.z <= 0 best window and respects adj.tobit.residual.factor", {
  # Post-tmax points (t = 2..6): conc = c(10, 4, 2, 2.1, 2.205).
  # - 3-point window (t = 4..6): exact rising exponential -> lambda.z = -log(1.05) < 0, adj.tobit.residual = 0
  # - 4-point window (t = 3..6): lambda.z > 0, adj.tobit.residual ~= 0.248853
  # - 5-point window (t = 2..6): lambda.z > 0, adj.tobit.residual ~= 0.378662
  time <- 0:6
  conc <- c(0, 20, 10, 4, 2, 2.1, 2.205)
  lloq <- 0.5
  expected_msg <-
    "No valid terminal phase: no span with lambda.z > 0 within the adjusted Tobit residual tolerance of the best fit"

  # Default (adj.tobit.residual.factor = 0) and explicit 0: rising 3-pt window
  # anchors the best criterion at 0, so no lambda.z > 0 window survives.
  res_default <- pk.calc.half.life(conc = conc, time = time, lloq = lloq, hl_method = "tobit")
  expect_equal(res_default$half.life, NA_real_)
  expect_equal(res_default$lambda.z, NA_real_)
  expect_equal(attr(res_default, "exclude"), expected_msg)

  res_zero <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit", adj.tobit.residual.factor = 0
  )
  expect_equal(res_zero, res_default)

  # Tolerance smaller than the 4-point window's criterion (0.248853): still excluded
  res_small <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit", adj.tobit.residual.factor = 0.20
  )
  expect_equal(res_small$half.life, NA_real_)
  expect_equal(attr(res_small, "exclude"), expected_msg)

  # Tolerance reaching the 4-point window (0.248853) but not the 5-point window (0.378662)
  res_4pt <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit", adj.tobit.residual.factor = 0.30
  )
  expect_null(attr(res_4pt, "exclude"))
  expect_equal(res_4pt$lambda.z.n.points, 4L)
  expect_equal(res_4pt$lambda.z.time.first, 3)
  expect_equal(res_4pt$lambda.z, 0.173791039249, tolerance = 1e-6)
  expect_equal(res_4pt$adj.tobit.residual, 0.248853350606, tolerance = 1e-6)

  # Tolerance reaching both positive windows prefers the larger (5-point) window
  res_5pt <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit", adj.tobit.residual.factor = 0.40
  )
  expect_null(attr(res_5pt, "exclude"))
  expect_equal(res_5pt$lambda.z.n.points, 5L)
  expect_equal(res_5pt$lambda.z.time.first, 2)
  expect_equal(res_5pt$lambda.z, 0.366807218458, tolerance = 1e-6)
  expect_equal(res_5pt$adj.tobit.residual, 0.378662121803, tolerance = 1e-6)

  # Resolving via options list and global PKNCA.options() matches the formal argument
  res_opt <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit",
    options = list(adj.tobit.residual.factor = 0.30)
  )
  expect_equal(res_opt, res_4pt)

  local_pknca_options(adj.tobit.residual.factor = 0.30)
  res_global <- pk.calc.half.life(conc = conc, time = time, lloq = lloq, hl_method = "tobit")
  expect_equal(res_global, res_4pt)
  PKNCA.options(default = TRUE)

  # Tolerance applies to the penalized criterion when tobit_n_points_penalty > 0:
  # at penalty = 0.5, the 4-point criterion is 0.248853 / sqrt(4) ~= 0.124427 < 0.15
  # and the 5-point criterion is 0.378662 / sqrt(5) ~= 0.169343 > 0.15.
  res_pen <- pk.calc.half.life(
    conc = conc, time = time, lloq = lloq,
    hl_method = "tobit",
    tobit_n_points_penalty = 0.5,
    adj.tobit.residual.factor = 0.15
  )
  expect_null(attr(res_pen, "exclude"))
  expect_equal(res_pen$lambda.z.n.points, 4L)
  expect_equal(res_pen$lambda.z.time.first, 3)

  # Profile with a censored BLQ observation and a rising tail:
  # default excludes; tolerance reaching the full 7-point window selects it with 1 BLQ point
  time_blq <- 0:6
  conc_blq <- c(20, 10, 5, 0, 1.0, 1.1, 1.21)
  res_blq_na <- pk.calc.half.life(
    conc = conc_blq, time = time_blq, lloq = 0.5,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_blq_na$half.life, NA_real_)
  expect_equal(attr(res_blq_na, "exclude"), expected_msg)

  res_blq_tol <- pk.calc.half.life(
    conc = conc_blq, time = time_blq, lloq = 0.5,
    hl_method = "tobit", allow.tmax.in.half.life = TRUE,
    adj.tobit.residual.factor = 0.95
  )
  expect_null(attr(res_blq_tol, "exclude"))
  expect_equal(res_blq_tol$lambda.z.n.points, 7L)
  expect_equal(res_blq_tol$lambda.z.n.points.blq, 1L)
  expect_equal(res_blq_tol$lambda.z, 0.515690124309, tolerance = 1e-6)
  expect_equal(res_blq_tol$adj.tobit.residual, 0.944542525325, tolerance = 1e-6)

  # Invalid adj.tobit.residual.factor is rejected under Tobit
  expect_error(
    pk.calc.half.life(
      conc = conc, time = time, lloq = lloq,
      hl_method = "tobit", adj.tobit.residual.factor = -0.1
    ),
    regexp = "adj.tobit.residual.factor"
  )
})

test_that("pk.nca() Tobit with min.hl.points = 2 cannot select a window with 2 points at or before tlast", {
  d_conc <- data.frame(subject = 1, time = 0:3, conc = c(10, 5, 2.5, 0))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject, lloq = 1),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", min.hl.points = 2)
  )
  res <- as.data.frame(pk.nca(o_data))
  hl_row <- res[res$PPTESTCD == "half.life", ]
  expect_equal(hl_row$PPORRES, NA_real_)
  expect_equal(
    hl_row$exclude,
    "No valid terminal phase: no Tobit span with a defined adj.tobit.residual"
  )
})

test_that("a sole 2-point log-linear span with equal concentrations is judged on lambda.z > 0 alone", {
  # The 2 points after tmax have equal concentrations, so the span has no
  # r-squared; its lambda.z (4.2e-16, from the fit of the points latest first)
  # is rounding noise, and the span is kept because it is positive.
  conc <- c(41.6888, 22.0633, 22.0633)
  time <- c(5.5, 9.5, 11)
  out <- collect_warnings(
    pk.calc.half.life(conc, time, min.hl.points = 2, allow.tmax.in.half.life = FALSE)
  )
  expect_identical(
    tss_test_warning_classes(out),
    "pknca_warning_halflife_2points"
  )
  res <- out$value
  expect_equal(res$lambda.z.n.points, 2L)
  expect_identical(res$adj.r.squared, NA_real_)
  expect_identical(res$lambda.z.corrxy, NA_real_)
  expect_gt(res$lambda.z, 0)
  expect_lt(res$lambda.z, 1e-15)
})

test_that("get_halflife_points() supports sparse PK via the mean profile", {
  # Grouped sparse PK with exact log-linear mean profile (32 * 2^(-t) for t = 1..6):
  # - t = 0: all BLQ (mean = 0, before tmax)
  # - t = 1: peak (mean = 16, tmax)
  # - t = 2: 1/3 BLQ (<= 50%, mean = 8, used -> all 3 samples TRUE)
  # - t = 3: one NA conc (mean = 4, used -> non-NA samples TRUE, NA FALSE)
  # - t = 4: one row excluded from all calculations (mean = 2, used -> excluded NA, others TRUE)
  # - t = 5: 2/3 BLQ (> 50%, mean = 0, not used under log-linear -> all 3 FALSE)
  # - t = 6: all positive (mean = 0.5, used -> all 3 TRUE)
  d_sparse <- data.frame(
    trt = "A",
    subject = seq_len(21),
    time = rep(0:6, each = 3),
    conc = c(
      0, 0, 0,
      15, 16, 17,
      0, 12, 12,
      4, NA, 4,
      2, 99, 2,
      0, 0, 1,
      0.5, 0.5, 0.5
    ),
    excl = c(rep(NA_character_, 13), "outlier", rep(NA_character_, 7)),
    lloq = 1.5
  )
  o_conc <- PKNCAconc(
    d_sparse, conc ~ time | trt + subject,
    sparse = TRUE, exclude = "excl", lloq = "lloq"
  )
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca <- suppressMessages(pk.nca(o_data))

  expected_ll <- c(
    FALSE, FALSE, FALSE,
    FALSE, FALSE, FALSE,
    TRUE,  TRUE,  TRUE,
    TRUE,  FALSE, TRUE,
    TRUE,  NA,    TRUE,
    FALSE, FALSE, FALSE,
    TRUE,  TRUE,  TRUE
  )
  expect_equal(suppressMessages(get_halflife_points(o_nca)), expected_ll)
  expect_equal(suppressMessages(get_halflife_points(o_data)), expected_ll)

  # Under Tobit, the >50% BLQ mean point at t = 5 (mean = 0 < lloq = 1.5) is
  # left-censored and enters the fit, so its non-NA samples are TRUE.
  o_data_tobit <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit")
  )
  o_nca_tobit <- suppressMessages(pk.nca(o_data_tobit))
  expected_tobit <- c(
    FALSE, FALSE, FALSE,
    FALSE, FALSE, FALSE,
    TRUE,  TRUE,  TRUE,
    TRUE,  FALSE, TRUE,
    TRUE,  NA,    TRUE,
    TRUE,  TRUE,  TRUE,
    TRUE,  TRUE,  TRUE
  )
  expect_equal(suppressMessages(get_halflife_points(o_nca_tobit)), expected_tobit)
  expect_equal(suppressMessages(get_halflife_points(o_data_tobit)), expected_tobit)

  # Single-group sparse PK (no group columns left after dropping subject)
  d_sparse_nogrp <- data.frame(
    subject = seq_len(10),
    time = rep(c(0, 1, 2, 4, 8), each = 2),
    conc = c(0, 0, 16, 16, 8, 8, 4, 4, 2, 2)
  )
  o_conc_ng <- PKNCAconc(d_sparse_nogrp, conc ~ time | subject, sparse = TRUE)
  o_data_ng <- PKNCAdata(
    o_conc_ng,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca_ng <- suppressMessages(pk.nca(o_data_ng))
  expected_ng <- c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)
  expect_equal(suppressMessages(get_halflife_points(o_nca_ng)), expected_ng)
  expect_equal(suppressMessages(get_halflife_points(o_data_ng)), expected_ng)

  # Excluded sparse half-life marks all non-excluded interval rows FALSE
  o_nca_ng_excl <- exclude(o_nca_ng, FUN = exclude_nca_span.ratio(100))
  expect_equal(
    suppressMessages(get_halflife_points(o_nca_ng_excl)),
    rep(FALSE, 10)
  )
})

test_that("get_halflife_points() is NA when no half-life is requested or calculated", {
  o_conc <- PKNCAconc(Theoph, conc ~ Time | Subject)
  o_data_nohl <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = 24, cmax = TRUE)
  )
  o_nca_nohl <- suppressMessages(pk.nca(o_data_nohl))

  expect_equal(get_halflife_points(o_data_nohl), rep(NA, nrow(Theoph)))
  expect_equal(get_halflife_points(o_nca_nohl), rep(NA, nrow(Theoph)))

  # Zero-row intervals table on PKNCAdata
  o_data_empty <- o_data_nohl
  o_data_empty$intervals <- o_data_empty$intervals[0, , drop = FALSE]
  expect_equal(suppressWarnings(get_halflife_points(o_data_empty)), rep(NA, nrow(Theoph)))

  # Mixed intervals: one without half-life and one with half-life
  d_one <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 4, 8, 12, 14, 16, 18, 20),
    conc = c(0, 16, 8, 4, 2, 1, 16, 8, 4, 2)
  )
  o_conc_one <- PKNCAconc(d_one, conc ~ time | subject)
  # Non-overlapping: [0, 11] has cmax only (NA), [12, 24] has half.life
  o_data_mix <- PKNCAdata(
    o_conc_one,
    intervals = data.frame(
      start = c(0, 12),
      end = c(11, 24),
      cmax = c(TRUE, FALSE),
      half.life = c(FALSE, TRUE)
    )
  )
  o_nca_mix <- suppressMessages(pk.nca(o_data_mix))
  expected_mix <- c(NA, NA, NA, NA, NA, FALSE, FALSE, TRUE, TRUE, TRUE)
  expect_equal(suppressMessages(get_halflife_points(o_nca_mix)), expected_mix)
  expect_equal(suppressMessages(get_halflife_points(o_data_mix)), expected_mix)

  # Overlapping where only one interval requests half.life (order: half.life first)
  o_data_ov <- PKNCAdata(
    o_conc_one,
    intervals = data.frame(
      start = c(12, 0),
      end = c(24, 24),
      half.life = c(TRUE, FALSE),
      cmax = c(FALSE, TRUE)
    )
  )
  o_nca_ov <- suppressMessages(pk.nca(o_data_ov))
  expect_equal(suppressMessages(get_halflife_points(o_nca_ov)), expected_mix)
  expect_equal(suppressMessages(get_halflife_points(o_data_ov)), expected_mix)
})

test_that("get_halflife_points() with include_half.life returns only points actually used", {
  # 4-hour IV infusion with include_half.life flagging predose BLQ, during-infusion
  # BLQ, middle NA, middle BLQ, trailing BLQ, plus 4 valid post-infusion points:
  # only the 4 positive post-infusion points enter the log-linear fit.
  d_conc <- data.frame(
    subject = 1,
    time = c(0, 2, 4, 5, 6, 7, 8, 9, 10, 12),
    conc = c(0, 0, 20, 16, NA, 8, 0, 4, 2, 0),
    incl = c(TRUE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)
  )
  d_dose <- data.frame(subject = 1, dose = 100, time = 0, duration = 4)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, include_half.life = "incl")
  o_dose <- PKNCAdose(
    d_dose, dose ~ time | subject,
    route = "intravascular", duration = "duration"
  )
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca <- suppressMessages(pk.nca(o_data))

  expected <- c(FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, FALSE, TRUE, TRUE, FALSE)
  expect_equal(suppressMessages(get_halflife_points(o_nca)), expected)
  expect_equal(suppressMessages(get_halflife_points(o_data)), expected)
  res_wide <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(sum(expected), res_wide$lambda.z.n.points)

  # Failed manual fit: all FALSE include_half.life -> all FALSE
  d_conc_allf <- d_conc
  d_conc_allf$incl <- FALSE
  o_data_allf <- PKNCAdata(
    PKNCAconc(d_conc_allf, conc ~ time | subject, include_half.life = "incl"),
    o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca_allf <- suppressMessages(suppressWarnings(pk.nca(o_data_allf)))
  expect_equal(
    suppressMessages(suppressWarnings(get_halflife_points(o_data_allf))),
    rep(FALSE, nrow(d_conc_allf))
  )
  expect_equal(
    suppressMessages(get_halflife_points(o_nca_allf)),
    rep(FALSE, nrow(d_conc_allf))
  )

  # Failed manual fit: only 1 positive point flagged -> all FALSE
  d_conc_one <- d_conc
  d_conc_one$incl <- c(FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE)
  o_data_one <- PKNCAdata(
    PKNCAconc(d_conc_one, conc ~ time | subject, include_half.life = "incl"),
    o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca_one <- suppressMessages(suppressWarnings(pk.nca(o_data_one)))
  expect_equal(
    suppressMessages(suppressWarnings(get_halflife_points(o_data_one))),
    rep(FALSE, nrow(d_conc_one))
  )
  expect_equal(
    suppressMessages(get_halflife_points(o_nca_one)),
    rep(FALSE, nrow(d_conc_one))
  )

  # Manual selection under Tobit: post-dose BLQ with LLOQ IS used; NA conc and
  # BLQ with NA LLOQ are not used.
  d_tobit <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 3, 4, 5, 6),
    conc = c(0, 16, 8, NA, 4, 0, 0),
    lloq = c(1, 1, 1, 1, 1, 1, NA_real_),
    incl = c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)
  )
  o_data_tobit <- PKNCAdata(
    PKNCAconc(d_tobit, conc ~ time | subject, include_half.life = "incl", lloq = "lloq"),
    PKNCAdose(data.frame(subject = 1, dose = 100, time = 0), dose ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit")
  )
  o_nca_tobit <- suppressMessages(suppressWarnings(pk.nca(o_data_tobit)))
  expected_tobit <- c(FALSE, TRUE, TRUE, FALSE, TRUE, TRUE, FALSE)
  expect_equal(suppressMessages(get_halflife_points(o_nca_tobit)), expected_tobit)
  expect_equal(
    suppressMessages(suppressWarnings(get_halflife_points(o_data_tobit))),
    expected_tobit
  )
})

test_that("get_halflife_points() tolerates floating-point error on start + lambda.z.time", {
  # IEEE 754: 0.3 + (0.9 - 0.3) > 0.9 by 1 ULP, so an exact <= drops t = 0.9
  expect_gt(0.3 + (0.9 - 0.3), 0.9)
  d_first <- data.frame(
    subject = 1,
    time = c(0.3, 0.9, 1.5, 2.1, 2.7),
    conc = c(20, 10, 5, 2.5, 1.25)
  )
  o_data_first <- PKNCAdata(
    PKNCAconc(d_first, conc ~ time | subject),
    intervals = data.frame(start = 0.3, end = 3, half.life = TRUE)
  )
  o_nca_first <- suppressMessages(pk.nca(o_data_first))
  expected_first <- c(FALSE, TRUE, TRUE, TRUE, TRUE)
  expect_equal(suppressMessages(get_halflife_points(o_nca_first)), expected_first)
  expect_equal(suppressMessages(get_halflife_points(o_data_first)), expected_first)

  # IEEE 754: 0.2 + (0.9 - 0.2) < 0.9 by 1 ULP, so an exact <= drops t = 0.9
  expect_lt(0.2 + (0.9 - 0.2), 0.9)
  d_last <- data.frame(
    subject = 1,
    time = c(0.2, 0.34, 0.48, 0.62, 0.76, 0.9),
    conc = c(32, 16, 8, 4, 2, 1)
  )
  o_data_last <- PKNCAdata(
    PKNCAconc(d_last, conc ~ time | subject),
    intervals = data.frame(start = 0.2, end = 1, half.life = TRUE)
  )
  o_nca_last <- suppressMessages(pk.nca(o_data_last))
  expected_last <- c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE)
  expect_equal(suppressMessages(get_halflife_points(o_nca_last)), expected_last)
  expect_equal(suppressMessages(get_halflife_points(o_data_last)), expected_last)
})

test_that("get_halflife_points() marks NA concentrations inside the fitted range FALSE", {
  d_na <- data.frame(
    subject = 1,
    time = 0:6,
    conc = c(0, 16, 8, NA, 2, 1, 0.5),
    lloq = 0.25
  )
  o_conc <- PKNCAconc(d_na, conc ~ time | subject, lloq = "lloq")
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca <- suppressMessages(pk.nca(o_data))
  expected <- c(FALSE, FALSE, TRUE, FALSE, TRUE, TRUE, TRUE)
  expect_equal(suppressMessages(get_halflife_points(o_nca)), expected)
  expect_equal(suppressMessages(get_halflife_points(o_data)), expected)

  # Same under Tobit (NA concentration is not used, whereas BLQ with LLOQ is)
  d_na_tobit <- data.frame(
    subject = 1,
    time = 0:7,
    conc = c(0, 16, 8, NA, 2, 1, 0.5, 0),
    lloq = 0.25
  )
  o_data_tobit <- PKNCAdata(
    PKNCAconc(d_na_tobit, conc ~ time | subject, lloq = "lloq"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit")
  )
  o_nca_tobit <- suppressMessages(pk.nca(o_data_tobit))
  expected_tobit <- c(FALSE, FALSE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE)
  expect_equal(suppressMessages(get_halflife_points(o_nca_tobit)), expected_tobit)
  expect_equal(suppressMessages(get_halflife_points(o_data_tobit)), expected_tobit)
})

test_that("get_halflife_points() respects results$exclude", {
  o_conc <- PKNCAconc(Theoph, conc ~ Time | Subject)
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE, cmax = TRUE)
  )
  o_nca <- suppressMessages(pk.nca(o_data))
  hl_pts <- suppressMessages(get_halflife_points(o_nca))

  # Exclude half-life for subjects with span.ratio < 2.5 (only subjects 6 and 2 remain)
  o_nca_excl <- exclude(o_nca, FUN = exclude_nca_span.ratio(2.5))
  hl_pts_excl <- suppressMessages(get_halflife_points(o_nca_excl))
  kept_subjects <- Theoph$Subject %in% c("6", "2")
  expected_excl <- ifelse(kept_subjects, hl_pts, FALSE)
  expect_equal(hl_pts_excl, expected_excl)

  # Excluding a non-half-life parameter leaves get_halflife_points() unchanged
  o_nca_excl_cmax <- exclude(
    o_nca,
    mask = as.data.frame(o_nca)$PPTESTCD == "cmax",
    reason = "cmax excluded"
  )
  expect_equal(suppressMessages(get_halflife_points(o_nca_excl_cmax)), hl_pts)

  # Excluding an include_half.life result marks all rows FALSE
  d_manual <- data.frame(
    subject = 1,
    time = 0:4,
    conc = c(0, 16, 8, 4, 2),
    incl = c(FALSE, TRUE, TRUE, TRUE, TRUE)
  )
  o_nca_manual <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_manual, conc ~ time | subject, include_half.life = "incl"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )))
  expect_equal(get_halflife_points(o_nca_manual), c(FALSE, TRUE, TRUE, TRUE, TRUE))
  o_nca_manual_excl <- exclude(
    o_nca_manual,
    mask = as.data.frame(o_nca_manual)$PPTESTCD == "half.life",
    reason = "manual exclusion"
  )
  expect_equal(get_halflife_points(o_nca_manual_excl), rep(FALSE, 5))
})

test_that("get_halflife_points() handles degenerate and ungrouped inputs", {
  # Single observation (cannot fit half-life -> FALSE)
  d_single <- data.frame(subject = 1, time = 1, conc = 10)
  o_data_single <- PKNCAdata(
    PKNCAconc(d_single, conc ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca_single <- suppressMessages(suppressWarnings(pk.nca(o_data_single)))
  expect_equal(suppressMessages(get_halflife_points(o_nca_single)), FALSE)
  expect_equal(
    suppressMessages(suppressWarnings(get_halflife_points(o_data_single))),
    FALSE
  )

  # All-NA concentrations (cannot fit half-life -> all FALSE)
  d_allna <- data.frame(subject = 1, time = 0:3, conc = rep(NA_real_, 4))
  o_data_allna <- PKNCAdata(
    suppressWarnings(PKNCAconc(d_allna, conc ~ time | subject)),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca_allna <- suppressMessages(suppressWarnings(pk.nca(o_data_allna)))
  expect_equal(suppressMessages(get_halflife_points(o_nca_allna)), rep(FALSE, 4))
  expect_equal(
    suppressMessages(suppressWarnings(get_halflife_points(o_data_allna))),
    rep(FALSE, 4)
  )

  # Ungrouped dense PK (no grouping columns in formula)
  d_nogrp <- data.frame(time = 0:4, conc = c(0, 16, 8, 4, 2))
  o_data_nogrp <- PKNCAdata(
    PKNCAconc(d_nogrp, conc ~ time),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca_nogrp <- suppressMessages(pk.nca(o_data_nogrp))
  expected_nogrp <- c(FALSE, FALSE, TRUE, TRUE, TRUE)
  expect_equal(suppressMessages(get_halflife_points(o_nca_nogrp)), expected_nogrp)
  expect_equal(suppressMessages(get_halflife_points(o_data_nogrp)), expected_nogrp)
})

test_that("get_halflife_points() and get_halflife_fit() work with frac_unbound", {
  d_fu <- data.frame(
    subject = rep(1:2, each = 6),
    time = rep(0:5, 2),
    conc = c(0, 16, 8, 4, 2, 1, 0, 10, 5, 2.5, 1.25, 0),
    fu = rep(c(0.2, 0.5), each = 6),
    lloq = 1.0
  )
  o_conc_fu <- PKNCAconc(d_fu, conc ~ time | subject, frac_unbound = "fu", lloq = "lloq")
  o_data_ll <- PKNCAdata(
    o_conc_fu,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  o_nca_ll <- suppressMessages(pk.nca(o_data_ll))

  expected_ll <- c(
    FALSE, FALSE, TRUE, TRUE, TRUE, TRUE,
    FALSE, FALSE, TRUE, TRUE, TRUE, FALSE
  )
  expect_no_warning(pts_ll_nca <- get_halflife_points(o_nca_ll))
  expect_no_warning(pts_ll_data <- get_halflife_points(o_data_ll))
  expect_equal(pts_ll_nca, expected_ll)
  expect_equal(pts_ll_data, expected_ll)

  fit_ll <- get_halflife_fit(o_nca_ll)
  expect_equal(nrow(fit_ll), 4L)
  expect_equal(
    fit_ll$frac_unbound,
    c("total concentration", "total concentration", "unbound concentration", "unbound concentration")
  )
  expect_equal(fit_ll$slope, rep(-log(2), 4), tolerance = 1e-12)
  expect_equal(
    fit_ll$intercept,
    log(c(32, 20, 32 * 0.2, 20 * 0.5)),
    tolerance = 1e-12
  )
  expect_equal(fit_ll$time_first, c(2, 2, 2, 2))
  expect_equal(fit_ll$time_last, c(5, 4, 5, 4))

  # Under Tobit, the terminal BLQ observation for subject 2 enters the fit
  o_data_tobit <- PKNCAdata(
    o_conc_fu,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit")
  )
  o_nca_tobit <- suppressMessages(pk.nca(o_data_tobit))
  expected_tobit <- c(
    FALSE, FALSE, TRUE, TRUE, TRUE, TRUE,
    FALSE, FALSE, TRUE, TRUE, TRUE, TRUE
  )
  expect_no_warning(pts_tobit_nca <- get_halflife_points(o_nca_tobit))
  expect_no_warning(pts_tobit_data <- get_halflife_points(o_data_tobit))
  expect_equal(pts_tobit_nca, expected_tobit)
  expect_equal(pts_tobit_data, expected_tobit)
})

test_that("hl_manual_selection() keeps the included points, or all but the excluded ones", {
  expect_equal(
    hl_manual_selection(c(TRUE, NA, FALSE, TRUE), c(TRUE, TRUE, FALSE, FALSE), n = 4),
    list(keep = c(TRUE, FALSE, FALSE, TRUE), manual = TRUE)
  )
  expect_equal(
    hl_manual_selection(NULL, c(TRUE, NA, FALSE, TRUE), n = 4),
    list(keep = c(FALSE, TRUE, TRUE, FALSE), manual = FALSE)
  )
  expect_equal(
    hl_manual_selection(c(NA, NA), c(NA, NA), n = 2),
    list(keep = c(TRUE, TRUE), manual = FALSE)
  )
  expect_equal(hl_manual_selection(NULL, NULL, n = 0), list(keep = logical(0), manual = FALSE))
})

test_that("a manually selected point before the end of the dose is reported from pk.calc.half.life()", {
  err <-
    expect_error(
      pk.calc.half.life(
        conc = c(10, 8, 6, 4, 2, 1), time = 0:5, time.dose = 0, duration.dose = 0,
        manually.selected.points = TRUE
      ),
      class = "pknca_error_halflife_manual_before_end_of_dose"
    )
  expect_equal(as.character(conditionCall(err)[[1]]), "pk.calc.half.life")
})

test_that("get_halflife_fit() on PKNCAdata without half-life intervals gives NA fits or no-results errors", {
  d <- Theoph[Theoph$Subject %in% c(1, 2), ]
  o_data <-
    PKNCAdata(
      PKNCAconc(d, conc ~ Time | Subject),
      intervals = data.frame(start = 0, end = c(24, Inf), cmax = TRUE)
    )
  fit <- get_halflife_fit(o_data)
  expect_equal(as.character(fit$Subject), c("2", "2", "1", "1"))
  expect_equal(fit$end, c(24, Inf, 24, Inf))
  expect_true(all(is.na(fit[, c("intercept", "slope", "time_first", "time_last")])))
  # No intervals at all
  o_data_none <- o_data
  o_data_none$intervals <- o_data_none$intervals[0, ]
  expect_error(suppressWarnings(get_halflife_fit(o_data_none)), class = "pknca_error_no_results")
})

test_that("get_halflife_points() on PKNCAresults uses the options pk.nca() ran with", {
  local_pknca_options()

  d_conc <- data.frame(
    Subject = 1,
    time = c(1, 2, 3, 4),
    conc = c(8, 4, 2, 1)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  iv <- data.frame(start = 0, end = Inf, half.life = TRUE)

  PKNCA.options(allow.tmax.in.half.life = TRUE)
  o_data <- PKNCAdata(o_conc, intervals = iv)
  o_nca <- suppressMessages(pk.nca(o_data))
  expect_identical(as_PKNCAdata(o_nca)$options, list())

  # Changing the global option after pk.nca() does not alter the points
  # reported for the existing results, while re-running on as_PKNCAdata()
  # uses the new global option.
  PKNCA.options(allow.tmax.in.half.life = FALSE)
  expect_identical(get_halflife_points(o_nca), c(TRUE, TRUE, TRUE, TRUE))
  expect_identical(
    suppressMessages(get_halflife_points(as_PKNCAdata(o_nca))),
    c(FALSE, TRUE, TRUE, TRUE)
  )
})

test_that("fit_half_life_tobit_LL() returns Inf when the negative log-likelihood is NaN", {
  expect_identical(
    PKNCA:::fit_half_life_tobit_LL(
      par = c(Inf, Inf, 0),
      log_conc = c(1, 0),
      time = c(1, 2),
      mask_blq = c(FALSE, FALSE),
      log_lloq = c(-1, -1)
    ),
    Inf
  )
})

test_that("get_halflife_points() handles NULL options, mixed sparse intervals, and empty inputs", {
  d_dense <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 5, 2.5, 1.25)
  )
  o_nca <- pk.nca(PKNCAdata(
    PKNCAconc(d_dense, conc ~ time | subject),
    intervals = data.frame(start = 0, end = 8, half.life = TRUE)
  ))
  expected_dense <- c(FALSE, FALSE, TRUE, TRUE, TRUE)
  expect_equal(get_halflife_points(o_nca), expected_dense)

  # A PKNCAresults object whose stored options are NULL falls back to defaults
  o_nca_null_opts <- o_nca
  o_nca_null_opts$data$options <- NULL
  expect_equal(get_halflife_points(o_nca_null_opts), expected_dense)

  # Sparse data with a non-half-life interval, a half-life interval, and an
  # empty half-life interval
  d_sparse <- data.frame(
    time = rep(c(0, 1, 2, 4, 8), each = 2),
    conc = c(0, 0, 10, 10, 5, 5, 2.5, 2.5, 1.25, 1.25),
    subject = seq_len(10)
  )
  expect_warning(
    o_nca_sparse <- pk.nca(PKNCAdata(
      PKNCAconc(d_sparse, conc ~ time | subject, sparse = TRUE),
      intervals = data.frame(
        start = c(0, 1, 20),
        end = c(1, 8, 30),
        cmax = c(TRUE, FALSE, FALSE),
        half.life = c(FALSE, TRUE, TRUE)
      )
    )),
    class = "pknca_warning_no_data_for_interval"
  )
  expect_equal(
    get_halflife_points(o_nca_sparse),
    c(NA, NA, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)
  )

  # Direct degenerate checks for internal half-life point helpers
  expect_identical(PKNCA:::time_in_times(numeric(0), c(1, 2)), logical(0))
  res_hl <- data.frame(
    PPTESTCD = c("half.life", "lambda.z.time.first", "lambda.z.time.last"),
    PPORRES = c(1, 1, 4)
  )
  expect_identical(
    PKNCA:::hl_used_in_profile(
      conc_included = data.frame(time = numeric(0), conc = numeric(0)),
      results = res_hl,
      time_start = 0,
      time_end = 4
    ),
    logical(0)
  )
  expect_identical(
    PKNCA:::hl_used_in_profile(
      conc_included = data.frame(
        time = c(0, 1, 2, 4),
        conc = c(0, 8, 4, 2),
        exclude_half.life = rep(TRUE, 4)
      ),
      results = res_hl,
      time_start = 0,
      time_end = 4
    ),
    rep(FALSE, 4)
  )
  res_null_conc <- PKNCA:::get_halflife_points_single(
    conc = NULL,
    results = res_hl,
    time_start = 0,
    time_end = 8,
    rowid_col = "ROWID"
  )
  expect_equal(nrow(res_null_conc), 0L)
  expect_identical(res_null_conc$hl_used, logical(0))
})

test_that("get_halflife_points, fit, and curve agree with pk.nca on post-bolus samples", {
  t_obs <- c(0, 2, 4, 8, 12, 20, 24, 26, 30, 36)
  c_obs <- c(100, 80, 64, 41, 26, 11, 95, 76, 49, 25)
  d_conc <- data.frame(id = 1, time = t_obs, conc = c_obs)
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  o_nca <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(start = 0, end = 24, half.life = TRUE)
  ))
  o_no24 <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc[d_conc$time != 24, ], conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(start = 0, end = 24, half.life = TRUE)
  ))
  # Post-bolus row 7 (t = 24) is excluded from [0, 24], so its point flag is NA
  expect_identical(
    get_halflife_points(o_nca),
    c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, NA, NA, NA, NA)
  )
  expect_equal(get_halflife_fit(o_nca), get_halflife_fit(o_no24), tolerance = 1e-12)
  expect_equal(
    get_halflife_curve(o_nca, tout = c(8, 12, 20)),
    get_halflife_curve(o_no24, tout = c(8, 12, 20)),
    tolerance = 1e-12
  )
  # Both [0, 24] and [24, 36] together have no row conflict at t = 24
  o_both <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(start = c(0, 24), end = c(24, 36), half.life = TRUE)
  ))
  expect_identical(
    get_halflife_points(o_both),
    c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE, TRUE)
  )

  # With frac_unbound, total and unbound share the total-concentration decision
  # so get_halflife_points() has no conflict at t = 24.
  d_fu <- data.frame(
    id = 1,
    time = c(0, 2, 4, 8, 12, 20, 24, 26, 30),
    conc = c(100, 80, 64, 41, 26, 11, 8, 9, 4),
    fu = c(0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.2, 0.1, 0.1)
  )
  o_fu <- pk.nca(PKNCAdata(
    PKNCAconc(d_fu, conc ~ time | id, frac_unbound = "fu"),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(start = 0, end = 24, half.life = TRUE)
  ))
  # Total keeps (24, 8) <= (26, 9); unbound keeps (24, 1.6) even though 1.6 > 0.9
  expect_identical(
    get_halflife_points(o_fu),
    c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, NA, NA)
  )
})

test_that("min.hl.points = 2 warns only when a 2-point fit is chosen, across pk.calc.half.life() and pk.nca()", {
  # 5 points used with min.hl.points = 2: no warning in direct call or pk.nca()
  time_5 <- c(0, 1, 2, 4, 8, 12, 24)
  conc_5 <- c(0, 10, 8, 6, 4, 2, 1)
  expect_no_warning(
    hl_5 <- pk.calc.half.life(conc = conc_5, time = time_5, min.hl.points = 2)
  )
  expect_equal(hl_5$lambda.z.n.points, 5L)
  expect_false(is.na(hl_5$adj.r.squared))

  dd_5 <- data.frame(
    subject = rep(1:3, each = length(time_5)),
    time = rep(time_5, 3),
    conc = rep(conc_5, 3)
  )
  expect_no_warning(
    nca_5 <- pk.nca(
      PKNCAdata(
        PKNCAconc(dd_5, conc ~ time | subject),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
        options = list(min.hl.points = 2)
      )
    )
  )
  res_5 <- as.data.frame(nca_5)
  expect_equal(
    res_5$PPORRES[res_5$PPTESTCD == "lambda.z.n.points"],
    c(5, 5, 5)
  )

  # 2 points used with min.hl.points = 2 through pk.nca(): exactly one warning
  dd_2 <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 4),
    conc = c(0, 10, 5, 2.5)
  )
  out_nca_2 <- collect_warnings(
    pk.nca(
      PKNCAdata(
        PKNCAconc(dd_2, conc ~ time | subject),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
        options = list(min.hl.points = 2)
      )
    )
  )
  expect_identical(
    tss_test_warning_classes(out_nca_2),
    "pknca_warning_halflife_2points"
  )
  res_2 <- as.data.frame(out_nca_2$value)
  expect_equal(
    res_2$PPORRES[res_2$PPTESTCD == "lambda.z.n.points"],
    2
  )
  expect_equal(
    res_2$PPORRES[res_2$PPTESTCD == "half.life"],
    2,
    tolerance = 1e-12
  )
  expect_true(is.na(res_2$PPORRES[res_2$PPTESTCD == "adj.r.squared"]))

  # Manual selection via include_half.life in pk.nca(): 2 valid points warn
  # pknca_warning_adjr2_2points once (never pknca_warning_halflife_2points),
  # and 5 valid points give no warning
  dd_man <- data.frame(
    subject = rep(1:2, each = length(time_5)),
    time = rep(time_5, 2),
    conc = rep(conc_5, 2),
    inc = c(
      c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE),
      c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE)
    )
  )
  out_man <- collect_warnings(
    pk.nca(
      PKNCAdata(
        PKNCAconc(dd_man, conc ~ time | subject, include_half.life = "inc"),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
      )
    )
  )
  expect_identical(
    tss_test_warning_classes(out_man),
    "pknca_warning_adjr2_2points"
  )
  res_man <- as.data.frame(out_man$value)
  expect_equal(
    res_man$PPORRES[res_man$PPTESTCD == "lambda.z.n.points"],
    c(2, 5)
  )
  expect_equal(
    res_man$PPORRES[res_man$subject == 1 & res_man$PPTESTCD == "half.life"],
    12,
    tolerance = 1e-12
  )
  expect_true(
    is.na(res_man$PPORRES[res_man$subject == 1 & res_man$PPTESTCD == "adj.r.squared"])
  )
  expect_false(
    is.na(res_man$PPORRES[res_man$subject == 2 & res_man$PPTESTCD == "adj.r.squared"])
  )

  # 5 manual points alone give no warning through pk.nca()
  dd_man_5 <- dd_man[dd_man$subject == 2, , drop = FALSE]
  expect_no_warning(
    pk.nca(
      PKNCAdata(
        PKNCAconc(dd_man_5, conc ~ time | subject, include_half.life = "inc"),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
      )
    )
  )
})

test_that("unchosen degenerate candidate spans do not warn in log-linear or Tobit half-life", {
  # Log-linear: flat trailing span when a larger declining span is chosen
  expect_no_warning(
    res_ll_plateau_ok <- pk.calc.half.life(
      conc = c(0, 10, 5, 3, 3, 3), time = 0:5
    )
  )
  expect_equal(res_ll_plateau_ok$lambda.z.n.points, 4L)
  expect_gt(res_ll_plateau_ok$lambda.z, 0)
  expect_false(is.na(res_ll_plateau_ok$lambda.z.corrxy))

  # Log-linear: all post-tmax spans flat -> no warning, excluded
  expect_no_warning(
    res_ll_all_flat <- pk.calc.half.life(
      conc = c(0, 5, 3, 3, 3, 3), time = 0:5
    )
  )
  expect_true(is.na(res_ll_all_flat$half.life))
  expect_equal(
    attr(res_ll_all_flat, "exclude"),
    "No valid terminal phase: no span with lambda.z > 0 within the adjusted r-squared tolerance of the best fit"
  )

  # Log-linear: tied trailing times when a larger span is chosen
  expect_no_warning(
    res_ll_tied <- pk.calc.half.life(
      conc = c(10, 5, 3, 2, 1),
      time = c(0, 1, 2, 2, 2),
      allow.tmax.in.half.life = TRUE,
      check = FALSE
    )
  )
  expect_equal(res_ll_tied$lambda.z.n.points, 5L)
  expect_gt(res_ll_tied$lambda.z, 0)

  # Tobit: all post-tmax above-LLOQ points flat -> no warning, excluded
  expect_no_warning(
    res_tobit_all_flat <- pk.calc.half.life(
      conc = c(0, 10, 2, 2, 2, 0),
      time = 0:5,
      lloq = 0.5,
      hl_method = "tobit",
      allow.tmax.in.half.life = FALSE,
      min.hl.points = 3
    )
  )
  expect_true(is.na(res_tobit_all_flat$half.life))
  expect_equal(
    attr(res_tobit_all_flat, "exclude"),
    "No valid terminal phase: no span with lambda.z > 0 within the adjusted Tobit residual tolerance of the best fit"
  )

  # Tobit: tied trailing above-LLOQ times when a larger window is chosen
  expect_no_warning(
    res_tobit_tied <- pk.calc.half.life(
      conc = c(10, 5, 3, 2, 1, 0),
      time = c(0, 1, 2, 2, 2, 3),
      lloq = 0.5,
      hl_method = "tobit",
      allow.tmax.in.half.life = TRUE,
      min.hl.points = 3,
      check = FALSE
    )
  )
  expect_equal(res_tobit_tied$lambda.z.n.points, 6L)
  expect_gt(res_tobit_tied$lambda.z, 0)

  # Manual Tobit with identical above-LLOQ points plus positive BLQ still warns
  # because the single reported fit has no variability among above-LLOQ points
  expect_warning(
    res_tobit_man_flat <- pk.calc.half.life(
      conc = c(2, 2, 0.2),
      time = c(1, 2, 3),
      lloq = 0.5,
      hl_method = "tobit",
      manually.selected.points = TRUE
    ),
    class = "pknca_warning_tobit_no_variability"
  )
  expect_true(is.na(res_tobit_man_flat$half.life))

  # Direct degenerate checks for fit_half_life() and fit_half_life_tobit()
  expect_no_warning(
    fit_tied_ll <- PKNCA:::fit_half_life(
      data = data.frame(log_conc = log(c(2, 1)), time = c(1, 1)),
      tlast = 1
    )
  )
  expect_identical(fit_tied_ll$adj.r.squared, NA_real_)
  expect_identical(fit_tied_ll$lambda.z.corrxy, NA_real_)

  expect_no_warning(
    fit_flat_ll <- PKNCA:::fit_half_life(
      data = data.frame(log_conc = log(c(2, 2, 2)), time = c(1, 2, 3)),
      tlast = 3
    )
  )
  expect_identical(fit_flat_ll$lambda.z.corrxy, NA_real_)

  expect_no_warning(
    fit_empty_tobit <- PKNCA:::fit_half_life_tobit(
      data = data.frame(
        log_conc = numeric(0),
        time = numeric(0),
        log_lloq = numeric(0),
        mask_blq = logical(0)
      ),
      tlast = NA_real_,
      warn_degenerate = FALSE
    )
  )
  expect_true(is.na(fit_empty_tobit$lambda.z))

  expect_no_warning(
    fit_flat_tobit <- PKNCA:::fit_half_life_tobit(
      data = data.frame(
        log_conc = log(c(2, 2, 2)),
        time = c(1, 2, 3),
        log_lloq = log(c(0.5, 0.5, 0.5)),
        mask_blq = c(FALSE, FALSE, FALSE)
      ),
      tlast = 3,
      warn_degenerate = FALSE
    )
  )
  expect_true(is.na(fit_flat_tobit$lambda.z))

  expect_no_warning(
    fit_tied_tobit <- PKNCA:::fit_half_life_tobit(
      data = data.frame(
        log_conc = log(c(4, 2)),
        time = c(1, 1),
        log_lloq = log(c(0.5, 0.5)),
        mask_blq = c(FALSE, FALSE)
      ),
      tlast = 1,
      warn_degenerate = FALSE
    )
  )
  expect_true(is.na(fit_tied_tobit$lambda.z))

  expect_error(
    PKNCA:::fit_half_life_tobit(
      data = data.frame(
        log_conc = log(c(4, 2)),
        time = c(1, 2),
        log_lloq = log(c(0.5, 0.5)),
        mask_blq = c(FALSE, FALSE)
      ),
      tlast = 2,
      warn_degenerate = NA
    )
  )
})

test_that("half-life end-of-infusion boundary is invariant to interval start rounding", {
  starts <- c(0, 0.1, 0.3, 24, 24.1, 168.7)
  durs <- c(0.1, 0.2, 0.5, 1 / 3)
  rel_post <- c(0, 1, 2, 4, 8)
  conc <- 100 * exp(-0.2 * rel_post)

  for (dur in durs) {
    ref_df <- NULL
    for (st in starts) {
      rel_times <- dur + rel_post
      d_conc <- data.frame(
        ID = 1,
        time = st + rel_times,
        conc = conc,
        include_hl = rep(TRUE, length(rel_times))
      )
      d_dose <- data.frame(
        ID = 1,
        time = st,
        dose = 100,
        duration = dur,
        route = "intravascular"
      )
      iv <- data.frame(
        start = st,
        end = st + dur + 8,
        half.life = TRUE,
        ceoi = TRUE
      )
      o_dose <- PKNCAdose(
        d_dose,
        dose ~ time | ID,
        route = "route",
        duration = "duration"
      )
      o_data_auto <- PKNCAdata(
        PKNCAconc(d_conc[, c("ID", "time", "conc")], conc ~ time | ID),
        o_dose,
        intervals = iv,
        options = list(allow.tmax.in.half.life = TRUE, progress = FALSE)
      )
      res_auto <- pk.nca(o_data_auto)
      df_auto <- as.data.frame(res_auto)
      label <- sprintf("start=%g dur=%.5f", st, dur)

      expect_equal(
        df_auto$PPORRES[df_auto$PPTESTCD == "lambda.z.n.points"],
        4,
        info = label
      )
      expect_equal(
        df_auto$PPORRES[df_auto$PPTESTCD == "lambda.z.time.first"],
        dur + 1,
        tolerance = 1e-12,
        info = label
      )
      expect_equal(
        df_auto$PPORRES[df_auto$PPTESTCD == "lambda.z.time.last"],
        dur + 8,
        tolerance = 1e-12,
        info = label
      )
      expect_equal(
        df_auto$PPORRES[df_auto$PPTESTCD == "half.life"],
        log(2) / 0.2,
        tolerance = 1e-12,
        info = label
      )
      expect_equal(
        df_auto$PPORRES[df_auto$PPTESTCD == "ceoi"],
        100,
        info = label
      )
      expect_identical(
        get_halflife_points(res_auto),
        c(FALSE, TRUE, TRUE, TRUE, TRUE)
      )
      if (st == 0) {
        ref_df <- df_auto
      } else {
        expect_equal(
          df_auto$PPORRES,
          ref_df$PPORRES,
          tolerance = 1e-12,
          info = label
        )
      }

      o_data_man <- PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | ID, include_half.life = "include_hl"),
        o_dose,
        intervals = iv,
        options = list(allow.tmax.in.half.life = TRUE, progress = FALSE)
      )
      expect_error(
        pk.nca(o_data_man),
        class = "pknca_error_halflife_manual_before_end_of_dose",
        info = label
      )
    }
  }
})

test_that("half-life spanning infusion, Tobit EOI, and min.hl.start.time resist shift rounding", {
  rel_post <- c(0, 1, 2, 4, 8)
  conc <- 100 * exp(-0.2 * rel_post)

  # Spanning infusion starting before interval start
  for (st_dose in c(0, 0.1, 24, 168.7)) {
    iv_start <- st_dose + 0.1
    dur <- 0.3
    d_conc <- data.frame(ID = 1, time = st_dose + dur + rel_post, conc = conc)
    d_dose <- data.frame(
      ID = 1, time = st_dose, dose = 100, duration = dur, route = "intravascular"
    )
    o_data <- PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID),
      PKNCAdose(d_dose, dose ~ time | ID, route = "route", duration = "duration"),
      intervals = data.frame(start = iv_start, end = Inf, half.life = TRUE),
      options = list(allow.tmax.in.half.life = TRUE, progress = FALSE)
    )
    df <- as.data.frame(pk.nca(o_data))
    expect_equal(df$PPORRES[df$PPTESTCD == "lambda.z.n.points"], 4)
    expect_equal(
      df$PPORRES[df$PPTESTCD == "lambda.z.time.first"],
      1.2,
      tolerance = 1e-12
    )
  }

  # Tobit half-life at EOI with shifted start
  conc_tobit <- c(100, 100 * exp(-0.2 * c(1, 2, 4)), 0)
  for (st in c(0, 0.1, 24, 168.7)) {
    d_conc <- data.frame(
      ID = 1, time = st + 0.2 + rel_post, conc = conc_tobit, lloq = 25
    )
    d_dose <- data.frame(
      ID = 1, time = st, dose = 100, duration = 0.2, route = "intravascular"
    )
    o_data <- PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID, lloq = "lloq"),
      PKNCAdose(d_dose, dose ~ time | ID, route = "route", duration = "duration"),
      intervals = data.frame(start = st, end = Inf, half.life = TRUE),
      options = list(
        hl_method = "tobit",
        allow.tmax.in.half.life = TRUE,
        progress = FALSE
      )
    )
    df <- as.data.frame(pk.nca(o_data))
    expect_equal(df$PPORRES[df$PPTESTCD == "lambda.z.n.points"], 4)
    expect_equal(
      df$PPORRES[df$PPTESTCD == "lambda.z.time.first"],
      1.2,
      tolerance = 1e-12
    )
  }

  # min.hl.start.time = 0.2 with shifted start where (start + 0.2) - start < 0.2
  rel_min <- c(0, 0.2, 1, 2, 4)
  conc_min <- c(50, 100 * exp(-0.2 * c(0.2, 1, 2, 4)))
  for (st in c(0, 24, 168.7)) {
    d_conc <- data.frame(ID = 1, time = st + rel_min, conc = conc_min)
    d_dose <- data.frame(
      ID = 1, time = st, dose = 100, duration = 0, route = "extravascular"
    )
    o_data <- PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID),
      PKNCAdose(d_dose, dose ~ time | ID, route = "route", duration = "duration"),
      intervals = data.frame(start = st, end = st + 4, half.life = TRUE),
      options = list(
        min.hl.start.time = 0.2,
        allow.tmax.in.half.life = TRUE,
        progress = FALSE
      )
    )
    df <- as.data.frame(pk.nca(o_data))
    expect_equal(df$PPORRES[df$PPTESTCD == "lambda.z.n.points"], 4)
    expect_equal(
      df$PPORRES[df$PPTESTCD == "lambda.z.time.first"],
      0.2,
      tolerance = 1e-12
    )
  }

  # Direct call with shifted time vs tmax and tlast (Tobit)
  t_shift_hi <- c(0.1 + 0.2, 1.1, 2.1, 4.1) - 0.1
  c_shift <- 100 * exp(-0.2 * c(0.2, 1, 2, 4))
  res_no_tmax <- pk.calc.half.life(
    conc = c_shift, time = t_shift_hi, tmax = 0.2,
    allow.tmax.in.half.life = FALSE
  )
  expect_equal(res_no_tmax$lambda.z.n.points, 3)

  t_shift_lo <- c(24 + 0.2, 25, 26, 28) - 24
  res_with_tmax <- pk.calc.half.life(
    conc = c_shift, time = t_shift_lo, tmax = 0.2,
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_with_tmax$lambda.z.n.points, 4)

  res_tobit_tlast <- pk.calc.half.life(
    conc = c(100, 50, 25, 0),
    time = c(0.1 + 0.2, 1.1, 2.1, 4.1) - 0.1,
    tlast = 2.0,
    lloq = 10,
    hl_method = "tobit",
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_tobit_tlast$lambda.z.n.points, 4)
  expect_false(is.na(res_tobit_tlast$adj.tobit.residual))
})

test_that("filter_hl_after_dose and filter_hl_candidates handle degenerate inputs", {
  empty_df <- data.frame(conc = numeric(0), time = numeric(0))
  expect_equal(
    nrow(PKNCA:::filter_hl_after_dose(empty_df, time.dose = 0, duration.dose = 0.2)),
    0L
  )
  single_eoi <- data.frame(conc = 100, time = (0.1 + 0.2) - 0.1)
  expect_equal(
    nrow(PKNCA:::filter_hl_after_dose(single_eoi, time.dose = 0, duration.dose = 0.2)),
    0L
  )
  expect_error(
    PKNCA:::filter_hl_after_dose(
      single_eoi,
      time.dose = 0,
      duration.dose = 0.2,
      manually.selected.points = TRUE
    ),
    class = "pknca_error_halflife_manual_before_end_of_dose"
  )
  expect_equal(
    nrow(PKNCA:::filter_hl_after_dose(single_eoi, time.dose = NA_real_, duration.dose = 0.2)),
    1L
  )
  expect_equal(
    nrow(PKNCA:::filter_hl_candidates(empty_df, tmax = 0, allow.tmax.in.half.life = TRUE, min.hl.start.time = 0)),
    0L
  )
  expect_equal(
    nrow(PKNCA:::filter_hl_candidates(single_eoi, tmax = NA_real_, allow.tmax.in.half.life = TRUE, min.hl.start.time = 0)),
    0L
  )

  # Exact match wins: a distinct sample 1e-9 after the dose end or tmax is kept
  two_near <- data.frame(
    conc = c(100, 90, 50, 25, 12.5),
    time = c(0, 1e-9, 1, 2, 4)
  )
  kept_after_dose <- PKNCA:::filter_hl_after_dose(
    two_near,
    time.dose = 0,
    duration.dose = 0
  )
  expect_equal(kept_after_dose$time, c(1e-9, 1, 2, 4))
  kept_after_tmax <- PKNCA:::filter_hl_candidates(
    two_near,
    tmax = 0,
    allow.tmax.in.half.life = FALSE,
    min.hl.start.time = 0
  )
  expect_equal(kept_after_tmax$time, c(1e-9, 1, 2, 4))
  # A zero concentration at exact t = 0 does not let 1e-9 snap to time.dose = 0
  res_blq_exact <- pk.calc.half.life(
    conc = c(0, 100, 50, 25, 12.5),
    time = c(0, 1e-9, 1, 2, 4),
    time.dose = 0,
    duration.dose = 0,
    allow.tmax.in.half.life = TRUE
  )
  expect_equal(res_blq_exact$lambda.z.n.points, 4)
  expect_equal(res_blq_exact$lambda.z.time.first, 1e-9)
})

test_that("get_halflife_points snaps sparse replicates per subject at interval end and infusion end", {
  d_sp_exact <- data.frame(
    id = 1:15,
    time = c(
      rep(0.1, 3),
      rep(0.1 + 0.2, 3),
      rep(1, 3),
      rep(2, 3),
      rep(4, 3)
    ),
    conc = c(
      1, 2, 3,
      90, 100, 110,
      54, 60, 66,
      32, 36, 40,
      11, 13, 15
    )
  )
  d_sp_noisy <- d_sp_exact
  d_sp_noisy$time[4:5] <- 0.3
  d_sp_noisy$time[15] <- 4 + 1e-12
  ds_sp <- data.frame(
    id = 1:15, time = 0.1, dose = 100, duration = 0.2, route = "intravascular"
  )
  iv_sp <- data.frame(start = 0.1, end = 4, half.life = TRUE)
  res_exact <- pk.nca(PKNCAdata(
    PKNCAconc(d_sp_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_sp, dose ~ time | id, route = "route", duration = "duration"),
    intervals = iv_sp,
    options = list(progress = FALSE)
  ))
  res_noisy <- pk.nca(PKNCAdata(
    PKNCAconc(d_sp_noisy, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_sp, dose ~ time | id, route = "route", duration = "duration"),
    intervals = iv_sp,
    options = list(progress = FALSE)
  ))
  pts_exact <- get_halflife_points(res_exact)
  pts_noisy <- get_halflife_points(res_noisy)
  expect_identical(pts_noisy, pts_exact)
  expect_identical(pts_noisy, c(rep(FALSE, 6), rep(TRUE, 9)))
})

test_that("get_halflife_points() omits Tobit BLQ observations without an LLOQ", {
  # Interior BLQ observation without LLOQ, plus terminal BLQ with LLOQ
  d1 <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 10, 12, 16, 24),
    conc = c(0, 10, 8, 5.5, 2.6, 0, 1.2, 0.55, 0),
    lloq = c(0.1, 0.1, 0.1, 0.1, 0.1, NA_real_, 0.1, 0.1, 0.1)
  )
  o1 <- PKNCAdata(
    PKNCAconc(d1, conc ~ time | ID, lloq = "lloq"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", conc.blq = "keep", progress = FALSE)
  )
  expect_warning(
    r1 <- pk.nca(o1),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  df1 <- as.data.frame(r1)
  expected1 <- c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, TRUE, TRUE)
  expect_no_warning(pts1_res <- get_halflife_points(r1))
  expect_equal(pts1_res, expected1)
  expect_equal(
    sum(pts1_res),
    df1$PPORRES[df1$PPTESTCD == "lambda.z.n.points"]
  )
  expect_warning(
    pts1_data <- get_halflife_points(o1),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  expect_equal(pts1_data, expected1)

  # Interior BLQ observation without LLOQ, no terminal BLQ
  d2 <- data.frame(
    ID = 1,
    time = 0:5,
    conc = c(0, 16, 8, 0, 2, 1),
    lloq = c(1, 1, 1, NA_real_, 1, 1)
  )
  o2 <- PKNCAdata(
    PKNCAconc(d2, conc ~ time | ID, lloq = "lloq"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", progress = FALSE)
  )
  expect_warning(
    r2 <- pk.nca(o2),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  df2 <- as.data.frame(r2)
  expected2 <- c(FALSE, FALSE, TRUE, FALSE, TRUE, TRUE)
  expect_no_warning(pts2_res <- get_halflife_points(r2))
  expect_equal(pts2_res, expected2)
  expect_equal(
    sum(pts2_res),
    df2$PPORRES[df2$PPTESTCD == "lambda.z.n.points"]
  )
  expect_warning(
    pts2_data <- get_halflife_points(o2),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  expect_equal(pts2_data, expected2)

  # Manual selection with an interior BLQ observation missing LLOQ
  d_man <- d2
  d_man$incl <- c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE)
  o_man <- PKNCAdata(
    PKNCAconc(d_man, conc ~ time | ID, lloq = "lloq", include_half.life = "incl"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", progress = FALSE)
  )
  expect_warning(
    r_man <- pk.nca(o_man),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  df_man <- as.data.frame(r_man)
  expected_man <- c(FALSE, TRUE, TRUE, FALSE, TRUE, TRUE)
  expect_no_warning(pts_man <- get_halflife_points(r_man))
  expect_equal(pts_man, expected_man)
  expect_equal(
    sum(pts_man),
    df_man$PPORRES[df_man$PPTESTCD == "lambda.z.n.points"]
  )

  # Sparse PK with an interior BLQ time whose samples lack LLOQ
  d_sp <- data.frame(
    ID = seq_len(12),
    time = rep(0:5, each = 2),
    conc = rep(c(0, 16, 8, 0, 2, 1), each = 2),
    lloq = rep(c(1, 1, 1, NA_real_, 1, 1), each = 2)
  )
  o_sp <- PKNCAdata(
    PKNCAconc(d_sp, conc ~ time | ID, sparse = TRUE, lloq = "lloq"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit", progress = FALSE)
  )
  expect_warning(
    r_sp <- pk.nca(o_sp),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation"
  )
  expected_sp <- rep(c(FALSE, FALSE, TRUE, FALSE, TRUE, TRUE), each = 2)
  expect_no_warning(pts_sp <- get_halflife_points(r_sp))
  expect_equal(pts_sp, expected_sp)
})

test_that("get_halflife_points() count equals lambda.z.n.points over random Tobit profiles with BLQ", {
  set.seed(149)
  times <- c(0, 0.5, 1, 2, 4, 6, 8, 12, 16, 24)
  n_profiles <- 40L
  n_with_blq <- 0L
  n_with_interior_na_lloq_blq <- 0L

  for (i in seq_len(n_profiles)) {
    k_el <- stats::runif(1, min = 0.08, max = 0.25)
    c_peak <- stats::runif(1, min = 8, max = 25)
    conc_true <- c_peak * exp(-k_el * pmax(times - 1, 0))
    conc <- conc_true * exp(stats::rnorm(length(times), sd = 0.08))
    conc[1] <- 0
    conc[2] <- c_peak * stats::runif(1, min = 0.4, max = 0.8)

    lloq_val <- stats::runif(1, min = 0.3, max = 1.5)
    lloq <- rep(lloq_val, length(times))
    # Censor values below LLOQ (either 0 or positive < LLOQ)
    below <- conc < lloq_val
    conc[below] <- ifelse(stats::runif(sum(below)) < 0.8, 0, conc[below])
    # Inject interior BLQ points and missing LLOQs on both BLQ and measured rows
    blq_idx <- sample(4:9, size = sample(1:2, 1))
    conc[blq_idx] <- 0
    na_lloq_idx <- sample(seq_along(times), size = sample(1:3, 1))
    lloq[na_lloq_idx] <- NA_real_
    if (i %% 3L == 0L) {
      # Ensure an interior BLQ without LLOQ occurs regularly
      mid_idx <- sample(5:8, size = 1)
      conc[mid_idx] <- 0
      lloq[mid_idx] <- NA_real_
    }
    if (i %% 5L == 0L) {
      conc[sample(3:9, size = 1)] <- NA_real_
    }

    d <- data.frame(ID = 1L, time = times, conc = conc, lloq = lloq)
    o_conc <- PKNCAconc(d, conc ~ time | ID, lloq = "lloq")
    o_dose <-
      if (i %% 4L == 0L) {
        PKNCAdose(
          data.frame(ID = 1L, dose = 100, time = 0, duration = 1),
          dose ~ time | ID,
          route = "intravascular",
          duration = "duration"
        )
      } else if (i %% 4L == 1L) {
        PKNCAdose(data.frame(ID = 1L, dose = 100, time = 0), dose ~ time | ID)
      } else {
        NULL
      }
    opts <- list(
      hl_method = "tobit",
      allow.tmax.in.half.life = (i %% 2L == 0L),
      min.hl.start.time = if (i %% 6L == 0L) 2 else 0,
      progress = FALSE
    )
    ivl <- data.frame(start = 0, end = Inf, half.life = TRUE)
    o_data <-
      if (is.null(o_dose)) {
        PKNCAdata(o_conc, intervals = ivl, options = opts)
      } else {
        PKNCAdata(o_conc, o_dose, intervals = ivl, options = opts)
      }
    o_nca <- suppressWarnings(pk.nca(o_data))
    res_df <- as.data.frame(o_nca)
    hl <- res_df$PPORRES[res_df$PPTESTCD == "half.life"]
    n_pts <- res_df$PPORRES[res_df$PPTESTCD == "lambda.z.n.points"]
    n_blq <- res_df$PPORRES[res_df$PPTESTCD == "lambda.z.n.points.blq"]
    t_first <- res_df$PPORRES[res_df$PPTESTCD == "lambda.z.time.first"]
    t_last <- res_df$PPORRES[res_df$PPTESTCD == "lambda.z.time.last"]

    expect_no_warning(pts <- get_halflife_points(o_nca))
    if (is.na(hl)) {
      expect_equal(pts, rep(FALSE, nrow(d)))
    } else {
      expect_equal(sum(pts), n_pts)
      expect_equal(sum(pts & !is.na(d$lloq) & d$conc < d$lloq), n_blq)
      expect_false(any(pts & is.na(d$conc)))
      expect_false(any(pts & is.na(d$lloq) & d$conc <= 0))
      if (n_blq > 0) {
        n_with_blq <- n_with_blq + 1L
      }
      has_interior_drop <- any(
        !is.na(d$conc) & d$conc <= 0 & is.na(d$lloq) &
          d$time > t_first & d$time < t_last
      )
      if (has_interior_drop) {
        n_with_interior_na_lloq_blq <- n_with_interior_na_lloq_blq + 1L
      }
    }
  }
  expect_gte(n_with_blq, 10L)
  expect_gte(n_with_interior_na_lloq_blq, 5L)
})

test_that("hl_fit_points() and warn_tobit_blq_na_lloq() handle degenerate Tobit inputs", {
  # Empty input
  pts_empty <- PKNCA:::hl_fit_points(
    conc = numeric(0), time = numeric(0), lloq = 0.1, is_tobit = TRUE,
    time.dose = NULL, duration.dose = 0, manual_selection = FALSE,
    check = FALSE
  )
  expect_equal(nrow(pts_empty$data_tobit), 0L)
  expect_equal(nrow(pts_empty$tobit_dropped), 0L)

  # All-NA concentrations
  pts_na <- PKNCA:::hl_fit_points(
    conc = c(NA_real_, NA_real_), time = c(1, 2), lloq = c(0.1, NA_real_),
    is_tobit = TRUE, time.dose = NULL, duration.dose = 0,
    manual_selection = FALSE, check = FALSE
  )
  expect_equal(nrow(pts_na$data_tobit), 0L)
  expect_equal(nrow(pts_na$tobit_dropped), 0L)

  # Single BLQ point with NA lloq is moved to tobit_dropped
  pts_one_blq <- PKNCA:::hl_fit_points(
    conc = 0, time = 1, lloq = NA_real_, is_tobit = TRUE,
    time.dose = NULL, duration.dose = 0, manual_selection = FALSE,
    check = FALSE
  )
  expect_equal(nrow(pts_one_blq$data_tobit), 0L)
  expect_equal(nrow(pts_one_blq$tobit_dropped), 1L)
  expect_equal(pts_one_blq$tobit_dropped$idx, 1L)

  # Single measured point with NA lloq stays in data_tobit as above-LLOQ
  pts_one_meas <- PKNCA:::hl_fit_points(
    conc = 5, time = 1, lloq = NA_real_, is_tobit = TRUE,
    time.dose = NULL, duration.dose = 0, manual_selection = FALSE,
    check = FALSE
  )
  expect_equal(nrow(pts_one_meas$data_tobit), 1L)
  expect_false(pts_one_meas$data_tobit$mask_blq)
  expect_equal(nrow(pts_one_meas$tobit_dropped), 0L)

  # Warning helper: 0 is silent; 1 and 2 warn with singular/plural wording
  expect_no_warning(PKNCA:::warn_tobit_blq_na_lloq(0L))
  expect_warning(
    PKNCA:::warn_tobit_blq_na_lloq(1L),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 1 BLQ observation without an LLOQ out of the Tobit half-life fit"
  )
  expect_warning(
    PKNCA:::warn_tobit_blq_na_lloq(2L),
    class = "pknca_warning_tobit_lloq_na",
    regexp = "Leaving 2 BLQ observations without an LLOQ out of the Tobit half-life fit"
  )
})

test_that("pknca_warning_tobit_no_convergence fires only for chosen fit or once when no fit is chosen", {
  conc_tobit <- c(10, 8, 6.5, 5, 4, 3.3, 0)
  time_tobit <- 0:6

  # Reference fit with ample iterations (converges cleanly on every window)
  expect_no_warning(
    res_max500 <- pk.calc.half.life(
      conc = conc_tobit,
      time = time_tobit,
      tmax = 0,
      hl_method = "tobit",
      lloq = 1
    )
  )

  # maxit = 10: two unchosen candidate windows fail to converge, while the
  # chosen window (t = 1..6) converges -> zero warnings, identical result
  out_max10 <- collect_warnings(
    pk.calc.half.life(
      conc = conc_tobit,
      time = time_tobit,
      tmax = 0,
      hl_method = "tobit",
      lloq = 1,
      tobit_optim_control = list(maxit = 10)
    )
  )
  expect_identical(tss_test_warning_classes(out_max10), character(0))
  expect_equal(out_max10$value, res_max500, tolerance = 1e-12)
  expect_equal(out_max10$value$lambda.z.n.points, 6L)
  expect_equal(out_max10$value$lambda.z.time.first, 1)
  expect_equal(out_max10$value$lambda.z.time.last, 6)
  expect_equal(out_max10$value$lambda.z.n.points.blq, 1L)
  expect_null(attr(out_max10$value, "exclude"))

  # maxit = 1: all 3 candidate windows fail to converge so no fit is chosen ->
  # exactly one pknca_warning_tobit_no_convergence warning, unchanged NA result
  out_max1 <- collect_warnings(
    pk.calc.half.life(
      conc = conc_tobit,
      time = time_tobit,
      tmax = 0,
      hl_method = "tobit",
      lloq = 1,
      tobit_optim_control = list(maxit = 1)
    )
  )
  expect_identical(
    tss_test_warning_classes(out_max1),
    "pknca_warning_tobit_no_convergence"
  )
  expect_identical(
    conditionMessage(out_max1$warnings[[1L]]),
    "Tobit half-life optimization did not converge (code 1)"
  )
  expected_na <- data.frame(
    lambda.z = NA_real_,
    lambda.z.time.first = NA_real_,
    lambda.z.time.last = NA_real_,
    lambda.z.n.points = NA_integer_,
    lambda.z.n.points.blq = NA_integer_,
    clast.pred = NA_real_,
    half.life = NA_real_,
    span.ratio = NA_real_,
    tobit.residual = NA_real_,
    adj.tobit.residual = NA_real_,
    tlast = 5
  )
  attr(expected_na, "exclude") <- paste0(
    "No valid terminal phase: ",
    "no span with lambda.z > 0 within the ",
    "adjusted Tobit residual tolerance of the best fit"
  )
  expect_equal(out_max1$value, expected_na)

  # Through pk.nca(): maxit = 10 gives 0 warnings and matches maxit = 500;
  # maxit = 1 gives exactly 1 pknca_warning_tobit_no_convergence warning
  dd_tobit <- data.frame(
    subject = 1L,
    time = time_tobit,
    conc = conc_tobit
  )
  expect_no_warning(
    nca_max500 <- pk.nca(
      PKNCAdata(
        PKNCAconc(dd_tobit, conc ~ time | subject, lloq = 1),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
        options = list(hl_method = "tobit")
      )
    )
  )
  out_nca_max10 <- collect_warnings(
    pk.nca(
      PKNCAdata(
        PKNCAconc(dd_tobit, conc ~ time | subject, lloq = 1),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
        options = list(
          hl_method = "tobit",
          tobit_optim_control = list(maxit = 10)
        )
      )
    )
  )
  expect_identical(tss_test_warning_classes(out_nca_max10), character(0))
  expect_equal(
    as.data.frame(out_nca_max10$value),
    as.data.frame(nca_max500),
    tolerance = 1e-12
  )

  out_nca_max1 <- collect_warnings(
    pk.nca(
      PKNCAdata(
        PKNCAconc(dd_tobit, conc ~ time | subject, lloq = 1),
        intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
        options = list(
          hl_method = "tobit",
          tobit_optim_control = list(maxit = 1)
        )
      )
    )
  )
  expect_identical(
    tss_test_warning_classes(out_nca_max1),
    "pknca_warning_tobit_no_convergence"
  )
  res_nca_max1 <- as.data.frame(out_nca_max1$value)
  hl_row_max1 <- res_nca_max1[res_nca_max1$PPTESTCD == "half.life", ]
  expect_true(is.na(hl_row_max1$PPORRES))
  expect_identical(hl_row_max1$exclude, attr(expected_na, "exclude"))

  # Direct fit_half_life_tobit() warn_convergence flag and attribute
  d_sub <- data.frame(
    log_conc = c(log(c(6.5, 5, 4, 3.3)), -Inf),
    time = 2:6,
    log_lloq = rep(log(1), 5),
    mask_blq = c(FALSE, FALSE, FALSE, FALSE, TRUE)
  )
  expect_no_warning(
    fit_silent <- PKNCA:::fit_half_life_tobit(
      data = d_sub,
      tlast = 5,
      optim_control = list(maxit = 1),
      warn_convergence = FALSE
    )
  )
  expect_true(is.na(fit_silent$lambda.z))
  expect_identical(attr(fit_silent, "tobit_no_convergence", exact = TRUE), 1L)

  expect_error(
    PKNCA:::fit_half_life_tobit(
      data = d_sub,
      tlast = 5,
      warn_convergence = NA
    )
  )

  # Helper pluralization for single vs multiple distinct convergence codes
  out_single_code <- collect_warnings(
    PKNCA:::warn_tobit_no_convergence(c(1L, 1L))
  )
  expect_identical(
    tss_test_warning_classes(out_single_code),
    "pknca_warning_tobit_no_convergence"
  )
  expect_identical(
    conditionMessage(out_single_code$warnings[[1L]]),
    "Tobit half-life optimization did not converge (code 1)"
  )
  out_multi_code <- collect_warnings(
    PKNCA:::warn_tobit_no_convergence(c(1L, 10L))
  )
  expect_identical(
    tss_test_warning_classes(out_multi_code),
    "pknca_warning_tobit_no_convergence"
  )
  expect_identical(
    conditionMessage(out_multi_code$warnings[[1L]]),
    "Tobit half-life optimization did not converge (codes 1, 10)"
  )

  # Degenerate inputs (empty, all-NA, single point) with maxit = 1 warn only
  # too-few-points, never pknca_warning_tobit_no_convergence
  out_empty <- collect_warnings(
    pk.calc.half.life(
      conc = numeric(0),
      time = numeric(0),
      hl_method = "tobit",
      lloq = numeric(0),
      tobit_optim_control = list(maxit = 1),
      check = FALSE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_empty),
    "pknca_warning_halflife_too_few_points_tobit"
  )
  out_na <- collect_warnings(
    pk.calc.half.life(
      conc = c(NA_real_, NA_real_),
      time = c(0, 1),
      hl_method = "tobit",
      lloq = 1,
      tobit_optim_control = list(maxit = 1),
      check = FALSE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_na),
    "pknca_warning_halflife_too_few_points_tobit"
  )
  out_single <- collect_warnings(
    pk.calc.half.life(
      conc = 5,
      time = 1,
      hl_method = "tobit",
      lloq = 1,
      tobit_optim_control = list(maxit = 1),
      allow.tmax.in.half.life = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_single),
    "pknca_warning_halflife_too_few_points_tobit"
  )
})

test_that("shared half-life selection handles both methods, ties, and degenerate inputs", {
  # hl_counted_rows() counts all rows for log-linear and above-LLOQ for Tobit
  d_empty <- data.frame(time = numeric(0), mask_blq = logical(0))
  expect_identical(PKNCA:::hl_counted_rows(d_empty, FALSE), logical(0))
  expect_identical(PKNCA:::hl_counted_rows(d_empty, TRUE), logical(0))
  d_mix <- data.frame(time = 1:3, mask_blq = c(FALSE, TRUE, FALSE))
  expect_identical(
    PKNCA:::hl_counted_rows(d_mix, FALSE),
    c(TRUE, TRUE, TRUE)
  )
  expect_identical(
    PKNCA:::hl_counted_rows(d_mix, TRUE),
    c(TRUE, FALSE, TRUE)
  )

  # Exact exponential decay ties all candidate spans; both methods pick the
  # largest window (5 points for log-linear and 5 above-LLOQ + 1 BLQ for Tobit)
  t_tie <- c(0, 1, 2, 4, 6, 8, 10)
  c_tie <- c(0, 100, 100 * exp(-0.2 * (t_tie[-c(1, 2)] - 1)))
  c_tie_blq <- c(0, 100, 100 * exp(-0.2 * c(1, 3, 5, 7)), 0)
  for (min_pts in c(2L, 3L)) {
    res_ll <- pk.calc.half.life(
      conc = c_tie, time = t_tie,
      hl_method = "log-linear", min.hl.points = min_pts
    )
    expect_equal(res_ll$lambda.z, 0.2, tolerance = 1e-12)
    expect_identical(res_ll$lambda.z.n.points, 5L)
    expect_null(attr(res_ll, "exclude"))

    res_tb <- pk.calc.half.life(
      conc = c_tie_blq, time = t_tie, lloq = 20,
      hl_method = "tobit", min.hl.points = min_pts
    )
    expect_equal(res_tb$lambda.z, 0.2, tolerance = 1e-12)
    expect_equal(res_tb$tobit.residual, 0, tolerance = 1e-12)
    expect_identical(res_tb$lambda.z.n.points, 5L)
    expect_identical(res_tb$lambda.z.n.points.blq, 1L)
    expect_null(attr(res_tb, "exclude"))
  }

  # Manual selection warning ordering and classes on empty / degenerate inputs
  out_ll_empty <- collect_warnings(
    pk.calc.half.life(
      conc = c(0, 0), time = c(1, 2),
      hl_method = "log-linear", manually.selected.points = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_ll_empty),
    "pknca_warning_no_halflife_data"
  )
  expect_identical(
    attr(out_ll_empty$value, "exclude"),
    "No data to manually fit for half-life (all concentrations may be 0 or excluded)"
  )
  expect_identical(
    attr(out_ll_empty$value, "method"),
    "Lambda z: Manual selection"
  )

  out_tb_empty <- collect_warnings(
    pk.calc.half.life(
      conc = c(0, 0), time = c(1, 2), lloq = c(NA_real_, NA_real_),
      hl_method = "tobit", manually.selected.points = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_tb_empty),
    c("pknca_warning_tobit_lloq_na", "pknca_warning_no_halflife_data_tobit")
  )
  expect_identical(
    attr(out_tb_empty$value, "exclude"),
    "No data to manually fit for half-life (all concentrations may be 0 or excluded)"
  )

  # Single-point and all-NA degenerate inputs for log-linear automatic mode
  out_ll_single <- collect_warnings(
    pk.calc.half.life(
      conc = 5, time = 1,
      hl_method = "log-linear", allow.tmax.in.half.life = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_ll_single),
    "pknca_warning_halflife_too_few_points"
  )
  out_ll_na <- collect_warnings(
    pk.calc.half.life(
      conc = c(NA_real_, NA_real_), time = c(0, 1),
      hl_method = "log-linear", check = FALSE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_ll_na),
    "pknca_warning_halflife_too_few_points"
  )
})

test_that("no-data and 2-point half-life warnings carry no call", {
  # Direct pk.calc.half.life() calls
  out_ll_empty <- collect_warnings(
    pk.calc.half.life(
      conc = c(0, 0), time = c(1, 2),
      hl_method = "log-linear", manually.selected.points = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_ll_empty),
    "pknca_warning_no_halflife_data"
  )
  expect_null(conditionCall(out_ll_empty$warnings[[1L]]))

  out_tb_empty <- collect_warnings(
    pk.calc.half.life(
      conc = c(0, 0), time = c(1, 2), lloq = c(NA_real_, NA_real_),
      hl_method = "tobit", manually.selected.points = TRUE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_tb_empty),
    c("pknca_warning_tobit_lloq_na", "pknca_warning_no_halflife_data_tobit")
  )
  expect_identical(
    as.character(conditionCall(out_tb_empty$warnings[[1L]])[[1L]]),
    "pk.calc.half.life"
  )
  expect_null(conditionCall(out_tb_empty$warnings[[2L]]))

  out_2pts <- collect_warnings(
    pk.calc.half.life(
      conc = c(1, 0.5), time = c(0, 1),
      min.hl.points = 2, allow.tmax.in.half.life = TRUE, check = FALSE
    )
  )
  expect_identical(
    tss_test_warning_classes(out_2pts),
    "pknca_warning_halflife_2points"
  )
  expect_null(conditionCall(out_2pts$warnings[[1L]]))

  # Through pk.nca(): none of the three dumps the internal pk.calc.half.life() call
  d_2pts <- data.frame(conc = c(1, 0.5), time = c(0, 1), subject = 1L)
  o_data_2pts <- PKNCAdata(
    PKNCAconc(d_2pts, conc ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(min.hl.points = 2, allow.tmax.in.half.life = TRUE)
  )
  out_nca_2pts <- collect_warnings(pk.nca(o_data_2pts))
  expect_identical(
    tss_test_warning_classes(out_nca_2pts),
    "pknca_warning_halflife_2points"
  )
  expect_null(conditionCall(out_nca_2pts$warnings[[1L]]))

  d_zero <- data.frame(
    conc = c(0, 0), time = c(1, 2), subject = 1L, incl = c(TRUE, TRUE)
  )
  o_data_ll_empty <- PKNCAdata(
    PKNCAconc(d_zero, conc ~ time | subject, include_half.life = "incl"),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE)
  )
  out_nca_ll_empty <- collect_warnings(pk.nca(o_data_ll_empty))
  expect_identical(
    tss_test_warning_classes(out_nca_ll_empty),
    "pknca_warning_no_halflife_data"
  )
  expect_null(conditionCall(out_nca_ll_empty$warnings[[1L]]))

  d_zero_tb <- data.frame(
    conc = c(0, 0), time = c(1, 2), subject = 1L,
    incl = c(TRUE, TRUE), lloq = c(NA_real_, NA_real_)
  )
  o_data_tb_empty <- PKNCAdata(
    PKNCAconc(
      d_zero_tb, conc ~ time | subject,
      include_half.life = "incl", lloq = "lloq"
    ),
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE),
    options = list(hl_method = "tobit")
  )
  out_nca_tb_empty <- collect_warnings(pk.nca(o_data_tb_empty))
  expect_identical(
    tss_test_warning_classes(out_nca_tb_empty),
    c("pknca_warning_tobit_lloq_na", "pknca_warning_no_halflife_data_tobit")
  )
  expect_null(conditionCall(out_nca_tb_empty$warnings[[2L]]))
})

test_that("get_halflife_points excludes post-bolus samples at rounded interval ends", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(100, 80, 60, 40, 95, 70, 50)
  expected_dense <- c(FALSE, TRUE, TRUE, TRUE, NA, NA, NA)
  expected_sparse <- rep(expected_dense, 3L)

  for (ts in vals) {
    for (td in vals) {
      for (iv_end in vals) {
        tag <- sprintf("ts=%a td=%a end=%a", ts, td, iv_end)
        d_conc <- data.frame(
          id = 1L,
          time = c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5),
          conc = conc_base
        )
        d_dose <- data.frame(id = 1L, time = c(0, td), dose = 100)
        iv <- data.frame(start = 0, end = iv_end, half.life = TRUE)
        o_dense <- PKNCAdata(
          PKNCAconc(d_conc, conc ~ time | id),
          PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
          intervals = iv
        )
        res_dense <- suppressWarnings(suppressMessages(pk.nca(o_dense)))
        expect_identical(
          get_halflife_points(res_dense),
          expected_dense,
          info = tag
        )

        d_sp <- data.frame(
          trt = "A",
          id = rep(1:3, each = 7L),
          time = rep(c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5), 3L),
          conc = c(conc_base - 1, conc_base, conc_base + 1)
        )
        o_sp <- PKNCAdata(
          PKNCAconc(d_sp, conc ~ time | trt + id, sparse = TRUE),
          PKNCAdose(
            data.frame(trt = "A", time = c(0, td), dose = 100),
            dose ~ time | trt,
            route = "intravascular"
          ),
          intervals = iv
        )
        res_sp <- suppressWarnings(suppressMessages(pk.nca(o_sp)))
        expect_identical(
          get_halflife_points(res_sp),
          expected_sparse,
          info = tag
        )
      }
    }
  }
})

test_that("Tobit half-life stops on numeric conc.na when missing concentrations exist", {
  local_pknca_options(.default = TRUE)
  cc <- c(10, 5, NA_real_, 1.25, 0.6)
  tt <- 1:5

  err_arg <- expect_error(
    pk.calc.half.life(
      cc, tt, tmax = 1, tlast = 5, hl_method = "tobit", lloq = 0.5,
      conc.na = 2.5
    ),
    class = "pknca_error_tobit_conc_na_numeric"
  )
  expect_s3_class(err_arg, "pknca_error_conc_na_numeric")
  expect_match(conditionMessage(err_arg), "conc.na = 'drop'", fixed = TRUE)

  expect_error(
    pk.calc.half.life(
      cc, tt, tmax = 1, tlast = 5, hl_method = "tobit", lloq = 0.5,
      options = list(conc.na = 2.5)
    ),
    class = "pknca_error_tobit_conc_na_numeric"
  )

  # Global conc.na option also stops when NA is present
  PKNCA.options(conc.na = 2.5)
  expect_error(
    pk.calc.half.life(
      cc, tt, tmax = 1, tlast = 5, hl_method = "tobit", lloq = 0.5
    ),
    class = "pknca_error_tobit_conc_na_numeric"
  )
  PKNCA.options(default = TRUE)

  # Without missing concentrations, numeric conc.na succeeds and matches "drop"
  cc_clean <- c(10, 5, 2.5, 1.25, 0.6)
  expect_equal(
    pk.calc.half.life(
      cc_clean, tt, tmax = 1, tlast = 5, hl_method = "tobit", lloq = 0.5,
      conc.na = 2.5
    ),
    pk.calc.half.life(
      cc_clean, tt, tmax = 1, tlast = 5, hl_method = "tobit", lloq = 0.5,
      conc.na = "drop"
    )
  )

  # check = FALSE skips conc.na handling
  expect_equal(
    pk.calc.half.life(
      cc, tt, tmax = 1, tlast = 5, hl_method = "tobit", lloq = 0.5,
      conc.na = 2.5, check = FALSE
    ),
    pk.calc.half.life(
      cc, tt, tmax = 1, tlast = 5, hl_method = "tobit", lloq = 0.5,
      conc.na = "drop", check = TRUE
    )
  )

  # Log-linear still imputes numeric conc.na
  hl_ll_drop <- pk.calc.half.life(
    cc, tt, tmax = 1, tlast = 5, hl_method = "log-linear", conc.na = "drop"
  )
  hl_ll_num <- pk.calc.half.life(
    cc, tt, tmax = 1, tlast = 5, hl_method = "log-linear", conc.na = 2.5
  )
  expect_identical(hl_ll_drop$lambda.z.n.points, 3L)
  expect_identical(hl_ll_num$lambda.z.n.points, 4L)

  # Through pk.nca(): names the failing group and interval
  d_conc <- data.frame(
    subject = c(rep(1L, 5L), rep(2L, 5L)),
    time = rep(0:4, 2L),
    conc = c(10, 5, 2.5, 1.25, 0.6, 10, 5, NA_real_, 1.25, 0.6),
    lloq = 0.5
  )
  d_dose <- data.frame(subject = c(1L, 2L), time = c(0, 0), dose = c(100, 100))
  ivl <- data.frame(start = 0, end = 4, half.life = TRUE)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject, lloq = "lloq"),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = ivl,
    options = list(hl_method = "tobit", conc.na = 2.5)
  )
  err_nca <- expect_error(
    pk.nca(o_data),
    class = "pknca_error_tobit_conc_na_numeric"
  )
  expect_s3_class(err_nca, "pknca_error_conc_na_numeric")
  expect_s3_class(err_nca, "pknca_error_interval_calculation")
  expect_match(
    conditionMessage(err_nca),
    "subject=2: Error with interval start=0, end=4:",
    fixed = TRUE
  )

  # NA excluded by exclude_half.life does not trigger the error
  d_conc_exc <- d_conc
  d_conc_exc$exc_hl <- is.na(d_conc_exc$conc)
  o_data_exc <- PKNCAdata(
    PKNCAconc(
      d_conc_exc, conc ~ time | subject,
      lloq = "lloq", exclude_half.life = "exc_hl"
    ),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = ivl,
    options = list(hl_method = "tobit", conc.na = 2.5)
  )
  res_exc <- as.data.frame(pk.nca(o_data_exc))
  expect_true(all(is.finite(res_exc$PPORRES[res_exc$PPTESTCD == "half.life"])))

  # NA at start replaced by start_conc0 does not trigger the error
  d_conc_start <- data.frame(
    subject = 1L,
    time = 0:4,
    conc = c(NA_real_, 10, 5, 2.5, 1.25),
    lloq = 0.5
  )
  o_data_start <- PKNCAdata(
    PKNCAconc(d_conc_start, conc ~ time | subject, lloq = "lloq"),
    PKNCAdose(data.frame(subject = 1L, time = 0, dose = 100), dose ~ time | subject),
    intervals = data.frame(start = 0, end = 4, half.life = TRUE),
    impute = "start_conc0",
    options = list(hl_method = "tobit", conc.na = 2.5)
  )
  res_start <- as.data.frame(pk.nca(o_data_start))
  expect_true(is.finite(res_start$PPORRES[res_start$PPTESTCD == "half.life"]))
})
