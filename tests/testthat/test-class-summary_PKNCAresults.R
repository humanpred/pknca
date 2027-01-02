# These tests are about how results are summarized, so the intervals are given
# explicitly as the single.dose.aucs option:  that is what PKNCAdata() used to
# generate automatically for single-dose data, and it keeps the two-interval
# layout these expectations were written for.  The intervals PKNCAdata() now
# generates come from pknca_interval_table() and are tested in
# test-choose-intervals.R and test-class-PKNCAresults.R.

test_that("PKNCAresults summary", {
  # Note that generate.conc sets the random seed, so it doesn't have
  # to happen here.
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  myresult <- pk.nca(mydata)

  # Testing the summarization
  mysummary <- summary(myresult)
  expect_true(is.data.frame(mysummary))
  expect_equal(
    mysummary,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        N = "2",
        auclast = c("13.8 [2.51]", "."),
        cmax = c(".", "0.970 [4.29]"),
        tmax = c(".", "3.00 [2.00, 4.00]"),
        half.life = c(".", "14.2 [2.79]"),
        aucinf.obs = c(".", "20.5 [6.84]")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects"
    ),
    info = "simple summary of PKNCAresults performs as expected"
  )

  tmpconc <- generate.conc(2, 1, 0:24)
  tmpconc$conc[tmpconc$ID %in% 2] <- 0
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  # Not capturing the warning due to R bug
  # https://bugs.r-project.org/bugzilla3/show_bug.cgi?id=17122
  # expect_warning(myresult <- pk.nca(mydata),
  #               regexp="Too few points for half-life calculation")
  suppressWarnings(myresult <- pk.nca(mydata))
  mysummary <- summary(myresult)
  expect_equal(
    mysummary,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        N = "2",
        auclast = c("13.5 [NC]", "."),
        cmax = c(".", "1.00 [NC]"),
        tmax = c(".", "4.00, n=1"),
        half.life = c(".", "16.1, n=1"),
        aucinf.obs = c(".", "21.5 [NC]")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects; n: number of measurements included in summary; NC: not calculated"
    ),
    info = "summary of PKNCAresults with some missing values results in NA for spread"
  )

  tmpconc <- generate.conc(2, 1, 0:24)
  tmpconc$conc <- 0
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  # Not capturing the warning due to R bug
  # https://bugs.r-project.org/bugzilla3/show_bug.cgi?id=17122
  # expect_warning(myresult <- pk.nca(mydata),
  #               regexp="Too few points for half-life calculation")
  suppressWarnings(myresult <- pk.nca(mydata))
  mysummary <- summary(myresult)
  expect_equal(
    mysummary,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        N = "2",
        auclast = c("NC", "."),
        cmax = c(".", "NC"),
        tmax = c(".", "NC"),
        half.life = c(".", "NC"),
        aucinf.obs = c(".", "NC")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects; NC: not calculated"
    ),
    info = "summary of PKNCAresults without most results gives NC"
  )

  mysummary <- summary(myresult,
    not_requested = "NR",
    not_calculated = "NoCalc"
  )
  expect_equal(
    mysummary,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        N = "2",
        auclast = c("NoCalc", "NR"),
        cmax = c("NR", "NoCalc"),
        tmax = c("NR", "NoCalc"),
        half.life = c("NR", "NoCalc"),
        aucinf.obs = c("NR", "NoCalc")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects; NoCalc: not calculated"
    ),
    info = "Summary respects the not.requested.string and not.calculated.string"
  )

  mysummary <- summary(myresult,
    summarize_n = FALSE,
    not_requested = "NR",
    not_calculated = "NoCalc"
  )
  expect_equal(
    mysummary,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        auclast = c("NoCalc", "NR"),
        cmax = c("NR", "NoCalc"),
        tmax = c("NR", "NoCalc"),
        half.life = c("NR", "NoCalc"),
        aucinf.obs = c("NR", "NoCalc")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; NoCalc: not calculated"
    ),
    info = "N is optionally omitted"
  )
})

test_that("PKNCAresults summary counts N correctly", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = data.frame(start = 0, end = c(24, Inf), cmax = TRUE))
  myresult <- pk.nca(mydata)

  # Testing the summarization
  mysummary_two_row <- summary(myresult)
  expect_warning(
    expect_warning(
      mysummary_one_row <- summary(myresult, drop_group = c("ID", "end")),
      "Some subjects may have more than one result for cmax"
    ),
    "drop.group including start or end may result in incorrect groupings"
  )
  expect_equal(mysummary_two_row$N, c("2", "2"))
  expect_equal(mysummary_one_row$N, "2")

  # No subject identifier
  tmpconc <- generate.conc(1, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time)
  mydata <- PKNCAdata(myconc, mydose, intervals = data.frame(start = 0, end = c(24, Inf), cmax = TRUE))
  myresult <- pk.nca(mydata)

  mysummary_one_subject <- summary(myresult)
  expect_false("N" %in% names(mysummary_one_subject))
  expect_warning(
    mysummary_one_subject_askn <- summary(myresult, summarize_n = TRUE),
    "summarize_n was requested, but no subject column exists"
  )
  expect_false("N" %in% names(mysummary_one_subject_askn))
})

test_that("dropping `start` and `end` from groups is allowed with a warning.", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  myresult <- pk.nca(mydata)

  expect_warning(
    current_summary <- summary(myresult, drop_group = c("ID", "start")),
    regexp = "drop.group including start or end may result", fixed = TRUE
  )
  expect_false("start" %in% names(current_summary))
})

test_that("summary.PKNCAresults manages exclusions as missing not as non-existent.", {
  # Note that generate.conc sets the random seed, so it doesn't have
  # to happen here.
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  myresult <- pk.nca(mydata)
  myresult_excluded <-
    exclude(
      myresult,
      reason = "testing",
      mask = with(
        as.data.frame(myresult),
        PPTESTCD %in% "auclast" & ID %in% 1
      )
    )
  myresult_excluded2 <-
    exclude(
      myresult,
      reason = "testing",
      mask = with(
        as.data.frame(myresult),
        PPTESTCD %in% "auclast"
      )
    )
  # Testing the summarization
  mysummary <- summary(myresult)
  mysummary_excluded <- summary(myresult_excluded)
  mysummary_excluded2 <- summary(myresult_excluded2)
  expect_equal(
    mysummary,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        N = "2",
        auclast = c("13.8 [2.51]", "."),
        cmax = c(".", "0.970 [4.29]"),
        tmax = c(".", "3.00 [2.00, 4.00]"),
        half.life = c(".", "14.2 [2.79]"),
        aucinf.obs = c(".", "20.5 [6.84]")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects"
    ),
    info = "simple summary of PKNCAresults performs as expected"
  )
  expect_equal(
    mysummary_excluded,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        N = "2",
        auclast = c("14.0, n=1", "."),
        cmax = c(".", "0.970 [4.29]"),
        tmax = c(".", "3.00 [2.00, 4.00]"),
        half.life = c(".", "14.2 [2.79]"),
        aucinf.obs = c(".", "20.5 [6.84]")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects; n: number of measurements included in summary"
    ),
    info = "summary of PKNCAresults correctly excludes auclast when requested"
  )
  expect_equal(
    mysummary_excluded2,
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = c(24, Inf),
        treatment = "Trt 1",
        N = "2",
        auclast = c("NC", "."),
        cmax = c(".", "0.970 [4.29]"),
        tmax = c(".", "3.00 [2.00, 4.00]"),
        half.life = c(".", "14.2 [2.79]"),
        aucinf.obs = c(".", "20.5 [6.84]")
      ),
      caption = "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects; NC: not calculated"
    ),
    info = "summary of PKNCAresults correctly excludes all of auclast when requested"
  )
})

test_that("print.summary_PKNCAresults works", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  myresult <- pk.nca(mydata)

  expect_output(
    print(summary(myresult)),
    paste(
      " start end treatment N     auclast         cmax              tmax   half.life.*",
      "     0  24     Trt 1 2 13.8 \\[2.51\\]            .                 .           ..*",
      "     0 Inf     Trt 1 2           . 0.970 \\[4.29\\] 3.00 \\[2.00, 4.00\\] 14.2 \\[2.79\\].*",
      "",
      "Caption: auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation",
      sep = "\n"
    )
  )
})

