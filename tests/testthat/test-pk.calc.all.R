test_that("pk.nca", {
  # Note that generate.conc sets the random seed, so it doesn't have to happen
  # here.
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose)
  myresult <- pk.nca(mydata)

  expect_equal(names(myresult),
               c("result", "data", "columns"),
               info="Make sure that the result has the expected names (and only the expected names) in it.")
  expect_s3_class(attr(myresult, "provenance", exact = TRUE), "provenance")
  expect_named(
    attr(myresult, "provenance", exact = TRUE),
    c("sessionInfo", "datetime", "sysInfo")
  )

  mydata.failure <- mydata
  # There's no way to automatically make a PKNCAdata object with no intervals,
  # but we want to ensure that users cannot cause this error by playing in the
  # internals.
  mydata.failure$intervals <- data.frame()
  expect_error(
    pk.nca(mydata.failure),
    class = "pknca_error_no_results",
    regexp = "No intervals given, so no NCA results can be calculated."
  )

  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose.nodose <- PKNCAdose(tmpdose, formula=~time|treatment+ID)
  mydata.nodose <- PKNCAdata(myconc, mydose.nodose)
  # The automatically generated interval now asks for a clearance, which needs
  # the dose; everything that does not need the dose is unaffected.
  result.nodose <- suppressMessages(pk.nca(mydata.nodose)$result)
  expect_equal(
    result.nodose[!result.nodose$PPTESTCD %in% "cl.inf.obs", ],
    myresult$result[!myresult$result$PPTESTCD %in% "cl.inf.obs", ],
    info="missing dose information is handled without an issue"
  )
  expect_true(
    all(is.na(result.nodose$PPORRES[result.nodose$PPTESTCD %in% "cl.inf.obs"])),
    info="a parameter that needs the dose is NA rather than an error"
  )

  # Test each of the pieces for myresult for accuracy

  expect_equal(myresult$data, {
    tmp <- mydata
    # The options should be the default options after the calculations are done.
    tmp$options <- PKNCA.options()
    tmp
  }, info="The data is just a copy of the input data plus an instantiation of the PKNCA.options")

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
      ID=rep(c(1, 2), each=19),
      start=0,
      end=Inf,
      PPTESTCD=rep(c("auclast", "cmax", "tmax", "tlast", "clast.obs",
                     "count.conc",
                     "lambda.z", "r.squared", "adj.r.squared", "lambda.z.corrxy",
                     "lambda.z.time.first", "lambda.z.time.last",
                     "lambda.z.n.points", "clast.pred", "half.life",
                     "span.ratio", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs"),
                   times=2),
      PPORRES=c(13.54, 0.9998, 4.000, 24.00, 0.3441,
                25.00,
                0.04297, 0.9072, 0.9021, -0.952, 5.000, 24.00,
                20.00, 0.3356, 16.13, 1.178,
                21.55, 37.16, 0.04640,
                14.03, 0.9410, 2.000, 24.00, 0.3149,
                25.00,
                0.05689, 0.9000, 0.8944, -0.952,
                5.000, 24.00, 20.00, 0.3011, 12.18,
                1.560, 19.56, 28.29, 0.05111),
      PPANMETH =
        ifelse(
          PPTESTCD %in% c("auclast", "aucinf.obs"),
          "Imputation: start_predose_conc0. AUC: lin up/log down",
          "Imputation: start_predose_conc0"
        ),
      exclude=NA_character_
    )
  expect_equal(
    myresult$result,
    verify.result,
    tolerance=0.001,
    info=paste("The specific order of the levels isn't important--",
               "the fact that they are factors and that the set",
               "doesn't change is important.")
  )

  # Specifying new intervals
  mydata.newinterval <-
    PKNCAdata(
      myconc,
      mydose,
      intervals = data.frame(
        start = 0,
        end = c(24, Inf),
        auclast = c(TRUE, FALSE),
        aucinf.obs = c(FALSE, TRUE),
        cmax = c(FALSE, TRUE),
        tmax = c(FALSE, TRUE),
        half.life = c(FALSE, TRUE)
      )
    )
  myresult.newinterval <- pk.nca(mydata.newinterval)
  verify.result.newinterval <-
    tibble::tibble(
      treatment = "Trt 1",
      ID = rep(c(1, 2), each = 16),
      start = 0,
      end = rep(c(24, rep(Inf, 15)), times = 2),
      PPTESTCD = rep(
        c(
          "auclast", "cmax", "tmax", "tlast", "clast.obs",
          "lambda.z", "r.squared", "adj.r.squared", "lambda.z.corrxy",
          "lambda.z.time.first", "lambda.z.time.last",
          "lambda.z.n.points", "clast.pred", "half.life",
          "span.ratio", "aucinf.obs"
        ),
        times = 2
      ),
      PPORRES = c(
        13.54, 0.9998, 4.000, 24.00, 0.3441,
        0.04297, 0.9072, 0.9021, -0.9525, 5.000, 24.00,
        20.00, 0.3356, 16.13, 1.178, 21.55,
        14.03, 0.9410, 2.000, 24.00, 0.3149,
        0.05689, 0.9000, 0.8944, -0.9487, 5.000, 24.00,
        20.00, 0.3011, 12.18, 1.560, 19.56
      ),
      PPANMETH = ifelse(
        PPTESTCD %in% c("auclast", "aucinf.obs"),
        "AUC: lin up/log down",
        ""
      ),
      exclude = NA_character_
    )
  expect_equal(
    myresult.newinterval$result,
    verify.result.newinterval,
    tolerance = 0.001,
    info = "Intervals can be specified manually, and will apply across appropriate parts of the grouping variables."
  )


  # Dosing not at time 0
  tmpconc.multi <- generate.conc(2, 1, 0:24)
  tmpdose.multi <- generate.dose(tmpconc.multi)
  tmpconc.multi$time <- tmpconc.multi$time + 2
  tmpdose.multi$time <- tmpdose.multi$time + 2
  myconc.multi <- PKNCAconc(tmpconc.multi, conc~time|treatment+ID)
  mydose.multi <- PKNCAdose(tmpdose.multi, dose~time|treatment+ID)
  mydata.multi <- PKNCAdata(myconc.multi, mydose.multi)
  myresult.multi <- pk.nca(mydata.multi)

  verify.result.multi <- verify.result
  verify.result.multi$start <- verify.result.multi$start + 2
  verify.result.multi$end <- verify.result.multi$end + 2
  expect_equal(myresult.multi$result, verify.result.multi,
               tolerance=0.001,
               info="Shifted dosing works the same as un-shifted where time parameters like tmax and tlast are reported relative to the start of the interval")

  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=Inf, cmax=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(myresult$result$PPORRES,
               c(0.99981, 0.94097), tolerance=0.00001,
               info="Calculations work with a single row of intervals and a single parameter requested")

  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=Inf, cl.inf.obs=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(subset(myresult$result, PPTESTCD %in% "cl.inf.obs")$PPORRES,
               c(0.04640, 0.05111), tolerance=0.0001,
               info="PK intervals work with passing in dose as a parameter")

  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=24, cmax=TRUE, cav.last=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(subset(myresult$result, PPTESTCD %in% "cav.last")$PPORRES,
               c(0.5642, 0.5846), tolerance=0.0001,
               info="PK intervals work with passing in start and end as parameters")

  # Ensure that the correct number of doses are included in parameters that use dosing.
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  tmpdose$time <- NULL
  tmpdose <- merge(tmpdose, data.frame(time=c(0, 6, 12, 18, 24)))
  myconc <- PKNCAconc(tmpconc, conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=24, cl.inf.obs=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(myresult$result$PPORRES[myresult$result$PPTESTCD %in% "cl.inf.obs"],
               4/myresult$result$PPORRES[myresult$result$PPTESTCD %in% "aucinf.obs"],
               tolerance=0.0001,
               info="The correct number of doses is selected for an interval (>=start and <end), 4 doses and not 5")

  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=6, cl.last=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(myresult$result$PPORRES[myresult$result$PPTESTCD %in% "cl.last"],
               1/myresult$result$PPORRES[myresult$result$PPTESTCD %in% "auclast"],
               tolerance=0.0001,
               info="The correct number of doses is selected for an interval (>=start and <end), 1 dose and not 5")

  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=1, end=6, cl.last=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(myresult$result$PPORRES[myresult$result$PPTESTCD %in% "cl.last"],
               NA/myresult$result$PPORRES[myresult$result$PPTESTCD %in% "auclast"],
               tolerance=0.0001,
               info="The correct number of doses is selected for an interval (>=start and <end), no doses selected")

})

test_that("verbose pk.nca", {
  tmpconc <- generate.conc(nsub=1, ntreat=1, 0:4)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time)
  mydose <- PKNCAdose(tmpdose, formula=dose~time)
  mydata <- PKNCAdata(myconc, mydose)
  expect_message(expect_message(expect_message(
    suppressWarnings(pk.nca(mydata, verbose=TRUE)),
    regexp = "Setting up options"),
    regexp = "Starting PK NCA calculations"),
    regexp = "Combining completed dense PK calculation results"
  )
  expect_message(
    suppressWarnings(pk.nca(mydata, verbose=FALSE)),
    NA
  )
})

test_that("pk.nca warnings", {
  tmpconc <- generate.conc(nsub=1, ntreat=1, 0:4)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time)
  mydose <- PKNCAdose(tmpdose, formula=dose~time)
  # The first interval has data, so the second only warns
  mydata <- PKNCAdata(myconc, mydose, intervals=data.frame(start=c(0, 24), end=c(4, 48), cmax=TRUE))
  expect_warning(
    myresult <- pk.nca(mydata),
    regexp="Error with interval start=24, end=48: No data for interval"
  )
  expect_equal(as.data.frame(myresult)$start, 0)
})

test_that("pk.nca.interval errors", {
  expect_error(
    pk.nca.interval(interval="A"),
    regexp="Please report a bug.  Interval must be a one-row data.frame",
    class = "pknca_error_internal_interval_not_one_row_df"
  )
  expect_error(
    pk.nca.interval(interval=data.frame()),
    regexp="Please report a bug.  Interval must be a one-row data.frame",
    class = "pknca_error_internal_interval_not_one_row_df"
  )
})

test_that("a parameter needing an interval column says so instead of asking for a bug report", {
  d_conc <- data.frame(conc = 2^(0:-5), time = 0:5)
  o_conc <- PKNCAconc(d_conc, conc~time)
  # `conc_above` for time.above has to be given by the user as an interval
  # column, and `f` needs a reference interval to take its comparator from.
  # `tau` does not belong here: it is detected from the dose times when it is
  # not given, and is NA with a warning when it can be neither given nor
  # detected.
  needs_interval_col <-
    list(
      time.above = "Cannot find argument 'conc_above' for NCA parameter 'time.above' (calculated by 'pk.calc.time_above'); give it as a column in the interval specification",
      f.inf.obs = "The secondary parameter 'f.inf.obs' needs a reference interval for its 'dose1' argument (the value of 'totdose' from another interval). Set the 'f.inf.obs_ref' column in the interval specification to the 'interval_id' of the reference interval, give `group_ref` to PKNCAdata(), or use interval_add_secondary()."
    )
  for (current_param in names(needs_interval_col)) {
    d_interval <- data.frame(start = 0, end = Inf)
    d_interval[[current_param]] <- TRUE
    o_data <- PKNCAdata(o_conc, intervals = d_interval)
    # purrr wraps the error it gets from pk.nca(), so the text is checked in the
    # whole chain rather than in the top condition
    current_message <-
      conditionMessage(tryCatch(
        suppressMessages(suppressWarnings(pk.nca(o_data))),
        error = function(e) e
      ))
    expect_true(grepl(needs_interval_col[[current_param]], current_message, fixed = TRUE))
    expect_false(grepl("report a bug", current_message, fixed = TRUE))
  }
  # Supplying the column makes the parameter calculable
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, time.above = TRUE, conc_above = 0.2))
  suppressMessages(suppressWarnings(o_nca <- pk.nca(o_data)))
  expect_equal(as.data.frame(o_nca)$PPTESTCD, "time.above")
})

test_that("interval_calculation_error asks for a bug report only when PKNCA did not diagnose the error", {
  preamble <- "Error with interval start=0, end=Inf"
  # Diagnosed by PKNCA: the message already says what to change
  err_diagnosed <-
    tryCatch(
      interval_calculation_error(
        rlang::catch_cnd(rlang::abort("say what to change", class = "pknca_error_invalid_route")),
        error_preamble = preamble
      ),
      error = function(e) e
    )
  expect_s3_class(err_diagnosed, "pknca_error_interval_calculation")
  expect_equal(err_diagnosed$message, paste0(preamble, ": say what to change"))
  # Internal: PKNCA did not expect this
  err_internal <-
    tryCatch(
      interval_calculation_error(
        rlang::catch_cnd(rlang::abort("should not happen", class = "pknca_error_internal_tlast")),
        error_preamble = preamble
      ),
      error = function(e) e
    )
  expect_equal(
    err_internal$message,
    paste0("Please report a bug.\n", preamble, ": should not happen")
  )
  # Unclassed errors from outside PKNCA are also unexpected
  err_unclassed <-
    tryCatch(
      interval_calculation_error(
        rlang::catch_cnd(stop("from somewhere else")),
        error_preamble = preamble
      ),
      error = function(e) e
    )
  expect_equal(
    err_unclassed$message,
    paste0("Please report a bug.\n", preamble, ": from somewhere else")
  )
})

test_that("Calculations when dose time is missing", {
  # Ensure that the correct number of doses are included in parameters that use dosing.
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, dose~.|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=24, cl.inf.obs=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(
    myresult$result$PPORRES[myresult$result$PPTESTCD %in% "cl.inf.obs"],
    1/myresult$result$PPORRES[myresult$result$PPTESTCD %in% "aucinf.obs"],
    info="The correct number of doses is selected for an interval (>=start and <end), 4 doses and not 5"
  )
})

test_that("Calculations when no dose info is given", {
  tmpconc <- generate.conc(2, 1, 0:24)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydata <- PKNCAdata(myconc, intervals=data.frame(start=0, end=24, cmax=TRUE, cl.last=TRUE))
  # cmax needs no dosing information, cl.last needs the dose amount (#538)
  expect_message(
    myresult <- pk.nca(mydata),
    regexp="these parameters will not be calculated: cl.last",
    fixed=TRUE
  )
  expect_equal(
    myresult$result,
    tibble::tibble(
      treatment="Trt 1",
      ID=rep(1:2, each=3),
      start=0,
      end=24,
      PPTESTCD=rep(c("auclast", "cmax", "cl.last"), 2),
      PPORRES=c(13.5417297156528, 0.999812606062292, NA,
                14.0305397438242, 0.94097296083447, NA),
      PPANMETH = c(
        "AUC: lin up/log down",
        rep("", 2),
        "AUC: lin up/log down",
        rep("", 2)
      ),
      # cl.last cannot be calculated without a dose, and says so
      exclude=rep(c(NA_character_, NA_character_, "Dose is missing"), 2)
    )
  )
})

test_that("pk.nca with exclusions", {
  # Note that generate.conc sets the random seed, so it doesn't have to happen
  # here.
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose)
  myresult <- pk.nca(mydata)
  tmpconc.excl <- tmpconc
  tmpconc.excl$excl <- NA_character_
  tmpconc.excl$excl[5] <- "test exclusion"
  myconc.excl <- PKNCAconc(tmpconc.excl,
                           formula=conc~time|treatment+ID,
                           exclude="excl")
  mydata.excl <- PKNCAdata(myconc.excl, mydose)
  myresult.excl <- pk.nca(mydata.excl)
  expect_true(identical(myresult$result[myresult$result$ID %in% 2,],
                        myresult.excl$result[myresult.excl$result$ID %in% 2,]),
               info="Results are unchanged for the subject who has the same data")
  expect_false(identical(myresult$result[myresult$result$ID %in% 1,],
                         myresult.excl$result[myresult.excl$result$ID %in% 1,]),
               info="Results are changed for the subject who has the same data")
  expect_equal(myresult.excl$result$PPORRES[myresult.excl$result$ID %in% 1 & myresult.excl$result$PPTESTCD %in% "cmax"],
               max(tmpconc.excl$conc[tmpconc.excl$ID %in% 1 & is.na(tmpconc.excl$excl)]),
               info="Cmax is affected by the exclusion")
})

test_that("pk.calc.all with duration.dose required", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  tmpdose$duration_dose <- 0.1
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID, duration="duration_dose", route="intravascular")
  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=24,
                                           mrt.iv.last=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(myresult$result$PPORRES[myresult$result$PPTESTCD %in% "mrt.iv.last"],
               c(10.36263, 10.12515),
               tolerance=1e-5,
               info="duration.dose is used when requested")
})

test_that("pk.calc.all with duration.conc required", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  tmpconc$duration_conc <- 0.1
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID, duration="duration_conc")
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID, route="intravascular")
  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=24,
                                           mrt.iv.last=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(myresult$result$PPORRES[myresult$result$PPTESTCD %in% "mrt.iv.last"],
               c(10.14837, 9.92487),
               tolerance=1e-5,
               info="duration.conc is used when requested")
})

test_that("half life inclusion and exclusion", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  tmpconc$include_hl <- tmpconc$time <= 22
  tmpconc$exclude_hl <- tmpconc$time == 22
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  myconc_incl <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID,
                           include_half.life="include_hl")
  myconc_excl <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID,
                           exclude_half.life="exclude_hl")
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <-  PKNCAdata(myconc, mydose,
                       intervals=data.frame(start=0, end=24, half.life=TRUE))
  mydata_incl <- PKNCAdata(myconc_incl, mydose,
                           intervals=data.frame(start=0, end=24, half.life=TRUE))
  mydata_excl <- PKNCAdata(myconc_excl, mydose,
                           intervals=data.frame(start=0, end=24, half.life=TRUE))
  myresult <- pk.nca(mydata)
  myresult_incl <- pk.nca(mydata_incl)
  myresult_excl <- pk.nca(mydata_excl)
  expect_false(identical(myresult$result, myresult_excl$result))
  expect_false(identical(myresult$result, myresult_incl$result))
})

test_that("include_half.life, exclude_half.life, and lloq stay aligned when imputation adds an observation", {
  # No sample at the dose time, so impute = "start_conc0" adds one
  d_conc <- data.frame(
    time = c(0.5, 1, 2, 4, 8, 12, 16, 24, 36, 48),
    conc = c(4.68, 5.46, 5.21, 3.98, 2.42, 1.69, 1.32, 0.95, 0.62, 0.42)
  )
  d_conc$include_hl <- ifelse(d_conc$time >= 24, TRUE, NA)
  d_conc$exclude_hl <- d_conc$time == 48
  d_conc$lloq <- 0.5
  o_dose <- PKNCAdose(data.frame(time = 0, dose = 100), dose~time)
  d_interval <-
    data.frame(
      start = 0, end = Inf,
      half.life = TRUE, lambda.z.time.first = TRUE, lambda.z.n.points = TRUE
    )
  get_hl <- function(o_conc, impute, options = list()) {
    o_data <- PKNCAdata(o_conc, o_dose, intervals = d_interval, impute = impute, options = options)
    suppressMessages(o_nca <- pk.nca(o_data))
    as.data.frame(o_nca, out_format = "wide")
  }
  hl_cols <- c("half.life", "lambda.z.time.first", "lambda.z.n.points")

  o_conc_incl <- PKNCAconc(d_conc, conc~time, include_half.life = "include_hl")
  res_incl_impute <- get_hl(o_conc_incl, impute = "start_conc0")
  expect_equal(res_incl_impute$lambda.z.time.first, 24)
  expect_equal(res_incl_impute$lambda.z.n.points, 3)
  expect_equal(
    res_incl_impute[, hl_cols],
    get_hl(o_conc_incl, impute = NA_character_)[, hl_cols]
  )

  o_conc_excl <- PKNCAconc(d_conc, conc~time, exclude_half.life = "exclude_hl")
  expect_equal(
    get_hl(o_conc_excl, impute = "start_conc0")[, hl_cols],
    get_hl(o_conc_excl, impute = NA_character_)[, hl_cols]
  )

  # The 48 h sample is below the per-observation lloq for the Tobit fit
  o_conc_lloq <- PKNCAconc(d_conc, conc~time, lloq = "lloq")
  expect_equal(
    get_hl(o_conc_lloq, impute = "start_conc0", options = list(hl_method = "tobit"))[, hl_cols],
    get_hl(o_conc_lloq, impute = NA_character_, options = list(hl_method = "tobit"))[, hl_cols]
  )
  # An lloq that varies by observation stays with its observation:  shifted by
  # one, the 36 h sample would take the 48 h lloq and be below it
  d_conc_vary <- d_conc
  d_conc_vary$lloq <- ifelse(d_conc_vary$time == 48, 0.65, 0.1)
  o_conc_vary <- PKNCAconc(d_conc_vary, conc~time, lloq = "lloq")
  res_vary <- get_hl(o_conc_vary, impute = "start_conc0", options = list(hl_method = "tobit"))
  expect_equal(
    res_vary[, hl_cols],
    get_hl(o_conc_vary, impute = NA_character_, options = list(hl_method = "tobit"))[, hl_cols]
  )

  # An imputation chain that adds one observation and drops another
  d_interval <-
    data.frame(
      start = 0, end = 48,
      half.life = TRUE, lambda.z.time.first = TRUE, lambda.z.n.points = TRUE
    )
  d_conc_chain <- d_conc
  d_conc_chain$include_hl <- ifelse(d_conc_chain$time %in% c(16, 24, 36), TRUE, NA)
  o_conc_chain <- PKNCAconc(d_conc_chain, conc~time, include_half.life = "include_hl")
  res_chain <- get_hl(o_conc_chain, impute = "start_conc0,end_conc_drop")
  expect_equal(res_chain$lambda.z.time.first, 16)
  expect_equal(res_chain$lambda.z.n.points, 3)
})

test_that("include_half.life stays with its observation when imputation changes times in place", {
  # A user-defined imputation method that rounds times to the nominal time
  user_method <- function(conc, time, ..., options = list()) {
    data.frame(conc = conc, time = round(time, 1))
  }
  local_global_fun("PKNCA_impute_method_round_time", user_method)

  d_conc <- data.frame(
    time = c(0, 0.5, 1, 2, 4, 8, 12, 16, 24, 36, 48) + 0.02,
    conc = c(0, 4.68, 5.46, 5.21, 3.98, 2.42, 1.69, 1.32, 0.95, 0.62, 0.42)
  )
  d_conc$include_hl <- ifelse(d_conc$time >= 12, TRUE, NA)
  o_conc <- PKNCAconc(d_conc, conc~time, include_half.life = "include_hl")
  o_dose <- PKNCAdose(data.frame(time = 0, dose = 100), dose~time)
  d_interval <-
    data.frame(
      start = 0, end = Inf,
      half.life = TRUE, lambda.z.time.first = TRUE, lambda.z.n.points = TRUE
    )
  o_data <- PKNCAdata(o_conc, o_dose, intervals = d_interval, impute = "round_time")
  suppressMessages(o_nca <- pk.nca(o_data))
  res <- as.data.frame(o_nca, out_format = "wide")
  expect_equal(res$lambda.z.time.first, 12)
  expect_equal(res$lambda.z.n.points, 5)
})

test_that("per-observation values of observations whose time changes while others are added are dropped with a warning", {
  # A user-defined imputation method that rounds times and adds a zero at the
  # interval start:  an observation is identified by its time, so every rounded
  # observation is a new one
  user_method <- function(conc, time, start, ..., options = list()) {
    data.frame(conc = c(0, conc), time = c(start, round(time, 1)))
  }
  local_global_fun("PKNCA_impute_method_round_time_start0", user_method)

  d_conc <- data.frame(
    time = c(0.5, 1, 2, 4, 8, 12, 16, 24, 36, 48) + 0.02,
    conc = c(4.68, 5.46, 5.21, 3.98, 2.42, 1.69, 1.32, 0.95, 0.62, 0.42)
  )
  d_conc$include_hl <- ifelse(d_conc$time >= 12, TRUE, NA)
  o_dose <- PKNCAdose(data.frame(time = 0, dose = 100), dose~time)
  d_interval <- data.frame(start = 0, end = Inf, half.life = TRUE, lambda.z.n.points = TRUE)
  get_hl <- function(o_conc) {
    o_data <- PKNCAdata(o_conc, o_dose, intervals = d_interval, impute = "round_time_start0")
    as.data.frame(suppressMessages(pk.nca(o_data)), out_format = "wide")
  }

  # Without per-observation values, there is nothing to drop
  o_conc <- PKNCAconc(d_conc, conc~time)
  expect_no_warning(res_auto <- get_hl(o_conc))

  # The inclusion flags are dropped, so the half-life points are chosen
  # automatically
  o_conc_incl <- PKNCAconc(d_conc, conc~time, include_half.life = "include_hl")
  expect_warning(
    res_incl <- get_hl(o_conc_incl),
    regexp = "of include_half.life of the dropped observations",
    class = "pknca_warning_impute_obs_values_dropped"
  )
  expect_equal(res_incl$half.life, res_auto$half.life)
  expect_equal(res_incl$lambda.z.n.points, res_auto$lambda.z.n.points)

  # A varying lloq is dropped the same way
  d_conc$lloq <- seq(0.1, 1, length.out = nrow(d_conc))
  o_conc_lloq <- PKNCAconc(d_conc, conc~time, lloq = "lloq")
  expect_warning(
    get_hl(o_conc_lloq),
    regexp = "of lloq of the dropped observations",
    class = "pknca_warning_impute_obs_values_dropped"
  )
})

test_that("include_half.life and exclude_half.life work with NAs treated as missing for all NA and as FALSE for partial NA (#372)", {
  # Partial NA include_hl is used
  d_conc_incl <- data.frame(conc = c(1, 0.6, 0.3, 0.25, 0.15, 0.1), time = 0:5, include_hl = c(FALSE, NA, TRUE, TRUE, TRUE, TRUE))
  o_conc_incl <- PKNCAconc(d_conc_incl, conc~time, include_half.life = "include_hl")
  o_data_incl <- PKNCAdata(o_conc_incl, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  suppressMessages(o_nca_incl <- pk.nca(o_data_incl))
  expect_equal(as.data.frame(o_nca_incl, out_format = "wide")$half.life, 1.820879, tolerance = 0.00001)

  # All FALSE include_hl is used
  d_conc_false <- data.frame(conc = c(1, 0.6, 0.3, 0.25, 0.15, 0.1), time = 0:5, include_hl = FALSE)
  o_conc_false <- PKNCAconc(d_conc_false, conc~time, include_half.life = "include_hl")
  o_data_false <- PKNCAdata(o_conc_false, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  suppressWarnings(suppressMessages(o_nca_false <- pk.nca(o_data_false)))
  d_nca_false <- as.data.frame(o_nca_false)
  expect_equal(d_nca_false$PPORRES[d_nca_false$PPTESTCD %in% "half.life"], NA_real_)

  # All NA include_hl is ignored
  d_conc <- data.frame(conc = c(1, 0.6, 0.3, 0.25, 0.15, 0.1), time = 0:5, include_hl = NA)
  o_conc <- PKNCAconc(d_conc, conc~time, include_half.life = "include_hl")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  suppressMessages(o_nca <- pk.nca(o_data))
  expect_equal(as.data.frame(o_nca, out_format = "wide")$half.life, 1.512942, tolerance = 0.00001)

  # Partial NA include_hl is used
  d_conc_excl <- data.frame(conc = c(1, 0.6, 0.3, 0.25, 0.15, 0.1), time = 0:5, exclude_hl = c(FALSE, NA, TRUE, TRUE, TRUE, TRUE))
  o_conc_excl <- PKNCAconc(d_conc_excl, conc~time, exclude_half.life = "exclude_hl")
  o_data_excl <- PKNCAdata(o_conc_excl, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  suppressWarnings(suppressMessages(o_nca_excl <- pk.nca(o_data_excl)))
  d_nca_excl <- as.data.frame(o_nca_excl)
  expect_equal(d_nca_excl$PPORRES[d_nca_excl$PPTESTCD %in% "half.life"], NA_real_)

  # All NA exclude_hl is ignored
  d_conc <- data.frame(conc = c(1, 0.6, 0.3, 0.25, 0.15, 0.1), time = 0:5, exclude_hl = NA)
  o_conc <- PKNCAconc(d_conc, conc~time, exclude_half.life = "exclude_hl")
  o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  suppressMessages(o_nca <- pk.nca(o_data))
  expect_equal(as.data.frame(o_nca, out_format = "wide")$half.life, 1.512942, tolerance = 0.00001)

  # All FALSE exclude_hl is used
  d_conc_false <- data.frame(conc = c(1, 0.6, 0.3, 0.25, 0.15, 0.1), time = 0:5, exclude_hl = FALSE)
  o_conc_false <- PKNCAconc(d_conc_false, conc~time, exclude_half.life = "exclude_hl")
  o_data_false <- PKNCAdata(o_conc_false, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  suppressWarnings(suppressMessages(o_nca_false <- pk.nca(o_data_false)))
  d_nca_false <- as.data.frame(o_nca_false)
  expect_equal(d_nca_false$PPORRES[d_nca_false$PPTESTCD %in% "half.life"], 1.512942, tolerance = 0.00001)
})

test_that("non-logical half-life point columns fail loud at calculation time (#583)", {
  # PKNCAconc() validates at construction, so replace the column afterward to
  # reach the check in pk.nca()
  d_conc <-
    data.frame(
      conc = c(1, 0.5, 0.25, 0.125, 0.06),
      time = 0:4,
      excl = c(NA, NA, NA, TRUE, NA),
      incl = c(NA, TRUE, TRUE, TRUE, NA),
      subject = 1
    )
  o_conc_excl <- PKNCAconc(d_conc, conc ~ time | subject, exclude_half.life = "excl")
  o_data_excl <- PKNCAdata(o_conc_excl, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_data_excl$conc$data$excl <- ifelse(is.na(d_conc$excl), NA_character_, "yes")
  expect_error(
    suppressMessages(pk.nca(o_data_excl)),
    regexp = "The exclude_half.life column ('excl') must be a logical (TRUE/FALSE/NA) column, not character",
    fixed = TRUE
  )

  o_conc_incl <- PKNCAconc(d_conc, conc ~ time | subject, include_half.life = "incl")
  o_data_incl <- PKNCAdata(o_conc_incl, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
  o_data_incl$conc$data$incl <- ifelse(is.na(d_conc$incl), NA_character_, "yes")
  expect_error(
    suppressMessages(pk.nca(o_data_incl)),
    regexp = "The include_half.life column ('incl') must be a logical (TRUE/FALSE/NA) column, not character",
    fixed = TRUE
  )
})

test_that("No interval requested (e.g. for placebo)", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  # A group without an interval warns and is left out of the results
  mydata_one <-
    PKNCAdata(
      myconc, mydose,
      intervals=data.frame(ID=1, start=0, end=24, cmax=TRUE)
    )
  expect_warning(
    myresult_one <- pk.nca(mydata_one),
    class = "pknca_warning_no_intervals",
    regexp = "treatment=Trt 1; ID=2: No intervals for data"
  )
  expect_equal(as.data.frame(myresult_one)$ID, 1)
  # When no group has an interval, the warnings for each group are followed by
  # an error
  mydata <-
    PKNCAdata(
      myconc, mydose,
      intervals=
        data.frame(
          treatment="Trt 3", start=0, end=24, cmax=TRUE
        )
    )
  expect_error(
    expect_warning(expect_warning(expect_warning(expect_warning(
      pk.nca(mydata),
      class = "pknca_warning_no_intervals"),
      class = "pknca_warning_no_intervals"),
      class = "pknca_warning_no_conc_data"),
      class = "pknca_warning_no_results"
    ),
    class = "pknca_error_no_results",
    regexp = "No NCA results were calculated for any group; the warnings above say why for each group.",
    fixed = TRUE
  )
})

test_that("pk.nca() errors when no interval has data in any group", {
  d_conc <- data.frame(id = 1, time = 0:4, conc = c(0, 5, 4, 3, 2))
  d_dose <- data.frame(id = 1, time = 0, dose = 1)
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id), PKNCAdose(d_dose, dose ~ time | id),
      intervals = data.frame(start = 10, end = 20, cmax = TRUE)
    )
  expect_error(
    expect_warning(
      pk.nca(o_data),
      class = "pknca_warning_no_data_for_interval",
      regexp = "Error with interval start=10, end=20: No data for interval"
    ),
    class = "pknca_error_no_results",
    regexp = "No NCA results were calculated for any group; the warnings above say why for each group.",
    fixed = TRUE
  )
})

test_that("Volume-related calculations", {
  tmpconc <- generate.conc(2, 1, c(4, 12, 24))
  tmpconc$conc <- seq_len(nrow(tmpconc))
  tmpconc$vol <- 2
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID, volume="vol")
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <-  PKNCAdata(myconc, mydose,
                       intervals=data.frame(treatment="Trt 1", start=0, end=24,
                                            ae=TRUE, fe=TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(
    as.data.frame(myresult, filter_requested = TRUE)[["PPORRES"]],
    c(12, 12, 30, 30),
    info = "ae and fe are correctly calculated"
  )
  tmpdose2 <- tmpdose
  tmpdose2$dose <- 2
  mydose2 <- PKNCAdose(tmpdose2, formula=dose~time|treatment+ID)
  mydata2 <-  PKNCAdata(myconc, mydose2,
                       intervals=data.frame(treatment="Trt 1", start=0, end=24,
                                            ae=TRUE, fe=TRUE))
  myresult2 <- pk.nca(mydata2)
  expect_equal(
    as.data.frame(myresult2, filter_requested = TRUE)[["PPORRES"]],
    c(12, 6, 30, 15),
    info = "fe respects dose"
  )
})

test_that("pk.nca can calculate values with group-level data", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  tmpdose$time <- 0.5

  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  # aucint reads the group-level concentrations, so an interval ending between
  # two measurements interpolates the concentration at its end; auclast, which
  # only sees the interval's own data, stops at the last measurement within it.
  mydata_part <-
    PKNCAdata(myconc, mydose,
              intervals=data.frame(treatment="Trt 1", start=0, end=4.5,
                                   auclast=TRUE, aucint.last=TRUE))
  res_part <- as.data.frame(pk.nca(mydata_part))
  auclast_part <- res_part$PPORRES[res_part$PPTESTCD %in% "auclast"]
  aucint_part <- res_part$PPORRES[res_part$PPTESTCD %in% "aucint.last"]
  expect_true(all(aucint_part > auclast_part))

  # Over the whole profile there is nothing outside the interval to look at, and
  # the dose at 0.5 within the interval is integrated across rather than
  # estimated at, so the two agree
  mydata_full <-
    PKNCAdata(myconc, mydose,
              intervals=data.frame(treatment="Trt 1", start=0, end=24,
                                   auclast=TRUE, aucint.last=TRUE))
  res_full <- as.data.frame(pk.nca(mydata_full))
  expect_equal(
    res_full$PPORRES[res_full$PPTESTCD %in% "aucint.last"],
    res_full$PPORRES[res_full$PPTESTCD %in% "auclast"],
    info="A dose within the interval does not add a point to integrate to"
  )
})

test_that("Missing dose info for some subjects gives a warning, not a difficult-to-interpret error", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)[1,]
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <-  PKNCAdata(myconc, mydose,
                       intervals=data.frame(start=0, end=24,
                                            cl.last=TRUE))
  myresult <- pk.nca(mydata)
  expect_true(all(is.na(myresult$result[["PPORRES"]]) == c(FALSE, FALSE, FALSE, TRUE)) &
                all(myresult$result[["PPTESTCD"]] == rep(c("auclast", "cl.last"), 2)),
              info="cl.last is not calculated when dose information is missing, but only for the subject where dose info is missing.")
})

# Fix issue #68
test_that("Ensure that options are respected during pk.nca call", {
  doses <- data.frame(ID=1:2, Time=0, Dose=0.5)

  conc.data <- c(0, 1, 2, 1.3, 0.4, 0.35, 0.125)
  time.data <- c(0, 1, 2, 4,   8,   24,   48)
  concs <- merge(doses["ID"], data.frame(Conc=conc.data, Time=time.data))

  myconc <- PKNCA::PKNCAconc(concs, formula=Conc~Time|ID)
  mydose <- PKNCA::PKNCAdose(doses, formula=Dose~Time|ID)

  myintervals <- data.frame(start=c(0,0,0),
                            end=c(24,48,Inf),
                            auclast=TRUE,
                            aucinf.obs=TRUE,
                            aucinf.pred=TRUE,
                            aumclast=TRUE,
                            aumcall=TRUE,
                            half.life=TRUE)

  linear.mydata <- PKNCA::PKNCAdata(myconc, mydose, intervals = myintervals,
                                    options = list(auc.method = "linear"))
  linear.results <- PKNCA::pk.nca(linear.mydata)

  linlog.mydata <- PKNCA::PKNCAdata(myconc, mydose, intervals = myintervals,
                                    options = list(auc.method = "lin up/log down"))
  linlog.results <- PKNCA::pk.nca(linlog.mydata)
  expect_true(
    all.equal(
      linear.results$result$PPORRES[linear.results$result$PPTESTCD %in% "aucinf.obs" &
                                      linear.results$result$ID %in% 1 &
                                      linear.results$result$end %in% Inf],
      24.54319,
      tolerance=0.0001) &
      all.equal(
        linlog.results$result$PPORRES[linlog.results$result$PPTESTCD %in% "aucinf.obs" &
                                        linlog.results$result$ID %in% 1 &
                                        linlog.results$result$end %in% Inf],
        23.68317,
        tolerance=0.0001),
    info="linear and loglinear effects are calculated differently."
  )
})

test_that("Can calculate parameters requiring extra arguments", {
  o_conc <- PKNCAconc(conc~time, data=data.frame(conc=c(1:3, 2:1), time=0:4))
  d_intervals <- data.frame(start=0, end=4, time.above=TRUE, conc_above=2)
  o_data <- PKNCAdata(o_conc, intervals=d_intervals, options=list(auc.method="linear"))
  o_nca <- suppressMessages(pk.nca(o_data))
  expect_equal(as.data.frame(o_nca)$PPORRES, 2)
})

test_that("calculate with sparse data", {
  d_sparse <- sparse_example_conc()
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse=TRUE)

  d_intervals <-
    data.frame(
      start=0,
      end=24,
      aucinf.obs=TRUE,
      cmax=TRUE,
      sparse_auclast=TRUE
    )
  o_data_sparse <- without_sparse_deprecation(PKNCAdata(o_conc_sparse, intervals=d_intervals))
  suppressMessages(
    expect_warning(
      o_nca <- pk.nca(o_data_sparse),
      class = "pknca_warning_halflife_too_few_points"
    )
  )
  df_result <- as.data.frame(o_nca)
  expect_true("sparse_auclast" %in% df_result$PPTESTCD)
  expect_equal(df_result$PPORRES[df_result$PPTESTCD %in% "sparse_auclast"], 39.4689)
  sum_o_nca <- summary(o_nca)
  expect_s3_class(sum_o_nca, "summary_PKNCAresults")

  # Mixed sparse and dense calculations when only one type is requested in an
  # interval works The example below has dense-only; sparse and dense; and and
  # sparse-only.
  d_intervals_mixed <-
    data.frame(
      start=0,
      end=c(23, 24, 25),
      cmax=c(TRUE, TRUE, FALSE),
      sparse_auclast=c(FALSE, TRUE, TRUE)
    )
  o_data_sparse_mixed <- without_sparse_deprecation(PKNCAdata(o_conc_sparse, intervals=d_intervals_mixed))
  suppressMessages(
    o_nca_sparse_mixed <- pk.nca(o_data_sparse_mixed)
  )
  df_result_sparse_mixed <- as.data.frame(o_nca_sparse_mixed)
  expect_true("sparse_auclast" %in% df_result_sparse_mixed$PPTESTCD)
  expect_equal(df_result_sparse_mixed$PPORRES[df_result_sparse_mixed$PPTESTCD %in% "sparse_auclast"], rep(39.4689, 2))
  suppressMessages(
    expect_message(
      o_nca_sparse_mixed <- pk.nca(o_data_sparse_mixed, verbose=TRUE),
      regexp="No sparse calculations requested for an interval"
    )
  )

  # Sparse data with multiple treatments, confirm the correct number of rows of
  # outputs are created.
  d_sparse_200 <- d_sparse
  d_sparse_200$dose <- 200
  d_sparse_multi_trt <- rbind(d_sparse, d_sparse_200)
  d_sparse_multi_trt$dose_grp <- d_sparse_multi_trt$dose
  o_conc_sparse_multi_trt <- PKNCAconc(d_sparse_multi_trt, conc~time|dose_grp+id, sparse=TRUE)
  d_intervals_mixed <-
    data.frame(
      start=0,
      end=c(23, 24, 25),
      cmax=c(TRUE, TRUE, FALSE),
      sparse_auclast=c(FALSE, TRUE, TRUE)
    )
  d_dose_sparse_multi_trt <- unique(d_sparse_multi_trt[, c("id", "dose")])
  d_dose_sparse_multi_trt$time <- 0
  d_dose_sparse_multi_trt$dose_grp <- d_dose_sparse_multi_trt$dose
  o_dose_sparse_multi_trt <- PKNCAdose(d_dose_sparse_multi_trt, dose~time|dose_grp+id)
  o_data_sparse_multi_trt <-
    without_sparse_deprecation(
      PKNCAdata(o_conc_sparse_multi_trt, o_dose_sparse_multi_trt, intervals=d_intervals_mixed)
    )
  suppressMessages(
    o_nca_sparse_multi_trt <- pk.nca(o_data_sparse_multi_trt)
  )
  expect_equal(nrow(as.data.frame(o_nca_sparse_multi_trt)), 16)

  # Correct detection of mixed doses within a sparse dose group when there are
  # no grouping columns other than subject
  d_sparse_multi_trt_bad_dose_single <- d_sparse_multi_trt[d_sparse_multi_trt$dose == 100, ]
  d_dose_sparse_multi_trt_bad_dose_single <- unique(d_sparse_multi_trt_bad_dose_single[, c("id", "dose")])
  d_dose_sparse_multi_trt_bad_dose_single$time <- 0
  d_dose_sparse_multi_trt_bad_dose_single$dose[1] <- d_dose_sparse_multi_trt_bad_dose_single$dose[1] + 1
  o_conc_sparse_multi_trt_bad_dose_single <- PKNCAconc(d_sparse_multi_trt_bad_dose_single, conc~time|id, sparse=TRUE)
  o_dose_sparse_multi_trt_bad_dose_single <- PKNCAdose(d_dose_sparse_multi_trt_bad_dose_single, dose~time|id)
  o_data_sparse_multi_trt_bad_dose_single <-
    without_sparse_deprecation(
      PKNCAdata(o_conc_sparse_multi_trt_bad_dose_single, o_dose_sparse_multi_trt_bad_dose_single, intervals=d_intervals_mixed)
    )
  expect_error(
    pk.nca(o_data_sparse_multi_trt_bad_dose_single),
    regexp="With sparse PK, all subjects in a group must have the same dosing information.*Not all subjects have the same dosing information"
  )

  # Correct detection of mixed doses within a sparse dose group
  d_dose_sparse_multi_trt_bad_dose <- d_dose_sparse_multi_trt
  d_dose_sparse_multi_trt_bad_dose$dose[1] <- d_dose_sparse_multi_trt$dose[1] + 1
  o_dose_sparse_multi_trt_bad_dose <- PKNCAdose(d_dose_sparse_multi_trt_bad_dose, dose~time|dose_grp+id)
  o_data_sparse_multi_trt_bad_dose <-
    without_sparse_deprecation(
      PKNCAdata(o_conc_sparse_multi_trt, o_dose_sparse_multi_trt_bad_dose, intervals=d_intervals_mixed)
    )
  expect_error(
    pk.nca(o_data_sparse_multi_trt_bad_dose),
    regexp="With sparse PK, all subjects in a group must have the same dosing information.*Not all subjects have the same dosing information for this group: +dose_grp=100"
  )
  # Correct detection of mixed doses within a sparse dose group when there are no groups
})

test_that("sparse data give dense parameters the mean profile and sparse parameters the pooled samples", {
  fn_dense <- "pknca_test_nconc_dense_fn_"
  fn_sparse <- "pknca_test_nconc_sparse_fn_"
  assign(fn_dense, function(conc, time) length(conc), envir = .GlobalEnv)
  assign(
    fn_sparse,
    function(conc, time, subject) 1000 * length(unique(subject)) + length(conc),
    envir = .GlobalEnv
  )
  local_interval_cols()
  on.exit(rm(list = c(fn_dense, fn_sparse), envir = .GlobalEnv), add = TRUE)
  add.interval.col(
    "pknca_test_nconc_dense_",
    FUN = fn_dense,
    unit_type = "count",
    pretty_name = "Test: dense sample count",
    desc = "Count of dense concentrations"
  )
  # No dense function and a sparse estimator is what makes a parameter
  # sparse-only
  add.interval.col(
    "pknca_test_nconc_sparse_",
    FUN = NA,
    FUN_sparse = fn_sparse,
    unit_type = "count",
    pretty_name = "Test: sparse sample count",
    desc = "Count of pooled sparse concentrations"
  )
  # The pooled samples are also reachable by name from a formalsmap, as
  # add.interval.col() documents
  add.interval.col(
    "pknca_test_nconc_pooled_",
    FUN = fn_dense,
    unit_type = "count",
    pretty_name = "Test: pooled sample count",
    desc = "Count from the pooled samples",
    formalsmap = list(conc = "conc.sparse", time = "time.sparse")
  )

  # 9 subjects, 21 measurements, 7 unique times, so the mean profile has 7 rows
  # and the pooled samples have 21
  d_sparse <- sparse_example_conc(include_dose = FALSE)
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE)
  d_intervals <-
    data.frame(
      start = 0, end = 24,
      pknca_test_nconc_dense_ = TRUE, pknca_test_nconc_sparse_ = TRUE,
      pknca_test_nconc_pooled_ = TRUE
    )
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_conc_sparse, intervals = d_intervals)))
  df_result <- as.data.frame(o_nca)
  # The dense results stay ahead of the sparse one even though both are now
  # calculated in the same pass
  expect_equal(
    df_result$PPTESTCD,
    c("pknca_test_nconc_dense_", "pknca_test_nconc_pooled_", "pknca_test_nconc_sparse_")
  )
  expect_equal(df_result$PPORRES, c(7, 21, 9021))

  # The same request on dense data: the sparse-only parameter has no pooled
  # samples to calculate from, and nothing else can produce it, so it is refused
  o_conc_dense <- PKNCAconc(d_sparse, conc~time|id)
  d_intervals_dense <- d_intervals
  d_intervals_dense$pknca_test_nconc_pooled_ <- FALSE
  expect_error(
    PKNCAdata(o_conc_dense, intervals = d_intervals_dense),
    regexp = "only calculated for sparse PK.*pknca_test_nconc_sparse_",
    class = "pknca_error_sparse_only_parameter"
  )
  # Without it, the dense parameter calculates from each subject's own profile
  d_intervals_dense$pknca_test_nconc_sparse_ <- FALSE
  o_nca_dense <-
    suppressMessages(pk.nca(PKNCAdata(o_conc_dense, intervals = d_intervals_dense)))
  df_dense <- as.data.frame(o_nca_dense)
  expect_equal(unique(df_dense$PPTESTCD), "pknca_test_nconc_dense_")
})

test_that("sparse data calculate auclast and aumclast with the sparse estimators", {
  d_sparse <- sparse_example_conc()
  d_dose <- unique(d_sparse[, c("id", "dose")])
  d_dose$time <- 0
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE)
  o_dose <- PKNCAdose(d_dose, dose~time|id)

  # The unified names and the legacy sparse_* names in one interval, so the two
  # are compared on identical data
  d_intervals <-
    data.frame(
      start = 0, end = 24,
      auclast = TRUE, auclast_se = TRUE, auclast_df = TRUE,
      aumclast = TRUE, aumclast_se = TRUE, aumclast_df = TRUE,
      sparse_auclast = TRUE, sparse_aumclast = TRUE,
      cl.last = TRUE, cl.sparse.last = TRUE
    )
  o_nca <-
    suppressMessages(suppressWarnings(
      pk.nca(PKNCAdata(o_conc_sparse, o_dose, intervals = d_intervals))
    ))
  df_result <- as.data.frame(o_nca)
  value_of <- function(x) df_result$PPORRES[df_result$PPTESTCD %in% x]

  expect_equal(value_of("auclast"), value_of("sparse_auclast"))
  expect_equal(value_of("auclast_se"), value_of("sparse_auc_se"))
  expect_equal(value_of("auclast_df"), value_of("sparse_auc_df"))
  expect_equal(value_of("aumclast"), value_of("sparse_aumclast"))
  expect_equal(value_of("aumclast_se"), value_of("sparse_aumc_se"))
  expect_equal(value_of("aumclast_df"), value_of("sparse_aumc_df"))
  # The known values for these data (see test-sparse.R)
  expect_equal(value_of("auclast"), 39.4689)
  # Every derived parameter now picks the sparse estimate up by name, so the
  # unified clearance matches the hand-maintained sparse one
  expect_equal(value_of("cl.last"), value_of("cl.sparse.last"))
  # A sparse estimator names its method so that the analysis stays traceable
  expect_equal(
    unique(df_result$PPANMETH[df_result$PPTESTCD %in% c("auclast", "aumclast")]),
    "AUC: linear. Sparse: arithmetic mean, <=50% BLQ"
  )
  # A result the sparse estimator produced is reported with the sparse results,
  # after the dense ones
  expect_equal(
    df_result$PPTESTCD,
    c(
      # Dense results: cl.last is calculated by the dense clearance function,
      # from the sparse-estimated auclast
      "cl.last",
      # Sparse results, in registry order
      "auclast", "auclast_se", "auclast_df",
      "aumclast", "aumclast_se", "aumclast_df",
      "sparse_auclast", "sparse_auc_se", "sparse_auc_df",
      "sparse_aumclast", "sparse_aumc_se", "sparse_aumc_df",
      "cl.sparse.last"
    )
  )

  # Dense data are untouched: auclast is still the dense trapezoid on each
  # subject's own profile, honoring auc.method
  o_conc_dense <- PKNCAconc(d_sparse, conc~time|id)
  o_nca_dense <-
    suppressMessages(suppressWarnings(
      pk.nca(PKNCAdata(o_conc_dense, o_dose, intervals = data.frame(start = 0, end = 24, auclast = TRUE)))
    ))
  df_dense <- as.data.frame(o_nca_dense)
  d_subject1 <- d_sparse[d_sparse$id == 1, ]
  expect_equal(
    df_dense$PPORRES[df_dense$id == 1],
    as.numeric(pk.calc.auc.last(conc = d_subject1$conc, time = d_subject1$time))
  )
  expect_equal(df_dense$PPANMETH[df_dense$id == 1], "AUC: lin up/log down")
})

test_that("a parameter only a sparse estimator produces is refused for dense data", {
  d_conc <- data.frame(id = 1L, conc = c(0, 2, 1, 0.5), time = c(0, 1, 2, 4))
  o_conc_dense <- PKNCAconc(d_conc, conc~time|id)
  # Every sparse-only parameter except the deprecated ones, which were skipped
  # for dense data before they were deprecated and still are
  refusable <- setdiff(sparse_only_params(), names(deprecated_sparse_parameters))
  expect_gt(length(refusable), 0)
  for (param in refusable) {
    d_intervals <- data.frame(start = 0, end = 4)
    d_intervals[[param]] <- TRUE
    expect_error(
      PKNCAdata(o_conc_dense, intervals = d_intervals),
      regexp = sprintf("only calculated for sparse PK.*%s", param),
      class = "pknca_error_sparse_only_parameter",
      info = param
    )
  }
  # The same request is fine with sparse data
  d_sparse <- data.frame(id = 1:8, conc = c(0, 0, 2, 3, 1, 1.5, 0.4, 0.6), time = rep(c(0, 1, 2, 4), each = 2))
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE)
  expect_no_error(
    PKNCAdata(o_conc_sparse, intervals = data.frame(start = 0, end = 4, auclast_se = TRUE))
  )
  # A legacy sparse-only parameter is deprecated rather than refused, and is
  # still skipped for dense data
  expect_no_error(
    without_sparse_deprecation(
      PKNCAdata(o_conc_dense, intervals = data.frame(start = 0, end = 4, sparse_auclast = TRUE))
    )
  )
})

count_sparse_auc_method_messages <- function(expr) {
  length(collect_conditions(expr, class = "pknca_message_sparse_auc_method")$conditions)
}

test_that("pk.nca says once that auc.method does not reach the sparse estimators", {
  d_sparse <- data.frame(id = 1:8, conc = c(0, 0, 2, 3, 1, 1.5, 0.4, 0.6), time = rep(c(0, 1, 2, 4), each = 2))
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE)
  d_intervals <- data.frame(start = 0, end = 4, auclast = TRUE)

  # The default auc.method is "lin up/log down", which the sparse estimators
  # cannot honor
  expect_message(
    suppressWarnings(pk.nca(PKNCAdata(o_conc_sparse, intervals = d_intervals))),
    regexp = 'auc.method option \\("lin up/log down"\\) does not apply to: auclast',
    class = "pknca_message_sparse_auc_method"
  )
  expect_equal(
    count_sparse_auc_method_messages(suppressWarnings(pk.nca(PKNCAdata(o_conc_sparse, intervals = d_intervals)))),
    1L
  )
  # Nothing to say when the option already matches the estimator
  expect_equal(
    count_sparse_auc_method_messages(suppressWarnings(pk.nca(
      PKNCAdata(o_conc_sparse, intervals = d_intervals, options = list(auc.method = "linear"))
    ))),
    0L
  )
  # or when no parameter with a sparse estimator was requested
  expect_equal(
    count_sparse_auc_method_messages(suppressWarnings(pk.nca(
      PKNCAdata(o_conc_sparse, intervals = data.frame(start = 0, end = 4, cmax = TRUE))
    ))),
    0L
  )
  # or when the data are dense
  o_conc_dense <- PKNCAconc(d_sparse, conc~time|id)
  expect_equal(
    count_sparse_auc_method_messages(suppressWarnings(suppressMessages(
      pk.nca(PKNCAdata(o_conc_dense, intervals = d_intervals))
    ))),
    0L
  )
})

test_that("interval_requested_params includes dependencies of what was asked for", {
  d_intervals <- data.frame(start = 0, end = 24, cl.last = TRUE, cmax = FALSE)
  requested <- interval_requested_params(d_intervals)
  # cl.last is calculated from auclast, which nothing asked for directly
  expect_setequal(requested, c("cl.last", "auclast"))
  expect_false("cmax" %in% requested)
  # Single-row and active-column subsets match slicing the row
  d_two <- data.frame(
    start = c(0, 24), end = c(24, 48),
    cl.last = c(TRUE, FALSE), cmax = c(FALSE, TRUE)
  )
  expect_setequal(
    interval_requested_params(d_two, row = 1L, cols = c("cl.last", "cmax")),
    c("cl.last", "auclast")
  )
  expect_identical(
    interval_requested_params(d_two, row = 2L, cols = c("cl.last", "cmax")),
    "cmax"
  )
  expect_identical(
    interval_requested_params(d_two, row = 1L, cols = character(0)),
    character(0)
  )
  # An interval requesting nothing gives nothing
  expect_equal(interval_requested_params(data.frame(start = 0, end = 24)), character())
})

test_that("pk.nca.interval marks each result row with its parameter's sparse flag", {
  d_interval <-
    check.interval.specification(
      data.frame(start = 0, end = 24, cmax = TRUE, sparse_auclast = TRUE)
    )
  # Without the pooled samples the sparse parameter cannot be calculated
  ret_dense <-
    pk.nca.interval(
      conc = c(0, 1.5, 2.5), time = c(0, 1, 2), volume = NULL, duration.conc = NULL,
      dose = 1, time.dose = 0, duration.dose = 0, route = "extravascular",
      interval = d_interval
    )
  expect_equal(ret_dense$PPTESTCD, "cmax")
  expect_equal(attr(ret_dense, "sparse"), FALSE)

  # The pooled samples are given separately from the mean profile, and the
  # sparse parameter is calculated from them
  ret_sparse <-
    pk.nca.interval(
      conc = c(0, 1.5, 2.5), time = c(0, 1, 2), volume = NULL, duration.conc = NULL,
      dose = 1, time.dose = 0, duration.dose = 0, route = "extravascular",
      conc.sparse = c(0, 0, 1, 2, 2, 3), time.sparse = c(0, 0, 1, 1, 2, 2),
      subject = 1:6,
      interval = d_interval
    )
  expect_equal(
    ret_sparse$PPTESTCD,
    c("cmax", "sparse_auclast", "sparse_auc_se", "sparse_auc_df")
  )
  expect_equal(attr(ret_sparse, "sparse"), c(FALSE, TRUE, TRUE, TRUE))
  # cmax comes from the mean profile given in `conc`, not from the pooled samples
  expect_equal(ret_sparse$PPORRES[ret_sparse$PPTESTCD %in% "cmax"], 2.5)
})

test_that("remap_sparse_sources points only the dense concentration sources at the pooled samples", {
  expect_equal(
    remap_sparse_sources(
      list(
        conc = "conc", time = "time",
        conc.group = "conc.group", time.group = "time.group",
        subject = "subject", dose = "dose", options = "options"
      )
    ),
    list(
      conc = "conc.sparse", time = "time.sparse",
      conc.group = "conc.sparse.group", time.group = "time.sparse.group",
      subject = "subject", dose = "dose", options = "options"
    )
  )
  # A source already naming the pooled samples, a parameter name, a constant,
  # and a reference-interval pointer are all left alone
  arglist_other <-
    list(
      conc = "conc.sparse", auc = "sparse_auclast",
      auc.type = I("AUCall"), dose1 = pknca_ref("totdose")
    )
  expect_equal(remap_sparse_sources(arglist_other), arglist_other)
})

test_that("impute_conc_time applies each imputation function in order", {
  # start_conc0 inserts a zero at the interval start; end_conc_drop then removes
  # the measurement at the interval end
  expect_equal(
    impute_conc_time(
      impute_funs = c("PKNCA_impute_method_start_conc0", "PKNCA_impute_method_end_conc_drop"),
      conc = c(1, 2, 3), time = c(1, 2, 4), start = 0, end = 4,
      conc.group = c(1, 2, 3), time.group = c(1, 2, 4), options = list(), drop_missing_start = TRUE
    ),
    data.frame(conc = c(0, 1, 2), time = c(0, 1, 2)),
    ignore_attr = "row.names"
  )
  # An empty chain returns the input unchanged
  expect_equal(
    impute_conc_time(
      impute_funs = character(),
      conc = c(1, 2), time = c(1, 2), start = 0, end = 4,
      conc.group = c(1, 2), time.group = c(1, 2), options = list(), drop_missing_start = TRUE
    ),
    data.frame(conc = c(1, 2), time = c(1, 2))
  )
})

test_that("impute_conc_time carries every per-observation value with its observation", {
  obs <-
    impute_obs_values(
      time = c(1, 2, 4), volume = c(10, 20, 30), duration.conc = c(1, 1, 2),
      include_half.life = c(NA, TRUE, TRUE), exclude_half.life = NULL, lloq = c(0.1, 0.2, 0.3)
    )
  # The added observation at 0 takes the fill values, and the one at 4 is
  # dropped with its values
  expect_equal(
    impute_conc_time(
      impute_funs = c("PKNCA_impute_method_start_conc0", "PKNCA_impute_method_end_conc_drop"),
      conc = c(1, 2, 3), time = c(1, 2, 4), start = 0, end = 4,
      conc.group = c(1, 2, 3), time.group = c(1, 2, 4), options = list(), drop_missing_start = TRUE,
      obs_values = obs$values, obs_fill = obs$fill
    ),
    data.frame(
      conc = c(0, 1, 2), time = c(0, 1, 2),
      volume = c(0, 10, 20), duration.conc = c(NA, 1, 1),
      include_half.life = c(NA, NA, TRUE), lloq = c(NA, 0.1, 0.2)
    ),
    ignore_attr = "row.names"
  )
})

test_that("impute_conc_time gives a missing start row's values to no observation with the methods that treat it as absent", {
  # The missing start row carries values unlike the others' (duration 9, both
  # half-life flags, lloq 9) and no collection volume; without it, the lloq of
  # the profile is constant
  args <-
    list(
      conc = c(NA, 40, 80, 130), time = c(0, 1, 2, 4),
      volume = c(NA, NA, NA, NA), duration.conc = c(9, 1, 1, 1),
      include_half.life = c(TRUE, FALSE, TRUE, TRUE), exclude_half.life = c(TRUE, FALSE, FALSE, FALSE),
      lloq = c(9, 1, 1, 1)
    )
  args_absent <- lapply(X = args, FUN = `[`, -1)
  chains <-
    list(
      "PKNCA_impute_method_start_cmin",
      "PKNCA_impute_method_start_predose",
      "PKNCA_impute_method_start_predose_conc0",
      c("PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_conc0"),
      c("PKNCA_impute_method_start_predose", "PKNCA_impute_method_start_cmin")
    )
  for (current in chains) {
    for (predose in c(TRUE, FALSE)) {
      expect_equal(
        do.call(impute_test_obs_chain, c(list(impute_funs = current, predose = predose), args)),
        do.call(impute_test_obs_chain, c(list(impute_funs = current, predose = predose), args_absent)),
        ignore_attr = "row.names",
        info = paste(c(current, predose), collapse = " ")
      )
    }
  }
  # The added start observation has the fill values, with the lloq of the rows
  # left
  expect_equal(
    do.call(impute_test_obs_chain, c(list(impute_funs = "PKNCA_impute_method_start_cmin", predose = FALSE), args)),
    data.frame(
      conc = c(40, 40, 80, 130), time = c(0, 1, 2, 4), volume = c(0, NA, NA, NA), duration.conc = c(NA, 1, 1, 1),
      include_half.life = c(NA, FALSE, TRUE, TRUE), exclude_half.life = c(NA, FALSE, FALSE, FALSE),
      lloq = c(1, 1, 1, 1)
    ),
    ignore_attr = "row.names"
  )
  expect_equal(
    do.call(impute_test_obs_chain, c(list(impute_funs = "PKNCA_impute_method_start_predose", predose = TRUE), args)),
    data.frame(
      conc = c(5, 40, 80, 130), time = c(0, 1, 2, 4), volume = c(0, NA, NA, NA), duration.conc = c(NA, 1, 1, 1),
      include_half.life = c(NA, FALSE, TRUE, TRUE), exclude_half.life = c(NA, FALSE, FALSE, FALSE),
      lloq = c(1, 1, 1, 1)
    ),
    ignore_attr = "row.names"
  )
  # start_conc0 likewise:  the missing row is dropped and its zero is added
  # with the values of an added observation
  expect_equal(
    do.call(impute_test_obs_chain, c(list(impute_funs = "PKNCA_impute_method_start_conc0", predose = FALSE), args)),
    data.frame(
      conc = c(0, 40, 80, 130), time = c(0, 1, 2, 4), volume = c(0, NA, NA, NA), duration.conc = c(NA, 1, 1, 1),
      include_half.life = c(NA, FALSE, TRUE, TRUE), exclude_half.life = c(NA, FALSE, FALSE, FALSE),
      lloq = c(1, 1, 1, 1)
    ),
    ignore_attr = "row.names"
  )
  expect_equal(
    do.call(impute_test_obs_chain, c(list(impute_funs = "PKNCA_impute_method_start_conc0", predose = FALSE), args)),
    do.call(impute_test_obs_chain, c(list(impute_funs = "PKNCA_impute_method_start_conc0", predose = FALSE), args_absent)),
    ignore_attr = "row.names"
  )
  # A measured start concentration is still replaced with 0 in place, so it
  # keeps its values
  args_measured <- args
  args_measured$conc[1] <- 7
  expect_equal(
    do.call(impute_test_obs_chain, c(list(impute_funs = "PKNCA_impute_method_start_conc0", predose = FALSE), args_measured)),
    data.frame(
      conc = c(0, 40, 80, 130), time = c(0, 1, 2, 4), volume = rep(NA_real_, 4), duration.conc = c(9, 1, 1, 1),
      include_half.life = c(TRUE, FALSE, TRUE, TRUE), exclude_half.life = c(TRUE, FALSE, FALSE, FALSE),
      lloq = c(9, 1, 1, 1)
    ),
    ignore_attr = "row.names"
  )
})

# The results from 0 to 8 of one urine profile with the imputation `impute`,
# as a named list of the values and of the exclusions
impute_test_urine <- function(d_conc, impute) {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id, volume = "vol", duration = "dur"),
      PKNCAdose(data.frame(id = 1, time = 0, dose = 100), dose ~ time | id),
      intervals = data.frame(start = 0, end = 8, ae = TRUE, fe = TRUE, erint = TRUE, ermax = TRUE, cstart = TRUE, auclast = TRUE),
      impute = impute
    )
  res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  list(value = stats::setNames(res$PPORRES, res$PPTESTCD), exclude = stats::setNames(res$exclude, res$PPTESTCD))
}

test_that("a collection with a missing concentration stays in the amount excreted, whatever start imputation is requested", {
  # The collection at 0 has a volume (9) and no concentration:  its amount is
  # unknown, so the amount excreted stays missing, with the reason
  d_conc <- data.frame(id = 1, time = c(0, 2, 4, 8), conc = c(NA, 40, 20, 10), vol = c(9, 1, 1, 1), dur = c(0, 2, 2, 4))
  reason <- "1 of 4 concentrations are missing; At least one concentration associated with a collection volume was missing"
  for (current in c(NA_character_, "start_cmin", "start_predose", "start_predose_conc0", "start_predose,start_cmin")) {
    res <- impute_test_urine(d_conc, current)
    expect_equal(unname(res$value[c("ae", "fe", "erint")]), rep(NA_real_, 3), info = current)
    expect_equal(unname(res$exclude[c("ae", "fe", "erint")]), rep(reason, 3), info = current)
    # The excretion rate of the interval is unknown too
    expect_equal(unname(res$value["ermax"]), NA_real_, info = current)
    expect_equal(unname(res$exclude["ermax"]), reason, info = current)
    # The start row stays, so the start methods see a row there and impute
    # nothing
    expect_equal(unname(res$value[c("cstart", "auclast")]), c(NA_real_, NA_real_), info = current)
  }
  # start_conc0 forces the start to zero by design, so the collection is
  # counted as zero
  res <- impute_test_urine(d_conc, "start_conc0")
  expect_equal(unname(res$value[c("ae", "fe", "cstart")]), c(70, 0.7, 0))
  expect_equal(unname(res$exclude["ae"]), NA_character_)
  # Without the collection there is nothing missing
  res <- impute_test_urine(d_conc[-1, ], "start_cmin")
  expect_equal(unname(res$value["ae"]), 70)
  expect_equal(unname(res$exclude["ae"]), NA_character_)
})

test_that("a profile with any collection volume keeps a missing start row, whatever its own volume", {
  # The start row has neither a concentration nor a volume, but the profile is
  # a set of collections (the other rows have volumes), so the row stays and
  # every chain gives what the start methods give with a row at the start
  d_conc <- data.frame(id = 1, time = c(0, 2, 4, 6, 8), conc = c(NA, 40, 30, 20, 10), vol = c(NA, 6, 7, 8, 9), dur = 2)
  chains <-
    c(
      NA_character_, "start_cmin", "start_predose", "start_predose_conc0", "start_predose,start_cmin",
      "start_conc0", "start_predose,start_conc0"
    )
  for (current in chains) {
    res <- impute_test_urine(d_conc, current)
    conc0 <- current %in% c("start_conc0", "start_predose,start_conc0")
    expect_equal(unname(res$value[c("ae", "fe", "erint")]), rep(NA_real_, 3), info = current)
    expect_equal(
      unname(res$exclude[c("ae", "fe", "erint")]),
      rep(if (conc0) "1 of 5 volumes are missing" else "1 of 5 concentrations and volumes are missing", 3),
      info = current
    )
    expect_equal(unname(res$value["ermax"]), 120, info = current)
    expect_equal(unname(res$value[c("cstart", "auclast")]), if (conc0) c(0, 187.701163) else c(NA_real_, NA_real_), tolerance = 1e-6, info = current)
  }
})

# The plasma results (cstart, cmax, auclast from 0 to 12 with start_cmin) of
# an object whose groups are matrices, with a volume column
impute_test_plasma_results <- function(d_conc) {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id / matrix, volume = "vol", duration = "dur"),
      PKNCAdose(data.frame(id = 1, time = 0, dose = 100), dose ~ time | id),
      intervals = data.frame(start = 0, end = 12, auclast = TRUE, cstart = TRUE, cmax = TRUE),
      impute = "start_cmin"
    )
  res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  res <- res[res$matrix == "plasma", c("PPTESTCD", "PPORRES", "exclude")]
  rownames(res) <- NULL
  res
}

test_that("the plasma groups of an object that also holds urine give what they give alone", {
  d_plasma <- data.frame(id = 1, matrix = "plasma", time = c(0, 0.25, 0.5, 1, 2, 4, 8, 12), conc = c(NA, 40, 80, 130, 200, 240, 150, 60), vol = NA_real_, dur = 0)
  d_urine <- data.frame(id = 1, matrix = "urine", time = c(0, 2, 4, 8, 12), conc = c(NA, 40, 20, 10, 5), vol = c(9, 1, 1, 1, 1), dur = c(0, 2, 2, 4, 4))
  plasma_mixed <- impute_test_plasma_results(rbind(d_plasma, d_urine))
  plasma_alone <- impute_test_plasma_results(d_plasma)
  expect_identical(plasma_mixed, plasma_alone)
  # The plasma missing start row is no row:  start_cmin imputes Cmin (40)
  expect_equal(plasma_alone$PPORRES[plasma_alone$PPTESTCD == "cstart"], 40)
})

test_that("one row with a volume makes a profile one of collections", {
  # A stray volume on one row is enough:  the missing start row stays, so
  # start_cmin imputes nothing and the start concentration is missing
  d_conc <- data.frame(id = 1, time = c(0, 2, 4, 8), conc = c(NA, 40, 20, 10), vol = c(NA, NA, 1, NA), dur = c(0, 2, 2, 4))
  res <- impute_test_urine(d_conc, "start_cmin")
  expect_equal(unname(res$value[c("cstart", "auclast")]), c(NA_real_, NA_real_))
})

test_that("a urine profile with every volume missing follows the rule for a profile without volumes", {
  # Subject 1 has no volume at all, so its profile is not taken for
  # collections:  the missing start row is dropped and start_cmin imputes Cmin
  # (10) there.  Its amount excreted is missing either way, because no volume
  # is known.  Subject 2 is a set of collections and keeps its missing start.
  d_conc <-
    data.frame(
      id = rep(1:2, each = 4), time = c(0, 2, 4, 8), conc = c(NA, 40, 20, 10),
      vol = c(NA, NA, NA, NA, 9, 1, 1, 1), dur = c(0, 2, 2, 4)
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id, volume = "vol", duration = "dur"),
      PKNCAdose(data.frame(id = 1:2, time = 0, dose = 100), dose ~ time | id),
      intervals = data.frame(start = 0, end = 8, ae = TRUE, cstart = TRUE, auclast = TRUE),
      impute = "start_cmin"
    )
  res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  value_1 <- stats::setNames(res$PPORRES[res$id == 1], res$PPTESTCD[res$id == 1])
  value_2 <- stats::setNames(res$PPORRES[res$id == 2], res$PPTESTCD[res$id == 2])
  expect_equal(unname(value_1[c("ae", "cstart", "auclast")]), c(NA, 10, 165.4156), tolerance = 1e-6)
  expect_equal(unname(value_2[c("ae", "cstart", "auclast")]), c(NA_real_, NA_real_, NA_real_))
})

test_that("impute_obs_values keeps only the per-observation values, with the value an added observation gets", {
  # A constant lloq is the added observation's lloq; one lloq for the whole
  # profile is not per observation
  expect_equal(
    impute_obs_values(
      time = c(1, 2), volume = NULL, duration.conc = NULL,
      include_half.life = NULL, exclude_half.life = c(FALSE, TRUE), lloq = c(0.5, 0.5)
    ),
    list(
      values = data.frame(exclude_half.life = c(FALSE, TRUE), lloq = c(0.5, 0.5)),
      fill = list(exclude_half.life = NA, lloq = 0.5)
    )
  )
  expect_equal(
    impute_obs_values(
      time = c(1, 2), volume = NULL, duration.conc = NULL,
      include_half.life = NULL, exclude_half.life = NULL, lloq = 0.5
    ),
    list(values = NULL, fill = list())
  )
})

test_that("impute_align_obs follows observations by time, or in order when a step changes times in place", {
  before <- data.frame(conc = c(1, 2, 3), time = c(1, 2, 4), volume = c(10, 20, 30))
  fill <- list(volume = 0)
  # Times changed in place
  expect_equal(
    impute_align_obs(
      before = before, after = data.frame(conc = c(1, 2, 3), time = c(1.1, 2.1, 4.1)),
      fill = fill, method = "m"
    ),
    data.frame(conc = c(1, 2, 3), time = c(1.1, 2.1, 4.1), volume = c(10, 20, 30))
  )
  # Added and dropped in one step:  the observation at the new time is added,
  # and the dropped one's volume is said to be dropped
  expect_warning(
    ret <-
      impute_align_obs(
        before = before, after = data.frame(conc = c(0, 1), time = c(0, 1)),
        fill = fill, method = "m"
      ),
    regexp = "Imputation with m both added and dropped observations, so the values of volume of the dropped observations (at times 2, 4) are not carried to the added observations (at times 0)",
    fixed = TRUE,
    class = "pknca_warning_impute_obs_values_dropped"
  )
  expect_equal(ret, data.frame(conc = c(0, 1), time = c(0, 1), volume = c(0, 10)))
  # Adding one observation and dropping another keeps the number of
  # observations, but the observation that kept its time moved, so it is not
  # an in-place change
  expect_warning(
    ret <-
      impute_align_obs(
        before = before, after = data.frame(conc = c(0, 1, 2), time = c(0, 1, 2)),
        fill = fill, method = "m"
      ),
    class = "pknca_warning_impute_obs_values_dropped"
  )
  expect_equal(ret, data.frame(conc = c(0, 1, 2), time = c(0, 1, 2), volume = c(0, 10, 20)))
  # Some times changed in place, and the others kept their positions
  expect_equal(
    impute_align_obs(
      before = before, after = data.frame(conc = c(1, 2, 3), time = c(1, 2.1, 4)),
      fill = fill, method = "m"
    ),
    data.frame(conc = c(1, 2, 3), time = c(1, 2.1, 4), volume = c(10, 20, 30))
  )
  # Repeated times identify no single observation, so a step that keeps them
  # keeps the values in order
  expect_equal(
    impute_align_obs(
      before = data.frame(conc = c(1, 2, 3), time = c(0, 0, 1), volume = c(10, 20, 30)),
      after = data.frame(conc = c(0, 0, 3), time = c(0, 0, 1)),
      fill = fill, method = "m"
    ),
    data.frame(conc = c(0, 0, 3), time = c(0, 0, 1), volume = c(10, 20, 30))
  )
  # A numeric value that is missing in a dropped observation differs from a
  # fill of 0, and one equal to the fill does not
  expect_warning(
    impute_align_obs(
      before = data.frame(conc = c(1, 2), time = c(1, 2), volume = c(10, NA)),
      after = data.frame(conc = c(0, 1, 5), time = c(0, 1, 5)),
      fill = fill, method = "m"
    ),
    class = "pknca_warning_impute_obs_values_dropped"
  )
  expect_no_warning(
    impute_align_obs(
      before = data.frame(conc = c(1, 2), time = c(1, 2), volume = c(10, 0)),
      after = data.frame(conc = c(0, 1, 5), time = c(0, 1, 5)),
      fill = fill, method = "m"
    )
  )
  # No warning when the dropped observation has the added one's value (a flag
  # that is FALSE is the same as one that is NA)
  expect_no_warning(
    impute_align_obs(
      before = data.frame(conc = c(1, 2), time = c(1, 2), include_half.life = c(TRUE, FALSE)),
      after = data.frame(conc = c(0, 1, 5), time = c(0, 1, 5)),
      fill = list(include_half.life = NA), method = "m"
    )
  )
})

test_that("bind_interval_result repeats the interval columns for every result row", {
  expect_equal(
    bind_interval_result(
      data.frame(start = 0, end = 24),
      data.frame(PPTESTCD = c("cmax", "tmax"), PPORRES = c(2, 1))
    ),
    data.frame(
      start = c(0, 0), end = c(24, 24),
      PPTESTCD = c("cmax", "tmax"), PPORRES = c(2, 1)
    )
  )
  # A zero-row calculation keeps the columns and adds no rows
  expect_equal(
    nrow(bind_interval_result(data.frame(start = 0, end = 24), data.frame(PPTESTCD = character()))),
    0L
  )
})

test_that("Unexpected interval columns now not cause an error (#238)", {
  d_conc <-
    data.frame(
      ID = 1L,
      time = 0:6,
      conc = c(0, 0.7, 0.71, 0.85, 1, 0.76, 0.74)
    )
  d_dose <- data.frame(dose = 1)
  d_intervals <- data.frame(start = 0, end = 6, cmax = TRUE, aucinf = TRUE)
  o_conc <- PKNCAconc(d_conc, formula = conc~time|ID)
  o_dose <- PKNCAdose(d_dose, formula = dose~.)
  expect_error(PKNCAdata(o_conc, o_dose, intervals = d_intervals),
               "The following columns in 'intervals' are not allowed:"
  )
})

test_that("aucint works within pk.calc.all for all zero concentrations with interpolated or extrapolated concentrations", {
  # AUCint.inf.obs
  d_interval <- data.frame(start = 0, end = 4, aucint.inf.obs = TRUE)
  d_conctime <- data.frame(conc = c(0, 0, 0, 0), time = 0:3)
  o_conc <- PKNCAconc(d_conctime, conc~time)
  o_data <- PKNCAdata(o_conc, intervals = d_interval)
  suppressWarnings(suppressMessages(
    o_nca <- pk.nca(o_data)
  ))
  results <- setNames(as.data.frame(o_nca)$PPORRES, nm = as.data.frame(o_nca)$PPTESTCD)
  zero_names <- c("clast.obs", "aucint.inf.obs")
  na_names <- setdiff(names(results), zero_names)
  expect_equal(
    results[zero_names],
    setNames(rep(0, length(zero_names)), zero_names)
  )
  expect_equal(
    results[na_names],
    setNames(rep(NA_real_, length(na_names)), na_names)
  )

  # AUCint.inf.pred
  d_interval <- data.frame(start = 0, end = 4, aucint.inf.pred = TRUE)
  d_conctime <- data.frame(conc = c(0, 0, 0, 0), time = 0:3)
  o_conc <- PKNCAconc(d_conctime, conc~time)
  o_data <- PKNCAdata(o_conc, intervals = d_interval)
  suppressWarnings(suppressMessages(
    o_nca <- pk.nca(o_data)
  ))
  expect_equal(
    as.data.frame(o_nca)$PPORRES,
    c(rep(NA_real_, 12), 0)
  )
})

test_that("The option keep_interval_cols is respected", {
  d_interval <- data.frame(start = 0, end = 4, cmax = TRUE, foo = "A")
  d_conctime <- data.frame(conc = c(0, 0, 0, 0), time = 0:3)
  o_conc <- PKNCAconc(d_conctime, conc~time)
 expect_error(PKNCAdata(o_conc, intervals = d_interval),
              "The following columns in 'intervals' are not allowed:")

  o_data <- PKNCAdata(o_conc, intervals = d_interval, options = list(keep_interval_cols = "foo"))
  suppressWarnings(suppressMessages(
    o_nca <- pk.nca(o_data)
  ))
  expect_equal(o_nca$result$foo, "A")
  expect_true("foo" %in% names(summary(o_nca)))
})

test_that("dose is calculable", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = data.frame(start = 0, end = Inf, totdose = TRUE))
  myresult <- pk.nca(mydata)

  # One dose in the interval
  expect_equal(as.data.frame(myresult)$PPORRES, rep(1, 2))
  expect_equal(as.data.frame(myresult)$PPTESTCD, rep("totdose", 2))

  # Don't give dose data
  mydata <- PKNCAdata(myconc, intervals = data.frame(start = 0, end = Inf, totdose = TRUE))
  suppressMessages(myresult <- pk.nca(mydata))
  expect_equal(as.data.frame(myresult)$PPORRES, rep(NA_real_, 2))
  expect_equal(as.data.frame(myresult)$PPTESTCD, rep("totdose", 2))

  # Multiple doses in the interval
  tmpdose_second <- tmpdose
  tmpdose_second$time <- 1
  mydose <- PKNCAdose(rbind(tmpdose, tmpdose_second), formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose, intervals = data.frame(start = 0, end = Inf, totdose = TRUE))
  myresult <- pk.nca(mydata)
  expect_equal(as.data.frame(myresult)$PPORRES, rep(2, 2))
  expect_equal(as.data.frame(myresult)$PPTESTCD, rep("totdose", 2))
})

test_that("do not give rbind error when interval columns have attributes (#381)", {
  o_conc <- PKNCAconc(data = data.frame(conc = 1, time = 0), conc~time)
  d_interval <- data.frame(start = 0, end = Inf, cmax = TRUE, tmax = TRUE)
  attr(d_interval$start, "label") <- "start"
  o_data <- PKNCAdata(o_conc, intervals = d_interval)
  suppressMessages(o_nca <- pk.nca(o_data))
  # interval attributes are preserved
  expect_equal(
    attributes(as.data.frame(o_nca)$start),
    list(label = "start")
  )
})

test_that("pk.nca produces the PPANMETH column", {
  # --- Setup shared concentration and dose data ---
  tmpconc <- generate.conc(1, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)

  # --- PPANMETH differentiates based on the AUC method used ---
  mydata_linear <- PKNCAdata(myconc, mydose, intervals=data.frame(start=0, end=24, auclast=TRUE), options=list(auc.method="linear"))
  mydata_linlog <- PKNCAdata(myconc, mydose, intervals=data.frame(start=0, end=24, auclast=TRUE), options=list(auc.method="lin up/log down"))
  res_linear <- pk.nca(mydata_linear)
  res_linlog <- pk.nca(mydata_linlog)
  expect_true("PPANMETH" %in% names(res_linear$result))
  expect_true("PPANMETH" %in% names(res_linlog$result))
  expect_true(any(grepl("AUC: linear", res_linear$result$PPANMETH, fixed=TRUE)))
  expect_true(any(grepl("AUC: lin up/log down", res_linlog$result$PPANMETH, fixed=TRUE)))

  # --- PPANMETH distinguishes how the half.life was adjusted ---
  tmpconc$include_hl <- tmpconc$time <= 22
  tmpconc$exclude_hl <- tmpconc$time == 22
  myconc_base <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  myconc_incl <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID, include_half.life="include_hl")
  myconc_excl <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID, exclude_half.life="exclude_hl")
  mydata_base <- PKNCAdata(myconc_base, mydose, intervals=data.frame(start=0, end=24, lambda.z=TRUE))
  mydata_incl <- PKNCAdata(myconc_incl, mydose, intervals=data.frame(start=0, end=24, lambda.z=TRUE))
  mydata_excl <- PKNCAdata(myconc_excl, mydose, intervals=data.frame(start=0, end=24, lambda.z=TRUE))
  res_base <- pk.nca(mydata_base)
  res_incl <- pk.nca(mydata_incl)
  res_excl <- pk.nca(mydata_excl)
  expect_true("PPANMETH" %in% names(res_base$result))
  expect_true("PPANMETH" %in% names(res_incl$result))
  expect_true("PPANMETH" %in% names(res_excl$result))
  expect_equal(
    unique(res_base$result$PPANMETH[res_base$result$PPTESTCD %in% c("lambda.z", "half.life", "r.squared")]),
    ""
  )
  expect_equal(
    unique(res_incl$result$PPANMETH[res_incl$result$PPTESTCD %in% c("lambda.z", "half.life", "r.squared")]),
    "Lambda z: Manual selection"
  )
  expect_equal(
    unique(res_excl$result$PPANMETH[res_excl$result$PPTESTCD %in% c("lambda.z", "half.life", "r.squared")]),
    ""
  )
  expect_equal(
    unique(res_base$result$PPANMETH[res_base$result$PPTESTCD %in% c("tmax", "cmax")]),
    ""
  )
  expect_equal(
    unique(res_incl$result$PPANMETH[res_incl$result$PPTESTCD %in% c("tmax", "cmax")]),
    ""
  )
  expect_equal(
    unique(res_excl$result$PPANMETH[res_excl$result$PPTESTCD %in% c("tmax", "cmax")]),
    ""
  )

  # --- PPANMETH specifies if an imputation method was used in the interval ---
  # c0's calculation function sets no "method" attribute at run time, so
  # PPANMETH falls back to the registered formula_note (documenting the
  # method-selection order) instead of being empty.  c0 is never calculated
  # from imputed data, so its PPANMETH omits the imputation prefix while
  # imputed parameters (such as cmax) report it.
  c0_formula_note <- get.interval.cols()[["c0"]]$formula_note
  o_data <- PKNCAdata(myconc, mydose, intervals=data.frame(start=0, end=24, c0=TRUE, cmax=TRUE))
  o_data_impute <- PKNCAdata(myconc, mydose, intervals=data.frame(start=0, end=24, c0=TRUE, cmax=TRUE), impute="start_conc0")
  res <- pk.nca(o_data)
  res_impute <- pk.nca(o_data_impute)
  expect_true("PPANMETH" %in% names(res$result))
  expect_equal(res$result$PPANMETH[res$result$PPTESTCD == "c0"], c0_formula_note)
  expect_equal(res$result$PPANMETH[res$result$PPTESTCD == "cmax"], "")
  expect_equal(res_impute$result$PPANMETH[res_impute$result$PPTESTCD == "c0"], c0_formula_note)
  expect_equal(res_impute$result$PPANMETH[res_impute$result$PPTESTCD == "cmax"], "Imputation: start_conc0")

  # --- PPANMETH reports based on the parameter dependencies ---
  mydata <- PKNCAdata(
    myconc_incl, mydose,
    intervals=data.frame(start=0, end=24, c0 = TRUE, half.life = TRUE, aucinf.pred=TRUE),
    impute = "start_conc0"
  )
  res <- pk.nca(mydata)
  expect_equal(
    res$result$PPANMETH[res$result$PPTESTCD == "c0"],
    c0_formula_note
  )
  expect_equal(
    res$result$PPANMETH[res$result$PPTESTCD == "half.life"],
    "Imputation: start_conc0. Lambda z: Manual selection"
  )
  expect_equal(
    res$result$PPANMETH[res$result$PPTESTCD == "aucinf.pred"],
    "Imputation: start_conc0. AUC: lin up/log down"
  )
})

test_that("pk.nca can be run for each parameter independently (#473)", {
  
  # ── Dense data setup ──────────────────────────────────────────────────────
  d_conc <- Theoph[Theoph$Subject %in% "1", ]
  d_conc <- rbind(d_conc, mutate(d_conc, Time = Time + 25))
  d_conc$volume   <- 1
  d_conc$duration <- 1
  d_dose <- data.frame(
    Subject  = "1",
    Time     = c(0, 25),
    Dose     = 5,
    duration = 1
  )
  o_conc_dense <- PKNCAconc(
    d_conc,
    formula  = conc~Time|Subject,
    volume   = "volume",
    duration = "duration"
  )
  o_dose_dense <- PKNCAdose(
    d_dose,
    formula  = Dose~Time|Subject,
    route    = "intravascular",
    duration = "duration"
  )
  
  # ── Sparse data setup ─────────────────────────────────────────────────────
  # Each subject measured at DIFFERENT time points
  # → no shared times → off-diagonal covariance = 0
  # → no warning fires → df calculable (NA only when n=1, silently)
  d_sparse <- data.frame(
    conc = c(
      1.0, 3.0, 2.0, 0.5,    # Subject A
      2.0, 2.5, 1.5, 0.8,    # Subject B
      1.5, 3.5, 1.8, 0.6     # Subject C
    ),
    time = c(
      0,  3,  7, 11,          # Subject A — unique times
      1,  4,  8, 12,          # Subject B — unique times
      2,  5,  9, 10           # Subject C — unique times
    ),
    Subject = c(rep("A", 4), rep("B", 4), rep("C", 4))
  )
  d_dose_sparse <- data.frame(
    Subject  = c("A", "B", "C"),
    time     = c(0, 0, 0),
    Dose     = c(5, 5, 5),
    duration = c(1, 1, 1)
  )
  
  o_conc_sparse <- PKNCAconc(
    d_sparse,
    formula = conc~time|Subject,
    sparse  = TRUE
  )
  o_dose_sparse <- PKNCAdose(
    d_dose_sparse,
    formula  = Dose~time|Subject,
    route    = "extravascular",
    duration = "duration"
  )
  
  # ── Params that cannot be tested independently ────────────────────────────
  # These require special data structures or multi-dose designs
  # and are tested in dedicated tests elsewhere
  # A secondary parameter needs a reference interval to take its comparator
  # from, so one interval alone cannot calculate any of them; they are covered
  # in test-secondary-parameters.R.  Derived from the classification so that a
  # newly registered secondary parameter is excluded without editing this list.
  parameter_table <- pknca_parameter_table()
  non_pknca_covered_params <- c(
    "time.above",
    "sparse_auc_se", "sparse_auc_df",
    "sparse_aumc_se", "sparse_aumc_df",
    "ceoi",
    parameter_table$parameter[parameter_table$secondary]
  )
  
  all_params <- setdiff(
    names(get.interval.cols()),
    c("start", "end", non_pknca_covered_params)
  )
  
  # ── Classify params as sparse or dense ───────────────────────────────────
  # A parameter is tested with sparse data when it is registered sparse-only or
  # when only a sparse estimator produces it (the `_se`/`_df` companions).
  all_interval_cols <- get.interval.cols()
  needs_sparse <- sparse_only_params()
  sparse_params <- Filter(
    function(p) isTRUE(all_interval_cols[[p]]$sparse) || (p %in% needs_sparse),
    all_params
  )
  # The deprecated names calculate what their replacements do, and warn
  dense_params <- setdiff(all_params, c(sparse_params, names(parameter_renames())))
  
  # ── Intervals ─────────────────────────────────────────────────────────────
  intervals_dense  <- data.frame(start = c(0, 25), end = c(25, Inf))
  
  # sparse_auclast and sparse_aumclast must be TRUE so that
  # dependent params (cl.sparse.last, mrt.sparse.last etc.)
  # have their dependencies available in the pipeline
  intervals_sparse <- data.frame(
    start           = 0,
    end             = 12,
    sparse_auclast  = TRUE,
    sparse_aumclast = TRUE
  )
  
  # ── Test dense params with dense data ────────────────────────────────────
  dense_params <- expect_registry_members(
    dense_params,
    required = c("auclast", "cmax", "half.life")
  )
  needs_finite <- finite_interval_params()
  for (param in dense_params) {
    # A parameter that needs a finite interval end is requested only on the
    # interval that has one
    intervals_with_param <-
      intervals_dense[!(param %in% needs_finite & is.infinite(intervals_dense$end)), ]
    intervals_with_param[[param]] <- TRUE
    o_data <- PKNCAdata(o_conc_dense, o_dose_dense,
                        intervals = intervals_with_param)
    expect_no_error(
      param_res <- pk.nca(o_data)
    )
    expect_false(
      all(is.na(param_res$result$PPORRES)),
      info = paste0("Parameter ", param, " can be calculated independently")
    )
  }

  # ── Test sparse params with sparse data ──────────────────────────────────
  # Several of these are deprecated but must keep calculating; the deprecation
  # warning itself is tested in test-sparse.R
  sparse_params <- expect_registry_members(
    sparse_params,
    required = c("sparse_auclast", "cl.sparse.last")
  )
  for (param in sparse_params) {
    intervals_with_param <- intervals_sparse
    intervals_with_param[[param]] <- TRUE
    o_data <-
      without_sparse_deprecation(
        PKNCAdata(o_conc_sparse, o_dose_sparse, intervals = intervals_with_param)
      )
    expect_no_error(
      param_res <- without_sparse_auc_method_note(pk.nca(o_data))
    )
    expect_false(
      all(is.na(param_res$result$PPORRES)),
      info = paste0("Parameter ", param, " can be calculated independently")
    )
  }
})


test_that("Cannot include and exclude half-life points at the same time (#406)", {
  o_conc <- PKNCAconc(data = data.frame(conc = 1, time = 0, inex = TRUE), conc~time, include_half.life = "inex", exclude_half.life = "inex")
  d_interval <- data.frame(start = 0, end = Inf, half.life = TRUE)
  o_data <- PKNCAdata(o_conc, intervals = d_interval)
  expect_error(
    suppressMessages(pk.nca(o_data)),
    regexp = "Cannot both include and exclude half-life points for the same interval"
  )
})

test_that("pk.nca.interval covers route, volume.group, duration.conc.group, dose.group, duration.dose.group, route.group branches", {
  # Lines 449, 457, 459, 461, 467, 469 in pk.calc.all.R are only reached when a
  # registered NCA function has one of these names as a formal argument.
  # Register a temporary test function that accepts all six, save and restore state.
  fn_name <- "pknca_test_grp_args_cov_fn_"
  assign(
    fn_name,
    function(conc, time, route, volume.group, duration.conc.group,
             dose.group, duration.dose.group, route.group) {
      sum(conc, na.rm = TRUE)
    },
    envir = .GlobalEnv
  )
  local_interval_cols()
  on.exit(rm(list = fn_name, envir = .GlobalEnv), add = TRUE)

  add.interval.col(
    "pknca_test_grp_args_cov_col_",
    FUN = fn_name,
    unit_type = "conc",
    pretty_name = "Test: group arg branches",
    desc = "Coverage test for group arg branches"
  )

  d <- as.data.frame(datasets::Theoph[datasets::Theoph$Subject == "1", ])
  d$volume <- 1
  d$duration <- 1
  d_dose <- d[d$Time == 0, , drop = FALSE]

  o_conc <- PKNCAconc(d, formula = conc~Time|Subject, volume = "volume", duration = "duration")
  o_dose <- PKNCAdose(d_dose, formula = Dose~Time|Subject, route = "intravascular", duration = "duration")
  o_data <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 24, pknca_test_grp_args_cov_col_ = TRUE)
  )
  result <- pk.nca(o_data)
  expect_true("pknca_test_grp_args_cov_col_" %in% as.data.frame(result)$PPTESTCD)
})

test_that("pk.nca sorts group data by time so unsorted input works (#568)", {
  conc_data <-
    data.frame(
      MRRLT = c(16, -0.8, 3, 6, 8, 12, 20, 25),
      AVAL = c(120, 260, 340, 300, 210, 150, 110, 90)
    )
  conc_sorted <- conc_data[order(conc_data$MRRLT), ]
  dose_data <- data.frame(EXDOSE = 1)

  run_nca <- function(cdat) {
    o_conc <- PKNCAconc(cdat, AVAL ~ MRRLT)
    o_dose <- PKNCAdose(dose_data, EXDOSE ~ .)
    intervals <-
      data.frame(
        start = 0, end = 24,
        aucint.all = TRUE, aucint.last = TRUE, aucint.inf.obs = TRUE,
        cmax = TRUE, half.life = TRUE
      )
    o_data <-
      PKNCAdata(
        o_conc, o_dose, intervals = intervals,
        options = list(auc.method = "linear")
      )
    as.data.frame(suppressWarnings(pk.nca(o_data)))
  }

  # Previously errored with "Assertion on 'time' failed: Must be sorted."
  res_unsorted <- expect_no_error(run_nca(conc_data))
  res_sorted <- run_nca(conc_sorted)

  # aucint* parameters (which use the group-level time/conc) are calculable and
  # identical regardless of the input ordering.
  expect_equal(
    res_unsorted$PPORRES[res_unsorted$PPTESTCD == "aucint.all"],
    4523.263157894737
  )
  # Every parameter matches the pre-sorted calculation.
  merged <-
    merge(
      res_unsorted[, c("PPTESTCD", "PPORRES")],
      res_sorted[, c("PPTESTCD", "PPORRES")],
      by = "PPTESTCD", suffixes = c(".uns", ".srt")
    )
  expect_equal(merged$PPORRES.uns, merged$PPORRES.srt)
})

test_that("mrt.md and vss.md get tau from the intervals or the dose times (#151)", {
  # Steady-state profile for a one-compartment IV bolus with CL=0.5, V=10
  # (k=0.05) dosed 100 every 24 hours, so the true MRT is 1/k = 20 and the true
  # Vss is V = 10.
  tau <- 24
  d_time <- c(0, 0.5, 1, 2, 4, 6, 8, 12, 18, 24)
  d_conc <- 10/(1 - exp(-0.05*tau))*exp(-0.05*d_time)

  # A single dose in the dosing data (the common steady-state design): tau
  # cannot be detected, so it comes from the interval specification.
  o_conc_1 <- PKNCAconc(data.frame(subj=1, time=d_time, conc=d_conc), conc~time|subj)
  o_dose_1 <- PKNCAdose(data.frame(subj=1, time=0, dose=100), dose~time|subj, route="intravascular")
  interval_tau <-
    data.frame(
      start=0, end=tau, tau=tau,
      auclast=TRUE, aumclast=TRUE, aucinf.obs=TRUE, cl.last=TRUE,
      mrt.md.inf.obs=TRUE, vss.md.inf.obs=TRUE
    )
  res_1 <- as.data.frame(pk.nca(PKNCAdata(o_conc_1, o_dose_1, intervals=interval_tau)))
  value_1 <- stats::setNames(res_1$PPORRES, res_1$PPTESTCD)

  # The multiple-dose equation recovers the model's true MRT and Vss exactly
  # here; the single-dose parameters over the same interval do not (mrt.last is
  # AUMClast/AUClast = 9.66).
  expect_equal(value_1[["mrt.md.inf.obs"]], 20, tolerance=1e-8)
  expect_equal(value_1[["vss.md.inf.obs"]], 10, tolerance=1e-8)
  # The wiring is what is under test: confirm the reported value is the
  # multiple-dose equation applied to this interval's own AUC and AUMC.
  expect_equal(
    value_1[["mrt.md.inf.obs"]],
    value_1[["aumclast"]]/value_1[["auclast"]] +
      tau*(value_1[["aucinf.obs"]] - value_1[["auclast"]])/value_1[["auclast"]]
  )
  expect_equal(value_1[["vss.md.inf.obs"]], value_1[["cl.last"]]*value_1[["mrt.md.inf.obs"]])

  # The same profile as the last of four q24h doses: tau is detected from the
  # dose times, so no tau column is needed.
  o_conc_4 <-
    PKNCAconc(data.frame(subj=1, time=3*tau + d_time, conc=d_conc), conc~time|subj)
  o_dose_4 <-
    PKNCAdose(
      data.frame(subj=1, time=(0:3)*tau, dose=100),
      dose~time|subj, route="intravascular"
    )
  interval_detect <-
    data.frame(
      start=3*tau, end=4*tau,
      auclast=TRUE, aumclast=TRUE, aucinf.obs=TRUE, cl.last=TRUE,
      mrt.md.inf.obs=TRUE, vss.md.inf.obs=TRUE
    )
  res_4 <- as.data.frame(pk.nca(PKNCAdata(o_conc_4, o_dose_4, intervals=interval_detect)))
  value_4 <- stats::setNames(res_4$PPORRES, res_4$PPTESTCD)
  expect_equal(value_4[["mrt.md.inf.obs"]], value_1[["mrt.md.inf.obs"]])
  expect_equal(value_4[["vss.md.inf.obs"]], value_1[["vss.md.inf.obs"]])

  # A tau column overrides detection:  with tau = 12 the 24-hour interval is
  # not one dosing interval
  interval_override <- interval_detect
  interval_override$tau <- 12
  res_override <-
    as.data.frame(pk.nca(PKNCAdata(o_conc_4, o_dose_4, intervals=interval_override)))
  value_override <- stats::setNames(res_override$PPORRES, res_override$PPTESTCD)
  expect_equal(value_override[["mrt.md.inf.obs"]], NA_real_)
  expect_equal(
    res_override$exclude[res_override$PPTESTCD == "mrt.md.inf.obs"],
    "The interval is not one dosing interval (end - start must equal tau)"
  )
  # With tau = 12 and an interval 12 hours long, the tau column is used in
  # place of the detected 24
  interval_override_12 <-
    data.frame(
      start=3*tau, end=3*tau + 12, tau=12,
      aucint.inf.obs=TRUE, aumcint.inf.obs=TRUE, aucinf.obs=TRUE,
      mrt.md.inf.obs=TRUE
    )
  res_override_12 <-
    as.data.frame(pk.nca(PKNCAdata(o_conc_4, o_dose_4, intervals=interval_override_12)))
  value_override_12 <- stats::setNames(res_override_12$PPORRES, res_override_12$PPTESTCD)
  expect_equal(
    value_override_12[["mrt.md.inf.obs"]],
    value_override_12[["aumcint.inf.obs"]]/value_override_12[["aucint.inf.obs"]] +
      12*(value_override_12[["aucinf.obs"]] - value_override_12[["aucint.inf.obs"]]) /
        value_override_12[["aucint.inf.obs"]]
  )
  expect_false(is.na(value_override_12[["mrt.md.inf.obs"]]))

  # Without a tau column and without repeating doses, the parameter is NA
  # rather than silently falling back to the single-dose equation.
  interval_no_tau <- interval_tau
  interval_no_tau$tau <- NULL
  expect_warning(
    res_na <- as.data.frame(pk.nca(PKNCAdata(o_conc_1, o_dose_1, intervals=interval_no_tau))),
    class="pknca_warning_tau_undetermined"
  )
  value_na <- stats::setNames(res_na$PPORRES, res_na$PPTESTCD)
  expect_equal(value_na[["mrt.md.inf.obs"]], NA_real_)
  expect_equal(value_na[["vss.md.inf.obs"]], NA_real_)
  # The single-dose parameters in the same interval are unaffected
  expect_equal(value_na[["auclast"]], value_1[["auclast"]])
})

test_that("mrt.md.inf.pred and vss.md.inf.pred get tau the same way (#151)", {
  tau <- 12
  d_time <- c(0, 0.5, 1, 2, 4, 6, 9, 12)
  d_conc <- 10/(1 - exp(-0.1*tau))*exp(-0.1*d_time)
  o_conc <- PKNCAconc(data.frame(subj=1, time=d_time, conc=d_conc), conc~time|subj)
  o_dose <- PKNCAdose(data.frame(subj=1, time=0, dose=50), dose~time|subj, route="intravascular")
  interval <-
    data.frame(
      start=0, end=tau, tau=tau,
      auclast=TRUE, aumclast=TRUE, aucinf.pred=TRUE, cl.last=TRUE,
      mrt.md.inf.pred=TRUE, vss.md.inf.pred=TRUE
    )
  res <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals=interval)))
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  expect_equal(
    value[["mrt.md.inf.pred"]],
    value[["aumclast"]]/value[["auclast"]] +
      tau*(value[["aucinf.pred"]] - value[["auclast"]])/value[["auclast"]]
  )
  expect_equal(value[["vss.md.inf.pred"]], value[["cl.last"]]*value[["mrt.md.inf.pred"]])
  expect_false(is.na(value[["mrt.md.inf.pred"]]))
})

test_that("mrt.ivmd and vss.ivmd correct the multiple-dose MRT for the infusion duration (#151)", {
  # The same steady-state one-compartment profile as above (CL=0.5, V=10,
  # k=0.05, 100 q24h) given as a 4 hour infusion instead of a bolus.  The true
  # MRT is still 1/k = 20 and the true Vss is still V = 10.
  tau <- 24
  duration <- 4
  d_time <- c(0, 1, 2, 3, 4, 5, 6, 8, 12, 18, 24)
  # Superposition of the single-dose infusion profile over many prior doses
  conc_single <- function(t) {
    rate <- 100/duration
    ifelse(
      t <= duration,
      rate/0.5*(1 - exp(-0.05*t)),
      rate/0.5*(1 - exp(-0.05*duration))*exp(-0.05*(t - duration))
    )
  }
  d_conc <- rowSums(sapply(0:400, function(i) conc_single(d_time + i*tau)))

  o_conc <- PKNCAconc(data.frame(subj=1, time=d_time, conc=d_conc), conc~time|subj)
  o_dose <-
    PKNCAdose(
      data.frame(subj=1, time=0, dose=100, duration=duration),
      dose~time|subj, route="intravascular", duration="duration"
    )
  interval_obs <-
    data.frame(
      start=0, end=tau, tau=tau, cl.int.inf.obs=TRUE,
      mrt.md.inf.obs=TRUE, vss.md.inf.obs=TRUE,
      mrt.ivmd.inf.obs=TRUE, vss.ivmd.inf.obs=TRUE
    )
  interval_pred <-
    data.frame(
      start=0, end=tau, tau=tau, cl.int.inf.pred=TRUE,
      mrt.ivmd.inf.pred=TRUE, vss.ivmd.inf.pred=TRUE
    )
  res_obs <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals=interval_obs)))
  res_pred <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals=interval_pred)))
  value_obs <- stats::setNames(res_obs$PPORRES, res_obs$PPTESTCD)
  value_pred <- stats::setNames(res_pred$PPORRES, res_pred$PPTESTCD)

  # The IV form hits the true MRT and Vss; the non-IV form is high by
  # duration/2 and by cl.int.inf.obs*duration/2 respectively.
  expect_equal(value_obs[["mrt.ivmd.inf.obs"]], 20, tolerance=1e-3)
  expect_equal(value_obs[["vss.ivmd.inf.obs"]], 10, tolerance=1e-3)
  expect_equal(value_obs[["mrt.ivmd.inf.obs"]], value_obs[["mrt.md.inf.obs"]] - duration/2)
  expect_equal(
    value_obs[["vss.md.inf.obs"]] - value_obs[["vss.ivmd.inf.obs"]],
    value_obs[["cl.int.inf.obs"]]*duration/2
  )
  expect_equal(value_obs[["vss.ivmd.inf.obs"]], value_obs[["cl.int.inf.obs"]]*value_obs[["mrt.ivmd.inf.obs"]])
  expect_equal(value_pred[["vss.ivmd.inf.pred"]], value_pred[["cl.int.inf.pred"]]*value_pred[["mrt.ivmd.inf.pred"]])

  # tau reaches the IV form the same way it reaches the non-IV form.  The
  # warning is the same for every requested parameter that takes tau, so it is
  # given once for the group; collect them all so that none escapes.
  interval_no_tau <- interval_obs
  interval_no_tau$tau <- NULL
  collected_na <- collect_conditions(
    as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals=interval_no_tau))),
    class = "warning"
  )
  res_na <- collected_na$value
  expect_equal(collected_na$classes, "pknca_warning_tau_undetermined",
               info="one warning for the group, not one per parameter taking tau")
  value_na <- stats::setNames(res_na$PPORRES, res_na$PPTESTCD)
  expect_equal(value_na[["mrt.ivmd.inf.obs"]], NA_real_)
  expect_equal(value_na[["vss.ivmd.inf.obs"]], NA_real_)

  interval_pred_no_tau <- interval_pred
  interval_pred_no_tau$tau <- NULL
  expect_warning(
    res_pred_na <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals=interval_pred_no_tau))),
    class="pknca_warning_tau_undetermined"
  )
  value_pred_na <- stats::setNames(res_pred_na$PPORRES, res_pred_na$PPTESTCD)
  expect_equal(value_pred_na[["mrt.ivmd.inf.pred"]], NA_real_)
  expect_equal(value_pred_na[["vss.ivmd.inf.pred"]], NA_real_)
})

# One-compartment model (k = 0.2/h, V = 10 L) with segments of constant-rate
# infusion (or a bolus when the duration is 0).  The true MRT is 1/k = 5 and the
# true Vss is V = 10.
conc_one_comp_segments <- function(tt, segs, k = 0.2, V = 10) {
  vapply(
    X = tt,
    FUN.VALUE = 1,
    FUN = function(t) {
      sum(mapply(
        FUN = function(s, d, dose) {
          if (t <= s) return(0)
          if (d == 0) return(dose/V*exp(-k*(t - s)))
          te <- min(t, s + d)
          dose/d/(k*V)*(1 - exp(-k*(te - s)))*exp(-k*(t - te))
        },
        segs$start, segs$dur, segs$dose
      ))
    }
  )
}

test_that("mrt.iv and vss.iv give one correct value for a multi-segment infusion (#694)", {
  segs <- data.frame(start=c(0, 1), dur=c(1, 2), dose=c(10, 10))
  tt <- c(0, 0.25, 0.5, 1, 1.5, 2, 3, 4, 6, 8, 12, 16, 24, 36, 48)
  d_conc <- data.frame(ID=1, time=tt, conc=conc_one_comp_segments(tt, segs))
  d_dose <- data.frame(ID=1, time=segs$start, dose=segs$dose, dur=segs$dur)
  o_conc <- PKNCAconc(d_conc, conc~time|ID)
  o_dose <- PKNCAdose(d_dose, dose~time|ID, route="intravascular", duration="dur")
  res <-
    as.data.frame(
      pk.nca(
        PKNCAdata(
          o_conc, o_dose,
          intervals=data.frame(
            start=0, end=Inf,
            aucinf.obs=TRUE, aumcinf.obs=TRUE, cl.inf.obs=TRUE,
            mrt.iv.inf.obs=TRUE, vss.iv.inf.obs=TRUE, kel.iv.inf.obs=TRUE, thalf.eff.iv.inf.obs=TRUE
          ),
          options=list(auc.method="linear")
        )
      )
    )
  expect_false(
    any(duplicated(res$PPTESTCD)),
    info="one row per parameter for an interval with more than one dose row"
  )
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  mit <- (10*0.5 + 10*(1 + 1))/20
  expect_equal(mit, 1.25)
  expect_equal(value[["mrt.iv.inf.obs"]], value[["aumcinf.obs"]]/value[["aucinf.obs"]] - mit)
  expect_equal(value[["mrt.iv.inf.obs"]], 4.9928, tolerance=1e-4)
  expect_equal(value[["mrt.iv.inf.obs"]], 5, tolerance=2e-3)
  expect_equal(value[["cl.inf.obs"]], 20/value[["aucinf.obs"]])
  expect_equal(value[["vss.iv.inf.obs"]], value[["cl.inf.obs"]]*value[["mrt.iv.inf.obs"]])
  expect_equal(value[["vss.iv.inf.obs"]], 9.71, tolerance=1e-3)
  expect_equal(value[["kel.iv.inf.obs"]], 1/value[["mrt.iv.inf.obs"]])
  expect_equal(value[["thalf.eff.iv.inf.obs"]], log(2)*value[["mrt.iv.inf.obs"]])
})

test_that("mrt.iv and vss.iv are NA, one row each, when one of several dose rows has no dose (#694)", {
  segs <- data.frame(start=c(0, 1), dur=c(1, 2), dose=c(10, 10))
  tt <- c(0, 0.25, 0.5, 1, 1.5, 2, 3, 4, 6, 8, 12, 16, 24, 36, 48)
  d_conc <- data.frame(ID=1, time=tt, conc=conc_one_comp_segments(tt, segs))
  d_dose <- data.frame(ID=1, time=segs$start, dose=c(10, NA), dur=segs$dur)
  res <-
    as.data.frame(
      pk.nca(
        PKNCAdata(
          PKNCAconc(d_conc, conc~time|ID),
          PKNCAdose(d_dose, dose~time|ID, route="intravascular", duration="dur"),
          intervals=data.frame(
            start=0, end=Inf,
            aucinf.obs=TRUE, aumcinf.obs=TRUE, cl.inf.obs=TRUE,
            mrt.iv.inf.obs=TRUE, vss.iv.inf.obs=TRUE
          ),
          options=list(auc.method="linear")
        )
      )
    )
  expect_false(any(duplicated(res$PPTESTCD)))
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  # The dose weights are unknown, so they are not guessed
  expect_true(is.na(value[["mrt.iv.inf.obs"]]))
  expect_true(is.na(value[["vss.iv.inf.obs"]]))
  expect_true(is.na(value[["cl.inf.obs"]]))
  expect_false(is.na(value[["aucinf.obs"]]))
})

test_that("mrt.iv for a single infusion is unchanged and accounts for a late start (#694)", {
  tt <- c(0, 0.5, 1, 2, 3, 4, 6, 8, 12, 16, 24, 36, 48)
  # An infusion at the interval start: AUMC/AUC - duration/2, as before
  segs <- data.frame(start=0, dur=2, dose=20)
  o_conc <- PKNCAconc(
    data.frame(ID=1, time=tt, conc=conc_one_comp_segments(tt, segs)), conc~time|ID
  )
  o_dose <- PKNCAdose(
    data.frame(ID=1, time=0, dose=20, dur=2), dose~time|ID,
    route="intravascular", duration="dur"
  )
  res <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc, o_dose,
        intervals=data.frame(
          start=0, end=Inf, aucinf.obs=TRUE, aumcinf.obs=TRUE,
          mrt.iv.inf.obs=TRUE),
        options=list(auc.method="linear")
      )
    )
  )
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  expect_equal(value[["mrt.iv.inf.obs"]], value[["aumcinf.obs"]]/value[["aucinf.obs"]] - 1)
  
  # The same infusion starting 2 hours after the interval start: the AUMC is
  # measured from the interval start, so the input time includes the delay
  segs_late <- data.frame(start=2, dur=2, dose=20)
  o_conc_late <- PKNCAconc(
    data.frame(ID=1, time=tt, conc=conc_one_comp_segments(tt, segs_late)), conc~time|ID
  )
  o_dose_late <- PKNCAdose(
    data.frame(ID=1, time=2, dose=20, dur=2), dose~time|ID,
    route="intravascular", duration="dur"
  )
  res_late <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc_late, o_dose_late,
        intervals=data.frame(
          start=0, end=Inf, aucinf.obs=TRUE, aumcinf.obs=TRUE,
          mrt.iv.inf.obs=TRUE),
        options=list(auc.method="linear")
      )
    )
  )
  value_late <- stats::setNames(res_late$PPORRES, res_late$PPTESTCD)
  expect_equal(
    value_late[["mrt.iv.inf.obs"]],
    value_late[["aumcinf.obs"]]/value_late[["aucinf.obs"]] - 3
  )
  # Linear trapezoids on a sparse grid leave about 1% error against the true 5
  expect_equal(value_late[["mrt.iv.inf.obs"]], 5, tolerance=2e-2)
})

test_that("mrt.iv uses dose times relative to a non-zero interval start (#694)", {
  # The interval starts at 10 and a 2 h infusion starts at 12, so the input
  # midpoint is 2 + 1 = 3 from the interval start (the origin of the AUMC), not
  # the absolute 12 + 1 = 13.
  k <- 0.2
  V <- 10
  conc_fun <- function(t) {
    vapply(t, FUN.VALUE=1, FUN=function(tt) {
      if (tt <= 12) return(0)
      te <- min(tt, 14)
      10/(k*V)*(1 - exp(-k*(te - 12)))*exp(-k*(tt - te))
    })
  }
  tt <- 10 + c(0, 1, 2, 2.5, 3, 3.5, 4, 5, 6, 8, 12, 16, 24, 36, 48)
  res <- as.data.frame(
    pk.nca(
      PKNCAdata(
        PKNCAconc(data.frame(ID=1, time=tt, conc=conc_fun(tt)), conc~time|ID),
        PKNCAdose(
          data.frame(ID=1, time=12, dose=20, dur=2), dose~time|ID,
          route="intravascular", duration="dur"
        ),
        intervals=data.frame(
          start=10, end=Inf, aucinf.obs=TRUE, aumcinf.obs=TRUE, mrt.iv.inf.obs=TRUE
        ),
        options=list(auc.method="linear")
      )
    )
  )
  expect_false(any(duplicated(res$PPTESTCD)))
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  expect_equal(value[["mrt.iv.inf.obs"]], value[["aumcinf.obs"]]/value[["aucinf.obs"]] - 3)
  expect_equal(value[["mrt.iv.inf.obs"]], 5, tolerance=2e-2)
})

test_that("mrt.iv and vss.iv handle a bolus plus an infusion in one interval (#694)", {
  segs <- data.frame(start=c(0, 2), dur=c(0, 2), dose=c(10, 10))
  tt <- c(0, 0.25, 0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 6, 8, 12, 16, 24, 36, 48)
  o_conc <- PKNCAconc(
    data.frame(ID=1, time=tt, conc=conc_one_comp_segments(tt, segs)), conc~time|ID
  )
  o_dose <- PKNCAdose(
    data.frame(ID=1, time=segs$start, dose=segs$dose, dur=segs$dur), dose~time|ID,
    route="intravascular", duration="dur"
  )
  res <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc, o_dose,
        intervals=data.frame(
          start=0, end=Inf, aucinf.obs=TRUE, aumcinf.obs=TRUE, cl.inf.obs=TRUE,
          mrt.iv.inf.obs=TRUE, vss.iv.inf.obs=TRUE
        ),
        options=list(auc.method="linear")
      )
    )
  )
  expect_false(any(duplicated(res$PPTESTCD)))
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  # MIT = (10*0 + 10*(2 + 1))/20
  expect_equal(value[["mrt.iv.inf.obs"]], value[["aumcinf.obs"]]/value[["aucinf.obs"]] - 1.5)
  # Linear trapezoids on a sparse grid leave about 1.5% error against the true 5
  expect_equal(value[["mrt.iv.inf.obs"]], 5, tolerance=3e-2)
  expect_equal(value[["vss.iv.inf.obs"]], value[["cl.inf.obs"]]*value[["mrt.iv.inf.obs"]])
})

test_that("IV bolus C0 basis applies only to single-bolus intervals, while multi-dose intervals keep the plain basis", {
  # Single bolus in [0, Inf): D = 100, V = 10, k = 0.2 -> truth MRT = 5, Vss = 10
  segs_one <- data.frame(start = 0, dur = 0, dose = 100)
  tt_one <- c(0.25, 0.5, 1, 2, 4, 6, 8, 12, 24)
  res_one <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(
      data.frame(ID = 1, time = tt_one, conc = conc_one_comp_segments(tt_one, segs_one)),
      conc ~ time | ID
    ),
    PKNCAdose(
      data.frame(ID = 1, time = 0, dose = 100),
      dose ~ time | ID,
      route = "intravascular",
      duration = 0
    ),
    intervals = data.frame(
      start = 0, end = Inf,
      mrt.iv.inf.obs = TRUE, vss.iv.inf.obs = TRUE
    )
  ))))
  val_one <- stats::setNames(res_one$PPORRES, res_one$PPTESTCD)
  expect_true("c0" %in% res_one$PPTESTCD)
  expect_equal(val_one[["mrt.iv.inf.obs"]], 5, tolerance = 1e-2)
  expect_equal(val_one[["vss.iv.inf.obs"]], 10, tolerance = 1e-2)
  expect_equal(
    val_one[["mrt.iv.inf.obs"]],
    val_one[["aumcivinf.obs"]] / val_one[["aucivinf.obs"]]
  )
  expect_equal(
    val_one[["vss.iv.inf.obs"]],
    val_one[["cl.iv.inf.obs"]] * val_one[["mrt.iv.inf.obs"]]
  )

  # Two boluses (0 and 12) in [0, Inf): plain basis with MIT, not NA
  segs_two <- data.frame(start = c(0, 12), dur = c(0, 0), dose = c(50, 50))
  tt_two <- c(0, 0.5, 1, 2, 4, 8, 12, 12.5, 13, 14, 16, 20, 24, 36)
  conc_two <-
    ifelse(tt_two == 0, 5, conc_one_comp_segments(tt_two, segs_two))
  res_two <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(
      data.frame(ID = 1, time = tt_two, conc = conc_two),
      conc ~ time | ID
    ),
    PKNCAdose(
      data.frame(ID = 1, time = segs_two$start, dose = segs_two$dose),
      dose ~ time | ID,
      route = "intravascular",
      duration = 0
    ),
    intervals = data.frame(
      start = 0, end = Inf,
      aucinf.obs = TRUE, aumcinf.obs = TRUE, cl.inf.obs = TRUE,
      mrt.iv.inf.obs = TRUE, vss.iv.inf.obs = TRUE
    )
  ))))
  val_two <- stats::setNames(res_two$PPORRES, res_two$PPTESTCD)
  exc_two <- stats::setNames(res_two$exclude, res_two$PPTESTCD)
  mit_two <- (50 * 0 + 50 * 12) / 100
  expect_false("c0" %in% res_two$PPTESTCD)
  expect_false(is.na(val_two[["mrt.iv.inf.obs"]]))
  expect_true(is.na(exc_two[["mrt.iv.inf.obs"]]))
  expect_equal(
    val_two[["mrt.iv.inf.obs"]],
    val_two[["aumcinf.obs"]] / val_two[["aucinf.obs"]] - mit_two
  )
  expect_equal(
    val_two[["vss.iv.inf.obs"]],
    val_two[["cl.inf.obs"]] * val_two[["mrt.iv.inf.obs"]]
  )

  # Bolus at 0 and 2 h infusion at 168 in [0, Inf): plain basis with MIT, not NA
  segs_day7 <- data.frame(start = c(0, 168), dur = c(0, 2), dose = c(100, 100))
  tt_day7 <- c(
    0, 0.5, 1, 2, 4, 8, 12, 24,
    168, 169, 170, 171, 172, 174, 176, 180, 192
  )
  conc_day7 <-
    ifelse(tt_day7 == 0, 10, conc_one_comp_segments(tt_day7, segs_day7))
  res_day7 <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(
      data.frame(ID = 1, time = tt_day7, conc = conc_day7),
      conc ~ time | ID
    ),
    PKNCAdose(
      data.frame(
        ID = 1, time = segs_day7$start, dose = segs_day7$dose, dur = segs_day7$dur
      ),
      dose ~ time | ID,
      route = "intravascular",
      duration = "dur"
    ),
    intervals = data.frame(
      start = 0, end = Inf,
      aucinf.obs = TRUE, aumcinf.obs = TRUE, cl.inf.obs = TRUE,
      mrt.iv.inf.obs = TRUE, vss.iv.inf.obs = TRUE
    )
  ))))
  val_day7 <- stats::setNames(res_day7$PPORRES, res_day7$PPTESTCD)
  exc_day7 <- stats::setNames(res_day7$exclude, res_day7$PPTESTCD)
  mit_day7 <- (100 * 0 + 100 * (168 + 1)) / 200
  expect_false("c0" %in% res_day7$PPTESTCD)
  expect_false(is.na(val_day7[["mrt.iv.inf.obs"]]))
  expect_true(is.na(exc_day7[["mrt.iv.inf.obs"]]))
  expect_equal(
    val_day7[["mrt.iv.inf.obs"]],
    val_day7[["aumcinf.obs"]] / val_day7[["aucinf.obs"]] - mit_day7
  )
  expect_equal(
    val_day7[["vss.iv.inf.obs"]],
    val_day7[["cl.inf.obs"]] * val_day7[["mrt.iv.inf.obs"]]
  )
})

test_that("mrt.ivmd and vss.ivmd give one correct value for a multi-segment infusion (#694)", {
  # The steady-state profile (CL=0.5, V=10, k=0.05, 100 q24h) given as 50 mg over
  # 2 h from time 0 and 50 mg over 4 h from time 2.  The true MRT is 20 and the
  # true Vss is 10.
  tau <- 24
  segs <- data.frame(start=c(0, 2), dur=c(2, 4), dose=c(50, 50))
  d_time <- c(0, 1, 2, 3, 4, 5, 6, 8, 12, 18, 24)
  d_conc <-
    rowSums(sapply(
      0:400,
      function(i) conc_one_comp_segments(d_time + i*tau, segs, k=0.05, V=10)
    ))
  o_conc <- PKNCAconc(data.frame(subj=1, time=d_time, conc=d_conc), conc~time|subj)
  o_dose <-
    PKNCAdose(
      data.frame(subj=1, time=segs$start, dose=segs$dose, duration=segs$dur),
      dose~time|subj, route="intravascular", duration="duration"
    )
  res_obs <-
    as.data.frame(pk.nca(PKNCAdata(
      o_conc, o_dose,
      intervals=data.frame(
        start=0, end=tau, tau=tau, cl.int.inf.obs=TRUE,
        mrt.md.inf.obs=TRUE, mrt.ivmd.inf.obs=TRUE, vss.ivmd.inf.obs=TRUE
      )
    )))
  res_pred <-
    as.data.frame(pk.nca(PKNCAdata(
      o_conc, o_dose,
      intervals=data.frame(
        start=0, end=tau, tau=tau, cl.int.inf.pred=TRUE,
        mrt.ivmd.inf.pred=TRUE, vss.ivmd.inf.pred=TRUE
      )
    )))
  expect_false(any(duplicated(res_obs$PPTESTCD)))
  expect_false(any(duplicated(res_pred$PPTESTCD)))
  value_obs <- stats::setNames(res_obs$PPORRES, res_obs$PPTESTCD)
  value_pred <- stats::setNames(res_pred$PPORRES, res_pred$PPTESTCD)
  # MIT = (50*1 + 50*(2 + 2))/100
  mit <- 2.5
  expect_equal(value_obs[["mrt.ivmd.inf.obs"]], value_obs[["mrt.md.inf.obs"]] - mit)
  expect_equal(value_obs[["mrt.ivmd.inf.obs"]], 20, tolerance=1e-3)
  expect_equal(value_obs[["vss.ivmd.inf.obs"]], 10, tolerance=1e-3)
  expect_equal(value_obs[["vss.ivmd.inf.obs"]], value_obs[["cl.int.inf.obs"]]*value_obs[["mrt.ivmd.inf.obs"]])
  expect_equal(value_pred[["vss.ivmd.inf.pred"]], value_pred[["cl.int.inf.pred"]]*value_pred[["mrt.ivmd.inf.pred"]])
})

test_that("an I()-wrapped formalsmap value is passed to the function as a constant", {
  fn_name <- "pknca_test_formalsmap_constant_"
  assign(
    fn_name,
    function(conc, time, multiplier) {
      multiplier * length(conc)
    },
    envir = .GlobalEnv
  )
  local_interval_cols()
  on.exit(rm(list = fn_name, envir = .GlobalEnv), add = TRUE)

  add.interval.col(
    "pknca_test_formalsmap_constant_col_",
    FUN = fn_name,
    unit_type = "conc",
    pretty_name = "Test: formalsmap constant",
    desc = "Coverage test for a formalsmap constant",
    formalsmap = list(multiplier = I(10))
  )
  # A constant is the value itself, not a reference to another parameter
  expect_equal(
    get.parameter.deps("pknca_test_formalsmap_constant_col_", recursive = TRUE),
    c("conc", "time")
  )

  d_conc <- data.frame(conc = c(1, 2, 3), time = c(0, 1, 2))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time),
      PKNCAdose(data.frame(dose = 1, time = 0), dose~time),
      intervals =
        data.frame(start = 0, end = 24, pknca_test_formalsmap_constant_col_ = TRUE)
    )
  result <- as.data.frame(pk.nca(o_data))
  expect_equal(
    result$PPORRES[result$PPTESTCD == "pknca_test_formalsmap_constant_col_"],
    30
  )
})

test_that("a calculation function returning names without values errors instead of recycling", {
  fn_name <- "pknca_test_zero_row_result_"
  assign(
    fn_name,
    function(conc, time) {
      data.frame(a = numeric(0), b = numeric(0), c = numeric(0))
    },
    envir = .GlobalEnv
  )
  local_interval_cols()
  on.exit(rm(list = fn_name, envir = .GlobalEnv), add = TRUE)

  add.interval.col(
    "pknca_test_zero_row_result_col_",
    FUN = fn_name,
    unit_type = "conc",
    pretty_name = "Test: zero-row result",
    desc = "Shape check for a zero-row result"
  )
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(conc = c(1, 2, 3), time = c(0, 1, 2)), conc~time),
      PKNCAdose(data.frame(dose = 1, time = 0), dose~time),
      intervals =
        data.frame(start = 0, end = 24, pknca_test_zero_row_result_col_ = TRUE)
    )
  # A zero-row data.frame gives 3 names and 0 values; padding it out would
  # report NA results under real parameter names, so it must be an error.
  expect_error(
    pk.nca(o_data),
    regexp = "returned 3 result name\\(s\\) and 0 value\\(s\\); it must return one value per name",
    class = "pknca_error_interval_calculation"
  )
})

test_that("a calculation function returning several values under one name errors instead of adding rows", {
  # A one-column, multi-row data.frame and a vector each pair one name with
  # two values.
  returns <-
    list(
      df_rows = function(conc, time) data.frame(a = c(1, 2)),
      vector = function(conc, time) c(1, 2)
    )
  local_interval_cols()
  o_conc <- PKNCAconc(data.frame(conc = c(1, 2, 3), time = c(0, 1, 2)), conc~time)
  o_dose <- PKNCAdose(data.frame(dose = 1, time = 0), dose~time)
  for (nm in names(returns)) {
    fn_name <- paste0("pknca_test_multirow_", nm, "_")
    col_name <- paste0(fn_name, "col_")
    local_global_fun(fn_name, returns[[nm]])
    add.interval.col(
      col_name,
      FUN = fn_name,
      unit_type = "conc",
      pretty_name = "Test: multi-row result",
      desc = "Shape check for a multi-row result"
    )
    intervals <- data.frame(start = 0, end = 24, col = TRUE)
    names(intervals)[3] <- col_name
    expect_error(
      pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals)),
      regexp = paste0(fn_name, "' returned 1 result name\\(s\\) and 2 value\\(s\\); it must return one value per name"),
      class = "pknca_error_interval_calculation",
      info = nm
    )
  }
})

pknca_test_one_row_result_fun <- function(conc, time) {
  data.frame(pknca_test_one_row_a_ = 1, pknca_test_one_row_b_ = 2)
}

test_that("a calculation function returning one value per column of a one-row data.frame is accepted", {
  fn_name <- "pknca_test_one_row_result_"
  local_interval_cols()
  local_global_fun(fn_name, pknca_test_one_row_result_fun)
  add.interval.col(
    "pknca_test_one_row_result_col_",
    FUN = fn_name,
    unit_type = "conc",
    pretty_name = "Test: one-row result",
    desc = "One-row data.frame result"
  )
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(conc = c(1, 2, 3), time = c(0, 1, 2)), conc~time),
      PKNCAdose(data.frame(dose = 1, time = 0), dose~time),
      intervals = data.frame(start = 0, end = 24, pknca_test_one_row_result_col_ = TRUE)
    )
  result <- as.data.frame(pk.nca(o_data))
  expect_equal(result$PPTESTCD, c("pknca_test_one_row_a_", "pknca_test_one_row_b_"))
  expect_equal(result$PPORRES, c(1, 2))
})

# The tau that mrt.md.inf.obs used, solved back from its equation
pk_nca_tau_used <- function(o_conc, o_dose, intervals) {
  res <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals)))
  value <- stats::setNames(res$PPORRES, res$PPTESTCD)
  (value[["mrt.md.inf.obs"]] - value[["aumcint.inf.obs"]] / value[["aucint.inf.obs"]]) *
    value[["aucint.inf.obs"]] / (value[["aucinf.obs"]] - value[["aucint.inf.obs"]])
}

test_that("pk.nca matches a detected tau to the nominal intervals for the time unit", {
  # Daily doses recorded up to half an hour late:  with hours, stated or taken
  # without a unit, tau is the daily interval; with a unit that cannot be used
  # it is the median spacing, 24.5
  doses <- c(0, 24.5, 49, 73, 97.5)
  d_conc <- data.frame(time = sort(unique(c(doses, 97.5 + c(0.5, 1, 2, 4, 8, 12, 24)))))
  d_conc$conc <- 10 * exp(-0.1 * (d_conc$time - 97.5)) * (d_conc$time >= 97.5) + 1
  o_dose <- PKNCAdose(data.frame(time = doses, dose = 1), dose~time)
  intervals <-
    data.frame(
      start = 97.5, end = 121.5,
      auclast = TRUE, aumclast = TRUE, aucinf.obs = TRUE, mrt.md.inf.obs = TRUE
    )
  expect_equal(pk_nca_tau_used(PKNCAconc(d_conc, conc~time), o_dose, intervals), 24)
  expect_equal(
    pk_nca_tau_used(PKNCAconc(d_conc, conc~time, concu = "ng/mL", timeu = "hr"), o_dose, intervals),
    24
  )
  # The interval is one tau long, so a different tau gives NA
  intervals_24.5 <- intervals
  intervals_24.5$end <- 97.5 + 24.5
  expect_equal(
    pk_nca_tau_used(PKNCAconc(d_conc, conc~time, concu = "ng/mL", timeu = "not_a_unit"), o_dose, intervals_24.5),
    24.5
  )
  # The unit as a column, and as a column that is also a grouping column
  d_conc$tu <- "hr"
  expect_equal(
    pk_nca_tau_used(PKNCAconc(d_conc, conc~time, concu = "ng/mL", timeu = "tu"), o_dose, intervals),
    24
  )
  o_dose_grouped <- PKNCAdose(data.frame(tu = "hr", time = doses, dose = 1), dose~time|tu)
  expect_equal(
    pk_nca_tau_used(PKNCAconc(d_conc, conc~time|tu, concu = "ng/mL", timeu = "tu"), o_dose_grouped, intervals),
    24
  )
})

test_that("pk.nca matches a detected tau to the time unit for sparse PK", {
  doses <- c(0, 24.5, 49, 73, 97.5)
  times <- 97.5 + c(0, 0.5, 1, 2, 4, 8, 12, 24)
  # One sample per subject, two subjects at each time
  d_conc <- data.frame(subject = seq_len(2 * length(times)), time = rep(times, each = 2))
  d_conc$conc <- 10 * exp(-0.1 * (d_conc$time - 97.5)) + 1 + (d_conc$subject %% 2) / 10
  d_conc$tu <- "hr"
  o_dose <- PKNCAdose(data.frame(time = doses, dose = 1), dose~time)
  intervals <-
    data.frame(
      start = 97.5, end = 121.5,
      auclast = TRUE, aumclast = TRUE, aucinf.obs = TRUE, mrt.md.inf.obs = TRUE
    )
  # The interval is one tau long, so a different tau gives NA
  intervals_24.5 <- intervals
  intervals_24.5$end <- 97.5 + 24.5
  expect_equal(
    pk_nca_tau_used(
      PKNCAconc(d_conc, conc~time|subject, sparse = TRUE, concu = "ng/mL", timeu = "not_a_unit"),
      o_dose, intervals_24.5
    ),
    24.5
  )
  expect_equal(
    pk_nca_tau_used(
      PKNCAconc(d_conc, conc~time|subject, sparse = TRUE, concu = "ng/mL", timeu = "tu"),
      o_dose, intervals
    ),
    24
  )
})

test_that("pk.nca gives each dose regimen warning once per group, naming it", {
  # Dosing every hour matches no nominal interval; with four subjects and two
  # intervals that need tau, each subject is named once
  doses <- 0:5
  times <- sort(unique(c(doses, 5 + c(0.25, 0.5, 1, 2, 4))))
  d_conc <- data.frame(subject = rep(1:4, each = length(times)), time = rep(times, 4))
  d_conc$conc <- exp(-0.3 * d_conc$time) + 1
  d_dose <- data.frame(subject = rep(1:4, each = length(doses)), time = rep(doses, 4), dose = 1)
  intervals <-
    data.frame(
      start = c(4, 5), end = c(5, 6),
      auclast = TRUE, aumclast = TRUE, aucinf.obs = TRUE, mrt.md.inf.obs = TRUE
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject, concu = "ng/mL", timeu = "hr"),
      PKNCAdose(d_dose, dose~time|subject),
      intervals = intervals
    )
  warnings <- testthat::capture_warnings(pk.nca(o_data))
  regimen_warnings <- grep("not one of the nominal intervals", warnings, value = TRUE)
  expect_length(regimen_warnings, 4)
  expect_equal(substr(regimen_warnings, 1, 11), paste0("subject=", 1:4, ": "))
})

test_that("pk.nca gives the undetermined-tau warning once per group, naming it", {
  # Single doses give no tau; two subjects with two intervals that each need it
  # give one warning per subject
  times <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  d_conc <- data.frame(subject = rep(1:2, each = length(times)), time = rep(times, 2))
  d_conc$conc <- exp(-0.2 * d_conc$time) + 0.1
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 1)
  intervals <-
    data.frame(
      start = c(0, 0), end = c(12, 24),
      auclast = TRUE, aumclast = TRUE, aucinf.obs = TRUE, mrt.md.inf.obs = TRUE
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time|subject), PKNCAdose(d_dose, dose~time|subject),
      intervals = intervals
    )
  warnings <- testthat::capture_warnings(pk.nca(o_data))
  undetermined <- grep("Cannot determine tau from the dose times", warnings, value = TRUE)
  expect_length(undetermined, 2)
  expect_equal(substr(undetermined, 1, 11), paste0("subject=", 1:2, ": "))
})

# The linear trapezoidal AUC of the samples from `start` to `end`
trapezoid_auc <- function(time, conc, start, end) {
  keep <- time >= start & time <= end
  time <- time[keep]
  conc <- conc[keep]
  sum(diff(time) * (conc[-1] + conc[-length(conc)]) / 2)
}

test_that("pk.nca calculates the intervals chosen after a regimen change", {
  dense <- c(0.5, 1, 2, 4, 8)
  doses <- c(0, 24, 48, 72, 84, 96, 108, 120)
  times <- sort(unique(c(doses, dense, 48 + dense, 120 + c(dense, 12, 24, 36))))
  conc <- 10 * exp(-0.1 * (times - doses[findInterval(times, doses)])) + 1
  o_data <-
    suppressWarnings(
      PKNCAdata(
        PKNCAconc(data.frame(subject = 1, time = times, conc = conc), conc~time|subject),
        PKNCAdose(data.frame(subject = 1, time = doses, dose = 1), dose~time|subject),
        options = list(auc.method = "linear")
      )
    )
  res <- as.data.frame(suppressWarnings(pk.nca(o_data)))
  aucint <- res[res$PPTESTCD == "aucint.inf.obs", ]
  expect_equal(aucint$start, c(0, 48, 120))
  expect_equal(aucint$end, c(24, 72, 132))
  expect_equal(
    aucint$PPORRES,
    c(
      trapezoid_auc(times, conc, 0, 24),
      trapezoid_auc(times, conc, 48, 72),
      trapezoid_auc(times, conc, 120, 132)
    )
  )
})

test_that("frac_unbound calculates total and unbound concentration results", {
  d <- data.frame(
    subject = rep(1:2, each = 5), time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 10, 8, 4, 1, 0, 20, 15, 8, 2), fu = rep(c(0.5, 0.25), each = 5)
  )
  dose <- PKNCAdose(data.frame(subject = 1:2, time = 0, dose = 100), dose~time|subject)
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)
  res <- pk.nca(PKNCAdata(PKNCAconc(d, conc~time|subject, frac_unbound = "fu"), dose, intervals = intervals))
  df <- as.data.frame(res)
  expect_equal(names(df)[1], "frac_unbound")
  expect_equal(unique(df$frac_unbound), c("total concentration", "unbound concentration"))
  cmax <- df[df$PPTESTCD == "cmax", ]
  expect_equal(cmax$PPORRES[cmax$frac_unbound == "total concentration"], c(10, 20))
  expect_equal(cmax$PPORRES[cmax$frac_unbound == "unbound concentration"], c(5, 5))
  expect_true("frac_unbound" %in% names(summary(res)))
  # The total concentration results match a run without frac_unbound
  res_plain <- pk.nca(PKNCAdata(PKNCAconc(d, conc~time|subject), dose, intervals = intervals))
  expect_equal(
    df[df$frac_unbound == "total concentration", setdiff(names(df), "frac_unbound")],
    as.data.frame(res_plain),
    ignore_attr = TRUE
  )
  expect_false("frac_unbound" %in% names(as.data.frame(res_plain)))
})

test_that("frac_unbound scales lloq for the unbound concentration", {
  d <- data.frame(subject = 1, time = 0:3, conc = c(0, 4, 2, 1), fu = 0.5, lloq = 0.2)
  res <- pk.nca(PKNCAdata(
    PKNCAconc(d, conc~time|subject, frac_unbound = "fu", lloq = "lloq"),
    intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
  ))
  df <- as.data.frame(res)
  expect_equal(df$PPORRES[df$frac_unbound == "unbound concentration"], 2)
})

test_that("frac_unbound must be all NA or all non-NA within an interval", {
  d <- data.frame(subject = 1, time = c(0, 1, 2, 4), conc = c(0, 4, 2, 1), fu = c(0.5, NA, 0.5, 0.5))
  expect_error(
    pk.nca(PKNCAdata(
      PKNCAconc(d, conc~time|subject, frac_unbound = "fu"),
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )),
    class = "pknca_error_frac_unbound_mixed_na"
  )
})

test_that("frac_unbound NA rows (e.g., urine) only get the total concentration results", {
  d <- data.frame(
    subject = 1, matrix = rep(c("plasma", "urine"), each = 3), time = rep(0:2, 2),
    conc = c(0, 4, 2, 0, 3, 1), fu = rep(c(0.5, NA), each = 3)
  )
  res <- pk.nca(PKNCAdata(
    PKNCAconc(d, conc~time|subject/matrix, frac_unbound = "fu"),
    intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
  ))
  df <- as.data.frame(res)
  expect_equal(nrow(df), 3)
  expect_equal(
    df[order(df$matrix, df$frac_unbound), c("matrix", "frac_unbound")],
    data.frame(
      matrix = c("plasma", "plasma", "urine"),
      frac_unbound = c("total concentration", "unbound concentration", "total concentration")
    ),
    ignore_attr = TRUE
  )
})

test_that("frac_unbound calculates total and unbound results for sparse PK", {
  d <- data.frame(
    subject = rep(1:3, each = 3), time = rep(c(0, 2, 4), 3),
    conc = c(2, 4, 1, 3, 5, 2, 2.5, 4.5, 1.5), fu = 0.5
  )
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)
  res_plain <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d, conc~time|subject, sparse = TRUE), intervals = intervals
  )))
  res <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d, conc~time|subject, sparse = TRUE, frac_unbound = "fu"), intervals = intervals
  )))
  expect_equal(unique(res$frac_unbound), c("total concentration", "unbound concentration"))
  # Total concentration results are the same as without frac_unbound
  expect_equal(
    res[res$frac_unbound == "total concentration", setdiff(names(res), "frac_unbound")],
    res_plain,
    ignore_attr = TRUE
  )
  # With a constant fraction unbound, unbound results are fu times total results
  pick <- function(label, test) {
    res$PPORRES[res$frac_unbound == label & res$PPTESTCD == test]
  }
  expect_equal(pick("unbound concentration", "cmax"), pick("total concentration", "cmax") * 0.5)
  # AUC must be calculated (not NA) so that the check is meaningful
  expect_false(anyNA(c(pick("total concentration", "auclast"), pick("unbound concentration", "auclast"))))
  expect_equal(pick("unbound concentration", "auclast"), pick("total concentration", "auclast") * 0.5)
})

test_that("frac_unbound mixed NA check uses the sparse groups", {
  d <- data.frame(
    subject = rep(1:2, each = 3), time = rep(c(1, 2, 4), 2),
    conc = c(2, 4, 1, 3, 5, 2), fu = c(0.5, NA, 0.5, 0.5, 0.5, 0.5)
  )
  expect_error(
    pk.nca(PKNCAdata(
      PKNCAconc(d, conc~time|subject, sparse = TRUE, frac_unbound = "fu"),
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )),
    class = "pknca_error_frac_unbound_mixed_na"
  )
})

test_that("frac_unbound only checks each group against its own intervals", {
  d <- data.frame(
    subject = rep(c("1", "2"), each = 5), time = rep(c(0, 1, 2, 8, 12), 2),
    conc = c(0, 4, 6, 2, 1, 0, 3, 5, 2, 1),
    fu = c(0.5, 0.5, 0.5, NA, NA, 0.25, 0.25, 0.25, 0.25, 0.25)
  )
  dose <- PKNCAdose(data.frame(subject = c("1", "2"), time = 0, dose = 10), dose ~ time | subject)
  # Subject 1 has NA after 2 h, but only subject 2 has an interval, so no error
  ints_2 <- data.frame(subject = "2", start = 0, end = 24, cmax = TRUE)
  # Subject 1 has no interval, which is reported as usual
  expect_warning(
    res <- pk.nca(PKNCAdata(PKNCAconc(d, conc ~ time | subject, frac_unbound = "fu"), dose, intervals = ints_2)),
    "No intervals for data"
  )
  df <- as.data.frame(res)
  expect_equal(unique(df$subject), "2")
  expect_equal(
    df$PPORRES[df$frac_unbound == "unbound concentration" & df$PPTESTCD == "cmax"],
    1.25
  )
  # When subject 1 does have the interval, the mixed NA is still an error
  ints_all <- data.frame(subject = c("1", "2"), start = 0, end = 24, cmax = TRUE)
  expect_error(
    pk.nca(PKNCAdata(PKNCAconc(d, conc ~ time | subject, frac_unbound = "fu"), dose, intervals = ints_all)),
    class = "pknca_error_frac_unbound_mixed_na"
  )
})

test_that("frac_unbound results keep the class of the results", {
  d <- data.frame(subject = 1:2, time = 0, conc = c(1, 2))
  d <- rbind(d, data.frame(subject = 1:2, time = 1, conc = c(3, 4)))
  dose <- PKNCAdose(data.frame(subject = 1:2, time = 0, dose = 10), dose ~ time | subject)
  ints <- data.frame(start = 0, end = 24, cmax = TRUE)
  res_plain <- pk.nca(PKNCAdata(PKNCAconc(d, conc ~ time | subject), dose, intervals = ints))
  d$fu <- 0.5
  res_fu <- pk.nca(PKNCAdata(PKNCAconc(d, conc ~ time | subject, frac_unbound = "fu"), dose, intervals = ints))
  expect_identical(class(as.data.frame(res_fu)), class(as.data.frame(res_plain)))
  expect_s3_class(as.data.frame(res_fu), "tbl_df")
})

test_that("frac_unbound is a grouping variable for group_vars() and summary()", {
  d <- data.frame(subject = rep(1:2, each = 3), time = rep(0:2, 2), conc = c(0, 4, 2, 0, 5, 3), fu = 0.5)
  dose <- PKNCAdose(data.frame(subject = 1:2, time = 0, dose = 10), dose ~ time | subject)
  res <- pk.nca(PKNCAdata(PKNCAconc(d, conc ~ time | subject, frac_unbound = "fu"), dose,
                          intervals = data.frame(start = 0, end = 24, cmax = TRUE)))
  expect_equal(group_vars(res)[1], "frac_unbound")
  expect_true("frac_unbound" %in% names(summary(res)))
  expect_true("frac_unbound" %in% names(getGroups(res)))
})

test_that("excluded concentrations are ignored by the frac_unbound checks", {
  d <- data.frame(
    subject = 1, time = c(0, 1, 2, 4), conc = c(0, 4, 2, 1),
    fu = c(0.5, 0.5, NA, 0.5), excl = c(NA, NA, "lab error", NA)
  )
  dose <- PKNCAdose(data.frame(subject = 1, time = 0, dose = 10), dose ~ time | subject)
  res <- pk.nca(PKNCAdata(
    PKNCAconc(d, conc ~ time | subject, exclude = "excl", frac_unbound = "fu"), dose,
    intervals = data.frame(start = 0, end = 24, cmax = TRUE)
  ))
  df <- as.data.frame(res)
  expect_equal(df$PPORRES[df$frac_unbound == "unbound concentration"], 2)
})

test_that("frac_unbound works with per-sample fraction unbound in sparse data", {
  d <- data.frame(
    treatment = "A", subject = c(1, 1, 2, 2, 3, 3), time = c(0, 2, 0, 2, 0, 2),
    conc = c(0, 4, 0, 6, 0, 2), fu = c(0.5, 0.5, 0.25, 0.25, 0.1, 0.1)
  )
  dose <- PKNCAdose(data.frame(treatment = "A", subject = 1:3, time = 0, dose = 10),
                    dose ~ time | treatment + subject, sparse = TRUE)
  res <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d, conc ~ time | treatment + subject, sparse = TRUE, frac_unbound = "fu"), dose,
    intervals = data.frame(start = 0, end = 24, cmax = TRUE)
  )))
  unbound_cmax <- res$PPORRES[res$frac_unbound == "unbound concentration" & res$PPTESTCD == "cmax"]
  # Mean of the unbound samples at time 2: (4 * 0.5 + 6 * 0.25 + 2 * 0.1) / 3
  expect_equal(unbound_cmax, (4 * 0.5 + 6 * 0.25 + 2 * 0.1) / 3)

  # Within one group and interval, a mix of NA and non-NA is an error
  d$fu[3] <- NA
  expect_error(
    pk.nca(PKNCAdata(
      PKNCAconc(d, conc ~ time | treatment + subject, sparse = TRUE, frac_unbound = "fu"), dose,
      intervals = data.frame(start = 0, end = 24, cmax = TRUE)
    )),
    class = "pknca_error_frac_unbound_mixed_na"
  )
})

test_that("frac_unbound CDISC output keeps total and unbound rows apart", {
  d <- data.frame(
    subject = rep(c("S01", "S02"), each = 5), time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 4, 6, 2, 1, 0, 3, 5, 2, 1), fu = c(rep(0.5, 5), rep(0.25, 5))
  )
  dose <- PKNCAdose(data.frame(subject = c("S01", "S02"), time = 0, dose = 10), dose ~ time | subject)
  intervals <- data.frame(start = 0, end = 24, cmax = TRUE, auclast = TRUE)
  res <- pk.nca(PKNCAdata(PKNCAconc(d, conc ~ time | subject, frac_unbound = "fu"), dose, intervals = intervals))
  cd <- as.data.frame(res, out_format = "cdisc")
  expect_equal(anyDuplicated(cd[, c("subject", "PPGRPID", "pknca_parameter")]), 0L)
  unbound <- cd$frac_unbound == "unbound concentration"
  expect_true(all(startsWith(cd$PPGRPID[unbound], "UNB.")))
  expect_false(any(startsWith(cd$PPGRPID[!unbound], "UNB.")))
  expect_equal(unique(cd$PPCAT[unbound]), "UNBOUND CONCENTRATION")
  expect_equal(unique(cd$PPCAT[!unbound]), "TOTAL CONCENTRATION")
  # Total rows get the same PPGRPID as a run without frac_unbound
  plain <- pk.nca(PKNCAdata(PKNCAconc(d[, 1:3], conc ~ time | subject), dose, intervals = intervals))
  cd_plain <- as.data.frame(plain, out_format = "cdisc")
  total <- cd[!unbound, ]
  expect_equal(total$PPGRPID, cd_plain$PPGRPID)
  expect_equal(total$PPTESTCD, cd_plain$PPTESTCD)
})

test_that("frac_unbound with all-NA or out-of-interval values returns only total concentration results", {
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 10),
    dose ~ time | subject
  )
  ivl <- data.frame(start = 0, end = 2, cmax = TRUE)

  # All-NA frac_unbound skips the unbound calculation and returns total rows
  d_allna <- data.frame(
    subject = 1, time = c(0, 1, 2), conc = c(0, 5, 2), fu = NA_real_
  )
  o_data_allna <- PKNCAdata(
    PKNCAconc(d_allna, conc ~ time | subject, frac_unbound = "fu"),
    o_dose,
    intervals = ivl
  )
  expect_null(PKNCA:::pk_nca_frac_unbound_data(o_data_allna))
  expect_no_warning(res_allna <- pk.nca(o_data_allna))
  df_allna <- as.data.frame(res_allna)
  expect_equal(df_allna$frac_unbound, "total concentration")
  expect_equal(df_allna$PPTESTCD, "cmax")
  expect_equal(df_allna$PPORRES, 5)

  # Non-NA frac_unbound only outside all intervals leaves no unbound intervals
  d_outside <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 10),
    conc = c(0, 5, 2, 1),
    fu = c(NA_real_, NA_real_, NA_real_, 0.5)
  )
  o_data_outside <- PKNCAdata(
    PKNCAconc(d_outside, conc ~ time | subject, frac_unbound = "fu"),
    o_dose,
    intervals = ivl
  )
  expect_no_warning(res_outside <- pk.nca(o_data_outside))
  df_outside <- as.data.frame(res_outside)
  expect_equal(df_outside$frac_unbound, "total concentration")
  expect_equal(df_outside$PPTESTCD, "cmax")
  expect_equal(df_outside$PPORRES, 5)
})

test_that("pk_nca_add_frac_unbound_group returns empty results unchanged", {
  empty_df <- data.frame(PPTESTCD = character(0), PPORRES = numeric(0))
  expect_identical(
    PKNCA:::pk_nca_add_frac_unbound_group(empty_df, "total concentration"),
    empty_df
  )
  expect_identical(
    PKNCA:::pk_nca_add_frac_unbound_group(data.frame(), "total concentration"),
    data.frame()
  )

  # When a frac_unbound analysis produces no results for any interval, pk.nca()
  # aborts with pknca_error_no_results after the empty-interval warning.
  d_fu <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 5, 2), fu = 0.5)
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 10),
    dose ~ time | subject
  )
  o_data_empty <- PKNCAdata(
    PKNCAconc(d_fu, conc ~ time | subject, frac_unbound = "fu"),
    o_dose,
    intervals = data.frame(start = 10, end = 20, cmax = TRUE)
  )
  expect_warning(
    expect_error(
      pk.nca(o_data_empty),
      class = "pknca_error_no_results"
    ),
    class = "pknca_warning_no_data_for_interval"
  )
})

# Shared fixture for mixed plasma and urine frac_unbound tests
make_mixed_plasma_urine_conc <- function(fu_plasma = 0.1, fu_urine = NA_real_) {
  data.frame(
    subject = 1,
    matrix = c(rep("plasma", 4), rep("urine", 2)),
    time = c(0, 1, 2, 4, 0, 2),
    conc = c(0, 10, 8, 4, 5, 3),
    volume = c(NA, NA, NA, NA, 100, 150),
    duration = c(0, 0, 0, 0, 2, 2),
    fu = c(rep(fu_plasma, 4), rep(fu_urine, 2))
  )
}

exclude_total_plasma_auclast <- function(x, ...) {
  is_target <-
    x$frac_unbound == "total concentration" &
    x$matrix == "plasma" &
    x$PPTESTCD == "auclast"
  ifelse(is_target, "bad plasma", NA_character_)
}

test_that("frac_unbound works when plasma and urine are analysed together", {
  d_conc <- make_mixed_plasma_urine_conc()
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 1000),
    dose ~ time | subject
  )
  ivl <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(4, 4),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE)
  )
  expected_auclast <- 5 + 2 / log(10 / 8) + 8 / log(8 / 4)

  res_plain <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration"
    ),
    o_dose,
    intervals = ivl
  ))
  res_fu <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration",
      frac_unbound = "fu"
    ),
    o_dose,
    intervals = ivl
  ))
  df_plain <- as.data.frame(res_plain)
  df_fu <- as.data.frame(res_fu)

  df_total <- df_fu[df_fu$frac_unbound == "total concentration", ]
  expect_equal(
    df_total[, setdiff(names(df_total), "frac_unbound")],
    df_plain,
    ignore_attr = TRUE
  )
  df_unbound <- df_fu[df_fu$frac_unbound == "unbound concentration", ]
  expect_equal(nrow(df_unbound), 1L)
  expect_equal(df_unbound$matrix, "plasma")
  expect_equal(df_unbound$PPTESTCD, "auclast")
  expect_equal(df_unbound$PPORRES, expected_auclast * 0.1, tolerance = 1e-12)
})

test_that("frac_unbound with mixed plasma/urine supports fe, volpk, and linked clr.last", {
  d_conc <- make_mixed_plasma_urine_conc()
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 1000),
    dose ~ time | subject
  )
  ivl_linked <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(4, 4),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    fe = c(FALSE, TRUE),
    volpk = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    interval_id = c("p04", NA_character_),
    clr.last_ref = c(NA_character_, "p04")
  )
  expected_auclast <- 5 + 2 / log(10 / 8) + 8 / log(8 / 4)

  res_plain <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration"
    ),
    o_dose,
    intervals = ivl_linked
  ))
  res_fu <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration",
      frac_unbound = "fu"
    ),
    o_dose,
    intervals = ivl_linked
  ))
  df_plain <- as.data.frame(res_plain)
  df_fu <- as.data.frame(res_fu)

  df_total <- df_fu[df_fu$frac_unbound == "total concentration", ]
  expect_equal(
    df_total[, setdiff(names(df_total), "frac_unbound")],
    df_plain,
    ignore_attr = TRUE
  )
  expect_equal(
    df_total$PPORRES[df_total$PPTESTCD == "ae"],
    950
  )
  expect_equal(
    df_total$PPORRES[df_total$PPTESTCD == "fe"],
    0.95
  )
  expect_equal(
    df_total$PPORRES[df_total$PPTESTCD == "volpk"],
    250
  )
  expect_equal(
    df_total$PPORRES[df_total$PPTESTCD == "clr.last"],
    950 / expected_auclast,
    tolerance = 1e-12
  )
  expect_equal(
    df_total$matrix_ref[df_total$PPTESTCD == "clr.last"],
    "plasma"
  )

  # Unbound results contain only plasma; urine parameters including clr.last
  # are not calculated for rows with NA frac_unbound
  df_unbound <- df_fu[df_fu$frac_unbound == "unbound concentration", ]
  expect_equal(df_unbound$matrix, "plasma")
  expect_equal(df_unbound$PPTESTCD, "auclast")
  expect_equal(df_unbound$PPORRES, expected_auclast * 0.1, tolerance = 1e-12)

  # Exclusion propagation on total plasma auclast reaches total urine clr.last
  # without affecting unbound plasma auclast
  df_excl <- as.data.frame(exclude(res_fu, FUN = exclude_total_plasma_auclast))
  expect_match(
    df_excl$exclude[
      df_excl$frac_unbound == "total concentration" &
        df_excl$PPTESTCD == "clr.last"
    ],
    "Reference auclast.*bad plasma"
  )
  expect_true(is.na(df_excl$exclude[
    df_excl$frac_unbound == "unbound concentration" &
      df_excl$PPTESTCD == "auclast"
  ]))

  # Auto-linked clr.last with only a urine interval returns only total results
  ivl_urine_only <- data.frame(
    matrix = "urine",
    start = 0,
    end = 4,
    clr.last = TRUE
  )
  expect_message(
    res_auto <- pk.nca(PKNCAdata(
      PKNCAconc(
        d_conc,
        conc ~ time | subject / matrix,
        volume = "volume",
        duration = "duration",
        frac_unbound = "fu"
      ),
      o_dose,
      intervals = ivl_urine_only
    )),
    class = "pknca_message_secondary_ref_created"
  )
  df_auto <- as.data.frame(res_auto)
  expect_equal(unique(df_auto$frac_unbound), "total concentration")
  expect_equal(
    df_auto$PPORRES[df_auto$PPTESTCD == "clr.last"],
    950 / expected_auclast,
    tolerance = 1e-12
  )
})

test_that("frac_unbound with all-NA fractions on mixed matrices returns only total results", {
  d_conc <- make_mixed_plasma_urine_conc(fu_plasma = NA_real_, fu_urine = NA_real_)
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 1000),
    dose ~ time | subject
  )
  ivl <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(4, 4),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    fe = c(FALSE, TRUE),
    volpk = c(FALSE, TRUE)
  )
  res_plain <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration"
    ),
    o_dose,
    intervals = ivl
  ))
  expect_no_warning(
    res_fu <- pk.nca(PKNCAdata(
      PKNCAconc(
        d_conc,
        conc ~ time | subject / matrix,
        volume = "volume",
        duration = "duration",
        frac_unbound = "fu"
      ),
      o_dose,
      intervals = ivl
    ))
  )
  df_fu <- as.data.frame(res_fu)
  expect_equal(unique(df_fu$frac_unbound), "total concentration")
  expect_equal(
    df_fu[, setdiff(names(df_fu), "frac_unbound")],
    as.data.frame(res_plain),
    ignore_attr = TRUE
  )
})

test_that("frac_unbound works on a shared interval row covering plasma and urine", {
  d_conc <- data.frame(
    subject = 1,
    matrix = c(rep("plasma", 4), rep("urine", 2)),
    time = c(0, 1, 2, 4, 0, 2),
    conc = c(0, 10, 8, 4, 1.5, 3),
    volume = c(NA, NA, NA, NA, 100, 150),
    duration = c(0, 0, 0, 0, 2, 2),
    fu = c(rep(0.1, 4), rep(NA_real_, 2))
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 1000),
    dose ~ time | subject
  )
  ivl <- data.frame(start = 0, end = 4, cmax = TRUE, ae = TRUE)

  res_plain <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject / matrix, volume = "volume"),
    o_dose,
    intervals = ivl
  ))
  res_fu <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      frac_unbound = "fu"
    ),
    o_dose,
    intervals = ivl
  ))
  df_plain <- as.data.frame(res_plain)
  df_fu <- as.data.frame(res_fu)

  df_total <- df_fu[df_fu$frac_unbound == "total concentration", ]
  expect_equal(
    df_total[, setdiff(names(df_total), "frac_unbound")],
    df_plain,
    ignore_attr = TRUE
  )
  expect_equal(
    df_total$PPORRES[df_total$matrix == "plasma" & df_total$PPTESTCD == "cmax"],
    10
  )
  expect_equal(
    df_total$PPORRES[df_total$matrix == "plasma" & df_total$PPTESTCD == "ae"],
    NA_real_
  )
  expect_equal(
    df_total$PPORRES[df_total$matrix == "urine" & df_total$PPTESTCD == "cmax"],
    3
  )
  expect_equal(
    df_total$PPORRES[df_total$matrix == "urine" & df_total$PPTESTCD == "ae"],
    600
  )

  df_unbound <- df_fu[df_fu$frac_unbound == "unbound concentration", ]
  expect_equal(df_unbound$matrix, c("plasma", "plasma"))
  expect_equal(df_unbound$PPTESTCD, c("cmax", "ae"))
  expect_equal(df_unbound$PPORRES, c(1, NA_real_))
  expect_equal(
    df_unbound$exclude[df_unbound$PPTESTCD == "ae"],
    df_total$exclude[df_total$matrix == "plasma" & df_total$PPTESTCD == "ae"]
  )
  expect_equal(
    df_unbound$exclude[df_unbound$PPTESTCD == "ae"],
    "All volumes are missing"
  )

  # Same shared-row behavior when requesting duration-dependent parameters
  ivl_dur <- data.frame(start = 0, end = 4, cmax = TRUE, ermax = TRUE)
  res_dur_plain <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration"
    ),
    o_dose,
    intervals = ivl_dur
  ))
  res_dur_fu <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration",
      frac_unbound = "fu"
    ),
    o_dose,
    intervals = ivl_dur
  ))
  df_dur_fu <- as.data.frame(res_dur_fu)
  df_dur_total <- df_dur_fu[df_dur_fu$frac_unbound == "total concentration", ]
  expect_equal(
    df_dur_total[, setdiff(names(df_dur_total), "frac_unbound")],
    as.data.frame(res_dur_plain),
    ignore_attr = TRUE
  )
  expect_equal(
    df_dur_total$PPORRES[
      df_dur_total$matrix == "urine" & df_dur_total$PPTESTCD == "ermax"
    ],
    225
  )
  df_dur_unbound <-
    df_dur_fu[df_dur_fu$frac_unbound == "unbound concentration", ]
  expect_equal(df_dur_unbound$matrix, c("plasma", "plasma"))
  expect_equal(df_dur_unbound$PPTESTCD, c("cmax", "ermax"))
  expect_equal(df_dur_unbound$PPORRES, c(1, NA_real_))
  expect_equal(
    df_dur_unbound$exclude[df_dur_unbound$PPTESTCD == "ermax"],
    df_dur_total$exclude[
      df_dur_total$matrix == "plasma" & df_dur_total$PPTESTCD == "ermax"
    ]
  )
})

test_that("frac_unbound works with sparse = FALSE and two dense subjects where one has no fraction", {
  d_two <- data.frame(
    subject = c(rep(1, 4), rep(2, 2)),
    time = c(0, 1, 2, 4, 0, 2),
    conc = c(0, 10, 8, 4, 1.5, 3),
    volume = c(NA, NA, NA, NA, 100, 150),
    duration = c(0, 0, 0, 0, 2, 2),
    fu = c(rep(0.1, 4), rep(NA_real_, 2))
  )
  o_dose <- PKNCAdose(
    data.frame(subject = c(1, 2), time = 0, dose = 1000),
    dose ~ time | subject
  )
  ivl <- data.frame(start = 0, end = 4, cmax = TRUE, ae = TRUE, ermax = TRUE)

  res_plain <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_two,
      conc ~ time | subject,
      volume = "volume",
      duration = "duration",
      sparse = FALSE
    ),
    o_dose,
    intervals = ivl
  ))
  res_fu <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_two,
      conc ~ time | subject,
      volume = "volume",
      duration = "duration",
      frac_unbound = "fu",
      sparse = FALSE
    ),
    o_dose,
    intervals = ivl
  ))
  df_fu <- as.data.frame(res_fu)
  df_total <- df_fu[df_fu$frac_unbound == "total concentration", ]
  expect_equal(
    df_total[, setdiff(names(df_total), "frac_unbound")],
    as.data.frame(res_plain),
    ignore_attr = TRUE
  )
  df_unbound <- df_fu[df_fu$frac_unbound == "unbound concentration", ]
  expect_equal(df_unbound$subject, c(1, 1, 1))
  expect_equal(df_unbound$PPTESTCD, c("cmax", "ae", "ermax"))
  expect_equal(df_unbound$PPORRES, c(1, NA_real_, NA_real_))
  expect_equal(
    df_unbound$exclude,
    c(NA_character_, "All volumes are missing", "All volumes are missing")
  )
})

test_that("frac_unbound with linked clr.last works for one row per matrix and shared rows", {
  d_conc <- data.frame(
    subject = 1,
    matrix = c(rep("plasma", 4), rep("urine", 2)),
    time = c(0, 1, 2, 4, 0, 2),
    conc = c(0, 10, 8, 4, 1.5, 3),
    volume = c(NA, NA, NA, NA, 100, 150),
    duration = c(0, 0, 0, 0, 2, 2),
    fu = c(rep(0.1, 4), rep(NA_real_, 2))
  )
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 1000),
    dose ~ time | subject
  )
  expected_auclast <- 5 + 2 / log(10 / 8) + 8 / log(8 / 4)

  # One row per matrix with explicit link and plasma requesting only cmax:
  # both total and unbound calculate plasma auclast as the link's source
  ivl_exp <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(4, 4),
    cmax = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    interval_id = c("p04", NA_character_),
    clr.last_ref = c(NA_character_, "p04")
  )
  res_exp <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration",
      frac_unbound = "fu"
    ),
    o_dose,
    intervals = ivl_exp
  ))
  df_exp <- as.data.frame(res_exp)
  expect_equal(
    df_exp$PPORRES[
      df_exp$frac_unbound == "total concentration" &
        df_exp$PPTESTCD == "clr.last"
    ],
    600 / expected_auclast,
    tolerance = 1e-12
  )
  df_exp_unb <- df_exp[df_exp$frac_unbound == "unbound concentration", ]
  expect_equal(df_exp_unb$matrix, c("plasma", "plasma"))
  expect_equal(df_exp_unb$PPTESTCD, c("auclast", "cmax"))
  expect_equal(
    df_exp_unb$PPORRES,
    c(expected_auclast * 0.1, 1),
    tolerance = 1e-12
  )

  # One row per matrix with auto-linked clr.last produces no warning on unbound
  ivl_auto <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(4, 4),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE)
  )
  expect_no_warning(
    expect_message(
      res_auto <- pk.nca(PKNCAdata(
        PKNCAconc(
          d_conc,
          conc ~ time | subject / matrix,
          volume = "volume",
          duration = "duration",
          frac_unbound = "fu"
        ),
        o_dose,
        intervals = ivl_auto
      )),
      class = "pknca_message_secondary_ref_created"
    )
  )
  df_auto <- as.data.frame(res_auto)
  expect_equal(
    df_auto$PPORRES[
      df_auto$frac_unbound == "total concentration" &
        df_auto$PPTESTCD == "clr.last"
    ],
    600 / expected_auclast,
    tolerance = 1e-12
  )
  df_auto_unb <- df_auto[df_auto$frac_unbound == "unbound concentration", ]
  expect_equal(df_auto_unb$matrix, "plasma")
  expect_equal(df_auto_unb$PPTESTCD, "auclast")
  expect_equal(df_auto_unb$PPORRES, expected_auclast * 0.1, tolerance = 1e-12)

  # Shared row requesting clr.last without auclast matches total on plasma
  ivl_shared_clr <- data.frame(
    start = 0,
    end = 4,
    cmax = TRUE,
    ae = TRUE,
    clr.last = TRUE
  )
  expect_warning(
    res_sh_plain <- pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject / matrix, volume = "volume"),
      o_dose,
      intervals = ivl_shared_clr
    )),
    class = "pknca_warning_secondary_auto_reference"
  )
  expect_warning(
    expect_warning(
      res_sh_fu <- pk.nca(PKNCAdata(
        PKNCAconc(
          d_conc,
          conc ~ time | subject / matrix,
          volume = "volume",
          frac_unbound = "fu"
        ),
        o_dose,
        intervals = ivl_shared_clr
      )),
      class = "pknca_warning_secondary_auto_reference",
      regexp = "Add 'matrix' to the intervals"
    ),
    class = "pknca_warning_secondary_auto_reference",
    regexp = "The profile is the reference itself"
  )
  df_sh_fu <- as.data.frame(res_sh_fu)
  df_sh_total <- df_sh_fu[df_sh_fu$frac_unbound == "total concentration", ]
  expect_equal(
    df_sh_total[, setdiff(names(df_sh_total), "frac_unbound")],
    as.data.frame(res_sh_plain),
    ignore_attr = TRUE
  )
  df_sh_unb <- df_sh_fu[df_sh_fu$frac_unbound == "unbound concentration", ]
  expect_equal(df_sh_unb$matrix, c("plasma", "plasma", "plasma"))
  expect_equal(df_sh_unb$PPTESTCD, c("cmax", "ae", "clr.last"))
  expect_equal(df_sh_unb$PPORRES, c(1, NA_real_, NA_real_))
  expect_equal(
    df_sh_unb$exclude,
    c(
      NA_character_,
      "All volumes are missing",
      "The profile is the reference itself (it has no collection volume)"
    )
  )
})

test_that("frac_unbound keeps source parameter of explicit link whose requester has no fraction", {
  d_conc <- data.frame(
    subject = 1,
    analyte = c(rep("parent", 4), rep("met", 4)),
    time = c(0, 1, 2, 4, 0, 1, 2, 4),
    conc = c(0, 10, 8, 4, 0, 5, 4, 2),
    fu = c(rep(0.1, 4), rep(NA_real_, 4))
  )
  ivl <- data.frame(
    analyte = c("parent", "met"),
    start = 0,
    end = 4,
    cmax = TRUE,
    mr.auclast = c(FALSE, TRUE),
    interval_id = c("par", NA_character_),
    mr.auclast_ref = c(NA_character_, "par")
  )
  expected_parent_auclast <- 5 + 2 / log(10 / 8) + 8 / log(8 / 4)
  expected_met_auclast <- expected_parent_auclast / 2

  expect_no_warning(
    res <- pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject / analyte, frac_unbound = "fu"),
      intervals = ivl
    ))
  )
  df <- as.data.frame(res)

  df_total <- df[df$frac_unbound == "total concentration", ]
  expect_equal(
    df_total$PPORRES[df_total$analyte == "parent" & df_total$PPTESTCD == "auclast"],
    expected_parent_auclast,
    tolerance = 1e-12
  )
  expect_equal(
    df_total$PPORRES[df_total$analyte == "parent" & df_total$PPTESTCD == "cmax"],
    10
  )
  expect_equal(
    df_total$PPORRES[df_total$analyte == "met" & df_total$PPTESTCD == "auclast"],
    expected_met_auclast,
    tolerance = 1e-12
  )
  expect_equal(
    df_total$PPORRES[df_total$analyte == "met" & df_total$PPTESTCD == "cmax"],
    5
  )
  expect_equal(
    df_total$PPORRES[df_total$analyte == "met" & df_total$PPTESTCD == "mr.auclast"],
    0.5,
    tolerance = 1e-12
  )

  df_unb <- df[df$frac_unbound == "unbound concentration", ]
  expect_equal(df_unb$analyte, c("parent", "parent"))
  expect_equal(df_unb$PPTESTCD, c("auclast", "cmax"))
  expect_equal(
    df_unb$PPORRES,
    c(expected_parent_auclast * 0.1, 1),
    tolerance = 1e-12
  )
})

test_that("frac_unbound checks missing volume and duration on the full data", {
  d_conc <- make_mixed_plasma_urine_conc()
  o_dose <- PKNCAdose(
    data.frame(subject = 1, time = 0, dose = 1000),
    dose ~ time | subject
  )
  ivl_plasma_ae <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(4, 4),
    ae = c(TRUE, TRUE)
  )
  # Volume present on urine rows and NA on plasma rows matches the total run
  res_plain <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration"
    ),
    o_dose,
    intervals = ivl_plasma_ae
  ))
  res_fu <- pk.nca(PKNCAdata(
    PKNCAconc(
      d_conc,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration",
      frac_unbound = "fu"
    ),
    o_dose,
    intervals = ivl_plasma_ae
  ))
  df_fu <- as.data.frame(res_fu)
  df_total <- df_fu[df_fu$frac_unbound == "total concentration", ]
  expect_equal(
    df_total[, setdiff(names(df_total), "frac_unbound")],
    as.data.frame(res_plain),
    ignore_attr = TRUE
  )
  df_unb <- df_fu[df_fu$frac_unbound == "unbound concentration", ]
  expect_equal(df_unb$matrix, "plasma")
  expect_equal(df_unb$PPTESTCD, "ae")
  expect_equal(df_unb$PPORRES, NA_real_)
  expect_equal(df_unb$exclude, "All volumes are missing")

  # Volume omitted everywhere aborts with pknca_error_missing_conc_input
  expect_error(
    pk.nca(PKNCAdata(
      PKNCAconc(
        d_conc,
        conc ~ time | subject / matrix,
        duration = "duration",
        frac_unbound = "fu"
      ),
      o_dose,
      intervals = ivl_plasma_ae
    )),
    class = "pknca_error_missing_conc_input",
    regexp = "No sample volume was given.*ae"
  )

  # Volume all NA everywhere aborts with pknca_error_missing_conc_input
  d_no_vol <- d_conc
  d_no_vol$volume <- NA_real_
  expect_error(
    pk.nca(PKNCAdata(
      PKNCAconc(
        d_no_vol,
        conc ~ time | subject / matrix,
        volume = "volume",
        duration = "duration",
        frac_unbound = "fu"
      ),
      o_dose,
      intervals = ivl_plasma_ae
    )),
    class = "pknca_error_missing_conc_input",
    regexp = "No sample volume was given.*ae"
  )

  # Duration omitted everywhere aborts for ermax
  expect_error(
    pk.nca(PKNCAdata(
      PKNCAconc(
        d_conc,
        conc ~ time | subject / matrix,
        volume = "volume",
        frac_unbound = "fu"
      ),
      o_dose,
      intervals = data.frame(start = 0, end = 4, cmax = TRUE, ermax = TRUE)
    )),
    class = "pknca_error_missing_conc_input",
    regexp = "No sample duration was given.*ermax"
  )
})

test_that("frac_unbound helpers handle degenerate inputs", {
  d_single <- data.frame(
    subject = 1,
    matrix = c("plasma", "urine"),
    time = c(1, 0),
    conc = c(10, 5),
    volume = c(NA, 100),
    duration = c(0, 2),
    fu = c(0.2, NA)
  )
  o_data <- PKNCAdata(
    PKNCAconc(
      d_single,
      conc ~ time | subject / matrix,
      volume = "volume",
      duration = "duration",
      frac_unbound = "fu"
    ),
    intervals = data.frame(
      matrix = c("plasma", "urine"),
      start = c(0, 0),
      end = c(4, 4),
      cmax = c(TRUE, FALSE),
      ae = c(FALSE, TRUE)
    )
  )
  df_single <- as.data.frame(pk.nca(o_data))
  expect_equal(
    df_single$PPORRES[df_single$frac_unbound == "unbound concentration"],
    2
  )
  expect_equal(
    df_single$PPORRES[
      df_single$frac_unbound == "total concentration" &
        df_single$PPTESTCD == "ae"
    ],
    500
  )

  expect_equal(
    nrow(PKNCA:::pk_nca_keep_unbound_intervals(
      data.frame(
        data_conc = I(list()),
        data_intervals = I(list())
      ),
      sparse = FALSE,
      post_bolus_times = list()
    )),
    0L
  )
  expect_equal(
    nrow(PKNCA:::pk_nca_keep_unbound_intervals(
      data.frame(
        data_conc = I(list(NULL)),
        data_intervals = I(list(NULL))
      ),
      sparse = FALSE,
      post_bolus_times = list(numeric(0))
    )),
    0L
  )
})

test_that("running an NCA does not change the parameter registry", {
  before <- get.interval.cols()

  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  o_data_dense <-
    PKNCAdata(
      PKNCAconc(tmpconc, formula = conc~time|treatment+ID),
      PKNCAdose(tmpdose, formula = dose~time|treatment+ID)
    )
  pk.nca(o_data_dense)
  expect_identical(get.interval.cols(), before)
  # The run filled the cache that lives outside the registry
  expect_identical(
    PKNCA:::.PKNCAEnv$interval.cols_derived$arg_spec[["cmax"]],
    list(arglist = list(conc = "conc", check = "check"), required = "conc")
  )

  d_sparse <- sparse_example_conc(include_dose = FALSE)
  suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_sparse, conc~time|id, sparse = TRUE),
    intervals = data.frame(start = 0, end = 24, auclast = TRUE)
  )))
  expect_identical(get.interval.cols(), before)
  expect_false(is.null(PKNCA:::.PKNCAEnv$interval.cols_derived$arg_spec_sparse[["auclast"]]))
  # No registered definition carries a field that only a cache would add
  field_names <- unlist(lapply(get.interval.cols(), names))
  expect_false(any(field_names %in% c("arg_spec", "arg_spec_sparse") | startsWith(field_names, "requires_")))
})

test_that("parameter_arg_spec() caches per parameter and sparse flag until the registry changes", {
  local_interval_cols()
  add.interval.col(
    name = "pknca_test_arg_spec", FUN = "mean", unit_type = "conc",
    pretty_name = "test", desc = "test"
  )
  spec_mean <- list(arglist = list(x = "x"), required = "x")
  expect_identical(parameter_arg_spec("pknca_test_arg_spec"), spec_mean)
  expect_identical(
    PKNCA:::.PKNCAEnv$interval.cols_derived$arg_spec[["pknca_test_arg_spec"]],
    spec_mean
  )
  # A second call returns what the cache holds rather than recomputing
  marker <- list(arglist = list(x = "cached"), required = character(0))
  PKNCA:::set_interval_cols_derived("arg_spec", list(pknca_test_arg_spec = marker))
  expect_identical(parameter_arg_spec("pknca_test_arg_spec"), marker)

  # The dense and sparse specs of one parameter are cached separately (the
  # sparse spec maps conc and time to the pooled samples later, in
  # remap_sparse_sources())
  expect_identical(
    parameter_arg_spec("auclast", sparse = TRUE),
    list(
      arglist = list(conc = "conc", time = "time", subject = "subject", options = "options"),
      required = c("conc", "time", "subject")
    )
  )
  expect_identical(
    parameter_arg_spec("auclast", sparse = FALSE)$required,
    c("conc", "time")
  )

  # Redefining the parameter gives a fresh spec
  registry_mean <- get("interval.cols", envir = PKNCA:::.PKNCAEnv)
  add.interval.col(
    name = "pknca_test_arg_spec", FUN = "median", unit_type = "conc",
    pretty_name = "test", desc = "test"
  )
  spec_median <- list(arglist = list(x = "x", na.rm = "na.rm"), required = "x")
  expect_identical(parameter_arg_spec("pknca_test_arg_spec"), spec_median)
  # Restoring a saved registry by assignment, which bypasses add.interval.col(),
  # also gives a fresh spec
  assign("interval.cols", registry_mean, envir = PKNCA:::.PKNCAEnv)
  expect_identical(parameter_arg_spec("pknca_test_arg_spec"), spec_mean)
})

test_that("an empty imputation string means no imputation", {
  d_conc <- data.frame(time = 1:4, conc = c(4, 3, 2, 1))
  o_conc <- PKNCAconc(d_conc, conc~time)
  o_dose <- PKNCAdose(data.frame(time = 0, dose = 1), dose~time)
  intervals <- data.frame(start = 0, end = 4, auclast = TRUE)
  expect_warning(
    res_none <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals))),
    class = "pknca_warning_auc_before_first"
  )
  # No concentration at the interval start, so auclast is not calculable
  expect_equal(res_none$PPORRES, NA_real_)
  for (current_impute in c("", " ", " , ")) {
    # As the whole-dataset setting
    expect_warning(
      res_arg <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals, impute = current_impute))),
      class = "pknca_warning_auc_before_first"
    )
    expect_equal(res_arg$PPORRES, NA_real_)
    expect_equal(res_arg$exclude, res_none$exclude)
    # As an interval column, next to an interval that does impute
    intervals_col <- data.frame(start = 0, end = c(4, 4), auclast = TRUE, impute = c(current_impute, "start_conc0"))
    expect_warning(
      res_col <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals_col))),
      class = "pknca_warning_auc_before_first"
    )
    # 4*1/2 for the imputed 0 at time 0, then the log-down trapezoids of the
    # observed data
    expect_equal(
      res_col$PPORRES,
      c(NA_real_, 2 + (4 - 3)/log(4/3) + (3 - 2)/log(3/2) + (2 - 1)/log(2/1))
    )
  }
})

test_that("pk.nca() reads a PKNCAdata object without an impute setting as no imputation", {
  d_conc <- data.frame(time = 0:4, conc = c(0, 4, 3, 2, 1))
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc~time),
      PKNCAdose(data.frame(time = 0, dose = 1), dose~time),
      intervals = data.frame(start = 0, end = 4, auclast = TRUE)
    )
  o_data_null <- o_data
  o_data_null$impute <- NULL
  expect_equal(
    as.data.frame(pk.nca(o_data_null))$PPORRES,
    as.data.frame(pk.nca(o_data))$PPORRES
  )
})

test_that("volume and collection duration follow the observations through imputation", {
  # Urine collections starting at 2, 6, 12, and 18 hours; none starts at the
  # dose.  The plasma profile gives the AUC for renal clearance.
  d_conc <-
    data.frame(
      subject = 1,
      PCSPEC = rep(c("plasma", "urine"), times = c(3, 4)),
      time = c(0, 12, 24, 2, 6, 12, 18),
      duration = c(0, 0, 0, 4, 6, 6, 6),
      conc = c(0, 6, 2, 100, 50, 20, 10),
      vol = c(NA, NA, NA, 1, 2, 3, 4)
    )
  o_conc <- PKNCAconc(d_conc, conc~time|PCSPEC+subject, volume = "vol", duration = "duration")
  o_dose <- PKNCAdose(data.frame(subject = 1, time = 0, dose = 1000), dose~time|subject)
  urine_params <- c("ae", "fe", "volpk", "ermax", "ertmax", "ertlst", "erlst", "erint", "clr.last")
  intervals <-
    data.frame(
      PCSPEC = c("plasma", "urine"),
      start = 0, end = 24,
      interval_id = c("plasma024", NA),
      auclast = c(TRUE, FALSE),
      clr.last_ref = c(NA, "plasma024")
    )
  intervals[urine_params] <- rep(list(c(FALSE, TRUE)), length(urine_params))
  # start_conc0 adds a concentration of 0 at time 0 to the urine.  It has no
  # collection, so it adds nothing to the amount or the volume and has no
  # excretion rate:  the results are those of the four collections.
  expect_no_warning(
    res <-
      as.data.frame(pk.nca(PKNCAdata(
        o_conc, o_dose, intervals = intervals, impute = "start_conc0",
        options = list(auc.method = "linear")
      )))
  )
  res_urine <- res[res$PCSPEC == "urine", ]
  expected <-
    c(
      ae = 100 + 100 + 60 + 40, fe = 300/1000, volpk = 10,
      # The excretion rates are 25, 50/3, 10, and 20/3 at the midpoints 4, 9,
      # 15, and 21
      ermax = 25, ertmax = 4, ertlst = 21, erlst = 40/6,
      erint = 300/24,
      # auclast = (0+6)/2*12 + (6+2)/2*12 = 84
      clr.last = 300/84
    )
  expect_equal(
    setNames(res_urine$PPORRES, res_urine$PPTESTCD)[names(expected)],
    expected
  )
  expect_equal(res_urine$exclude, rep(NA_character_, nrow(res_urine)))

  # end_conc_drop drops the collection that starts at the end of the interval,
  # with its volume and duration
  o_conc_urine <-
    PKNCAconc(d_conc[d_conc$PCSPEC == "urine", ], conc~time|subject, volume = "vol", duration = "duration")
  intervals_drop <- data.frame(start = 0, end = 18)
  intervals_drop[c("ae", "volpk", "ermax", "ertlst", "erlst")] <- TRUE
  expect_no_warning(
    res_drop <- as.data.frame(pk.nca(PKNCAdata(o_conc_urine, o_dose, intervals = intervals_drop, impute = "end_conc_drop")))
  )
  expect_equal(
    setNames(res_drop$PPORRES, res_drop$PPTESTCD)[c("ae", "volpk", "ermax", "ertlst", "erlst")],
    c(ae = 260, volpk = 6, ermax = 25, ertlst = 15, erlst = 10)
  )
})

test_that("volume follows the observations when start_predose shifts a predose sample to the start", {
  # A predose collection at -0.5 is shifted to the start of the interval as a
  # new observation, which was not collected in the interval:  the amount and
  # volume are those of the four collections in it
  d_urine <-
    data.frame(
      time = c(-0.5, 2, 6, 12, 18),
      duration = c(0.5, 4, 6, 6, 6),
      conc = c(1, 100, 50, 20, 10),
      vol = c(5, 1, 2, 3, 4)
    )
  o_conc <- PKNCAconc(d_urine, conc~time, volume = "vol", duration = "duration")
  o_dose <- PKNCAdose(data.frame(time = 0, dose = 1000), dose~time)
  intervals <- data.frame(start = 0, end = 24, ae = TRUE, volpk = TRUE, ermax = TRUE)
  for (impute in c("start_predose", "start_predose,start_conc0")) {
    expect_no_warning(
      res <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals, impute = impute)))
    )
    expect_equal(
      setNames(res$PPORRES, res$PPTESTCD)[c("ae", "volpk", "ermax")],
      c(ae = 300, volpk = 10, ermax = 25),
      info = impute
    )
  }
})

test_that("ctrough, cstart, and aumcint use the interval's own times for an interval not starting at zero", {
  d_conc <- data.frame(
    time = c(0, 1, 2, 4, 8, 12, 13, 14, 16, 20, 24),
    conc = c(0, 5, 4, 3, 2, 1, 5.5, 4.5, 3.2, 2.1, 1.1)
  )
  d_dose <- data.frame(time = c(0, 12), dose = 1)
  intervals <-
    data.frame(
      start = c(0, 12), end = c(12, 24),
      ctrough = TRUE, cstart = TRUE, auclast = TRUE, aumclast = TRUE,
      aucint.last = TRUE, aumcint.last = TRUE, cav.int.last = TRUE
    )
  # The single-dose and interval AUCs are requested together to compare them
  expect_warning(
    o_data <- PKNCAdata(PKNCAconc(d_conc, conc ~ time), PKNCAdose(d_dose, dose ~ time), intervals = intervals),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_warning(
    o_nca <- pk.nca(o_data),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  result <- as.data.frame(o_nca)
  get_value <- function(start, testcd) {
    result$PPORRES[result$start == start & result$PPTESTCD == testcd]
  }
  # The concentrations at the start and end of each interval
  expect_equal(get_value(0, "cstart"), 0)
  expect_equal(get_value(0, "ctrough"), 1)
  expect_equal(get_value(12, "cstart"), 1)
  expect_equal(get_value(12, "ctrough"), 1.1)
  # AUMC uses the time since the start of the interval, whether integrated over
  # the interval's own data (aumclast) or over the group's (aumcint.last)
  aumc_second <- as.numeric(pk.calc.aumc(conc = d_conc$conc[6:11], time = d_conc$time[6:11] - 12))
  expect_equal(get_value(12, "aumclast"), aumc_second)
  expect_equal(get_value(12, "aumcint.last"), aumc_second)
  expect_equal(get_value(0, "aumcint.last"), get_value(0, "aumclast"))
  # AUC and Cav do not depend on where time zero is
  auc_second <- as.numeric(pk.calc.auc(conc = d_conc$conc[6:11], time = d_conc$time[6:11] - 12))
  expect_equal(get_value(12, "aucint.last"), auc_second)
  expect_equal(get_value(12, "cav.int.last"), auc_second / 12)
})

test_that("ctrough and cstart match the interval bounds exactly for a non-integer start, and are NA without a sample there", {
  d_conc <- data.frame(time = c(0, 1, 2, 4, 8, 12) + 0.3, conc = c(1, 5, 4, 3, 2, 1.5))
  d_dose <- data.frame(time = 0.3, dose = 1)
  intervals <-
    data.frame(start = c(0.3, 1.3), end = c(12.3, 11), ctrough = TRUE, cstart = TRUE)
  o_data <- PKNCAdata(PKNCAconc(d_conc, conc ~ time), PKNCAdose(d_dose, dose ~ time), intervals = intervals)
  result <- as.data.frame(suppressWarnings(pk.nca(o_data)))
  get_value <- function(start, testcd) {
    result$PPORRES[result$start == start & result$PPTESTCD == testcd]
  }
  expect_equal(get_value(0.3, "cstart"), 1)
  expect_equal(get_value(0.3, "ctrough"), 1.5)
  expect_equal(get_value(1.3, "cstart"), 5)
  # No sample at 11
  expect_equal(get_value(1.3, "ctrough"), NA_real_)
})

test_that("aumcint.inf.obs with an infinite end is an error pointing to aumcinf.obs", {
  d_conc <- data.frame(
    time = c(0, 1, 2, 4, 8, 12, 13, 14, 16, 20, 24),
    conc = c(0, 5, 4, 3, 2, 1, 5.5, 4.5, 3.2, 2.1, 1.1)
  )
  d_dose <- data.frame(time = c(0, 12), dose = 1)
  intervals <- data.frame(start = 12, end = Inf, aumcinf.obs = TRUE, aumcint.inf.obs = TRUE)
  err <-
    expect_error(
      PKNCAdata(PKNCAconc(d_conc, conc ~ time), PKNCAdose(d_dose, dose ~ time), intervals = intervals),
      class = "pknca_error_aucint_infinite_end"
    )
  expect_equal(
    conditionMessage(err),
    paste(
      "Interval AUC parameters cannot be used when `end` is `Inf`:",
      "  aumcint.inf.obs: use aumcinf.obs instead",
      sep = "\n"
    )
  )
})

test_that("calculation functions get the interval's own times relative to its start and the rest on the original scale", {
  fn_name <- "pknca_test_time_scale_fn_"
  received <- new.env(parent = emptyenv())
  assign(
    fn_name,
    function(conc, time, time.dose, time.group, time.dose.group, start, end, time.start, time.end) {
      received$args <-
        list(
          time = time, time.dose = time.dose, time.group = time.group,
          time.dose.group = time.dose.group, start = start, end = end,
          time.start = time.start, time.end = time.end
        )
      1
    },
    envir = .GlobalEnv
  )
  local_interval_cols()
  on.exit(rm(list = fn_name, envir = .GlobalEnv), add = TRUE)
  add.interval.col(
    "pknca_test_time_scale_col_",
    FUN = fn_name,
    unit_type = "conc",
    pretty_name = "Test: time scale",
    desc = "Test of the time scale"
  )
  d_conc <- data.frame(time = c(0, 2, 12, 14, 24), conc = c(0, 5, 1, 5, 1))
  d_dose <- data.frame(time = c(0, 12), dose = 1)
  intervals <- data.frame(start = 12, end = 24, pknca_test_time_scale_col_ = TRUE)
  o_data <- PKNCAdata(PKNCAconc(d_conc, conc ~ time), PKNCAdose(d_dose, dose ~ time), intervals = intervals)
  suppressMessages(pk.nca(o_data))
  expect_equal(
    received$args,
    list(
      time = c(0, 2, 12), time.dose = 0,
      time.group = c(0, 2, 12, 14, 24), time.dose.group = c(0, 12),
      start = 12, end = 24,
      time.start = 0, time.end = 12
    )
  )
})

test_that("a BLQ or missing value after Tlast replaced by a number is the last measurement for every parameter", {
  # When the replaced value counts for AUClast and lambda.z, it is also Tlast
  # and Clast, so the extrapolation starts from it rather than being added
  # to an AUClast that already ends there.
  d_conc <- data.frame(ID = 1, time = c(0, 0.5, 1, 2, 4, 8, 12, 24), conc = c(0, 5, 9, 12, 10, 5, 1.6, 0))
  d_na <- d_conc
  d_na$conc[d_na$time == 24] <- NA
  o_dose <- PKNCAdose(data.frame(ID = 1, time = 0, dose = 100), dose ~ time | ID)
  intervals <-
    data.frame(
      start = 0, end = Inf, auclast = TRUE, aumclast = TRUE, tlast = TRUE, clast.obs = TRUE,
      lambda.z = TRUE, lambda.z.time.last = TRUE, clast.pred = TRUE, aucinf.obs = TRUE,
      aucinf.pred = TRUE, aumcinf.obs = TRUE
    )
  results <-
    list(
      blq = pk.nca(PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | ID), o_dose, intervals = intervals,
        options = list(conc.blq = list(first = "keep", middle = "drop", last = 0.5))
      )),
      na = pk.nca(PKNCAdata(
        PKNCAconc(d_na, conc ~ time | ID), o_dose, intervals = intervals,
        options = list(conc.na = 0.5)
      ))
    )
  for (current in results) {
    v <- as.data.frame(current)
    v <- setNames(v$PPORRES, v$PPTESTCD)
    lz <- v[["lambda.z"]]
    expect_equal(v[["auclast"]], 89.32739, tolerance = 1e-6)
    expect_equal(v[["tlast"]], 24)
    expect_equal(v[["lambda.z.time.last"]], 24)
    expect_equal(v[["clast.obs"]], 0.5)
    expect_equal(v[["clast.pred"]], 0.4252507, tolerance = 1e-6)
    expect_equal(v[["aucinf.obs"]], v[["auclast"]] + 0.5 / lz)
    expect_equal(v[["aucinf.obs"]], 92.70331, tolerance = 1e-6)
    expect_equal(v[["aucinf.pred"]], v[["auclast"]] + v[["clast.pred"]] / lz)
    expect_equal(v[["aucinf.pred"]], 92.19861, tolerance = 1e-6)
    expect_equal(v[["aumcinf.obs"]], v[["aumclast"]] + 0.5 * 24 / lz + 0.5 / lz^2)
    expect_equal(v[["aumcinf.obs"]], 661.7569, tolerance = 1e-6)
  }
  # A partial area past the replaced point extrapolates from it, too
  r36 <-
    pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID), o_dose,
      intervals = data.frame(start = 0, end = 36, aucint.inf.obs = TRUE, aucint.inf.pred = TRUE),
      options = list(conc.blq = list(first = "keep", middle = "drop", last = 0.5))
    ))
  v36 <- as.data.frame(r36)
  v36 <- setNames(v36$PPORRES, v36$PPTESTCD)
  expect_equal(v36[["aucint.inf.obs"]], 92.13246, tolerance = 1e-6)
  expect_equal(v36[["aucint.inf.pred"]], 91.71311, tolerance = 1e-6)
})

test_that("hl_doses_before_end() selects doses starting before the end on the interval scale", {
  # Doses at 20 (6 h), 30 (1 h), and 48 (interval end) for the interval [24, 48]
  expect_equal(
    hl_doses_before_end(time.dose = c(20, 30, 48), duration.dose = c(6, 1, 2), start = 24, end = 48),
    list(time.dose = c(-4, 6), duration.dose = c(6, 1))
  )
  # A scalar duration applies to every selected dose; NULL means no duration.
  expect_equal(
    hl_doses_before_end(time.dose = c(0, 12), duration.dose = 2, start = 0, end = 24),
    list(time.dose = c(0, 12), duration.dose = c(2, 2))
  )
  expect_equal(
    hl_doses_before_end(time.dose = c(0, 12), duration.dose = NULL, start = 0, end = 24),
    list(time.dose = c(0, 12), duration.dose = c(0, 0))
  )
  # Missing dose times are dropped; nothing before the end gives NA.
  expect_equal(
    hl_doses_before_end(time.dose = c(NA, 2), duration.dose = c(1, 3), start = 0, end = 24),
    list(time.dose = 2, duration.dose = 3)
  )
  expect_equal(
    hl_doses_before_end(time.dose = c(24, NA), duration.dose = c(1, 1), start = 0, end = 24),
    list(time.dose = NA_real_, duration.dose = NA_real_)
  )
  expect_equal(
    hl_doses_before_end(time.dose = numeric(0), duration.dose = numeric(0), start = 0, end = 24),
    list(time.dose = NA_real_, duration.dose = NA_real_)
  )
})

test_that("hl_doses_before_end() refuses a duration that does not match the doses", {
  expect_error(
    hl_doses_before_end(time.dose = c(0, 12, 24), duration.dose = c(1, 2), start = 0, end = 48),
    class = "pknca_error_hl_dose_duration_length",
    regexp = "length 1 or the length of time.dose \\(3\\), not 2"
  )
})

test_that("c0_only_params() selects c0 and parameters depending on c0 alone", {
  expect_equal(c0_only_params(character(0)), character(0))
  expect_equal(c0_only_params(c("cmax", "auclast")), character(0))
  expect_equal(c0_only_params(c("auclast", "c0", "aucivlast")), "c0")
  all_c0_only <- c0_only_params(names(get.interval.cols()))
  expect_true(all(c("c0", "mr.c0", "ratio.c0") %in% all_c0_only))
  expect_false(any(c("aucivlast", "cl.iv.inf.obs", "cmax") %in% all_c0_only))

  local_interval_cols()
  add.interval.col(
    "pknca_test_c0_only",
    FUN = "pk.calc.dn",
    values = c(FALSE, TRUE),
    unit_type = "conc_dosenorm",
    pretty_name = "Test C0 only",
    desc = "Test parameter depending on c0 alone",
    depends = "c0",
    formalsmap = list(parameter = "c0")
  )
  expect_true("pknca_test_c0_only" %in% c0_only_params(names(get.interval.cols())))

  c0_only_before_fun <- c0_only_params(names(get.interval.cols()))
  add.interval.col(
    "pknca_test_c0_fun",
    FUN = "pk.calc.c0",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test C0 function",
    desc = "Test custom c0 parameter"
  )
  add.interval.col(
    "pknca_test_c0_fun_dep",
    FUN = "pk.calc.dn",
    values = c(FALSE, TRUE),
    unit_type = "conc_dosenorm",
    pretty_name = "Test C0 function dependant",
    desc = "Test dependant of custom c0",
    depends = "pknca_test_c0_fun",
    formalsmap = list(parameter = "pknca_test_c0_fun")
  )
  c0_only_after_fun <- c0_only_params(names(get.interval.cols()))
  expect_setequal(
    setdiff(c0_only_after_fun, c0_only_before_fun),
    c("pknca_test_c0_fun", "pknca_test_c0_fun_dep")
  )
  expect_setequal(
    c0_only_after_fun,
    c(c0_only_before_fun, "pknca_test_c0_fun", "pknca_test_c0_fun_dep")
  )
  expect_equal(c0_only_params(character(0), all_intervals = list()), character(0))
  expect_equal(c0_only_params("c0", all_intervals = list()), "c0")
})

test_that("pk.nca() computes c0 from unimputed data regardless of how imputation is supplied", {
  d_post <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  expected_c0 <- pk.calc.c0(conc = d_post$conc, time = d_post$time)
  expect_equal(expected_c0, 100)

  d_ss <- rbind(data.frame(id = 1, time = -0.1, conc = 2), d_post)
  o_conc <- PKNCAconc(d_ss, conc ~ time | id)
  o_dose <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )

  # 1. PKNCAdata(impute = "start_predose") on explicit intervals
  dat_arg <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 8, c0 = TRUE, cmax = TRUE),
    impute = "start_predose"
  )
  res_arg <- as.data.frame(pk.nca(dat_arg))
  expect_equal(res_arg$PPORRES[res_arg$PPTESTCD == "c0"], expected_c0)
  expect_false(grepl("Imputation:", res_arg$PPANMETH[res_arg$PPTESTCD == "c0"], fixed = TRUE))
  expect_true(grepl("Imputation: start_predose", res_arg$PPANMETH[res_arg$PPTESTCD == "cmax"], fixed = TRUE))

  # 2. PKNCAdata(impute = "start_predose") with auto-generated intervals
  dat_auto <- PKNCAdata(o_conc, o_dose, impute = "start_predose")
  res_auto <- as.data.frame(pk.nca(dat_auto))
  expect_equal(res_auto$PPORRES[res_auto$PPTESTCD == "c0"], expected_c0)

  # 3. PKNCAdata(impute = "start_predose") requesting c0 alone
  dat_c0_only <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 8, c0 = TRUE),
    impute = "start_predose"
  )
  res_c0_only <- as.data.frame(pk.nca(dat_c0_only))
  expect_equal(res_c0_only$PPORRES, expected_c0)
  expect_false(grepl("Imputation:", res_c0_only$PPANMETH, fixed = TRUE))

  # 4. interval_add_impute()
  dat_added <- interval_add_impute(
    PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 8, c0 = TRUE, cmax = TRUE)),
    target_impute = "start_predose"
  )
  res_added <- as.data.frame(pk.nca(dat_added))
  expect_equal(res_added$PPORRES[res_added$PPTESTCD == "c0"], expected_c0)

  # 5. Hand-written impute column with start_predose and start_cmin
  dat_col_predose <- PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 8, c0 = TRUE, cmax = TRUE, impute = "start_predose")
  )
  res_col_predose <- as.data.frame(pk.nca(dat_col_predose))
  expect_equal(res_col_predose$PPORRES[res_col_predose$PPTESTCD == "c0"], expected_c0)

  dat_col_cmin <- PKNCAdata(
    PKNCAconc(d_post, conc ~ time | id), o_dose,
    intervals = data.frame(start = 0, end = 8, c0 = TRUE, cmax = TRUE, impute = "start_cmin")
  )
  res_col_cmin <- as.data.frame(pk.nca(dat_col_cmin))
  expect_equal(res_col_cmin$PPORRES[res_col_cmin$PPTESTCD == "c0"], expected_c0)

  # 6. aucivlast on an imputed row uses unimputed c0 and matches unimputed aucivlast
  res_unimp_iv <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 8, aucivlast = TRUE)
  ))))
  expected_aucivlast <- res_unimp_iv$PPORRES[res_unimp_iv$PPTESTCD == "aucivlast"]
  for (imp in c("start_predose", "start_cmin", "start_conc0")) {
    res_imp_iv <- as.data.frame(pk.nca(PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = 8, aucivlast = TRUE),
      impute = imp
    )))
    expect_equal(
      res_imp_iv$PPORRES[res_imp_iv$PPTESTCD == "c0"],
      expected_c0,
      info = imp
    )
    expect_equal(
      res_imp_iv$PPORRES[res_imp_iv$PPTESTCD == "aucivlast"],
      expected_aucivlast,
      tolerance = 1e-12,
      info = imp
    )
  }

  # 7. Measured nonzero concentration at time = 0 is preserved for c0 even under start_conc0
  d_measured_0 <- rbind(data.frame(id = 1, time = 0, conc = 95), d_post)
  res_meas0 <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_measured_0, conc ~ time | id), o_dose,
    intervals = data.frame(start = 0, end = 8, c0 = TRUE, auclast = TRUE),
    impute = "start_conc0"
  )))
  expect_equal(res_meas0$PPORRES[res_meas0$PPTESTCD == "c0"], 95)
})

# A parameter calculated from c0 alone, for the test below
helper_c0_first_time <- function(c0, time) {
  c0 + min(time)
}

test_that("parameters depending on c0 alone use unimputed data and degenerate inputs behave cleanly", {
  d_post <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  d_ss <- rbind(data.frame(id = 1, time = -0.1, conc = 2), d_post)
  o_conc <- PKNCAconc(d_ss, conc ~ time | id)
  o_dose <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )

  # Custom parameter depending on c0 alone receives unimputed conc/time and c0
  local_interval_cols()
  local_global_fun("pknca_test_c0_first_time", helper_c0_first_time)
  add.interval.col(
    "c0_plus_tfirst",
    FUN = "pknca_test_c0_first_time",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "C0 + tfirst",
    desc = "Test parameter depending on c0 alone",
    depends = "c0"
  )
  res_custom <- as.data.frame(pk.nca(PKNCAdata(
    o_conc, o_dose,
    intervals = data.frame(start = 0, end = 8, c0_plus_tfirst = TRUE, cmax = TRUE),
    impute = "start_predose"
  )))
  # min(time) is 0.25 (unimputed), not 0 (imputed by start_predose)
  expect_equal(res_custom$PPORRES[res_custom$PPTESTCD == "c0_plus_tfirst"], 100.25)
  expect_false(grepl("Imputation:", res_custom$PPANMETH[res_custom$PPTESTCD == "c0_plus_tfirst"], fixed = TRUE))

  # Degenerate: single post-dose point with predose trough under start_predose
  d_single_pt <- data.frame(id = 1, time = c(-0.1, 1), conc = c(2, 50))
  res_single_pt <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_single_pt, conc ~ time | id), o_dose,
    intervals = data.frame(start = 0, end = 8, c0 = TRUE, cmax = TRUE),
    impute = "start_predose"
  )))
  expect_equal(res_single_pt$PPORRES[res_single_pt$PPTESTCD == "c0"], 50)

  # Degenerate: all concentrations NA under start_conc0 gives NA, not 0
  d_all_na <- data.frame(id = 1, time = c(0, 1, 2), conc = c(NA_real_, NA_real_, NA_real_))
  expect_warning(
    o_conc_na <- PKNCAconc(d_all_na, conc ~ time | id),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_warning(
    res_na <- as.data.frame(pk.nca(PKNCAdata(
      o_conc_na, o_dose,
      intervals = data.frame(start = 0, end = 2, c0 = TRUE, cmax = TRUE),
      impute = "start_conc0"
    ))),
    class = "pknca_warning_all_concentration_missing"
  )
  c0_na_row <- res_na[res_na$PPTESTCD == "c0", ]
  expect_equal(c0_na_row$PPORRES, NA_real_)
  expect_equal(c0_na_row$exclude, "All concentrations are missing")
})

test_that("pk.nca() resolves by_route formalsmap and depends per interval route", {
  local_by_route_param(
    "pknca_test_route_param",
    plain = "auclast",
    iv_bolus = "aucivlast",
    pretty_name = "Test route param",
    desc = "Test route param"
  )

  d_conc <- data.frame(
    id = 1,
    time = c(0, 0.25, 0.5, 1, 2, 4, 8),
    conc = c(0, 80, 64, 41, 17, 3.4, 0.7)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  ivl <- data.frame(start = 0, end = 8, pknca_test_route_param = TRUE)

  # IV bolus: uses aucivlast and reports aucivlast and c0
  o_dose_bolus <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )
  res_bolus <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose_bolus, intervals = ivl)))
  expect_equal(
    sort(res_bolus$PPTESTCD),
    c("aucivlast", "auclast", "c0", "pknca_test_route_param")
  )
  auciv_val <- res_bolus$PPORRES[res_bolus$PPTESTCD == "aucivlast"]
  auclast_val <- res_bolus$PPORRES[res_bolus$PPTESTCD == "auclast"]
  expect_false(isTRUE(all.equal(auciv_val, auclast_val)))
  expect_equal(
    res_bolus$PPORRES[res_bolus$PPTESTCD == "pknca_test_route_param"],
    auciv_val * 2,
    tolerance = 1e-12
  )

  # IV infusion (duration 1): uses auclast and reports no c0, aucivlast, aumcivlast
  o_dose_inf <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 1
  )
  res_inf <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose_inf, intervals = ivl)))
  expect_equal(
    sort(res_inf$PPTESTCD),
    c("auclast", "pknca_test_route_param")
  )
  expect_equal(
    res_inf$PPORRES[res_inf$PPTESTCD == "pknca_test_route_param"],
    res_inf$PPORRES[res_inf$PPTESTCD == "auclast"] * 2,
    tolerance = 1e-12
  )

  # Extravascular: uses auclast and reports no c0, aucivlast, aumcivlast
  o_dose_ev <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "extravascular"
  )
  res_ev <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose_ev, intervals = ivl)))
  expect_equal(
    sort(res_ev$PPTESTCD),
    c("auclast", "pknca_test_route_param")
  )
  expect_equal(
    res_ev$PPORRES[res_ev$PPTESTCD == "pknca_test_route_param"],
    res_ev$PPORRES[res_ev$PPTESTCD == "auclast"] * 2,
    tolerance = 1e-12
  )

  # No-dose analysis: extravascular default needs no dose inputs, so no
  # missing-dose message is emitted
  expect_no_message(
    res_nodose <- as.data.frame(pk.nca(PKNCAdata(o_conc, intervals = ivl))),
    class = "pknca_message_missing_dose"
  )
  expect_equal(
    sort(res_nodose$PPTESTCD),
    c("auclast", "pknca_test_route_param")
  )
  expect_equal(
    res_nodose$PPORRES[res_nodose$PPTESTCD == "pknca_test_route_param"],
    res_nodose$PPORRES[res_nodose$PPTESTCD == "auclast"] * 2,
    tolerance = 1e-12
  )

  # parameter_arg_spec() caches route-specific specs independently
  spec_bolus <- PKNCA:::parameter_arg_spec("pknca_test_route_param", route = "iv_bolus")
  spec_inf <- PKNCA:::parameter_arg_spec("pknca_test_route_param", route = "iv_infusion")
  expect_equal(spec_bolus$arglist$auc, "aucivlast")
  expect_equal(spec_inf$arglist$auc, "auclast")
  expect_identical(
    PKNCA:::parameter_arg_spec("pknca_test_route_param", route = "iv_bolus"),
    spec_bolus
  )
  expect_identical(
    PKNCA:::parameter_arg_spec("pknca_test_route_param", route = "iv_infusion"),
    spec_inf
  )
})

test_that("pk.nca() switches by_route inputs across intervals when route changes in one group", {
  local_by_route_param(
    "pknca_test_route_multi",
    plain = "auclast",
    iv_bolus = "aucivlast",
    pretty_name = "Test route multi",
    desc = "Test route multi"
  )
  local_by_route_param(
    "pknca_test_route_partial",
    plain = "cmin",
    iv_bolus = "cmax",
    unit_type = "conc",
    pretty_name = "Test route partial",
    desc = "Test route partial"
  )

  # One subject receives IV bolus at t = 0, IV infusion (dur 1) at t = 12,
  # and extravascular dose at t = 24
  d_conc <- data.frame(
    id = 1,
    time = c(
      0, 0.25, 0.5, 1, 2, 4, 8,
      12, 12.25, 12.5, 13, 14, 16, 20,
      24, 24.25, 24.5, 25, 26, 28, 32
    ),
    conc = rep(c(0, 80, 64, 41, 17, 3.4, 0.7), 3)
  )
  d_dose <- data.frame(
    id = 1,
    time = c(0, 12, 24),
    dose = c(100, 100, 100),
    route = c("intravascular", "intravascular", "extravascular"),
    duration = c(0, 1, 0)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "route", duration = "duration")
  # Dose-containing intervals use pknca_test_route_multi; dose-free partial
  # intervals governed by the prior dose at or before start use
  # pknca_test_route_partial
  ivl <- data.frame(
    start = c(0, 12, 24, 1, 13),
    end = c(12, 24, 36, 8, 20),
    pknca_test_route_multi = c(TRUE, TRUE, TRUE, FALSE, FALSE),
    pknca_test_route_partial = c(FALSE, FALSE, FALSE, TRUE, TRUE)
  )
  res <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl)))

  # Interval [0, 12] (IV bolus): uses aucivlast and reports c0/aucivlast
  r_bolus <- res[res$start == 0 & res$end == 12, ]
  expect_equal(
    sort(r_bolus$PPTESTCD),
    c("aucivlast", "auclast", "c0", "pknca_test_route_multi")
  )
  expect_equal(
    r_bolus$PPORRES[r_bolus$PPTESTCD == "pknca_test_route_multi"],
    r_bolus$PPORRES[r_bolus$PPTESTCD == "aucivlast"] * 2,
    tolerance = 1e-12
  )

  # Interval [12, 24] (IV infusion): uses auclast, no c0/aucivlast
  r_inf <- res[res$start == 12 & res$end == 24, ]
  expect_equal(
    sort(r_inf$PPTESTCD),
    c("auclast", "pknca_test_route_multi")
  )
  expect_equal(
    r_inf$PPORRES[r_inf$PPTESTCD == "pknca_test_route_multi"],
    r_inf$PPORRES[r_inf$PPTESTCD == "auclast"] * 2,
    tolerance = 1e-12
  )

  # Interval [24, 36] (extravascular): uses auclast, no c0/aucivlast
  r_ev <- res[res$start == 24 & res$end == 36, ]
  expect_equal(
    sort(r_ev$PPTESTCD),
    c("auclast", "pknca_test_route_multi")
  )
  expect_equal(
    r_ev$PPORRES[r_ev$PPTESTCD == "pknca_test_route_multi"],
    r_ev$PPORRES[r_ev$PPTESTCD == "auclast"] * 2,
    tolerance = 1e-12
  )

  # Partial interval [1, 8] (no dose inside; prior dose at t = 0 is IV bolus)
  r_part_bolus <- res[res$start == 1 & res$end == 8, ]
  expect_equal(
    sort(r_part_bolus$PPTESTCD),
    c("cmax", "pknca_test_route_partial")
  )
  expect_equal(
    r_part_bolus$PPORRES[r_part_bolus$PPTESTCD == "pknca_test_route_partial"],
    41 * 2,
    tolerance = 1e-12
  )

  # Partial interval [13, 20] (no dose inside; prior dose at t = 12 is infusion)
  r_part_inf <- res[res$start == 13 & res$end == 20, ]
  expect_equal(
    sort(r_part_inf$PPTESTCD),
    c("cmin", "pknca_test_route_partial")
  )
  expect_equal(
    r_part_inf$PPORRES[r_part_inf$PPTESTCD == "pknca_test_route_partial"],
    0.7 * 2,
    tolerance = 1e-12
  )
})

test_that("pk.nca() selects by_route$iv_continuous_infusion only when infusion lasts through last sample", {
  local_by_route_param(
    "pknca_test_cont_param",
    plain = "auclast",
    iv_bolus = "cmax",
    route = "iv_continuous_infusion",
    pretty_name = "Test continuous infusion",
    desc = "Test continuous infusion"
  )

  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 8, 24),
    conc = c(0, 2, 4, 6, 8, 10)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  ivl <- data.frame(start = 0, end = Inf, pknca_test_cont_param = TRUE)

  # Duration 24 sampled to 24: continuous infusion -> uses cmax
  o_dose_cont <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 24
  )
  res_cont <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose_cont, intervals = ivl)))
  expect_equal(
    sort(res_cont$PPTESTCD),
    c("cmax", "pknca_test_cont_param")
  )
  expect_equal(
    res_cont$PPORRES[res_cont$PPTESTCD == "pknca_test_cont_param"],
    20,
    tolerance = 1e-12
  )

  # Duration 1 sampled to 24: infusion -> uses default auclast
  o_dose_inf <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 1
  )
  res_inf <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose_inf, intervals = ivl)))
  expect_equal(
    sort(res_inf$PPTESTCD),
    c("auclast", "pknca_test_cont_param")
  )
  expect_equal(
    res_inf$PPORRES[res_inf$PPTESTCD == "pknca_test_cont_param"],
    res_inf$PPORRES[res_inf$PPTESTCD == "auclast"] * 2,
    tolerance = 1e-12
  )
})

test_that("pk.nca() emits no mixed-route warning when no by_route parameter is requested", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 10, 8, 4, 1))
  d_dose <- data.frame(
    id = 1,
    time = c(0, 2),
    dose = c(50, 50),
    route = c("intravascular", "extravascular")
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "route"),
    intervals = data.frame(start = c(0, 0), end = c(4, 8), auclast = TRUE)
  )
  expect_no_warning(
    pk.nca(o_data),
    class = "pknca_warning_multiple_dose_routes"
  )
})

test_that("interval_route_class() handles degenerate inputs, CDISC preference, and mixed-route ties", {
  # Degenerate inputs fall back to extravascular
  expect_equal(PKNCA:::interval_route_class(NULL, NULL), "extravascular")
  expect_equal(PKNCA:::interval_route_class(NA_character_, NA_real_), "extravascular")
  expect_equal(
    PKNCA:::interval_route_class(
      route = NA_character_, duration.dose = NA_real_,
      route.group = "intravascular", duration.dose.group = 0,
      time.dose.group = 10, start = 5, end = 8
    ),
    "extravascular"
  )
  # Dose strictly inside (start, end) governs when none is <= start
  expect_equal(
    PKNCA:::interval_route_class(
      route = NA_character_, duration.dose = NA_real_,
      route.group = "intravascular", duration.dose.group = 0,
      time.dose.group = 10, start = 5, end = 12
    ),
    "iv_bolus"
  )
  # Latest dose <= start takes precedence over a dose strictly inside (start, end);
  # with a second dose held in (0, 8), an IV bolus resolves to plain-basis iv_infusion
  expect_equal(
    PKNCA:::interval_route_class(
      route = "extravascular", duration.dose = 0, time.dose = 2,
      route.group = c("intravascular", "extravascular"),
      duration.dose.group = c(0, 0),
      time.dose.group = c(0, 2),
      start = 1, end = 8
    ),
    "iv_infusion"
  )
  # When the later dose is at or after end, [1, 8) holds only the prior bolus
  expect_equal(
    PKNCA:::interval_route_class(
      route = NA_character_, duration.dose = NA_real_,
      route.group = c("intravascular", "extravascular"),
      duration.dose.group = c(0, 0),
      time.dose.group = c(0, 12),
      start = 1, end = 8
    ),
    "iv_bolus"
  )
  # Continuous infusion when dose time + duration >= last_sample_time
  expect_equal(
    PKNCA:::interval_route_class(
      route = "intravascular", duration.dose = 24, time.dose = 0,
      start = 0, end = 24, last_sample_time = 24
    ),
    "iv_continuous_infusion"
  )
  # Group without dose times falls back to group route
  expect_equal(
    PKNCA:::interval_route_class(
      route = NA_character_, duration.dose = NA_real_,
      route.group = "intravascular", duration.dose.group = 0,
      time.dose.group = NULL, start = 0
    ),
    "iv_bolus"
  )
  # Tied governing doses with mixed routes warn via dose_route_for_intervals()
  # and resolve from iv_bolus to plain-basis iv_infusion (more than one dose)
  expect_warning(
    tied <- PKNCA:::interval_route_class(
      route = NA_character_, duration.dose = NA_real_,
      route.group = c("intravascular", "extravascular"),
      duration.dose.group = c(0, 0),
      time.dose.group = c(0, 0),
      start = 0, end = 8
    ),
    class = "pknca_warning_multiple_dose_routes"
  )
  expect_equal(tied, "iv_infusion")
})

test_that("c0_only_params() follows route-specific depends", {
  local_by_route_param(
    "pknca_test_c0_route",
    plain = "auclast",
    iv_bolus = "c0",
    unit_type = "conc",
    pretty_name = "Test c0 route",
    desc = "Test c0 route"
  )
  expect_equal(
    PKNCA:::c0_only_params(c("c0", "pknca_test_c0_route"), route = "iv_bolus"),
    c("c0", "pknca_test_c0_route")
  )
  expect_equal(
    PKNCA:::c0_only_params(c("auclast", "pknca_test_c0_route"), route = "iv_infusion"),
    character(0)
  )
})

test_that("pk.nca.interval() guards aucivpbext.* against imputed time 0", {
  dose_amt <- 100
  vol <- 10
  ke <- 0.2
  times <- c(0.25, 0.5, 1, 2, 4, 8, 12, 24)
  concs <- (dose_amt / vol) * exp(-ke * times)

  o_dose <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = dose_amt),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )

  # Default IV bolus table (start_predose_conc0) with no t = 0 sample:
  # aucivpbext.inf.obs is NA with the measured-t0 reason and emits no
  # pknca_warning_auc_before_first warning.
  o_conc_no_t0 <- PKNCAconc(
    data.frame(id = 1, time = times, conc = concs),
    conc ~ time | id
  )
  expect_no_warning(
    res_no_t0 <- as.data.frame(pk.nca(PKNCAdata(o_conc_no_t0, o_dose)))
  )
  row_no_t0 <- res_no_t0[res_no_t0$PPTESTCD == "aucivpbext.inf.obs", ]
  expect_equal(nrow(row_no_t0), 1L)
  expect_identical(row_no_t0$PPORRES, NA_real_)
  expect_identical(row_no_t0$exclude, auciv_pbext_no_t0_reason)
  expect_equal(
    res_no_t0$PPORRES[res_no_t0$PPTESTCD == "aucivinf.obs"],
    50,
    tolerance = 1e-12
  )

  # Measured t = 0 sample at C = 10 (= C0): aucinf.obs == aucivinf.obs == 50,
  # so aucivpbext.inf.obs is exactly 0.
  o_conc_t0_10 <- PKNCAconc(
    data.frame(id = 1, time = c(0, times), conc = c(10, concs)),
    conc ~ time | id
  )
  expect_no_warning(
    res_t0_10 <- as.data.frame(pk.nca(PKNCAdata(o_conc_t0_10, o_dose)))
  )
  row_t0_10 <- res_t0_10[res_t0_10$PPTESTCD == "aucivpbext.inf.obs", ]
  expect_equal(row_t0_10$PPORRES, 0, tolerance = 1e-12)
  expect_identical(row_t0_10$exclude, NA_character_)

  # Measured t = 0 sample at C = 0: linear [0, 0.25] gives
  # 0.5 * 0.25 * 10 * exp(-0.05) = 1.25 * exp(-0.05), plus [0.25, Inf) =
  # 50 * exp(-0.05), so aucinf.obs = 51.25 * exp(-0.05), aucivinf.obs = 50,
  # and aucivpbext.inf.obs = 100 * (1 - 1.025 * exp(-0.05)).
  expected_pbext_t0_0 <- 100 * (1 - 1.025 * exp(-0.05))
  o_conc_t0_0 <- PKNCAconc(
    data.frame(id = 1, time = c(0, times), conc = c(0, concs)),
    conc ~ time | id
  )
  expect_no_warning(
    res_t0_0 <- as.data.frame(pk.nca(PKNCAdata(o_conc_t0_0, o_dose)))
  )
  row_t0_0 <- res_t0_0[res_t0_0$PPTESTCD == "aucivpbext.inf.obs", ]
  expect_equal(row_t0_0$PPORRES, expected_pbext_t0_0, tolerance = 1e-12)
  expect_identical(row_t0_0$exclude, NA_character_)

  # Hand-written interval row with aucivpbext.inf.obs = TRUE and
  # impute = "start_conc0" on a no-t0 profile gives NA with the reason.
  ivl_hand <- data.frame(
    start = 0, end = Inf,
    aucivpbext.inf.obs = TRUE,
    impute = "start_conc0"
  )
  expect_no_warning(
    res_hand <- as.data.frame(pk.nca(
      PKNCAdata(o_conc_no_t0, o_dose, intervals = ivl_hand)
    ))
  )
  row_hand <- res_hand[res_hand$PPTESTCD == "aucivpbext.inf.obs", ]
  expect_identical(row_hand$PPORRES, NA_real_)
  expect_identical(row_hand$exclude, auciv_pbext_no_t0_reason)

  # A missing (NA) concentration at t = 0 is not a measured concentration
  # under default conc.na = "drop", even after start_predose_conc0 imputes 0.
  o_conc_t0_na <- PKNCAconc(
    data.frame(id = 1, time = c(0, times), conc = c(NA_real_, concs)),
    conc ~ time | id
  )
  expect_no_warning(
    res_t0_na <- as.data.frame(pk.nca(PKNCAdata(o_conc_t0_na, o_dose)))
  )
  row_t0_na <- res_t0_na[res_t0_na$PPTESTCD == "aucivpbext.inf.obs", ]
  expect_identical(row_t0_na$PPORRES, NA_real_)
  expect_identical(row_t0_na$exclude, auciv_pbext_no_t0_reason)

  # Non-zero interval start: aucivpbext.int.last (which does not expand c0)
  # is also guarded when start = 24 has no measured sample at t = 24.
  o_dose_24 <- PKNCAdose(
    data.frame(id = 1, time = c(0, 24), dose = c(dose_amt, dose_amt)),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )
  o_conc_24 <- PKNCAconc(
    data.frame(
      id = 1,
      time = c(0, 4, 24 + times),
      conc = c(10, 4.5, concs)
    ),
    conc ~ time | id
  )
  res_24 <- as.data.frame(pk.nca(PKNCAdata(
    o_conc_24, o_dose_24,
    intervals = data.frame(
      start = 24, end = 48,
      aucivpbext.int.last = TRUE,
      impute = "start_cmin"
    )
  )))
  row_24 <- res_24[res_24$PPTESTCD == "aucivpbext.int.last", ]
  expect_identical(row_24$PPORRES, NA_real_)
  expect_identical(row_24$exclude, auciv_pbext_no_t0_reason)

  # Degenerate: single post-dose point with start_conc0 gives NA with the
  # measured-t0 reason (no pknca_warning_auc_before_first).
  o_conc_single <- PKNCAconc(
    data.frame(id = 1, time = 1, conc = 10),
    conc ~ time | id
  )
  expect_no_warning(
    res_single <- as.data.frame(pk.nca(PKNCAdata(
      o_conc_single, o_dose,
      intervals = data.frame(
        start = 0, end = Inf,
        aucivpbext.last = TRUE,
        impute = "start_conc0"
      )
    )))
  )
  row_single <- res_single[res_single$PPTESTCD == "aucivpbext.last", ]
  expect_identical(row_single$PPORRES, NA_real_)
  expect_identical(row_single$exclude, auciv_pbext_no_t0_reason)

  # Custom parameter registered with FUN = "pk.calc.auciv_pbext" is guarded
  # automatically through params_by_fun().
  local_interval_cols()
  add.interval.col(
    "pknca_test_custom_pbext",
    FUN = "pk.calc.auciv_pbext",
    values = c(FALSE, TRUE),
    unit_type = "%",
    pretty_name = "Custom AUCbext",
    desc = "Custom back-extrap %",
    depends = c("auclast", "aucivlast"),
    formalsmap = list(auc = "auclast", auciv = "aucivlast")
  )
  expect_no_warning(
    res_custom_pbext <- as.data.frame(pk.nca(PKNCAdata(
      o_conc_no_t0, o_dose,
      intervals = data.frame(
        start = 0, end = Inf,
        pknca_test_custom_pbext = TRUE,
        impute = "start_conc0"
      )
    )))
  )
  row_custom <-
    res_custom_pbext[res_custom_pbext$PPTESTCD == "pknca_test_custom_pbext", ]
  expect_identical(row_custom$PPORRES, NA_real_)
  expect_identical(row_custom$exclude, auciv_pbext_no_t0_reason)
})

test_that("pk.nca() surfaces diagnosed pknca_error_* directly without purrr_error_indexed", {
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 6, 3, 1)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  # ratio.* without reference interval
  o_ratio <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 8, ratio.cmax = TRUE),
    options = list(progress = FALSE)
  )
  err_ratio <- expect_error(
    pk.nca(o_ratio),
    regexp = "subject=1: Error with interval start=0, end=8",
    fixed = TRUE,
    class = "pknca_error_secondary_needs_ref"
  )
  expect_false(inherits(err_ratio, "purrr_error_indexed"))
  expect_true(inherits(err_ratio, "pknca_error_secondary_needs_ref"))
  expect_true(inherits(err_ratio, "pknca_error_interval_calculation"))
  expect_s3_class(err_ratio$parent, "purrr_error_indexed")
  expect_s3_class(err_ratio$parent$parent, "pknca_error_interval_calculation")
  expect_s3_class(
    err_ratio$parent$parent$parent,
    "pknca_error_secondary_needs_ref"
  )

  # f.* without reference interval
  o_f <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 8, f.inf.obs = TRUE),
    options = list(progress = FALSE)
  )
  err_f <- expect_error(
    pk.nca(o_f),
    regexp = "subject=1: Error with interval start=0, end=8",
    fixed = TRUE,
    class = "pknca_error_secondary_needs_ref"
  )
  expect_false(inherits(err_f, "purrr_error_indexed"))
  expect_true(inherits(err_f, "pknca_error_secondary_needs_ref"))
  expect_true(inherits(err_f, "pknca_error_interval_calculation"))
  expect_s3_class(err_f$parent, "purrr_error_indexed")
  expect_s3_class(err_f$parent$parent, "pknca_error_interval_calculation")
  expect_s3_class(
    err_f$parent$parent$parent,
    "pknca_error_secondary_needs_ref"
  )

  # time.above without required conc_above column
  o_ta <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 8, time.above = TRUE),
    options = list(progress = FALSE)
  )
  err_ta <- expect_error(
    pk.nca(o_ta),
    regexp = "subject=1: Error with interval start=0, end=8",
    fixed = TRUE,
    class = "pknca_error_missing_nca_argument"
  )
  expect_false(inherits(err_ta, "purrr_error_indexed"))
  expect_true(inherits(err_ta, "pknca_error_missing_nca_argument"))
  expect_true(inherits(err_ta, "pknca_error_interval_calculation"))
  expect_s3_class(err_ta$parent, "purrr_error_indexed")
  expect_s3_class(err_ta$parent$parent, "pknca_error_interval_calculation")
  expect_s3_class(
    err_ta$parent$parent$parent,
    "pknca_error_missing_nca_argument"
  )

  # mr.* without parent still raises pknca_error_mr_needs_parent directly
  o_mr <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = 8, mr.cmax = TRUE),
    options = list(progress = FALSE)
  )
  err_mr <- expect_error(
    pk.nca(o_mr),
    class = "pknca_error_mr_needs_parent"
  )
  expect_false(inherits(err_mr, "purrr_error_indexed"))
  expect_true(inherits(err_mr, "pknca_error_mr_needs_parent"))

  # pk_nca_unwrap_pmap_error() unwraps diagnosed non-interval pknca_error_*
  # parents with their group prefix and preserves multi-class hierarchies, while
  # leaving internal, non-PKNCA, bare, and bug-wrapped errors as
  # purrr_error_indexed
  cnd_bug <- rlang::error_cnd(
    class = "pknca_error_interval_calculation",
    message = "Please report a bug.\nError with interval start=0, end=8: boom",
    parent = simpleError("boom")
  )
  cnd_pmap_bug <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    location = 1L,
    parent = cnd_bug
  )
  err_bug <- expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(cnd_pmap_bug),
    class = "purrr_error_indexed"
  )
  expect_identical(err_bug$parent, cnd_bug)

  cnd_bug_internal <- rlang::error_cnd(
    class = "pknca_error_interval_calculation",
    message = "Please report a bug.\nError with interval start=0, end=8: bad state",
    parent = rlang::error_cnd(
      class = "pknca_error_internal_tlast",
      message = "bad state"
    )
  )
  cnd_pmap_bug_internal <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    location = 1L,
    parent = cnd_bug_internal
  )
  err_bug_internal <- expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(
      cnd_pmap_bug_internal,
      group_prefixes = "subject=1: "
    ),
    class = "purrr_error_indexed"
  )
  expect_identical(err_bug_internal$parent, cnd_bug_internal)

  cnd_internal <- rlang::error_cnd(
    class = "pknca_error_internal_tlast",
    message = "internal state"
  )
  cnd_pmap_internal <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    location = 1L,
    parent = cnd_internal
  )
  err_internal <- expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(
      cnd_pmap_internal,
      group_prefixes = "subject=1: "
    ),
    class = "purrr_error_indexed"
  )
  expect_identical(err_internal$parent, cnd_internal)

  cnd_simple <- simpleError("plain failure")
  cnd_pmap_simple <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    location = 1L,
    parent = cnd_simple
  )
  err_simple <- expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(
      cnd_pmap_simple,
      group_prefixes = "subject=1: "
    ),
    class = "purrr_error_indexed"
  )
  expect_identical(err_simple$parent, cnd_simple)

  cnd_non_ivl <- rlang::error_cnd(
    class = c("pknca_error_invalid_option_debug", "pknca_error_invalid_option"),
    message = "outside interval tryCatch"
  )
  cnd_pmap_non_ivl <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    location = 1L,
    parent = cnd_non_ivl
  )
  err_non_ivl <- expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(
      cnd_pmap_non_ivl,
      group_prefixes = "subject=1: "
    ),
    class = "pknca_error_invalid_option_debug"
  )
  expect_s3_class(err_non_ivl, "pknca_error_invalid_option")
  expect_false(inherits(err_non_ivl, "purrr_error_indexed"))
  expect_false(inherits(err_non_ivl, "pknca_error_interval_calculation"))
  expect_identical(err_non_ivl$message, "subject=1: outside interval tryCatch")
  expect_identical(err_non_ivl$parent, cnd_pmap_non_ivl)

  # Degenerate location / empty group_prefixes fall back to an empty prefix
  cnd_pmap_na_loc <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: NA.",
    location = NA_integer_,
    parent = cnd_non_ivl
  )
  err_na_loc <- expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(
      cnd_pmap_na_loc,
      group_prefixes = "subject=1: "
    ),
    class = "pknca_error_invalid_option_debug"
  )
  expect_identical(err_na_loc$message, "outside interval tryCatch")

  err_empty_pref <- expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(
      cnd_pmap_non_ivl,
      group_prefixes = character(0)
    ),
    class = "pknca_error_invalid_option_debug"
  )
  expect_identical(err_empty_pref$message, "outside interval tryCatch")

  cnd_pmap_bare <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1."
  )
  expect_error(
    PKNCA:::pk_nca_unwrap_pmap_error(cnd_pmap_bare),
    class = "purrr_error_indexed"
  )
})

pknca_test_cmax_boom <- function(conc, check = TRUE) {
  stop("boom")
}

pknca_test_cmax_internal_boom <- function(conc, check = TRUE) {
  rlang::abort("internal boom", class = "pknca_error_internal_test_boom")
}

pknca_test_impute_error_on_end8 <- function(intervals, impute) {
  if (identical(intervals$end, 8)) {
    rlang::abort(
      "The imputation column 'impute' in the intervals data.frame must be a character column",
      class = "pknca_error_interval_impute_not_character"
    )
  }
  NA_character_
}

test_that("pk.nca() names the failing group in unwrapped interval errors and keeps purrr parent", {
  d_conc <- data.frame(
    subject = c(rep(1L, 4L), rep(2L, 4L)),
    time = rep(c(0, 1, 2, 4), 2L),
    conc = c(0, 10, 6, 2, 0, 12, 8, 3)
  )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)

  # Subject 1 succeeds, subject 2 fails on a diagnosed interval error
  o_fail_subj2 <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(
      subject = 1:2,
      start = 0,
      end = 4,
      cmax = c(TRUE, FALSE),
      ratio.cmax = c(FALSE, TRUE)
    ),
    options = list(progress = FALSE)
  )
  err_subj2 <- expect_error(
    pk.nca(o_fail_subj2),
    class = "pknca_error_secondary_needs_ref"
  )
  expect_false(inherits(err_subj2, "purrr_error_indexed"))
  expect_true(inherits(err_subj2, "pknca_error_interval_calculation"))
  expect_s3_class(err_subj2$parent, "purrr_error_indexed")
  expect_identical(err_subj2$parent$location, 2L)
  expect_true(
    startsWith(
      err_subj2$message,
      "subject=2: Error with interval start=0, end=4: "
    )
  )
  expect_false(grepl("subject=1", err_subj2$message, fixed = TRUE))

  # Multi-column group names all group columns in order
  d_conc_multi <- data.frame(
    treatment = c(rep("A", 4L), rep("B", 4L)),
    subject = c(rep(1L, 4L), rep(2L, 4L)),
    time = rep(c(0, 1, 2, 4), 2L),
    conc = c(0, 10, 6, 2, 0, 12, 8, 3)
  )
  d_dose_multi <- data.frame(
    treatment = c("A", "B"),
    subject = 1:2,
    time = 0,
    dose = 100
  )
  o_fail_multi <- PKNCAdata(
    PKNCAconc(d_conc_multi, conc ~ time | treatment + subject),
    PKNCAdose(d_dose_multi, dose ~ time | treatment + subject),
    intervals = data.frame(
      treatment = c("A", "B"),
      subject = 1:2,
      start = 0,
      end = 4,
      cmax = c(TRUE, FALSE),
      ratio.cmax = c(FALSE, TRUE)
    ),
    options = list(progress = FALSE)
  )
  err_multi <- expect_error(
    pk.nca(o_fail_multi),
    class = "pknca_error_secondary_needs_ref"
  )
  expect_true(
    startsWith(
      err_multi$message,
      "treatment=B; subject=2: Error with interval start=0, end=4: "
    )
  )
  expect_s3_class(err_multi$parent, "purrr_error_indexed")
  expect_identical(err_multi$parent$location, 2L)

  # include_half.life + exclude_half.life on subject 2 gets the same group and
  # interval context and keeps purrr_error_indexed as parent
  d_conc_hl <- d_conc
  d_conc_hl$inc <- c(rep(NA, 4L), c(FALSE, FALSE, TRUE, TRUE))
  d_conc_hl$exc <- c(rep(NA, 4L), c(TRUE, FALSE, FALSE, FALSE))
  o_fail_hl <- PKNCAdata(
    PKNCAconc(
      d_conc_hl,
      conc ~ time | subject,
      include_half.life = "inc",
      exclude_half.life = "exc"
    ),
    o_dose,
    intervals = data.frame(start = 0, end = 4, half.life = TRUE),
    options = list(progress = FALSE)
  )
  err_hl <- expect_error(
    suppressWarnings(pk.nca(o_fail_hl)),
    class = "pknca_error_include_exclude_halflife"
  )
  expect_false(inherits(err_hl, "purrr_error_indexed"))
  expect_true(inherits(err_hl, "pknca_error_interval_calculation"))
  expect_s3_class(err_hl$parent, "purrr_error_indexed")
  expect_identical(err_hl$parent$location, 2L)
  expect_identical(
    err_hl$message,
    paste0(
      "subject=2: Error with interval start=0, end=4: ",
      "Cannot both include and exclude half-life points for the same interval"
    )
  )

  # Ungrouped data has no empty group prefix
  o_ungrp <- PKNCAdata(
    PKNCAconc(d_conc[d_conc$subject == 1L, c("conc", "time")], conc ~ time),
    intervals = data.frame(start = 0, end = 4, ratio.cmax = TRUE),
    options = list(progress = FALSE)
  )
  err_ungrp <- expect_error(
    suppressMessages(pk.nca(o_ungrp)),
    class = "pknca_error_secondary_needs_ref"
  )
  expect_true(
    startsWith(err_ungrp$message, "Error with interval start=0, end=4: ")
  )
  expect_s3_class(err_ungrp$parent, "purrr_error_indexed")

  # debug = TRUE skips the interval tryCatch, and diagnosed pknca_error_*
  # conditions are still unwrapped with the group prefix and purrr parent
  o_fail_dbg <- o_fail_subj2
  o_fail_dbg$options <- list(progress = FALSE, debug = TRUE)
  err_dbg <- expect_error(
    pk.nca(o_fail_dbg),
    class = "pknca_error_secondary_needs_ref"
  )
  expect_false(inherits(err_dbg, "purrr_error_indexed"))
  expect_false(inherits(err_dbg, "pknca_error_interval_calculation"))
  expect_true(startsWith(err_dbg$message, "subject=2: "))
  expect_s3_class(err_dbg$parent, "purrr_error_indexed")
  expect_identical(err_dbg$parent$location, 2L)
  expect_s3_class(err_dbg$parent$parent, "pknca_error_secondary_needs_ref")
  expect_false(
    inherits(err_dbg$parent$parent, "pknca_error_interval_calculation")
  )

  # include_half.life + exclude_half.life with debug = TRUE is unwrapped with
  # its class, group prefix, and purrr parent
  o_fail_hl_dbg <- o_fail_hl
  o_fail_hl_dbg$options <- list(progress = FALSE, debug = TRUE)
  err_hl_dbg <- expect_error(
    suppressWarnings(pk.nca(o_fail_hl_dbg)),
    class = "pknca_error_include_exclude_halflife"
  )
  expect_false(inherits(err_hl_dbg, "purrr_error_indexed"))
  expect_false(inherits(err_hl_dbg, "pknca_error_interval_calculation"))
  expect_s3_class(err_hl_dbg$parent, "purrr_error_indexed")
  expect_identical(err_hl_dbg$parent$location, 2L)
  expect_s3_class(
    err_hl_dbg$parent$parent,
    "pknca_error_include_exclude_halflife"
  )
  expect_identical(
    err_hl_dbg$message,
    paste0(
      "subject=2: ",
      "Cannot both include and exclude half-life points for the same interval"
    )
  )

  # A diagnosed pknca_error_* raised before the interval tryCatch (for example
  # in get_impute_method()) is unwrapped with its class, group prefix, and purrr
  # parent
  o_pre_trycatch <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(
      subject = 1:2,
      start = 0,
      end = c(4, 8),
      cmax = TRUE
    ),
    options = list(progress = FALSE)
  )
  testthat::local_mocked_bindings(
    get_impute_method = pknca_test_impute_error_on_end8
  )
  err_pre <- expect_error(
    pk.nca(o_pre_trycatch),
    class = "pknca_error_interval_impute_not_character"
  )
  expect_false(inherits(err_pre, "purrr_error_indexed"))
  expect_false(inherits(err_pre, "pknca_error_interval_calculation"))
  expect_s3_class(err_pre$parent, "purrr_error_indexed")
  expect_identical(err_pre$parent$location, 2L)
  expect_s3_class(
    err_pre$parent$parent,
    "pknca_error_interval_impute_not_character"
  )
  expect_identical(
    err_pre$message,
    paste0(
      "subject=2: ",
      "The imputation column 'impute' in the intervals data.frame ",
      "must be a character column"
    )
  )
})

test_that("pk.nca() keeps undiagnosed interval calculation errors as purrr_error_indexed with bug text", {
  d_conc <- data.frame(
    subject = c(rep(1L, 3L), rep(2L, 3L)),
    time = rep(0:2, 2L),
    conc = c(0, 10, 5, 0, 12, 6)
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE),
    options = list(progress = FALSE)
  )
  testthat::local_mocked_bindings(pk.calc.cmax = pknca_test_cmax_boom)
  err_boom <- expect_error(
    suppressMessages(pk.nca(o_data)),
    regexp = "Please report a bug",
    fixed = TRUE,
    class = "purrr_error_indexed"
  )
  expect_s3_class(err_boom, "purrr_error_indexed")
  expect_s3_class(err_boom$parent, "pknca_error_interval_calculation")
  expect_match(conditionMessage(err_boom), "Please report a bug", fixed = TRUE)
  expect_match(conditionMessage(err_boom), "boom", fixed = TRUE)

  # Internal pknca_error_internal_* errors stay purrr_error_indexed even with
  # debug = TRUE
  o_data_dbg <- o_data
  o_data_dbg$options <- list(progress = FALSE, debug = TRUE)
  testthat::local_mocked_bindings(pk.calc.cmax = pknca_test_cmax_internal_boom)
  err_internal_dbg <- expect_error(
    suppressMessages(pk.nca(o_data_dbg)),
    class = "purrr_error_indexed"
  )
  expect_s3_class(err_internal_dbg, "purrr_error_indexed")
  expect_s3_class(err_internal_dbg$parent, "pknca_error_internal_test_boom")
})

test_that("secondary parameters accept reference values supplied as kept interval columns", {
  d_conc <- data.frame(
    id = 1,
    time = c(0, 4, 8),
    conc = c(10, 20, 30),
    volume = c(1, 2, 1)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  ivl <- data.frame(start = 0, end = 8, clr.last = TRUE, auc = 10)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id, volume = "volume"),
    PKNCAdose(d_dose, dose ~ time | id),
    intervals = ivl,
    options = list(keep_interval_cols = "auc")
  )
  res <- as.data.frame(pk.nca(o_data))
  # ae = 10 * 1 + 20 * 2 + 30 * 1 = 80; clr.last = ae / auc = 80 / 10 = 8
  expect_equal(res$PPTESTCD, c("ae", "clr.last"))
  expect_equal(res$PPORRES, c(80, 8))
  expect_equal(res$auc, c(10, 10))
})

test_that("pk.nca.interval returns a zero-row data frame when no parameters are requested", {
  expect_warning(
    ivl_none <- check.interval.specification(
      data.frame(start = 0, end = 4, cmax = FALSE)
    ),
    class = "pknca_warning_interval_nothing_calculated"
  )
  res_none <- pk.nca.interval(
    conc = c(0, 5, 4),
    time = c(0, 1, 2),
    volume = NA,
    duration.conc = NA,
    dose = 100,
    time.dose = 0,
    duration.dose = NA,
    route = "extravascular",
    interval = ivl_none
  )
  expect_equal(nrow(res_none), 0L)
  expect_equal(names(res_none), c("PPTESTCD", "PPORRES"))
  expect_identical(attr(res_none, "sparse", exact = TRUE), logical(0))

  # In pk.nca(), an interval with no parameters requested produces no rows
  # while sibling intervals still calculate normally.
  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 4, 6, 8),
    conc = c(0, 5, 4, 2, 1, 0.5)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  expect_warning(
    o_data <- PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(d_dose, dose ~ time | id),
      intervals = data.frame(start = c(0, 4), end = c(4, 8), cmax = c(TRUE, FALSE))
    ),
    class = "pknca_warning_interval_nothing_calculated"
  )
  res <- as.data.frame(pk.nca(o_data))
  expect_equal(res$start, 0)
  expect_equal(res$end, 4)
  expect_equal(res$PPTESTCD, "cmax")
  expect_equal(res$PPORRES, 5)
})

record_warning_cnd <- function(w, acc) {
  acc$warnings[[length(acc$warnings) + 1L]] <- w
  rlang::cnd_muffle(w)
}

capture_warning_cnds <- function(expr) {
  acc <- new.env(parent = emptyenv())
  acc$warnings <- list()
  handler <- purrr::partial(record_warning_cnd, acc = acc)
  value <- withCallingHandlers(expr, warning = handler)
  list(value = value, warnings = acc$warnings)
}

capture_warning_cnds_and_error <- function(expr) {
  acc <- new.env(parent = emptyenv())
  acc$warnings <- list()
  handler <- purrr::partial(record_warning_cnd, acc = acc)
  err <- tryCatch(
    withCallingHandlers(expr, warning = handler),
    error = identity
  )
  list(error = err, warnings = acc$warnings)
}

is_cav_inf_warning <- function(w) {
  inherits(w, "pknca_warning_cav_infinite_interval")
}

cav_inf_run_msg <- paste(
  "Average concentration is 0 for intervals without a finite end",
  "(see the `exclude` column of the results)"
)

test_that("pk.nca emits pknca_warning_cav_infinite_interval once per run", {
  # Three subjects and two Cav parameters over (0, Inf): exactly one warning
  # and the exclude reason on every Cav row.
  times <- c(0, 1, 2, 4, 8)
  d_conc <- data.frame(
    subject = rep(1:3, each = length(times)),
    time = rep(times, 3L),
    conc = rep(c(10, 8, 5, 2, 1), 3L)
  )
  d_dose <- data.frame(subject = 1:3, time = 0, dose = 100)
  iv_inf <- data.frame(
    start = 0,
    end = Inf,
    cav.last = TRUE,
    cav.all = TRUE
  )
  o_data <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = iv_inf,
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )

  run1 <- capture_warning_cnds(pk.nca(o_data))
  cav_warns1 <- Filter(is_cav_inf_warning, run1$warnings)
  expect_length(cav_warns1, 1L)
  expect_s3_class(cav_warns1[[1L]], "pknca_warning_cav_infinite_interval")
  expect_equal(conditionMessage(cav_warns1[[1L]]), cav_inf_run_msg)
  df1 <- as.data.frame(run1$value)
  cav_rows <- df1[df1$PPTESTCD %in% c("cav.last", "cav.all"), , drop = FALSE]
  expect_equal(nrow(cav_rows), 6L)
  expect_equal(cav_rows$PPORRES, rep(0, 6L))
  expect_equal(cav_rows$exclude, rep("The interval has no finite end", 6L))

  # Reversing group order gives the exact same warning message.
  d_conc_rev <- d_conc[order(-d_conc$subject, d_conc$time), , drop = FALSE]
  d_dose_rev <- d_dose[order(-d_dose$subject), , drop = FALSE]
  o_data_rev <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc_rev, conc ~ time | subject),
      PKNCAdose(d_dose_rev, dose ~ time | subject),
      intervals = iv_inf,
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_rev <- capture_warning_cnds(pk.nca(o_data_rev))
  cav_warns_rev <- Filter(is_cav_inf_warning, run_rev$warnings)
  expect_length(cav_warns_rev, 1L)
  expect_equal(
    conditionMessage(cav_warns_rev[[1L]]),
    conditionMessage(cav_warns1[[1L]])
  )

  # A second pk.nca() call warns once again.
  run2 <- capture_warning_cnds(pk.nca(o_data))
  cav_warns2 <- Filter(is_cav_inf_warning, run2$warnings)
  expect_length(cav_warns2, 1L)
  expect_equal(conditionMessage(cav_warns2[[1L]]), cav_inf_run_msg)

  # Finite intervals give no cav infinite-interval warning.
  o_data_fin <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(
      start = c(0, 0),
      end = c(4, 8),
      cav.last = c(TRUE, FALSE),
      cav.all = c(FALSE, TRUE)
    ),
    options = list(progress = FALSE)
  )
  expect_no_warning(res_fin <- pk.nca(o_data_fin))
  df_fin <- as.data.frame(res_fin)
  cav_fin <- df_fin[df_fin$PPTESTCD %in% c("cav.last", "cav.all"), , drop = FALSE]
  expect_equal(nrow(cav_fin), 6L)
  expect_true(all(is.na(cav_fin$exclude)))
})

test_that("pk.nca cav warning is once for frac_unbound and preserves other warnings", {
  # frac_unbound runs total and unbound passes: still one warning per run.
  times <- c(0, 1, 2, 4, 8)
  d_fu <- data.frame(
    subject = rep(1:3, each = length(times)),
    time = rep(times, 3L),
    conc = rep(c(10, 8, 5, 2, 1), 3L),
    fu = 0.5
  )
  d_dose <- data.frame(subject = 1:3, time = 0, dose = 100)
  o_data_fu <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_fu, conc ~ time | subject, frac_unbound = "fu"),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(
        start = 0,
        end = Inf,
        cav.last = TRUE,
        cav.all = TRUE
      ),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_fu <- capture_warning_cnds(pk.nca(o_data_fu))
  cav_warns_fu <- Filter(is_cav_inf_warning, run_fu$warnings)
  expect_length(cav_warns_fu, 1L)
  expect_equal(conditionMessage(cav_warns_fu[[1L]]), cav_inf_run_msg)
  df_fu <- as.data.frame(run_fu$value)
  cav_fu <- df_fu[df_fu$PPTESTCD %in% c("cav.last", "cav.all"), , drop = FALSE]
  expect_equal(nrow(cav_fu), 12L)
  expect_equal(cav_fu$PPORRES, rep(0, 12L))
  expect_equal(cav_fu$exclude, rep("The interval has no finite end", 12L))

  # Other warnings raised in the same run (group-prefixed dose-regimen warnings
  # and calculation warnings on cav's dependency) still appear unchanged.
  doses <- 0:5
  conc_times <- c(0, 1, 2, 3, 4, 5, 5.5, 6, 7)
  conc_vals <- c(-0.1, exp(-0.3 * conc_times[-1L]) + 1)
  d_conc_other <- data.frame(
    subject = rep(1:2, each = length(conc_times)),
    time = rep(conc_times, 2L),
    conc = rep(conc_vals, 2L)
  )
  d_dose_other <- data.frame(
    subject = rep(1:2, each = length(doses)),
    time = rep(doses, 2L),
    dose = 1
  )
  iv_other <- data.frame(
    start = c(4, 0),
    end = c(5, Inf),
    mrt.md.inf.obs = c(TRUE, FALSE),
    cav.last = c(FALSE, TRUE)
  )
  o_conc_other <- suppressWarnings(
    PKNCAconc(d_conc_other, conc ~ time | subject, concu = "ng/mL", timeu = "hr"),
    classes = "pknca_warning_negative_concentration"
  )
  o_data_other <- suppressWarnings(
    PKNCAdata(
      o_conc_other,
      PKNCAdose(d_dose_other, dose ~ time | subject),
      intervals = iv_other,
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_other <- capture_warning_cnds(pk.nca(o_data_other))
  cav_warns_other <- Filter(is_cav_inf_warning, run_other$warnings)
  expect_length(cav_warns_other, 1L)
  expect_equal(conditionMessage(cav_warns_other[[1L]]), cav_inf_run_msg)
  all_msgs <- vapply(run_other$warnings, conditionMessage, "")
  regimen_msgs <- grep("not one of the nominal intervals", all_msgs, value = TRUE)
  expect_length(regimen_msgs, 2L)
  expect_equal(substr(regimen_msgs, 1L, 11L), paste0("subject=", 1:2, ": "))
  neg_warns <- Filter(
    purrr::partial(inherits, what = "pknca_warning_negative_concentration"),
    run_other$warnings
  )
  expect_gt(length(neg_warns), 0L)
})

test_that("pk.nca cav warning resets after a failed run", {
  times <- c(0, 1, 2, 4, 8)
  # Subject 1 succeeds on (0, Inf) with cav.last; subject 2 fails with both
  # include_half.life and exclude_half.life set.
  d_fail <- data.frame(
    subject = rep(1:2, each = length(times)),
    time = rep(times, 2L),
    conc = rep(c(10, 8, 5, 2, 1), 2L),
    inc_hl = c(rep(NA, length(times)), c(FALSE, FALSE, TRUE, TRUE, TRUE)),
    exc_hl = c(rep(NA, length(times)), c(TRUE, FALSE, FALSE, FALSE, FALSE))
  )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 100)
  o_data_fail <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(
        d_fail,
        conc ~ time | subject,
        include_half.life = "inc_hl",
        exclude_half.life = "exc_hl"
      ),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(
        start = 0,
        end = Inf,
        cav.last = TRUE,
        half.life = TRUE
      ),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )

  failed_run <- capture_warning_cnds_and_error(pk.nca(o_data_fail))
  expect_s3_class(failed_run$error, "pknca_error_include_exclude_halflife")
  cav_warns_fail <- Filter(is_cav_inf_warning, failed_run$warnings)
  expect_length(cav_warns_fail, 0L)

  # Under options(warn = 2), the muffled cav warning does not mask the real
  # error.
  withr::with_options(
    list(warn = 2L),
    expect_error(
      suppressWarnings(
        pk.nca(o_data_fail),
        classes = "pknca_warning_interval_inconsistent_parameters"
      ),
      class = "pknca_error_include_exclude_halflife"
    )
  )

  # A subsequent pk.nca() call still emits its own warning once.
  o_data_ok <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_fail[, c("subject", "time", "conc")], conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(start = 0, end = Inf, cav.last = TRUE),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  ok_run <- capture_warning_cnds(pk.nca(o_data_ok))
  cav_warns_ok <- Filter(is_cav_inf_warning, ok_run$warnings)
  expect_length(cav_warns_ok, 1L)
  expect_equal(conditionMessage(cav_warns_ok[[1L]]), cav_inf_run_msg)
})

test_that("pk.nca cav warning ignores ctrough on infinite intervals and handles edge cases", {
  times <- c(0, 1, 2, 4, 8)
  d_conc <- data.frame(
    subject = rep(1:2, each = length(times)),
    time = rep(times, 2L),
    conc = rep(c(10, 8, 5, 2, 1), 2L)
  )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 100)

  # ctrough shares "The interval has no finite end" as an exclude reason, but
  # must not trigger the Cav infinite-interval warning.
  o_data_ctrough <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(start = 0, end = Inf, ctrough = TRUE),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_ctrough <- capture_warning_cnds(pk.nca(o_data_ctrough))
  expect_length(Filter(is_cav_inf_warning, run_ctrough$warnings), 0L)
  df_ctrough <- as.data.frame(run_ctrough$value)
  expect_equal(df_ctrough$PPORRES, c(NA_real_, NA_real_))
  expect_equal(df_ctrough$exclude, rep("The interval has no finite end", 2L))

  # Subject 1 requests ctrough only, subject 2 requests cav.last: one warning.
  iv_mixed <- data.frame(
    subject = 1:2,
    start = 0,
    end = Inf,
    ctrough = c(TRUE, FALSE),
    cav.last = c(FALSE, TRUE)
  )
  o_data_mixed <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = iv_mixed,
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_mixed <- capture_warning_cnds(pk.nca(o_data_mixed))
  cav_warns_mixed <- Filter(is_cav_inf_warning, run_mixed$warnings)
  expect_length(cav_warns_mixed, 1L)
  expect_equal(conditionMessage(cav_warns_mixed[[1L]]), cav_inf_run_msg)

  # Single ungrouped subject emits one warning and keeps 0 and the exclude reason.
  d_one <- d_conc[d_conc$subject == 1L, c("time", "conc"), drop = FALSE]
  o_data_one <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_one, conc ~ time),
      intervals = data.frame(start = 0, end = Inf, cav.last = TRUE),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_one <- capture_warning_cnds(pk.nca(o_data_one))
  cav_warns_one <- Filter(is_cav_inf_warning, run_one$warnings)
  expect_length(cav_warns_one, 1L)
  expect_equal(conditionMessage(cav_warns_one[[1L]]), cav_inf_run_msg)
  df_one <- as.data.frame(run_one$value)
  row_one <- df_one[df_one$PPTESTCD == "cav.last", , drop = FALSE]
  expect_equal(row_one$PPORRES, 0)
  expect_equal(row_one$exclude, "The interval has no finite end")

  # Degenerate single concentration point: auclast is NA, so cav.last stays NA
  # without triggering the infinite-interval warning.
  d_single_pt <- data.frame(subject = 1L, time = 0, conc = 10)
  o_data_single_pt <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_single_pt, conc ~ time | subject),
      intervals = data.frame(start = 0, end = Inf, cav.last = TRUE),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_single_pt <- capture_warning_cnds(pk.nca(o_data_single_pt))
  expect_length(Filter(is_cav_inf_warning, run_single_pt$warnings), 0L)
  df_single_pt <- as.data.frame(run_single_pt$value)
  row_single_pt <- df_single_pt[df_single_pt$PPTESTCD == "cav.last", , drop = FALSE]
  expect_equal(row_single_pt$PPORRES, NA_real_)
  expect_equal(
    row_single_pt$exclude,
    "AUC cannot be calculated with only one measured concentration"
  )
})

test_that("pk.nca excludes a post-bolus sample from an interval ending at that bolus for all parameters", {
  t_obs <- c(0, 2, 4, 8, 12, 20, 24, 26, 30, 36)
  c_obs <- c(100, 80, 64, 41, 26, 11, 95, 76, 49, 25)
  d_conc <- data.frame(id = 1, time = t_obs, conc = c_obs)
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  ivl_0_24 <- data.frame(
    start = 0, end = 24,
    half.life = TRUE, aucinf.obs = TRUE, auclast = TRUE,
    clast.obs = TRUE, ctrough = TRUE
  )
  params <- c("half.life", "aucinf.obs", "auclast", "clast.obs", "ctrough")

  # Bolus: [0, 24] excludes post-bolus (24, 95), matching data without t = 24
  res_bolus <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl_0_24
  )))
  val_bolus <- stats::setNames(res_bolus$PPORRES, res_bolus$PPTESTCD)
  res_no24 <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc[d_conc$time != 24, ], conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl_0_24
  )))
  val_no24 <- stats::setNames(res_no24$PPORRES, res_no24$PPTESTCD)
  expect_equal(val_bolus[params], val_no24[params], tolerance = 1e-12)
  expect_equal(val_bolus[["half.life"]], 6.277615531759, tolerance = 1e-8)
  expect_equal(val_bolus[["aucinf.obs"]], 900.115654746119, tolerance = 1e-8)
  expect_equal(val_bolus[["auclast"]], 800.492121987078, tolerance = 1e-8)
  expect_equal(val_bolus[["clast.obs"]], 11)
  expect_true(is.na(val_bolus[["ctrough"]]))

  # Interval starting at 24 or containing 24 keeps the post-bolus sample
  res_span <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(
      start = c(24, 0), end = c(36, 36),
      cstart = TRUE, cmax = TRUE, clast.obs = TRUE
    )
  )))
  expect_equal(
    res_span$PPORRES[res_span$start == 24 & res_span$PPTESTCD == "cstart"],
    95
  )
  expect_equal(
    res_span$PPORRES[res_span$start == 24 & res_span$PPTESTCD == "cmax"],
    95
  )
  expect_equal(
    res_span$PPORRES[res_span$start == 0 & res_span$end == 36 & res_span$PPTESTCD == "clast.obs"],
    25
  )

  # Predose sample at t = 24 (<= next sample 76): nothing left out
  d_predose <- d_conc
  d_predose$conc[d_predose$time == 24] <- 8
  res_predose <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_predose, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl_0_24
  )))
  val_predose <- stats::setNames(res_predose$PPORRES, res_predose$PPTESTCD)
  expect_equal(val_predose[["clast.obs"]], 8)
  expect_equal(val_predose[["ctrough"]], 8)

  # IV infusion and oral: nothing left out (all match sample kept at t = 24)
  for (cfg in list(
    list(route = "intravascular", duration = 1),
    list(route = "extravascular", duration = 0)
  )) {
    res_keep <- as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(
        d_dose, dose ~ time | id,
        route = cfg$route, duration = cfg$duration
      ),
      intervals = ivl_0_24
    )))
    val_keep <- stats::setNames(res_keep$PPORRES, res_keep$PPTESTCD)
    expect_equal(val_keep[["half.life"]], 25.261913480724, tolerance = 1e-8)
    expect_equal(val_keep[["aucinf.obs"]], 4474.789665677735, tolerance = 1e-8)
    expect_equal(val_keep[["auclast"]], 1012.492121987078, tolerance = 1e-8)
    expect_equal(val_keep[["clast.obs"]], 95)
    expect_equal(val_keep[["ctrough"]], 95)
  }

  # Three IV bolus doses (0, 24, 48): post-bolus samples at 24 and 48 are left
  # out of [0, 24] and [24, 48] respectively, and kept in [24, 48] and [48, 60]
  d_conc3 <- data.frame(
    id = 1,
    time = c(0, 2, 4, 8, 12, 20, 24, 26, 30, 36, 44, 48, 50, 54, 60),
    conc = c(100, 80, 64, 41, 26, 11, 95, 76, 49, 25, 10, 92, 74, 47, 23)
  )
  d_dose3 <- data.frame(id = 1, time = c(0, 24, 48), dose = 100)
  res3 <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc3, conc ~ time | id),
    PKNCAdose(d_dose3, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(
      start = c(0, 24, 48), end = c(24, 48, 60),
      cstart = TRUE, clast.obs = TRUE, ctrough = TRUE
    )
  )))
  expect_equal(res3$PPORRES[res3$start == 0 & res3$PPTESTCD == "clast.obs"], 11)
  expect_true(is.na(res3$PPORRES[res3$start == 0 & res3$PPTESTCD == "ctrough"]))
  expect_equal(res3$PPORRES[res3$start == 24 & res3$PPTESTCD == "cstart"], 95)
  expect_equal(res3$PPORRES[res3$start == 24 & res3$PPTESTCD == "clast.obs"], 10)
  expect_true(is.na(res3$PPORRES[res3$start == 24 & res3$PPTESTCD == "ctrough"]))
  expect_equal(res3$PPORRES[res3$start == 48 & res3$PPTESTCD == "cstart"], 92)
  expect_equal(res3$PPORRES[res3$start == 48 & res3$PPTESTCD == "clast.obs"], 23)

  # Units preserved identically
  res_units <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id, concu = "ng/mL", timeu = "hr"),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", doseu = "mg"),
    intervals = ivl_0_24
  )))
  val_units <- stats::setNames(res_units$PPORRES, res_units$PPTESTCD)
  u_units <- stats::setNames(res_units$PPORRESU, res_units$PPTESTCD)
  expect_equal(val_units[params], val_bolus[params], tolerance = 1e-12)
  expect_equal(u_units[["half.life"]], "hr")
  expect_equal(u_units[["auclast"]], "hr*ng/mL")
  expect_equal(u_units[["clast.obs"]], "ng/mL")

  # Groups with different dose times: group 1 dosed at 0 & 24, group 2 at 0 & 12
  d_conc_grp <- rbind(
    data.frame(id = 1, time = t_obs, conc = c_obs),
    data.frame(
      id = 2,
      time = c(0, 2, 4, 8, 12, 14, 18, 24),
      conc = c(100, 80, 64, 41, 90, 72, 46, 22)
    )
  )
  d_dose_grp <- rbind(
    data.frame(id = 1, time = c(0, 24), dose = 100),
    data.frame(id = 2, time = c(0, 12), dose = 100)
  )
  res_grp <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_grp, conc ~ time | id),
    PKNCAdose(d_dose_grp, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(
      id = c(1, 2), start = c(0, 0), end = c(24, 12),
      clast.obs = TRUE, ctrough = TRUE
    )
  )))
  expect_equal(res_grp$PPORRES[res_grp$id == 1 & res_grp$PPTESTCD == "clast.obs"], 11)
  expect_true(is.na(res_grp$PPORRES[res_grp$id == 1 & res_grp$PPTESTCD == "ctrough"]))
  expect_equal(res_grp$PPORRES[res_grp$id == 2 & res_grp$PPTESTCD == "clast.obs"], 41)
  expect_true(is.na(res_grp$PPORRES[res_grp$id == 2 & res_grp$PPTESTCD == "ctrough"]))

  # frac_unbound with NA at post-bolus t = 24 does not error for [0, 24]
  d_fu <- d_conc
  d_fu$fu <- ifelse(d_fu$time < 24, 0.5, NA_real_)
  res_fu <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_fu, conc ~ time | id, frac_unbound = "fu"),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(start = 0, end = 24, clast.obs = TRUE)
  )))
  expect_equal(
    res_fu$PPORRES[res_fu$frac_unbound == "unbound concentration"],
    5.5
  )
})

test_that("pk.nca excludes a post-bolus sample at the first IV bolus from an interval ending there", {
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(90, 60, 40, 18))
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  ivl <- data.frame(start = c(-4, 0), end = c(0, 4), cmax = TRUE)

  # Interval [-4, 0] has no data once post-bolus (0, 90) is excluded; [0, 4] stays 90
  expect_warning(
    res <- as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
      intervals = ivl
    ))),
    class = "pknca_warning_no_data_for_interval"
  )
  expect_equal(nrow(res), 1L)
  expect_equal(res$start, 0)
  expect_equal(res$end, 4)
  expect_equal(res$PPORRES, 90)

  # With a missing predose sample in [-4, 0), [-4, 0] gives NA with usual reason
  d_conc_na <- rbind(data.frame(id = 1, time = -2, conc = NA_real_), d_conc)
  res_na <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_na, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl
  ))))
  expect_equal(res_na$start, c(-4, 0))
  expect_equal(res_na$end, c(0, 4))
  expect_identical(res_na$PPORRES, c(NA_real_, 90))
  expect_identical(res_na$exclude, c("All concentrations are missing", NA_character_))

  # Controls: trough at 0 (50 <= 60), infusion, and oral keep t = 0 in [-4, 0]
  d_trough <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(50, 60, 40, 18))
  res_trough <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_trough, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl
  )))
  expect_equal(res_trough$PPORRES, c(50, 60))

  res_inf <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 1),
    intervals = ivl
  )))
  expect_equal(res_inf$PPORRES, c(90, 90))

  res_oral <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "extravascular"),
    intervals = ivl
  )))
  expect_equal(res_oral$PPORRES, c(90, 90))
})

test_that("pk.nca decides post-bolus ownership once on total concentrations for unbound and all parameters", {
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular")

  # Total keeps (24, 40) because 40 <= 45, even though unbound 8 > 4.5.
  d_keep <- data.frame(
    id = 1,
    time = c(0, 2, 4, 20, 24, 26, 30),
    conc = c(100, 50, 25, 20, 40, 45, 20),
    fu = c(0.1, 0.1, 0.1, 0.1, 0.2, 0.1, 0.1)
  )
  res_keep <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_keep, conc ~ time | id, frac_unbound = "fu"),
    o_dose,
    intervals = data.frame(
      start = 0, end = 24,
      auclast = TRUE, ctrough = TRUE, tlast = TRUE,
      aucint.last = TRUE, aucivint.last = TRUE
    )
  )))
  tot_k <- res_keep[res_keep$frac_unbound == "total concentration", ]
  unb_k <- res_keep[res_keep$frac_unbound == "unbound concentration", ]
  tot_kv <- stats::setNames(tot_k$PPORRES, tot_k$PPTESTCD)
  unb_kv <- stats::setNames(unb_k$PPORRES, unb_k$PPTESTCD)
  expected_tot_auc <-
    (100 - 50) / log(2) * 2 +
    (50 - 25) / log(2) * 2 +
    (25 - 20) / log(25 / 20) * 16 +
    (20 + 40) / 2 * 4
  expected_unb_auc <-
    (10 - 5) / log(2) * 2 +
    (5 - 2.5) / log(2) * 2 +
    (2.5 - 2) / log(2.5 / 2) * 16 +
    (2 + 8) / 2 * 4
  expect_equal(tot_kv[["auclast"]], expected_tot_auc, tolerance = 1e-10)
  expect_equal(tot_kv[["aucint.last"]], expected_tot_auc, tolerance = 1e-10)
  expect_equal(tot_kv[["aucivint.last"]], expected_tot_auc, tolerance = 1e-10)
  expect_equal(tot_kv[["ctrough"]], 40)
  expect_equal(tot_kv[["tlast"]], 24)
  expect_equal(unb_kv[["auclast"]], expected_unb_auc, tolerance = 1e-10)
  expect_equal(unb_kv[["aucint.last"]], expected_unb_auc, tolerance = 1e-10)
  expect_equal(unb_kv[["aucivint.last"]], expected_unb_auc, tolerance = 1e-10)
  expect_equal(unb_kv[["ctrough"]], 8)
  expect_equal(unb_kv[["tlast"]], 24)

  # Interval spanning the 24 h bolus: aucint.last does not split for unbound.
  res_span <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_keep, conc ~ time | id, frac_unbound = "fu"),
    o_dose,
    intervals = data.frame(start = 0, end = 30, aucint.last = TRUE),
    options = list(auc.method = "linear")
  )))
  expect_equal(
    res_span$PPORRES[res_span$frac_unbound == "total concentration"],
    920
  )
  expect_equal(
    res_span$PPORRES[res_span$frac_unbound == "unbound concentration"],
    104
  )

  # Reverse: total excludes post-bolus (24, 90) > (26, 45) even though unbound
  # 4.5 <= 9, keeping (20, 0) as trailing BLQ for both total and unbound.
  d_drop <- data.frame(
    id = 1,
    time = c(0, 2, 4, 20, 24, 26, 30),
    conc = c(100, 50, 25, 0, 90, 45, 20),
    fu = c(0.1, 0.1, 0.1, 0.1, 0.05, 0.2, 0.1)
  )
  res_drop <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_drop, conc ~ time | id, frac_unbound = "fu"),
    o_dose,
    intervals = data.frame(
      start = 0, end = 24,
      auclast = TRUE, aucall = TRUE, aucint.all = TRUE,
      ctrough = TRUE, tlast = TRUE
    ),
    options = list(auc.method = "linear")
  )))
  tot_d <- res_drop[res_drop$frac_unbound == "total concentration", ]
  unb_d <- res_drop[res_drop$frac_unbound == "unbound concentration", ]
  tot_dv <- stats::setNames(tot_d$PPORRES, tot_d$PPTESTCD)
  unb_dv <- stats::setNames(unb_d$PPORRES, unb_d$PPTESTCD)
  expect_equal(tot_dv[["auclast"]], 225)
  expect_equal(tot_dv[["aucall"]], 425)
  expect_equal(tot_dv[["aucint.all"]], 425)
  expect_true(is.na(tot_dv[["ctrough"]]))
  expect_equal(tot_dv[["tlast"]], 4)
  expect_equal(unb_dv[["auclast"]], 22.5)
  expect_equal(unb_dv[["aucall"]], 42.5)
  expect_equal(unb_dv[["aucint.all"]], 42.5)
  expect_true(is.na(unb_dv[["ctrough"]]))
  expect_equal(unb_dv[["tlast"]], 4)

  # Missing fu after t = 24 still honors total's post-bolus decision at t = 24.
  d_tail_na <- data.frame(
    id = 1,
    time = c(0, 2, 4, 20, 24, 26, 30),
    conc = c(100, 50, 25, 10, 90, 45, 20),
    fu = c(0.1, 0.1, 0.1, 0.1, 0.1, NA_real_, NA_real_)
  )
  res_tail_na <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_tail_na, conc ~ time | id, frac_unbound = "fu"),
    o_dose,
    intervals = data.frame(
      start = 0, end = 24, clast.obs = TRUE, ctrough = TRUE
    )
  )))
  unb_na <- res_tail_na[res_tail_na$frac_unbound == "unbound concentration", ]
  expect_equal(unb_na$PPORRES[unb_na$PPTESTCD == "clast.obs"], 1)
  expect_true(is.na(unb_na$PPORRES[unb_na$PPTESTCD == "ctrough"]))
})

test_that("pk.nca excludes a post-bolus sample at interval end for ptr and cstart", {
  d_conc <- data.frame(
    id = 1,
    time = c(0, 2, 4, 8, 12, 20, 24, 26, 30, 36),
    conc = c(100, 80, 64, 41, 26, 11, 95, 76, 49, 25)
  )
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  ivl <- data.frame(
    start = c(0, 24), end = c(24, 36),
    cstart = TRUE, cmax = TRUE, ctrough = TRUE, ptr = TRUE
  )

  # IV bolus: [0, 24] drops post-bolus (24, 95), so ctrough and ptr are NA;
  # [24, 36] starts at (24, 95), giving cstart = 95 and ptr = 95 / 25.
  res_bolus <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl
  )))
  r0 <- res_bolus[res_bolus$start == 0, ]
  r24 <- res_bolus[res_bolus$start == 24, ]
  expect_equal(r0$PPORRES[r0$PPTESTCD == "cstart"], 100)
  expect_true(is.na(r0$PPORRES[r0$PPTESTCD == "ctrough"]))
  expect_true(is.na(r0$PPORRES[r0$PPTESTCD == "ptr"]))
  expect_identical(
    r0$exclude[r0$PPTESTCD == "ptr"],
    "No non-missing concentration at the end of the interval"
  )
  expect_equal(r24$PPORRES[r24$PPTESTCD == "cstart"], 95)
  expect_equal(r24$PPORRES[r24$PPTESTCD == "ctrough"], 25)
  expect_equal(r24$PPORRES[r24$PPTESTCD == "ptr"], 95 / 25)

  # Predose sample at 24 (8 <= 76) is kept in [0, 24]: ptr = 100 / 8 = 12.5.
  d_predose <- d_conc
  d_predose$conc[d_predose$time == 24] <- 8
  res_predose <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_predose, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl[1L, , drop = FALSE]
  )))
  expect_equal(res_predose$PPORRES[res_predose$PPTESTCD == "cstart"], 100)
  expect_equal(res_predose$PPORRES[res_predose$PPTESTCD == "ctrough"], 8)
  expect_equal(res_predose$PPORRES[res_predose$PPTESTCD == "ptr"], 12.5)

  # IV infusion keeps (24, 95) in [0, 24]: ptr = 100 / 95.
  res_inf <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | id),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 1),
    intervals = ivl[1L, , drop = FALSE]
  )))
  expect_equal(res_inf$PPORRES[res_inf$PPTESTCD == "ctrough"], 95)
  expect_equal(res_inf$PPORRES[res_inf$PPTESTCD == "ptr"], 100 / 95)

  # First-bolus interval [-4, 0] with sample at -4 and post-bolus (0, 90) > 60:
  # cstart = 5, ctrough = NA, ptr = NA; predose (0, 50) <= 60 gives ptr = 1.
  d_first <- data.frame(
    id = 1, time = c(-4, 0, 1, 2), conc = c(5, 90, 60, 40)
  )
  d_first_dose <- data.frame(id = 1, time = 0, dose = 100)
  ivl_pre <- data.frame(
    start = -4, end = 0, cstart = TRUE, ctrough = TRUE, ptr = TRUE
  )
  res_first <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_first, conc ~ time | id),
    PKNCAdose(d_first_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl_pre
  )))
  expect_equal(res_first$PPORRES[res_first$PPTESTCD == "cstart"], 5)
  expect_true(is.na(res_first$PPORRES[res_first$PPTESTCD == "ctrough"]))
  expect_true(is.na(res_first$PPORRES[res_first$PPTESTCD == "ptr"]))

  d_first_trough <- d_first
  d_first_trough$conc[d_first_trough$time == 0] <- 50
  res_first_trough <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_first_trough, conc ~ time | id),
    PKNCAdose(d_first_dose, dose ~ time | id, route = "intravascular"),
    intervals = ivl_pre
  )))
  expect_equal(res_first_trough$PPORRES[res_first_trough$PPTESTCD == "cstart"], 5)
  expect_equal(res_first_trough$PPORRES[res_first_trough$PPTESTCD == "ctrough"], 50)
  expect_equal(res_first_trough$PPORRES[res_first_trough$PPTESTCD == "ptr"], 1)
})

test_that("pk.nca excludes post-bolus samples in plasma but not in urine within one dataset", {
  d_mixed <- rbind(
    data.frame(
      id = 1, matrix = "plasma",
      time = c(0, 6, 12, 24, 36),
      conc = c(50, 20, 10, 95, 30),
      vol = NA_real_, dur = 0
    ),
    data.frame(
      id = 1, matrix = "urine",
      time = c(0, 6, 12, 24, 36),
      conc = c(50, 20, 10, 5, 3),
      vol = 100, dur = c(6, 6, 12, 12, 12)
    )
  )
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  res <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(
      d_mixed, conc ~ time | id / matrix, volume = "vol", duration = "dur"
    ),
    PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(
      matrix = c("plasma", "urine"),
      start = c(0, 0), end = c(24, 24),
      ctrough = c(TRUE, FALSE), ae = c(FALSE, TRUE)
    )
  )))
  expect_true(is.na(res$PPORRES[res$matrix == "plasma" & res$PPTESTCD == "ctrough"]))
  expect_equal(res$PPORRES[res$matrix == "urine" & res$PPTESTCD == "ae"], 8500)
})

test_that("pk.nca requires a post-bolus sample to exceed both neighbors", {
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular")
  ivl <- data.frame(
    start = 0, end = 24, ctrough = TRUE, auclast = TRUE, tlast = TRUE
  )

  # Parent drug and falling metabolite sharing IV bolus dosing records:
  # parent keeps trough (24, 5) <= (24.5, 95); metabolite keeps (24, 14) <= (12, 20)
  d_pm <- rbind(
    data.frame(
      id = 1, analyte = "parent",
      time = c(0, 1, 4, 12, 24, 24.5, 30),
      conc = c(100, 80, 50, 20, 5, 95, 60)
    ),
    data.frame(
      id = 1, analyte = "metab",
      time = c(0, 1, 4, 12, 24, 24.5, 30),
      conc = c(0, 5, 12, 20, 14, 13.5, 17)
    )
  )
  res_pm <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_pm, conc ~ time | id / analyte),
    o_dose,
    intervals = ivl
  )))
  par_v <- stats::setNames(
    res_pm$PPORRES[res_pm$analyte == "parent"],
    res_pm$PPTESTCD[res_pm$analyte == "parent"]
  )
  met_v <- stats::setNames(
    res_pm$PPORRES[res_pm$analyte == "metab"],
    res_pm$PPTESTCD[res_pm$analyte == "metab"]
  )
  expected_parent_auc <-
    (100 - 80) / log(100 / 80) * 1 +
    (80 - 50) / log(80 / 50) * 3 +
    (50 - 20) / log(50 / 20) * 8 +
    (20 - 5) / log(20 / 5) * 12
  expected_metab_auc <-
    2.5 + 25.5 + 128 + (20 - 14) / log(20 / 14) * 12
  expect_equal(par_v[["auclast"]], expected_parent_auc, tolerance = 1e-10)
  expect_equal(par_v[["tlast"]], 24)
  expect_equal(par_v[["ctrough"]], 5)
  expect_equal(met_v[["auclast"]], expected_metab_auc, tolerance = 1e-10)
  expect_equal(met_v[["tlast"]], 24)
  expect_equal(met_v[["ctrough"]], 14)

  # Drug after a bolus: (24, 95) is above both (12, 20) and (24.5, 60), so it
  # is excluded from [0, 24] and kept in [24, 30]
  d_bolus <- data.frame(
    id = 1,
    time = c(0, 1, 4, 12, 24, 24.5, 30),
    conc = c(100, 80, 50, 20, 95, 60, 30)
  )
  res_bolus <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_bolus, conc ~ time | id),
    o_dose,
    intervals = data.frame(
      start = c(0, 24), end = c(24, 30),
      cstart = TRUE, cmax = TRUE, ctrough = TRUE, auclast = TRUE, tlast = TRUE
    )
  )))
  b0 <- stats::setNames(
    res_bolus$PPORRES[res_bolus$start == 0],
    res_bolus$PPTESTCD[res_bolus$start == 0]
  )
  b24 <- stats::setNames(
    res_bolus$PPORRES[res_bolus$start == 24],
    res_bolus$PPTESTCD[res_bolus$start == 24]
  )
  expected_b0_auc <-
    (100 - 80) / log(100 / 80) * 1 +
    (80 - 50) / log(80 / 50) * 3 +
    (50 - 20) / log(50 / 20) * 8
  expect_equal(b0[["auclast"]], expected_b0_auc, tolerance = 1e-10)
  expect_equal(b0[["tlast"]], 12)
  expect_true(is.na(b0[["ctrough"]]))
  expect_equal(b24[["cstart"]], 95)
  expect_equal(b24[["cmax"]], 95)

  # Sample strictly above next (14 > 13.5) and equal to previous (14 == 14) is
  # kept as predose in [0, 24]
  d_eq <- data.frame(
    id = 1,
    time = c(0, 1, 4, 12, 24, 24.5, 30),
    conc = c(0, 5, 12, 14, 14, 13.5, 10)
  )
  res_eq <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_eq, conc ~ time | id),
    o_dose,
    intervals = ivl
  )))
  eq_v <- stats::setNames(res_eq$PPORRES, res_eq$PPTESTCD)
  expect_equal(eq_v[["auclast"]], 300)
  expect_equal(eq_v[["tlast"]], 24)
  expect_equal(eq_v[["ctrough"]], 14)

  # No previous sample at the first IV bolus: only the next sample decides;
  # adding an equal previous sample keeps t = 0 in [-4, 0]
  d_first_dose <- data.frame(id = 1, time = 0, dose = 100)
  d_no_prev <- data.frame(id = 1, time = c(0, 1, 2), conc = c(90, 60, 40))
  expect_warning(
    res_np <- as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_no_prev, conc ~ time | id),
      PKNCAdose(d_first_dose, dose ~ time | id, route = "intravascular"),
      intervals = data.frame(start = c(-4, 0), end = c(0, 2), cmax = TRUE)
    ))),
    class = "pknca_warning_no_data_for_interval"
  )
  expect_equal(res_np$start, 0)
  expect_equal(res_np$PPORRES, 90)
  d_eq_prev <- data.frame(id = 1, time = c(-2, 0, 1, 2), conc = c(90, 90, 60, 40))
  res_ep <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_eq_prev, conc ~ time | id),
    PKNCAdose(d_first_dose, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(start = -4, end = 0, cmax = TRUE, ctrough = TRUE)
  )))
  expect_equal(res_ep$PPORRES, c(90, 90))

  # Larger earlier dose whose previous sample is higher (120 > 95 > 60): the
  # sample at 24 h stays predose for [0, 24] across auclast, ctrough, aucint.last
  d_large <- data.frame(
    id = 1,
    time = c(0, 4, 12, 20, 24, 26, 30),
    conc = c(500, 300, 180, 120, 95, 60, 30)
  )
  d_dose_large <- data.frame(id = 1, time = c(0, 24), dose = c(500, 100))
  res_large <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_large, conc ~ time | id),
    PKNCAdose(d_dose_large, dose ~ time | id, route = "intravascular"),
    intervals = data.frame(
      start = 0, end = 24,
      auclast = TRUE, aucint.last = TRUE, ctrough = TRUE, tlast = TRUE
    ),
    options = list(auc.method = "linear")
  )))
  lg_v <- stats::setNames(res_large$PPORRES, res_large$PPTESTCD)
  expect_equal(lg_v[["auclast"]], 5150)
  expect_equal(lg_v[["aucint.last"]], 5150)
  expect_equal(lg_v[["ctrough"]], 95)
  expect_equal(lg_v[["tlast"]], 24)
})

test_that("filter_interval and hl_doses_before_end snap boundaries within time_same", {
  # Floating-point sum mismatch at interval end: start + (dur + 8) vs (start + dur) + 8
  end_target <- 0.3 + 1 / 3 + 8
  d_conc <- data.frame(
    time = 0.3 + (1 / 3 + c(0, 1, 2, 4, 8)),
    conc = c(100, 80, 60, 40, 20)
  )
  kept <- PKNCA:::filter_interval(d_conc, start = 0.3, end = end_target)
  expect_equal(nrow(kept), 5L)
  expect_identical(kept$time[5], end_target)

  # Boundary match at start with floating-point rounding snaps to exact start
  start_target <- 0.1 + 0.2
  d_start <- data.frame(time = c(0.3, 1, 2), conc = c(10, 5, 2))
  kept_start <- PKNCA:::filter_interval(d_start, start = start_target, end = 2)
  expect_identical(kept_start$time, c(start_target, 1, 2))

  # Two distinct samples near start: exact match wins, predose -1e-9 is dropped
  # and post-start +1e-9 keeps its distinct time and order
  d_pre <- data.frame(time = c(-1e-9, 0, 1, 2), conc = c(1, 10, 5, 2))
  kept_pre <- PKNCA:::filter_interval(d_pre, start = 0, end = 2)
  expect_identical(kept_pre$time, c(0, 1, 2))
  d_post <- data.frame(time = c(0, 1e-9, 1, 2), conc = c(10, 9, 5, 2))
  kept_post <- PKNCA:::filter_interval(d_post, start = 0, end = 2)
  expect_identical(kept_post$time, c(0, 1e-9, 1, 2))

  # include_end = FALSE excludes a dose at end within floating-point rounding
  d_dose <- data.frame(time = c(0, 0.3), dose = c(100, 100))
  kept_dose <- PKNCA:::filter_interval(
    d_dose,
    start = 0,
    end = 0.1 + 0.2,
    include_end = FALSE
  )
  expect_equal(kept_dose$time, 0)

  # hl_doses_before_end excludes a dose at end within floating-point rounding
  # and snaps a dose at start so its shifted time is exactly 0
  hl_d <- PKNCA:::hl_doses_before_end(
    time.dose = c(0, 0.3),
    duration.dose = c(0, 0.5),
    start = 0,
    end = 0.1 + 0.2
  )
  expect_equal(hl_d$time.dose, 0)
  expect_equal(hl_d$duration.dose, 0)
  hl_d_start <- PKNCA:::hl_doses_before_end(
    time.dose = 0.1 + 0.2,
    duration.dose = 0.5,
    start = 0.3,
    end = 4.3
  )
  expect_identical(hl_d_start$time.dose, 0)

  # Degenerate inputs: empty, NA, single point, infinite end
  empty_df <- data.frame(time = numeric(0), conc = numeric(0))
  expect_equal(nrow(PKNCA:::filter_interval(empty_df, start = 0, end = 1)), 0L)
  na_df <- data.frame(time = c(NA_real_, 0.5), conc = c(1, 2))
  expect_equal(
    nrow(PKNCA:::filter_interval(na_df, start = 0, end = 1, include_na = TRUE)),
    2L
  )
  expect_equal(
    PKNCA:::filter_interval(data.frame(time = 0.5), start = 0, end = Inf, include_end = FALSE)$time,
    0.5
  )
  expect_equal(
    PKNCA:::hl_doses_before_end(numeric(0), numeric(0), start = 0, end = 1),
    list(time.dose = NA_real_, duration.dose = NA_real_)
  )
  expect_equal(
    PKNCA:::hl_doses_before_end(NA_real_, 0, start = 0, end = Inf),
    list(time.dose = NA_real_, duration.dose = NA_real_)
  )
  expect_equal(
    PKNCA:::hl_doses_before_end(0.5, 0.2, start = 0.5, end = Inf),
    list(time.dose = 0, duration.dose = 0.2)
  )
})

# Top-level helpers for enumerating start/end-dependent parameters
test_param_direct_sources <- function(nm, ic) {
  spec <- ic[[nm]]
  srcs <- character()
  if (!is.na(spec$FUN)) {
    aspec <- PKNCA:::parameter_arg_spec(nm)
    srcs <- c(srcs, as.character(unlist(aspec$arglist)))
    if (!is.null(spec$by_route)) {
      for (rt in names(spec$by_route)) {
        aspec_rt <- PKNCA:::parameter_arg_spec(nm, route = rt)
        srcs <- c(srcs, as.character(unlist(aspec_rt$arglist)))
      }
    }
  }
  if (!is.null(spec$FUN_sparse) && !is.na(spec$FUN_sparse)) {
    aspec_sp <- PKNCA:::parameter_arg_spec(nm, sparse = TRUE)
    srcs <- c(srcs, as.character(unlist(aspec_sp$arglist)))
  }
  unique(srcs)
}

test_param_is_secondary <- function(nm, ic) {
  spec <- ic[[nm]]
  if (isTRUE(spec$selection$secondary)) {
    return(TRUE)
  }
  if (is.na(spec$FUN)) {
    return(FALSE)
  }
  any(vapply(
    X = PKNCA:::parameter_arg_spec(nm)$arglist,
    FUN = PKNCA:::is_pknca_ref,
    FUN.VALUE = logical(1)
  ))
}

test_start_end_primary_params <- function() {
  ic <- get.interval.cols()
  pnames <- setdiff(names(ic), c("start", "end"))
  dep_names <- names(PKNCA:::parameter_renames(ic))
  direct_se <- character()
  for (nm in pnames) {
    if (nm %in% dep_names) {
      next
    }
    srcs <- test_param_direct_sources(nm, ic)
    if (any(srcs %in% c("start", "end", "time.start", "time.end"))) {
      direct_se <- c(direct_se, nm)
    }
  }
  has_se <- stats::setNames(pnames %in% direct_se, pnames)
  changed <- TRUE
  while (changed) {
    changed <- FALSE
    for (nm in pnames) {
      if (!has_se[[nm]]) {
        deps <- PKNCA:::spec_all_depends(ic[[nm]])
        if (any(has_se[deps])) {
          has_se[[nm]] <- TRUE
          changed <- TRUE
        }
      }
    }
  }
  non_dep_se <- setdiff(names(has_se)[has_se], dep_names)
  sec_mask <- vapply(
    X = non_dep_se,
    FUN = test_param_is_secondary,
    FUN.VALUE = logical(1),
    ic = ic
  )
  non_dep_se[!sec_mask]
}

test_run_shifted_interval <- function(st, params, route, duration,
                                      with_urine = FALSE) {
  rel_t <-
    if (route == "intravascular" && duration > 0) {
      c(0, duration, 1, 2, 4, 8)
    } else {
      c(0, 0.5, 1, 2, 4, 8)
    }
  conc <- c(10, 90, 75, 50, 25, 10)
  times <- st + rel_t
  dose_times <- c(st, st + 8)
  iv_end <- st + 8
  # Introduce genuine floating-point rounding at start and end for non-zero starts
  if (st == 0.3) {
    times[1] <- 0.1 + 0.2
    times[length(times)] <- 0.3 + 7.8 + 0.2
    dose_times <- c(0.1 + 0.2, 0.3 + 7.8 + 0.2)
  } else if (st == 24.1) {
    times[1] <- 23.9 + 0.2
    dose_times <- c(23.9 + 0.2, 24.1 + 8)
  }
  d_conc <- data.frame(ID = 1, time = times, conc = conc)
  if (with_urine) {
    d_conc$vol <- rep(10, nrow(d_conc))
    d_conc$dur_c <- rep(1, nrow(d_conc))
  }
  d_dose <- data.frame(
    ID = 1,
    time = dose_times,
    dose = c(100, 100),
    duration = c(duration, duration),
    route = c(route, route)
  )
  iv <- data.frame(start = st, end = iv_end)
  for (p in params) {
    iv[[p]] <- TRUE
  }
  o_conc <-
    if (with_urine) {
      PKNCAconc(d_conc, conc ~ time | ID, volume = "vol", duration = "dur_c")
    } else {
      PKNCAconc(d_conc, conc ~ time | ID)
    }
  o_dose <- PKNCAdose(
    d_dose,
    dose ~ time | ID,
    route = "route",
    duration = "duration"
  )
  suppressWarnings(
    as.data.frame(
      pk.nca(
        PKNCAdata(o_conc, o_dose, intervals = iv, options = list(progress = FALSE))
      )
    )
  )
}

test_that("pk.nca snaps interval boundaries for every start/end-dependent parameter", {
  # Direct repro cases: end rounding (ctrough, ptr) and start rounding (both signs)
  d_end <- data.frame(
    ID = 1,
    time = 0.3 + (1 / 3 + c(0, 1, 2, 4, 8)),
    conc = c(100, 80, 60, 40, 20)
  )
  d_dose_end <- data.frame(
    ID = 1, time = 0.3, dose = 100, duration = 1 / 3, route = "intravascular"
  )
  res_end <- as.data.frame(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_end, conc ~ time | ID),
        PKNCAdose(d_dose_end, dose ~ time | ID, route = "route", duration = "duration"),
        intervals = data.frame(
          start = 0.3, end = 0.3 + 1 / 3 + 8,
          ctrough = TRUE, ptr = TRUE, cmax = TRUE, ceoi = TRUE
        ),
        options = list(progress = FALSE)
      )
    )
  )
  vals_end <- stats::setNames(res_end$PPORRES, res_end$PPTESTCD)
  expect_equal(vals_end[["ctrough"]], 20)
  expect_equal(vals_end[["ptr"]], 5)
  expect_equal(vals_end[["ceoi"]], 100)

  # First sample just after start (0.1 + 0.2 vs 0.3) and just before start (0.3 vs 0.1 + 0.2)
  conc_st <- c(100, 80, 60, 40, 20)
  iv_st_ref <- data.frame(
    start = 0, end = 8,
    auclast = TRUE, aucall = TRUE, aumclast = TRUE, aucinf.obs = TRUE,
    cav.last = TRUE, cstart = TRUE, ctrough = TRUE, ptr = TRUE
  )
  res_st_ref <- suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(data.frame(ID = 1, time = c(0, 1, 2, 4, 8), conc = conc_st), conc ~ time | ID),
    intervals = iv_st_ref,
    options = list(progress = FALSE)
  ))))
  iv_st_after <- iv_st_ref
  iv_st_after$start <- 0.3
  iv_st_after$end <- 8.3
  res_st_after <- suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(
      data.frame(ID = 1, time = c(0.1 + 0.2, 1.3, 2.3, 4.3, 8.3), conc = conc_st),
      conc ~ time | ID
    ),
    intervals = iv_st_after,
    options = list(progress = FALSE)
  ))))
  expect_identical(res_st_after$PPTESTCD, res_st_ref$PPTESTCD)
  expect_equal(res_st_after$PPORRES, res_st_ref$PPORRES, tolerance = 1e-12)
  expect_true(all(is.na(res_st_after$exclude)))

  iv_st_before <- iv_st_ref
  iv_st_before$start <- 0.1 + 0.2
  iv_st_before$end <- 8.3
  res_st_before <- suppressWarnings(as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(
      data.frame(ID = 1, time = c(0.3, 1.3, 2.3, 4.3, 8.3), conc = conc_st),
      conc ~ time | ID
    ),
    intervals = iv_st_before,
    options = list(progress = FALSE)
  ))))
  expect_identical(res_st_before$PPTESTCD, res_st_ref$PPTESTCD)
  expect_equal(res_st_before$PPORRES, res_st_ref$PPORRES, tolerance = 1e-12)
  expect_true(all(is.na(res_st_before$exclude)))

  # Enumerate every primary registered parameter depending on start or end
  primary_se <- test_start_end_primary_params()
  expect_true(length(primary_se) > 0L)
  urine_se <- intersect(primary_se, "erint")
  plasma_se <- setdiff(primary_se, urine_se)

  ref_bolus <- test_run_shifted_interval(0, plasma_se, "intravascular", 0)
  expect_false(anyNA(ref_bolus$PPORRES))
  for (st in c(0.3, 24.1)) {
    res_st <- test_run_shifted_interval(st, plasma_se, "intravascular", 0)
    expect_identical(res_st$PPTESTCD, ref_bolus$PPTESTCD, info = sprintf("bolus start=%g", st))
    expect_equal(res_st$PPORRES, ref_bolus$PPORRES, tolerance = 1e-12, info = sprintf("bolus start=%g", st))
  }

  ref_urine <- test_run_shifted_interval(0, urine_se, "extravascular", 0, with_urine = TRUE)
  expect_false(anyNA(ref_urine$PPORRES))
  for (st in c(0.3, 24.1)) {
    res_u <- test_run_shifted_interval(st, urine_se, "extravascular", 0, with_urine = TRUE)
    expect_identical(res_u$PPTESTCD, ref_urine$PPTESTCD, info = sprintf("urine start=%g", st))
    expect_equal(res_u$PPORRES, ref_urine$PPORRES, tolerance = 1e-12, info = sprintf("urine start=%g", st))
  }

  inf_params <- union(
    setdiff(plasma_se, grep("ivint|auciv|aumciv", plasma_se, value = TRUE)),
    c("ceoi", "half.life", "auclast", "aucall", "aumclast", "aucinf.obs")
  )
  ref_inf <- test_run_shifted_interval(0, inf_params, "intravascular", 1 / 3)
  expect_false(anyNA(ref_inf$PPORRES))
  for (st in c(0.3, 24.1)) {
    res_i <- test_run_shifted_interval(st, inf_params, "intravascular", 1 / 3)
    expect_identical(res_i$PPTESTCD, ref_inf$PPTESTCD, info = sprintf("infusion start=%g", st))
    expect_equal(res_i$PPORRES, ref_inf$PPORRES, tolerance = 1e-12, info = sprintf("infusion start=%g", st))
  }
})

test_that("pk.nca preserves distinct samples within tolerance and snaps sparse and imputed intervals", {
  # Two distinct samples within time_same() of start keep their order and stay distinct
  d_two <- data.frame(
    ID = 1,
    time = c(0, 1e-9, 1, 2, 4),
    conc = c(10, 9, 5, 2, 1)
  )
  d_dose_two <- data.frame(
    ID = 1, time = 0, dose = 100, duration = 0, route = "intravascular"
  )
  res_two <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_two, conc ~ time | ID),
    PKNCAdose(d_dose_two, dose ~ time | ID, route = "route", duration = "duration"),
    intervals = data.frame(start = 0, end = 4, c0 = TRUE, cstart = TRUE, auclast = TRUE),
    options = list(progress = FALSE)
  )))
  vals_two <- stats::setNames(res_two$PPORRES, res_two$PPTESTCD)
  expect_equal(vals_two[["c0"]], 10)
  expect_equal(vals_two[["cstart"]], 10)
  expect_false(is.na(vals_two[["auclast"]]))

  # Sparse PK with boundary rounding at start = 0.3 and 24.1 matches start = 0
  rel_sp <- c(0, 1, 2, 4)
  d_sp_ref <- data.frame(
    group = 1,
    ID = rep(1:3, each = length(rel_sp)),
    time = rep(rel_sp, 3),
    conc = c(100, 75, 50, 25, 110, 80, 55, 28, 90, 70, 45, 22)
  )
  iv_sp <- data.frame(start = 0, end = 4, auclast = TRUE, aucall = TRUE, aumclast = TRUE, cstart = TRUE, ctrough = TRUE)
  res_sp_ref <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_ref, conc ~ time | group / ID, sparse = TRUE),
    intervals = iv_sp,
    options = list(progress = FALSE)
  )))
  for (st in c(0.3, 24.1)) {
    d_sp <- d_sp_ref
    d_sp$time <- st + d_sp$time
    if (st == 0.3) {
      d_sp$time[d_sp_ref$time == 0] <- 0.1 + 0.2
    } else {
      d_sp$time[d_sp_ref$time == 0] <- 23.9 + 0.2
    }
    iv_cur <- iv_sp
    iv_cur$start <- st
    iv_cur$end <- st + 4
    res_sp <- as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_sp, conc ~ time | group / ID, sparse = TRUE),
      intervals = iv_cur,
      options = list(progress = FALSE)
    )))
    expect_identical(res_sp$PPTESTCD, res_sp_ref$PPTESTCD)
    expect_equal(res_sp$PPORRES, res_sp_ref$PPORRES, tolerance = 1e-12)
  }

  # Imputation at rounded start/end boundaries matches start = 0
  d_imp_ref <- data.frame(ID = 1, time = c(0, 1, 2, 4), conc = c(10, 80, 40, 20))
  res_imp_ref <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_imp_ref, conc ~ time | ID),
    intervals = data.frame(
      start = 0, end = 4,
      auclast = TRUE, cstart = TRUE, ctrough = TRUE,
      impute = "start_conc0,end_conc_drop"
    ),
    options = list(progress = FALSE)
  )))
  d_imp_03 <- data.frame(
    ID = 1,
    time = c(0.1 + 0.2, 1.3, 2.3, 0.3 + 3.8 + 0.2),
    conc = c(10, 80, 40, 20)
  )
  res_imp_03 <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_imp_03, conc ~ time | ID),
    intervals = data.frame(
      start = 0.3, end = 4.3,
      auclast = TRUE, cstart = TRUE, ctrough = TRUE,
      impute = "start_conc0,end_conc_drop"
    ),
    options = list(progress = FALSE)
  )))
  expect_identical(res_imp_03$PPTESTCD, res_imp_ref$PPTESTCD)
  expect_equal(res_imp_03$PPORRES, res_imp_ref$PPORRES, tolerance = 1e-12)
})

test_that("pk.nca snaps sparse samples within each subject for start, end, and middle doses", {
  # Replicates at interval end: subjects 7 and 8 have exact 0.3, subject 9 has
  # 0.1 + 0.2.  All three must pool at 0.3 (mean 25) and match exact times.
  d_end_exact <- data.frame(
    id = 1:9,
    time = c(0, 0, 0, 0.15, 0.15, 0.15, 0.3, 0.3, 0.3),
    conc = c(1, 2, 3, 10, 20, 30, 6, 9, 60)
  )
  d_end_noisy <- d_end_exact
  d_end_noisy$time[9] <- 0.1 + 0.2
  ds_end <- data.frame(id = 1:9, time = 0, dose = 1)
  iv_end <- data.frame(
    start = 0, end = 0.3,
    cmax = TRUE, ctrough = TRUE, auclast = TRUE, sparse_auclast = TRUE
  )
  res_end_exact <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_end_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_end, dose ~ time | id),
    intervals = iv_end,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  res_end_noisy <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_end_noisy, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_end, dose ~ time | id),
    intervals = iv_end,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_end_noisy$PPTESTCD, res_end_exact$PPTESTCD)
  expect_equal(res_end_noisy$PPORRES, res_end_exact$PPORRES, tolerance = 1e-12)
  vals_end <- stats::setNames(res_end_noisy$PPORRES, res_end_noisy$PPTESTCD)
  expect_equal(vals_end[["cmax"]], 25)
  expect_equal(vals_end[["ctrough"]], 25)
  expect_equal(vals_end[["sparse_auclast"]], 5.025, tolerance = 1e-12)
  expect_false(is.na(vals_end[["sparse_auc_se"]]))
  expect_false(is.na(vals_end[["sparse_auc_df"]]))

  # Noise below end (0.3 vs 0.1 + 0.2) also pools all three subjects
  iv_end_hi <- iv_end
  iv_end_hi$end <- 0.1 + 0.2
  d_end_below <- d_end_exact
  d_end_below$time[7:8] <- 0.1 + 0.2
  res_end_below <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_end_below, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_end, dose ~ time | id),
    intervals = iv_end_hi,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_end_below$PPTESTCD, res_end_exact$PPTESTCD)
  expect_equal(res_end_below$PPORRES, res_end_exact$PPORRES, tolerance = 1e-12)

  # Noise at interval start (both above start: 0.1 + 0.2 vs 0.3, and below
  # start: 0.3 vs 0.1 + 0.2) matches exact-time sparse data
  d_start_exact <- data.frame(
    id = 1:9,
    time = c(0.3, 0.3, 0.3, 0.6, 0.6, 0.6, 1.3, 1.3, 1.3),
    conc = c(6, 9, 60, 10, 20, 30, 1, 2, 3)
  )
  ds_start <- data.frame(id = 1:9, time = 0.3, dose = 1)
  iv_start <- data.frame(
    start = 0.3, end = 1.3,
    cstart = TRUE, cmax = TRUE, auclast = TRUE, sparse_auclast = TRUE
  )
  res_start_exact <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_start_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_start, dose ~ time | id),
    intervals = iv_start,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  d_start_above <- d_start_exact
  d_start_above$time[3] <- 0.1 + 0.2
  res_start_above <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_start_above, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_start, dose ~ time | id),
    intervals = iv_start,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_start_above$PPTESTCD, res_start_exact$PPTESTCD)
  expect_equal(res_start_above$PPORRES, res_start_exact$PPORRES, tolerance = 1e-12)

  d_start_below <- d_start_exact
  d_start_below$time[1:2] <- 0.1 + 0.2
  iv_start_hi <- iv_start
  iv_start_hi$start <- 0.1 + 0.2
  ds_start_hi <- data.frame(id = 1:9, time = 0.1 + 0.2, dose = 1)
  res_start_below <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_start_below, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_start_hi, dose ~ time | id),
    intervals = iv_start_hi,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_start_below$PPTESTCD, res_start_exact$PPTESTCD)
  expect_equal(res_start_below$PPORRES, res_start_exact$PPORRES, tolerance = 1e-12)

  # Noise at a middle bolus dose time (0.3 inside [0, 1]) matches exact times
  d_mid_exact <- data.frame(
    id = 1:9,
    time = c(0, 0, 0, 0.3, 0.3, 0.3, 1, 1, 1),
    conc = c(1, 2, 3, 6, 9, 60, 5, 10, 15)
  )
  d_mid_noisy <- d_mid_exact
  d_mid_noisy$time[6] <- 0.1 + 0.2
  ds_mid <- data.frame(
    id = rep(1:9, each = 2),
    time = rep(c(0, 0.3), times = 9),
    dose = 1
  )
  iv_mid <- data.frame(
    start = 0, end = 1,
    cmax = TRUE, auclast = TRUE, sparse_auclast = TRUE
  )
  res_mid_exact <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_mid_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_mid, dose ~ time | id),
    intervals = iv_mid,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  res_mid_noisy <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_mid_noisy, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_mid, dose ~ time | id),
    intervals = iv_mid,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_mid_noisy$PPTESTCD, res_mid_exact$PPTESTCD)
  expect_equal(res_mid_noisy$PPORRES, res_mid_exact$PPORRES, tolerance = 1e-12)
  expect_equal(
    res_mid_noisy$PPORRES[res_mid_noisy$PPTESTCD == "cmax"],
    25
  )

  # Noise at a middle infusion end (start 0.1, duration 0.2 -> end 0.1 + 0.2
  # inside [0, 4]) pools all replicates at the infusion end and matches exact
  d_eoi_exact <- data.frame(
    id = 1:15,
    time = c(
      rep(0.1, 3),
      rep(0.1 + 0.2, 3),
      rep(1, 3),
      rep(2, 3),
      rep(4, 3)
    ),
    conc = c(
      1, 2, 3,
      90, 100, 110,
      54, 60, 66,
      32, 36, 40,
      11, 13, 15
    )
  )
  d_eoi_noisy <- d_eoi_exact
  d_eoi_noisy$time[4:5] <- 0.3
  ds_eoi <- data.frame(
    id = 1:15, time = 0.1, dose = 100, duration = 0.2, route = "intravascular"
  )
  iv_eoi <- data.frame(
    start = 0.1, end = 4,
    ceoi = TRUE, cmax = TRUE, half.life = TRUE, sparse_auclast = TRUE
  )
  res_eoi_exact <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_eoi_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_eoi, dose ~ time | id, route = "route", duration = "duration"),
    intervals = iv_eoi,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  res_eoi_noisy <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_eoi_noisy, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_eoi, dose ~ time | id, route = "route", duration = "duration"),
    intervals = iv_eoi,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_eoi_noisy$PPTESTCD, res_eoi_exact$PPTESTCD)
  expect_equal(res_eoi_noisy$PPORRES, res_eoi_exact$PPORRES, tolerance = 1e-12)
  expect_equal(res_eoi_noisy$PPORRES[res_eoi_noisy$PPTESTCD == "ceoi"], 100)

  # Spanning infusion ending at interval start (0.1 + 0.2 vs start = 0.3)
  # produces one target at 0.3 so all three replicates pool at start
  d_span <- data.frame(
    id = 1:9,
    time = c(0.3, 0.3, 0.1 + 0.2, 1, 1, 1, 2, 2, 2),
    conc = c(6, 9, 60, 10, 20, 30, 1, 2, 3)
  )
  d_span_exact <- d_span
  d_span_exact$time[3] <- 0.3
  ds_span <- data.frame(
    id = 1:9, time = 0.1, dose = 100, duration = 0.2, route = "intravascular"
  )
  iv_span <- data.frame(
    start = 0.3, end = 2,
    cstart = TRUE, cmax = TRUE, sparse_auclast = TRUE
  )
  res_span_exact <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_span_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_span, dose ~ time | id, route = "route", duration = "duration"),
    intervals = iv_span,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  res_span_noisy <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_span, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_span, dose ~ time | id, route = "route", duration = "duration"),
    intervals = iv_span,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_span_noisy$PPTESTCD, res_span_exact$PPTESTCD)
  expect_equal(res_span_noisy$PPORRES, res_span_exact$PPORRES, tolerance = 1e-12)

  # Within one sparse subject, exact match wins while another subject snaps
  d_within <- data.frame(
    id = c(1, 1, 1, 2, 2, 2, 3, 3, 3),
    time = c(0, 0.3, 0.3 + 1e-9, 0, 0.1 + 0.2, 0.15, 0, 0.15, 0.3),
    conc = c(1, 6, 999, 2, 60, 20, 3, 10, 9)
  )
  res_within <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_within, conc ~ time | id, sparse = TRUE),
    intervals = data.frame(start = 0, end = 0.3, cmax = TRUE, sparse_auclast = TRUE),
    options = list(progress = FALSE, auc.method = "linear")
  )))
  # Subject 1's 0.3 + 1e-9 stays outside [0, 0.3]; subject 2's 0.1 + 0.2 snaps
  # to 0.3 and pools with subjects 1 and 3 (mean(6, 60, 9) = 25).
  expect_equal(res_within$PPORRES[res_within$PPTESTCD == "cmax"], 25)

  # Sparse frac_unbound check snaps per subject at boundary
  d_fu <- d_end_noisy
  d_fu$fu <- c(rep(0.5, 8), NA_real_)
  expect_error(
    pk.nca(PKNCAdata(
      PKNCAconc(d_fu, conc ~ time | id, sparse = TRUE, frac_unbound = "fu"),
      PKNCAdose(ds_end, dose ~ time | id),
      intervals = iv_end,
      options = list(progress = FALSE)
    )),
    class = "pknca_error_frac_unbound_mixed_na"
  )

  # Direct pk.nca.interval() sparse call snaps per subject
  iv_direct <- check.interval.specification(
    data.frame(start = 0, end = 0.3, sparse_auclast = TRUE)
  )
  res_direct_exact <- pk.nca.interval(
    conc = c(2, 20, 25),
    time = c(0, 0.15, 0.3),
    volume = NULL, duration.conc = NULL,
    dose = 1, time.dose = 0, duration.dose = 0, route = "extravascular",
    conc.sparse = d_end_exact$conc,
    time.sparse = d_end_exact$time,
    subject = d_end_exact$id,
    interval = iv_direct
  )
  res_direct_noisy <- pk.nca.interval(
    conc = c(2, 20, 25),
    time = c(0, 0.15, 0.3),
    volume = NULL, duration.conc = NULL,
    dose = 1, time.dose = 0, duration.dose = 0, route = "extravascular",
    conc.sparse = d_end_noisy$conc,
    time.sparse = d_end_noisy$time,
    subject = d_end_noisy$id,
    interval = iv_direct
  )
  expect_equal(res_direct_noisy$PPORRES, res_direct_exact$PPORRES, tolerance = 1e-12)
})

test_that("pk.nca leaves a second distinct sample outside the interval when an exact match exists", {
  # At 1e5, time_tolerance(1e5) ~ 0.00149 so 1e5 - 0.001 is within time_same()
  # of start = 1e5.  Because 1e5 itself is present, the exact match wins and
  # 1e5 - 0.001 keeps its own time outside [1e5, 1e5 + 4].
  d_dense <- data.frame(
    ID = 1,
    time = 1e5 + c(-0.001, 0, 1, 2, 4),
    conc = c(99, 10, 8, 5, 2)
  )
  res_dense <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_dense, conc ~ time | ID),
    intervals = data.frame(
      start = 1e5, end = 1e5 + 4,
      count.conc = TRUE, cstart = TRUE, cmax = TRUE
    ),
    options = list(progress = FALSE)
  )))
  vals_dense <- stats::setNames(res_dense$PPORRES, res_dense$PPTESTCD)
  expect_equal(vals_dense[["count.conc"]], 4)
  expect_equal(vals_dense[["cstart"]], 10)
  expect_equal(vals_dense[["cmax"]], 10)

  # Same rule within one subject in sparse data
  d_sparse <- data.frame(
    id = c(rep(1, 5), rep(2, 4)),
    time = c(1e5 + c(-0.001, 0, 1, 2, 4), 1e5 + c(0, 1, 2, 4)),
    conc = c(99, 10, 8, 5, 2, 12, 10, 7, 4)
  )
  res_sparse <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE),
    intervals = data.frame(
      start = 1e5, end = 1e5 + 4,
      count.conc = TRUE, cstart = TRUE, cmax = TRUE
    ),
    options = list(progress = FALSE)
  )))
  vals_sparse <- stats::setNames(res_sparse$PPORRES, res_sparse$PPTESTCD)
  expect_equal(vals_sparse[["count.conc"]], 4)
  expect_equal(vals_sparse[["cstart"]], 11)
  expect_equal(vals_sparse[["cmax"]], 11)
})

test_that("pk.nca boundary and dose snapping works for POSIXct date-times and end = Inf", {
  # Numeric end = Inf with start and infusion-end rounding (dense)
  d_inf_ref <- data.frame(
    ID = 1,
    time = c(0, 0.2, 1, 2, 4),
    conc = c(10, 100, 60, 36, 12.96)
  )
  ds_inf_ref <- data.frame(
    ID = 1, time = 0, dose = 100, duration = 0.2, route = "intravascular"
  )
  iv_inf_ref <- data.frame(
    start = 0, end = Inf,
    cstart = TRUE, ceoi = TRUE, auclast = TRUE, half.life = TRUE
  )
  res_inf_ref <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_inf_ref, conc ~ time | ID),
    PKNCAdose(ds_inf_ref, dose ~ time | ID, route = "route", duration = "duration"),
    intervals = iv_inf_ref,
    options = list(progress = FALSE)
  )))

  d_inf_03 <- data.frame(
    ID = 1,
    time = c(0.1 + 0.2, 0.3 + 0.2, 1.3, 2.3, 4.3),
    conc = d_inf_ref$conc
  )
  ds_inf_03 <- data.frame(
    ID = 1, time = 0.1 + 0.2, dose = 100, duration = 0.2, route = "intravascular"
  )
  iv_inf_03 <- iv_inf_ref
  iv_inf_03$start <- 0.3
  res_inf_03 <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_inf_03, conc ~ time | ID),
    PKNCAdose(ds_inf_03, dose ~ time | ID, route = "route", duration = "duration"),
    intervals = iv_inf_03,
    options = list(progress = FALSE)
  )))
  expect_identical(res_inf_03$PPTESTCD, res_inf_ref$PPTESTCD)
  expect_equal(res_inf_03$PPORRES, res_inf_ref$PPORRES, tolerance = 1e-12)
  expect_equal(res_inf_03$PPORRES[res_inf_03$PPTESTCD == "ceoi"], 100)
  expect_equal(res_inf_03$PPORRES[res_inf_03$PPTESTCD == "lambda.z.n.points"], 3)

  # Numeric end = Inf with sparse per-subject noise at start and middle dose
  d_sp_inf_exact <- data.frame(
    id = 1:12,
    time = c(
      0.3, 0.3, 0.3,
      0.6, 0.6, 0.6,
      1.3, 1.3, 1.3,
      2.3, 2.3, 2.3
    ),
    conc = c(6, 9, 60, 10, 20, 30, 8, 12, 16, 2, 4, 6)
  )
  d_sp_inf_noisy <- d_sp_inf_exact
  d_sp_inf_noisy$time[3] <- 0.1 + 0.2
  d_sp_inf_noisy$time[6] <- 0.2 + 0.4
  ds_sp_inf <- data.frame(
    id = rep(1:12, each = 2),
    time = rep(c(0.3, 0.6), times = 12),
    dose = 1
  )
  iv_sp_inf <- data.frame(
    start = 0.3, end = Inf,
    cstart = TRUE, cmax = TRUE, auclast = TRUE, sparse_auclast = TRUE
  )
  res_sp_inf_exact <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_inf_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_sp_inf, dose ~ time | id),
    intervals = iv_sp_inf,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  res_sp_inf_noisy <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_inf_noisy, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_sp_inf, dose ~ time | id),
    intervals = iv_sp_inf,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_sp_inf_noisy$PPTESTCD, res_sp_inf_exact$PPTESTCD)
  expect_equal(res_sp_inf_noisy$PPORRES, res_sp_inf_exact$PPORRES, tolerance = 1e-12)

  # POSIXct date-times (dense): infusion at t0 + 6 min with 12 min duration
  # converts to hours 0.1 + 0.2 != 0.3 (the 18 min sample).  Both finite end
  # and POSIXct Inf end must match the exact numeric profile.
  t0 <- as.POSIXct("2026-01-01 08:00:00", tz = "UTC")
  d_dt <- data.frame(
    ID = 1,
    time = t0 + c(0, 6 * 60, 18 * 60, 66 * 60, 126 * 60, 246 * 60),
    conc = c(0, 10, 100, 60, 36, 12.96)
  )
  ds_dt <- data.frame(
    ID = 1,
    time = c(t0, t0 + 6 * 60),
    dose = c(100, 100),
    duration = as.difftime(c(0, 12), units = "mins"),
    route = c("intravascular", "intravascular")
  )
  res_dt_inf <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_dt, conc ~ time | ID),
    PKNCAdose(ds_dt, dose ~ time | ID, route = "route", duration = "duration"),
    intervals = data.frame(
      start = t0 + 6 * 60,
      end = as.POSIXct(Inf, origin = "1970-01-01", tz = "UTC"),
      cstart = TRUE, ceoi = TRUE, auclast = TRUE, half.life = TRUE
    ),
    options = list(progress = FALSE)
  )))
  expect_identical(res_dt_inf$PPTESTCD, res_inf_ref$PPTESTCD)
  expect_equal(res_dt_inf$PPORRES, res_inf_ref$PPORRES, tolerance = 1e-12)

  res_dt_fin <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_dt, conc ~ time | ID),
    PKNCAdose(ds_dt, dose ~ time | ID, route = "route", duration = "duration"),
    intervals = data.frame(
      start = t0 + 6 * 60,
      end = t0 + 18 * 60,
      cstart = TRUE, ceoi = TRUE, ctrough = TRUE
    ),
    options = list(progress = FALSE)
  )))
  vals_dt_fin <- stats::setNames(res_dt_fin$PPORRES, res_dt_fin$PPTESTCD)
  expect_equal(vals_dt_fin[["cstart"]], 10)
  expect_equal(vals_dt_fin[["ceoi"]], 100)
  expect_equal(vals_dt_fin[["ctrough"]], 100)

  # POSIXct date-times (sparse): sub-second jitter on one subject at the
  # interval end snaps within that subject and matches exact POSIXct times
  d_sp_dt_exact <- data.frame(
    id = 1:9,
    time = t0 + c(0, 0, 0, 540, 540, 540, 1080, 1080, 1080),
    conc = c(1, 2, 3, 10, 20, 30, 6, 9, 60)
  )
  d_sp_dt_noisy <- d_sp_dt_exact
  d_sp_dt_noisy$time[9] <- t0 + 1080 + 1e-6
  ds_sp_dt <- data.frame(id = 1:9, time = t0, dose = 1)
  iv_sp_dt <- data.frame(
    start = t0,
    end = t0 + 1080,
    cmax = TRUE, sparse_auclast = TRUE
  )
  res_sp_dt_exact <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_dt_exact, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_sp_dt, dose ~ time | id),
    intervals = iv_sp_dt,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  res_sp_dt_noisy <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_dt_noisy, conc ~ time | id, sparse = TRUE),
    PKNCAdose(ds_sp_dt, dose ~ time | id),
    intervals = iv_sp_dt,
    options = list(progress = FALSE, auc.method = "linear")
  )))
  expect_identical(res_sp_dt_noisy$PPTESTCD, res_sp_dt_exact$PPTESTCD)
  expect_equal(res_sp_dt_noisy$PPORRES, res_sp_dt_exact$PPORRES, tolerance = 1e-12)
  expect_equal(res_sp_dt_noisy$PPORRES[res_sp_dt_noisy$PPTESTCD == "cmax"], 25)
  expect_equal(
    res_sp_dt_noisy$PPORRES[res_sp_dt_noisy$PPTESTCD == "sparse_auclast"],
    5.025,
    tolerance = 1e-12
  )
})

test_that("pk.nca() and pk_nca_run() match with and without units when no results are produced (dense)", {
  d_conc_excl <- data.frame(
    trt = "A",
    ID = c(1, 1, 1),
    time = c(0, 1, 2),
    conc = c(0, 10, 5),
    excl = c("bad", "bad", "bad")
  )
  d_int <- data.frame(start = 0, end = 24, cmax = TRUE, auclast = TRUE)

  o_conc_no_u <- suppressWarnings(
    PKNCAconc(d_conc_excl, conc ~ time | trt + ID, exclude = "excl")
  )
  o_conc_u <- suppressWarnings(
    PKNCAconc(
      d_conc_excl,
      conc ~ time | trt + ID,
      exclude = "excl",
      concu = "ng/mL",
      timeu = "hr"
    )
  )
  o_data_no_u <- PKNCAdata(o_conc_no_u, intervals = d_int)
  o_data_u <- PKNCAdata(o_conc_u, intervals = d_int)

  run_no_u <- capture_warning_cnds_and_error(pk.nca(o_data_no_u))
  run_u <- capture_warning_cnds_and_error(pk.nca(o_data_u))
  expect_s3_class(run_no_u$error, "pknca_error_no_results")
  expect_s3_class(run_u$error, "pknca_error_no_results")
  expect_identical(conditionMessage(run_u$error), conditionMessage(run_no_u$error))
  expect_identical(
    vapply(run_u$warnings, conditionMessage, character(1)),
    vapply(run_no_u$warnings, conditionMessage, character(1))
  )
  expect_s3_class(run_u$warnings[[1L]], "pknca_warning_no_results")

  # pk_nca_run() returns structured 0-row PKNCAresults with and without units
  expect_warning(
    res_no_u <- pk_nca_run(o_data_no_u),
    class = "pknca_warning_no_results"
  )
  expect_warning(
    res_u <- pk_nca_run(o_data_u),
    class = "pknca_warning_no_results"
  )
  expect_identical(nrow(res_no_u$result), 0L)
  expect_identical(nrow(res_u$result), 0L)
  expect_identical(
    names(res_no_u$result),
    c("trt", "ID", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude")
  )
  expect_identical(
    names(res_u$result),
    c("trt", "ID", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude", "PPORRESU")
  )
  expect_identical(res_u$result[, names(res_no_u$result), drop = FALSE], res_no_u$result)

  # Preferred units (conversion_factor) add PPSTRESU and PPSTRES on 0 rows
  u_conv <- pknca_units_table(
    concu = "ng/mL",
    timeu = "hr",
    conversions = data.frame(
      PPORRESU = "ng/mL",
      PPSTRESU = "ug/L",
      conversion_factor = 1
    )
  )
  o_data_pref <- PKNCAdata(o_conc_no_u, intervals = d_int, units = u_conv)
  expect_warning(
    res_pref <- pk_nca_run(o_data_pref),
    class = "pknca_warning_no_results"
  )
  expect_identical(nrow(res_pref$result), 0L)
  expect_identical(
    names(res_pref$result),
    c(
      "trt", "ID", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH",
      "exclude", "PPORRESU", "PPSTRESU", "PPSTRES"
    )
  )
  expect_identical(res_pref$result$PPSTRES, numeric(0))

  # No concentration data in interval window (with per-group units column)
  d_conc_out <- data.frame(
    analyte = c("A", "A", "B", "B"),
    ID = c(1, 1, 1, 1),
    time = c(10, 12, 10, 12),
    conc = c(5, 2, 8, 4),
    cu = c("ng/mL", "ng/mL", "ug/mL", "ug/mL")
  )
  d_int_out <- data.frame(start = 0, end = 5, cmax = TRUE)
  o_out_no_u <- PKNCAdata(
    PKNCAconc(d_conc_out, conc ~ time | ID / analyte),
    intervals = d_int_out
  )
  o_out_u <- PKNCAdata(
    PKNCAconc(d_conc_out, conc ~ time | ID / analyte, concu = "cu", timeu = "hr"),
    intervals = d_int_out,
    options = list(auto_convert_units = FALSE)
  )
  out_no_u <- capture_warning_cnds_and_error(pk.nca(o_out_no_u))
  out_u <- capture_warning_cnds_and_error(pk.nca(o_out_u))
  expect_s3_class(out_no_u$error, "pknca_error_no_results")
  expect_s3_class(out_u$error, "pknca_error_no_results")
  expect_identical(conditionMessage(out_u$error), conditionMessage(out_no_u$error))
  expect_identical(
    vapply(out_u$warnings, conditionMessage, character(1)),
    vapply(out_no_u$warnings, conditionMessage, character(1))
  )

  # Zero-row intervals in pk_nca_run() with dose-only group column,
  # keep_interval_cols, and frac_unbound
  d_fu <- data.frame(ID = 1, time = c(0, 1), conc = c(0, 5), fu = 0.5)
  d_dose_grp <- data.frame(ID = 1, trt = "A", time = 0, dose = 100)
  d_int_keep <- data.frame(start = 0, end = 24, cmax = TRUE, tag = "k")
  o_fu_data <- PKNCAdata(
    PKNCAconc(d_fu, conc ~ time | ID, frac_unbound = "fu", concu = "ng/mL", timeu = "hr"),
    PKNCAdose(d_dose_grp, dose ~ time | trt + ID, doseu = "mg"),
    intervals = d_int_keep,
    options = list(keep_interval_cols = "tag", auto_convert_units = FALSE)
  )
  o_fu_data$intervals <- o_fu_data$intervals[0L, , drop = FALSE]
  expect_warning(
    res_zero_int <- pk_nca_run(o_fu_data),
    class = "pknca_warning_no_intervals"
  )
  expect_identical(nrow(res_zero_int$result), 0L)
  expect_identical(
    names(res_zero_int$result),
    c(
      "frac_unbound", "ID", "trt", "start", "end", "tag",
      "PPTESTCD", "PPORRES", "PPANMETH", "exclude", "PPORRESU"
    )
  )
})

test_that("pk.nca() and pk_nca_run() match with and without units when no results are produced (sparse)", {
  d_sp_excl <- data.frame(
    trt = "A",
    ID = c(1, 2, 3, 4),
    time = c(0, 0, 1, 1),
    conc = c(0, 0, 10, 12),
    excl = "bad"
  )
  d_sp_int <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE)
  o_sp_no_u <- PKNCAdata(
    suppressWarnings(
      PKNCAconc(d_sp_excl, conc ~ time | trt + ID, sparse = TRUE, exclude = "excl")
    ),
    intervals = d_sp_int
  )
  o_sp_u <- PKNCAdata(
    suppressWarnings(
      PKNCAconc(
        d_sp_excl,
        conc ~ time | trt + ID,
        sparse = TRUE,
        exclude = "excl",
        concu = "ng/mL",
        timeu = "hr"
      )
    ),
    intervals = d_sp_int
  )

  sp_no_u <- suppressMessages(capture_warning_cnds_and_error(pk.nca(o_sp_no_u)))
  sp_u <- suppressMessages(capture_warning_cnds_and_error(pk.nca(o_sp_u)))
  expect_s3_class(sp_no_u$error, "pknca_error_no_results")
  expect_s3_class(sp_u$error, "pknca_error_no_results")
  expect_identical(conditionMessage(sp_u$error), conditionMessage(sp_no_u$error))
  expect_identical(
    vapply(sp_u$warnings, conditionMessage, character(1)),
    vapply(sp_no_u$warnings, conditionMessage, character(1))
  )

  res_sp_no_u <- suppressWarnings(suppressMessages(pk_nca_run(o_sp_no_u)))
  res_sp_u <- suppressWarnings(suppressMessages(pk_nca_run(o_sp_u)))
  expect_identical(nrow(res_sp_no_u$result), 0L)
  expect_identical(nrow(res_sp_u$result), 0L)
  expect_identical(
    names(res_sp_no_u$result),
    c("trt", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude")
  )
  expect_identical(
    names(res_sp_u$result),
    c("trt", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude", "PPORRESU")
  )
  expect_identical(res_sp_u$result[, names(res_sp_no_u$result), drop = FALSE], res_sp_no_u$result)

  # Sparse data with subject only and doses carrying subject drop ID from result
  d_sp_id <- data.frame(
    ID = c(1, 2, 3, 4),
    time = c(10, 10, 12, 12),
    conc = c(5, 6, 2, 3)
  )
  d_sp_dose <- data.frame(ID = 1:4, time = 0, dose = 100)
  o_sp_id_u <- PKNCAdata(
    PKNCAconc(d_sp_id, conc ~ time | ID, sparse = TRUE, concu = "ng/mL", timeu = "hr"),
    PKNCAdose(d_sp_dose, dose ~ time | ID, doseu = "mg"),
    intervals = data.frame(start = 0, end = 5, auclast = TRUE),
    options = list(auto_convert_units = FALSE)
  )
  res_sp_id <- suppressWarnings(suppressMessages(pk_nca_run(o_sp_id_u)))
  expect_identical(nrow(res_sp_id$result), 0L)
  expect_identical(
    names(res_sp_id$result),
    c("start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude", "PPORRESU")
  )
})

test_that("get_halflife_points() and get_halflife_fit() match with and without units on empty intervals", {
  d_hl <- data.frame(ID = c(1, 1), time = c(10, 12), conc = c(5, 2))
  d_hl_int <- data.frame(start = 0, end = 5, half.life = TRUE)
  o_hl_no_u <- PKNCAdata(PKNCAconc(d_hl, conc ~ time | ID), intervals = d_hl_int)
  o_hl_u <- PKNCAdata(
    PKNCAconc(d_hl, conc ~ time | ID, concu = "ng/mL", timeu = "hr"),
    intervals = d_hl_int
  )

  expect_warning(
    pts_no_u <- get_halflife_points(o_hl_no_u),
    class = "pknca_warning_no_data_for_interval"
  )
  expect_warning(
    pts_u <- get_halflife_points(o_hl_u),
    class = "pknca_warning_no_data_for_interval"
  )
  expect_identical(pts_no_u, c(NA, NA))
  expect_identical(pts_u, c(NA, NA))

  expect_warning(
    fit_no_u <- get_halflife_fit(o_hl_no_u),
    class = "pknca_warning_no_data_for_interval"
  )
  expect_warning(
    fit_u <- get_halflife_fit(o_hl_u),
    class = "pknca_warning_no_data_for_interval"
  )
  expect_identical(fit_u, fit_no_u)
  expect_identical(nrow(fit_u), 0L)
  expect_identical(
    names(fit_u),
    c("ID", "start", "end", "intercept", "slope", "time_first", "time_last")
  )
})

test_that("empty results match non-empty group column types across conc, dose, and intervals", {
  d_int <- data.frame(start = 0, end = 5, cmax = TRUE)

  # Factor in conc, character in dose -> character in both non-empty and empty
  d_conc_ne <- data.frame(
    trt = factor("A", levels = c("A", "B")),
    ID = c(1L, 1L, 1L),
    time = c(0, 1, 2),
    conc = c(0, 5, 2)
  )
  d_conc_em <- data.frame(
    trt = factor("A", levels = c("A", "B")),
    ID = c(1L, 1L),
    time = c(10, 12),
    conc = c(5, 2)
  )
  d_dose_chr <- data.frame(
    trt = "A",
    ID = 1,
    time = 0,
    dose = 100,
    stringsAsFactors = FALSE
  )

  r_ne <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_ne, conc ~ time | trt + ID, concu = "ng/mL", timeu = "h"),
    PKNCAdose(d_dose_chr, dose ~ time | trt + ID, doseu = "mg"),
    intervals = d_int
  ))
  r_em <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_conc_em, conc ~ time | trt + ID, concu = "ng/mL", timeu = "h"),
    PKNCAdose(d_dose_chr, dose ~ time | trt + ID, doseu = "mg"),
    intervals = d_int
  )))
  expect_identical(r_em$result, r_ne$result[0L, , drop = FALSE])
  expect_identical(r_em$result$trt, character(0))
  expect_identical(r_em$result$ID, numeric(0))

  # Reverse: character in conc, factor in dose -> character in both
  d_conc_chr_ne <- d_conc_ne
  d_conc_chr_ne$trt <- as.character(d_conc_chr_ne$trt)
  d_conc_chr_em <- d_conc_em
  d_conc_chr_em$trt <- as.character(d_conc_chr_em$trt)
  d_dose_fac <- d_dose_chr
  d_dose_fac$trt <- factor("A", levels = c("A", "B"))
  r_rev_ne <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_chr_ne, conc ~ time | trt + ID),
    PKNCAdose(d_dose_fac, dose ~ time | trt + ID),
    intervals = d_int
  ))
  r_rev_em <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_conc_chr_em, conc ~ time | trt + ID),
    PKNCAdose(d_dose_fac, dose ~ time | trt + ID),
    intervals = d_int
  )))
  expect_identical(r_rev_em$result, r_rev_ne$result[0L, , drop = FALSE])
  expect_identical(r_rev_em$result$trt, character(0))

  # Two factors with different levels unify identically
  d_dose_fac2 <- d_dose_chr
  d_dose_fac2$trt <- factor("A", levels = c("A", "C"))
  r_fac_ne <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_ne, conc ~ time | trt + ID),
    PKNCAdose(d_dose_fac2, dose ~ time | trt + ID),
    intervals = d_int
  ))
  r_fac_em <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_conc_em, conc ~ time | trt + ID),
    PKNCAdose(d_dose_fac2, dose ~ time | trt + ID),
    intervals = d_int
  )))
  expect_identical(r_fac_em$result, r_fac_ne$result[0L, , drop = FALSE])
  expect_identical(levels(r_fac_em$result$trt), c("A", "B", "C"))

  # Factor in conc, no dose, character in intervals -> character in both
  d_int_chr <- data.frame(
    trt = "A", start = 0, end = 5, cmax = TRUE, stringsAsFactors = FALSE
  )
  r_int_ne <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_ne, conc ~ time | trt + ID),
    intervals = d_int_chr
  ))
  r_int_em <- suppressWarnings(pk_nca_run(PKNCAdata(
    PKNCAconc(d_conc_em, conc ~ time | trt + ID),
    intervals = d_int_chr
  )))
  expect_identical(r_int_em$result, r_int_ne$result[0L, , drop = FALSE])
  expect_identical(r_int_em$result$trt, character(0))

  # Sparse data: factor in conc, character in dose -> character in both
  d_sp_ne <- data.frame(
    trt = factor("A", levels = c("A", "B")),
    ID = c(1, 2, 3, 4),
    time = c(0, 0, 1, 1),
    conc = c(0, 0, 5, 6)
  )
  d_sp_em <- d_sp_ne
  d_sp_em$time <- d_sp_em$time + 10
  d_sp_dose <- data.frame(
    trt = "A", ID = 1:4, time = 0, dose = 100, stringsAsFactors = FALSE
  )
  r_sp_ne <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_ne, conc ~ time | trt + ID, sparse = TRUE),
    PKNCAdose(d_sp_dose, dose ~ time | trt + ID),
    intervals = d_int
  )))
  r_sp_em <- suppressWarnings(suppressMessages(pk_nca_run(PKNCAdata(
    PKNCAconc(d_sp_em, conc ~ time | trt + ID, sparse = TRUE),
    PKNCAdose(d_sp_dose, dose ~ time | trt + ID),
    intervals = d_int
  ))))
  expect_identical(r_sp_em$result, r_sp_ne$result[0L, , drop = FALSE])
  expect_identical(r_sp_em$result$trt, character(0))

  # Degenerate: ungrouped conc with no dose, and ungrouped conc with grouped dose
  d_nogrp <- data.frame(time = c(10, 12), conc = c(5, 2))
  o_nogrp <- PKNCAdata(PKNCAconc(d_nogrp, conc ~ time), intervals = d_int)
  r_nogrp <- suppressWarnings(pk_nca_run(o_nogrp))
  expect_identical(nrow(r_nogrp$result), 0L)
  expect_identical(
    names(r_nogrp$result),
    c("start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude")
  )

  d_dose_only_grp <- data.frame(trt = "A", time = 0, dose = 100)
  o_dose_only <- PKNCAdata(
    PKNCAconc(d_nogrp, conc ~ time),
    PKNCAdose(d_dose_only_grp, dose ~ time | trt),
    intervals = d_int
  )
  r_dose_only <- suppressWarnings(pk_nca_run(o_dose_only))
  expect_identical(nrow(r_dose_only$result), 0L)
  expect_identical(
    names(r_dose_only$result),
    c("trt", "start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude")
  )
})

pknca_test_wrap_cav <- function(auc, start, end) {
  pk.calc.cav(auc, start, end)
}

pknca_test_wrap_cav_shifted <- function(auc, start, end) {
  as.numeric(pk.calc.cav(auc, start, end)) + 1
}

test_that("pk.nca cav warning covers parameters whose FUN calls pk.calc.cav()", {
  local_interval_cols()
  wrap_name <- "pknca_test_wrap_cav_"
  shifted_name <- "pknca_test_wrap_cav_shifted_"
  local_global_fun(wrap_name, pknca_test_wrap_cav)
  local_global_fun(shifted_name, pknca_test_wrap_cav_shifted)

  add.interval.col(
    "my.cav2",
    FUN = wrap_name,
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "My Cav2",
    desc = "Wrapped cav",
    formalsmap = list(auc = "auclast"),
    depends = "auclast"
  )
  add.interval.col(
    "my.cav.shifted",
    FUN = shifted_name,
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "My Cav Shifted",
    desc = "Wrapped cav with altered return value",
    formalsmap = list(auc = "auclast"),
    depends = "auclast"
  )

  times <- c(0, 1, 2, 4, 8)
  d_conc <- data.frame(
    subject = rep(1:2, each = length(times)),
    time = rep(times, 2L),
    conc = rep(c(10, 8, 5, 2, 1), 2L)
  )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 100)

  # Wrapped cav alone emits one warning across both subjects.
  o_wrap <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, my.cav2 = TRUE),
    options = list(progress = FALSE)
  )
  run_wrap <- capture_warning_cnds(pk.nca(o_wrap))
  warns_wrap <- Filter(is_cav_inf_warning, run_wrap$warnings)
  expect_length(warns_wrap, 1L)
  expect_equal(conditionMessage(warns_wrap[[1L]]), cav_inf_run_msg)
  df_wrap <- as.data.frame(run_wrap$value)
  rows_wrap <- df_wrap[df_wrap$PPTESTCD == "my.cav2", , drop = FALSE]
  expect_equal(rows_wrap$PPORRES, c(0, 0))
  expect_equal(rows_wrap$exclude, rep("The interval has no finite end", 2L))

  # Wrapped cav alongside built-in cav.last still emits one warning.
  o_both <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(
        start = 0,
        end = Inf,
        cav.last = TRUE,
        my.cav2 = TRUE
      ),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_both <- capture_warning_cnds(pk.nca(o_both))
  warns_both <- Filter(is_cav_inf_warning, run_both$warnings)
  expect_length(warns_both, 1L)
  expect_equal(conditionMessage(warns_both[[1L]]), cav_inf_run_msg)

  # Subject 1 requests my.cav2 and subject 2 requests ctrough: one warning.
  o_ctrough <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      PKNCAdose(d_dose, dose ~ time | subject),
      intervals = data.frame(
        subject = 1:2,
        start = 0,
        end = Inf,
        my.cav2 = c(TRUE, FALSE),
        ctrough = c(FALSE, TRUE)
      ),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_ctrough <- capture_warning_cnds(pk.nca(o_ctrough))
  warns_ctrough <- Filter(is_cav_inf_warning, run_ctrough$warnings)
  expect_length(warns_ctrough, 1L)
  expect_equal(conditionMessage(warns_ctrough[[1L]]), cav_inf_run_msg)

  # Even when the wrapper alters the value and drops the exclude attribute,
  # the muffled warning still triggers one run-level warning.
  o_shifted <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, my.cav.shifted = TRUE),
    options = list(progress = FALSE)
  )
  run_shifted <- capture_warning_cnds(pk.nca(o_shifted))
  warns_shifted <- Filter(is_cav_inf_warning, run_shifted$warnings)
  expect_length(warns_shifted, 1L)
  expect_equal(conditionMessage(warns_shifted[[1L]]), cav_inf_run_msg)
  df_shifted <- as.data.frame(run_shifted$value)
  rows_shifted <-
    df_shifted[df_shifted$PPTESTCD == "my.cav.shifted", , drop = FALSE]
  expect_equal(rows_shifted$PPORRES, c(1, 1))
  expect_true(all(is.na(rows_shifted$exclude)))

  # Wrapped cav with frac_unbound emits one warning across total and unbound.
  d_fu <- d_conc
  d_fu$fu <- 0.5
  o_fu <- PKNCAdata(
    PKNCAconc(d_fu, conc ~ time | subject, frac_unbound = "fu"),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = data.frame(start = 0, end = Inf, my.cav2 = TRUE),
    options = list(progress = FALSE)
  )
  run_fu <- capture_warning_cnds(pk.nca(o_fu))
  warns_fu <- Filter(is_cav_inf_warning, run_fu$warnings)
  expect_length(warns_fu, 1L)
  expect_equal(conditionMessage(warns_fu[[1L]]), cav_inf_run_msg)
})

test_that("pk.nca cav warning is once for multi-interval, analytes, keep_interval_cols, units, and sparse runs", {
  times <- c(0, 1, 2, 4, 8)
  d_conc3 <- data.frame(
    subject = rep(1:3, each = length(times)),
    time = rep(times, 3L),
    conc = rep(c(10, 8, 5, 2, 1), 3L)
  )
  d_dose3 <- data.frame(subject = 1:3, time = 0, dose = 100)

  # Several infinite intervals per subject: one warning, all 6 rows have 0 and
  # the exclusion reason.
  o_multi <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc3, conc ~ time | subject),
      PKNCAdose(d_dose3, dose ~ time | subject),
      intervals = data.frame(
        start = c(0, 2),
        end = c(Inf, Inf),
        cav.last = TRUE
      ),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_multi <- capture_warning_cnds(pk.nca(o_multi))
  warns_multi <- Filter(is_cav_inf_warning, run_multi$warnings)
  expect_length(warns_multi, 1L)
  expect_equal(conditionMessage(warns_multi[[1L]]), cav_inf_run_msg)
  df_multi <- as.data.frame(run_multi$value)
  rows_multi <- df_multi[df_multi$PPTESTCD == "cav.last", , drop = FALSE]
  expect_equal(nrow(rows_multi), 6L)
  expect_equal(rows_multi$PPORRES, rep(0, 6L))
  expect_equal(rows_multi$exclude, rep("The interval has no finite end", 6L))

  # Multiple analytes across subjects: one warning, every analyte row keeps 0
  # and the exclusion reason.
  d_conc2 <- d_conc3[d_conc3$subject %in% 1:2, , drop = FALSE]
  d_dose2 <- d_dose3[d_dose3$subject %in% 1:2, , drop = FALSE]
  d_analytes <- rbind(
    cbind(d_conc2, analyte = "parent"),
    cbind(
      transform(d_conc2, conc = conc * 0.5),
      analyte = "metabolite"
    )
  )
  o_analytes <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_analytes, conc ~ time | subject / analyte),
      PKNCAdose(d_dose2, dose ~ time | subject),
      intervals = data.frame(start = 0, end = Inf, cav.last = TRUE),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_analytes <- capture_warning_cnds(pk.nca(o_analytes))
  warns_analytes <- Filter(is_cav_inf_warning, run_analytes$warnings)
  expect_length(warns_analytes, 1L)
  expect_equal(conditionMessage(warns_analytes[[1L]]), cav_inf_run_msg)
  df_analytes <- as.data.frame(run_analytes$value)
  rows_analytes <-
    df_analytes[df_analytes$PPTESTCD == "cav.last", , drop = FALSE]
  expect_equal(nrow(rows_analytes), 4L)
  expect_equal(rows_analytes$PPORRES, rep(0, 4L))
  expect_equal(rows_analytes$exclude, rep("The interval has no finite end", 4L))

  # keep_interval_cols separating intervals sharing (start, end): one warning.
  o_keep <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc2, conc ~ time | subject),
      PKNCAdose(d_dose2, dose ~ time | subject),
      intervals = data.frame(
        start = c(0, 0),
        end = c(Inf, Inf),
        label = c("a", "b"),
        cav.last = TRUE
      ),
      options = list(keep_interval_cols = "label", progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_keep <- capture_warning_cnds(pk.nca(o_keep))
  warns_keep <- Filter(is_cav_inf_warning, run_keep$warnings)
  expect_length(warns_keep, 1L)
  expect_equal(conditionMessage(warns_keep[[1L]]), cav_inf_run_msg)

  # Units present: one warning, results and exclusion reasons unchanged.
  o_units <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(
        d_conc2,
        conc ~ time | subject,
        concu = "ng/mL",
        timeu = "hr"
      ),
      PKNCAdose(d_dose2, dose ~ time | subject, doseu = "mg"),
      intervals = data.frame(start = 0, end = Inf, cav.last = TRUE),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_units <- capture_warning_cnds(pk.nca(o_units))
  warns_units <- Filter(is_cav_inf_warning, run_units$warnings)
  expect_length(warns_units, 1L)
  expect_equal(conditionMessage(warns_units[[1L]]), cav_inf_run_msg)

  # Sparse data: one warning, results and exclusion reasons unchanged.
  d_sparse <- data.frame(
    subject = 1:10,
    treatment = "A",
    time = c(0, 1, 2, 4, 8, 0, 1, 2, 4, 8),
    conc = c(10, 8, 5, 2, 1, 12, 7, 6, 3, 1.5)
  )
  o_sparse <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_sparse, conc ~ time | treatment + subject, sparse = TRUE),
      intervals = data.frame(start = 0, end = Inf, cav.last = TRUE),
      options = list(progress = FALSE)
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  run_sparse <- capture_warning_cnds(pk.nca(o_sparse))
  warns_sparse <- Filter(is_cav_inf_warning, run_sparse$warnings)
  expect_length(warns_sparse, 1L)
  expect_equal(conditionMessage(warns_sparse[[1L]]), cav_inf_run_msg)
  df_sparse <- as.data.frame(run_sparse$value)
  rows_sparse <- df_sparse[df_sparse$PPTESTCD == "cav.last", , drop = FALSE]
  expect_equal(nrow(rows_sparse), 1L)
  expect_equal(rows_sparse$PPORRES, 0)
  expect_equal(rows_sparse$exclude, "The interval has no finite end")
})

test_that("pk.nca excludes post-bolus samples at interval end when times differ by rounding", {
  t_noisy <- 0.1 + 0.2
  vals <- c(0.3, t_noisy)
  conc_base <- c(100, 80, 60, 40, 95, 70, 50)
  expected_auc <- 1 / log(5 / 4) + 1 / log(4 / 3) + 2 / log(3 / 2)
  x_hl <- c(0.05, 0.1, 0.2)
  y_hl <- log(c(80, 60, 40))
  expected_hl <- -log(2) / (stats::cov(x_hl, y_hl) / stats::var(x_hl))
  expected_sparse_auc <- 13

  # All 8 combinations of sample, dose, and interval end in {0.3, 0.1 + 0.2}:
  # dense, total + unbound, and sparse (three subjects).
  for (ts in vals) {
    for (td in vals) {
      for (iv_end in vals) {
        tag <- sprintf("ts=%a td=%a end=%a", ts, td, iv_end)
        d_conc <- data.frame(
          id = 1L,
          time = c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5),
          conc = conc_base
        )
        d_dose <- data.frame(id = 1L, time = c(0, td), dose = 100)
        iv <- data.frame(
          start = 0, end = iv_end,
          cmax = TRUE, tlast = TRUE, auclast = TRUE,
          ctrough = TRUE, aucint.last = TRUE, half.life = TRUE
        )

        # 1. Dense run
        res_dense <- as.data.frame(suppressWarnings(suppressMessages(
          pk.nca(PKNCAdata(
            PKNCAconc(d_conc, conc ~ time | id),
            PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
            intervals = iv
          ))
        )))
        v_dense <- stats::setNames(res_dense$PPORRES, res_dense$PPTESTCD)
        expect_equal(v_dense[["cmax"]], 100, info = tag)
        expect_equal(v_dense[["tlast"]], 0.2, info = tag)
        expect_equal(v_dense[["auclast"]], expected_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_dense[["aucint.last"]], expected_auc, tolerance = 1e-12, info = tag)
        expect_identical(v_dense[["ctrough"]], NA_real_)
        expect_equal(v_dense[["half.life"]], expected_hl, tolerance = 1e-12, info = tag)

        # 2. Total and unbound run (fu = 0.2 at bolus makes unbound conc 19 < 20,
        # so unbound matches only because total concentration decides post-bolus)
        d_fu <- d_conc
        d_fu$fu <- c(0.5, 0.5, 0.5, 0.5, 0.2, 0.5, 0.5)
        res_fu <- as.data.frame(suppressWarnings(suppressMessages(
          pk.nca(PKNCAdata(
            PKNCAconc(d_fu, conc ~ time | id, frac_unbound = "fu"),
            PKNCAdose(d_dose, dose ~ time | id, route = "intravascular"),
            intervals = iv
          ))
        )))
        res_tot <- res_fu[res_fu$frac_unbound == "total concentration", , drop = FALSE]
        res_unb <- res_fu[res_fu$frac_unbound == "unbound concentration", , drop = FALSE]
        v_tot <- stats::setNames(res_tot$PPORRES, res_tot$PPTESTCD)
        v_unb <- stats::setNames(res_unb$PPORRES, res_unb$PPTESTCD)
        expect_equal(v_tot[["auclast"]], expected_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_tot[["aucint.last"]], expected_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_tot[["tlast"]], 0.2, info = tag)
        expect_identical(v_tot[["ctrough"]], NA_real_)
        expect_equal(v_tot[["half.life"]], expected_hl, tolerance = 1e-12, info = tag)
        expect_equal(v_unb[["auclast"]], 0.5 * expected_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_unb[["aucint.last"]], 0.5 * expected_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_unb[["tlast"]], 0.2, info = tag)
        expect_identical(v_unb[["ctrough"]], NA_real_)
        expect_equal(v_unb[["half.life"]], expected_hl, tolerance = 1e-12, info = tag)

        # 3. Sparse run (three subjects)
        d_sp <- data.frame(
          trt = "A",
          id = rep(1:3, each = 7L),
          time = rep(c(0, 0.05, 0.1, 0.2, ts, 0.4, 0.5), 3L),
          conc = c(conc_base - 1, conc_base, conc_base + 1)
        )
        d_sp_dose <- data.frame(trt = "A", time = c(0, td), dose = 100)
        iv_sp <- iv
        iv_sp$sparse_auclast <- TRUE
        res_sp <- as.data.frame(suppressWarnings(suppressMessages(
          pk.nca(PKNCAdata(
            PKNCAconc(d_sp, conc ~ time | trt + id, sparse = TRUE),
            PKNCAdose(d_sp_dose, dose ~ time | trt, route = "intravascular"),
            intervals = iv_sp
          ))
        )))
        v_sp <- stats::setNames(res_sp$PPORRES, res_sp$PPTESTCD)
        expect_equal(v_sp[["auclast"]], expected_sparse_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_sp[["aucint.last"]], expected_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_sp[["sparse_auclast"]], expected_sparse_auc, tolerance = 1e-12, info = tag)
        expect_equal(v_sp[["tlast"]], 0.2, info = tag)
        expect_identical(v_sp[["ctrough"]], NA_real_)
        expect_equal(v_sp[["half.life"]], expected_hl, tolerance = 1e-12, info = tag)
      }
    }
  }

  # Unbound interval checks exclude a post-bolus sample at rounded interval end
  # so a different NA status at the post-bolus sample does not trigger mixed-NA.
  d_fu_split <- data.frame(
    id = 1L,
    time = c(0, 0.05, 0.1, 0.2, t_noisy, 0.4, 0.5),
    conc = conc_base,
    fu = c(NA_real_, NA_real_, NA_real_, NA_real_, 0.5, 0.5, 0.5)
  )
  d_dose_split <- data.frame(id = 1L, time = c(0, 0.3), dose = 100)
  iv_split <- data.frame(
    start = c(0, t_noisy), end = c(t_noisy, 0.5),
    auclast = TRUE, tlast = TRUE
  )
  res_split <- as.data.frame(suppressWarnings(suppressMessages(
    pk.nca(PKNCAdata(
      PKNCAconc(d_fu_split, conc ~ time | id, frac_unbound = "fu"),
      PKNCAdose(d_dose_split, dose ~ time | id, route = "intravascular"),
      intervals = iv_split
    ))
  )))
  unb_split <- res_split[res_split$frac_unbound == "unbound concentration", , drop = FALSE]
  expect_equal(unique(unb_split$start), t_noisy)
  expect_equal(unique(unb_split$end), 0.5)

  # Sparse data with mixed subject timestamps (subject 1 at 0.3, subjects 2 & 3
  # at 0.1 + 0.2): each subject snaps independently and pools at the bolus.
  d_sp_mixed <- data.frame(
    trt = "A",
    id = rep(1:3, each = 7L),
    time = c(
      0, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5,
      0, 0.05, 0.1, 0.2, t_noisy, 0.4, 0.5,
      0, 0.05, 0.1, 0.2, t_noisy, 0.4, 0.5
    ),
    conc = c(conc_base - 1, conc_base, conc_base + 1)
  )
  res_sp_mixed <- as.data.frame(suppressWarnings(suppressMessages(
    pk.nca(PKNCAdata(
      PKNCAconc(d_sp_mixed, conc ~ time | trt + id, sparse = TRUE),
      PKNCAdose(
        data.frame(trt = "A", time = c(0, t_noisy), dose = 100),
        dose ~ time | trt,
        route = "intravascular"
      ),
      intervals = data.frame(
        start = 0, end = 0.3,
        auclast = TRUE, aucint.last = TRUE, sparse_auclast = TRUE,
        tlast = TRUE, ctrough = TRUE, half.life = TRUE
      )
    ))
  )))
  v_mixed <- stats::setNames(res_sp_mixed$PPORRES, res_sp_mixed$PPTESTCD)
  expect_equal(v_mixed[["auclast"]], expected_sparse_auc, tolerance = 1e-12)
  expect_equal(v_mixed[["aucint.last"]], expected_auc, tolerance = 1e-12)
  expect_equal(v_mixed[["sparse_auclast"]], expected_sparse_auc, tolerance = 1e-12)
  expect_equal(v_mixed[["tlast"]], 0.2)
  expect_identical(v_mixed[["ctrough"]], NA_real_)
  expect_equal(v_mixed[["half.life"]], expected_hl, tolerance = 1e-12)

  # Two distinct samples within tolerance: exact match wins.
  # 0.3 - 1e-9 (conc 20) stays in [0, 0.3], while exact 0.3 (conc 95) is dropped.
  d_two <- data.frame(
    id = 1L,
    time = c(0, 0.05, 0.1, 0.2, 0.3 - 1e-9, 0.3, 0.4, 0.5),
    conc = c(100, 80, 60, 40, 20, 95, 70, 50)
  )
  res_two <- as.data.frame(suppressWarnings(suppressMessages(
    pk.nca(PKNCAdata(
      PKNCAconc(d_two, conc ~ time | id),
      PKNCAdose(
        data.frame(id = 1L, time = c(0, 0.3), dose = 100),
        dose ~ time | id,
        route = "intravascular"
      ),
      intervals = data.frame(
        start = 0, end = 0.3,
        tlast = TRUE, auclast = TRUE, aucint.last = TRUE
      )
    ))
  )))
  v_two <- stats::setNames(res_two$PPORRES, res_two$PPTESTCD)
  expected_two_auc <-
    expected_auc + (0.1 - 1e-9) * (40 - 20) / log(40 / 20)
  expect_equal(v_two[["tlast"]], 0.3 - 1e-9, tolerance = 1e-15)
  expect_equal(v_two[["auclast"]], expected_two_auc, tolerance = 1e-12)
  expect_equal(v_two[["aucint.last"]], expected_two_auc, tolerance = 1e-12)
})

test_that("pk.nca decides post-bolus samples on measured values across conc.blq and conc.na settings", {
  d_blq <- data.frame(
    time = c(0, 1, 11, 12, 13, 14),
    conc = c(100, 50, 0, 30, 10, 5),
    id = 1L
  )
  o_dose <- PKNCAdose(
    data.frame(time = c(0, 12), dose = 1, id = 1L),
    dose ~ time | id,
    route = "intravascular"
  )
  ivl <- data.frame(
    start = 0, end = 12, auclast = TRUE, aucint.last = TRUE, ctrough = TRUE
  )
  expected_50 <- 50 / log(2)

  for (blq_name in c("default", "drop", "keep")) {
    opt <- if (blq_name == "default") list() else list(conc.blq = blq_name)
    res <- as.data.frame(suppressWarnings(suppressMessages(
      pk.nca(PKNCAdata(
        PKNCAconc(d_blq, conc ~ time | id), o_dose,
        intervals = ivl, options = opt
      ))
    )))
    vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(vals[["auclast"]], expected_50, tolerance = 1e-12, info = blq_name)
    expect_equal(vals[["aucint.last"]], expected_50, tolerance = 1e-12, info = blq_name)
    expect_identical(vals[["ctrough"]], NA_real_, info = blq_name)
  }

  # Missing value before bolus with higher earlier sample (50 > 30): NA is
  # skipped even with conc.na = 0, so (12, 30) stays predose in [0, 12].
  d_na_hi <- data.frame(
    time = c(0, 1, 11, 12, 13, 14),
    conc = c(100, 50, NA_real_, 30, 10, 5),
    id = 1L
  )
  expected_predose <- 50 / log(2) + 11 * (50 - 30) / log(50 / 30)
  for (na_opt in list("drop", 0)) {
    res <- as.data.frame(suppressWarnings(suppressMessages(
      pk.nca(PKNCAdata(
        PKNCAconc(d_na_hi, conc ~ time | id), o_dose,
        intervals = ivl, options = list(conc.na = na_opt)
      ))
    )))
    vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(vals[["auclast"]], expected_predose, tolerance = 1e-12)
    expect_equal(vals[["ctrough"]], 30)
  }

  # Missing values both before and after bolus with smaller neighbors
  # (20 < 30 and 10 < 30): NAs are skipped regardless of conc.na, so (12, 30)
  # is post-bolus and excluded from [0, 12].
  d_na_both <- data.frame(
    time = c(0, 1, 11, 12, 12.5, 13, 14),
    conc = c(100, 20, NA_real_, 30, NA_real_, 10, 5),
    id = 1L
  )
  expected_pb_drop <- 80 / log(5)
  expected_pb_100 <- 80 / log(5) + 10 * (20 + 100) / 2
  na_cases <- list(
    list(conc.na = "drop", auclast = expected_pb_drop),
    list(conc.na = 0, auclast = expected_pb_drop),
    list(conc.na = 100, auclast = expected_pb_100)
  )
  for (case in na_cases) {
    res <- as.data.frame(suppressWarnings(suppressMessages(
      pk.nca(PKNCAdata(
        PKNCAconc(d_na_both, conc ~ time | id), o_dose,
        intervals = ivl, options = list(conc.na = case$conc.na)
      ))
    )))
    vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(vals[["auclast"]], case$auclast, tolerance = 1e-12)
    expect_equal(vals[["aucint.last"]], case$auclast, tolerance = 1e-12)
    expect_identical(vals[["ctrough"]], NA_real_)
  }

  # Missing value after bolus with higher next measured sample (50 > 30): NA
  # is skipped even with conc.na = 0, so (12, 30) stays predose in [0, 12].
  d_na_after_hi <- data.frame(
    time = c(0, 1, 11, 12, 12.5, 13, 14),
    conc = c(100, 20, 10, 30, NA_real_, 50, 25),
    id = 1L
  )
  expected_after_hi <-
    80 / log(5) + 10 * (20 - 10) / log(2) + (10 + 30) / 2
  for (na_opt in list("drop", 0)) {
    res <- as.data.frame(suppressWarnings(suppressMessages(
      pk.nca(PKNCAdata(
        PKNCAconc(d_na_after_hi, conc ~ time | id), o_dose,
        intervals = ivl, options = list(conc.na = na_opt)
      ))
    )))
    vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(vals[["auclast"]], expected_after_hi, tolerance = 1e-12)
    expect_equal(vals[["ctrough"]], 30)
  }
})

test_that("pk.nca skips unbound results when every non-missing frac_unbound row is excluded", {
  d_fu <- data.frame(
    subject = c(1, 1, 2, 2),
    time = c(0, 1, 0, 1),
    conc = c(10, 5, 20, 10),
    fu = c(NA_real_, NA_real_, 0.5, 0.5),
    ex = c(NA_character_, NA_character_, "bad", "bad")
  )
  o_conc <- PKNCAconc(
    d_fu, conc ~ time | subject, frac_unbound = "fu", exclude = "ex"
  )
  o_data <- PKNCAdata(
    o_conc,
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  )
  df_res <- as.data.frame(expect_no_warning(pk.nca(o_data)))
  expect_identical(nrow(df_res), 1L)
  expect_identical(df_res$frac_unbound, "total concentration")
  expect_equal(df_res$subject, 1)
  expect_equal(df_res$PPORRES, 10)
})

test_that("pk.nca.interval handles mismatched duration.dose length, NULL time.dose, and ungrouped sparse times", {
  # Mismatched duration.dose length is ignored as infusion-end targets without
  # recycling warnings, so a sample near 0 + 1 is not snapped to 1.
  expect_identical(
    PKNCA:::interval_dose_targets(c(0, 12), c(1, 2, 3)),
    c(0, 12)
  )
  t_near_1 <- 1 + 1e-12
  iv_24 <- check.interval.specification(
    data.frame(start = 0, end = 24, auclast = TRUE, tmax = TRUE)
  )
  res_dur <- expect_no_warning(pk.nca.interval(
    conc = c(5, 10, 2),
    time = c(0, t_near_1, 24),
    volume = NULL,
    duration.conc = NULL,
    dose = c(100, 100),
    time.dose = c(0, 12),
    duration.dose = c(1, 2, 3),
    route = c("intravascular", "intravascular"),
    interval = iv_24
  ))
  dur_vals <- stats::setNames(res_dur$PPORRES, res_dur$PPTESTCD)
  expect_identical(dur_vals[["tmax"]], t_near_1)
  expect_equal(
    dur_vals[["auclast"]],
    t_near_1 * (5 + 10) / 2 + (24 - t_near_1) * (10 - 2) / log(10 / 2),
    tolerance = 1e-12
  )

  # NULL or empty time.dose produces an empty numeric target vector.
  expect_identical(PKNCA:::interval_dose_targets(NULL), numeric(0))
  expect_identical(PKNCA:::interval_dose_targets(numeric(0)), numeric(0))
  iv_2 <- check.interval.specification(
    data.frame(start = 0, end = 2, auclast = TRUE)
  )
  res_null_td <- expect_no_warning(pk.nca.interval(
    conc = c(0, 10, 5),
    time = c(0, 1, 2),
    volume = NULL,
    duration.conc = NULL,
    dose = NA_real_,
    time.dose = NULL,
    duration.dose = NA_real_,
    route = "extravascular",
    interval = iv_2
  ))
  expect_equal(res_null_td$PPORRES, 5 + 5 / log(2), tolerance = 1e-12)

  # Sparse snapping uses `subject` per-subject when `subject.group` is NULL or
  # mismatched in length, so subject 2's noisy 0.1 + 0.2 snaps to 0.3 and pools
  # with subject 1 instead of staying unpooled.
  t_noisy <- 0.1 + 0.2
  iv_03 <- check.interval.specification(
    data.frame(start = 0, end = 0.3, auclast = TRUE)
  )
  for (sg in list(NULL, 1L)) {
    res_sp <- pk.nca.interval(
      conc = c(0, 10, 5),
      time = c(0, 0.1, 0.3),
      volume = NULL,
      duration.conc = NULL,
      dose = 100,
      time.dose = 0,
      duration.dose = 0,
      route = "extravascular",
      conc.sparse = c(0, 0, 10, 10, 4, 6),
      time.sparse = c(0, 0, 0.1, 0.1, 0.3, t_noisy),
      conc.sparse.group = c(0, 0, 10, 10, 4, 6),
      time.sparse.group = c(0, 0, 0.1, 0.1, 0.3, t_noisy),
      subject = c(1, 2, 1, 2, 1, 2),
      subject.group = sg,
      interval = iv_03
    )
    sp_vals <- stats::setNames(res_sp$PPORRES, res_sp$PPTESTCD)
    expect_equal(sp_vals[["auclast"]], 2, tolerance = 1e-12)
    expect_equal(sp_vals[["auclast_se"]], 0.1, tolerance = 1e-12)
    expect_equal(sp_vals[["auclast_df"]], 1, tolerance = 1e-12)
  }
})

pknca_test_hl_na_without_reason <- function(conc, time, ...) {
  data.frame(
    lambda.z = NA_real_,
    clast.pred = NA_real_,
    half.life = NA_real_
  )
}

test_that("pk.nca() keeps one half-life reason and method on NA AUCinf, AUMCinf, and derived parameters", {
  # Oral profile with only one point after Tmax (min.hl.points = 3 fails)
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 4),
    conc = c(0, 1, 4, 2)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 100)
  d_int <- data.frame(
    start = 0,
    end = Inf,
    aucinf.obs = TRUE,
    aumcinf.pred = TRUE,
    cl.obs = TRUE,
    aucpext.obs = TRUE
  )
  res_oral <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = d_int
  ))))
  excl_oral <- stats::setNames(res_oral$exclude, res_oral$PPTESTCD)
  meth_oral <- stats::setNames(res_oral$PPANMETH, res_oral$PPTESTCD)
  vals_oral <- stats::setNames(res_oral$PPORRES, res_oral$PPTESTCD)
  hl_reason_oral <-
    "Too few points for half-life calculation (min.hl.points=3 with only 1 points)"
  for (p in c("aucinf.obs", "aumcinf.pred", "cl.obs", "aucpext.obs")) {
    expect_identical(vals_oral[[p]], NA_real_, info = p)
    expect_identical(excl_oral[[p]], hl_reason_oral, info = p)
  }
  expect_identical(meth_oral[["aucinf.obs"]], "AUC: lin up/log down")
  expect_identical(meth_oral[["aumcinf.pred"]], "AUC: lin up/log down")
  expect_identical(meth_oral[["cl.obs"]], "")
  expect_identical(meth_oral[["aucpext.obs"]], "")

  # IV bolus profile with two points after dose (min.hl.points = 3 fails)
  d_conc_iv <- data.frame(
    subject = 1L,
    time = c(0, 1, 2),
    conc = c(10, 8, 4)
  )
  d_dose_iv <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    route = "intravascular"
  )
  d_int_iv <- data.frame(
    start = 0,
    end = Inf,
    aucivinf.obs = TRUE,
    aumcivinf.pred = TRUE,
    cl.iv.inf.obs = TRUE,
    aucivpext.inf.obs = TRUE
  )
  res_iv <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_iv, conc ~ time | subject),
    PKNCAdose(d_dose_iv, dose ~ time | subject, route = "route"),
    intervals = d_int_iv
  ))))
  excl_iv <- stats::setNames(res_iv$exclude, res_iv$PPTESTCD)
  meth_iv <- stats::setNames(res_iv$PPANMETH, res_iv$PPTESTCD)
  vals_iv <- stats::setNames(res_iv$PPORRES, res_iv$PPTESTCD)
  hl_reason_iv <-
    "Too few points for half-life calculation (min.hl.points=3 with only 2 points)"
  iv_params <- c(
    "aucinf.obs", "aumcinf.pred", "aucivinf.obs", "aumcivinf.pred",
    "cl.iv.inf.obs", "aucivpext.inf.obs"
  )
  for (p in iv_params) {
    expect_identical(vals_iv[[p]], NA_real_, info = p)
    expect_identical(excl_iv[[p]], hl_reason_iv, info = p)
  }
  for (p in c("aucinf.obs", "aumcinf.pred", "aucivinf.obs", "aumcivinf.pred")) {
    expect_identical(meth_iv[[p]], "AUC: lin up/log down", info = p)
  }

  # When lambda.z is NA with no exclusion reason of its own, the fallback
  # reason ("the half-life is NA") still explains the NA results
  local_interval_cols()
  fn_name <- "pknca_test_hl_na_without_reason_"
  local_global_fun(fn_name, pknca_test_hl_na_without_reason)
  hl_spec <- get.interval.cols()[["half.life"]]
  add.interval.col(
    name = "half.life",
    FUN = fn_name,
    values = hl_spec$values,
    unit_type = hl_spec$unit_type,
    pretty_name = hl_spec$pretty_name,
    desc = hl_spec$desc,
    depends = hl_spec$depends,
    formalsmap = list()
  )
  d_int_fallback <- data.frame(
    start = 0,
    end = Inf,
    aucinf.obs = TRUE,
    aumcinf.pred = TRUE,
    cl.inf.obs = TRUE,
    aucpext.inf.obs = TRUE
  )
  res_fb <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = d_int_fallback
  )))
  excl_fb <- stats::setNames(res_fb$exclude, res_fb$PPTESTCD)
  meth_fb <- stats::setNames(res_fb$PPANMETH, res_fb$PPTESTCD)
  vals_fb <- stats::setNames(res_fb$PPORRES, res_fb$PPTESTCD)
  for (p in c("aucinf.obs", "aumcinf.pred", "cl.inf.obs", "aucpext.inf.obs")) {
    expect_identical(vals_fb[[p]], NA_real_, info = p)
    expect_identical(excl_fb[[p]], "the half-life is NA", info = p)
  }
  expect_identical(meth_fb[["aucinf.obs"]], "AUC: lin up/log down")
  expect_identical(meth_fb[["aumcinf.pred"]], "AUC: lin up/log down")

  res_iv_fb <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_iv, conc ~ time | subject),
    PKNCAdose(d_dose_iv, dose ~ time | subject, route = "route"),
    intervals = d_int_iv
  )))
  excl_iv_fb <- stats::setNames(res_iv_fb$exclude, res_iv_fb$PPTESTCD)
  meth_iv_fb <- stats::setNames(res_iv_fb$PPANMETH, res_iv_fb$PPTESTCD)
  vals_iv_fb <- stats::setNames(res_iv_fb$PPORRES, res_iv_fb$PPTESTCD)
  for (p in iv_params) {
    expect_identical(vals_iv_fb[[p]], NA_real_, info = p)
    expect_identical(excl_iv_fb[[p]], "the half-life is NA", info = p)
  }
  for (p in c("aucinf.obs", "aumcinf.pred", "aucivinf.obs", "aumcivinf.pred")) {
    expect_identical(meth_iv_fb[[p]], "AUC: lin up/log down", info = p)
  }
})

test_that("pk.nca() uses analysis first.tmax for before.tmax/after.tmax BLQ cleaning", {
  local_pknca_options(.default = TRUE)

  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2, 3, 4, 6, 8, 12),
    conc = c(0, 5, 0, 5, 2.5, 1.25, 0.6, 0.15)
  )
  d_dose <- data.frame(subject = 1L, time = 0, dose = 10)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  ivl <- data.frame(
    start = 0,
    end = Inf,
    tmax = TRUE,
    auclast = TRUE,
    aucinf.obs = TRUE
  )
  blq_rule <- list(before.tmax = 0.5, after.tmax = 2)

  # Exact hand-computed values under "lin up/log down":
  # first.tmax = TRUE  -> Tmax = 1, conc(2) = 2
  # first.tmax = FALSE -> Tmax = 3, conc(2) = 0.5
  lz_expected <- -unname(
    stats::coef(stats::lm(log(c(2.5, 1.25, 0.6, 0.15)) ~ c(4, 6, 8, 12)))[2L]
  )
  auclast_true <- 6.25 + 3 / log(2.5) + 5.9 / log(2) + 1.3 / log(25 / 12)
  auclast_false <- 5.5 + 4.5 / log(10) + 5.9 / log(2) + 1.3 / log(25 / 12)
  aucinf_true <- auclast_true + 0.15 / lz_expected
  aucinf_false <- auclast_false + 0.15 / lz_expected

  cases <- list(
    list(global = TRUE, analysis = TRUE, expected_first = TRUE),
    list(global = TRUE, analysis = FALSE, expected_first = FALSE),
    list(global = TRUE, analysis = NULL, expected_first = TRUE),
    list(global = FALSE, analysis = TRUE, expected_first = TRUE),
    list(global = FALSE, analysis = FALSE, expected_first = FALSE),
    list(global = FALSE, analysis = NULL, expected_first = FALSE)
  )

  for (case in cases) {
    PKNCA.options(default = TRUE)
    PKNCA.options(first.tmax = case$global)
    opts <- if (is.null(case$analysis)) {
      list(conc.blq = blq_rule)
    } else {
      list(conc.blq = blq_rule, first.tmax = case$analysis)
    }
    res <- as.data.frame(
      pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl, options = opts))
    )
    vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
    label <- sprintf("global=%s analysis=%s", case$global, case$analysis)
    expect_equal(
      vals[["tmax"]],
      if (case$expected_first) 1 else 3,
      info = label
    )
    expect_equal(
      vals[["auclast"]],
      if (case$expected_first) auclast_true else auclast_false,
      tolerance = 1e-12,
      info = label
    )
    expect_equal(
      vals[["aucinf.obs"]],
      if (case$expected_first) aucinf_true else aucinf_false,
      tolerance = 1e-12,
      info = label
    )
  }
})
