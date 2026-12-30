test_that("PKNCAresults object creation", {
  minimal_result <- PKNCAresults(data.frame(a=1), data=list())
  expect_equal(minimal_result$columns$exclude, "exclude")
  expect_null(minimal_result$user_options)
  result_with_exclude_col <- PKNCAresults(data.frame(exclude=1), data=list())
  expect_equal(result_with_exclude_col$columns$exclude, "exclude.exclude")

  res_empty_opts <- PKNCAresults(
    data.frame(a = 1),
    data = list(),
    user_options = list()
  )
  expect_equal(names(res_empty_opts), c("result", "data", "columns"))
  res_with_opts <- PKNCAresults(
    data.frame(a = 1),
    data = list(),
    user_options = list(max.missing = 0.2)
  )
  expect_identical(res_with_opts$user_options, list(max.missing = 0.2))
  expect_error(
    PKNCAresults(data.frame(a = 1), data = list(), user_options = list(0.2)),
    regexp = "Must have names"
  )
})

test_that("PKNCAresults generation", {
  # Note that generate.conc sets the random seed, so it doesn't have
  # to happen here.
  d_conc <- generate.conc(2, 1, 0:24)
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose)
  o_result <- pk.nca(o_data)

  expect_equal(
    names(o_result),
    c("result", "data", "columns"),
    info="Make sure that the result has the expected names (and only the expected names) in it."
  )
  expect_s3_class(attr(o_result, "provenance", exact = TRUE), "provenance")
  expect_named(
    attr(o_result, "provenance", exact = TRUE),
    c("sessionInfo", "datetime", "sysInfo")
  )

  # Test each of the pieces for o_result for accuracy
  expect_equal(
    o_result$data, {
      tmp <- o_data
      # The options should be the default options after the
      # calculations are done.
      tmp$options <- PKNCA.options()
      tmp
    }, info="The data is just a copy of the input data plus an instantiation of the PKNCA.options"
  )

  # Automatically generated intervals now come from pknca_interval_table()
  # rather than the single.dose.aucs option, so a single dose gives one
  # interval to infinity instead of a 0 to 24 window plus one to infinity, and
  # the interval carries the imputation and the parameters that context gives.
  # Every value the two versions share is unchanged:  these data have a
  # concentration at the time of the dose, so imputing one there changes
  # nothing.  Two expectations are written to more digits than before
  # (lambda.z.corrxy -0.9521 to -0.9525 and clast.obs 0.3148 to 0.3149); both
  # were already within the test's tolerance of the value the calculation
  # gives, and neither value moved.
  verify.result <-
    tibble::tibble(
      treatment="Trt 1",
      ID=as.integer(rep(c(1, 2), each=19)),
      start=0,
      end=Inf,
      PPTESTCD=rep(c("auclast", "cmax", "tmax", "tlast", "clast.obs",
                     "count.conc",
                     "lambda.z", "r.squared", "adj.r.squared", "lambda.z.corrxy",
                     "lambda.z.time.first", "lambda.z.time.last", "lambda.z.n.points",
                     "clast.pred", "half.life", "span.ratio", "aucinf.obs",
                     "aucpext.inf.obs", "cl.inf.obs"),
                   times=2),
      PPORRES=c(13.54, 0.9998, 4.000, 24.00, 0.3441,
                25.00,
                0.04297, 0.9072, 0.9021, -0.9525, 5.000, 24.00,
                20.00, 0.3356, 16.13, 1.178,
                21.55, 37.16, 0.04640,
                14.03, 0.9410, 2.000, 24.00, 0.3149,
                25.00,
                0.05689, 0.9000, 0.8944, -0.9487, 5.000, 24.00, 20.00, 0.3011,
                12.18, 1.560, 19.56, 28.29, 0.05111),
      PPANMETH=
        ifelse(
          PPTESTCD %in% c("auclast", "aucinf.obs"),
          "Imputation: start_predose_conc0. AUC: lin up/log down",
          "Imputation: start_predose_conc0"
        ),
      exclude=NA_character_
    )
  expect_equal(
    o_result$result,
    verify.result,
    tolerance=0.001,
    info="The specific order of the levels isn't important-- the fact that they are factors and that the set doesn't change is important."
  )

  # Test conversion to a data.frame
  expect_equal(
    as.data.frame(o_result),
    verify.result,
    tolerance=0.001,
    info="Conversion of PKNCAresults to a data.frame in long format (default long format)"
  )
  expect_equal(
    as.data.frame(o_result, out_format="long"),
    verify.result,
    tolerance=0.001,
    info="Conversion of PKNCAresults to a data.frame in long format (specifying long format)"
  )
  expect_equal(
    as.data.frame(o_result, out_format="wide"),
    tidyr::spread(verify.result[names(verify.result) != "PPANMETH"], key="PPTESTCD", value="PPORRES"),
    tolerance=0.001,
    info="Conversion of PKNCAresults to a data.frame in wide format (specifying wide format)"
  )

  d_conc <- generate.conc(2, 1, 0:24)
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals=data.frame(start=0, end=12, aucint.inf.obs=TRUE))
  o_result <- pk.nca(o_data)

  d_conc12 <- d_conc
  d_conc12$time <- d_conc$time + 12
  d_dose12 <- generate.dose(d_conc12)
  o_conc12 <- PKNCAconc(d_conc12, formula=conc~time|treatment+ID)
  o_dose12 <- PKNCAdose(d_dose12, formula=dose~time|treatment+ID)
  o_data12 <- PKNCAdata(o_conc12, o_dose12, intervals=data.frame(start=12, end=24, aucint.inf.obs=TRUE))
  o_result12 <- pk.nca(o_data12)
  comparison_orig <- as.data.frame(o_result)
  comparison_12 <- as.data.frame(o_result12)
  expect_equal(
    comparison_orig$PPORRES[comparison_orig$PPTESTCD %in% "aucint.inf.obs"],
    comparison_12$PPORRES[comparison_12$PPTESTCD %in% "aucint.inf.obs"],
    info="Time shift does not affect aucint calculations."
  )
})

test_that("PKNCAresults has exclude, when applicable", {
  d_conc <- generate.conc(2, 1, 0:24)
  d_conc$conc[d_conc$ID %in% 2] <- 0
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose)
  # Not capturing the warning due to R bug
  # https://bugs.r-project.org/bugzilla3/show_bug.cgi?id=17122
  #expect_warning(o_result <- pk.nca(o_data),
  #               regexp="Too few points for half-life calculation")
  suppressWarnings(o_result <- pk.nca(o_data))
  o_result_df <- as.data.frame(o_result)
  expect_true(
    all(o_result_df$PPTESTCD %in%
          c(
            "adj.r.squared", "lambda.z.corrxy", "aucinf.obs", "auclast", "clast.obs",
            "clast.pred", "cmax", "half.life", "lambda.z", "lambda.z.n.points",
            "lambda.z.time.first", "lambda.z.time.last", "r.squared",
            "span.ratio", "tlast", "tmax",
            # The automatically generated single-dose interval comes from
            # pknca_interval_table(), which gives these as well
            "count.conc", "aucpext.inf.obs", "cl.inf.obs"
          )
    ),
    info="verify that only expected results are present"
  )
  expect_equal(
    unique(
      o_result_df$exclude[
        o_result_df$ID == 2 &
          o_result_df$PPTESTCD %in%
          c(
            "lambda.z", "r.squared", "adj.r.squared", "lambda.z.corrxy",
            "lambda.z.time.first", "lambda.z.time.last",
            "lambda.z.n.points", "clast.pred", "half.life", "span.ratio"
          )
        ]
    ),
    # half.life is calculated from tmax and tlast, which give their own reason
    "No concentration is above zero; Too few points for half-life calculation (min.hl.points=3 with only 0 points)",
    info="exclusions are propagated to results"
  )
  expect_equal(
    unique(o_result_df$exclude[o_result_df$ID == 1]),
    NA_character_,
    info="exclusions are propagated to results only when applicable"
  )
  # The other parameters of the all-zero profile say why they are NA
  id2_other <-
    o_result_df[
      o_result_df$ID == 2 &
        o_result_df$PPTESTCD %in% c("tmax", "tlast", "aucpext.inf.obs", "cl.inf.obs"),
    ]
  expect_equal(
    id2_other$exclude[match(c("tmax", "tlast", "aucpext.inf.obs", "cl.inf.obs"), id2_other$PPTESTCD)],
    c(
      "No concentration is above zero", "No concentration is above zero",
      "AUCinf is zero", "AUC is zero or negative"
    )
  )
  expect_true(all(is.na(id2_other$PPORRES)))
})

test_that("ptr works as a parameter", {
  d_conc <- generate.conc(2, 1, 0:24)
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  myinterval <- data.frame(start=0, end=24, ptr=TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals=myinterval)
  o_result <- pk.nca(o_data)
  ptr_result <- as.data.frame(o_result)
  expect_equal(
    ptr_result$PPORRES[ptr_result$PPTESTCD %in% "ptr"],
    c(2.9055, 2.9885),
    tolerance=0.0001
  )
})

test_that("exclude values are maintained in derived parameters during automatic calculation (#112)", {
  my_conc <-
    data.frame(
      conc = c(0, 2.5, 3, 2.7, 2.3),
      time = 0:4,
      subject = 1
    )

  conc_obj <- PKNCAconc(my_conc, conc~time|subject)
  data_obj <-
    PKNCAdata(
      data.conc=conc_obj,
      intervals=
        data.frame(
          start=0,
          end=Inf,
          aucinf.obs=TRUE
        )
    )
  # aucinf.obs is calculated without dosing information, so its absence is
  # not reported (#538)
  expect_no_message(
    expect_warning(
      results_obj <- pk.nca(data_obj),
      regexp="Too few points for half-life"
    ),
    class="pknca_message_missing_dose"
  )
  d_results <- as.data.frame(results_obj)
  expect_equal(
    d_results$exclude[d_results$PPTESTCD == "aucinf.obs"],
    d_results$exclude[d_results$PPTESTCD == "half.life"]
  )
})

test_that("ctrough is correctly calculated", {
  my_conc <- data.frame(time=0:6, conc=2^(0:-6), subject=1)
  conc_obj <- PKNCAconc(my_conc, conc~time|subject)
  # The trough at an infinite end is NA, which the interval check points out
  expect_warning(
    data_obj <-
      PKNCAdata(
        data.conc=conc_obj,
        intervals=
          data.frame(
            start=0,
            end=c(6, Inf),
            ctrough=TRUE
          )
      ),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  # ctrough is calculated from conc and time alone (#538)
  expect_no_message(
    expect_warning(
      results <- pk.nca(data_obj),
      class = "pknca_warning_interval_inconsistent_parameters"
    ),
    class="pknca_message_missing_dose"
  )
  expect_equal(as.data.frame(results)$PPORRES, c(2^-6, NA_real_))
})

test_that("single subject, ungrouped data works (#74)", {
  my_conc <- data.frame(time=0:6, conc=2^(0:-6))
  conc_obj <- PKNCAconc(my_conc, conc~time)
  data_obj <-
    PKNCAdata(
      data.conc=conc_obj,
      intervals=
        data.frame(
          start=0,
          end=Inf,
          cmax=TRUE
        )
    )
  # cmax is calculated from conc alone (#538)
  expect_no_message(
    expect_equal(
      as.data.frame(pk.nca(data_obj))$PPORRES,
      1
    ),
    class="pknca_message_missing_dose"
  )
})

test_that("units work for calculations and summaries with one set of units across all analytes", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- generate.conc(2, 1, 0:24)
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose)
  o_result <- pk.nca(o_data)

  # Without automatic conversion, the summaries with and without units have
  # the same values
  d_units_orig <- pknca_units_table(concu="ng/mL", doseu="mg", amountu="mg", timeu="hr", auto_convert = FALSE)
  d_units_std <-
    pknca_units_table(
      concu="ng/mL", doseu="mg", amountu="mg", timeu="hr",
      conversions=data.frame(PPORRESU="ng/mL", PPSTRESU="mg/mL"),
      auto_convert = FALSE
    )
  o_data_orig <- PKNCAdata(o_conc, o_dose, units=d_units_orig)
  o_result_units_orig <- pk.nca(o_data_orig)
  o_data_std <- PKNCAdata(o_conc, o_dose, units=d_units_std)
  o_result_units_std <- pk.nca(o_data_std)

  # Summaries are the same except for the column names
  expect_equal(
    unname(summary(o_result)),
    unname(summary(o_result_units_orig)),
    # The caption attribute will differ
    ignore_attr = TRUE
  )
  expect_equal(
    summary(o_result_units_orig) %>% dplyr::select(-`Cmax (ng/mL)`),
    summary(o_result_units_std) %>% dplyr::select(-`Cmax (mg/mL)`)
  )
  # The units are converted to standard units, if requested
  # One automatically generated interval per group, so one summary row; it used
  # to be two rows with cmax absent ("." ) from the 0 to 24 hour one.
  expect_equal(
    summary(o_result_units_orig)$`Cmax (ng/mL)`,
    "0.970 [4.29]"
  )
  expect_equal(
    summary(o_result_units_std)$`Cmax (mg/mL)`,
    "9.70e-7 [4.29]"
  )
  # Wide conversion works for original and standardized units
  df_wide_orig <- as.data.frame(o_result_units_orig, out_format="wide")
  df_wide_std <- as.data.frame(o_result_units_std, out_format="wide")
  expect_equal(
    as.data.frame(o_result, out_format="wide"),
    # The difference is the addition of units to the column names
    df_wide_orig %>%
      dplyr::rename_with(.fn=gsub, pattern=" \\(.*$", replacement="")
  )
  expect_true(
    all(
      names(df_wide_orig) %in% c("treatment", "ID", "start", "end", "exclude") |
        grepl(x=names(df_wide_orig), pattern=" (", fixed=TRUE)
    )
  )
  # Everything is the same unless it is a concentration which has been converted
  expect_equal(
    df_wide_orig %>% dplyr::select(-`cmax (ng/mL)`, -`clast.obs (ng/mL)`, -`clast.pred (ng/mL)`),
    df_wide_std %>% dplyr::select(-`cmax (mg/mL)`, -`clast.obs (mg/mL)`, -`clast.pred (mg/mL)`)
  )
  # Concentration conversion works correctly
  expect_equal(
    df_wide_orig$`cmax (ng/mL)`,
    df_wide_std$`cmax (mg/mL)`*1e6
  )
})