test_that("print.summary_PKNCAresults supports caption_prefix", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  myresult <- pk.nca(mydata)
  
  expect_output(
    print(summary(myresult, caption_prefix = "Summary:")),
    paste(
      " start end treatment N     auclast         cmax              tmax   half.life.*",
      "     0  24     Trt 1 2 13.8 \\[2.51\\]            .                 .           ..*",
      "     0 Inf     Trt 1 2           . 0.970 \\[4.29\\] 3.00 \\[2.00, 4.00\\] 14.2 \\[2.79\\].*",
      "",
      "Caption: Summary: auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation",
      sep = "\n"
    )
  )
})


test_that("the not calculated abbreviation is described in the caption only when it is used", {
  caption_args <-
    list(
      param_names = "cmax",
      pretty_names = FALSE,
      footnote_N = FALSE,
      footnote_n = FALSE,
      not_calculated = "NC",
      caption_prefix = NULL
    )
  expect_equal(
    do.call(get_summary_PKNCAresults_caption, c(caption_args, footnote_not_calculated = FALSE)),
    "cmax: geometric mean and geometric coefficient of variation",
    info = "no value was not calculated, so the abbreviation is omitted"
  )
  expect_equal(
    do.call(get_summary_PKNCAresults_caption, c(caption_args, footnote_not_calculated = TRUE)),
    "cmax: geometric mean and geometric coefficient of variation; NC: not calculated"
  )
  caption_args$not_calculated <- "NoCalc"
  expect_equal(
    do.call(get_summary_PKNCAresults_caption, c(caption_args, footnote_not_calculated = TRUE)),
    "cmax: geometric mean and geometric coefficient of variation; NoCalc: not calculated",
    info = "the user's not_calculated string is what is described"
  )
  caption_args$not_calculated <- "NC"
  caption_args$footnote_N <- TRUE
  caption_args$footnote_n <- TRUE
  expect_equal(
    do.call(get_summary_PKNCAresults_caption, c(caption_args, footnote_not_calculated = TRUE)),
    "cmax: geometric mean and geometric coefficient of variation; N: number of subjects; n: number of measurements included in summary; NC: not calculated",
    info = "the abbreviation comes after the N and n footnotes"
  )
})


test_that("summary pretty_name control", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  myresult <- pk.nca(mydata)

  d_units_orig <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr")
  d_units_std <-
    pknca_units_table(
      concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "hr",
      conversions = data.frame(PPORRESU = "ng/mL", PPSTRESU = "mg/mL")
    )
  mydata_orig <- PKNCAdata(myconc, mydose, units = d_units_orig,
                           intervals = PKNCA.options("single.dose.aucs"))
  myresult_units_orig <- pk.nca(mydata_orig)
  mydata_std <- PKNCAdata(
    myconc,
    mydose,
    units = d_units_std,
    intervals = PKNCA.options("single.dose.aucs")
  )
  myresult_units_std <- pk.nca(mydata_std)

  s_plain <- summary(myresult)
  s_pretty <- summary(myresult, pretty_names = TRUE)
  s_plain_units <- summary(myresult_units_orig, pretty_names = FALSE)
  s_pretty_units <- summary(myresult_units_orig)
  s_plain_std <- summary(myresult_units_std, pretty_names = FALSE)
  s_pretty_std <- summary(myresult_units_std)
  expect_equal(
    names(s_plain),
    c("start", "end", "treatment", "N", "auclast", "cmax", "tmax", "half.life", "aucinf.obs")
  )
  expect_equal(
    names(s_pretty),
    c(
      "Interval start", "Interval end", "treatment", "N", "AUClast",
      "Cmax", "Tmax", "Half-life", "AUCinf,obs"
    )
  )
  expect_equal(
    names(s_plain_units),
    c(
      "start", "end", "treatment", "N", "auclast (hr*ng/mL)", "cmax (ng/mL)",
      "tmax (hr)", "half.life (hr)", "aucinf.obs (hr*ng/mL)"
    )
  )
  expect_equal(
    names(s_pretty_units),
    c(
      "Interval start", "Interval end", "treatment", "N", "AUClast (hr*ng/mL)",
      "Cmax (ng/mL)", "Tmax (hr)", "Half-life (hr)", "AUCinf,obs (hr*ng/mL)"
    )
  )
  expect_equal(
    names(s_plain_std),
    c(
      "start", "end", "treatment", "N", "auclast (hr*ng/mL)", "cmax (mg/mL)",
      "tmax (hr)", "half.life (hr)", "aucinf.obs (hr*ng/mL)"
    )
  )
  expect_equal(
    names(s_pretty_std),
    c(
      "Interval start", "Interval end", "treatment", "N", "AUClast (hr*ng/mL)",
      "Cmax (mg/mL)", "Tmax (hr)", "Half-life (hr)", "AUCinf,obs (hr*ng/mL)"
    )
  )
  expect_equal(s_plain_std[["cmax (mg/mL)"]], c(".", "9.70e-7 [4.29]"))
  expect_equal(s_pretty_std[["Cmax (mg/mL)"]], c(".", "9.70e-7 [4.29]"))
  # Captions use the pretty_names, if requested
  expect_equal(
    attr(s_plain, "caption"),
    "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects"
  )
  expect_equal(
    attr(s_pretty, "caption"),
    "AUClast, Cmax, AUCinf,obs: geometric mean and geometric coefficient of variation; Tmax: median and range; Half-life: arithmetic mean and standard deviation; N: number of subjects"
  )
  # Default for pretty_names are kept
  expect_equal(
    names(s_plain),
    names(summary(myresult, pretty_names = FALSE))
  )
  expect_equal(
    names(s_pretty_units),
    names(summary(myresult_units_orig, pretty_names = TRUE))
  )
  expect_equal(
    names(s_pretty_std),
    names(summary(myresult_units_std, pretty_names = TRUE))
  )
})

test_that("roundingSummarize", {
  expect_error(
    roundingSummarize(1, "foo"),
    regexp = "foo is not in the summarization instructions from PKNCA.set.summary"
  )

  PKNCA.set.summary(name = "lambda.z.n.points", description = "not a real parameter", point = mean, spread = sd, rounding = function(x) round(x, 1))
  expect_equal(roundingSummarize(1.2345, "lambda.z.n.points"), "1.2")
  PKNCA.set.summary(name = "lambda.z.n.points", description = "not a real parameter", point = mean, spread = sd, rounding = list(round = 1))
  expect_equal(roundingSummarize(1.2345, "lambda.z.n.points"), "1.2")

  # reset it
  PKNCA.set.summary(
    name = "lambda.z.n.points",
    description = "median and range",
    point = business.median,
    spread = business.range
  )
})

test_that("PKNCAresults summary counts N and n", {
  tmpconc <- generate.conc(2, 1, 0:6)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  suppressWarnings(
    myresult <- pk.nca(mydata)
  )
  o_summary <- summary(myresult)
  expect_equal(o_summary$half.life, c(".", "85.0, n=1"))
  expect_equal(
    attr(o_summary, "caption"),
    "auclast, cmax, aucinf.obs: geometric mean and geometric coefficient of variation; tmax: median and range; half.life: arithmetic mean and standard deviation; N: number of subjects; n: number of measurements included in summary"
  )
})

test_that("summary.PKNCAresults drop_param argument works", {
  tmpconc <- generate.conc(2, 1, 0:6)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = PKNCA.options("single.dose.aucs"))
  suppressWarnings(
    myresult <- pk.nca(mydata)
  )
  o_summary <- summary(myresult)
  expect_true("auclast" %in% names(o_summary))
  o_summary_noauclast <- summary(myresult, drop_param = "auclast")
  expect_false("auclast" %in% names(o_summary_noauclast))
})

