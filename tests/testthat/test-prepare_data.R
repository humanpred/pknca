# prepare_* ####

test_that("prepare_*", {
  tmp_conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp_dose <- generate.dose(tmp_conc)
  o_conc <- PKNCAconc(tmp_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(tmp_dose, formula=dose~time|treatment+ID)

  expect_equal(
    prepare_PKNCAconc(o_conc),
    tidyr::nest(
      tmp_conc[, c("treatment", "ID", "conc", "time")],
      data_conc=!c("treatment", "ID")
    )
  )
  expect_equal(
    prepare_PKNCAdose(o_dose, sparse=FALSE, subject_col=""),
    tidyr::nest(
      dplyr::mutate(
        tmp_dose,
        duration=0,
        route="extravascular"
      ),
      data_dose=!c("treatment", "ID")
    )
  )
  # No groups
  expect_equal(
    prepare_PKNCAintervals(.dat=PKNCA.options("single.dose.aucs")),
    tibble::tibble(
      data_intervals=list(tibble::as_tibble(PKNCA.options("single.dose.aucs")))
    )
  )
  # With groups
  tmp_intervals <- PKNCA.options("single.dose.aucs")
  tmp_intervals$g <- "A"
  expect_equal(
    prepare_PKNCAintervals(.dat=tmp_intervals, vars="g"),
    tibble::tibble(
      g="A",
      data_intervals=list(tibble::as_tibble(PKNCA.options("single.dose.aucs")))
    )
  )
})

# full_join for PKNCAconc, PKNCAdose, and PKNCAdata ####

test_that("full_join for PKNCAconc, PKNCAdose, and PKNCAdata", {
  tmp_conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp_dose <- generate.dose(tmp_conc)
  o_conc <- PKNCAconc(tmp_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(tmp_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose)

  expect_equal(
    full_join_PKNCAconc_PKNCAdose(o_conc, o_dose),
    dplyr::full_join(
      prepare_PKNCAconc(o_conc),
      prepare_PKNCAdose(o_dose, sparse=FALSE, subject_col=""),
      by=c("treatment", "ID")
    )
  )
  expect_equal(
    full_join_PKNCAdata(o_data),
    tidyr::crossing(
      dplyr::full_join(
        prepare_PKNCAconc(o_conc),
        prepare_PKNCAdose(o_dose, sparse=FALSE, subject_col=""),
        by=c("treatment", "ID")
      ),
      # PKNCAdata() now generates this interval rather than the one from the
      # single.dose.aucs option
      data_intervals=list(tibble::as_tibble(pknca_interval_table(0, Inf, dosing="single")))
    )
  )
  # When intervals have no groups
  o_data_manual_interval <-
    PKNCAdata(
      o_conc,
      o_dose,
      intervals=PKNCA.options("single.dose.aucs")[1,]
    )
  expect_equal(
    full_join_PKNCAdata(o_data_manual_interval),
    tidyr::crossing(
      dplyr::full_join(
        prepare_PKNCAconc(o_conc),
        prepare_PKNCAdose(o_dose, sparse=FALSE, subject_col=""),
        by=c("treatment", "ID")
      ),
      data_intervals=list(tibble::as_tibble(PKNCA.options("single.dose.aucs")[1,]))
    )
  )
  # When dosing is not provided
  o_data_no_dose <- PKNCAdata(o_conc, intervals=PKNCA.options("single.dose.aucs")[1,])
  suppressMessages(
    expect_equal(
      full_join_PKNCAdata(o_data_no_dose),
      tidyr::crossing(
        prepare_PKNCAconc(o_conc),
        tibble::tibble(data_dose=list(NA)),
        data_intervals=list(tibble::as_tibble(PKNCA.options("single.dose.aucs")[1,]))
      )
    )
  )
})

test_that("check_reserved_column_names", {
  expect_null(
    check_reserved_column_names(data.frame())
  )
  expect_error(
    check_reserved_column_names(data.frame(data_dose=1)),
    regexp="The column 'data_dose' is reserved for internal use in PKNCA.  Change the name and retry.",
    fixed=TRUE
  )
  expect_error(
    check_reserved_column_names(data.frame(data_dose=1, data_conc=1, data_intervals=1)),
    regexp="The columns 'data_conc', 'data_dose', 'data_intervals' are reserved for internal use in PKNCA.  Change the names and retry.",
    fixed=TRUE
  )
})

# standardize_column_names ####

test_that("standardize_column_names", {
  # One column works
  expect_equal(
    standardize_column_names(data.frame(a=1), cols=list(b="a")),
    data.frame(b=1)
  )
  # Two columns work
  expect_equal(
    standardize_column_names(data.frame(a=1, b=2), cols=list(c="a", d="b")),
    data.frame(c=1, d=2)
  )
  # group_cols overlap with cols values fails
  expect_error(
    standardize_column_names(data.frame(a=1, b=2), cols=list(c="a", d="b"), group_cols="b"),
    regexp="group_cols must not overlap with other column names. Change the name of the following groups: b"
  )
  # group_cols overlap with cols names fails
  expect_error(
    standardize_column_names(data.frame(a=1, b=2), cols=list(c="a", d="b"), group_cols="c"),
    regexp="group_cols must not overlap with standardized column names. Change the name of the following groups: c"
  )
  # group_cols works
  expect_equal(
    standardize_column_names(data.frame(a=1, b=2), cols=list(d="b"), group_cols="a"),
    data.frame(group1=1, d=2)
  )
  # Missing values are inserted correctly
  expect_equal(
    standardize_column_names(
      data.frame(a=1, b=2),
      cols=list(d="b"),
      group_cols="a",
      insert_if_missing=list(dose=1)
    ),
    data.frame(group1=1, d=2, dose=1)
  )
  # Missing values are not inserted when something is already in the data for
  # that column
  expect_equal(
    standardize_column_names(
      data.frame(a=1, b=2, c=3),
      cols=list(d="b", dose="c"),
      group_cols="a",
      insert_if_missing=list(dose=2)
    ),
    data.frame(group1=1, d=2, dose=3)
  )
})

# restore_group_col_names ####

test_that("restore_group_col_names", {
  d <- data.frame(a=1, group1=2)
  # zero group cols
  expect_equal(
    restore_group_col_names(d),
    d
  )
  # One group col
  expect_equal(
    restore_group_col_names(d, group_cols="b"),
    data.frame(a=1, b=2)
  )
  # More than one group col
  expect_equal(
    restore_group_col_names(data.frame(a=1, group1=2, group2=3), c("b", "c")),
    data.frame(a=1, b=2, c=3)
  )
  expect_error(
    restore_group_col_names(d, group_cols=c("b", "c")),
    regexp="missing intermediate group_cols names"
  )
  expect_error(
    restore_group_col_names(data.frame(a=1, group2=3, group1=2), c("b", "c")),
    regexp="Intermediate group_cols are out of order"
  )
})

test_that("requesting a parameter that needs volume without one is an error (#194)", {
  d_conc <- data.frame(conc = c(2, 1, 0.5, 0.25, 0.125), time = 0:4, subject = 1)
  d_dose <- data.frame(dose = 100, time = 0, subject = 1)
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  o_dose <- PKNCAdose(d_dose, dose~time|subject)
  expect_error(
    pk.nca(PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = Inf, ae = TRUE))),
    regexp = "No sample volume was given.*`volume` argument.*cannot be calculated: ae",
    class = "pknca_error_missing_conc_input"
  )
  # Parameters downstream of ae are named, and those needing no volume are not
  expect_error(
    pk.nca(PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = Inf, ae = TRUE, fe = TRUE, cmax = TRUE)
    )),
    regexp = "cannot be calculated: ae, fe$",
    class = "pknca_error_missing_conc_input"
  )
  # With a volume the calculation proceeds
  o_conc_vol <- PKNCAconc(cbind(d_conc, vol = 10), conc~time|subject, volume = "vol")
  res <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc_vol, o_dose, intervals = data.frame(start = 0, end = Inf, ae = TRUE)
    )))
  expect_equal(as.data.frame(res)$PPORRES, sum(d_conc$conc * 10))
})

