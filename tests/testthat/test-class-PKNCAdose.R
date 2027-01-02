test_that("PKNCAdose", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.conc.analyte <- generate.conc(nsub=5, ntreat=2, time.points=0:24,
                                    nanalytes=2)
  tmp.dose <- generate.dose(tmp.conc)
  rownames(tmp.dose) <- NULL

  # Data exists
  expect_error(PKNCAdose(data.frame()),
               regexp="Must have at least 1 rows",
               info="PKNCAconc requires data"
  )
  
  # Variables present
  expect_error(PKNCAdose(tmp.dose, formula=dosea~time|treatment+ID),
               regexp="The left side formula must be a variable in the data, empty, or '.'.",
               info="All formula parameters must be in the data (LHS)")
  expect_error(PKNCAdose(tmp.dose, formula=dose~timea|treatment+ID),
               regexp="The right side formula must be a variable in the data or '.'.",
               info="All formula parameters must be in the data (RHS)")
  expect_error(PKNCAdose(tmp.dose, formula=dose~time|treatmenta+ID),
               regexp="All of the variables in the groups must be in the data",
               info="All formula parameters must be in the data (groups)")
  expect_error(PKNCAdose(tmp.dose, formula=dosea~time|treatment/ID),
               regexp="formula for PKNCAdose may not include a slash",
               info="The formula string must not contain any slashes")

  # Formula structure checks
  expect_error(
    PKNCAdose(tmp.dose, formula = dose + ID ~ time | treatment + ID),
    regexp = "'dose \\+ ID'",
    class = "pknca_error_formula_structure",
    info = "Multiple variables on LHS fail formula structure check"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ time + ID | treatment + ID),
    regexp = "'time \\+ ID'",
    class = "pknca_error_formula_structure",
    info = "Multiple variables on RHS fail formula structure check"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = ~ time + ID | treatment + ID),
    regexp = "'time \\+ ID'",
    class = "pknca_error_formula_structure",
    info = "Multiple variables on one-sided RHS fail formula structure check"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = log(dose) ~ time | treatment + ID),
    regexp = "'log\\(dose\\)'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ I(time / 24) | treatment + ID),
    regexp = "'I\\(time/24\\)'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ time | treatment * ID),
    regexp = "'treatment \\* ID'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ time | treatment + ID + ID),
    regexp = "'ID'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ time | time),
    regexp = "'time'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = ~ time | time),
    regexp = "'time'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ time | dose),
    regexp = "'dose'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ . | dose),
    regexp = "'dose'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(tmp.dose, formula = dose ~ dose | ID),
    regexp = "'dose'",
    class = "pknca_error_formula_structure"
  )

  # Backticked column names work in PKNCAdose formulas
  d_dose_bt <- data.frame(
    `my dose` = 100,
    `my time` = 0,
    `my group` = 1,
    check.names = FALSE
  )
  o_dose_bt <- PKNCAdose(d_dose_bt, formula = `my dose` ~ `my time` | `my group`)
  expect_equal(o_dose_bt$columns$dose, "my dose")
  expect_equal(o_dose_bt$columns$time, "my time")
  expect_equal(o_dose_bt$columns$groups$group_vars, "my group")
  expect_error(
    PKNCAdose(
      d_dose_bt,
      formula = `my dose` ~ `my time` | `my group` + `my group`
    ),
    regexp = "'my group'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAdose(
      d_dose_bt,
      formula = `my dose` ~ `my dose` | `my group`
    ),
    regexp = "'my dose'",
    class = "pknca_error_formula_structure"
  )

  # '.' is not a column name and may occur on both sides of '~'
  o_dot_dot <- PKNCAdose(d_dose_bt, formula = . ~ .)
  expect_equal(o_dot_dot$columns$dose, character())
  expect_equal(o_dot_dot$columns$time, character())
  expect_equal(o_dot_dot$columns$groups$group_vars, character())
  o_dot_dot_grp <- PKNCAdose(tmp.dose, formula = . ~ . | treatment + ID)
  expect_equal(o_dot_dot_grp$columns$dose, character())
  expect_equal(o_dot_dot_grp$columns$time, character())
  expect_equal(o_dot_dot_grp$columns$groups$group_vars, c("treatment", "ID"))

  # Accept "." on either side of the ~
  expect_equal(
    PKNCAdose(tmp.dose, formula=.~time|treatment+ID),
    structure(
      list(
        data =
          cbind(
            tmp.dose,
            data.frame(
              exclude = NA_character_,
              route = "extravascular",
              duration = 0
            )
          ),
        formula = . ~ time | treatment + ID,
        columns =
          list(
            dose = character(),
            time = "time",
            groups =
              list(
                group_vars = c("treatment", "ID"),
                group_analyte = character()
              ),
            exclude = "exclude",
            route = "route",
            duration = "duration"
          ),
        units = list()
      ),
      class = c("PKNCAdose", "list")
    ),
    info="PKNCAdose accepts . on the left side of the formula"
  )
  expect_equal(
    PKNCAdose(tmp.dose, formula = dose~.|treatment+ID),
    structure(
      list(
        data =
          cbind(
            tmp.dose,
            data.frame(
              exclude = NA_character_,
              route = "extravascular",
              duration = 0
            )
          ),
        formula = dose ~ . | treatment + ID,
        columns =
          list(
            dose = "dose",
            time = character(),
            groups =
              list(
                group_vars = c("treatment", "ID"),
                group_analyte = character()
              ),
            exclude = "exclude",
            route = "route",
            duration = "duration"
          ),
        units = list()
      ),
      class = c("PKNCAdose", "list")
    ),
    info = "PKNCAdose accepts . on the right side of the formula"
  )

  tmp.dose.na <- tmp.dose
  tmp.dose.na$time[1] <- NA
  expect_error(PKNCAdose(tmp.dose.na, formula=dose~time|treatment+ID),
               regexp="Some but not all values are missing for the independent variable",
               info="Dose time must either all or none be NA.")
  # Keys must be unique
  bad.dose.analyte <- unique(tmp.conc.analyte[,c("treatment", "ID", "analyte")])
  bad.dose.analyte$dose <- 1
  bad.dose.analyte$time <- 0
  expect_error(
    PKNCAdose(bad.dose.analyte, formula=dose~time|treatment+ID),
    regexp="Rows that are not unique per group and time"
  )

  expect_equal(
    PKNCAdose(
      tmp.dose,
      formula=dose~time|treatment+ID
    ),
    PKNCAdose(
      dplyr::as_tibble(tmp.dose),
      formula=dose~time|treatment+ID
    ),
    info="tibble and data.frame classes both work and create identical objects"
  )
})

test_that("PKNCAdose without a data.frame as input", {
  tmp <- structure(list(), class="foo")
  captured_message <- tryCatch(as.data.frame(tmp), error=function(e) e$message)
  expect_error(PKNCAdose(tmp, formula=.~time|treatment+ID),
               regexp=captured_message,
               fixed=TRUE,
               info="PKNCAdose tries to make arbitrary data into a data.frame")
})

