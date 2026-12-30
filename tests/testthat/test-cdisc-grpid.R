# A results object with the subjects in `subjects` and one analyte in every
# combination of `parts` and `periods`, each with the interval windows in
# `windows` (a list of c(start, end)), requesting Cmax and Tmax for every
# interval
grpid_results <- function(parts = "A", periods = 1:2, windows = list(c(0, 4), c(0, 2)), subjects = 1, ...) {
  groups <- expand.grid(Part = parts, Period = periods, subject = subjects, stringsAsFactors = FALSE)
  d_conc <- merge(groups, data.frame(time = 0:101), by = NULL)
  d_conc$analyte <- "DRUG"
  d_conc$conc <- rep(c(0, 2, 1, 0.5, 0.25, 0.1), length.out = nrow(d_conc))
  d_dose <- groups
  d_dose$time <- 0
  d_dose$dose <- 10
  d_intervals <-
    merge(
      groups,
      data.frame(
        start = vapply(windows, FUN = function(x) x[1], FUN.VALUE = 1),
        end = vapply(windows, FUN = function(x) x[2], FUN.VALUE = 1),
        cmax = TRUE,
        tmax = TRUE
      ),
      by = NULL
    )
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | Part + Period + subject / analyte),
      PKNCAdose(d_dose, dose ~ time | Part + Period + subject),
      intervals = d_intervals,
      ...
    )
  suppressMessages(pk.nca(o_data))
}

# The PPGRPID of each row, ordered by group, interval end, and parameter
grpid_text <- function(results, ...) {
  ret <- as.data.frame(results, out_format = "cdisc", ...)
  ret <- ret[order(ret$Part, ret$Period, ret$subject, ret$end, ret$PPTESTCD), ]
  ret$PPGRPID
}

test_that("PPGRPID is interval-only without grpid_cols, and follows the time point reference columns", {
  o_nca <- grpid_results(periods = 1)
  ret <- as.data.frame(o_nca, out_format = "cdisc")
  # The windows are given out of order; the shorter one is the first interval
  expect_equal(grpid_text(o_nca), c("I01", "I01", "I02", "I02"))
  expect_equal(names(ret)[ncol(ret)], "PPGRPID")
  expect_equal(names(ret)[ncol(ret) - 1], "PPTPTREF")
  expect_type(ret$PPGRPID, "character")
  # The grouping columns stay in the output
  expect_true(all(c("Part", "Period", "subject") %in% names(ret)))
  # Other output formats are unchanged
  expect_false("PPGRPID" %in% names(as.data.frame(o_nca)))
  expect_false("PPGRPID" %in% names(as.data.frame(o_nca, out_format = "wide")))
})

test_that("PPGRPID has the prefixed grouping columns and the interval", {
  o_nca <- grpid_results()
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Period = "P")),
    c(rep(c("P1.I01", "P1.I02"), each = 2), rep(c("P2.I01", "P2.I02"), each = 2))
  )
  o_nca_parts <- grpid_results(parts = c("A", "B"))
  expect_equal(
    grpid_text(o_nca_parts, grpid_cols = c(Part = "", Period = "P")),
    rep(
      c("A.P1.I01", "A.P1.I02", "A.P2.I01", "A.P2.I02", "B.P1.I01", "B.P1.I02", "B.P2.I01", "B.P2.I02"),
      each = 2
    )
  )
  # The order of grpid_cols is the order of the text, and the prefix is only
  # text
  expect_equal(
    grpid_text(o_nca_parts, grpid_cols = c(Period = "Per", Part = "Study ")),
    rep(
      c(
        "Per1.Study A.I01", "Per1.Study A.I02", "Per2.Study A.I01", "Per2.Study A.I02",
        "Per1.Study B.I01", "Per1.Study B.I02", "Per2.Study B.I01", "Per2.Study B.I02"
      ),
      each = 2
    )
  )
  # Without grpid_cols, the groups have the same windows and so the same numbers
  expect_equal(
    grpid_text(o_nca_parts),
    rep(c("I01", "I02"), each = 2, times = 4)
  )
})

