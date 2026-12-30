test_that("assert_intervals works with valid intervals", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  result <- assert_intervals(intervals = data.frame(start = 0, end = 1, cmax = TRUE), data = o_data)
  expect_equal(result, expected = data.frame(start = 0, end = 1, cmax = TRUE))
})

test_that("assert_intervals works with valid intervals (ungrouped)", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1,], conc~Time)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  result <- assert_intervals(intervals = data.frame(start = 0, end = 1, cmax = TRUE), data = o_data)
  expect_equal(result, expected = data.frame(start = 0, end = 1, cmax = TRUE))
})

test_that("assert_intervals errors with non-data frame intervals", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  non_df_intervals <- list(a = 1, b = 2)
  
  expect_error(assert_intervals(non_df_intervals, data = o_data), 
               regex = "Must be of type 'data.frame'",
               fixed = TRUE)
})

test_that("assert_intervals errors with non-data frame intervals (ungrouped)", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1,], conc~Time)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  non_df_intervals <- list(a = 1, b = 2)
  
  expect_error(assert_intervals(intervals = non_df_intervals, data = o_data), 
               regex = "Must be of type 'data.frame'",
               fixed = TRUE)
})

test_that("assert_intervals errors with non-PKNCAdata data object", {
  expect_error(assert_intervals(intervals = data.frame(start = 0, end = 1, cmax = TRUE), 
                                data = data.frame(a = 1, b = 2)),
               regex = "Must inherit from class 'PKNCAdata'",
               fixed = TRUE)
})

test_that("assert_intervals errors with invalid columns", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  invalid_intervals <- data.frame(
    mean = TRUE,  # Not allowed NCA params
    median = TRUE
  )
  
  expect_error(assert_intervals(intervals = invalid_intervals, data = o_data), 
               regex = "The following columns in 'intervals' are not allowed:",
               fixed = TRUE)
})

test_that("assert_intervals errors with invalid columns", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1,], conc~Time)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  invalid_intervals <- data.frame(
    mean = TRUE,  # Not allowed NCA params
    median = TRUE
  )
  
  expect_error(assert_intervals(intervals = invalid_intervals, data = o_data), 
               regex = "The following columns in 'intervals' are not allowed:",
               fixed = TRUE)
})

test_that("set_intervals works with valid intervals", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  result <- set_intervals(data = o_data, intervals = data.frame(start = 0, end = 1, cmin = TRUE))
  
  expect_equal(result$intervals, check.interval.specification(data.frame(start = 0, end = 1, cmin = TRUE)))
})

test_that("set_intervals works with valid intervals (ungrouped)", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1,], conc~Time)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  result <- set_intervals(data = o_data, intervals = data.frame(start = 0, end = 1, cmin = TRUE))
  
  expect_equal(result$intervals, check.interval.specification(data.frame(start = 0, end = 1, cmin = TRUE)))
})

test_that("set_intervals fails with invalid intervals", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  expect_error(set_intervals(data = o_data, intervals = data.frame(start = 0, end = 1, cmedian = TRUE)), 
               regex = "The following columns in 'intervals' are not allowed:",
               fixed = TRUE)
})

test_that("set_intervals fails when not using PKNCAdata", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  
  expect_error(set_intervals(data = o_conc, intervals = data.frame(start = 0, end = 1, cmin = TRUE)), 
               regex = "Must inherit from class 'PKNCAdata'")
})

test_that("assert_intervals allows a tau column for multiple-dose parameters", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  intervals <- data.frame(start = 0, end = 24, tau = 24, mrt.md.inf.obs = TRUE)

  expect_equal(assert_intervals(intervals = intervals, data = o_data), expected = intervals)
})

test_that("assert_intervals points a renamed parameter at its new name", {
  o_conc <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  err <-
    expect_error(
      assert_intervals(
        intervals = data.frame(start = 0, end = 24, f = TRUE),
        data = o_data
      ),
      class = "pknca_error_invalid_interval_columns"
    )
  expect_match(conditionMessage(err), "'f' is now named 'f.inf.obs'", fixed = TRUE)
})

test_that("assert_intervals refuses a sparse-only parameter for dense data", {
  d_conc <- data.frame(id = 1L, conc = c(0, 2, 1, 0.5), time = c(0, 1, 2, 4))
  o_data_dense <- PKNCAdata(PKNCAconc(d_conc, conc~time|id), intervals = data.frame(start = 0, end = 4, cmax = TRUE))
  expect_error(
    assert_intervals(data.frame(start = 0, end = 4, auclast_se = TRUE, auclast_df = TRUE), o_data_dense),
    regexp = "These parameters are only calculated for sparse PK.*auclast_se, auclast_df",
    class = "pknca_error_sparse_only_parameter"
  )
  # Requesting it as FALSE is not a request
  expect_no_error(
    assert_intervals(data.frame(start = 0, end = 4, cmax = TRUE, auclast_se = FALSE), o_data_dense)
  )

  d_sparse <- data.frame(id = 1:8, conc = c(0, 0, 2, 3, 1, 1.5, 0.4, 0.6), time = rep(c(0, 1, 2, 4), each = 2))
  o_data_sparse <-
    PKNCAdata(
      PKNCAconc(d_sparse, conc~time|id, sparse = TRUE),
      intervals = data.frame(start = 0, end = 4, cmax = TRUE)
    )
  expect_no_error(
    assert_intervals(data.frame(start = 0, end = 4, auclast_se = TRUE), o_data_sparse)
  )
})

test_that("the conflicting interval_ids are named, at most five", {
  intervals_many <-
    data.frame(
      interval_id = rep(letters[1:6], each = 2),
      start = 0, end = rep(c(24, 48), times = 6), cmax = TRUE
    )
  expect_error(
    check.interval.specification(intervals_many),
    class = "pknca_error_secondary_id_conflict",
    regexp = "'a', 'b', 'c', 'd', 'e', ... must describe",
    fixed = TRUE
  )
  expect_error(
    check.interval.specification(intervals_many[1:10, ]),
    class = "pknca_error_secondary_id_conflict",
    regexp = "'a', 'b', 'c', 'd', 'e' must describe",
    fixed = TRUE
  )
})

