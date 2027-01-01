test_that("check.conversion", {
  good <- LETTERS
  expect_equal(check.conversion(good, as.character), good)
  expect_error(
    expect_warning(
      check.conversion(good, as.numeric)
    ),
    regexp="26 new NA value\\(s\\) created during conversion"
  )
  good <- 1:5
  expect_equal(check.conversion(good, as.character),
               as.character(good))
})

test_that("Rounding", {
  expect_error(roundString(1, c(2, 3)),
               regexp="digits must either be a scalar or the same length as x")
  expect_equal(roundString(11), "11")
  expect_equal(roundString(5), "5")
  expect_equal(roundString(0.05), "0")
  expect_equal(roundString(NA), "NA")
  expect_equal(roundString(NaN), "NaN")
  expect_equal(roundString(Inf), "Inf")
  expect_equal(roundString(-Inf), "-Inf")
  # Respecting the digits
  expect_equal(roundString(0.05, 3), "0.050")
  expect_equal(roundString(123.05, 3), "123.050")
  expect_equal(roundString(c(100, 0.1), 3), c("100.000", "0.100"),
               info="Vectors work with different orders of magnitude work")
  expect_equal(roundString(c(100, 0.1), c(0, 3)), c("100", "0.100"),
               info="Vectors of digits work")
  expect_equal(roundString(c(0.1, NA), digits=3), c("0.100", "NA"),
               info="Mixed inputs (NA, NaN, Inf or numeric), NA")
  expect_equal(roundString(c(0.1, NA, NaN, Inf, -Inf), digits=3),
               c("0.100", "NA", "NaN", "Inf", "-Inf"),
               info="Mixed inputs (NA, NaN, Inf or numeric)")
  # All zeros
  expect_equal(roundString(0, digits=3), "0.000")
  expect_equal(roundString(c(0, NA), digits=3), c("0.000", "NA"))
  # scientific notation
  expect_equal(roundString(1234567, digits=3, sci_range=5), "1.234567000e6",
               info="sci_range works with roundString (even if it looks odd)")
  expect_warning(roundString(1234567, digits=3, si_range=5),
                 regexp="The si_range argument is deprecated, please use sci_range")
  expect_equal(roundString(1234567, digits=3, sci_range=5),
               roundString(1234567, digits=3, sci_range=5),
               info="sci_range works with roundString (even if it looks odd)")
  expect_equal(roundString(1234567, digits=3, sci_range=5, sci_sep="x10^"),
               "1.234567000x10^6",
               info="sci_sep is respected.")
  expect_equal(roundString(c(1e7, 1e10), digits=c(-3, -9), sci_range=5),
               c("1.0000e7", "1.0e10"),
               info="Different numbers of digits for rounding work with roundString")
  expect_equal(
    roundString(c(1e7, 1e8), digits = 2, sci_range = 5),
    c("1.000000000e7", "1.0000000000e8")
  )
  expect_equal(
    roundString(c(1e7, 1e7), digits = 2, sci_range = 5),
    c("1.000000000e7", "1.000000000e7")
  )
  expect_equal(
    roundString(c(-1e7, -1e8), digits = 2, sci_range = 5),
    c("-1.000000000e7", "-1.0000000000e8")
  )
  expect_equal(
    roundString(c(1e-7, 1e-8), digits = 10, sci_range = 5),
    c("1.000e-7", "1.00e-8")
  )
  expect_equal(
    roundString(
      c(1e7, 5, 1e-7, 1e8, NA, NaN, Inf, -Inf, 0),
      digits = 2,
      sci_range = 5
    ),
    c(
      "1.000000000e7", "5.00", "0.00", "1.0000000000e8",
      "NA", "NaN", "Inf", "-Inf", "0.00"
    )
  )
  expect_equal(
    roundString(c(1e7, 1e8), digits = 2, sci_range = 5, sci_sep = "x10^"),
    c("1.000000000x10^7", "1.0000000000x10^8")
  )
  # Degenerate inputs
  expect_identical(
    roundString(numeric(0), digits = 2, sci_range = 5),
    character(0)
  )
  expect_identical(
    roundString(numeric(0), digits = numeric(0), sci_range = 5),
    character(0)
  )
  expect_identical(
    roundString(NA_real_, digits = 2, sci_range = 5),
    "NA"
  )
  expect_identical(
    roundString(1e7, digits = 2, sci_range = 5),
    "1.000000000e7"
  )
  expect_error(
    roundString(1, c(2, 3)),
    class = "pknca_error_digits_length"
  )
})