test_that("grouping columns outside grpid_cols do not enter the numbering", {
  # Plasma and urine have the same two windows, and the same numbers
  o_nca <- grpid_results(parts = c("plasma", "urine"), periods = 1)
  ret <- as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Period = "P"))
  ret <- ret[order(ret$Part, ret$end, ret$PPTESTCD), ]
  expect_equal(ret$Part, rep(c("plasma", "urine"), each = 4))
  expect_equal(ret$PPGRPID, rep(c("P1.I01", "P1.I02"), each = 2, times = 2))
  # A window that only urine has takes the next number among the windows of
  # the subject, wherever it came from
  o_nca_extra <-
    grpid_results(
      parts = c("plasma", "urine"), periods = 1,
      windows = list(c(0, 2), c(0, 4))
    )
  o_nca_extra$result <-
    o_nca_extra$result[!(o_nca_extra$result$Part %in% "plasma" & o_nca_extra$result$end == 4), ]
  ret_extra <- as.data.frame(o_nca_extra, out_format = "cdisc")
  ret_extra <- ret_extra[order(ret_extra$Part, ret_extra$end, ret_extra$PPTESTCD), ]
  expect_equal(ret_extra$Part, rep(c("plasma", "urine", "urine"), each = 2))
  expect_equal(ret_extra$end, rep(c(2, 2, 4), each = 2))
  expect_equal(ret_extra$PPGRPID, rep(c("I01", "I01", "I02"), each = 2))
})

test_that("records of one interval share its number, whatever the order of the specification", {
  o_nca <- grpid_results(periods = 1, windows = list(c(1, 5), c(0, Inf), c(0, 3), c(0, 2)))
  ret <- as.data.frame(o_nca, out_format = "cdisc")
  ret <- ret[order(ret$start, ret$end, ret$PPTESTCD), ]
  expect_equal(ret$start, rep(c(0, 0, 0, 1), each = 2))
  expect_equal(ret$end, rep(c(2, 3, Inf, 5), each = 2))
  expect_equal(ret$PPGRPID, rep(c("I01", "I02", "I03", "I04"), each = 2))
})

test_that("each subject numbers its own intervals", {
  o_nca <- grpid_results(periods = 1, subjects = 1:2)
  # The same windows have the same numbers for every subject, and different
  # windows of one subject differ
  expect_equal(grpid_text(o_nca), rep(c("I01", "I02"), each = 2, times = 2))
  # A window that only the second subject has is the first of that subject
  o_nca$result <- o_nca$result[!(o_nca$result$subject == 2 & o_nca$result$end == 2), ]
  ret <- as.data.frame(o_nca, out_format = "cdisc")
  ret <- ret[order(ret$subject, ret$end, ret$PPTESTCD), ]
  expect_equal(ret$subject, rep(1:2, times = c(4, 2)))
  expect_equal(ret$PPGRPID, c("I01", "I01", "I02", "I02", "I01", "I01"))
})

test_that("an interval without rows in the results has no number", {
  o_nca <- grpid_results(periods = 1)
  o_nca$result <- o_nca$result[o_nca$result$end != 2, ]
  expect_equal(grpid_text(o_nca), c("I01", "I01"))
})

test_that("sparse results are numbered by their groups", {
  d_sparse <-
    data.frame(
      id = rep(1:8, 2), trt = rep(c("A", "B"), each = 8),
      time = rep(rep(c(0, 1, 2, 4), each = 2), 2) + rep(c(0, 24), each = 8),
      conc = rep(c(0, 0, 2, 3, 1, 1.5, 0.4, 0.6), 2)
    )
  o_nca <-
    suppressMessages(pk.nca(
      PKNCAdata(
        PKNCAconc(d_sparse, conc ~ time | trt + id, sparse = TRUE),
        PKNCAdose(data.frame(trt = c("A", "B"), time = c(0, 24), dose = 10), dose ~ time | trt),
        intervals = data.frame(trt = c("A", "B"), start = c(0, 24), end = c(4, 28), auclast = TRUE)
      )
    ))
  ret <- as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(trt = "T"))
  expect_equal(unique(ret[, c("trt", "PPGRPID")]), data.frame(trt = c("A", "B"), PPGRPID = c("TA.I01", "TB.I01")), ignore_attr = TRUE)
  # trt is not in the numbering without grpid_cols, so the two windows of the
  # study are the first and second
  ret_no_cols <- as.data.frame(o_nca, out_format = "cdisc")
  expect_equal(unique(ret_no_cols[, c("trt", "PPGRPID")]), data.frame(trt = c("A", "B"), PPGRPID = c("I01", "I02")), ignore_attr = TRUE)
})