test_that("rows of one interval may point at different references", {
  intervals_pointers <-
    data.frame(
      interval_id = c("a", "a", "r1", "r2"),
      start = c(0, 0, 100, 150), end = c(24, 24, 124, 174),
      cmax = TRUE, ratio.cmax = c(TRUE, TRUE, FALSE, FALSE),
      ratio.cmax_ref = c("r1", "r2", NA, NA)
    )
  expect_no_error(check.interval.specification(intervals_pointers))
  expect_identical(
    check.interval.specification(intervals_pointers)$ratio.cmax_ref,
    c("r1", "r2", NA, NA)
  )
  # The same id with another window is still a conflict
  intervals_pointers$end[2] <- 48
  expect_error(
    check.interval.specification(intervals_pointers),
    class = "pknca_error_secondary_id_conflict"
  )
})

test_that("one interval_id identifies one interval in every entry point", {
  d_conc <- data.frame(id = 1L, conc = c(0, 2, 1, 0.5), time = c(0, 1, 2, 4))
  o_conc <- PKNCAconc(d_conc, conc~time|id)
  intervals_ok <- data.frame(start = 0, end = 4, cmax = TRUE)
  o_data <- PKNCAdata(o_conc, intervals = intervals_ok)
  # The id is reused for a different window
  intervals_reused <-
    data.frame(interval_id = "a", start = c(0, 2), end = c(2, 4), cmax = TRUE)
  expect_error(
    assert_intervals(intervals_reused, o_data),
    class = "pknca_error_secondary_id_conflict",
    regexp = "'a'"
  )
  expect_error(
    set_intervals(o_data, intervals_reused),
    class = "pknca_error_secondary_id_conflict"
  )
  expect_error(
    PKNCAdata(o_conc, intervals = intervals_reused),
    class = "pknca_error_secondary_id_conflict"
  )
  o_data_reused <- o_data
  o_data_reused$intervals <- intervals_reused
  expect_error(
    pk.nca(o_data_reused),
    class = "pknca_error_secondary_id_conflict"
  )
  # ... and for a different group
  d_conc_groups <- data.frame(id = rep(1:2, each = 3), conc = c(0, 2, 1, 0, 3, 1), time = rep(c(0, 1, 2), 2))
  o_data_groups <- PKNCAdata(PKNCAconc(d_conc_groups, conc~time|id), intervals = data.frame(start = 0, end = 2, cmax = TRUE))
  expect_error(
    assert_intervals(
      data.frame(interval_id = "a", id = 1:2, start = 0, end = 2, cmax = TRUE),
      o_data_groups
    ),
    class = "pknca_error_secondary_id_conflict"
  )
  # Rows of one interval, which differ only in what they calculate or impute,
  # share an id, and distinct intervals have distinct ids
  intervals_split <-
    data.frame(
      interval_id = c("a", "a", "b", NA), start = c(0, 0, 2, 2), end = c(2, 2, 4, 4),
      cmax = c(TRUE, FALSE, TRUE, TRUE), cmin = c(FALSE, TRUE, FALSE, FALSE)
    )
  expect_identical(assert_intervals(intervals_split, o_data), intervals_split)
  expect_s3_class(PKNCAdata(o_conc, intervals = intervals_split), "PKNCAdata")
})

test_that("assert_intervals allows the column that the impute setting names", {
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 2, cmax = TRUE))
  intervals <- data.frame(start = 0, end = 2, cmax = TRUE, my_impute = "start_conc0")
  # The column is not allowed unless the setting names it
  expect_error(
    assert_intervals(intervals, o_data),
    class = "pknca_error_invalid_interval_columns",
    regexp = "my_impute"
  )
  o_data$impute <- "my_impute"
  expect_identical(assert_intervals(intervals, o_data), intervals)
  expect_identical(
    set_intervals(o_data, intervals)$intervals,
    check.interval.specification(intervals, impute = "my_impute")
  )
  # Only the column that is named is allowed
  expect_error(
    assert_intervals(cbind(intervals, other = "x"), o_data),
    class = "pknca_error_invalid_interval_columns",
    regexp = "other"
  )
  # The named column must be character, whatever its name
  intervals_numeric <- intervals
  intervals_numeric$my_impute <- 1
  expect_error(
    assert_intervals(intervals_numeric, o_data),
    class = "pknca_error_interval_impute_not_character",
    regexp = "my_impute"
  )
  expect_error(
    PKNCAdata(o_conc, intervals = intervals_numeric, impute = "my_impute"),
    class = "pknca_error_interval_impute_not_character"
  )
  intervals_factor <- intervals
  intervals_factor$my_impute <- factor("start_conc0")
  expect_error(
    assert_intervals(intervals_factor, o_data),
    class = "pknca_error_interval_impute_not_character",
    regexp = "my_impute"
  )
  # A column of only NA is no imputation, whatever its type and name
  for (empty in list(NA, NA_character_)) {
    intervals_empty <- intervals
    intervals_empty$my_impute <- empty
    expect_identical(assert_intervals(intervals_empty, o_data), intervals_empty)
  }
  # The generic column is held to the same rule when it is the one read
  o_data$impute <- NA_character_
  expect_error(
    assert_intervals(data.frame(start = 0, end = 2, cmax = TRUE, impute = 1), o_data),
    class = "pknca_error_interval_impute_not_character",
    regexp = "'impute'"
  )
  for (empty in list(NA, NA_character_)) {
    intervals_empty <- data.frame(start = 0, end = 2, cmax = TRUE, impute = empty)
    expect_identical(assert_intervals(intervals_empty, o_data), intervals_empty)
    expect_s3_class(PKNCAdata(o_conc, intervals = intervals_empty), "PKNCAdata")
  }
  # The default setting and the method-string setting still allow only "impute"
  expect_identical(
    assert_intervals(data.frame(start = 0, end = 2, cmax = TRUE, impute = "start_conc0"), o_data),
    data.frame(start = 0, end = 2, cmax = TRUE, impute = "start_conc0")
  )
  o_data$impute <- "start_conc0"
  expect_error(
    assert_intervals(data.frame(start = 0, end = 2, cmax = TRUE, impute = 1), o_data),
    class = "pknca_error_interval_impute_not_character",
    regexp = "'impute'"
  )
  expect_error(
    assert_intervals(intervals, o_data),
    class = "pknca_error_invalid_interval_columns",
    regexp = "my_impute"
  )
})