test_that("Significance", {
  expect_equal(signifString(11), "11.0000")
  expect_equal(signifString(5), "5.00000")
  expect_equal(signifString(0.05), "0.0500000")
  expect_equal(signifString(NA), "NA")
  expect_equal(signifString(NaN), "NaN")
  expect_equal(signifString(Inf), "Inf")
  expect_equal(signifString(-Inf), "-Inf")
  # Respecting the digits
  expect_equal(signifString(0.05, 3), "0.0500")
  expect_equal(signifString(123.05, 3), "123")
  expect_equal(signifString(123456.05, 3), "123000")
  expect_warning(signifString(123456.05, 3, si_range=6),
                regexp="The si_range argument is deprecated, please use sci_range")
  expect_warning(
    expect_equal(
      signifString(123456.05, 3, sci_range=6),
      signifString(123456.05, 3, si_range=6),
      info="si_range and sci_range arguments are treated equally."
    )
  )
  expect_equal(signifString(123456.05, 3, sci_range=6), "123000")
  expect_equal(signifString(123456.05, 3, sci_range=5), "1.23e5")
  expect_equal(signifString(-123000.05, 3, sci_range=5), "-1.23e5")
  expect_equal(signifString(999999, 3, sci_range=6), "1.00e6",
               info="Rounding around the edge of the sci_range works correctly (going up)")
  expect_equal(signifString(999999, 7, sci_range=6), "999999.0",
               info="Rounding around the edge of the sci_range works correctly (going staying the same)")
  expect_equal(signifString(-.05, 3), "-0.0500")
  # Exact orders of magnitude work on both sides of 0
  expect_equal(signifString(0.01, 3), "0.0100")
  expect_equal(signifString(1, 3), "1.00")
  expect_equal(signifString(100, 3), "100")
  # Vectors work with different orders of magnitude work
  expect_equal(signifString(c(100, 0.1), 3), c("100", "0.100"))
  # Rounding to a higher number of significant digits works correctly
  expect_equal(signifString(0.9999999, 3), "1.00")
  # Mixed inputs (NA, NaN, Inf or numeric)
  expect_equal(signifString(NA), "NA")
  expect_equal(signifString(c(0.1, NA), digits=3), c("0.100", "NA"))
  expect_equal(signifString(c(0.1, NA, NaN, Inf, -Inf), digits=3),
               c("0.100", "NA", "NaN", "Inf", "-Inf"))
  # All zeros
  expect_equal(signifString(0, digits=3), "0.000")
  expect_equal(signifString(c(0, NA), digits=3), c("0.000", "NA"))

  expect_equal(signifString(1234567, digits=3, sci_range=5, sci_sep="x10^"),
               "1.23x10^6",
               info="sci_sep is respected.")
  expect_equal(signifString(c(1e7, 1e10), digits=3),
               c("1.00e7", "1.00e10"),
               info="Different numbers of digits for rounding work with signifString")

  # Data Frames
  expect_equal(
    signifString(data.frame(A=c(0, 1.111111),
                            B=factor(LETTERS[1:2]),
                            C=LETTERS[1:2]),
                 digits=3),
    data.frame(A=c("0.000", "1.11"),
               B=factor(LETTERS[1:2]),
               C=LETTERS[1:2]),
    ignore_attr=TRUE,
    info="Data frame significance is calculated correctly"
  )
  expect_equal(
    signifString(data.frame(A=c(0, 1.111111),
                            B=factor(LETTERS[1:2]),
                            C=LETTERS[1:2]),
                 digits=4),
    data.frame(A=c("0.0000", "1.111"),
               B=factor(LETTERS[1:2]),
               C=LETTERS[1:2]),
    ignore_attr=TRUE,
    info="Data frame digits are respected"
  )
})

test_that("signifString stops when bad arguments are passed", {
  expect_error(
    signifString(1, foo=1),
    regexp="Additional, unsupported arguments were passed",
    fixed=TRUE
  )
})

