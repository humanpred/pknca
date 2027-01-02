test_that("choose_interval_method", {
  # All zeros ####
  expect_equal(
    choose_interval_method(conc = rep(0, 2), time = 1:2, method = "linear", auc.type = "AUCinf"),
    c("zero", "zero")
  )
  # Increasing, no zeros, AUCinf ####
  expect_equal(
    choose_interval_method(conc = 1:2, time = 1:2, method = "linear", auc.type = "AUCinf"),
    c("linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = 1:3, time = 1:3, method = "linear", auc.type = "AUCinf"),
    c("linear", "linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = 1:2, time = 1:2, method = "lin up/log down", auc.type = "AUCinf"),
    c("linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = 1:3, time = 1:3, method = "lin up/log down", auc.type = "AUCinf"),
    c("linear", "linear", "extrap_log")
  )
  # Increasing, no zeros, AUCall ####
  expect_equal(
    choose_interval_method(conc = 1:2, time = 1:2, method = "linear", auc.type = "AUCall"),
    c("linear", "zero")
  )
  expect_equal(
    choose_interval_method(conc = 1:3, time = 1:3, method = "linear", auc.type = "AUCall"),
    c("linear", "linear", "zero")
  )
  # Decreasing, no zeros ####
  expect_equal(
    choose_interval_method(conc = 2:1, time = 1:2, method = "linear", auc.type = "AUCinf"),
    c("linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = 3:1, time = 1:3, method = "linear", auc.type = "AUCinf"),
    c("linear", "linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = 2:1, time = 1:2, method = "lin up/log down", auc.type = "AUCinf"),
    c("log", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = 3:1, time = 1:3, method = "lin up/log down", auc.type = "AUCinf"),
    c("log", "log", "extrap_log")
  )
  # Increasing, one initial zero ####
  expect_equal(
    choose_interval_method(conc = c(0, 1:2), time = 1:3, method = "linear", auc.type = "AUCinf"),
    c("linear", "linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 1:2), time = 1:3, method = "lin up/log down", auc.type = "AUCinf"),
    c("linear", "linear", "extrap_log")
  )
  # Increasing, two initial zeros ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2), time = 1:4, method = "linear", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2), time = 1:4, method = "lin up/log down", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "extrap_log")
  )
  # Increasing and decreasing, two initial zeros ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1), time = 1:5, method = "linear", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "linear", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1), time = 1:5, method = "lin up/log down", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "log", "extrap_log")
  )
  # Increasing and decreasing, two initial zeros, one final zero, AUCinf ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0), time = 1:6, method = "linear", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "linear", "zero", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0), time = 1:6, method = "lin up/log down", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "log", "zero", "extrap_log")
  )
  # Increasing and decreasing, two initial zeros, one final zero, AUClast ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0), time = 1:6, method = "linear", auc.type = "AUClast"),
    c("zero", "linear", "linear", "linear", "zero", "zero")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0), time = 1:6, method = "lin up/log down", auc.type = "AUClast"),
    c("zero", "linear", "linear", "log", "zero", "zero")
  )
  # Increasing and decreasing, two initial zeros, one final zero, AUCall ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0), time = 1:6, method = "linear", auc.type = "AUCall"),
    c("zero", "linear", "linear", "linear", "linear", "zero")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0), time = 1:6, method = "lin up/log down", auc.type = "AUCall"),
    c("zero", "linear", "linear", "log", "linear", "zero")
  )
  # Increasing and decreasing, two initial zeros, two final zeros, AUCinf ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0, 0), time = 1:7, method = "linear", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "linear", "zero", "zero", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 1, 0, 0), time = 1:7, method = "lin up/log down", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "log", "zero", "zero", "extrap_log")
  )

  # Increasing and decreasing, two initial zeros, one middle zero, two final zeros, AUCinf ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 0, 2:1, 0, 0), time = 1:9, method = "linear", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "linear", "linear", "linear", "zero", "zero", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 0, 2:1, 0, 0), time = 1:9, method = "lin up/log down", auc.type = "AUCinf"),
    c("zero", "linear", "linear", "linear", "linear", "log", "zero", "zero", "extrap_log")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 0, 2:1, 0, 0), time = 1:9, method = "lin-log", auc.type = "AUCinf", options = list()),
    c("zero", "linear", "linear", "linear", "linear", "log", "zero", "zero", "extrap_log")
  )
  # Increasing and decreasing, two initial zeros, one middle zero, two final zeros, AUCall ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 0, 2:1, 0, 0), time = 1:9, method = "linear", auc.type = "AUCall"),
    c("zero", "linear", "linear", "linear", "linear", "linear", "linear", "zero", "zero")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 0, 2:1, 0, 0), time = 1:9, method = "lin up/log down", auc.type = "AUCall"),
    c("zero", "linear", "linear", "linear", "linear", "log", "linear", "zero", "zero")
  )
  # Increasing and decreasing, two initial zeros, one middle zero, two final zeros, AUClast ####
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 0, 2:1, 0, 0), time = 1:9, method = "linear", auc.type = "AUClast"),
    c("zero", "linear", "linear", "linear", "linear", "linear", "zero", "zero", "zero")
  )
  expect_equal(
    choose_interval_method(conc = c(0, 0, 1:2, 0, 2:1, 0, 0), time = 1:9, method = "lin up/log down", auc.type = "AUClast"),
    c("zero", "linear", "linear", "linear", "linear", "log", "zero", "zero", "zero")
  )
  # Increasing and decreasing before and after Tmax, two initial zeros, two middle zeros, two final zeros, AUClast ####
  expect_equal(
    choose_interval_method(
      conc = c(0, 0,   1,   1.5,
               1, 2.5, 0,   0,
               2, 1,   1.5, 0,
               0),
      time = 1:13, method = "linear", auc.type = "AUClast"
    ),
    c(
      "zero", "linear", "linear",
      "linear",
      "linear", "linear", "zero",
      "linear",
      "linear", "linear", "zero",
      "zero",
      "zero"
    )
  )
  expect_equal(
    choose_interval_method(
      conc = c(0, 0,   1,   1.5,
               1, 2.5, 0,   0,
               2, 1,   1.5, 0,
               0),
      time = 1:13,
      method = "lin up/log down", auc.type = "AUClast"
    ),
    c(
      "zero", "linear", "linear",
      "log",
      "linear", "linear", "zero",
      "linear",
      "log", "linear", "zero",
      "zero",
      "zero"
    )
  )
  expect_equal(
    choose_interval_method(
      conc = c(0, 0,   1,   1.5,
               1, 2.5, 0,   0,
               2, 1,   1.5, 0,
               0),
      time = 1:13,
      method = "lin-log", auc.type = "AUClast",
      options = list()
    ),
    c(
      "zero", "linear", "linear",
      "linear",
      "linear", "linear", "zero",
      "linear",
      "log", "log", "zero",
      "zero",
      "zero"
    )
  )
  # lin-log respects Tmax options; increasing and decreasing before and after Tmax, two initial zeros, two middle zeros, two final zeros, AUClast ####
  expect_equal(
    choose_interval_method(
      conc = c(0, 0,   1,   2.5,
               1, 2.5, 0,   0,
               2, 1,   1.5, 0,
               0),
      time = 1:13,
      method = "lin-log", auc.type = "AUClast",
      options = list(first.tmax = TRUE)
    ),
    c(
      "zero", "linear", "linear",
      "log",
      "log", "linear", "zero",
      "linear",
      "log", "log", "zero",
      "zero",
      "zero"
    )
  )
  expect_equal(
    choose_interval_method(
      conc = c(0, 0,   1,   2.5,
               1, 2.5, 0,   0,
               2, 1,   1.5, 0,
               0),
      time = 1:13,
      method = "lin-log", auc.type = "AUClast",
      options = list(first.tmax = FALSE)
    ),
    c(
      "zero", "linear", "linear",
      "linear",
      "linear", "linear", "zero",
      "linear",
      "log", "log", "zero",
      "zero",
      "zero"
    )
  )
  # lin-log: equal concentrations after Tmax are linear; a rise after Tmax is
  # still log (#720)
  expect_equal(
    choose_interval_method(
      conc = c(0, 10, 10, 5, 5, 8, 4),
      time = 0:6,
      method = "lin-log", auc.type = "AUClast", options = list()
    ),
    c("linear", "linear", "log", "linear", "log", "log", "zero")
  )
  # lin-log allows duplicated times (aucint with clast.pred, #720)
  expect_equal(
    choose_interval_method(
      conc = c(0, 10, 5, 4.5, 1),
      time = c(0, 1, 2, 2, 10),
      tlast = 10,
      method = "lin-log", auc.type = "AUClast", options = list()
    ),
    c("linear", "log", "log", "log", "zero")
  )
})

