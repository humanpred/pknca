test_that("PKNCAdata", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.conc.analyte <- generate.conc(nsub=5, ntreat=2, time.points=0:24,
                                    nanalytes=2)
  tmp.conc.study <- generate.conc(nsub=5, ntreat=2, time.points=0:24,
                                  nstudies=2)
  tmp.conc.analyte.study <- generate.conc(nsub=5, ntreat=2, time.points=0:24,
                                          nanalytes=2, nstudies=2)
  tmp.dose <- generate.dose(tmp.conc)
  tmp.dose.analyte <- generate.dose(tmp.conc.analyte)
  tmp.dose.study <- generate.dose(tmp.conc.study)
  tmp.dose.analyte.study <- generate.dose(tmp.conc.analyte.study)
  obj.conc <-
    PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.conc.analyte <-
    PKNCAconc(tmp.conc.analyte,
              formula=conc~time|treatment+ID/analyte)
  obj.conc.study <-
    PKNCAconc(tmp.conc.study,
              formula=conc~time|study+treatment+ID)
  obj.conc.analyte.study <-
    PKNCAconc(tmp.conc.analyte.study,
              formula=conc~time|study+treatment+ID/analyte)

  obj.dose <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  obj.dose.analyte <- PKNCAdose(tmp.dose.analyte, formula=dose~time|treatment+ID)
  obj.dose.study <- PKNCAdose(tmp.dose.study, formula=dose~time|study+treatment+ID)
  obj.dose.analyte.study <- PKNCAdose(tmp.dose.analyte.study, formula=dose~time|study+treatment+ID)

  expect_equal(PKNCAdata(obj.conc, obj.dose),
               PKNCAdata(obj.dose, obj.conc),
               info="Input arguments are reversible")
  expect_equal(PKNCAdata(obj.conc.analyte, obj.dose),
               PKNCAdata(obj.dose, obj.conc.analyte),
               info="Combination of dose and analyte works")
  expect_equal(PKNCAdata(data.conc=tmp.conc, formula.conc=conc~time|treatment+ID,
                         data.dose=tmp.dose, formula.dose=dose~time|treatment+ID),
               PKNCAdata(obj.conc, obj.dose),
               info="Concentration and dose data can be created on the fly")

  # Input checking
  expect_error(
    PKNCAdata(obj.conc, obj.dose, options="a"),
    regexp="Must be of type 'list'"
  )
  expect_error(
    PKNCAdata(obj.conc, obj.dose, options=list(1)),
    regexp="Must have names"
  )
  expect_error(PKNCAdata(obj.conc, obj.dose, options=list(foo=1)),
               regexp="Invalid setting for PKNCA.*foo",
               info="Option names")

  # Single dose intervals are appropriately selected.  They come from
  # pknca_interval_table() rather than the single.dose.aucs option now, so a
  # single dose gives one interval to infinity.
  expect_equal(
    PKNCAdata(obj.conc, obj.dose),
    {
      tmp.intervals <-
        tibble::as_tibble(merge(pknca_interval_table(0, Inf, dosing="single"), tmp.dose))
      tmp.intervals <- tmp.intervals[order(tmp.intervals$treatment, tmp.intervals$ID),]
      tmp.intervals$time <- NULL
      tmp.intervals$dose <- NULL
      # The group columns come before the impute column in what is generated
      tmp.intervals <-
        tmp.intervals[, c(setdiff(names(tmp.intervals), "impute"), "impute")]
      tmp <- list(
        conc=obj.conc,
        dose=obj.dose,
        options=list(),
        intervals=tmp.intervals,
        impute=NA_character_
      )
      class(tmp) <- c("PKNCAdata", "list")
      tmp
    },
    ignore_attr=FALSE,
    info="Selection of single dose AUCs"
  )

  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  tmp.conc <- tmp.conc[!(tmp.conc$ID %in% 1),]
  obj.conc <-
    PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.dose <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  expect_warning(expect_warning(
    PKNCAdata(obj.conc, obj.dose),
    class = "pknca_warning_no_intervals_generated"),
    class = "pknca_warning_no_intervals_generated",
    info="No intervals generated due to no concentration data."
  )

  expect_warning(expect_warning(expect_warning(
    PKNCAdata(obj.conc, obj.dose, formula.conc=a~b),
    class = "pknca_warning_dataconc_formulaconc"),
    class = "pknca_warning_no_intervals_generated"),
    class = "pknca_warning_no_intervals_generated"
  )
  expect_warning(expect_warning(expect_warning(
    PKNCAdata(obj.conc, obj.dose, formula.dose=a~b),
    class = "pknca_warning_dataconc_formuladose"),
    class = "pknca_warning_no_intervals_generated"),
    class = "pknca_warning_no_intervals_generated"
  )
})