test_that("units work for calculations and summaries with one set of units across all analytes", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc1 <- generate.conc(2, 1, 0:24)
  d_conc1$analyte <- "drug1"
  d_conc2 <- d_conc1
  d_conc2$analyte <- "drug2"
  d_conc <- rbind(d_conc1, d_conc2)

  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID/analyte)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose)
  o_result <- pk.nca(o_data)

  d_units_std1 <-
    pknca_units_table(
      concu="ng/mL", doseu="mg", amountu="mg", timeu="hr",
      conversions=data.frame(PPORRESU="ng/mL", PPSTRESU="mg/mL")
    )
  d_units_std1$analyte <- "drug1"
  d_units_std2 <-
    pknca_units_table(
      concu="ng/mL", doseu="mg", amountu="mg", timeu="hr",
      conversions=data.frame(PPORRESU="ng/mL", PPSTRESU="mmol/L", conversion_factor=2)
    )
  d_units_std2$analyte <- "drug2"
  d_units_std <- rbind(d_units_std1, d_units_std2)
  o_data_std <- PKNCAdata(o_conc, o_dose, units=d_units_std)
  o_result_units_std <- pk.nca(o_data_std)
  summary_o_result_units_std <- summary(o_result_units_std)
  # Everything is the same between analytes except for "cmax"
  # One row per analyte now that a single dose gives one interval
  for (nm in setdiff(names(summary_o_result_units_std), c("analyte", "Cmax"))) {
    expect_equal(
      summary_o_result_units_std[[nm]][1],
      summary_o_result_units_std[[nm]][2]
    )
  }
  # Different units in the same column are shown in the cell
  expect_equal(
    summary_o_result_units_std$Cmax,
    c("9.70e-7 [4.29] mg/mL", "1.94 [4.29] mmol/L")
  )

  # I can't think of a way to trigger this error without explicit manipulation.
  o_result_units_manipulated <- o_result_units_std
  o_result_units_manipulated$result$PPSTRESU[o_result_units_manipulated$result$PPTESTCD %in% "auclast"][1] <- "foo"
  expect_error(
    summary(o_result_units_manipulated),
    regexp="Multiple units cannot be summarized together. For auclast, trying to combine: foo, hr*ng/mL",
    fixed=TRUE
  )
})

test_that("getGroups.PKNCAresults", {
  d_conc <- generate.conc(2, 1, 0:24)
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose)
  o_result <- pk.nca(o_data)

  expect_equal(
    getGroups(o_result, level="treatment"),
    o_result$result[, "treatment", drop=FALSE]
  )
  expect_equal(
    getGroups(o_result, level=factor("treatment")),
    o_result$result[, "treatment", drop=FALSE]
  )
  expect_error(
    getGroups(o_result, level="foo"),
    regexp="Not all levels are listed in the group names. Missing levels are: foo",
    class="pknca_error_results_missing_group_levels"
  )
  expect_equal(
    getGroups(o_result, level=2),
    o_result$result[, c("treatment", "ID")]
  )
  expect_equal(
    getGroups(o_result, level=2:3),
    o_result$result[, c("ID", "start")]
  )
  expect_equal(
    getGroups(o_result, level=3:4),
    o_result$result[, c("start", "end")]
  )
  expect_equal(
    getGroups(o_result, level = -1),
    o_result$result[, c("ID", "start", "end")]
  )
  expect_equal(
    getGroups(o_result, level = -4),
    o_result$result[, c("treatment", "ID", "start")]
  )
  expect_equal(
    getGroups(o_result, level = c(-1, -4)),
    o_result$result[, c("ID", "start")]
  )
  expect_equal(
    getGroups(o_result, level = 0),
    o_result$result[, character(0), drop = FALSE]
  )
})

test_that("group_vars.PKNCAresult", {
  o_conc_group <- PKNCAconc(as.data.frame(datasets::Theoph), conc~Time|Subject)
  o_data_group <- PKNCAdata(o_conc_group, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  suppressMessages(o_nca_group <- pk.nca(o_data_group))

  expect_equal(dplyr::group_vars(o_nca_group), c("start", "end", "Subject"))

  # Check that it works without groupings as expected [empty]
  o_conc_nongroup <- PKNCAconc(as.data.frame(datasets::Theoph)[datasets::Theoph$Subject == 1,], conc~Time)
  o_data_nogroup <- PKNCAdata(o_conc_nongroup, intervals = data.frame(start = 0, end = 1, cmax = TRUE))
  suppressMessages(o_nca_nogroup <- pk.nca(o_data_nogroup))

  expect_equal(dplyr::group_vars(o_nca_nogroup), c("start","end"))

  # Sparse PK omits the subject column, matching getGroups() and the results
  d_sp <- data.frame(
    Treatment = rep(c("A", "B"), each = 6),
    ID = 1:12,
    time = rep(c(0, 1, 2), each = 2, times = 2),
    conc = c(0, 0, 10, 12, 5, 7, 0, 0, 20, 24, 10, 14)
  )
  o_nca_sp <- suppressMessages(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_sp, conc ~ time | Treatment + ID, sparse = TRUE),
        intervals = data.frame(start = 0, end = 2, cmax = TRUE)
      )
    )
  )
  expect_equal(dplyr::group_vars(o_nca_sp), c("start", "end", "Treatment"))
  expect_setequal(dplyr::group_vars(o_nca_sp), names(getGroups(o_nca_sp)))

  d_sp1 <- d_sp[d_sp$Treatment == "A", ]
  o_nca_sp1 <- suppressMessages(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_sp1, conc ~ time | ID, sparse = TRUE),
        intervals = data.frame(start = 0, end = 2, cmax = TRUE)
      )
    )
  )
  expect_equal(dplyr::group_vars(o_nca_sp1), c("start", "end"))
  expect_setequal(dplyr::group_vars(o_nca_sp1), names(getGroups(o_nca_sp1)))
})

test_that("as.data.frame.PKNCAresults can filter for only requested parameters", {
  d_conc <- generate.conc(2, 1, 0:24)
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_result <- pk.nca(o_data)

  expect_equal(nrow(as.data.frame(o_result)), 24)
  expect_equal(nrow(as.data.frame(o_result, filter_requested = TRUE)), 2)
})

test_that("as.data.frame.PKNCAresults can filter to remove excluded parameters", {
  d_conc <- generate.conc(2, 1, c(0, 2, 6, 12, 24))
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_result <- exclude(pk.nca(o_data), FUN = exclude_nca_span.ratio(1))

  expect_equal(nrow(as.data.frame(o_result)), 24)
  expect_equal(nrow(as.data.frame(o_result, filter_excluded = TRUE)), 14)
})

# Wide output format tests ----

test_that("as.data.frame.PKNCAresults wide returns one row per interval on automatic half-life exclusion", {
  d_conc <- data.frame(
    subject = c(rep(1, 3), rep(2, 6)),
    time = c(0, 1, 2, 0, 1, 3, 5, 7, 9),
    conc = c(0, 10, 5, 0, 10, 5, 2.5, 1.25, 0.625)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(
      start = 0, end = Inf,
      cmax = TRUE, tmax = TRUE, half.life = TRUE
    )
  )
  o_res <- suppressWarnings(suppressMessages(pk.nca(o_data)))
  d_long <- as.data.frame(o_res, out_format = "long")
  d_wide <- as.data.frame(o_res, out_format = "wide")

  expect_identical(nrow(d_wide), 2L)
  expect_equal(d_wide$subject, c(1, 2))
  expect_equal(d_wide$cmax, c(10, 10))
  expect_equal(d_wide$tmax, c(1, 1))
  expect_equal(d_wide$tlast, c(2, 9))
  expect_true(is.na(d_wide$half.life[1]))
  expect_equal(d_wide$half.life[2], 2, tolerance = 1e-12)

  # Subject 1's excluded parameters appear in result order before the reason;
  # subject 2 has no exclusions.
  subj1_long <- d_long[d_long$subject == 1, ]
  subj1_excl_params <- subj1_long$PPTESTCD[!is.na(subj1_long$exclude)]
  subj1_reason <- unique(subj1_long$exclude[!is.na(subj1_long$exclude)])
  expect_length(subj1_reason, 1L)
  expect_identical(
    d_wide$exclude,
    c(
      paste0(paste(subj1_excl_params, collapse = ", "), ": ", subj1_reason),
      NA_character_
    )
  )

  # filter_excluded = TRUE removes excluded parameters before widening
  d_wide_filt <- as.data.frame(o_res, out_format = "wide", filter_excluded = TRUE)
  expect_identical(nrow(d_wide_filt), 2L)
  expect_identical(d_wide_filt$exclude, c(NA_character_, NA_character_))
  expect_equal(d_wide_filt$cmax, c(10, 10))
  expect_true(is.na(d_wide_filt$half.life[1]))
  expect_equal(d_wide_filt$half.life[2], 2, tolerance = 1e-12)
})

test_that("as.data.frame.PKNCAresults wide keeps excluded values and summarizes manual exclusions", {
  d_conc <- data.frame(
    subject = rep(1, 6),
    time = c(0, 1, 3, 5, 7, 9),
    conc = c(0, 10, 5, 2.5, 1.25, 0.625)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(
      start = 0, end = Inf,
      cmax = TRUE, tmax = TRUE, half.life = TRUE
    )
  )
  o_res <- suppressMessages(pk.nca(o_data))

  # No exclusion: identical to tidyr::spread() without PPANMETH
  d_long_no_excl <- as.data.frame(o_res, out_format = "long")
  expected_no_excl <- tidyr::spread(
    d_long_no_excl[, setdiff(names(d_long_no_excl), "PPANMETH")],
    key = "PPTESTCD",
    value = "PPORRES"
  )
  d_wide_no_excl <- as.data.frame(o_res, out_format = "wide")
  expect_identical(d_wide_no_excl, expected_no_excl)

  # Single manual exclusion keeps column names, order, types, and value
  mask_cmax <- d_long_no_excl$PPTESTCD == "cmax"
  o_excl_one <- exclude(o_res, reason = "outlier", mask = mask_cmax)
  d_wide_one <- as.data.frame(o_excl_one, out_format = "wide")
  expect_identical(nrow(d_wide_one), 1L)
  expect_identical(names(d_wide_one), names(d_wide_no_excl))
  expect_identical(
    vapply(d_wide_one, typeof, FUN.VALUE = ""),
    vapply(d_wide_no_excl, typeof, FUN.VALUE = "")
  )
  expect_equal(d_wide_one$cmax, 10)
  expect_equal(d_wide_one$tmax, 1)
  expect_equal(d_wide_one$half.life, 2, tolerance = 1e-12)
  expect_identical(d_wide_one$exclude, "cmax: outlier")

  # filter_excluded = TRUE removes cmax completely and leaves exclude = NA
  d_wide_one_filt <- as.data.frame(
    o_excl_one, out_format = "wide", filter_excluded = TRUE
  )
  expect_identical(nrow(d_wide_one_filt), 1L)
  expect_false("cmax" %in% names(d_wide_one_filt))
  expect_identical(d_wide_one_filt$exclude, NA_character_)

  # Two reasons in one interval: grouped by distinct reason in result order
  mask_cmax_tmax <- d_long_no_excl$PPTESTCD %in% c("cmax", "tmax")
  mask_hl <- d_long_no_excl$PPTESTCD == "half.life"
  o_excl_two <- exclude(o_res, reason = "reason", mask = mask_cmax_tmax)
  o_excl_two <- exclude(o_excl_two, reason = "other reason", mask = mask_hl)
  d_wide_two <- as.data.frame(o_excl_two, out_format = "wide")
  expect_identical(nrow(d_wide_two), 1L)
  expect_equal(d_wide_two$cmax, 10)
  expect_equal(d_wide_two$tmax, 1)
  expect_equal(d_wide_two$half.life, 2, tolerance = 1e-12)
  expect_identical(
    d_wide_two$exclude,
    "cmax, tmax: reason; half.life: other reason"
  )

  # Overlapping second reason on a parameter already excluded
  o_excl_overlap <- exclude(
    o_excl_two,
    reason = "other reason",
    mask = d_long_no_excl$PPTESTCD == "tmax"
  )
  d_wide_overlap <- as.data.frame(o_excl_overlap, out_format = "wide")
  expect_identical(nrow(d_wide_overlap), 1L)
  expect_identical(
    d_wide_overlap$exclude,
    "cmax, tmax: reason; tmax, half.life: other reason"
  )

  # A single reason containing "; " is split and listed as separate reasons
  o_excl_joined <- exclude(
    o_res,
    reason = "vomited; dose uncertain",
    mask = mask_cmax_tmax
  )
  d_wide_joined <- as.data.frame(o_excl_joined, out_format = "wide")
  expect_identical(nrow(d_wide_joined), 1L)
  expect_identical(
    d_wide_joined$exclude,
    "cmax, tmax: vomited; cmax, tmax: dose uncertain"
  )
})