test_that("rows sharing an interval_id may differ in the named impute column", {
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  intervals <-
    data.frame(
      interval_id = "a", start = 0, end = 2, cmax = c(TRUE, FALSE), cmin = c(FALSE, TRUE),
      my_impute = c("start_conc0", "start_predose")
    )
  expect_s3_class(PKNCAdata(o_conc, intervals = intervals, impute = "my_impute"), "PKNCAdata")
  expect_error(
    PKNCAdata(o_conc, intervals = intervals, impute = "other_name"),
    class = "pknca_error_invalid_interval_columns"
  )
  expect_error(
    check.interval.specification(intervals),
    class = "pknca_error_secondary_id_conflict"
  )
  expect_identical(
    check.interval.specification(intervals, impute = "my_impute")[, names(intervals)],
    intervals
  )
})

test_that("set_intervals() completes the intervals as PKNCAdata() does, so pk.nca() runs", {
  d_conc <- data.frame(id = rep(1:2, each = 5), time = rep(c(0, 1, 2, 4, 8), 2), conc = c(0, 6, 8, 4, 2, 0, 3, 4, 2, 1))
  d_dose <- data.frame(id = 1:2, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  intervals <- data.frame(start = 0, end = 8, cmax = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)

  # The same table
  o_data_same <- set_intervals(o_data, intervals)
  expect_identical(o_data_same$intervals, o_data$intervals)
  expect_identical(as.data.frame(pk.nca(o_data_same)), as.data.frame(pk.nca(o_data)))

  # A table with one more parameter gives what building the object with it does
  intervals_more <- data.frame(start = 0, end = 8, cmax = TRUE, cmin = TRUE)
  o_data_more <- set_intervals(o_data, intervals_more)
  o_data_more_built <- PKNCAdata(o_conc, o_dose, intervals = intervals_more)
  expect_identical(o_data_more$intervals, o_data_more_built$intervals)
  d_res_more <- as.data.frame(pk.nca(o_data_more))
  expect_identical(d_res_more, as.data.frame(pk.nca(o_data_more_built)))
  expect_equal(d_res_more$PPORRES[d_res_more$PPTESTCD == "cmin"], c(0, 0))

  # An impute column
  intervals_impute <- data.frame(start = 0.5, end = 8, auclast = TRUE, impute = "start_conc0")
  o_data_impute <- set_intervals(o_data, intervals_impute)
  o_data_impute_built <- PKNCAdata(o_conc, o_dose, intervals = intervals_impute)
  expect_identical(o_data_impute$intervals, o_data_impute_built$intervals)
  expect_identical(as.data.frame(pk.nca(o_data_impute)), as.data.frame(pk.nca(o_data_impute_built)))

  # A column named by the impute setting
  intervals_my_impute <- data.frame(start = 0.5, end = 8, auclast = TRUE, my_impute = "start_conc0")
  o_data_my_impute <- PKNCAdata(
    o_conc, o_dose,
    intervals = cbind(intervals, my_impute = NA_character_),
    impute = "my_impute"
  )
  o_data_my_impute_built <- PKNCAdata(o_conc, o_dose, intervals = intervals_my_impute, impute = "my_impute")
  o_data_my_impute <- set_intervals(o_data_my_impute, intervals_my_impute)
  expect_identical(o_data_my_impute$intervals, o_data_my_impute_built$intervals)
  expect_identical(
    as.data.frame(pk.nca(o_data_my_impute)),
    as.data.frame(pk.nca(o_data_my_impute_built))
  )
  # The imputation is used:  auclast starts from the 0 imputed at 0.5
  expect_identical(
    as.data.frame(pk.nca(o_data_my_impute)),
    as.data.frame(pk.nca(o_data_impute_built))
  )
})

test_that("pk.nca() completes intervals assigned directly or set before a parameter was registered", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 6, 8, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  intervals <- data.frame(start = 0, end = 8, cmax = TRUE, cmin = TRUE)
  o_data_built <- PKNCAdata(o_conc, intervals = intervals)
  o_data_direct <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 8, cmax = TRUE))
  o_data_direct$intervals <- intervals
  expect_identical(as.data.frame(pk.nca(o_data_direct)), as.data.frame(pk.nca(o_data_built)))

  local_interval_cols()
  add.interval.col(
    name = "conc_mean_set_intervals", FUN = "mean", values = c(FALSE, TRUE),
    unit_type = "conc", pretty_name = "Mean concentration", desc = "Mean concentration",
    formalsmap = list(x = "conc"), depends = NULL
  )
  expect_false("conc_mean_set_intervals" %in% names(o_data_built$intervals))
  d_res <- as.data.frame(pk.nca(o_data_built))
  expect_equal(d_res$PPTESTCD, c("cmax", "cmin"))
  expect_equal(d_res$PPORRES, c(8, 0))
})

test_that("a table with no rows is refused by PKNCAdata() and accepted by set_intervals()", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 6, 8, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  intervals <- data.frame(start = 0, end = 8, cmax = TRUE)
  expect_error(
    PKNCAdata(o_conc, intervals = intervals[0, ]),
    class = "pknca_error_interval_no_rows",
    regexp = "interval specification has no rows"
  )
  o_data <- PKNCAdata(o_conc, intervals = intervals)
  # set_intervals() stores the zero-row table as given
  o_data_none <- set_intervals(o_data, intervals[0, ])
  expect_identical(o_data_none$intervals, intervals[0, ])
  # pk.nca() has nothing to calculate
  expect_error(
    pk.nca(o_data_none),
    class = "pknca_error_no_results",
    regexp = "No intervals given, so no NCA results can be calculated."
  )
  # So is a zero-row table assigned directly
  o_data_direct <- o_data
  o_data_direct$intervals <- intervals[0, ]
  expect_error(
    pk.nca(o_data_direct),
    class = "pknca_error_no_results",
    regexp = "No intervals given, so no NCA results can be calculated."
  )
})