# Sparse results with one sample per animal at each time and two treatments.
# A sparse AUClast is one estimate per treatment, with its standard error on
# the auclast_se row.
sparse_summary_results <- function(intervals = data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE),
                                   options = list()) {
  d_conc <- expand.grid(time = c(0, 1, 2, 4, 8, 24), rep = 1:3, treatment = c("A", "B"))
  d_conc$id <- paste(d_conc$treatment, d_conc$time, d_conc$rep)
  d_conc$conc <-
    10 * exp(-0.2 * d_conc$time) * (1 - exp(-2 * d_conc$time)) *
    (1 + c(-0.1, 0, 0.1)[d_conc$rep]) * c(A = 1, B = 0.8)[as.character(d_conc$treatment)]
  d_dose <- data.frame(treatment = c("A", "B"), time = 0, dose = 1)
  # Requesting a deprecated sparse name warns once per session
  o_data <-
    suppressWarnings(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | treatment + id, sparse = TRUE),
      PKNCAdose(d_dose, dose ~ time | treatment),
      intervals = intervals,
      options = options
    ))
  suppressWarnings(suppressMessages(pk.nca(o_data)))
}

test_that("summary combines a sparse AUClast with its standard error from another row (#170)", {
  res <- sparse_summary_results()
  d_res <- as.data.frame(res)
  auc <- d_res$PPORRES[d_res$PPTESTCD == "auclast"]
  se <- d_res$PPORRES[d_res$PPTESTCD == "auclast_se"]
  o_summary <- summary(res)
  expect_equal(names(o_summary), c("start", "end", "treatment", "auclast", "cmax"))
  expect_equal(
    o_summary$auclast,
    sprintf("%s [%s]", signifString(auc, 3), signifString(se, 3))
  )
  # Dense-style parameters in the same summary keep their own summary
  expect_equal(
    o_summary$cmax,
    signifString(d_res$PPORRES[d_res$PPTESTCD == "cmax"], 3)
  )
  expect_equal(
    attr(o_summary, "caption"),
    "auclast: estimate and standard error; cmax: geometric mean and geometric coefficient of variation"
  )
})

test_that("a summary row with more than one sparse estimate is an error (#170)", {
  # Dropping the group that separates the estimates
  res <- sparse_summary_results()
  expect_error(
    summary(res, drop_group = c("id", "treatment")),
    regexp = "Cannot summarize 2 standard errors in one summary row",
    class = "pknca_error_summary_multiple_spread"
  )
  # Intervals split by imputation method keep the method in the results, so
  # each method is summarized on its own row
  res_dup <-
    sparse_summary_results(
      intervals = data.frame(start = 0, end = 24, auclast = TRUE, impute = c(NA, "start_conc0"))
    )
  o_summary_dup <- as.data.frame(summary(res_dup))
  expect_equal(o_summary_dup$impute, rep(c(NA, "start_conc0"), 2))
  expect_equal(o_summary_dup$treatment, rep(c("A", "B"), each = 2))
  expect_equal(o_summary_dup$auclast, rep(c("51.3 [1.57]", "41.0 [1.25]"), each = 2))
  # A kept interval column tells them apart, so each row has one estimate
  res_kept <-
    sparse_summary_results(
      intervals = data.frame(start = 0, end = 24, auclast = TRUE, label = c("a", "b")),
      options = list(keep_interval_cols = "label")
    )
  expect_equal(nrow(summary(res_kept)), 4)
})

test_that("a requested standard error gets no summary column of its own (#170)", {
  res <-
    sparse_summary_results(
      intervals = data.frame(start = 0, end = 24, auclast = TRUE, auclast_se = TRUE)
    )
  o_summary <- summary(res)
  expect_equal(names(o_summary), c("start", "end", "treatment", "auclast"))
})

test_that("an excluded sparse standard error is not calculated in the summary (#170)", {
  res <- sparse_summary_results()
  res_excl <- exclude(res, reason = "SE excluded", mask = res$result$PPTESTCD == "auclast_se")
  d_res <- as.data.frame(res)
  auc <- d_res$PPORRES[d_res$PPTESTCD == "auclast"]
  o_summary <- summary(res_excl)
  expect_equal(o_summary$auclast, paste(signifString(auc, 3), "[NC]"))
  expect_match(attr(o_summary, "caption"), "NC: not calculated", fixed = TRUE)
})

test_that("the caption describes each summary a parameter used (#170)", {
  expect_equal(
    get_summary_PKNCAresults_caption(
      param_names = c("auclast", "cmax"),
      pretty_names = FALSE,
      footnote_N = FALSE,
      footnote_n = FALSE,
      footnote_not_calculated = FALSE,
      not_calculated = "NC",
      caption_prefix = NULL,
      descriptions_used =
        list(
          auclast =
            c(
              "geometric mean and geometric coefficient of variation",
              "estimate and standard error"
            )
        )
    ),
    "auclast, cmax: geometric mean and geometric coefficient of variation; auclast: estimate and standard error"
  )
})

test_that("PKNCA.set.summary checks spread_for (#170)", {
  expect_error(
    PKNCA.set.summary(
      name = "auclast_se", description = "x", point = business.mean,
      spread = business.mean, spread_for = "not_a_parameter"
    ),
    class = "pknca_error_undefined_parameter"
  )
  expect_error(
    PKNCA.set.summary(
      name = "auclast_se", description = "x", point = business.mean,
      spread_for = "auclast"
    ),
    class = "pknca_error_spread_for_needs_spread"
  )
  expect_error(
    PKNCA.set.summary(
      name = "auclast_se", description = "x", point = business.mean,
      spread = business.mean, spread_for = c("auclast", "aumclast")
    ),
    regexp = "Must have length 1"
  )
  # The failed calls left the registered instructions in place
  expect_equal(PKNCA.set.summary()$auclast_se$spread_for, "auclast")
  expect_equal(PKNCA.set.summary()$auclast_se$description, "estimate and standard error")
})

test_that("the deprecated sparse_auclast is summarized with sparse_auc_se (#170)", {
  res <- sparse_summary_results(intervals = data.frame(start = 0, end = 24, sparse_auclast = TRUE))
  d_res <- as.data.frame(res)
  auc <- d_res$PPORRES[d_res$PPTESTCD == "sparse_auclast"]
  se <- d_res$PPORRES[d_res$PPTESTCD == "sparse_auc_se"]
  o_summary <- summary(res)
  expect_equal(names(o_summary), c("start", "end", "treatment", "sparse_auclast"))
  expect_equal(
    o_summary$sparse_auclast,
    sprintf("%s [%s]", signifString(auc, 3), signifString(se, 3))
  )
  expect_equal(attr(o_summary, "caption"), "sparse_auclast: estimate and standard error")
})

test_that("summary() joins ordered factor groups whose levels differ between the data and the intervals", {
  ord <- function(x, levels) factor(x, levels = levels, ordered = TRUE)
  d_conc <-
    data.frame(
      subject = ord(rep(c("a", "b"), each = 4), c("b", "a")),
      time = rep(c(0, 1, 2, 4), 2),
      conc = c(0, 4, 2, 1, 0, 3, 2, 1)
    )
  d_dose <- data.frame(subject = ord(c("a", "b"), c("c", "b", "a")), time = 0, dose = 10)
  d_interval <-
    data.frame(
      subject = ord(c("a", "b"), c("a", "b", "d")),
      start = 0, end = 4, cmax = TRUE, auclast = TRUE
    )
  o_nca <-
    pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(d_dose, dose~time|subject),
      intervals = d_interval
    ))
  d_summary <- summary(o_nca, drop_group = character())
  expect_equal(as.character(d_summary$subject), c("a", "b"))
  expect_equal(d_summary$N, c("1", "1"))
  expect_equal(d_summary$cmax, c("4.00", "3.00"))
  expect_equal(d_summary$auclast, c("7.77", "6.85"))
  # Summarized across subjects
  d_summary_all <- summary(o_nca)
  expect_equal(d_summary_all$N, "2")
  expect_equal(d_summary_all$cmax, "3.46 [20.6]")
})