test_that("requesting a parameter that needs a collection duration without one is an error (#166)", {
  d_conc <- data.frame(conc = c(2, 1, 0.5, 0.25, 0.125), time = 0:4, subject = 1, vol = 10)
  d_dose <- data.frame(dose = 100, time = 0, subject = 1)
  o_dose <- PKNCAdose(d_dose, dose~time|subject)
  o_conc_vol <- PKNCAconc(d_conc, conc~time|subject, volume = "vol")
  expect_error(
    pk.nca(PKNCAdata(
      o_conc_vol, o_dose, intervals = data.frame(start = 0, end = Inf, ermax = TRUE)
    )),
    regexp = "No sample duration was given.*`duration` argument.*cannot be calculated: ermax",
    class = "pknca_error_missing_conc_input"
  )
  # Both are reported together when both are absent
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  expect_error(
    pk.nca(PKNCAdata(
      o_conc, o_dose, intervals = data.frame(start = 0, end = Inf, ermax = TRUE)
    )),
    regexp = "No sample volume or duration was given .see the `volume` and `duration` arguments",
    class = "pknca_error_missing_conc_input"
  )
  # With both, the calculation proceeds
  o_conc_both <-
    PKNCAconc(cbind(d_conc, dur = 1), conc~time|subject, volume = "vol", duration = "dur")
  res <-
    suppressMessages(pk.nca(PKNCAdata(
      o_conc_both, o_dose, intervals = data.frame(start = 0, end = Inf, ermax = TRUE)
    )))
  expect_equal(as.data.frame(res)$PPORRES, max(d_conc$conc * 10 / 1))
})

