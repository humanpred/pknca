# Shared fixture for the renal-clearance linkage.  `auc.method = "linear"` so
# that the trapezoids are hand-computable:
#   auclast  = (10+6)/2*12 + (6+2)/2*12 = 144
#   ae       = 2*100 + 1*150            = 350
#   clr.last = 350/144
d_conc_sec <- data.frame(
  subject = 1,
  PCSPEC = rep(c("plasma", "urine"), times = c(3, 2)),
  time = c(0, 12, 24, 0, 12),
  conc = c(10, 6, 2, 2, 1),
  vol  = c(NA, NA, NA, 100, 150)
)
o_conc_sec <- PKNCAconc(d_conc_sec, conc~time|PCSPEC+subject, volume = "vol")
intervals_sec <- data.frame(
  PCSPEC = c("plasma", "urine"),
  start = 0, end = 24,
  interval_id = c("plasma024", NA),
  auclast = c(TRUE, FALSE),
  ae = c(FALSE, TRUE),
  clr.last = c(FALSE, TRUE),
  clr.last_ref = c(NA, "plasma024")
)
o_data_sec <-
  PKNCAdata(
    o_conc_sec, intervals = intervals_sec,
    options = list(auc.method = "linear")
  )

# 1: pknca_ref() is a validated marker object
test_that("pknca_ref() marks a parameter and validates its input", {
  x <- pknca_ref("aucinf.obs")
  expect_s3_class(x, "pknca_ref")
  expect_equal(x$param, "aucinf.obs")
  expect_true(is_pknca_ref(x))
  expect_false(is_pknca_ref("aucinf.obs"))
  expect_false(is_pknca_ref(NULL))
  expect_error(pknca_ref(NA_character_))
  expect_error(pknca_ref(""))
  expect_error(pknca_ref(c("a", "b")))
})

# 2: the re-registrations do not change which parameters are secondary (the
# pinned list in test-parameter-classification.R must keep passing unchanged)
test_that("declaring pknca_ref() arguments does not change the secondary set", {
  tbl <- pknca_parameter_table()
  expect_equal(
    sort(setdiff(tbl$parameter[tbl$secondary], names(parameter_renames()))),
    sort(c(
      "f.inf.obs", "f.inf.pred", "f.last", "f.all", "f.int.last", "f.int.all",
      "f.int.inf.obs", "f.int.inf.pred",
      "clr.last", "clr.all", "clr.inf.obs", "clr.inf.pred",
      "clr.int.last", "clr.int.all", "clr.int.inf.obs", "clr.int.inf.pred",
      # Every ratio and metabolite ratio the rules make (see
      # test-parameter-rules.R)
      paste0("ratio.", strsplit(pknca_parameter_rules()$bases[1], split = ", ", fixed = TRUE)[[1]]),
      paste0("mr.", strsplit(pknca_parameter_rules()$bases[2], split = ", ", fixed = TRUE)[[1]])
    ))
  )
  # A pknca_ref() in the formalsmap is by itself enough to be secondary
  expect_true(
    any(vapply(get.interval.cols()$clr.last$formalsmap, is_pknca_ref, TRUE))
  )
})

# 3: every rule of the interval-specification validation (spec 3.6)
test_that("check.interval.specification() validates interval_id and pointers", {
  # An unknown reference id
  expect_error(
    check.interval.specification(
      data.frame(
        start = 0, end = 24, interval_id = c("a", NA),
        auclast = c(TRUE, FALSE), ae = c(FALSE, TRUE),
        clr.last = c(FALSE, TRUE), clr.last_ref = c(NA, "nowhere")
      )
    ),
    class = "pknca_error_secondary_ref_unknown"
  )
  # A pointer on a row that does not request the parameter
  expect_error(
    check.interval.specification(
      data.frame(
        start = 0, end = 24, interval_id = c("a", NA),
        auclast = c(TRUE, TRUE), ae = c(FALSE, TRUE),
        clr.last = c(FALSE, FALSE), clr.last_ref = c(NA, "a")
      )
    ),
    class = "pknca_error_secondary_ref_without_request"
  )
  # A pointer column for a parameter that is not secondary
  expect_error(
    check.interval.specification(
      data.frame(start = 0, end = 24, cmax = TRUE, cmax_ref = NA_character_)
    ),
    class = "pknca_error_secondary_ref_not_secondary"
  )
  # Identifiers may be any comparable class; factors keep their levels
  checked_factor <-
    check.interval.specification(
      data.frame(
        start = 0, end = 24, auclast = TRUE,
        interval_id = factor("a")
      )
    )
  expect_identical(checked_factor$interval_id, factor("a"))
  checked_factor_ref <-
    check.interval.specification(
      data.frame(
        start = 0, end = 24, interval_id = factor(c("a", NA), levels = "a"),
        auclast = c(TRUE, FALSE), ae = c(FALSE, TRUE),
        clr.last = c(FALSE, TRUE),
        clr.last_ref = factor(c(NA, "a"), levels = "a")
      )
    )
  expect_identical(checked_factor_ref$clr.last_ref, factor(c(NA, "a"), levels = "a"))
  # ... but the id and pointer columns must be comparable to each other
  expect_error(
    check.interval.specification(
      data.frame(
        start = 0, end = 24, interval_id = c("a", NA),
        auclast = c(TRUE, FALSE), ae = c(FALSE, TRUE),
        clr.last = c(FALSE, TRUE), clr.last_ref = c(NA, 1)
      )
    ),
    class = "pknca_error_secondary_ref_class_mismatch"
  )
  expect_error(
    check.interval.specification(
      data.frame(
        start = 0, end = 24, interval_id = factor(c("a", NA), levels = c("a", "b")),
        auclast = c(TRUE, FALSE), ae = c(FALSE, TRUE),
        clr.last = c(FALSE, TRUE),
        clr.last_ref = factor(c(NA, "a"), levels = "a")
      )
    ),
    class = "pknca_error_secondary_ref_class_mismatch"
  )
  # Without an interval_id column the pointer columns must agree among
  # themselves
  expect_error(
    check.interval.specification(
      data.frame(
        start = 0, end = 24, auclast = TRUE, ae = TRUE, aucinf.obs = TRUE,
        clr.last = TRUE, clr.inf.obs = TRUE,
        clr.last_ref = "x", clr.inf.obs_ref = 1
      )
    ),
    class = "pknca_error_secondary_ref_class_mismatch"
  )
  # A column that cannot hold identifiers at all is rejected
  invalid_list_col <- data.frame(start = 0, end = 24, auclast = TRUE)
  invalid_list_col$interval_id <- list("a")
  expect_error(
    check.interval.specification(invalid_list_col),
    class = "pknca_error_secondary_interval_id_invalid"
  )
  # An all-NA logical column is an unfilled column, compatible with anything
  checked <-
    check.interval.specification(
      data.frame(
        start = 0, end = 24, ae = TRUE, auclast = TRUE,
        interval_id = NA, clr.last_ref = NA
      )
    )
  expect_true(all(is.na(checked$interval_id)))
  expect_true(all(is.na(checked$clr.last_ref)))
  # One id must name one interval
  expect_error(
    check.interval.specification(
      data.frame(
        start = c(0, 12), end = 24, interval_id = "a",
        auclast = TRUE
      )
    ),
    class = "pknca_error_secondary_id_conflict"
  )
  # A row may not be its own reference
  expect_error(
    check.interval.specification(
      data.frame(
        start = 0, end = 24, interval_id = "a",
        auclast = TRUE, ae = TRUE, clr.last = TRUE, clr.last_ref = "a"
      )
    ),
    class = "pknca_error_secondary_ref_self",
    regexp = "must reference a different interval"
  )
  # A `_ref` column whose prefix is not a parameter is the user's own data
  expect_no_error(
    check.interval.specification(
      data.frame(start = 0, end = 24, auclast = TRUE, mycol_ref = "anything")
    )
  )
})

# 4: the linkage columns are allowed in an intervals data.frame
test_that("assert_intervals() allows interval_id and pointer columns", {
  o_data_plain <- PKNCAdata(o_conc_sec, intervals = data.frame(start = 0, end = 24, cmax = TRUE))
  expect_no_error(assert_intervals(intervals_sec, o_data_plain))
  expect_error(
    assert_intervals(
      data.frame(start = 0, end = 24, cmax = TRUE, clr.last_reff = "a"),
      o_data_plain
    ),
    class = "pknca_error_invalid_interval_columns"
  )
})

# 5: the linked calculation gives the hand-computed value on the requesting row
test_that("an explicitly linked secondary parameter is calculated", {
  res <- pk.nca(o_data_sec)
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 1L)
  expect_equal(d_clr$PPORRES, 350/144)
  expect_equal(d_clr$PCSPEC, "urine")
  expect_equal(d_clr$start, 0)
  expect_equal(d_clr$end, 24)
  # ... from the hand-computed inputs
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 144)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "ae"], 350)
})

# 5b: the linkage also works when the data have no group columns at all, where
# the requesting interval and reference intervals are distinguished only by their times
test_that("a secondary parameter links across intervals of ungrouped data", {
  d_flat <- data.frame(time = c(0, 12, 24), conc = c(2, 1, 0.5), vol = c(100, 150, 200))
  o_flat <- PKNCAconc(d_flat, conc~time, volume = "vol")
  intervals_flat <-
    data.frame(
      start = c(0, 12), end = c(12, 24),
      interval_id = c("early", NA),
      auclast = c(TRUE, FALSE),
      ae = c(FALSE, TRUE),
      clr.last = c(FALSE, TRUE),
      clr.last_ref = c(NA, "early")
    )
  o_data_flat <- PKNCAdata(o_flat, intervals = intervals_flat, options = list(auc.method = "linear"))
  res <- pk.nca(o_data_flat)
  d_res <- as.data.frame(res)
  # early auclast = (2+1)/2*12 = 18; late ae = 1*150 + 0.5*200 = 250
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 18)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "ae"], 250)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 250/18)
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "clr.last"],
    "Reference interval: 0-12"
  )
})

# 5c: identifiers of any comparable class link intervals; row numbers are as
# good as names
test_that("numeric interval ids link intervals", {
  intervals_num <- intervals_sec
  intervals_num$interval_id <- c(1, NA)
  intervals_num$clr.last_ref <- c(NA, 1)
  o_data_num <-
    PKNCAdata(o_conc_sec, intervals = intervals_num, options = list(auc.method = "linear"))
  d_res <- as.data.frame(pk.nca(o_data_num))
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
})

# 6: the reference interval is disclosed in PPANMETH by how it differs (the
# interval_id is tracking information, not part of the analysis method)
test_that("PPANMETH names the reference interval and how it differs", {
  res <- pk.nca(o_data_sec)
  d_res <- as.data.frame(res)
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "clr.last"],
    "Reference interval: PCSPEC=plasma, 0-24"
  )
})

# 7: the engine's working copy of the intervals never reaches the user
test_that("the cross-interval expansion is ephemeral", {
  res <- pk.nca(o_data_sec)
  expect_identical(res$data$intervals, check.interval.specification(intervals_sec))
  # The requesting side's `depends` still ran
  d_res <- as.data.frame(res)
  expect_equal(sum(d_res$PPTESTCD %in% "ae"), 1L)
})

# 8: completing a reference interval with the source parameter is silent
test_that("a reference interval gains the source parameter without announcement", {
  intervals_silent <- intervals_sec
  intervals_silent$auclast <- c(FALSE, FALSE)
  expect_warning(
    o_data_silent <-
      PKNCAdata(o_conc_sec, intervals = intervals_silent, options = list(auc.method = "linear")),
    class = "pknca_warning_interval_nothing_calculated"
  )
  expect_no_condition(res <- pk.nca(o_data_silent))
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  # The machinery result is visible but is not one of the requested parameters
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 144)
  d_requested <- as.data.frame(res, filter_requested = TRUE)
  expect_false("auclast" %in% d_requested$PPTESTCD)
  expect_true("clr.last" %in% d_requested$PPTESTCD)
})

# 9: bioavailability across a crossover is self-consistent with its inputs
test_that("f.inf.obs takes dose and AUC from the reference interval", {
  d_conc_f <- data.frame(
    treatment = rep(c("ref", "test"), each = 5),
    subject = 1,
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 10, 8, 5, 2, 0, 6, 5, 3, 1)
  )
  d_dose_f <- data.frame(treatment = c("ref", "test"), subject = 1, time = 0, dose = c(100, 50))
  o_conc_f <- PKNCAconc(d_conc_f, conc~time|treatment+subject)
  o_dose_f <- PKNCAdose(d_dose_f, dose~time|treatment+subject)
  intervals_f <- data.frame(
    treatment = c("ref", "test"),
    start = 0, end = Inf,
    interval_id = c("refprofile", NA),
    aucinf.obs = TRUE,
    totdose = TRUE,
    f.inf.obs = c(FALSE, TRUE),
    f.inf.obs_ref = c(NA, "refprofile")
  )
  o_data_f <- PKNCAdata(o_conc_f, o_dose_f, intervals = intervals_f)
  res <- pk.nca(o_data_f)
  d_res <- as.data.frame(res)
  value_of <- function(param, trt) {
    d_res$PPORRES[d_res$PPTESTCD %in% param & d_res$treatment %in% trt]
  }
  expect_equal(
    c(value_of("totdose", "ref"), value_of("totdose", "test")),
    c(100, 50)
  )
  expect_equal(
    value_of("f.inf.obs", "test"),
    (value_of("aucinf.obs", "test")/value_of("totdose", "test")) /
      (value_of("aucinf.obs", "ref")/value_of("totdose", "ref"))
  )
  expect_equal(length(value_of("f.inf.obs", "ref")), 0L)
})

# 10: an exclusion on a source value reaches the secondary result unchanged
test_that("exclusions on the source values carry through the linkage", {
  # Two points after tmax is below the default min.hl.points, so the terminal
  # phase (and with it aucinf.obs) is excluded
  d_conc_x <- data.frame(
    subject = 1,
    PCSPEC = rep(c("plasma", "urine"), times = c(3, 2)),
    time = c(0, 2, 4, 0, 6),
    conc = c(10, 8, 7, 2, 1),
    vol  = c(NA, NA, NA, 100, 150)
  )
  o_conc_x <- PKNCAconc(d_conc_x, conc~time|PCSPEC+subject, volume = "vol")
  intervals_x <- data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 6,
    interval_id = c("plasma06", NA),
    aucinf.obs = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.inf.obs = c(FALSE, TRUE),
    clr.inf.obs_ref = c(NA, "plasma06")
  )
  o_data_x <- PKNCAdata(o_conc_x, intervals = intervals_x, options = list(auc.method = "linear"))
  res <- suppressWarnings(pk.nca(o_data_x))
  d_res <- as.data.frame(res)
  exclude_auc <- d_res$exclude[d_res$PPTESTCD %in% "aucinf.obs"]
  expect_false(is.na(exclude_auc))
  expect_match(exclude_auc, "half-life")
  expect_equal(
    d_res$exclude[d_res$PPTESTCD %in% "clr.inf.obs"],
    sprintf("Reference aucinf.obs (PCSPEC=plasma, 0-6): %s", exclude_auc)
  )
  # Every exclusion PKNCA sets during a calculation leaves the value NA, so what
  # crosses the linkage here is the reason rather than a number
  expect_true(is.na(d_res$PPORRES[d_res$PPTESTCD %in% "clr.inf.obs"]))
})

# 11: an explicit link that cannot find its reference instance fails loud
test_that("an explicit link aborts when the reference instance is missing", {
  d_conc_m <-
    rbind(
      d_conc_sec,
      data.frame(
        subject = 2, PCSPEC = "urine", time = c(0, 12), conc = c(2, 1),
        vol = c(100, 150)
      )
    )
  o_conc_m <- PKNCAconc(d_conc_m, conc~time|PCSPEC+subject, volume = "vol")
  o_data_m <- PKNCAdata(o_conc_m, intervals = intervals_sec, options = list(auc.method = "linear"))
  err <- expect_error(pk.nca(o_data_m), class = "pknca_error_secondary_ref_value_missing")
  expect_match(conditionMessage(err), "clr.last", fixed = TRUE)
  expect_match(conditionMessage(err), "auclast", fixed = TRUE)
  expect_match(conditionMessage(err), "plasma024", fixed = TRUE)
  expect_match(conditionMessage(err), "subject=2", fixed = TRUE)
})

# 12: a reference that matches more than one result is an error, not a guess
test_that("an ambiguous reference lookup aborts", {
  intervals_dup <- rbind(intervals_sec, transform(intervals_sec[1, ], interval_id = NA_character_))
  o_data_dup <- PKNCAdata(o_conc_sec, intervals = intervals_dup, options = list(auc.method = "linear"))
  expect_error(
    pk.nca(o_data_dup),
    class = "pknca_error_secondary_ambiguous_reference"
  )
})

# 13: a secondary parameter with nothing to reference says what to set
test_that("a secondary parameter with no reference says how to give one", {
  d_conc <- data.frame(conc = 2^(0:-5), time = 0:5)
  o_conc <- PKNCAconc(d_conc, conc~time)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, f.inf.obs = TRUE))
  err <-
    rlang::catch_cnd(
      suppressMessages(suppressWarnings(pk.nca(o_data))),
      classes = "error"
    )
  expect_true("pknca_error_secondary_needs_ref" %in% condition_classes(err))
  expect_match(conditionMessage(err), "f.inf.obs_ref", fixed = TRUE)
  expect_match(conditionMessage(err), "group_ref", fixed = TRUE)
})

# 14: the historical same-interval renal clearance keeps working
test_that("clr requested with its AUC in the same interval keeps calculating", {
  d_leg <- data.frame(subject = 1, time = c(0, 12, 24), conc = c(2, 1, 0.5), vol = c(100, 150, 200))
  o_leg <- PKNCAconc(d_leg, conc~time|subject, volume = "vol")
  intervals_leg <- data.frame(start = 0, end = 24, ae = TRUE, auclast = TRUE, clr.last = TRUE)
  o_data_leg <- PKNCAdata(o_leg, intervals = intervals_leg, options = list(auc.method = "linear"))
  res <- pk.nca(o_data_leg)
  d_res <- as.data.frame(res)
  # ae = 2*100 + 1*150 + 0.5*200 = 450; auclast = 3/2*12 + 1.5/2*12 = 27
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "ae"], 450)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 27)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 450/27)
})

# 15: the same-interval fallback may not make test and reference the same value
test_that("f.inf.obs is not resolved from its own interval", {
  d_conc_f <- data.frame(treatment = "test", subject = 1, time = c(0, 1, 2, 4, 8),
                         conc = c(0, 6, 5, 3, 1))
  d_dose_f <- data.frame(treatment = "test", subject = 1, time = 0, dose = 50)
  o_conc_f <- PKNCAconc(d_conc_f, conc~time|treatment+subject)
  o_dose_f <- PKNCAdose(d_dose_f, dose~time|treatment+subject)
  o_data_f <-
    PKNCAdata(
      o_conc_f, o_dose_f,
      intervals = data.frame(start = 0, end = Inf, aucinf.obs = TRUE, totdose = TRUE, f.inf.obs = TRUE)
    )
  err <- rlang::catch_cnd(pk.nca(o_data_f), classes = "error")
  expect_true("pknca_error_secondary_needs_ref" %in% condition_classes(err))
})

# 16: clr without its AUC used to divide by the request flag and give Inf.  The
# only profile in these data is the collection itself, so the reference finder
# has nothing to offer either and the result is NA with the reason.
test_that("clr without its AUC and without a reference is not calculated", {
  d_leg <- data.frame(subject = 1, time = c(0, 12, 24), conc = c(2, 1, 0.5), vol = c(100, 150, 200))
  o_leg <- PKNCAconc(d_leg, conc~time|subject, volume = "vol")
  o_data_inf <-
    PKNCAdata(
      o_leg, intervals = data.frame(start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      options = list(auc.method = "linear")
    )
  expect_warning(
    res <- pk.nca(o_data_inf),
    class = "pknca_warning_secondary_auto_reference"
  )
  d_res <- as.data.frame(res)
  expect_true(is.na(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"]))
  expect_equal(
    d_res$exclude[d_res$PPTESTCD %in% "clr.last"],
    "No candidate reference profile is available in the data"
  )
  # ... and never the Inf that dividing by the request flag used to give
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "ae"], 450)
})

# 17: a secondary result takes the units of its own group
test_that("a linked secondary result is given units", {
  o_conc_u <-
    PKNCAconc(
      d_conc_sec, conc~time|PCSPEC+subject, volume = "vol",
      concu = "ng/mL", timeu = "hr", amountu = "mg"
    )
  o_data_u <- PKNCAdata(o_conc_u, intervals = intervals_sec, options = list(auc.method = "linear"))
  res <- pk.nca(o_data_u)
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD %in% "clr.last"], "mg/(hr*ng/mL)")
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
})

# The renal-clearance fixture with units given per group:  the plasma
# concentrations are reported in `plasma_concu` and the urine collection in
# mg/L, so the AUC the renal clearance divides by is not in the concentration
# units of the group the result is reported on.
# The unit arguments of PKNCAconc() name DATA COLUMNS here (concu = "conc_units"
# reads each row's units from the conc_units column), which is how units are
# stratified per group; a value with no matching column is the unit itself.
o_data_units_sec <- function(plasma_concu, subjects = 1, auto_convert_units = TRUE) {
  d_conc_u <- do.call(rbind, lapply(subjects, function(s) transform(d_conc_sec, subject = s)))
  d_conc_u$conc_units <- ifelse(d_conc_u$PCSPEC %in% "plasma", plasma_concu, "mg/L")
  d_conc_u$time_units <- "hr"
  d_conc_u$amount_units <- "mg"
  o_conc_u <-
    PKNCAconc(
      d_conc_u, conc~time|PCSPEC+subject, volume = "vol",
      concu = "conc_units", timeu = "time_units", amountu = "amount_units"
    )
  PKNCAdata(
    o_conc_u, intervals = intervals_sec,
    options = list(auc.method = "linear", auto_convert_units = auto_convert_units)
  )
}

# 6.4-1: a renal clearance divides a urine amount by a plasma AUC, so its units
# name the plasma group's concentration and not the urine group's
test_that("a secondary result takes its units from the groups its values came from", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_no_warning(res <- pk.nca(o_data_units_sec("ng/mL", auto_convert_units = FALSE)))
  d_res <- as.data.frame(res)
  # The value is the raw quotient:  nothing is converted to make one group's
  # units fit a value that did not come from one group
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD %in% "clr.last"], "mg/(hr*ng/mL)")
  expect_equal(d_res$PPSTRESU[d_res$PPTESTCD %in% "clr.last"], "mg/(hr*ng/mL)")
  expect_equal(d_res$PPSTRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  # With automatic conversion, the composed renal clearance is in "L/hr", as
  # it is with the same units in both groups
  d_res_auto <- as.data.frame(pk.nca(o_data_units_sec("ng/mL")))
  expect_equal(d_res_auto$PPORRESU[d_res_auto$PPTESTCD %in% "clr.last"], "mg/(hr*ng/mL)")
  expect_equal(d_res_auto$PPSTRESU[d_res_auto$PPTESTCD %in% "clr.last"], "L/hr")
  expect_equal(d_res_auto$PPSTRES[d_res_auto$PPTESTCD %in% "clr.last"], 350/144 * 1000)
  d_res_same <- as.data.frame(pk.nca(o_data_units_sec("mg/L")))
  expect_equal(d_res_same$PPSTRESU[d_res_same$PPTESTCD %in% "clr.last"], "L/hr")
  expect_equal(d_res_same$PPSTRES[d_res_same$PPTESTCD %in% "clr.last"], d_res_same$PPORRES[d_res_same$PPTESTCD %in% "clr.last"])
  # ... and each source keeps the units of the group it was calculated in
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 144)
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD %in% "auclast"], "hr*ng/mL")
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD %in% "ae"], "mg")
})

# 6.4-6: the reference group is on the result row, which is what the units
# table keys the composed units on
test_that("a secondary result names the group its reference came from", {
  d_res <- as.data.frame(pk.nca(o_data_sec))
  mask_secondary <- d_res$PPTESTCD %in% "clr.last"
  expect_equal(d_res$PCSPEC_ref[mask_secondary], "plasma")
  expect_equal(d_res$subject_ref[mask_secondary], 1)
  # A result that took nothing from another interval names no reference
  expect_true(all(is.na(d_res$PCSPEC_ref[!mask_secondary])))
  expect_true(all(is.na(d_res$subject_ref[!mask_secondary])))
})

# 6.4-2a: the units table keeps one row per group stratum, and pair rows are
# composed at unit assignment for the linked pairs and parameters in the results
test_that("pknca_units_table() keeps one row per group and composes secondary units at join", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  units_tbl <- o_data_units_sec("ng/mL")$units
  expect_false("PCSPEC_ref" %in% names(units_tbl))
  # Single-group rows hold each group's own units
  expect_equal(
    units_tbl$PPORRESU[
      units_tbl$PPTESTCD %in% "clr.last" & units_tbl$PCSPEC %in% "urine"
    ],
    "mg/(hr*mg/L)"
  )
  # Composing at join time builds pair rows for the requested secondary results
  mock_result <- data.frame(
    PCSPEC = c("urine", "urine", "urine"),
    PCSPEC_ref = c("plasma", "plasma", "urine"),
    PPTESTCD = c("clr.last", "ratio.cmax", "ratio.cmax"),
    PPORRES = c(1, 1, 1),
    stringsAsFactors = FALSE
  )
  joined_tbl <- PKNCA:::pknca_units_table_join_pairs(units_tbl, mock_result)
  mask_clr_pair <-
    joined_tbl$PPTESTCD %in% "clr.last" &
    joined_tbl$PCSPEC %in% "urine" & joined_tbl$PCSPEC_ref %in% "plasma"
  expect_equal(joined_tbl$PPORRESU[mask_clr_pair], "mg/(hr*ng/mL)")
  # The row for a renal clearance that names no reference is the single-group
  # row the table has always had
  mask_clr_alone <-
    joined_tbl$PPTESTCD %in% "clr.last" &
    joined_tbl$PCSPEC %in% "urine" & is.na(joined_tbl$PCSPEC_ref)
  expect_equal(joined_tbl$PPORRESU[mask_clr_alone], "mg/(hr*mg/L)")
  # A quotient of two convertible concentrations is a pure number:  PPORRES
  # carries mg/L over ng/mL, and one mg/L is 1000 ng/mL
  mask_ratio_pair <-
    joined_tbl$PPTESTCD %in% "ratio.cmax" &
    joined_tbl$PCSPEC %in% "urine" & joined_tbl$PCSPEC_ref %in% "plasma"
  expect_equal(joined_tbl$PPORRESU[mask_ratio_pair], "(mg/L)/(ng/mL)")
  expect_equal(joined_tbl$PPSTRESU[mask_ratio_pair], "unitless")
  expect_equal(joined_tbl$conversion_factor[mask_ratio_pair], 1000)
  # A ratio of a group against itself is unitless
  mask_ratio_same <-
    joined_tbl$PPTESTCD %in% "ratio.cmax" &
    joined_tbl$PCSPEC %in% "urine" & joined_tbl$PCSPEC_ref %in% "urine"
  expect_equal(joined_tbl$PPORRESU[mask_ratio_same], "unitless")
  expect_equal(joined_tbl$conversion_factor[mask_ratio_same], 1)
})

# 6.4-2b: a ratio of two analytes reported in different concentration units is
# the raw quotient in composite units, standardized to the number it is
test_that("a convertible ratio is reported raw and standardized to a fraction", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc_ratio <-
    data.frame(
      subject = 1,
      Analyte = rep(c("parent", "metabolite"), each = 3),
      time = rep(c(0, 12, 24), times = 2),
      conc = c(4, 10, 2, 8000, 20000, 4000),
      conc_units = rep(c("mg/L", "ng/mL"), each = 3),
      time_units = "hr"
    )
  o_conc_ratio <-
    PKNCAconc(d_conc_ratio, conc~time|Analyte+subject, concu = "conc_units", timeu = "time_units")
  intervals_ratio <-
    data.frame(
      Analyte = c("parent", "metabolite"),
      start = 0, end = 24,
      interval_id = c("parent024", NA),
      cmax = TRUE,
      ratio.cmax = c(FALSE, TRUE),
      ratio.cmax_ref = c(NA, "parent024")
    )
  o_data_ratio <-
    PKNCAdata(
      o_conc_ratio, intervals = intervals_ratio, options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(pk.nca(o_data_ratio))
  d_ratio <- d_res[d_res$PPTESTCD %in% "ratio.cmax", ]
  # 20000 ng/mL against 10 mg/L, each side in the units it is reported in
  expect_equal(d_ratio$PPORRES, 2000)
  expect_equal(d_ratio$PPORRESU, "(ng/mL)/(mg/L)")
  expect_equal(d_ratio$Analyte_ref, "parent")
  # One ng/mL is 0.001 mg/L, so the true ratio is 2000*0.001
  expect_equal(pknca_unit_reconcile_factor("ng/mL", "mg/L"), 0.001)
  expect_equal(d_ratio$PPSTRESU, "unitless")
  expect_equal(d_ratio$PPSTRES, 2)
})

# 6.4-4: with one set of units for every group there is no reference side to
# name, and the table is what it has always been
test_that("uniform units add no reference rows and change no result", {
  o_conc_u <-
    PKNCAconc(
      d_conc_sec, conc~time|PCSPEC+subject, volume = "vol",
      concu = "ng/mL", timeu = "hr", amountu = "mg"
    )
  o_data_u <-
    PKNCAdata(o_conc_u, intervals = intervals_sec, options = list(auc.method = "linear"))
  expect_false(any(grepl("_ref$", names(o_data_u$units))))
  d_united <- as.data.frame(pk.nca(o_data_u))
  d_unitless <- as.data.frame(pk.nca(o_data_sec))
  expect_equal(d_united[, names(d_unitless)], d_unitless)
  expect_equal(d_united$PPORRESU[d_united$PPTESTCD %in% "clr.last"], "mg/(hr*ng/mL)")
})

# 6.4-3: units that cannot be reconciled are not a failure -- the value is the
# same quotient it always was, reported in the units it is actually in
test_that("a secondary result in units that do not reconcile is still reported", {
  expect_no_warning(res <- pk.nca(o_data_units_sec("IU/mL")))
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD %in% "clr.last"], "mg/(hr*IU/mL)")
  expect_true(is.na(d_res$exclude[d_res$PPTESTCD %in% "clr.last"]))
  # Nothing in these units reduces to a fraction or to "L/hr", so the renal
  # clearance is reported as it is
  expect_equal(d_res$PPSTRESU[d_res$PPTESTCD %in% "clr.last"], "mg/(hr*IU/mL)")
  expect_equal(d_res$PPSTRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "ae"], 350)
})