test_that("grpid_cols of PKNCAdata is the default and as.data.frame overrides it", {
  o_nca <- grpid_results(periods = 1, grpid_cols = c(Part = ""))
  expect_equal(o_nca$data$grpid_cols, c(Part = ""))
  expect_equal(grpid_text(o_nca), c("A.I01", "A.I01", "A.I02", "A.I02"))
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Period = "P")),
    c("P1.I01", "P1.I01", "P1.I02", "P1.I02")
  )
  # An empty vector asks for the interval-only identifier
  expect_equal(grpid_text(o_nca, grpid_cols = character()), c("I01", "I01", "I02", "I02"))
  # Without a default, the PKNCAdata object has none
  expect_null(grpid_results(periods = 1)$data$grpid_cols)
})

test_that("grpid_numeric of PKNCAdata is the default and as.data.frame overrides it", {
  o_nca <-
    grpid_results(
      periods = c("01", "02"),
      grpid_cols = c(Part = "", Period = "P"),
      grpid_numeric = "Period"
    )
  expect_equal(o_nca$data$grpid_numeric, "Period")
  expect_equal(
    grpid_text(o_nca),
    c("A.P1.I01", "A.P1.I01", "A.P1.I02", "A.P1.I02", "A.P2.I01", "A.P2.I01", "A.P2.I02", "A.P2.I02")
  )
  # character() turns the default off, so the text is kept as it is
  expect_equal(
    grpid_text(o_nca, grpid_numeric = character()),
    rep(c("A.P01.I01", "A.P01.I02", "A.P02.I01", "A.P02.I02"), each = 2)
  )
  # The default applies to the columns that are in use
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Part = "S")),
    rep(c("SA.I01", "SA.I02"), each = 2, times = 2)
  )
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Period = "Q")),
    rep(c("Q1.I01", "Q1.I02", "Q2.I01", "Q2.I02"), each = 2)
  )
  # An explicit value must be in the grpid_cols that are in use
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Part = ""), grpid_numeric = "Period"),
    class = "pknca_error_grpid_numeric_invalid"
  )
  # Without a default, the PKNCAdata object has none
  expect_null(grpid_results(periods = 1)$data$grpid_numeric)
})

test_that("PKNCAdata checks grpid_numeric against grpid_cols", {
  expect_error(
    grpid_results(grpid_cols = c(Part = ""), grpid_numeric = "Period"),
    class = "pknca_error_grpid_numeric_invalid"
  )
  expect_error(
    grpid_results(grpid_numeric = "Period"),
    class = "pknca_error_grpid_numeric_invalid"
  )
})

test_that("the period is a number with grpid_numeric", {
  o_nca <- grpid_results(periods = c("01", "02"))
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Period = "P"), grpid_numeric = "Period"),
    c(rep(c("P1.I01", "P1.I02"), each = 2), rep(c("P2.I01", "P2.I02"), each = 2))
  )
  # Without it, the text is kept as it is
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Period = "P"))[1],
    "P01.I01"
  )
  # A number stored as a number is written as that number
  o_nca_num <- grpid_results(periods = c(1, 12))
  expect_equal(
    grpid_text(o_nca_num, grpid_cols = c(Period = "P"), grpid_numeric = "Period")[c(1, 5)],
    c("P1.I01", "P12.I01")
  )
})

test_that("numbers are written in full, without an exponent", {
  expect_equal(pknca_grpid_value_text(c(100000, 2), col = "Period", numeric = FALSE), c("100000", "2"))
  expect_equal(pknca_grpid_value_text(c(100000, 2), col = "Period", numeric = TRUE), c("100000", "2"))
  o_nca <- grpid_results(periods = c(100000, 1), windows = list(c(0, 4)))
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Period = "P")),
    rep(c("P1.I01", "P100000.I01"), each = 2)
  )
})

test_that("grpid_numeric values that are not whole numbers of at least 1 are errors", {
  for (period in c("Screening", "0", "-1", "1.5", "Inf", NA_character_)) {
    o_nca <- grpid_results(periods = c("1", "2"))
    o_nca$result$Period[o_nca$result$Period %in% "2"] <- period
    expect_error(
      as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Period = "P"), grpid_numeric = "Period"),
      class = "pknca_error_grpid_numeric_invalid",
      info = as.character(period)
    )
  }
  # The message lists only the offending values
  o_nca <- grpid_results(periods = c("1", "2", "x"))
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Period = "P"), grpid_numeric = "Period"),
    class = "pknca_error_grpid_numeric_invalid",
    regexp = "Period.*: \"x\"$"
  )
  expect_equal(pknca_grpid_value_text(c("01", "02", "01"), col = "Period", numeric = TRUE), c("1", "2", "1"))
  expect_equal(pknca_grpid_value_text(c(3, 10), col = "Period", numeric = TRUE), c("3", "10"))
})

