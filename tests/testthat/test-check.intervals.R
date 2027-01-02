test_that("check.interval.specification", {

  # Get the current name order of the expected results
  nameorder <- names(check.interval.specification(data.frame(start=0, end=1, cmax=TRUE)))

  d1 <- data.frame(start=0, end=1)
  r1 <- data.frame(start=0, end=1)
  r1[,setdiff(nameorder, names(r1))] <- FALSE
  expect_warning(expect_warning(
    check.interval.specification(as.matrix(d1)),
    regexp="Interval specification must be a data.frame",
    info="Interval must be a data.frame or coercible into a data frame"),
    regexp="Nothing to be calculated in interval specification number\\(s\\): 1"
  )
  expect_warning(
    d1.check <- check.interval.specification(d1),
    regexp="Nothing to be calculated in interval specification number\\(s\\): 1",
    info="Warn if nothing is to be calculated in an interval specification"
  )
  expect_equal(
    d1.check, r1[,nameorder],
    info="Expand a minimal data frame for interval specification"
  )

  # Giving one parameter will fill in everything else as false
  d2 <- data.frame(start=0, end=1, auclast=TRUE)
  r2 <- data.frame(start=0, end=1, auclast=TRUE)
  r2[,setdiff(nameorder, names(r2))] <- FALSE
  expect_equal(
    check.interval.specification(d2),
    r2[,nameorder],
    info="Expand a data frame interval specification with only one request given"
  )

  # start and end must both be specified
  d3 <- data.frame(start=0)
  expect_error(
    check.interval.specification(d3),
    regexp="Column\\(s\\) 'end' missing from interval specification",
    info="Confirm end column is in interval specification"
  )
  d4 <- data.frame(end=1)
  expect_error(
    check.interval.specification(d4),
    regexp="Column\\(s\\) 'start' missing from interval specification",
    info="Confirm start column is in interval specification"
  )
  d5 <- data.frame(blah=5)
  expect_error(
    check.interval.specification(d5),
    regexp="Column\\(s\\) 'start', 'end' missing from interval specification",
    info="Confirm start and end columns are in interval specification"
  )

  # Ensure that there are data
  d6 <- data.frame()
  expect_error(
    check.interval.specification(d6),
    regexp="interval specification has no rows",
    info="It is an error to have an interval specification with no rows"
  )

  # Confirm specific column values required (both bare logical NA and NA_real_)
  for (na_val in list(NA, NA_real_)) {
    d7 <- data.frame(start = na_val, end = 1)
    expect_error(
      check.interval.specification(d7),
      class = "pknca_error_interval_na_start",
      regexp = "Interval specification may not have NA for the starting time",
      info = "Interval specification may not have NA for the starting time"
    )
    d8 <- data.frame(start = 0, end = na_val)
    expect_error(
      check.interval.specification(d8),
      class = "pknca_error_interval_na_end",
      regexp = "Interval specification may not have NA for the end time",
      info = "Interval specification may not have NA for the end time"
    )
  }
  d9 <- data.frame(start=1, end=1)
  err_d9 <- expect_error(
    check.interval.specification(d9),
    regexp="Interval `end` must be after `start`; rows: 1",
    class="pknca_error_interval_end_not_after_start",
    info="In interval specification, start must be < end (they are equal)."
  )
  expect_s3_class(err_d9, "pknca_error_interval_start_gte_end")
  d10 <- data.frame(start=1, end=0)
  err_d10 <- expect_error(
    check.interval.specification(d10),
    regexp="Interval `end` must be after `start`; rows: 1",
    class="pknca_error_interval_end_not_after_start",
    info="In interval specification, start must be < end (end is less)."
  )
  expect_s3_class(err_d10, "pknca_error_interval_start_gte_end")
  d11 <- data.frame(start=Inf, end=1)
  expect_error(
    check.interval.specification(d11),
    regexp="start may not be infinite",
    info="In interval specification, start may not be infinite (positive infinity)."
  )

  d12 <- data.frame(start=-Inf, end=1)
  expect_error(
    check.interval.specification(d12),
    regexp="start may not be infinite",
    info="In interval specification, start may not be infinite (negative infinity)."
  )

  # But it is OK to have an infinite end
  d13 <- data.frame(start=0, end=Inf)
  r13 <- data.frame(start=0, end=Inf)
  r13[,setdiff(nameorder, names(r13))] <- FALSE
  expect_warning(d13.check <- check.interval.specification(d13))
  expect_equal(
    d13.check, r13[,nameorder],
    info="In interval specification, end may be infinite (positive infinity)."
  )
  expect_error(
    check.interval.specification(data.frame(start=0, end=-Inf)),
    info="In interval specification, end may not be negative infinity (start is 0)."
  )
  expect_error(
    check.interval.specification(data.frame(start=-Inf, end=-Inf)),
    info="In interval specification, end may not be negative infinity (start is -Inf)."
  )

  # When the no-calculation interval specification is not the first,
  # ensure that is warned correctly
  d14 <- data.frame(start=0, end=24, auclast=c(rep(FALSE, 3), TRUE))
  expect_warning(
    check.interval.specification(d14),
    regexp="Nothing to be calculated in interval specification number\\(s\\): 1, 2, 3",
    info="Warn when nothing is to be calculated in all rows of the specification."
  )

  d14 <- data.frame(start=0, end=24, auclast=c(rep(TRUE, 3), FALSE))
  expect_warning(
    check.interval.specification(d14),
    regexp="Nothing to be calculated in interval specification number\\(s\\): 4",
    info="Warn when nothing is to be calculated in one but not all rows of the specification."
  )

  # Other information is passed through untouched after all the
  # calculation columns
  d15 <- data.frame(start=0, end=Inf, treatment="foo")
  r15 <- data.frame(start=0, end=Inf, treatment="foo")
  r15[,setdiff(nameorder, names(r15))] <- FALSE
  expect_warning(v15 <- check.interval.specification(d15))
  expect_equal(
    v15, r15[,c(nameorder, "treatment")],
    info="Extra information is maintained in the interval specification."
  )

  d16 <- data.frame(start=factor(0), end=1)
  expect_error(
    check.interval.specification(d16),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'start'",
    info = "Start must be numeric and not a factor."
  )

  d17 <- data.frame(start=0, end=factor(1))
  expect_error(
    check.interval.specification(d17),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'end'",
    info = "End must be numeric and not a factor."
  )
})

test_that("get.parameter.deps", {
  expect_error(
    get.parameter.deps("foo"),
    regexp="`x` must be the name of an NCA parameter listed by the function `get.interval.cols()`",
    info="The argument must be a parameter.",
    fixed=TRUE
  )
  expect_equal(
    setdiff(get.parameter.deps("kel.inf.obs"), names(parameter_renames())),
    "kel.inf.obs",
    info="Parameters that have nothing that depend on them return themselves only."
  )
  expect_equal(
    get.parameter.deps("ctrough"),
    c(
      "aucabove.trough.all", "ctrough", "ctrough.dn", "mr.aucabove.trough.all", "mr.ctrough", "ptr",
      "ratio.aucabove.trough.all", "ratio.ctrough"
    ),
    info="Parameters with formalsmap-related dependencies return themselves and the formalsmap-related dependencies."
  )
  expect_equal(
    get.parameter.deps("start"),
    character(0),
    info="Special columns that are not actually parameters have no dependencies (including themselves)."
  )
  expect_equal(
    setdiff(get.parameter.deps("cl.inf.obs"), names(parameter_renames())),
    c("cl.inf.obs", "vss.inf.obs", "vss.iv.inf.obs", "vz.inf.obs"),
    info="Parameters with dependencies return them."
  )
})

test_that("check.intervals requires a valid value", {
  expect_error(
    check.interval.specification(data.frame(start = 0, end = 1, cmax = "A")),
    class = "pknca_error_interval_col_not_logical",
    regexp = "'cmax'"
  )
  expect_error(
    check.interval.specification(data.frame(start = 0, end = 1, cmax = NA)),
    class = "pknca_error_interval_invalid_value",
    regexp = "Invalid value(s) in column cmax:NA",
    fixed = TRUE
  )
})