test_that("choose_interval_method errors when tlast is found multiple times", {
  expect_error(
    choose_interval_method(
      conc = c(1, 2, 1),
      time = c(0, 1, 1),
      method = "linear",
      auc.type = "AUClast"
    ),
    regexp = "tlast.*found multiple times"
  )
})

test_that("choose_interval_method errors when tlast is not exactly in time (floating point)", {
  # 0.1 + 0.2 != 0.3 in binary floating point, so passing tlast = 0.3 when the
  # time vector contains 0.1 + 0.2 triggers the idx_tlast length check.
  expect_error(
    choose_interval_method(
      conc = c(1, 2, 0),
      time = c(0, 0.1 + 0.2, 1),
      tlast = 0.3,
      method = "linear",
      auc.type = "AUClast"
    ),
    regexp = "tlast.*not found in time"
  )
})

test_that("choose_interval_method expected errors", {
  expect_error(choose_interval_method())
  expect_error(choose_interval_method(conc = "A"))
  expect_error(choose_interval_method(conc = 1, time = "A"))
  expect_error(choose_interval_method(conc = NA_real_, time = 1))
  expect_error(choose_interval_method(conc = 1, time = NA_real_))
  expect_error(choose_interval_method(conc = 1, time = 1:2))
  expect_error(choose_interval_method(conc = 1:2, time = 1))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2, method = c("foo", "bar")))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2, method = "foo"))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2, method = "linear"))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2, method = "linear", auc.type = c("foo", "bar")))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2, method = "linear", auc.type = "foo"))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2, method = "linear", auc.type = "AUCinf", tlast = "A"))
  expect_error(choose_interval_method(conc = 1:2, time = 1:2, method = "linear", auc.type = "AUCinf", tlast = 1:2))
})