# 6.4-5: a bioavailability between a dose in mg and a dose in mg/kg is not a
# fraction, and its units say so instead of calling it one
test_that("a bioavailability across incompatible dose units keeps composite units", {
  # The crossover fixture of test 9, with the hand-computable trapezoids
  # auclast(ref) = 41 and auclast(test) = 24.5
  d_conc_u <-
    data.frame(
      treatment = rep(c("ref", "test"), each = 5),
      subject = 1,
      time = rep(c(0, 1, 2, 4, 8), 2),
      conc = c(0, 10, 8, 5, 2, 0, 6, 5, 3, 1),
      conc_units = "ng/mL",
      time_units = "hr"
    )
  d_dose_u <-
    data.frame(
      treatment = c("ref", "test"), subject = 1, time = 0, dose = c(100, 50),
      du = c("mg", "mg/kg")
    )
  o_conc_u <-
    PKNCAconc(d_conc_u, conc~time|treatment+subject, concu = "conc_units", timeu = "time_units")
  o_dose_u <- PKNCAdose(d_dose_u, dose~time|treatment+subject, doseu = "du")
  intervals_f <-
    data.frame(
      treatment = c("ref", "test"),
      start = 0, end = Inf,
      interval_id = c("refprofile", NA),
      auclast = TRUE,
      totdose = TRUE,
      f.last = c(FALSE, TRUE),
      f.last_ref = c(NA, "refprofile")
    )
  o_data_f <-
    PKNCAdata(
      o_conc_u, o_dose_u, intervals = intervals_f, options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(pk.nca(o_data_f))
  d_f <- d_res[d_res$PPTESTCD %in% "f.last", ]
  expect_equal(d_f$PPORRES, (24.5/50)/(41/100))
  expect_equal(d_f$PPORRESU, "((hr*ng/mL)/(mg/kg))/((hr*ng/mL)/mg)")
  # mg and mg/kg are not the same dimension, so the quotient is not a fraction
  expect_equal(d_f$PPSTRESU, "((hr*ng/mL)/(mg/kg))/((hr*ng/mL)/mg)")
  expect_equal(d_f$PPSTRES, (24.5/50)/(41/100))
  expect_equal(d_f$treatment_ref, "ref")
})

# A preferred unit applies to a composite the same way it applies to any other:
# each side is standardized and the quotient of those is what the composite
# standardizes to
test_that("preferred units reach the composed units of a secondary parameter", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc_u <- d_conc_sec
  # concu and amountu name data columns (see o_data_units_sec); timeu = "hr"
  # matches no column and so is the unit itself
  d_conc_u$conc_units <- ifelse(d_conc_u$PCSPEC %in% "plasma", "ng/mL", "mg/L")
  d_conc_u$amount_units <- "mg"
  o_conc_u <-
    PKNCAconc(
      d_conc_u, conc~time|PCSPEC+subject, volume = "vol",
      concu = "conc_units", timeu = "hr", amountu = "amount_units", timeu_pref = "day"
    )
  o_data_u <-
    PKNCAdata(
      o_conc_u, intervals = intervals_sec,
      options = list(auc.method = "linear", auto_convert_units = FALSE)
    )
  d_res <- as.data.frame(pk.nca(o_data_u))
  mask_clr <- d_res$PPTESTCD %in% "clr.last"
  expect_equal(d_res$PPORRES[mask_clr], 350/144)
  expect_equal(d_res$PPORRESU[mask_clr], "mg/(hr*ng/mL)")
  # A day is 24 hours, so the same clearance per day is 24 times the number
  expect_equal(d_res$PPSTRESU[mask_clr], "mg/(day*ng/mL)")
  expect_equal(d_res$PPSTRES[mask_clr], 350/144*24)
  # Automatic conversion gives L/day:  24 times per day, and 1000 mL/L
  o_data_auto <- PKNCAdata(o_conc_u, intervals = intervals_sec, options = list(auc.method = "linear"))
  d_res_auto <- as.data.frame(pk.nca(o_data_auto))
  mask_clr_auto <- d_res_auto$PPTESTCD %in% "clr.last"
  expect_equal(d_res_auto$PPSTRESU[mask_clr_auto], "L/day")
  expect_equal(d_res_auto$PPSTRES[mask_clr_auto], 350/144*24*1000)
})

# 6.4-7: the units table keeps only the minimal grouping columns, and reference
# pairing at join time follows those columns while dropped columns stay dropped
test_that("the reference columns follow the minimal grouping of the units table", {
  o_data_two <- o_data_units_sec("ng/mL", subjects = 1:2)
  unit_group_cols <- setdiff(
    names(o_data_two$units),
    c("PPTESTCD", "PPORRESU", "PPSTRESU", "conversion_factor")
  )
  expect_equal(unit_group_cols, "PCSPEC")
  expect_false(any(grepl("_ref$", names(o_data_two$units))))
  d_res <- as.data.frame(pk.nca(o_data_two))
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 2L)
  expect_equal(d_clr$PPORRES, rep(350/144, 2))
  expect_equal(d_clr$PPORRESU, rep("mg/(hr*ng/mL)", 2))
  # The results still name every one of the reference's group columns, and the
  # subject the units table dropped is each result's own
  expect_equal(d_clr$subject, c(1, 2))
  expect_equal(d_clr$subject_ref, c(1, 2))
})

# A stratified units table carries a row for every pair of groups whether or not
# anything links two intervals.  A renal clearance calculated inside a single
# interval names no reference group, so it must join the row that names none --
# matching the pairs as well would report it once per candidate reference.
test_that("a same-interval secondary result joins the units row that names no reference", {
  d_conc_leg <-
    data.frame(
      subject = 1,
      PCSPEC = rep(c("urine", "feces"), each = 3),
      time = rep(c(0, 12, 24), times = 2),
      conc = c(2, 1, 0.5, 4, 2, 1),
      vol = c(100, 150, 200, 50, 75, 100),
      conc_units = rep(c("mg/L", "ng/mL"), each = 3),
      time_units = "hr",
      amount_units = "mg"
    )
  o_conc_leg <-
    PKNCAconc(
      d_conc_leg, conc~time|PCSPEC+subject, volume = "vol",
      concu = "conc_units", timeu = "time_units", amountu = "amount_units"
    )
  o_data_leg <-
    PKNCAdata(
      o_conc_leg,
      intervals = data.frame(start = 0, end = 24, ae = TRUE, auclast = TRUE, clr.last = TRUE),
      options = list(auc.method = "linear")
    )
  expect_false("PCSPEC_ref" %in% names(o_data_leg$units))
  d_res <- as.data.frame(pk.nca(o_data_leg))
  expect_false(any(grepl("_ref$", names(d_res))))
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 2L)
  expect_equal(d_clr$PPORRES[d_clr$PCSPEC %in% "urine"], 450/27)
  expect_equal(d_clr$PPORRESU[d_clr$PCSPEC %in% "urine"], "mg/(hr*mg/L)")
  expect_equal(d_clr$PPORRES[d_clr$PCSPEC %in% "feces"], 450/54)
  expect_equal(d_clr$PPORRESU[d_clr$PCSPEC %in% "feces"], "mg/(hr*ng/mL)")
})

# 6.4-3': a units table given by hand carries no reference rows and needs none:
# every result joins by its own group as it always has
test_that("a units table without reference columns describes results by their own group", {
  units_flat <-
    pknca_units_table(
      concu = "ng/mL", doseu = NA_character_, amountu = "mg", timeu = "hr"
    )
  expect_false(any(grepl("_ref$", names(units_flat))))
  o_data_flat <-
    PKNCAdata(
      as_PKNCAconc(o_data_units_sec("ng/mL")), intervals = intervals_sec,
      units = units_flat, options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(pk.nca(o_data_flat))
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD %in% "clr.last"], "mg/(hr*ng/mL)")
  # The urine group's own concentration units are irrelevant to a table that
  # does not stratify by group
  expect_equal(d_res$PPORRESU[d_res$PPTESTCD %in% "auclast"], "hr*ng/mL")
  # The reference columns are still on the results; the join simply ignores them
  expect_equal(d_res$PCSPEC_ref[d_res$PPTESTCD %in% "clr.last"], "plasma")
})

# The reference columns are extra result columns that every reporting path
# ignores
test_that("summary() and the CDISC output ignore the reference group columns", {
  res <- pk.nca(o_data_units_sec("ng/mL", auto_convert_units = FALSE))
  d_summary <- as.data.frame(summary(res))
  expect_false(any(grepl("_ref$", names(d_summary))))
  # The summary heads each column with the parameter's pretty name and units,
  # which for a secondary parameter are the composed ones
  clr_column <- "Renal clearance (based on AUClast) (mg/(hr*ng/mL))"
  expect_true(clr_column %in% names(d_summary))
  expect_equal(d_summary[[clr_column]][d_summary$PCSPEC %in% "urine"], "2.43")
  d_cdisc <- as.data.frame(res, out_format = "cdisc")
  expect_true("RENALCL" %in% d_cdisc$PPTESTCD)
  d_requested <- as.data.frame(res, filter_requested = TRUE)
  expect_equal(sort(unique(d_requested$PPTESTCD)), c("ae", "auclast", "clr.last"))
  # The wide layout gives one row per interval, so the reference group cannot be
  # a row key there:  the urine collection's amount and clearance share a row
  d_wide <- as.data.frame(res, out_format = "wide")
  expect_false(any(grepl("_ref$", names(d_wide))))
  expect_equal(nrow(d_wide), 2L)
  mask_urine <- d_wide$PCSPEC %in% "urine"
  expect_equal(d_wide[["ae (mg)"]][mask_urine], 350)
  expect_equal(d_wide[["clr.last (mg/(hr*ng/mL))"]][mask_urine], 350/144)
})

# 6.1-4: the factor between two unit strings, or NA when there is not one
test_that("pknca_unit_reconcile_factor() converts what it can and refuses the rest", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_equal(pknca_unit_reconcile_factor("ng/mL", "mg/L"), 0.001)
  expect_equal(pknca_unit_reconcile_factor("hr*ng/mL", "hr*mg/L"), 0.001)
  expect_equal(pknca_unit_reconcile_factor("mg/L", "ng/mL"), 1000)
  # Identical units need no conversion, and are answered without the units package
  expect_equal(pknca_unit_reconcile_factor("hr*ng/mL", "hr*ng/mL"), 1)
  # A unit udunits does not know
  expect_equal(pknca_unit_reconcile_factor("hr*IU/mL", "hr*mg/L"), NA_real_)
  # Two units it knows, of different dimensions
  expect_equal(pknca_unit_reconcile_factor("mg", "hr*mg/L"), NA_real_)
  # A units table that cannot answer gives NA rather than an error
  expect_equal(pknca_unit_reconcile_factor(NA_character_, "mg"), NA_real_)
  expect_equal(pknca_unit_reconcile_factor("mg", NA_character_), NA_real_)
  expect_equal(pknca_unit_reconcile_factor(character(0), "mg"), NA_real_)
})

# 18: a linked secondary parameter is summarized like any other
test_that("summary() reports the secondary parameter on its requesting row", {
  res <- pk.nca(o_data_sec)
  d_summary <- as.data.frame(summary(res))
  expect_true("clr.last" %in% names(d_summary))
  value_urine <- d_summary$clr.last[d_summary$PCSPEC %in% "urine"]
  expect_equal(value_urine, "2.43")
  expect_false(value_urine %in% c("NC", "."))
})

# 19: sparse data cannot yet supply a cross-interval reference
test_that("secondary parameters abort with sparse data", {
  d_sparse <-
    data.frame(
      id = rep(1:6, each = 2),
      time = rep(c(1, 4), 6),
      conc = c(1.4, 0.8, 1.6, 0.9, 1.2, 0.7, 1.5, 0.85, 1.3, 0.75, 1.45, 0.82),
      vol = 100
    )
  o_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE, volume = "vol")
  intervals_sparse <-
    data.frame(
      start = 0, end = 8,
      interval_id = c("sp1", NA),
      auclast = c(TRUE, FALSE),
      ae = c(FALSE, TRUE),
      clr.last = c(FALSE, TRUE),
      clr.last_ref = c(NA, "sp1")
    )
  o_data_sparse <- PKNCAdata(o_sparse, intervals = intervals_sparse)
  expect_error(
    pk.nca(o_data_sparse),
    class = "pknca_error_secondary_sparse_unsupported"
  )
})

pknca_test_secondary_fun <- function(other, reference) {
  other / reference
}

# A malformed secondary registration is reported when the parameter is used
test_that("secondary_param_info() rejects registrations it cannot calculate", {
  local_interval_cols()
  fn_name <- "pknca_test_secondary_fun_"
  local_global_fun(fn_name, pknca_test_secondary_fun)
  # A formal that is neither in formalsmap nor a parameter name
  add.interval.col(
    "pknca_test_secondary_col_",
    FUN = fn_name,
    unit_type = "fraction",
    pretty_name = "Test: secondary registration",
    desc = "Coverage test for registration checks",
    formalsmap = list(reference = pknca_ref("cmax")),
    depends = "cmax"
  )
  expect_error(
    PKNCA:::secondary_param_info("pknca_test_secondary_col_"),
    class = "pknca_error_secondary_registration",
    regexp = "other"
  )
  # A pknca_ref() target that is not a registered parameter
  add.interval.col(
    "pknca_test_secondary_col_",
    FUN = fn_name,
    unit_type = "fraction",
    pretty_name = "Test: secondary registration",
    desc = "Coverage test for registration checks",
    formalsmap = list(other = "cmax", reference = pknca_ref("nosuchparam")),
    depends = "cmax"
  )
  expect_error(
    PKNCA:::secondary_param_info("pknca_test_secondary_col_"),
    class = "pknca_error_secondary_target_unregistered",
    regexp = "nosuchparam"
  )
  # An own-interval argument that is not listed in `depends`
  add.interval.col(
    "pknca_test_secondary_col_",
    FUN = fn_name,
    unit_type = "fraction",
    pretty_name = "Test: secondary registration",
    desc = "Coverage test for registration checks",
    formalsmap = list(other = "cmax", reference = pknca_ref("cmax"))
  )
  expect_error(
    PKNCA:::secondary_param_info("pknca_test_secondary_col_"),
    class = "pknca_error_secondary_registration",
    regexp = "depends"
  )
})

# The own-side wording of the missing-value error (defensive in the engine,
# where `depends` guarantees the interval's own value for an explicit link)
test_that("stop_secondary_value_missing() names the interval a value is missing from", {
  err_home <-
    expect_error(
      PKNCA:::stop_secondary_value_missing(
        "clr.last", "ae", "plasma024", data.frame(subject = 1), side = "own"
      ),
      class = "pknca_error_secondary_ref_value_missing"
    )
  expect_match(conditionMessage(err_home), "from this interval", fixed = TRUE)
  expect_false(grepl("plasma024", conditionMessage(err_home), fixed = TRUE))
})

# Duplicate requesting rows make the own-side lookup ambiguous, not silently doubled
test_that("a duplicated requesting interval row is an ambiguity error", {
  intervals_requesting_dup <- rbind(intervals_sec, intervals_sec[2, ])
  o_data_dup <-
    PKNCAdata(o_conc_sec, intervals = intervals_requesting_dup, options = list(auc.method = "linear"))
  expect_error(
    pk.nca(o_data_dup),
    class = "pknca_error_secondary_ambiguous_reference"
  )
})

# A requesting interval with no data produces no secondary row and no error; the
# per-interval no-data warning is the only signal
test_that("a linked interval without data is skipped like any other empty interval", {
  d_flat <- data.frame(time = c(0, 6, 12), conc = c(2, 1, 0.5), vol = c(100, 150, 200))
  o_flat <- PKNCAconc(d_flat, conc~time, volume = "vol")
  intervals_nodata <-
    data.frame(
      start = c(0, 30), end = c(12, 40),
      interval_id = c("early", NA),
      auclast = c(TRUE, FALSE),
      ae = c(FALSE, TRUE),
      clr.last = c(FALSE, TRUE),
      clr.last_ref = c(NA, "early")
    )
  o_data_nodata <-
    PKNCAdata(o_flat, intervals = intervals_nodata, options = list(auc.method = "linear"))
  expect_warning(
    res <- pk.nca(o_data_nodata),
    class = "pknca_warning_no_data_for_interval"
  )
  d_res <- as.data.frame(res)
  expect_false("clr.last" %in% d_res$PPTESTCD)
  expect_true("auclast" %in% d_res$PPTESTCD)
})

# Removing a secondary parameter also removes its reference pointer, so the
# edited intervals still validate
test_that("interval_remove_param() clears the pointer of a removed secondary parameter", {
  edited <- interval_remove_param(intervals_sec, param = "clr.last")
  expect_false(any(vapply(X = edited$clr.last, FUN = isTRUE, FUN.VALUE = TRUE)))
  expect_identical(edited$clr.last_ref, rep(NA_character_, nrow(edited)))
  expect_no_error(check.interval.specification(edited))
  # Removing an unrelated parameter leaves the linkage alone
  kept <- interval_remove_param(intervals_sec, param = "ae")
  expect_identical(kept$clr.last_ref, intervals_sec$clr.last_ref)
  expect_no_error(check.interval.specification(kept))
})

# The authoring API, the ratio parameters, and the bioavailability bases ------

# The hero-table intervals without the linkage that interval_add_secondary()
# writes
intervals_sec_bare <-
  data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 24,
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE)
  )

# The crossover fixture of PR 1 test 9, with `auc.method = "linear"` so that the
# trapezoids are hand-computable:
#   auclast(ref)  = (0+10)/2*1 + (10+8)/2*1 + (8+5)/2*2 + (5+2)/2*4 = 41
#   auclast(test) = (0+6)/2*1  + (6+5)/2*1  + (5+3)/2*2 + (3+1)/2*4 = 24.5
d_conc_cross <-
  data.frame(
    treatment = rep(c("ref", "test"), each = 5),
    subject = 1,
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 10, 8, 5, 2, 0, 6, 5, 3, 1)
  )
d_dose_cross <-
  data.frame(treatment = c("ref", "test"), subject = 1, time = 0, dose = c(100, 50))
o_conc_cross <- PKNCAconc(d_conc_cross, conc~time|treatment+subject)
o_dose_cross <- PKNCAdose(d_dose_cross, dose~time|treatment+subject)

# The parameters PR 2 registers
new_secondary_params <-
  c(
    paste0(
      "ratio.",
      c("cmax", "auclast", "aucinf.obs", "aucinf.pred", "aucint.last", "aucint.all")
    ),
    "f.inf.pred", "f.last", "f.int.last", "f.int.all", "f.int.inf.obs", "f.int.inf.pred"
  )

# 4.4.1: the ratio calculation itself
test_that("pk.calc.ratio() divides the test value by the reference value", {
  expect_equal(pk.calc.ratio(10, 20), 0.5)
  expect_equal(pk.calc.ratio(3, 1.5), 2)
  # A ratio to a reference that is not above zero is not interpretable
  expect_equal(pk.calc.ratio(10, 0), structure(NA_real_, exclude = "The reference is zero or negative"))
  expect_equal(pk.calc.ratio(10, -5), structure(NA_real_, exclude = "The reference is zero or negative"))
  # A longer result has no reason, which would also describe its values
  expect_equal(pk.calc.ratio(c(10, 10), c(0, 5)), c(NA, 2))
  expect_equal(pk.calc.ratio(10, NA_real_), NA_real_)
  expect_equal(pk.calc.ratio(NA_real_, 20), NA_real_)
})

# 4.4.2: the helper writes the hand-written specification
test_that("interval_add_secondary() writes the linkage of the hand-written intervals", {
  expected <- intervals_sec
  expected$interval_id <- c("ref1", NA)
  expected$clr.last_ref <- c(NA, "ref1")
  expect_equal(
    interval_add_secondary(
      intervals_sec_bare, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
    ),
    check.interval.specification(expected)
  )
  # A named list is coerced for convenience
  expect_equal(
    interval_add_secondary(
      intervals_sec_bare, param = "clr.last", reference = list(PCSPEC = "plasma")
    ),
    check.interval.specification(expected)
  )
  # Linking what is already linked the same way changes nothing
  expect_equal(
    interval_add_secondary(
      check.interval.specification(expected), param = "clr.last",
      reference = data.frame(PCSPEC = "plasma")
    ),
    check.interval.specification(expected)
  )
  # ... and the PKNCAdata method edits the object's own intervals
  o_data_bare <-
    PKNCAdata(o_conc_sec, intervals = intervals_sec_bare, options = list(auc.method = "linear"))
  o_data_linked <-
    interval_add_secondary(
      o_data_bare, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
    )
  expect_s3_class(o_data_linked, "PKNCAdata")
  expect_equal(o_data_linked$intervals, check.interval.specification(expected))
  d_res <- as.data.frame(pk.nca(o_data_linked))
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
})

# 4.4.3: a named identifier reproduces the hand-written fixture exactly
test_that("interval_add_secondary() uses the requested interval_id", {
  expect_equal(
    interval_add_secondary(
      intervals_sec_bare, param = "clr.last", reference = data.frame(PCSPEC = "plasma"),
      ref_id = "plasma024"
    ),
    check.interval.specification(intervals_sec)
  )
})

# 4.4.4: a reference interval that does not exist yet is created
test_that("interval_add_secondary() creates the reference interval it needs", {
  intervals_urine <- data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE)
  expect_message(
    intervals_created <-
      interval_add_secondary(
        intervals_urine, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
      ),
    class = "pknca_message_secondary_created_interval"
  )
  expect_equal(nrow(intervals_created), 2L)
  expect_equal(intervals_created$PCSPEC, c("urine", "plasma"))
  expect_equal(intervals_created$interval_id, c(NA, "ref1"))
  expect_equal(intervals_created$clr.last_ref, c("ref1", NA))
  # The created interval calculates the source parameter and nothing else
  expect_equal(intervals_created$auclast, c(FALSE, TRUE))
  expect_equal(intervals_created$ae, c(TRUE, FALSE))
  expect_equal(intervals_created$clr.last, c(TRUE, FALSE))
  o_data_created <-
    PKNCAdata(o_conc_sec, intervals = intervals_created, options = list(auc.method = "linear"))
  d_res <- as.data.frame(pk.nca(o_data_created))
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
})

# Each interval keeps its own reference, so a created reference follows the
# times of the interval that needs it
test_that("interval_add_secondary() creates one reference per test interval", {
  intervals_windows <- data.frame(PCSPEC = "urine", start = c(0, 24), end = c(24, 48), ae = TRUE)
  expect_message(
    intervals_linked <-
      interval_add_secondary(
        intervals_windows, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
      ),
    class = "pknca_message_secondary_created_interval"
  )
  expect_equal(nrow(intervals_linked), 4L)
  expect_equal(intervals_linked$PCSPEC, c("urine", "urine", "plasma", "plasma"))
  expect_equal(intervals_linked$start, c(0, 24, 0, 24))
  expect_equal(intervals_linked$interval_id, c(NA, NA, "ref1", "ref2"))
  expect_equal(intervals_linked$clr.last_ref, c("ref1", "ref2", NA, NA))
})

# Automatically generated intervals have one row per subject and dosing
# interval, so `reference = data.frame(start = 0, end = 12)` matches one row per
# subject; each subject's later interval must take its own subject's reference,
# since the calculation reads the group values of the row it points at.
#   linear auclast, subject 1:  0-12 = (0+10)/2*2 + (10+2)/2*10 = 70
#                               12-24 = (2+12)/2*2 + (12+4)/2*10 = 94
#   subject 2:                  0-12 = (0+20)/2*2 + (20+2)/2*10 = 130
test_that("interval_add_secondary() links generated per-subject intervals to their own subject", {
  d_conc_md <-
    data.frame(
      subject = rep(1:2, each = 5),
      time = rep(c(0, 2, 12, 14, 24), 2),
      conc = c(0, 10, 2, 12, 4, 0, 20, 2, 12, 4)
    )
  d_dose_md <- data.frame(subject = rep(1:2, each = 2), time = rep(c(0, 12), 2), dose = 1)
  o_data_md <-
    PKNCAdata(
      PKNCAconc(d_conc_md, conc~time|subject), PKNCAdose(d_dose_md, dose~time|subject),
      options = list(auc.method = "linear")
    )
  # The generated intervals are a tibble without an `interval_id` column
  expect_s3_class(o_data_md$intervals, "tbl_df")
  expect_false("interval_id" %in% names(o_data_md$intervals))
  expect_no_warning(
    o_data_linked <-
      interval_add_secondary(
        o_data_md, param = "ratio.auclast", reference = data.frame(start = 0, end = 12)
      )
  )
  expect_equal(o_data_linked$intervals$subject, c(1L, 1L, 2L, 2L))
  expect_equal(o_data_linked$intervals$start, c(0, 12, 0, 12))
  expect_equal(o_data_linked$intervals$interval_id, c("ref1", NA, "ref2", NA))
  expect_equal(o_data_linked$intervals$ratio.auclast_ref, c(NA, "ref1", NA, "ref2"))
  expect_equal(o_data_linked$intervals$ratio.auclast, c(FALSE, TRUE, FALSE, TRUE))
  d_res <- suppressWarnings(as.data.frame(pk.nca(o_data_linked)))
  d_ratio <- d_res[d_res$PPTESTCD %in% "ratio.auclast", ]
  expect_equal(d_ratio$subject, 1:2)
  expect_equal(d_ratio$PPORRES, c(94/70, 94/130))
})

# A group column named in `ref_vary` may differ between the interval and its
# reference, so it does not take part in choosing among the reference rows:  in
# this crossover subject 1 received the reference in period 1 and subject 2 in
# period 2, and each test profile takes its own subject's reference.
test_that("interval_add_secondary() picks the subject's own reference across varying groups", {
  d_conc_xo <-
    data.frame(
      subject = rep(1:2, each = 6),
      period = rep(rep(1:2, each = 3), 2),
      treatment = c(rep(c("ref", "test"), each = 3), rep(c("test", "ref"), each = 3)),
      time = 0:2,
      conc = c(0, 10, 5, 0, 6, 3, 0, 9, 4, 0, 20, 8)
    )
  d_dose_xo <- unique(d_conc_xo[, c("subject", "period", "treatment")])
  d_dose_xo$time <- 0
  d_dose_xo$dose <- 1
  o_data_xo <-
    PKNCAdata(
      PKNCAconc(d_conc_xo, conc~time|treatment+period+subject),
      PKNCAdose(d_dose_xo, dose~time|treatment+period+subject),
      intervals =
        data.frame(
          subject = c(1, 1, 2, 2), period = c(1, 2, 1, 2),
          treatment = c("ref", "test", "test", "ref"),
          start = 0, end = Inf, cmax = TRUE
        )
    )
  o_data_linked <-
    interval_add_secondary(
      o_data_xo, param = "ratio.cmax", reference = data.frame(treatment = "ref"),
      ref_vary = "period"
    )
  expect_equal(o_data_linked$intervals$interval_id, c("ref1", NA, NA, "ref2"))
  expect_equal(o_data_linked$intervals$ratio.cmax_ref, c(NA, "ref1", "ref2", NA))
  d_res <- as.data.frame(pk.nca(o_data_linked))
  d_ratio <- d_res[d_res$PPTESTCD %in% "ratio.cmax", ]
  expect_equal(d_ratio$subject, c(1, 2))
  expect_equal(d_ratio$PPORRES, c(6/10, 9/20))
})

# A created reference row is a new interval:  it carries the columns of the
# intervals it was built from but none of their bookkeeping
test_that("a created reference interval takes no identifier or imputation of its own", {
  intervals_ids <-
    data.frame(
      PCSPEC = "urine", start = 0, end = 24, interval_id = "urine024",
      impute = "start_conc0", note = "collection", ae = TRUE
    )
  expect_message(
    intervals_created <-
      interval_add_secondary(
        intervals_ids, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
      ),
    class = "pknca_message_secondary_created_interval"
  )
  expect_equal(intervals_created$interval_id, c("urine024", "ref1"))
  expect_equal(intervals_created$clr.last_ref, c("ref1", NA))
  # The whole-dataset imputation applies to the created row instead
  expect_equal(intervals_created$impute, c("start_conc0", NA))
  # A column of the user's own describes the interval, so it is carried over
  expect_equal(intervals_created$note, c("collection", "collection"))
})

# 4.4.5: every way the specification can be unusable
test_that("interval_add_secondary() rejects what it cannot link", {
  # A parameter that does not need a second profile
  expect_error(
    interval_add_secondary(
      intervals_sec_bare, param = "cmax", reference = data.frame(PCSPEC = "plasma")
    ),
    class = "pknca_error_secondary_not_secondary_param",
    regexp = "interval_add_param"
  )
  # Without `reference` the finder derives one, and here it cannot: the plasma
  # row is a test row and no profile can be its reference
  expect_error(
    interval_add_secondary(intervals_sec_bare, param = "clr.last"),
    class = "pknca_error_secondary_needs_ref",
    regexp = "target_groups"
  )
  # A reference column that is not part of the intervals
  expect_error(
    interval_add_secondary(
      intervals_sec_bare, param = "clr.last", reference = data.frame(nosuchcolumn = "plasma")
    ),
    class = "pknca_error_interval_target_groups_cols",
    regexp = "nosuchcolumn"
  )
  # ... including a parameter request column, which does not identify an
  # interval
  expect_error(
    interval_add_secondary(
      intervals_sec_bare, param = "clr.last", reference = data.frame(auclast = TRUE)
    ),
    class = "pknca_error_interval_target_groups_cols"
  )
  # An interval that already names a different reference is left alone
  intervals_pointed <-
    data.frame(
      PCSPEC = c("plasma", "serum", "urine"),
      start = 0, end = 24,
      interval_id = c("plasma024", "serum024", NA),
      auclast = c(TRUE, TRUE, FALSE),
      ae = c(FALSE, FALSE, TRUE),
      clr.last = c(FALSE, FALSE, TRUE),
      clr.last_ref = c(NA, NA, "serum024")
    )
  expect_warning(
    intervals_kept <-
      interval_add_secondary(
        intervals_pointed, param = "clr.last", reference = data.frame(PCSPEC = "plasma"),
        target_groups = data.frame(PCSPEC = "urine")
      ),
    class = "pknca_warning_secondary_ref_exists"
  )
  expect_equal(intervals_kept$clr.last_ref, c(NA, NA, "serum024"))
  # More than one reference interval and no way to choose between them
  intervals_two_plasma <-
    data.frame(
      PCSPEC = c("plasma", "plasma", "urine"),
      start = c(0, 24, 0), end = c(24, 48, 48),
      auclast = c(TRUE, TRUE, FALSE),
      ae = c(FALSE, FALSE, TRUE)
    )
  expect_error(
    interval_add_secondary(
      intervals_two_plasma, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
    ),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "start"
  )
  # ... and `ref_id` names exactly one of them, so it cannot be used either
  expect_error(
    interval_add_secondary(
      intervals_two_plasma, param = "clr.last", reference = data.frame(PCSPEC = "plasma"),
      ref_id = "plasma"
    ),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "ref_id"
  )
  # Nothing is left to calculate the parameter on
  expect_warning(
    intervals_unchanged <-
      interval_add_secondary(
        intervals_sec_bare, param = "clr.last", reference = data.frame(PCSPEC = "plasma"),
        target_groups = data.frame(PCSPEC = "nothing")
      ),
    class = "pknca_warning_interval_no_target_rows"
  )
  expect_identical(intervals_unchanged, intervals_sec_bare)
})

# Two intervals sharing a window and groups are told apart only by their
# interval_id, which a single `ref_id` cannot do.
intervals_shared_window <- function(ids, last = "ss") {
  data.frame(
    interval_id = c(ids, last),
    start = c(rep(0, length(ids)), 144), end = c(rep(24, length(ids)), 168),
    cmax = TRUE
  )
}
add_ratio_cmax <- function(intervals, ...) {
  interval_add_secondary(
    intervals, param = "ratio.cmax",
    reference = data.frame(start = 0, end = 24),
    target_groups = data.frame(start = 144, end = 168), ...
  )
}

test_that("interval_add_secondary() will not merge intervals under one ref_id", {
  # The reference rows carry two different interval_ids
  expect_error(
    add_ratio_cmax(intervals_shared_window(c("a", "b")), ref_id = "a"),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "'a', 'b'"
  )
  # ... of any comparable class
  intervals_factor_ids <- intervals_shared_window(c("a", "b"))
  intervals_factor_ids$interval_id <- factor(intervals_factor_ids$interval_id)
  expect_error(
    add_ratio_cmax(intervals_factor_ids, ref_id = "a"),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "'a', 'b'"
  )
  expect_error(
    add_ratio_cmax(intervals_shared_window(c(1, 2), last = 5), ref_id = 1),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "'1', '2'"
  )
  # A blank identifier is an identifier like any other
  expect_error(
    add_ratio_cmax(intervals_shared_window(c("", "a")), ref_id = "a"),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "'', 'a'"
  )
  # Missing identifiers are not counted among the ones found
  expect_error(
    add_ratio_cmax(intervals_shared_window(c("a", NA, "b")), ref_id = "a"),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "'a', 'b'"
  )
  # Every identifier is named, in the order the rows give them
  expect_error(
    add_ratio_cmax(intervals_shared_window(c("c", "a", "b")), ref_id = "a"),
    class = "pknca_error_secondary_ref_ambiguous_spec",
    regexp = "('c', 'a', 'b')",
    fixed = TRUE
  )
  # Without ref_id the existing identifiers are kept, so nothing is merged
  expect_equal(
    add_ratio_cmax(intervals_shared_window(c("a", "b")))$interval_id,
    c("a", "b", "ss")
  )
})