test_that("two values that give the same text are an error", {
  # Two spellings of one number cannot be told apart
  o_nca <- grpid_results(periods = c("01", "1"))
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Period = "P"), grpid_numeric = "Period"),
    class = "pknca_error_grpid_value_collision",
    regexp = "Period.*same group identifier text: 1"
  )
  # Without grpid_numeric they are different texts
  expect_equal(
    grpid_text(o_nca, grpid_cols = c(Period = "P"))[c(1, 5)],
    c("P01.I01", "P1.I01")
  )
})

test_that("grpid values with the separator or without text are errors", {
  o_nca <- grpid_results(parts = c("A", "B.1"), periods = 1)
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Part = "")),
    class = "pknca_error_grpid_value_invalid",
    regexp = "Part.*'\\.'.*\"B\\.1\""
  )
  o_nca_empty <- grpid_results(parts = c("A", ""), periods = 1)
  expect_error(
    as.data.frame(o_nca_empty, out_format = "cdisc", grpid_cols = c(Part = "")),
    class = "pknca_error_grpid_value_invalid",
    regexp = "Part.*empty.*\"A\", \"\""
  )
  # A missing value in a text column
  o_nca_na <- grpid_results(periods = 1)
  o_nca_na$result$Part[1] <- NA
  expect_error(
    as.data.frame(o_nca_na, out_format = "cdisc", grpid_cols = c(Part = "")),
    class = "pknca_error_grpid_value_invalid",
    regexp = "Part.*missing.*NA, \"A\""
  )
  # The separator is not allowed in the prefix either, and the message says
  # which column and prefix
  expect_error(
    as.data.frame(grpid_results(periods = 1), out_format = "cdisc", grpid_cols = c(Period = "P.")),
    class = "pknca_error_grpid_cols_invalid",
    regexp = "column 'Period' has 'P\\.'"
  )
})

test_that("a factor column is written as its labels", {
  o_nca <- grpid_results(parts = c("A", "B"), periods = 1)
  o_nca$result$Part <- factor(o_nca$result$Part, levels = c("B", "A"))
  expect_equal(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Part = "S"))$PPGRPID,
    paste0("S", o_nca$result$Part, ".I0", ifelse(o_nca$result$end == 2, 1, 2))
  )
})

test_that("grpid_cols may not name the subject or analyte, or a column that is not a group", {
  o_nca <- grpid_results(periods = 1)
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Part = "", subject = "S")),
    class = "pknca_error_grpid_cols_subject_analyte",
    regexp = "subject"
  )
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(analyte = "A")),
    class = "pknca_error_grpid_cols_subject_analyte",
    regexp = "analyte"
  )
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(dose = "D")),
    class = "pknca_error_grpid_cols_not_group",
    regexp = "dose"
  )
  # PKNCAdata() checks the argument too
  expect_error(
    grpid_results(grpid_cols = c(subject = "S")),
    class = "pknca_error_grpid_cols_subject_analyte"
  )
})

test_that("grpid_cols and grpid_numeric must be the right type", {
  o_conc <- as_PKNCAconc(grpid_results(periods = 1))
  expect_null(assert_grpid_cols(NULL, o_conc))
  expect_equal(assert_grpid_cols(character(), o_conc), character())
  expect_equal(assert_grpid_cols(c(Part = "", Period = "P"), o_conc), c(Part = "", Period = "P"))
  bad <-
    list(
      list(1, "not numeric"),
      list(list(Part = "A"), "not list"),
      list("P", "names are: none"),
      list(c("P", "Q"), "names are: none"),
      list(c(Part = "A", "Q"), "names are: 'Part', ''"),
      list(c(Part = "A", Part = "B"), "repeated: Part"),
      list(c(Part = NA_character_), "missing value.*: Part")
    )
  for (current in bad) {
    expect_error(
      assert_grpid_cols(current[[1]], o_conc),
      class = "pknca_error_grpid_cols_invalid",
      info = current[[2]]
    )
  }
  expect_error(assert_grpid_cols(1, o_conc), regexp = "not numeric")
  expect_error(assert_grpid_cols(list(Part = "A"), o_conc), regexp = "not list")
  expect_error(assert_grpid_cols(c(Part = "A", Part = "B"), o_conc), regexp = "repeated: Part")
  expect_error(
    assert_grpid_cols(c(Part = "", Period = NA_character_), o_conc),
    regexp = "missing value.*: Period"
  )
  expect_error(
    assert_grpid_cols(c(Part = ""), o_conc, grpid_numeric = "Period"),
    class = "pknca_error_grpid_numeric_invalid",
    regexp = "Period"
  )
  expect_error(
    assert_grpid_cols(c(Part = ""), o_conc, grpid_numeric = 1),
    class = "pknca_error_grpid_numeric_invalid"
  )
  expect_error(
    assert_grpid_cols(c(Part = ""), o_conc, grpid_numeric = NA_character_),
    class = "pknca_error_grpid_numeric_invalid"
  )
})

