test_that("PKNCAconc expected errors", {
  tmp.conc <- generate.conc(nsub=1, ntreat=1, time.points=0:24)
  tmp.conc$foo <- "A"
  expect_error(
    PKNCAconc(conc~time, volume="foo", data=tmp.conc),
    regexp="Volume must be numeric"
  )
  expect_error(
    PKNCAconc(conc~time, duration="foo", data=tmp.conc),
    regexp="duration must be numeric without missing (NA) or infinite values, and all values must be >= 0",
    fixed=TRUE
  )
})

test_that("PKNCAconc does not error for excluded, invalid times (#310)", {
  # Missing time points that are excluded are not checked
  tmp.conc <- data.frame(time = c(1, NA), conc = c(1, NA), exclude = c(NA, "foo"))
  expect_no_error(PKNCAconc(conc~time, data = tmp.conc, exclude = "exclude"))

  # Exclude column can be not defined (NULL)
  tmp.conc <- data.frame(time = c(1, 2), conc = c(1, 2))
  expect_no_error(PKNCAconc(conc~time, data = tmp.conc, exclude = NULL))
})

test_that("PKNCAconc", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp.conc.analyte <- generate.conc(nsub=5, ntreat=2, time.points=0:24,
                                    nanalytes=2)
  tmp.conc.study <- generate.conc(nsub=5, ntreat=2, time.points=0:24,
                                  nstudies=2)
  tmp.conc.analyte.study <- generate.conc(nsub=5, ntreat=2, time.points=0:24,
                                          nanalytes=2, nstudies=2)
  # Data exists
  expect_error(PKNCAconc(data.frame()),
               regexp="data must have at least one row.",
               info="PKNCAconc requires data")

  # Variables present
  expect_error(
    PKNCAconc(tmp.conc, formula=XXX~time|treatment+ID),
    regexp="All of the variables in the formula must be in the data.  Missing: XXX",
    info="All formula parameters must be in the data (LHS)"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula=conc~XXX|treatment+ID),
    regexp="All of the variables in the formula must be in the data.  Missing: XXX",
    info="All formula parameters must be in the data (RHS)"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula=conc~time|XXX+ID),
    regexp="All of the variables in the formula must be in the data.  Missing: XXX",
    info="All formula parameters must be in the data (groups)"
  )

  # Formula structure and required LHS/RHS variables
  expect_error(
    PKNCAconc(tmp.conc, formula = conc + ID ~ time | treatment + ID),
    regexp = "'conc \\+ ID'",
    class = "pknca_error_formula_structure",
    info = "Multiple variables on LHS fail formula structure check"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ time + ID | treatment + ID),
    regexp = "'time \\+ ID'",
    class = "pknca_error_formula_structure",
    info = "Multiple variables on RHS fail formula structure check"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = ~ time | treatment + ID),
    regexp = "The left hand side of the formula must have exactly one variable",
    class = "pknca_error_conc_formula_lhs",
    info = "PKNCAconc requires a concentration variable (cannot omit LHS)"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = . ~ time | treatment + ID),
    regexp = "The left hand side of the formula must have exactly one variable",
    class = "pknca_error_conc_formula_lhs",
    info = "PKNCAconc requires a concentration variable (cannot use '.' on LHS)"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ . | treatment + ID),
    regexp = "The right hand side of the formula \\(excluding groups\\) must have exactly one variable",
    class = "pknca_error_conc_formula_rhs",
    info = "PKNCAconc requires a time variable (cannot use '.' on RHS)"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = log(conc) ~ time | treatment + ID),
    regexp = "'log\\(conc\\)'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ I(time / 24) | treatment + ID),
    regexp = "'I\\(time/24\\)'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(
      tmp.conc.analyte,
      formula = conc ~ time | (treatment + ID) / analyte
    ),
    regexp = "'\\(treatment \\+ ID\\)'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(
      tmp.conc.analyte,
      formula = conc ~ time | treatment / ID / analyte
    ),
    regexp = "'treatment/ID/analyte'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ time | treatment + ID + ID),
    regexp = "'ID'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(
      tmp.conc.analyte,
      formula = conc ~ time | treatment + ID / treatment
    ),
    regexp = "'treatment'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ time | time),
    regexp = "'time'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ time | conc),
    regexp = "'conc'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ conc | ID),
    regexp = "'conc'",
    class = "pknca_error_formula_structure"
  )

  # Backticked column names work across LHS, RHS, and groups
  d_bt <- data.frame(
    `my conc` = c(0, 2, 1),
    `my time` = c(0, 1, 2),
    `my study` = "S1",
    `my subject` = 1,
    `my analyte` = "A",
    check.names = FALSE
  )
  o_bt <- PKNCAconc(
    d_bt,
    formula = `my conc` ~ `my time` | `my study` + `my subject` / `my analyte`
  )
  expect_equal(o_bt$columns$concentration, "my conc")
  expect_equal(o_bt$columns$time, "my time")
  expect_equal(o_bt$columns$groups$group_vars, c("my study", "my subject"))
  expect_equal(o_bt$columns$groups$group_analyte, "my analyte")
  expect_equal(o_bt$columns$subject, "my subject")
  expect_error(
    PKNCAconc(
      d_bt,
      formula = `my conc` ~ `my time` | `my study` + `my study`
    ),
    regexp = "'my study'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(
      d_bt,
      formula = `my conc` ~ `my time` | `my study` + `my subject` / `my study`
    ),
    regexp = "'my study'",
    class = "pknca_error_formula_structure"
  )
  expect_error(
    PKNCAconc(
      d_bt,
      formula = `my conc` ~ `my conc` | `my subject`
    ),
    regexp = "'my conc'",
    class = "pknca_error_formula_structure"
  )

  # Subject assignment
  expect_equal(PKNCAconc(tmp.conc.analyte, formula=conc~time|treatment+ID/analyte),
               PKNCAconc(tmp.conc.analyte, formula=conc~time|treatment+ID/analyte, subject="ID"))
  expect_error(
    PKNCAconc(tmp.conc.analyte, formula=conc~time|treatment+ID/analyte, subject=5),
    regexp="Must be of type 'string'"
  )
  expect_error(
    PKNCAconc(tmp.conc.analyte, formula=conc~time|treatment+ID/analyte, subject=c("", "foo")),
    regexp="Must have length 1"
  )
  expect_error(PKNCAconc(tmp.conc.analyte, formula=conc~time|treatment+ID/analyte, subject="foo"),
               regexp="The subject parameter must map to a name in the data")

  # Keys must be unique
  expect_error(PKNCAconc(tmp.conc.analyte, formula=conc~time|treatment+ID),
               regexp="Rows that are not unique per group and time",
               info="Duplicated key rows")

  expect_equal(
    PKNCAconc(
      tmp.conc.analyte,
      formula=conc~time|treatment+ID/analyte
    ),
    PKNCAconc(
      dplyr::as_tibble(tmp.conc.analyte),
      formula=conc~time|treatment+ID/analyte
    ),
    info="tibble and data.frame classes both work and create identical objects"
  )
})

test_that("PKNCAconc with input other than data.frames", {
  tmp <- structure(list(), class="foo")
  captured_message <- tryCatch(as.data.frame(tmp), error=function(e) e$message)
  expect_error(PKNCAconc(tmp, formula=conc~time|treatment+ID),
               regexp=captured_message,
               fixed=TRUE,
               info="Attempt to coerce into a data.frame.")
})

test_that("model frame and parameter extractions", {
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  tmp_conc_single <- generate.conc(nsub=1, ntreat=1, time.points=0:24)

  expect_equal(model.frame(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)),
               tmp.conc[,c("conc", "time", "treatment", "ID")],
               info="model.frame.PKNCAconc extracts the correct components")
  expect_equal(getDepVar(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)),
               tmp.conc$conc,
               info="getDepVar.PKNCAconc extracts the correct component")
  expect_equal(getIndepVar(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)),
               tmp.conc$time,
               info="getIndepVar.PKNCAconc extracts the correct component")
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)),
               tmp.conc[,c("treatment", "ID")],
               info="getGroups.PKNCAconc extracts the correct components")

  tmp.conc <- generate.conc(nsub=5, ntreat=1, time.points=0:24)
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|ID)),
               tmp.conc[,"ID", drop=FALSE],
               info="getGroups.PKNCAconc returns a data.frame even with a single grouping level")
  # Levels
  tmp.conc <- generate.conc(nsub=5, ntreat=2, time.points=0:24)
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level=1),
               tmp.conc[,"treatment", drop=FALSE],
               info="getGroups.PKNCAconc the correct level (numeric scalar)")
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level=-1),
               tmp.conc[,"ID", drop=FALSE],
               info="getGroups.PKNCAconc the correct level (negative numeric scalar)")
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level=0),
               tmp.conc[, character(0), drop=FALSE],
               info="getGroups.PKNCAconc returns zero columns for level = 0")
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level=1:2),
               tmp.conc[,c("treatment", "ID"), drop=FALSE],
               info="getGroups.PKNCAconc the correct level (numeric vector)")
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level=2:1),
               tmp.conc[,c("ID", "treatment"), drop=FALSE],
               info="getGroups.PKNCAconc the correct level (numeric vector)")
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level="ID"),
               tmp.conc[,"ID", drop=FALSE],
               info="getGroups.PKNCAconc the correct level (character string scalar)")
  expect_equal(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level=c("ID", "treatment")),
               tmp.conc[,c("ID", "treatment"), drop=FALSE],
               info="getGroups.PKNCAconc the correct level (character string vector)")
  expect_error(getGroups.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID), level="foo"),
               regexp="Not all levels are listed in the group names",
               class="pknca_error_conc_missing_group_levels",
               info="getGroups.PKNCAconc gives an error if a group name is not present")

  expect_equal(
    group_vars.PKNCAconc(PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)),
    c("treatment", "ID")
  )
  expect_equal(
    group_vars.PKNCAconc(PKNCAconc(tmp_conc_single, formula=conc~time)),
    character(0),
    info="Ungrouped data works with group_vars"
  )
})