test_that("summary() refuses a not_calculated or not_requested that is not one string, and a point summary that is not one value", {
  d_conc <- data.frame(id = rep(1:2, each = 4), time = rep(c(0, 1, 2, 4), 2), conc = c(0, 5, 3, 1, 0, 6, 4, 2))
  o_data <- PKNCAdata(PKNCAconc(d_conc, conc ~ time | id), intervals = data.frame(start = 0, end = 4, cmax = TRUE))
  o_nca <- pk.nca(o_data)
  expect_error(summary(o_nca, not_calculated = c("NC", "x")), class = "pknca_error_summary_string_invalid")
  expect_error(summary(o_nca, not_requested = character(0)), class = "pknca_error_summary_string_invalid")
  # NA is a string here:  the cell is NA
  expect_s3_class(summary(o_nca, not_calculated = NA_character_), "summary_PKNCAresults")
  original <- PKNCA.set.summary()$cmax
  withr::defer(
    PKNCA.set.summary(name = "cmax", description = original$description, point = original$point, spread = original$spread, rounding = original$rounding)
  )
  PKNCA.set.summary(name = "cmax", description = "two values", point = range, spread = stats::sd)
  expect_error(summary(o_nca), class = "pknca_error_summary_point_invalid")
})

test_that("summary() names the input it refuses and keeps what gave a value", {
  d_conc <- data.frame(id = rep(1:2, each = 4), time = rep(c(0, 1, 2, 4), 2), conc = c(0, 5, 3, 1, 0, 6, 4, 2))
  o_nca <- pk.nca(PKNCAdata(PKNCAconc(d_conc, conc ~ time | id), intervals = data.frame(start = 0, end = 4, cmax = TRUE)))
  expect_error(
    summary(o_nca, not_calculated = c("NC", "x")),
    class = "pknca_error_summary_string_invalid",
    regexp = "Assertion on 'not_calculated' failed: Must have length 1.",
    fixed = TRUE
  )
  expect_error(
    summary(o_nca, not_requested = character(0)),
    class = "pknca_error_summary_string_invalid",
    regexp = "Assertion on 'not_requested' failed: Must have length 1, but has length 0.",
    fixed = TRUE
  )
  for (bad in list(logical(0), c(TRUE, FALSE))) {
    expect_error(
      summary(o_nca, summarize_n = bad),
      class = "pknca_error_summary_n_invalid",
      regexp = "Assertion on 'summarize_n' failed: Must be TRUE, FALSE, or NA (one value).",
      fixed = TRUE
    )
  }
  # What gave a value still gives it:  a number for either string, and NA
  expected <- summary(o_nca)
  expect_equal(summary(o_nca, not_calculated = 0), expected)
  expect_equal(summary(o_nca, not_requested = 1), expected)
  expect_equal(summary(o_nca, not_calculated = NA), expected)
})