test_that("check.intervals works with tibble input (fix #141)", {
  d_dat <-
    data.frame(
      conc = c(
        0.5, 2, 5, 9.2, 12, 2, 1.85, 1.08, 0.5, 0.3, 2.4, 4.5, 10.2, 15, 2.6, 1.65, 1.1,
        0.5, 2, 5, 9.2, 12, 2, 1.85, 1.08, NA, 0.3, 2.4, 4.5, 10.2, 15, 2.6, 1.65, 1.1
      ),
      time = c(seq(264.2, 312.2, 3), seq(264, 312, 3)),
      ARM = rep(c(rep(1, 8), rep(2, 9)), 2),
      SUBJ = c(rep(1, 17), rep(2, 17)),
      Dose = c(rep(5, 17)), rep(5, 17)
    )

  intervals_manual_first <-
    d_dat %>%
    dplyr::group_by(SUBJ) %>%
    dplyr::summarize(
      start=time[dplyr::between(time, 264, 265)],
      end=time[dplyr::between(time, 288, 289)]
    )
  intervals_manual_second <-
    d_dat %>%
    dplyr::group_by(SUBJ) %>%
    dplyr::summarize(
      start=time[dplyr::between(time, 288, 289)],
      end=time[dplyr::between(time, 312, 313)]
    )
  intervals_manual <-
    dplyr::bind_rows(
      intervals_manual_first,
      intervals_manual_second
    ) %>%
    dplyr::mutate(
      auclast=TRUE,
      aucall=TRUE,
      tlast=TRUE
    )
  # There is some other issue here where intervals are having an issue being a tibble
  expect_equal(
    check.interval.specification(intervals_manual)$start,
    intervals_manual$start
  )
})

test_that("get.parameter.deps(recursive=TRUE) reaches the inputs a parameter is calculated from (#538)", {
  # cmax is calculated from the concentrations alone; tmax also needs the times
  expect_true("conc" %in% get.parameter.deps("cmax", recursive = TRUE))
  expect_false("time" %in% get.parameter.deps("cmax", recursive = TRUE))
  expect_true(all(c("conc", "time") %in% get.parameter.deps("tmax", recursive = TRUE)))
  # cl.inf.obs needs the dose amount; vz.inf.obs needs it only through cl.inf.obs
  expect_true("dose" %in% get.parameter.deps("cl.inf.obs", recursive = TRUE))
  expect_true("dose" %in% get.parameter.deps("vz.inf.obs", recursive = TRUE))
  # The default direction is unchanged: parameters calculated from cmax
  expect_true("cmax.dn" %in% get.parameter.deps("cmax"))
  expect_false("cmax.dn" %in% get.parameter.deps("cmax", recursive = TRUE))
  expect_error(
    get.parameter.deps("not a parameter", recursive = TRUE),
    class = "pknca_error_invalid_parameter"
  )
})

test_that("get.parameter.deps(recursive=TRUE) gives leaf inputs and never a parameter name", {
  # Inputs of the function: the data and its other arguments, here `check`
  expect_equal(get.parameter.deps("cmax", recursive = TRUE), c("check", "conc"))
  expect_equal(get.parameter.deps("auclast", recursive = TRUE), c("conc", "options", "time"))
  # Nothing is calculated for the interval bounds
  expect_equal(get.parameter.deps("start", recursive = TRUE), character(0))
  # cl.inf.obs goes through the half-life and the AUC to infinity, and neither
  # intermediate parameter is in the result
  cl_deps <- get.parameter.deps("cl.inf.obs", recursive = TRUE)
  expect_true(all(c("conc", "time", "dose", "options", "check", "manually.selected.points") %in% cl_deps))
  expect_false(any(c("half.life", "kel.inf.obs", "aucinf.obs", "auclast") %in% cl_deps))
  # Enumerate the registry so that a parameter added later is held to it
  all_params <- expect_registry_members(
    names(get.interval.cols()),
    required = c("auclast", "cmax", "cl.inf.obs")
  )
  for (param in all_params) {
    deps <- get.parameter.deps(param, recursive = TRUE)
    expect_equal(intersect(deps, names(get.interval.cols())), character(0), info = param)
    expect_equal(deps, sort(unique(deps)), info = param)
  }
})

test_that("dose amount, time, and duration are required separately (#538)", {
  expect_equal(
    unlist(set_requires_inputs("c0")[["c0"]][c("requires_dose_amt", "requires_dose_time", "requires_dose_dur")]),
    c(requires_dose_amt = FALSE, requires_dose_time = TRUE, requires_dose_dur = FALSE)
  )
  expect_equal(
    unlist(set_requires_inputs("ceoi")[["ceoi"]][c("requires_dose_amt", "requires_dose_time", "requires_dose_dur")]),
    c(requires_dose_amt = FALSE, requires_dose_time = TRUE, requires_dose_dur = TRUE)
  )
  expect_true(set_requires_inputs("cl.inf.obs")[["cl.inf.obs"]]$requires_dose_amt)
  # pk.calc.half.life() uses the dose timing when present but does not need
  # it, so neither it nor anything downstream of it is reported
  for (param in c("half.life", "lambda.z", "aucinf.obs", "mrt.inf.obs", "span.ratio")) {
    expect_false(any(unlist(set_requires_inputs(param)[[param]][
      c("requires_dose_amt", "requires_dose_time", "requires_dose_dur")
    ])), info = param)
  }
})

test_that("every derived dose requirement matches what pk.nca() can calculate (#538)", {
  # Enumerating guard: a parameter whose flags are wrong, or a newly added
  # parameter, is caught here rather than producing a wrong message.
  d_conc <- data.frame(conc = c(2, 1, 0.5, 0.25, 0.125), time = 0:4, subject = 1)
  d_dose <- data.frame(dose = 100, time = 0, subject = 1)
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  o_dose <- PKNCAdose(d_dose, dose~time|subject)
  check_params <-
    c("cmax", "tmax", "auclast", "aucinf.obs", "half.life", "mrt.last", "cav.last",
      "cl.last", "cl.inf.obs", "vz.inf.obs", "vss.inf.obs", "cmax.dn", "auclast.dn", "totdose")
  ivl <- data.frame(start = 0, end = Inf)
  for (param in check_params) ivl[[param]] <- TRUE
  res_with <-
    suppressWarnings(suppressMessages(
      as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl)))
    ))
  res_without <-
    suppressWarnings(suppressMessages(
      as.data.frame(pk.nca(PKNCAdata(o_conc, intervals = ivl)))
    ))
  all_na <- function(d, param) {
    v <- d$PPORRES[d$PPTESTCD %in% param]
    length(v) == 0 || all(is.na(v))
  }
  for (param in check_params) {
    spec <- set_requires_inputs(param)[[param]]
    derived <- any(unlist(spec[c("requires_dose_amt", "requires_dose_time", "requires_dose_dur")]))
    observed <- !all_na(res_with, param) && all_na(res_without, param)
    expect_equal(derived, observed, info = param)
  }
})