test_that("PKNCAdata with no or limited dose information", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  obj.conc <-
    PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)

  expect_error(PKNCAdata(obj.conc),
               regexp="If data.dose is not given, intervals must be given",
               info="One of dose and intervals is required (no dose)")
  expect_error(PKNCAdata(obj.conc, data.dose=NA),
               regexp="If data.dose is not given, intervals must be given",
               info="One of dose and intervals is required (NA dose)")
  expect_equal(
    PKNCAdata(obj.conc, intervals=data.frame(start=0, end=24, aucinf.obs=TRUE)),
    {
      tmp <-
        list(
          conc=obj.conc,
          dose=NA,
          options=list(),
          intervals=check.interval.specification(
            data.frame(start=0, end=24, aucinf.obs=TRUE)),
          impute=NA_character_
        )
      class(tmp) <- c("PKNCAdata", "list")
      tmp
    }
  )

  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  obj.conc <-
    PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.dose <- PKNCAdose(tmp.dose, formula=dose~.|treatment+ID)
  expect_error(PKNCAdata(obj.conc, obj.dose),
               regexp="Dose times were not given, so intervals must be manually specified.",
               info="No dose times requires intervals.")
})

test_that("print.PKNCAdata shows group_ref", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  obj.conc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.data.ref <-
    PKNCAdata(
      obj.conc,
      intervals = data.frame(start = 0, end = 24, aucinf.obs = TRUE),
      group_ref = data.frame(treatment = "Trt 1")
    )
  expect_output(
    print(obj.data.ref),
    regexp = "With reference profiles for secondary parameters (group_ref): treatment=Trt 1",
    fixed = TRUE
  )
  # Parameter-specific forms print one entry per parameter with only the
  # columns that apply to it
  obj.data.ref.param <-
    PKNCAdata(
      obj.conc,
      intervals = data.frame(start = 0, end = 24, aucinf.obs = TRUE),
      group_ref = data.frame(parameter = "clr.inf.obs", treatment = "Trt 1")
    )
  expect_output(
    print(obj.data.ref.param),
    regexp = "(group_ref): clr.inf.obs: treatment=Trt 1",
    fixed = TRUE
  )
  obj.data.ref.list <-
    PKNCAdata(
      obj.conc,
      intervals = data.frame(start = 0, end = 24, aucinf.obs = TRUE),
      group_ref = list(clr.inf.obs = data.frame(treatment = "Trt 1"))
    )
  expect_output(
    print(obj.data.ref.list),
    regexp = "(group_ref): clr.inf.obs: treatment=Trt 1",
    fixed = TRUE
  )
})