test_that("interval_auc_params() enumerates every registered interval-AUC parameter and its base", {
  int_map <- interval_auc_params()
  expected_mapped <- c(
    aucint.all = "aucall",
    aucint.all.dose = "aucall",
    aucint.inf.obs = "aucinf.obs",
    aucint.inf.obs.dose = "aucinf.obs",
    aucint.inf.pred = "aucinf.pred",
    aucint.inf.pred.dose = "aucinf.pred",
    aucint.last = "auclast",
    aucint.last.dose = "auclast",
    aucivint.all = "aucivall",
    aucivint.inf.obs = "aucivinf.obs",
    aucivint.inf.pred = "aucivinf.pred",
    aucivint.last = "aucivlast",
    aucivpbext.int.all = "aucivpbext.all",
    aucivpbext.int.last = "aucivpbext.last",
    aucivpbextint.all = "aucivpbext.all",
    aucivpbextint.last = "aucivpbext.last",
    aumcint.all = "aumcall",
    aumcint.all.dose = "aumcall",
    aumcint.inf.obs = "aumcinf.obs",
    aumcint.inf.obs.dose = "aumcinf.obs",
    aumcint.inf.pred = "aumcinf.pred",
    aumcint.inf.pred.dose = "aumcinf.pred",
    aumcint.last = "aumclast",
    aumcint.last.dose = "aumclast",
    aumcivint.all = "aumcivall",
    aumcivint.inf.obs = "aumcivinf.obs",
    aumcivint.inf.pred = "aumcivinf.pred",
    aumcivint.last = "aumcivlast",
    cl.int.all = "cl.all",
    cl.int.inf.obs = "cl.inf.obs",
    cl.int.inf.pred = "cl.inf.pred",
    cl.int.last = "cl.last",
    cl.ivint.all = "cl.iv.all",
    cl.ivint.inf.obs = "cl.iv.inf.obs",
    cl.ivint.inf.pred = "cl.iv.inf.pred",
    cl.ivint.last = "cl.iv.last",
    clr.int.all = "clr.all",
    clr.int.inf.obs = "clr.inf.obs",
    clr.int.inf.pred = "clr.inf.pred",
    clr.int.last = "clr.last",
    f.int.all = "f.all",
    f.int.inf.obs = "f.inf.obs",
    f.int.inf.pred = "f.inf.pred",
    f.int.last = "f.last",
    f.int.obs = "f.inf.obs",
    f.int.pred = "f.inf.pred",
    kel.int.all = "kel.all",
    kel.int.inf.obs = "kel.inf.obs",
    kel.int.inf.pred = "kel.inf.pred",
    kel.int.last = "kel.last",
    kel.ivint.all = "kel.iv.all",
    kel.ivint.inf.obs = "kel.iv.inf.obs",
    kel.ivint.inf.pred = "kel.iv.inf.pred",
    kel.ivint.last = "kel.iv.last",
    mr.aucint.all = "mr.aucall",
    mr.aucint.inf.obs = "mr.aucinf.obs",
    mr.aucint.inf.pred = "mr.aucinf.pred",
    mr.aucint.last = "mr.auclast",
    mr.aucivint.all = "mr.aucivall",
    mr.aucivint.inf.obs = "mr.aucivinf.obs",
    mr.aucivint.inf.pred = "mr.aucivinf.pred",
    mr.aucivint.last = "mr.aucivlast",
    mrt.int.all = "mrt.all",
    mrt.int.inf.obs = "mrt.inf.obs",
    mrt.int.inf.pred = "mrt.inf.pred",
    mrt.int.last = "mrt.last",
    mrt.ivint.all = "mrt.iv.all",
    mrt.ivint.inf.obs = "mrt.iv.inf.obs",
    mrt.ivint.inf.pred = "mrt.iv.inf.pred",
    mrt.ivint.last = "mrt.iv.last",
    ratio.aucint.all = "ratio.aucall",
    ratio.aucint.inf.obs = "ratio.aucinf.obs",
    ratio.aucint.inf.pred = "ratio.aucinf.pred",
    ratio.aucint.last = "ratio.auclast",
    ratio.aucivint.all = "ratio.aucivall",
    ratio.aucivint.inf.obs = "ratio.aucivinf.obs",
    ratio.aucivint.inf.pred = "ratio.aucivinf.pred",
    ratio.aucivint.last = "ratio.aucivlast",
    thalf.eff.int.all = "thalf.eff.all",
    thalf.eff.int.inf.obs = "thalf.eff.inf.obs",
    thalf.eff.int.inf.pred = "thalf.eff.inf.pred",
    thalf.eff.int.last = "thalf.eff.last",
    thalf.eff.ivint.all = "thalf.eff.iv.all",
    thalf.eff.ivint.inf.obs = "thalf.eff.iv.inf.obs",
    thalf.eff.ivint.inf.pred = "thalf.eff.iv.inf.pred",
    thalf.eff.ivint.last = "thalf.eff.iv.last",
    vss.int.all = "vss.all",
    vss.int.inf.obs = "vss.inf.obs",
    vss.int.inf.pred = "vss.inf.pred",
    vss.int.last = "vss.last",
    vss.ivint.all = "vss.iv.all",
    vss.ivint.inf.obs = "vss.iv.inf.obs",
    vss.ivint.inf.pred = "vss.iv.inf.pred",
    vss.ivint.last = "vss.iv.last",
    vz.int.all = "vz.all",
    vz.int.inf.obs = "vz.inf.obs",
    vz.int.inf.pred = "vz.inf.pred",
    vz.int.last = "vz.last",
    vz.ivint.all = "vz.iv.all",
    vz.ivint.inf.obs = "vz.iv.inf.obs",
    vz.ivint.inf.pred = "vz.iv.inf.pred",
    vz.ivint.last = "vz.iv.last"
  )
  expected_unmapped <- c(
    "cav.int.all", "cav.int.inf.obs", "cav.int.inf.pred", "cav.int.last",
    "cav.ivint.all", "cav.ivint.inf.obs", "cav.ivint.inf.pred", "cav.ivint.last",
    "mr.cav.int.all", "mr.cav.int.inf.obs", "mr.cav.int.inf.pred", "mr.cav.int.last",
    "mr.cav.ivint.all", "mr.cav.ivint.inf.obs", "mr.cav.ivint.inf.pred", "mr.cav.ivint.last",
    "mrt.ivmd.inf.obs", "mrt.ivmd.inf.pred", "mrt.ivmd.obs", "mrt.ivmd.pred",
    "mrt.md.inf.obs", "mrt.md.inf.pred", "mrt.md.obs", "mrt.md.pred",
    "ratio.cav.int.all", "ratio.cav.int.inf.obs", "ratio.cav.int.inf.pred", "ratio.cav.int.last",
    "ratio.cav.ivint.all", "ratio.cav.ivint.inf.obs", "ratio.cav.ivint.inf.pred", "ratio.cav.ivint.last",
    "vss.ivmd.inf.obs", "vss.ivmd.inf.pred", "vss.ivmd.obs", "vss.ivmd.pred",
    "vss.md.inf.obs", "vss.md.inf.pred", "vss.md.obs", "vss.md.pred"
  )
  expected_all <- c(expected_mapped, stats::setNames(rep(NA_character_, length(expected_unmapped)), expected_unmapped))
  expected_all <- expected_all[sort(names(expected_all))]

  expect_identical(int_map, expected_all)
  non_na_bases <- unname(int_map[!is.na(int_map)])
  expect_true(all(non_na_bases %in% names(get.interval.cols())))
  expect_false(any(non_na_bases %in% names(int_map)))
  expect_false(any(non_na_bases %in% finite_interval_params()))
  expect_true(all(names(interval_auc_params()) %in% finite_interval_params()))
})