test_that("the interval number is dense within each group, by start and then end", {
  data <-
    data.frame(
      g = c("b", "a", "a", "a", "a", "b", "a"),
      start = c(0, 5, 0, 0, 0, 0, 5),
      end = c(Inf, 8, 24, 12, 24, 6, 8)
    )
  # Group a: (0, 12) 1, (0, 24) 2, (5, 8) 3; group b: (0, 6) 1, (0, Inf) 2
  expect_equal(pknca_interval_number(data, "g"), c(2L, 3L, 2L, 1L, 2L, 1L, 3L))
  # Without groups, every row is in one group
  expect_equal(pknca_interval_number(data, character()), c(4L, 5L, 3L, 2L, 3L, 1L, 5L))
  expect_equal(pknca_interval_number(data[0, ], "g"), integer())
  # A missing group value is its own group, not the text "NA"
  data_na <- data.frame(g = c(NA, "NA"), start = c(0, 1), end = 2)
  expect_equal(pknca_interval_number(data_na, "g"), c(1L, 1L))
  expect_equal(pknca_interval_number(data.frame(g = "NA", start = c(0, 1), end = 2), "g"), 1:2)
  # Windows that differ in the last digits are different windows
  expect_equal(
    pknca_interval_number(data.frame(g = "a", start = c(0, 1e-12), end = 1), "g"),
    1:2
  )
})

test_that("a missing interval start or end is an error", {
  expect_error(
    pknca_interval_number(data.frame(g = "a", start = NA_real_, end = 1), "g"),
    class = "pknca_error_grpid_interval_missing"
  )
  expect_error(
    pknca_interval_number(data.frame(g = "a", start = 0, end = NA_real_), "g"),
    class = "pknca_error_grpid_interval_missing"
  )
})

test_that("the interval number is padded to the digits of the largest number, and at least two", {
  expect_equal(pknca_grpid_format(list("A"), c(1L, 99L), width = 2), c("A.I01", "A.I99"))
  expect_equal(pknca_grpid_format(list("A", "P1"), c(1L, 100L), width = 3), c("A.P1.I001", "A.P1.I100"))
  expect_equal(pknca_grpid_format(list(), c(1L, 12L), width = 2), c("I01", "I12"))
  expect_equal(pknca_grpid_format(list(Part = "A"), 1000L, width = 4), "A.I1000")

  windows <- lapply(0:99, function(i) c(i, i + 2))
  o_nca <- grpid_results(periods = 1, windows = windows)
  ret <- as.data.frame(o_nca, out_format = "cdisc")
  ret <- ret[order(ret$start, ret$PPTESTCD), ]
  expect_equal(ret$PPGRPID, rep(sprintf("I%03d", 1:100), each = 2))
  # Text order is time order
  expect_equal(order(ret$PPGRPID), seq_len(nrow(ret)))
  # 99 intervals stay at two digits
  o_nca_99 <- grpid_results(periods = 1, windows = windows[1:99])
  ret_99 <- as.data.frame(o_nca_99, out_format = "cdisc")
  expect_equal(sort(unique(ret_99$PPGRPID)), sprintf("I%02d", 1:99))
})

test_that("excluded and unrequested rows do not change the numbers or the width", {
  windows <- lapply(0:99, function(i) c(i, i + 2))
  o_nca <- grpid_results(periods = 1, windows = windows)
  # Only the last three intervals are left, and they keep their numbers and
  # the three digits of the 100 intervals
  o_nca$result$exclude[o_nca$result$start < 97] <- "excluded for the test"
  ret <- as.data.frame(o_nca, out_format = "cdisc", filter_excluded = TRUE)
  ret <- ret[order(ret$start, ret$PPTESTCD), ]
  expect_equal(ret$start, rep(97:99, each = 2))
  expect_equal(ret$PPGRPID, rep(c("I098", "I099", "I100"), each = 2))
  # Intervals that are not requested are not in the output, and the rest keep
  # their numbers
  o_nca_requested <- grpid_results(periods = 1)
  o_nca_requested$data$intervals$cmax[o_nca_requested$data$intervals$end == 2] <- FALSE
  o_nca_requested$data$intervals$tmax[o_nca_requested$data$intervals$end == 2] <- FALSE
  ret_requested <- as.data.frame(o_nca_requested, out_format = "cdisc", filter_requested = TRUE)
  expect_equal(unique(ret_requested$end), 4)
  expect_equal(ret_requested$PPGRPID, c("I02", "I02"))
  # A bad value in an excluded row is still an error
  o_nca_bad <- grpid_results(parts = c("A", "B.1"), periods = 1)
  o_nca_bad$result$exclude[o_nca_bad$result$Part %in% "B.1"] <- "excluded for the test"
  expect_error(
    as.data.frame(o_nca_bad, out_format = "cdisc", grpid_cols = c(Part = ""), filter_excluded = TRUE),
    class = "pknca_error_grpid_value_invalid"
  )
})

