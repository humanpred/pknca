test_that("assert_intervaltime_single", {
  expect_equal(
    assert_intervaltime_single(interval = c(1, 2)),
    c(1, 2)
  )
  expect_equal(
    assert_intervaltime_single(start = 1, end = 2),
    c(1, 2)
  )
  expect_equal(
    assert_intervaltime_single(interval = c(1, 2), start = 1, end = 2),
    c(1, 2)
  )
  expect_error(
    assert_intervaltime_single(interval = c(1, 2), start = 1.1, end = 2),
    regexp = "`start` must be the same as the first value in the interval if both are given: 1.1!=1",
    fixed = TRUE
  )
  expect_error(
    assert_intervaltime_single(interval = c(1, 2), start = 1, end = 2.1),
    regexp = "`end` must be the same as the second value in the interval if both are given: 2.1!=2",
    fixed = TRUE
  )
})

test_that("assert_conc", {
  expect_warning(
    assert_conc(conc = -1),
    regexp="Negative concentrations found"
  )
  expect_warning(
    assert_conc(conc = c(NA, -1)),
    regexp="Negative concentrations found"
  )
  expect_warning(
    assert_conc(conc = c(NA, -1, 1)),
    regexp="Negative concentrations found"
  )
  expect_warning(
    assert_conc(conc = NA),
    regexp="All concentration data are missing"
  )
  expect_error(
    assert_conc(conc="A"),
    regexp="Assertion on 'conc' failed: Must be of type 'numeric', not 'character'."
  )
  expect_error(
    assert_conc(conc=factor("A")),
    regexp="Assertion on 'conc' failed: Must be of type 'numeric', not 'factor'."
  )
})

test_that("assert_time", {
  expect_error(
    assert_time(time=NA),
    regexp="Assertion on 'time' failed: Contains missing values (element 1).",
    fixed = TRUE
  )
  expect_error(
    assert_time(time = c(0, 0)),
    regexp="Assertion on 'time' failed: Contains duplicated values, position 2."
  )
  expect_error(
    assert_time(time = c(1, 0)),
    regexp="Assertion on 'time' failed: Must be sorted."
  )
  expect_error(
    assert_time(time="A"),
    regexp="Assertion on 'time' failed: Must be of type 'numeric', not 'character'."
  )
  expect_error(
    assert_time(time=factor("A")),
    regexp="Assertion on 'time' failed: Must be of type 'numeric', not 'factor'."
  )
})

test_that("assert_conc_time", {
  expect_error(
    assert_conc_time(conc = 1, time = 1:2),
    regexp="Assertion on 'conc' failed: Must have length 2, but has length 1."
  )
  expect_error(
    assert_conc_time(conc = 1:2, time = 2),
    regexp="Assertion on 'conc' failed: Must have length 1, but has length 2."
  )
})

test_that("assert_conc_time returns NULL invisibly for valid data", {
  ret <- expect_invisible(assert_conc_time(conc = c(1, 2), time = c(0, 1)))
  expect_null(ret)
})

test_that("assert_lambdaz", {
  expect_equal(assert_lambdaz(1), 1)
  expect_equal(assert_lambdaz(NA), NA) # NA is allowed by default
  expect_error(
    assert_lambdaz(NA, any.missing = FALSE),
    regexp = "Assertion on 'NA' failed: Contains missing values (element 1).",
    fixed = TRUE
  )
  expect_error(
    assert_lambdaz(-1),
    regexp = "Assertion on '-1' failed: Element 1 is not > 0"
  )
})

test_that("assert_PKNCAconc", {
  expect_error(
    assert_PKNCAconc("A"),
    regexp = "Must be a PKNCAconc object",
    class = "pknca_error_not_concdata"
  )
  obj <- PKNCAconc(data.frame(conc = 1, time = 0), conc~time)
  expect_identical(assert_PKNCAconc(obj), obj)
})

test_that("assert_PKNCAconc_class checks class only", {
  d_one <- data.frame(conc = 1, time = 0, subject = 1L, excl = FALSE)
  o_dense <- PKNCAconc(d_one, conc ~ time | subject, exclude_half.life = "excl")
  o_sparse <- PKNCAconc(
    d_one,
    conc ~ time | subject,
    exclude_half.life = "excl",
    sparse = TRUE
  )
  expect_identical(expect_invisible(assert_PKNCAconc_class(o_dense)), o_dense)
  expect_identical(expect_invisible(assert_PKNCAconc_class(o_sparse)), o_sparse)

  # Degenerate 0-row data table and non-logical half-life column still pass
  o_empty <- o_dense
  o_empty$data <- o_empty$data[0, , drop = FALSE]
  expect_identical(expect_invisible(assert_PKNCAconc_class(o_empty)), o_empty)

  o_bad_hl <- o_dense
  o_bad_hl$data$excl <- "no"
  expect_identical(expect_invisible(assert_PKNCAconc_class(o_bad_hl)), o_bad_hl)
  expect_error(
    assert_PKNCAconc(o_bad_hl),
    class = "pknca_error_half_life_column_not_logical"
  )

  # Degenerate and non-PKNCAconc inputs abort with pknca_error_not_concdata
  o_dose <- PKNCAdose(data.frame(dose = 1, time = 0), dose ~ time)
  bad_inputs <- list(
    NULL,
    NA,
    character(0),
    list(),
    d_one,
    o_dose
  )
  for (bad in bad_inputs) {
    err <- expect_error(
      assert_PKNCAconc_class(bad),
      class = "pknca_error_not_concdata"
    )
    expect_identical(conditionMessage(err), "Must be a PKNCAconc object")
  }
})