test_that("interval_add_secondary() gives one reference interval the ref_id", {
  # One existing identifier, repeated on the rows of one (split) interval
  expect_equal(
    add_ratio_cmax(intervals_shared_window(c("a", "a")), ref_id = "a")$interval_id,
    c("a", "a", "ss")
  )
  # Rows without an identifier join the one identifier the other rows have
  # (a single interval spanning several rows), as they do without ref_id
  with_blank <- add_ratio_cmax(intervals_shared_window(c("a", NA)), ref_id = "a")
  expect_equal(with_blank$interval_id, c("a", "a", "ss"))
  expect_equal(with_blank$ratio.cmax_ref, c(NA, NA, "a"))
  expect_equal(
    add_ratio_cmax(intervals_shared_window(c("a", NA)))$interval_id,
    c("a", "a", "ss")
  )
  # No reference row has an identifier yet
  no_ids <- add_ratio_cmax(intervals_shared_window(c(NA, NA)), ref_id = "a")
  expect_equal(no_ids$interval_id, c("a", "a", "ss"))
  expect_equal(no_ids$ratio.cmax_ref, c(NA, NA, "a"))
  # One identifier on every row, the target row included, names one interval
  # with two windows, with or without a ref_id
  expect_error(
    add_ratio_cmax(intervals_shared_window(c("a", "a"), last = "a"), ref_id = "a"),
    class = "pknca_error_secondary_id_conflict",
    regexp = "'a'"
  )
  expect_error(
    add_ratio_cmax(intervals_shared_window(c("a", "a"), last = "a")),
    class = "pknca_error_secondary_id_conflict",
    regexp = "'a'"
  )
  # A different ref_id renames the reference interval ...
  expect_equal(
    add_ratio_cmax(intervals_shared_window(c("a", NA)), ref_id = "z")$interval_id,
    c("z", "z", "ss")
  )
  # ... which another interval's pointer to the old identifier cannot survive
  intervals_pointed <-
    data.frame(
      interval_id = c("a", "t2", "ss"),
      start = c(0, 48, 144), end = c(24, 72, 168), cmax = TRUE,
      ratio.cmax = c(FALSE, TRUE, FALSE), ratio.cmax_ref = c(NA, "a", NA)
    )
  expect_error(
    add_ratio_cmax(intervals_pointed, ref_id = "z"),
    class = "pknca_error_secondary_ref_unknown",
    regexp = "ratio.cmax_ref"
  )
  # ... and a ref_id that another interval already has would merge the two
  expect_error(
    add_ratio_cmax(intervals_shared_window("a"), ref_id = "ss"),
    class = "pknca_error_secondary_id_conflict",
    regexp = "ss"
  )
})

# Identifiers may be of any comparable class, so a generated one has to match
# what the intervals already use
test_that("interval_add_secondary() generates ids matching the existing class", {
  intervals_numeric <- intervals_sec_bare
  intervals_numeric$interval_id <- c(7, NA)
  expect_equal(
    interval_add_secondary(
      intervals_numeric, param = "clr.last", reference = data.frame(PCSPEC = "urine")
    )$clr.last_ref,
    c(8, NA)
  )
  intervals_numeric_empty <- intervals_sec_bare
  intervals_numeric_empty$interval_id <- c(NA_real_, NA_real_)
  expect_equal(
    interval_add_secondary(
      intervals_numeric_empty, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
    )$interval_id,
    c(1, NA)
  )
  intervals_factor <- intervals_sec_bare
  intervals_factor$interval_id <- factor(c("ref1", NA), levels = "ref1")
  intervals_factor$auclast <- c(TRUE, TRUE)
  linked_factor <-
    interval_add_secondary(
      intervals_factor, param = "clr.last", reference = data.frame(PCSPEC = "urine")
    )
  expect_identical(levels(linked_factor$interval_id), c("ref1", "ref2"))
  expect_identical(
    linked_factor$clr.last_ref,
    factor(c("ref2", NA), levels = c("ref1", "ref2"))
  )
  # A generated level has to reach the pointer columns that already exist, or
  # the linkage columns stop being comparable
  intervals_factor_pointed <- intervals_factor
  intervals_factor_pointed$aucinf.obs <- c(TRUE, FALSE)
  intervals_factor_pointed$clr.inf.obs <- c(FALSE, TRUE)
  intervals_factor_pointed$clr.inf.obs_ref <- factor(c(NA, "ref1"), levels = "ref1")
  linked_both <-
    interval_add_secondary(
      intervals_factor_pointed, param = "clr.last", reference = data.frame(PCSPEC = "urine")
    )
  expect_identical(
    linked_both$clr.inf.obs_ref,
    factor(c(NA, "ref1"), levels = c("ref1", "ref2"))
  )
  expect_no_error(check.interval.specification(linked_both))
  # An unfilled logical column is not an identifier of any class yet
  intervals_unfilled <- intervals_sec_bare
  intervals_unfilled$interval_id <- NA
  intervals_unfilled$clr.last_ref <- NA
  intervals_linked_unfilled <-
    interval_add_secondary(
      intervals_unfilled, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
    )
  expect_equal(intervals_linked_unfilled$interval_id, c("ref1", NA))
  expect_equal(intervals_linked_unfilled$clr.last_ref, c(NA, "ref1"))
})

# 4.4.6: accumulation ratio across two dosing intervals
test_that("an accumulation ratio links the later interval to the first", {
  d_conc_acc <-
    data.frame(
      subject = 1,
      time = c(0, 6, 12, 24, 30, 36, 48),
      conc = c(0, 8, 5, 2, 12, 8, 3)
    )
  d_dose_acc <- data.frame(subject = 1, time = c(0, 24), dose = 100)
  o_conc_acc <- PKNCAconc(d_conc_acc, conc~time|subject)
  o_dose_acc <- PKNCAdose(d_dose_acc, dose~time|subject)
  intervals_acc <-
    interval_add_secondary(
      data.frame(start = c(0, 24), end = c(24, 48), aucint.last = TRUE),
      param = "ratio.aucint.last",
      reference = data.frame(start = 0, end = 24)
    )
  expect_equal(intervals_acc$interval_id, c("ref1", NA))
  expect_equal(intervals_acc$ratio.aucint.last, c(FALSE, TRUE))
  expect_equal(intervals_acc$ratio.aucint.last_ref, c(NA, "ref1"))
  o_data_acc <-
    PKNCAdata(
      o_conc_acc, o_dose_acc, intervals = intervals_acc,
      options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(pk.nca(o_data_acc))
  auc_first <- d_res$PPORRES[d_res$PPTESTCD %in% "aucint.last" & d_res$start %in% 0]
  auc_second <- d_res$PPORRES[d_res$PPTESTCD %in% "aucint.last" & d_res$start %in% 24]
  d_ratio <- d_res[d_res$PPTESTCD %in% "ratio.aucint.last", ]
  expect_equal(nrow(d_ratio), 1L)
  expect_equal(d_ratio$PPORRES, auc_second/auc_first)
  expect_equal(d_ratio$start, 24)
  # No group column differs, so only the reference times are reported
  expect_equal(d_ratio$PPANMETH, "Reference interval: 0-24")
  # ... and it is summarized on the interval that requested it
  d_summary <- as.data.frame(summary(pk.nca(o_data_acc)))
  expect_equal(d_summary$ratio.aucint.last, c(".", "1.60"))
})

# 4.4.7: metabolite ratio across an analyte group
test_that("a metabolite ratio links a metabolite to its parent", {
  d_conc_met <-
    data.frame(
      subject = 1,
      Analyte = rep(c("parent", "metabolite"), each = 5),
      time = rep(c(0, 1, 2, 4, 8), 2),
      conc = c(0, 10, 8, 5, 2, 0, 4, 3.5, 2, 0.8)
    )
  o_conc_met <- PKNCAconc(d_conc_met, conc~time|Analyte+subject)
  intervals_met <-
    interval_add_secondary(
      data.frame(
        Analyte = c("parent", "metabolite"), start = 0, end = Inf, aucinf.obs = TRUE
      ),
      param = "ratio.aucinf.obs",
      reference = data.frame(Analyte = "parent")
    )
  expect_equal(intervals_met$interval_id, c("ref1", NA))
  expect_equal(intervals_met$ratio.aucinf.obs_ref, c(NA, "ref1"))
  o_data_met <-
    PKNCAdata(o_conc_met, intervals = intervals_met, options = list(auc.method = "linear"))
  d_res <- as.data.frame(pk.nca(o_data_met))
  auc_of <- function(analyte) {
    d_res$PPORRES[d_res$PPTESTCD %in% "aucinf.obs" & d_res$Analyte %in% analyte]
  }
  d_ratio <- d_res[d_res$PPTESTCD %in% "ratio.aucinf.obs", ]
  expect_equal(nrow(d_ratio), 1L)
  expect_equal(d_ratio$Analyte, "metabolite")
  expect_equal(d_ratio$PPORRES, auc_of("metabolite")/auc_of("parent"))
  expect_equal(d_ratio$PPANMETH, "Reference interval: Analyte=parent, 0-Inf")
  # An exclusion on the parent AUC marks the ratio with the same reason
  d_conc_met_x <-
    rbind(
      data.frame(subject = 1, Analyte = "parent", time = c(0, 1, 2), conc = c(0, 10, 8)),
      data.frame(
        subject = 1, Analyte = "metabolite", time = c(0, 1, 2, 4, 8),
        conc = c(0, 4, 3.5, 2, 0.8)
      )
    )
  o_conc_met_x <- PKNCAconc(d_conc_met_x, conc~time|Analyte+subject)
  d_res_x <-
    as.data.frame(suppressWarnings(pk.nca(
      PKNCAdata(o_conc_met_x, intervals = intervals_met, options = list(auc.method = "linear"))
    )))
  exclude_parent <-
    d_res_x$exclude[d_res_x$PPTESTCD %in% "aucinf.obs" & d_res_x$Analyte %in% "parent"]
  expect_false(is.na(exclude_parent))
  expect_match(exclude_parent, "half-life")
  expect_equal(
    d_res_x$exclude[d_res_x$PPTESTCD %in% "ratio.aucinf.obs"],
    sprintf("Reference aucinf.obs (Analyte=parent, 0-Inf): %s", exclude_parent)
  )
  expect_true(is.na(d_res_x$PPORRES[d_res_x$PPTESTCD %in% "ratio.aucinf.obs"]))
})

# 4.4.8: bioavailability is the ratio of the dose-normalized AUCs
test_that("f.inf.obs equals the ratio of the dose-normalized AUCinf,obs", {
  intervals_f <-
    interval_add_secondary(
      data.frame(
        treatment = c("ref", "test"), start = 0, end = Inf,
        aucinf.obs = TRUE, aucinf.obs.dn = TRUE, totdose = TRUE
      ),
      param = "f.inf.obs", reference = data.frame(treatment = "ref")
    )
  o_data_f <-
    PKNCAdata(
      o_conc_cross, o_dose_cross, intervals = intervals_f,
      options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(pk.nca(o_data_f))
  dn_of <- function(trt) {
    d_res$PPORRES[d_res$PPTESTCD %in% "aucinf.obs.dn" & d_res$treatment %in% trt]
  }
  expect_equal(
    d_res$PPORRES[d_res$PPTESTCD %in% "f.inf.obs"],
    dn_of("test")/dn_of("ref")
  )
})

# 4.4.9: the AUC basis a bioavailability is built on is the user's choice
test_that("the bioavailability basis variants use their own AUC", {
  basis_of <-
    c(
      f.last = "auclast", f.inf.pred = "aucinf.pred",
      f.int.last = "aucint.last", f.int.all = "aucint.all",
      f.int.inf.obs = "aucint.inf.obs", f.int.inf.pred = "aucint.inf.pred"
    )
  intervals_basis <- data.frame(treatment = c("ref", "test"), start = 0, end = 12, totdose = TRUE)
  intervals_basis[unname(basis_of)] <- TRUE
  for (current_param in names(basis_of)) {
    intervals_basis <-
      interval_add_secondary(
        intervals_basis, param = current_param, reference = data.frame(treatment = "ref")
      )
  }
  # One reference interval serves every link
  expect_equal(intervals_basis$interval_id, c("ref1", NA))
  for (current_param in names(basis_of)) {
    expect_equal(
      intervals_basis[[paste0(current_param, "_ref")]], c(NA, "ref1"),
      info = current_param
    )
  }
  # Every basis in one interval mixes bases on purpose
  expect_warning(
    o_data_basis <-
      PKNCAdata(
        o_conc_cross, o_dose_cross, intervals = intervals_basis,
        options = list(auc.method = "linear")
      ),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_warning(d_res <- as.data.frame(pk.nca(o_data_basis)), class = "pknca_warning_interval_inconsistent_parameters")
  value_of <- function(param, trt) {
    d_res$PPORRES[d_res$PPTESTCD %in% param & d_res$treatment %in% trt]
  }
  # The hand-computed trapezoids and the given doses
  expect_equal(value_of("auclast", "ref"), 41)
  expect_equal(value_of("auclast", "test"), 24.5)
  expect_equal(c(value_of("totdose", "ref"), value_of("totdose", "test")), c(100, 50))
  expect_equal(value_of("f.last", "test"), (24.5/50)/(41/100))
  expect_equal(length(value_of("f.last", "ref")), 0L)
  for (current_param in names(basis_of)) {
    expect_equal(
      value_of(current_param, "test"),
      (value_of(basis_of[[current_param]], "test")/50) /
        (value_of(basis_of[[current_param]], "ref")/100),
      info = current_param
    )
  }
})

# Each ratio compares the parameter it is named for, and no other
test_that("every ratio parameter divides its own basis", {
  ratio_bases <-
    c("cmax", "auclast", "aucinf.obs", "aucinf.pred", "aucint.last", "aucint.all")
  intervals_ratio <- data.frame(treatment = c("ref", "test"), start = 0, end = 12)
  intervals_ratio[ratio_bases] <- TRUE
  for (current_basis in ratio_bases) {
    intervals_ratio <-
      interval_add_secondary(
        intervals_ratio, param = paste0("ratio.", current_basis),
        reference = data.frame(treatment = "ref")
      )
  }
  # Every basis in one interval mixes bases on purpose
  expect_warning(
    o_data_ratio <-
      PKNCAdata(
        o_conc_cross, o_dose_cross, intervals = intervals_ratio,
        options = list(auc.method = "linear")
      ),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_warning(d_res <- as.data.frame(pk.nca(o_data_ratio)), class = "pknca_warning_interval_inconsistent_parameters")
  value_of <- function(param, trt) {
    d_res$PPORRES[d_res$PPTESTCD %in% param & d_res$treatment %in% trt]
  }
  # Cmax is 10 and 6, so the ratio is exactly 0.6
  expect_equal(value_of("ratio.cmax", "test"), 0.6)
  for (current_basis in ratio_bases) {
    expect_equal(
      value_of(paste0("ratio.", current_basis), "test"),
      value_of(current_basis, "test")/value_of(current_basis, "ref"),
      info = current_basis
    )
    # The ratio is reported on the interval that requested it, not the reference
    expect_equal(
      length(value_of(paste0("ratio.", current_basis), "ref")), 0L,
      info = current_basis
    )
  }
})

# 4.4.10: the new parameters are summarized like the ratios they are
test_that("the ratio and bioavailability variants are summarized geometrically", {
  summary_settings <- PKNCA.set.summary()
  for (current_param in new_secondary_params) {
    expect_equal(
      summary_settings[[current_param]]$description,
      "geometric mean and geometric coefficient of variation",
      info = current_param
    )
    # Compared by behavior rather than function identity, which coverage
    # instrumentation would break; the values distinguish the geometric mean
    # and CV from their arithmetic counterparts and from the median
    expect_equal(
      summary_settings[[current_param]]$point(c(1, 4, 32)),
      business.geomean(c(1, 4, 32)),
      info = current_param
    )
    expect_equal(
      summary_settings[[current_param]]$spread(c(1, 4, 32)),
      business.geocv(c(1, 4, 32)),
      info = current_param
    )
  }
})

# 4.4.11: SDTM allows 40 characters for a parameter description
test_that("the new parameter descriptions fit in an SDTM submission", {
  all_intervals <- get.interval.cols()
  for (current_param in new_secondary_params) {
    expect_lte(nchar(all_intervals[[current_param]]$desc), 40, label = current_param)
  }
})

# A created spot-sample reference spans the excreta collections whole:  a
# collection beginning inside the interval contributes its full amount, so the
# paired plasma AUC must cover its full duration
test_that("a created reference interval spans the collections' durations", {
  d_conc_span <- data.frame(
    subject = 1,
    PCSPEC = rep(c("plasma", "urine"), times = c(4, 2)),
    time = c(0, 12, 24, 36, 0, 12),
    conc = c(10, 6, 4, 2, 2, 1),
    vol  = c(NA, NA, NA, NA, 100, 150),
    dur  = c(0, 0, 0, 0, 12, 24)
  )
  o_conc_span <-
    PKNCAconc(d_conc_span, conc~time|PCSPEC+subject, volume = "vol", duration = "dur")
  intervals_span <- data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE)
  o_data_span <-
    PKNCAdata(o_conc_span, intervals = intervals_span, options = list(auc.method = "linear"))
  expect_message(
    o_data_linked <-
      interval_add_secondary(
        o_data_span, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
      ),
    class = "pknca_message_secondary_created_interval"
  )
  created <- o_data_linked$intervals[o_data_linked$intervals$PCSPEC %in% "plasma", ]
  # The last collection begins at 12 and runs 24 more: the reference reaches 36
  expect_equal(created$start, 0)
  expect_equal(created$end, 36)
  d_res <- as.data.frame(pk.nca(o_data_linked))
  # auclast(0-36) = (10+6)/2*12 + (6+4)/2*12 + (4+2)/2*12 = 192; ae = 350
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 192)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/192)
  # The wider reference still serves the narrower test interval
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "clr.last"],
    "Reference interval: PCSPEC=plasma, 0-36"
  )

  # The data.frame method has no concentration data, so the created interval
  # copies the test interval's times unchanged
  intervals_df <-
    suppressMessages(
      interval_add_secondary(
        intervals_span, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
      )
    )
  expect_equal(intervals_df$end[intervals_df$PCSPEC %in% "plasma"], 24)

  # An explicit `end` in `reference` overrides the extension
  o_data_explicit <-
    suppressMessages(
      interval_add_secondary(
        o_data_span, param = "clr.last",
        reference = data.frame(PCSPEC = "plasma", end = 48)
      )
    )
  expect_equal(
    o_data_explicit$intervals$end[o_data_explicit$intervals$PCSPEC %in% "plasma"],
    48
  )
})

# Several created references are told apart by covering their test intervals
test_that("collection-spanning references link to the intervals they cover", {
  d_conc_two <- data.frame(
    subject = 1,
    PCSPEC = rep(c("plasma", "urine"), times = c(6, 4)),
    time = c(0, 12, 24, 36, 48, 60, 0, 12, 24, 36),
    conc = c(10, 6, 4, 2, 1, 0.5, 2, 1, 1.5, 0.8),
    vol  = c(rep(NA, 6), 100, 150, 120, 130),
    dur  = c(rep(0, 6), 12, 24, 12, 24)
  )
  o_conc_two <-
    PKNCAconc(d_conc_two, conc~time|PCSPEC+subject, volume = "vol", duration = "dur")
  intervals_two <- data.frame(PCSPEC = "urine", start = c(0, 24), end = c(24, 48), ae = TRUE)
  o_data_two <-
    PKNCAdata(o_conc_two, intervals = intervals_two, options = list(auc.method = "linear"))
  o_data_linked <-
    suppressMessages(
      interval_add_secondary(
        o_data_two, param = "clr.last", reference = data.frame(PCSPEC = "plasma")
      )
    )
  linked <- o_data_linked$intervals
  plasma_rows <- linked[linked$PCSPEC %in% "plasma", ]
  expect_equal(plasma_rows$end[order(plasma_rows$start)], c(36, 60))
  urine_rows <- linked[linked$PCSPEC %in% "urine", ]
  # Each urine interval points at the reference that covers it
  expect_equal(
    urine_rows$clr.last_ref[order(urine_rows$start)],
    plasma_rows$interval_id[order(plasma_rows$start)]
  )
  expect_no_error(pk.nca(o_data_linked))
})

# Generating an identifier on factor linkage columns appends a level, and
# every linkage column ends up sharing the grown level set with its existing
# values untouched
test_that("generating a factor identifier keeps every linkage column comparable", {
  intervals_factor <- data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 24,
    interval_id = factor(c("plasma024", NA), levels = "plasma024"),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    clr.last_ref = factor(c(NA, "plasma024"), levels = "plasma024")
  )
  intervals_grown <-
    suppressMessages(
      interval_add_secondary(
        intervals_factor, param = "ratio.cmax", reference = data.frame(PCSPEC = "serum")
      )
    )
  expect_identical(levels(intervals_grown$interval_id), c("plasma024", "ref1"))
  expect_identical(levels(intervals_grown$clr.last_ref), c("plasma024", "ref1"))
  expect_identical(levels(intervals_grown$ratio.cmax_ref), c("plasma024", "ref1"))
  expect_identical(
    as.character(intervals_grown$clr.last_ref[intervals_grown$PCSPEC %in% "urine"]),
    "plasma024"
  )
  expect_identical(
    as.character(intervals_grown$interval_id[intervals_grown$PCSPEC %in% "serum"]),
    "ref1"
  )
  expect_identical(
    unique(as.character(intervals_grown$ratio.cmax_ref[intervals_grown$PCSPEC %in% c("plasma", "urine")])),
    "ref1"
  )
  expect_no_error(check.interval.specification(intervals_grown))
})

# group_ref applies per parameter:  a plain data.frame steers everything, a
# `parameter` column or a named list steers each parameter with its own
# columns
test_that("group_ref_for_param() resolves the three group_ref forms", {
  plain <- data.frame(PCSPEC = "plasma")
  expect_identical(PKNCA:::group_ref_for_param(plain, "clr.last"), plain)
  expect_null(PKNCA:::group_ref_for_param(NULL, "clr.last"))
  by_param <-
    data.frame(
      parameter = c("clr.last", "ratio.aucinf.obs"),
      PCSPEC = c("plasma", NA),
      Analyte = c(NA, "parent")
    )
  expect_identical(
    PKNCA:::group_ref_for_param(by_param, "clr.last"),
    data.frame(PCSPEC = "plasma")
  )
  expect_identical(
    PKNCA:::group_ref_for_param(by_param, "ratio.aucinf.obs"),
    data.frame(Analyte = "parent", row.names = 2L)
  )
  expect_null(PKNCA:::group_ref_for_param(by_param, "f.inf.obs"))
  as_list <- list(clr.last = data.frame(PCSPEC = "plasma"))
  expect_identical(
    PKNCA:::group_ref_for_param(as_list, "clr.last"),
    data.frame(PCSPEC = "plasma")
  )
  expect_null(PKNCA:::group_ref_for_param(as_list, "ratio.aucinf.obs"))
})

test_that("parameter-specific group_ref forms are validated when the object is built", {
  d_conc_v <- data.frame(
    subject = 1,
    PCSPEC = rep(c("plasma", "urine"), times = c(3, 2)),
    time = c(0, 12, 24, 0, 12),
    conc = c(10, 6, 2, 2, 1),
    vol  = c(NA, NA, NA, 100, 150)
  )
  o_conc_v <- PKNCAconc(d_conc_v, conc~time|PCSPEC+subject, volume = "vol")
  intervals_v <- data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE)
  build <- function(group_ref) {
    PKNCAdata(o_conc_v, intervals = intervals_v, group_ref = group_ref)
  }
  # An unnamed list, a non-secondary parameter, an NA parameter, a list element
  # with a parameter column, and rows for one parameter filling different
  # columns all fail loud
  expect_error(
    build(list(data.frame(PCSPEC = "plasma"))),
    class = "pknca_error_group_ref_invalid"
  )
  expect_error(
    build(data.frame(parameter = "cmax", PCSPEC = "plasma")),
    class = "pknca_error_group_ref_invalid"
  )
  expect_error(
    build(data.frame(parameter = NA_character_, PCSPEC = "plasma")),
    class = "pknca_error_group_ref_invalid"
  )
  expect_error(
    build(data.frame(parameter = "clr.last")),
    class = "pknca_error_group_ref_invalid",
    regexp = "at least one group column besides `parameter`"
  )
  expect_error(
    build(list(clr.last = data.frame(parameter = "clr.last", PCSPEC = "plasma"))),
    class = "pknca_error_group_ref_invalid"
  )
  expect_error(
    build(
      data.frame(
        parameter = c("clr.last", "clr.last"),
        PCSPEC = c("plasma", NA),
        subject = c(NA, 1)
      )
    ),
    class = "pknca_error_group_ref_invalid"
  )
  # A value check skips the NA cells of a parameter-specific table
  expect_no_error(
    build(data.frame(parameter = "clr.last", PCSPEC = "plasma"))
  )
})

test_that("a parameter-specific group_ref steers each parameter separately", {
  d_conc_two_contrasts <-
    rbind(
      data.frame(
        Analyte = rep(c("parent", "metabolite"), each = 5),
        PCSPEC = "plasma",
        subject = 1,
        time = rep(c(0, 1, 2, 4, 8), 2),
        conc = c(0, 10, 8, 5, 2, 0, 4, 3.5, 2, 0.8),
        vol = NA_real_,
        dur = 0
      ),
      data.frame(
        Analyte = rep(c("parent", "metabolite"), each = 2),
        PCSPEC = "urine",
        subject = 1,
        time = rep(c(0, 12), 2),
        conc = c(2, 1, 1, 0.5),
        vol = rep(c(100, 150), 2),
        dur = 12
      )
    )
  o_conc_tc <-
    PKNCAconc(
      d_conc_two_contrasts, conc~time|Analyte+PCSPEC+subject,
      volume = "vol", duration = "dur"
    )
  intervals_tc <- data.frame(
    Analyte = c("parent", "metabolite", "parent", "metabolite"),
    PCSPEC = c("urine", "urine", "plasma", "plasma"),
    start = 0,
    end = c(24, 24, Inf, Inf),
    ae = c(TRUE, TRUE, FALSE, FALSE),
    clr.last = c(TRUE, TRUE, FALSE, FALSE),
    aucinf.obs = c(FALSE, FALSE, TRUE, FALSE),
    ratio.aucinf.obs = c(FALSE, FALSE, FALSE, TRUE)
  )
  group_ref_by_param <-
    data.frame(
      parameter = c("clr.last", "ratio.aucinf.obs"),
      PCSPEC = c("plasma", NA),
      Analyte = c(NA, "parent")
    )
  o_data_tc <-
    PKNCAdata(
      o_conc_tc, intervals = intervals_tc,
      options = list(auc.method = "linear"),
      group_ref = group_ref_by_param
    )
  d_res <- as.data.frame(suppressMessages(pk.nca(o_data_tc)))
  value_of <- function(param, analyte, spec) {
    d_res$PPORRES[
      d_res$PPTESTCD %in% param &
        d_res$Analyte %in% analyte &
        d_res$PCSPEC %in% spec
    ]
  }
  # Renal clearance pairs each analyte's urine with its own plasma profile
  for (current_analyte in c("parent", "metabolite")) {
    expect_equal(
      value_of("clr.last", current_analyte, "urine"),
      value_of("ae", current_analyte, "urine") /
        value_of("auclast", current_analyte, "plasma"),
      info = current_analyte
    )
  }
  # The metabolite ratio pairs the metabolite with the parent analyte
  expect_equal(
    value_of("ratio.aucinf.obs", "metabolite", "plasma"),
    value_of("aucinf.obs", "metabolite", "plasma") /
      value_of("aucinf.obs", "parent", "plasma")
  )
  # The named-list form says the same thing
  o_data_list <-
    PKNCAdata(
      o_conc_tc, intervals = intervals_tc,
      options = list(auc.method = "linear"),
      group_ref = list(
        clr.last = data.frame(PCSPEC = "plasma"),
        ratio.aucinf.obs = data.frame(Analyte = "parent")
      )
    )
  d_res_list <- as.data.frame(suppressMessages(pk.nca(o_data_list)))
  expect_equal(d_res_list, d_res)
})

# 20: the extracted exclusion combiner keeps the documented precedence
test_that("combine_exclude_reasons() combines and clears exclusion reasons", {
  expect_equal(combine_exclude_reasons(NULL, NULL), NA_character_)
  expect_equal(combine_exclude_reasons(NA_character_, NULL), NA_character_)
  expect_equal(combine_exclude_reasons("a", NULL), "a")
  expect_equal(combine_exclude_reasons(NULL, "b"), "b")
  expect_equal(combine_exclude_reasons(c("a", "b"), "c"), "a; b; c")
  expect_equal(combine_exclude_reasons(c("a", NA, "b"), NULL), "a; b")
  expect_equal(combine_exclude_reasons(c("a", "b"), "DO NOT EXCLUDE"), NA_character_)
  expect_equal(combine_exclude_reasons(NULL, "DO NOT EXCLUDE"), NA_character_)
  # A reason is listed once, also when it is one of several already joined
  expect_equal(combine_exclude_reasons(c("a", "a"), "a"), "a")
  expect_equal(combine_exclude_reasons(c("a; b", "b; c"), "a"), "a; b; c")
  # Each reason once, in the order it first appears, including within an
  # input's reasons that were already combined
  expect_equal(combine_exclude_reasons(c("a; b", "b", "c; a"), "b"), "a; b; c")
  expect_equal(combine_exclude_reasons(c(NA, NA), NULL), NA_character_)
  # Fallback result reasons apply only when no input gave a reason
  expect_equal(combine_exclude_reasons(NULL, "fallback", fallback = TRUE), "fallback")
  expect_equal(combine_exclude_reasons(c(NA, ""), "fallback", fallback = TRUE), "fallback")
  expect_equal(combine_exclude_reasons("input reason", "fallback", fallback = TRUE), "input reason")
  expect_equal(
    combine_exclude_reasons(c("r1; r2", "r2"), "fallback", fallback = TRUE),
    "r1; r2"
  )
  expect_equal(
    combine_exclude_reasons("input reason", "DO NOT EXCLUDE", fallback = TRUE),
    NA_character_
  )
  expect_equal(combine_exclude_reasons(NULL, NULL, fallback = TRUE), NA_character_)
})

# The automatic reference finder, group_ref, and ephemeral references ---------

# A group the specification does not cover, and an interval with no data in it,
# each warn on their own.  That is ordinary PKNCA behavior and not what these
# tests are about; suppressWarnings() would hide the secondary warnings too.
muffle_interval_warnings <- function(expr) {
  withCallingHandlers(
    expr,
    pknca_warning_no_intervals = function(w) invokeRestart("muffleWarning"),
    pknca_warning_no_data_for_interval = function(w) invokeRestart("muffleWarning")
  )
}

# The hero fixture asking only for what the urine collection measures:  the
# plasma reference is the engine's to find.
intervals_sec_urine <-
  data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE, clr.last = TRUE)

# The hero data plus a second spot-sample profile, so that no single reference
# is nearest
d_conc_serum <-
  rbind(
    d_conc_sec,
    data.frame(
      subject = 1, PCSPEC = "serum", time = c(0, 12, 24), conc = c(9, 5, 2),
      vol = NA_real_
    )
  )
o_conc_serum <- PKNCAconc(d_conc_serum, conc~time|PCSPEC+subject, volume = "vol")

# 5.7.1: the renal clearance of a urine-only specification
test_that("the reference interval of a urine-only specification is found", {
  o_data_auto <-
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  expect_message(
    res <- pk.nca(o_data_auto),
    class = "pknca_message_secondary_ref_created"
  )
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  # ... the same value the hand-written linkage gives
  d_explicit <- as.data.frame(pk.nca(o_data_sec))
  expect_equal(
    d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"],
    d_explicit$PPORRES[d_explicit$PPTESTCD %in% "clr.last"]
  )
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "clr.last"],
    "Reference interval: PCSPEC=plasma, 0-24"
  )
  # The message names the parameter, the reference, and that it was created
  message_text <-
    conditionMessage(
      expect_message(pk.nca(o_data_auto), class = "pknca_message_secondary_ref_created")
    )
  expect_match(message_text, "clr.last", fixed = TRUE)
  expect_match(message_text, "created reference interval", fixed = TRUE)
  expect_match(message_text, "PCSPEC=plasma, 0-24", fixed = TRUE)
})