test_that("an output without rows has a PPGRPID column without rows", {
  o_nca <- grpid_results(periods = 1)
  o_nca$data$intervals$cmax <- FALSE
  o_nca$data$intervals$tmax <- FALSE
  for (grpid_cols in list(NULL, c(Part = "", Period = "P"))) {
    ret <- as.data.frame(o_nca, out_format = "cdisc", filter_requested = TRUE, grpid_cols = grpid_cols)
    expect_equal(nrow(ret), 0)
    expect_equal(ret$PPGRPID, character())
  }
  # The arguments are still checked
  expect_error(
    as.data.frame(o_nca, out_format = "cdisc", filter_requested = TRUE, grpid_cols = c(subject = "S")),
    class = "pknca_error_grpid_cols_subject_analyte"
  )
  # Results without rows
  o_nca$result <- o_nca$result[0, ]
  expect_equal(as.data.frame(o_nca, out_format = "cdisc", grpid_cols = c(Part = ""))$PPGRPID, character())
})

test_that("PPGRPID numbers intervals split by imputation method apart", {
  d <- Theoph[Theoph$Subject %in% c(1, 2), ]
  o_data <-
    PKNCAdata(
      PKNCAconc(d, conc ~ Time | Subject),
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE, impute = c("start_conc0", NA))
    )
  o_nca <- suppressMessages(pk.nca(o_data))
  d_cdisc <- as.data.frame(o_nca, out_format = "cdisc")
  d_cmax <- d_cdisc[d_cdisc$PPTESTCD %in% "CMAX", ]
  expect_equal(d_cmax$impute, c("start_conc0", NA, "start_conc0", NA))
  expect_equal(d_cmax$PPGRPID, c("I01", "I02", "I01", "I02"))
  expect_equal(anyDuplicated(d_cdisc[, c("Subject", "PPGRPID", "PPTESTCD")]), 0L)
})

test_that("pknca_interval_number() numbers same-window rows apart by window_cols", {
  d <- data.frame(g = c("a", "a", "a", "b"), start = 0, end = c(24, 24, 48, 24), m = c("x", "y", "x", "x"))
  expect_equal(pknca_interval_number(d, "g"), c(1L, 1L, 2L, 1L))
  expect_equal(pknca_interval_number(d, "g", window_cols = "m"), c(1L, 2L, 3L, 1L))
})

test_that("CDISC output keeps and numbers global keep_interval_cols apart", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(keep_interval_cols = "visit")

  d_conc <- data.frame(Subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  iv <- data.frame(
    start = c(0, 0),
    end = c(2, 2),
    cmax = c(TRUE, TRUE),
    visit = c("Day1", "Day2")
  )
  res <- pk.nca(PKNCAdata(PKNCAconc(d_conc, conc ~ time | Subject), intervals = iv))
  d_cdisc <- as.data.frame(res, out_format = "cdisc")
  expect_identical(d_cdisc$visit, c("Day1", "Day2"))
  expect_identical(d_cdisc$PPGRPID, c("I01", "I02"))
  expect_equal(d_cdisc$PPORRES, c(10, 10))

  # Unmerged data$options falls back to global PKNCA.options()
  res_unmerged <- res
  res_unmerged$data$options <- list()
  d_unmerged <- as.data.frame(res_unmerged, out_format = "cdisc")
  expect_identical(d_unmerged$visit, c("Day1", "Day2"))
  expect_identical(d_unmerged$PPGRPID, c("I01", "I02"))
})