test_that("signifString aligns vector digits with x across special values", {
  x_na <- c(NA, 1.23456, 9.87654)
  digits_na <- c(2, 3, 4)
  res_na <- expect_no_warning(signifString(x_na, digits = digits_na))
  expect_equal(res_na, c("NA", "1.23", "9.877"))
  expect_equal(
    res_na,
    mapply(signifString, x_na, digits_na, USE.NAMES = FALSE)
  )

  x_mixed <- c(0, 1.23456, Inf, NaN, 9.87654, -Inf, 0, 0.9999, NA)
  digits_mixed <- c(2, 3, 4, 5, 4, 2, 4, 2, 3)
  res_mixed <- expect_no_warning(
    signifString(x_mixed, digits = digits_mixed)
  )
  expect_equal(
    res_mixed,
    c("0.00", "1.23", "Inf", "NaN", "9.877", "-Inf", "0.0000", "1.0", "NA")
  )
  expect_equal(
    res_mixed,
    mapply(signifString, x_mixed, digits_mixed, USE.NAMES = FALSE)
  )

  expect_error(
    signifString(c(1.23, 4.56, 7.89), digits = c(2, 3)),
    regexp = "digits must either be a scalar or the same length as x",
    class = "pknca_error_digits_length"
  )
  expect_error(
    signifString(c(NA, Inf, NaN), digits = c(2, 3)),
    class = "pknca_error_digits_length"
  )
  expect_error(
    signifString(c(1.23, 4.56, 7.89), digits = integer(0)),
    class = "pknca_error_digits_length"
  )

  # Scalar digits unchanged across special values
  expect_no_warning(
    expect_equal(
      signifString(c(NA, 0, 1.23456, Inf, NaN, 9.87654), digits = 3),
      c("NA", "0.000", "1.23", "Inf", "NaN", "9.88")
    )
  )

  # Degenerate inputs (empty, all-NA, all-zero, single point)
  expect_no_warning(
    expect_equal(signifString(numeric(0), digits = 3), logical(0))
  )
  expect_no_warning(
    expect_equal(signifString(numeric(0), digits = integer(0)), logical(0))
  )
  expect_error(
    signifString(numeric(0), digits = c(2, 3)),
    class = "pknca_error_digits_length"
  )
  expect_no_warning(
    expect_equal(
      signifString(c(NA_real_, NA_real_), digits = c(2, 4)),
      c("NA", "NA")
    )
  )
  expect_no_warning(
    expect_equal(signifString(c(0, 0), digits = c(2, 4)), c("0.00", "0.0000"))
  )
  expect_no_warning(
    expect_equal(signifString(1.23456, digits = 3), "1.23")
  )
})

test_that("max_na and min_na", {
  expect_equal(max_zero_len(1), max(1))
  expect_equal(max_zero_len(c(1, NA)), max(c(1, NA)))
  expect_equal(max_zero_len(1, NA), max(1, NA))
  expect_equal(max_zero_len(1, NA, na.rm=TRUE), max(1, NA, na.rm=TRUE))
  expect_equal(
    max_zero_len(numeric(), na.rm=TRUE),
    NA
  )
  expect_equal(
    max_zero_len(NA_integer_, na.rm=TRUE),
    NA
  )
  expect_equal(
    max_zero_len(NA_integer_, na.rm=TRUE, zero_length=NA_real_),
    NA_real_,
    info="zero_length/na.rm combinations are respected (made zero length)"
  )
  expect_equal(
    max_zero_len(NA_integer_, na.rm=FALSE, zero_length=NA_real_),
    NA_integer_,
    info="zero_length/na.rm combinations are respected (NOT made zero length)"
  )
})

test_that("zero_len_summary", {
  testing_function <- zero_len_summary(mean)
  expect_equal(testing_function(1:5), 3)
  expect_equal(testing_function(1:5, na.rm = TRUE), 3)
  expect_equal(testing_function(), NA)
})