# 5.7.2: the created reference interval is the engine's, not the user's
test_that("a found reference interval never reaches the returned intervals", {
  o_data_auto <-
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  expect_message(
    res <- pk.nca(o_data_auto),
    class = "pknca_message_secondary_ref_created"
  )
  expect_identical(res$data$intervals, check.interval.specification(intervals_sec_urine))
  # The machinery result is visible but is not one of the requested parameters
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 144)
  expect_false("auclast" %in% as.data.frame(res, filter_requested = TRUE)$PPTESTCD)
  expect_false("auclast" %in% names(as.data.frame(summary(res))))
  expect_true("clr.last" %in% names(as.data.frame(summary(res))))
})

# 5.7.3: an interval that already describes the reference is used as it is
test_that("an existing reference interval is reused instead of duplicated", {
  intervals_reuse <-
    data.frame(
      PCSPEC = c("plasma", "urine"), start = 0, end = 24,
      auclast = c(TRUE, FALSE), ae = c(FALSE, TRUE), clr.last = c(FALSE, TRUE)
    )
  o_data_reuse <-
    PKNCAdata(o_conc_sec, intervals = intervals_reuse, options = list(auc.method = "linear"))
  message_text <-
    conditionMessage(
      expect_message(
        res <- pk.nca(o_data_reuse),
        class = "pknca_message_secondary_ref_created"
      )
    )
  expect_match(message_text, "using (PCSPEC=plasma, 0-24) as the reference interval", fixed = TRUE)
  d_res <- as.data.frame(res)
  expect_equal(sum(d_res$PPTESTCD %in% "auclast"), 1L)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  # ... including an interval that does not calculate the source parameter yet,
  # which gains it silently
  intervals_reuse_bare <- intervals_reuse
  intervals_reuse_bare$auclast <- c(FALSE, FALSE)
  expect_warning(
    o_data_reuse_bare <-
      PKNCAdata(o_conc_sec, intervals = intervals_reuse_bare, options = list(auc.method = "linear")),
    class = "pknca_warning_interval_nothing_calculated"
  )
  d_res_bare <- suppressMessages(as.data.frame(pk.nca(o_data_reuse_bare)))
  expect_equal(sum(d_res_bare$PPTESTCD %in% "auclast"), 1L)
  expect_equal(d_res_bare$PPORRES[d_res_bare$PPTESTCD %in% "clr.last"], 350/144)
})

# 5.7.4: more than one candidate reference degrades to NA rather than aborting
test_that("an ambiguous reference gives NA results with the reason", {
  o_data_amb <-
    PKNCAdata(o_conc_serum, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  warning_text <-
    conditionMessage(
      expect_warning(
        res <- muffle_interval_warnings(pk.nca(o_data_amb)),
        class = "pknca_warning_secondary_auto_reference"
      )
    )
  expect_match(warning_text, "PCSPEC=plasma", fixed = TRUE)
  expect_match(warning_text, "PCSPEC=serum", fixed = TRUE)
  expect_match(warning_text, "clr.last_ref", fixed = TRUE)
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 1L)
  expect_true(is.na(d_clr$PPORRES))
  expect_match(d_clr$exclude, "More than one reference profile is equally close")
  expect_true(is.na(d_clr$PPANMETH))
  # Everything else in the interval is still calculated
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "ae"], 350)
})

# 5.7.5: group_ref chooses between the candidates
test_that("group_ref breaks a tie between candidate references", {
  o_data_gr <-
    PKNCAdata(
      o_conc_serum, intervals = intervals_sec_urine, options = list(auc.method = "linear"),
      group_ref = data.frame(PCSPEC = "plasma")
    )
  expect_message(
    res <- muffle_interval_warnings(pk.nca(o_data_gr)),
    class = "pknca_message_secondary_ref_created"
  )
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "clr.last"],
    "Reference interval: PCSPEC=plasma, 0-24"
  )
})

# 5.7.6: each collection reaches the spot-sample profile of its own treatment
# and analyte
test_that("the finder keeps every group column but the one that differs", {
  d_four <-
    data.frame(
      TRTP = rep(c("10 mg", "20 mg"), each = 12),
      PCTEST = rep(rep(c("midazolam", "1-OH-midazolam"), each = 6), 2),
      PCSPEC = rep(rep(c("PLASMA", "URINE"), each = 3), 4),
      subject = 1,
      time = rep(c(0, 12, 24), 8)
    )
  # Scaled differently in every group so that a mispaired reference cannot give
  # the right answer by coincidence
  d_four$conc <-
    c(
      c(10, 6, 2) * 1, c(2, 1, 0.5) * 1,
      c(10, 6, 2) * 2, c(2, 1, 0.5) * 5,
      c(10, 6, 2) * 3, c(2, 1, 0.5) * 7,
      c(10, 6, 2) * 6, c(2, 1, 0.5) * 35
    )
  d_four$vol <- ifelse(d_four$PCSPEC %in% "URINE", 100, NA_real_)
  o_conc_four <-
    PKNCAconc(d_four, conc~time|TRTP+PCTEST+PCSPEC+subject, volume = "vol")
  o_data_four <-
    PKNCAdata(
      o_conc_four,
      intervals = data.frame(PCSPEC = "URINE", start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      options = list(auc.method = "linear")
    )
  expect_message(
    res <- pk.nca(o_data_four),
    class = "pknca_message_secondary_ref_created"
  )
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 4L)
  # auclast(plasma) = 144 * its scale; ae(urine) = 350 * its scale
  expect_equal(
    d_clr$PPORRES[order(d_clr$TRTP, d_clr$PCTEST)],
    c(350*5/(144*2), 350*1/(144*1), 350*35/(144*6), 350*7/(144*3))
  )
  # ... four different values, so the pairing is pinned
  expect_equal(length(unique(d_clr$PPORRES)), 4L)
  # Only the sample type differs from the interval's own group
  expect_equal(unique(d_clr$PPANMETH), "Reference interval: PCSPEC=PLASMA, 0-24")
})

# 5.7.7: group_ref points a metabolite ratio at the parent analyte
test_that("group_ref directs a metabolite ratio to the parent analyte", {
  d_met <-
    data.frame(
      PCTEST = rep(c("midazolam", "1-OH-midazolam"), each = 3),
      subject = 1,
      time = rep(c(0, 12, 24), 2),
      conc = c(10, 6, 2, 4, 3, 1)
    )
  o_conc_met <- PKNCAconc(d_met, conc~time|PCTEST+subject)
  o_data_met <-
    PKNCAdata(
      o_conc_met,
      intervals =
        data.frame(
          PCTEST = c("midazolam", "1-OH-midazolam"), start = 0, end = 24,
          auclast = TRUE, ratio.auclast = TRUE
        ),
      options = list(auc.method = "linear"),
      group_ref = data.frame(PCTEST = "midazolam")
    )
  warning_text <-
    conditionMessage(
      expect_warning(
        res <- suppressMessages(pk.nca(o_data_met)),
        class = "pknca_warning_secondary_auto_reference"
      )
    )
  expect_match(warning_text, "The profile is the reference itself (it matches `group_ref`)", fixed = TRUE)
  d_res <- as.data.frame(res)
  # auclast(parent) = (10+6)/2*12 + (6+2)/2*12 = 144
  # auclast(metabolite) = (4+3)/2*12 + (3+1)/2*12 = 66
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast" & d_res$PCTEST %in% "midazolam"], 144)
  d_ratio <- d_res[d_res$PPTESTCD %in% "ratio.auclast", ]
  expect_equal(d_ratio$PPORRES[d_ratio$PCTEST %in% "1-OH-midazolam"], 66/144)
  expect_equal(
    d_ratio$PPANMETH[d_ratio$PCTEST %in% "1-OH-midazolam"],
    "Reference interval: PCTEST=midazolam, 0-24"
  )
  # The parent has no parent of its own
  expect_true(is.na(d_ratio$PPORRES[d_ratio$PCTEST %in% "midazolam"]))
  expect_equal(
    d_ratio$exclude[d_ratio$PCTEST %in% "midazolam"],
    "The profile is the reference itself (it matches `group_ref`)"
  )
})

# 5.7.8: a reference the intervals have no column to express
test_that("a reference needing a column the intervals lack says to add it", {
  o_data_nospec <-
    PKNCAdata(
      o_conc_sec, intervals = data.frame(start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      options = list(auc.method = "linear")
    )
  warning_text <-
    conditionMessage(
      expect_warning(
        res <- pk.nca(o_data_nospec),
        class = "pknca_warning_secondary_auto_reference"
      )
    )
  expect_match(
    warning_text,
    "Add 'PCSPEC' to the intervals so the reference can be expressed",
    fixed = TRUE
  )
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 2L)
  expect_true(all(is.na(d_clr$PPORRES)))
  # The row does not calculate the plasma AUC, so the reference cannot be
  # within it; the plasma profile is a reference itself.  Each group gives its
  # own reason.
  d_clr <- d_clr[order(d_clr$PCSPEC), ]
  expect_equal(
    d_clr$exclude,
    c(
      "The profile is the reference itself (it has no collection volume)",
      "Add 'PCSPEC' to the intervals so the reference can be expressed, or set 'clr.last_ref'"
    )
  )
  # Nothing is calculated that the row did not request
  expect_setequal(unique(d_res$PPTESTCD), c("ae", "clr.last"))
})

# 5.7.9: the finder only fires where the alternative is the needs-reference
# abort, so the historical same-interval renal clearance is untouched
test_that("the finder leaves a same-interval renal clearance alone", {
  o_data_legacy <-
    PKNCAdata(
      o_conc_sec,
      intervals =
        data.frame(
          PCSPEC = "urine", start = 0, end = 24,
          ae = TRUE, auclast = TRUE, clr.last = TRUE
        ),
      options = list(auc.method = "linear")
    )
  expect_no_message(res <- muffle_interval_warnings(pk.nca(o_data_legacy)))
  d_res <- as.data.frame(res)
  # The urine "AUC" of the collection itself: (2+1)/2*12 = 18
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 18)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/18)
  expect_equal(d_res$PPANMETH[d_res$PPTESTCD %in% "clr.last"], "")
  # A dependency of another parameter counts as calculated in the interval, the
  # same way pk.nca.interval() sees it
  intervals_dep <-
    check.interval.specification(
      data.frame(
        PCSPEC = "urine", start = 0, end = 24,
        ae = TRUE, auclast.dn = TRUE, clr.last = TRUE
      )
    )
  expect_true(
    PKNCA:::secondary_legacy_resolvable(
      intervals_dep[1, , drop = FALSE], PKNCA:::secondary_param_info("clr.last")
    )
  )
})

# 5.7.10: a ratio has no sample-type contrast to work from
test_that("a ratio without group_ref never triggers the finder", {
  o_data_ratio <-
    PKNCAdata(o_conc_sec, intervals = data.frame(start = 0, end = 24, ratio.cmax = TRUE))
  err <-
    rlang::catch_cnd(
      suppressMessages(suppressWarnings(pk.nca(o_data_ratio))),
      classes = "error"
    )
  expect_true("pknca_error_secondary_needs_ref" %in% condition_classes(err))
})

# 5.7.11: one created reference interval serves every subject it applies to
test_that("a found reference interval serves every subject of the interval", {
  d_two <- rbind(d_conc_sec, transform(d_conc_sec, subject = 2))
  o_conc_two <- PKNCAconc(d_two, conc~time|PCSPEC+subject, volume = "vol")
  o_data_two <-
    PKNCAdata(o_conc_two, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  expect_message(
    res <- pk.nca(o_data_two),
    class = "pknca_message_secondary_ref_created"
  )
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(d_clr$subject[order(d_clr$subject)], c(1, 2))
  expect_equal(d_clr$PPORRES, c(350/144, 350/144))
  # One reference interval, calculated once per subject
  expect_equal(sum(d_res$PPTESTCD %in% "auclast"), 2L)
})

# An automatically linked reference that has no value gives NA and the reason
# rather than the abort an explicit link gets
test_that("a missing automatically linked value degrades to NA", {
  d_gap <-
    rbind(
      d_conc_sec,
      data.frame(
        subject = 2, PCSPEC = "plasma", time = c(30, 40), conc = c(5, 2), vol = NA_real_
      ),
      data.frame(
        subject = 2, PCSPEC = "urine", time = c(0, 12), conc = c(2, 1), vol = c(100, 150)
      )
    )
  o_conc_gap <- PKNCAconc(d_gap, conc~time|PCSPEC+subject, volume = "vol")
  o_data_gap <-
    PKNCAdata(o_conc_gap, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  # Subject 2 has no plasma sample inside the interval, so the reference AUC
  # cannot be calculated for it
  expect_warning(
    res <- muffle_interval_warnings(suppressMessages(pk.nca(o_data_gap))),
    class = "pknca_warning_secondary_auto_reference"
  )
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(d_clr$PPORRES[d_clr$subject %in% 1], 350/144)
  expect_true(is.na(d_clr$PPORRES[d_clr$subject %in% 2]))
  expect_equal(
    d_clr$exclude[d_clr$subject %in% 2],
    "Reference value 'auclast' is not available from the reference interval"
  )
})

# The own-interval half of an automatic link is defended the same way.  Reaching it
# takes a results table with no own-side value, which no calculation produces.
test_that("a missing automatically linked own-side value degrades to NA", {
  results <-
    data.frame(
      PCSPEC = c("plasma", "urine"),
      start = 0, end = 24,
      PPTESTCD = c("auclast", "cmax"),
      PPORRES = c(144, 2),
      PPANMETH = "",
      exclude = NA_character_
    )
  data_calc <-
    list(
      intervals =
        check.interval.specification(
          data.frame(
            PCSPEC = c("plasma", "urine"), start = 0, end = 24,
            interval_id = c("autoref1", NA),
            auclast = c(TRUE, FALSE), ae = c(FALSE, TRUE),
            clr.last = c(FALSE, TRUE), clr.last_ref = c(NA, "autoref1")
          )
        ),
      options = list(),
      secondary_auto =
        list(
          links = data.frame(param = "clr.last", row = 2L, ref_id = "autoref1"),
          failures =
            data.frame(
              PCSPEC = character(0), start = numeric(0), end = numeric(0),
              param = character(0), reason = character(0)
            )
        )
    )
  expect_warning(
    ret <- PKNCA:::pk_nca_secondary(results, data_calc),
    class = "pknca_warning_secondary_auto_reference"
  )
  d_clr <- ret[ret$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 1L)
  expect_true(is.na(d_clr$PPORRES))
  expect_equal(d_clr$exclude, "Value 'ae' is not available for the interval")
})

# 5.7.12: a typo in group_ref is caught when the object is built
test_that("PKNCAdata() validates group_ref against the concentration data", {
  expect_error(
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, group_ref = "plasma"),
    class = "pknca_error_group_ref_invalid"
  )
  expect_error(
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, group_ref = data.frame()),
    class = "pknca_error_group_ref_invalid"
  )
  expect_error(
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, group_ref = data.frame(conc = 10)),
    class = "pknca_error_group_ref_invalid",
    regexp = "conc"
  )
  expect_error(
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, group_ref = data.frame(PCSPEC = "PLASMAA")),
    class = "pknca_error_group_ref_value",
    regexp = "PLASMAA"
  )
  # ... and a valid one is kept on the object
  o_data_gr <-
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, group_ref = data.frame(PCSPEC = "plasma"))
  expect_equal(o_data_gr$group_ref, data.frame(PCSPEC = "plasma"))
  expect_null(PKNCAdata(o_conc_sec, intervals = intervals_sec_urine)$group_ref)
})

# 5.7.13: the same derivation, written out instead of ephemeral
test_that("interval_add_secondary() materializes what the finder derives", {
  intervals_bare_urine <- data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE)
  o_data_bare <-
    PKNCAdata(o_conc_sec, intervals = intervals_bare_urine, options = list(auc.method = "linear"))
  expect_message(
    o_data_linked <- interval_add_secondary(o_data_bare, param = "clr.last"),
    class = "pknca_message_secondary_created_interval"
  )
  linked <- o_data_linked$intervals
  expect_equal(nrow(linked), 2L)
  expect_equal(linked$PCSPEC, c("urine", "plasma"))
  expect_equal(linked$start, c(0, 0))
  expect_equal(linked$end, c(24, 24))
  expect_equal(linked$interval_id, c(NA, "ref1"))
  expect_equal(linked$clr.last_ref, c("ref1", NA))
  expect_equal(linked$auclast, c(FALSE, TRUE))
  expect_equal(linked$clr.last, c(TRUE, FALSE))
  # ... and it calculates what the engine calculates on its own
  d_written <- as.data.frame(pk.nca(o_data_linked))
  o_data_auto <-
    PKNCAdata(o_conc_sec, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  d_auto <- suppressMessages(as.data.frame(pk.nca(o_data_auto)))
  expect_equal(
    d_written$PPORRES[order(d_written$PPTESTCD)],
    d_auto$PPORRES[order(d_auto$PPTESTCD)]
  )
  # `group_ref` on the object is the reference specification when there is none
  o_data_gr <-
    PKNCAdata(
      o_conc_serum, intervals = intervals_bare_urine, options = list(auc.method = "linear"),
      group_ref = data.frame(PCSPEC = "plasma")
    )
  expect_message(
    o_gr_linked <- interval_add_secondary(o_data_gr, param = "clr.last"),
    class = "pknca_message_secondary_created_interval"
  )
  expect_equal(o_gr_linked$intervals$PCSPEC, c("urine", "plasma"))
  expect_equal(o_gr_linked$intervals$clr.last_ref, c("ref1", NA))
  # A bare data.frame carries no concentrations to derive a reference from
  expect_error(
    interval_add_secondary(intervals_bare_urine, param = "clr.last"),
    class = "pknca_error_secondary_needs_ref",
    regexp = "reference"
  )
  # An interval the finder cannot resolve is an error here rather than an NA
  # result, because the call is an explicit request for the linkage
  expect_error(
    interval_add_secondary(
      PKNCAdata(o_conc_serum, intervals = intervals_bare_urine, options = list(auc.method = "linear")),
      param = "clr.last"
    ),
    class = "pknca_error_secondary_needs_ref",
    regexp = "equally close"
  )
  # Nothing to link warns and changes nothing, as the rest of the family does
  expect_warning(
    unchanged <-
      interval_add_secondary(
        o_data_bare, param = "clr.last", target_groups = data.frame(PCSPEC = "nothing")
      ),
    class = "pknca_warning_interval_no_target_rows"
  )
  expect_identical(unchanged$intervals, o_data_bare$intervals)
})

# A generated identifier matches the class of the identifiers already in use, on
# the ephemeral path as much as the visible one
test_that("a found reference interval takes an identifier of the existing class", {
  intervals_numbered <- intervals_sec_urine
  intervals_numbered$interval_id <- 7
  o_data_numbered <-
    PKNCAdata(o_conc_sec, intervals = intervals_numbered, options = list(auc.method = "linear"))
  expect_message(
    res <- pk.nca(o_data_numbered),
    class = "pknca_message_secondary_ref_created"
  )
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
  # The user's own intervals still hold only their own identifier
  expect_equal(res$data$intervals$interval_id, 7)
})

# Sparse data stop before the finder can look at them, whether or not the
# request names a reference interval
test_that("secondary parameters abort with sparse data and no pointer", {
  d_sparse <-
    data.frame(
      id = rep(1:6, each = 2),
      time = rep(c(1, 4), 6),
      conc = c(1.4, 0.8, 1.6, 0.9, 1.2, 0.7, 1.5, 0.85, 1.3, 0.75, 1.45, 0.82),
      vol = 100
    )
  o_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE, volume = "vol")
  o_data_sparse <-
    PKNCAdata(o_sparse, intervals = data.frame(start = 0, end = 8, ae = TRUE, clr.last = TRUE))
  expect_error(
    pk.nca(o_data_sparse),
    class = "pknca_error_secondary_sparse_unsupported"
  )
})

# The finder needs something to tell two profiles apart, and it says so when
# there is nothing
test_that("the finder reports the data it has nothing to work with", {
  # No group columns at all, so no profile is distinguishable from another
  d_flat <-
    data.frame(time = c(0, 12, 24), conc = c(2, 1, 0.5), vol = c(100, 150, 200))
  o_flat <- PKNCAconc(d_flat, conc~time, volume = "vol")
  o_data_flat <-
    PKNCAdata(
      o_flat, intervals = data.frame(start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      options = list(auc.method = "linear")
    )
  expect_warning(
    res_flat <- pk.nca(o_data_flat),
    class = "pknca_warning_secondary_auto_reference"
  )
  d_flat_res <- as.data.frame(res_flat)
  expect_equal(
    d_flat_res$exclude[d_flat_res$PPTESTCD %in% "clr.last"],
    "The concentration data have no groups, so no reference profile can be distinguished"
  )
  # An interval scoped to a group the concentration data do not have.  pk.nca()
  # warns about the missing data long before anything is calculated, so the
  # finder's own answer is only visible from the inside.
  expect_equal(
    PKNCA:::find_secondary_reference(
      check.interval.specification(
        data.frame(PCSPEC = "feces", start = 0, end = 24, ae = TRUE, clr.last = TRUE)
      ),
      row = 1, param = "clr.last",
      info = PKNCA:::secondary_param_info("clr.last"),
      conc = o_conc_sec, group_ref = NULL
    ),
    "The interval matches no group in the concentration data"
  )
})

# A created spot-sample reference spans the collections whole here too:  a
# collection beginning inside the interval contributes its full amount, so the
# paired plasma AUC has to cover its full duration
test_that("a found reference interval spans the collections' durations", {
  d_span <-
    data.frame(
      subject = 1,
      PCSPEC = rep(c("plasma", "urine"), times = c(4, 2)),
      time = c(0, 12, 24, 36, 0, 12),
      conc = c(10, 6, 4, 2, 2, 1),
      vol  = c(NA, NA, NA, NA, 100, 150),
      dur  = c(0, 0, 0, 0, 12, 24)
    )
  o_conc_span <-
    PKNCAconc(d_span, conc~time|PCSPEC+subject, volume = "vol", duration = "dur")
  o_data_span <-
    PKNCAdata(o_conc_span, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  message_text <-
    conditionMessage(
      expect_message(
        res <- pk.nca(o_data_span),
        class = "pknca_message_secondary_ref_created"
      )
    )
  # The last collection begins at 12 and runs 24 more, so the reference reaches 36
  expect_match(message_text, "PCSPEC=plasma, 0-36", fixed = TRUE)
  d_res <- as.data.frame(res)
  # auclast(0-36) = (10+6)/2*12 + (6+4)/2*12 + (4+2)/2*12 = 192; ae = 350
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "auclast"], 192)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/192)
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "clr.last"],
    "Reference interval: PCSPEC=plasma, 0-36"
  )
})

# group_ref narrows the candidates rather than replacing them, so naming the
# collection itself leaves nothing to reference
test_that("group_ref that excludes every candidate says so", {
  o_data_gr <-
    PKNCAdata(
      o_conc_sec, intervals = intervals_sec_urine, options = list(auc.method = "linear"),
      group_ref = data.frame(PCSPEC = "urine")
    )
  expect_warning(
    res <- muffle_interval_warnings(pk.nca(o_data_gr)),
    class = "pknca_warning_secondary_auto_reference"
  )
  d_res <- as.data.frame(res)
  expect_equal(
    d_res$exclude[d_res$PPTESTCD %in% "clr.last"],
    "No profile in the data matches `group_ref`"
  )
})

# One interval row is judged group by group, so its groups may have different
# references
test_that("groups of one interval needing different references each get their own", {
  d_split <-
    rbind(
      d_conc_sec,
      data.frame(
        subject = 2, PCSPEC = "serum", time = c(0, 12, 24), conc = c(9, 5, 2),
        vol = NA_real_
      ),
      data.frame(
        subject = 2, PCSPEC = "urine", time = c(0, 12), conc = c(2, 1),
        vol = c(100, 150)
      )
    )
  o_conc_split <- PKNCAconc(d_split, conc~time|PCSPEC+subject, volume = "vol")
  o_data_split <-
    PKNCAdata(o_conc_split, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  # One reference interval for each sample type, each announced
  expect_no_warning(
    expect_message(
      expect_message(
        res <- muffle_interval_warnings(pk.nca(o_data_split)),
        regexp = "created reference interval 'autoref1' (PCSPEC=plasma, 0-24)",
        fixed = TRUE,
        class = "pknca_message_secondary_ref_created"
      ),
      regexp = "created reference interval 'autoref2' (PCSPEC=serum, 0-24)",
      fixed = TRUE,
      class = "pknca_message_secondary_ref_created"
    )
  )
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  d_clr <- d_clr[order(d_clr$subject), ]
  # ae(urine) = 2*100 + 1*150 = 350 for both subjects; auclast(plasma,
  # subject 1) = 144; auclast(serum, subject 2) = (9+5)/2*12 + (5+2)/2*12 = 126
  expect_equal(d_clr$PPORRES, c(350/144, 350/126))
  expect_equal(d_clr$PCSPEC_ref, c("plasma", "serum"))
  expect_equal(
    d_clr$PPANMETH,
    c("Reference interval: PCSPEC=plasma, 0-24", "Reference interval: PCSPEC=serum, 0-24")
  )
  expect_equal(d_clr$exclude, c(NA_character_, NA_character_))
})

# Group values may be factors, and the intervals hold their labels
test_that("a factor group column gives a reference the intervals can hold", {
  d_factor <- d_conc_sec
  d_factor$PCSPEC <- factor(d_factor$PCSPEC)
  o_conc_factor <- PKNCAconc(d_factor, conc~time|PCSPEC+subject, volume = "vol")
  o_data_factor <-
    PKNCAdata(o_conc_factor, intervals = intervals_sec_urine, options = list(auc.method = "linear"))
  expect_message(
    res <- pk.nca(o_data_factor),
    class = "pknca_message_secondary_ref_created"
  )
  d_res <- as.data.frame(res)
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "clr.last"], 350/144)
})

# The reference has to match the interval in every group column the intervals
# scope on, not only the one the finder overrides
test_that("a found reference keeps the interval's other group values", {
  d_pair <-
    rbind(
      d_conc_sec,
      data.frame(
        subject = 2,
        PCSPEC = rep(c("plasma", "urine"), times = c(3, 2)),
        time = c(0, 12, 24, 0, 12),
        # Twice subject 1's plasma, the same urine:  a reference taken from the
        # wrong subject would show
        conc = c(20, 12, 4, 2, 1),
        vol = c(NA, NA, NA, 100, 150)
      )
    )
  o_conc_pair <- PKNCAconc(d_pair, conc~time|PCSPEC+subject, volume = "vol")
  o_data_pair <-
    PKNCAdata(
      o_conc_pair,
      intervals =
        data.frame(
          PCSPEC = "urine", subject = c(1, 2), start = 0, end = 24,
          ae = TRUE, clr.last = TRUE
        ),
      options = list(auc.method = "linear")
    )
  # One reference interval per subject, each announced
  expect_message(
    expect_message(
      res <- pk.nca(o_data_pair),
      class = "pknca_message_secondary_ref_created"
    ),
    class = "pknca_message_secondary_ref_created"
  )
  d_res <- as.data.frame(res)
  d_clr <- d_res[d_res$PPTESTCD %in% "clr.last", ]
  expect_equal(d_clr$PPORRES[order(d_clr$subject)], c(350/144, 350/288))
  d_auc <- d_res[d_res$PPTESTCD %in% "auclast", ]
  expect_equal(d_auc$PPORRES[order(d_auc$subject)], c(144, 288))
})

# Group columns in which a reference may differ (`ref_vary`) -----------------

# An IV/oral 2x2 crossover grouped by period:  subject 1 receives IV in period
# 1 and oral in period 2, subject 2 the reverse.  The profiles halve every hour
# after the peak, so every half-life fit gives lambda.z = log(2), and with
# `auc.method = "linear"` the trapezoids are hand-computable:
#   auclast(IV base)   = (32+16)/2 + (16+8)/2 + (8+2)/2*2 + (2+0.125)/2*4 = 50.25
#   auclast(oral base) = (0+16)/2  + (16+8)/2 + (8+2)/2*2 + (2+0.125)/2*4 = 34.25
#   aucinf.obs = auclast + clast/log(2), with clast = 0.125*scale
# Subject 1 has the IV base profile and half the oral one; subject 2 twice the
# IV and 0.8 times the oral.  IV doses are 10 and oral doses 20.
crossover_extrap <- 0.125/log(2)
d_conc_period <-
  rbind(
    data.frame(
      subject = 1, period = 1, treatment = "iv",
      time = c(0, 1, 2, 4, 8), conc = c(32, 16, 8, 2, 0.125)
    ),
    data.frame(
      subject = 1, period = 2, treatment = "oral",
      time = c(0, 1, 2, 4, 8), conc = 0.5*c(0, 16, 8, 2, 0.125)
    ),
    data.frame(
      subject = 2, period = 1, treatment = "oral",
      time = c(0, 1, 2, 4, 8), conc = 0.8*c(0, 16, 8, 2, 0.125)
    ),
    data.frame(
      subject = 2, period = 2, treatment = "iv",
      time = c(0, 1, 2, 4, 8), conc = 2*c(32, 16, 8, 2, 0.125)
    )
  )
d_dose_period <-
  data.frame(
    subject = c(1, 1, 2, 2), period = c(1, 2, 1, 2),
    treatment = c("iv", "oral", "oral", "iv"),
    time = 0, dose = c(10, 20, 20, 10),
    route = c("intravascular", "extravascular", "extravascular", "intravascular")
  )
o_conc_period <- PKNCAconc(d_conc_period, conc~time|treatment+period+subject)
o_dose_period <- PKNCAdose(d_dose_period, dose~time|treatment+period+subject, route = "route")
intervals_period <-
  data.frame(treatment = c("iv", "oral"), start = 0, end = Inf, aucinf.obs = TRUE)

# The bioavailabilities by subject:  (AUC_oral/dose_oral)/(AUC_iv/dose_iv)
f_last_period <- c((0.5*34.25/20)/(50.25/10), (0.8*34.25/20)/(2*50.25/10))
f_obs_period <-
  c(
    (0.5*(34.25 + crossover_extrap)/20)/((50.25 + crossover_extrap)/10),
    (0.8*(34.25 + crossover_extrap)/20)/(2*(50.25 + crossover_extrap)/10)
  )

# The results of one parameter in subject order
period_values <- function(d_res, param) {
  d_param <- d_res[d_res$PPTESTCD %in% param, ]
  d_param$PPORRES[order(d_param$subject)]
}

test_that("references within one row that differ in their columns share one announced interval", {
  # The reference is the parent in plasma:  the metabolite in plasma differs
  # from it in the analyte, the metabolite in serum in the analyte and the
  # matrix, and the parent in serum in the matrix.  The intervals have neither
  # column, so every reference is within the row.
  d_conc <-
    data.frame(
      subject = 1,
      analyte = rep(c("parent", "M1", "parent", "M1"), each = 3),
      matrix = rep(c("plasma", "plasma", "serum", "serum"), each = 3),
      time = rep(c(0, 1, 2), 4),
      conc = c(0, 10, 5, 0, 2, 1, 0, 8, 4, 0, 4, 3)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | analyte + matrix + subject),
      intervals = data.frame(start = 0, end = 24, cmax = TRUE, ratio.cmax = TRUE),
      group_ref = data.frame(analyte = "parent", matrix = "plasma")
    )
  messages <- capture_messages(d_res <- as.data.frame(pk.nca(o_data)))
  expect_equal(
    messages,
    "Secondary parameter 'ratio.cmax': using (analyte=parent, 0-24) as the reference interval 'autoref1'."
  )
  d_ratio <- d_res[d_res$PPTESTCD == "ratio.cmax", ]
  d_ratio <- d_ratio[order(d_ratio$matrix, d_ratio$analyte), ]
  expect_equal(d_ratio$PPORRES, c(2/10, NA, 4/10, 8/10))
  expect_equal(d_ratio$analyte_ref, c("parent", NA, "parent", "parent"))
  expect_equal(d_ratio$matrix_ref, c("plasma", NA, "plasma", "plasma"))
})