test_that("print.PKNCAconc", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  myconc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)

  expect_output(print.PKNCAconc(myconc),
                regexp="Formula for concentration:
 conc ~ time | treatment + ID
                With 2 subjects defined in the 'ID' column.
                Nominal time column is not specified.

                First 6 rows of concentration data:
                treatment ID time      conc
                Trt 1  1    0 0.0000000
                Trt 1  1    1 0.7052248
                Trt 1  1    2 0.7144320
                Trt 1  1    3 0.8596094
                Trt 1  1    4 0.9998126
                Trt 1  1    5 0.7651474",
                info="Generic print.PKNCAconc works")
  expect_output(print.PKNCAconc(myconc, n=0),
                regexp="Formula for concentration:
 conc ~ time | treatment + ID
With 2 subjects defined in the 'ID' column.
Nominal time column is not specified.",
                info="print.PKNCAconc respects the n argument.")
  expect_output(print.PKNCAconc(myconc, n=-98),
                regexp="Formula for concentration:
 conc ~ time | treatment + ID
                With 2 subjects defined in the 'ID' column.
                Nominal time column is not specified.

                First 2 rows of concentration data:
                treatment ID time      conc
                Trt 1  1    0 0.0000000
                Trt 1  1    1 0.7052248",
                info="print.PKNCAconc accurately uses negative n argument.")
  out_neg_clamp <- utils::capture.output(print.PKNCAconc(myconc, n = -150))
  expect_true("First 0 rows of concentration data:" %in% out_neg_clamp)
  expect_false(any(grepl("First -[0-9]+ rows", out_neg_clamp)))

  tmp.conc <- generate.conc(nsub=1, ntreat=1, time.points=0:24)
  myconc <- PKNCAconc(tmp.conc, formula=conc~time)
  expect_output(
    print(myconc),
    regexp="As a single-subject dataset"
  )
  expect_output(
    print(myconc, summarize=TRUE),
    regexp="No groups\\."
  )
  expect_output(
    print(myconc, n=1e6),
    regexp="Data for concentration"
  )

  myconc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID, time.nominal="time")
  expect_output(
    print(myconc),
    regexp = "Nominal time column is: time"
  )
})

test_that("summary.PKNCAconc", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  myconc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID)

  expect_output(summary(myconc),
                regexp="Formula for concentration:
 conc ~ time | treatment + ID
                With 2 subjects defined in the 'ID' column.
                Nominal time column is not specified.

                Group summary:
                Group Name Count
                treatment     2
                ID     4",
                info="Generic summary.PKNCAconc works.")
})

test_that("PKNCAconc with exclusions", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.conc$excl <- NA_character_
  myconc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID, exclude="excl")
  expect_equal(
    myconc,
    structure(
      list(
        data=tmp.conc,
        formula=conc~time|treatment+ID,
        columns=
          list(
            concentration="conc",
            time="time",
            groups=
              list(
                group_vars=c("treatment", "ID"),
                group_analyte=character()
              ),
            subject="ID",
            exclude="excl"
          ),
        units = list()
      ),
      class=c("PKNCAconc", "list")
    )
  )
})

test_that("PKNCAconc with duration", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.conc$duration_test <- 0.1
  myconc <- PKNCAconc(tmp.conc,
                      formula=conc~time|treatment+ID,
                      duration="duration_test")
  expect_equal(
    myconc,
    structure(
      list(
        data=
          cbind(
            tmp.conc,
            data.frame(
              exclude=NA_character_
            )
          ),
        formula=conc~time|treatment+ID,
        columns=
          list(
            concentration="conc",
            time="time",
            groups=
              list(
                group_vars=c("treatment", "ID"),
                group_analyte=character()
              ),
            subject="ID",
            exclude="exclude",
            duration="duration_test"
          ),
        units = list()
      ),
      class=c("PKNCAconc", "list")
    )
  )
})

test_that("PKNCAconc with nominal time added", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.conc$tnom <- tmp.conc$time
  myconc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID, time.nominal="tnom")
  expect_equal(
    myconc,
    structure(
      list(
        data=
          cbind(
            tmp.conc,
            data.frame(
              exclude=NA_character_
            )
          ),
        formula=conc~time|treatment+ID,
        columns=
          list(
            concentration="conc",
            time="time",
            groups=
              list(
                group_vars=c("treatment", "ID"),
                group_analyte=character()
              ),
            subject="ID",
            exclude="exclude",
            time.nominal="tnom"
          ),
        units = list()
      ),
      class=c("PKNCAconc", "list")
    )
  )
  err_nom <- expect_error(
    PKNCAconc(tmp.conc, formula = conc ~ time | treatment + ID, time.nominal = "foo"),
    class = "pknca_error_timenominal_not_in_data"
  )
  expect_identical(
    conditionMessage(err_nom),
    "time.nominal, if given, must be a column name in the input data (not found: 'foo')."
  )
})

test_that("PKNCAconc with volume added", {
  tmp.conc <- generate.conc(nsub=2, ntreat=2, time.points=0:24)
  tmp.conc$vol <- seq_len(nrow(tmp.conc))
  myconc <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID, volume="vol")
  expect_equal(
    myconc,
    structure(
      list(data=cbind(tmp.conc,
                      data.frame(exclude=NA_character_)),
           formula=conc~time|treatment+ID,
           columns=list(
             concentration="conc",
             time="time",
             groups=
               list(
                 group_vars=c("treatment", "ID"),
                 group_analyte=character()
               ),
             subject="ID",
             exclude="exclude",
             volume="vol"
           ),
           units = list()
      ),
      class=c("PKNCAconc", "list"))
  )
  myconc_manual_vol <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID, volume=2)
  expect_equal(
    myconc_manual_vol,
    structure(
      list(data=cbind(tmp.conc,
                      data.frame(exclude=NA_character_,
                                 volume=2)),
           formula=conc~time|treatment+ID,
           columns=
             list(
               concentration="conc",
               time="time",
               groups=
                 list(
                   group_vars=c("treatment", "ID"),
                   group_analyte=character()
                 ),
               subject="ID",
               exclude="exclude",
               volume="volume"
             ),
           units = list()
      ),
      class=c("PKNCAconc", "list")
    )
  )
  myconc_manual_vol_vector <- PKNCAconc(tmp.conc, formula=conc~time|treatment+ID, volume=seq_len(nrow(tmp.conc)))
  expect_equal(
    myconc_manual_vol_vector,
    structure(
      list(
        data=
          cbind(
            tmp.conc,
            data.frame(
              exclude=NA_character_,
              volume=seq_len(nrow(tmp.conc))
            )
          ),
        formula=conc~time|treatment+ID,
        columns=
          list(
            concentration="conc",
            time="time",
            groups=
              list(
                group_vars=c("treatment", "ID"),
                group_analyte=character()
              ),
            subject="ID",
            exclude="exclude",
            volume="volume"
          ),
        units = list()
      ),
      class=c("PKNCAconc", "list")
    )
  )
})

test_that("as.data.frame.PKNCAconc", {
  tmp_conc <- generate.conc(nsub=1, ntreat=1, time.points=0:24)
  result_conc <- tmp_conc
  result_conc$exclude <- NA_character_
  expect_equal(
    as.data.frame(PKNCAconc(conc~time, data=tmp_conc)),
    result_conc
  )
})

test_that("PKNCAconc with sparse data", {
  d_sparse <-
    data.frame(
      id = c(1L, 2L, 3L, 1L, 2L, 3L, 1L, 2L, 3L, 4L, 5L, 6L, 4L, 5L, 6L, 7L, 8L, 9L, 7L, 8L, 9L),
      conc = c(0, 0, 0,  1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 3.03, 1.98, 2.22, 3.34, 1.3, 1.22, 3.54, 2.84, 2.55, 0.3, 0.0421, 0.231),
      time = c(0, 0, 0, 1, 1, 1, 6, 6, 6, 2, 2, 2, 10, 10, 10, 4, 4, 4, 24, 24, 24),
      dose = c(100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100)
    )
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse=TRUE)
  expect_true("data_sparse" %in% names(o_conc_sparse))
  expect_false("data" %in% names(o_conc_sparse))

  d_sparse_aug <- d_sparse
  d_sparse_aug$exclude <- NA_character_
  expect_equal(
    o_conc_sparse$data_sparse,
    d_sparse_aug
  )
})