test_that("choose_interval_method handles single-point and empty inputs", {
  # A single point has zero within-interval segments and one extrapolation entry
  for (method in c("linear", "lin up/log down", "lin-log")) {
    res_inf <- choose_interval_method(
      conc = 1.25, time = 6, tlast = 6,
      method = method, auc.type = "AUCinf", options = list()
    )
    expect_length(res_inf, 1L)
    expect_equal(res_inf, "extrap_log", info = method)

    for (auc_type in c("AUClast", "AUCall")) {
      res_finite <- choose_interval_method(
        conc = 1.25, time = 6, tlast = 6,
        method = method, auc.type = auc_type, options = list()
      )
      expect_length(res_finite, 1L)
      expect_equal(res_finite, "zero", info = paste(method, auc_type))
    }

    res_zero <- choose_interval_method(
      conc = 0, time = 6,
      method = method, auc.type = "AUCinf", options = list()
    )
    expect_length(res_zero, 1L)
    expect_equal(res_zero, "zero", info = paste(method, "single zero"))

    res_empty <- choose_interval_method(
      conc = numeric(0), time = numeric(0),
      method = method, auc.type = "AUCinf", options = list()
    )
    expect_identical(res_empty, character(0))
  }
})

test_that("resolve_aucall_type maps AUCall to AUClast when no sample follows Tlast", {
  expect_identical(resolve_aucall_type("AUCall", tlast = 2, time = c(0, 1, 2)), "AUClast")
  expect_identical(resolve_aucall_type("AUCall", tlast = 2, time = c(0, 1, 2, 4)), "AUCall")
  expect_identical(resolve_aucall_type("AUClast", tlast = 2, time = c(0, 1, 2)), "AUClast")
  expect_identical(resolve_aucall_type("AUCinf", tlast = 2, time = c(0, 1, 2)), "AUCinf")
  # Degenerate inputs: single point, NA tlast, NA in time, empty time
  expect_identical(resolve_aucall_type("AUCall", tlast = 1, time = 1), "AUClast")
  expect_identical(resolve_aucall_type("AUCall", tlast = NA_real_, time = c(0, 1)), "AUCall")
  expect_identical(resolve_aucall_type("AUCall", tlast = 2, time = c(0, NA_real_, 2)), "AUCall")
  expect_identical(resolve_aucall_type("AUCall", tlast = 1, time = numeric(0)), "AUCall")
})