test_that("assert_PKNCAdata", {
  expect_error(
    assert_PKNCAdata("A"),
    regexp = "Must be a PKNCAdata object"
  )
})

test_that("assert_PKNCAdose", {
  expect_error(
    assert_PKNCAdose("A"),
    regexp = "Must be a PKNCAdose object"
  )
  obj <- PKNCAdose(data.frame(dose = 1, time = 0), dose~time)
  expect_identical(assert_PKNCAdose(obj), obj)
})

test_that("assert_PKNCAresults", {
  expect_error(
    assert_PKNCAresults("A"),
    regexp = "Must be a PKNCAresults object"
  )
})

test_that("element_find", {
  values1 <- c(FALSE, TRUE, FALSE)
  values5 <- c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE)
  values6 <- c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE)
  values10 <- c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE)
  values_noncontig <- c(FALSE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)

  expect_equal(element_find(values1), "Element 2")
  expect_equal(element_find(values5), "Elements 1, 2, 3, 4, 5")
  expect_equal(element_find(values6), "Elements 1, 2, 3, 4, 5, 6")
  expect_equal(element_find(values10), "Elements 1, 2, 3, 4, 5")
  expect_equal(element_find(values_noncontig), "Elements 2, 4, 5, 6, 7")

  # Degenerate inputs (empty, all FALSE, NA)
  expect_equal(element_find(logical(0)), "Elements ")
  expect_equal(element_find(c(FALSE, FALSE)), "Elements ")
  expect_equal(element_find(c(NA, TRUE)), "Element 2")
})

test_that("assert_unit_col", {
  d <- data.frame(A = 1, B = "C")
  expect_equal(
    assert_unit_col(unit = "B", data = d),
    structure("B", unit_type = "column")
  )
  expect_error(
    assert_unit_col(unit = 1:2),
    regexp = "Must be of type 'character'"
  )
  expect_error(
    assert_unit_col(unit = 1),
    regexp = "Must be of type 'character'"
  )
  expect_error(
    assert_unit_col(unit = "D", data = "A"),
    regexp = "Must be of type 'data.frame'"
  )
  expect_error(
    assert_unit_col(unit = "D", data = d),
    regexp = "Names must include the elements {'D'}",
    fixed = TRUE
  )
  expect_error(
    assert_unit_col(unit = "A", data = d),
    regexp = "Must be of type 'character'"
  )
})

test_that("assert_unit_value", {
  expect_equal(assert_unit_value("A"), structure("A", unit_type = "value"))
  expect_null(assert_unit_value(NULL))
  expect_error(
    assert_unit_value(c("A", "B")),
    regexp = "Must have length 1"
  )
  expect_error(
    assert_unit_value(1),
    regexp = "Must be of type 'character'"
  )
})

test_that("assert_unit", {
  d <- data.frame(A = 1, B = "C")

  expect_null(assert_unit(NULL, data = d))
  expect_equal(
    assert_unit(unit = "B", data = d),
    structure("B", unit_type = "column")
  )
  expect_equal(
    assert_unit(unit = "C", data = d),
    structure("C", unit_type = "value")
  )
  expect_error(
    assert_unit(unit = 1, data = d),
    regexp = "Must be of type 'character'"
  )
})

test_that("assert_conc_time is exported and checks concentrations and times together", {
  expect_true("assert_conc_time" %in% getNamespaceExports("PKNCA"))
  expect_null(assert_conc_time(conc = c(0, 2, 1), time = 0:2))
  expect_invisible(assert_conc_time(conc = c(0, 2, 1), time = 0:2))
  expect_error(assert_conc_time(conc = c(0, 2), time = 0:2), regexp = "conc")
  expect_error(assert_conc_time(conc = c(0, 2, 1), time = c(2, 0, 1)), regexp = "time")
  expect_null(assert_conc_time(conc = c(0, 2, 1), time = c(2, 0, 1), sorted_time = FALSE))
})