test_that("the missing dose message names only what cannot be calculated (#538)", {
  d_conc <- data.frame(conc = c(2, 1, 0.5, 0.25, 0.125), time = 0:4, subject = 1)
  d_dose <- data.frame(dose = 100, time = 0, subject = 1)
  o_conc <- PKNCAconc(d_conc, conc~time|subject)
  mk <- function(params) {
    ivl <- data.frame(start = 0, end = Inf)
    for (param in params) ivl[[param]] <- TRUE
    ivl
  }
  # Nothing requested needs dosing, so nothing is reported
  expect_no_message(
    suppressWarnings(pk.nca(PKNCAdata(o_conc, intervals = mk(c("cmax", "auclast"))))),
    class = "pknca_message_missing_dose"
  )
  # Only the affected parameter is named
  expect_message(
    suppressWarnings(pk.nca(PKNCAdata(o_conc, intervals = mk(c("cmax", "cl.last"))))),
    regexp = "will not be calculated: cl.last",
    fixed = TRUE
  )
  # Dose timing without an amount covers c0 but not cl.last
  expect_message(
    suppressWarnings(pk.nca(PKNCAdata(
      o_conc, PKNCAdose(d_dose, ~time|subject), intervals = mk(c("c0", "cl.last"))
    ))),
    regexp = "will not be calculated: cl.last",
    fixed = TRUE
  )
  # A dose amount without timing covers cl.last but not c0
  expect_message(
    suppressWarnings(pk.nca(PKNCAdata(
      o_conc, PKNCAdose(d_dose, dose~.|subject), intervals = mk(c("c0", "cl.last"))
    ))),
    regexp = "will not be calculated: c0",
    fixed = TRUE
  )
})

test_that("volume is required only by the parameters that use it (#194)", {
  expect_true(set_requires_inputs("volpk")[["volpk"]]$requires_volume)
  expect_true(set_requires_inputs("ae")[["ae"]]$requires_volume)
  # clr.last and fe reach volume only through ae
  expect_true(set_requires_inputs("clr.last")[["clr.last"]]$requires_volume)
  expect_true(set_requires_inputs("fe")[["fe"]]$requires_volume)
  for (param in c("cmax", "tmax", "auclast", "half.life", "cl.inf.obs", "totdose")) {
    expect_false(set_requires_inputs(param)[[param]]$requires_volume, info = param)
  }
})

test_that("the collection duration is required only by the parameters that use it (#166)", {
  for (param in c("ertlst", "ermax", "ertmax")) {
    expect_true(set_requires_inputs(param)[[param]]$requires_conc_dur, info = param)
  }
  # ae and volpk use the volume without needing the collection duration
  for (param in c("ae", "volpk", "cmax", "tmax", "auclast", "half.life", "cl.inf.obs")) {
    expect_false(set_requires_inputs(param)[[param]]$requires_conc_dur, info = param)
  }
})

test_that("every parameter's cached concentration requirements match a fresh walk (#194, #166)", {
  # Enumerating guard on the caching in set_requires_inputs(): a newly added
  # parameter, or a flag left stale by re-registration, is caught here rather
  # than by a wrong error when the calculation is requested.  The dose inputs
  # are left out because pknca_optional_dose_args makes them deliberately
  # differ from a plain dependency walk.
  all_params <- expect_registry_members(
    names(get.interval.cols()),
    required = c("auclast", "ae", "ermax")
  )
  for (param in all_params) {
    deps <- get.parameter.deps(param, recursive = TRUE)
    for (current_input in c("volume", "conc_dur")) {
      expect_equal(
        set_requires_inputs(param)[[param]][[paste0("requires_", current_input)]],
        any(pknca_requires_inputs[[current_input]] %in% deps),
        info = paste(param, current_input)
      )
    }
  }
})

test_that("absent_dose_inputs and absent_conc_inputs report what was not given (#194)", {
  d_conc <- data.frame(conc = c(2, 1, 0.5, 0.25, 0.125), time = 0:4, subject = 1)
  d_dose <- data.frame(dose = 100, time = 0, subject = 1)
  expect_equal(absent_dose_inputs(PKNCAdose(d_dose, dose~time|subject)), character(0))
  expect_equal(absent_dose_inputs(suppressMessages(PKNCAdose(d_dose, ~time|subject))), "dose_amt")
  expect_equal(absent_dose_inputs(suppressMessages(PKNCAdose(d_dose, dose~.|subject))), "dose_time")
  expect_equal(absent_dose_inputs(NA), c("dose_amt", "dose_time", "dose_dur"))
  expect_equal(absent_conc_inputs(PKNCAconc(d_conc, conc~time|subject)), c("volume", "conc_dur"))
  expect_equal(
    absent_conc_inputs(PKNCAconc(cbind(d_conc, vol = 10), conc~time|subject, volume = "vol")),
    "conc_dur"
  )
  expect_equal(
    absent_conc_inputs(PKNCAconc(
      cbind(d_conc, vol = 10, dur = 1), conc~time|subject, volume = "vol", duration = "dur"
    )),
    character(0)
  )
  # A volume that is missing for only some measurements is left to the
  # per-interval missing-data exclusions
  expect_equal(
    absent_conc_inputs(PKNCAconc(
      cbind(d_conc, vol = c(10, NA, 10, NA, 10), dur = 1),
      conc~time|subject, volume = "vol", duration = "dur"
    )),
    character(0)
  )
})

test_that("uncalculable_without selects on the inputs it is given (#194)", {
  ivl <- data.frame(start = 0, end = Inf, ae = TRUE, cmax = TRUE, c0 = TRUE, cl.inf.obs = TRUE)
  expect_equal(uncalculable_without(ivl, "volume"), "ae")
  expect_equal(uncalculable_without(ivl, "conc_dur"), character(0))
  expect_equal(uncalculable_without(ivl, "dose_amt"), "cl.inf.obs")
  expect_equal(uncalculable_without(ivl, "dose_time"), "c0")
  expect_equal(uncalculable_without(ivl, c("volume", "dose_amt")), c("ae", "cl.inf.obs"))
  # Nothing absent, requested as FALSE, and nothing requested at all
  expect_equal(uncalculable_without(ivl, character(0)), character(0))
  expect_equal(
    uncalculable_without(data.frame(start = 0, end = Inf, ae = FALSE), "volume"),
    character(0)
  )
  expect_equal(uncalculable_without(data.frame(start = 0, end = Inf), "volume"), character(0))
  expect_error(uncalculable_without(ivl, "nope"), regexp = "Must be a subset of")
})

test_that("re-registering a parameter drops every cached requirement (#194)", {
  # A parameter registered later can change what an earlier one needs, so a
  # cached value left behind would be wrong with nothing else failing.
  local_interval_cols()
  expect_true(set_requires_inputs("ae")[["ae"]]$requires_volume)
  expect_false(is.null(.PKNCAEnv$interval.cols_derived$requires[["ae"]]))
  # Registering a new name and redefining an existing one both drop the cache
  add.interval.col(name = "zz", FUN = "mean", unit_type = "conc", pretty_name = "zz")
  expect_null(.PKNCAEnv$interval.cols_derived$requires[["ae"]])
  expect_true(set_requires_inputs("ae")[["ae"]]$requires_volume)
  add.interval.col(name = "zz", FUN = "mean", unit_type = "conc", pretty_name = "zz")
  expect_null(.PKNCAEnv$interval.cols_derived$requires[["ae"]])
  expect_true(set_requires_inputs("ae")[["ae"]]$requires_volume)
})

test_that("check.interval.specification accepts date-time start and end", {
  # Date-time bounds are checked against the data by assert_intervals() and
  # converted by pk.nca(); here they only need to be ordered.
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  checked <- check.interval.specification(data.frame(start = t0, end = t0 + 3600, cmax = TRUE))
  expect_equal(checked$start, t0)
  expect_equal(checked$end, t0 + 3600)
  expect_equal(
    check.interval.specification(data.frame(start = t0, end = Inf, cmax = TRUE))$end,
    Inf
  )
  expect_error(
    check.interval.specification(data.frame(start = t0 + 3600, end = t0, cmax = TRUE)),
    class = "pknca_error_interval_start_gte_end"
  )
  # A Date is 08:00, so the same date as a 07:00 start comes after it
  expect_error(
    check.interval.specification(
      data.frame(start = as.POSIXct("2024-03-01 09:00", tz = "UTC"), end = as.Date("2024-03-01"), cmax = TRUE)
    ),
    class = "pknca_error_interval_start_gte_end"
  )
  expect_equal(
    nrow(check.interval.specification(
      data.frame(start = as.POSIXct("2024-03-01 07:00", tz = "UTC"), end = as.Date("2024-03-01"), cmax = TRUE)
    )),
    1
  )
})