test_that("assert_intervals() refuses interval AUCs with end = Inf and names the base parameter", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 6, 8, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 8, cmax = TRUE))

  # Representative mappings from every family
  expected_pairs <- c(
    aucint.last = "auclast",
    aucint.all = "aucall",
    aucint.inf.obs = "aucinf.obs",
    aucint.inf.pred = "aucinf.pred",
    aucint.last.dose = "auclast",
    aucint.all.dose = "aucall",
    aucint.inf.obs.dose = "aucinf.obs",
    aucint.inf.pred.dose = "aucinf.pred",
    aumcint.last = "aumclast",
    aumcint.all = "aumcall",
    aumcint.inf.obs = "aumcinf.obs",
    aumcint.inf.pred = "aumcinf.pred",
    aumcint.last.dose = "aumclast",
    aucivint.last = "aucivlast",
    aucivint.all = "aucivall",
    aucivint.inf.obs = "aucivinf.obs",
    aucivint.inf.pred = "aucivinf.pred",
    aumcivint.last = "aumcivlast",
    aumcivint.all = "aumcivall",
    aumcivint.inf.obs = "aumcivinf.obs",
    aumcivint.inf.pred = "aumcivinf.pred",
    aucivpbext.int.last = "aucivpbext.last",
    aucivpbextint.all = "aucivpbext.all",
    ratio.aucint.last = "ratio.auclast",
    ratio.aucint.inf.pred = "ratio.aucinf.pred",
    ratio.aucivint.inf.obs = "ratio.aucivinf.obs",
    mr.aucint.all = "mr.aucall",
    mr.aucivint.last = "mr.aucivlast",
    cl.int.inf.obs = "cl.inf.obs",
    cl.ivint.last = "cl.iv.last",
    clr.int.inf.pred = "clr.inf.pred",
    f.int.last = "f.last",
    f.int.obs = "f.inf.obs",
    kel.int.all = "kel.all",
    mrt.ivint.inf.obs = "mrt.iv.inf.obs",
    thalf.eff.int.last = "thalf.eff.last",
    vss.int.inf.pred = "vss.inf.pred",
    vz.ivint.all = "vz.iv.all"
  )
  for (param in names(expected_pairs)) {
    iv <- data.frame(start = 0, end = Inf)
    iv[[param]] <- TRUE
    err <-
      expect_error(
        assert_intervals(iv, o_data),
        class = "pknca_error_aucint_infinite_end",
        info = param
      )
    expect_equal(
      conditionMessage(err),
      sprintf(
        "Interval AUC parameters cannot be used when `end` is `Inf`:\n  %s: use %s instead",
        param, expected_pairs[[param]]
      ),
      info = param
    )
  }

  # Parameters with no infinite-end base ask for a finite end
  for (param in c(
    "cav.int.inf.obs", "cav.int.last", "ratio.cav.int.inf.pred",
    "mr.cav.ivint.all", "mrt.md.inf.obs", "vss.ivmd.inf.pred"
  )) {
    iv <- data.frame(start = 0, end = Inf)
    iv[[param]] <- TRUE
    err <-
      expect_error(
        assert_intervals(iv, o_data),
        class = "pknca_error_aucint_infinite_end",
        info = param
      )
    expect_equal(
      conditionMessage(err),
      sprintf(
        "Interval AUC parameters cannot be used when `end` is `Inf`:\n  %s: give the interval a finite end",
        param
      ),
      info = param
    )
  }

  # Multiple offending columns are reported together in one message
  iv_multi <-
    data.frame(
      start = 0, end = Inf,
      aucint.inf.pred = TRUE,
      cav.int.inf.obs = TRUE,
      ratio.aucint.last = TRUE,
      aucint.all = FALSE,
      aucint.last = NA
    )
  err_multi <-
    expect_error(
      assert_intervals(iv_multi, o_data),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err_multi),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aucint.inf.pred: use aucinf.pred instead",
      "  cav.int.inf.obs: give the interval a finite end",
      "  ratio.aucint.last: use ratio.auclast instead",
      sep = "\n"
    )
  )
})