test_that("choose_interval_method_profile gives a piece its profile segment's method", {
  # Middle zero kept:  4 -> 0 is linear in the profile, so its piece 4 -> 2 is
  # linear too, where the interval alone would make it log
  expect_equal(
    choose_interval_method_profile(
      conc = c(4, 2), time = c(1, 1.5), tlast = 1.5,
      method = "lin up/log down", auc.type = "AUCall", options = list(),
      profile_conc = c(0, 4, 0, 6), profile_time = 0:3
    ),
    c("linear", "zero")
  )
  # AUCall triangle from Tlast (5) to the first BLQ (7):  every piece is
  # linear, including one entirely after Tlast
  for (method in c("linear", "lin up/log down", "lin-log")) {
    expect_equal(
      choose_interval_method_profile(
        conc = c(0.9, 0.3), time = c(5.2, 6.4), tlast = 6.4,
        method = method, auc.type = "AUCall", options = list(),
        profile_conc = c(0, 2, 1, 0), profile_time = c(0, 4, 5, 7)
      ),
      c("linear", "zero"),
      info = method
    )
  }
  # lin-log:  a piece ending at the interval's Tmax is linear; after it, log
  expect_equal(
    choose_interval_method_profile(
      conc = c(4.5, 5, 3), time = c(2.5, 3, 4), tlast = 4,
      method = "lin-log", auc.type = "AUClast", options = list(),
      profile_conc = c(0, 6, 4, 5, 3), profile_time = 0:4
    ),
    c("linear", "log", "zero")
  )
  # A segment holding a dose keeps the method of the interval alone:  the
  # piece 8 -> 4 is log, where the profile segment 1 -> 4 would be linear
  expect_equal(
    choose_interval_method_profile(
      conc = c(8, 4), time = c(1.5, 2), tlast = 2,
      method = "lin up/log down", auc.type = "AUClast", options = list(),
      profile_conc = c(0, 1, 4), profile_time = 0:2, time_dose = 1.5
    ),
    c("log", "zero")
  )
  # Unchecked profiles with a missing value or a repeated or unsorted time are
  # not mapped
  unchecked_profiles <-
    list(
      list(conc = c(0, 4, NA, 6), time = 0:3),
      list(conc = c(0, 4, 0, 6), time = c(0, 1, 1, 3)),
      list(conc = c(0, 4, 0, 6), time = c(0, 1, NA, 3)),
      list(conc = c(0, 4, 0, 6), time = c(1, 0, 2, 3))
    )
  for (profile in unchecked_profiles) {
    expect_equal(
      choose_interval_method_profile(
        conc = c(4, 2), time = c(1, 1.5), tlast = 1.5,
        method = "lin up/log down", auc.type = "AUCall", options = list(),
        profile_conc = profile$conc, profile_time = profile$time
      ),
      c("log", "zero")
    )
  }
  # A single point and an all-zero profile
  expect_equal(
    choose_interval_method_profile(
      conc = 3, time = 1, tlast = 1,
      method = "lin up/log down", auc.type = "AUClast", options = list(),
      profile_conc = c(0, 3), profile_time = 0:1
    ),
    "zero"
  )
  expect_equal(
    choose_interval_method_profile(
      conc = c(0, 0), time = c(1, 2), tlast = 2,
      method = "lin up/log down", auc.type = "AUClast", options = list(),
      profile_conc = c(0, 0, 0), profile_time = 0:2
    ),
    c("zero", "zero")
  )
})