test_that("set_requires_inputs() caches outside the registry until the registry changes", {
  local_interval_cols()
  add.interval.col(
    name = "pknca_test_requires", FUN = "pk.calc.cmax", unit_type = "conc",
    pretty_name = "test", desc = "test"
  )
  before <- get.interval.cols()
  spec <- set_requires_inputs("pknca_test_requires")
  expect_identical(get.interval.cols(), before)
  expect_identical(
    spec,
    list(pknca_test_requires = c(
      before[["pknca_test_requires"]],
      list(
        requires_dose_amt = FALSE, requires_dose_time = FALSE,
        requires_dose_dur = FALSE, requires_volume = FALSE,
        requires_conc_dur = FALSE
      )
    ))
  )
  # Every parameter at once still leaves the registry alone
  set_requires_inputs(names(before))
  expect_identical(get.interval.cols(), before)
  # A redefinition that needs the dose time is seen
  add.interval.col(
    name = "pknca_test_requires", FUN = "pk.calc.c0", unit_type = "conc",
    pretty_name = "test", desc = "test"
  )
  expect_true(set_requires_inputs("pknca_test_requires")[[1]]$requires_dose_time)
})

test_that("get.parameter.deps() follows depends within an interval, not pknca_ref() links", {
  # clr.inf.obs reads aucinf.obs from the plasma interval through pknca_ref();
  # exclude() reaches it through the recorded secondary link instead.
  expect_false("clr.inf.obs" %in% get.parameter.deps("aucinf.obs"))
  expect_false("clr.inf.obs" %in% get.parameter.deps("half.life"))
  expect_true("cl.inf.obs" %in% get.parameter.deps("aucinf.obs"))
})

test_that("get.parameter.deps() follows a registration made after a search", {
  before <- get.parameter.deps("aucinf.pred")
  expect_false("pknca_test_deps_cl_" %in% before)
  local({
    local_interval_cols()
    add.interval.col(
      "pknca_test_deps_cl_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
      unit_type = "clearance", pretty_name = "Test", desc = "Test",
      formalsmap = list(auc = "aucinf.pred"), depends = "aucinf.pred"
    )
    add.interval.col(
      "pknca_test_deps_out_", FUN = NA, values = c(FALSE, TRUE),
      unit_type = "clearance", pretty_name = "Test", desc = "Test",
      depends = "pknca_test_deps_cl_"
    )
    expect_equal(
      setdiff(get.parameter.deps("aucinf.pred"), before),
      c("pknca_test_deps_cl_", "pknca_test_deps_out_")
    )
  })
  # Restoring the registry drops the registered parameters from the search
  expect_equal(get.parameter.deps("aucinf.pred"), before)
})

test_that("get.parameter.deps() tells apart calls that differ only in a number's last digits", {
  local_interval_cols()
  add.interval.col(
    "pknca_test_deps_a_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = 0.3)
  )
  add.interval.col(
    "pknca_test_deps_b_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = 0.1 + 0.2)
  )
  expect_equal(get.parameter.deps("pknca_test_deps_a_"), "pknca_test_deps_a_")
  expect_equal(get.parameter.deps("pknca_test_deps_b_"), "pknca_test_deps_b_")
})

test_that("get.parameter.deps() uses the union over routes while parameter_deps_for_route() is per-route", {
  local_interval_cols()
  base_aucivlast <- get.parameter.deps("aucivlast")
  base_auclast <- get.parameter.deps("auclast")
  base_c0 <- get.parameter.deps("c0")
  base_aucivlast_inputs <- get.parameter.deps("aucivlast", recursive = TRUE)
  base_auclast_inputs <- get.parameter.deps("auclast", recursive = TRUE)
  # Each route's own graph before the test parameter is added
  base_route <- list(
    aucivlast_iv_bolus =
      PKNCA:::parameter_deps_for_route("aucivlast", "iv_bolus"),
    c0_iv_bolus =
      PKNCA:::parameter_deps_for_route("c0", "iv_bolus"),
    aucivlast_iv_infusion =
      PKNCA:::parameter_deps_for_route("aucivlast", "iv_infusion"),
    c0_iv_infusion =
      PKNCA:::parameter_deps_for_route("c0", "iv_infusion"),
    aucivlast_extravascular =
      PKNCA:::parameter_deps_for_route("aucivlast", "extravascular"),
    auclast_iv_bolus =
      PKNCA:::parameter_deps_for_route("auclast", "iv_bolus"),
    auclast_iv_infusion =
      PKNCA:::parameter_deps_for_route("auclast", "iv_infusion"),
    auclast_extravascular =
      PKNCA:::parameter_deps_for_route("auclast", "extravascular")
  )

  local_by_route_param(
    "pknca_test_br_dep",
    plain = "auclast",
    iv_bolus = "aucivlast",
    pretty_name = "Test route dep",
    desc = "Test route dep"
  )
  # Union over routes (exported get.parameter.deps) includes the parameter for
  # both aucivlast and auclast, and recursive = TRUE takes the union of inputs
  expect_equal(
    get.parameter.deps("aucivlast"),
    sort(c(base_aucivlast, "pknca_test_br_dep"))
  )
  expect_equal(
    get.parameter.deps("auclast"),
    sort(c(base_auclast, "pknca_test_br_dep"))
  )
  expect_equal(
    get.parameter.deps("c0"),
    sort(c(base_c0, "pknca_test_br_dep"))
  )
  expect_equal(get.parameter.deps("pknca_test_br_dep"), "pknca_test_br_dep")
  expect_equal(
    get.parameter.deps("pknca_test_br_dep", recursive = TRUE),
    sort(union(base_aucivlast_inputs, base_auclast_inputs))
  )

  # Per-route graph includes it under aucivlast/c0 only for iv_bolus
  expect_equal(
    PKNCA:::parameter_deps_for_route("aucivlast", "iv_bolus"),
    sort(c(base_route[["aucivlast_iv_bolus"]], "pknca_test_br_dep"))
  )
  expect_equal(
    PKNCA:::parameter_deps_for_route("c0", "iv_bolus"),
    sort(c(base_route[["c0_iv_bolus"]], "pknca_test_br_dep"))
  )
  expect_equal(
    PKNCA:::parameter_deps_for_route("aucivlast", "iv_infusion"),
    base_route[["aucivlast_iv_infusion"]]
  )
  expect_equal(
    PKNCA:::parameter_deps_for_route("c0", "iv_infusion"),
    base_route[["c0_iv_infusion"]]
  )
  expect_equal(
    PKNCA:::parameter_deps_for_route("aucivlast", "extravascular"),
    base_route[["aucivlast_extravascular"]]
  )
  expect_equal(
    PKNCA:::parameter_deps_for_route("auclast", "iv_bolus"),
    sort(c(base_route[["auclast_iv_bolus"]], "pknca_test_br_dep"))
  )
  expect_equal(
    PKNCA:::parameter_deps_for_route("auclast", "iv_infusion"),
    sort(c(base_route[["auclast_iv_infusion"]], "pknca_test_br_dep"))
  )
  expect_equal(
    PKNCA:::parameter_deps_for_route("auclast", "extravascular"),
    sort(c(base_route[["auclast_extravascular"]], "pknca_test_br_dep"))
  )

  # Invalid parameter name errors cleanly
  expect_error(
    PKNCA:::parameter_deps_for_route("not_a_param", "iv_bolus"),
    class = "pknca_error_invalid_parameter"
  )
})

pknca_test_capture_state <- new.env(parent = emptyenv())

pknca_test_handle_warning <- function(w) {
  n <- length(pknca_test_capture_state$warning_classes) + 1L
  pknca_test_capture_state$warning_classes[[n]] <- class(w)
  pknca_test_capture_state$warning_messages <-
    c(pknca_test_capture_state$warning_messages, conditionMessage(w))
  invokeRestart("muffleWarning")
}