test_that("print.PKNCAdata", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  obj.conc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.dose <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  obj.data.nodose <- PKNCAdata(obj.conc,
                               intervals=data.frame(start=0, end=24, aucinf.obs=TRUE))
  obj.data.nodose.opt <-
    PKNCAdata(obj.conc,
              intervals=data.frame(start=0, end=24, aucinf.obs=TRUE),
              options=list(min.hl.r.squared=0.95))
  obj.data.dose <- PKNCAdata(obj.conc, data.dose=obj.dose)
  obj.data.units <- PKNCAdata(obj.conc,
                               intervals=data.frame(start=0, end=24, aucinf.obs=TRUE))
  obj.data.units$units <- "mg"

  # These were previously matched with unescaped regexp text (an unescaped
  # "|", among other regex metacharacters, in "conc ~ time | treatment + ID"
  # is alternation, not a literal pipe), so the test passed against nearly
  # any output.  print(formula) also emits an "<environment: 0x...>" tag
  # whenever the formula's enclosing environment prints as more than
  # `<environment: R_GlobalEnv>` (as it does when the package is loaded via
  # `devtools::load_all()`/tested via `devtools::test()`, the documented dev
  # workflow for this package -- see R/class-PKNCAconc.R, out of scope for
  # this change), so it is matched with a wildcard rather than pinned to a
  # specific address.
  escape_regex <- function(x) gsub("([.\\|()\\[\\]{}^$*+?])", "\\\\\\1", x, perl = TRUE)
  optional_env_tag <- "(<environment: 0x[0-9a-f]+>\n)?"
  conc_block <- paste0(
    escape_regex("Formula for concentration:\n conc ~ time | treatment + ID\n"),
    optional_env_tag,
    escape_regex(
"Data are dense PK.
With 2 subjects defined in the 'ID' column.
Nominal time column is not specified.

First 6 rows of concentration data:
 treatment ID time      conc exclude
     Trt 1  1    0 0.0000000    <NA>
     Trt 1  1    1 0.7052248    <NA>
     Trt 1  1    2 0.7144320    <NA>
     Trt 1  1    3 0.8596094    <NA>
     Trt 1  1    4 0.9998126    <NA>
     Trt 1  1    5 0.7651474    <NA>
"
    )
  )

  expect_output(
    print.PKNCAdata(obj.data.nodose),
    regexp = paste0(
      conc_block,
      escape_regex(
"No dosing information.

With 1 rows of interval specifications.
No options are set differently than default."
      )
    ),
    info="Generic print.PKNCAdata works with no dosing"
  )
  expect_output(
    print.PKNCAdata(obj.data.dose),
    regexp = paste0(
      conc_block,
      escape_regex(
"Formula for dosing:
 dose ~ time | treatment + ID
Nominal time column is not specified.

Data for dosing:
 treatment ID dose time exclude         route duration
     Trt 1  1    1    0    <NA> extravascular        0
     Trt 1  2    1    0    <NA> extravascular        0
     Trt 2  1    2    0    <NA> extravascular        0
     Trt 2  2    2    0    <NA> extravascular        0

With 4 rows of interval specifications.
No options are set differently than default."
      )
    ),
    info="Generic print.PKNCAdata works with dosing"
  )

  expect_output(
    print.PKNCAdata(obj.data.nodose.opt),
    regexp = paste0(
      conc_block,
      escape_regex(
"No dosing information.

With 1 rows of interval specifications.
Options changed from default are:
$min.hl.r.squared
[1] 0.95"
      )
    ),
    info="Generic print.PKNCAdata works with no dosing and with options changed"
  )
  expect_output(
    print.PKNCAdata(obj.data.units),
    regexp = paste0(
      conc_block,
      escape_regex(
"No dosing information.

With 1 rows of interval specifications.
With units
No options are set differently than default."
      )
    ),
    info="Generic print.PKNCAdata works with units"
  )
})

test_that("summary.PKNCAdata", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  obj.conc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.dose <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  obj.data.nodose <- PKNCAdata(obj.conc,
                               intervals=data.frame(start=0, end=24, aucinf.obs=TRUE))

  expect_output(summary(obj.data.nodose),
                regexp="Formula for concentration:
 conc ~ time | treatment + ID
With 2 subjects defined in the 'ID' column.
Nominal time column is not specified.

Group summary:
 Group Name Count
  treatment     2
         ID     4

First 6 rows of concentration data:
 treatment ID time      conc exclude
     Trt 1  1    0 0.0000000    <NA>
     Trt 1  1    1 0.7052248    <NA>
     Trt 1  1    2 0.7144320    <NA>
     Trt 1  1    3 0.8596094    <NA>
     Trt 1  1    4 0.9998126    <NA>
     Trt 1  1    5 0.7651474    <NA>
No dosing information.

With 1 rows of interval specifications.
No options are set differently than default.",
                info="Generic summary.PKNCAdata works.")
})

test_that("no intervals auto-determined (Fix GitHub issue #84)", {
  tmp_conc <-
    data.frame(
      Subject=1,
      Treatment=c(1, rep(2, 6)),
      Time=c(0, 1:6),
      Conc=1
    )
  tmp_dose <-
    data.frame(
      Subject=1,
      Treatment=c(1, 2),
      Time=c(0, 1),
      Dose=1
    )

  # Treatment 1 has its only concentration at the time of its dose, so there is
  # nothing after the dose to calculate and it gets no interval at all; it used
  # to be given the single.dose.aucs intervals regardless.  Treatment 2 has a
  # profile after its dose at time 1.
  interval_1 <- pknca_interval_table(1, Inf, dosing="single")
  interval_1 <-
    cbind(
      interval_1[, setdiff(names(interval_1), "impute")],
      data.frame(Treatment=2, Subject=1),
      interval_1[, "impute", drop=FALSE]
    )
  expect_warning(
    two_single_dose_treatments <-
      PKNCAdata(
        PKNCAconc(data=tmp_conc, Conc~Time|Treatment+Subject),
        PKNCAdose(data=tmp_dose, Dose~Time|Treatment+Subject)
      ),
    regexp="No intervals generated"
  )
  expect_equal(
    two_single_dose_treatments$intervals,
    interval_1,
    ignore_attr=TRUE
  )
  # Grouping the doses by subject alone puts both doses in one group, so the
  # last dose gets an interval one tau long and the half-life beyond it.  The
  # boundaries are unchanged; the parameters within them come from
  # pknca_interval_table() now.
  interval_2_ss <- pknca_interval_table(1, 2, dosing="steady_state")
  interval_2 <-
    check.interval.specification(
      dplyr::bind_rows(
        interval_2_ss[, setdiff(names(interval_2_ss), "impute")],
        check.interval.specification(data.frame(start=1, end=Inf, half.life=TRUE))
      )
    )
  interval_2$Treatment <- 2
  interval_2$Subject <- 1
  interval_2$impute <- c(interval_2_ss$impute, NA_character_)
  # The doses are an hour apart, and without a unit that is taken to be an hour,
  # which is no nominal interval
  expect_warning(
    expect_warning(
      two_multiple_dose_treatments <-
        PKNCAdata(
          PKNCAconc(data=tmp_conc, Conc~Time|Treatment+Subject),
          PKNCAdose(data=tmp_dose, Dose~Time|Subject)
        ),
      regexp="No intervals generated"
    ),
    class="pknca_warning_tau_not_nominal"
  )
  expect_equal(
    two_multiple_dose_treatments$intervals,
    interval_2,
    ignore_attr=TRUE
  )
})