test_that("full_join_PKNCAdata(check_inputs = FALSE) skips absent input checks", {
  d_conc <- data.frame(conc = c(2, 1, 0.5), time = 0:2, subject = 1)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, ae = TRUE, cl.last = TRUE)
  )
  expect_error(
    full_join_PKNCAdata(o_data),
    class = "pknca_error_missing_conc_input"
  )
  expect_no_message(
    expect_no_error(
      joined <- full_join_PKNCAdata(o_data, check_inputs = FALSE)
    )
  )
  expect_equal(nrow(joined), 1L)
  expect_error(
    full_join_PKNCAdata(o_data, check_inputs = NA),
    regexp = "check_inputs"
  )
})

test_that("the sparse mean profile carries the median LLOQ of each time", {
  d <-
    data.frame(
      time = rep(c(1, 2, 4), each = 3),
      conc = c(5, 6, 4, 3, NA, 2, 0, 0, 0.7),
      subject = 1:9,
      lloq = c(0.5, 0.5, 0.5, 0.4, 0.6, 0.5, 0.5, 0.5, 0.6)
    )
  profile <- sparse_mean_profile(d)
  expect_equal(profile$time, c(1, 2, 4))
  # The BLQ rule sets the mean at 4 hours to zero (two of three samples BLQ)
  expect_equal(profile$conc, c(5, 2.5, 0))
  # The NA concentration at 2 hours does not count toward its LLOQ
  expect_equal(profile$lloq, c(0.5, 0.45, 0.5))
  # Without an LLOQ, the profile has none
  expect_false("lloq" %in% names(sparse_mean_profile(d[, c("time", "conc", "subject")])))
})

test_that("the sparse mean profile ignores missing LLOQs", {
  d <-
    data.frame(
      time = rep(c(1, 2, 4), each = 3),
      conc = c(5, 6, 4, 3, 2.5, 2, 0, 0, 0.7),
      subject = 1:9,
      lloq = c(0.5, NA, 0.7, NA, NA, NA, 0.5, 0.5, 0.6)
    )
  profile <- sparse_mean_profile(d)
  # The median of the LLOQs that are given, and NA for a time with none
  expect_equal(profile$lloq, c(0.6, NA, 0.5))
  # When no sample has an LLOQ, the profile has none, as when none is given
  d$lloq <- NA_real_
  expect_false("lloq" %in% names(sparse_mean_profile(d)))
})

test_that("prepare_PKNCAconc carries frac_unbound only when it is used", {
  d <- data.frame(
    subject = rep(1:2, each = 3), time = rep(0:2, 2),
    conc = 1:6, fu = c(0.5, 0.5, NA, 0.25, 0.25, 0.25)
  )
  # With frac_unbound, the column is available to the calculation data
  o_fu <- PKNCAconc(d, conc~time|subject, frac_unbound = "fu")
  prep_fu <- prepare_PKNCAconc(o_fu)
  expect_true(all(vapply(prep_fu$data_conc, function(x) "frac_unbound" %in% names(x), TRUE)))
  expect_equal(prep_fu$data_conc[[1]]$frac_unbound, c(0.5, 0.5, NA))
  # Without frac_unbound, the column is not added
  o_plain <- PKNCAconc(d, conc~time|subject)
  prep_plain <- prepare_PKNCAconc(o_plain)
  expect_false(any(vapply(prep_plain$data_conc, function(x) "frac_unbound" %in% names(x), TRUE)))
})