pknca_test_handle_error <- function(e) {
  pknca_test_capture_state$status <- "error"
  pknca_test_capture_state$error_class <- class(e)
  pknca_test_capture_state$error_message <- conditionMessage(e)
  NULL
}

pknca_test_capture_outcome <- function(expr) {
  pknca_test_capture_state$status <- "ok"
  pknca_test_capture_state$error_class <- NULL
  pknca_test_capture_state$error_message <- NULL
  pknca_test_capture_state$warning_classes <- list()
  pknca_test_capture_state$warning_messages <- character(0)
  tryCatch(
    withCallingHandlers(
      force(expr),
      warning = pknca_test_handle_warning
    ),
    error = pknca_test_handle_error
  )
  list(
    status = pknca_test_capture_state$status,
    error_class = pknca_test_capture_state$error_class,
    error_message = pknca_test_capture_state$error_message,
    warning_classes = pknca_test_capture_state$warning_classes,
    warning_messages = pknca_test_capture_state$warning_messages
  )
}

pknca_test_interval_validation_cases <- function(t0) {
  list(
    valid_minimal = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, cmax = TRUE)
    ),
    valid_with_group = list(
      kind = "numeric",
      intervals = data.frame(id = 1, start = 0, end = 24, auclast = TRUE)
    ),
    valid_nothing_calculated = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, cmax = FALSE)
    ),
    bad_column_name = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, bad_col = TRUE)
    ),
    renamed_column_name = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, f = TRUE)
    ),
    missing_start = list(
      kind = "numeric",
      intervals = data.frame(end = 24, cmax = TRUE)
    ),
    missing_end = list(
      kind = "numeric",
      intervals = data.frame(start = 0, cmax = TRUE)
    ),
    end_lt_start = list(
      kind = "numeric",
      intervals = data.frame(start = 10, end = 5, cmax = TRUE)
    ),
    end_eq_start = list(
      kind = "numeric",
      intervals = data.frame(start = 5, end = 5, cmax = TRUE)
    ),
    na_start = list(
      kind = "numeric",
      intervals = data.frame(start = NA_real_, end = 24, cmax = TRUE)
    ),
    neg_inf_end = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = -Inf, cmax = TRUE)
    ),
    non_logical_param = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, cmax = "A")
    ),
    numeric_and_char_logical_param = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, cmax = 1, auclast = "TRUE")
    ),
    char_start_end = list(
      kind = "numeric",
      intervals = data.frame(start = "0", end = "24", cmax = TRUE)
    ),
    ref_without_request = list(
      kind = "numeric",
      intervals = data.frame(
        start = c(0, 0),
        end = c(24, 24),
        interval_id = c("r1", "r2"),
        aucinf.obs = TRUE,
        f.inf.obs = c(FALSE, FALSE),
        f.inf.obs_ref = c(NA, "r1")
      )
    ),
    conflicting_interval_id = list(
      kind = "numeric",
      intervals = data.frame(
        interval_id = c("a", "a"),
        start = c(0, 1),
        end = c(24, 24),
        cmax = TRUE
      )
    ),
    aucint_infinite_end = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = Inf, aucint.last = TRUE)
    ),
    sparse_only_on_dense = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, auclast_se = TRUE)
    ),
    datetime_valid = list(
      kind = "datetime",
      intervals = data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
    ),
    datetime_on_numeric_data = list(
      kind = "numeric",
      intervals = data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
    ),
    datetime_end_lt_start = list(
      kind = "datetime",
      intervals = data.frame(start = t0 + 3600, end = t0, cmax = TRUE)
    ),
    zero_rows_valid_cols = list(
      kind = "numeric",
      intervals = data.frame(
        start = numeric(0),
        end = numeric(0),
        cmax = logical(0)
      )
    ),
    impute_not_character = list(
      kind = "numeric",
      intervals = data.frame(start = 0, end = 24, cmax = TRUE, impute = 1)
    ),
    multi_bad_col_and_missing_start = list(
      kind = "numeric",
      intervals = data.frame(bad_col = TRUE)
    ),
    multi_end_lt_start_and_bad_param = list(
      kind = "numeric",
      intervals = data.frame(start = 10, end = 5, cmax = "A")
    )
  )
}

test_that("interval validation matches recorded baseline across all entry points", {
  fixture_path <- testthat::test_path("fixtures", "interval-validation-baseline.R")
  baseline <- dget(fixture_path)
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")
  cases <- pknca_test_interval_validation_cases(t0)
  expect_identical(names(cases), names(baseline))

  d_num_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 8, 24),
    conc = c(0, 10, 8, 4, 2, 1)
  )
  d_num_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_num_conc <- PKNCAconc(d_num_conc, conc ~ time | id)
  o_num_dose <- PKNCAdose(d_num_dose, dose ~ time | id)
  o_num_data <- PKNCAdata(
    o_num_conc,
    o_num_dose,
    intervals = data.frame(start = 0, end = 24, cmax = TRUE)
  )

  d_dt_conc <- data.frame(
    id = 1,
    time = t0 + c(0, 1, 2, 4) * 3600,
    conc = c(0, 10, 8, 4)
  )
  d_dt_dose <- data.frame(id = 1, time = t0, dose = 100)
  o_dt_conc <- PKNCAconc(d_dt_conc, conc ~ time | id)
  o_dt_dose <- PKNCAdose(d_dt_dose, dose ~ time | id)
  o_dt_data <- PKNCAdata(
    o_dt_conc,
    o_dt_dose,
    intervals = data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
  )

  for (nm in names(cases)) {
    cs <- cases[[nm]]
    ivl <- cs$intervals
    o_conc <- if (identical(cs$kind, "datetime")) o_dt_conc else o_num_conc
    o_dose <- if (identical(cs$kind, "datetime")) o_dt_dose else o_num_dose
    o_data <- if (identical(cs$kind, "datetime")) o_dt_data else o_num_data

    got_check <- pknca_test_capture_outcome(check.interval.specification(ivl))
    got_assert <- pknca_test_capture_outcome(assert_intervals(ivl, o_data))
    got_data <- pknca_test_capture_outcome(PKNCAdata(o_conc, o_dose, intervals = ivl))

    expect_identical(got_check, baseline[[nm]]$check, info = paste(nm, "check"))
    expect_identical(got_assert, baseline[[nm]]$assert, info = paste(nm, "assert"))
    expect_identical(got_data, baseline[[nm]]$pkncadata, info = paste(nm, "PKNCAdata"))
  }
})