test_that("print.PKNCAconc with sparse data", {
  d_sparse <-
    data.frame(
      id = c(1L, 2L, 3L, 1L, 2L, 3L, 1L, 2L, 3L, 4L, 5L, 6L, 4L, 5L, 6L, 7L, 8L, 9L, 7L, 8L, 9L),
      conc = c(0, 0, 0,  1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 3.03, 1.98, 2.22, 3.34, 1.3, 1.22, 3.54, 2.84, 2.55, 0.3, 0.0421, 0.231),
      time = c(0, 0, 0, 1, 1, 1, 6, 6, 6, 2, 2, 2, 10, 10, 10, 4, 4, 4, 24, 24, 24),
      dose = c(100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100)
    )
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse=TRUE)
  expect_output(print.PKNCAconc(o_conc_sparse),
                regexp="Formula for concentration:
 conc ~ time | id
Data are sparse PK.
With 9 subjects defined in the 'id' column.
Nominal time column is not specified.

First 6 rows of concentration data:
 id conc time dose exclude
  1 0.00    0  100    <NA>
  2 0.00    0  100    <NA>
  3 0.00    0  100    <NA>
  1 1.75    1  100    <NA>
  2 2.20    1  100    <NA>
  3 1.58    1  100    <NA>"
  )
})

test_that("Test uniqueness after excluding rows (#298)", {
  repeated_with_exclusion <-
    data.frame(
      conc = 1,
      time = c(0, 0),
      id = 1,
      exclude = c(NA, "duplicate")
    )

  expect_error(
    PKNCAconc(repeated_with_exclusion, conc~time|id),
    regexp="Rows that are not unique per group and time.*concentration"
  )
  expect_s3_class(
    PKNCAconc(repeated_with_exclusion, conc~time|id, exclude = "exclude"),
    class = "PKNCAconc"
  )
})

test_that("PKNCAconc units (#336)", {
  d <- data.frame(conc = 1, time = 0, concu_x = "A", timeu_x = "B", amountu_x = "C")

  # No units
  o_conc <- PKNCAconc(data = d, conc~time)
  expect_equal(o_conc$units, list())
  expect_null(o_conc$columns$concu)
  expect_null(o_conc$columns$timeu)
  expect_null(o_conc$columns$amountu)

  # Each unit column individually
  o_conc <- PKNCAconc(data = d, conc~time, concu = "concu_x")
  expect_equal(o_conc$units, list())
  expect_equal(o_conc$columns$concu, structure("concu_x", unit_type = "column"))
  expect_null(o_conc$columns$timeu)
  expect_null(o_conc$columns$amountu)

  o_conc <- PKNCAconc(data = d, conc~time, timeu = "timeu_x")
  expect_equal(o_conc$units, list())
  expect_null(o_conc$columns$concu)
  expect_equal(o_conc$columns$timeu, structure("timeu_x", unit_type = "column"))
  expect_null(o_conc$columns$amountu)

  o_conc <- PKNCAconc(data = d, conc~time, amountu = "amountu_x")
  expect_equal(o_conc$units, list())
  expect_null(o_conc$columns$concu)
  expect_null(o_conc$columns$timeu)
  expect_equal(o_conc$columns$amountu, structure("amountu_x", unit_type = "column"))

  # Each unit as a value, not a column
  o_conc <- PKNCAconc(data = d, conc~time, concu = "concu_y")
  expect_equal(o_conc$units, list(concu = structure("concu_y", unit_type = "value")))
  expect_null(o_conc$columns$concu)
  expect_null(o_conc$columns$timeu)
  expect_null(o_conc$columns$amountu)

  o_conc <- PKNCAconc(data = d, conc~time, timeu = "timeu_y")
  expect_equal(o_conc$units, list(timeu = structure("timeu_y", unit_type = "value")))
  expect_null(o_conc$columns$concu)
  expect_null(o_conc$columns$timeu)
  expect_null(o_conc$columns$amountu)

  o_conc <- PKNCAconc(data = d, conc~time, amountu = "amountu_y")
  expect_equal(o_conc$units, list(amountu = structure("amountu_y", unit_type = "value")))
  expect_null(o_conc$columns$concu)
  expect_null(o_conc$columns$timeu)
  expect_null(o_conc$columns$amountu)

  # Preferred units
  expect_error(
    PKNCAconc(data = d, conc~time, concu_pref = "concu_z"),
    regexp = "Preferred units may not be set unless original units are set: concu_pref"
  )
  o_conc <- PKNCAconc(data = d, conc~time, concu = "concu_y", concu_pref = "concu_z")
  expect_equal(
    o_conc$units,
    list(
      concu = structure("concu_y", unit_type = "value"),
      concu_pref = structure("concu_z", unit_type = "value")
    )
  )
  expect_null(o_conc$columns$concu)
  expect_null(o_conc$columns$timeu)
  expect_null(o_conc$columns$amountu)

  o_conc <- PKNCAconc(data = d, conc~time, concu = "concu_x", concu_pref = "concu_z")
  expect_equal(o_conc$units, list(concu_pref = structure("concu_z", unit_type = "value")))
  expect_equal(
    o_conc$columns$concu,
    structure("concu_x", unit_type = "column")
  )
  expect_null(o_conc$columns$timeu)
  expect_null(o_conc$columns$amountu)

  o_conc <- PKNCAconc(data = d, conc~time, timeu = "timeu_x", timeu_pref = "timeu_z")
  expect_equal(o_conc$units, list(timeu_pref = structure("timeu_z", unit_type = "value")))
  expect_null(o_conc$columns$concu)
  expect_equal(o_conc$columns$timeu, structure("timeu_x", unit_type = "column"))
  expect_null(o_conc$columns$amountu)

  o_conc <- PKNCAconc(data = d, conc~time, amountu = "amountu_x", amountu_pref = "amountu_z")
  expect_equal(o_conc$units, list(amountu_pref = structure("amountu_z", unit_type = "value")))
  expect_null(o_conc$columns$concu)
  expect_null(o_conc$columns$timeu)
  expect_equal(
    o_conc$columns$amountu,
    structure("amountu_x", unit_type = "column")
  )
})

test_that("PKNCAconc lloq argument is stored and validated (scalar and column)", {
  tmp.conc <- generate.conc(nsub = 2, ntreat = 1, time.points = 0:6)

  # A scalar value materialises an "lloq" column filled with that value
  o_scalar <- PKNCAconc(tmp.conc, conc ~ time | ID, lloq = 0.5)
  expect_equal(o_scalar$columns$lloq, "lloq")
  expect_equal(o_scalar$data$lloq, rep(0.5, nrow(tmp.conc)))

  # A column name is used directly
  tmp.conc.col <- tmp.conc
  tmp.conc.col$assay_lloq <- 0.25
  o_col <- PKNCAconc(tmp.conc.col, conc ~ time | ID, lloq = "assay_lloq")
  expect_equal(o_col$columns$lloq, "assay_lloq")
  expect_equal(o_col$data$assay_lloq, rep(0.25, nrow(tmp.conc.col)))

  # A non-numeric lloq column with a value is rejected
  tmp.conc.bad <- tmp.conc
  tmp.conc.bad$bad_lloq <- "x"
  expect_error(
    PKNCAconc(tmp.conc.bad, conc ~ time | ID, lloq = "bad_lloq"),
    class = "pknca_error_conc_invalid_lloq",
    regexp = "^lloq must be numeric \\(or entirely missing, NA\\); its class is 'character'$"
  )
  e_scalar <- expect_error(
    PKNCAconc(tmp.conc, conc ~ time | ID, lloq = "x"),
    class = "pknca_error_conc_invalid_lloq"
  )
  expect_identical(
    conditionMessage(e_scalar),
    "lloq must be numeric (or entirely missing, NA); its class is 'character'"
  )

  # Without lloq, no lloq column or attribute is added
  o_none <- PKNCAconc(tmp.conc, conc ~ time | ID)
  expect_null(o_none$columns$lloq)
  expect_false("lloq" %in% names(o_none$data))
})

test_that("PKNCAconc lloq values must be missing or finite and positive", {
  tmp.conc <- generate.conc(nsub = 2, ntreat = 1, time.points = 0:6)
  n <- nrow(tmp.conc)
  with_lloq <- function(value) {
    tmp.conc$assay_lloq <- value
    tmp.conc
  }

  invalid_msg <- function(value) {
    paste0(
      "^lloq must be finite and greater than zero \\(or missing, NA\\); invalid value\\(s\\): ",
      value, "$"
    )
  }
  # Zero, negative, Inf, and NaN, in a column and as a scalar
  for (case in list(
    list(value = 0, shown = "0"),
    list(value = -1, shown = "-1"),
    list(value = Inf, shown = "Inf"),
    list(value = -Inf, shown = "-Inf"),
    list(value = NaN, shown = "NaN")
  )) {
    col <- rep(0.5, n)
    col[2] <- case$value
    expect_error(
      PKNCAconc(with_lloq(col), conc ~ time | ID, lloq = "assay_lloq"),
      class = "pknca_error_conc_invalid_lloq",
      regexp = invalid_msg(case$shown)
    )
    expect_error(
      PKNCAconc(tmp.conc, conc ~ time | ID, lloq = case$value),
      class = "pknca_error_conc_invalid_lloq",
      regexp = invalid_msg(case$shown)
    )
  }
  # All offending values are named, once each
  expect_error(
    PKNCAconc(with_lloq(c(0, -2, 0, rep(1, n - 3))), conc ~ time | ID, lloq = "assay_lloq"),
    class = "pknca_error_conc_invalid_lloq",
    regexp = invalid_msg("0, -2")
  )

  # An entirely missing column of any class is accepted and stored as numeric NA
  for (all_na in list(rep(NA, n), rep(NA_character_, n), rep(NA_real_, n), rep(NA_integer_, n), factor(rep(NA, n)))) {
    o_na <- PKNCAconc(with_lloq(all_na), conc ~ time | ID, lloq = "assay_lloq")
    expect_equal(o_na$data$assay_lloq, rep(NA_real_, n))
    expect_type(o_na$data$assay_lloq, "double")
  }
  # An entirely missing scalar is accepted and stored as numeric NA
  o_scalar_na <- PKNCAconc(tmp.conc, conc ~ time | ID, lloq = NA)
  expect_equal(o_scalar_na$data$lloq, rep(NA_real_, n))
  expect_type(o_scalar_na$data$lloq, "double")

  # NA mixed with valid values is accepted unchanged
  mixed <- rep(c(0.5, NA), length.out = n)
  o_mixed <- PKNCAconc(with_lloq(mixed), conc ~ time | ID, lloq = "assay_lloq")
  expect_equal(o_mixed$data$assay_lloq, mixed)
  # Integer values are numeric
  o_int <- PKNCAconc(with_lloq(rep(2L, n)), conc ~ time | ID, lloq = "assay_lloq")
  expect_identical(o_int$data$assay_lloq, rep(2L, n))
  # An all-NA integer column becomes double
  expect_identical(
    PKNCAconc(with_lloq(rep(NA_integer_, n)), conc ~ time | ID, lloq = "assay_lloq")$data$assay_lloq,
    rep(NA_real_, n)
  )
  # A valid scalar and a valid column pass
  expect_equal(PKNCAconc(tmp.conc, conc ~ time | ID, lloq = 0.5)$data$lloq, rep(0.5, n))
  expect_equal(
    PKNCAconc(with_lloq(rep(0.1, n)), conc ~ time | ID, lloq = "assay_lloq")$data$assay_lloq,
    rep(0.1, n)
  )
})