test_that("pknca_unique_names avoids existing names and handles edge cases", {
  expect_identical(
    pknca_unique_names(c("a", "b"), c("c", "d")),
    c("c", "d")
  )
  expect_identical(
    pknca_unique_names(c("a", "b"), c("a", "c")),
    c("a.1", "c")
  )
  expect_identical(
    pknca_unique_names(c("a", "a.1"), "a"),
    "a.2"
  )
  # Duplicate entries in existing_names do not shift unrelated new names
  expect_identical(
    pknca_unique_names(c("a", "a"), c("a", "a.1")),
    c("a.2", "a.1")
  )
  expect_identical(
    pknca_unique_names(c("a", "a"), "a.1"),
    "a.1"
  )
  # Duplicate entries in new_names are disambiguated among themselves
  expect_identical(
    pknca_unique_names("b", c("a", "a")),
    c("a", "a.1")
  )
  # Empty inputs and single-name input
  expect_identical(
    pknca_unique_names(character(0), character(0)),
    character(0)
  )
  expect_identical(
    pknca_unique_names(c("a", "b"), character(0)),
    character(0)
  )
  expect_identical(
    pknca_unique_names(character(0), ".row_idx"),
    ".row_idx"
  )
  # Invalid inputs fail validation
  expect_error(pknca_unique_names(c("a", NA_character_), "b"))
  expect_error(pknca_unique_names("a", c("b", NA_character_)))
  expect_error(pknca_unique_names("a", ""))
  expect_error(pknca_unique_names(1L, "a"))
})

test_that("pknca_unique_rows handles zero-column and one-column data frames and tibbles", {
  # data.frame with 0 columns and 0, 1, and 3 rows
  df_0x0 <- data.frame(a = 1:3)[0L, character(0), drop = FALSE]
  df_1x0 <- data.frame(a = 1L)[, character(0), drop = FALSE]
  df_3x0 <- data.frame(a = 1:3)[, character(0), drop = FALSE]

  res_df_0 <- pknca_unique_rows(df_0x0)
  expect_identical(class(res_df_0), "data.frame")
  expect_identical(dim(res_df_0), c(0L, 0L))
  expect_identical(res_df_0, data.frame())

  res_df_1 <- pknca_unique_rows(df_1x0)
  expect_identical(class(res_df_1), "data.frame")
  expect_identical(dim(res_df_1), c(1L, 0L))
  expect_identical(res_df_1, data.frame(row.names = 1L))

  res_df_3 <- pknca_unique_rows(df_3x0)
  expect_identical(class(res_df_3), "data.frame")
  expect_identical(dim(res_df_3), c(1L, 0L))
  expect_identical(res_df_3, data.frame(row.names = 1L))

  # tibble with 0 columns and 0, 1, and 3 rows
  tb_0x0 <- tibble::tibble(a = 1:3)[0L, character(0), drop = FALSE]
  tb_1x0 <- tibble::tibble(a = 1L)[, character(0), drop = FALSE]
  tb_3x0 <- tibble::tibble(a = 1:3)[, character(0), drop = FALSE]

  res_tb_0 <- pknca_unique_rows(tb_0x0)
  expect_identical(class(res_tb_0), c("tbl_df", "tbl", "data.frame"))
  expect_identical(dim(res_tb_0), c(0L, 0L))
  expect_identical(res_tb_0, tibble::tibble())

  res_tb_1 <- pknca_unique_rows(tb_1x0)
  expect_identical(class(res_tb_1), c("tbl_df", "tbl", "data.frame"))
  expect_identical(dim(res_tb_1), c(1L, 0L))
  expect_identical(res_tb_1, tibble::tibble(.rows = 1L))

  res_tb_3 <- pknca_unique_rows(tb_3x0)
  expect_identical(class(res_tb_3), c("tbl_df", "tbl", "data.frame"))
  expect_identical(dim(res_tb_3), c(1L, 0L))
  expect_identical(res_tb_3, tibble::tibble(.rows = 1L))

  # One-column data.frame and tibble (duplicates, NA, single row, empty)
  expect_identical(
    pknca_unique_rows(data.frame(x = c("a", "a", "b", NA_character_))),
    data.frame(x = c("a", "b", NA_character_), row.names = c(1L, 3L, 4L))
  )
  expect_identical(
    pknca_unique_rows(data.frame(x = "a")),
    data.frame(x = "a")
  )
  expect_identical(
    pknca_unique_rows(data.frame(x = character(0))),
    data.frame(x = character(0))
  )
  expect_identical(
    pknca_unique_rows(tibble::tibble(x = c("a", "a", "b", NA_character_))),
    tibble::tibble(x = c("a", "b", NA_character_))
  )
  expect_identical(
    pknca_unique_rows(tibble::tibble(x = "a")),
    tibble::tibble(x = "a")
  )
  expect_identical(
    pknca_unique_rows(tibble::tibble(x = character(0))),
    tibble::tibble(x = character(0))
  )

  # Non-data.frame input fails validation
  expect_error(pknca_unique_rows(1:3), regexp = "data\\.frame")
})