test_that("is_condition_value() accepts in each use exactly the one values that R accepts", {
  # One value of every kind that a flag may be given as, with what R does with
  # it (the same on R 4.1, 4.3, and 4.6):  `if (x)`, `if (!x)`, and `x && TRUE`
  # accept it (TRUE) or stop with an error (FALSE).  A value that is not one
  # value is refused in every use, on every R version.
  kinds <- list(
    "TRUE" = TRUE, "FALSE" = FALSE, "NA" = NA,
    "1L" = 1L, "0L" = 0L, "NA_integer_" = NA_integer_,
    "1" = 1, "0" = 0, "2.5" = 2.5, "-1" = -1, "Inf" = Inf, "NaN" = NaN, "NA_real_" = NA_real_,
    "1i" = 1i, "0i" = 0i, "NA_complex_" = NA_complex_,
    "raw 1" = as.raw(1), "raw 0" = as.raw(0),
    '"TRUE"' = "TRUE", '"true"' = "true", '"True"' = "True", '"T"' = "T",
    '"FALSE"' = "FALSE", '"false"' = "false", '"False"' = "False", '"F"' = "F",
    '"yes"' = "yes", '"no"' = "no", '"1"' = "1", '"0"' = "0", '"t"' = "t", '"tRUE"' = "tRUE",
    "NA_character_" = NA_character_, '""' = "",
    'factor("TRUE")' = factor("TRUE"), 'factor("FALSE")' = factor("FALSE"), 'factor("a")' = factor("a"),
    "factor(NA)" = factor(NA),
    "list(TRUE)" = list(TRUE), "list(1)" = list(1), 'list("TRUE")' = list("TRUE"), "list(NA)" = list(NA),
    "data.frame(a = TRUE)" = data.frame(a = TRUE), "data.frame(a = FALSE)" = data.frame(a = FALSE),
    'data.frame(a = "TRUE")' = data.frame(a = "TRUE"),
    "data.frame(a = c(TRUE, FALSE))" = data.frame(a = c(TRUE, FALSE)),
    "matrix(TRUE)" = matrix(TRUE), "c(a = TRUE)" = c(a = TRUE),
    'as.Date("2020-01-01")' = as.Date("2020-01-01"), 'as.Date("1970-01-01")' = as.Date("1970-01-01"),
    "as.POSIXct(1)" = as.POSIXct(1, origin = "1970-01-01", tz = "UTC"),
    "as.difftime(1)" = as.difftime(1, units = "hours"),
    "NULL" = NULL, "logical(0)" = logical(0),
    "c(TRUE, FALSE)" = c(TRUE, FALSE), "c(TRUE, TRUE)" = c(TRUE, TRUE), "c(1, 0)" = c(1, 0),
    'c("TRUE", "FALSE")' = c("TRUE", "FALSE")
  )
  expected <-
    rbind(
      data.frame(kind = "TRUE", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "FALSE", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      # `NA && TRUE` is NA, not an error
      data.frame(kind = "NA", if_ok = FALSE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "1L", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "0L", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "NA_integer_", if_ok = FALSE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "1", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "0", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "2.5", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "-1", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "Inf", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "NaN", if_ok = FALSE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "NA_real_", if_ok = FALSE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "1i", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "0i", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "NA_complex_", if_ok = FALSE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "raw 1", if_ok = TRUE, not_ok = TRUE, and_ok = FALSE),
      data.frame(kind = "raw 0", if_ok = TRUE, not_ok = TRUE, and_ok = FALSE),
      # `if ()` reads these eight texts, and `!` and `&&` refuse all text
      data.frame(kind = '"TRUE"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"true"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"True"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"T"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"FALSE"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"false"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"False"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"F"', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"yes"', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"no"', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"1"', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"0"', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"t"', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '"tRUE"', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "NA_character_", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = '""', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      # `if ()` reads a factor by its code, so every level is TRUE
      data.frame(kind = 'factor("TRUE")', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = 'factor("FALSE")', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = 'factor("a")', if_ok = TRUE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "factor(NA)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "list(TRUE)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "list(1)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = 'list("TRUE")', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "list(NA)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      # `!` of a data frame is that of its column
      data.frame(kind = "data.frame(a = TRUE)", if_ok = FALSE, not_ok = TRUE, and_ok = FALSE),
      data.frame(kind = "data.frame(a = FALSE)", if_ok = FALSE, not_ok = TRUE, and_ok = FALSE),
      data.frame(kind = 'data.frame(a = "TRUE")', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "data.frame(a = c(TRUE, FALSE))", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "matrix(TRUE)", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      data.frame(kind = "c(a = TRUE)", if_ok = TRUE, not_ok = TRUE, and_ok = TRUE),
      # A Date, a date-time, and a difftime have a `!` that refuses them
      data.frame(kind = 'as.Date("2020-01-01")', if_ok = TRUE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = 'as.Date("1970-01-01")', if_ok = TRUE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "as.POSIXct(1)", if_ok = TRUE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "as.difftime(1)", if_ok = TRUE, not_ok = FALSE, and_ok = TRUE),
      data.frame(kind = "NULL", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      # `logical(0) && TRUE` is NA in R; every use of `&&` is with `if ()`,
      # which refuses it
      data.frame(kind = "logical(0)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      # R before 4.3 used the first element in some uses
      data.frame(kind = "c(TRUE, FALSE)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "c(TRUE, TRUE)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = "c(1, 0)", if_ok = FALSE, not_ok = FALSE, and_ok = FALSE),
      data.frame(kind = 'c("TRUE", "FALSE")', if_ok = FALSE, not_ok = FALSE, and_ok = FALSE)
    )
  expect_identical(names(kinds), expected$kind)
  for (idx in seq_len(nrow(expected))) {
    x <- kinds[[idx]]
    info <- expected$kind[idx]
    expect_identical(is_condition_value(x, uses = "if"), expected$if_ok[idx], info = info)
    expect_identical(is_condition_value(x, uses = "not"), expected$not_ok[idx], info = info)
    expect_identical(is_condition_value(x, uses = "and"), expected$and_ok[idx], info = info)
    expect_identical(
      is_condition_value(x, uses = c("and", "if")),
      expected$and_ok[idx] && expected$if_ok[idx],
      info = info
    )
  }
})

test_that("is_condition_value() accepts one NA of any type with na_ok, and nothing more", {
  for (x in list(NA, NA_integer_, NA_real_, NA_complex_, NA_character_, factor(NA))) {
    expect_true(is_condition_value(x, uses = c("if", "and"), na_ok = TRUE))
    expect_false(is_condition_value(x, uses = c("if", "and")))
  }
  expect_false(is_condition_value(list(NA), uses = c("if", "and"), na_ok = TRUE))
  expect_false(is_condition_value(c(NA, NA), uses = c("if", "and"), na_ok = TRUE))
  expect_false(is_condition_value(logical(0), uses = c("if", "and"), na_ok = TRUE))
  expect_true(is_condition_value(TRUE, uses = c("if", "and"), na_ok = TRUE))
})

test_that("every flag refuses a value longer than one with its classed error, on every R version", {
  conc <- c(0, 5, 3, 2, 1, 0.5)
  time <- c(0, 1, 2, 4, 8, 12)
  d_conc <- data.frame(id = rep(1:2, each = 4), time = rep(c(0, 1, 2, 4), 2), conc = c(0, 5, 3, 1, 0, 6, 4, 2))
  o_nca <- pk.nca(PKNCAdata(PKNCAconc(d_conc, conc ~ time | id), intervals = data.frame(start = 0, end = 4, cmax = TRUE)))
  ds_be <- be_dataset(generate_be_williams(), "treatment", "R", "auclast")
  for (flag in list(c(TRUE, FALSE), c(FALSE, TRUE), c(TRUE, TRUE), c(1, 0))) {
    info <- deparse(flag)
    expect_error(PKNCA.options(default = flag), class = "pknca_error_options_flag_invalid", info = info)
    expect_error(PKNCA.options(check = flag), class = "pknca_error_options_flag_invalid", info = info)
    expect_error(
      pk.calc.auc(conc, time, interval = c(0, 12), check = flag),
      class = "pknca_error_check_invalid", info = info
    )
    expect_error(
      pk.calc.ceoi(conc = conc, time = time, duration.dose = 1, check = flag),
      class = "pknca_error_check_invalid", info = info
    )
    expect_error(
      pk.calc.half.life(conc, time, manually.selected.points = flag),
      class = "pknca_error_manually_selected_points_invalid", info = info
    )
    expect_error(summary(o_nca, summarize_n = flag), class = "pknca_error_summary_n_invalid", info = info)
    expect_error(
      be_fit_model_single(ds_be$data, "anova", scaling = flag),
      class = "pknca_error_be_scaling_invalid", info = info
    )
  }
})

test_that("assert_aucmethod() validates choices and rejects NULL and degenerate inputs", {
  expect_identical(assert_aucmethod(), "lin up/log down")
  expect_identical(assert_aucmethod("lin up/log down"), "lin up/log down")
  expect_identical(assert_aucmethod("linear"), "linear")
  expect_identical(assert_aucmethod("lin-log"), "lin-log")

  for (bad in list(NULL, NA_character_, character(0), "", 123, c("linear", "lin-log"), "foo")) {
    err <- expect_error(
      assert_aucmethod(bad),
      class = "pknca_error_invalid_option_auc_method"
    )
    expect_s3_class(err, "pknca_error_invalid_option")
  }
})

test_that("option_error_class() builds expected class vectors", {
  expect_identical(
    option_error_class("auc.method"),
    c("pknca_error_invalid_option_auc_method", "pknca_error_invalid_option")
  )
  expect_identical(
    option_error_class("conc.na", subclass = "pknca_error_conc_na_invalid"),
    c(
      "pknca_error_conc_na_invalid",
      "pknca_error_invalid_option_conc_na",
      "pknca_error_invalid_option"
    )
  )
})

test_that("match_option_choice() matches choices and rejects degenerate inputs", {
  choices <- c("alpha", "beta")
  expect_identical(match_option_choice("alpha", choices, "my.opt"), "alpha")
  expect_identical(match_option_choice("bet", choices, "my.opt"), "beta")

  for (bad in list(NULL, NA_character_, character(0), "", 1, c("alpha", "beta"), "gamma")) {
    err <- expect_error(
      match_option_choice(bad, choices, "my.opt"),
      class = "pknca_error_invalid_option_my_opt"
    )
    expect_s3_class(err, "pknca_error_invalid_option")
  }
})

test_that("assert_time_calc_units() validates units and allow_null", {
  expect_null(expect_invisible(assert_time_calc_units(NULL)))
  expect_null(
    expect_invisible(assert_time_calc_units(NULL, allow_null = TRUE))
  )
  expect_error(
    assert_time_calc_units(NULL, allow_null = FALSE),
    class = "pknca_error_time_calc_units"
  )

  valid_units <- c(
    "secs", "mins", "hours", "days", "weeks",
    "sec", "min", "hr", "day", "week"
  )
  for (u in valid_units) {
    expect_identical(
      expect_invisible(assert_time_calc_units(u, allow_null = TRUE)),
      u
    )
    expect_identical(
      expect_invisible(assert_time_calc_units(u, allow_null = FALSE)),
      u
    )
  }

  bad_units <- list(
    "auto",
    "bogus",
    "",
    NA_character_,
    character(0),
    c("secs", "mins"),
    1,
    factor("hours")
  )
  for (u in bad_units) {
    expect_error(
      assert_time_calc_units(u, allow_null = TRUE),
      class = "pknca_error_time_calc_units"
    )
    expect_error(
      assert_time_calc_units(u, allow_null = FALSE),
      class = "pknca_error_time_calc_units"
    )
  }
})

test_that("assertions in R/assertions.R signal classed pknca_error_* conditions", {
  # assert_conc()
  err_inf <- expect_error(
    assert_conc(c(1, Inf)),
    regexp = "Assertion on 'conc' failed: Must be finite.",
    fixed = TRUE,
    class = "pknca_error_conc_not_finite"
  )
  expect_s3_class(err_inf, "pknca_error_conc_invalid")
  err_ninf <- expect_error(
    assert_conc(c(-Inf, 1)),
    class = "pknca_error_conc_not_finite"
  )
  expect_s3_class(err_ninf, "pknca_error_conc_invalid")
  expect_error(
    assert_conc("A"),
    regexp = "Assertion on 'conc' failed: Must be of type 'numeric', not 'character'.",
    fixed = TRUE,
    class = "pknca_error_conc_invalid"
  )
  expect_error(
    assert_conc(c(1, NA), any_missing_conc = FALSE),
    regexp = "Contains missing values",
    class = "pknca_error_conc_invalid"
  )
  expect_warning(
    expect_equal(assert_conc(numeric(0)), numeric(0)),
    class = "pknca_warning_no_concentration"
  )
  expect_equal(assert_conc(c(1, NA), any_missing_conc = TRUE), c(1, NA))

  # assert_time()
  expect_error(
    assert_time(NA),
    class = "pknca_error_time_invalid"
  )
  expect_error(
    assert_time(c(1, 0)),
    class = "pknca_error_time_invalid"
  )
  expect_error(
    assert_time(c(0, 0)),
    class = "pknca_error_time_invalid"
  )
  expect_error(
    assert_time("A"),
    class = "pknca_error_time_invalid"
  )
  expect_warning(
    expect_equal(assert_time(numeric(0)), numeric(0)),
    class = "pknca_warning_no_time"
  )

  # assert_conc_time()
  expect_error(
    assert_conc_time(conc = 1, time = 1:2),
    class = "pknca_error_conc_time_length"
  )
  expect_error(
    assert_conc_time(conc = c(1, Inf), time = 1:2),
    class = "pknca_error_conc_not_finite"
  )

  # assert_intervaltime_single()
  expect_error(
    assert_intervaltime_single(interval = c(2, 1)),
    class = "pknca_error_interval_invalid"
  )
  expect_error(
    assert_intervaltime_single(interval = c(1, 1)),
    class = "pknca_error_interval_invalid"
  )
  expect_error(
    assert_intervaltime_single(interval = 1),
    class = "pknca_error_interval_invalid"
  )
  err_ivl_inf <- expect_error(
    assert_intervaltime_single(interval = c(-Inf, 1)),
    class = "pknca_error_interval_infinite_start"
  )
  expect_s3_class(err_ivl_inf, "pknca_error_interval_invalid")
  expect_error(
    assert_intervaltime_single(start = "a", end = 2),
    class = "pknca_error_interval_start_invalid"
  )
  expect_error(
    assert_intervaltime_single(start = NA_real_, end = 2),
    class = "pknca_error_interval_start_invalid"
  )
  err_start_inf <- expect_error(
    assert_intervaltime_single(start = -Inf, end = 2),
    class = "pknca_error_interval_infinite_start"
  )
  expect_s3_class(err_start_inf, "pknca_error_interval_start_invalid")
  expect_error(
    assert_intervaltime_single(start = 2, end = 1),
    class = "pknca_error_interval_end_invalid"
  )
  expect_error(
    assert_intervaltime_single(start = 0, end = c(1, 2)),
    class = "pknca_error_interval_end_invalid"
  )
  expect_equal(assert_intervaltime_single(start = 0, end = Inf), c(0, Inf))

  # assert_numeric_between()
  expect_error(
    assert_numeric_between("a"),
    class = "pknca_error_numeric_between"
  )
  expect_error(
    assert_numeric_between(NA_real_, any.missing = FALSE),
    class = "pknca_error_numeric_between"
  )
  expect_error(
    assert_numeric_between(0, lower = 0),
    class = "pknca_error_numeric_between"
  )

  # assert_param_name()
  expect_error(
    assert_param_name(1),
    class = "pknca_error_invalid_param_name"
  )
  expect_error(
    assert_param_name(""),
    class = "pknca_error_invalid_param_name"
  )
  expect_error(
    assert_param_name(NA_character_),
    class = "pknca_error_invalid_param_name"
  )

  # assert_unit_col() and assert_unit_value()
  d_unit <- data.frame(A = 1, B = "mg", stringsAsFactors = FALSE)
  expect_error(
    assert_unit_col(1, d_unit),
    class = "pknca_error_invalid_unit"
  )
  expect_error(
    assert_unit_col("B", "not_a_df"),
    class = "pknca_error_invalid_unit"
  )
  expect_error(
    assert_unit_col("missing_col", d_unit),
    class = "pknca_error_invalid_unit"
  )
  expect_error(
    assert_unit_col("A", d_unit),
    class = "pknca_error_invalid_unit"
  )
  expect_error(
    assert_unit_value(1),
    class = "pknca_error_invalid_unit"
  )
  expect_error(
    assert_unit_value(c("mg", "ug")),
    class = "pknca_error_invalid_unit"
  )
})

test_that("assert_unit_col() and assert_unit() accept factor columns and keep other types as values", {
  d_fac <- data.frame(
    f_unord = factor(c("ng/mL", "ug/mL"), levels = c("unused", "ng/mL", "ug/mL")),
    f_ord = ordered(c("hr", "min"), levels = c("unused", "min", "hr")),
    f_na = factor(c("mg", NA), levels = c("unused", "mg")),
    f_all_na = factor(c(NA, NA), levels = c("unused", "mg")),
    g = c(1, 2),
    h = c(1L, 2L),
    s = c(TRUE, FALSE),
    d = as.Date(c("2026-01-01", "2026-01-02"))
  )

  for (col in c("f_unord", "f_ord", "f_na", "f_all_na")) {
    expect_identical(
      assert_unit_col(unit = col, data = d_fac),
      structure(col, unit_type = "column")
    )
    expect_identical(
      assert_unit(unit = col, data = d_fac),
      structure(col, unit_type = "column")
    )
  }

  # Single-row and zero-row factor columns
  d_one <- data.frame(u = factor("ng/mL", levels = c("unused", "ng/mL")))
  expect_identical(
    assert_unit_col(unit = "u", data = d_one),
    structure("u", unit_type = "column")
  )
  expect_identical(
    assert_unit(unit = "u", data = d_one),
    structure("u", unit_type = "column")
  )

  d_empty <- data.frame(u = factor(character(0), levels = c("unused", "ng/mL")))
  expect_identical(
    assert_unit_col(unit = "u", data = d_empty),
    structure("u", unit_type = "column")
  )
  expect_identical(
    assert_unit(unit = "u", data = d_empty),
    structure("u", unit_type = "column")
  )

  # Non-character, non-factor columns stay rejected by assert_unit_col() and
  # fall back to unit values in assert_unit().
  for (col in c("g", "h", "s", "d")) {
    expect_error(
      assert_unit_col(unit = col, data = d_fac),
      class = "pknca_error_invalid_unit"
    )
    expect_identical(
      assert_unit(unit = col, data = d_fac),
      structure(col, unit_type = "value")
    )
  }

  # A factor scalar is not a valid unit value
  expect_error(
    assert_unit_value(factor("ng/mL")),
    class = "pknca_error_invalid_unit"
  )
})

# Top-level helper for testing assert_unknown_dots() caller-formals lookup
test_dots_caller_helper <- function(regulator = "ABE", alpha = 0.10,
                                    widen_endpoints = NULL,
                                    widen_default = TRUE, ...) {
  assert_unknown_dots("test_dots_caller_helper", ..., allowed = ".internal")
  list(regulator = regulator, alpha = alpha, dots = list(...))
}

test_that("suggest_closest_arg() and format_unknown_arg() suggest close matches only", {
  choices <- c(
    "regulator", "alpha", "period", "data", "widen_endpoints", "widen_default",
    "ref_a", "ref_b", "ref_c"
  )

  # Degenerate inputs (empty, NULL, NA, single char, single choice)
  expect_identical(suggest_closest_arg("regulatr", character()), character())
  expect_identical(suggest_closest_arg("regulatr", NULL), character())
  expect_identical(suggest_closest_arg("regulatr", NA_character_), character())
  expect_identical(suggest_closest_arg("", choices), character())
  expect_identical(suggest_closest_arg(character(), choices), character())
  expect_identical(suggest_closest_arg(NA_character_, choices), character())
  expect_identical(suggest_closest_arg("a", choices), character())
  expect_identical(suggest_closest_arg("alhpa", "alpha"), "alpha")
  expect_identical(
    suggest_closest_arg("alhpa", c(NA_character_, "alpha")),
    "alpha"
  )

  # Single, transposed, two-way, and three-way matches
  expect_identical(suggest_closest_arg("regulatr", choices), "regulator")
  expect_identical(suggest_closest_arg("regulators", choices), "regulator")
  expect_identical(suggest_closest_arg("alhpa", choices), "alpha")
  expect_identical(suggest_closest_arg("daat", choices), "data")
  expect_identical(suggest_closest_arg("ALPHA", choices), "alpha")
  expect_identical(
    suggest_closest_arg("widen", choices),
    c("widen_endpoints", "widen_default")
  )
  expect_identical(
    suggest_closest_arg("ref", choices),
    c("ref_a", "ref_b", "ref_c")
  )

  # Unrelated names get no suggestion (including "method" vs "period")
  expect_identical(suggest_closest_arg("foo", choices), character())
  expect_identical(suggest_closest_arg("method", choices), character())
  expect_identical(suggest_closest_arg("aa", choices), character())

  # Formatting (one suggestion list, one sprintf form, optional label and quote)
  expect_identical(format_unknown_arg("", choices), "(unnamed)")
  expect_identical(format_unknown_arg(character(), choices), "(unnamed)")
  expect_identical(format_unknown_arg(NA_character_, choices), "(unnamed)")
  expect_identical(format_unknown_arg("foo", choices), "`foo`")
  expect_identical(
    format_unknown_arg("regulatr", choices),
    "`regulatr` (did you mean `regulator`?)"
  )
  expect_identical(
    format_unknown_arg("widen", choices),
    "`widen` (did you mean `widen_endpoints` or `widen_default`?)"
  )
  expect_identical(
    format_unknown_arg("ref", choices),
    "`ref` (did you mean `ref_a` or `ref_b` or `ref_c`?)"
  )
  expect_identical(
    format_unknown_arg(
      "regulatr", choices, label = "prefix_regulatr", quote = ""
    ),
    "prefix_regulatr (did you mean regulator?)"
  )
  expect_identical(
    format_unknown_arg("foo", choices, label = "prefix_foo", quote = ""),
    "prefix_foo"
  )
  expect_identical(
    format_unknown_arg("", choices, label = "prefix_", quote = ""),
    "prefix_"
  )
})

test_that("assert_unknown_dots() accepts empty or allowed dots and aborts on unused dots", {
  expect_identical(expect_invisible(assert_unknown_dots("my_fun")), list())
  expect_identical(
    expect_invisible(
      assert_unknown_dots("my_fun", .internal = 1, allowed = ".internal")
    ),
    list(.internal = 1)
  )
  expect_identical(expect_invisible(assert_unknown_dots(NULL)), list())
  expect_identical(
    expect_invisible(
      assert_unknown_dots(NULL, conc.origin = 5, allowed = "conc.origin")
    ),
    list(conc.origin = 5)
  )

  err_unnamed <- expect_error(
    assert_unknown_dots("my_fun", 1),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unnamed),
    "Unknown argument(s) to my_fun(): (unnamed)."
  )

  err_mixed <- expect_error(
    assert_unknown_dots(
      "my_fun",
      .internal = 1,
      regulatr = "FDA",
      zzz = 2,
      3,
      allowed = ".internal",
      valid_args = c("regulator", "alpha")
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_mixed),
    paste0(
      "Unknown argument(s) to my_fun(): ",
      "`regulatr` (did you mean `regulator`?), `zzz`, (unnamed)."
    )
  )

  err_hint <- expect_error(
    assert_unknown_dots(
      "my_fun",
      start = 0,
      valid_args = c("data", "target_groups"),
      hint = "  Use `target_groups`."
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_hint),
    "Unknown argument(s) to my_fun(): `start`.  Use `target_groups`."
  )

  # unnamed_hint applies only when at least one dot is unnamed
  expect_identical(
    expect_invisible(
      assert_unknown_dots(
        "my_fun",
        .internal = 1,
        allowed = ".internal",
        unnamed_hint = "  Name all arguments."
      )
    ),
    list(.internal = 1)
  )
  err_named_no_unnamed_hint <- expect_error(
    assert_unknown_dots(
      "my_fun",
      start = 0,
      valid_args = c("data", "target_groups"),
      hint = "  Use `target_groups`.",
      unnamed_hint = "  Name all arguments."
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_named_no_unnamed_hint),
    "Unknown argument(s) to my_fun(): `start`.  Use `target_groups`."
  )
  err_unnamed_hint <- expect_error(
    assert_unknown_dots(
      "my_fun",
      1,
      unnamed_hint = "  Name all arguments."
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unnamed_hint),
    "Unknown argument(s) to my_fun(): (unnamed).  Name all arguments."
  )
  err_mixed_hints <- expect_error(
    assert_unknown_dots(
      "my_fun",
      start = 0,
      1,
      valid_args = c("data", "target_groups"),
      hint = "  Use `target_groups`.",
      unnamed_hint = "  Name all arguments."
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_mixed_hints),
    paste0(
      "Unknown argument(s) to my_fun(): `start`, (unnamed).",
      "  Use `target_groups`.  Name all arguments."
    )
  )

  # Caller-formals lookup via wrapper function
  res <- test_dots_caller_helper(.internal = 42)
  expect_identical(res$dots, list(.internal = 42))

  err_caller <- expect_error(
    test_dots_caller_helper(alhpa = 0.05),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_caller),
    "Unknown argument(s) to test_dots_caller_helper(): `alhpa` (did you mean `alpha`?)."
  )

  err_pref <- expect_error(
    test_dots_caller_helper(Widen = "cmax"),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_pref),
    paste0(
      "Unknown argument(s) to test_dots_caller_helper(): ",
      "`Widen` (did you mean `widen_endpoints` or `widen_default`?)."
    )
  )

  # Duplicate allowed arguments abort (with and without `fun`)
  err_dup_fun <- expect_error(
    test_dots_caller_helper(.internal = 1, .internal = 2),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dup_fun),
    "Duplicate argument(s) to test_dots_caller_helper(): `.internal`."
  )

  err_dup_null <- expect_error(
    assert_unknown_dots(
      NULL, conc.origin = 1, conc.origin = 2, allowed = "conc.origin"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dup_null),
    "Duplicate argument(s): conc.origin."
  )

  # Without `fun`, messages are unquoted and suggest public `allowed` names
  err_null_typo <- expect_error(
    assert_unknown_dots(NULL, conc.orign = 1, allowed = "conc.origin"),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_null_typo),
    "Unknown argument(s): conc.orign (did you mean conc.origin?)."
  )
  err_null_unnamed <- expect_error(
    assert_unknown_dots(NULL, 1, 2),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_null_unnamed),
    "Unknown argument(s): (unnamed)."
  )
  err_dup_unknown <- expect_error(
    assert_unknown_dots("my_fun", zzz = 1, zzz = 2, valid_args = "alpha"),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dup_unknown),
    "Unknown argument(s) to my_fun(): `zzz`."
  )
})