test_that("summary.PKNCAresults includes normalized parameters", {
  d_conc <- data.frame(
    ID = rep(1:3, each = 5),
    wt = rep(c(50, 80, 100), each = 5),
    bsa = rep(c(2, 2, 2.5), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 3),
    conc = c(
      0, 10, 8, 4, 1,
      0, 40, 32, 16, 4,
      0, 100, 80, 40, 10
    )
  )
  d_dose <- data.frame(ID = 1:3, time = 0, dose = c(10, 20, 30))
  o_conc <- PKNCAconc(d_conc, conc ~ time | ID)
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID)
  iv <- data.frame(
    start = c(0, 0),
    end = c(4, Inf),
    auclast = c(TRUE, FALSE),
    cmax = c(FALSE, TRUE)
  )
  res <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = iv))
  res_norm <- normalize_by_col(res, "wt", NULL, "cmax", ".wt")

  # Exact geometric mean and geometric CV of c(10/50, 40/80, 100/100) = c(0.2, 0.5, 1.0)
  norm_vals <- c(0.2, 0.5, 1.0)
  expected_gm <- signifString(exp(mean(log(norm_vals))), 3)
  expected_gcv <- signifString(
    100 * sqrt(exp(stats::var(log(norm_vals))) - 1),
    3
  )
  expected_cell <- sprintf("%s [%s]", expected_gm, expected_gcv)

  s <- summary(res_norm)
  expect_equal(names(s), c("start", "end", "N", "auclast", "cmax", "cmax.wt"))
  expect_equal(s$cmax.wt, c(".", expected_cell))
  expect_equal(
    attr(s, "caption"),
    paste(
      "auclast, cmax, cmax.wt: geometric mean and geometric coefficient of variation;",
      "N: number of subjects"
    )
  )

  # drop_param can drop either the normalized or base parameter independently
  s_drop_norm <- summary(res_norm, drop_param = "cmax.wt")
  expect_false("cmax.wt" %in% names(s_drop_norm))
  s_drop_base <- summary(res_norm, drop_param = "cmax")
  expect_false("cmax" %in% names(s_drop_base))
  expect_equal(s_drop_base$cmax.wt, c(".", expected_cell))

  # Chained normalization summarizes both derived parameters
  res_norm2 <- normalize_by_col(res_norm, "bsa", NULL, "cmax.wt", ".bsa")
  s2 <- summary(res_norm2)
  bsa_vals <- c(0.2 / 2, 0.5 / 2, 1.0 / 2.5)
  expected_bsa <- sprintf(
    "%s [%s]",
    signifString(exp(mean(log(bsa_vals))), 3),
    signifString(100 * sqrt(exp(stats::var(log(bsa_vals))) - 1), 3)
  )
  expect_true("cmax.wt.bsa" %in% names(s2))
  expect_equal(s2$cmax.wt.bsa, c(".", expected_bsa))

  # Results with units (pretty_names = TRUE by default and pretty_names = FALSE)
  o_conc_u <- PKNCAconc(d_conc, conc ~ time | ID, concu = "ng/mL")
  res_u <- pk.nca(
    PKNCAdata(
      o_conc_u,
      o_dose,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  res_u_norm <- normalize_by_col(res_u, "wt", "kg", "cmax", ".wt")
  s_u <- summary(res_u_norm)
  expect_equal(
    names(s_u),
    c("Interval start", "Interval end", "N", "Cmax (ng/mL)", "cmax.wt ((ng/mL)/kg)")
  )
  expect_equal(s_u[["cmax.wt ((ng/mL)/kg)"]], expected_cell)
  expect_equal(
    attr(s_u, "caption"),
    paste(
      "Cmax, cmax.wt: geometric mean and geometric coefficient of variation;",
      "N: number of subjects"
    )
  )
  s_u_plain <- summary(res_u_norm, pretty_names = FALSE)
  expect_equal(
    names(s_u_plain),
    c("start", "end", "N", "cmax (ng/mL)", "cmax.wt ((ng/mL)/kg)")
  )
  expect_equal(
    attr(s_u_plain, "caption"),
    paste(
      "cmax, cmax.wt: geometric mean and geometric coefficient of variation;",
      "N: number of subjects"
    )
  )

  # Single-subject ungrouped summary
  d1 <- d_conc[d_conc$ID == 1, ]
  d1$ID <- NULL
  res1 <- pk.nca(
    PKNCAdata(
      PKNCAconc(d1, conc ~ time),
      PKNCAdose(data.frame(time = 0, dose = 10), dose ~ time),
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  res1_norm <- normalize_by_col(res1, "wt", NULL, "cmax", ".wt")
  s1 <- summary(res1_norm)
  expect_equal(names(s1), c("start", "end", "cmax", "cmax.wt"))
  expect_equal(s1$cmax.wt, "0.200")
})

test_that("summary.PKNCAresults() respects max.missing from PKNCAdata options and global options", {
  old_max_missing <- PKNCA.options("max.missing")
  withr::defer(PKNCA.options(max.missing = old_max_missing))
  PKNCA.options(max.missing = 0.5)

  d_conc <- data.frame(
    Subject = 1:10,
    time = 0,
    conc = c(NA, NA, NA, 4:10)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  iv <- data.frame(start = 0, end = 1, cmax = TRUE)

  # Default max.missing (0.5): 30% missing is summarized
  res_default <- suppressWarnings(
    pk.nca(PKNCAdata(o_conc, intervals = iv))
  )
  expect_equal(
    summary(res_default),
    as_summary_PKNCAresults(
      data.frame(
        start = 0,
        end = 1,
        N = "10",
        cmax = "6.70 [33.7], n=7"
      ),
      caption = paste(
        "cmax: geometric mean and geometric coefficient of variation;",
        "N: number of subjects;",
        "n: number of measurements included in summary"
      )
    )
  )

  # Per-analysis options = list(max.missing = 0.2): 30% missing is not calculated
  res_opt <- suppressWarnings(
    pk.nca(
      PKNCAdata(o_conc, intervals = iv, options = list(max.missing = 0.2))
    )
  )
  expected_nc <- as_summary_PKNCAresults(
    data.frame(
      start = 0,
      end = 1,
      N = "10",
      cmax = "NC"
    ),
    caption = paste(
      "cmax: geometric mean and geometric coefficient of variation;",
      "N: number of subjects;",
      "NC: not calculated"
    )
  )
  expect_equal(summary(res_opt), expected_nc)
  expect_equal(summary(res_opt, not_calculated = "NA")$cmax, "NA")

  # Global PKNCA.options(max.missing = 0.2): same result
  PKNCA.options(max.missing = 0.2)
  res_global <- suppressWarnings(
    pk.nca(PKNCAdata(o_conc, intervals = iv))
  )
  expect_equal(summary(res_global), expected_nc)

  # Custom summary function with explicit max.missing wins over analysis options;
  # plain functions without an options formal still run
  PKNCA.options(max.missing = 0.5)
  orig_cmax <- PKNCA.set.summary()$cmax
  withr::defer(
    PKNCA.set.summary(
      name = "cmax",
      description = orig_cmax$description,
      point = orig_cmax$point,
      spread = orig_cmax$spread,
      rounding = orig_cmax$rounding
    )
  )
  PKNCA.set.summary(
    name = "cmax",
    description = "arithmetic mean",
    point = pk.business(mean, max.missing = 0.4),
    rounding = list(signif = 3)
  )
  expect_equal(summary(res_opt)$cmax, "7.00, n=7")
})

# Wrapper around business.mean() without an `options` formal, verifying that
# summary.PKNCAresults() does not forward `options` when not declared.
user_wrap_business_mean <- function(x, ...) {
  business.mean(x, ...)
}

test_that("summary.PKNCAresults() merges PKNCAdata options over current global options", {
  old_max_missing <- PKNCA.options("max.missing")
  withr::defer(PKNCA.options(max.missing = old_max_missing))
  PKNCA.options(max.missing = 0.5)

  d_conc <- data.frame(
    Subject = 1:10,
    time = 0,
    conc = c(NA, NA, NA, 4:10)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  iv <- data.frame(start = 0, end = 1, cmax = TRUE)

  expected_n7 <- as_summary_PKNCAresults(
    data.frame(
      start = 0,
      end = 1,
      N = "10",
      cmax = "6.70 [33.7], n=7"
    ),
    caption = paste(
      "cmax: geometric mean and geometric coefficient of variation;",
      "N: number of subjects;",
      "n: number of measurements included in summary"
    )
  )
  expected_nc <- as_summary_PKNCAresults(
    data.frame(
      start = 0,
      end = 1,
      N = "10",
      cmax = "NC"
    ),
    caption = paste(
      "cmax: geometric mean and geometric coefficient of variation;",
      "N: number of subjects;",
      "NC: not calculated"
    )
  )

  # (a) global max.missing = 0.2 at pk.nca(), reset to default before summary()
  PKNCA.options(max.missing = 0.2)
  res_a <- suppressWarnings(pk.nca(PKNCAdata(o_conc, intervals = iv)))
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(res_a), expected_n7)

  # (b) default at pk.nca(), global max.missing = 0.2 set before summary()
  res_b <- suppressWarnings(pk.nca(PKNCAdata(o_conc, intervals = iv)))
  PKNCA.options(max.missing = 0.2)
  expect_equal(summary(res_b), expected_nc)

  # (c) PKNCAdata(options = list(max.missing = 0.2)) wins over global default
  # and over global 0.8 at summary time
  PKNCA.options(max.missing = 0.5)
  res_c <- suppressWarnings(
    pk.nca(
      PKNCAdata(o_conc, intervals = iv, options = list(max.missing = 0.2))
    )
  )
  expect_equal(summary(res_c), expected_nc)
  expect_warning(
    PKNCA.options(max.missing = 0.8),
    class = "pknca_warning_max_missing_large"
  )
  expect_equal(summary(res_c), expected_nc)

  # Setting a different analysis option does not freeze max.missing at pk.nca()
  PKNCA.options(max.missing = 0.5)
  res_other_opt <- suppressWarnings(
    pk.nca(
      PKNCAdata(o_conc, intervals = iv, options = list(min.hl.points = 4))
    )
  )
  PKNCA.options(max.missing = 0.2)
  expect_equal(summary(res_other_opt), expected_nc)
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(res_other_opt), expected_n7)

  # update() full recalculation keeps empty user_options rather than recording
  # the global snapshot as user options
  PKNCA.options(max.missing = 0.2)
  res_upd <- suppressWarnings(
    update(res_b, PKNCAdata(o_conc, intervals = iv))
  )
  PKNCA.options(max.missing = 0.5)
  expect_null(res_upd$user_options)
  expect_equal(summary(res_upd), expected_n7)

  # Results object without user_options (as saved by an older version, even
  # when data$options recorded max.missing = 0.2) summarizes with current globals
  res_legacy <- res_c
  res_legacy$user_options <- NULL
  expect_false("user_options" %in% names(res_legacy))
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(res_legacy), expected_n7)
  PKNCA.options(max.missing = 0.2)
  expect_equal(summary(res_legacy), expected_nc)

  # User summary function wrapping business.mean() without an options formal
  # runs without error and reads global max.missing
  orig_cmax <- PKNCA.set.summary()$cmax
  withr::defer(
    PKNCA.set.summary(
      name = "cmax",
      description = orig_cmax$description,
      point = orig_cmax$point,
      spread = orig_cmax$spread,
      rounding = orig_cmax$rounding
    )
  )
  PKNCA.set.summary(
    name = "cmax",
    description = "arithmetic mean",
    point = user_wrap_business_mean,
    rounding = list(signif = 3)
  )
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(res_c)$cmax, "7.00, n=7")
  PKNCA.options(max.missing = 0.2)
  expect_equal(summary(res_b)$cmax, "NC")
})

