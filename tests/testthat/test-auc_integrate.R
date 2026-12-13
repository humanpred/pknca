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

test_that("choose_interval_method handles AUCall with observed tlast outside or before interval end", {
  for (method in c("linear", "lin up/log down", "lin-log")) {
    # Interval contains observed tlast and ends inside the post-tlast triangle
    expect_equal(
      choose_interval_method(
        conc = c(0, 2, 1, 0.5), time = c(0, 1, 5, 6), tlast = 5,
        method = method, auc.type = "AUCall", options = list()
      ),
      c("linear", if (method == "linear") "linear" else "log", "linear", "zero"),
      info = paste(method, "ends inside triangle")
    )

    # Interval starts and ends strictly inside the post-tlast triangle (tlast < min(time))
    expect_equal(
      choose_interval_method(
        conc = c(0.9, 0.3), time = c(5.2, 6.4), tlast = 5,
        method = method, auc.type = "AUCall", options = list()
      ),
      c("linear", "zero"),
      info = paste(method, "strictly inside triangle")
    )

    # Interval starts inside the triangle and continues past the first BLQ
    expect_equal(
      choose_interval_method(
        conc = c(0.5, 0, 0), time = c(6, 7, 8), tlast = 5,
        method = method, auc.type = "AUCall", options = list()
      ),
      c("linear", "zero", "zero"),
      info = paste(method, "starts inside triangle past BLQ")
    )

    # Multiple sub-segments after tlast before the first BLQ
    expect_equal(
      choose_interval_method(
        conc = c(1, 0.5, 0, 0), time = c(5, 6, 7, 8), tlast = 5,
        method = method, auc.type = "AUCall", options = list()
      ),
      c("linear", "linear", "zero", "zero"),
      info = paste(method, "multiple sub-segments after tlast")
    )

    # Interval ends strictly before observed tlast (tlast > max(time))
    expect_equal(
      choose_interval_method(
        conc = c(0, 2, 1), time = c(0, 1, 2), tlast = 5,
        method = method, auc.type = "AUCall", options = list()
      ),
      c("linear", if (method == "linear") "linear" else "log", "zero"),
      info = paste(method, "ends before tlast")
    )

    # Single point after or before observed tlast
    expect_equal(
      choose_interval_method(
        conc = 0.5, time = 6, tlast = 5,
        method = method, auc.type = "AUCall", options = list()
      ),
      "zero",
      info = paste(method, "single point after tlast")
    )
    expect_equal(
      choose_interval_method(
        conc = 2, time = 1, tlast = 5,
        method = method, auc.type = "AUCall", options = list()
      ),
      "zero",
      info = paste(method, "single point before tlast")
    )
  }

  # AUClast and AUCinf still error when tlast is not in time, and AUCall still
  # errors when tlast lies strictly inside (min(time), max(time)) without matching
  expect_error(
    choose_interval_method(
      conc = c(0.9, 0.3), time = c(5.2, 6.4), tlast = 5,
      method = "lin up/log down", auc.type = "AUClast", options = list()
    ),
    class = "pknca_error_tlast_not_unique"
  )
  expect_error(
    choose_interval_method(
      conc = c(0, 2, 1), time = c(0, 1, 2), tlast = 5,
      method = "lin up/log down", auc.type = "AUCinf", options = list()
    ),
    class = "pknca_error_tlast_not_unique"
  )
  expect_error(
    choose_interval_method(
      conc = c(1, 2, 0), time = c(0, 0.1 + 0.2, 1), tlast = 0.3,
      method = "lin up/log down", auc.type = "AUCall", options = list()
    ),
    class = "pknca_error_tlast_not_unique"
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