test_that("choose_interval_method matches rules documented in vignette v23", {
  # Vignette v23 Example 1: last measured concentration above LLOQ (Tlast = 6)
  conc_above <- c(0, 1.8, 3, 2, 1, 0.5, 0.25)
  time_short <- 0:6
  expect_equal(
    choose_interval_method(
      conc = conc_above, time = time_short, tlast = 6,
      method = "lin up/log down", auc.type = "AUCinf", options = list()
    ),
    c("linear", "linear", "log", "log", "log", "log", "extrap_log")
  )
  expect_equal(
    choose_interval_method(
      conc = conc_above, time = time_short, tlast = 6,
      method = "lin up/log down", auc.type = "AUCall", options = list()
    ),
    c("linear", "linear", "log", "log", "log", "log", "zero")
  )

  # Vignette v23 Example 2: last measured concentration below LLOQ (Tlast = 5)
  conc_below <- c(0, 1.8, 3, 2, 1, 0.5, 0)
  expect_equal(
    choose_interval_method(
      conc = conc_below, time = time_short, tlast = 5,
      method = "lin up/log down", auc.type = "AUClast", options = list()
    ),
    c("linear", "linear", "log", "log", "log", "zero", "zero")
  )
  expect_equal(
    choose_interval_method(
      conc = conc_below, time = time_short, tlast = 5,
      method = "lin up/log down", auc.type = "AUCall", options = list()
    ),
    c("linear", "linear", "log", "log", "log", "linear", "zero")
  )
  expect_equal(
    choose_interval_method(
      conc = conc_below, time = time_short, tlast = 5,
      method = "lin up/log down", auc.type = "AUCinf", options = list()
    ),
    c("linear", "linear", "log", "log", "log", "zero", "extrap_log")
  )

  # Vignette v23 Example 3: increases and decreases after Tmax with middle zeros
  conc_mid <- c(0, 1.8, 0, 0, 3, 2, 2.5, 0, 0, 2.5, 1, 0.5, 0)
  time_mid <- 0:12
  expect_equal(
    choose_interval_method(
      conc = conc_mid, time = time_mid, tlast = 11,
      method = "lin up/log down", auc.type = "AUCall", options = list()
    ),
    c(
      "linear", "linear", "zero", "linear",
      "log", "linear", "linear", "zero",
      "linear", "log", "log", "linear",
      "zero"
    )
  )
  expect_equal(
    choose_interval_method(
      conc = conc_mid, time = time_mid, tlast = 11,
      method = "linear", auc.type = "AUClast", options = list()
    ),
    c(
      "linear", "linear", "zero", "linear",
      "linear", "linear", "linear", "zero",
      "linear", "linear", "linear", "zero",
      "zero"
    )
  )
  expect_equal(
    choose_interval_method(
      conc = conc_mid, time = time_mid, tlast = 11,
      method = "lin-log", auc.type = "AUCinf", options = list()
    ),
    c(
      "linear", "linear", "zero", "linear",
      "log", "log", "linear", "zero",
      "linear", "log", "log", "zero",
      "extrap_log"
    )
  )

  # Edge rules stated in v23: decreasing to nonzero before Tmax and equal
  # nonzero concentrations (Tmax = 2)
  conc_edge <- c(2, 1, 3, 3, 2)
  time_edge <- 0:4
  expect_equal(
    choose_interval_method(
      conc = conc_edge, time = time_edge, tlast = 4,
      method = "lin up/log down", auc.type = "AUClast", options = list()
    ),
    c("log", "linear", "linear", "log", "zero")
  )
  expect_equal(
    choose_interval_method(
      conc = conc_edge, time = time_edge, tlast = 4,
      method = "lin-log", auc.type = "AUClast", options = list()
    ),
    c("linear", "linear", "linear", "log", "zero")
  )
})