test_that("Ensure that unexpected arguments to PKNCAdata give an error (related to issue #83)", {
  tmp.conc <- generate.conc(nsub=2, ntreat=1, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  obj.conc <-
    PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.dose <-
    PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  expect_error(mydata <- PKNCAdata(obj.conc, obj.dose, 1),
               regexp="Unknown argument")
})

test_that("intervals may be a tibble", {
  tmp.conc <- generate.conc(nsub=2, ntreat=1, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  obj.conc <-
    PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)
  obj.dose <-
    PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  intervals <- data.frame(start=0, end=24, aucinf.obs=TRUE)
  mydata_tibble <- PKNCAdata(obj.conc, obj.dose, intervals=dplyr::as_tibble(intervals))
  mydata <- PKNCAdata(obj.conc, obj.dose, intervals=intervals)
  expect_equal(
    as.data.frame(pk.nca(mydata_tibble)),
    as.data.frame(pk.nca(mydata))
  )
})

test_that("PKNCAdata units (#336)", {
  # Typical use
  # More than one concentration, and one of them after the dose, so that an
  # interval can be generated at all; this test is about the units.
  d_conc <-
    data.frame(
      conc = c(1, 2, 1), time = 0:2, concu_x = "A", timeu_x = "B", amountu_x = "C"
    )
  d_dose <- data.frame(dose = 1, time = 0, doseu_x = "D")

  o_conc <- PKNCAconc(data = d_conc, conc~time, concu = "concu_x", timeu = "timeu_x")
  o_dose <- PKNCAdose(data = d_dose, dose~time, doseu = "doseu_x")
  o_data <- PKNCAdata(o_conc, o_dose)
  expect_equal(
    o_data$units,
    pknca_units_table(concu = "A", doseu = "D", timeu = "B")
  )
  # The stored table is exactly the one the units table builder gives
  expect_identical(o_data$units, pknca_units_table(o_data))
  suppressWarnings(o_nca <- pk.nca(o_data))
  expect_true("Cmax (A)" %in% names(summary(o_nca)))

  # multiple unit values cause an error
  d_conc <- data.frame(conc = 1, time = 0:1, concu_x = c("A", "C"), timeu_x = "B", amountu_x = "C")
  d_dose <- data.frame(dose = 1, time = 0, doseu_x = "B")

  o_conc <- PKNCAconc(data = d_conc, conc~time, concu = "concu_x")
  o_dose <- PKNCAdose(data = d_dose, dose~time, doseu = "doseu_x")
  expect_error(
    PKNCAdata(o_conc, o_dose),
    regexp = "Units should be uniform at least across concentration groups"
  )
})

test_that("getGroups works", {
  # Check that it works with grouping [contains only the grouping column(s)]
  o_conc_group <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  data_group <- as.data.frame(datasets::Theoph)
  expected_group <- data.frame(Subject = data_group$Subject)
  o_data_group <- PKNCAdata(o_conc_group, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  expect_equal(getGroups(o_data_group), expected_group)

  # Check that it works without groupings as expected [empty]
  o_conc_nongroup <- PKNCAconc(as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1,], conc~Time)
  o_data_nogroup <- PKNCAdata(o_conc_nongroup, intervals = data.frame(start = 0, end = 1, cmax = TRUE))

  # It should be an empty data.frame with 11 rows
  expect_equal(getGroups(o_data_nogroup), data.frame(A = 1:11)[, -1])
})

test_that("PKNCAdata auto-interval generation works with no grouping variables", {
  d <- as.data.frame(datasets::Theoph[datasets::Theoph$Subject == 1, ])
  o_conc <- PKNCAconc(d, conc~Time)
  d_dose <- d[d$Time == 0, , drop = FALSE]
  o_dose <- PKNCAdose(d_dose, Dose~Time)
  o_data <- PKNCAdata(o_conc, o_dose)
  expect_true(nrow(o_data$intervals) > 0)
})

test_that("group_vars.PKNCAdata", {
  o_conc_group <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data_group <- PKNCAdata(o_conc_group, intervals = data.frame(start = 0, end = 1, cmax = TRUE))

  expect_equal(dplyr::group_vars(o_data_group), "Subject")

  # Check that it works without groupings as expected [empty]
  o_conc_nongroup <- PKNCAconc(as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1,], conc~Time)
  o_data_nogroup <- PKNCAdata(o_conc_nongroup, intervals = data.frame(start = 0, end = 1, cmax = TRUE))

  expect_equal(dplyr::group_vars(o_data_nogroup), character(0))
})