test_that("validate_intervals() handles degenerate inputs and flag combinations", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(0, 6, 4, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = 4, cmax = TRUE)
  )
  iv_single <- data.frame(start = 0, end = 4, cmax = TRUE)
  iv_empty <- data.frame(
    start = numeric(0),
    end = numeric(0),
    cmax = logical(0)
  )

  # Default mode with data = NULL expands and refuses empty tables
  expanded <- validate_intervals(iv_single)
  expect_identical(expanded, check.interval.specification(iv_single))
  expect_error(
    validate_intervals(iv_empty),
    class = "pknca_error_interval_no_rows"
  )

  # Default mode with data supplied preserves input and allows empty tables
  expect_identical(validate_intervals(iv_single, data = o_data), iv_single)
  expect_identical(validate_intervals(iv_empty, data = o_data), iv_empty)

  # Combined mode runs data-context checks and expands in one call
  combined <- validate_intervals(
    iv_single,
    data = o_data,
    allow_empty = FALSE,
    expand = TRUE
  )
  expect_identical(combined, check.interval.specification(iv_single))
  expect_error(
    validate_intervals(iv_empty, data = o_data, allow_empty = FALSE, expand = TRUE),
    class = "pknca_error_interval_no_rows"
  )
  expect_identical(
    validate_intervals(iv_empty, data = o_data, allow_empty = TRUE, expand = TRUE),
    iv_empty
  )

  # Non-expanding mode with data = NULL returns valid intervals unchanged and
  # still checks required columns, NA bounds, and start/end types
  expect_identical(validate_intervals(iv_single, expand = FALSE), iv_single)
  expect_identical(
    validate_intervals(iv_empty, allow_empty = TRUE, expand = FALSE),
    iv_empty
  )
  expect_error(
    validate_intervals(data.frame(end = 4, cmax = TRUE), expand = FALSE),
    class = "pknca_error_interval_missing_cols",
    regexp = "'start'"
  )
  expect_error(
    validate_intervals(data.frame(start = "0", end = 4, cmax = TRUE), expand = FALSE),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'start'"
  )
  expect_error(
    validate_intervals(data.frame(start = 0, end = "4", cmax = TRUE), expand = FALSE),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'end'"
  )
  expect_error(
    validate_intervals(data.frame(start = FALSE, end = 4, cmax = TRUE), expand = FALSE),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'start'"
  )
  expect_error(
    validate_intervals(
      data.frame(start = character(0), end = numeric(0)),
      allow_empty = TRUE,
      expand = FALSE
    ),
    class = "pknca_error_interval_start_end_not_numeric",
    regexp = "'start'"
  )
  for (na_val in list(NA, NA_real_)) {
    expect_error(
      validate_intervals(data.frame(start = na_val, end = 4, cmax = TRUE), expand = FALSE),
      class = "pknca_error_interval_na_start"
    )
    expect_error(
      validate_intervals(data.frame(start = 0, end = na_val, cmax = TRUE), expand = FALSE),
      class = "pknca_error_interval_na_end"
    )
  }

  # Coercion flag controls matrix handling
  mat <- as.matrix(data.frame(start = 0, end = 4))
  expect_warning(
    expect_warning(
      validate_intervals(mat, coerce = TRUE),
      class = "pknca_warning_interval_not_df"
    ),
    class = "pknca_warning_interval_nothing_calculated"
  )
  expect_error(
    validate_intervals(mat, coerce = FALSE),
    regexp = "Must be of type 'data.frame'"
  )

  # Invalid data class and invalid boolean flags error cleanly
  expect_error(
    validate_intervals(iv_single, data = o_conc),
    regexp = "Must inherit from class 'PKNCAdata'"
  )
  expect_error(
    validate_intervals(iv_single, coerce = NA),
    regexp = "May not be NA"
  )
  expect_error(
    validate_intervals(iv_single, allow_empty = "yes"),
    regexp = "Must be of type 'logical flag'"
  )
  expect_error(
    validate_intervals(iv_single, expand = 1),
    regexp = "Must be of type 'logical flag'"
  )
  expect_error(
    validate_intervals(iv_single, warn = NA),
    regexp = "May not be NA"
  )
  expect_error(
    validate_intervals(iv_single, warn = "no"),
    regexp = "Must be of type 'logical flag'"
  )

  # warn = FALSE suppresses interval warnings while preserving errors
  iv_inconsistent <- data.frame(start = 0, end = Inf, ctrough = TRUE)
  expect_no_warning(
    validate_intervals(iv_inconsistent, data = o_data, warn = FALSE)
  )
  expect_no_warning(
    validate_intervals(mat, coerce = TRUE, warn = FALSE)
  )
  expect_error(
    validate_intervals(
      data.frame(start = 0, end = Inf, aucint.last = TRUE),
      data = o_data,
      warn = FALSE
    ),
    class = "pknca_error_aucint_infinite_end"
  )
})

test_that("interval parameter columns must be logical across all entry points", {
  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 8, 24),
    conc = c(0, 10, 8, 4, 2, 1)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  o_data <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 24, cmax = TRUE)
  )

  bad_values <- list(
    integer_one = 1L,
    integer_zero = 0L,
    numeric_one = 1,
    numeric_zero = 0,
    char_true = "TRUE",
    char_false = "FALSE",
    factor_true = factor(TRUE)
  )

  for (nm in names(bad_values)) {
    ivl <- data.frame(start = 0, end = 24, cmax = bad_values[[nm]])
    expect_error(
      check.interval.specification(ivl),
      class = "pknca_error_interval_col_not_logical",
      regexp = "'cmax'",
      info = paste(nm, "check.interval.specification")
    )
    expect_error(
      assert_intervals(ivl, o_data),
      class = "pknca_error_interval_col_not_logical",
      regexp = "'cmax'",
      info = paste(nm, "assert_intervals")
    )
    expect_error(
      PKNCAdata(o_conc, o_dose, intervals = ivl),
      class = "pknca_error_interval_col_not_logical",
      regexp = "'cmax'",
      info = paste(nm, "PKNCAdata")
    )
    expect_error(
      set_intervals(o_data, ivl),
      class = "pknca_error_interval_col_not_logical",
      regexp = "'cmax'",
      info = paste(nm, "set_intervals")
    )
    o_mut <- o_data
    o_mut$intervals$cmax <- bad_values[[nm]]
    expect_error(
      pk.nca(o_mut),
      class = "pknca_error_interval_col_not_logical",
      regexp = "'cmax'",
      info = paste(nm, "pk.nca")
    )
  }

  # Multiple offending columns are all named in the error message
  ivl_multi <- data.frame(
    start = 0,
    end = 24,
    cmax = 1L,
    auclast = "TRUE",
    cmin = factor(FALSE)
  )
  expect_error(
    check.interval.specification(ivl_multi),
    class = "pknca_error_interval_col_not_logical",
    regexp = "'cmax', 'auclast', 'cmin'"
  )

  # Zero-row table with non-logical parameter column still errors in assert_intervals()
  ivl_empty_bad <- data.frame(
    start = numeric(0),
    end = numeric(0),
    cmax = character(0)
  )
  expect_error(
    assert_intervals(ivl_empty_bad, o_data),
    class = "pknca_error_interval_col_not_logical",
    regexp = "'cmax'"
  )

  # Direct degenerate checks for assert_interval_col_logical()
  ivl_empty_df <- data.frame()
  expect_identical(assert_interval_col_logical(ivl_empty_df), ivl_empty_df)
  ivl_no_params <- data.frame(start = 0, end = 24)
  expect_identical(assert_interval_col_logical(ivl_no_params), ivl_no_params)
  ivl_logical_na <- data.frame(start = 0, end = 24, cmax = NA)
  expect_identical(assert_interval_col_logical(ivl_logical_na), ivl_logical_na)
  custom_cols <- list(
    start = list(values = is.numeric),
    end = list(values = is.numeric),
    custom_flag = list(values = c(FALSE, TRUE))
  )
  expect_error(
    assert_interval_col_logical(
      data.frame(start = 0, end = 24, custom_flag = 1),
      interval_cols = custom_cols
    ),
    class = "pknca_error_interval_col_not_logical",
    regexp = "'custom_flag'"
  )
})