test_that("PKNCAdose model.frame", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp_conc_single <- generate.conc(nsub=1, ntreat=1, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  tmp_dose_single <- generate.dose(tmp_conc_single)

  mydose1 <- PKNCAdose(formula=dose~time|treatment+ID, data=tmp.dose)
  expect_equal(getDepVar.PKNCAdose(mydose1),
               rep(1:2, each=5),
               info="getDepVar.PKNCAdose works with two-sided formula")
  expect_equal(getIndepVar.PKNCAdose(mydose1),
               rep(0, 10),
               info="getIndepVar.PKNCAdose works with two-sided formula")
  expect_equal(model.frame.PKNCAdose(mydose1),
               data.frame("getDepVar.PKNCAdose(formula)"=rep(1:2, each=5),
                          "getIndepVar.PKNCAdose(formula)"=0,
                          treatment=rep(c("Trt 1", "Trt 2"), each=5),
                          ID=rep(1:5, 2)),
               ignore_attr=TRUE,
               info="model.frame.PKNCAdose works with two-sided formula")

  mydose2 <- PKNCAdose(formula=~time|treatment+ID, data=tmp.dose)
  expect_equal(getDepVar.PKNCAdose(mydose2),
               rep(NA_integer_, 10),
               info="getDepVar.PKNCAdose works with one-sided formula")
  expect_equal(getIndepVar.PKNCAdose(mydose2),
               rep(0, 10),
               info="getIndepVar.PKNCAdose works with one-sided formula")
  expect_equal(model.frame.PKNCAdose(mydose2),
               data.frame("getDepVar.PKNCAdose(formula)"=NA_integer_,
                          "getIndepVar.PKNCAdose(formula)"=0,
                          treatment=rep(c("Trt 1", "Trt 2"), each=5),
                          ID=rep(1:5, 2)),
               ignore_attr=TRUE,
               info="model.frame.PKNCAdose works with one-sided formula")

  mydose3 <- PKNCAdose(formula=.~time|treatment+ID, data=tmp.dose)
  expect_equal(getDepVar.PKNCAdose(mydose3),
               rep(NA_integer_, 10),
               info="getDepVar.PKNCAdose works with one-sided formula ('.' on LHS)")
  expect_equal(getIndepVar.PKNCAdose(mydose3),
               rep(0, 10),
               info="getIndepVar.PKNCAdose works with one-sided formula ('.' on LHS)")
  expect_equal(model.frame.PKNCAdose(mydose3),
               data.frame("getDepVar.PKNCAdose(formula)"=NA_integer_,
                          "getIndepVar.PKNCAdose(formula)"=0,
                          treatment=rep(c("Trt 1", "Trt 2"), each=5),
                          ID=rep(1:5, 2)),
               ignore_attr=TRUE,
               info="model.frame.PKNCAdose works with one-sided formula ('.' on LHS)")

  mydose4 <- PKNCAdose(formula=dose~.|treatment+ID, data=tmp.dose)
  expect_equal(getDepVar.PKNCAdose(mydose4),
               rep(1:2, each=5),
               info="getDepVar.PKNCAdose works with one-sided formula ('.' on RHS)")
  expect_equal(getIndepVar.PKNCAdose(mydose4),
               rep(NA_integer_, 10),
               info="getIndepVar.PKNCAdose works with one-sided formula ('.' on RHS)")
  expect_equal(model.frame.PKNCAdose(mydose4),
               data.frame("getDepVar.PKNCAdose(formula)"=rep(1:2, each=5),
                          "getIndepVar.PKNCAdose(formula)"=NA_integer_,
                          treatment=rep(c("Trt 1", "Trt 2"), each=5),
                          ID=rep(1:5, 2)),
               ignore_attr=TRUE,
               info="model.frame.PKNCAdose works with one-sided formula ('.' on RHS)")

  # You can't give multiple rows per group if you don't give time.
  expect_error(PKNCAdose(formula=dose~.|treatment+ID, data=rbind(tmp.dose, tmp.dose)),
               regexp="Rows that are not unique per group and time.*found within dosing data",
               info="Dosing must have unique values with time and group")

  expect_equal(
    group_vars.PKNCAdose(PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)),
    c("treatment", "ID")
  )
  expect_equal(
    group_vars.PKNCAdose(PKNCAdose(tmp_dose_single, formula=dose~time)),
    character(0),
    info="Ungrouped data works with group_vars"
  )
})

test_that("print.PKNCAdose", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  mydose <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  tmp.conc.nogroup <- generate.conc(nsub=1, ntreat=1, time.points=0:24)
  tmp.dose.nogroup <- generate.dose(tmp.conc.nogroup)
  mydose.nogroup <- PKNCAdose(tmp.dose.nogroup, formula=dose~time)

  expect_output(print(mydose),
                regexp="Formula for dosing:
 dose ~ time | treatment + ID
Nominal time column is not specified.

First 6 rows of dosing data:
 treatment ID dose time exclude         route duration
     Trt 1  1    1    0    <NA> extravascular        0
     Trt 1  2    1    0    <NA> extravascular        0
     Trt 1  3    1    0    <NA> extravascular        0
     Trt 1  4    1    0    <NA> extravascular        0
     Trt 1  5    1    0    <NA> extravascular        0
     Trt 2  1    2    0    <NA> extravascular        0",
                fixed=TRUE,
                info="Generic print.PKNCAdose works")
  expect_output(print(mydose.nogroup),
                regexp="Formula for dosing:
 dose ~ time
Nominal time column is not specified.

Data for dosing:
 treatment ID dose time exclude         route duration
     Trt 1  1    1    0    <NA> extravascular        0",
                fixed=TRUE,
                info="Generic print.PKNCAdose works with no groups")

  expect_output(print(mydose, n=-5),
                regexp="Formula for dosing:
 dose ~ time | treatment + ID
Nominal time column is not specified.

First 5 rows of dosing data:
 treatment ID dose time exclude         route duration
     Trt 1  1    1    0    <NA> extravascular        0
     Trt 1  2    1    0    <NA> extravascular        0
     Trt 1  3    1    0    <NA> extravascular        0
     Trt 1  4    1    0    <NA> extravascular        0
     Trt 1  5    1    0    <NA> extravascular        0",
                fixed=TRUE,
                info="Generic print.PKNCAdose works")
  out_dose_clamp <- utils::capture.output(print(mydose, n = -50))
  expect_true("First 0 rows of dosing data:" %in% out_dose_clamp)
  expect_false(any(grepl("First -[0-9]+ rows", out_dose_clamp)))
  expect_equal(getGroups(mydose, level = -1), mydose$data[, "ID", drop = FALSE])
  expect_equal(getGroups(mydose, level = 0), mydose$data[, character(0), drop = FALSE])

  expect_output(print(mydose, summarize=TRUE),
                regexp="Formula for dosing:
 dose ~ time | treatment + ID
Nominal time column is not specified.

Number unique entries in each group:
 treatment ID
         2  5",
                fixed=TRUE,
                info="Summary print.PKNCAdose works")

  expect_output(
    print(mydose.nogroup, summarize=TRUE),
    regexp="No groups"
  )
})

test_that("PKNCAdose with exclusions", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  tmp.dose$excl <- NA_character_
  mydose <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, exclude="excl")
  expect_equal(
    mydose,
    structure(
      list(
        data =
          cbind(
            tmp.dose,
            data.frame(
              route = "extravascular",
              duration = 0
            )
          ),
        formula = dose~time|treatment+ID,
        columns =
          list(
            dose = "dose",
            time = "time",
            groups =
              list(
                group_vars = c("treatment", "ID"),
                group_analyte = character()
              ),
            exclude = "excl",
            route = "route",
            duration = "duration"
          ),
        units = list()
      ),
      class=c("PKNCAdose", "list")
    )
  )
})