# Renal clearance of a urine collection of 350 over 0 to 24 hours against a
# plasma profile of 10, 6, and 2 at 0, 12, and 24 hours (linear AUC 144):
# 350/144
clr_profile <- function(subject, sample_type) {
  if (sample_type == "urine") {
    data.frame(subject = subject, PCSPEC = "urine", time = c(0, 24), conc = c(0, 350), vol = 1)
  } else {
    data.frame(subject = subject, PCSPEC = sample_type, time = c(0, 12, 24), conc = c(10, 6, 2), vol = NA_real_)
  }
}

# clr.last of the urine rows of the data `d_conc` grouped by `formula`, in
# subject order (when there is a subject column)
clr_urine_results <- function(d_conc, formula, intervals, group_ref = NULL, ...) {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, formula, volume = "vol", ...),
      intervals = intervals, group_ref = group_ref,
      options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  d_clr <- d_res[d_res$PPTESTCD == "clr.last" & d_res$PCSPEC == "urine", ]
  if ("subject" %in% names(d_clr)) {
    d_clr <- d_clr[order(d_clr$subject), ]
  }
  d_clr
}

test_that("a profile differing in the subject column alone is the subject's own, when that column is the sample type", {
  intervals_urine <- data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE, clr.last = TRUE)
  # The only group column is the sample type, so it is the subject column
  d_one <- rbind(clr_profile(1, "plasma"), clr_profile(1, "urine"))
  d_one$subject <- NULL
  d_clr <- clr_urine_results(d_one, conc ~ time | PCSPEC, intervals_urine)
  expect_equal(d_clr$PPORRES, 350/144)
  expect_equal(d_clr$PPANMETH, "Reference interval: PCSPEC=plasma, 0-24")
  # Grouped by subject then sample type, the subject column is the sample type
  d_two <- rbind(clr_profile(1, "plasma"), clr_profile(1, "urine"), clr_profile(2, "plasma"), clr_profile(2, "urine"))
  for (subject_arg in list(NULL, "subject")) {
    d_clr <-
      if (is.null(subject_arg)) {
        clr_urine_results(d_two, conc ~ time | subject + PCSPEC, intervals_urine)
      } else {
        clr_urine_results(d_two, conc ~ time | subject + PCSPEC, intervals_urine, subject = subject_arg)
      }
    expect_equal(d_clr$PPORRES, rep(350/144, 2), info = paste(subject_arg))
    expect_equal(d_clr$PPANMETH, rep("Reference interval: PCSPEC=plasma, 0-24", 2), info = paste(subject_arg))
  }
  # A profile differing in the subject column and in another is another
  # subject's:  subject 2 has no plasma, and subject 1's is not used
  d_no_plasma <- rbind(clr_profile(1, "plasma"), clr_profile(1, "urine"), clr_profile(2, "urine"))
  d_clr <- clr_urine_results(d_no_plasma, conc ~ time | subject + PCSPEC, intervals_urine)
  expect_equal(d_clr$PPORRES, c(350/144, NA))
  expect_equal(
    d_clr$exclude,
    c(NA, "No reference profile is available for subject=2, PCSPEC=urine (a reference is the subject's own profile)")
  )
  # The same with the subject column last and plasma named by group_ref
  d_serum <- rbind(clr_profile(1, "plasma"), clr_profile(1, "urine"), clr_profile(2, "serum"), clr_profile(2, "urine"))
  d_clr <-
    clr_urine_results(
      d_serum, conc ~ time | PCSPEC + subject, cbind(subject = c(1, 2), intervals_urine),
      group_ref = data.frame(PCSPEC = "plasma")
    )
  expect_equal(d_clr$PPORRES, c(350/144, NA))
  expect_equal(
    d_clr$exclude,
    c(NA, "No reference profile is available for PCSPEC=urine, subject=2 (a reference is the subject's own profile)")
  )
})

test_that("with the subject as the only group column, another subject's plasma is not within the row", {
  # Nothing tells a subject from a sample type here:  the urine subject's
  # reference would be the other subject's plasma, which the row does not
  # calculate, so the reason asks for the column that would name it
  d_conc <- rbind(clr_profile(1, "plasma"), clr_profile(2, "urine"))
  d_conc$PCSPEC <- NULL
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject, volume = "vol"),
      intervals = data.frame(start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  d_clr <- d_res[d_res$PPTESTCD == "clr.last", ]
  d_clr <- d_clr[order(d_clr$subject), ]
  expect_equal(d_clr$PPORRES, c(NA_real_, NA_real_))
  expect_equal(
    d_clr$exclude,
    c(
      "The profile is the reference itself (it has no collection volume)",
      "Add 'subject' to the intervals so the reference can be expressed, or set 'clr.last_ref'"
    )
  )
})

test_that("two spot samples of one subject tie as the reference of its urine, and are references themselves", {
  d_conc <- rbind(clr_profile(1, "plasma"), clr_profile(1, "serum"), clr_profile(1, "urine"))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | PCSPEC + subject, volume = "vol"),
      intervals = data.frame(start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      options = list(auc.method = "linear")
    )
  expect_warning(
    d_res <- as.data.frame(suppressMessages(pk.nca(o_data))),
    regexp = "give `group_ref` to PKNCAdata()",
    fixed = TRUE,
    class = "pknca_warning_secondary_auto_reference"
  )
  d_clr <- d_res[d_res$PPTESTCD == "clr.last", ]
  d_clr <- d_clr[order(d_clr$PCSPEC), ]
  expect_equal(
    d_clr$exclude,
    c(
      "The profile is the reference itself (it has no collection volume)",
      "The profile is the reference itself (it has no collection volume)",
      "More than one reference profile is equally close ((PCSPEC=plasma), (PCSPEC=serum))"
    )
  )
  # group_ref resolves the tie.  The row covering every sample type does not
  # calculate the plasma AUC, so it asks for the column that names the plasma
  # interval; a row for the urine has its reference created
  d_clr_ref <-
    clr_urine_results(
      d_conc, conc ~ time | PCSPEC + subject, data.frame(start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      group_ref = data.frame(PCSPEC = "plasma")
    )
  expect_equal(d_clr_ref$PPORRES, NA_real_)
  expect_equal(d_clr_ref$exclude, "Add 'PCSPEC' to the intervals so the reference can be expressed, or set 'clr.last_ref'")
  d_clr_urine <-
    clr_urine_results(
      d_conc, conc ~ time | PCSPEC + subject,
      data.frame(PCSPEC = "urine", start = 0, end = 24, ae = TRUE, clr.last = TRUE),
      group_ref = data.frame(PCSPEC = "plasma")
    )
  expect_equal(d_clr_urine$PPORRES, 350/144)
})

test_that("a spot-sample profile is the reference itself when only other subjects' profiles remain", {
  # Three subjects with plasma, one with urine:  each plasma profile is a spot
  # sample whose only other candidates belong to other subjects
  d_conc <-
    rbind(
      data.frame(
        subject = rep(1:3, each = 4), PCSPEC = "plasma",
        time = rep(c(0, 1, 2, 4), 3), conc = rep(c(0, 10, 8, 4), 3), vol = NA_real_
      ),
      data.frame(subject = 1, PCSPEC = "urine", time = c(0, 4), conc = c(0, 50), vol = c(NA, 0.1))
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | PCSPEC + subject, volume = "vol"),
      intervals = data.frame(start = 0, end = 4, clr.last = TRUE)
    )
  expect_warning(
    d_res <- as.data.frame(muffle_interval_warnings(pk.nca(o_data))),
    class = "pknca_warning_secondary_auto_reference"
  )
  d_clr <- d_res[d_res$PPTESTCD == "clr.last" & d_res$PCSPEC == "plasma", ]
  expect_equal(d_clr$PPORRES, rep(NA_real_, 3))
  expect_equal(d_clr$exclude, rep("The profile is the reference itself (it has no collection volume)", 3))
})

# A request alone on its row that no group can have a reference for:  the row
# gives NA rows for the request, with the reason, on the base that the request
# depends on.  Each subject's IV profile is in the other period, which the
# intervals do not have, and another subject's IV profile in the same period is
# not a candidate.
test_that("a ratio requested alone with no expressible reference gives NA rows and its base", {
  o_data <-
    PKNCAdata(
      o_conc_period,
      intervals = data.frame(treatment = "oral", start = 0, end = 8, ratio.cmax = TRUE),
      group_ref = data.frame(treatment = "iv")
    )
  expect_warning(
    d_res <- as.data.frame(muffle_interval_warnings(pk.nca(o_data))),
    regexp = "Add 'period' to the intervals",
    class = "pknca_warning_secondary_auto_reference"
  )
  expect_equal(sort(unique(d_res$PPTESTCD)), c("cmax", "ratio.cmax"))
  d_ratio <- d_res[d_res$PPTESTCD %in% "ratio.cmax", ]
  expect_equal(d_ratio$PPORRES, c(NA_real_, NA_real_))
  expect_equal(
    d_ratio$exclude,
    rep("Add 'period' to the intervals so the reference can be expressed, or set 'ratio.cmax_ref'", 2)
  )
})

test_that("adding the period to the intervals gives the crossover ratio its reference", {
  # Each subject took the IV reference in the other period than the oral test
  d_conc <-
    rbind(
      data.frame(subject = 1, treatment = "oral", period = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 5, 4, 2, 1)),
      data.frame(subject = 1, treatment = "iv", period = 2, time = c(0, 1, 2, 4, 8), conc = c(10, 8, 6, 3, 1)),
      data.frame(subject = 2, treatment = "iv", period = 1, time = c(0, 1, 2, 4, 8), conc = c(12, 9, 6, 3, 1)),
      data.frame(subject = 2, treatment = "oral", period = 2, time = c(0, 1, 2, 4, 8), conc = c(0, 6, 4, 2, 1))
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | treatment + period + subject)
  intervals_oral <- data.frame(treatment = "oral", start = 0, end = 8, cmax = TRUE, ratio.cmax = TRUE)
  d_res <-
    suppressMessages(as.data.frame(pk.nca(PKNCAdata(
      o_conc, intervals = cbind(intervals_oral, period = c(1, 2)), group_ref = data.frame(treatment = "iv")
    ))))
  d_ratio <- d_res[d_res$PPTESTCD == "ratio.cmax", ]
  d_ratio <- d_ratio[order(d_ratio$subject), ]
  expect_equal(d_ratio$PPORRES, c(5/10, 6/12))
  expect_equal(
    d_ratio$PPANMETH,
    c("Reference interval: treatment=iv, period=2, 0-8", "Reference interval: treatment=iv, period=1, 0-8")
  )
  # One row for both treatments and periods says the period differs, and
  # declaring it in ref_vary gives the same ratios
  intervals_all <- data.frame(start = 0, end = 8, cmax = TRUE, ratio.cmax = TRUE)
  d_res_all <-
    suppressWarnings(suppressMessages(as.data.frame(pk.nca(PKNCAdata(
      o_conc, intervals = intervals_all, group_ref = data.frame(treatment = "iv")
    )))))
  d_all <- d_res_all[d_res_all$PPTESTCD == "ratio.cmax" & d_res_all$treatment == "oral", ]
  d_all <- d_all[order(d_all$subject), ]
  expect_equal(d_all$PPORRES, c(NA_real_, NA_real_))
  expect_equal(
    d_all$exclude[1],
    "No reference profile is available for treatment=oral, period=1, subject=1:  the nearest (treatment=iv, period=2) also differs in 'period', which `group_ref` does not name (a column belongs in `ref_vary` only when the same subject's profile at another value of it is a valid reference, as another period of a crossover is)"
  )
  d_res_vary <-
    suppressMessages(as.data.frame(pk.nca(PKNCAdata(
      o_conc, intervals = intervals_all, group_ref = data.frame(treatment = "iv"), ref_vary = "period"
    ))))
  d_vary <- d_res_vary[d_res_vary$PPTESTCD == "ratio.cmax" & d_res_vary$treatment == "oral", ]
  d_vary <- d_vary[order(d_vary$subject), ]
  expect_equal(d_vary$PPORRES, c(5/10, 6/12))
})

test_that("a crossover reference in another period is not found without ref_vary", {
  intervals_f <-
    interval_add_secondary(
      intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv")
    )
  expect_false("f.inf.obs_ref_vary" %in% names(intervals_f))
  o_data <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_f,
      options = list(auc.method = "linear")
    )
  expect_error(
    pk.nca(o_data),
    regexp = "group treatment=oral, period=2, subject=1: the value 'totdose' from the reference interval ('ref1') is not available",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_value_missing"
  )
})

test_that("ref_vary takes a crossover's reference from another period", {
  intervals_f <- intervals_period
  for (current_param in c("f.inf.obs", "f.inf.pred", "f.last")) {
    intervals_f <-
      interval_add_secondary(
        intervals_f, param = current_param, reference = data.frame(treatment = "iv"),
        ref_vary = "period"
      )
    expect_equal(intervals_f[[paste0(current_param, "_ref_vary")]], c(NA, "period"))
  }
  # f.obs and f.pred in one interval mix AUCinf,obs and AUCinf,pred on purpose
  expect_warning(
    o_data <-
      PKNCAdata(
        o_conc_period, o_dose_period, intervals = intervals_f,
        options = list(auc.method = "linear")
      ),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_warning(res <- pk.nca(o_data), class = "pknca_warning_interval_inconsistent_parameters")
  d_res <- as.data.frame(res)
  # The hand-computed inputs
  expect_equal(period_values(d_res[d_res$treatment %in% "iv", ], "auclast"), c(50.25, 100.5))
  expect_equal(period_values(d_res[d_res$treatment %in% "oral", ], "totdose"), c(20, 20))
  expect_equal(period_values(d_res, "f.last"), f_last_period)
  expect_equal(period_values(d_res, "f.inf.obs"), f_obs_period)
  expect_equal(period_values(d_res, "f.inf.pred"), f_obs_period)
  d_f <- d_res[d_res$PPTESTCD %in% "f.inf.obs", ]
  d_f <- d_f[order(d_f$subject), ]
  # Reported on the oral profile, with the IV profile's group alongside
  expect_equal(d_f$period, c(2, 1))
  expect_equal(d_f$treatment_ref, c("iv", "iv"))
  expect_equal(d_f$period_ref, c(1, 2))
  expect_equal(d_f$subject_ref, c(1, 2))
  expect_equal(
    d_f$PPANMETH,
    c(
      "Reference interval: treatment=iv, period=1, 0-Inf",
      "Reference interval: treatment=iv, period=2, 0-Inf"
    )
  )
  # summary() reports each oral period (one subject each) with its value:
  # 0.1365 for subject 2 (period 1) and 0.1707 for subject 1 (period 2)
  d_summary <- as.data.frame(summary(res))
  d_summary_oral <- d_summary[d_summary$treatment %in% "oral", ]
  expect_equal(d_summary_oral$f.inf.obs[order(d_summary_oral$period)], c("0.137", "0.171"))
  expect_equal(d_summary$f.inf.obs[d_summary$treatment %in% "iv"], c(".", "."))
  # The wide layout keeps one row per profile
  d_wide <- as.data.frame(res, out_format = "wide")
  expect_equal(nrow(d_wide), 4L)
  expect_equal(
    d_wide$f.last[order(d_wide$treatment, d_wide$subject)],
    c(NA, NA, f_last_period)
  )
})

test_that("PKNCAdata(ref_vary=) declares the varying columns for every link", {
  intervals_f <- intervals_period
  for (current_param in c("f.inf.obs", "f.last")) {
    intervals_f <-
      interval_add_secondary(
        intervals_f, param = current_param, reference = data.frame(treatment = "iv")
      )
  }
  o_data <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_f,
      options = list(auc.method = "linear"), ref_vary = "period"
    )
  expect_equal(o_data$ref_vary, "period")
  expect_output(
    print(o_data),
    regexp = "With secondary-parameter references that may differ in (ref_vary): period",
    fixed = TRUE
  )
  d_res <- as.data.frame(pk.nca(o_data))
  expect_equal(period_values(d_res, "f.inf.obs"), f_obs_period)
  expect_equal(period_values(d_res, "f.last"), f_last_period)

  # An empty declaration on the link overrides the data-level default
  intervals_none <-
    interval_add_secondary(
      intervals_f, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = character(0)
    )
  expect_equal(intervals_none$f.inf.obs_ref_vary, c(NA, ""))
  o_data_none <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_none,
      options = list(auc.method = "linear"), ref_vary = "period"
    )
  expect_error(pk.nca(o_data_none), class = "pknca_error_secondary_ref_value_missing")

  # Hand-written declarations parse the same way, separated by commas or spaces
  intervals_hand <- intervals_f
  intervals_hand$f.inf.obs_ref_vary <- c(NA, " period ")
  intervals_hand$f.last_ref_vary <- c(NA, "period,")
  o_data_hand <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_hand,
      options = list(auc.method = "linear")
    )
  d_res_hand <- as.data.frame(pk.nca(o_data_hand))
  expect_equal(period_values(d_res_hand, "f.inf.obs"), f_obs_period)
  expect_equal(period_values(d_res_hand, "f.last"), f_last_period)
})

test_that("an automatic link takes the reference from another period", {
  intervals_auto <-
    data.frame(
      treatment = c("iv", "oral"), start = 0, end = Inf,
      aucinf.obs = TRUE, f.inf.obs = c(FALSE, TRUE)
    )
  o_data <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_auto,
      options = list(auc.method = "linear"),
      group_ref = data.frame(treatment = "iv"), ref_vary = "period"
    )
  expect_message(
    res <- pk.nca(o_data),
    regexp = "Secondary parameter 'f.inf.obs': using (treatment=iv, 0-Inf) as the reference interval 'autoref1'.",
    fixed = TRUE,
    class = "pknca_message_secondary_ref_created"
  )
  expect_equal(period_values(as.data.frame(res), "f.inf.obs"), f_obs_period)
  # Without ref_vary the subject's IV profile differs in the period as well as
  # the treatment, and another subject's IV profile is not a candidate, so
  # nothing is linked
  o_data_tie <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_auto,
      options = list(auc.method = "linear"),
      group_ref = data.frame(treatment = "iv")
    )
  expect_warning(
    res_tie <- pk.nca(o_data_tie),
    class = "pknca_warning_secondary_auto_reference"
  )
  expect_equal(period_values(as.data.frame(res_tie), "f.inf.obs"), c(NA_real_, NA_real_))

  # interval_add_secondary() derives and writes the same link from the data
  o_data_written <-
    interval_add_secondary(
      PKNCAdata(
        o_conc_period, o_dose_period, intervals = intervals_period,
        options = list(auc.method = "linear"),
        group_ref = data.frame(treatment = "iv")
      ),
      param = "f.inf.obs", ref_vary = "period"
    )
  expect_equal(o_data_written$intervals$f.inf.obs_ref, c(NA, "ref1"))
  expect_equal(o_data_written$intervals$f.inf.obs_ref_vary, c(NA, "period"))
  expect_equal(period_values(as.data.frame(pk.nca(o_data_written)), "f.inf.obs"), f_obs_period)
})

# A replicate design:  subject 1 receives IV in periods 1 and 3 around the oral
# dose in period 2.  `occasion` counts the administrations of each treatment.
d_conc_replicate <-
  rbind(
    data.frame(
      subject = 1, period = 1, occasion = 1, treatment = "iv",
      time = c(0, 1, 2, 4, 8), conc = c(32, 16, 8, 2, 0.125)
    ),
    data.frame(
      subject = 1, period = 2, occasion = 1, treatment = "oral",
      time = c(0, 1, 2, 4, 8), conc = 0.5*c(0, 16, 8, 2, 0.125)
    ),
    data.frame(
      subject = 1, period = 3, occasion = 2, treatment = "iv",
      time = c(0, 1, 2, 4, 8), conc = 2*c(32, 16, 8, 2, 0.125)
    )
  )
d_dose_replicate <-
  data.frame(
    subject = 1, period = 1:3, occasion = c(1, 1, 2), treatment = c("iv", "oral", "iv"),
    time = 0, dose = c(10, 20, 10)
  )

test_that("a reference given twice is ambiguous unless the link names its occasion", {
  o_conc_rep <- PKNCAconc(d_conc_replicate, conc~time|treatment+period+subject)
  o_dose_rep <- PKNCAdose(d_dose_replicate, dose~time|treatment+period+subject)
  intervals_f <-
    interval_add_secondary(
      intervals_period, param = "f.last", reference = data.frame(treatment = "iv"),
      ref_vary = "period"
    )
  o_data <-
    PKNCAdata(
      o_conc_rep, o_dose_rep, intervals = intervals_f,
      options = list(auc.method = "linear")
    )
  expect_error(
    pk.nca(o_data),
    regexp = "The secondary parameter 'f.last' has more than one reference for group treatment=oral, period=2, subject=1, because 'period' may differ from the interval's own:  (period=1), (period=3).",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_ambiguous"
  )

  # An automatic link degrades to NA with the reason instead
  o_data_auto <-
    PKNCAdata(
      o_conc_rep, o_dose_rep,
      intervals =
        data.frame(
          treatment = c("iv", "oral"), start = 0, end = Inf,
          auclast = c(TRUE, FALSE), f.last = c(FALSE, TRUE)
        ),
      options = list(auc.method = "linear"),
      group_ref = data.frame(treatment = "iv"), ref_vary = "period"
    )
  expect_warning(
    expect_message(
      res_auto <- pk.nca(o_data_auto),
      class = "pknca_message_secondary_ref_created"
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  d_auto <- as.data.frame(res_auto)
  d_f <- d_auto[d_auto$PPTESTCD %in% "f.last", ]
  expect_equal(d_f$PPORRES, NA_real_)
  expect_equal(
    d_f$exclude,
    "More than one reference profile matches where 'period' may differ ((period=1), (period=3))"
  )
  expect_equal(d_f$PPANMETH, NA_character_)
  expect_equal(d_f$period_ref, NA_real_)

  # Grouping by the occasion and naming it in the reference resolves it
  o_conc_occ <- PKNCAconc(d_conc_replicate, conc~time|treatment+occasion+period+subject)
  o_dose_occ <- PKNCAdose(d_dose_replicate, dose~time|treatment+occasion+period+subject)
  intervals_occ <-
    data.frame(
      treatment = c("iv", "iv", "oral"), occasion = c(1, 2, 1),
      start = 0, end = Inf, auclast = TRUE
    )
  intervals_occ <-
    interval_add_secondary(
      intervals_occ, param = "f.last",
      reference = data.frame(treatment = "iv", occasion = 2),
      target_groups = data.frame(treatment = "oral"),
      ref_vary = "period"
    )
  o_data_occ <-
    PKNCAdata(
      o_conc_occ, o_dose_occ, intervals = intervals_occ,
      options = list(auc.method = "linear")
    )
  d_occ <- as.data.frame(pk.nca(o_data_occ))
  d_f_occ <- d_occ[d_occ$PPTESTCD %in% "f.last", ]
  # The second IV administration (period 3, twice the base profile)
  expect_equal(d_f_occ$PPORRES, (0.5*34.25/20)/(2*50.25/10))
  expect_equal(d_f_occ$period_ref, 3)
  expect_equal(
    d_f_occ$PPANMETH,
    "Reference interval: treatment=iv, occasion=2, period=3, 0-Inf"
  )
})

test_that("a varying column never reaches another subject's profile", {
  # A parallel design:  each subject receives one treatment, so no oral profile
  # has an IV reference of its own in any period
  d_conc_parallel <- d_conc_period[d_conc_period$period == 1, ]
  d_dose_parallel <- d_dose_period[d_dose_period$period == 1, ]
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc_parallel, conc~time|treatment+period+subject),
      PKNCAdose(d_dose_parallel, dose~time|treatment+period+subject),
      intervals =
        interval_add_secondary(
          intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
          ref_vary = "period"
        ),
      options = list(auc.method = "linear")
    )
  expect_error(
    pk.nca(o_data),
    regexp = "group treatment=oral, period=1, subject=2: the value 'totdose' from the reference interval ('ref1') is not available",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_value_missing"
  )
  # ... and the subject column cannot be declared as varying
  expect_error(
    PKNCAdata(o_conc_period, o_dose_period, intervals = intervals_period, ref_vary = "subject"),
    regexp = "may not name the subject column ('subject')",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_invalid"
  )
})

test_that("a varying column that the reference interval names stays pinned", {
  # The single-subject crossover of the bioavailability tests:  declaring the
  # treatment as varying changes nothing, because the reference interval names
  # it.
  intervals_basis <-
    data.frame(treatment = c("ref", "test"), start = 0, end = Inf, auclast = TRUE, totdose = TRUE)
  intervals_basis <-
    interval_add_secondary(
      intervals_basis, param = "f.last", reference = data.frame(treatment = "ref")
    )
  o_data <-
    PKNCAdata(
      o_conc_cross, o_dose_cross, intervals = intervals_basis,
      options = list(auc.method = "linear"), ref_vary = "treatment"
    )
  d_res <- as.data.frame(pk.nca(o_data))
  expect_equal(d_res$PPORRES[d_res$PPTESTCD %in% "f.last"], (24.5/50)/(41/100))
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "f.last"],
    "Reference interval: treatment=ref, 0-Inf"
  )
})

test_that("the varying-column declarations are validated", {
  # The argument
  expect_error(
    interval_add_secondary(
      intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = NA_character_
    ),
    class = "pknca_error_secondary_ref_vary_invalid"
  )
  expect_error(
    interval_add_secondary(
      intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = "period,subject"
    ),
    regexp = "per-link declarations need group column names without spaces or commas: 'period,subject'.  Give such a column to PKNCAdata(ref_vary = ) instead.",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_invalid"
  )
  o_data <- PKNCAdata(o_conc_period, o_dose_period, intervals = intervals_period)
  expect_error(
    interval_add_secondary(
      o_data, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = "visit"
    ),
    regexp = "`ref_vary` must name group columns of the concentration data; not group columns: visit",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_invalid"
  )
  expect_error(
    PKNCAdata(o_conc_period, o_dose_period, intervals = intervals_period, ref_vary = 1),
    regexp = "`ref_vary` must be a character vector of unique group column names",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_invalid"
  )
  expect_error(
    PKNCAdata(o_conc_cross, o_dose_cross, intervals = intervals_period, ref_vary = "period"),
    regexp = "`ref_vary` must name group columns of the concentration data; not group columns: period",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_invalid"
  )
  # The intervals column, without data
  intervals_f <-
    interval_add_secondary(
      intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = "period"
    )
  intervals_numeric <- intervals_f
  intervals_numeric$f.inf.obs_ref_vary <- c(NA, 1)
  expect_error(
    check.interval.specification(intervals_numeric),
    regexp = "Column 'f.inf.obs_ref_vary' must be character, holding group column names separated by commas",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_invalid"
  )
  intervals_unrequested <- intervals_f
  intervals_unrequested$f.inf.obs_ref_vary <- "period"
  expect_error(
    check.interval.specification(intervals_unrequested),
    regexp = "Column 'f.inf.obs_ref_vary' declares varying reference groups in row(s) 1 where 'f.inf.obs' is not requested.",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_without_request"
  )
  intervals_primary <- intervals_period
  intervals_primary$aucinf.obs_ref_vary <- "period"
  expect_error(
    check.interval.specification(intervals_primary),
    regexp = "Column 'aucinf.obs_ref_vary' declares varying reference groups for 'aucinf.obs', which is not a secondary parameter",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_not_secondary"
  )
  # An unfilled (all-NA logical) column is accepted as character
  intervals_unfilled <- intervals_f
  intervals_unfilled$f.inf.obs_ref_vary <- NA
  expect_equal(
    check.interval.specification(intervals_unfilled)$f.inf.obs_ref_vary,
    c(NA_character_, NA_character_)
  )
  # The intervals column, against the data
  intervals_visit <- intervals_f
  intervals_visit$f.inf.obs_ref_vary <- c(NA, "period visit")
  expect_error(
    assert_intervals(intervals_visit, o_data),
    regexp = "Column 'f.inf.obs_ref_vary' must name group columns of the concentration data; not group columns: visit",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_vary_invalid"
  )
  expect_equal(assert_intervals(intervals_f, o_data), intervals_f)
  # The column name is reserved for the linkage
  expect_error(
    add.interval.col(
      name = "f.inf.obs_ref_vary", FUN = NA, values = c(FALSE, TRUE),
      unit_type = "fraction", pretty_name = "x", desc = "x"
    ),
    class = "pknca_error_param_name_reserved"
  )
})

test_that("a varying-column declaration is part of the linkage, not of the interval", {
  intervals_f <-
    interval_add_secondary(
      intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = "period"
    )
  # Not a column that says which interval a row is
  expect_false("f.inf.obs_ref_vary" %in% PKNCA:::interval_describe_cols(intervals_f))
  # Rows of one interval may declare different varying columns
  intervals_split <- intervals_f[c(1, 2, 2), ]
  intervals_split$interval_id <- c("ref1", "oral", "oral")
  intervals_split$f.inf.obs_ref_vary <- c(NA, "period", "")
  expect_equal(
    check.interval.specification(intervals_split)$f.inf.obs_ref_vary,
    c(NA, "period", "")
  )
  # Removing the parameter removes its declaration with its pointer
  intervals_removed <- interval_remove_param(intervals_f, "f.inf.obs")
  expect_equal(intervals_removed$f.inf.obs_ref, c(NA_character_, NA_character_))
  expect_equal(intervals_removed$f.inf.obs_ref_vary, c(NA_character_, NA_character_))
})

test_that("removing a secondary parameter keeps a numeric pointer column numeric", {
  intervals_numeric <-
    data.frame(
      treatment = c("ref", "test"), start = 0, end = Inf, interval_id = c(1, NA),
      auclast = TRUE, totdose = TRUE, f.last = c(FALSE, TRUE), f.last_ref = c(NA, 1)
    )
  intervals_removed <- interval_remove_param(intervals_numeric, "f.last")
  expect_equal(intervals_removed$f.last_ref, c(NA_real_, NA_real_))
  # ... so the result still validates against the numeric interval_id
  expect_equal(
    check.interval.specification(intervals_removed)$f.last_ref,
    c(NA_real_, NA_real_)
  )
})

# Plasma and urine in two periods, with renal clearance requested on a plasma
# interval, so that the requesting profiles are themselves spot samples
d_conc_two_periods <-
  data.frame(
    subject = 1, period = rep(1:2, each = 4),
    PCSPEC = rep(rep(c("plasma", "urine"), each = 2), 2),
    time = rep(c(0, 12), 4), conc = 1,
    vol = rep(c(NA, NA, 100, 100), 2)
  )
o_conc_two_periods <-
  PKNCAconc(d_conc_two_periods, conc~time|PCSPEC+period+subject, volume = "vol")
intervals_two_periods <-
  data.frame(PCSPEC = "plasma", start = 0, end = 24, auclast = TRUE, clr.last = TRUE)

# What the finder derives for the renal clearance of the first intervals row
find_two_periods <- function(intervals, ref_vary) {
  PKNCA:::find_secondary_reference(
    intervals, row = 1, param = "clr.last",
    info = PKNCA:::secondary_param_info("clr.last"), conc = o_conc_two_periods,
    group_ref = NULL, ref_vary = ref_vary
  )
}

test_that("a spot-sample profile requesting renal clearance is the reference itself in any period", {
  # The plasma profile is what an interval collection references, whether or
  # not the period varies and whether or not the intervals pin it
  itself <- "The profile is the reference itself (it has no collection volume)"
  expect_equal(find_two_periods(intervals_two_periods, "period"), itself)
  expect_equal(find_two_periods(intervals_two_periods, character(0)), itself)
  intervals_pinned <- intervals_two_periods
  intervals_pinned$period <- 2
  expect_equal(find_two_periods(intervals_pinned, "period"), itself)
})