test_that("interval start and end must be numeric or date-time across all entry points", {
  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 8, 24),
    conc = c(0, 10, 8, 4, 2, 1)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  o_data <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 24, cmax = TRUE)
  )

  bad_bounds <- list(
    char_start = list(
      ivl = data.frame(start = "0", end = 24, cmax = TRUE),
      pattern = "'start'"
    ),
    char_end = list(
      ivl = data.frame(start = 0, end = "24", cmax = TRUE),
      pattern = "'end'"
    ),
    char_both = list(
      ivl = data.frame(start = "0", end = "24", cmax = TRUE),
      pattern = "'start', 'end'"
    ),
    factor_start = list(
      ivl = data.frame(start = factor(0), end = 24, cmax = TRUE),
      pattern = "'start'"
    ),
    factor_end = list(
      ivl = data.frame(start = 0, end = factor(24), cmax = TRUE),
      pattern = "'end'"
    ),
    logical_start = list(
      ivl = data.frame(start = FALSE, end = 24, cmax = TRUE),
      pattern = "'start'"
    )
  )

  for (nm in names(bad_bounds)) {
    ivl <- bad_bounds[[nm]]$ivl
    pat <- bad_bounds[[nm]]$pattern
    expect_error(
      check.interval.specification(ivl),
      class = "pknca_error_interval_start_end_not_numeric",
      regexp = pat,
      info = paste(nm, "check.interval.specification")
    )
    expect_error(
      assert_intervals(ivl, o_data),
      class = "pknca_error_interval_start_end_not_numeric",
      regexp = pat,
      info = paste(nm, "assert_intervals")
    )
    expect_error(
      PKNCAdata(o_conc, o_dose, intervals = ivl),
      class = "pknca_error_interval_start_end_not_numeric",
      regexp = pat,
      info = paste(nm, "PKNCAdata")
    )
    expect_error(
      set_intervals(o_data, ivl),
      class = "pknca_error_interval_start_end_not_numeric",
      regexp = pat,
      info = paste(nm, "set_intervals")
    )
    o_mut <- o_data
    o_mut$intervals$start <- ivl$start
    o_mut$intervals$end <- ivl$end
    expect_error(
      pk.nca(o_mut),
      class = "pknca_error_interval_start_end_not_numeric",
      regexp = pat,
      info = paste(nm, "pk.nca")
    )
  }

  # Custom function-valued interval column still rejects factors
  local_interval_cols()
  add.interval.col(
    "pknca_test_fn_val_col",
    FUN = NA,
    values = as.numeric,
    unit_type = "unitless",
    pretty_name = "Test fn col",
    desc = "Test function-valued column"
  )
  expect_error(
    check.interval.specification(
      data.frame(
        start = 0,
        end = 24,
        cmax = TRUE,
        pknca_test_fn_val_col = factor(1)
      )
    ),
    class = "pknca_error_interval_factor_col",
    regexp = "pknca_test_fn_val_col"
  )
})

pknca_test_type_check_state <- new.env(parent = emptyenv())
pknca_test_type_check_orig <- assert_interval_start_end_type
pknca_test_na_check_orig <- assert_interval_start_end_no_na

pknca_test_count_start_end_type <- function(x) {
  pknca_test_type_check_state$type_count <-
    pknca_test_type_check_state$type_count + 1L
  pknca_test_type_check_state$order <-
    c(pknca_test_type_check_state$order, "type")
  pknca_test_type_check_orig(x)
}

pknca_test_count_start_end_no_na <- function(x) {
  pknca_test_type_check_state$na_count <-
    pknca_test_type_check_state$na_count + 1L
  pknca_test_type_check_state$order <-
    c(pknca_test_type_check_state$order, "no_na")
  pknca_test_na_check_orig(x)
}

test_that("validate_intervals() checks NA before type once on every path", {
  d_num <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(0, 6, 4, 2))
  o_num_data <- PKNCAdata(
    PKNCAconc(d_num, conc ~ time | id),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE)
  )
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")
  d_dt <- data.frame(id = 1, time = t0 + c(0, 1, 2, 4) * 3600, conc = c(0, 6, 4, 2))
  o_dt_data <- PKNCAdata(
    PKNCAconc(d_dt, conc ~ time | id),
    intervals = data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
  )

  local_mocked_bindings(
    assert_interval_start_end_no_na = pknca_test_count_start_end_no_na,
    assert_interval_start_end_type = pknca_test_count_start_end_type
  )

  iv_num <- data.frame(start = 0, end = 4, cmax = TRUE)
  iv_dt <- data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
  iv_empty <- data.frame(start = numeric(0), end = numeric(0), cmax = logical(0))

  paths <- list(
    null_expand_true = list(intervals = iv_num, data = NULL, allow_empty = FALSE, expand = TRUE),
    null_expand_false = list(intervals = iv_num, data = NULL, allow_empty = FALSE, expand = FALSE),
    null_empty_allowed = list(intervals = iv_empty, data = NULL, allow_empty = TRUE, expand = FALSE),
    data_num_expand_false = list(intervals = iv_num, data = o_num_data, allow_empty = TRUE, expand = FALSE),
    data_num_expand_true = list(intervals = iv_num, data = o_num_data, allow_empty = FALSE, expand = TRUE),
    data_num_empty = list(intervals = iv_empty, data = o_num_data, allow_empty = TRUE, expand = FALSE),
    data_dt_expand_false = list(intervals = iv_dt, data = o_dt_data, allow_empty = TRUE, expand = FALSE),
    data_dt_expand_true = list(intervals = iv_dt, data = o_dt_data, allow_empty = FALSE, expand = TRUE)
  )

  for (nm in names(paths)) {
    p <- paths[[nm]]
    pknca_test_type_check_state$na_count <- 0L
    pknca_test_type_check_state$type_count <- 0L
    pknca_test_type_check_state$order <- character(0)
    validate_intervals(
      intervals = p$intervals,
      data = p$data,
      allow_empty = p$allow_empty,
      expand = p$expand
    )
    expect_identical(pknca_test_type_check_state$na_count, 1L, info = nm)
    expect_identical(pknca_test_type_check_state$type_count, 1L, info = nm)
    expect_identical(
      pknca_test_type_check_state$order,
      c("no_na", "type"),
      info = nm
    )
  }
})

pknca_test_bounds_check_state <- new.env(parent = emptyenv())
pknca_test_end_after_start_orig <- assert_interval_end_after_start

pknca_test_count_end_after_start <- function(start, end) {
  pknca_test_bounds_check_state$count <-
    pknca_test_bounds_check_state$count + 1L
  pknca_test_end_after_start_orig(start = start, end = end)
}