test_that("PKNCAdose route and duration", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  expect_equal(PKNCAdose(tmp.dose, formula=dose~time|treatment+ID),
               PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, route="extravascular"),
               info="route is assumed as extravascular")
  expect_equal(PKNCAdose(tmp.dose, formula=dose~time|treatment+ID),
               PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, duration=0),
               info="duration is assumed as 0")
  expect_equal(PKNCAdose(tmp.dose, formula=dose~time|treatment+ID),
               PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, duration=0, route="extravascular"),
               info="route and duration are correctly assumed")
  dose.iv <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, duration=0, route="intravascular")
  dose.ev <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, duration=0, route="extravascular")
  expect_equal(dose.iv,
               {
                 tmp <- dose.ev
                 tmp$data$route <- "intravascular"
                 tmp
               },
               info="Intravascular route works")
  expect_error(PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, duration=0, route="foo"),
               regexp="route must have values of either 'extravascular' or 'intravascular'.  Please set to one of those values and retry.",
               info="route must be an accepted value")
  tmp.dose.iv <- tmp.dose
  tmp.dose.iv$route <- "intravascular"
  # Note that the column names are in a different order when specified
  # in the input data.frame or not.
  expect_equal(
    {
      tmp <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID, duration=0, route="intravascular")
      tmp$data <- tmp$data[,sort(names(tmp$data))]
      tmp
    },
    {
      tmp <- PKNCAdose(tmp.dose.iv, formula=dose~time|treatment+ID, duration=0, route="route")
      tmp$data <- tmp$data[,sort(names(tmp$data))]
      tmp
    },
    ignore_attr=TRUE
  )

})

test_that("time.nominal within PKNCAdose", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  tmp.dose$nom_time <- tmp.dose$time
  rownames(tmp.dose) <- NULL
  expect_equal(
    PKNCAdose(tmp.dose, formula=dose~time|treatment+ID,
              time.nominal="nom_time"),
    structure(list(
      data=
        cbind(
          tmp.dose,
          data.frame(
            exclude=NA_character_,
            route="extravascular",
            duration=0
          )
        ),
      formula = dose ~ time | treatment + ID,
      columns =
        list(
          dose = "dose",
          time = "time",
          groups = list(group_vars = c("treatment", "ID"), group_analyte = character()),
          exclude = "exclude",
          route = "route",
          duration = "duration",
          time.nominal = "nom_time"
        ),
      units = list()
    ),
    class = c("PKNCAdose", "list")),
    info="PKNCAdose accepts time.nominal"
  )
  expect_error(PKNCAdose(tmp.dose, formula=dose~time|treatment+ID,
                         time.nominal="foo"),
               regexp="time.nominal, if given, must be a column name in the input data",
               info="PKNCAdose time.nominal must be a column in the data")
  # Test printing
  dose_with_nom_time <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID,
                                  time.nominal="nom_time")
  expect_output(print(dose_with_nom_time),
                regexp="Formula for dosing:
 dose ~ time | treatment + ID
Nominal time column is: nom_time

First 6 rows of dosing data:
 treatment ID dose time nom_time exclude         route duration
     Trt 1  1    1    0        0    <NA> extravascular        0
     Trt 1  2    1    0        0    <NA> extravascular        0
     Trt 1  3    1    0        0    <NA> extravascular        0
     Trt 1  4    1    0        0    <NA> extravascular        0
     Trt 1  5    1    0        0    <NA> extravascular        0
     Trt 2  1    2    0        0    <NA> extravascular        0",
                fixed=TRUE,
                info="Generic print.PKNCAdose works")
})

test_that("setDuration", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.dose <- generate.dose(tmp.conc)
  tmp.dose$nom_time <- tmp.dose$time
  rownames(tmp.dose) <- NULL
  mydose <- PKNCAdose(tmp.dose, formula=dose~time|treatment+ID)
  expect_message(
    expect_equal(
      setDuration(mydose),
      mydose,
      info="No changes with no arguments"
    ),
    class = "pknca_message_foundcolumn_duration"
  )
  expect_error(setDuration(mydose, duration="foo", rate="bar"),
               regexp="Both duration and rate cannot be given at the same time",
               fixed=TRUE,
               info="Cannot give both duration and rate")
  expect_no_message(
    expect_error(
      setDuration(mydose, duration = "foobar"),
      regexp = "duration must be numeric without missing (NA) or infinite values, and all values must be >= 0",
      fixed = TRUE,
      info = "Cannot give duration as non-numeric",
      class = "pknca_error_dose_invalid_duration"
    )
  )

  duration_example <- suppressMessages(setDuration(mydose, rate=2))
  expect_true(all(mydose$data$duration == 0))
  expect_equal(
    duration_example$data$duration,
    duration_example$data$dose/2
  )
  expect_equal(duration_example$columns$duration, "duration")
})

test_that("Test uniqueness after excluding rows (#298)", {
  repeated_with_exclusion <-
    data.frame(
      dose = 1,
      time = c(0, 0),
      id = 1,
      exclude = c(NA, "duplicate")
    )
  expect_error(
    PKNCAdose(repeated_with_exclusion, formula=dose~time|id),
    regexp="Rows that are not unique per group and time.*dosing"
  )
  expect_s3_class(
    PKNCAdose(repeated_with_exclusion, formula=dose~time|id, exclude = "exclude"),
    class = "PKNCAdose"
  )
  repeated_with_exclusion_firstrow <-
    data.frame(
      dose = 1,
      time = c(0, 0),
      id = 1,
      exclude = c("duplicate", NA)
    )
  expect_s3_class(
    PKNCAdose(repeated_with_exclusion_firstrow, formula=dose~time|id, exclude = "exclude"),
    class = "PKNCAdose"
  )

  repeated_with_exclusion_nogroup <-
    data.frame(
      dose = 1,
      time = c(0, 0),
      exclude = c("duplicate", NA)
    )
  expect_s3_class(
    PKNCAdose(repeated_with_exclusion_nogroup, formula = dose ~ ., exclude = "exclude"),
    class = "PKNCAdose"
  )
  expect_s3_class(
    PKNCAdose(repeated_with_exclusion_firstrow, formula=dose~.|id, exclude = "exclude"),
    class = "PKNCAdose"
  )
  repeated_with_exclusion_row2 <-
    data.frame(
      dose = 1,
      time = c(0, 0),
      id = 1,
      exclude = c(NA, "duplicate")
    )
  expect_s3_class(
    PKNCAdose(repeated_with_exclusion_row2, formula=dose~.|id, exclude = "exclude"),
    class = "PKNCAdose"
  )
})

test_that("PKNCAdose units (#336)", {
  d <- data.frame(dose = 1, time = 0, doseu_x = "A")

  # No units
  o_dose <- PKNCAdose(data = d, dose~time)
  expect_equal(o_dose$units, list())
  expect_null(o_dose$columns$doseu)

  # Each unit column individually
  o_dose <- PKNCAdose(data = d, dose~time, doseu = "doseu_x")
  expect_equal(o_dose$units, list())
  expect_equal(o_dose$columns$doseu, structure("doseu_x", unit_type = "column"))

  # Each unit as a value, not a column
  o_dose <- PKNCAdose(data = d, dose~time, doseu = "doseu_y")
  expect_equal(o_dose$units, list(doseu = structure("doseu_y", unit_type = "value")))
  expect_null(o_dose$columns$doseu)

  # Preferred units
  expect_error(
    PKNCAdose(data = d, dose~time, doseu_pref = "doseu_z"),
    regexp = "Preferred units may not be set unless original units are set: doseu_pref"
  )
  o_dose <- PKNCAdose(data = d, dose~time, doseu = "doseu_y", doseu_pref = "doseu_z")
  expect_equal(
    o_dose$units,
    list(
      doseu = structure("doseu_y", unit_type = "value"),
      doseu_pref = structure("doseu_z", unit_type = "value")
    )
  )
  expect_null(o_dose$columns$doseu)

  o_dose <- PKNCAdose(data = d, dose~time, doseu = "doseu_x", doseu_pref = "doseu_z")
  expect_equal(o_dose$units, list(doseu_pref = structure("doseu_z", unit_type = "value")))
  expect_equal(
    o_dose$columns$doseu,
    structure("doseu_x", unit_type = "column")
  )
})

