# Build the expected single-dose intervals tibble for each unique group
# combination in `conc_df`, with group columns placed before `impute`.
expected_single_dose_intervals <- function(conc_df, group_cols) {
  groups <- unique(conc_df[, group_cols, drop = FALSE])
  base <- pknca_interval_table(0, Inf, dosing = "single")
  param_cols <- setdiff(names(base), "impute")
  idx <- rep(1L, nrow(groups))
  tibble::as_tibble(cbind(
    base[idx, param_cols, drop = FALSE],
    groups,
    base[idx, "impute", drop = FALSE]
  ))
}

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
  d_analyte <- PKNCAdata(obj.conc.analyte, obj.dose.analyte)
  expect_equal(
    d_analyte,
    PKNCAdata(obj.dose.analyte, obj.conc.analyte),
    info = "Combination of analyte conc and analyte dose is reversible"
  )
  expect_equal(dplyr::group_vars(d_analyte), c("treatment", "ID", "analyte"))
  expect_equal(
    getGroups(d_analyte),
    tmp.conc.analyte[, c("treatment", "ID", "analyte")]
  )
  expect_equal(nrow(d_analyte$intervals), 20L)
  expect_equal(
    d_analyte$intervals,
    expected_single_dose_intervals(
      tmp.conc.analyte,
      c("treatment", "ID", "analyte")
    ),
    ignore_attr = FALSE
  )

  d_study <- PKNCAdata(obj.conc.study, obj.dose.study)
  expect_equal(
    d_study,
    PKNCAdata(obj.dose.study, obj.conc.study),
    info = "Combination of study conc and study dose is reversible"
  )
  expect_equal(dplyr::group_vars(d_study), c("study", "treatment", "ID"))
  expect_equal(
    getGroups(d_study),
    tmp.conc.study[, c("study", "treatment", "ID")]
  )
  expect_equal(nrow(d_study$intervals), 20L)
  expect_equal(
    d_study$intervals,
    expected_single_dose_intervals(
      tmp.conc.study,
      c("study", "treatment", "ID")
    ),
    ignore_attr = FALSE
  )

  d_analyte_study <- PKNCAdata(obj.conc.analyte.study, obj.dose.analyte.study)
  expect_equal(
    d_analyte_study,
    PKNCAdata(obj.dose.analyte.study, obj.conc.analyte.study),
    info = "Combination of analyte and study conc and dose is reversible"
  )
  expect_equal(
    dplyr::group_vars(d_analyte_study),
    c("study", "treatment", "ID", "analyte")
  )
  expect_equal(
    getGroups(d_analyte_study),
    tmp.conc.analyte.study[, c("study", "treatment", "ID", "analyte")]
  )
  expect_equal(nrow(d_analyte_study$intervals), 40L)
  expect_equal(
    d_analyte_study$intervals,
    expected_single_dose_intervals(
      tmp.conc.analyte.study,
      c("study", "treatment", "ID", "analyte")
    ),
    ignore_attr = FALSE
  )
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

# Capture summary(x) output lines without the non-deterministic formula
# environment address line emitted by print.formula() inside local test frames.
capture_pkncadata_summary <- function(x) {
  out <- utils::capture.output(ret <- withVisible(summary(x)))
  list(
    lines = out[!grepl("^<environment: 0x[0-9a-f]+>$", out)],
    value = ret$value,
    visible = ret$visible
  )
}