test_that("as.data.frame.PKNCAresults wide uses unitless parameter names in exclude with units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- data.frame(
    subject = rep(1, 6),
    time = c(0, 1, 3, 5, 7, 9),
    conc = c(0, 10, 5, 2.5, 1.25, 0.625)
  )
  d_dose <- data.frame(subject = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, concu = "ng/mL", timeu = "hr")
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject, doseu = "mg")
  ivl <- data.frame(start = 0, end = Inf, cmax = TRUE, tmax = TRUE, half.life = TRUE)

  # Original units (PPORRESU only)
  d_units_orig <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", timeu = "hr", auto_convert = FALSE
  )
  o_res_orig <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl, units = d_units_orig))
  d_long_orig <- as.data.frame(o_res_orig)
  o_res_orig <- exclude(
    o_res_orig,
    reason = "peak issue",
    mask = d_long_orig$PPTESTCD %in% c("cmax", "tmax")
  )
  o_res_orig <- exclude(
    o_res_orig,
    reason = "poor fit",
    mask = d_long_orig$PPTESTCD == "half.life"
  )
  d_wide_orig <- as.data.frame(o_res_orig, out_format = "wide")
  expect_identical(nrow(d_wide_orig), 1L)
  expect_true(all(c("cmax (ng/mL)", "tmax (hr)", "half.life (hr)") %in% names(d_wide_orig)))
  expect_equal(d_wide_orig[["cmax (ng/mL)"]], 10)
  expect_equal(d_wide_orig[["half.life (hr)"]], 2, tolerance = 1e-12)
  expect_identical(
    d_wide_orig$exclude,
    "cmax, tmax: peak issue; half.life: poor fit"
  )

  # Standardized units (PPSTRESU)
  d_units_std <- pknca_units_table(
    concu = "ng/mL", doseu = "mg", timeu = "hr",
    conversions = data.frame(PPORRESU = "ng/mL", PPSTRESU = "mg/mL"),
    auto_convert = FALSE
  )
  o_res_std <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl, units = d_units_std))
  d_long_std <- as.data.frame(o_res_std)
  o_res_std <- exclude(
    o_res_std,
    reason = "peak issue",
    mask = d_long_std$PPTESTCD %in% c("cmax", "tmax")
  )
  d_wide_std <- as.data.frame(o_res_std, out_format = "wide")
  expect_identical(nrow(d_wide_std), 1L)
  expect_equal(d_wide_std[["cmax (mg/mL)"]], 10e-6)
  expect_identical(d_wide_std$exclude, "cmax, tmax: peak issue")
})

test_that("as.data.frame.PKNCAresults wide keeps impute rows apart without splitting on exclude", {
  d_conc <- data.frame(
    subject = 1,
    time = c(1, 2, 4, 8),
    conc = c(10, 5, 2.5, 1.25)
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    intervals = data.frame(
      start = c(0, 0),
      end = c(8, 8),
      auclast = c(TRUE, TRUE),
      cmax = c(TRUE, TRUE),
      impute = c("start_conc0", NA_character_)
    )
  )
  o_res <- suppressWarnings(suppressMessages(pk.nca(o_data)))
  d_wide <- as.data.frame(o_res, out_format = "wide")

  expect_identical(nrow(d_wide), 2L)
  expect_identical(d_wide$impute, c("start_conc0", NA_character_))
  expect_equal(d_wide$cmax, c(10, 10))
  expect_false(is.na(d_wide$auclast[1]))
  expect_true(is.na(d_wide$auclast[2]))
  expect_identical(d_wide$exclude[1], NA_character_)
  expect_match(d_wide$exclude[2], "^auclast: ")
})

test_that("as.data.frame.PKNCAresults wide handles duplicates, custom exclude names, and degenerate inputs", {
  # Duplicate parameter in one interval keeps tidyr::spread()'s error
  d_dup <- data.frame(
    subject = c(1, 1),
    start = c(0, 0),
    end = c(24, 24),
    PPTESTCD = c("cmax", "cmax"),
    PPORRES = c(10, 12),
    PPANMETH = c("", ""),
    exclude = c(NA_character_, NA_character_),
    stringsAsFactors = FALSE
  )
  o_dup <- PKNCAresults(d_dup, data = list(), exclude = "exclude")
  expect_error(
    as.data.frame(o_dup, out_format = "wide"),
    regexp = "unique combination of keys"
  )

  # Duplicate parameter with differing exclusions also errors instead of splitting
  d_dup_excl <- d_dup
  d_dup_excl$exclude <- c(NA_character_, "bad")
  o_dup_excl <- PKNCAresults(d_dup_excl, data = list(), exclude = "exclude")
  expect_error(
    as.data.frame(o_dup_excl, out_format = "wide"),
    regexp = "unique combination of keys"
  )

  # Custom exclude column name when a grouping column is named "exclude"
  d_custom <- data.frame(
    exclude = c("grp1", "grp1"),
    start = c(0, 0),
    end = c(24, 24),
    PPTESTCD = c("cmax", "tmax"),
    PPORRES = c(10, 1),
    PPANMETH = c("", ""),
    stringsAsFactors = FALSE
  )
  o_custom <- PKNCAresults(d_custom, data = list())
  o_custom <- exclude(o_custom, reason = "too high", mask = c(TRUE, FALSE))
  d_wide_custom <- as.data.frame(o_custom, out_format = "wide")
  expect_identical(nrow(d_wide_custom), 1L)
  expect_identical(d_wide_custom$exclude, "grp1")
  expect_identical(d_wide_custom[[o_custom$columns$exclude]], "cmax: too high")
  expect_equal(d_wide_custom$cmax, 10)
  expect_equal(d_wide_custom$tmax, 1)

  # Empty (0-row) result when filter_excluded removes all rows
  d_single <- data.frame(
    subject = 1,
    start = 0,
    end = 24,
    PPTESTCD = "cmax",
    PPORRES = 10,
    PPANMETH = "",
    exclude = "bad",
    stringsAsFactors = FALSE
  )
  o_single <- PKNCAresults(d_single, data = list(), exclude = "exclude")
  d_wide_single <- as.data.frame(o_single, out_format = "wide")
  expect_identical(nrow(d_wide_single), 1L)
  expect_identical(d_wide_single$exclude, "cmax: bad")
  expect_equal(d_wide_single$cmax, 10)

  d_wide_empty <- as.data.frame(o_single, out_format = "wide", filter_excluded = TRUE)
  expect_identical(nrow(d_wide_empty), 0L)
  expect_identical(names(d_wide_empty), c("subject", "start", "end", "exclude"))
  expect_identical(d_wide_empty$exclude, character(0))

  # No grouping columns at all (id_cols empty)
  d_nokeys <- data.frame(
    PPTESTCD = c("cmax", "tmax"),
    PPORRES = c(10, 1),
    PPANMETH = c("", ""),
    exclude = c("bad", ""),
    stringsAsFactors = FALSE
  )
  o_nokeys <- PKNCAresults(d_nokeys, data = list(), exclude = "exclude")
  d_wide_nokeys <- as.data.frame(o_nokeys, out_format = "wide")
  expect_identical(nrow(d_wide_nokeys), 1L)
  expect_identical(d_wide_nokeys$exclude, "cmax: bad")
  expect_equal(d_wide_nokeys$cmax, 10)
  expect_equal(d_wide_nokeys$tmax, 1)

  # Direct unit tests of collapse_wide_exclude() on degenerate inputs
  expect_identical(collapse_wide_exclude(character(0), character(0)), NA_character_)
  expect_identical(collapse_wide_exclude(c("cmax", "tmax"), c(NA, "")), NA_character_)
  expect_identical(collapse_wide_exclude("cmax", "; "), NA_character_)
  expect_identical(collapse_wide_exclude("cmax", "only one"), "cmax: only one")
  expect_identical(
    collapse_wide_exclude(
      c("cmax", "half.life", "tmax"),
      c("r1", "r2", "r1")
    ),
    "cmax, tmax: r1; half.life: r2"
  )
})

# CDISC output format tests ----

test_that("as.data.frame.PKNCAresults with out_format='cdisc' adds PPTESTCD and PPTEST", {
  d_conc <- data.frame(
    subject = rep(1, 4),
    time = 0:3,
    conc = c(0, 1, 0.5, 0.25)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = 0, end = 3, cmax = TRUE, auclast = TRUE, tmax = TRUE
  ))
  suppressMessages(o_nca <- pk.nca(o_data))

  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")

  expect_true("PPTESTCD" %in% names(result_cdisc))
  expect_true("PPTEST" %in% names(result_cdisc))
  expect_true("CMAX" %in% result_cdisc$PPTESTCD)
  expect_true("AUCLST" %in% result_cdisc$PPTESTCD)
  expect_true("TMAX" %in% result_cdisc$PPTESTCD)
  # PPTEST should be placed right after PPTESTCD
  pptestcd_pos <- which(names(result_cdisc) == "PPTESTCD")
  pptest_pos <- which(names(result_cdisc) == "PPTEST")
  expect_equal(pptest_pos, pptestcd_pos + 1)
  # Check PPTEST values
  cmax_row <- result_cdisc[result_cdisc$PPTESTCD == "CMAX", ]
  expect_equal(cmax_row$PPTEST, "Max Conc")
})

test_that("as.data.frame.PKNCAresults with out_format='cdisc' keeps the PKNCA parameter name", {
  d_conc <- data.frame(
    subject = rep(1, 4),
    time = 0:3,
    conc = c(0, 1, 0.5, 0.25)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = 0, end = 3, cmax = TRUE,
    aucint.last = TRUE, aucint.inf.obs = TRUE, half.life = TRUE
  ))
  suppressWarnings(suppressMessages(o_nca <- pk.nca(o_data)))
  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")

  expect_true("pknca_parameter" %in% names(result_cdisc))
  # pknca_parameter sits right before PPTESTCD, PPTEST right after
  pknca_parameter_pos <- which(names(result_cdisc) == "pknca_parameter")
  pptestcd_pos <- which(names(result_cdisc) == "PPTESTCD")
  pptest_pos <- which(names(result_cdisc) == "PPTEST")
  expect_equal(pptestcd_pos, pknca_parameter_pos + 1)
  expect_equal(pptest_pos, pptestcd_pos + 1)

  cmax_row <- result_cdisc[result_cdisc$pknca_parameter == "cmax", ]
  expect_equal(cmax_row$PPTESTCD, "CMAX")

  # aucint.last and aucint.inf.obs both resolve to the CDISC code AUCINT
  # (CDISC has one "AUC from T1 to T2" code regardless of extrapolation
  # basis); pknca_parameter is what still distinguishes which PKNCA
  # calculation produced each row.
  aucint_rows <- result_cdisc[result_cdisc$PPTESTCD == "AUCINT", ]
  expect_setequal(aucint_rows$pknca_parameter, c("aucint.last", "aucint.inf.obs"))
})

test_that("as.data.frame.PKNCAresults with out_format='cdisc' resolves route-dependent params", {
  d_conc <- data.frame(
    subject = rep(1, 5),
    time = 0:4,
    conc = c(0, 2, 1, 0.5, 0.25)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)

  # Extravascular
  o_dose_ev <- PKNCAdose(d_dose, dose ~ time | subject, route = "extravascular")
  o_data_ev <- PKNCAdata(o_conc, o_dose_ev, intervals = data.frame(
    start = 0, end = Inf, cl.inf.obs = TRUE, aucinf.obs = TRUE, half.life = TRUE
  ))
  suppressMessages(suppressWarnings(o_nca_ev <- pk.nca(o_data_ev)))
  result_ev <- as.data.frame(o_nca_ev, out_format = "cdisc")
  expect_true("CLFO" %in% result_ev$PPTESTCD)
  expect_false("CLO" %in% result_ev$PPTESTCD)

  # Intravascular
  o_dose_iv <- PKNCAdose(d_dose, dose ~ time | subject, route = "intravascular")
  o_data_iv <- PKNCAdata(o_conc, o_dose_iv, intervals = data.frame(
    start = 0, end = Inf, cl.inf.obs = TRUE, aucinf.obs = TRUE, half.life = TRUE
  ))
  suppressMessages(suppressWarnings(o_nca_iv <- pk.nca(o_data_iv)))
  result_iv <- as.data.frame(o_nca_iv, out_format = "cdisc")
  expect_true("CLO" %in% result_iv$PPTESTCD)
  expect_false("CLFO" %in% result_iv$PPTESTCD)
})