test_that("a varying column the intervals carry is pinned by the reference interval", {
  # Each oral interval names its period and points at the IV interval of the
  # other period, so the declared period is pinned and changes nothing
  intervals_pinned <-
    data.frame(
      treatment = c("iv", "iv", "oral", "oral"), period = c(1, 2, 2, 1),
      start = 0, end = Inf, interval_id = c("iv1", "iv2", NA, NA),
      aucinf.obs = TRUE, totdose = TRUE,
      f.inf.obs = c(FALSE, FALSE, TRUE, TRUE), f.inf.obs_ref = c(NA, NA, "iv1", "iv2"),
      f.inf.obs_ref_vary = c(NA, NA, "period", "period")
    )
  o_data <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_pinned,
      options = list(auc.method = "linear")
    )
  d_res <- as.data.frame(pk.nca(o_data))
  expect_equal(period_values(d_res, "f.inf.obs"), f_obs_period)
  expect_equal(
    d_res$PPANMETH[d_res$PPTESTCD %in% "f.inf.obs"][order(d_res$subject[d_res$PPTESTCD %in% "f.inf.obs"])],
    c(
      "Reference interval: treatment=iv, period=1, 0-Inf",
      "Reference interval: treatment=iv, period=2, 0-Inf"
    )
  )
  # Pointing subject 2's oral period 1 at the IV interval of period 1 does not
  # free the period:  subject 2 has no IV profile in period 1
  intervals_wrong <- intervals_pinned
  intervals_wrong$f.inf.obs_ref <- c(NA, NA, "iv1", "iv1")
  o_data_wrong <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_wrong,
      options = list(auc.method = "linear")
    )
  expect_error(
    pk.nca(o_data_wrong),
    regexp = "group treatment=oral, period=1, subject=2: the value 'totdose' from the reference interval ('iv1') is not available",
    fixed = TRUE,
    class = "pknca_error_secondary_ref_value_missing"
  )
})

test_that("a link's own varying columns override a different data-level default", {
  intervals_f <-
    interval_add_secondary(
      intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = "period"
    )
  # The data-level default names the treatment, which the reference interval
  # pins, so on its own it would not find the IV period
  o_data <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_f,
      options = list(auc.method = "linear"), ref_vary = "treatment"
    )
  expect_equal(period_values(as.data.frame(pk.nca(o_data)), "f.inf.obs"), f_obs_period)
  intervals_default <- intervals_f
  intervals_default$f.inf.obs_ref_vary <- NA_character_
  o_data_default <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_default,
      options = list(auc.method = "linear"), ref_vary = "treatment"
    )
  expect_error(pk.nca(o_data_default), class = "pknca_error_secondary_ref_value_missing")
})

test_that("an empty data-level ref_vary is the same as none", {
  o_data <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_period, ref_vary = character(0)
    )
  expect_null(o_data$ref_vary)
  printed <- utils::capture.output(print(o_data))
  expect_false(any(grepl(pattern = "ref_vary", x = printed, fixed = TRUE)))
})

test_that("interval_add_secondary() rejects arguments it does not take", {
  expect_error(
    interval_add_secondary(
      intervals_sec_bare, param = "clr.last", reference = data.frame(PCSPEC = "plasma"),
      start = 0
    ),
    class = "pknca_error_unknown_argument",
    regexp = "interval_add_secondary\\(\\): `start`\\..*target_groups"
  )
  o_data_bare <- PKNCAdata(o_conc_sec, intervals = intervals_sec_bare)
  expect_error(
    interval_add_secondary(
      o_data_bare, param = "clr.last", reference = data.frame(PCSPEC = "plasma"),
      refid = "plasma"
    ),
    class = "pknca_error_unknown_argument",
    regexp = "^Unknown argument\\(s\\) to interval_add_secondary\\(\\): `refid` \\(did you mean `ref_id`\\?\\)\\.$"
  )
  expect_error(
    interval_add_secondary(
      o_data_bare, param = "clr.last", reference = data.frame(PCSPEC = "plasma"),
      foo_unused = "plasma"
    ),
    class = "pknca_error_unknown_argument",
    regexp = "^Unknown argument\\(s\\) to interval_add_secondary\\(\\): `foo_unused`\\.$"
  )
})

# Post-hoc exclusion propagation across secondary links -------------------

test_that("post-hoc exclude_nca_span.ratio() propagates from reference IV interval to oral f.inf.obs", {
  # Subject 1: IV terminal phase spans 2-8 h with t1/2 ~ 10 h (span.ratio < 2);
  # oral terminal phase spans 2-48 h with t1/2 ~ 10 h (span.ratio > 2).
  # Subject 2: both IV and oral have long terminal spans (span.ratio > 2).
  t_short <- c(0, 1, 2, 4, 8)
  t_long <- c(0, 1, 2, 4, 8, 16, 32, 48)
  k <- log(2) / 10
  d_conc_f <-
    rbind(
      data.frame(subject = 1, treatment = "iv", time = t_short, conc = 100 * exp(-k * t_short)),
      data.frame(
        subject = 1, treatment = "oral", time = t_long,
        conc = c(0, 20, 25 * exp(-k * (t_long[-(1:2)] - 2)))
      ),
      data.frame(subject = 2, treatment = "iv", time = t_long, conc = 100 * exp(-k * t_long)),
      data.frame(
        subject = 2, treatment = "oral", time = t_long,
        conc = c(0, 30, 40 * exp(-k * (t_long[-(1:2)] - 2)))
      )
    )
  d_dose_f <-
    expand.grid(subject = 1:2, treatment = c("iv", "oral"), stringsAsFactors = FALSE)
  d_dose_f$time <- 0
  d_dose_f$dose <- 100
  d_dose_f$route <- ifelse(d_dose_f$treatment == "iv", "intravascular", "extravascular")

  intervals_f <-
    interval_add_secondary(
      data.frame(
        treatment = c("iv", "oral"),
        start = 0, end = Inf,
        half.life = TRUE, span.ratio = TRUE, aucinf.obs = TRUE, aucpext.inf.obs = TRUE
      ),
      param = "f.inf.obs",
      reference = data.frame(treatment = "iv")
    )
  o_data_f <-
    PKNCAdata(
      PKNCAconc(d_conc_f, conc ~ time | treatment + subject),
      PKNCAdose(d_dose_f, dose ~ time | treatment + subject, route = "route"),
      intervals = intervals_f
    )
  res <- pk.nca(o_data_f)
  d_before <- as.data.frame(res)

  # Confirm fixture setup: only subject 1 IV has span.ratio < 2; both f.inf.obs
  # are calculated and unexcluded before exclude().
  expect_lt(
    d_before$PPORRES[d_before$subject == 1 & d_before$treatment == "iv" & d_before$PPTESTCD == "span.ratio"],
    2
  )
  expect_gt(
    d_before$PPORRES[d_before$subject == 1 & d_before$treatment == "oral" & d_before$PPTESTCD == "span.ratio"],
    2
  )
  expect_gt(
    d_before$PPORRES[d_before$subject == 2 & d_before$treatment == "iv" & d_before$PPTESTCD == "span.ratio"],
    2
  )
  expect_equal(
    d_before$exclude[d_before$PPTESTCD == "f.inf.obs"],
    c(NA_character_, NA_character_)
  )

  res_excl <- exclude(res, FUN = exclude_nca_span.ratio())
  d_after <- as.data.frame(res_excl)

  # Subject 1 IV aucinf.obs is excluded; subject 1 oral aucinf.obs stays unexcluded
  expect_equal(
    d_after$exclude[d_after$subject == 1 & d_after$treatment == "iv" & d_after$PPTESTCD == "aucinf.obs"],
    "span.ratio < 2"
  )
  expect_true(
    is.na(d_after$exclude[d_after$subject == 1 & d_after$treatment == "oral" & d_after$PPTESTCD == "aucinf.obs"])
  )
  # Subject 1 oral f.inf.obs is excluded with a reason naming the IV reference
  expect_equal(
    d_after$exclude[d_after$subject == 1 & d_after$treatment == "oral" & d_after$PPTESTCD == "f.inf.obs"],
    "Reference aucinf.obs (treatment=iv, 0-Inf): span.ratio < 2"
  )
  # Subject 2 oral f.inf.obs stays unexcluded
  expect_true(
    is.na(d_after$exclude[d_after$subject == 2 & d_after$treatment == "oral" & d_after$PPTESTCD == "f.inf.obs"])
  )

  # summary() excludes subject 1's f.inf.obs and summarizes only subject 2's
  s_after <- as.data.frame(summary(res_excl))
  s_oral <- s_after[s_after$treatment == "oral", ]
  f_s2 <- d_after$PPORRES[d_after$subject == 2 & d_after$treatment == "oral" & d_after$PPTESTCD == "f.inf.obs"]
  expect_equal(s_oral$f.inf.obs, sprintf("%.3f, n=1", f_s2))

  # Single-subject case: when the sole subject's f.inf.obs is excluded, summary()
  # reports NC rather than the excluded value
  res_s1 <- dplyr::filter(res, subject == 1)
  res_s1_excl <- exclude(res_s1, FUN = exclude_nca_span.ratio())
  expect_equal(
    as.data.frame(summary(res_s1_excl))$f.inf.obs[as.data.frame(summary(res_s1_excl))$treatment == "oral"],
    "NC"
  )

  # Repeated exclude() calls are idempotent and append distinct new reasons cleanly
  res_excl_twice <- exclude(res_excl, FUN = exclude_nca_span.ratio())
  expect_equal(
    as.data.frame(res_excl_twice)$exclude[
      as.data.frame(res_excl_twice)$subject == 1 &
        as.data.frame(res_excl_twice)$treatment == "oral" &
        as.data.frame(res_excl_twice)$PPTESTCD == "f.inf.obs"
    ],
    "Reference aucinf.obs (treatment=iv, 0-Inf): span.ratio < 2"
  )
  res_excl_two_rules <- exclude(res_excl, FUN = exclude_nca_max.aucinf.pext(1))
  expect_equal(
    as.data.frame(res_excl_two_rules)$exclude[
      as.data.frame(res_excl_two_rules)$subject == 1 &
        as.data.frame(res_excl_two_rules)$treatment == "oral" &
        as.data.frame(res_excl_two_rules)$PPTESTCD == "f.inf.obs"
    ],
    "Reference aucinf.obs (treatment=iv, 0-Inf): span.ratio < 2; aucpext > 1; Reference aucinf.obs (treatment=iv, 0-Inf): aucpext > 1"
  )
})

test_that("post-hoc exclusions propagate from plasma aucinf.obs to urine clr.inf.obs", {
  t_short <- c(0, 1, 2, 4, 8)
  k <- log(2) / 10
  d_conc_clr <-
    rbind(
      data.frame(subject = 1, PCSPEC = "plasma", time = t_short, conc = 100 * exp(-k * t_short), vol = NA_real_),
      data.frame(subject = 1, PCSPEC = "urine", time = c(0, 4), conc = c(5, 3), vol = c(100, 150))
    )
  o_conc_clr <- PKNCAconc(d_conc_clr, conc ~ time | PCSPEC + subject, volume = "vol")

  # Explicit linkage via interval_add_secondary()
  intervals_clr <-
    interval_add_secondary(
      data.frame(
        PCSPEC = c("plasma", "urine"),
        start = 0, end = Inf,
        half.life = c(TRUE, FALSE),
        span.ratio = c(TRUE, FALSE),
        aucinf.obs = c(TRUE, FALSE),
        ae = c(FALSE, TRUE)
      ),
      param = "clr.inf.obs",
      reference = data.frame(PCSPEC = "plasma")
    )
  res_exp <- pk.nca(PKNCAdata(o_conc_clr, intervals = intervals_clr))
  res_exp_excl <- exclude(res_exp, FUN = exclude_nca_span.ratio())
  d_exp <- as.data.frame(res_exp_excl)

  expect_equal(
    d_exp$exclude[d_exp$PCSPEC == "plasma" & d_exp$PPTESTCD == "aucinf.obs"],
    "span.ratio < 2"
  )
  expect_true(is.na(d_exp$exclude[d_exp$PCSPEC == "urine" & d_exp$PPTESTCD == "ae"]))
  expect_equal(
    d_exp$exclude[d_exp$PCSPEC == "urine" & d_exp$PPTESTCD == "clr.inf.obs"],
    "Reference aucinf.obs (PCSPEC=plasma, 0-Inf): span.ratio < 2"
  )

  # Manual mask exclusion on plasma aucinf.obs also propagates to clr.inf.obs
  mask_plasma_auc <- res_exp$result$PCSPEC == "plasma" & res_exp$result$PPTESTCD == "aucinf.obs"
  res_mask <- exclude(res_exp, reason = "Unreliable plasma tail", mask = mask_plasma_auc)
  expect_equal(
    as.data.frame(res_mask)$exclude[as.data.frame(res_mask)$PPTESTCD == "clr.inf.obs"],
    "Reference aucinf.obs (PCSPEC=plasma, 0-Inf): Unreliable plasma tail"
  )

  # Automatic linkage (no _ref column in user intervals) also propagates
  intervals_auto <-
    data.frame(
      PCSPEC = "urine", start = 0, end = Inf,
      ae = TRUE, clr.inf.obs = TRUE
    )
  res_auto <- suppressMessages(pk.nca(PKNCAdata(o_conc_clr, intervals = intervals_auto)))
  res_auto_excl <- exclude(res_auto, FUN = exclude_nca_span.ratio())
  expect_equal(
    as.data.frame(res_auto_excl)$exclude[as.data.frame(res_auto_excl)$PPTESTCD == "clr.inf.obs"],
    "Reference aucinf.obs (PCSPEC=plasma, 0-Inf): span.ratio < 2"
  )

  # Interval-AUC renal clearance (clr.int.inf.obs) is not excluded when
  # exclude_nca_span.ratio() leaves plasma aucint.inf.obs unexcluded
  intervals_int <-
    interval_add_secondary(
      data.frame(
        PCSPEC = c("plasma", "urine"),
        start = 0, end = 12,
        half.life = c(TRUE, FALSE),
        span.ratio = c(TRUE, FALSE),
        aucint.inf.obs = c(TRUE, FALSE),
        ae = c(FALSE, TRUE)
      ),
      param = "clr.int.inf.obs",
      reference = data.frame(PCSPEC = "plasma")
    )
  res_int <- suppressWarnings(pk.nca(PKNCAdata(o_conc_clr, intervals = intervals_int)))
  res_int_excl <- exclude(res_int, FUN = exclude_nca_span.ratio())
  d_int <- as.data.frame(res_int_excl)
  expect_equal(
    d_int$exclude[d_int$PCSPEC == "plasma" & d_int$PPTESTCD == "half.life"],
    "span.ratio < 2"
  )
  expect_true(is.na(d_int$exclude[d_int$PCSPEC == "plasma" & d_int$PPTESTCD == "aucint.inf.obs"]))
  expect_true(is.na(d_int$exclude[d_int$PCSPEC == "urine" & d_int$PPTESTCD == "clr.int.inf.obs"]))
})

test_that("post-hoc exclusion propagation handles ref_vary, no-op exclude(), and filtered results", {
  # Crossover with ref_vary = "period": oral in period 2 references IV in period 1
  intervals_f <-
    interval_add_secondary(
      intervals_period, param = "f.inf.obs", reference = data.frame(treatment = "iv"),
      ref_vary = "period"
    )
  o_data_p <-
    PKNCAdata(
      o_conc_period, o_dose_period, intervals = intervals_f,
      options = list(auc.method = "linear")
    )
  res_p <- pk.nca(o_data_p)
  mask_iv_s1 <-
    res_p$result$subject == 1 &
    res_p$result$treatment == "iv" &
    res_p$result$PPTESTCD == "aucinf.obs"
  res_p_excl <- exclude(res_p, reason = "Bad IV fit", mask = mask_iv_s1)
  d_p <- as.data.frame(res_p_excl)
  expect_equal(
    d_p$exclude[d_p$subject == 1 & d_p$treatment == "oral" & d_p$PPTESTCD == "f.inf.obs"],
    "Reference aucinf.obs (treatment=iv, period=1, 0-Inf): Bad IV fit"
  )
  expect_true(
    is.na(d_p$exclude[d_p$subject == 2 & d_p$treatment == "oral" & d_p$PPTESTCD == "f.inf.obs"])
  )

  # Filtering out the reference interval before exclude() does not error
  res_oral_only <- dplyr::filter(res_p, treatment == "oral")
  expect_no_error(res_oral_excl <- exclude(res_oral_only, reason = "None", mask = rep(FALSE, nrow(res_oral_only$result))))
  expect_true(all(is.na(as.data.frame(res_oral_excl)$exclude)))

  # When a reference was already excluded during pk.nca(), a no-op exclude()
  # does not duplicate the reason and keeps the original provenance
  d_conc_x <- data.frame(
    subject = 1,
    PCSPEC = rep(c("plasma", "urine"), times = c(3, 2)),
    time = c(0, 2, 4, 0, 6),
    conc = c(10, 8, 7, 2, 1),
    vol = c(NA, NA, NA, 100, 150)
  )
  intervals_x <- data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0, end = 6,
    interval_id = c("plasma06", NA),
    aucinf.obs = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.inf.obs = c(FALSE, TRUE),
    clr.inf.obs_ref = c(NA, "plasma06")
  )
  res_x <- suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_x, conc ~ time | PCSPEC + subject, volume = "vol"),
    intervals = intervals_x,
    options = list(auc.method = "linear")
  )))
  res_x_noop <- exclude(res_x, reason = "Nothing", mask = rep(FALSE, nrow(res_x$result)))
  expect_equal(as.data.frame(res_x_noop)$exclude, as.data.frame(res_x)$exclude)
  expect_identical(
    attr(res_x_noop, "provenance", exact = TRUE),
    attr(res_x, "provenance", exact = TRUE)
  )

  # With frac_unbound, excluding a reference row in total concentration affects
  # only total concentration's secondary result and leaves unbound untouched
  d_conc_fu <-
    rbind(
      data.frame(subject = 1, treatment = "iv", time = c(0, 1, 2, 4, 8), conc = c(100, 70, 50, 25, 12.5), fu = 0.2),
      data.frame(subject = 1, treatment = "oral", time = c(0, 1, 2, 4, 8), conc = c(0, 20, 30, 15, 7.5), fu = 0.2)
    )
  d_dose_fu <- data.frame(subject = 1, treatment = c("iv", "oral"), time = 0, dose = 100)
  intervals_fu <-
    interval_add_secondary(
      data.frame(treatment = c("iv", "oral"), start = 0, end = Inf, auclast = TRUE),
      param = "f.last",
      reference = data.frame(treatment = "iv")
    )
  res_fu <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_fu, conc ~ time | treatment + subject, frac_unbound = "fu"),
    PKNCAdose(d_dose_fu, dose ~ time | treatment + subject),
    intervals = intervals_fu
  ))
  mask_total_iv <-
    res_fu$result$frac_unbound == "total concentration" &
    res_fu$result$treatment == "iv" &
    res_fu$result$PPTESTCD == "auclast"
  res_fu_excl <- exclude(res_fu, reason = "Bad total IV", mask = mask_total_iv)
  d_fu <- as.data.frame(res_fu_excl)
  expect_equal(
    d_fu$exclude[d_fu$frac_unbound == "total concentration" & d_fu$PPTESTCD == "f.last"],
    "Reference auclast (treatment=iv, 0-Inf): Bad total IV"
  )
  expect_true(
    is.na(d_fu$exclude[d_fu$frac_unbound == "unbound concentration" & d_fu$PPTESTCD == "f.last"])
  )
})

test_that("secondary reference exclusion helpers handle degenerate inputs", {
  expect_equal(secondary_format_ref_exclude("aucinf.obs", "0-Inf", NA_character_), character(0))
  expect_equal(secondary_format_ref_exclude("aucinf.obs", "0-Inf", ""), character(0))
  expect_equal(secondary_format_ref_exclude("aucinf.obs", "0-Inf", "; "), character(0))
  expect_equal(secondary_format_ref_exclude("aucinf.obs", "0-Inf", "; ; "), character(0))
  expect_equal(secondary_format_ref_exclude("aucinf.obs", "0-Inf", NULL), character(0))
  expect_equal(
    secondary_format_ref_exclude("aucinf.obs", "treatment=iv, 0-Inf", "a; b; a"),
    c(
      "Reference aucinf.obs (treatment=iv, 0-Inf): a",
      "Reference aucinf.obs (treatment=iv, 0-Inf): b"
    )
  )

  # Empty results and missing links return the object unchanged
  empty_obj <- PKNCAresults(
    result = data.frame(
      subject = numeric(0), start = numeric(0), end = numeric(0),
      PPTESTCD = character(0), PPORRES = numeric(0), exclude = character(0)
    ),
    data = list(),
    exclude = "exclude"
  )
  expect_identical(propagate_secondary_exclusions(empty_obj), empty_obj)
  empty_obj$secondary_links <- list(list(
    param = "f.inf.obs",
    own_group = data.frame(subject = 1),
    own_start = 0, own_end = Inf,
    ref_group = data.frame(subject = 1),
    ref_start = 0, ref_end = Inf,
    ref_targets = "aucinf.obs",
    ref_label = "0-Inf",
    group_cols = "subject"
  ))
  expect_identical(propagate_secondary_exclusions(empty_obj), empty_obj)

  # Links whose group columns are no longer in the results are skipped quietly
  renamed_obj <- PKNCAresults(
    result = data.frame(
      subject = c(1, 1), start = c(0, 0), end = c(24, 24),
      PPTESTCD = c("auclast", "clr.last"), PPORRES = c(10, 2),
      exclude = c("Bad plasma", NA_character_)
    ),
    data = list(),
    exclude = "exclude"
  )
  renamed_obj$secondary_links <- list(list(
    param = "clr.last",
    own_group = data.frame(subject = 1, PCSPEC = "urine"),
    own_start = 0, own_end = 24,
    ref_group = data.frame(subject = 1, PCSPEC = "plasma"),
    ref_start = 0, ref_end = 24,
    ref_targets = "auclast",
    ref_label = "PCSPEC=plasma, 0-24",
    group_cols = c("subject", "PCSPEC")
  ))
  expect_identical(propagate_secondary_exclusions(renamed_obj), renamed_obj)
})

test_that("interval_requested_params() expands by_route dependencies with the union over routes", {
  local_by_route_param(
    "pknca_test_sec_br",
    plain = "auclast",
    iv_bolus = "aucivlast",
    pretty_name = "Test sec by route",
    desc = "Test sec by route"
  )

  row <- check.interval.specification(
    data.frame(start = 0, end = 24, pknca_test_sec_br = TRUE)
  )
  expanded <- PKNCA:::interval_requested_params(row, expand = TRUE)
  expect_equal(
    sort(expanded),
    c("aucivlast", "auclast", "c0", "pknca_test_sec_br")
  )
  expect_equal(
    PKNCA:::interval_requested_params(row, expand = FALSE),
    "pknca_test_sec_br"
  )
})

test_that("group_row_mask() matches rows with defaults and degenerate inputs", {
  d <- data.frame(
    trt = c("A", "A", "B", NA_character_),
    sub = c(1L, 2L, 1L, 1L)
  )
  groups <- data.frame(
    trt = c("A", "B", NA_character_),
    sub = c(1L, 1L, 1L)
  )

  # Defaults: i = 1L, group_cols = names(groups)
  expect_identical(
    group_row_mask(d, groups),
    c(TRUE, FALSE, FALSE, FALSE)
  )
  # Explicit row index and NA matching
  expect_identical(
    group_row_mask(d, groups, i = 2L),
    c(FALSE, FALSE, TRUE, FALSE)
  )
  expect_identical(
    group_row_mask(d, groups, i = 3L),
    c(FALSE, FALSE, FALSE, TRUE)
  )
  # Explicit subset of group_cols
  expect_identical(
    group_row_mask(d, groups, i = 1L, group_cols = "trt"),
    c(TRUE, TRUE, FALSE, FALSE)
  )
  # Named list of scalar overrides
  expect_identical(
    group_row_mask(d, list(trt = "A")),
    c(TRUE, TRUE, FALSE, FALSE)
  )
  expect_identical(
    group_row_mask(d, list()),
    c(TRUE, TRUE, TRUE, TRUE)
  )
  # Degenerate inputs: empty group_cols, 0-row data, single-row data
  expect_identical(
    group_row_mask(d, data.frame(row.names = 1L)),
    c(TRUE, TRUE, TRUE, TRUE)
  )
  expect_identical(
    group_row_mask(d[0, , drop = FALSE], groups),
    logical(0)
  )
  expect_identical(
    group_row_mask(d[1, , drop = FALSE], groups),
    TRUE
  )
})

test_that("find_secondary_reference() reports inexpressible same-row and mixed group references", {
  # Same-row reference: intervals omit PCSPEC while requesting auclast on the row
  d_same <- data.frame(
    subject = 1,
    PCSPEC = c("plasma", "plasma", "urine", "urine"),
    time = c(0, 24, 0, 24),
    conc = c(10, 2, 5, 3),
    volume = c(NA, NA, 100, 100)
  )
  o_data_same <- PKNCAdata(
    PKNCAconc(d_same, conc ~ time | subject + PCSPEC, volume = "volume"),
    intervals = data.frame(start = 0, end = 24, auclast = TRUE, ae = TRUE)
  )
  expect_error(
    interval_add_secondary(o_data_same, param = "clr.last"),
    class = "pknca_error_secondary_needs_ref",
    regexp = "Add 'PCSPEC' to the intervals so the reference can be expressed, or set 'clr\\.last_ref'"
  )

  # Mixed group references: subject 1 references plasma while subject 2 references serum
  d_mixed <- data.frame(
    subject = c(1, 1, 1, 1, 2, 2, 2, 2),
    PCSPEC = c("plasma", "plasma", "urine", "urine", "serum", "serum", "urine", "urine"),
    time = c(0, 24, 0, 24, 0, 24, 0, 24),
    conc = c(10, 2, 5, 3, 10, 2, 5, 3),
    volume = c(NA, NA, 100, 100, NA, NA, 100, 100)
  )
  o_data_mixed <- PKNCAdata(
    PKNCAconc(d_mixed, conc ~ time | subject + PCSPEC, volume = "volume"),
    intervals = data.frame(
      PCSPEC = c("plasma", "serum", "urine"),
      start = 0, end = 24,
      auclast = c(TRUE, TRUE, FALSE),
      ae = c(FALSE, FALSE, TRUE)
    )
  )
  expect_error(
    interval_add_secondary(
      o_data_mixed,
      param = "clr.last",
      target_groups = data.frame(PCSPEC = "urine")
    ),
    class = "pknca_error_secondary_needs_ref",
    regexp = "The interval's groups need different reference profiles \\(PCSPEC=plasma; PCSPEC=serum\\); set 'clr\\.last_ref' or give `group_ref` to PKNCAdata\\(\\)"
  )
})

test_that("interval_add_secondary() narrows multiple same-group references by interval time", {
  intervals_multi <- data.frame(
    subject = c(1, 1, 2, 2, 1, 1, 2, 2),
    PCSPEC = c("plasma", "plasma", "plasma", "plasma", "urine", "urine", "urine", "urine"),
    start = c(0, 0, 0, 0, 0, 0, 0, 0),
    end = c(12, 24, 12, 24, 12, 24, 12, 24),
    auclast = c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE),
    ae = c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE)
  )
  linked <- interval_add_secondary(
    intervals_multi,
    param = "clr.last",
    reference = data.frame(PCSPEC = "plasma")
  )
  plasma_rows <- linked[linked$PCSPEC == "plasma", ]
  urine_rows <- linked[linked$PCSPEC == "urine", ]
  expect_equal(length(unique(plasma_rows$interval_id)), 4L)
  expect_equal(urine_rows$clr.last, rep(TRUE, 4L))
  expect_equal(urine_rows$clr.last_ref, plasma_rows$interval_id)
})

test_that("interval_add_secondary() uses explicit ref_vary when deriving references", {
  d_conc_vary <- data.frame(
    subject = 1,
    period = c(1, 1, 2, 2),
    PCSPEC = c("plasma", "plasma", "urine", "urine"),
    time = c(0, 24, 0, 24),
    conc = c(10, 2, 5, 3),
    volume = c(NA, NA, 100, 100)
  )
  o_data_vary <- PKNCAdata(
    PKNCAconc(d_conc_vary, conc ~ time | period + PCSPEC + subject, volume = "volume"),
    intervals = data.frame(
      PCSPEC = c("plasma", "urine"),
      start = 0, end = 24,
      auclast = c(TRUE, FALSE),
      ae = c(FALSE, TRUE)
    )
  )
  expect_error(
    interval_add_secondary(
      o_data_vary,
      param = "clr.last",
      target_groups = data.frame(PCSPEC = "urine")
    ),
    class = "pknca_error_secondary_needs_ref"
  )
  linked <- interval_add_secondary(
    o_data_vary,
    param = "clr.last",
    target_groups = data.frame(PCSPEC = "urine"),
    ref_vary = "period"
  )
  int_linked <- linked$intervals
  expect_equal(int_linked$clr.last, c(FALSE, TRUE))
  expect_equal(int_linked$clr.last_ref, c(NA_character_, int_linked$interval_id[1]))
  expect_equal(int_linked$clr.last_ref_vary, c(NA_character_, "period"))
})

test_that("pk_nca_secondary() honors skip_empty_auto_failures for unmatched failure rows", {
  results_plasma <- data.frame(
    subject = 1,
    PCSPEC = "plasma",
    start = 0,
    end = 24,
    PPTESTCD = "auclast",
    PPORRES = 144,
    PPANMETH = "",
    exclude = NA_character_
  )
  data_calc <- list(
    intervals = check.interval.specification(
      data.frame(
        PCSPEC = c("plasma", "urine"),
        start = 0,
        end = 24,
        auclast = c(TRUE, FALSE),
        ae = c(FALSE, TRUE)
      )
    ),
    options = list(),
    secondary_auto = list(
      links = data.frame(
        param = character(0), row = integer(0), ref_id = character(0)
      ),
      failures = data.frame(
        PCSPEC = "urine",
        start = 0,
        end = 24,
        param = "clr.last",
        reason = "The interval matches no group in the concentration data"
      ),
      failure_groups = list(NULL),
      groups = list()
    )
  )

  # Default behavior warns even when no results row matches the failure
  expect_warning(
    ret_default <- PKNCA:::pk_nca_secondary(results_plasma, data_calc),
    class = "pknca_warning_secondary_auto_reference",
    regexp = "The interval matches no group in the concentration data"
  )
  expect_equal(ret_default, results_plasma)

  # Skipping empty auto failures suppresses the warning when no row matches
  expect_no_warning(
    ret_skip <- PKNCA:::pk_nca_secondary(
      results_plasma,
      data_calc,
      skip_empty_auto_failures = TRUE
    )
  )
  expect_equal(ret_skip, results_plasma)

  # Failures that do match a results row still warn and emit NA rows
  data_calc_match <- data_calc
  data_calc_match$secondary_auto$failures$PCSPEC <- "plasma"
  data_calc_match$secondary_auto$failures$reason <- "No reference profile"
  expect_warning(
    ret_match <- PKNCA:::pk_nca_secondary(
      results_plasma,
      data_calc_match,
      skip_empty_auto_failures = TRUE
    ),
    class = "pknca_warning_secondary_auto_reference",
    regexp = "No reference profile"
  )
  d_clr <- ret_match[ret_match$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(d_clr), 1L)
  expect_true(is.na(d_clr$PPORRES))
  expect_equal(d_clr$exclude, "No reference profile")

  # Degenerate empty results and invalid flag input
  expect_no_warning(
    ret_empty <- PKNCA:::pk_nca_secondary(
      results_plasma[0, , drop = FALSE],
      data_calc,
      skip_empty_auto_failures = TRUE
    )
  )
  expect_equal(nrow(ret_empty), 0L)
  expect_error(
    PKNCA:::pk_nca_secondary(
      results_plasma,
      data_calc,
      skip_empty_auto_failures = NA
    ),
    regexp = "skip_empty_auto_failures"
  )
})