test_that("pk.nca(as_PKNCAdata(res)) keeps summary() responsive to global max.missing", {
  old_max_missing <- PKNCA.options("max.missing")
  withr::defer(PKNCA.options(max.missing = old_max_missing))

  d_conc <- data.frame(
    Subject = 1:10,
    time = 0,
    conc = c(NA_real_, NA_real_, NA_real_, as.numeric(4:10))
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  iv <- data.frame(start = 0, end = 1, cmax = TRUE)
  expected_n7 <- as_summary_PKNCAresults(
    data.frame(start = 0, end = 1, N = "10", cmax = "6.70 [33.7], n=7"),
    caption = paste(
      "cmax: geometric mean and geometric coefficient of variation;",
      "N: number of subjects;",
      "n: number of measurements included in summary"
    )
  )
  expected_nc <- as_summary_PKNCAresults(
    data.frame(start = 0, end = 1, N = "10", cmax = "NC"),
    caption = paste(
      "cmax: geometric mean and geometric coefficient of variation;",
      "N: number of subjects;",
      "NC: not calculated"
    )
  )

  # Round trip with no user options: global max.missing still controls summary()
  PKNCA.options(max.missing = 0.5)
  res <- suppressWarnings(pk.nca(PKNCAdata(o_conc, intervals = iv)))
  res_rt <- suppressWarnings(pk.nca(as_PKNCAdata(res)))
  expect_null(res_rt$user_options)
  expect_equal(summary(res_rt), expected_n7)
  PKNCA.options(max.missing = 0.2)
  expect_equal(summary(res_rt), expected_nc)

  # Round trip with explicit user options: user option still wins over global
  PKNCA.options(max.missing = 0.5)
  res_opt <- suppressWarnings(
    pk.nca(PKNCAdata(o_conc, intervals = iv, options = list(max.missing = 0.2)))
  )
  res_opt_rt <- suppressWarnings(pk.nca(as_PKNCAdata(res_opt)))
  expect_identical(res_opt_rt$user_options, list(max.missing = 0.2))
  expect_equal(summary(res_opt_rt), expected_nc)
})

test_that("summary() and CDISC PPGRPID read keep_interval_cols from calculation snapshot", {
  d_conc <- data.frame(
    Subject = c(1, 1, 1, 2, 2, 2),
    time = c(0, 1, 2, 0, 1, 2),
    conc = c(0, 10, 5, 0, 20, 10)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  iv <- data.frame(
    start = c(0, 0),
    end = c(2, 2),
    cmax = c(TRUE, TRUE),
    label = c("a", "b")
  )
  res <- pk.nca(
    PKNCAdata(
      o_conc,
      intervals = iv,
      options = list(keep_interval_cols = "label")
    )
  )
  # Strip user_options (as in a saved object from an earlier version) so only
  # data$options carries keep_interval_cols.
  res$user_options <- NULL
  expect_identical(as_PKNCAdata(res)$options, list())
  s <- summary(res)
  expect_equal(s$label, c("a", "b"))
  expect_equal(s$cmax, c("14.1 [52.1]", "14.1 [52.1]"))
  cdisc <- as.data.frame(res, out_format = "cdisc")
  expect_equal(
    cdisc$PPGRPID[cdisc$Subject == 1],
    c("I01", "I02")
  )
})

test_that("summary() preserves global keep_interval_cols", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(keep_interval_cols = "visit")

  d_conc <- data.frame(
    Subject = c(1, 1, 1, 2, 2, 2),
    time = c(0, 1, 2, 0, 1, 2),
    conc = c(0, 10, 5, 0, 20, 10)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  iv <- data.frame(
    start = c(0, 0),
    end = c(2, 2),
    cmax = c(TRUE, TRUE),
    visit = c("Day1", "Day2")
  )
  res <- pk.nca(PKNCAdata(o_conc, intervals = iv))
  expect_no_warning(s <- summary(res))
  expect_identical(s$visit, c("Day1", "Day2"))
  expect_identical(s$N, c("2", "2"))
  expect_identical(s$cmax, c("14.1 [52.1]", "14.1 [52.1]"))

  # Unmerged data$options falls back to global PKNCA.options()
  res_unmerged <- res
  res_unmerged$data$options <- list()
  expect_no_warning(s_unmerged <- summary(res_unmerged))
  expect_identical(s_unmerged$visit, c("Day1", "Day2"))
  expect_identical(s_unmerged$N, c("2", "2"))
  expect_identical(s_unmerged$cmax, c("14.1 [52.1]", "14.1 [52.1]"))
})

test_that("summary() keeps colliding group labels, factors, NA, and separator characters distinct", {
  # Groups whose space-pasted labels collide: ("A", "B C") vs ("A B", "C")
  d_space <- data.frame(
    study = c(rep("A", 6), rep("A B", 9)),
    arm = c(rep("B C", 6), rep("C", 9)),
    ID = c(rep(1:2, each = 3), rep(1:3, each = 3)),
    time = rep(c(0, 1, 2), 5),
    conc = c(0, 2, 1, 0, 4, 2, 0, 6, 3, 0, 8, 4, 0, 10, 5),
    stringsAsFactors = FALSE
  )
  res_space <- pk.nca(PKNCAdata(
    PKNCAconc(d_space, conc ~ time | study + arm + ID),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  s_space <- summary(res_space)
  expect_identical(names(s_space), c("start", "end", "study", "arm", "N", "cmax"))
  expect_identical(s_space$study, c("A", "A B"))
  expect_identical(s_space$arm, c("B C", "C"))
  expect_identical(s_space$N, c("2", "3"))
  expect_identical(s_space$cmax, c("2.83 [52.1]", "7.83 [26.0]"))

  # Row order of result_group is preserved (non-alphabetical order stays as-is)
  res_reordered <- res_space
  res_reordered$result <- res_space$result[rev(seq_len(nrow(res_space$result))), ]
  s_reordered <- summary(res_reordered)
  expect_identical(s_reordered$study, c("A B", "A"))
  expect_identical(s_reordered$arm, c("C", "B C"))
  expect_identical(s_reordered$N, c("3", "2"))
  expect_identical(s_reordered$cmax, c("7.83 [26.0]", "2.83 [52.1]"))

  # Factor group columns (unordered with unused level, and ordered)
  d_fac <- d_space
  d_fac$study <- factor(d_fac$study, levels = c("A B", "A", "Unused"))
  d_fac$arm <- ordered(d_fac$arm, levels = c("C", "B C"))
  res_fac <- pk.nca(PKNCAdata(
    PKNCAconc(d_fac, conc ~ time | study + arm + ID),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  s_fac <- summary(res_fac)
  expect_identical(levels(s_fac$study), c("A B", "A", "Unused"))
  expect_true(is.ordered(s_fac$arm))
  expect_identical(as.character(s_fac$study), c("A B", "A"))
  expect_identical(as.character(s_fac$arm), c("C", "B C"))
  expect_identical(s_fac$N, c("3", "2"))
  expect_identical(s_fac$cmax, c("7.83 [26.0]", "2.83 [52.1]"))

  # NA vs literal "NA" and literal key sentinel in a group column
  d_na <- data.frame(
    study = c(rep(NA_character_, 6), rep("NA", 3), rep("\001NA\001", 3)),
    arm = rep("X", 12),
    ID = c(rep(1:2, each = 3), rep(1, 3), rep(1, 3)),
    time = rep(c(0, 1, 2), 4),
    conc = c(0, 2, 1, 0, 4, 2, 0, 6, 3, 0, 9, 4),
    stringsAsFactors = FALSE
  )
  res_na <- pk.nca(PKNCAdata(
    PKNCAconc(d_na, conc ~ time | study + arm + ID),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  s_na <- summary(res_na)
  expect_identical(nrow(s_na), 3L)
  expect_identical(s_na$N[s_na$study %in% "NA"], "1")
  expect_identical(s_na$N[is.na(s_na$study)], "2")
  expect_identical(s_na$N[s_na$study %in% "\001NA\001"], "1")
  expect_identical(s_na$cmax[s_na$study %in% "NA"], "6.00")
  expect_identical(s_na$cmax[is.na(s_na$study)], "2.83 [52.1]")
  expect_identical(s_na$cmax[s_na$study %in% "\001NA\001"], "9.00")

  # Values containing the internal key separator "\r"
  d_cr <- data.frame(
    study = c(rep("A\rB", 6), rep("A", 9)),
    arm = c(rep("C", 6), rep("B\rC", 9)),
    ID = c(rep(1:2, each = 3), rep(1:3, each = 3)),
    time = rep(c(0, 1, 2), 5),
    conc = c(0, 2, 1, 0, 4, 2, 0, 6, 3, 0, 8, 4, 0, 10, 5),
    stringsAsFactors = FALSE
  )
  res_cr <- pk.nca(PKNCAdata(
    PKNCAconc(d_cr, conc ~ time | study + arm + ID),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  s_cr <- summary(res_cr)
  expect_identical(nrow(s_cr), 2L)
  expect_identical(s_cr$N[s_cr$study == "A"], "3")
  expect_identical(s_cr$N[s_cr$study == "A\rB"], "2")
  expect_identical(s_cr$cmax[s_cr$study == "A"], "7.83 [26.0]")
  expect_identical(s_cr$cmax[s_cr$study == "A\rB"], "2.83 [52.1]")
})

test_that("get_summary_PKNCAresults_count_N() handles degenerate inputs", {
  d <- data.frame(
    start = c(0, 0, 0),
    end = c(2, 2, 2),
    trt = c("B", "A", "A"),
    ID = c(1L, 1L, 2L),
    stringsAsFactors = FALSE
  )
  # Preserves result_group order ("B" before "A")
  rg <- data.frame(
    start = c(0, 0),
    end = c(2, 2),
    trt = c("B", "A"),
    stringsAsFactors = FALSE
  )
  out <- get_summary_PKNCAresults_count_N(
    data = d, result_group = rg, subject_col = "ID",
    summarize_n = TRUE, not_calculated = "NC"
  )
  expect_identical(out$trt, c("B", "A"))
  expect_identical(out$N, c("1", "2"))

  # Single row
  out_one <- get_summary_PKNCAresults_count_N(
    data = d[1L, , drop = FALSE], result_group = rg[1L, , drop = FALSE],
    subject_col = "ID", summarize_n = TRUE, not_calculated = "NC"
  )
  expect_identical(out_one$N, "1")

  # Zero group columns with non-empty and empty data
  rg_nocol <- data.frame(row.names = 1L)
  out_nocol <- get_summary_PKNCAresults_count_N(
    data = d, result_group = rg_nocol, subject_col = "ID",
    summarize_n = TRUE, not_calculated = "NC"
  )
  expect_identical(out_nocol$N, "2")

  out_empty_nocol <- get_summary_PKNCAresults_count_N(
    data = d[0L, , drop = FALSE], result_group = data.frame(),
    subject_col = "ID", summarize_n = TRUE, not_calculated = "NC"
  )
  expect_identical(nrow(out_empty_nocol), 0L)
  expect_identical(out_empty_nocol$N, character(0))

  # Empty data with group columns
  out_empty <- get_summary_PKNCAresults_count_N(
    data = d[0L, , drop = FALSE], result_group = rg[0L, , drop = FALSE],
    subject_col = "ID", summarize_n = TRUE, not_calculated = "NC"
  )
  expect_identical(nrow(out_empty), 0L)
  expect_identical(out_empty$N, character(0))
})

test_that("summary() handles zero-row PKNCAresults for dense and sparse data with and without units", {
  d_conc <- data.frame(trt = "A", ID = c(1, 1), time = c(10, 12), conc = c(5, 2))
  d_int <- data.frame(start = 0, end = 5, cmax = TRUE, auclast = TRUE)

  r_dense_no_u <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | trt + ID),
    intervals = d_int
  )))
  u_conv <- pknca_units_table(
    concu = "ng/mL",
    timeu = "hr",
    conversions = data.frame(
      PPORRESU = "ng/mL",
      PPSTRESU = "ug/L",
      conversion_factor = 1
    )
  )
  r_dense_u <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | trt + ID),
    intervals = d_int,
    units = u_conv
  )))

  s_dense_no_u <- summary(r_dense_no_u)
  s_dense_u <- summary(r_dense_u)
  expect_s3_class(s_dense_no_u, "summary_PKNCAresults")
  expect_s3_class(s_dense_u, "summary_PKNCAresults")
  expect_identical(nrow(s_dense_no_u), 0L)
  expect_identical(nrow(s_dense_u), 0L)
  expect_identical(
    names(s_dense_no_u),
    c("start", "end", "trt", "N", "auclast", "cmax")
  )
  expect_identical(
    names(s_dense_u),
    c(
      "Interval start", "Interval end", "trt", "N",
      "AUClast (hr*ng/mL)", "Cmax (ug/L)"
    )
  )
  s_dense_u_raw <- summary(r_dense_u, pretty_names = FALSE)
  expect_identical(nrow(s_dense_u_raw), 0L)
  expect_identical(
    names(s_dense_u_raw),
    c("start", "end", "trt", "N", "auclast (hr*ng/mL)", "cmax (ug/L)")
  )

  # Sparse zero-row results (no subject column N) with and without units
  d_sp <- data.frame(
    trt = "A",
    ID = c(1, 2, 3, 4),
    time = c(10, 10, 12, 12),
    conc = c(5, 6, 2, 3)
  )
  r_sp_no_u <- suppressWarnings(suppressMessages(pk_nca_run(PKNCAdata(
    PKNCAconc(d_sp, conc ~ time | trt + ID, sparse = TRUE),
    intervals = d_int
  ))))
  r_sp_u <- suppressWarnings(suppressMessages(pk_nca_run(PKNCAdata(
    PKNCAconc(d_sp, conc ~ time | trt + ID, sparse = TRUE, concu = "ng/mL", timeu = "hr"),
    intervals = d_int
  ))))

  s_sp_no_u <- summary(r_sp_no_u)
  s_sp_u <- summary(r_sp_u)
  expect_identical(nrow(s_sp_no_u), 0L)
  expect_identical(nrow(s_sp_u), 0L)
  expect_identical(names(s_sp_no_u), c("start", "end", "trt", "auclast", "cmax"))
  expect_identical(
    names(s_sp_u),
    c(
      "Interval start", "Interval end", "trt",
      "AUClast (hr*ng/mL)", "Cmax (ng/mL)"
    )
  )
  s_sp_u_raw <- summary(r_sp_u, pretty_names = FALSE)
  expect_identical(nrow(s_sp_u_raw), 0L)
  expect_identical(
    names(s_sp_u_raw),
    c("start", "end", "trt", "auclast (hr*ng/mL)", "cmax (ng/mL)")
  )

  # Zero-row intervals give no leading semicolon in caption
  o_noint <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | trt + ID, concu = "ng/mL", timeu = "hr"),
    intervals = d_int
  )
  o_noint$intervals <- o_noint$intervals[0L, , drop = FALSE]
  expect_warning(
    r_noint <- pk_nca_run(o_noint),
    class = "pknca_warning_no_intervals"
  )
  s_noint <- summary(r_noint)
  expect_identical(nrow(s_noint), 0L)
  expect_identical(names(s_noint), c("Interval start", "Interval end", "trt", "N"))
  expect_identical(attr(s_noint, "caption"), "N: number of subjects")

  # Dropping all group columns with summarize_n = FALSE keeps parameter columns
  s_nogrp <- suppressWarnings(summary(
    r_dense_no_u,
    drop_group = c("ID", "trt", "start", "end"),
    summarize_n = FALSE
  ))
  expect_identical(nrow(s_nogrp), 0L)
  expect_identical(names(s_nogrp), c("auclast", "cmax"))
})