test_that("as.data.frame.PKNCAresults with out_format='cdisc' resolves sparse-dependent params", {
  d_conc <- data.frame(id = 1:8, conc = c(0, 0, 2, 3, 1, 1.5, 0.4, 0.6), time = rep(c(0, 1, 2, 4), each = 2))
  d_intervals <- data.frame(start = 0, end = 4, auclast = TRUE, aumclast = TRUE)

  # A dense analysis
  o_data_dense <- PKNCAdata(PKNCAconc(d_conc, conc~time|id), intervals = d_intervals)
  suppressMessages(suppressWarnings(o_nca_dense <- pk.nca(o_data_dense)))
  result_dense <- as.data.frame(o_nca_dense, out_format = "cdisc")
  expect_true(all(c("AUCLST", "AUMCLST") %in% result_dense$PPTESTCD))
  expect_true("AUC to Last Nonzero Conc" %in% result_dense$PPTEST)
  expect_false(any(grepl("Sparse:", result_dense$PPANMETH[result_dense$PPTESTCD %in% "AUCLST"], fixed = TRUE)))

  # A sparse analysis used the sparse estimator for every auclast row.  CDISC
  # PKPARMCD has no code distinguishing a sparse AUClast from one integrated
  # per subject, so both share AUCLST/AUMCLST; PPANMETH records the sparse
  # estimation method instead.
  o_data_sparse <- PKNCAdata(PKNCAconc(d_conc, conc~time|id, sparse = TRUE), intervals = d_intervals)
  suppressMessages(suppressWarnings(o_nca_sparse <- pk.nca(o_data_sparse)))
  result_sparse <- as.data.frame(o_nca_sparse, out_format = "cdisc")
  expect_true(all(c("AUCLST", "AUMCLST") %in% result_sparse$PPTESTCD))
  expect_true("AUC to Last Nonzero Conc" %in% result_sparse$PPTEST)
  expect_true("Sparse AUMClast" %in% result_sparse$PPTEST)
  expect_true(any(grepl("Sparse:", result_sparse$PPANMETH[result_sparse$PPTESTCD %in% "AUCLST"], fixed = TRUE)))
})

test_that("resolve_cdisc_value picks the sparse or dense value", {
  keyed <- list(dense = "AUCLST", sparse = "AUCLSTS")
  expect_equal(resolve_cdisc_value(keyed, route = "extravascular", sparse = TRUE), "AUCLSTS")
  expect_equal(resolve_cdisc_value(keyed, route = "extravascular", sparse = FALSE), "AUCLST")
  # The default is the dense value, and route keying and plain strings are
  # unaffected
  expect_equal(resolve_cdisc_value(keyed, route = "intravascular"), "AUCLST")
  expect_equal(
    resolve_cdisc_value(list(route = list(extravascular = "CLF/FO", intravascular = "CLO")),
                        route = "intravascular", sparse = TRUE),
    "CLO"
  )
  expect_equal(resolve_cdisc_value("CMAX", route = "extravascular", sparse = TRUE), "CMAX")
})

test_that("as.data.frame.PKNCAresults with out_format='cdisc' adds the interval reference for every parameter", {
  d_conc <- data.frame(
    subject = rep(1, 4),
    time = 0:3,
    conc = c(0, 1, 0.5, 0.25)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = 0, end = 3, cmax = TRUE
  ))
  suppressMessages(o_nca <- pk.nca(o_data))

  # SDTMIG defines PPSTINT/PPENINT for any parameter with an interval, not
  # only the "INT" family
  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(result_cdisc$PPTESTCD, "CMAX")
  expect_equal(result_cdisc$PPSTINT, "PT0H")
  expect_equal(result_cdisc$PPENINT, "PT3H")
  expect_equal(result_cdisc$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
})

test_that("as.data.frame.PKNCAresults with out_format='cdisc' adds PPSTINT/PPENINT for INT params", {
  d_conc <- data.frame(
    subject = rep(1, 5),
    time = 0:4,
    conc = c(0, 2, 1, 0.5, 0.25)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "hr")
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = 0, end = 4, cmax = TRUE, aucint.last = TRUE
  ), options = list(allow_partial_missing_units = TRUE))
  expect_warning(
    suppressMessages(o_nca <- pk.nca(o_data)),
    regexp = "Units are provided for some"
  )

  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")

  # Every row, INT or not, is relative to the dose at time 0:  start=0 ->
  # PT0H; end=4 -> PT4H
  expect_setequal(result_cdisc$PPTESTCD, c("CMAX", "AUCINT"))
  expect_equal(result_cdisc$PPSTINT, c("PT0H", "PT0H"))
  expect_equal(result_cdisc$PPENINT, c("PT4H", "PT4H"))
})

test_that("PPSTINT/PPENINT uses timeu_pref when available", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- data.frame(
    subject = rep(1, 5),
    time = 0:4,
    conc = c(0, 2, 1, 0.5, 0.25)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "hr", timeu_pref = "min")
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = 0, end = 4, aucint.last = TRUE
  ), options = list(allow_partial_missing_units = TRUE))
  expect_warning(
    suppressMessages(o_nca <- pk.nca(o_data)),
    regexp = "Units are provided for some"
  )

  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  int_rows <- grepl("INT", result_cdisc$PPTESTCD, fixed = TRUE)
  # timeu_pref is "min", so the 4-hour interval end is 240 minutes
  expect_equal(result_cdisc$PPSTINT[int_rows][1], "PT0M")
  expect_equal(result_cdisc$PPENINT[int_rows][1], "PT240M")
})

test_that("PPSTINT/PPENINT convert interval times from timeu to timeu_pref", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Times in minutes with reporting in hours:  a dose at 60 minutes and an
  # interval from 60 to 180 minutes is 0 to 2 hours after the dose.
  d_conc <- data.frame(subject = 1, time = c(60, 90, 120, 180), conc = c(0, 2, 1, 0.5))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, concu = "ng/mL", timeu = "min", timeu_pref = "hr")
  o_dose <- PKNCAdose(data.frame(subject = 1, time = 60, dose = 10), dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 60, end = 180, aucint.last = TRUE, cmax = TRUE))
  result_cdisc <- as.data.frame(pk.nca(o_data), out_format = "cdisc")
  int_rows <- grepl("INT", result_cdisc$PPTESTCD, fixed = TRUE)
  expect_equal(result_cdisc$PPSTINT[int_rows], "PT0H")
  expect_equal(result_cdisc$PPENINT[int_rows], "PT2H")
  # Every parameter of the interval, not only the INT family, is converted
  expect_equal(result_cdisc$PPSTINT, c("PT0H", "PT0H"))
  expect_equal(result_cdisc$PPENINT, c("PT2H", "PT2H"))
  expect_equal(result_cdisc$PPTPTREF, rep("LAST DOSE PRIOR TO INTERVAL", 2))
  # The interval columns themselves stay in the original unit
  expect_equal(result_cdisc$end[int_rows], 180)

  # A preferred unit that cannot be converted falls back to the original unit
  o_nca_bad <- pk.nca(o_data)
  o_nca_bad$data$conc$units$timeu_pref <- "mg"
  result_bad <- as.data.frame(o_nca_bad, out_format = "cdisc")
  expect_equal(result_bad$PPENINT[int_rows], "PT120M")
})

test_that("pknca_cdisc_get_timeu_orig and PPENINT use exact timeu with column timeu and timeu_pref", {
  withr::local_options(warnPartialMatchDollar = TRUE)
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 30, 60, 120),
    conc = c(0, 10, 5, 2),
    timeu_col = "min",
    stringsAsFactors = FALSE
  )
  o_conc <- PKNCAconc(
    d_conc,
    conc ~ time | subject,
    concu = "ng/mL",
    timeu = "timeu_col",
    timeu_pref = "hr"
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1L, time = 0, dose = 10),
    dose ~ time | subject
  )
  o_data <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 120, aucint.last = TRUE, cmax = TRUE)
  )
  res <- pk.nca(o_data)

  expect_identical(PKNCA:::pknca_cdisc_get_timeu_orig(res), "min")

  # Degenerate column values with timeu_pref set do not fall back to timeu_pref
  res_all_na <- res
  res_all_na$data$conc$data$timeu_col <- NA_character_
  expect_identical(PKNCA:::pknca_cdisc_get_timeu_orig(res_all_na), NA_character_)

  res_mixed <- res
  res_mixed$data$conc$data$timeu_col <- c("min", "min", "hr", "hr")
  expect_identical(PKNCA:::pknca_cdisc_get_timeu_orig(res_mixed), NA_character_)

  skip_if_not_installed("units", minimum_version = "1.1-0")
  result_cdisc <- as.data.frame(res, out_format = "cdisc")
  expect_identical(result_cdisc$PPSTINT, c("PT0H", "PT0H"))
  expect_identical(result_cdisc$PPENINT, c("PT2H", "PT2H"))
})

test_that("PPSTINT/PPENINT computes relative to last dose time", {
  d_conc <- data.frame(
    subject = rep(1, 10),
    time = 0:9,
    conc = c(0, 2, 1, 0.5, 0.25, 0, 3, 1.5, 0.75, 0.3)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "hr")
  # Two doses: at time 0 and time 5
  d_dose <- data.frame(subject = c(1, 1), time = c(0, 5), dose = c(10, 10))
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = c(0, 5), end = c(5, 9), aucint.last = TRUE
  ), options = list(allow_partial_missing_units = TRUE))
  expect_warning(
    suppressMessages(o_nca <- pk.nca(o_data)),
    regexp = "Units are provided for some"
  )

  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  int_rows <- grepl("INT", result_cdisc$PPTESTCD, fixed = TRUE)
  int_result <- result_cdisc[int_rows, ]

  # First interval: start=0, end=5, last_dose=0 -> PT0H, PT5H
  row1 <- int_result[int_result$start == 0, ]
  expect_equal(row1$PPSTINT[1], "PT0H")
  expect_equal(row1$PPENINT[1], "PT5H")

  # Second interval: start=5, end=9, last_dose=5 -> PT0H, PT4H
  row2 <- int_result[int_result$start == 5, ]
  expect_equal(row2$PPSTINT[1], "PT0H")
  expect_equal(row2$PPENINT[1], "PT4H")
})

test_that("PPSTINT/PPENINT uses day designator for day units", {
  d_conc <- data.frame(
    subject = rep(1, 4),
    time = c(0, 1, 2, 3),
    conc = c(0, 2, 1, 0.5)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "day")
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = 0, end = 3, aucint.last = TRUE
  ), options = list(allow_partial_missing_units = TRUE))
  expect_warning(
    suppressMessages(o_nca <- pk.nca(o_data)),
    regexp = "Units are provided for some"
  )

  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  int_rows <- grepl("INT", result_cdisc$PPTESTCD, fixed = TRUE)
  expect_equal(result_cdisc$PPSTINT[int_rows][1], "P0D")
  expect_equal(result_cdisc$PPENINT[int_rows][1], "P3D")
})

test_that("format_iso8601_duration handles edge cases", {
  expect_equal(PKNCA:::format_iso8601_duration(0, "hr"), "PT0H")
  expect_equal(PKNCA:::format_iso8601_duration(24, "hr"), "PT24H")
  expect_equal(PKNCA:::format_iso8601_duration(1.5, "hr"), "PT1.5H")
  expect_equal(PKNCA:::format_iso8601_duration(30, "min"), "PT30M")
  expect_equal(PKNCA:::format_iso8601_duration(3600, "s"), "PT3600S")
  expect_equal(PKNCA:::format_iso8601_duration(7, "day"), "P7D")
  expect_true(is.na(PKNCA:::format_iso8601_duration(NA, "hr")))
  expect_true(is.na(PKNCA:::format_iso8601_duration(Inf, "hr")))
  # An interval starting before its reference has a negative duration, with
  # the sign before the "P" (ISO 8601-2, as SDTM uses it)
  expect_equal(PKNCA:::format_iso8601_duration(-0.5, "hr"), "-PT0.5H")
  expect_equal(PKNCA:::format_iso8601_duration(-2, "day"), "-P2D")
  # Large values are not written in scientific notation, and unit-conversion
  # noise does not reach the text
  expect_equal(PKNCA:::format_iso8601_duration(100000, "s"), "PT100000S")
  expect_equal(PKNCA:::format_iso8601_duration(120 * (1 / 60), "hr"), "PT2H")
  expect_equal(PKNCA:::format_iso8601_duration(0.1 + 0.2, "hr"), "PT0.3H")
  expect_true(is.na(PKNCA:::format_iso8601_duration(-Inf, "wk")))

  # Every base-R difftime unit spelling (plus second/seconds/d) formats cleanly
  iso_cases <- c(
    secs = "PT30S", sec = "PT30S", s = "PT30S",
    second = "PT30S", seconds = "PT30S",
    mins = "PT30M", min = "PT30M", minute = "PT30M", minutes = "PT30M",
    hours = "PT30H", hour = "PT30H", hr = "PT30H", h = "PT30H",
    days = "P30D", day = "P30D", d = "P30D",
    weeks = "P30W", week = "P30W", wk = "P30W"
  )
  for (u in names(iso_cases)) {
    expect_identical(
      PKNCA:::format_iso8601_duration(30, u),
      iso_cases[[u]],
      info = u
    )
    expect_identical(
      PKNCA:::format_iso8601_duration(30, toupper(u)),
      iso_cases[[u]],
      info = toupper(u)
    )
  }
  expect_identical(PKNCA:::format_iso8601_duration(-2, "wk"), "-P2W")
  expect_identical(PKNCA:::format_iso8601_duration(1.5, "weeks"), "P1.5W")
  expect_identical(PKNCA:::format_iso8601_duration(0, "week"), "P0W")
})