test_that("assert_group_cols_not_ref() and secondary_ref_group_col_names() handle edge and degenerate inputs", {
  expect_no_warning(
    expect_identical(assert_group_cols_not_ref(character(0)), character(0))
  )
  expect_no_warning(
    expect_identical(assert_group_cols_not_ref(NA_character_), NA_character_)
  )
  expect_no_warning(
    expect_identical(assert_group_cols_not_ref("subject"), "subject")
  )
  expect_no_warning(
    expect_identical(
      assert_group_cols_not_ref("arm_ref", warn = FALSE),
      "arm_ref"
    )
  )
  expect_no_warning(
    expect_warning(
      assert_group_cols_not_ref("arm_ref"),
      regexp = "arm_ref",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_no_warning(
    expect_warning(
      assert_group_cols_not_ref("arm_ref_vary"),
      regexp = "arm_ref_vary",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_no_warning(
    expect_error(
      assert_group_cols_not_ref(c("arm", "arm_ref")),
      class = "pknca_error_group_col_ref_reserved"
    )
  )

  expect_identical(secondary_ref_group_col_names(data.frame()), character(0))
  expect_identical(
    secondary_ref_group_col_names(data.frame(arm_ref = "A")),
    character(0)
  )
  expect_identical(
    secondary_ref_group_col_names(data.frame(arm_ref = "A", arm_ref_ref = "B")),
    "arm_ref_ref"
  )
  expect_identical(
    secondary_ref_group_col_names(
      data.frame(arm_ref = "A", PCSPEC = "U", arm_ref_ref = "A", PCSPEC_ref = "P")
    ),
    c("arm_ref_ref", "PCSPEC_ref")
  )
})

# Impute-split and keep_interval_cols-split intervals -------------------------

# Two-interval IV bolus fixture with hand-computable Cmax and C0:
#   0-24:  trough 2 at t=0, post-dose (1, 100), (2, 50), (4, 25), (24, 5)
#          -> cmax = 100, c0 = 100 * (100/50)^1 = 200
#   24-48: trough 5 at t=24, post-dose (25, 300), (26, 100), (28, 50), (48, 10)
#          -> cmax = 300, c0 = 300 * (300/100)^1 = 900
#   Exact ratios: ratio.cmax = 300/100 = 3, ratio.c0 = 900/200 = 4.5
make_iv_bolus_split_fixture <- function() {
  d_conc <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 4, 24, 25, 26, 28, 48),
    conc = c(2, 100, 50, 25, 5, 300, 100, 50, 10)
  )
  d_dose <- data.frame(
    subject = 1,
    time = c(0, 24),
    dose = c(100, 100),
    route = "intravascular"
  )
  list(
    conc = PKNCAconc(d_conc, conc ~ time | subject),
    dose = PKNCAdose(d_dose, dose ~ time | subject, route = "route")
  )
}

test_that("steady-state IV bolus split intervals compute ratio.cmax and ratio.c0", {
  fix <- make_iv_bolus_split_fixture()
  iv <- pknca_interval_table(
    c(0, 24), c(24, 48),
    dosing = "steady_state",
    route = "iv_bolus"
  )
  expect_equal(nrow(iv), 4L)
  expect_identical(
    iv$impute,
    c(NA_character_, "start_predose", NA_character_, "start_predose")
  )

  # interval_add_secondary() puts ratio.cmax on the start_predose row only
  iv_cmax <- interval_add_secondary(
    iv,
    param = "ratio.cmax",
    reference = data.frame(start = 0, end = 24)
  )
  expect_identical(iv_cmax$interval_id, c("ref1", "ref1", NA, NA))
  expect_identical(iv_cmax$ratio.cmax, c(FALSE, FALSE, FALSE, TRUE))
  expect_identical(iv_cmax$ratio.cmax_ref, c(NA, NA, NA, "ref1"))

  # Adding ratio.c0 puts it on the unimputed c0 row only
  iv_both <- interval_add_secondary(
    iv_cmax,
    param = "ratio.c0",
    reference = data.frame(start = 0, end = 24)
  )
  expect_identical(iv_both$interval_id, c("ref1", "ref1", NA, NA))
  expect_identical(iv_both$ratio.c0, c(FALSE, FALSE, TRUE, FALSE))
  expect_identical(iv_both$ratio.c0_ref, c(NA, NA, "ref1", NA))

  res <- pk.nca(PKNCAdata(fix$conc, fix$dose, intervals = iv_both))
  df_all <- as.data.frame(res)
  r_cmax <- df_all[df_all$PPTESTCD %in% "ratio.cmax", ]
  r_c0 <- df_all[df_all$PPTESTCD %in% "ratio.c0", ]
  expect_equal(nrow(r_cmax), 1L)
  expect_equal(r_cmax$PPORRES, 3, tolerance = 1e-12)
  expect_identical(r_cmax$impute, "start_predose")
  expect_equal(r_cmax$start, 24)
  expect_equal(r_cmax$end, 48)
  expect_identical(r_cmax$PPANMETH, "Reference interval: 0-24")

  expect_equal(nrow(r_c0), 1L)
  expect_equal(r_c0$PPORRES, 4.5, tolerance = 1e-12)
  expect_identical(r_c0$impute, NA_character_)
  expect_equal(r_c0$start, 24)
  expect_equal(r_c0$end, 48)
  expect_identical(r_c0$PPANMETH, "Reference interval: 0-24")

  # Both ratios survive filter_requested = TRUE on their own impute rows
  df_req <- as.data.frame(res, filter_requested = TRUE)
  req_cmax <- df_req[df_req$PPTESTCD %in% "ratio.cmax", ]
  req_c0 <- df_req[df_req$PPTESTCD %in% "ratio.c0", ]
  expect_equal(nrow(req_cmax), 1L)
  expect_equal(req_cmax$PPORRES, 3, tolerance = 1e-12)
  expect_identical(req_cmax$impute, "start_predose")
  expect_equal(nrow(req_c0), 1L)
  expect_equal(req_c0$PPORRES, 4.5, tolerance = 1e-12)
  expect_identical(req_c0$impute, NA_character_)

  # summary() reports each ratio on the row that requested it
  df_sum <- as.data.frame(summary(res))
  expect_identical(df_sum$ratio.cmax, c(".", ".", ".", "3.00"))
  expect_identical(df_sum$ratio.c0, c(".", ".", "4.50", "."))

  # Post-hoc exclusion propagates selectively to the matching split row
  res_ex <- exclude(
    res,
    reason = "Bad reference Cmax",
    mask = df_all$PPTESTCD %in% "cmax" & df_all$start == 0
  )
  df_ex <- as.data.frame(res_ex)
  expect_identical(
    df_ex$exclude[df_ex$PPTESTCD %in% "ratio.cmax"],
    "Reference cmax (0-24): Bad reference Cmax"
  )
  expect_identical(
    df_ex$exclude[df_ex$PPTESTCD %in% "ratio.c0"],
    NA_character_
  )
})

test_that("single-dose IV bolus resolves c0 and dependency auclast on split intervals", {
  fix <- make_iv_bolus_split_fixture()
  iv_sd <- pknca_interval_table(
    c(0, 24), c(24, 48),
    dosing = "single",
    route = "iv_bolus"
  )

  # On single-dose IV bolus, row 2 calculates c0 and auclast as dependencies of
  # aucivlast while row 1 explicitly requests c0.
  iv_c0 <- interval_add_secondary(
    iv_sd,
    param = "ratio.c0",
    reference = data.frame(start = 0, end = 24)
  )
  expect_identical(iv_c0$ratio.c0, c(FALSE, FALSE, TRUE, FALSE))
  res_c0 <- pk.nca(
    PKNCAdata(
      fix$conc, fix$dose, intervals = iv_c0,
      options = list(auc.method = "linear")
    )
  )
  df_c0 <- as.data.frame(res_c0, filter_requested = TRUE)
  expect_equal(
    df_c0$PPORRES[df_c0$PPTESTCD %in% "ratio.c0"],
    4.5,
    tolerance = 1e-12
  )
  expect_identical(
    df_c0$impute[df_c0$PPTESTCD %in% "ratio.c0"],
    NA_character_
  )

  # Excluding the requested c0 row propagates even though row 2 also holds c0
  df_c0_full <- as.data.frame(res_c0)
  res_c0_ex <- exclude(
    res_c0,
    reason = "Bad reference C0",
    mask = df_c0_full$PPTESTCD %in% "c0" &
      df_c0_full$start == 0 &
      is.na(df_c0_full$impute)
  )
  df_c0_ex <- as.data.frame(res_c0_ex)
  expect_identical(
    df_c0_ex$exclude[df_c0_ex$PPTESTCD %in% "ratio.c0"],
    "Reference c0 (0-24): Bad reference C0"
  )

  # ratio.auclast resolves auclast to the imputed row (already a dependency of
  # aucivlast) both via interval_add_secondary() and expand_secondary_intervals()
  iv_auc <- interval_add_secondary(
    iv_sd,
    param = "ratio.auclast",
    reference = data.frame(start = 0, end = 24)
  )
  expect_identical(iv_auc$auclast, c(FALSE, TRUE, FALSE, FALSE))
  expect_identical(iv_auc$ratio.auclast, c(FALSE, FALSE, FALSE, TRUE))
  res_auc <- pk.nca(
    PKNCAdata(
      fix$conc, fix$dose, intervals = iv_auc,
      options = list(auc.method = "linear")
    )
  )
  df_auc <- as.data.frame(res_auc)
  # Linear trapezoids:
  #   0-24:  (2+100)/2*1 + (100+50)/2*1 + (50+25)/2*2 + (25+5)/2*20 = 501
  #   24-48: (5+300)/2*1 + (300+100)/2*1 + (100+50)/2*2 + (50+10)/2*20 = 1102.5
  expect_equal(
    df_auc$PPORRES[df_auc$PPTESTCD %in% "ratio.auclast"],
    1102.5 / 501,
    tolerance = 1e-12
  )
  expect_identical(
    df_auc$impute[df_auc$PPTESTCD %in% "ratio.auclast"],
    "start_predose_conc0"
  )

  # Same via hand-written link where expand_secondary_intervals() adds auclast
  iv_auc_manual <- iv_sd
  iv_auc_manual$interval_id <- c("ref1", "ref1", NA, NA)
  iv_auc_manual$ratio.auclast <- c(FALSE, FALSE, FALSE, TRUE)
  iv_auc_manual$ratio.auclast_ref <- c(NA, NA, NA, "ref1")
  res_auc_m <- pk.nca(
    PKNCAdata(
      fix$conc, fix$dose, intervals = iv_auc_manual,
      options = list(auc.method = "linear")
    )
  )
  df_auc_m <- as.data.frame(res_auc_m, filter_requested = TRUE)
  expect_equal(
    df_auc_m$PPORRES[df_auc_m$PPTESTCD %in% "ratio.auclast"],
    1102.5 / 501,
    tolerance = 1e-12
  )
})

test_that("interval_add_secondary() respects impute exclusions when inputs are not yet requested", {
  # On steady-state IV bolus, neither row requests aucivlast -> pick imputed row
  iv_ss <- pknca_interval_table(
    c(0, 24), c(24, 48),
    dosing = "steady_state",
    route = "iv_bolus"
  )
  iv_auciv <- interval_add_secondary(
    iv_ss,
    param = "ratio.aucivlast",
    reference = data.frame(start = 0, end = 24)
  )
  expect_identical(iv_auciv$aucivlast, c(FALSE, TRUE, FALSE, FALSE))
  expect_identical(iv_auciv$ratio.aucivlast, c(FALSE, FALSE, FALSE, TRUE))

  # When start_cmin excludes cmin, ratio.cmin and cmin go on the unimputed row
  iv_md <- data.frame(
    start = c(0, 0, 24, 24),
    end = c(24, 24, 48, 48),
    impute = c(NA_character_, "start_cmin", NA_character_, "start_cmin"),
    count.conc.measured = c(TRUE, FALSE, TRUE, FALSE),
    cmax = c(FALSE, TRUE, FALSE, TRUE)
  )
  iv_cmin <- interval_add_secondary(
    iv_md,
    param = "ratio.cmin",
    reference = data.frame(start = 0, end = 24)
  )
  expect_identical(iv_cmin$cmin, c(TRUE, FALSE, FALSE, FALSE))
  expect_identical(iv_cmin$ratio.cmin, c(FALSE, FALSE, TRUE, FALSE))
})

test_that("genuinely ambiguous links on split intervals still abort", {
  fix <- make_iv_bolus_split_fixture()
  iv <- pknca_interval_table(
    c(0, 24), c(24, 48),
    dosing = "steady_state",
    route = "iv_bolus"
  )

  # Both split rows of the reference interval explicitly request cmax
  iv_ambig_ref <- iv
  iv_ambig_ref$interval_id <- c("ref1", "ref1", NA, NA)
  iv_ambig_ref$cmax <- c(TRUE, TRUE, FALSE, TRUE)
  iv_ambig_ref$ratio.cmax <- c(FALSE, FALSE, FALSE, TRUE)
  iv_ambig_ref$ratio.cmax_ref <- c(NA, NA, NA, "ref1")
  expect_error(
    pk.nca(PKNCAdata(fix$conc, fix$dose, intervals = iv_ambig_ref)),
    class = "pknca_error_secondary_ambiguous_reference"
  )

  # Duplicate reference rows sharing the same impute value are still ambiguous
  iv_dup_ref <- rbind(iv[c(1, 2, 2, 3, 4), ])
  rownames(iv_dup_ref) <- NULL
  iv_dup_ref$interval_id <- c("ref1", "ref1", NA, NA, NA)
  iv_dup_ref$ratio.cmax <- c(FALSE, FALSE, FALSE, FALSE, TRUE)
  iv_dup_ref$ratio.cmax_ref <- c(NA, NA, NA, NA, "ref1")
  expect_error(
    pk.nca(PKNCAdata(fix$conc, fix$dose, intervals = iv_dup_ref)),
    class = "pknca_error_secondary_ambiguous_reference"
  )

  # Duplicate requesting rows sharing the same impute value are still ambiguous
  iv_dup_own <- rbind(iv[c(1, 2, 3, 4, 4), ])
  rownames(iv_dup_own) <- NULL
  iv_dup_own$interval_id <- c("ref1", "ref1", NA, NA, NA)
  iv_dup_own$ratio.cmax <- c(FALSE, FALSE, FALSE, TRUE, TRUE)
  iv_dup_own$ratio.cmax_ref <- c(NA, NA, NA, "ref1", "ref1")
  expect_error(
    pk.nca(PKNCAdata(fix$conc, fix$dose, intervals = iv_dup_own)),
    class = "pknca_error_secondary_ambiguous_reference"
  )
})

test_that("automatic linkage, auto failures, custom impute, and keep_interval_cols work on split intervals", {
  # interval_add_secondary(reference = NULL) on a split urine interval
  iv_urine_split <- data.frame(
    PCSPEC = c("urine", "urine"),
    start = c(0, 0),
    end = c(24, 24),
    impute = c(NA_character_, "start_conc0"),
    count.conc.measured = c(TRUE, FALSE),
    ae = c(FALSE, TRUE)
  )
  o_data_urine <- PKNCAdata(
    o_conc_sec,
    intervals = iv_urine_split,
    options = list(auc.method = "linear")
  )
  expect_message(
    o_data_linked <- interval_add_secondary(o_data_urine, param = "clr.last"),
    class = "pknca_message_secondary_created_interval"
  )
  expect_identical(o_data_linked$intervals$clr.last, c(FALSE, TRUE, FALSE))
  res_urine <- pk.nca(o_data_linked)
  df_urine <- as.data.frame(res_urine, filter_requested = TRUE)
  r_clr <- df_urine[df_urine$PPTESTCD %in% "clr.last", ]
  expect_equal(nrow(r_clr), 1L)
  # start_conc0 sets urine conc at t=0 from 2 to 0 -> ae = 0*100 + 1*150 = 150
  # plasma auclast = 144 -> clr.last = 150 / 144
  expect_equal(r_clr$PPORRES, 150 / 144, tolerance = 1e-12)
  expect_identical(r_clr$impute, "start_conc0")

  # Automatic group_ref metabolite ratio on a split IV bolus table
  d_met_iv <- rbind(
    data.frame(
      Analyte = "parent", subject = 1,
      time = c(0, 1, 2, 4, 24), conc = c(2, 100, 50, 25, 5)
    ),
    data.frame(
      Analyte = "metabolite", subject = 1,
      time = c(0, 1, 2, 4, 24), conc = c(1, 40, 20, 10, 2)
    )
  )
  d_dose_met <- data.frame(
    subject = 1, time = 0, dose = 100, route = "intravascular"
  )
  iv_met <- pknca_interval_table(
    0, 24,
    dosing = "steady_state",
    route = "iv_bolus",
    include = "ratio.cmax"
  )
  o_data_met <- PKNCAdata(
    PKNCAconc(d_met_iv, conc ~ time | Analyte + subject),
    PKNCAdose(d_dose_met, dose ~ time | subject, route = "route"),
    intervals = iv_met,
    group_ref = data.frame(Analyte = "parent")
  )
  expect_message(
    res_met <- pk.nca(o_data_met),
    class = "pknca_message_secondary_ref_created"
  )
  df_met <- as.data.frame(res_met, filter_requested = TRUE)
  r_met <- df_met[df_met$PPTESTCD %in% "ratio.cmax", ]
  expect_equal(nrow(r_met), 2L)
  expect_identical(r_met$impute, c("start_predose", "start_predose"))
  expect_equal(
    r_met$PPORRES[r_met$Analyte %in% "metabolite"],
    0.4,
    tolerance = 1e-12
  )
  expect_true(is.na(r_met$PPORRES[r_met$Analyte %in% "parent"]))

  # Automatic failure on a split requesting row keeps the requesting row's impute
  d_only_parent <- d_met_iv[d_met_iv$Analyte == "parent", ]
  o_data_fail <- PKNCAdata(
    PKNCAconc(d_only_parent, conc ~ time | Analyte + subject),
    PKNCAdose(d_dose_met, dose ~ time | subject, route = "route"),
    intervals = iv_met,
    group_ref = data.frame(Analyte = "parent")
  )
  expect_warning(
    res_fail <- pk.nca(o_data_fail),
    class = "pknca_warning_secondary_auto_reference"
  )
  df_fail <- as.data.frame(res_fail, filter_requested = TRUE)
  r_fail <- df_fail[df_fail$PPTESTCD %in% "ratio.cmax", ]
  expect_equal(nrow(r_fail), 1L)
  expect_true(is.na(r_fail$PPORRES))
  expect_identical(r_fail$impute, "start_predose")

  # Custom imputation column name via PKNCAdata(impute = "my_impute")
  fix <- make_iv_bolus_split_fixture()
  iv_custom <- pknca_interval_table(
    c(0, 24), c(24, 48),
    dosing = "steady_state",
    route = "iv_bolus"
  )
  names(iv_custom)[names(iv_custom) == "impute"] <- "my_impute"
  o_data_custom <- PKNCAdata(
    fix$conc, fix$dose, intervals = iv_custom, impute = "my_impute"
  )
  o_data_custom <- interval_add_secondary(
    o_data_custom,
    param = "ratio.cmax",
    reference = data.frame(start = 0, end = 24)
  )
  expect_identical(o_data_custom$intervals$ratio.cmax, c(FALSE, FALSE, FALSE, TRUE))
  res_custom <- pk.nca(o_data_custom)
  df_custom <- as.data.frame(res_custom, filter_requested = TRUE)
  r_custom <- df_custom[df_custom$PPTESTCD %in% "ratio.cmax", ]
  expect_equal(nrow(r_custom), 1L)
  expect_equal(r_custom$PPORRES, 3, tolerance = 1e-12)
  expect_identical(r_custom$my_impute, "start_predose")

  # Non-impute keep_interval_cols splitting requesting rows
  iv_note <- data.frame(
    start = c(0, 24, 24),
    end = c(24, 48, 48),
    note = c("ref", "a", "b"),
    cmax = c(TRUE, TRUE, TRUE),
    interval_id = c("ref1", NA, NA),
    ratio.cmax = c(FALSE, FALSE, TRUE),
    ratio.cmax_ref = c(NA, NA, "ref1")
  )
  res_note <- pk.nca(
    PKNCAdata(
      fix$conc, fix$dose, intervals = iv_note,
      options = list(keep_interval_cols = "note")
    )
  )
  df_note <- as.data.frame(res_note, filter_requested = TRUE)
  r_note <- df_note[df_note$PPTESTCD %in% "ratio.cmax", ]
  expect_equal(nrow(r_note), 1L)
  expect_equal(r_note$PPORRES, 3, tolerance = 1e-12)
  expect_identical(r_note$note, "b")
})

test_that("split-interval secondary helpers handle degenerate inputs", {
  iv_one <- data.frame(start = 0, end = 24, cmax = TRUE)
  expect_identical(
    PKNCA:::interval_pick_split_row(integer(0), iv_one, param = "ratio.cmax"),
    integer(0)
  )
  expect_identical(
    PKNCA:::interval_pick_split_row(1L, iv_one, param = "ratio.cmax"),
    1L
  )
  iv_ptr <- data.frame(
    start = c(0, 0),
    end = c(24, 24),
    impute = c(NA_character_, "start_predose"),
    cmax = c(FALSE, TRUE),
    ratio.cmax = c(FALSE, TRUE),
    ratio.cmax_ref = c("ref1", NA_character_)
  )
  expect_identical(
    PKNCA:::interval_pick_split_row(
      c(1L, 2L), iv_ptr, param = "ratio.cmax", own_args = "cmax"
    ),
    1L
  )
  expect_identical(
    PKNCA:::interval_pick_split_row(c(1L, 2L), iv_ptr, param = NULL),
    2L
  )
  expect_identical(
    PKNCA:::interval_select_test_rows(iv_one, integer(0), param = "ratio.cmax"),
    integer(0)
  )
  expect_identical(
    PKNCA:::interval_select_test_rows(iv_one, 1L, param = "ratio.cmax"),
    1L
  )
  expect_identical(
    PKNCA:::secondary_ref_target_row(iv_one, integer(0), "cmax"),
    NA_integer_
  )
  expect_identical(
    PKNCA:::secondary_ref_target_row(iv_one, 1L, "cmax"),
    1L
  )
  iv_two_none <- data.frame(start = c(0, 0), end = c(24, 24), cmax = c(FALSE, FALSE))
  expect_identical(
    PKNCA:::secondary_ref_target_row(iv_two_none, c(1L, 2L), "cmax"),
    NA_integer_
  )

  # Ungrouped split-interval calculation and exclusion propagation
  d_conc_u <- data.frame(
    time = c(0, 1, 2, 4, 24, 25, 26, 28, 48),
    conc = c(2, 100, 50, 25, 5, 300, 100, 50, 10)
  )
  d_dose_u <- data.frame(
    time = c(0, 24),
    dose = c(100, 100),
    route = "intravascular"
  )
  iv_u <- interval_add_secondary(
    pknca_interval_table(
      c(0, 24), c(24, 48), dosing = "steady_state", route = "iv_bolus"
    ),
    param = "ratio.cmax",
    reference = data.frame(start = 0, end = 24)
  )
  res_u <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc_u, conc ~ time),
      PKNCAdose(d_dose_u, dose ~ time, route = "route"),
      intervals = iv_u
    )
  )
  df_u <- as.data.frame(res_u)
  expect_equal(df_u$PPORRES[df_u$PPTESTCD %in% "ratio.cmax"], 3, tolerance = 1e-12)
  res_u_ex <- exclude(
    res_u,
    reason = "Bad ref",
    mask = df_u$PPTESTCD %in% "cmax" & df_u$start == 0
  )
  df_u_ex <- as.data.frame(res_u_ex)
  expect_identical(
    df_u_ex$exclude[df_u_ex$PPTESTCD %in% "ratio.cmax"],
    "Reference cmax (0-24): Bad ref"
  )

  # Crossover ref_vary with an impute-split reference and kept interval column
  d_conc_xo <- rbind(
    data.frame(
      subject = 1, trt = "Ref", period = 1,
      time = c(0, 1, 2, 4, 24), conc = c(2, 100, 50, 25, 5)
    ),
    data.frame(
      subject = 1, trt = "Test", period = 2,
      time = c(0, 1, 2, 4, 24), conc = c(5, 300, 100, 50, 10)
    )
  )
  d_dose_xo <- data.frame(
    subject = 1, trt = c("Ref", "Test"), period = c(1, 2),
    time = c(0, 0), dose = c(100, 100), route = "intravascular"
  )
  iv_xo_one <- pknca_interval_table(
    0, 24, dosing = "steady_state", route = "iv_bolus"
  )
  iv_xo <- rbind(
    cbind(data.frame(trt = "Ref", tag = "main"), iv_xo_one),
    cbind(data.frame(trt = "Test", tag = "main"), iv_xo_one)
  )
  iv_xo <- interval_add_secondary(
    iv_xo,
    param = "ratio.cmax",
    reference = data.frame(trt = "Ref"),
    ref_vary = "period"
  )
  res_xo <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc_xo, conc ~ time | trt + period + subject),
      PKNCAdose(d_dose_xo, dose ~ time | trt + period + subject, route = "route"),
      intervals = iv_xo,
      options = list(keep_interval_cols = "tag")
    )
  )
  df_xo <- as.data.frame(res_xo, filter_requested = TRUE)
  r_xo <- df_xo[df_xo$PPTESTCD %in% "ratio.cmax", ]
  expect_equal(nrow(r_xo), 1L)
  expect_equal(r_xo$PPORRES, 3, tolerance = 1e-12)
  expect_identical(r_xo$tag, "main")
  expect_identical(r_xo$impute, "start_predose")
})

test_that("batched automatic reference finder reuses pending rows across rows and parameters", {
  d_met <- rbind(
    data.frame(subject = 1L, analyte = "parent", time = c(0, 4, 24), conc = c(0, 20, 2)),
    data.frame(subject = 1L, analyte = "met1", time = c(0, 4, 24), conc = c(0, 10, 1)),
    data.frame(subject = 1L, analyte = "met2", time = c(0, 4, 24), conc = c(0, 4, 0.4)),
    data.frame(subject = 2L, analyte = "parent", time = c(0, 4, 24), conc = c(0, 40, 4)),
    data.frame(subject = 2L, analyte = "met1", time = c(0, 4, 24), conc = c(0, 8, 0.8)),
    data.frame(subject = 2L, analyte = "met2", time = c(0, 4, 24), conc = c(0, 2, 0.2))
  )
  o_conc <- PKNCAconc(d_met, conc ~ time | subject / analyte)
  iv <- data.frame(
    subject = c(1L, 1L, 2L, 2L),
    analyte = c("met1", "met2", "met1", "met2"),
    start = 0, end = 24,
    cmax = TRUE, auclast = TRUE,
    mr.cmax = TRUE, mr.auclast = TRUE,
    stringsAsFactors = FALSE
  )
  dd <- PKNCAdata(o_conc, intervals = iv, group_ref = data.frame(analyte = "parent"))
  expanded <- suppressMessages(PKNCA:::expand_secondary_intervals(dd))
  # One created parent row per subject, reused across met2 and across mr.auclast
  expect_equal(nrow(expanded$intervals), 6L)
  expect_identical(
    expanded$intervals$interval_id,
    c(NA_character_, NA_character_, NA_character_, NA_character_, "autoref1", "autoref2")
  )
  expect_identical(
    expanded$intervals$mr.cmax_ref,
    c("autoref1", "autoref1", "autoref2", "autoref2", NA_character_, NA_character_)
  )
  expect_identical(
    expanded$intervals$mr.auclast_ref,
    c("autoref1", "autoref1", "autoref2", "autoref2", NA_character_, NA_character_)
  )
  expect_identical(expanded$intervals$cmax[5:6], c(TRUE, TRUE))
  expect_identical(expanded$intervals$auclast[5:6], c(TRUE, TRUE))
  res <- suppressMessages(pk.nca(dd))
  df <- as.data.frame(res)
  mc <- df[df$PPTESTCD == "mr.cmax", ]
  expect_equal(mc$PPORRES, c(0.5, 0.2, 0.2, 0.05), tolerance = 1e-12)
  ma <- df[df$PPTESTCD == "mr.auclast", ]
  expect_equal(ma$PPORRES, c(0.5, 0.2, 0.2, 0.05), tolerance = 1e-12)
})

test_that("automatic reference finder handles numeric, factor, and empty-string keys", {
  d_up <- rbind(
    data.frame(subject = "", PCSPEC = "plasma", time = c(0, 12, 24), conc = c(10, 5, 1), vol = NA_real_),
    data.frame(subject = "", PCSPEC = "urine", time = c(0, 12), conc = c(2, 1), vol = c(100, 100)),
    data.frame(subject = "s2", PCSPEC = "plasma", time = c(0, 12, 24), conc = c(20, 10, 2), vol = NA_real_),
    data.frame(subject = "s2", PCSPEC = "urine", time = c(0, 12), conc = c(4, 2), vol = c(100, 100))
  )
  o_conc <- PKNCAconc(d_up, conc ~ time | PCSPEC + subject, volume = "vol")
  iv_empty <- data.frame(
    PCSPEC = "urine", subject = c("", "s2"),
    start = 0, end = 24, ae = TRUE, clr.last = TRUE,
    stringsAsFactors = FALSE
  )
  res_empty <- suppressMessages(
    pk.nca(
      PKNCAdata(
        o_conc, intervals = iv_empty, options = list(auc.method = "linear")
      )
    )
  )
  df_empty <- as.data.frame(res_empty)
  clr_empty <- df_empty[df_empty$PPTESTCD == "clr.last", ]
  expect_equal(nrow(clr_empty), 2L)
  expect_equal(clr_empty$PPORRES, c(300 / 126, 600 / 252), tolerance = 1e-12)

  # Factor interval_id gets new levels appended and synced to pointer columns
  iv_fac <- data.frame(
    PCSPEC = c("plasma", "urine", "urine"),
    subject = c("", "", "s2"),
    start = 0, end = 24,
    interval_id = factor(c("p0", NA, NA)),
    auclast = c(TRUE, FALSE, FALSE),
    ae = c(FALSE, TRUE, TRUE),
    clr.last = c(FALSE, TRUE, TRUE),
    stringsAsFactors = FALSE
  )
  exp_fac <- suppressMessages(
    PKNCA:::expand_secondary_intervals(PKNCAdata(o_conc, intervals = iv_fac))
  )
  expect_identical(levels(exp_fac$intervals$interval_id), c("p0", "autoref1"))
  expect_identical(
    levels(exp_fac$intervals$clr.last_ref),
    c("p0", "autoref1")
  )
  expect_identical(
    as.character(exp_fac$intervals$clr.last_ref),
    c(NA_character_, "p0", "autoref1", NA_character_)
  )

  # Numeric interval_id increments monotonically without colliding
  iv_num <- iv_fac
  iv_num$interval_id <- c(5, NA_real_, NA_real_)
  exp_num <- suppressMessages(
    PKNCA:::expand_secondary_intervals(PKNCAdata(o_conc, intervals = iv_num))
  )
  expect_identical(exp_num$intervals$interval_id, c(5, NA_real_, NA_real_, 6))
  expect_identical(exp_num$intervals$clr.last_ref, c(NA_real_, 5, 6, NA_real_))
})

test_that("secondary lookup and batching helpers handle degenerate inputs", {
  expect_identical(PKNCA:::secondary_is_true_vec(logical(0)), logical(0))
  expect_identical(
    PKNCA:::secondary_is_true_vec(c(TRUE, FALSE, NA)),
    c(TRUE, FALSE, FALSE)
  )
  expect_identical(PKNCA:::secondary_is_true_vec(c(1L, 0L)), c(FALSE, FALSE))

  # Empty results lookup key, index, batch lookup, and first-instance index
  empty_res <- data.frame(
    PPTESTCD = character(0), start = numeric(0), end = numeric(0),
    PPORRES = numeric(0), exclude = character(0),
    stringsAsFactors = FALSE
  )
  expect_identical(
    PKNCA:::secondary_lookup_key(empty_res, character(0)),
    character(0)
  )
  empty_idx <- PKNCA:::secondary_lookup_index(empty_res, character(0))
  expect_identical(empty_idx, stats::setNames(list(), character(0)))
  expect_identical(
    PKNCA:::secondary_instance_first_idx(empty_res, integer(0), character(0)),
    integer(0)
  )
  expect_identical(
    PKNCA:::secondary_instance_first_idx(
      data.frame(PPTESTCD = c("ae", "cmax")),
      c(1L, 2L),
      character(0)
    ),
    1L
  )
  batch_empty <- PKNCA:::secondary_lookup_batch(
    empty_res, empty_idx, data.frame(row.names = integer(0)), NULL,
    numeric(0), numeric(0), "auclast", character(0)
  )
  expect_identical(batch_empty$n, integer(0))

  # NULL and ungrouped concentration data in secondary_conc_groups()
  iv_one <- data.frame(start = 0, end = 24, ae = TRUE)
  cg_null <- PKNCA:::secondary_conc_groups(NULL, iv_one)
  expect_identical(cg_null$group_cols, character(0))
  expect_null(cg_null$groups)
  o_flat <- PKNCAconc(data.frame(time = c(0, 12), conc = c(10, 5)), conc ~ time)
  cg_flat <- PKNCA:::secondary_conc_groups(o_flat, iv_one)
  expect_identical(cg_flat$group_cols, character(0))
  expect_null(cg_flat$groups)

  # Empty created_refs leaves intervals unchanged; POSIXct tzone is preserved
  expect_identical(
    PKNCA:::secondary_bind_created_refs(iv_one, list(), get.interval.cols()),
    iv_one
  )
  t0 <- as.POSIXct("2026-01-01 00:00:00", tz = "UTC")
  iv_ts <- data.frame(
    PCSPEC = "urine", start = t0, end = t0 + 3600,
    ae = TRUE, auclast = FALSE, stringsAsFactors = FALSE
  )
  created_ts <- list(
    list(
      desc = data.frame(
        PCSPEC = "plasma", start = t0, end = t0 + 3600,
        stringsAsFactors = FALSE
      ),
      id = "autoref1",
      sources = "auclast"
    )
  )
  bound_ts <- PKNCA:::secondary_bind_created_refs(
    iv_ts, created_ts, get.interval.cols()
  )
  expect_identical(attr(bound_ts$start, "tzone"), "UTC")
  expect_equal(nrow(bound_ts), 2L)
  expect_identical(bound_ts$interval_id, c(NA_character_, "autoref1"))

  # Zero-duration concentration table and empty test_rows in collection ends
  d_zero_dur <- data.frame(
    subject = 1L, time = c(0, 12), conc = c(10, 5), dur = c(0, 0)
  )
  o_zero_dur <- PKNCAconc(d_zero_dur, conc ~ time | subject, duration = "dur")
  iv_zd <- data.frame(start = 0, end = 12, ae = TRUE)
  expect_equal(PKNCA:::interval_collection_ends(iv_zd, 1L, o_zero_dur), 12)
  expect_identical(
    PKNCA:::interval_collection_ends(iv_zd, integer(0), o_zero_dur),
    numeric(0)
  )
})