test_that("interval AUCs with end = Inf error in PKNCAdata(), set_intervals(), and pk.nca() after hand edits", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 6, 8, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  iv_bad <- data.frame(start = 0, end = Inf, aucint.inf.pred = TRUE)
  expected_msg <-
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aucint.inf.pred: use aucinf.pred instead",
      sep = "\n"
    )

  # PKNCAdata()
  err_data <-
    expect_error(
      PKNCAdata(o_conc, intervals = iv_bad),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(conditionMessage(err_data), expected_msg)

  # set_intervals()
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 8, aucint.inf.pred = TRUE))
  err_set <-
    expect_error(
      set_intervals(o_data, iv_bad),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(conditionMessage(err_set), expected_msg)

  # Hand-edited intervals before pk.nca(): changing end to Inf
  o_data_edited_end <- o_data
  o_data_edited_end$intervals$end <- Inf
  err_nca_end <-
    expect_error(
      pk.nca(o_data_edited_end),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(conditionMessage(err_nca_end), expected_msg)

  # Hand-edited intervals before pk.nca(): turning on an interval AUC on an Inf row
  o_data_inf <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, aucinf.pred = TRUE))
  o_data_inf$intervals$aucint.inf.pred <- TRUE
  err_nca_col <-
    expect_error(
      pk.nca(o_data_inf),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(conditionMessage(err_nca_col), expected_msg)

  # FALSE and NA on the Inf row are ignored by assert_intervals(); finite rows
  # with FALSE on the Inf row succeed through PKNCAdata()
  iv_mixed_na <-
    data.frame(
      start = c(0, 0, 0),
      end = c(8, Inf, Inf),
      aucint.last = c(TRUE, FALSE, NA),
      auclast = c(FALSE, TRUE, TRUE)
    )
  expect_identical(assert_intervals(iv_mixed_na, o_data), iv_mixed_na)
  iv_mixed_false <-
    data.frame(
      start = c(0, 0),
      end = c(8, Inf),
      aucint.last = c(TRUE, FALSE),
      auclast = c(FALSE, TRUE)
    )
  expect_s3_class(PKNCAdata(o_conc, intervals = iv_mixed_false), "PKNCAdata")

  # Zero-row intervals with an interval-AUC column do not error in assert_intervals()
  iv_empty <- iv_bad[0, , drop = FALSE]
  expect_identical(assert_intervals(iv_empty, o_data), iv_empty)
})

test_that("interval AUCs with a POSIXct Inf end are refused", {
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(id = 1, time = t0 + c(0, 1, 2, 4) * 3600, conc = c(0, 6, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  iv_dt <- data.frame(start = t0, end = as.POSIXct(Inf, origin = "1970-01-01", tz = "UTC"), aucint.last = TRUE)
  err <-
    expect_error(
      PKNCAdata(o_conc, intervals = iv_dt),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aucint.last: use auclast instead",
      sep = "\n"
    )
  )
})

test_that("interval AUCs with a difftime Inf end are refused", {
  d_conc <- data.frame(id = 1, time = as.difftime(c(0, 1, 2, 4), units = "hours"), conc = c(0, 6, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  iv_dt <-
    data.frame(
      start = as.difftime(0, units = "hours"),
      end = as.difftime(Inf, units = "hours"),
      aucint.inf.obs = TRUE
    )
  err <-
    expect_error(
      PKNCAdata(o_conc, intervals = iv_dt),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aucint.inf.obs: use aucinf.obs instead",
      sep = "\n"
    )
  )
})

test_that("newly registered interval-AUC parameters are caught automatically", {
  local_interval_cols()
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 6, 8, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)

  # Direct registration using an interval-AUC FUN
  add.interval.col(
    name = "custom.aucint.only",
    FUN = "pk.calc.aucint.last",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Custom AUCint",
    desc = "Custom interval AUC",
    formalsmap = list(conc = "conc.group", time = "time.group", time.dose = "time.dose.group")
  )
  # Derived via `depends`
  add.interval.col(
    name = "custom.from.aucint",
    FUN = "pk.calc.cl",
    values = c(FALSE, TRUE),
    unit_type = "clearance",
    pretty_name = "Custom derived",
    desc = "Derived from aucint.last",
    depends = "aucint.last",
    formalsmap = list(auc = "aucint.last")
  )
  # Derived via `pknca_ref()`
  add.interval.col(
    name = "custom.ref.aucint",
    FUN = "pk.calc.clr",
    values = c(FALSE, TRUE),
    unit_type = "renal_clearance",
    pretty_name = "Custom ref",
    desc = "Refers to aucint.last",
    depends = "ae",
    formalsmap = list(auc = pknca_ref("aucint.last"))
  )

  expect_true(all(c("custom.aucint.only", "custom.from.aucint", "custom.ref.aucint") %in% names(interval_auc_params())))
  err <-
    expect_error(
      PKNCAdata(
        o_conc,
        intervals = data.frame(
          start = 0, end = Inf,
          custom.aucint.only = TRUE,
          custom.from.aucint = TRUE,
          custom.ref.aucint = TRUE
        )
      ),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  custom.aucint.only: give the interval a finite end",
      "  custom.from.aucint: give the interval a finite end",
      "  custom.ref.aucint: give the interval a finite end",
      sep = "\n"
    )
  )
})

test_that("assert_intervals() resolves keep_interval_cols from global PKNCA.options()", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)

  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 8, 24),
    conc = c(0, 10, 8, 4, 2, 1)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  iv_visit <- data.frame(start = 0, end = 24, auclast = TRUE, visit = "Day1")
  iv_arm <- data.frame(start = 0, end = 24, auclast = TRUE, arm = "A")

  # Without keep_interval_cols, the extra column is rejected
  expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv_visit),
    class = "pknca_error_invalid_interval_columns"
  )

  # Setting keep_interval_cols globally allows the column in PKNCAdata(),
  # assert_intervals(), set_intervals(), and pk.nca()
  PKNCA.options(keep_interval_cols = "visit")
  o_data <- PKNCAdata(o_conc, o_dose, intervals = iv_visit)
  expect_identical(assert_intervals(iv_visit, o_data), iv_visit)
  expect_s3_class(set_intervals(o_data, iv_visit), "PKNCAdata")
  res_df <- as.data.frame(pk.nca(o_data))
  expect_identical(res_df$visit, "Day1")

  # Per-data options override the global setting (with another column or NULL)
  o_data_arm <- PKNCAdata(
    o_conc, o_dose,
    intervals = iv_arm,
    options = list(keep_interval_cols = "arm")
  )
  expect_identical(assert_intervals(iv_arm, o_data_arm), iv_arm)
  expect_error(
    assert_intervals(iv_visit, o_data_arm),
    class = "pknca_error_invalid_interval_columns"
  )
  expect_error(
    PKNCAdata(
      o_conc, o_dose,
      intervals = iv_visit,
      options = list(keep_interval_cols = NULL)
    ),
    class = "pknca_error_invalid_interval_columns"
  )
})