test_that("as.data.frame.PKNCAresults default format does not include PPSTINT/PPENINT", {
  d_conc <- data.frame(
    subject = rep(1, 5),
    time = 0:4,
    conc = c(0, 2, 1, 0.5, 0.25)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject, timeu = "hr")
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(
    start = 0, end = 4, aucint.last = TRUE
  ), options = list(allow_partial_missing_units = TRUE))
  expect_warning(
    suppressMessages(o_nca <- pk.nca(o_data)),
    regexp = "Units are provided for some"
  )

  # Default (long) format should not have PPSTINT/PPENINT
  result_long <- as.data.frame(o_nca)
  expect_false("PPSTINT" %in% names(result_long))
  expect_false("PPENINT" %in% names(result_long))
})

test_that("pknca_cdisc_get_route falls back to extravascular when no dose data", {
  d_conc <- data.frame(subject = rep(1, 4), time = 0:3, conc = c(0, 1, 0.5, 0.25))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 3, cmax = TRUE))
  suppressMessages(o_nca <- pk.nca(o_data))

  result_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_true("PPTESTCD" %in% names(result_cdisc))
  expect_true("CMAX" %in% result_cdisc$PPTESTCD)
})

test_that("resolve_cdisc_value falls back to first route when route not matched", {
  # Route-dependent list with unknown route should fall back to first element
  val <- list(route = list(extravascular = "EV_CODE", intravascular = "IV_CODE"))
  expect_equal(PKNCA:::resolve_cdisc_value(val, "unknown_route"), "EV_CODE")
  # Non-list, non-character fallback
  expect_equal(PKNCA:::resolve_cdisc_value(42, "extravascular"), "42")
})

test_that("format_iso8601_duration falls back to hours for unknown unit", {
  expect_equal(PKNCA:::format_iso8601_duration(5, "fortnights"), "PT5H")
  expect_equal(PKNCA:::format_iso8601_duration(10, NA), "PT10H")
})

test_that("pknca_cdisc_get_timeu returns NA when no conc data", {
  # Minimal PKNCAresults with no conc object
  minimal <- PKNCAresults(data.frame(a = 1), data = list())
  expect_equal(PKNCA:::pknca_cdisc_get_timeu(minimal), list(unit = NA_character_, factor = 1))
})

test_that("pknca_cdisc_interval_reference uses the first observation without dose data", {
  d_conc <- data.frame(subject = rep(1, 4), time = 0:3, conc = c(0, 1, 0.5, 0.25))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 3, cmax = TRUE))
  suppressMessages(o_nca <- pk.nca(o_data))

  ret <- as.data.frame(o_nca)
  expect_equal(
    PKNCA:::pknca_cdisc_interval_reference(ret, o_nca),
    data.frame(time = 0, type = "first_conc")
  )
})

# CDISC time point reference (PPTPTREF, PPRFTDTC, PPSTINT, PPENINT) ####

# One subject dosed every 24 hours (at 0, 24, and 48), sampled across all three
# dosing intervals
cdisc_multidose_conc <- function() {
  data.frame(
    subject = 1,
    time = c(0, 1, 2, 12, 24, 25, 26, 36, 48, 49, 50, 60, 72),
    conc = c(0, 5, 4, 2, 1, 6, 5, 3, 1.5, 6, 5, 3, 1.5)
  )
}

test_that("CDISC interval reference: a single dose", {
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2, 4, 8, 12, 24), conc = c(0, 5, 4, 3, 2, 1, 0.5))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(data.frame(subject = 1, time = 0, dose = 10), dose~time|subject),
      intervals =
        data.frame(start = 0, end = c(24, Inf), cmax = c(TRUE, FALSE), aucinf.obs = c(FALSE, TRUE))
    )
  d_cdisc <- as.data.frame(pk.nca(o_data), out_format = "cdisc")
  cmax_row <- d_cdisc[d_cdisc$PPTESTCD %in% "CMAX", ]
  expect_equal(cmax_row$PPSTINT, "PT0H")
  expect_equal(cmax_row$PPENINT, "PT24H")
  expect_equal(cmax_row$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
  # An interval to infinity has no end
  aucinf_row <- d_cdisc[d_cdisc$PPTESTCD %in% "AUCIFO", ]
  expect_equal(aucinf_row$PPSTINT, "PT0H")
  expect_equal(aucinf_row$PPENINT, NA_character_)
  expect_equal(aucinf_row$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
  expect_true(all(is.na(d_cdisc$PPENINT[is.infinite(d_cdisc$end)])))
  expect_true(all(!is.na(d_cdisc$PPSTINT)))
})

test_that("CDISC interval reference: the dose that starts the interval, not the first dose", {
  o_data <-
    PKNCAdata(
      PKNCAconc(cdisc_multidose_conc(), conc~time|subject),
      PKNCAdose(data.frame(subject = 1, time = c(0, 24, 48), dose = 10), dose~time|subject),
      # A steady-state dosing interval starting at the third dose, and an
      # interval starting between the first and second doses
      intervals = data.frame(start = c(48, 12), end = c(72, 36), cmax = TRUE)
    )
  d_cdisc <- as.data.frame(pk.nca(o_data), out_format = "cdisc")
  steady_state <- d_cdisc[d_cdisc$start == 48, ]
  expect_equal(steady_state$PPSTINT, "PT0H")
  expect_equal(steady_state$PPENINT, "PT24H")
  expect_equal(steady_state$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
  # Between doses, the reference is the last dose before the start (at 0)
  between <- d_cdisc[d_cdisc$start == 12, ]
  expect_equal(between$PPSTINT, "PT12H")
  expect_equal(between$PPENINT, "PT36H")
  expect_equal(between$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
})

test_that("CDISC interval reference: excluded doses and intervals before the first dose", {
  d_conc <- data.frame(subject = 1, time = c(-2, -1, 0, 1, 2, 24, 25, 26), conc = c(0, 0, 0, 5, 4, 1, 6, 5))
  # The dose at 24 was not given, so the interval starting at 24 is still
  # relative to the dose at 0
  d_dose <- data.frame(subject = 1, time = c(0, 24), dose = 10, excl = c(NA, "Not given"))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(d_dose, dose~time|subject, exclude = "excl"),
      intervals = data.frame(start = c(-2, 24), end = c(-1, 26), cmax = TRUE)
    )
  d_cdisc <- as.data.frame(pk.nca(o_data), out_format = "cdisc")
  after_excluded <- d_cdisc[d_cdisc$start == 24, ]
  expect_equal(after_excluded$PPSTINT, "PT24H")
  expect_equal(after_excluded$PPENINT, "PT26H")
  expect_equal(after_excluded$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
  # A subject with doses, but none at or before the interval start, has no
  # reference
  before_dosing <- d_cdisc[d_cdisc$start == -2, ]
  expect_equal(before_dosing$PPSTINT, NA_character_)
  expect_equal(before_dosing$PPENINT, NA_character_)
  expect_equal(before_dosing$PPTPTREF, NA_character_)
})

test_that("CDISC interval reference: a subject without doses uses its first observation", {
  # Subject 2 has no dose; its first sample is at 0.5 hours, so an interval
  # starting at 0 starts half an hour before its reference
  d_conc <-
    data.frame(
      subject = rep(1:2, each = 4),
      time = c(0, 1, 2, 4, 0.5, 1, 2, 4),
      conc = c(0, 5, 4, 3, 1, 5, 4, 3)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(data.frame(subject = 1, time = 0, dose = 10), dose~time|subject),
      intervals = data.frame(start = 0, end = 4, cmax = TRUE)
    )
  d_cdisc <- as.data.frame(suppressWarnings(pk.nca(o_data)), out_format = "cdisc")
  expect_equal(d_cdisc$PPTPTREF, c("LAST DOSE PRIOR TO INTERVAL", "FIRST OBSERVATION"))
  expect_equal(d_cdisc$PPSTINT, c("PT0H", "-PT0.5H"))
  expect_equal(d_cdisc$PPENINT, c("PT4H", "PT3.5H"))
  # The first included observation, not an excluded earlier one
  d_conc$excl <- c(rep(NA, 4), "Bad sample", NA, NA, NA)
  o_data_excl <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, exclude = "excl"),
      PKNCAdose(data.frame(subject = 1, time = 0, dose = 10), dose~time|subject),
      intervals = data.frame(start = 0, end = 4, cmax = TRUE)
    )
  d_cdisc_excl <- as.data.frame(suppressWarnings(pk.nca(o_data_excl)), out_format = "cdisc")
  expect_equal(d_cdisc_excl$PPSTINT, c("PT0H", "-PT1H"))
})

test_that("CDISC interval reference: subjects share the doses of a group without the subject", {
  # Numeric times allow a dose formula without the subject (every subject of
  # the treatment gets the doses of the treatment), unlike date-time
  # references
  d_conc <-
    data.frame(
      trt = "A", subject = rep(1:2, each = 5),
      time = rep(c(24, 25, 26, 36, 48), 2), conc = rep(c(1, 6, 5, 3, 1.5), 2)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|trt+subject),
      PKNCAdose(data.frame(trt = "A", time = c(0, 24), dose = 10), dose~time|trt),
      intervals = data.frame(start = 24, end = 48, cmax = TRUE)
    )
  d_cdisc <- as.data.frame(pk.nca(o_data), out_format = "cdisc")
  expect_equal(d_cdisc$subject, 1:2)
  expect_equal(d_cdisc$PPSTINT, c("PT0H", "PT0H"))
  expect_equal(d_cdisc$PPENINT, c("PT24H", "PT24H"))
})

test_that("CDISC interval reference: sparse data use the doses of each group", {
  d_sparse <-
    data.frame(
      id = rep(1:8, 2), trt = rep(c("A", "B"), each = 8),
      time = rep(rep(c(0, 1, 2, 4), each = 2), 2) + rep(c(0, 24), each = 8),
      conc = rep(c(0, 0, 2, 3, 1, 1.5, 0.4, 0.6), 2)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_sparse, conc~time|trt+id, sparse = TRUE),
      PKNCAdose(data.frame(trt = c("A", "B"), time = c(0, 24), dose = 10), dose~time|trt),
      intervals = data.frame(trt = c("A", "B"), start = c(0, 24), end = c(4, 28), auclast = TRUE)
    )
  d_cdisc <- as.data.frame(suppressMessages(pk.nca(o_data)), out_format = "cdisc")
  # Treatment B is dosed at 24, so its interval from 24 to 28 is 0 to 4 hours
  # after its own dose
  expect_equal(
    unique(d_cdisc[, c("trt", "PPSTINT", "PPENINT", "PPTPTREF")]),
    data.frame(
      trt = c("A", "B"), PPSTINT = "PT0H", PPENINT = "PT4H",
      PPTPTREF = "LAST DOSE PRIOR TO INTERVAL"
    ),
    ignore_attr = TRUE
  )
})

test_that("CDISC interval reference: PPRFTDTC is the date-time of the reference of each row", {
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_multi <- cdisc_multidose_conc()
  d_multi <- d_multi[d_multi$time <= 48, ]
  # Subject 2 has no dose; its first sample is at 09:00
  d_conc <-
    rbind(
      data.frame(subject = 1, time = t0 + d_multi$time * 3600, conc = d_multi$conc),
      data.frame(subject = 2, time = t0 + c(1, 2, 3, 5) * 3600, conc = c(1, 5, 4, 3))
    )
  d_dose <- data.frame(subject = 1, time = t0 + c(0, 24) * 3600, dose = 10)
  o_data <-
    PKNCAdata(
      # Date-time input without units is converted to hours
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(d_dose, dose~time|subject),
      intervals =
        data.frame(subject = c(1, 1, 1, 2), start = c(0, 24, 12, 0), end = c(24, 48, 36, 4), cmax = TRUE)
    )
  expect_warning(
    o_nca <- pk.nca(o_data),
    class = "pknca_warning_datetime_first_conc_reference"
  )
  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(
    d_cdisc[, c("subject", "start", "PPSTINT", "PPENINT", "PPTPTREF", "PPRFTDTC")],
    data.frame(
      subject = c(1, 1, 1, 2),
      start = c(0, 24, 12, 0),
      PPSTINT = c("PT0H", "PT0H", "PT12H", "PT0H"),
      PPENINT = c("PT24H", "PT24H", "PT36H", "PT4H"),
      PPTPTREF = c(rep("LAST DOSE PRIOR TO INTERVAL", 3), "FIRST OBSERVATION"),
      # The second dosing interval is relative to the second dose, a day after
      # the first; the subject without doses is relative to its first sample
      PPRFTDTC =
        c("2024-03-01T08:00:00", "2024-03-02T08:00:00", "2024-03-01T08:00:00", "2024-03-01T09:00:00")
    ),
    ignore_attr = TRUE
  )
  # The reference type agrees with the date-time reference of each subject
  expect_equal(
    o_nca$data$time_reference$time_reference_type,
    c("first_dose", "first_conc")
  )
})

test_that("CDISC interval reference: column order", {
  d_conc <- data.frame(subject = 1, time = 0:4, conc = c(0, 2, 1, 0.5, 0.25))
  d_dose <- data.frame(subject = 1, time = 0, dose = 10)
  o_nca <-
    pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(d_dose, dose~time|subject),
      intervals = data.frame(start = 0, end = 4, cmax = TRUE)
    ))
  expect_equal(
    names(as.data.frame(o_nca, out_format = "cdisc")),
    c(
      "subject", "start", "end", "pknca_parameter", "PPTESTCD", "PPTEST",
      "PPORRES", "PPANMETH", "exclude", "PPSTINT", "PPENINT", "PPTPTREF", "PPGRPID"
    )
  )
  # With date-time input, PPRFTDTC follows PPTPTREF, and PPGRPID is last
  t0 <- as.POSIXct("2024-03-01 08:00:00", tz = "UTC")
  d_conc$time <- t0 + d_conc$time * 3600
  d_dose$time <- t0
  o_nca_dt <-
    pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject),
      PKNCAdose(d_dose, dose~time|subject),
      intervals = data.frame(start = 0, end = 4, cmax = TRUE)
    ))
  expect_equal(
    names(as.data.frame(o_nca_dt, out_format = "cdisc")),
    c(
      "subject", "start", "end", "pknca_parameter", "PPTESTCD", "PPTEST",
      "PPORRES", "PPANMETH", "exclude", "PPSTINT", "PPENINT", "PPTPTREF",
      "PPRFTDTC", "PPGRPID"
    )
  )
})