test_that("choose_interval_method uses linear for any step with a non-positive endpoint", {
  # Steps touching a negative concentration are linear for both log methods;
  # steps with both endpoints > 0 follow each method's log rule.
  for (method in c("lin up/log down", "lin-log")) {
    expect_equal(
      choose_interval_method(
        conc = c(0, 10, -2, 4, 2),
        time = c(0, 1, 2, 4, 8),
        method = method, auc.type = "AUClast", options = list()
      ),
      c("linear", "linear", "linear", "log", "zero"),
      info = method
    )
    expect_equal(
      choose_interval_method(
        conc = c(-1, -3),
        time = c(0, 1),
        method = method, auc.type = "AUClast", options = list()
      ),
      c("linear", "zero"),
      info = paste(method, "all negative")
    )
    expect_equal(
      choose_interval_method(
        conc = c(0, 0, -2, 0),
        time = 0:3,
        method = method, auc.type = "AUCall", options = list()
      ),
      c("zero", "linear", "linear", "zero"),
      info = paste(method, "zero and negative AUCall")
    )
    expect_equal(
      choose_interval_method(
        conc = c(0, 0, -2, 0),
        time = 0:3,
        method = method, auc.type = "AUClast", options = list()
      ),
      c("zero", "linear", "zero", "zero"),
      info = paste(method, "zero and negative AUClast")
    )
  }

  # lin-log after tmax: negative lower or upper endpoint is linear, positive
  # declining or rising steps remain log.
  expect_equal(
    choose_interval_method(
      conc = c(0, 10, 6, -2, 4, 6),
      time = c(0, 1, 2, 3, 4, 6),
      method = "lin-log", auc.type = "AUClast", options = list()
    ),
    c("linear", "log", "linear", "linear", "log", "zero")
  )
})

test_that("log integration is accurate for nearly equal concentrations (#942)", {
  # Reference values were calculated outside of R with 60-digit arithmetic
  d <-
    tibble::tribble(
      ~conc.1,   ~conc.2, ~time.1, ~time.2,               ~auc,               ~aumc,
      1.5 + 2^-52,       1.5,       0,       1, 1.5000000000000001, 0.75000000000000004,
            1.5, 1.5 + 2^-52,      24,      48, 36.000000000000003,  1296.0000000000001,
      5.0000005,         5,      24,      48,  120.0000059999999,  4320.0001919999963,
          1.009,         1,      24,      48,  24.10783872487109,   867.4501946733523,
           1.02,         1,      24,      48, 24.239207900085093,  871.65149067730953,
           1.09,         1,      24,      48, 25.064489934357799,  898.00217225721176,
            100,        50,       0,      24, 1731.2340490667561,  18393.809475359358,
             50,       100,       0,      24, 1731.2340490667561,  23155.807702242788,
            100,     1e-12,       0,      24, 74.450482611985283,  55.428743611557916,
              5,         5,      24,      48,              120.0,              4320.0
    )
  # Compare ratios so that every row counts equally.  Steps within a 1e-7
  # relative difference use the linear trapezoid, whose AUMC differs from the
  # log reference by up to about 3.34e-8 relative near that cutoff.
  expect_equal(
    aucintegrate_log(d$conc.1, d$conc.2, d$time.1, d$time.2) / d$auc,
    rep(1, nrow(d)),
    tolerance = 1e-12
  )
  expect_equal(
    aumcintegrate_log(d$conc.1, d$conc.2, d$time.1, d$time.2) / d$aumc,
    rep(1, nrow(d)),
    tolerance = 1e-7
  )
  # A zero-width step (Tlast is duplicated for clast.pred) has no area
  expect_equal(aucintegrate_log(100, 50, 2, 2), 0)
  expect_equal(aumcintegrate_log(100, 50, 2, 2), 0)
  # Length-zero input returns length zero
  expect_length(aucintegrate_log(numeric(0), numeric(0), numeric(0), numeric(0)), 0)
  expect_length(aumcintegrate_log(numeric(0), numeric(0), numeric(0), numeric(0)), 0)
})