test_that("pknca_interval_group_key() handles NA, 'NA', lists, and degenerate inputs", {
  d <- data.frame(a = c(NA_character_, "NA", "x"), b = c(1L, 1L, NA_integer_))
  keys <- pknca_interval_group_key(d, c("a", "b"))
  expect_identical(keys, c("\001NA\001\r1", "NA\r1", "x\r\001NA\001"))
  expect_false(identical(keys[1], keys[2]))

  # Single row and named list inputs
  expect_identical(
    pknca_interval_group_key(d[1, , drop = FALSE], c("a", "b")),
    "\001NA\001\r1"
  )
  expect_identical(
    pknca_interval_group_key(list(a = NA_character_, b = 1L), c("a", "b")),
    "\001NA\001\r1"
  )

  # Empty group_cols and empty inputs
  expect_identical(pknca_interval_group_key(d, character(0)), c("", "", ""))
  expect_identical(pknca_interval_group_key(d[0, , drop = FALSE], c("a", "b")), character(0))
  expect_identical(pknca_interval_group_key(d[0, , drop = FALSE], character(0)), character(0))
  expect_identical(pknca_interval_group_key(list(a = c("x", "y")), character(0)), c("", ""))
  expect_identical(pknca_interval_group_key(list(), character(0)), character(0))
})

test_that("pknca_grpid_key_text() keeps NaN distinct from NA", {
  num_keys <- pknca_grpid_key_text(c(NA_real_, NaN, 1))
  expect_identical(num_keys, c("\001NA\001", "NaN", "1"))
  expect_false(identical(num_keys[1], num_keys[2]))

  expect_identical(
    pknca_grpid_key_text(c(NA_character_, "NA", "NaN")),
    c("\001NA\001", "NA", "NaN")
  )
  expect_identical(pknca_grpid_key_text(numeric(0)), character(0))
  expect_identical(pknca_grpid_key_text(NA_real_), "\001NA\001")
  expect_identical(pknca_grpid_key_text(NaN), "NaN")
  expect_identical(
    pknca_grpid_key_text(c(1 + 0i, NA_complex_, complex(real = NaN, imaginary = 0))),
    c("1+0i", "\001NA\001", "NaN+0i")
  )

  # Numeric NA and NaN stay in separate groups in interval numbering
  d_nan <- data.frame(
    g = c(NA_real_, NaN, NA_real_, NaN),
    start = c(0, 0, 1, 1),
    end = 2
  )
  expect_identical(
    pknca_interval_group_key(d_nan, "g"),
    c("\001NA\001", "NaN", "\001NA\001", "NaN")
  )
  expect_identical(pknca_interval_number(d_nan, "g"), c(1L, 1L, 2L, 2L))
  expect_identical(
    pknca_interval_number(data.frame(g = c(NA_real_, NaN), start = c(0, 1), end = 2), "g"),
    c(1L, 1L)
  )
})

test_that("pknca_interval_group_key() and window keys do not collide on separator or escape bytes", {
  # Values containing "\r" across column boundaries stay distinct
  d_cr <- data.frame(
    study = c("A\rB", "A", "A\001\rB", "A\001"),
    arm = c("C", "B\rC", "C", "\rB\rC"),
    stringsAsFactors = FALSE
  )
  keys_cr <- pknca_interval_group_key(d_cr, c("study", "arm"))
  expect_identical(length(unique(keys_cr)), nrow(d_cr))

  # Literal NA sentinel and escape byte stay distinct from NA and each other
  vals <- c(NA_character_, "NA", "\001NA\001", "\001", "\001\001", "\r", "\001\r", "")
  k_vals <- pknca_grpid_key_text(vals)
  expect_identical(length(unique(k_vals)), length(vals))

  # Factor and character columns containing "\r" match identically
  d_fac <- data.frame(
    study = factor(c("A\rB", "A"), levels = c("A", "A\rB")),
    arm = factor(c("C", "B\rC"))
  )
  expect_identical(
    pknca_interval_group_key(d_fac, c("study", "arm")),
    keys_cr[1:2]
  )

  # Interval numbering keeps groups separated by "\r" apart
  d_num <- data.frame(
    study = c("A\rB", "A"),
    arm = c("C", "B\rC"),
    start = c(0, 2),
    end = c(2, 4),
    stringsAsFactors = FALSE
  )
  expect_identical(pknca_interval_number(d_num, c("study", "arm")), c(1L, 1L))

  # Window keys keep NA and NaN bounds and "\r" groups distinct, and handle 0 rows
  d_win <- data.frame(
    study = c("A\rB", "A", "A", "A"),
    arm = c("C", "B\rC", "B\rC", "B\rC"),
    start = c(0, 0, NA_real_, NaN),
    end = c(2, 2, Inf, Inf),
    stringsAsFactors = FALSE
  )
  w_keys <- pknca_interval_window_key(d_win, c("study", "arm"))
  expect_identical(length(unique(w_keys)), 4L)
  expect_identical(
    pknca_interval_window_key(d_win[0L, , drop = FALSE], c("study", "arm")),
    character(0)
  )
})