test_that("CDISC route resolves per interval for multi-route subjects", {
  d_conc <- data.frame(
    Subject = rep(1:2, each = 6),
    time = rep(c(0, 1, 2, 24, 25, 26), 2),
    conc = c(0, 5, 3, 0, 6, 2, 0, 4, 2, 0, 0, 0) + 0.1
  )
  d_dose <- data.frame(
    Subject = c(1, 1, 2),
    time = c(0, 24, 0),
    dose = 100,
    route = c("intravascular", "extravascular", "extravascular")
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject, route = "route"),
    intervals = data.frame(
      start = c(0, 24),
      end = c(24, 48),
      cmax = TRUE,
      auclast = TRUE,
      cl.last = TRUE,
      vz.obs = FALSE,
      half.life = FALSE
    )
  )
  o_nca <- pk.nca(o_data)
  res_df <- as.data.frame(o_nca)
  routes <- pknca_cdisc_get_route(res_df, o_nca)

  expect_equal(nrow(res_df), 12L)
  expect_equal(length(routes), nrow(res_df))
  expect_equal(
    routes,
    c(rep("intravascular", 3L), rep("extravascular", 9L))
  )

  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(
    d_cdisc[, c("Subject", "start", "end", "pknca_parameter", "PPTESTCD")],
    data.frame(
      Subject = rep(c(1, 2), each = 6L),
      start = rep(c(0, 24, 0, 24), each = 3L),
      end = rep(c(24, 48, 24, 48), each = 3L),
      pknca_parameter = rep(c("auclast", "cmax", "cl.last"), 4L),
      PPTESTCD = c(
        "AUCLST", "CMAX", "CLLST",
        "AUCLST", "CMAX", "CLFLST",
        "AUCLST", "CMAX", "CLFLST",
        "AUCLST", "CMAX", "CLFLST"
      )
    ),
    ignore_attr = TRUE
  )
  expect_equal(
    d_cdisc$PPSTINT,
    c(rep("PT0H", 9L), rep("PT24H", 3L))
  )
  expect_equal(
    d_cdisc$PPENINT,
    c(rep("PT24H", 9L), rep("PT48H", 3L))
  )
})

test_that("CDISC route ignores excluded doses", {
  d_conc <- data.frame(
    Subject = rep(1, 6),
    time = c(0, 1, 2, 24, 25, 26),
    conc = c(0, 5, 3, 0, 6, 2) + 0.1
  )
  d_dose <- data.frame(
    Subject = c(1, 1),
    time = c(0, 24),
    dose = 100,
    route = c("extravascular", "intravascular"),
    excl = c(NA, "Not given")
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject, route = "route", exclude = "excl"),
    intervals = data.frame(start = c(0, 24), end = c(24, 48), cl.last = TRUE)
  )
  o_nca <- pk.nca(o_data)
  res_df <- as.data.frame(o_nca)
  routes <- pknca_cdisc_get_route(res_df, o_nca)

  expect_equal(routes, rep("extravascular", nrow(res_df)))
  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(
    d_cdisc$PPTESTCD[d_cdisc$pknca_parameter == "cl.last"],
    c("CLFLST", "CLFLST")
  )
  expect_equal(
    d_cdisc$PPSTINT[d_cdisc$pknca_parameter == "cl.last"],
    c("PT0H", "PT24H")
  )

  # When the only IV dose is excluded, the route falls back to extravascular
  d_dose_all_excl <- data.frame(
    Subject = 1,
    time = 0,
    dose = 100,
    route = "intravascular",
    excl = "Missed dose"
  )
  o_data_all_excl <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(
      d_dose_all_excl,
      dose ~ time | Subject,
      route = "route",
      exclude = "excl"
    ),
    intervals = data.frame(start = 0, end = 24, cl.last = TRUE)
  )
  o_nca_all_excl <- suppressWarnings(pk.nca(o_data_all_excl))
  expect_equal(
    pknca_cdisc_get_route(as.data.frame(o_nca_all_excl), o_nca_all_excl),
    rep("extravascular", nrow(as.data.frame(o_nca_all_excl)))
  )
  d_cdisc_all_excl <- as.data.frame(o_nca_all_excl, out_format = "cdisc")
  expect_equal(
    d_cdisc_all_excl$PPTESTCD[d_cdisc_all_excl$pknca_parameter == "cl.last"],
    "CLFLST"
  )
  expect_equal(
    d_cdisc_all_excl$PPTPTREF,
    rep("FIRST OBSERVATION", nrow(d_cdisc_all_excl))
  )
})

test_that("CDISC route and interval reference preserve non-syntactic group names", {
  d_conc <- data.frame(
    "my group" = rep(1:2, each = 6),
    time = rep(c(0, 1, 2, 24, 25, 26), 2),
    conc = c(0, 5, 3, 0, 6, 2, 0, 4, 2, 0, 0, 0) + 0.1,
    check.names = FALSE
  )
  d_dose <- data.frame(
    "my group" = c(1, 1, 2),
    time = c(0, 24, 0),
    dose = 100,
    route = c("intravascular", "extravascular", "extravascular"),
    check.names = FALSE
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | `my group`),
    PKNCAdose(d_dose, dose ~ time | `my group`, route = "route"),
    intervals = data.frame(start = c(0, 24), end = c(24, 48), cl.last = TRUE)
  )
  o_nca <- pk.nca(o_data)
  res_df <- as.data.frame(o_nca)
  routes <- pknca_cdisc_get_route(res_df, o_nca)

  expect_equal(length(routes), nrow(res_df))
  expect_equal(
    routes,
    c(rep("intravascular", 2L), rep("extravascular", 6L))
  )

  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  expect_true("my group" %in% names(d_cdisc))
  cl_rows <- d_cdisc[d_cdisc$pknca_parameter == "cl.last", ]
  expect_equal(cl_rows[["my group"]], c(1, 1, 2, 2))
  expect_equal(cl_rows$start, c(0, 24, 0, 24))
  expect_equal(cl_rows$PPTESTCD, c("CLLST", "CLFLST", "CLFLST", "CLFLST"))
  expect_equal(cl_rows$PPSTINT, c("PT0H", "PT0H", "PT0H", "PT24H"))
  expect_equal(cl_rows$PPENINT, c("PT24H", "PT24H", "PT24H", "PT48H"))
  expect_equal(cl_rows$PPTPTREF, rep("LAST DOSE PRIOR TO INTERVAL", 4L))
})

test_that("CDISC route is unchanged for single-route multi-subject data", {
  d_conc <- data.frame(
    Subject = rep(1:2, each = 4),
    time = rep(0:3, 2),
    conc = c(5, 3, 2, 1, 4, 2.5, 1.5, 0.8)
  )
  d_dose <- data.frame(Subject = 1:2, time = c(0, 0), dose = c(100, 100))

  o_nca_ev <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject, route = "extravascular"),
    intervals = data.frame(start = 0, end = 3, cl.last = TRUE)
  ))
  d_cdisc_ev <- as.data.frame(o_nca_ev, out_format = "cdisc")
  expect_equal(
    d_cdisc_ev$PPTESTCD[d_cdisc_ev$pknca_parameter == "cl.last"],
    c("CLFLST", "CLFLST")
  )

  o_nca_iv <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(
      d_dose,
      dose ~ time | Subject,
      route = "intravascular",
      duration = 0.5
    ),
    intervals = data.frame(start = 0, end = 3, cl.last = TRUE)
  ))
  d_cdisc_iv <- as.data.frame(o_nca_iv, out_format = "cdisc")
  expect_equal(
    d_cdisc_iv$PPTESTCD[d_cdisc_iv$pknca_parameter == "cl.last"],
    c("CLLST", "CLLST")
  )
})

test_that("CDISC route and interval reference handle degenerate and edge-case inputs", {
  d_conc <- data.frame(
    Subject = rep(1, 6),
    time = c(0, 1, 2, 24, 25, 26),
    conc = c(5, 3, 2, 6, 4, 2)
  )
  d_dose <- data.frame(
    Subject = c(1, 1),
    time = c(0, 24),
    dose = 100,
    route = c("intravascular", "extravascular")
  )
  o_nca <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject, route = "route"),
    intervals = data.frame(start = c(0, 24), end = c(24, 48), cl.last = TRUE)
  ))
  res_df <- as.data.frame(o_nca)

  # Empty (0-row) results
  empty_res <- res_df[0, , drop = FALSE]
  expect_equal(pknca_cdisc_get_route(empty_res, o_nca), character(0))
  expect_equal(
    pknca_cdisc_interval_reference(empty_res, o_nca),
    data.frame(time = numeric(0), type = character(0))
  )

  # Single-row results
  one_row <- res_df[1, , drop = FALSE]
  expect_equal(pknca_cdisc_get_route(one_row, o_nca), "intravascular")
  expect_equal(
    pknca_cdisc_interval_reference(one_row, o_nca),
    data.frame(time = 0, type = "dose")
  )

  # NA interval start
  na_start <- one_row
  na_start$start <- NA_real_
  expect_equal(pknca_cdisc_get_route(na_start, o_nca), "extravascular")
  expect_equal(
    pknca_cdisc_interval_reference(na_start, o_nca),
    data.frame(time = NA_real_, type = NA_character_)
  )

  # Ungrouped data (no grouping columns) with multiple doses and routes
  o_nca_ungrp <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time),
    PKNCAdose(d_dose, dose ~ time, route = "route"),
    intervals = data.frame(start = c(0, 24), end = c(24, 48), cl.last = TRUE)
  ))
  d_cdisc_ungrp <- as.data.frame(o_nca_ungrp, out_format = "cdisc")
  cl_ungrp <- d_cdisc_ungrp[d_cdisc_ungrp$pknca_parameter == "cl.last", ]
  expect_equal(cl_ungrp$PPTESTCD, c("CLLST", "CLFLST"))
  expect_equal(cl_ungrp$PPSTINT, c("PT0H", "PT0H"))
  expect_equal(cl_ungrp$PPENINT, c("PT24H", "PT24H"))

  # Dose without a time column resolves per group
  d_conc_notime <- data.frame(
    Subject = rep(1:2, each = 3),
    time = rep(0:2, 2),
    conc = c(5, 3, 1, 4, 2, 1)
  )
  d_dose_notime <- data.frame(
    Subject = 1:2,
    dose = c(100, 100),
    route = c("intravascular", "extravascular")
  )
  o_nca_notime <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_notime, conc ~ time | Subject),
    PKNCAdose(d_dose_notime, dose ~ . | Subject, route = "route"),
    intervals = data.frame(start = 0, end = 2, cl.last = TRUE)
  ))
  d_cdisc_notime <- as.data.frame(o_nca_notime, out_format = "cdisc")
  expect_equal(
    d_cdisc_notime$PPTESTCD[d_cdisc_notime$pknca_parameter == "cl.last"],
    c("CLLST", "CLFLST")
  )

  # Ungrouped data with a dose without a time column
  d_conc_ungrp_notime <- data.frame(time = 0:3, conc = c(5, 3, 2, 1))
  d_dose_ungrp_notime <- data.frame(dose = 100)
  o_nca_ungrp_notime <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_ungrp_notime, conc ~ time),
    PKNCAdose(d_dose_ungrp_notime, dose ~ ., route = "intravascular"),
    intervals = data.frame(start = 0, end = 3, cl.last = TRUE)
  ))
  res_ungrp_notime <- as.data.frame(o_nca_ungrp_notime)
  expect_equal(
    pknca_cdisc_get_route(res_ungrp_notime, o_nca_ungrp_notime),
    rep("intravascular", nrow(res_ungrp_notime))
  )
  d_cdisc_ungrp_notime <- as.data.frame(o_nca_ungrp_notime, out_format = "cdisc")
  expect_equal(
    d_cdisc_ungrp_notime$PPTESTCD[d_cdisc_ungrp_notime$pknca_parameter == "cl.last"],
    "CLLST"
  )
  expect_equal(
    d_cdisc_ungrp_notime$PPTPTREF,
    rep("FIRST OBSERVATION", nrow(d_cdisc_ungrp_notime))
  )

  # Ungrouped data without dose times when all doses are excluded
  o_dose_ungrp_excl <- PKNCAdose(
    data.frame(dose = 100, excl = "Missed"),
    dose ~ .,
    route = "intravascular",
    exclude = "excl"
  )
  o_nca_ungrp_excl <- o_nca_ungrp_notime
  o_nca_ungrp_excl$data$dose <- o_dose_ungrp_excl
  res_ungrp_excl <- as.data.frame(o_nca_ungrp_excl)
  expect_equal(
    pknca_cdisc_get_route(res_ungrp_excl, o_nca_ungrp_excl),
    rep("extravascular", nrow(res_ungrp_excl))
  )
  d_cdisc_ungrp_excl <- as.data.frame(o_nca_ungrp_excl, out_format = "cdisc")
  expect_equal(
    d_cdisc_ungrp_excl$PPTESTCD[d_cdisc_ungrp_excl$pknca_parameter == "cl.last"],
    "CLFLST"
  )
  expect_equal(
    d_cdisc_ungrp_excl$PPTPTREF,
    rep("FIRST OBSERVATION", nrow(d_cdisc_ungrp_excl))
  )
  expect_equal(
    PKNCA:::resolve_interval_governing_doses(
      intervals = res_ungrp_notime,
      o_dose = o_dose_ungrp_excl,
      groups = character(0),
      has_dose_time = FALSE,
      need_route = TRUE
    ),
    data.frame(
      has_dose = rep(FALSE, nrow(res_ungrp_notime)),
      time = rep(NA_real_, nrow(res_ungrp_notime)),
      route = rep("extravascular", nrow(res_ungrp_notime)),
      route_class = rep("extravascular", nrow(res_ungrp_notime)),
      stringsAsFactors = FALSE
    )
  )
  expect_equal(
    PKNCA:::resolve_interval_governing_doses(
      intervals = res_ungrp_notime,
      o_dose = o_dose_ungrp_excl,
      groups = character(0),
      has_dose_time = FALSE,
      need_route = FALSE
    ),
    data.frame(
      has_dose = rep(FALSE, nrow(res_ungrp_notime)),
      time = rep(NA_real_, nrow(res_ungrp_notime)),
      stringsAsFactors = FALSE
    )
  )
})