test_that("PKNCAdose does not error for excluded, invalid times (#310)", {
  # Missing time points that are excluded are not checked
  tmp.dose <- data.frame(time = c(1, NA), dose = c(1, NA), exclude = c(NA, "foo"))
  expect_no_error(PKNCAdose(tmp.dose, formula = dose~time, exclude = "exclude"))

  # Exclude column can be not defined (NULL)
  tmp.dose <- data.frame(time = c(1, 2), dose = c(1, 2))
  expect_no_error(PKNCAdose(tmp.dose, formula = dose~time, exclude = NULL))
})

test_that("a negative dose amount is an error naming the rows", {
  d_dose <- data.frame(id = 1:8, time = 0, dose = c(1, -1, 2, -2, -3, -4, -5, -6))
  expect_error(
    PKNCAdose(d_dose, dose ~ time | id),
    regexp = "Dose amounts (column 'dose') must not be negative; 6 row(s) of the dose data are: 2, 4, 5, 6, 7, ...",
    fixed = TRUE,
    class = "pknca_error_dose_negative"
  )
  # Exactly five rows are all named, with no "..."
  cnd <-
    expect_error(
      PKNCAdose(data.frame(id = 1:6, time = 0, dose = c(1, -1, -2, -3, -4, -5)), dose ~ time | id),
      class = "pknca_error_dose_negative"
    )
  expect_equal(
    conditionMessage(cnd),
    "Dose amounts (column 'dose') must not be negative; 5 row(s) of the dose data are: 2, 3, 4, 5, 6"
  )
  # One dose per group for every interval (`dose ~ .`)
  expect_error(
    PKNCAdose(data.frame(id = 1:2, dose = c(5, -5)), dose ~ . | id),
    regexp = "Dose amounts (column 'dose') must not be negative; 1 row(s) of the dose data are: 2",
    fixed = TRUE,
    class = "pknca_error_dose_negative"
  )
  # A units column
  expect_error(
    PKNCAdose(data.frame(id = 1, time = 0, dose = units::set_units(-5, "mg")), dose ~ time | id),
    class = "pknca_error_dose_negative"
  )
  # Through PKNCAdata() with a data.frame and formula.dose
  expect_error(
    PKNCAdata(
      data.frame(id = 1, time = 0:2, conc = c(0, 2, 1)), data.frame(id = 1, time = 0, dose = -1),
      formula.conc = conc ~ time | id, formula.dose = dose ~ time | id
    ),
    class = "pknca_error_dose_negative"
  )
})

test_that("an excluded negative dose, a zero dose, and a missing dose are allowed", {
  d_dose <- data.frame(id = 1:2, time = 0, dose = c(1, -1), excl = c(NA, "bad dose"))
  expect_no_error(PKNCAdose(d_dose, dose ~ time | id, exclude = "excl"))
  # No dose amount at all
  expect_no_error(PKNCAdose(data.frame(id = 1, time = 0), ~ time | id))
  # A dose column that is not numeric is not checked here
  expect_no_error(PKNCAdose(data.frame(id = 1:2, time = 0, dose = c("1", "-2")), dose ~ time | id))
  # Zero and missing amounts are allowed: a zero dose gives 0 for cl.last and
  # totdose and NA ("Dose is zero") for dose-normalized parameters; a missing
  # dose gives NA for all of them
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4, 8), conc = c(0, 10, 8, 4, 2))
  intervals <- data.frame(start = 0, end = Inf, cl.last = TRUE, auclast.dn = TRUE, cmax.dn = TRUE, totdose = TRUE)
  for (current in list(list(dose = 0, expected = c(cl.last = 0, auclast.dn = NA_real_, cmax.dn = NA_real_, totdose = 0)),
                       list(dose = NA_real_, expected = c(cl.last = NA_real_, auclast.dn = NA_real_, cmax.dn = NA_real_, totdose = NA_real_)))) {
    o_data <-
      PKNCAdata(
        PKNCAconc(d_conc, conc ~ time | id),
        PKNCAdose(data.frame(id = 1, time = 0, dose = current$dose), dose ~ time | id),
        intervals = intervals
      )
    res <- as.data.frame(suppressMessages(pk.nca(o_data)))
    value <- stats::setNames(res$PPORRES, res$PPTESTCD)
    expect_equal(value[names(current$expected)], current$expected, info = as.character(current$dose))
  }
})

test_that("pk.nca refuses a dose made negative after PKNCAdose", {
  o_dose <- PKNCAdose(data.frame(id = 1, time = 0, dose = 1), dose ~ time | id)
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(id = 1, time = 0:2, conc = c(0, 2, 1)), conc ~ time | id),
      dplyr::mutate(o_dose, dose = -dose),
      intervals = data.frame(start = 0, end = Inf, cmax.dn = TRUE)
    )
  expect_error(
    pk.nca(o_data),
    regexp = "Dose amounts (column 'dose') must not be negative; 1 row(s) of the dose data are: 1",
    fixed = TRUE,
    class = "pknca_error_dose_negative"
  )
})

# The durations of the doses, from PKNCAdose(rate = ) on `d_dose`
rate_durations <- function(d_dose, formula = dose ~ time | id, rate = "rate") {
  o_dose <- PKNCAdose(d_dose, formula, route = "intravascular", rate = rate)
  as.data.frame(o_dose)[[o_dose$columns$duration]]
}

test_that("a rate column gives each dose its own duration, with any number of rows", {
  expect_equal(rate_durations(data.frame(id = 1, time = 0, dose = 10, rate = 5)), 2)
  expect_equal(rate_durations(data.frame(id = 1:2, time = 0, dose = c(10, 20), rate = c(5, 4))), c(2, 5))
  expect_equal(rate_durations(data.frame(id = 1:3, time = 0, dose = c(10, 20, 30), rate = c(5, 4, 3))), c(2, 5, 10))
  # One rate for every dose
  expect_equal(rate_durations(data.frame(id = 1:2, time = 0, dose = c(10, 20)), rate = 2), c(5, 10))
  # A missing rate, a rate of zero, or a missing dose amount gives no valid
  # duration
  for (d_dose in list(
    data.frame(id = 1:2, time = 0, dose = c(10, 20), rate = c(5, NA)),
    data.frame(id = 1:2, time = 0, dose = c(10, 20), rate = c(5, 0)),
    data.frame(id = 1:2, time = 0, dose = c(10, NA), rate = c(5, 4))
  )) {
    expect_error(rate_durations(d_dose), class = "pknca_error_dose_invalid_duration")
  }
  # Without a dose amount, a rate cannot give a duration
  for (n in 1:2) {
    expect_error(
      rate_durations(data.frame(id = seq_len(n), time = 0, rate = 5), formula = ~ time | id),
      regexp = "`rate` needs the dose amount",
      class = "pknca_error_rate_without_dose"
    )
  }
})

# The durations of the doses of a PKNCAdose object
dose_test_duration <- function(object) {
  as.data.frame(object)[[object$columns$duration]]
}

test_that("setDuration() with a rate takes the dose column by default, or the dose amounts", {
  o_dose <- PKNCAdose(data.frame(id = 1:2, time = 0, dose = c(10, 20)), dose ~ time | id, route = "intravascular")
  expect_equal(dose_test_duration(setDuration(o_dose, rate = 5)), c(2, 4))
  expect_equal(dose_test_duration(setDuration(o_dose, rate = 5, dose = c(20, 40))), c(4, 8))
  # A missing dose amount gives no duration
  expect_error(setDuration(o_dose, rate = 5, dose = NA), class = "pknca_error_rate_without_dose")
})