test_that("assert_unknown_dot_names() returns NULL for empty and NULL inputs", {
  expect_identical(
    expect_invisible(assert_unknown_dot_names(character())),
    NULL
  )
  expect_identical(
    expect_invisible(assert_unknown_dot_names(NULL)),
    NULL
  )
})

test_that("assert_auc_check(), assert_auc_lambdaz(), and assert_auc_clast() validate inputs", {
  expect_identical(assert_auc_check(TRUE), TRUE)
  expect_identical(assert_auc_check(FALSE), FALSE)
  for (bad in list(NA, logical(0), c(TRUE, FALSE), "bad", NULL, list(TRUE))) {
    expect_error(
      assert_auc_check(bad),
      class = "pknca_error_check_invalid",
      info = deparse(bad)
    )
  }

  expect_identical(assert_auc_lambdaz(0.1), 0.1)
  expect_identical(assert_auc_lambdaz(1L), 1)
  na_vals <- list(NA, NA_real_, NA_integer_, NA_character_, NA_complex_, NaN)
  for (na_val in na_vals) {
    expect_identical(
      assert_auc_lambdaz(na_val),
      NA_real_,
      info = deparse(na_val)
    )
  }
  for (bad in list(-1, 0, Inf, -Inf)) {
    expect_error(
      assert_auc_lambdaz(bad),
      class = "pknca_error_numeric_between",
      info = deparse(bad)
    )
  }
  bad_lambdaz <- list(
    TRUE, FALSE, "bad", numeric(0), logical(0), character(0),
    c(0.1, 0.2), c(NA, NA), NULL, list(0.1), list(NA),
    factor("0.1"), factor(NA), as.Date("2020-01-01"), as.Date(NA),
    1 + 0i, raw(1)
  )
  for (bad in bad_lambdaz) {
    expect_error(
      assert_auc_lambdaz(bad),
      class = "pknca_error_lambdaz_invalid",
      info = deparse(bad)
    )
  }

  expect_identical(assert_auc_clast(1), 1)
  expect_identical(assert_auc_clast(1L), 1)
  expect_identical(assert_auc_clast(0), 0)
  expect_identical(assert_auc_clast(-2), -2)
  for (na_val in na_vals) {
    expect_identical(
      assert_auc_clast(na_val),
      NA_real_,
      info = deparse(na_val)
    )
  }
  bad_clast <- list(
    TRUE, FALSE, "bad", numeric(0), logical(0), character(0),
    c(1, 2), c(NA, NA), NULL, list(1), list(NA),
    factor("1"), factor(NA), as.Date("2020-01-01"), as.Date(NA),
    1 + 0i, raw(1)
  )
  for (bad in bad_clast) {
    expect_error(
      assert_auc_clast(bad, clast_name = "clast.obs"),
      class = "pknca_error_clast_invalid",
      regexp = "clast.obs",
      info = deparse(bad)
    )
  }
})