test_that("CDISC route of an interval with no dose at or before its start comes from its first dose", {
  d_conc <- data.frame(Subject = 1, time = c(0, 1, 2, 4, 8, 12, 24), conc = c(0, 10, 8, 5, 3, 2, 1))
  d_dose <- data.frame(Subject = 1, time = 0.5, dose = 100, route = "intravascular")
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | Subject),
      PKNCAdose(d_dose, dose ~ time | Subject, route = "route"),
      intervals = data.frame(start = 0, end = 24, cl.last = TRUE, auclast = TRUE)
    )
  o_result <- suppressWarnings(pk.nca(o_data))
  d_cdisc <- as.data.frame(o_result, out_format = "cdisc")
  expect_equal(d_cdisc$PPTESTCD[d_cdisc$pknca_parameter == "cl.last"], "CLLST")
})

test_that("CDISC governing dose applies the continuous-infusion rule using interval last sample time", {
  d_conc <- data.frame(
    Subject = 1,
    time = c(0, 1, 2, 4, 8, 24),
    conc = c(0, 2, 4, 6, 8, 10)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  ivl <- data.frame(start = 0, end = Inf, cl.last = TRUE)

  # 24 h infusion sampled to 24 h -> iv_continuous_infusion
  o_dose_cont <- PKNCAdose(
    data.frame(Subject = 1, time = 0, dose = 100),
    dose ~ time | Subject,
    route = "intravascular",
    duration = 24
  )
  o_nca_cont <- pk.nca(PKNCAdata(o_conc, o_dose_cont, intervals = ivl))
  res_cont <- as.data.frame(o_nca_cont)
  gov_cont <- PKNCA:::resolve_interval_governing_doses(
    intervals = res_cont,
    o_dose = o_dose_cont,
    groups = "Subject",
    has_dose_time = TRUE,
    o_conc = o_conc
  )
  expect_equal(gov_cont$route_class, rep("iv_continuous_infusion", nrow(res_cont)))
  expect_equal(gov_cont$route, rep("intravascular", nrow(res_cont)))
  expect_equal(pknca_cdisc_get_route(res_cont, o_nca_cont), rep("intravascular", nrow(res_cont)))
  d_cdisc_cont <- as.data.frame(o_nca_cont, out_format = "cdisc")
  expect_equal(d_cdisc_cont$PPTESTCD[d_cdisc_cont$pknca_parameter == "cl.last"], "CLLST")

  # 1 h infusion sampled to 24 h -> iv_infusion
  o_dose_inf <- PKNCAdose(
    data.frame(Subject = 1, time = 0, dose = 100),
    dose ~ time | Subject,
    route = "intravascular",
    duration = 1
  )
  o_nca_inf <- pk.nca(PKNCAdata(o_conc, o_dose_inf, intervals = ivl))
  res_inf <- as.data.frame(o_nca_inf)
  gov_inf <- PKNCA:::resolve_interval_governing_doses(
    intervals = res_inf,
    o_dose = o_dose_inf,
    groups = "Subject",
    has_dose_time = TRUE,
    o_conc = o_conc
  )
  expect_equal(gov_inf$route_class, rep("iv_infusion", nrow(res_inf)))
  expect_equal(gov_inf$route, rep("intravascular", nrow(res_inf)))

  # Two subjects sharing a treatment-level 24 h infusion, sampled to 12 h vs 48 h
  d_conc_2 <- data.frame(
    Trt = "A",
    Subject = c(rep(1, 4), rep(2, 5)),
    time = c(0, 4, 8, 12, 0, 4, 12, 24, 48),
    conc = c(0, 2, 4, 6, 0, 2, 6, 10, 3)
  )
  o_conc_2 <- PKNCAconc(d_conc_2, conc ~ time | Trt + Subject)
  o_dose_2 <- PKNCAdose(
    data.frame(Trt = "A", time = 0, dose = 100),
    dose ~ time | Trt,
    route = "intravascular",
    duration = 24
  )
  o_nca_2 <- pk.nca(PKNCAdata(o_conc_2, o_dose_2, intervals = ivl))
  res_2 <- as.data.frame(o_nca_2)
  gov_2 <- PKNCA:::resolve_interval_governing_doses(
    intervals = res_2,
    o_dose = o_dose_2,
    groups = "Trt",
    has_dose_time = TRUE,
    o_conc = o_conc_2
  )
  expect_equal(
    gov_2$route_class[res_2$PPTESTCD == "cl.last"],
    c("iv_continuous_infusion", "iv_infusion")
  )

  # Empty results preserve route_class column
  gov_empty <- PKNCA:::resolve_interval_governing_doses(
    intervals = res_cont[0, , drop = FALSE],
    o_dose = o_dose_cont,
    groups = "Subject",
    has_dose_time = TRUE,
    o_conc = o_conc
  )
  expect_equal(gov_empty$route_class, character(0))
})

test_that("CDISC route resolves ungrouped timeless doses for IV and EV routes", {
  d_conc <- data.frame(conc = c(10, 8, 5, 2), time = c(0, 1, 2, 4))
  d_dose <- data.frame(dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time)
  ivl <- data.frame(start = 0, end = Inf, cl.last = TRUE)

  o_dose_iv <- PKNCAdose(d_dose, dose ~ ., route = "intravascular")
  o_res_iv <- pk.nca(PKNCAdata(o_conc, o_dose_iv, intervals = ivl))
  d_cdisc_iv <- as.data.frame(o_res_iv, out_format = "cdisc")
  cl_iv <- d_cdisc_iv[d_cdisc_iv$pknca_parameter == "cl.last", ]
  expect_equal(cl_iv$PPTESTCD, "CLLST")
  expect_equal(cl_iv$PPTEST, "CL (based on AUClast)")
  expect_equal(cl_iv$PPSTINT, "PT0H")
  expect_equal(cl_iv$PPENINT, NA_character_)
  expect_equal(cl_iv$PPTPTREF, "FIRST OBSERVATION")

  o_dose_ev <- PKNCAdose(d_dose, dose ~ ., route = "extravascular")
  o_res_ev <- pk.nca(PKNCAdata(o_conc, o_dose_ev, intervals = ivl))
  d_cdisc_ev <- as.data.frame(o_res_ev, out_format = "cdisc")
  cl_ev <- d_cdisc_ev[d_cdisc_ev$pknca_parameter == "cl.last", ]
  expect_equal(cl_ev$PPTESTCD, "CLFLST")
  expect_equal(cl_ev$PPTEST, "CL by F (based on AUClast)")

  # Direct ungrouped timeless lookup without route or with excluded dose
  res_df <- as.data.frame(o_res_iv)
  gov_no_route <- PKNCA:::resolve_interval_governing_doses(
    intervals = res_df,
    o_dose = o_dose_iv,
    groups = character(0),
    has_dose_time = FALSE,
    need_route = FALSE
  )
  expect_equal(
    gov_no_route,
    data.frame(
      has_dose = rep(TRUE, nrow(res_df)),
      time = rep(NA_real_, nrow(res_df)),
      stringsAsFactors = FALSE
    )
  )

  o_dose_excl <- PKNCAdose(
    data.frame(dose = 100, excl = "dropped"),
    dose ~ .,
    route = "intravascular",
    exclude = "excl"
  )
  gov_excl <- PKNCA:::resolve_interval_governing_doses(
    intervals = res_df,
    o_dose = o_dose_excl,
    groups = character(0),
    has_dose_time = FALSE
  )
  expect_equal(gov_excl$has_dose, rep(FALSE, nrow(res_df)))
  expect_equal(gov_excl$route, rep("extravascular", nrow(res_df)))
  expect_equal(gov_excl$route_class, rep("extravascular", nrow(res_df)))
})

test_that("resolve_interval_governing_doses handles NULL o_conc and absent duration", {
  d_dose <- data.frame(
    Subject = 1:2,
    time = 0,
    dose = 100,
    route = c("intravascular", "extravascular"),
    dur = c(24, 0)
  )
  o_dose_inf <- PKNCAdose(
    d_dose, dose ~ time | Subject,
    route = "route", duration = "dur"
  )
  ret <- data.frame(
    Subject = 1:2,
    start = 0,
    end = 24,
    PPTESTCD = "cl.last",
    PPORRES = c(1, 2)
  )

  # Without o_conc, a 24 h IV infusion is classified as iv_infusion rather than
  # iv_continuous_infusion because last_sample_time is NULL
  gov_no_conc <- PKNCA:::resolve_interval_governing_doses(
    intervals = ret,
    o_dose = o_dose_inf,
    groups = "Subject",
    has_dose_time = TRUE,
    o_conc = NULL
  )
  expect_equal(gov_no_conc$has_dose, c(TRUE, TRUE))
  expect_equal(gov_no_conc$time, c(0, 0))
  expect_equal(gov_no_conc$route, c("intravascular", "extravascular"))
  expect_equal(gov_no_conc$route_class, c("iv_infusion", "extravascular"))

  # With has_dose_time = TRUE and no duration column, IV defaults to bolus
  o_dose_nodur <- dplyr::mutate(
    PKNCAdose(d_dose, dose ~ time | Subject, route = "route"),
    duration = NULL
  )
  gov_no_dur_timed <- PKNCA:::resolve_interval_governing_doses(
    intervals = ret,
    o_dose = o_dose_nodur,
    groups = "Subject",
    has_dose_time = TRUE,
    o_conc = NULL
  )
  expect_equal(gov_no_dur_timed$route, c("intravascular", "extravascular"))
  expect_equal(gov_no_dur_timed$route_class, c("iv_bolus", "extravascular"))

  # With has_dose_time = FALSE and no duration column, IV defaults to bolus
  o_dose_notime <- dplyr::mutate(
    PKNCAdose(
      d_dose[, c("Subject", "dose", "route")],
      dose ~ . | Subject,
      route = "route"
    ),
    duration = NULL
  )
  gov_no_dur_untimed <- PKNCA:::resolve_interval_governing_doses(
    intervals = ret,
    o_dose = o_dose_notime,
    groups = "Subject",
    has_dose_time = FALSE
  )
  expect_equal(gov_no_dur_untimed$has_dose, c(TRUE, TRUE))
  expect_equal(gov_no_dur_untimed$time, c(NA_real_, NA_real_))
  expect_equal(gov_no_dur_untimed$route, c("intravascular", "extravascular"))
  expect_equal(gov_no_dur_untimed$route_class, c("iv_bolus", "extravascular"))
})

test_that("resolve_interval_governing_doses handles unconverted POSIXct/difftime, sparse IV bolus, and time rounding", {
  # Unconverted POSIXct concentration/dose times + difftime duration with
  # relative numeric interval [0, 4]
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")
  d_conc_dt <- data.frame(
    Subject = 1,
    time = t0 + c(0, 1, 2, 4) * 3600,
    conc = c(0, 10, 20, 30)
  )
  d_dose_dt <- data.frame(
    Subject = 1,
    time = t0,
    dose = 100,
    dur = as.difftime(240, units = "mins")
  )
  o_conc_dt <- PKNCAconc(d_conc_dt, conc ~ time | Subject)
  o_dose_dt <- PKNCAdose(
    d_dose_dt, dose ~ time | Subject,
    route = "intravascular", duration = "dur"
  )
  gov_dt <- PKNCA:::resolve_interval_governing_doses(
    intervals = data.frame(
      Subject = 1, start = 0, end = 4, PPTESTCD = "cl.last", PPORRES = 1
    ),
    o_dose = o_dose_dt,
    groups = "Subject",
    has_dose_time = TRUE,
    o_conc = o_conc_dt
  )
  expect_equal(gov_dt$has_dose, TRUE)
  expect_equal(gov_dt$time, 0)
  expect_equal(gov_dt$route, "intravascular")
  expect_equal(gov_dt$route_class, "iv_continuous_infusion")

  # Sparse IV bolus with per-subject dose rows keeps route_class == "iv_bolus"
  d_conc_sp <- data.frame(
    Trt = "A",
    ID = c(1, 1, 2, 2, 3, 3),
    time = c(0.5, 4, 1, 8, 2, 24),
    conc = c(90, 40, 80, 20, 60, 5)
  )
  d_dose_sp <- data.frame(Trt = "A", ID = 1:3, time = 0, dose = 100)
  o_conc_sp <- PKNCAconc(d_conc_sp, conc ~ time | Trt + ID, sparse = TRUE)
  o_dose_sp <- PKNCAdose(
    d_dose_sp, dose ~ time | Trt + ID,
    route = "intravascular", duration = 0
  )
  gov_sp <- PKNCA:::resolve_interval_governing_doses(
    intervals = data.frame(
      Trt = "A", start = 0, end = 24, PPTESTCD = "cl.iv.last", PPORRES = 1
    ),
    o_dose = o_dose_sp,
    groups = "Trt",
    has_dose_time = TRUE,
    o_conc = o_conc_sp
  )
  expect_equal(gov_sp$has_dose, TRUE)
  expect_equal(gov_sp$time, 0)
  expect_equal(gov_sp$route, "intravascular")
  expect_equal(gov_sp$route_class, "iv_bolus")

  # Floating-point rounding noise at interval start (0.1 + 0.2 vs 0.3)
  o_dose_rnd <- PKNCAdose(
    data.frame(
      Subject = c(1, 1),
      time = c(0, 0.1 + 0.2),
      dose = c(100, 100),
      route = c("extravascular", "intravascular")
    ),
    dose ~ time | Subject,
    route = "route"
  )
  gov_rnd <- PKNCA:::resolve_interval_governing_doses(
    intervals = data.frame(
      Subject = 1, start = 0.3, end = 1, PPTESTCD = "cl.last", PPORRES = 1
    ),
    o_dose = o_dose_rnd,
    groups = "Subject",
    has_dose_time = TRUE
  )
  expect_equal(gov_rnd$has_dose, TRUE)
  expect_equal(gov_rnd$time, 0.1 + 0.2)
  expect_equal(gov_rnd$route, "intravascular")
  expect_equal(gov_rnd$route_class, "iv_bolus")

  # End-to-end sparse date-time + difftime CDISC route and reference time
  d_conc_sp_dt <- d_conc_sp
  d_conc_sp_dt$time <- t0 + d_conc_sp_dt$time * 3600
  d_dose_sp_dt <- d_dose_sp
  d_dose_sp_dt$time <- t0
  d_dose_sp_dt$dur <- as.difftime(0, units = "mins")
  o_data_sp_dt <- PKNCAdata(
    PKNCAconc(d_conc_sp_dt, conc ~ time | Trt + ID, sparse = TRUE),
    PKNCAdose(
      d_dose_sp_dt, dose ~ time | Trt + ID,
      route = "intravascular", duration = "dur"
    ),
    intervals = data.frame(
      Trt = "A", start = t0, end = t0 + 24 * 3600,
      cl.last = TRUE, auclast = TRUE
    ),
    impute = "start_conc0"
  )
  o_res_sp_dt <- suppressMessages(pk.nca(o_data_sp_dt))
  d_cdisc_sp_dt <- as.data.frame(o_res_sp_dt, out_format = "cdisc")
  cl_row <- d_cdisc_sp_dt[d_cdisc_sp_dt$pknca_parameter == "cl.last", ]
  expect_equal(cl_row$PPTESTCD, "CLLST")
  expect_equal(cl_row$PPSTINT, "PT0H")
  expect_equal(cl_row$PPENINT, "PT24H")
  expect_equal(cl_row$PPTPTREF, "LAST DOSE PRIOR TO INTERVAL")
  expect_equal(cl_row$PPRFTDTC, "2025-01-01T08:00:00")
})

test_that("as.data.frame() handles zero-row PKNCAresults across formats for dense and sparse data with and without units", {
  d_conc <- data.frame(trt = "A", ID = c(1, 1), time = c(10, 12), conc = c(5, 2))
  d_int <- data.frame(start = 0, end = 5, cmax = TRUE, auclast = TRUE)

  o_dense_no_u <- PKNCAdata(PKNCAconc(d_conc, conc ~ time | trt + ID), intervals = d_int)
  o_dense_u <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | trt + ID, concu = "ng/mL", timeu = "hr"),
    intervals = d_int
  )
  u_conv <- pknca_units_table(
    concu = "ng/mL",
    timeu = "hr",
    conversions = data.frame(
      PPORRESU = "ng/mL",
      PPSTRESU = "ug/L",
      conversion_factor = 1
    )
  )
  o_dense_pref <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | trt + ID),
    intervals = d_int,
    units = u_conv
  )

  r_dense_no_u <- suppressWarnings(pk_nca_run(o_dense_no_u))
  r_dense_u <- suppressWarnings(pk_nca_run(o_dense_u))
  r_dense_pref <- suppressWarnings(pk_nca_run(o_dense_pref))

  # Long format
  expect_identical(nrow(as.data.frame(r_dense_no_u, out_format = "long")), 0L)
  expect_identical(
    names(as.data.frame(r_dense_no_u, out_format = "long")),
    c("trt", "ID", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude")
  )
  expect_identical(
    names(as.data.frame(r_dense_u, out_format = "long")),
    c("trt", "ID", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude", "PPORRESU")
  )
  expect_identical(
    names(as.data.frame(r_dense_pref, out_format = "long")),
    c(
      "trt", "ID", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH",
      "exclude", "PPORRESU", "PPSTRESU", "PPSTRES"
    )
  )

  # Wide format matches across no-units, units, and preferred units
  w_no_u <- as.data.frame(r_dense_no_u, out_format = "wide")
  w_u <- as.data.frame(r_dense_u, out_format = "wide")
  w_pref <- as.data.frame(r_dense_pref, out_format = "wide")
  expect_identical(nrow(w_no_u), 0L)
  expect_identical(names(w_no_u), c("trt", "ID", "start", "end", "exclude"))
  expect_identical(w_u, w_no_u)
  expect_identical(w_pref, w_no_u)

  # CDISC format (including filter_requested and filter_excluded)
  c_no_u <- as.data.frame(
    r_dense_no_u,
    out_format = "cdisc",
    filter_requested = TRUE,
    filter_excluded = TRUE
  )
  c_u <- as.data.frame(
    r_dense_u,
    out_format = "cdisc",
    filter_requested = TRUE,
    filter_excluded = TRUE
  )
  c_pref <- as.data.frame(r_dense_pref, out_format = "cdisc")
  expect_identical(nrow(c_no_u), 0L)
  expect_identical(nrow(c_u), 0L)
  expect_identical(nrow(c_pref), 0L)
  expect_identical(
    names(c_no_u),
    c(
      "trt", "ID", "start", "end", "pknca_parameter", "PPTESTCD", "PPTEST",
      "PPORRES", "PPANMETH", "exclude", "PPSTINT", "PPENINT", "PPTPTREF",
      "PPGRPID"
    )
  )
  expect_identical(
    names(c_u),
    c(
      "trt", "ID", "start", "end", "pknca_parameter", "PPTESTCD", "PPTEST",
      "PPORRES", "PPANMETH", "exclude", "PPORRESU", "PPSTINT", "PPENINT",
      "PPTPTREF", "PPGRPID"
    )
  )
  expect_identical(
    names(c_pref),
    c(
      "trt", "ID", "start", "end", "pknca_parameter", "PPTESTCD", "PPTEST",
      "PPORRES", "PPANMETH", "exclude", "PPORRESU", "PPSTRESU", "PPSTRES",
      "PPSTINT", "PPENINT", "PPTPTREF", "PPGRPID"
    )
  )

  # Sparse zero-row results in all three formats with and without units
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
  expect_identical(
    names(as.data.frame(r_sp_no_u, out_format = "long")),
    c("trt", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude")
  )
  expect_identical(
    names(as.data.frame(r_sp_u, out_format = "long")),
    c("trt", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude", "PPORRESU")
  )
  expect_identical(
    as.data.frame(r_sp_u, out_format = "wide"),
    as.data.frame(r_sp_no_u, out_format = "wide")
  )
  expect_identical(
    names(as.data.frame(r_sp_u, out_format = "wide")),
    c("trt", "start", "end", "exclude")
  )
  expect_identical(
    names(as.data.frame(r_sp_u, out_format = "cdisc")),
    c(
      "trt", "start", "end", "pknca_parameter", "PPTESTCD", "PPTEST",
      "PPORRES", "PPANMETH", "exclude", "PPORRESU", "PPSTINT", "PPENINT",
      "PPTPTREF", "PPGRPID"
    )
  )

  # Direct PKNCAresults(data.frame(), o_data) initializes the same 0-row schema
  r_direct <- PKNCAresults(data.frame(), data = o_dense_u)
  expect_identical(nrow(r_direct$result), 0L)
  expect_identical(names(r_direct$result), names(r_dense_u$result))
  expect_identical(r_direct$result, r_dense_u$result)

  # Direct PKNCAresults() with an already-typed 0-row result keeps its schema
  r_typed <- PKNCAresults(
    r_dense_no_u$result,
    data = o_dense_u,
    exclude = "exclude"
  )
  expect_identical(nrow(r_typed$result), 0L)
  expect_identical(r_typed$result, r_dense_u$result)

  # frac_unbound zero-row CDISC output has character(0) PPCAT
  d_fu <- d_conc
  d_fu$fu <- 0.5
  r_fu <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_fu, conc ~ time | trt + ID, frac_unbound = "fu", concu = "ng/mL", timeu = "hr"),
    intervals = d_int
  )))
  c_fu <- as.data.frame(r_fu, out_format = "cdisc")
  expect_identical(nrow(c_fu), 0L)
  expect_identical(c_fu$PPCAT, character(0))

  # frac_unbound non-empty CDISC output maps total and unbound to PPCAT
  d_fu_ne <- data.frame(
    trt = "A", ID = c(1, 1, 1), time = c(0, 1, 2), conc = c(0, 5, 2), fu = 0.5
  )
  r_fu_ne <- pk.nca(PKNCAdata(
    PKNCAconc(d_fu_ne, conc ~ time | trt + ID, frac_unbound = "fu"),
    intervals = d_int
  ))
  c_fu_ne <- as.data.frame(r_fu_ne, out_format = "cdisc")
  expect_identical(
    unique(c_fu_ne$PPCAT[c_fu_ne$frac_unbound == "total concentration"]),
    "TOTAL CONCENTRATION"
  )
  expect_identical(
    unique(c_fu_ne$PPCAT[c_fu_ne$frac_unbound == "unbound concentration"]),
    "UNBOUND CONCENTRATION"
  )
})