test_that("summary.PKNCAdata", {
  tmp.conc <- generate.conc(nsub = 2, ntreat = 2, time.points = 0:24)
  tmp.dose <- generate.dose(tmp.conc)
  obj.conc <- PKNCAconc(tmp.conc, formula = conc ~ time | treatment + ID)
  obj.dose <- PKNCAdose(tmp.dose, formula = dose ~ time | treatment + ID)
  obj.data.nodose <- PKNCAdata(
    obj.conc,
    intervals = data.frame(start = 0, end = 24, aucinf.obs = TRUE)
  )
  obj.data.dose <- PKNCAdata(obj.conc, obj.dose)

  conc_summary_lines <- c(
    "Formula for concentration:",
    " conc ~ time | treatment + ID",
    "Data are dense PK.",
    "With 2 subjects defined in the 'ID' column.",
    "Nominal time column is not specified.",
    "",
    "Group summary:",
    " Group Name Count",
    "  treatment     2",
    "         ID     4",
    "",
    "First 6 rows of concentration data:",
    " treatment ID time      conc exclude",
    "     Trt 1  1    0 0.0000000    <NA>",
    "     Trt 1  1    1 0.7052248    <NA>",
    "     Trt 1  1    2 0.7144320    <NA>",
    "     Trt 1  1    3 0.8596094    <NA>",
    "     Trt 1  1    4 0.9998126    <NA>",
    "     Trt 1  1    5 0.7651474    <NA>"
  )

  res_nodose <- capture_pkncadata_summary(obj.data.nodose)
  expect_false(res_nodose$visible)
  expect_identical(res_nodose$value, obj.data.nodose)
  expect_equal(
    res_nodose$lines,
    c(
      conc_summary_lines,
      "No dosing information.",
      "",
      "With 1 rows of interval specifications.",
      "No options are set differently than default."
    ),
    info = "Generic summary.PKNCAdata works without dosing."
  )

  res_dose <- capture_pkncadata_summary(obj.data.dose)
  expect_false(res_dose$visible)
  expect_identical(res_dose$value, obj.data.dose)
  expect_equal(
    res_dose$lines,
    c(
      conc_summary_lines,
      "Formula for dosing:",
      " dose ~ time | treatment + ID",
      "Nominal time column is not specified.",
      "",
      "Number unique entries in each group:",
      " treatment ID",
      "         2  2",
      "",
      "Data for dosing:",
      " treatment ID dose time exclude         route duration",
      "     Trt 1  1    1    0    <NA> extravascular        0",
      "     Trt 1  2    1    0    <NA> extravascular        0",
      "     Trt 2  1    2    0    <NA> extravascular        0",
      "     Trt 2  2    2    0    <NA> extravascular        0",
      "",
      "With 4 rows of interval specifications.",
      "No options are set differently than default."
    ),
    info = "Generic summary.PKNCAdata works with dosing."
  )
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
  err_unnamed <- expect_error(
    PKNCAdata(obj.conc, obj.dose, 1),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unnamed),
    paste(
      "Unknown argument(s) to PKNCAdata(): (unnamed).",
      " All arguments other than `data.conc` and `data.dose` must be named."
    )
  )
  err_typo <- expect_error(
    PKNCAdata(obj.conc, obj.dose, interval = data.frame(start = 0, end = 24)),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_typo),
    "Unknown argument(s) to PKNCAdata(): `interval` (did you mean `intervals`?)."
  )
  err_mixed <- expect_error(
    PKNCAdata(obj.conc, obj.dose, intervls = 1, 2),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_mixed),
    paste(
      "Unknown argument(s) to PKNCAdata():",
      "`intervls` (did you mean `intervals`?), (unnamed).",
      " All arguments other than `data.conc` and `data.dose` must be named."
    )
  )
  err_unrelated <- expect_error(
    PKNCAdata(obj.conc, obj.dose, foo_unused = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unrelated),
    "Unknown argument(s) to PKNCAdata(): `foo_unused`."
  )
  err_dup <- expect_error(
    PKNCAdata(obj.conc, obj.dose, foo_unused = 1, foo_unused = 2),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dup),
    "Unknown argument(s) to PKNCAdata(): `foo_unused`."
  )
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