test_that("conc, dose, and interval groups join when ordered factor levels differ", {
  d_conc <-
    data.frame(
      subject = ordered(rep(c("a", "b"), each = 4), levels = c("b", "a")),
      time = rep(c(0, 1, 2, 4), 2),
      conc = c(0, 4, 2, 1, 0, 3, 2, 1)
    )
  d_dose <- data.frame(subject = ordered(c("a", "b"), levels = c("c", "b", "a")), time = 0, dose = 10)
  d_interval <-
    data.frame(
      subject = ordered(c("a", "b"), levels = c("a", "b", "d")),
      start = 0, end = 4, cmax = TRUE
    )
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  o_dose <- PKNCAdose(d_dose, dose~time|subject)
  # The conc levels are a subset of the dose levels, so the dose levels are used
  conc_dose <- full_join_PKNCAconc_PKNCAdose(o_conc, o_dose)
  expect_identical(conc_dose$subject, ordered(c("a", "b"), levels = c("c", "b", "a")))
  o_data <- PKNCAdata(o_conc, o_dose, intervals = d_interval)
  expect_identical(
    full_join_PKNCAdata(o_data)$subject,
    ordered(c("a", "b"), levels = c("c", "b", "a", "d"))
  )
  o_nca <- pk.nca(o_data)
  df_nca <- as.data.frame(o_nca)
  expect_identical(df_nca$subject, ordered(c("a", "b"), levels = c("c", "b", "a", "d")))
  expect_equal(df_nca$PPORRES, c(4, 3))
  # Joins of the results with the intervals
  expect_equal(as.data.frame(o_nca, filter_requested = TRUE)$PPORRES, c(4, 3))
  expect_equal(
    as.data.frame(
      normalize(
        o_nca,
        norm_table = data.frame(subject = ordered(c("a", "b"), levels = c("a", "b")), normalization = 2, unit = "kg"),
        parameters = "cmax", suffix = ".n"
      )
    )$PPORRES,
    c(4, 3, 2, 1.5)
  )
})