test_that("PKNCAconc lloq refuses non-numeric classes and caps the listed values", {
  tmp.conc <- generate.conc(nsub = 2, ntreat = 1, time.points = 0:6)
  n <- nrow(tmp.conc)
  lloq_message <- function(value) {
    tmp.conc$assay_lloq <- value
    e <- expect_error(
      PKNCAconc(tmp.conc, conc ~ time | ID, lloq = "assay_lloq"),
      class = "pknca_error_conc_invalid_lloq"
    )
    conditionMessage(e)
  }
  expect_identical(
    lloq_message(factor(rep("a", n))),
    "lloq must be numeric (or entirely missing, NA); its class is 'factor'"
  )
  expect_identical(
    lloq_message(rep(TRUE, n)),
    "lloq must be numeric (or entirely missing, NA); its class is 'logical'"
  )
  expect_identical(
    lloq_message(rep(as.Date("2026-01-01"), n)),
    "lloq must be numeric (or entirely missing, NA); its class is 'Date'"
  )
  # An all-NA Date column is accepted and stored as double NA
  tmp.conc$assay_lloq <- rep(as.Date(NA), n)
  expect_identical(
    PKNCAconc(tmp.conc, conc ~ time | ID, lloq = "assay_lloq")$data$assay_lloq,
    rep(NA_real_, n)
  )
  # A list column is not an entirely missing vector, even when every element
  # is NA
  tmp.conc$assay_lloq <- I(as.list(rep(NA, n)))
  expect_error(
    PKNCAconc(tmp.conc, conc ~ time | ID, lloq = "assay_lloq"),
    class = "pknca_error_conc_invalid_lloq"
  )
  # Five distinct invalid values are all listed; more are cut with "..."
  prefix <- "lloq must be finite and greater than zero (or missing, NA); invalid value(s): "
  expect_identical(
    lloq_message(c(-1, -2, -3, -4, -5, rep(1, n - 5))),
    paste0(prefix, "-1, -2, -3, -4, -5")
  )
  expect_identical(
    lloq_message(c(-1:-10, rep(1, n - 10))),
    paste0(prefix, "-1, -2, -3, -4, -5, ...")
  )
})

test_that("PKNCAconc lloq accepts a units column and checks its numbers", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  tmp.conc <- generate.conc(nsub = 2, ntreat = 1, time.points = 0:6)
  n <- nrow(tmp.conc)
  # A positive units column is accepted and stays a units column
  tmp.conc$assay_lloq <- units::set_units(rep(0.5, n), "ng/mL")
  o_units <- PKNCAconc(tmp.conc, conc ~ time | ID, lloq = "assay_lloq")
  expect_s3_class(o_units$data$assay_lloq, "units")
  expect_equal(as.numeric(o_units$data$assay_lloq), rep(0.5, n))
  # A negative units column is the classed error
  tmp.conc$assay_lloq <- units::set_units(c(-1, rep(0.5, n - 1)), "ng/mL")
  e_units <- expect_error(
    PKNCAconc(tmp.conc, conc ~ time | ID, lloq = "assay_lloq"),
    class = "pknca_error_conc_invalid_lloq"
  )
  expect_identical(
    conditionMessage(e_units),
    "lloq must be finite and greater than zero (or missing, NA); invalid value(s): -1"
  )
  # An all-NA units column is stored as double NA
  tmp.conc$assay_lloq <- units::set_units(rep(NA_real_, n), "ng/mL")
  expect_identical(
    PKNCAconc(tmp.conc, conc ~ time | ID, lloq = "assay_lloq")$data$assay_lloq,
    rep(NA_real_, n)
  )
})

test_that("exclude_half.life and include_half.life columns must be logical (#583)", {
  d_conc <-
    data.frame(
      conc = c(1, 0.5, 0.25, 0.125),
      time = 0:3,
      excl_chr = c(NA, NA, "yes", NA),
      incl_chr = c(NA, "yes", "yes", "yes"),
      excl_num = c(0, 0, 1, 0),
      excl_lgl = c(NA, NA, TRUE, NA),
      incl_lgl = c(FALSE, TRUE, TRUE, TRUE),
      subject = 1
    )
  # A non-logical column is an error that names the column
  expect_error(
    PKNCAconc(d_conc, conc ~ time | subject, exclude_half.life = "excl_chr"),
    regexp = "The exclude_half.life column ('excl_chr') must be a logical (TRUE/FALSE/NA) column, not character",
    fixed = TRUE
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | subject, include_half.life = "incl_chr"),
    regexp = "The include_half.life column ('incl_chr') must be a logical (TRUE/FALSE/NA) column, not character",
    fixed = TRUE
  )
  # Numeric 0/1 columns are also rejected
  expect_error(
    PKNCAconc(d_conc, conc ~ time | subject, exclude_half.life = "excl_num"),
    regexp = "The exclude_half.life column ('excl_num') must be a logical (TRUE/FALSE/NA) column, not numeric",
    fixed = TRUE
  )
  # Logical columns (including NA values) continue to work
  o_excl <- PKNCAconc(d_conc, conc ~ time | subject, exclude_half.life = "excl_lgl")
  expect_s3_class(o_excl, "PKNCAconc")
  expect_equal(o_excl$columns$exclude_half.life, "excl_lgl")
  o_incl <- PKNCAconc(d_conc, conc ~ time | subject, include_half.life = "incl_lgl")
  expect_s3_class(o_incl, "PKNCAconc")
  expect_equal(o_incl$columns$include_half.life, "incl_lgl")
})

test_that("exclude_half.life and include_half.life column names must exist in the data (#583)", {
  d_conc <-
    data.frame(
      conc = c(1, 0.5, 0.25, 0.125),
      time = 0:3,
      excl_lgl = c(NA, NA, TRUE, NA),
      subject = 1
    )
  # A column name not in the data is an error that names the missing column,
  # so a typo cannot quietly deactivate the selection
  expect_error(
    PKNCAconc(d_conc, conc ~ time | subject, exclude_half.life = "excl_typo"),
    regexp = "The exclude_half.life column ('excl_typo') does not exist in the data",
    fixed = TRUE
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | subject, include_half.life = "incl_typo"),
    regexp = "The include_half.life column ('incl_typo') does not exist in the data",
    fixed = TRUE
  )
  # An existing logical column is unaffected by the existence check
  o_excl <- PKNCAconc(d_conc, conc ~ time | subject, exclude_half.life = "excl_lgl")
  expect_equal(o_excl$columns$exclude_half.life, "excl_lgl")
})

test_that("The duplicate-row error from PKNCAconc() gives the row numbers", {
  d_conc <- data.frame(conc = c(0, 2, 1, 3), time = c(0, 1, 1, 2), subject = 1)
  duplicate_error <-
    tryCatch(
      PKNCAconc(d_conc, conc~time|subject),
      pknca_error_duplicate_rows = function(e) e
    )
  expect_s3_class(duplicate_error, "pknca_error_duplicate_rows")
  expect_equal(duplicate_error$rows, 3L)
  # Excluded rows are not checked
  d_conc$excl <- c(NA, NA, "Duplicate", NA)
  expect_s3_class(PKNCAconc(d_conc, conc~time|subject, exclude = "excl"), "PKNCAconc")
})

test_that("Sparse concentration data are checked for duplicates per subject and time", {
  d_sparse <-
    data.frame(
      treatment = "A",
      id = c(1, 2, 3, 1),
      time = c(0, 0, 1, 1),
      conc = c(0, 0, 2, 3)
    )
  # Different subjects at the same time are the point of sparse sampling
  expect_s3_class(
    PKNCAconc(d_sparse, conc~time|treatment, subject = "id", sparse = TRUE),
    "PKNCAconc"
  )
  # The same subject twice at one time is not
  d_sparse_dup <- rbind(d_sparse, d_sparse[4, ])
  expect_error(
    PKNCAconc(d_sparse_dup, conc~time|treatment, subject = "id", sparse = TRUE),
    regexp = "Row numbers: 5",
    class = "pknca_error_duplicate_rows"
  )
})