test_that("an explicit link sharing a reference id with an automatic link still errors on missing reference", {
  # Subject 1 has plasma, urine, and feces; Subject 2 has urine and feces only.
  d_conc <- data.frame(
    ID = c(rep(1, 3), rep(1, 2), rep(1, 2), rep(2, 2), rep(2, 2)),
    PCSPEC = c(
      rep("plasma", 3), rep("urine", 2), rep("feces", 2),
      rep("urine", 2), rep("feces", 2)
    ),
    time = c(0, 12, 24, 0, 12, 0, 12, 0, 12, 0, 12),
    conc = c(10, 5, 2, 100, 50, 20, 10, 80, 40, 15, 5),
    volume = c(NA, NA, NA, 2, 2, 1, 1, 2, 2, 1, 1),
    stringsAsFactors = FALSE
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | ID / PCSPEC, volume = "volume")

  iv_exp_first <- data.frame(
    PCSPEC = c("plasma", "urine", "feces"),
    start = c(0, 0, 0),
    end = c(24, 24, 24),
    interval_id = c("p024", NA_character_, NA_character_),
    auclast = c(TRUE, FALSE, FALSE),
    ae = c(FALSE, TRUE, TRUE),
    clr.last = c(FALSE, TRUE, TRUE),
    clr.last_ref = c(NA_character_, "p024", NA_character_),
    stringsAsFactors = FALSE
  )
  iv_auto_first <- iv_exp_first[c(1L, 3L, 2L), ]
  rownames(iv_auto_first) <- NULL

  # Expansion records only the automatic row in secondary_auto$links
  exp_ef <- suppressMessages(
    PKNCA:::expand_secondary_intervals(PKNCAdata(o_conc, intervals = iv_exp_first))
  )
  expect_identical(
    exp_ef$secondary_auto$links,
    data.frame(param = "clr.last", row = 3L, ref_id = "p024")
  )
  exp_af <- suppressMessages(
    PKNCA:::expand_secondary_intervals(PKNCAdata(o_conc, intervals = iv_auto_first))
  )
  expect_identical(
    exp_af$secondary_auto$links,
    data.frame(param = "clr.last", row = 2L, ref_id = "p024")
  )

  # Explicit row before automatic row: aborts on the missing explicit reference
  expect_error(
    suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = iv_exp_first))),
    class = "pknca_error_secondary_ref_value_missing",
    regexp = "ID=2, PCSPEC=urine.*'p024'"
  )

  # Automatic row before explicit row: also aborts on the explicit row
  expect_error(
    suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = iv_auto_first))),
    class = "pknca_error_secondary_ref_value_missing",
    regexp = "ID=2, PCSPEC=urine.*'p024'"
  )

  # Automatic row alone still degrades to NA with a warning
  iv_auto_only <- iv_exp_first[c(1L, 3L), ]
  rownames(iv_auto_only) <- NULL
  expect_warning(
    res_auto <- muffle_interval_warnings(
      suppressMessages(
        pk.nca(
          PKNCAdata(
            o_conc,
            intervals = iv_auto_only,
            options = list(auc.method = "linear")
          )
        )
      )
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  df_auto <- as.data.frame(res_auto)
  clr_auto <- df_auto[df_auto$PPTESTCD == "clr.last", ]
  expect_equal(nrow(clr_auto), 2L)
  expect_equal(clr_auto$PPORRES[clr_auto$ID == 1], 30 / 132, tolerance = 1e-12)
  expect_true(is.na(clr_auto$PPORRES[clr_auto$ID == 2]))
  expect_match(
    clr_auto$exclude[clr_auto$ID == 2],
    "No reference profile is available for ID=2, PCSPEC=feces",
    fixed = TRUE
  )

  # Explicit-only intervals produce an empty links table with the row column
  iv_exp_only <- iv_exp_first[c(1L, 2L), ]
  exp_only <- PKNCA:::expand_secondary_intervals(
    PKNCAdata(o_conc, intervals = iv_exp_only)
  )
  expect_identical(
    exp_only$secondary_auto$links,
    data.frame(param = character(0), row = integer(0), ref_id = character(0))
  )

  # Same distinction on the single-pointer automatic path (Subject 2 has plasma
  # only outside 0-24, so the finder links all feces groups to "p024" directly)
  d_conc_out <- rbind(
    d_conc,
    data.frame(
      ID = 2, PCSPEC = "plasma", time = 48, conc = 1, volume = NA_real_,
      stringsAsFactors = FALSE
    )
  )
  o_conc_out <- PKNCAconc(d_conc_out, conc ~ time | ID / PCSPEC, volume = "volume")
  expect_error(
    muffle_interval_warnings(
      suppressMessages(pk.nca(PKNCAdata(o_conc_out, intervals = iv_exp_first)))
    ),
    class = "pknca_error_secondary_ref_value_missing",
    regexp = "ID=2, PCSPEC=urine.*'p024'"
  )
  expect_error(
    muffle_interval_warnings(
      suppressMessages(pk.nca(PKNCAdata(o_conc_out, intervals = iv_auto_first)))
    ),
    class = "pknca_error_secondary_ref_value_missing",
    regexp = "ID=2, PCSPEC=urine.*'p024'"
  )
  expect_warning(
    res_auto_out <- muffle_interval_warnings(
      suppressMessages(
        pk.nca(
          PKNCAdata(
            o_conc_out,
            intervals = iv_auto_only,
            options = list(auc.method = "linear")
          )
        )
      )
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  df_auto_out <- as.data.frame(res_auto_out)
  clr_auto_out <- df_auto_out[df_auto_out$PPTESTCD == "clr.last", ]
  expect_equal(
    clr_auto_out$PPORRES[clr_auto_out$ID == 1],
    30 / 132,
    tolerance = 1e-12
  )
  expect_true(is.na(clr_auto_out$PPORRES[clr_auto_out$ID == 2]))
  expect_identical(
    clr_auto_out$exclude[clr_auto_out$ID == 2],
    "Reference value 'auclast' is not available from the reference interval"
  )

  # When only the automatic row lacks a reference, the explicit row succeeds and
  # the automatic row warns, regardless of row order
  d_conc_ok_exp <- d_conc[!(d_conc$ID == 2 & d_conc$PCSPEC == "urine"), ]
  o_conc_ok_exp <- PKNCAconc(
    d_conc_ok_exp, conc ~ time | ID / PCSPEC, volume = "volume"
  )
  expect_warning(
    res_ef_ok <- suppressMessages(
      pk.nca(
        PKNCAdata(
          o_conc_ok_exp,
          intervals = iv_exp_first,
          options = list(auc.method = "linear")
        )
      )
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  expect_warning(
    res_af_ok <- suppressMessages(
      pk.nca(
        PKNCAdata(
          o_conc_ok_exp,
          intervals = iv_auto_first,
          options = list(auc.method = "linear")
        )
      )
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  clr_ef_ok <- as.data.frame(res_ef_ok)
  clr_ef_ok <- clr_ef_ok[clr_ef_ok$PPTESTCD == "clr.last", ]
  clr_af_ok <- as.data.frame(res_af_ok)
  clr_af_ok <- clr_af_ok[clr_af_ok$PPTESTCD == "clr.last", ]
  expect_equal(nrow(clr_ef_ok), 3L)
  expect_equal(
    clr_ef_ok$PPORRES[clr_ef_ok$ID == 1 & clr_ef_ok$PCSPEC == "urine"],
    300 / 132,
    tolerance = 1e-12
  )
  expect_equal(
    clr_ef_ok$PPORRES[clr_ef_ok$ID == 1 & clr_ef_ok$PCSPEC == "feces"],
    30 / 132,
    tolerance = 1e-12
  )
  expect_true(
    is.na(clr_ef_ok$PPORRES[clr_ef_ok$ID == 2 & clr_ef_ok$PCSPEC == "feces"])
  )
  expect_equal(
    clr_af_ok[order(clr_af_ok$ID, clr_af_ok$PCSPEC), ],
    clr_ef_ok[order(clr_ef_ok$ID, clr_ef_ok$PCSPEC), ],
    ignore_attr = TRUE
  )
})

test_that("secondary_override_keys() distinguishes overrides that format identically", {
  ov <- list(
    list(a = "1, b=2"),
    list(a = "1", b = "2"),
    list(a = "1, b=2", c = "3"),
    list(a = "1", b = "2, c=3"),
    list(a = "1\rb\r2"),
    list(a = NA_character_),
    list(a = "NA"),
    list(a = "\001NA\001"),
    stats::setNames(list(""), ""),
    list(),
    NULL
  )
  keys <- secondary_override_keys(ov)
  expect_identical(length(keys), length(ov))
  expect_true(is.na(keys[11L]))
  expect_identical(length(unique(keys[1:10])), 10L)
  expect_identical(secondary_override_keys(list()), character(0))
})

test_that("pk.nca() reports equidistant reference ties and keeps distinct references whose formatted overrides collide", {
  # Two equidistant candidates whose formatted override text is identical:
  # (a="1, b=2", c="3") and (a="1", b="2, c=3") both format as "a=1, b=2, c=3".
  d_tie <- data.frame(
    a = rep(c("0", "1, b=2", "1"), each = 2),
    b = rep(c("0", "0", "2, c=3"), each = 2),
    c = rep(c("0", "3", "0"), each = 2),
    tag = rep(c("test", "ref", "ref"), each = 2),
    time = rep(c(0, 1), 3),
    conc = c(10, 5, 20, 10, 30, 15),
    stringsAsFactors = FALSE
  )
  o_conc_tie <- PKNCAconc(d_tie, conc ~ time | a + b + c + tag, subject = "tag")
  iv_tie <- data.frame(
    a = "0", b = "0", c = "0", tag = "test",
    start = 0, end = 1, ratio.cmax = TRUE,
    stringsAsFactors = FALSE
  )
  o_data_tie <- PKNCAdata(
    o_conc_tie,
    intervals = iv_tie,
    group_ref = data.frame(tag = "ref")
  )
  expect_warning(
    res_tie <- suppressWarnings(
      pk.nca(o_data_tie),
      classes = "pknca_warning_no_intervals"
    ),
    class = "pknca_warning_secondary_auto_reference",
    regexp = "More than one reference profile is equally close"
  )
  df_tie <- as.data.frame(res_tie)
  row_tie <- df_tie[df_tie$PPTESTCD == "ratio.cmax", , drop = FALSE]
  expect_identical(nrow(row_tie), 1L)
  expect_true(is.na(row_tie$PPORRES))
  expect_match(
    row_tie$exclude,
    "More than one reference profile is equally close",
    fixed = TRUE
  )

  # One intervals row covering two subjects whose individual references have
  # overrides that format identically: each subject links to its own reference.
  d_multi <- data.frame(
    sub = rep(c(1L, 1L, 2L, 2L), each = 2),
    a = rep(c("0", "1, b=2", "0", "1"), each = 2),
    b = rep(c("0", "0", "0", "2, c=3"), each = 2),
    c = rep(c("0", "3", "0", "0"), each = 2),
    tag = rep(c("test", "ref", "test", "ref"), each = 2),
    time = rep(c(0, 1), 4),
    conc = c(10, 5, 20, 10, 10, 5, 40, 20),
    stringsAsFactors = FALSE
  )
  o_conc_multi <- PKNCAconc(
    d_multi,
    conc ~ time | a + b + c + tag + sub,
    subject = "sub"
  )
  o_data_multi <- PKNCAdata(
    o_conc_multi,
    intervals = iv_tie,
    group_ref = data.frame(tag = "ref")
  )
  res_multi <- expect_no_warning(
    suppressMessages(
      pk.nca(o_data_multi),
      classes = "pknca_message_secondary_ref_created"
    )
  )
  df_multi <- as.data.frame(res_multi)
  ratios <- df_multi[df_multi$PPTESTCD == "ratio.cmax", , drop = FALSE]
  ratios <- ratios[order(ratios$sub), , drop = FALSE]
  expect_identical(ratios$sub, c(1L, 2L))
  expect_equal(ratios$PPORRES, c(0.5, 0.25))
  expect_identical(ratios$a_ref, c("1, b=2", "1"))
  expect_identical(ratios$b_ref, c("0", "2, c=3"))
  expect_identical(ratios$c_ref, c("3", "0"))
})

test_that("secondary group lookup and exclusion propagation match mixed integer and double IDs", {
  # 1. Group-by-group automatic linking (secondary_group_entry) across conc and dose
  pairs <- list(
    list(conc = c(100000L, 200000L), other = c(100000, 200000)),
    list(conc = c(100000, 200000), other = c(100000L, 200000L))
  )
  iv_clr <- data.frame(
    matrix = c("plasma", "serum", "urine"),
    start = 0,
    end = 2,
    auclast = c(TRUE, TRUE, FALSE),
    clr.last = c(FALSE, FALSE, TRUE)
  )
  for (pair in pairs) {
    d_conc_clr <- data.frame(
      subject = rep(pair$conc, each = 6L),
      matrix = c(
        rep("plasma", 3L), rep("urine", 3L),
        rep("serum", 3L), rep("urine", 3L)
      ),
      time = rep(c(0, 1, 2), 4L),
      conc = c(0, 10, 5, 1, 2, 3, 0, 20, 10, 1, 2, 3),
      volume = rep(c(NA, NA, NA, 100, 100, 100), 2L)
    )
    o_data_clr <- PKNCAdata(
      PKNCAconc(d_conc_clr, conc ~ time | matrix + subject, volume = "volume"),
      PKNCAdose(
        data.frame(subject = pair$other, time = 0, dose = 100),
        dose ~ time | subject
      ),
      intervals = iv_clr,
      options = list(auc.method = "linear")
    )
    res_clr <- expect_no_warning(
      suppressMessages(
        pk.nca(o_data_clr),
        classes = "pknca_message_secondary_ref_created"
      )
    )
    df_clr <- as.data.frame(res_clr)
    clr_rows <- df_clr[df_clr$PPTESTCD == "clr.last", , drop = FALSE]
    clr_rows <- clr_rows[order(clr_rows$subject), , drop = FALSE]
    expect_equal(clr_rows$subject, c(100000, 200000))
    expect_equal(clr_rows$PPORRES, c(48, 24))
    expect_identical(
      clr_rows$PPANMETH,
      c(
        "Reference interval: matrix=plasma, 0-2",
        "Reference interval: matrix=serum, 0-2"
      )
    )
    expect_identical(clr_rows$exclude, c(NA_character_, NA_character_))

    # 2. Exclusion propagation (propagate_secondary_exclusions) across conc and intervals
    d_conc_rat <- data.frame(
      subject = rep(pair$conc, each = 6L),
      trt = rep(rep(c("R", "T"), each = 3L), 2L),
      time = rep(c(0, 1, 2), 4L),
      conc = rep(c(0, 10, 5, 0, 20, 10), 2L)
    )
    iv_rat <- data.frame(
      subject = rep(pair$other, each = 2L),
      trt = rep(c("R", "T"), 2L),
      start = 0,
      end = 2,
      cmax = TRUE,
      ratio.cmax = rep(c(FALSE, TRUE), 2L),
      interval_id = c("r1", NA, "r2", NA),
      ratio.cmax_ref = c(NA, "r1", NA, "r2")
    )
    res_rat <- suppressMessages(pk.nca(PKNCAdata(
      PKNCAconc(d_conc_rat, conc ~ time | trt + subject),
      intervals = iv_rat
    )))
    res_rat_ex <- exclude(
      res_rat,
      mask = res_rat$result$PPTESTCD == "cmax" & res_rat$result$trt == "R",
      reason = "bad ref"
    )
    df_rat_ex <- as.data.frame(res_rat_ex)
    rat_rows <- df_rat_ex[df_rat_ex$PPTESTCD == "ratio.cmax", , drop = FALSE]
    rat_rows <- rat_rows[order(rat_rows$subject), , drop = FALSE]
    expect_equal(rat_rows$subject, c(100000, 200000))
    expect_equal(rat_rows$PPORRES, c(2, 2))
    expect_identical(
      rat_rows$exclude,
      c(
        "Reference cmax (trt=R, 0-2): bad ref",
        "Reference cmax (trt=R, 0-2): bad ref"
      )
    )
  }
})

test_that("automatic and explicit secondary links match integer and double subject IDs", {
  expected_clr <- 12.747280802204795
  base_conc <- rbind(
    data.frame(
      PCSPEC = "plasma",
      time = c(0, 1, 4, 12, 24),
      conc = c(0, 10, 6, 2, 0.5),
      vol = NA_real_,
      dur = 0,
      stringsAsFactors = FALSE
    ),
    data.frame(
      PCSPEC = "urine",
      time = c(0, 12),
      conc = c(5, 2),
      vol = c(100, 200),
      dur = 12,
      stringsAsFactors = FALSE
    )
  )
  id_cases <- list(
    list(conc = 7L, iv = 7),
    list(conc = 7, iv = 7L),
    list(conc = 7, iv = 7),
    list(conc = 100000L, iv = 100000),
    list(conc = 100000, iv = 100000L),
    list(conc = 100000, iv = 100000),
    list(conc = 123456789012, iv = 123456789012)
  )
  for (case in id_cases) {
    d_conc <- base_conc
    d_conc$subject <- case$conc
    o_conc <- PKNCAconc(
      d_conc,
      conc ~ time | PCSPEC + subject,
      volume = "vol",
      duration = "dur"
    )

    iv_auto <- data.frame(
      PCSPEC = "urine",
      subject = case$iv,
      start = 0,
      end = 24,
      ae = TRUE,
      clr.last = TRUE,
      stringsAsFactors = FALSE
    )
    o_auto <- PKNCAdata(o_conc, intervals = iv_auto)
    expect_no_warning(
      expect_message(
        res_auto <- pk.nca(o_auto),
        class = "pknca_message_secondary_ref_created"
      )
    )
    df_auto <- as.data.frame(res_auto)
    clr_auto <- df_auto[df_auto$PPTESTCD == "clr.last", , drop = FALSE]
    expect_identical(nrow(clr_auto), 1L)
    expect_equal(clr_auto$PPORRES, expected_clr, tolerance = 1e-12)
    expect_identical(clr_auto$exclude, NA_character_)
    expect_identical(clr_auto$PPANMETH, "Reference interval: PCSPEC=plasma, 0-24")

    iv_exp <- data.frame(
      PCSPEC = c("urine", "plasma"),
      subject = c(case$iv, case$iv),
      start = c(0, 0),
      end = c(24, 24),
      ae = c(TRUE, FALSE),
      clr.last = c(TRUE, FALSE),
      auclast = c(FALSE, TRUE),
      interval_id = c("u", "p"),
      clr.last_ref = c("p", NA_character_),
      stringsAsFactors = FALSE
    )
    o_exp <- PKNCAdata(o_conc, intervals = iv_exp)
    res_exp <- expect_no_warning(expect_no_message(pk.nca(o_exp)))
    df_exp <- as.data.frame(res_exp)
    clr_exp <- df_exp[df_exp$PPTESTCD == "clr.last", , drop = FALSE]
    expect_identical(nrow(clr_exp), 1L)
    expect_equal(clr_exp$PPORRES, expected_clr, tolerance = 1e-12)
    expect_identical(clr_exp$exclude, NA_character_)
    expect_identical(clr_exp$PPANMETH, "Reference interval: PCSPEC=plasma, 0-24")
  }
})

test_that("equidistant tie reason lists columns in order of first appearance across tied candidates", {
  # Three candidates tied at distance 1, differing in analyte, PCSPEC, and
  # subject in that order while the group columns are study + subject + PCSPEC
  # + analyte (study does not differ and is omitted)
  d_tie <- data.frame(
    study = rep("S1", 8L),
    subject = rep(c(1L, 1L, 2L, 1L), each = 2L),
    PCSPEC = rep(c("plasma", "serum", "plasma", "plasma"), each = 2L),
    analyte = rep(c("met2", "met1", "met1", "met1"), each = 2L),
    time = rep(c(0, 1), 4L),
    conc = rep(c(10, 5), 4L),
    vol = rep(c(NA_real_, NA_real_, NA_real_, 100), each = 2L),
    stringsAsFactors = FALSE
  )
  o_conc <- PKNCAconc(
    d_tie,
    conc ~ time | study + subject + PCSPEC + analyte,
    subject = "subject",
    volume = "vol"
  )
  iv <- data.frame(
    study = "S1",
    subject = 1L,
    PCSPEC = "plasma",
    analyte = "met1",
    start = 0,
    end = 1,
    ae = TRUE,
    clr.last = TRUE,
    stringsAsFactors = FALSE
  )
  o_data <- PKNCAdata(o_conc, intervals = iv)
  expect_warning(
    res <- suppressWarnings(
      pk.nca(o_data),
      classes = "pknca_warning_no_intervals"
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  df <- as.data.frame(res)
  clr_row <- df[df$PPTESTCD == "clr.last", , drop = FALSE]
  expect_identical(nrow(clr_row), 1L)
  expect_true(is.na(clr_row$PPORRES))
  expect_identical(
    clr_row$exclude,
    paste0(
      "More than one reference profile is equally close (",
      "(analyte=met2, PCSPEC=plasma, subject=1), ",
      "(analyte=met1, PCSPEC=serum, subject=1), ",
      "(analyte=met1, PCSPEC=plasma, subject=2))"
    )
  )

  # Two candidates tied at distance 2 where candidate 1 differs in (c, d) and
  # candidate 2 differs in (a, c): first-appearance order is c, d, a
  d_multi <- data.frame(
    sub = rep(1L, 6L),
    a = rep(c("1", "1", "2"), each = 2L),
    b = rep("1", 6L),
    c = rep(c("1", "2", "2"), each = 2L),
    d = rep(c("1", "2", "1"), each = 2L),
    time = rep(c(0, 1), 3L),
    conc = rep(c(10, 5), 3L),
    stringsAsFactors = FALSE
  )
  o_conc_multi <- PKNCAconc(
    d_multi,
    conc ~ time | sub + a + b + c + d,
    subject = "sub"
  )
  iv_multi <- data.frame(
    sub = 1L,
    a = "1",
    b = "1",
    c = "1",
    d = "1",
    start = 0,
    end = 1,
    ratio.cmax = TRUE,
    stringsAsFactors = FALSE
  )
  o_data_multi <- PKNCAdata(
    o_conc_multi,
    intervals = iv_multi,
    group_ref = data.frame(c = "2", stringsAsFactors = FALSE)
  )
  expect_warning(
    res_multi <- suppressWarnings(
      pk.nca(o_data_multi),
      classes = "pknca_warning_no_intervals"
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  df_multi <- as.data.frame(res_multi)
  rat_row <- df_multi[df_multi$PPTESTCD == "ratio.cmax", , drop = FALSE]
  expect_identical(nrow(rat_row), 1L)
  expect_true(is.na(rat_row$PPORRES))
  expect_identical(
    rat_row$exclude,
    "More than one reference profile is equally close ((c=2, d=2, a=1), (c=2, d=1, a=2))"
  )

  # Single group column (1-column difference matrix)
  d_one <- data.frame(
    PCSPEC = rep(c("plasma", "serum", "urine"), each = 2L),
    time = rep(c(0, 1), 3L),
    conc = rep(c(10, 5), 3L),
    vol = rep(c(NA_real_, NA_real_, 100), each = 2L),
    stringsAsFactors = FALSE
  )
  o_conc_one <- PKNCAconc(d_one, conc ~ time | PCSPEC, volume = "vol")
  iv_one <- data.frame(
    PCSPEC = "urine",
    start = 0,
    end = 1,
    ae = TRUE,
    clr.last = TRUE,
    stringsAsFactors = FALSE
  )
  o_data_one <- PKNCAdata(o_conc_one, intervals = iv_one)
  expect_warning(
    res_one <- suppressWarnings(
      pk.nca(o_data_one),
      classes = "pknca_warning_no_intervals"
    ),
    class = "pknca_warning_secondary_auto_reference"
  )
  df_one <- as.data.frame(res_one)
  one_row <- df_one[df_one$PPTESTCD == "clr.last", , drop = FALSE]
  expect_identical(nrow(one_row), 1L)
  expect_true(is.na(one_row$PPORRES))
  expect_identical(
    one_row$exclude,
    "More than one reference profile is equally close ((PCSPEC=plasma), (PCSPEC=serum))"
  )
})

test_that("automatic same-row reference reuses an existing factor or character interval_id", {
  # Subject 2's parent samples lie outside [0, 12], so its automatic link must
  # stay classified as automatic and degrade to NA rather than aborting as an
  # explicit link with a coerced factor level code.
  d_mr <- data.frame(
    subject = c(1, 1, 1, 1, 2, 2, 2, 2),
    analyte = c(
      "parent", "parent", "metab", "metab",
      "parent", "parent", "metab", "metab"
    ),
    time = c(0, 12, 0, 12, 24, 36, 0, 12),
    conc = c(100, 50, 20, 10, 100, 50, 20, 10)
  )
  o_conc <- PKNCAconc(d_mr, conc ~ time | subject + analyte)
  for (id_val in list(factor("row1"), "row1")) {
    iv_mr <- data.frame(
      start = 0,
      end = 12,
      auclast = TRUE,
      mr.auclast = TRUE,
      interval_id = id_val
    )
    o_data <- PKNCAdata(
      o_conc,
      intervals = iv_mr,
      group_ref = data.frame(analyte = "parent")
    )
    expect_warning(
      expect_message(
        res_mr <- suppressWarnings(
          pk.nca(o_data),
          classes = "pknca_warning_no_data_for_interval"
        ),
        regexp = "reference interval 'row1'",
        class = "pknca_message_secondary_ref_created"
      ),
      class = "pknca_warning_secondary_auto_reference"
    )
    df_mr <- as.data.frame(res_mr)
    s1_row <- df_mr[
      df_mr$subject == 1 & df_mr$analyte == "metab" &
        df_mr$PPTESTCD == "mr.auclast",
      ,
      drop = FALSE
    ]
    s2_row <- df_mr[
      df_mr$subject == 2 & df_mr$analyte == "metab" &
        df_mr$PPTESTCD == "mr.auclast",
      ,
      drop = FALSE
    ]
    expect_equal(s1_row$PPORRES, 0.2, tolerance = 1e-12)
    expect_identical(s1_row$exclude, NA_character_)
    expect_identical(s2_row$PPORRES, NA_real_)
    expect_identical(
      s2_row$exclude,
      "Reference value 'auclast' is not available from the reference interval"
    )
  }
})

test_that("find_secondary_reference_groups stops when group_ref is given without group_ref_match", {
  d_mr <- data.frame(
    subject = c(1, 1, 1, 1),
    analyte = c("parent", "parent", "metab", "metab"),
    time = c(0, 12, 0, 12),
    conc = c(100, 50, 20, 10)
  )
  o_conc <- PKNCAconc(d_mr, conc ~ time | subject + analyte)
  iv_mr <- data.frame(start = 0, end = 12, auclast = TRUE, mr.auclast = TRUE)
  expect_error(
    PKNCA:::find_secondary_reference_groups(
      intervals = iv_mr,
      row = 1L,
      param = "mr.auclast",
      info = PKNCA:::secondary_param_info("mr.auclast"),
      conc = o_conc,
      group_ref = data.frame(analyte = "parent")
    ),
    class = "pknca_error_internal_group_ref_match"
  )
})

test_that("exclude propagates reference exclusions when the reference interval is split by impute", {
  d_imp <- data.frame(
    subject = c(1, 1, 1, 1),
    analyte = c("parent", "parent", "metab", "metab"),
    time = c(1, 12, 1, 12),
    conc = c(100, 50, 20, 10)
  )
  o_conc <- PKNCAconc(d_imp, conc ~ time | subject + analyte)
  iv_imp <- data.frame(
    analyte = c("parent", "parent", "metab"),
    start = c(0, 0, 0),
    end = c(12, 12, 12),
    auclast = c(FALSE, TRUE, TRUE),
    cmax = c(TRUE, FALSE, FALSE),
    mr.auclast = c(FALSE, FALSE, TRUE),
    interval_id = c("p1", "p1", NA_character_),
    mr.auclast_ref = c(NA_character_, NA_character_, "p1"),
    impute = c(NA_character_, "start_conc0", "start_conc0")
  )
  res_imp <- pk.nca(PKNCAdata(o_conc, intervals = iv_imp))
  res_ex <- exclude(
    res_imp,
    reason = "bad parent",
    mask = res_imp$result$analyte == "parent" &
      res_imp$result$PPTESTCD == "auclast"
  )
  df_ex <- as.data.frame(res_ex)
  mr_row <- df_ex[df_ex$PPTESTCD == "mr.auclast", , drop = FALSE]
  expect_equal(mr_row$PPORRES, 0.2, tolerance = 1e-12)
  expect_identical(
    mr_row$exclude,
    "Reference auclast (analyte=parent, 0-12): bad parent"
  )
})

test_that("interval_collection_ends leaves interval end unchanged for subjects without positive collection durations", {
  d_clr <- data.frame(
    subject = c(1, 1, 1, 1, 1, 2, 2, 2, 2),
    matrix = c(
      "plasma", "plasma", "plasma", "urine", "urine",
      "plasma", "plasma", "urine", "urine"
    ),
    time = c(0, 12, 18, 0, 12, 0, 12, 0, 12),
    conc = c(10, 10, 10, 100, 50, 10, 10, 100, 50),
    vol = c(NA, NA, NA, 10, 10, NA, NA, 10, 10),
    dur = c(0, 0, 0, 6, 6, 0, 0, 0, 0)
  )
  o_conc <- PKNCAconc(
    d_clr, conc ~ time | subject + matrix, volume = "vol", duration = "dur"
  )
  iv_clr <- data.frame(
    subject = c(1, 2),
    matrix = c("urine", "urine"),
    start = c(0, 0),
    end = c(12, 12),
    clr.last = c(TRUE, TRUE)
  )
  res_clr <- suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = iv_clr)))
  df_clr <- as.data.frame(res_clr)
  expect_equal(
    df_clr$end[df_clr$subject == 1 & df_clr$matrix == "plasma"],
    18
  )
  expect_equal(
    df_clr$end[df_clr$subject == 2 & df_clr$matrix == "plasma"],
    12
  )
  expect_equal(
    df_clr$PPORRES[df_clr$subject == 1 & df_clr$PPTESTCD == "clr.last"],
    1500 / 180,
    tolerance = 1e-12
  )
  expect_equal(
    df_clr$PPORRES[df_clr$subject == 2 & df_clr$PPTESTCD == "clr.last"],
    1500 / 120,
    tolerance = 1e-12
  )
})