test_that("pknca_warn_single_dose_aucs_unit reads timeu column when timeu_pref is set", {
  withr::local_options(warnPartialMatchDollar = TRUE)
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 30, 60, 120),
    conc = c(0, 2, 1, 0.5),
    timeu_min = "min",
    timeu_hr = "hr",
    timeu_na = NA_character_,
    stringsAsFactors = FALSE
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1L, time = 0, dose = 1),
    dose ~ time | subject
  )
  legacy <- list(auto.interval.method = "legacy")

  # Column in minutes with preferred hours still warns for minutes
  o_conc_min <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "timeu_min",
    timeu_pref = "hr"
  )
  expect_warning(
    o_data_min <- PKNCAdata(o_conc_min, o_dose, options = legacy),
    regexp = "the time unit is 'min', so they end at 24 min",
    class = "pknca_warning_single_dose_aucs_unit"
  )
  expect_equal(o_data_min$intervals$end, c(24, Inf))

  # Column in hours with preferred days does not warn spuriously
  o_conc_hr <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "timeu_hr",
    timeu_pref = "day"
  )
  expect_no_warning(PKNCAdata(o_conc_hr, o_dose, options = legacy))

  # All-NA timeu column with preferred days does not warn spuriously
  o_conc_na <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    timeu = "timeu_na",
    timeu_pref = "day"
  )
  expect_no_warning(
    PKNCA:::pknca_warn_single_dose_aucs_unit(o_conc_na, options = legacy)
  )
})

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

  local_without_package("units")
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

pknca_test_warn_store <- new.env(parent = emptyenv())

pknca_test_record_warning <- function(w) {
  n <- length(pknca_test_warn_store$warnings) + 1L
  pknca_test_warn_store$warnings[[n]] <- list(
    class = class(w),
    message = conditionMessage(w)
  )
  invokeRestart("muffleWarning")
}

pknca_test_capture_warnings <- function(expr) {
  pknca_test_warn_store$warnings <- list()
  val <- withCallingHandlers(expr, warning = pknca_test_record_warning)
  list(value = val, warnings = pknca_test_warn_store$warnings)
}

pknca_test_mixed_schedule_data <- function() {
  conc_rows <- list(
    # Single dose at 0 (extravascular)
    data.frame(
      subject = "single_0",
      time = c(0, 1, 2, 4, 8, 24),
      conc = c(0, 10, 8, 5, 2, 0.5)
    ),
    # Single dose at 24 (extravascular)
    data.frame(
      subject = "single_24",
      time = c(24, 25, 26, 28, 32, 48),
      conc = c(0, 10, 8, 5, 2, 0.5)
    ),
    # Repeated regular doses (first_dose, multiple, steady_state)
    data.frame(
      subject = "regular_md",
      time = c(0, 1, 4, 12, 24, 25, 28, 36, 48, 72, 73, 76, 84, 96),
      conc = c(0, 8, 5, 2, 1, 9, 6, 3, 1.5, 1.5, 10, 7, 3.5, 1.5)
    ),
    # Irregular doses without an identifiable tau
    data.frame(
      subject = "irregular_no_tau",
      time = c(0, 1, 5, 6, 10, 37, 40, 50),
      conc = c(0, 8, 3, 9, 5, 0.5, 10, 2)
    ),
    # Regimen change (by-segment intervals)
    data.frame(
      subject = "regimen_change",
      time = c(0, 1, 4, 8, 12, 24, 36, 48, 49, 52, 60, 72, 96, 97, 100, 108, 120),
      conc = c(0, 8, 5, 3, 2, 2, 2, 2, 10, 7, 4, 2, 1, 9, 6, 3, 1)
    ),
    # Steady state with one dose record
    data.frame(
      subject = "ss_one_dose",
      time = c(143.9, 145, 146, 148, 152, 168),
      conc = c(1.5, 10, 8, 5, 2.5, 1.5)
    ),
    # IV bolus single dose
    data.frame(
      subject = "bolus_single",
      time = c(0.1, 0.5, 1, 2, 4, 8, 24),
      conc = c(20, 16, 12, 8, 4, 2, 0.5)
    ),
    # IV bolus repeated doses
    data.frame(
      subject = "bolus_md",
      time = c(0, 0.2, 1, 4, 12, 24, 24.2, 25, 28, 36, 48, 48.2, 49, 52, 60, 72),
      conc = c(0, 20, 12, 5, 2, 1, 21, 13, 6, 2.5, 1.2, 21, 13, 6, 2.5, 1.2)
    ),
    # IV short infusion
    data.frame(
      subject = "infusion_short",
      time = c(0, 0.5, 1, 2, 4, 8, 24),
      conc = c(0, 8, 15, 10, 5, 2, 0.4)
    ),
    # IV continuous infusion
    data.frame(
      subject = "infusion_cont",
      time = c(0, 1, 2, 4, 8, 24),
      conc = c(0, 4, 7, 9, 10, 10)
    ),
    # Group with no samples after its dose
    data.frame(
      subject = "no_samples_after",
      time = c(0, 5, 10),
      conc = c(0, 0, 0)
    ),
    # Repeated doses with a late sample past last_dose + tau
    data.frame(
      subject = "late_sample",
      time = c(0, 1, 4, 12, 24, 48, 49, 52, 60, 72, 96, 120),
      conc = c(0, 8, 5, 2, 1, 1, 9, 6, 3, 1.2, 0.4, 0.1)
    )
  )
  dose_rows <- list(
    data.frame(subject = "single_0", time = 0, dose = 100, route = "extravascular", duration = 0),
    data.frame(subject = "single_24", time = 24, dose = 100, route = "extravascular", duration = 0),
    data.frame(subject = "regular_md", time = c(0, 24, 48, 72), dose = 100, route = "extravascular", duration = 0),
    data.frame(subject = "irregular_no_tau", time = c(0, 5, 37), dose = 100, route = "extravascular", duration = 0),
    data.frame(subject = "regimen_change", time = c(0, 12, 24, 36, 48, 72, 96), dose = 100, route = "extravascular", duration = 0),
    data.frame(subject = "ss_one_dose", time = 144, dose = 100, route = "extravascular", duration = 0),
    data.frame(subject = "bolus_single", time = 0, dose = 100, route = "intravascular", duration = 0),
    data.frame(subject = "bolus_md", time = c(0, 24, 48), dose = 100, route = "intravascular", duration = 0),
    data.frame(subject = "infusion_short", time = 0, dose = 100, route = "intravascular", duration = 1),
    data.frame(subject = "infusion_cont", time = 0, dose = 100, route = "intravascular", duration = 24),
    data.frame(subject = "no_samples_after", time = 10, dose = 100, route = "extravascular", duration = 0),
    data.frame(subject = "late_sample", time = c(0, 24, 48), dose = 100, route = "extravascular", duration = 0)
  )
  list(d_conc = do.call(rbind, conc_rows), d_dose = do.call(rbind, dose_rows))
}