test_that("full_join_PKNCAconc_PKNCAdose() keys sparse bootstrap joins on original subject and replicates", {
  d_sparse <-
    data.frame(
      id = 1:6,
      time = rep(c(0, 1, 2), each = 2),
      conc = c(0, 0, 4, 6, 2, 3)
    )
  d_dose <- data.frame(id = 1:6, dose = 100, time = 0)
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular")
  o_boot <- sparse_bootstrap(o_conc, n_boot = 3, seed = 1)

  joined <- full_join_PKNCAconc_PKNCAdose(o_boot, o_dose)
  expect_equal(nrow(joined), 4L)
  expect_setequal(joined$bootstrap, c("original", "bootstrap1", "bootstrap2", "bootstrap3"))
  expect_equal(
    vapply(joined$data_dose, FUN = "[[", FUN.VALUE = numeric(1), "dose"),
    rep(100, 4L)
  )

  # Analytes on the conc side share the group-level dose via a many-to-one join
  d_ana <-
    rbind(
      data.frame(d_sparse, trt = "A", analyte = "parent"),
      data.frame(d_sparse, trt = "A", analyte = "metab")
    )
  d_dose_trt <- data.frame(id = 1:6, trt = "A", dose = 100, time = 0)
  o_boot_ana <-
    sparse_bootstrap(
      PKNCAconc(d_ana, conc ~ time | trt + id / analyte, sparse = TRUE),
      n_boot = 2, seed = 1
    )
  joined_ana <-
    full_join_PKNCAconc_PKNCAdose(
      o_boot_ana,
      PKNCAdose(d_dose_trt, dose ~ time | trt + id)
    )
  expect_equal(nrow(joined_ana), 6L)

  # Dose with no grouping columns applies to every replicate
  joined_ungrp <-
    full_join_PKNCAconc_PKNCAdose(
      o_boot,
      PKNCAdose(data.frame(dose = 50, time = 0), dose ~ time)
    )
  expect_equal(nrow(joined_ungrp), 4L)
  expect_equal(
    vapply(joined_ungrp$data_dose, FUN = "[[", FUN.VALUE = numeric(1), "dose"),
    rep(50, 4L)
  )

  # Different doses across subjects in the same sparse group abort
  d_dose_diff <- d_dose
  d_dose_diff$dose[1] <- 200
  expect_error(
    full_join_PKNCAconc_PKNCAdose(o_boot, PKNCAdose(d_dose_diff, dose ~ time | id)),
    class = "pknca_error_sparse_dose_mismatch"
  )

  # Unmatched dose key column fails loudly instead of cross-multiplying rows
  d_dose_other <- data.frame(other_id = 1:6, dose = 100, time = 0)
  expect_error(
    full_join_PKNCAconc_PKNCAdose(o_boot, PKNCAdose(d_dose_other, dose ~ time | other_id)),
    class = "dplyr_error_join_relationship_many_to_one"
  )

  # All dose rows excluded: preserves replicate rows with NULL dose data
  d_dose_excl <- data.frame(id = 1:6, dose = 100, time = 0, excl = "dropped")
  joined_excl <-
    full_join_PKNCAconc_PKNCAdose(
      o_boot,
      PKNCAdose(d_dose_excl, dose ~ time | id, exclude = "excl")
    )
  expect_equal(nrow(joined_excl), 4L)
  expect_true(all(vapply(joined_excl$data_dose, FUN = is.null, FUN.VALUE = logical(1))))

  # Dose group with no concentrations is dropped by the bootstrap left join
  d_conc_trt <- data.frame(d_sparse, trt = "active")
  d_dose_extra_trt <-
    rbind(
      data.frame(id = 1:6, trt = "active", dose = 100, time = 0),
      data.frame(id = 7:12, trt = "placebo", dose = 0, time = 0)
    )
  o_boot_trt <-
    sparse_bootstrap(
      PKNCAconc(d_conc_trt, conc ~ time | trt + id, sparse = TRUE),
      n_boot = 2, seed = 1
    )
  joined_extra_trt <-
    full_join_PKNCAconc_PKNCAdose(
      o_boot_trt,
      PKNCAdose(d_dose_extra_trt, dose ~ time | trt + id)
    )
  expect_equal(nrow(joined_extra_trt), 3L)
  expect_equal(unique(joined_extra_trt$trt), "active")
  expect_setequal(joined_extra_trt$bootstrap, c("original", "bootstrap1", "bootstrap2"))
  expect_equal(
    vapply(joined_extra_trt$data_dose, FUN = "[[", FUN.VALUE = numeric(1), "dose"),
    rep(100, 3L)
  )
})

test_that("assert_dose_join_keys() catches unmatched dose keys and allows valid joins", {
  d_sparse <-
    data.frame(
      id = 1:6,
      trt = rep("A", 6),
      time = rep(c(0, 1, 2), each = 2),
      conc = c(0, 0, 4, 6, 2, 3)
    )
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_conc, n_boot = 2, seed = 1)

  # NA dose and ungrouped dose pass
  expect_null(assert_dose_join_keys(o_boot, NA))
  expect_null(
    assert_dose_join_keys(
      o_boot,
      PKNCAdose(data.frame(dose = 100, time = 0), dose ~ time)
    )
  )

  # Single-value unmatched dose key does not multiply rows and passes
  expect_null(
    assert_dose_join_keys(
      o_boot,
      PKNCAdose(data.frame(other_id = 1L, dose = 100, time = 0), dose ~ time | other_id)
    )
  )

  # Multi-value unmatched dose key aborts and names the column
  o_dose_other <-
    PKNCAdose(
      data.frame(other_id = 1:6, dose = 100, time = 0),
      dose ~ time | other_id
    )
  expect_error(
    assert_dose_join_keys(o_boot, o_dose_other),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "other_id"
  )

  # Shared group column plus multi-value unmatched key aborts and names the key
  o_boot_trt <-
    sparse_bootstrap(
      PKNCAconc(d_sparse, conc ~ time | trt + id, sparse = TRUE),
      n_boot = 2, seed = 1
    )
  o_dose_trt_other <-
    PKNCAdose(
      data.frame(trt = "A", other_id = 1:6, dose = 100, time = 0),
      dose ~ time | trt + other_id
    )
  expect_error(
    assert_dose_join_keys(o_boot_trt, o_dose_trt_other),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "other_id"
  )

  # Dense 1-to-1 extra dose column per shared subject key is allowed
  d_dense_conc <-
    data.frame(id = rep(1:2, each = 3), time = rep(0:2, 2), conc = c(0, 4, 2, 0, 6, 3))
  d_dense_dose <-
    data.frame(id = 1:2, arm = c("A", "B"), time = 0, dose = c(100, 200))
  expect_null(
    assert_dose_join_keys(
      PKNCAconc(d_dense_conc, conc ~ time | id),
      PKNCAdose(d_dense_dose, dose ~ time | arm + id)
    )
  )
})