test_that("assert_interval_spec_bounds() delegates end-after-start with both classes", {
  # Degenerate zero-row and valid single-row inputs succeed
  iv_empty <- data.frame(start = numeric(0), end = numeric(0))
  expect_identical(assert_interval_spec_bounds(iv_empty), iv_empty)
  iv_one <- data.frame(start = 0, end = 1)
  expect_identical(assert_interval_spec_bounds(iv_one), iv_one)
  iv_inf <- data.frame(start = 0, end = Inf)
  expect_identical(assert_interval_spec_bounds(iv_inf), iv_inf)

  # Infinite start is still caught before delegating
  expect_error(
    assert_interval_spec_bounds(data.frame(start = Inf, end = Inf)),
    class = "pknca_error_interval_infinite_start"
  )
  expect_error(
    assert_interval_spec_bounds(data.frame(start = -Inf, end = -Inf)),
    class = "pknca_error_interval_infinite_start"
  )

  # -Inf end gives both pknca_error_interval_end_invalid and
  # pknca_error_interval_start_gte_end
  err_neg_inf <- expect_error(
    check.interval.specification(data.frame(start = 0, end = -Inf, cmax = TRUE)),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_s3_class(err_neg_inf, "pknca_error_interval_start_gte_end")

  # difftime bounds in different units compare on a common scale
  iv_difftime_ok <- data.frame(
    start = as.difftime(30, units = "mins"),
    end = as.difftime(1, units = "hours"),
    cmax = TRUE
  )
  checked_dt <- check.interval.specification(iv_difftime_ok)
  expect_identical(checked_dt$start, iv_difftime_ok$start)
  expect_identical(checked_dt$end, iv_difftime_ok$end)
  expect_true(checked_dt$cmax)

  iv_difftime_bad <- data.frame(
    start = as.difftime(1, units = "hours"),
    end = as.difftime(30, units = "mins"),
    cmax = TRUE
  )
  err_difftime_bad <- expect_error(
    check.interval.specification(iv_difftime_bad),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_difftime_bad, "pknca_error_interval_start_gte_end")

  iv_difftime_eq <- data.frame(
    start = as.difftime(60, units = "mins"),
    end = as.difftime(1, units = "hours"),
    cmax = TRUE
  )
  err_difftime_eq <- expect_error(
    check.interval.specification(iv_difftime_eq),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 1"
  )
  expect_s3_class(err_difftime_eq, "pknca_error_interval_start_gte_end")

  err_difftime_neg_inf <- expect_error(
    check.interval.specification(
      data.frame(
        start = as.difftime(30, units = "mins"),
        end = as.difftime(-Inf, units = "hours"),
        cmax = TRUE
      )
    ),
    class = "pknca_error_interval_end_invalid",
    regexp = "rows: 1"
  )
  expect_s3_class(err_difftime_neg_inf, "pknca_error_interval_start_gte_end")

  # Out-of-order and equal bounds inherit from both classes and name rows
  err_multi <- expect_error(
    check.interval.specification(
      data.frame(start = c(0, 2, 5), end = c(1, 2, 3), cmax = TRUE)
    ),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "Interval `end` must be after `start`; rows: 2, 3"
  )
  expect_s3_class(err_multi, "pknca_error_interval_start_gte_end")

  # Date-time out-of-order bounds also inherit from both classes
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  err_dt <- expect_error(
    check.interval.specification(
      data.frame(start = t0 + 3600, end = t0, cmax = TRUE)
    ),
    class = "pknca_error_interval_end_not_after_start",
    regexp = "rows: 1"
  )
  expect_s3_class(err_dt, "pknca_error_interval_start_gte_end")
})

test_that("validate_intervals() runs assert_interval_end_after_start() once", {
  d_num <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(0, 6, 4, 2))
  o_num_data <- PKNCAdata(
    PKNCAconc(d_num, conc ~ time | id),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE)
  )
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")
  d_dt <- data.frame(id = 1, time = t0 + c(0, 1, 2, 4) * 3600, conc = c(0, 6, 4, 2))
  o_dt_data <- PKNCAdata(
    PKNCAconc(d_dt, conc ~ time | id),
    intervals = data.frame(start = t0, end = t0 + 3600, cmax = TRUE)
  )

  local_mocked_bindings(
    assert_interval_end_after_start = pknca_test_count_end_after_start
  )

  iv_num <- data.frame(start = 0, end = 4, cmax = TRUE)
  iv_dt <- data.frame(start = t0, end = t0 + 3600, cmax = TRUE)

  paths <- list(
    null_expand_true = list(intervals = iv_num, data = NULL, allow_empty = FALSE, expand = TRUE),
    data_num_expand_false = list(intervals = iv_num, data = o_num_data, allow_empty = TRUE, expand = FALSE),
    data_num_expand_true = list(intervals = iv_num, data = o_num_data, allow_empty = FALSE, expand = TRUE),
    data_dt_expand_false = list(intervals = iv_dt, data = o_dt_data, allow_empty = TRUE, expand = FALSE),
    data_dt_expand_true = list(intervals = iv_dt, data = o_dt_data, allow_empty = FALSE, expand = TRUE)
  )

  for (nm in names(paths)) {
    p <- paths[[nm]]
    pknca_test_bounds_check_state$count <- 0L
    validate_intervals(
      intervals = p$intervals,
      data = p$data,
      allow_empty = p$allow_empty,
      expand = p$expand
    )
    expect_identical(pknca_test_bounds_check_state$count, 1L, info = nm)
  }
})

test_that("check.interval.specification handles _ref columns when interval_id is absent", {
  iv_char <- data.frame(
    start = 0, end = 24, cmax = TRUE,
    ratio.cmax = FALSE, ratio.cmax_ref = NA_character_
  )
  checked_char <- check.interval.specification(iv_char)
  expect_true("interval_id" %in% names(checked_char))
  expect_identical(checked_char$interval_id, NA_character_)

  # Factor pointer columns preserve class and factor levels on the added column
  iv_fac <- data.frame(
    start = 0, end = 24, cmax = TRUE,
    ratio.cmax = FALSE,
    ratio.cmax_ref = factor(NA, levels = c("r1", "r2"))
  )
  checked_fac <- check.interval.specification(iv_fac)
  expect_true(is.factor(checked_fac$interval_id))
  expect_identical(levels(checked_fac$interval_id), c("r1", "r2"))
  expect_true(is.na(checked_fac$interval_id))

  # A non-NA pointer with no interval_id column errors as an unknown reference
  iv_non_na <- data.frame(
    start = 0, end = 24, cmax = TRUE,
    ratio.cmax = TRUE, ratio.cmax_ref = "r1"
  )
  expect_error(
    check.interval.specification(iv_non_na),
    regexp = "Column 'ratio.cmax_ref' references interval_id value\\(s\\) that no interval has: r1",
    class = "pknca_error_secondary_ref_unknown"
  )
})

test_that("parameter_direct_refs and parameter_source_inputs handle unknown names and cycles", {
  expect_identical(
    PKNCA:::parameter_direct_refs("not_a_param", get.interval.cols(), optional_dose = TRUE),
    character(0)
  )
  cyclic <- list(
    a = list(FUN = NA, depends = c("b", "conc")),
    b = list(FUN = NA, depends = "a")
  )
  expect_identical(
    PKNCA:::parameter_source_inputs("a", all_intervals = cyclic),
    "conc"
  )
})

test_that("check_interval_col_values() fills absent columns for empty, single, and multi-row tables", {
  ic <- get.interval.cols()
  expected_cols <- names(ic)

  # Empty (0-row) data.frame
  df0 <- data.frame(start = numeric(0), end = numeric(0), auclast = logical(0))
  res0 <- PKNCA:::check_interval_col_values(df0, ic)
  expect_equal(nrow(res0), 0L)
  expect_setequal(names(res0), expected_cols)
  expect_identical(res0$cmax, logical(0))

  # Single-row and multi-row data.frame and tibble
  df1 <- data.frame(start = 0, end = 24, auclast = TRUE)
  res1 <- PKNCA:::check_interval_col_values(df1, ic)
  expect_setequal(names(res1), expected_cols)
  expect_identical(res1$auclast, TRUE)
  expect_identical(res1$cmax, FALSE)

  # Already-complete table leaves columns unchanged
  expect_identical(PKNCA:::check_interval_col_values(res1, ic), res1)

  tbl2 <- tibble::tibble(start = c(0, 24), end = c(24, 48), cmax = c(TRUE, FALSE))
  res_tbl <- PKNCA:::check_interval_col_values(tbl2, ic)
  expect_s3_class(res_tbl, "tbl_df")
  expect_setequal(names(res_tbl), expected_cols)
  expect_identical(res_tbl$cmax, c(TRUE, FALSE))
  expect_identical(res_tbl$auclast, c(FALSE, FALSE))
})

test_that("interval_spec_has_current_cols checks registry columns and order", {
  local_interval_cols()

  valid <- check.interval.specification(data.frame(start = 0, end = 24, cmax = TRUE))
  expect_true(PKNCA:::interval_spec_has_current_cols(valid))

  # Extra non-registry columns after registry columns remain valid
  valid_extra <- valid
  valid_extra$impute <- "start_conc0"
  expect_true(PKNCA:::interval_spec_has_current_cols(valid_extra))

  # Degenerate and non-matching inputs return FALSE
  expect_false(PKNCA:::interval_spec_has_current_cols(NULL))
  expect_false(PKNCA:::interval_spec_has_current_cols(list(start = 0, end = 24)))
  expect_false(PKNCA:::interval_spec_has_current_cols(data.frame()))
  expect_false(
    PKNCA:::interval_spec_has_current_cols(data.frame(start = 0, end = 24, cmax = TRUE))
  )
  expect_false(
    PKNCA:::interval_spec_has_current_cols(valid[, rev(names(valid)), drop = FALSE])
  )

  # Adding a parameter makes previously validated tables fail the check
  add.interval.col(
    name = "pknca_test_current_cols_param",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test col",
    desc = "Test col"
  )
  expect_false(PKNCA:::interval_spec_has_current_cols(valid))
})