test_that("assert_intervals() and set_intervals() require start and end columns", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(0, 6, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 4, cmax = TRUE))

  expect_error(
    assert_intervals(data.frame(cmax = TRUE), o_data),
    class = "pknca_error_interval_missing_cols",
    regexp = "'start', 'end'"
  )
  expect_error(
    assert_intervals(data.frame(end = 4, cmax = TRUE), o_data),
    class = "pknca_error_interval_missing_cols",
    regexp = "'start'"
  )
  expect_error(
    assert_intervals(data.frame(start = 0, cmax = TRUE), o_data),
    class = "pknca_error_interval_missing_cols",
    regexp = "'end'"
  )
  expect_error(
    set_intervals(o_data, data.frame(cmax = logical(0))),
    class = "pknca_error_interval_missing_cols",
    regexp = "'start', 'end'"
  )
  expect_error(
    set_intervals(o_data, data.frame(start = numeric(0), cmax = logical(0))),
    class = "pknca_error_interval_missing_cols",
    regexp = "'end'"
  )
})

test_that("NA and NA_real_ start/end give NA error classes with data supplied", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(0, 6, 4, 2))
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  o_data <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 4, cmax = TRUE)
  )

  na_cases <- list(
    bare_na_start = list(
      ivl = data.frame(start = NA, end = 4, cmax = TRUE),
      err_class = "pknca_error_interval_na_start",
      err_msg = "Interval specification may not have NA for the starting time"
    ),
    real_na_start = list(
      ivl = data.frame(start = NA_real_, end = 4, cmax = TRUE),
      err_class = "pknca_error_interval_na_start",
      err_msg = "Interval specification may not have NA for the starting time"
    ),
    nan_start = list(
      ivl = data.frame(start = NaN, end = 4, cmax = TRUE),
      err_class = "pknca_error_interval_na_start",
      err_msg = "Interval specification may not have NA for the starting time"
    ),
    bare_na_end = list(
      ivl = data.frame(start = 0, end = NA, cmax = TRUE),
      err_class = "pknca_error_interval_na_end",
      err_msg = "Interval specification may not have NA for the end time"
    ),
    real_na_end = list(
      ivl = data.frame(start = 0, end = NA_real_, cmax = TRUE),
      err_class = "pknca_error_interval_na_end",
      err_msg = "Interval specification may not have NA for the end time"
    ),
    nan_end = list(
      ivl = data.frame(start = 0, end = NaN, cmax = TRUE),
      err_class = "pknca_error_interval_na_end",
      err_msg = "Interval specification may not have NA for the end time"
    ),
    multirow_na_start = list(
      ivl = data.frame(start = c(0, NA_real_), end = c(2, 4), cmax = TRUE),
      err_class = "pknca_error_interval_na_start",
      err_msg = "Interval specification may not have NA for the starting time"
    ),
    multirow_na_end = list(
      ivl = data.frame(start = c(0, 2), end = c(2, NA_real_), cmax = TRUE),
      err_class = "pknca_error_interval_na_end",
      err_msg = "Interval specification may not have NA for the end time"
    ),
    both_bare_na = list(
      ivl = data.frame(start = NA, end = NA, cmax = TRUE),
      err_class = "pknca_error_interval_na_start",
      err_msg = "Interval specification may not have NA for the starting time"
    )
  )

  for (nm in names(na_cases)) {
    cs <- na_cases[[nm]]
    err_assert <- expect_error(
      assert_intervals(cs$ivl, o_data),
      class = cs$err_class,
      info = paste(nm, "assert_intervals")
    )
    expect_equal(conditionMessage(err_assert), cs$err_msg, info = nm)

    err_set <- expect_error(
      set_intervals(o_data, cs$ivl),
      class = cs$err_class,
      info = paste(nm, "set_intervals")
    )
    expect_equal(conditionMessage(err_set), cs$err_msg, info = nm)

    err_data <- expect_error(
      PKNCAdata(o_conc, o_dose, intervals = cs$ivl),
      class = cs$err_class,
      info = paste(nm, "PKNCAdata")
    )
    expect_equal(conditionMessage(err_data), cs$err_msg, info = nm)

    o_mut <- o_data
    o_mut$intervals <- cs$ivl
    err_nca <- expect_error(
      pk.nca(o_mut),
      class = cs$err_class,
      info = paste(nm, "pk.nca")
    )
    expect_equal(conditionMessage(err_nca), cs$err_msg, info = nm)
  }

  # Date-time data with bare NA and POSIXct NA in start or end
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")
  d_dt_conc <- data.frame(
    id = 1,
    time = t0 + c(0, 1, 2, 4) * 3600,
    conc = c(0, 6, 4, 2)
  )
  d_dt_dose <- data.frame(id = 1, time = t0, dose = 100)
  o_dt_conc <- PKNCAconc(d_dt_conc, conc ~ time | id)
  o_dt_dose <- PKNCAdose(d_dt_dose, dose ~ time | id)
  o_dt_data <- PKNCAdata(
    o_dt_conc,
    o_dt_dose,
    intervals = data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
  )

  dt_na_cases <- list(
    dt_bare_na_start = list(
      ivl = data.frame(start = NA, end = t0 + 3600, cmax = TRUE),
      err_class = "pknca_error_interval_na_start"
    ),
    dt_posix_na_start = list(
      ivl = data.frame(
        start = as.POSIXct(NA, tz = "UTC"),
        end = t0 + 3600,
        cmax = TRUE
      ),
      err_class = "pknca_error_interval_na_start"
    ),
    dt_bare_na_end = list(
      ivl = data.frame(start = t0, end = NA, cmax = TRUE),
      err_class = "pknca_error_interval_na_end"
    ),
    dt_posix_na_end = list(
      ivl = data.frame(
        start = t0,
        end = as.POSIXct(NA, tz = "UTC"),
        cmax = TRUE
      ),
      err_class = "pknca_error_interval_na_end"
    )
  )

  for (nm in names(dt_na_cases)) {
    cs <- dt_na_cases[[nm]]
    expect_error(
      assert_intervals(cs$ivl, o_dt_data),
      class = cs$err_class,
      info = paste(nm, "assert_intervals")
    )
    expect_error(
      set_intervals(o_dt_data, cs$ivl),
      class = cs$err_class,
      info = paste(nm, "set_intervals")
    )
    expect_error(
      PKNCAdata(o_dt_conc, o_dt_dose, intervals = cs$ivl),
      class = cs$err_class,
      info = paste(nm, "PKNCAdata")
    )
  }

  # Zero-row numeric table still succeeds in assert_intervals() and set_intervals()
  iv_empty <- data.frame(
    start = numeric(0),
    end = numeric(0),
    cmax = logical(0)
  )
  expect_identical(assert_intervals(iv_empty, o_data), iv_empty)
  expect_identical(set_intervals(o_data, iv_empty)$intervals, iv_empty)
})