test_that("empty summary() matches non-empty unit headers across single, mixed, and missing units", {
  # Single unit set: empty summary headers equal non-empty summary headers
  d_ne <- data.frame(
    trt = "A", ID = c(1, 1, 1), time = c(0, 1, 2), conc = c(0, 5, 2)
  )
  d_em <- data.frame(
    trt = "A", ID = c(1, 1), time = c(10, 12), conc = c(5, 2)
  )
  d_int <- data.frame(start = 0, end = 5, auclast = TRUE, cmax = TRUE)
  r_ne <- pk.nca(PKNCAdata(
    PKNCAconc(d_ne, conc ~ time | trt + ID, concu = "ng/mL", timeu = "h"),
    intervals = d_int
  ))
  r_em <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_em, conc ~ time | trt + ID, concu = "ng/mL", timeu = "h"),
    intervals = d_int
  )))
  expect_identical(names(summary(r_em)), names(summary(r_ne)))
  expect_identical(
    names(summary(r_em)),
    c("Interval start", "Interval end", "trt", "N", "AUClast (h*ng/mL)", "Cmax (ng/mL)")
  )
  expect_identical(
    names(summary(r_em, pretty_names = FALSE)),
    names(summary(r_ne, pretty_names = FALSE))
  )

  # Mixed conc units across groups with shared time unit: only single-unit
  # parameters carry a unit in the header
  d_mix_ne <- data.frame(
    analyte = c("A", "A", "A", "B", "B", "B"),
    ID = 1,
    time = c(0, 1, 2, 0, 1, 2),
    conc = c(0, 5, 2, 0, 8, 4),
    cu = c("ng/mL", "ng/mL", "ng/mL", "ug/mL", "ug/mL", "ug/mL")
  )
  d_mix_em <- d_mix_ne
  d_mix_em$time <- d_mix_em$time + 10
  d_int_mix <- data.frame(
    start = 0, end = 5, auclast = TRUE, cmax = TRUE, tmax = TRUE
  )
  r_mix_ne <- pk.nca(PKNCAdata(
    PKNCAconc(d_mix_ne, conc ~ time | ID / analyte, concu = "cu", timeu = "h"),
    intervals = d_int_mix
  ))
  r_mix_em <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_mix_em, conc ~ time | ID / analyte, concu = "cu", timeu = "h"),
    intervals = d_int_mix
  )))
  expect_identical(names(summary(r_mix_em)), names(summary(r_mix_ne)))
  expect_identical(
    names(summary(r_mix_em)),
    c("Interval start", "Interval end", "analyte", "N", "AUClast", "Cmax", "Tmax (h)")
  )

  # Parameter with NA unit in the units table keeps its name without units
  d_int_na_u <- data.frame(start = 0, end = 5, cmax = TRUE, cl.last = TRUE)
  r_na_u <- suppressWarnings(suppressMessages(pk_nca_run(PKNCAdata(
    PKNCAconc(d_em, conc ~ time | trt + ID, concu = "ng/mL", timeu = "h"),
    intervals = d_int_na_u
  ))))
  expect_identical(
    names(summary(r_na_u)),
    c(
      "Interval start", "Interval end", "trt", "N",
      "Cmax (ng/mL)", "CL (based on AUClast)"
    )
  )

  # Degenerate: zero-row result with PPORRESU column but NULL data$units
  r_null_units <- r_em
  r_null_units$data$units <- NULL
  expect_identical(
    names(summary(r_null_units)),
    c("Interval start", "Interval end", "trt", "N", "AUClast", "Cmax")
  )
})