test_that("print.PKNCAdata reports imputation only when it is requested", {
  o_conc <- PKNCAconc(data.frame(conc = c(1, 2, 1), time = 0:2, subject = 1), conc~time|subject)
  intervals <- data.frame(start = 0, end = 2, auclast = TRUE)
  # PKNCAdata() stores NA_character_ when no imputation is given
  o_data_none <- PKNCAdata(o_conc, intervals = intervals)
  expect_equal(o_data_none$impute, NA_character_)
  output_none <- capture.output(print(o_data_none))
  expect_false(any(grepl("With imputation", output_none, fixed = TRUE)))
  o_data_impute <- PKNCAdata(o_conc, intervals = intervals, impute = "start_conc0")
  output_impute <- capture.output(print(o_data_impute))
  expect_equal(sum(output_impute == "With imputation: start_conc0"), 1)
})

test_that("The legacy single-dose intervals warn for a time unit other than hours", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- data.frame(subject = 1, time = c(0, 30, 60, 120), conc = c(0, 2, 1, 0.5))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_dose <- PKNCAdose(d_dose, dose~time|subject)
  o_conc_min <- PKNCAconc(d_conc, conc~time|subject, timeu = "min")
  # The 24 in the single.dose.aucs table is only used by the legacy method; the
  # intervals generated otherwise run from the dose to infinity, so there is no
  # 24 to be in the wrong unit and nothing to warn about.
  legacy <- list(auto.interval.method = "legacy")
  expect_warning(
    o_data_min <- PKNCAdata(o_conc_min, o_dose, options = legacy),
    regexp = "the time unit is 'min', so they end at 24 min",
    class = "pknca_warning_single_dose_aucs_unit"
  )
  # The table is not changed
  expect_equal(o_data_min$intervals$end, c(24, Inf))
  # The builder does not assume hours, so it does not warn, and its interval
  # carries no 24
  expect_no_warning(o_data_builder <- PKNCAdata(o_conc_min, o_dose))
  expect_equal(o_data_builder$intervals$end, Inf)
  # No warning for hours, an unknown unit, no unit, manual intervals, a
  # non-default single.dose.aucs, or multiple doses
  expect_no_warning(
    PKNCAdata(PKNCAconc(d_conc, conc~time|subject, timeu = "hr"), o_dose, options = legacy)
  )
  expect_no_warning(
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, timeu = "not_a_unit"), o_dose, options = legacy
    )
  )
  expect_no_warning(
    PKNCAdata(PKNCAconc(d_conc, conc~time|subject), o_dose, options = legacy)
  )
  expect_no_warning(
    PKNCAdata(
      o_conc_min, o_dose, intervals = data.frame(start = 0, end = 120, cmax = TRUE),
      options = legacy
    )
  )
  expect_no_warning(
    PKNCAdata(
      o_conc_min, o_dose,
      options =
        list(
          auto.interval.method = "legacy",
          single.dose.aucs = data.frame(start = 0, end = 120, auclast = TRUE)
        )
    )
  )
  o_dose_multi <- PKNCAdose(data.frame(subject = 1, time = c(0, 60), dose = 1), dose~time|subject)
  # Multiple doses do not use the single-dose intervals.  With the time unit
  # known, the 60 minute dosing interval is compared with the nominal intervals,
  # and it matches none of them.
  expect_warning(
    PKNCAdata(o_conc_min, o_dose_multi, options = legacy),
    class = "pknca_warning_tau_not_nominal"
  )
  # A time unit given as a column is checked, too
  d_conc$timeu_col <- "day"
  expect_warning(
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, timeu = "timeu_col"), o_dose, options = legacy
    ),
    regexp = "'day'",
    class = "pknca_warning_single_dose_aucs_unit"
  )
})