test_that("interval end-after-start errors carry both classes across entry points", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(0, 6, 4, 2))
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  o_data <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 4, cmax = TRUE)
  )
  iv_bad <- data.frame(start = 4, end = 2, cmax = TRUE)

  err_assert <- expect_error(
    assert_intervals(iv_bad, o_data),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_assert, "pknca_error_interval_start_gte_end")

  err_set <- expect_error(
    set_intervals(o_data, iv_bad),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_set, "pknca_error_interval_start_gte_end")

  err_data <- expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv_bad),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_data, "pknca_error_interval_start_gte_end")

  # -Inf end carries both pknca_error_interval_end_invalid and
  # pknca_error_interval_start_gte_end across entry points
  iv_neg_inf <- data.frame(start = 0, end = -Inf, cmax = TRUE)
  err_ni_assert <- expect_error(
    assert_intervals(iv_neg_inf, o_data),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_s3_class(err_ni_assert, "pknca_error_interval_start_gte_end")

  err_ni_set <- expect_error(
    set_intervals(o_data, iv_neg_inf),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_s3_class(err_ni_set, "pknca_error_interval_start_gte_end")

  err_ni_data <- expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv_neg_inf),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_s3_class(err_ni_data, "pknca_error_interval_start_gte_end")

  # difftime bounds in different units compare on a common scale across
  # assert_intervals(), set_intervals(), and PKNCAdata()
  iv_difftime_ok <- data.frame(
    start = as.difftime(30, units = "mins"),
    end = as.difftime(1, units = "hours"),
    cmax = TRUE
  )
  expect_identical(assert_intervals(iv_difftime_ok, o_data), iv_difftime_ok)
  set_dt_ok <- set_intervals(o_data, iv_difftime_ok)
  expect_identical(set_dt_ok$intervals$start, iv_difftime_ok$start)
  expect_identical(set_dt_ok$intervals$end, iv_difftime_ok$end)
  data_dt_ok <- PKNCAdata(o_conc, o_dose, intervals = iv_difftime_ok)
  expect_identical(data_dt_ok$intervals$start, iv_difftime_ok$start)
  expect_identical(data_dt_ok$intervals$end, iv_difftime_ok$end)

  iv_difftime_bad <- data.frame(
    start = as.difftime(1, units = "hours"),
    end = as.difftime(30, units = "mins"),
    cmax = TRUE
  )
  err_dt_assert <- expect_error(
    assert_intervals(iv_difftime_bad, o_data),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_dt_assert, "pknca_error_interval_start_gte_end")

  err_dt_set <- expect_error(
    set_intervals(o_data, iv_difftime_bad),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_dt_set, "pknca_error_interval_start_gte_end")

  err_dt_data <- expect_error(
    PKNCAdata(o_conc, o_dose, intervals = iv_difftime_bad),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_dt_data, "pknca_error_interval_start_gte_end")

  # Non-UTC POSIXct start with a same-day Date end (08:00 in data tz) is
  # checked once against data tz rather than rechecked in UTC.
  t0 <- as.POSIXct("2024-03-01 07:30:00", tz = "Etc/GMT+5")
  d_dt <- data.frame(id = 1, time = t0 + c(0, 1, 2) * 3600, conc = c(1, 2, 1))
  o_dt_conc <- PKNCAconc(d_dt, conc ~ time | id)
  iv_tz <- data.frame(start = t0, end = as.Date("2024-03-01"), cmax = TRUE)
  o_dt_data <- PKNCAdata(o_dt_conc, intervals = iv_tz)
  expect_identical(assert_intervals(iv_tz, o_dt_data), iv_tz)
  expect_identical(nrow(set_intervals(o_dt_data, iv_tz)$intervals), 1L)
})

test_that("set_intervals preserves manual or edited units tables when new parameters are requested", {
  local_interval_cols()
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 2, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc_u <- PKNCAconc(d_conc, conc ~ time | subject, concu = "ng/mL", timeu = "hr")
  o_dose_u <- PKNCAdose(d_dose, dose ~ time | subject, doseu = "mg")
  o_data_u <- PKNCAdata(
    o_conc_u, o_dose_u,
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  )

  # Register a parameter after o_data_u was built so its unit is absent from
  # o_data_u$units
  add.interval.col(
    "pknca_test_unit_param",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test unit",
    desc = "Test unit"
  )
  iv_new <- data.frame(
    start = 0, end = 2, cmax = TRUE, pknca_test_unit_param = TRUE
  )

  # An unedited auto-built units table gains the newly registered parameter
  res_built <- set_intervals(o_data_u, iv_new)
  expect_true("pknca_test_unit_param" %in% res_built$units$PPTESTCD)

  # A manual units table on data without base units (rebuilt is NULL) is kept
  o_data_manual <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE),
    units = data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL")
  )
  expect_identical(
    set_intervals(o_data_manual, iv_new)$units,
    o_data_manual$units
  )

  # A units table with different columns than pknca_units_table() is kept
  o_data_extra_col <- o_data_u
  o_data_extra_col$units$custom_col <- 1
  expect_identical(
    set_intervals(o_data_extra_col, iv_new)$units,
    o_data_extra_col$units
  )

  # An edited auto-built units table (modified unit value) is kept
  o_data_edited <- o_data_u
  o_data_edited$units$PPORRESU[o_data_edited$units$PPTESTCD == "cmax"] <- "ug/mL"
  expect_identical(
    set_intervals(o_data_edited, iv_new)$units,
    o_data_edited$units
  )

  # An auto-built units table with an added row (different row count) is kept
  o_data_extra_row <- o_data_u
  o_data_extra_row$units <- rbind(
    o_data_extra_row$units,
    o_data_extra_row$units[1, , drop = FALSE]
  )
  expect_identical(
    set_intervals(o_data_extra_row, iv_new)$units,
    o_data_extra_row$units
  )
  expect_false(
    PKNCA:::units_tables_equal(
      o_data_u$units,
      o_data_u$units[-1, , drop = FALSE]
    )
  )
})