test_that("CDISC route and time-point reference match mixed integer and double subjects", {
  pairs <- list(
    list(conc = c(100000L, 200000L), dose = c(100000, 200000)),
    list(conc = c(100000, 200000), dose = c(100000L, 200000L))
  )
  for (pair in pairs) {
    # IV bolus: route resolves to intravascular ("CLO") and reference to dose
    d_conc <- data.frame(
      subject = rep(pair$conc, each = 5L),
      time = rep(c(1, 2, 4, 6, 8), 2L),
      conc = rep(c(10, 8, 4, 2, 1), 2L)
    )
    d_dose <- data.frame(
      subject = pair$dose,
      time = 0,
      dose = 100,
      route = "intravascular",
      duration = 0
    )
    res <- suppressMessages(suppressWarnings(pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject, route = "route", duration = "duration"),
      intervals = data.frame(start = 0, end = Inf, cl.inf.obs = TRUE, cmax = TRUE)
    ))))
    d_cdisc <- as.data.frame(res, out_format = "cdisc")
    cl_rows <- d_cdisc[d_cdisc$pknca_parameter == "cl.inf.obs", , drop = FALSE]
    expect_identical(cl_rows$PPTESTCD, c("CLO", "CLO"))
    expect_identical(cl_rows$PPSTINT, c("PT0H", "PT0H"))
    expect_identical(
      cl_rows$PPTPTREF,
      c("LAST DOSE PRIOR TO INTERVAL", "LAST DOSE PRIOR TO INTERVAL")
    )
    expect_identical(cl_rows$PPGRPID, c("I01", "I01"))

    # Continuous infusion: concentration times match results to detect continuous infusion
    d_conc_ci <- data.frame(
      subject = rep(pair$conc, each = 3L),
      time = rep(c(0, 2, 4), 2L),
      conc = rep(c(0, 5, 10), 2L)
    )
    d_dose_ci <- data.frame(
      subject = pair$dose,
      time = 0,
      dose = 100,
      route = "intravascular",
      duration = 4
    )
    res_ci <- suppressMessages(pk.nca(PKNCAdata(
      PKNCAconc(d_conc_ci, conc ~ time | subject),
      PKNCAdose(
        d_dose_ci, dose ~ time | subject,
        route = "route", duration = "duration"
      ),
      intervals = data.frame(start = 0, end = 4, cl.last = TRUE)
    )))
    gov_ci <- PKNCA:::pknca_cdisc_governing_dose(
      ret = as.data.frame(res_ci),
      o_dose = as_PKNCAdose(res_ci),
      groups = "subject",
      has_dose_time = TRUE,
      route_values = c("intravascular", "intravascular"),
      duration_values = c(4, 4),
      o_conc = as_PKNCAconc(res_ci)
    )
    expect_identical(
      gov_ci$route_class,
      rep("iv_continuous_infusion", nrow(as.data.frame(res_ci)))
    )
  }
})