test_that("frac_unbound accepts a column or a constant and validates its values", {
  d <- data.frame(subject = 1, time = 0:3, conc = c(0, 4, 2, 1), fu = c(0.5, 0.5, 1, NA))
  from_col <- PKNCAconc(d, conc~time|subject, frac_unbound = "fu")
  expect_equal(from_col$columns$frac_unbound, "fu")
  from_const <- PKNCAconc(d, conc~time|subject, frac_unbound = 0.1)
  expect_equal(from_const$data$frac_unbound, rep(0.1, 4))
  # 1 is allowed; 0 and values above 1 are not
  expect_no_error(PKNCAconc(d, conc~time|subject, frac_unbound = 1))
  expect_error(PKNCAconc(d, conc~time|subject, frac_unbound = 0), class = "pknca_error_numeric_between")
  expect_error(PKNCAconc(d, conc~time|subject, frac_unbound = 1.1), regexp = "frac_unbound")
  # The grouping column name is reserved
  d_group <- transform(d, frac_unbound = "x")
  expect_error(
    suppressMessages(PKNCAconc(d_group, conc~time|frac_unbound+subject, frac_unbound = 0.5)),
    class = "pknca_error_frac_unbound_group_name"
  )
})

test_that("PKNCAconc() refuses grouping columns named for linkage columns and warns on _ref suffixes", {
  d <- data.frame(subject = 1, subject_ref = 1, time = 0:2, conc = c(1, 2, 1))
  expect_no_warning(
    expect_error(
      PKNCAconc(d, conc ~ time | subject + subject_ref),
      regexp = "Rename: subject_ref$",
      class = "pknca_error_group_col_ref_reserved"
    )
  )
  d$aucinf.obs_ref_vary <- "a"
  expect_no_warning(
    expect_error(
      PKNCAconc(d, conc ~ time | aucinf.obs_ref_vary / subject),
      regexp = "Rename: aucinf.obs_ref_vary$",
      class = "pknca_error_group_col_ref_reserved"
    )
  )
  # Without a matching group column or parameter, the name warns once and is
  # kept as an ordinary group
  d$site_ref <- "x"
  expect_no_warning(
    expect_warning(
      o_site <- PKNCAconc(d, conc ~ time | site_ref + subject),
      regexp = "site_ref",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_equal(o_site$columns$groups$group_vars, c("site_ref", "subject"))

  # `_ref_vary` suffix without a clash also warns once; multiple suffixed
  # columns produce one combined warning
  d$cohort_ref_vary <- "y"
  expect_no_warning(
    expect_warning(
      o_both <- PKNCAconc(d, conc ~ time | site_ref + cohort_ref_vary / subject),
      regexp = "site_ref, cohort_ref_vary",
      class = "pknca_warning_group_col_ref_suffix"
    )
  )
  expect_equal(o_both$columns$groups$group_vars, c("site_ref", "cohort_ref_vary"))
  expect_equal(o_both$columns$groups$group_analyte, "subject")

  # A second-level clash (`site_ref` and `site_ref_ref`) still errors
  d$site_ref_ref <- "z"
  expect_no_warning(
    expect_error(
      PKNCAconc(d, conc ~ time | site_ref + site_ref_ref + subject),
      regexp = "Rename: site_ref_ref$",
      class = "pknca_error_group_col_ref_reserved"
    )
  )
})

test_that("setDuration.PKNCAconc keeps an existing duration column and validates it", {
  d_conc <- data.frame(
    subject = 1,
    time = 0:3,
    conc = c(0, 5, 3, 1),
    duration = c(1, 2, 3, 4)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  expect_null(o_conc$columns$duration)
  expect_message(
    o_dur <- setDuration(o_conc),
    class = "pknca_message_foundcolumn_duration"
  )
  expect_equal(o_dur$data$duration, c(1, 2, 3, 4))
  expect_equal(o_dur$columns$duration, "duration")

  # An explicit value replaces the existing duration column
  expect_no_message(o_replaced <- setDuration(o_conc, duration = 5))
  expect_equal(o_replaced$data$duration, c(5, 5, 5, 5))

  # Without a duration column, default 0 is written with the assumption message
  d_plain <- data.frame(subject = 1, time = 0:3, conc = c(0, 5, 3, 1))
  o_plain <- PKNCAconc(d_plain, conc ~ time | subject)
  expect_message(
    o_plain_dur <- setDuration(o_plain),
    regexp = "Assuming point rather than interval concentration measurement",
    class = "pknca_message_used_default_value"
  )
  expect_equal(o_plain_dur$data$duration, c(0, 0, 0, 0))
  expect_equal(o_plain_dur$columns$duration, "duration")

  # Single-row concentration data keeps its existing duration
  d_single <- data.frame(subject = 1, time = 0, conc = 5, duration = 1.5)
  o_single <- PKNCAconc(d_single, conc ~ time | subject)
  expect_message(
    o_single_dur <- setDuration(o_single),
    class = "pknca_message_foundcolumn_duration"
  )
  expect_equal(o_single_dur$data$duration, 1.5)

  # Invalid existing duration columns fail validation
  for (bad_dur in list(Inf, -1, NA_real_, "two")) {
    d_bad <- data.frame(subject = 1, time = 0, conc = 5, duration = bad_dur)
    o_bad <- PKNCAconc(d_bad, conc ~ time | subject)
    expect_message(
      expect_error(
        setDuration(o_bad),
        class = "pknca_error_conc_invalid_duration"
      ),
      class = "pknca_message_foundcolumn_duration"
    )
  }
})

test_that("print.PKNCAconc and summary.PKNCAconc return x invisibly", {
  tmp.conc <- generate.conc(nsub = 2, ntreat = 2, time.points = 0:4)
  myconc <- PKNCAconc(tmp.conc, formula = conc ~ time | treatment + ID)

  invisible(utils::capture.output(res_print <- withVisible(print(myconc))))
  expect_false(res_print$visible)
  expect_identical(res_print$value, myconc)

  invisible(utils::capture.output(
    res_print_n0 <- withVisible(print(myconc, n = 0))
  ))
  expect_false(res_print_n0$visible)
  expect_identical(res_print_n0$value, myconc)

  invisible(utils::capture.output(
    res_print_sum <- withVisible(print(myconc, summarize = TRUE))
  ))
  expect_false(res_print_sum$visible)
  expect_identical(res_print_sum$value, myconc)

  invisible(utils::capture.output(res_summary <- withVisible(summary(myconc))))
  expect_false(res_summary$visible)
  expect_identical(res_summary$value, myconc)

  # Degenerate inputs: single point with NA concentration and empty data
  expect_warning(
    conc_single <- PKNCAconc(
      data.frame(conc = NA_real_, time = 0, id = 1),
      conc ~ time | id
    ),
    regexp = "All concentration data are missing"
  )
  invisible(utils::capture.output(res_single <- withVisible(print(conc_single))))
  expect_false(res_single$visible)
  expect_identical(res_single$value, conc_single)

  conc_empty <- conc_single
  conc_empty$data <- conc_empty$data[0, , drop = FALSE]
  invisible(utils::capture.output(res_empty <- withVisible(summary(conc_empty))))
  expect_false(res_empty$visible)
  expect_identical(res_empty$value, conc_empty)
})

test_that("summary.PKNCAconc forwards ... to print.PKNCAconc", {
  d_conc <- data.frame(
    subject = 1,
    time = c(0, 1, 2),
    conc = c(0, 1.2345678, 2.3456789)
  )
  myconc <- PKNCAconc(d_conc, conc ~ time | subject)

  # Arguments to print.formula (showEnv = FALSE hides the local environment tag)
  out_with_env <- utils::capture.output(summary(myconc))
  out_no_env <- utils::capture.output(
    res_no_env <- withVisible(summary(myconc, showEnv = FALSE))
  )
  expect_true(any(grepl("^<environment:", out_with_env)))
  expect_false(any(grepl("^<environment:", out_no_env)))
  expect_false(res_no_env$visible)
  expect_identical(res_no_env$value, myconc)

  # Arguments to print.data.frame (digits controls printed precision)
  out_digits <- utils::capture.output(
    res_digits <- withVisible(summary(myconc, n = 2, digits = 2))
  )
  out_print <- utils::capture.output(
    print(myconc, n = 2, summarize = TRUE, digits = 2)
  )
  expect_identical(out_digits, out_print)
  expect_true(any(grepl("1\\.2$", sub("\\s+<NA>$", "", out_digits))))
  expect_false(any(grepl("1\\.234568", out_digits)))
  expect_false(res_digits$visible)
  expect_identical(res_digits$value, myconc)

  # Degenerate single-row and empty inputs with forwarded arguments
  conc_single <- PKNCAconc(
    data.frame(subject = 1, time = 0, conc = 1.2345678),
    conc ~ time | subject
  )
  out_single <- utils::capture.output(
    res_single <- withVisible(summary(conc_single, n = 1, digits = 2))
  )
  expect_true(any(grepl("1\\.2", out_single)))
  expect_false(any(grepl("1\\.234568", out_single)))
  expect_false(res_single$visible)
  expect_identical(res_single$value, conc_single)

  conc_empty <- conc_single
  conc_empty$data <- conc_empty$data[0, , drop = FALSE]
  out_empty <- utils::capture.output(
    res_empty <- withVisible(summary(conc_empty, n = 1, digits = 2))
  )
  expect_false(res_empty$visible)
  expect_identical(res_empty$value, conc_empty)
})

test_that("pknca_conc_table() and pknca_conc_group_cols() handle dense, sparse, and degenerate inputs", {
  d <- data.frame(
    treatment = rep(c("A", "B"), each = 4L),
    subject = c(1L, 1L, 2L, 2L, 3L, 3L, 4L, 4L),
    analyte = rep("parent", 8L),
    time = rep(c(0, 1), 4L),
    conc = c(0, 10, 0, 12, 0, 20, 0, 22),
    stringsAsFactors = FALSE
  )

  # Dense PKNCAconc
  o_dense <- PKNCAconc(d, conc ~ time | treatment + subject)
  expect_identical(pknca_conc_table(o_dense), as.data.frame(o_dense))
  expect_identical(pknca_conc_table(o_dense), o_dense[["data"]])
  expect_identical(pknca_conc_group_cols(o_dense), c("treatment", "subject"))

  o_dense_an <- PKNCAconc(d, conc ~ time | treatment + subject / analyte)
  expect_identical(
    pknca_conc_group_cols(o_dense_an),
    c("treatment", "subject", "analyte")
  )

  d_single_subj <- d[d$subject == 1L, , drop = FALSE]
  o_dense_ungrp <- PKNCAconc(d_single_subj, conc ~ time)
  expect_identical(pknca_conc_table(o_dense_ungrp), o_dense_ungrp[["data"]])
  expect_identical(pknca_conc_group_cols(o_dense_ungrp), character(0))

  # Sparse PKNCAconc: subject in formula, with analyte, subject-only, outside formula, ungrouped
  o_sparse_in <- PKNCAconc(d, conc ~ time | treatment + subject, sparse = TRUE)
  expect_identical(pknca_conc_table(o_sparse_in), as.data.frame(o_sparse_in))
  expect_identical(pknca_conc_table(o_sparse_in), o_sparse_in[["data_sparse"]])
  expect_identical(pknca_conc_group_cols(o_sparse_in), "treatment")

  o_sparse_an <- PKNCAconc(
    d,
    conc ~ time | treatment + subject / analyte,
    sparse = TRUE
  )
  expect_identical(pknca_conc_group_cols(o_sparse_an), c("treatment", "analyte"))

  o_sparse_subonly <- PKNCAconc(
    d[d$treatment == "A", , drop = FALSE],
    conc ~ time | subject,
    sparse = TRUE
  )
  expect_identical(pknca_conc_group_cols(o_sparse_subonly), character(0))

  o_sparse_out <- PKNCAconc(
    d,
    conc ~ time | treatment,
    subject = "subject",
    sparse = TRUE
  )
  expect_identical(pknca_conc_table(o_sparse_out), o_sparse_out[["data_sparse"]])
  expect_identical(pknca_conc_group_cols(o_sparse_out), "treatment")

  o_sparse_ungrp <- PKNCAconc(
    d[d$treatment == "A", , drop = FALSE],
    conc ~ time,
    subject = "subject",
    sparse = TRUE
  )
  expect_identical(pknca_conc_group_cols(o_sparse_ungrp), character(0))

  # Degenerate inputs: single point with NA concentration and 0-row table
  d_one <- data.frame(treatment = "A", subject = 1L, time = 0, conc = NA_real_)
  expect_warning(
    o_dense_one <- PKNCAconc(d_one, conc ~ time | treatment + subject),
    regexp = "All concentration data are missing"
  )
  expect_warning(
    o_sparse_one <- PKNCAconc(
      d_one,
      conc ~ time | treatment + subject,
      sparse = TRUE
    ),
    regexp = "All concentration data are missing"
  )
  expect_identical(pknca_conc_table(o_dense_one), o_dense_one[["data"]])
  expect_identical(pknca_conc_table(o_sparse_one), o_sparse_one[["data_sparse"]])
  expect_identical(pknca_conc_group_cols(o_dense_one), c("treatment", "subject"))
  expect_identical(pknca_conc_group_cols(o_sparse_one), "treatment")

  o_dense_empty <- o_dense_one
  o_dense_empty[["data"]] <- o_dense_empty[["data"]][0, , drop = FALSE]
  expect_identical(pknca_conc_table(o_dense_empty), o_dense_empty[["data"]])
  expect_identical(nrow(pknca_conc_table(o_dense_empty)), 0L)

  o_sparse_empty <- o_sparse_one
  o_sparse_empty[["data_sparse"]] <- o_sparse_empty[["data_sparse"]][0, , drop = FALSE]
  expect_identical(
    pknca_conc_table(o_sparse_empty),
    o_sparse_empty[["data_sparse"]]
  )
  expect_identical(nrow(pknca_conc_table(o_sparse_empty)), 0L)

  # Invalid (non-PKNCAconc) inputs abort with pknca_error_not_concdata
  o_dose <- PKNCAdose(data.frame(subject = 1L, time = 0, dose = 10), dose ~ time | subject)
  expect_error(pknca_conc_table(NULL), class = "pknca_error_not_concdata")
  expect_error(pknca_conc_table(NA), class = "pknca_error_not_concdata")
  expect_error(pknca_conc_table(d), class = "pknca_error_not_concdata")
  expect_error(pknca_conc_table(o_dose), class = "pknca_error_not_concdata")

  expect_error(pknca_conc_group_cols(NULL), class = "pknca_error_not_concdata")
  expect_error(pknca_conc_group_cols(NA), class = "pknca_error_not_concdata")
  expect_error(pknca_conc_group_cols(d), class = "pknca_error_not_concdata")
  expect_error(pknca_conc_group_cols(o_dose), class = "pknca_error_not_concdata")
})

test_that("sparse accessors emit no partial-match warnings under warnPartialMatchDollar", {
  withr::local_options(list(warnPartialMatchDollar = TRUE))

  d_sparse <- data.frame(
    treatment = rep(c("A", "B"), each = 10L),
    subject = rep(1:10, 2L),
    time = rep(c(0, 1, 2, 4, 8), 4L),
    conc = c(
      0, 10, 6, 3, 1.5,
      0, 12, 8, 4, 2.0,
      0, 20, 14, 7, 3.5,
      0, 22, 16, 8, 4.0
    ),
    wt = rep(c(70, 75), each = 10L),
    dur = 1,
    stringsAsFactors = FALSE
  )
  d_dose <- data.frame(
    treatment = c("A", "B"),
    time = 0,
    dose = c(100, 200),
    stringsAsFactors = FALSE
  )

  o_conc <- PKNCAconc(
    d_sparse,
    conc ~ time | treatment + subject,
    duration = "dur",
    sparse = TRUE,
    concu = "ng/mL",
    timeu = "hr"
  )
  o_dose <- PKNCAdose(d_dose, dose ~ time | treatment, doseu = "mg")
  iv <- data.frame(start = 0, end = Inf, auclast = TRUE, cmax = TRUE, half.life = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = iv)

  expect_no_warning(u_tbl <- pknca_units_table(o_data))
  expect_true(is.data.frame(u_tbl))
  expect_true(nrow(u_tbl) > 0L)

  expect_no_warning(
    res_sparse <- suppressMessages(pk.nca(o_data))
  )
  expect_no_warning(hl_pts <- get_halflife_points(res_sparse))
  expect_identical(length(hl_pts), nrow(d_sparse))
  expect_no_warning(
    res_norm <- normalize_by_col(res_sparse, "wt", "kg", "cmax", ".wt")
  )
  expect_true("cmax.wt" %in% as.data.frame(res_norm)$PPTESTCD)

  # Direct internal readers on sparse PKNCAconc do not partial-match $data
  expect_no_warning(
    ends <- interval_collection_ends(
      intervals = data.frame(start = 0, end = 2),
      test_rows = 1L,
      conc = o_conc
    )
  )
  expect_identical(ends, 3)

  d_sparse_edit <- d_sparse
  d_sparse_edit$conc[2] <- 15
  o_conc_edit <- PKNCAconc(
    d_sparse_edit,
    conc ~ time | treatment + subject,
    duration = "dur",
    sparse = TRUE,
    concu = "ng/mL",
    timeu = "hr"
  )
  expect_no_warning(
    changed <- find_changed_group(old = o_conc, new = o_conc_edit)
  )
  expect_identical(nrow(changed), 1L)
  expect_identical(changed$treatment, "A")
})

test_that("pk.nca() on dense and sparse fixtures matches recorded baseline", {
  fixture_path <- testthat::test_path(
    "fixtures",
    "sparse-dense-accessor-baseline.R"
  )
  baseline <- dget(fixture_path)

  # Dense fixture
  d_dense_conc <- data.frame(
    treatment = rep(c("A", "B"), each = 10L),
    subject = rep(c(1L, 2L, 3L, 4L), each = 5L),
    time = rep(c(0, 1, 2, 4, 8), 4L),
    conc = c(
      0, 10, 6, 3, 1.5,
      0, 12, 8, 4, 2.0,
      0, 20, 14, 7, 3.5,
      0, 22, 16, 8, 4.0
    ),
    wt = rep(c(70, 80, 65, 75), each = 5L),
    stringsAsFactors = FALSE
  )
  d_dense_dose <- data.frame(
    treatment = c("A", "A", "B", "B"),
    subject = c(1L, 2L, 3L, 4L),
    time = 0,
    dose = c(100, 100, 200, 200),
    stringsAsFactors = FALSE
  )
  o_dense_conc <- PKNCAconc(
    d_dense_conc,
    conc ~ time | treatment + subject,
    concu = "ng/mL",
    timeu = "hr"
  )
  o_dense_dose <- PKNCAdose(
    d_dense_dose,
    dose ~ time | treatment + subject,
    doseu = "mg"
  )
  iv_dense <- data.frame(
    start = 0,
    end = Inf,
    auclast = TRUE,
    cmax = TRUE,
    tmax = TRUE,
    half.life = TRUE,
    aucinf.obs = TRUE,
    cl.last = TRUE
  )
  res_dense <- pk.nca(PKNCAdata(o_dense_conc, o_dense_dose, intervals = iv_dense))
  norm_dense <- normalize_by_col(res_dense, "wt", "kg", "cmax", ".wt")

  expect_identical(names(as.data.frame(res_dense)), names(baseline$dense$result))
  expect_equal(as.data.frame(res_dense), baseline$dense$result, tolerance = 1e-12)
  expect_identical(dplyr::group_vars(res_dense), baseline$dense$group_vars)
  expect_identical(getGroups(res_dense), baseline$dense$groups)
  expect_identical(get_halflife_points(res_dense), baseline$dense$halflife_points)
  expect_identical(
    names(as.data.frame(norm_dense)),
    names(baseline$dense$normalized)
  )
  expect_equal(
    as.data.frame(norm_dense),
    baseline$dense$normalized,
    tolerance = 1e-12
  )

  # Sparse fixture 1: subject inside formula groups
  d_sparse_conc <- data.frame(
    treatment = rep(c("A", "B"), each = 10L),
    subject = rep(1:10, 2L),
    time = rep(c(0, 1, 2, 4, 8), 4L),
    conc = c(
      0, 10, 6, 3, 1.5,
      0, 12, 8, 4, 2.0,
      0, 20, 14, 7, 3.5,
      0, 22, 16, 8, 4.0
    ),
    wt = rep(c(70, 75), each = 10L),
    stringsAsFactors = FALSE
  )
  d_sparse_dose <- data.frame(
    treatment = c("A", "B"),
    time = 0,
    dose = c(100, 200),
    stringsAsFactors = FALSE
  )
  o_sparse_in_conc <- PKNCAconc(
    d_sparse_conc,
    conc ~ time | treatment + subject,
    sparse = TRUE,
    concu = "ng/mL",
    timeu = "hr"
  )
  o_sparse_dose <- PKNCAdose(
    d_sparse_dose,
    dose ~ time | treatment,
    doseu = "mg"
  )
  iv_sparse <- data.frame(
    start = 0,
    end = Inf,
    auclast = TRUE,
    cmax = TRUE,
    half.life = TRUE,
    cl.last = TRUE
  )
  res_sparse_in <- suppressMessages(
    pk.nca(PKNCAdata(o_sparse_in_conc, o_sparse_dose, intervals = iv_sparse))
  )
  norm_sparse_in <- normalize_by_col(res_sparse_in, "wt", "kg", "cmax", ".wt")

  expect_identical(
    names(as.data.frame(res_sparse_in)),
    names(baseline$sparse_in$result)
  )
  expect_equal(
    as.data.frame(res_sparse_in),
    baseline$sparse_in$result,
    tolerance = 1e-12
  )
  expect_identical(dplyr::group_vars(res_sparse_in), baseline$sparse_in$group_vars)
  expect_identical(getGroups(res_sparse_in), baseline$sparse_in$groups)
  expect_identical(
    get_halflife_points(res_sparse_in),
    baseline$sparse_in$halflife_points
  )
  expect_identical(
    names(as.data.frame(norm_sparse_in)),
    names(baseline$sparse_in$normalized)
  )
  expect_equal(
    as.data.frame(norm_sparse_in),
    baseline$sparse_in$normalized,
    tolerance = 1e-12
  )

  # Sparse fixture 2: subject outside formula groups
  o_sparse_out_conc <- PKNCAconc(
    d_sparse_conc,
    conc ~ time | treatment,
    subject = "subject",
    sparse = TRUE,
    concu = "ng/mL",
    timeu = "hr"
  )
  res_sparse_out <- suppressMessages(
    pk.nca(PKNCAdata(o_sparse_out_conc, o_sparse_dose, intervals = iv_sparse))
  )

  expect_identical(
    names(as.data.frame(res_sparse_out)),
    names(baseline$sparse_out$result)
  )
  expect_equal(
    as.data.frame(res_sparse_out),
    baseline$sparse_out$result,
    tolerance = 1e-12
  )
  expect_identical(
    dplyr::group_vars(res_sparse_out),
    baseline$sparse_out$group_vars
  )
  expect_identical(getGroups(res_sparse_out), baseline$sparse_out$groups)
  expect_identical(
    get_halflife_points(res_sparse_out),
    baseline$sparse_out$halflife_points
  )
})

test_that("getDepVar, getIndepVar, and print.PKNCAconc match across data.frame, tibble, and grouped data", {
  d_conc <- data.frame(
    ID = rep(1:2, each = 3),
    time = rep(c(0, 1, 2), 2),
    conc = c(0, 10, NA_real_, 0, 8, 4)
  )
  conc_df <- PKNCAconc(d_conc, conc ~ time | ID)
  conc_grp <- dplyr::group_by(conc_df, ID)
  conc_tbl <- dplyr::ungroup(conc_grp)

  expect_s3_class(conc_grp$data, "grouped_df")
  expect_s3_class(conc_tbl$data, "tbl_df")
  expect_false(inherits(conc_tbl$data, "grouped_df"))

  # Dense extractors return identical vectors for all three representations
  expect_identical(getDepVar(conc_df), d_conc$conc)
  expect_identical(getDepVar(conc_tbl), d_conc$conc)
  expect_identical(getDepVar(conc_grp), d_conc$conc)
  expect_identical(getIndepVar(conc_df), d_conc$time)
  expect_identical(getIndepVar(conc_tbl), d_conc$time)
  expect_identical(getIndepVar(conc_grp), d_conc$time)

  # Subject count in print matches for 2 subjects
  out_df <- utils::capture.output(print(conc_df, n = 0))
  out_tbl <- utils::capture.output(print(conc_tbl, n = 0))
  out_grp <- utils::capture.output(print(conc_grp, n = 0))
  expect_identical(out_df[5], "With 2 subjects defined in the 'ID' column.")
  expect_identical(out_tbl, out_df)
  expect_identical(out_grp, out_df)

  # Single-row degenerate input
  conc_one_df <- dplyr::filter(conc_df, ID == 1, time == 1)
  conc_one_grp <- dplyr::filter(conc_grp, ID == 1, time == 1)
  conc_one_tbl <- dplyr::ungroup(conc_one_grp)
  expect_identical(getDepVar(conc_one_df), 10)
  expect_identical(getDepVar(conc_one_tbl), 10)
  expect_identical(getDepVar(conc_one_grp), 10)
  expect_identical(getIndepVar(conc_one_df), 1)
  expect_identical(getIndepVar(conc_one_tbl), 1)
  expect_identical(getIndepVar(conc_one_grp), 1)
  expect_identical(
    utils::capture.output(print(conc_one_grp, n = 0))[5],
    "With 1 subjects defined in the 'ID' column."
  )

  # Zero-row degenerate input
  conc_zero_df <- dplyr::filter(conc_df, ID == 999)
  conc_zero_grp <- dplyr::filter(conc_grp, ID == 999)
  conc_zero_tbl <- dplyr::ungroup(conc_zero_grp)
  expect_identical(getDepVar(conc_zero_df), numeric(0))
  expect_identical(getDepVar(conc_zero_tbl), numeric(0))
  expect_identical(getDepVar(conc_zero_grp), numeric(0))
  expect_identical(getIndepVar(conc_zero_df), numeric(0))
  expect_identical(getIndepVar(conc_zero_tbl), numeric(0))
  expect_identical(getIndepVar(conc_zero_grp), numeric(0))
  expect_identical(
    utils::capture.output(print(conc_zero_df, n = 0))[5],
    "With 0 subjects defined in the 'ID' column."
  )
  expect_identical(
    utils::capture.output(print(conc_zero_tbl, n = 0))[5],
    "With 0 subjects defined in the 'ID' column."
  )
  expect_identical(
    utils::capture.output(print(conc_zero_grp, n = 0))[5],
    "With 0 subjects defined in the 'ID' column."
  )

  # Sparse PKNCAconc behaves identically
  sp_df <- PKNCAconc(d_conc, conc ~ time | ID, sparse = TRUE)
  sp_grp <- dplyr::group_by(sp_df, ID)
  sp_tbl <- dplyr::ungroup(sp_grp)
  expect_identical(getDepVar(sp_tbl), d_conc$conc)
  expect_identical(getDepVar(sp_grp), d_conc$conc)
  expect_identical(getIndepVar(sp_tbl), d_conc$time)
  expect_identical(getIndepVar(sp_grp), d_conc$time)
  expect_identical(
    utils::capture.output(print(sp_grp, n = 0))[5],
    "With 2 subjects defined in the 'ID' column."
  )
  sp_zero_grp <- dplyr::filter(sp_grp, ID == 999)
  expect_identical(getDepVar(sp_zero_grp), numeric(0))
  expect_identical(
    utils::capture.output(print(sp_zero_grp, n = 0))[5],
    "With 0 subjects defined in the 'ID' column."
  )
})

test_that("PKNCAconc() keeps factor unit columns as given", {
  d_char <- data.frame(
    subject = c(1L, 1L, 2L, 2L),
    time = c(0, 1, 0, 1),
    conc = c(0, 10, 0, 20),
    cu = c("ng/mL", "ng/mL", "ug/mL", "ug/mL"),
    au = c("ug", "ug", "mg", "mg"),
    tu = c("hr", "hr", "min", "min"),
    hr = c(1, 2, 3, 4),
    stringsAsFactors = FALSE
  )
  d_fac <- d_char
  d_fac$cu <- factor(d_char$cu, levels = c("unused_c", "ug/mL", "ng/mL"))
  d_fac$au <- ordered(d_char$au, levels = c("unused_a", "mg", "ug"))
  d_fac$tu <- factor(d_char$tu, levels = c("unused_t", "min", "hr"))

  o_char <- PKNCAconc(
    d_char,
    conc ~ time | subject,
    concu = "cu",
    amountu = "au",
    timeu = "tu"
  )
  o_fac <- PKNCAconc(
    d_fac,
    conc ~ time | subject,
    concu = "cu",
    amountu = "au",
    timeu = "tu"
  )
  expect_identical(o_fac$columns$concu, structure("cu", unit_type = "column"))
  expect_identical(o_fac$columns$amountu, structure("au", unit_type = "column"))
  expect_identical(o_fac$columns$timeu, structure("tu", unit_type = "column"))
  expect_identical(o_fac$columns, o_char$columns)
  expect_identical(o_fac$units, list())
  expect_true(is.factor(o_fac$data$cu))
  expect_true(is.ordered(o_fac$data$au))
  expect_true(is.factor(o_fac$data$tu))
  expect_identical(o_fac$data$cu, d_fac$cu)
  expect_identical(o_fac$data$au, d_fac$au)
  expect_identical(o_fac$data$tu, d_fac$tu)

  # Sparse PKNCAconc stores data in data_sparse and keeps factors unchanged
  o_sparse_char <- PKNCAconc(
    d_char,
    conc ~ time | subject,
    sparse = TRUE,
    concu = "cu",
    amountu = "au",
    timeu = "tu"
  )
  o_sparse_fac <- PKNCAconc(
    d_fac,
    conc ~ time | subject,
    sparse = TRUE,
    concu = "cu",
    amountu = "au",
    timeu = "tu"
  )
  expect_identical(o_sparse_fac$columns, o_sparse_char$columns)
  expect_identical(o_sparse_fac$units, o_sparse_char$units)
  expect_true(is.factor(o_sparse_fac$data_sparse$cu))
  expect_true(is.ordered(o_sparse_fac$data_sparse$au))
  expect_true(is.factor(o_sparse_fac$data_sparse$tu))
  expect_identical(o_sparse_fac$data_sparse$cu, d_fac$cu)
  expect_identical(o_sparse_fac$data_sparse$au, d_fac$au)
  expect_identical(o_sparse_fac$data_sparse$tu, d_fac$tu)

  # Single-row and NA factor entries
  d_one_fac <- data.frame(
    conc = 5,
    time = 1,
    cu = factor(NA_character_, levels = c("unused", "ng/mL"))
  )
  o_one_fac <- PKNCAconc(d_one_fac, conc ~ time, concu = "cu")
  expect_identical(o_one_fac$columns$concu, structure("cu", unit_type = "column"))
  expect_identical(o_one_fac$units, list())
  expect_identical(o_one_fac$data$cu, d_one_fac$cu)

  # Numeric column sharing a unit name stays a unit value, not a column
  o_num <- PKNCAconc(d_fac, conc ~ time | subject, timeu = "hr")
  expect_null(o_num$columns$timeu)
  expect_identical(o_num$units$timeu, structure("hr", unit_type = "value"))

  # *_pref arguments stay unit values and match character columns
  o_pref_char <- PKNCAconc(
    d_char,
    conc ~ time | subject,
    concu = "cu",
    amountu = "au",
    timeu = "tu",
    concu_pref = "mg/L",
    amountu_pref = "mg",
    timeu_pref = "hr",
    volumeu_pref = "L"
  )
  o_pref_fac <- PKNCAconc(
    d_fac,
    conc ~ time | subject,
    concu = "cu",
    amountu = "au",
    timeu = "tu",
    concu_pref = "mg/L",
    amountu_pref = "mg",
    timeu_pref = "hr",
    volumeu_pref = "L"
  )
  expect_identical(o_pref_fac$columns, o_pref_char$columns)
  expect_identical(o_pref_fac$units, o_pref_char$units)
  expect_identical(o_pref_fac$data$cu, d_fac$cu)
  expect_identical(o_pref_fac$data$au, d_fac$au)
  expect_identical(o_pref_fac$data$tu, d_fac$tu)
})

test_that("PKNCAconc() rejects misspelled and invalid time.nominal arguments", {
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2),
    conc = c(0, 10, 5),
    tnom = c(0, 1, 2)
  )
  err_typo <- expect_error(
    PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "tmie"),
    class = "pknca_error_timenominal_not_in_data"
  )
  expect_identical(
    conditionMessage(err_typo),
    "time.nominal, if given, must be a column name in the input data (not found: 'tmie')."
  )

  # Auto-added 'exclude' column is not in the input data
  expect_error(
    PKNCAconc(d_conc, conc ~ time | subject, time.nominal = "exclude"),
    regexp = "'exclude'",
    class = "pknca_error_timenominal_not_in_data"
  )

  # Single-row input and degenerate time.nominal values
  d_single <- data.frame(subject = 1L, time = 0, conc = 5, tnom = 0)
  expect_equal(
    PKNCAconc(d_single, conc ~ time | subject, time.nominal = "tnom")$columns$time.nominal,
    "tnom"
  )
  expect_error(
    PKNCAconc(d_single, conc ~ time | subject, time.nominal = "tmie"),
    regexp = "'tmie'",
    class = "pknca_error_timenominal_not_in_data"
  )
  for (bad in list(NA, NA_character_, "", NULL, 1, c("tnom", "time"))) {
    expect_error(
      PKNCAconc(d_conc, conc ~ time | subject, time.nominal = bad),
      class = "pknca_error_timenominal_not_in_data"
    )
  }
})