test_that("log steps switch to the linear trapezoid at 1e-7 relative difference (#942)", {
  expect_true(conc_nearly_equal(1, 1 - 1e-7))
  expect_false(conc_nearly_equal(1, 1 - 1e-7 - 2^-53))

  # 60-digit log-trapezoid references just below (0.9e-7, linear trapezoid) and
  # above (1.1e-7, log trapezoid) the cutoff
  conc.2 <- c(1 - 0.9e-7, 1 - 1.1e-7)
  expect_equal(
    aucintegrate_log(1, conc.2, 0, 1),
    c(0.99999995499999932093, 0.99999994499999899286),
    tolerance = 1e-12
  )
  expect_equal(
    aumcintegrate_log(1, conc.2, 0, 1),
    c(0.49999996999999965979, 0.49999996333333282996),
    tolerance = 1e-7
  )
})

test_that("aucaboveintegrate_log is accurate for nearly equal concentrations (#942)", {
  # Nearly equal endpoints previously returned a negative area (-12 instead
  # of about 3e-15); they now take the linear trapezoid
  expect_equal(
    aucaboveintegrate_log(1.5 + 2^-52, 1.5, 0, 24, conc_above = 1.5),
    0, tolerance = 1e-12
  )
  # A threshold between the two concentrations, and one below both
  expect_equal(
    aucaboveintegrate_log(100, 50, 0, 24, conc_above = 75),
    118.54952583145917103,
    tolerance = 1e-12
  )
  expect_equal(
    aucaboveintegrate_log(100, 50, 0, 24, conc_above = 20),
    1251.2340490667560888,
    tolerance = 1e-12
  )
  # Catches reverting the inner log ratio to log(conc_high / conc_low)
  expect_equal(
    aucaboveintegrate_log(5.00000055, 5, 0, 24, conc_above = 5),
    6.5999998815212623e-6,
    tolerance = 1e-7
  )
})

test_that("a shifted time origin adds shift * AUC to the AUMC (#942)", {
  auc <- aucintegrate_log(100, 50, 0, 24)
  aumc <- aumcintegrate_log(100, 50, 0, 24)
  for (shift in c(10, 24, 1000)) {
    expect_equal(
      aumcintegrate_log(100, 50, shift, shift + 24) - aumc,
      shift * auc,
      tolerance = 1e-12
    )
  }
})

test_that("log steps recycle scalar concentrations (#942)", {
  # The second interval starts one time unit later.
  area <- 1 / log(2)
  first <- area * (area - 1)
  expect_equal(
    aucintegrate_log(2, 1, 0:1, 1:2),
    c(area, area),
    tolerance = 1e-12
  )
  expect_equal(
    aumcintegrate_log(2, 1, 0:1, 1:2),
    c(first, first + area),
    tolerance = 1e-12
  )
})