mock_pkncadata_no_units <- function(pkg) {
  !identical(pkg, "units") && requireNamespace(pkg, quietly = TRUE)
}

test_that("legacy single-dose intervals warn for min and day without the units package", {
  d_conc <- data.frame(
    subject = 1,
    time = c(0, 30, 60, 120),
    conc = c(0, 2, 1, 0.5),
    timeu_day = "day"
  )
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_conc_min <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "min")
  o_conc_day <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "day")
  o_conc_day_col <- PKNCAconc(
    d_conc, conc ~ time | subject, timeu = "timeu_day"
  )
  legacy <- list(auto.interval.method = "legacy")

  with_units_min <- suppressWarnings(
    PKNCAdata(o_conc_min, o_dose, options = legacy)
  )
  with_units_day <- suppressWarnings(
    PKNCAdata(o_conc_day, o_dose, options = legacy)
  )

  local_mocked_bindings(pknca_has_package = mock_pkncadata_no_units)
  expect_warning(
    no_units_min <- PKNCAdata(o_conc_min, o_dose, options = legacy),
    regexp = "the time unit is 'min', so they end at 24 min",
    class = "pknca_warning_single_dose_aucs_unit"
  )
  expect_identical(no_units_min$intervals, with_units_min$intervals)

  expect_warning(
    no_units_day <- PKNCAdata(o_conc_day, o_dose, options = legacy),
    regexp = "the time unit is 'day', so they end at 24 day",
    class = "pknca_warning_single_dose_aucs_unit"
  )
  expect_identical(no_units_day$intervals, with_units_day$intervals)

  expect_warning(
    PKNCAdata(o_conc_day_col, o_dose, options = legacy),
    regexp = "'day'",
    class = "pknca_warning_single_dose_aucs_unit"
  )

  # No warning for hours spellings, units outside pknca_difftime_unit_map,
  # unknown units, or missing timeu
  for (u in c("hr", "hours", "ms", "not_a_unit")) {
    expect_no_warning(
      PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | subject, timeu = u),
        o_dose,
        options = legacy
      )
    )
  }
  expect_no_warning(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      o_dose,
      options = legacy
    )
  )
})

test_that("pknca_hours_factor converts time units with the units package", {
  # "hr" needs no conversion (and no units package)
  expect_equal(pknca_hours_factor("hr"), 1)
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_equal(pknca_hours_factor("min"), 1/60)
  expect_equal(pknca_hours_factor("day"), 24)
  expect_equal(pknca_hours_factor("not_a_unit"), NA_real_)
})

test_that("PKNCAdata stops when no group gets an interval", {
  # Samples only at the dose leave every group without an interval
  d_conc <- data.frame(subject = 1:2, time = 0, conc = 1)
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 1)
  # The warnings for each group come first and are kept
  expect_warning(
    expect_warning(
      expect_error(
        PKNCAdata(PKNCAconc(d_conc, conc~time|subject), PKNCAdose(d_dose, dose~time|subject)),
        regexp = "No intervals could be generated for any group",
        class = "pknca_error_no_intervals"
      ),
      regexp = "^subject=2: No intervals generated",
      class = "pknca_warning_no_intervals_limited_data"
    ),
    regexp = "^subject=1: No intervals generated",
    class = "pknca_warning_no_intervals_limited_data"
  )
})

test_that("PKNCAdata keeps the intervals of the groups that get them", {
  times <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  d_conc <-
    rbind(
      data.frame(subject = 1, time = times, conc = exp(-0.2 * times)),
      data.frame(subject = 2, time = 0, conc = 1)
    )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 1)
  expect_warning(
    ret <- PKNCAdata(PKNCAconc(d_conc, conc~time|subject), PKNCAdose(d_dose, dose~time|subject)),
    regexp = "^subject=2: No intervals generated",
    class = "pknca_warning_no_intervals_limited_data"
  )
  expect_equal(ret$intervals$subject, 1)
  expect_equal(ret$intervals$start, 0)
  expect_equal(ret$intervals$end, Inf)
  expect_false("data_intervals" %in% names(ret$intervals))
})