test_that("every column argument of PKNCAconc() rejects a misspelled column name", {
  # Account for every formal argument of PKNCAconc.data.frame() so new column
  # arguments cannot be added without being covered here.
  non_unit_col_args <- c(
    "formula", "subject", "time.nominal", "exclude",
    "duration", "volume", "exclude_half.life", "include_half.life",
    "lloq", "frac_unbound"
  )
  unit_col_or_val_args <- c("concu", "amountu", "timeu")
  other_args <- c(
    "data", "sparse", "...",
    "concu_pref", "amountu_pref", "timeu_pref", "volumeu_pref"
  )
  expect_setequal(
    names(formals(PKNCAconc.data.frame)),
    c(non_unit_col_args, unit_col_or_val_args, other_args)
  )

  d_conc <- data.frame(
    subject = 1L,
    treatment = "A",
    analyte = "P",
    time = c(0, 1, 2),
    conc = c(0, 10, 5),
    tnom = c(0, 1, 2),
    excl = NA_character_,
    dur = c(1, 1, 1),
    vol = c(10, 10, 10),
    excl_hl = c(FALSE, FALSE, FALSE),
    incl_hl = c(NA, NA, NA),
    lloq_col = c(0.5, 0.5, 0.5),
    fu_col = c(0.5, 0.5, 0.5),
    stringsAsFactors = FALSE
  )

  # Formula positions: LHS, RHS, group, analyte
  expect_error(
    PKNCAconc(d_conc, misspelled ~ time | treatment + subject / analyte),
    regexp = "misspelled",
    class = "pknca_error_formula_missing_vars"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ misspelled | treatment + subject / analyte),
    regexp = "misspelled",
    class = "pknca_error_formula_missing_vars"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | misspelled + subject / analyte),
    regexp = "misspelled",
    class = "pknca_error_formula_missing_vars"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject / misspelled),
    regexp = "misspelled",
    class = "pknca_error_formula_missing_vars"
  )

  # Named column-only arguments
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, subject = "misspelled"),
    class = "pknca_error_subject_not_in_data"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, time.nominal = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_timenominal_not_in_data"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, exclude = "misspelled"),
    class = "pknca_error_exclude_not_in_data"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, exclude_half.life = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_used_default_value"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, include_half.life = "misspelled"),
    regexp = "'misspelled'",
    class = "pknca_error_used_default_value"
  )

  # Column-or-numeric-value arguments reject an unrecognized string
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, duration = "misspelled"),
    class = "pknca_error_conc_invalid_duration"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, volume = "misspelled"),
    class = "pknca_error_volume_not_numeric"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, lloq = "misspelled"),
    class = "pknca_error_conc_invalid_lloq"
  )
  expect_error(
    PKNCAconc(d_conc, conc ~ time | treatment + subject, frac_unbound = "misspelled"),
    class = "pknca_error_numeric_between"
  )

  # Unit arguments treat an unrecognized string as a literal unit value
  for (u_arg in unit_col_or_val_args) {
    args <- list(data = d_conc, formula = conc ~ time | treatment + subject)
    args[[u_arg]] <- "misspelled"
    o_u <- do.call(PKNCAconc, args)
    expect_null(o_u$columns[[u_arg]], info = u_arg)
    expect_identical(
      o_u$units[[u_arg]],
      structure("misspelled", unit_type = "value"),
      info = u_arg
    )
  }
})