pknca_test_custom_auto_param <- function(conc) {
  max(conc)
}

test_that("PKNCAdata() automatic intervals match single-group runs across mixed schedules", {
  mixed <- pknca_test_mixed_schedule_data()
  o_conc <- PKNCAconc(mixed$d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(
    mixed$d_dose, dose ~ time | subject,
    route = "route", duration = "duration"
  )

  for (imp in list(NA_character_, "start_conc0")) {
    whole <- pknca_test_capture_warnings(PKNCAdata(o_conc, o_dose, impute = imp))
    subjects <- unique(mixed$d_conc$subject)
    solo_intervals <- list()
    solo_warnings <- list()
    for (s in subjects) {
      sub_conc <- PKNCAconc(
        mixed$d_conc[mixed$d_conc$subject == s, , drop = FALSE],
        conc ~ time | subject
      )
      sub_dose <- PKNCAdose(
        mixed$d_dose[mixed$d_dose$subject == s, , drop = FALSE],
        dose ~ time | subject,
        route = "route", duration = "duration"
      )
      if (identical(s, "no_samples_after")) {
        pknca_test_warn_store$warnings <- list()
        expect_error(
          withCallingHandlers(
            PKNCAdata(sub_conc, sub_dose, impute = imp),
            warning = pknca_test_record_warning
          ),
          class = "pknca_error_no_intervals"
        )
        solo_warnings <- c(solo_warnings, pknca_test_warn_store$warnings)
      } else {
        res_s <- pknca_test_capture_warnings(
          PKNCAdata(sub_conc, sub_dose, impute = imp)
        )
        solo_intervals[[length(solo_intervals) + 1L]] <- res_s$value$intervals
        solo_warnings <- c(solo_warnings, res_s$warnings)
      }
    }
    expected_intervals <- dplyr::bind_rows(solo_intervals)
    expect_identical(whole$value$intervals, expected_intervals)
    expect_identical(whole$warnings, solo_warnings)
    expect_equal(length(whole$warnings), 3L)
    expect_equal(
      whole$warnings[[1L]]$class[1L],
      "pknca_warning_no_tau_for_intervals"
    )
    expect_equal(
      whole$warnings[[2L]]$class[1L],
      "pknca_warning_intervals_by_segment"
    )
    expect_equal(
      whole$warnings[[3L]]$class[1L],
      "pknca_warning_no_intervals_limited_data"
    )
  }
})

test_that("PKNCAdata() reflects newly registered parameters and changed options across calls", {
  local_pknca_options()
  local_interval_cols()

  d_conc <- data.frame(
    subject = rep(1:2, each = 6L),
    time = rep(c(0, 1, 2, 4, 8, 24), 2L),
    conc = rep(c(0, 10, 8, 5, 2, 0.5), 2L)
  )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  first_data <- PKNCAdata(o_conc, o_dose)
  expect_false("pknca_test_auto_param" %in% names(first_data$intervals))

  local_global_fun("pknca_test_custom_auto_param", pknca_test_custom_auto_param)
  add.interval.col(
    "pknca_test_auto_param",
    FUN = "pknca_test_custom_auto_param",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test auto param",
    desc = "Test auto-selected common parameter",
    tier = "common",
    selection = list(concept = "peak_conc")
  )

  second_data <- PKNCAdata(o_conc, o_dose)
  expect_true("pknca_test_auto_param" %in% names(second_data$intervals))
  expect_identical(second_data$intervals$pknca_test_auto_param, c(TRUE, TRUE))

  # Changed auto.interval.method and single.dose.aucs options take effect
  legacy_default <- PKNCAdata(
    o_conc, o_dose, options = list(auto.interval.method = "legacy")
  )
  expect_equal(legacy_default$intervals$end, c(24, Inf, 24, Inf))

  PKNCA.options(
    auto.interval.method = "legacy",
    single.dose.aucs = data.frame(start = 0, end = 12, cmax = TRUE)
  )
  legacy_custom <- PKNCAdata(o_conc, o_dose)
  expect_equal(legacy_custom$intervals$end, c(12, 12))
  expect_identical(legacy_custom$intervals$cmax, c(TRUE, TRUE))
  expect_identical(legacy_custom$intervals$auclast, c(FALSE, FALSE))

  # Changed auto.interval.tolerance and tau.choices options take effect
  PKNCA.options(default = TRUE)
  d_conc_tol <- data.frame(
    subject = 1L,
    time = c(0, 1, 4, 23.5, 25, 28, 47.5),
    conc = c(0, 10, 5, 1, 11, 6, 1.2)
  )
  d_dose_tol <- data.frame(subject = 1L, time = c(0, 24), dose = 100)
  o_conc_tol <- PKNCAconc(d_conc_tol, conc ~ time | subject)
  o_dose_tol <- PKNCAdose(d_dose_tol, dose ~ time | subject)
  tight <- PKNCAdata(
    o_conc_tol, o_dose_tol, options = list(auto.interval.tolerance = 0.001)
  )
  wide <- PKNCAdata(
    o_conc_tol, o_dose_tol, options = list(auto.interval.tolerance = 0.05)
  )
  expect_equal(tight$intervals$end, Inf)
  expect_equal(wide$intervals$end, c(24, 48))

  d_dose_bid <- data.frame(
    subject = 1L,
    time = c(0, 10, 24, 34, 48, 58, 72, 82, 96, 106),
    dose = 100
  )
  d_conc_bid <- data.frame(
    subject = 1L,
    time = c(96, 100, 106, 110, 120, 144),
    conc = c(1, 5, 2, 6, 1, 0.5)
  )
  o_conc_bid <- PKNCAconc(d_conc_bid, conc ~ time | subject)
  o_dose_bid <- PKNCAdose(d_dose_bid, dose ~ time | subject)
  tau_24 <- PKNCAdata(o_conc_bid, o_dose_bid)
  tau_48 <- PKNCAdata(o_conc_bid, o_dose_bid, options = list(tau.choices = 48))
  expect_equal(tau_24$intervals$start, c(96, 96, 106))
  expect_equal(tau_24$intervals$end, c(106, 120, Inf))
  expect_equal(tau_48$intervals$start, c(96, 96))
  expect_equal(tau_48$intervals$end, c(106, 144))
})

test_that("PKNCAdata() stores normalized plain-list options and warns once across groups", {
  d_conc <- data.frame(
    subject = rep(1:3, each = 5),
    time = rep(c(0, 1, 2, 4, 8), 3),
    conc = rep(c(0, 10, 6, 3, 1), 3)
  )
  d_dose <- data.frame(subject = 1:3, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  w_norm <- testthat::capture_warnings(
    o_data <- PKNCAdata(
      o_conc, o_dose,
      options = list(
        first.tmax = 1,
        conc.na = "DROP",
        min.hl.points = 2.5
      )
    )
  )
  expect_identical(length(w_norm), 2L)
  expect_identical(
    o_data$options,
    list(first.tmax = TRUE, conc.na = "drop", min.hl.points = 2)
  )
  expect_false(inherits(o_data$options, "pknca_options_merged"))

  # Multi-group auto-interval generation with warning-raising tau.choices warns once
  d_dose_m <- data.frame(
    subject = rep(1:3, each = 2),
    time = rep(c(0, 24), 3),
    dose = 100
  )
  d_conc_m <- data.frame(
    subject = rep(1:3, each = 4),
    time = rep(c(0, 4, 24, 28), 3),
    conc = rep(c(0, 10, 2, 12), 3)
  )
  w_tau <- testthat::capture_warnings(
    o_data_tau <- PKNCAdata(
      PKNCAconc(d_conc_m, conc ~ time | subject),
      PKNCAdose(d_dose_m, dose ~ time | subject),
      options = list(tau.choices = matrix(c(12, 24), nrow = 1))
    )
  )
  expect_identical(
    sum(grepl("tau\\.choices must be a vector", w_tau)),
    1L
  )
  expect_identical(o_data_tau$options, list(tau.choices = c(12, 24)))
})

test_that("PKNCAdata() honors user-set single.dose.aucs under default builder method", {
  local_pknca_options(.default = TRUE)

  d_conc <- data.frame(
    subject = rep(1:2, each = 5L),
    time = rep(c(0, 1, 2, 6, 12), 2L),
    conc = rep(c(0, 10, 8, 4, 1), 2L)
  )
  d_dose <- data.frame(subject = 1:2, time = c(0, 2), dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  i12 <- data.frame(start = 0, end = 12, auclast = TRUE, cmax = TRUE)
  i6 <- data.frame(start = 0, end = 6, cmax = TRUE)
  default_tbl <- PKNCA_options_defaults("single.dose.aucs")

  # Default is unchanged when single.dose.aucs is not set
  o_default <- PKNCAdata(o_conc, o_dose)
  expect_equal(o_default$intervals$start, c(0, 2))
  expect_equal(o_default$intervals$end, c(Inf, Inf))
  expect_equal(
    o_default$intervals$impute,
    c("start_predose_conc0", "start_predose_conc0")
  )

  # 1) Given in PKNCAdata(options = ): shifted to dose time, no auto imputation
  o_opt <- PKNCAdata(o_conc, o_dose, options = list(single.dose.aucs = i12))
  expect_equal(o_opt$intervals$subject, c(1L, 2L))
  expect_equal(o_opt$intervals$start, c(0, 2))
  expect_equal(o_opt$intervals$end, c(12, 14))
  expect_identical(o_opt$intervals$auclast, c(TRUE, TRUE))
  expect_identical(o_opt$intervals$cmax, c(TRUE, TRUE))
  expect_identical(o_opt$intervals$half.life, c(FALSE, FALSE))
  expect_false("impute" %in% names(o_opt$intervals))

  # Explicit default table in PKNCAdata(options = ) is honored with no warning
  o_conc_min <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "min")
  expect_no_warning(
    o_opt_def <- PKNCAdata(
      o_conc_min, o_dose,
      options = list(single.dose.aucs = default_tbl)
    )
  )
  expect_equal(o_opt_def$intervals$start, c(0, 0, 2, 2))
  expect_equal(o_opt_def$intervals$end, c(24, Inf, 26, Inf))
  expect_false("impute" %in% names(o_opt_def$intervals))

  # Explicit default table under legacy also emits no non-hours warning
  expect_no_warning(
    o_leg_def <- PKNCAdata(
      o_conc_min, o_dose,
      options = list(
        auto.interval.method = "legacy",
        single.dose.aucs = default_tbl
      )
    )
  )
  expect_equal(o_leg_def$intervals$end, c(24, Inf, 26, Inf))

  # User wanting imputation supplies impute
  o_opt_imp <- PKNCAdata(
    o_conc, o_dose,
    impute = "start_conc0",
    options = list(single.dose.aucs = i12)
  )
  expect_identical(o_opt_imp$impute, "start_conc0")
  expect_false("impute" %in% names(o_opt_imp$intervals))

  # 2) Set globally via PKNCA.options(): applies with no non-hours warning
  PKNCA.options(single.dose.aucs = i12)
  expect_no_warning(o_global <- PKNCAdata(o_conc_min, o_dose))
  expect_equal(o_global$intervals$start, c(0, 2))
  expect_equal(o_global$intervals$end, c(12, 14))
  expect_identical(o_global$intervals$auclast, c(TRUE, TRUE))
  expect_identical(o_global$intervals$cmax, c(TRUE, TRUE))
  expect_false("impute" %in% names(o_global$intervals))

  # Precedence: PKNCAdata(options = ) wins over global PKNCA.options()
  o_prec <- PKNCAdata(o_conc, o_dose, options = list(single.dose.aucs = i6))
  expect_equal(o_prec$intervals$start, c(0, 2))
  expect_equal(o_prec$intervals$end, c(6, 8))
  expect_identical(o_prec$intervals$cmax, c(TRUE, TRUE))
  expect_identical(o_prec$intervals$auclast, c(FALSE, FALSE))

  # IV bolus and IV infusion: user's single.dose.aucs wins
  d_dose_iv <- data.frame(
    subject = c(1L, 2L),
    time = c(0, 0),
    dose = c(100, 100),
    route = c("intravascular", "intravascular"),
    duration = c(0, 1)
  )
  o_dose_iv <- PKNCAdose(
    d_dose_iv,
    dose ~ time | subject,
    route = "route",
    duration = "duration"
  )
  o_iv <- PKNCAdata(o_conc, o_dose_iv)
  expect_equal(o_iv$intervals$subject, c(1L, 2L))
  expect_equal(o_iv$intervals$start, c(0, 0))
  expect_equal(o_iv$intervals$end, c(12, 12))
  expect_identical(o_iv$intervals$auclast, c(TRUE, TRUE))
  expect_identical(o_iv$intervals$cmax, c(TRUE, TRUE))
  expect_identical(o_iv$intervals$c0, c(FALSE, FALSE))
  expect_identical(o_iv$intervals$aucivlast, c(FALSE, FALSE))
  expect_identical(o_iv$intervals$ceoi, c(FALSE, FALSE))
  expect_false("impute" %in% names(o_iv$intervals))

  # Sparse data: user's single.dose.aucs wins
  d_conc_sp <- data.frame(
    trt = "A",
    subject = c(1L, 2L, 3L, 4L),
    time = c(0, 1, 4, 12),
    conc = c(0, 10, 4, 1)
  )
  d_dose_sp <- data.frame(trt = "A", time = 0, dose = 100)
  o_sp <- PKNCAdata(
    PKNCAconc(d_conc_sp, conc ~ time | trt + subject, sparse = TRUE),
    PKNCAdose(d_dose_sp, dose ~ time | trt)
  )
  expect_equal(o_sp$intervals$start, 0)
  expect_equal(o_sp$intervals$end, 12)
  expect_identical(o_sp$intervals$auclast, TRUE)
  expect_identical(o_sp$intervals$cmax, TRUE)
  expect_false("impute" %in% names(o_sp$intervals))

  # Mixed groups: one single-dose group and one multiple-dose group
  d_conc_mix <- data.frame(
    subject = c(rep(1L, 5L), rep(2L, 7L)),
    time = c(2, 3, 4, 8, 14, 0, 1, 8, 24, 25, 32, 48),
    conc = c(0, 10, 8, 4, 1, 0, 10, 4, 1, 11, 5, 1.2)
  )
  d_dose_mix <- data.frame(
    subject = c(1L, 2L, 2L),
    time = c(2, 0, 24),
    dose = 100
  )
  o_mix <- PKNCAdata(
    PKNCAconc(d_conc_mix, conc ~ time | subject),
    PKNCAdose(d_dose_mix, dose ~ time | subject)
  )
  iv_s <- o_mix$intervals[o_mix$intervals$subject == 1L, , drop = FALSE]
  iv_m <- o_mix$intervals[o_mix$intervals$subject == 2L, , drop = FALSE]
  expect_equal(iv_s$start, 2)
  expect_equal(iv_s$end, 14)
  expect_identical(iv_s$auclast, TRUE)
  expect_identical(iv_s$cmax, TRUE)
  expect_identical(iv_s$impute, NA_character_)
  expect_equal(iv_m$start, c(0, 24))
  expect_equal(iv_m$end, c(24, 48))
  expect_identical(iv_m$aucint.inf.obs, c(TRUE, TRUE))
  expect_identical(iv_m$impute, c("start_predose_conc0", "start_predose"))

  # Setting global PKNCA.options() back to exact default restores builder
  PKNCA.options(single.dose.aucs = default_tbl)
  o_reset <- PKNCAdata(o_conc, o_dose)
  expect_equal(o_reset$intervals$start, c(0, 2))
  expect_equal(o_reset$intervals$end, c(Inf, Inf))
  expect_equal(
    o_reset$intervals$impute,
    c("start_predose_conc0", "start_predose_conc0")
  )

  # PKNCAdata() under legacy with IV dosing and impute does not trigger
  # pknca_error_legacy_interval_args
  o_iv_legacy <- PKNCAdata(
    o_conc, o_dose_iv,
    impute = "start_conc0",
    options = list(auto.interval.method = "legacy")
  )
  expect_equal(o_iv_legacy$intervals$end, c(24, Inf, 24, Inf))
  expect_identical(o_iv_legacy$impute, "start_conc0")
  expect_false("impute" %in% names(o_iv_legacy$intervals))

  PKNCA.options(auto.interval.method = "legacy")
  o_iv_legacy_global <- PKNCAdata(o_conc, o_dose_iv, impute = "start_conc0")
  expect_equal(o_iv_legacy_global$intervals$end, c(24, Inf, 24, Inf))
  expect_identical(o_iv_legacy_global$impute, "start_conc0")
})

test_that("PKNCAdata() does not warn on an unused stale global single.dose.aucs", {
  local_interval_cols()
  local_pknca_options(.default = TRUE)

  expect_warning(
    PKNCA.options(
      single.dose.aucs = data.frame(
        start = c(0, 12),
        end = c(12, 24),
        cmax = c(TRUE, FALSE)
      )
    ),
    class = "pknca_warning_interval_nothing_calculated"
  )
  add.interval.col(
    name = "pknca_test_unused_stale_sd",
    FUN = "pk.calc.cmax",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test col",
    desc = "Test col"
  )

  d_conc_3 <- data.frame(
    subject = rep(1:3, each = 10L),
    time = rep(c(0, 1, 8, 24, 25, 32, 48, 49, 56, 72), 3L),
    conc = rep(c(0, 10, 4, 1, 11, 5, 1.2, 12, 6, 1.3), 3L)
  )
  d_dose_3 <- expand.grid(subject = 1:3, time = c(0, 24, 48), dose = 100)
  o_conc_3 <- PKNCAconc(d_conc_3, conc ~ time | subject)
  o_dose_3 <- PKNCAdose(d_dose_3, dose ~ time | subject)

  expect_no_warning(o_multi <- PKNCAdata(o_conc_3, o_dose_3))
  expect_identical(nrow(o_multi$intervals), 9L)
  expect_true("pknca_test_unused_stale_sd" %in% names(o_multi$intervals))
  expect_identical(o_multi$intervals$pknca_test_unused_stale_sd, rep(FALSE, 9L))
})