test_that("PKNCAdose() refuses grouping columns named for linkage columns and warns on _ref suffixes", {
  d <- data.frame(subject = 1, subject_ref = 1, time = 0, dose = 1)
  expect_no_warning(
    expect_error(
      PKNCAdose(d, dose ~ time | subject + subject_ref),
      regexp = "Rename: subject_ref$",
      class = "pknca_error_group_col_ref_reserved"
    )
  )
  d$cl.obs_ref <- 1
  expect_no_warning(
    expect_error(
      PKNCAdose(d, dose ~ time | cl.obs_ref + subject),
      regexp = "Rename: cl.obs_ref$",
      class = "pknca_error_group_col_ref_reserved"
    )
  )
  d$arm_ref <- "A"
  d$arm_ref_vary <- "B"
  expect_no_warning(
    expect_warning(
      o_dose_ref <- PKNCAdose(d, dose ~ time | arm_ref + subject),
      regexp = "arm_ref",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_equal(o_dose_ref$columns$groups$group_vars, c("arm_ref", "subject"))
  expect_no_warning(
    expect_warning(
      o_dose_both <- PKNCAdose(d, dose ~ time | arm_ref + arm_ref_vary + subject),
      regexp = "arm_ref, arm_ref_vary",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_equal(
    o_dose_both$columns$groups$group_vars,
    c("arm_ref", "arm_ref_vary", "subject")
  )
})

test_that("PKNCAdose uses existing route and duration columns when arguments are omitted", {
  d_dose <- data.frame(
    subject = 1,
    time = 0,
    dose = 100,
    route = "intravascular",
    duration = 2
  )
  expect_message(
    expect_message(
      o_dose <- PKNCAdose(d_dose, dose ~ time | subject),
      class = "pknca_message_foundcolumn_route"
    ),
    class = "pknca_message_foundcolumn_duration"
  )
  expect_equal(o_dose$data$route, "intravascular")
  expect_equal(o_dose$data$duration, 2)
  expect_equal(o_dose$columns$route, "route")
  expect_equal(o_dose$columns$duration, "duration")

  # pk.nca() treats the dose as an IV infusion and calculates ceoi at time 2
  d_conc <- data.frame(
    subject = 1,
    time = c(0, 1, 2, 4, 8, 12),
    conc = c(0, 5, 10, 6, 3, 1.5)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_data <- PKNCAdata(o_conc, o_dose)
  expect_true(isTRUE(o_data$intervals$ceoi))
  expect_false(isTRUE(o_data$intervals$c0))
  res <- as.data.frame(pk.nca(o_data))
  expect_equal(res$PPORRES[res$PPTESTCD == "ceoi"], 10)

  # Multiple rows with mixed routes and durations are preserved
  d_dose_multi <- data.frame(
    subject = c(1, 2),
    time = c(0, 0),
    dose = c(100, 100),
    route = c("intravascular", "extravascular"),
    duration = c(2, 0)
  )
  o_multi <- suppressMessages(PKNCAdose(d_dose_multi, dose ~ time | subject))
  expect_equal(o_multi$data$route, c("intravascular", "extravascular"))
  expect_equal(o_multi$data$duration, c(2, 0))
})

test_that("PKNCAdose writes silent defaults without columns and lets explicit arguments win", {
  d_plain <- data.frame(subject = 1, time = 0, dose = 100)
  expect_no_message(o_default <- PKNCAdose(d_plain, dose ~ time | subject))
  expect_equal(o_default$data$route, "extravascular")
  expect_equal(o_default$data$duration, 0)

  # Explicit route and duration values override existing columns of those names
  d_dose <- data.frame(
    subject = 1,
    time = 0,
    dose = 100,
    route = "intravascular",
    duration = 2
  )
  expect_no_message(
    o_override <- PKNCAdose(
      d_dose,
      dose ~ time | subject,
      route = "extravascular",
      duration = 0
    )
  )
  expect_equal(o_override$data$route, "extravascular")
  expect_equal(o_override$data$duration, 0)

  # Overriding only route keeps the existing duration column
  expect_message(
    o_route_only <- PKNCAdose(
      d_dose,
      dose ~ time | subject,
      route = "extravascular"
    ),
    class = "pknca_message_foundcolumn_duration"
  )
  expect_equal(o_route_only$data$route, "extravascular")
  expect_equal(o_route_only$data$duration, 2)

  # Explicit rate overrides an existing duration column
  expect_message(
    o_rate <- PKNCAdose(d_dose, dose ~ time | subject, rate = 25),
    class = "pknca_message_foundcolumn_route"
  )
  expect_equal(o_rate$data$route, "intravascular")
  expect_equal(o_rate$data$duration, 4)
})

test_that("PKNCAdose validates existing route and duration columns", {
  d_bad_route <- data.frame(
    subject = 1,
    time = 0,
    dose = 100,
    route = "oral"
  )
  expect_message(
    expect_error(
      PKNCAdose(d_bad_route, dose ~ time | subject),
      class = "pknca_error_invalid_route"
    ),
    class = "pknca_message_foundcolumn_route"
  )

  d_na_route <- data.frame(
    subject = 1,
    time = 0,
    dose = 100,
    route = NA_character_
  )
  expect_error(
    suppressMessages(PKNCAdose(d_na_route, dose ~ time | subject)),
    class = "pknca_error_invalid_route"
  )

  for (bad_dur in list(Inf, -1, NA_real_, "two")) {
    d_bad_dur <- data.frame(
      subject = 1,
      time = 0,
      dose = 100,
      duration = bad_dur
    )
    expect_message(
      expect_error(
        PKNCAdose(d_bad_dur, dose ~ time | subject),
        class = "pknca_error_dose_invalid_duration"
      ),
      class = "pknca_message_foundcolumn_duration"
    )
  }
})

test_that("print.PKNCAdose returns x invisibly", {
  tmp.conc <- generate.conc(nsub = 2, ntreat = 2, time.points = 0:4)
  tmp.dose <- generate.dose(tmp.conc)
  mydose <- PKNCAdose(tmp.dose, formula = dose ~ time | treatment + ID)

  invisible(utils::capture.output(res_print <- withVisible(print(mydose))))
  expect_false(res_print$visible)
  expect_identical(res_print$value, mydose)

  invisible(utils::capture.output(
    res_print_n0 <- withVisible(print(mydose, n = 0))
  ))
  expect_false(res_print_n0$visible)
  expect_identical(res_print_n0$value, mydose)

  invisible(utils::capture.output(
    res_print_sum <- withVisible(print(mydose, summarize = TRUE))
  ))
  expect_false(res_print_sum$visible)
  expect_identical(res_print_sum$value, mydose)

  # Degenerate inputs: single row with NA dose and empty data
  dose_single <- PKNCAdose(
    data.frame(dose = NA_real_, time = 0, id = 1),
    dose ~ time | id
  )
  invisible(utils::capture.output(res_single <- withVisible(print(dose_single))))
  expect_false(res_single$visible)
  expect_identical(res_single$value, dose_single)

  dose_empty <- dose_single
  dose_empty$data <- dose_empty$data[0, , drop = FALSE]
  invisible(utils::capture.output(res_empty <- withVisible(print(dose_empty))))
  expect_false(res_empty$visible)
  expect_identical(res_empty$value, dose_empty)
})

test_that("summary.PKNCAdose summarizes formula, route, duration, and groups", {
  dose_one <- PKNCAdose(
    data.frame(dose = 100, time = 0, id = 1),
    dose ~ time | id
  )
  out_one <- utils::capture.output(res_one <- withVisible(summary(dose_one)))
  expect_false(res_one$visible)
  expect_identical(res_one$value, dose_one)
  expect_equal(
    out_one,
    c(
      "Formula for dose:",
      " dose ~ time | id",
      "Nominal time column is not specified.",
      "Route: extravascular",
      "Duration: 0",
      "",
      "Group summary:",
      " Group Name Count",
      "         id     1"
    )
  )

  # Mixed routes, durations, nominal time, and nested groups
  d_mixed <- data.frame(
    trt = c("A", "A", "B", "B"),
    id = c(1, 2, 1, 2),
    time = c(0, 0, 0, 0),
    nom_time = c(0, 0, 0, 0),
    dose = c(100, 100, 50, 50),
    route = c("extravascular", "extravascular", "intravascular", "intravascular"),
    duration = c(0, 0, 1, 2)
  )
  dose_mixed <- PKNCAdose(
    d_mixed,
    dose ~ time | trt + id,
    route = "route",
    duration = "duration",
    time.nominal = "nom_time"
  )
  out_mixed <- utils::capture.output(
    res_mixed <- withVisible(summary(dose_mixed))
  )
  expect_false(res_mixed$visible)
  expect_identical(res_mixed$value, dose_mixed)
  expect_equal(
    out_mixed,
    c(
      "Formula for dose:",
      " dose ~ time | trt + id",
      "Nominal time column is: nom_time",
      "Route: extravascular, intravascular",
      "Duration: 0 to 2",
      "",
      "Group summary:",
      " Group Name Count",
      "        trt     2",
      "         id     4"
    )
  )

  # difftime duration
  dose_dt <- PKNCAdose(
    data.frame(dose = 100, time = 0, id = 1),
    dose ~ time | id,
    route = "intravascular",
    duration = as.difftime(2, units = "hours")
  )
  out_dt <- utils::capture.output(summary(dose_dt))
  expect_equal(out_dt[4], "Route: intravascular")
  expect_equal(out_dt[5], "Duration: 2 hours")

  # difftime duration with repeated values and a missing value in one row
  dose_dt_na <- PKNCAdose(
    data.frame(dose = c(100, 100, 100), time = c(0, 0, 0), id = 1:3),
    dose ~ time | id,
    route = "intravascular",
    duration = as.difftime(2, units = "hours")
  )
  dose_dt_na$data$duration[3] <- NA
  out_dt_na <- utils::capture.output(summary(dose_dt_na))
  expect_equal(out_dt_na[5], "Duration: 2 hours (with NA)")

  # No groups and showing rows with n > 0 or n < -nrow
  dose_nogrp <- PKNCAdose(data.frame(dose = 100, time = 0), dose ~ time)
  out_nogrp <- utils::capture.output(summary(dose_nogrp, n = 1))
  expect_equal(out_nogrp[1], "Formula for dose:")
  expect_equal(out_nogrp[7], "No groups.")
  expect_equal(out_nogrp[9], "Data for dosing:")
  out_nogrp_neg <- utils::capture.output(summary(dose_nogrp, n = -5))
  expect_equal(out_nogrp_neg[9], "First 0 rows of dosing data:")

  # Degenerate inputs: empty data, single row with NA dose, and NA duration
  dose_empty <- dose_one
  dose_empty$data <- dose_empty$data[0, , drop = FALSE]
  out_empty <- utils::capture.output(
    res_empty <- withVisible(summary(dose_empty))
  )
  expect_false(res_empty$visible)
  expect_identical(res_empty$value, dose_empty)
  expect_equal(out_empty[4], "Route is not specified.")
  expect_equal(out_empty[5], "Duration is not specified.")

  dose_na_dur <- dose_one
  dose_na_dur$data$duration <- NA_real_
  out_na_dur <- utils::capture.output(summary(dose_na_dur))
  expect_equal(out_na_dur[5], "Duration: NA")
})

test_that("getDepVar and getIndepVar on PKNCAdose match across data.frame, tibble, and grouped data", {
  d_dose <- data.frame(
    trt = c("A", "A", "B"),
    ID = 1:3,
    time = c(0, 0, 0),
    dose = c(100, NA_real_, 50)
  )
  dose_df <- PKNCAdose(d_dose, dose ~ time | trt + ID)
  dose_grp <- dplyr::group_by(dose_df, ID)
  dose_tbl <- dplyr::ungroup(dose_grp)

  expect_s3_class(dose_grp$data, "grouped_df")
  expect_s3_class(dose_tbl$data, "tbl_df")
  expect_false(inherits(dose_tbl$data, "grouped_df"))

  # Two-sided formula
  expect_identical(getDepVar(dose_df), d_dose$dose)
  expect_identical(getDepVar(dose_tbl), d_dose$dose)
  expect_identical(getDepVar(dose_grp), d_dose$dose)
  expect_identical(getIndepVar(dose_df), d_dose$time)
  expect_identical(getIndepVar(dose_tbl), d_dose$time)
  expect_identical(getIndepVar(dose_grp), d_dose$time)

  # One-sided formulas (missing LHS or RHS)
  dose_nodose <- PKNCAdose(d_dose, ~ time | trt + ID)
  dose_nodose_grp <- dplyr::group_by(dose_nodose, ID)
  dose_nodose_tbl <- dplyr::ungroup(dose_nodose_grp)
  expect_identical(getDepVar(dose_nodose_tbl), rep(NA_integer_, 3))
  expect_identical(getDepVar(dose_nodose_grp), rep(NA_integer_, 3))
  expect_identical(getIndepVar(dose_nodose_tbl), d_dose$time)
  expect_identical(getIndepVar(dose_nodose_grp), d_dose$time)

  dose_notime <- PKNCAdose(d_dose, dose ~ . | trt + ID)
  dose_notime_grp <- dplyr::group_by(dose_notime, ID)
  dose_notime_tbl <- dplyr::ungroup(dose_notime_grp)
  expect_identical(getDepVar(dose_notime_tbl), d_dose$dose)
  expect_identical(getDepVar(dose_notime_grp), d_dose$dose)
  expect_identical(getIndepVar(dose_notime_tbl), rep(NA_integer_, 3))
  expect_identical(getIndepVar(dose_notime_grp), rep(NA_integer_, 3))

  # Single-row degenerate input
  dose_one_grp <- dplyr::filter(dose_grp, ID == 1)
  dose_one_tbl <- dplyr::ungroup(dose_one_grp)
  expect_identical(getDepVar(dose_one_grp), 100)
  expect_identical(getDepVar(dose_one_tbl), 100)
  expect_identical(getIndepVar(dose_one_grp), 0)
  expect_identical(getIndepVar(dose_one_tbl), 0)

  # Zero-row degenerate input
  dose_zero_df <- dplyr::filter(dose_df, ID == 999)
  dose_zero_grp <- dplyr::filter(dose_grp, ID == 999)
  dose_zero_tbl <- dplyr::ungroup(dose_zero_grp)
  expect_identical(getDepVar(dose_zero_df), numeric(0))
  expect_identical(getDepVar(dose_zero_tbl), numeric(0))
  expect_identical(getDepVar(dose_zero_grp), numeric(0))
  expect_identical(getIndepVar(dose_zero_df), numeric(0))
  expect_identical(getIndepVar(dose_zero_tbl), numeric(0))
  expect_identical(getIndepVar(dose_zero_grp), numeric(0))

  # Zero-row one-sided formulas
  expect_identical(
    getDepVar(dplyr::filter(dose_nodose_grp, ID == 999)),
    integer(0)
  )
  expect_identical(
    getIndepVar(dplyr::filter(dose_notime_grp, ID == 999)),
    integer(0)
  )
})

test_that("negative dose is refused across plain, grouped, ungrouped, and joined paths", {
  d_conc <- data.frame(
    ID = rep(1:2, each = 4),
    time = rep(c(0, 1, 2, 4), 2),
    conc = c(0, 10, 5, 2, 0, 8, 4, 1)
  )
  d_dose <- data.frame(ID = 1:2, time = 0, dose = 100)
  iv <- data.frame(start = 0, end = 4, cl.last = TRUE)
  o_conc <- PKNCAconc(d_conc, conc ~ time | ID)
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID)

  # Plain constructor and plain mutate
  expect_error(
    PKNCAdose(data.frame(ID = 1, time = 0, dose = -10), dose ~ time | ID),
    class = "pknca_error_dose_negative"
  )
  dose_plain <- dplyr::mutate(o_dose, dose = -10)
  expect_error(
    pk.nca(PKNCAdata(o_conc, dose_plain, intervals = iv)),
    class = "pknca_error_dose_negative"
  )

  # Grouped mutate
  dose_grouped <- dplyr::mutate(dplyr::group_by(o_dose, ID), dose = -10)
  expect_s3_class(dose_grouped$data, "grouped_df")
  expect_error(
    pk.nca(PKNCAdata(o_conc, dose_grouped, intervals = iv)),
    class = "pknca_error_dose_negative"
  )

  # Grouped -> mutate -> ungroup
  dose_ungrouped <- dplyr::ungroup(dose_grouped)
  expect_s3_class(dose_ungrouped$data, "tbl_df")
  expect_false(inherits(dose_ungrouped$data, "grouped_df"))
  expect_error(
    pk.nca(PKNCAdata(o_conc, dose_ungrouped, intervals = iv)),
    class = "pknca_error_dose_negative"
  )

  # Joined (plain and tibble/grouped)
  mult_tbl <- tibble::tibble(ID = 1:2, mult = c(-1, 1))
  dose_join_plain <- dplyr::mutate(
    dplyr::left_join(o_dose, mult_tbl, by = "ID"),
    dose = dose * mult
  )
  expect_error(
    pk.nca(PKNCAdata(o_conc, dose_join_plain, intervals = iv)),
    class = "pknca_error_dose_negative"
  )

  dose_join_tbl <- dplyr::mutate(
    dplyr::left_join(dplyr::ungroup(dplyr::group_by(o_dose, ID)), mult_tbl, by = "ID"),
    dose = dose * mult
  )
  expect_s3_class(dose_join_tbl$data, "tbl_df")
  expect_error(
    pk.nca(PKNCAdata(o_conc, dose_join_tbl, intervals = iv)),
    class = "pknca_error_dose_negative"
  )

  extra_row <- data.frame(
    ID = 3L,
    time = 0,
    dose = -5,
    exclude = NA_character_,
    route = "extravascular",
    duration = 0
  )
  dose_full_join <- dplyr::full_join(
    dplyr::group_by(o_dose, ID),
    extra_row,
    by = c("ID", "time", "dose", "exclude", "route", "duration")
  )
  expect_error(
    pk.nca(PKNCAdata(o_conc, dose_full_join, intervals = iv)),
    class = "pknca_error_dose_negative"
  )

  # Non-negative, zero, NA, and excluded negative doses remain allowed on tibbles
  dose_ok <- dplyr::ungroup(
    dplyr::mutate(
      dplyr::group_by(o_dose, ID),
      dose = ifelse(ID == 1, 0, NA_real_)
    )
  )
  expect_no_error(assert_dose_not_negative(dose_ok))

  dose_excl <- dplyr::ungroup(
    dplyr::mutate(
      dplyr::group_by(o_dose, ID),
      dose = ifelse(ID == 1, -10, 100),
      exclude = ifelse(ID == 1, "bad", NA_character_)
    )
  )
  expect_no_error(assert_dose_not_negative(dose_excl))
})

test_that("PKNCAdose() keeps factor doseu column as given", {
  d_char <- data.frame(
    subject = c(1L, 2L),
    time = c(0, 0),
    dose = c(100, 200),
    du = c("mg", "ug"),
    g = c(1, 2),
    stringsAsFactors = FALSE
  )
  d_fac <- d_char
  d_fac$du <- factor(d_char$du, levels = c("unused", "ug", "mg"))

  o_char <- PKNCAdose(d_char, dose ~ time | subject, doseu = "du")
  o_fac <- PKNCAdose(d_fac, dose ~ time | subject, doseu = "du")
  expect_identical(o_fac$columns$doseu, structure("du", unit_type = "column"))
  expect_identical(o_fac$columns, o_char$columns)
  expect_identical(o_fac$units, list())
  expect_true(is.factor(o_fac$data$du))
  expect_identical(o_fac$data$du, d_fac$du)

  # Ordered factor, single row, and NA values
  d_ord_fac <- data.frame(
    dose = 100,
    time = 0,
    du = ordered(NA_character_, levels = c("unused", "mg"))
  )
  o_ord_fac <- PKNCAdose(d_ord_fac, dose ~ time, doseu = "du")
  expect_identical(o_ord_fac$columns$doseu, structure("du", unit_type = "column"))
  expect_identical(o_ord_fac$units, list())
  expect_true(is.ordered(o_ord_fac$data$du))
  expect_identical(o_ord_fac$data$du, d_ord_fac$du)

  # Numeric column sharing a unit name stays a unit value, not a column
  o_num <- PKNCAdose(d_fac, dose ~ time | subject, doseu = "g")
  expect_null(o_num$columns$doseu)
  expect_identical(o_num$units$doseu, structure("g", unit_type = "value"))

  # doseu_pref stays a unit value and matches character column
  o_pref_char <- PKNCAdose(
    d_char,
    dose ~ time | subject,
    doseu = "du",
    doseu_pref = "mg"
  )
  o_pref_fac <- PKNCAdose(
    d_fac,
    dose ~ time | subject,
    doseu = "du",
    doseu_pref = "mg"
  )
  expect_identical(o_pref_fac$columns, o_pref_char$columns)
  expect_identical(o_pref_fac$units, o_pref_char$units)
  expect_identical(o_pref_fac$data$du, d_fac$du)
})

test_that("PKNCAdose() rejects misspelled and invalid time.nominal arguments", {
  d_dose <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    nom_time = 0
  )
  err_typo <- expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, time.nominal = "tmie"),
    class = "pknca_error_timenominal_not_in_data"
  )
  expect_identical(
    conditionMessage(err_typo),
    "time.nominal, if given, must be a column name in the input data (not found: 'tmie')."
  )

  for (bad in list(NA, NA_character_, "", NULL, 1, c("nom_time", "time"))) {
    expect_error(
      PKNCAdose(d_dose, dose ~ time | subject, time.nominal = bad),
      class = "pknca_error_timenominal_not_in_data"
    )
  }
})

test_that("every column argument of PKNCAdose() rejects a misspelled column name", {
  # Account for every formal argument of PKNCAdose.data.frame() so new column
  # arguments cannot be added without being covered here.
  non_unit_col_args <- c(
    "formula", "route", "rate", "duration", "time.nominal", "exclude"
  )
  unit_col_or_val_args <- "doseu"
  other_args <- c("data", "...", "doseu_pref")
  expect_setequal(
    names(formals(PKNCAdose.data.frame)),
    c(non_unit_col_args, unit_col_or_val_args, other_args)
  )

  d_dose <- data.frame(
    subject = 1L,
    treatment = "A",
    time = 0,
    dose = 100,
    nom_time = 0,
    excl = NA_character_,
    rt = "intravascular",
    dur = 1,
    r = 100,
    stringsAsFactors = FALSE
  )

  # Formula positions: LHS, RHS, groups
  expect_error(
    PKNCAdose(d_dose, misspelled ~ time | treatment + subject),
    regexp = "'misspelled'",
    class = "pknca_error_formula_lhs_not_in_data"
  )
  expect_error(
    PKNCAdose(d_dose, dose ~ misspelled | treatment + subject),
    regexp = "'misspelled'",
    class = "pknca_error_formula_rhs_not_in_data"
  )
  expect_error(
    PKNCAdose(d_dose, dose ~ time | misspelled + subject),
    regexp = "'misspelled'",
    class = "pknca_error_groups_not_in_data"
  )

  # Named column-only and column-or-value arguments
  expect_error(
    PKNCAdose(d_dose, dose ~ time | treatment + subject, route = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_invalid_route"
  )
  err_rate <- expect_error(
    PKNCAdose(d_dose, dose ~ time | treatment + subject, rate = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_dose_invalid_rate"
  )
  expect_s3_class(err_rate, "pknca_error_dose_invalid_duration")
  expect_error(
    PKNCAdose(d_dose, dose ~ time | treatment + subject, duration = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_dose_invalid_duration"
  )
  expect_error(
    PKNCAdose(d_dose, dose ~ time | treatment + subject, time.nominal = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_timenominal_not_in_data"
  )
  expect_error(
    PKNCAdose(d_dose, dose ~ time | treatment + subject, exclude = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_exclude_not_in_data"
  )

  # Unit argument treats an unrecognized string as a literal unit value
  o_u <- PKNCAdose(d_dose, dose ~ time | treatment + subject, doseu = "misspelled")
  expect_null(o_u$columns$doseu)
  expect_identical(
    o_u$units$doseu,
    structure("misspelled", unit_type = "value")
  )
})

test_that("PKNCAdose() and setDuration() report missing columns and non-numeric rate/dose clearly", {
  d_dose <- data.frame(
    subject = c(1L, 2L),
    time = c(0, 0),
    dose = c(100, 200),
    bad_rate = c("fast", "slow"),
    bad_dose = c("100", "200"),
    stringsAsFactors = FALSE
  )

  # Misspelled rate column names the column and signals classed error
  err_rate <- expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, rate = "misspelled"),
    class = "pknca_error_dose_invalid_rate"
  )
  expect_s3_class(err_rate, "pknca_error_dose_invalid_duration")
  expect_identical(
    conditionMessage(err_rate),
    "rate must be numeric or a column name in the input data (not found: 'misspelled')."
  )

  # Empty string rate and duration name the missing column
  err_rate_empty <- expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, rate = ""),
    class = "pknca_error_dose_invalid_rate"
  )
  expect_identical(
    conditionMessage(err_rate_empty),
    "rate must be numeric or a column name in the input data (not found: '')."
  )
  err_dur <- expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, duration = "misspelled"),
    class = "pknca_error_dose_invalid_duration"
  )
  expect_identical(
    conditionMessage(err_dur),
    paste0(
      "duration must be numeric without missing (NA) or infinite values, ",
      "and all values must be >= 0 (column 'misspelled' was not found in the input data)."
    )
  )

  # Existing non-numeric rate column, character vector rate, and degenerate rates
  err_rate_col <- expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, rate = "bad_rate"),
    class = "pknca_error_dose_invalid_rate"
  )
  expect_s3_class(err_rate_col, "pknca_error_dose_invalid_duration")
  expect_identical(
    conditionMessage(err_rate_col),
    "rate (column 'bad_rate') must be numeric (got character)."
  )
  err_rate_vec <- expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, rate = c("fast", "slow")),
    class = "pknca_error_dose_invalid_rate"
  )
  expect_identical(
    conditionMessage(err_rate_vec),
    "rate must be numeric (got character)."
  )
  expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, rate = NA_character_),
    class = "pknca_error_dose_invalid_rate"
  )
  expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, rate = NA),
    class = "pknca_error_dose_invalid_duration"
  )
  expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, rate = numeric(0)),
    class = "pknca_error_invalid_column_value"
  )

  # Single-row data with misspelled rate
  d_one <- d_dose[1L, , drop = FALSE]
  expect_error(
    PKNCAdose(d_one, dose ~ time | subject, rate = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_dose_invalid_rate"
  )

  # Misspelled or non-numeric dose with rate
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  err_dose_col <- expect_error(
    setDuration(o_dose, rate = 5, dose = "misspelled"),
    class = "pknca_error_dose_invalid_duration"
  )
  expect_identical(
    conditionMessage(err_dose_col),
    "dose must be numeric or a column name in the input data (not found: 'misspelled')."
  )
  err_dose_char <- expect_error(
    PKNCAdose(d_dose, bad_dose ~ time | subject, rate = 5),
    class = "pknca_error_dose_invalid_duration"
  )
  expect_identical(
    conditionMessage(err_dose_char),
    "dose (column 'bad_dose') must be numeric (got character)."
  )

  # Route error names misspelled column and invalid column values
  err_route_typo <- expect_error(
    PKNCAdose(d_dose, dose ~ time | subject, route = "misspelled"),
    class = "pknca_error_invalid_route"
  )
  expect_identical(
    conditionMessage(err_route_typo),
    paste0(
      "route must have values of either 'extravascular' or 'intravascular'.  ",
      "Please set to one of those values and retry.  ",
      "Invalid value(s): 'misspelled' (not found as a column name in the input data)."
    )
  )
  d_bad_routes <- data.frame(
    subject = 1:6,
    time = 0,
    dose = 100,
    route = c("r1", "r2", "r3", "r4", "r5", "r6"),
    stringsAsFactors = FALSE
  )
  err_route_many <- expect_error(
    suppressMessages(PKNCAdose(d_bad_routes, dose ~ time | subject)),
    class = "pknca_error_invalid_route"
  )
  expect_identical(
    conditionMessage(err_route_many),
    paste0(
      "route must have values of either 'extravascular' or 'intravascular'.  ",
      "Please set to one of those values and retry.  ",
      "Invalid value(s): 'r1', 'r2', 'r3', 'r4', 'r5', ...."
    )
  )

  # Formula missing columns name every missing variable
  err_lhs <- expect_error(
    PKNCAdose(d_dose, bad_lhs ~ time | subject),
    class = "pknca_error_formula_lhs_not_in_data"
  )
  expect_identical(
    conditionMessage(err_lhs),
    "The left side formula must be a variable in the data, empty, or '.' (not found: 'bad_lhs')."
  )
  err_rhs <- expect_error(
    PKNCAdose(d_dose, dose ~ bad_rhs | subject),
    class = "pknca_error_formula_rhs_not_in_data"
  )
  expect_identical(
    conditionMessage(err_rhs),
    "The right side formula must be a variable in the data or '.' (not found: 'bad_rhs')."
  )
  err_grp <- expect_error(
    PKNCAdose(d_dose, dose ~ time | bad_g1 + bad_g2),
    class = "pknca_error_groups_not_in_data"
  )
  expect_identical(
    conditionMessage(err_grp),
    "All of the variables in the groups must be in the data (not found: 'bad_g1', 'bad_g2')."
  )
})

test_that("print.PKNCAdose with summarize = TRUE prints n dosing rows", {
  tmp_conc <- generate.conc(nsub = 5, ntreat = 2, time.points = 0:4)
  tmp_dose <- generate.dose(tmp_conc)
  mydose <- PKNCAdose(tmp_dose, formula = dose ~ time | treatment + ID)

  out_default <- utils::capture.output(print(mydose, summarize = TRUE))
  expect_true(any(grepl("Number unique entries in each group:", out_default, fixed = TRUE)))
  expect_true(any(grepl("First 6 rows of dosing data:", out_default, fixed = TRUE)))

  out_n2 <- utils::capture.output(print(mydose, n = 2, summarize = TRUE))
  expect_true(any(grepl("Number unique entries in each group:", out_n2, fixed = TRUE)))
  expect_true(any(grepl("First 2 rows of dosing data:", out_n2, fixed = TRUE)))

  out_n0 <- utils::capture.output(print(mydose, n = 0, summarize = TRUE))
  expect_true(any(grepl("Number unique entries in each group:", out_n0, fixed = TRUE)))
  expect_false(any(grepl("rows of dosing data:", out_n0, fixed = TRUE)))
})