test_that("PKNCAdata() reads impute = NA and impute = NULL as the default", {
  d_conc <- data.frame(time = 0:4, conc = c(0, 4, 3, 2, 1))
  d_dose <- data.frame(time = 0, dose = 1)
  o_conc <- PKNCAconc(d_conc, conc~time)
  o_dose <- PKNCAdose(d_dose, dose~time)
  intervals <- data.frame(start = 0, end = 4, auclast = TRUE)
  # auclast by the linear-up/log-down rule from the observed data
  auclast_none <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals)))$PPORRES
  for (current_impute in list(NA, NA_character_, "", NULL)) {
    o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals, impute = current_impute)
    expect_identical(o_data$impute, NA_character_)
    expect_equal(as.data.frame(pk.nca(o_data))$PPORRES, auclast_none)
  }

  # NA, "", or NULL finds an "impute" column in the intervals:  without the
  # time-0 sample, start_conc0 adds back the same 0 at time 0, so auclast is
  # unchanged
  d_conc_nozero <- d_conc[-1, ]
  o_conc_nozero <- PKNCAconc(d_conc_nozero, conc~time)
  intervals_impute <- data.frame(start = 0, end = 4, auclast = TRUE, impute = "start_conc0")
  for (current_impute in list(NA, "", NULL)) {
    o_data <- PKNCAdata(o_conc_nozero, o_dose, intervals = intervals_impute, impute = current_impute)
    expect_identical(o_data$impute, NA_character_)
    expect_equal(as.data.frame(pk.nca(o_data))$PPORRES, auclast_none)
  }
})

test_that("PKNCAdata() refuses cross-object _ref clashes without re-warning on non-clashing _ref groups", {
  d_conc <- data.frame(subject = 1, time = 0:2, conc = c(1, 2, 1))
  d_dose <- data.frame(subject = 1, subject_ref = 1, time = 0, dose = 1)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  expect_warning(
    o_dose <- PKNCAdose(d_dose, dose ~ time | subject_ref),
    regexp = "subject_ref",
    class = "pknca_warning_group_col_ref_suffix"
  )
  expect_no_warning(
    expect_error(
      PKNCAdata(o_conc, o_dose),
      regexp = "Rename: subject_ref$",
      class = "pknca_error_group_col_ref_reserved"
    )
  )

  # Non-clashing `_ref` grouping columns warn once on PKNCAconc/PKNCAdose and
  # not again in PKNCAdata() or pk.nca()
  d_conc_ok <- data.frame(arm_ref = "A", subject = 1, time = 0:2, conc = c(0, 2, 1))
  d_dose_ok <- data.frame(arm_ref = "A", subject = 1, time = 0, dose = 10)
  expect_no_warning(
    expect_warning(
      o_conc_ok <- PKNCAconc(d_conc_ok, conc ~ time | arm_ref + subject),
      regexp = "arm_ref",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_no_warning(
    expect_warning(
      o_dose_ok <- PKNCAdose(d_dose_ok, dose ~ time | arm_ref + subject),
      regexp = "arm_ref",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_no_warning(
    o_data_ok <- PKNCAdata(
      o_conc_ok, o_dose_ok,
      intervals = data.frame(start = 0, end = 2, cmax = TRUE)
    )
  )
  expect_no_warning(res_ok <- pk.nca(o_data_ok))
  expect_equal(as.data.frame(res_ok)$PPORRES, 2)
})

test_that("PKNCAdata() validates options without colliding with PKNCA.options() formals", {
  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 10, 6, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  o_kic_null <- PKNCAdata(o_conc, o_dose, options = list(keep_interval_cols = NULL))
  expect_identical(o_kic_null$options, list(keep_interval_cols = NULL))

  o_dbg_false <- PKNCAdata(o_conc, o_dose, options = list(debug = FALSE))
  expect_identical(o_dbg_false$options, list(debug = FALSE))

  expect_error(
    PKNCAdata(o_conc, o_dose, options = list(debug = NULL)),
    class = "pknca_error_invalid_option_debug"
  )
  err_auc_null <- expect_error(
    PKNCAdata(o_conc, o_dose, options = list(auc.method = NULL)),
    class = "pknca_error_invalid_option_auc_method"
  )
  expect_s3_class(err_auc_null, "pknca_error_invalid_option")

  for (bad_name in c("check", "default", "name", "value")) {
    bad_opts <- setNames(list(TRUE), bad_name)
    expect_error(
      PKNCAdata(o_conc, o_dose, options = bad_opts),
      regexp = paste0("Invalid setting for PKNCA: ", bad_name),
      class = "pknca_error_invalid_option_check"
    )
  }

  expect_error(
    PKNCAdata(o_conc, o_dose, options = list(min.hl.points = 5, max.hl.points = 4)),
    class = "pknca_error_invalid_option_hl_points"
  )
})

test_that("print.PKNCAdata and summary.PKNCAdata return x invisibly", {
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 5, 2))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  o_data <- PKNCAdata(o_conc, o_dose)
  invisible(utils::capture.output(res_print <- withVisible(print(o_data))))
  expect_false(res_print$visible)
  expect_identical(res_print$value, o_data)

  invisible(utils::capture.output(res_sum <- withVisible(summary(o_data))))
  expect_false(res_sum$visible)
  expect_identical(res_sum$value, o_data)

  # With non-default options (ends with printing options) and without dose
  o_data_opt <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = 2, cmax = TRUE),
    options = list(auc.method = "linear")
  )
  invisible(utils::capture.output(res_opt <- withVisible(print(o_data_opt))))
  expect_false(res_opt$visible)
  expect_identical(res_opt$value, o_data_opt)

  # Degenerate single-point input
  o_single <- PKNCAdata(
    PKNCAconc(data.frame(subject = 1, time = 0, conc = 5), conc ~ time | subject),
    PKNCAdose(data.frame(subject = 1, time = 0, dose = 100), dose ~ time | subject),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  )
  invisible(utils::capture.output(res_single <- withVisible(print(o_single))))
  expect_false(res_single$visible)
  expect_identical(res_single$value, o_single)
})