test_that("pknca_grpid_key_text() gives whole integer and double values one key text", {
  int_vals <- c(-2147483647L, -100000L, 0L, 100000L, 200000L, 2147483647L)
  dbl_vals <- c(-2147483647, -100000, 0, 100000, 200000, 2147483647)
  expected <- c(
    "-2147483647", "-100000", "0", "100000", "200000", "2147483647"
  )
  expect_identical(pknca_grpid_key_text(int_vals), expected)
  expect_identical(pknca_grpid_key_text(dbl_vals), expected)

  # Negative zero gives "0" and matches 0 and 0L
  expect_identical(pknca_grpid_key_text(c(-0.0, 0.0)), c("0", "0"))
  expect_identical(pknca_grpid_key_text(-0.0), "0")

  # Whole doubles stay non-scientific even under a negative scipen option
  expect_identical(
    withr::with_options(
      list(scipen = -5),
      pknca_grpid_key_text(c(100, 100000, 200000))
    ),
    c("100", "100000", "200000")
  )

  # Mixed whole doubles, non-whole doubles, out-of-range doubles, NA, NaN, Inf
  mixed <- c(
    100000, 100000.5, 1e-05, -0.0, NA_real_, NaN, Inf, -Inf,
    2147483648, -2147483648, 1e12, -1e12
  )
  expect_no_warning(mixed_keys <- pknca_grpid_key_text(mixed))
  expect_identical(
    mixed_keys,
    c(
      "100000", "100000.5", "1e-05", "0", "\001NA\001", "NaN", "Inf", "-Inf",
      as.character(2147483648), as.character(-2147483648), "1e+12", "-1e+12"
    )
  )

  # Degenerate double vectors: empty, single value, all fractional, all NA
  expect_identical(pknca_grpid_key_text(numeric(0)), character(0))
  expect_identical(pknca_grpid_key_text(100000), "100000")
  expect_identical(pknca_grpid_key_text(c(1.5, 2.5)), c("1.5", "2.5"))
  expect_identical(
    pknca_grpid_key_text(c(NA_real_, NA_real_)),
    c("\001NA\001", "\001NA\001")
  )

  # Classed doubles (Date, POSIXct, difftime), factors, and text keep as.character()
  d_dates <- as.Date(c("2020-01-01", NA))
  expect_identical(pknca_grpid_key_text(d_dates), c("2020-01-01", "\001NA\001"))
  d_posix <- as.POSIXct(c("2020-01-01 08:00:00", NA), tz = "UTC")
  expect_identical(
    pknca_grpid_key_text(d_posix),
    c(as.character(d_posix[1L]), "\001NA\001")
  )
  d_diff <- as.difftime(c(100000, NA), units = "secs")
  expect_identical(
    pknca_grpid_key_text(d_diff),
    c(as.character(d_diff[1L]), "\001NA\001")
  )
  expect_identical(
    pknca_grpid_key_text(factor(c(100000, 200000))),
    c("1e+05", "2e+05")
  )
  expect_identical(
    pknca_grpid_key_text(c("100000", "1e+05")),
    c("100000", "1e+05")
  )

  # Group and window keys match across integer and double tables
  d_int <- data.frame(subject = c(100000L, 200000L), start = 0, end = 24)
  d_dbl <- data.frame(subject = c(100000, 200000), start = 0, end = 24)
  expect_identical(
    pknca_interval_group_key(d_int, "subject"),
    pknca_interval_group_key(d_dbl, "subject")
  )
  expect_identical(
    pknca_interval_window_key(d_int, "subject"),
    pknca_interval_window_key(d_dbl, "subject")
  )

  # PPGRPID text stays unchanged for both integer and double periods
  o_int <- grpid_results(periods = c(100000L, 200000L), windows = list(c(0, 4)))
  o_dbl <- grpid_results(periods = c(100000, 200000), windows = list(c(0, 4)))
  expect_identical(
    grpid_text(o_int, grpid_cols = c(Period = "P")),
    c("P100000.I01", "P100000.I01", "P200000.I01", "P200000.I01")
  )
  expect_identical(
    grpid_text(o_dbl, grpid_cols = c(Period = "P")),
    c("P100000.I01", "P100000.I01", "P200000.I01", "P200000.I01")
  )
})