test_that("PKNCAdata() refuses dose groups that split a dense concentration group", {
  d_conc <- data.frame(
    id = rep(1:2, each = 4),
    time = rep(c(0, 1, 2, 4), 2),
    conc = c(0, 4, 3, 1, 0, 5, 4, 2)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  d_int <- data.frame(start = 0, end = 4, auclast = TRUE)
  # One formulation per subject joins without error
  d_dose_one <- data.frame(id = 1:2, form = c("T", "R"), time = 0, dose = 10)
  o_data_one <- PKNCAdata(
    o_conc, PKNCAdose(d_dose_one, dose ~ time | id + form),
    intervals = d_int
  )
  expect_equal(nrow(as.data.frame(pk.nca(o_data_one))), 2L)
  # Two formulations per subject, which the concentrations do not record
  d_dose_two <- data.frame(
    id = rep(1:2, each = 2), form = rep(c("T", "R"), 2), time = 0, dose = 10
  )
  o_dose_two <- PKNCAdose(d_dose_two, dose ~ time | id + form)
  expect_error(
    PKNCAdata(o_conc, o_dose_two, intervals = d_int),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "(form)"
  )
  expect_error(
    PKNCAdata(
      o_conc, o_dose_two, intervals = d_int,
      units = pknca_units_table(concu = "ng/mL", timeu = "hr")
    ),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "(form)"
  )
  # Doses grouped only by a treatment the concentrations lack
  d_dose_trt <- data.frame(trt = c("A", "B"), time = 0, dose = 10)
  expect_error(
    PKNCAdata(
      o_conc, PKNCAdose(d_dose_trt, dose ~ time | trt), intervals = d_int
    ),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "(trt)"
  )
})

test_that("full_join_PKNCAconc_PKNCAdose and assert_dose_join_keys validate PKNCAconc class", {
  bad_inputs <- list(
    NULL,
    NA,
    character(0),
    data.frame(conc = 1, time = 0)
  )
  for (bad in bad_inputs) {
    expect_error(
      full_join_PKNCAconc_PKNCAdose(bad, NA),
      regexp = "Must be a PKNCAconc object",
      fixed = TRUE,
      class = "pknca_error_not_concdata"
    )
    expect_error(
      assert_dose_join_keys(bad, NA),
      regexp = "Must be a PKNCAconc object",
      fixed = TRUE,
      class = "pknca_error_not_concdata"
    )
  }
})

test_that("prepare_data helpers signal classed errors for invalid inputs", {
  o_conc <- PKNCAconc(data.frame(conc = c(0, 1), time = c(0, 1)), conc ~ time)
  bad_dose_inputs <- list(
    NULL,
    character(0),
    "bad",
    data.frame(dose = 1, time = 0)
  )
  for (bad in bad_dose_inputs) {
    expect_error(
      full_join_PKNCAconc_PKNCAdose(o_conc, bad),
      regexp = "Must be a PKNCAdose object",
      fixed = TRUE,
      class = "pknca_error_not_dosedata"
    )
    expect_error(
      assert_dose_join_keys(o_conc, bad),
      regexp = "Must be a PKNCAdose object",
      fixed = TRUE,
      class = "pknca_error_not_dosedata"
    )
  }

  expect_error(
    standardize_column_names(data.frame(a = 1), cols = "a"),
    class = "pknca_error_standardize_cols_invalid"
  )
  expect_error(
    standardize_column_names(data.frame(a = 1), cols = list("a")),
    class = "pknca_error_standardize_cols_invalid"
  )
  expect_error(
    standardize_column_names(data.frame(a = 1), cols = list(b = "missing")),
    class = "pknca_error_standardize_cols_invalid"
  )
  expect_error(
    standardize_column_names(
      data.frame(a = 1),
      cols = list(b = "a"),
      group_cols = 1L
    ),
    class = "pknca_error_standardize_group_cols_invalid"
  )
})