test_that("every registered S3 print method for a PKNCA class returns invisibly", {
  ns <- asNamespace("PKNCA")
  all_methods <- as.character(utils::methods("print"))
  all_classes <- sub("^print\\.", "", all_methods)
  pknca_classes <- character()
  for (cls in all_classes) {
    fn <- utils::getS3method("print", cls, optional = TRUE)
    if (!is.null(fn) && identical(environment(fn), ns)) {
      pknca_classes <- c(pknca_classes, cls)
    }
  }

  d_conc <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 5, 2))
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  )
  o_res <- pk.nca(o_data)
  o_sum_res <- summary(o_res)
  o_prov <- attr(o_res, "provenance", exact = TRUE)

  d_be_par <- data.frame(
    subject = 1:6,
    period = 1L,
    treatment = c("R", "R", "R", "T", "T", "T"),
    PPTESTCD = "auclast",
    PPORRES = c(100, 110, 95, 105, 108, 98),
    PPORRESU = "hr*ng/mL"
  )
  o_be_reg <- be_regulator("FDA")
  o_be_ds <- be_dataset(
    d_be_par,
    reference_col = "treatment",
    reference_value = "R",
    endpoints = "auclast"
  )
  o_be_des <- be_design(
    d_be_par,
    subject = "subject",
    sequence = NA_character_,
    period = "period",
    treatment = "treatment",
    reference_value = "R"
  )
  o_be_wv <- be_within_var(
    d_be_par,
    value = "PPORRES",
    subject = "subject",
    period = "period",
    treatment = "treatment",
    reference_value = "R"
  )
  o_be_assess <- be_assess(
    d_be_par,
    reference_col = "treatment",
    reference_value = "R",
    endpoints = "auclast",
    regulator = "ABE",
    model_type = "anova"
  )
  o_sum_be_assess <- summary(o_be_assess)
  o_be_cmp <- be_compare(
    d_be_par,
    reference_col = "treatment",
    reference_value = "R",
    endpoints = "auclast",
    regulators = c("ABE", "descriptive"),
    model_type = "anova"
  )
  o_sum_be_cmp <- summary(o_be_cmp)

  fixtures <- list(
    PKNCAconc = o_conc,
    PKNCAdose = o_dose,
    PKNCAdata = o_data,
    summary_PKNCAresults = o_sum_res,
    provenance = o_prov,
    be_regulator = o_be_reg,
    be_dataset = o_be_ds,
    be_design = o_be_des,
    be_within_var = o_be_wv,
    be_assess = o_be_assess,
    summary_be_assess = o_sum_be_assess,
    be_compare = o_be_cmp,
    summary_be_compare = o_sum_be_cmp
  )

  expect_setequal(pknca_classes, names(fixtures))
  for (cls in pknca_classes) {
    obj <- fixtures[[cls]]
    expect_s3_class(obj, cls)
    invisible(utils::capture.output(res <- withVisible(print(obj))))
    expect_false(res$visible, info = cls)
    expect_identical(res$value, obj, info = cls)
  }
})

test_that("PKNCAdata() requires PPTESTCD and PPORRESU columns in units", {
  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 10, 6, 3, 1))
  d_dose <- data.frame(subject = 1, time = 0, dose = 1)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  for (bad_units in list(
    data.frame(PPTESTCD = "cmax"),
    data.frame(PPORRESU = "ng/mL"),
    data.frame(other = "x")
  )) {
    expect_error(
      PKNCAdata(o_conc, o_dose, units = bad_units),
      regexp = "must have at least names 'PPTESTCD' and 'PPORRESU'",
      class = "pknca_error_units_missing_cols"
    )
  }

  good_units <- data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL")
  o_data <- PKNCAdata(o_conc, o_dose, units = good_units)
  expect_identical(o_data$units, good_units)
})