test_that("get_summary_PKNCAresults_result_unit_list() handles empty and degenerate inputs", {
  empty_res <- data.frame(
    PPTESTCD = character(0),
    PPORRESU = character(0),
    stringsAsFactors = FALSE
  )
  # NULL units table returns an empty named list
  expect_identical(
    get_summary_PKNCAresults_result_unit_list(
      data = empty_res, unit_col = "PPORRESU", units = NULL
    ),
    stats::setNames(list(), character(0))
  )
  # Zero-row units table returns an empty named list
  expect_identical(
    get_summary_PKNCAresults_result_unit_list(
      data = empty_res,
      unit_col = "PPORRESU",
      units = data.frame(PPTESTCD = character(0), PPORRESU = character(0))
    ),
    stats::setNames(list(), character(0))
  )
  # With params = NULL, start, end, and NA PPTESTCD are omitted and factors
  # are coerced to character
  u_tbl <- data.frame(
    PPTESTCD = factor(c("start", "end", "cmax", "cmax", "tmax", NA)),
    PPORRESU = factor(c("h", "h", "ng/mL", "ug/mL", "h", "h"))
  )
  ul <- get_summary_PKNCAresults_result_unit_list(
    data = empty_res, unit_col = "PPORRESU", units = u_tbl
  )
  expect_identical(names(ul), c("cmax", "tmax"))
  expect_identical(ul$cmax, c("ng/mL", "ug/mL"))
  expect_identical(ul$tmax, "h")
})

test_that("summary() returns one row when every group column is dropped", {
  d_conc <- data.frame(
    ID = c(1L, 1L, 2L, 2L),
    time = c(0, 1, 0, 1),
    conc = c(1, 2, 3, 4)
  )
  res <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | ID),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  ))
  expect_warning(
    s_with_n <- summary(res, drop_group = c("start", "end", "ID")),
    class = "pknca_warning_drop_start_end"
  )
  expect_identical(nrow(s_with_n), 1L)
  expect_identical(names(s_with_n), c("N", "cmax"))
  expect_identical(s_with_n$N, "2")
  expect_identical(s_with_n$cmax, "2.83 [52.1]")

  expect_warning(
    s_no_n <- summary(res, drop_group = c("start", "end", "ID"), summarize_n = FALSE),
    class = "pknca_warning_drop_start_end"
  )
  expect_identical(nrow(s_no_n), 1L)
  expect_identical(names(s_no_n), "cmax")
  expect_identical(s_no_n$cmax, "2.83 [52.1]")
})

# User summary function accepting `options` that asserts it receives a plain
# list rather than the internal `pknca_options_merged` marker.
user_summary_plain_options <- function(x, options = list()) {
  testthat::expect_identical(class(options), "list")
  testthat::expect_false(inherits(options, "pknca_options_merged"))
  mean(x)
}

test_that("is_pknca_summary_fun() recognises PKNCA and pk.business() functions without comparing code", {
  # Built-in business.* functions and direct namespace functions
  for (fn in list(
    business.mean, business.sd, business.cv,
    business.geomean, business.geocv,
    business.min, business.max, business.median, business.range,
    geomean, summary_spread_one_se
  )) {
    expect_true(is_pknca_summary_fun(fn))
  }

  # Fresh pk.business() closures with default and explicit arguments
  expect_true(is_pknca_summary_fun(pk.business(mean)))
  expect_true(is_pknca_summary_fun(pk.business(mean, zero.missing = TRUE, max.missing = 0.2)))

  # A pk.business() closure whose body was rewritten keeps being recognised and
  # receives marked options without re-validating them
  f_rewritten <- pk.business(mean)
  body(f_rewritten) <- call("{", body(f_rewritten))
  expect_true(is_pknca_summary_fun(f_rewritten))

  merged_opts <- mark_pknca_options_merged(
    merge_pknca_options(options = list(max.missing = 0.6))
  )
  expect_no_warning(
    rewritten_val <- call_summary_fun(
      f_rewritten,
      c(1, 3, NA, NA, NA),
      options = merged_opts
    )
  )
  expect_equal(rewritten_val, structure(2, n = 2L))

  # User functions defined in an environment whose parent is the PKNCA namespace
  # are not recognised and receive a plain options list
  pkg_ns <- asNamespace("PKNCA")
  env_ns_empty <- new.env(parent = pkg_ns)
  f_ns_empty <- user_summary_plain_options
  environment(f_ns_empty) <- env_ns_empty
  expect_false(is_pknca_summary_fun(f_ns_empty))
  expect_equal(
    call_summary_fun(f_ns_empty, c(2, 4), options = merged_opts),
    3
  )

  env_ns_partial <- new.env(parent = pkg_ns)
  env_ns_partial$FUN <- mean
  f_ns_partial <- user_summary_plain_options
  environment(f_ns_partial) <- env_ns_partial
  expect_false(is_pknca_summary_fun(f_ns_partial))

  env_ns_extra <- new.env(parent = pkg_ns)
  env_ns_extra$FUN <- mean
  env_ns_extra$zero.missing <- FALSE
  env_ns_extra$max.missing <- NULL
  env_ns_extra$extra <- 1
  f_ns_extra <- user_summary_plain_options
  environment(f_ns_extra) <- env_ns_extra
  expect_false(is_pknca_summary_fun(f_ns_extra))

  env_ns_dot <- new.env(parent = pkg_ns)
  env_ns_dot$FUN <- mean
  env_ns_dot$zero.missing <- FALSE
  env_ns_dot$max.missing <- NULL
  env_ns_dot$.hidden <- 1
  f_ns_dot <- user_summary_plain_options
  environment(f_ns_dot) <- env_ns_dot
  expect_false(is_pknca_summary_fun(f_ns_dot))

  # User functions in test env or globalenv, primitives, emptyenv, non-functions
  expect_false(is_pknca_summary_fun(user_summary_plain_options))
  f_global <- user_summary_plain_options
  environment(f_global) <- globalenv()
  expect_false(is_pknca_summary_fun(f_global))

  f_empty <- user_summary_plain_options
  environment(f_empty) <- emptyenv()
  expect_false(is_pknca_summary_fun(f_empty))

  expect_false(is_pknca_summary_fun(sum))
  expect_false(is_pknca_summary_fun(NULL))
  expect_false(is_pknca_summary_fun(NA))
  expect_false(is_pknca_summary_fun(123))
})
