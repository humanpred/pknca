test_that("normalize.data.frame works for basic normalization", {
  df <- data.frame(ID = 1:2, PPTESTCD = "cmax", PPORRES = c(10, 20), PPORRESU = "ng/mL")
  norm_table <- data.frame(ID = 1:2, normalization = c(2, 4), unit = "kg")
  res <- normalize(df, norm_table, parameters = "cmax", suffix = ".wn")
  expect_equal(res$PPORRES, c(5, 5))
  expect_equal(res$PPORRESU, c("(ng/mL)/kg", "(ng/mL)/kg"))
  expect_equal(res$PPTESTCD, c("cmax.wn", "cmax.wn"))
  # Only the normalized rows are returned, as a data.frame
  expect_s3_class(res, "data.frame")
  expect_false(inherits(res, "PKNCAresults"))
  expect_equal(nrow(res), 2)
})


# Create a basic PKNCAresults object for use in tests (its preferred units
# need the units package)
if (requireNamespace("units", quietly = TRUE) &&
    utils::packageVersion("units") >= "1.1-0") {
  d_conc <- data.frame(ID = c(1, 1, 2, 2), analyte = c("A", "B"), time = 0:1, conc = c(10, 20, 30, 40))
  o_conc <- PKNCAconc(d_conc, conc ~ time | ID / analyte, concu = "ng/mL", concu_pref = "g/mL")
  d_dose <- data.frame(ID = c(1, 2), dose = c(100, 200), time = 0, doseu = "mg")
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(cmax = TRUE, start = 0, end = 1))
  o_nca <- pk.nca(o_data)
}

test_that("normalize.PKNCAresults appends normalized parameters", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  norm_table <- data.frame(ID = 1:2, normalization = 2, unit = "kg")
  res <- normalize(o_nca, norm_table, parameters = "cmax", suffix = ".wn")
  # A PKNCAresults object goes in, and one comes out with the original rows kept
  expect_s3_class(res, "PKNCAresults")
  # The original rows plus one normalized row for each cmax row (o_nca has only
  # cmax rows, so that doubles the rows)
  n_cmax <- sum(o_nca$result$PPTESTCD == "cmax")
  expect_equal(nrow(res$result), nrow(o_nca$result) + n_cmax)
  expect_equal(res$result[seq_len(nrow(o_nca$result)), ], o_nca$result)
  expect_true(any(res$result$PPTESTCD == "cmax.wn"))
  expect_equal(
    res$result$PPORRES[res$result$PPTESTCD == "cmax.wn"],
    res$result$PPORRES[res$result$PPTESTCD == "cmax"] / 2
  )
  expect_equal(
    res$result$PPSTRES[res$result$PPTESTCD == "cmax.wn"],
    res$result$PPSTRES[res$result$PPTESTCD == "cmax"] / 2
  )
  expect_equal(
    res$result$PPSTRESU[res$result$PPTESTCD == "cmax.wn"],
    paste0("(", res$result$PPSTRESU[res$result$PPTESTCD == "cmax"], ")/kg")
  )
})

test_that("normalize.data.frame errors for groups that are not in the normalization table", {
  df <- data.frame(ID = 1:3, PPTESTCD = "cmax", PPORRES = c(10, 20, 30), PPORRESU = "ng/mL")
  norm_table <- data.frame(ID = 1:2, normalization = c(2, 4), unit = "kg")
  expect_error(
    normalize(df, norm_table, parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_uncovered_groups",
    regexp = "no row for these groups of the results:\nID\n3",
    fixed = TRUE
  )
  # Only the rows of the requested parameters need a row of the table
  df_other <- rbind(df, data.frame(ID = 4, PPTESTCD = "auclast", PPORRES = 1, PPORRESU = "ng*h/mL"))
  res <- normalize(df_other[1:2, ], norm_table, parameters = "cmax", suffix = ".wn")
  expect_equal(res$ID, 1:2)
  expect_equal(res$PPORRES, c(5, 5))
  res_cmax <- normalize(df_other[c(1:2, 4), ], norm_table, parameters = "cmax", suffix = ".wn")
  expect_equal(res_cmax$PPORRES, c(5, 5))
})

test_that("normalize.data.frame errors for missing group", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  o_nca2 <- o_nca
  o_nca2$result <- o_nca$result[o_nca$result$ID == 1, , drop = FALSE]
  norm_table <- data.frame(ID = 2, normalization = 2, unit = "kg")
  expect_error(
    normalize(o_nca2$result, norm_table, parameters = "cmax", suffix = ".wn"),
    "The normalization table contains groups not present in the data"
  )
})

test_that("normalize.data.frame errors for duplicate group", {
  df <- data.frame(ID = 1, PPTESTCD = "cmax", PPORRES = 10, PPORRESU = "ng/mL")
  norm_table <- data.frame(ID = c(1, 1), normalization = c(2, 3), unit = "kg")
  expect_error(
    normalize(df, norm_table, parameters = "cmax", suffix = ".wn"),
    "The normalization table contains duplicate groups"
  )
})

test_that("normalize.data.frame works for ungrouped data", {
  df <- data.frame(PPTESTCD = "cmax", PPORRES = c(10, 20), PPORRESU = "ng/mL")
  norm_table <- data.frame(normalization = 2, unit = "kg")
  res <- normalize(df, norm_table, parameters = "cmax", suffix = ".wn")
  expect_equal(res$PPORRES, c(5, 10))
  expect_equal(res$PPORRESU, c("(ng/mL)/kg", "(ng/mL)/kg"))
  expect_equal(res$PPTESTCD, c("cmax.wn", "cmax.wn"))
})

test_that("normalize.data.frame errors for ungrouped data with multiple norm rows", {
  df <- data.frame(PPTESTCD = "cmax", PPORRES = c(10, 20), PPORRESU = "ng/mL")
  norm_table <- data.frame(normalization = c(2, 3), unit = "kg")  # 2 rows - should error
  expect_error(
    normalize(df, norm_table, parameters = "cmax", suffix = ".wn"),
    "Normalization table must be a single row for ungrouped data"
  )
})

# Create a PKNCAresults object with normalization columns in PKNCAconc data
# (its preferred units need the units package)
if (requireNamespace("units", quietly = TRUE) &&
    utils::packageVersion("units") >= "1.1-0") {
  d_conc_cols <- data.frame(
    ID = c(1, 1, 2, 2),
    weight = c(2, 2, 4, 4),
    analyte = c("A", "B", "A", "B"),
    analyte_mw = c(200, 300, 200, 300),
    analyte_mw_unit = c("g/mol", "kg/mol", "g/mol", "kg/mol"),
    time = 0:1,
    conc = c(10, 20, 30, 40),
    weight_unit = c("kg", "kg", "kg", "kg")
  )
  o_conc_cols <- PKNCAconc(d_conc_cols, conc ~ time | ID / analyte, concu = "ng/mL", concu_pref = "g/mL")
  d_dose_cols <- data.frame(ID = c(1, 2), dose = c(100, 200), time = 0, doseu = "mg")
  o_dose_cols <- PKNCAdose(d_dose_cols, dose ~ time | ID)
  o_data_cols <- PKNCAdata(o_conc_cols, o_dose_cols, intervals = data.frame(cmax = TRUE, start = 0, end = 1))
  o_nca_cols <- pk.nca(o_data_cols)
}


test_that("normalize_by_col errors when object is not PKNCAresults", {
  expect_error(
    normalize_by_col("not_a_results_object", col = "weight", unit = "kg", parameters = "cmax", suffix = ".wn"),
    regexp = "Must be a PKNCAresults object"
  )
})

test_that("normalize_by_col normalizes by a numeric column in PKNCAconc data", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  res <- normalize_by_col(o_nca_cols, col = "weight", unit = "kg", parameters = "cmax", suffix = ".wn")
  expect_s3_class(res, "PKNCAresults")
  
  cmax_rows <- res$result[res$result$PPTESTCD == "cmax", ]
  wn_rows   <- res$result[res$result$PPTESTCD == "cmax.wn", ]
  
  expect_equal(nrow(cmax_rows), 4)
  expect_equal(nrow(wn_rows), 4)
  expect_equal(
    wn_rows$PPORRES[order(wn_rows$ID, wn_rows$analyte)],
    cmax_rows$PPORRES[order(cmax_rows$ID, cmax_rows$analyte)] / 
      c(2, 2, 4, 4)  # weight per ID
  )
  expect_true(all(wn_rows$PPORRESU == "(ng/mL)/kg"))
  expect_true(all(cmax_rows$PPORRESU == "ng/mL"))
})

test_that("normalize_by_col normalizes by a unit column in PKNCAconc data", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Normalize by the 'analyte_mw' column; each analyte has its own unit
  res <- normalize_by_col(
    o_nca_cols,
    col = "analyte_mw",
    unit = "analyte_mw_unit",
    parameters = "cmax",
    suffix = ".mwn"
  )
  expect_equal(res$result$PPTESTCD, rep(c("cmax", "cmax.mwn"), each = 4))
  expect_equal(
    res$result$PPORRES,
    c(10, 20, 30, 40, 10 / 200, 20 / 300, 30 / 200, 40 / 300)
  )
  expect_equal(
    res$result$PPORRESU,
    c(rep("ng/mL", 4), rep(c("(ng/mL)/(g/mol)", "(ng/mL)/(kg/mol)"), 2))
  )
  expect_equal(
    res$result$PPSTRESU,
    c(rep("g/mL", 4), rep(c("(g/mL)/(g/mol)", "(g/mL)/(kg/mol)"), 2))
  )
})

test_that("normalize_by_col errors for missing normalization column in PKNCAconc data", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  expect_error(
    normalize_by_col(o_nca_cols, col = "not_a_column", unit = "kg", parameters = "cmax", suffix = ".wn"),
    "Column not_a_column not found"
  )
})

test_that("normalize_by_col errors for duplicate normalizations per PKNCAconc group", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  # Duplicate group: all rows have same ID and weight
  d_conc_dup <- d_conc_cols
  d_conc_dup$analyte <- "A"
  d_conc_dup$weight <- 1:4
  o_conc_dup <- PKNCAconc(d_conc_dup, conc ~ time | ID / analyte, concu = "ng/mL", concu_pref = "g/mL")
  d_dose_dup <- data.frame(ID = 1, dose = 100, time = 0, doseu = "mg")
  o_dose_dup <- PKNCAdose(d_dose_dup, dose ~ time | ID)
  o_data_dup <- PKNCAdata(o_conc_dup, o_dose_dup, intervals = data.frame(cmax = TRUE, start = 0, end = 1))
  o_nca_dup <- pk.nca(o_data_dup)
  expect_error(
    normalize_by_col(o_nca_dup, col = "weight", unit = "kg", parameters = "cmax", suffix = ".wn"),
    "There is at least one concentration group with multiple normalization values"
  )
})

test_that("normalize.data.frame errors on unknown or non-group columns in norm_table", {
  df <- data.frame(
    ID = 1:3,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20, 30),
    PPORRESU = "ng/mL"
  )
  # Misspelled group column does not fall through to the ungrouped cross-join
  expect_error(
    normalize(
      df,
      data.frame(Subject = 1, normalization = 70, unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_unknown_groups",
    regexp = "Subject"
  )
  # Extra unknown column alongside a valid group column
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, Arm = "A", normalization = 2, unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_unknown_groups",
    regexp = "Arm"
  )
  # Result columns and _ref columns are not valid group columns
  expect_error(
    normalize(
      df,
      data.frame(PPORRES = 10, normalization = 2, unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_unknown_groups",
    regexp = "PPORRES"
  )
  df_ref <- df
  df_ref$ID_ref <- 1L
  expect_error(
    normalize(
      df_ref,
      data.frame(ID_ref = 1L, normalization = 2, unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_unknown_groups",
    regexp = "ID_ref"
  )
  # Group column on ungrouped data
  df_ungrouped <- data.frame(PPTESTCD = "cmax", PPORRES = c(10, 20))
  expect_error(
    normalize(
      df_ungrouped,
      data.frame(Subject = 1, normalization = 70),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_unknown_groups",
    regexp = "Subject"
  )
})

test_that("normalize.data.frame validates required columns of norm_table", {
  df_units <- data.frame(
    ID = 1:2,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20),
    PPORRESU = "ng/mL"
  )
  # Missing normalization column
  expect_error(
    normalize(
      df_units,
      data.frame(ID = 1:2, unit = "kg"),
      parameters = "cmax",
      suffix = ".wn"
    ),
    class = "pknca_error_norm_table_columns",
    regexp = "normalization"
  )
  # Missing unit column when PPORRESU is present
  expect_error(
    normalize(
      df_units,
      data.frame(ID = 1:2, normalization = c(2, 4)),
      parameters = "cmax",
      suffix = ".wn"
    ),
    class = "pknca_error_norm_table_columns",
    regexp = "unit"
  )
  # Missing unit column when PPSTRESU is present
  df_stresu <- data.frame(
    ID = 1:2,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20),
    PPSTRES = c(10, 20),
    PPSTRESU = "ng/mL"
  )
  expect_error(
    normalize(
      df_stresu,
      data.frame(ID = 1:2, normalization = c(2, 4)),
      parameters = "cmax",
      suffix = ".wn"
    ),
    class = "pknca_error_norm_table_columns",
    regexp = "unit"
  )
  # Missing unit column is allowed when results have no unit columns
  df_no_units <- data.frame(
    ID = 1:2,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20)
  )
  res <- normalize(
    df_no_units,
    data.frame(ID = 1:2, normalization = c(2, 4)),
    parameters = "cmax",
    suffix = ".wn"
  )
  expect_equal(res$PPORRES, c(5, 5))
  expect_equal(res$PPTESTCD, c("cmax.wn", "cmax.wn"))
  expect_equal(names(res), names(df_no_units))
})

test_that("normalize.data.frame validates normalization and unit values", {
  df <- data.frame(
    ID = 1:3,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20, 30),
    PPORRESU = "ng/mL"
  )
  # Zero, negative, NA, NaN, Inf, -Inf, and non-numeric normalization values
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = c(0, 1, 1), unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = c(-2, 1, 1), unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = c(NA_real_, 1, 1), unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = c(NaN, 1, 1), unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = c(Inf, 1, 1), unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = c(-Inf, 1, 1), unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = c("2", "1", "1"), unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  # Invalid unit values (NA, empty, non-character), with or without PPORRESU
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = 1, unit = NA_character_),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df[, c("ID", "PPTESTCD", "PPORRES")],
      data.frame(ID = 1:3, normalization = 1, unit = NA_character_),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = 1, unit = ""),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:3, normalization = 1, unit = 1),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_value"
  )
})

test_that("normalize.data.frame labels each group with its own unit", {
  df <- data.frame(
    ID = 1:3,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20, 30),
    PPORRESU = "ng/mL",
    PPSTRES = c(10, 20, 30),
    PPSTRESU = "ng/mL"
  )
  res <- normalize(
    df,
    data.frame(
      ID = 1:3,
      normalization = c(70, 0.07, 70),
      unit = c("g", "kg", "g")
    ),
    parameters = "cmax",
    suffix = ".n"
  )
  expect_equal(res$PPTESTCD, rep("cmax.n", 3))
  expect_equal(res$PPORRES, c(10 / 70, 20 / 0.07, 30 / 70))
  expect_equal(res$PPORRESU, c("(ng/mL)/g", "(ng/mL)/kg", "(ng/mL)/g"))
  expect_equal(res$PPSTRES, res$PPORRES)
  expect_equal(res$PPSTRESU, res$PPORRESU)
})

test_that("normalize.data.frame keeps missing PPORRESU and PPSTRESU as NA", {
  df <- data.frame(
    ID = 1:2,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20),
    PPORRESU = c(NA_character_, "ng/mL"),
    PPSTRES = c(10, 20),
    PPSTRESU = c(NA_character_, "g/mL")
  )
  res <- normalize(
    df,
    data.frame(ID = 1:2, normalization = c(2, 4), unit = "kg"),
    parameters = "cmax",
    suffix = ".n"
  )
  expect_equal(res$PPORRES, c(5, 5))
  expect_equal(res$PPORRESU, c(NA_character_, "(ng/mL)/kg"))
  expect_equal(res$PPSTRES, c(5, 5))
  expect_equal(res$PPSTRESU, c(NA_character_, "(g/mL)/kg"))
})

test_that("normalize.data.frame handles ungrouped tables on grouped data and degenerate inputs", {
  df <- data.frame(
    ID = 1:2,
    PPTESTCD = "cmax",
    PPORRES = c(10, 20),
    PPORRESU = "ng/mL"
  )
  # Explicit single-row ungrouped norm_table applies to all groups
  res_ungrouped <- normalize(
    df,
    data.frame(normalization = 2, unit = "kg"),
    parameters = "cmax",
    suffix = ".n"
  )
  expect_equal(res_ungrouped$ID, 1:2)
  expect_equal(res_ungrouped$PPORRES, c(5, 10))
  expect_equal(res_ungrouped$PPORRESU, c("(ng/mL)/kg", "(ng/mL)/kg"))

  # Single-row grouped input
  res_single <- normalize(
    df[1, , drop = FALSE],
    data.frame(ID = 1L, normalization = 2, unit = "kg"),
    parameters = "cmax",
    suffix = ".n"
  )
  expect_equal(res_single$PPORRES, 5)
  expect_equal(res_single$PPORRESU, "(ng/mL)/kg")

  # A parameter that is not in the results is an error; no parameters give 0
  # rows
  expect_error(
    normalize(
      df,
      data.frame(ID = 1:2, normalization = c(2, 4), unit = "kg"),
      parameters = c("cmax", "auclast"),
      suffix = ".n"
    ),
    class = "pknca_error_norm_parameters_not_found",
    regexp = "The parameters to normalize are not in the results: auclast",
    fixed = TRUE
  )

  res_zero_params <- normalize(
    df,
    data.frame(normalization = 2, unit = "kg"),
    parameters = character(0),
    suffix = ".n"
  )
  expect_equal(nrow(res_zero_params), 0L)
  expect_equal(names(res_zero_params), names(df))

  # A 0-row table errors:  ungrouped, it is not one row; grouped, it covers no
  # group
  expect_error(
    normalize(
      df,
      data.frame(normalization = numeric(0), unit = character(0)),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_not_single_row"
  )
  expect_error(
    normalize(
      df,
      data.frame(ID = integer(0), normalization = numeric(0), unit = character(0)),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_uncovered_groups"
  )

  # 0-row data:  no parameter to normalize gives 0 rows, a requested parameter
  # is not in the results, and a grouped table has groups not in the data
  df_zero <- df[0, , drop = FALSE]
  res_zero_df <- normalize(
    df_zero,
    data.frame(normalization = 2, unit = "kg"),
    parameters = character(0),
    suffix = ".n"
  )
  expect_equal(nrow(res_zero_df), 0L)
  expect_equal(names(res_zero_df), names(df))
  expect_error(
    normalize(
      df_zero,
      data.frame(normalization = 2, unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_parameters_not_found"
  )
  expect_error(
    normalize(
      df_zero,
      data.frame(ID = 1L, normalization = 2, unit = "kg"),
      parameters = "cmax",
      suffix = ".n"
    ),
    class = "pknca_error_norm_table_missing_groups"
  )

  # NA PPORRES stays NA
  df_na <- data.frame(
    ID = 1L,
    PPTESTCD = "cmax",
    PPORRES = NA_real_,
    PPORRESU = "ng/mL"
  )
  res_na <- normalize(
    df_na,
    data.frame(ID = 1L, normalization = 2, unit = "kg"),
    parameters = "cmax",
    suffix = ".n"
  )
  expect_equal(res_na$PPORRES, NA_real_)
  expect_equal(res_na$PPORRESU, "(ng/mL)/kg")
})

test_that("normalize_by_col validates normalization values and units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_bad <- d_conc_cols
  d_bad$weight_zero <- c(0, 0, 4, 4)
  d_bad$weight_neg <- c(-2, -2, 4, 4)
  d_bad$weight_na <- c(NA_real_, NA_real_, 4, 4)
  d_bad$weight_inf <- c(Inf, Inf, 4, 4)
  d_bad$unit_na <- c("kg", "kg", NA_character_, NA_character_)

  o_conc_bad <- PKNCAconc(
    d_bad,
    conc ~ time | ID / analyte,
    concu = "ng/mL",
    concu_pref = "g/mL"
  )
  o_nca_bad <- pk.nca(
    PKNCAdata(
      o_conc_bad,
      o_dose_cols,
      intervals = data.frame(cmax = TRUE, start = 0, end = 1)
    )
  )

  expect_error(
    normalize_by_col(o_nca_bad, col = "weight_zero", unit = "kg", parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize_by_col(o_nca_bad, col = "weight_neg", unit = "kg", parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize_by_col(o_nca_bad, col = "weight_na", unit = "kg", parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize_by_col(o_nca_bad, col = "weight_inf", unit = "kg", parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize_by_col(o_nca_bad, col = "weight", unit = "unit_na", parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize_by_col(o_nca_bad, col = "weight", unit = NA_character_, parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize_by_col(o_nca_bad, col = "weight", unit = c("kg", "g"), parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_value"
  )
  expect_error(
    normalize_by_col(o_nca_bad, col = "weight", unit = NULL, parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_table_columns",
    regexp = "unit"
  )

  # unit = NULL works when results have no unit columns
  o_conc_no_u <- PKNCAconc(d_bad, conc ~ time | ID / analyte)
  o_dose_no_u <- PKNCAdose(
    data.frame(ID = c(1, 2), dose = c(100, 200), time = 0),
    dose ~ time | ID
  )
  o_nca_no_u <- pk.nca(
    PKNCAdata(
      o_conc_no_u,
      o_dose_no_u,
      intervals = data.frame(cmax = TRUE, start = 0, end = 1)
    )
  )
  res_no_u <- normalize_by_col(
    o_nca_no_u,
    col = "weight",
    unit = NULL,
    parameters = "cmax",
    suffix = ".wn"
  )
  wn_rows <- res_no_u$result[res_no_u$result$PPTESTCD == "cmax.wn", ]
  expect_equal(wn_rows$PPORRES, c(5, 10, 7.5, 10))
})

test_that("normalize_by_col works for ungrouped data and rejects varying values", {
  d1 <- data.frame(
    wt = 50,
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 8, 4, 1)
  )
  o_conc1 <- PKNCAconc(d1, conc ~ time, concu = "ng/mL")
  o_dose1 <- PKNCAdose(data.frame(time = 0, dose = 10), dose ~ time)
  res1 <- pk.nca(
    PKNCAdata(
      o_conc1,
      o_dose1,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  res1_norm <- normalize_by_col(
    res1,
    col = "wt",
    unit = "kg",
    parameters = "cmax",
    suffix = ".wt"
  )
  df_req <- as.data.frame(res1_norm, filter_requested = TRUE)
  expect_equal(df_req$PPTESTCD, c("cmax", "cmax.wt"))
  expect_equal(df_req$PPORRES, c(10, 10 / 50))
  expect_equal(df_req$PPORRESU, c("ng/mL", "(ng/mL)/kg"))

  # Ungrouped data without units
  o_conc1_nu <- PKNCAconc(d1, conc ~ time)
  res1_nu <- pk.nca(
    PKNCAdata(
      o_conc1_nu,
      o_dose1,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  res1_nu_norm <- normalize_by_col(
    res1_nu,
    col = "wt",
    unit = NULL,
    parameters = "cmax",
    suffix = ".wt"
  )
  df_nu <- as.data.frame(res1_nu_norm, filter_requested = TRUE)
  expect_equal(df_nu$PPTESTCD, c("cmax", "cmax.wt"))
  expect_equal(df_nu$PPORRES, c(10, 0.2))

  # Varying normalization values in ungrouped data error
  d1_var <- d1
  d1_var$wt <- c(50, 50, 60, 60, 60)
  res1_var <- pk.nca(
    PKNCAdata(
      PKNCAconc(d1_var, conc ~ time),
      o_dose1,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  expect_error(
    normalize_by_col(
      res1_var,
      col = "wt",
      unit = NULL,
      parameters = "cmax",
      suffix = ".wt"
    ),
    class = "pknca_error_norm_multiple_values"
  )
})

test_that("normalize_by_col works when col is a grouping column", {
  d2 <- data.frame(
    ID = rep(1:3, each = 5),
    dose = rep(c(10, 20, 40), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 3),
    conc = c(
      0, 10, 8, 4, 1,
      0, 30, 24, 12, 3,
      0, 100, 80, 40, 10
    )
  )
  o_conc2 <- PKNCAconc(d2, conc ~ time | dose + ID, concu = "ng/mL")
  o_dose2 <- PKNCAdose(
    data.frame(ID = 1:3, time = 0, dose = c(10, 20, 40)),
    dose ~ time | ID
  )
  res2 <- pk.nca(
    PKNCAdata(
      o_conc2,
      o_dose2,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  res2_norm <- normalize_by_col(
    res2,
    col = "dose",
    unit = "mg",
    parameters = "cmax",
    suffix = ".d"
  )
  df_req <- as.data.frame(res2_norm, filter_requested = TRUE)
  d_rows <- df_req[df_req$PPTESTCD == "cmax.d", ]
  d_rows <- d_rows[order(d_rows$ID), ]
  expect_equal(d_rows$dose, c(10, 20, 40))
  expect_equal(d_rows$PPORRES, c(10 / 10, 30 / 20, 100 / 40))
  expect_equal(d_rows$PPORRESU, rep("(ng/mL)/mg", 3))

  # Crossover: same ID under two levels of a grouping column keeps both distinct
  d_xover <- data.frame(
    ID = rep(1L, 10),
    dose = rep(c(10, 20), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 10, 8, 4, 1, 0, 50, 40, 20, 5)
  )
  o_conc_xo <- PKNCAconc(d_xover, conc ~ time | dose + ID)
  res_xo <- pk.nca(
    PKNCAdata(
      o_conc_xo,
      intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
    )
  )
  res_xo_norm <- normalize_by_col(
    res_xo,
    col = "dose",
    unit = NULL,
    parameters = "cmax",
    suffix = ".d"
  )
  xo_rows <- as.data.frame(res_xo_norm, filter_requested = TRUE)
  xo_rows <- xo_rows[xo_rows$PPTESTCD == "cmax.d", ]
  xo_rows <- xo_rows[order(xo_rows$dose), ]
  expect_equal(xo_rows$dose, c(10, 20))
  expect_equal(xo_rows$PPORRES, c(1, 2.5))
})

test_that("normalize_by_col ignores concentration groups absent from results", {
  d3 <- data.frame(
    ID = rep(1:3, each = 5),
    wt = c(rep(50, 5), rep(80, 5), c(NA_real_, 70, 75, 80, 85)),
    time = rep(c(0, 1, 2, 4, 8), 3),
    conc = c(
      0, 10, 8, 4, 1,
      0, 40, 32, 16, 4,
      0, 20, 16, 8, 2
    )
  )
  o_conc3 <- PKNCAconc(d3, conc ~ time | ID)
  o_dose3 <- PKNCAdose(
    data.frame(ID = 1:3, time = 0, dose = c(10, 20, 30)),
    dose ~ time | ID
  )
  iv <- data.frame(ID = 1:2, start = 0, end = Inf, cmax = TRUE)
  res3 <- suppressWarnings(
    pk.nca(PKNCAdata(o_conc3, o_dose3, intervals = iv))
  )
  res3_norm <- normalize_by_col(
    res3,
    col = "wt",
    unit = NULL,
    parameters = "cmax",
    suffix = ".wt"
  )
  df_req <- as.data.frame(res3_norm, filter_requested = TRUE)
  wt_rows <- df_req[df_req$PPTESTCD == "cmax.wt", ]
  wt_rows <- wt_rows[order(wt_rows$ID), ]
  expect_equal(wt_rows$ID, c(1L, 2L))
  expect_equal(wt_rows$PPORRES, c(10 / 50, 40 / 80))

  # Subject with all-NA concentrations stays in results as NA
  d_na <- d3
  d_na$wt[d_na$ID == 3] <- 100
  d_na$conc[d_na$ID == 3] <- NA_real_
  res_na <- suppressWarnings(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_na, conc ~ time | ID),
        o_dose3,
        intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
      )
    )
  )
  res_na_norm <- normalize_by_col(
    res_na,
    col = "wt",
    unit = NULL,
    parameters = "cmax",
    suffix = ".wt"
  )
  na_rows <- as.data.frame(res_na_norm, filter_requested = TRUE)
  na_rows <- na_rows[na_rows$PPTESTCD == "cmax.wt", ]
  na_rows <- na_rows[order(na_rows$ID), ]
  expect_equal(na_rows$ID, 1:3)
  expect_equal(na_rows$PPORRES, c(10 / 50, 40 / 80, NA_real_))
})

test_that("normalized rows are kept by filter_requested without mutating the registry", {
  d <- data.frame(
    ID = rep(1:2, each = 5),
    wt = rep(c(50, 80), each = 5),
    bsa = rep(c(2, 2.5), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 10, 8, 4, 1, 0, 40, 32, 16, 4)
  )
  o_conc <- PKNCAconc(d, conc ~ time | ID)
  o_dose <- PKNCAdose(
    data.frame(ID = 1:2, time = 0, dose = c(10, 20)),
    dose ~ time | ID
  )
  iv <- data.frame(
    start = c(0, 0),
    end = c(4, Inf),
    auclast = c(TRUE, FALSE),
    cmax = c(FALSE, TRUE)
  )
  res <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = iv))
  res_norm <- normalize_by_col(res, "wt", NULL, "cmax", ".wt")

  # Global registries and $data$intervals are not mutated
  expect_false("cmax.wt" %in% names(get.interval.cols()))
  expect_false("cmax.wt" %in% names(PKNCA.set.summary()))
  expect_false("cmax.wt" %in% names(as_PKNCAdata(res_norm)$intervals))

  # filter_requested = TRUE keeps cmax.wt only on the interval where cmax was requested
  df_req <- as.data.frame(res_norm, filter_requested = TRUE)
  wt_rows <- df_req[df_req$PPTESTCD == "cmax.wt", ]
  wt_rows <- wt_rows[order(wt_rows$ID), ]
  expect_equal(wt_rows$end, c(Inf, Inf))
  expect_equal(wt_rows$PPORRES, c(10 / 50, 40 / 80))

  # Wide and CDISC outputs with filter_requested = TRUE include cmax.wt
  df_wide <- as.data.frame(
    res_norm,
    out_format = "wide",
    filter_requested = TRUE
  )
  expect_true("cmax.wt" %in% names(df_wide))
  df_cdisc <- as.data.frame(
    res_norm,
    out_format = "cdisc",
    filter_requested = TRUE
  )
  expect_true("cmax.wt" %in% df_cdisc$PPTESTCD)

  # Chained normalization keeps both normalized parameters
  res_norm2 <- normalize_by_col(res_norm, "bsa", NULL, "cmax.wt", ".bsa")
  df_req2 <- as.data.frame(res_norm2, filter_requested = TRUE)
  bsa_rows <- df_req2[df_req2$PPTESTCD == "cmax.wt.bsa", ]
  bsa_rows <- bsa_rows[order(bsa_rows$ID), ]
  expect_equal(bsa_rows$PPORRES, c(10 / 50 / 2, 40 / 80 / 2.5))

  # Normalizing a parameter calculated only as a dependency (not requested in
  # intervals) still surfaces in filter_requested = TRUE and summary()
  res_dep <- pk.nca(
    PKNCAdata(
      o_conc,
      o_dose,
      intervals = data.frame(start = 0, end = Inf, cl.last = TRUE)
    )
  )
  expect_true("auclast" %in% as.data.frame(res_dep)$PPTESTCD)
  expect_false("auclast" %in% as.data.frame(res_dep, filter_requested = TRUE)$PPTESTCD)
  res_dep_norm <- normalize_by_col(res_dep, "wt", NULL, "auclast", ".wt")
  df_dep_req <- as.data.frame(res_dep_norm, filter_requested = TRUE)
  expect_equal(sort(unique(df_dep_req$PPTESTCD)), c("auclast.wt", "cl.last"))
  expect_true("auclast.wt" %in% names(summary(res_dep_norm)))

  # A parameter that is not in the results is an error
  expect_error(
    normalize_by_col(res_dep, "wt", NULL, "aucall", ".wt"),
    class = "pknca_error_norm_parameters_not_found"
  )
})

test_that("normalize_by_col works for sparse PK results", {
  d_sp <- data.frame(
    Treatment = rep(c("A", "B", "C"), each = 6),
    ID = 1:18,
    wt = rep(c(50, 80, 100), each = 6),
    time = rep(c(0, 1, 2), each = 2, times = 3),
    conc = c(
      0, 0, 10, 12, 5, 7,
      0, 0, 20, 24, 10, 14,
      0, 0, 30, 34, 15, 19
    )
  )
  o_conc_sp <- PKNCAconc(d_sp, conc ~ time | Treatment + ID, sparse = TRUE)
  o_dose_sp <- PKNCAdose(
    data.frame(Treatment = c("A", "B", "C"), time = 0, dose = c(100, 200, 300)),
    dose ~ time | Treatment
  )
  # Treatment C has no interval row and is ignored by normalize_by_col()
  iv_sp <- data.frame(
    Treatment = c("A", "B"),
    start = 0,
    end = 2,
    cmax = TRUE,
    auclast = TRUE
  )
  res_sp <- suppressMessages(
    suppressWarnings(pk.nca(PKNCAdata(o_conc_sp, o_dose_sp, intervals = iv_sp)))
  )
  res_sp_norm <- normalize_by_col(
    res_sp,
    col = "wt",
    unit = NULL,
    parameters = c("cmax", "auclast"),
    suffix = ".wt"
  )
  df_req <- as.data.frame(res_sp_norm, filter_requested = TRUE)
  cmax_wt <- df_req[df_req$PPTESTCD == "cmax.wt", ]
  cmax_wt <- cmax_wt[order(cmax_wt$Treatment), ]
  expect_equal(cmax_wt$Treatment, c("A", "B"))
  expect_equal(cmax_wt$PPORRES, c(11 / 50, 22 / 80))

  auc_wt <- df_req[df_req$PPTESTCD == "auclast.wt", ]
  auc_wt <- auc_wt[order(auc_wt$Treatment), ]
  expect_equal(auc_wt$PPORRES, c(14 / 50, 28 / 80))

  sum_sp <- summary(res_sp_norm)
  expect_true(all(c("cmax.wt", "auclast.wt") %in% names(sum_sp)))
  expect_equal(sum_sp$cmax.wt, c("0.220", "0.275"))
  expect_equal(sum_sp$auclast.wt, c("0.280", "0.350"))

  # Subject-varying column within a sparse group errors as multiple values
  d_sp_var <- d_sp
  d_sp_var$wt <- seq_len(nrow(d_sp_var))
  res_sp_var <- suppressMessages(
    suppressWarnings(
      pk.nca(
        PKNCAdata(
          PKNCAconc(d_sp_var, conc ~ time | Treatment + ID, sparse = TRUE),
          o_dose_sp,
          intervals = iv_sp
        )
      )
    )
  )
  expect_error(
    normalize_by_col(res_sp_var, "wt", NULL, "cmax", ".wt"),
    class = "pknca_error_norm_multiple_values"
  )

  # Ungrouped sparse PK (only subject column in groups)
  d_sp1 <- d_sp[d_sp$Treatment == "A", ]
  res_sp1 <- suppressMessages(
    pk.nca(
      PKNCAdata(
        PKNCAconc(d_sp1, conc ~ time | ID, sparse = TRUE),
        PKNCAdose(data.frame(time = 0, dose = 100), dose ~ time),
        intervals = data.frame(start = 0, end = 2, cmax = TRUE)
      )
    )
  )
  res_sp1_norm <- normalize_by_col(res_sp1, "wt", NULL, "cmax", ".wt")
  df_sp1 <- as.data.frame(res_sp1_norm, filter_requested = TRUE)
  expect_equal(df_sp1$PPTESTCD, c("cmax", "cmax.wt"))
  expect_equal(df_sp1$PPORRES, c(11, 11 / 50))
})

test_that("normalize() errors for a normalized name that is already a parameter", {
  df <- data.frame(
    ID = c(1, 2, 1, 2),
    PPTESTCD = c("cmax", "cmax", "cmax.wt", "cmax.wt"),
    PPORRES = c(10, 20, 5, 10)
  )
  norm_table <- data.frame(ID = 1:2, normalization = c(2, 4))
  # Already in the results
  expect_error(
    normalize(df, norm_table, parameters = "cmax", suffix = ".wt"),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: cmax.wt",
    fixed = TRUE
  )
  # A registered parameter, whether or not it is in the results
  expect_error(
    normalize(df, norm_table, parameters = "cmax", suffix = ".dn"),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: cmax.dn",
    fixed = TRUE
  )
  expect_equal(
    normalize(df, norm_table, parameters = "cmax", suffix = ".kg")$PPTESTCD,
    c("cmax.kg", "cmax.kg")
  )
})

test_that("normalize() and record_normalized_parameters() preserve existing map when nothing is produced", {
  d_conc <- data.frame(
    ID = rep(1:2, each = 2),
    time = rep(0:1, 2),
    conc = c(10, 5, 20, 10)
  )
  o_res <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID),
      intervals = data.frame(start = 0, end = 1, cmax = TRUE)
    )
  )
  norm_table <- data.frame(ID = 1:2, normalization = c(2, 4))

  # Empty parameters produces no rows and keeps normalized_parameters NULL
  res_empty <- normalize(o_res, norm_table, parameters = character(0), suffix = ".wn")
  expect_identical(res_empty$result, o_res$result)
  expect_null(res_empty$normalized_parameters)

  # On an already-normalized result, empty parameters preserves existing map
  res_norm <- normalize(o_res, norm_table, parameters = "cmax", suffix = ".wn")
  res_norm_empty <- normalize(res_norm, norm_table, parameters = character(0), suffix = ".x")
  expect_identical(res_norm_empty$result, res_norm$result)
  expect_identical(res_norm_empty$normalized_parameters, c(cmax.wn = "cmax"))

  # Direct helper: produced names that do not match parameters + suffix leave existing unchanged
  expect_identical(
    PKNCA:::record_normalized_parameters(
      existing = c(cmax.wn = "cmax"),
      parameters = "cmax",
      suffix = ".wn",
      produced = "auclast.wn"
    ),
    c(cmax.wn = "cmax")
  )
  expect_null(
    PKNCA:::record_normalized_parameters(
      existing = NULL,
      parameters = "cmax",
      suffix = ".wn",
      produced = "auclast.wn"
    )
  )
})

test_that("matched_intervals() handles empty tables and disjoint column names", {
  d_conc <- data.frame(
    ID = rep(1:2, each = 2),
    time = rep(0:1, 2),
    conc = c(10, 5, 20, 10)
  )
  o_res <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID),
      intervals = data.frame(start = 0, end = 1, cmax = TRUE)
    )
  )
  o_norm <- normalize(o_res, data.frame(ID = 1:2, normalization = c(2, 4)), parameters = "cmax", suffix = ".wn")
  # Filtering out all normalized rows leaves 0 rows for cmax.wn while keeping the map
  o_norm_filt <- dplyr::filter(o_norm, PPTESTCD != "cmax.wn")
  df_req <- as.data.frame(o_norm_filt, filter_requested = TRUE)
  expect_equal(df_req$PPTESTCD, c("cmax", "cmax"))
  expect_equal(df_req$PPORRES, c(10, 20))

  # Empty intervals or empty rows return FALSE per interval row
  expect_identical(
    PKNCA:::matched_intervals(
      intervals = data.frame(start = c(0, 2)),
      rows = data.frame(start = numeric(0))
    ),
    c(FALSE, FALSE)
  )
  expect_identical(
    PKNCA:::matched_intervals(
      intervals = data.frame(start = numeric(0)),
      rows = data.frame(start = 0)
    ),
    logical(0)
  )

  # Disjoint column names match every interval row
  expect_identical(
    PKNCA:::matched_intervals(
      intervals = data.frame(a = 1:2),
      rows = data.frame(b = 1)
    ),
    c(TRUE, TRUE)
  )
})

test_that("normalize() errors when a normalized name collides with a column", {
  # data.frame method: collision with a column of the results data.frame
  df_col <- data.frame(
    ID = 1:2,
    cmax.wn = c("A", "B"),
    PPTESTCD = "cmax",
    PPORRES = c(10, 20)
  )
  norm_table <- data.frame(ID = 1:2, normalization = c(2, 4))
  expect_error(
    normalize(df_col, norm_table, parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: cmax.wn",
    fixed = TRUE
  )
  res_df_ok <- normalize(
    df_col, norm_table, parameters = "cmax", suffix = ".wt"
  )
  expect_equal(res_df_ok$PPTESTCD, c("cmax.wt", "cmax.wt"))
  expect_equal(res_df_ok$PPORRES, c(5, 5))

  # Empty parameters must not collide even if suffix matches a column or
  # parameter
  res_df_empty <- normalize(
    df_col, norm_table, parameters = character(0), suffix = "ID"
  )
  expect_equal(nrow(res_df_empty), 0L)
  expect_equal(names(res_df_empty), names(df_col))
  res_df_empty_param <- normalize(
    df_col, norm_table, parameters = character(0), suffix = "cmax"
  )
  expect_equal(nrow(res_df_empty_param), 0L)
  expect_equal(names(res_df_empty_param), names(df_col))

  # PKNCAresults method: character grouping column colliding with cmax.wn
  d_conc_chr <- data.frame(
    ID = rep(1:2, each = 2),
    cmax.wn = rep(c("A", "B"), each = 2),
    time = rep(0:1, 2),
    conc = c(10, 5, 20, 10)
  )
  o_res_chr <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_chr, conc ~ time | cmax.wn + ID),
    intervals = data.frame(
      cmax.wn = c("A", "B"),
      start = 0,
      end = 1,
      cmax = TRUE
    )
  ))
  expect_error(
    normalize(o_res_chr, norm_table, parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: cmax.wn",
    fixed = TRUE
  )
  # Non-colliding suffix succeeds with exact values and expected row count
  o_norm_chr <- normalize(
    o_res_chr, norm_table, parameters = "cmax", suffix = ".wt"
  )
  df_norm_chr <- as.data.frame(o_norm_chr, filter_requested = TRUE)
  df_norm_chr <- df_norm_chr[order(df_norm_chr$PPTESTCD, df_norm_chr$ID), ]
  expect_equal(nrow(df_norm_chr), 4L)
  expect_equal(df_norm_chr$PPTESTCD, c("cmax", "cmax", "cmax.wt", "cmax.wt"))
  expect_equal(df_norm_chr$PPORRES, c(10, 20, 5, 5))
  expect_equal(
    normalize(
      o_res_chr, norm_table, parameters = character(0), suffix = "cmax"
    ),
    o_res_chr
  )

  # PKNCAresults method: logical grouping column colliding with cmax.wn
  d_conc_lgl <- data.frame(
    ID = rep(1:2, each = 2),
    cmax.wn = rep(c(TRUE, FALSE), each = 2),
    time = rep(0:1, 2),
    conc = c(10, 5, 20, 10)
  )
  o_res_lgl <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_lgl, conc ~ time | cmax.wn + ID),
    intervals = data.frame(
      cmax.wn = c(TRUE, FALSE),
      start = 0,
      end = 1,
      cmax = TRUE
    )
  ))
  expect_error(
    normalize(o_res_lgl, norm_table, parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: cmax.wn",
    fixed = TRUE
  )
  o_norm_lgl <- normalize(
    o_res_lgl, norm_table, parameters = "cmax", suffix = ".wt"
  )
  df_norm_lgl <- as.data.frame(o_norm_lgl, filter_requested = TRUE)
  df_norm_lgl <- df_norm_lgl[order(df_norm_lgl$PPTESTCD, df_norm_lgl$ID), ]
  expect_equal(nrow(df_norm_lgl), 4L)
  expect_equal(df_norm_lgl$PPTESTCD, c("cmax", "cmax", "cmax.wt", "cmax.wt"))
  expect_equal(df_norm_lgl$PPORRES, c(10, 20, 5, 5))

  # PKNCAresults method: column present in intervals only (secondary _ref
  # column)
  d_conc_sec <- data.frame(
    ID = rep(1:2, each = 4),
    period = rep(c(1L, 1L, 2L, 2L), 2),
    time = rep(0:1, 4),
    conc = c(10, 5, 20, 10, 30, 15, 60, 30)
  )
  iv_sec <- data.frame(
    period = c(1L, 2L),
    start = 0,
    end = 1,
    cmax = TRUE,
    ratio.cmax = c(FALSE, TRUE),
    interval_id = c("p1", "p2"),
    ratio.cmax_ref = c(NA_character_, "p1")
  )
  o_res_sec <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_sec, conc ~ time | period + ID),
    intervals = iv_sec
  ))
  expect_false("ratio.cmax_ref" %in% names(as.data.frame(o_res_sec)))
  expect_true("ratio.cmax_ref" %in% names(as_PKNCAdata(o_res_sec)$intervals))
  expect_error(
    normalize(
      o_res_sec, norm_table, parameters = "ratio.cmax", suffix = "_ref"
    ),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: ratio.cmax_ref",
    fixed = TRUE
  )

  # PKNCAresults method: sparse PK subject grouping column absent from results
  d_sp_col <- data.frame(
    Treatment = rep(c("A", "B"), each = 4),
    cmax.wn = 1:8,
    time = rep(c(0, 1), each = 2, times = 2),
    conc = c(0, 0, 10, 12, 0, 0, 20, 24)
  )
  o_res_sp_col <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_col, conc ~ time | Treatment + cmax.wn, sparse = TRUE),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  )))
  expect_false("cmax.wn" %in% names(as.data.frame(o_res_sp_col)))
  expect_false("cmax.wn" %in% names(as_PKNCAdata(o_res_sp_col)$intervals))
  expect_error(
    normalize(
      o_res_sp_col,
      data.frame(Treatment = c("A", "B"), normalization = c(2, 4)),
      parameters = "cmax",
      suffix = ".wn"
    ),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: cmax.wn",
    fixed = TRUE
  )

  # PKNCAresults method: single-level dose grouping column absent from conc
  d_conc_dose_grp <- data.frame(
    ID = rep(1:2, each = 2),
    time = rep(0:1, 2),
    conc = c(10, 5, 20, 10)
  )
  d_dose_grp <- data.frame(
    ID = 1:2,
    cmax.wn = "only",
    time = 0,
    dose = c(100, 200)
  )
  o_res_dose_grp <- pk.nca(PKNCAdata(
    PKNCAconc(d_conc_dose_grp, conc ~ time | ID),
    PKNCAdose(d_dose_grp, dose ~ time | cmax.wn + ID),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  ))
  expect_false("cmax.wn" %in% dplyr::group_vars(as_PKNCAconc(o_res_dose_grp)))
  expect_error(
    normalize(o_res_dose_grp, norm_table, parameters = "cmax", suffix = ".wn"),
    class = "pknca_error_norm_parameter_name_taken",
    regexp = "choose another suffix: cmax.wn",
    fixed = TRUE
  )
})

test_that("pknca_unit_conversion handles normalized PKNCAresults with and without preferred units", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d_conc <- as.data.frame(datasets::Theoph)
  o_conc <- PKNCAconc(
    d_conc,
    conc ~ Time | Subject,
    concu = "mg/L",
    timeu = "hr"
  )
  o_dose <- PKNCAdose(
    d_conc[d_conc$Time == 0, ],
    Dose ~ Time | Subject,
    doseu = "mg/kg"
  )
  d_interval <- data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = d_interval)
  res <- pk.nca(o_data)
  res_norm <- normalize_by_col(
    res,
    col = "Wt",
    unit = "kg",
    parameters = "cmax",
    suffix = ".wt"
  )

  wt_by_subj <- unique(d_conc[, c("Subject", "Wt")])
  df_before <- as.data.frame(res_norm)
  cmax_before <- df_before[df_before$PPTESTCD == "cmax", ]
  auc_before <- df_before[df_before$PPTESTCD == "auclast", ]
  wt_before <- df_before[df_before$PPTESTCD == "cmax.wt", ]
  wt_vals <- wt_by_subj$Wt[match(cmax_before$Subject, wt_by_subj$Subject)]

  # Before conversion: exact values and units for normalized and other parameters
  expect_equal(cmax_before$PPORRESU, rep("mg/L", 12L))
  expect_equal(cmax_before$PPSTRESU, rep("mg/L", 12L))
  expect_equal(auc_before$PPORRESU, rep("hr*mg/L", 12L))
  expect_equal(auc_before$PPSTRESU, rep("hr*mg/L", 12L))
  expect_equal(wt_before$PPORRES, cmax_before$PPORRES / wt_vals, tolerance = 1e-12)
  expect_equal(wt_before$PPSTRES, cmax_before$PPSTRES / wt_vals, tolerance = 1e-12)
  expect_equal(wt_before$PPORRESU, rep("(mg/L)/kg", 12L))
  expect_equal(wt_before$PPSTRESU, rep("(mg/L)/kg", 12L))

  # Re-running pknca_unit_conversion() with the object's own units table succeeds
  res_same <- pknca_unit_conversion(res_norm)
  expect_identical(
    attr(res_same, "provenance", exact = TRUE),
    attr(res_norm, "provenance", exact = TRUE)
  )
  expect_identical(res_same$result, res_norm$result)

  # Converting with preferred units converts cmax and cmax.wt and leaves auclast
  units_ng <- pknca_units_table(
    as_PKNCAdata(res_norm),
    conversions = data.frame(PPORRESU = "mg/L", PPSTRESU = "ng/mL")
  )
  res_ng <- pknca_unit_conversion(res_norm, units = units_ng)
  df_ng <- as.data.frame(res_ng)
  cmax_ng <- df_ng[df_ng$PPTESTCD == "cmax", ]
  auc_ng <- df_ng[df_ng$PPTESTCD == "auclast", ]
  wt_ng <- df_ng[df_ng$PPTESTCD == "cmax.wt", ]

  expect_equal(cmax_ng$PPORRES, cmax_before$PPORRES)
  expect_equal(cmax_ng$PPORRESU, rep("mg/L", 12L))
  expect_equal(cmax_ng$PPSTRESU, rep("ng/mL", 12L))
  expect_equal(cmax_ng$PPSTRES, cmax_before$PPORRES * 1000, tolerance = 1e-12)

  expect_equal(auc_ng$PPORRES, auc_before$PPORRES)
  expect_equal(auc_ng$PPORRESU, rep("hr*mg/L", 12L))
  expect_equal(auc_ng$PPSTRESU, rep("hr*mg/L", 12L))
  expect_equal(auc_ng$PPSTRES, auc_before$PPORRES, tolerance = 1e-12)

  expect_equal(wt_ng$PPORRES, cmax_before$PPORRES / wt_vals, tolerance = 1e-12)
  expect_equal(wt_ng$PPORRESU, rep("(mg/L)/kg", 12L))
  expect_equal(wt_ng$PPSTRESU, rep("(ng/mL)/kg", 12L))
  expect_equal(
    wt_ng$PPSTRES,
    (cmax_before$PPORRES * 1000) / wt_vals,
    tolerance = 1e-12
  )

  # Matches normalizing after unit conversion
  res_conv_first <- normalize_by_col(
    pknca_unit_conversion(res, units = units_ng),
    col = "Wt",
    unit = "kg",
    parameters = "cmax",
    suffix = ".wt"
  )
  expect_equal(res_ng$result, res_conv_first$result, tolerance = 1e-12)

  # Wide, filter_requested, CDISC, and summary outputs reflect converted units
  df_wide <- as.data.frame(res_ng, out_format = "wide", filter_requested = TRUE)
  expect_true("cmax.wt ((ng/mL)/kg)" %in% names(df_wide))
  expect_equal(
    df_wide[["cmax.wt ((ng/mL)/kg)"]][match(wt_ng$Subject, df_wide$Subject)],
    wt_ng$PPSTRES,
    tolerance = 1e-12
  )
  df_cdisc <- as.data.frame(res_ng, out_format = "cdisc", filter_requested = TRUE)
  cdisc_wt <- df_cdisc[df_cdisc$PPTESTCD == "cmax.wt", ]
  expect_equal(cdisc_wt$PPORRESU, rep("(mg/L)/kg", 12L))
  expect_equal(cdisc_wt$PPSTRESU, rep("(ng/mL)/kg", 12L))
  sum_ng <- summary(res_ng)
  expect_true("cmax.wt ((ng/mL)/kg)" %in% names(sum_ng))

  # Converting a second time does not compound the first conversion
  units_ug <- pknca_units_table(
    as_PKNCAdata(res_norm),
    conversions = data.frame(PPORRESU = "mg/L", PPSTRESU = "ug/L")
  )
  res_ug <- pknca_unit_conversion(res_ng, units = units_ug)
  wt_ug <- res_ug$result[res_ug$result$PPTESTCD == "cmax.wt", ]
  expect_equal(wt_ug$PPORRESU, rep("(mg/L)/kg", 12L))
  expect_equal(wt_ug$PPSTRESU, rep("(ug/L)/kg", 12L))
  expect_equal(
    wt_ug$PPSTRES,
    (cmax_before$PPORRES * 1000) / wt_vals,
    tolerance = 1e-12
  )

  # Converting to a units table without preferred units removes PPSTRES/PPSTRESU
  units_plain <- pknca_units_table(concu = "mg/L", timeu = "hr")
  res_plain <- pknca_unit_conversion(res_ng, units = units_plain)
  expect_false("PPSTRES" %in% names(res_plain$result))
  expect_false("PPSTRESU" %in% names(res_plain$result))
  wt_plain <- res_plain$result[res_plain$result$PPTESTCD == "cmax.wt", ]
  auc_plain <- res_plain$result[res_plain$result$PPTESTCD == "auclast", ]
  expect_equal(wt_plain$PPORRES, wt_before$PPORRES)
  expect_equal(wt_plain$PPORRESU, rep("(mg/L)/kg", 12L))
  expect_equal(auc_plain$PPORRESU, rep("hr*mg/L", 12L))

  # units = NULL returns the object unchanged
  expect_identical(pknca_unit_conversion(res_ng, units = NULL), res_ng)
})

test_that("pknca_unit_conversion handles setting units on unitless normalized results", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- data.frame(
    ID = rep(1:2, each = 4),
    wt = rep(c(50, 80), each = 4),
    time = rep(c(0, 1, 2, 4), 2),
    conc = c(0, 10, 8, 4, 0, 40, 32, 16)
  )
  res_no_u <- pk.nca(PKNCAdata(
    PKNCAconc(d, conc ~ time | ID),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE, auclast = TRUE)
  ))

  # Normalizing with unit = "kg" on unitless results, then setting units
  res_with_unit <- normalize_by_col(
    res_no_u,
    col = "wt",
    unit = "kg",
    parameters = "cmax",
    suffix = ".wt"
  )
  units_plain <- pknca_units_table(concu = "mg/L", timeu = "hr")
  res_set <- pknca_unit_conversion(res_with_unit, units = units_plain)
  df_set <- as.data.frame(res_set)
  wt_set <- df_set[df_set$PPTESTCD == "cmax.wt", ]
  wt_set <- wt_set[order(wt_set$ID), ]
  auc_set <- df_set[df_set$PPTESTCD == "auclast", ]
  auc_set <- auc_set[order(auc_set$ID), ]
  expect_false("PPSTRES" %in% names(df_set))
  expect_equal(wt_set$PPORRES, c(10 / 50, 40 / 80))
  expect_equal(wt_set$PPORRESU, c("(mg/L)/kg", "(mg/L)/kg"))
  expect_equal(auc_set$PPORRESU, c("hr*mg/L", "hr*mg/L"))

  # Setting preferred units on unitless results
  units_pref <- pknca_units_table(
    concu = "mg/L",
    timeu = "hr",
    concu_pref = "ng/mL",
    timeu_pref = "hr"
  )
  res_pref <- pknca_unit_conversion(res_with_unit, units = units_pref)
  wt_pref <- res_pref$result[res_pref$result$PPTESTCD == "cmax.wt", ]
  wt_pref <- wt_pref[order(wt_pref$ID), ]
  expect_equal(wt_pref$PPORRES, c(0.2, 0.5))
  expect_equal(wt_pref$PPORRESU, c("(mg/L)/kg", "(mg/L)/kg"))
  expect_equal(wt_pref$PPSTRESU, c("(ng/mL)/kg", "(ng/mL)/kg"))
  expect_equal(wt_pref$PPSTRES, c(200, 500))

  # Normalizing with unit = NULL on unitless results lacks a normalizer unit
  res_null_u <- normalize_by_col(
    res_no_u,
    col = "wt",
    unit = NULL,
    parameters = "cmax",
    suffix = ".wt"
  )
  expect_error(
    pknca_unit_conversion(res_null_u, units = units_pref),
    class = "pknca_error_units_partial_missing",
    regexp = "missing for: cmax.wt",
    fixed = TRUE
  )
  expect_warning(
    res_null_warn <- pknca_unit_conversion(
      res_null_u,
      units = units_pref,
      allow_partial_missing_units = TRUE
    ),
    class = "pknca_warning_units_partial_missing",
    regexp = "missing for: cmax.wt",
    fixed = TRUE
  )
  df_warn <- res_null_warn$result
  expect_equal(
    df_warn$PPSTRES[df_warn$PPTESTCD == "cmax"][order(df_warn$ID[df_warn$PPTESTCD == "cmax"])],
    c(10000, 40000)
  )
  wt_warn <- df_warn[df_warn$PPTESTCD == "cmax.wt", ]
  expect_equal(wt_warn$PPORRESU, c(NA_character_, NA_character_))
  expect_equal(wt_warn$PPSTRESU, c(NA_character_, NA_character_))
  expect_equal(wt_warn$PPSTRES, c(NA_real_, NA_real_))
})

test_that("pknca_unit_conversion handles chained, group-varying, ungrouped, filtered, and excluded normalized results", {
  skip_if_not_installed("units", minimum_version = "1.1-0")
  d <- data.frame(
    ID = rep(1:2, each = 4),
    wt = rep(c(50, 80), each = 4),
    wt_u = rep(c("kg", "g"), each = 4),
    bsa = rep(c(2, 2.5), each = 4),
    time = rep(c(0, 1, 2, 4), 2),
    conc = c(0, 10, 8, 4, 0, 40, 32, 16)
  )
  res <- pk.nca(PKNCAdata(
    PKNCAconc(d, conc ~ time | ID, concu = "mg/L", timeu = "hr"),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE, auclast = TRUE)
  ))
  # Chain: group-varying normalizer units -> ungrouped normalizer table
  res_wt <- normalize_by_col(res, "wt", "wt_u", "cmax", ".wt")
  res_chain <- normalize(
    res_wt,
    data.frame(normalization = 2, unit = "m^2"),
    parameters = "cmax.wt",
    suffix = ".bsa"
  )
  bsa_before <- res_chain$result[res_chain$result$PPTESTCD == "cmax.wt.bsa", ]
  bsa_before <- bsa_before[order(bsa_before$ID), ]
  expect_equal(bsa_before$PPORRESU, c("((mg/L)/kg)/(m^2)", "((mg/L)/g)/(m^2)"))

  # Exclude one normalized row before conversion
  res_excl <- exclude(
    res_chain,
    reason = "check",
    mask = res_chain$result$PPTESTCD == "cmax.wt" & res_chain$result$ID == 1L
  )

  units_ng <- pknca_units_table(
    concu = "mg/L",
    timeu = "hr",
    concu_pref = "ng/mL",
    timeu_pref = "hr"
  )
  res_conv <- pknca_unit_conversion(res_excl, units = units_ng)
  df_conv <- res_conv$result
  wt_rows <- df_conv[df_conv$PPTESTCD == "cmax.wt", ]
  wt_rows <- wt_rows[order(wt_rows$ID), ]
  expect_equal(wt_rows$PPORRES, c(10 / 50, 40 / 80))
  expect_equal(wt_rows$PPORRESU, c("(mg/L)/kg", "(mg/L)/g"))
  expect_equal(wt_rows$PPSTRESU, c("(ng/mL)/kg", "(ng/mL)/g"))
  expect_equal(wt_rows$PPSTRES, c(200, 500))
  expect_equal(wt_rows$exclude, c("check", NA_character_))

  bsa_rows <- df_conv[df_conv$PPTESTCD == "cmax.wt.bsa", ]
  bsa_rows <- bsa_rows[order(bsa_rows$ID), ]
  expect_equal(bsa_rows$PPORRES, c(10 / 50 / 2, 40 / 80 / 2))
  expect_equal(bsa_rows$PPORRESU, c("((mg/L)/kg)/(m^2)", "((mg/L)/g)/(m^2)"))
  expect_equal(bsa_rows$PPSTRESU, c("((ng/mL)/kg)/(m^2)", "((ng/mL)/g)/(m^2)"))
  expect_equal(bsa_rows$PPSTRES, c(100, 250))

  # Filtering out a group and filtering out the base parameter still converts
  res_filt <- dplyr::filter(
    res_chain,
    ID == 2L,
    PPTESTCD %in% c("cmax.wt.bsa", "auclast")
  )
  res_filt_conv <- pknca_unit_conversion(res_filt, units = units_ng)
  df_fc <- res_filt_conv$result
  expect_equal(sort(df_fc$PPTESTCD), c("auclast", "cmax.wt.bsa"))
  fc_bsa <- df_fc[df_fc$PPTESTCD == "cmax.wt.bsa", ]
  fc_auc <- df_fc[df_fc$PPTESTCD == "auclast", ]
  expect_equal(fc_bsa$PPORRESU, "((mg/L)/g)/(m^2)")
  expect_equal(fc_bsa$PPSTRESU, "((ng/mL)/g)/(m^2)")
  expect_equal(fc_bsa$PPSTRES, 250)
  expect_equal(fc_auc$PPORRESU, "hr*mg/L")
  expect_equal(fc_auc$PPSTRESU, "hr*ng/mL")

  # drop_normalized_parameters() clears both normalized_parameters and
  # normalization_units
  res_dropped <- PKNCA:::drop_normalized_parameters(res_conv)
  expect_null(res_dropped$normalized_parameters)
  expect_null(res_dropped$normalization_units)
  expect_false(any(c("cmax.wt", "cmax.wt.bsa") %in% res_dropped$result$PPTESTCD))

  # Explicit row for a normalized parameter in `units` takes precedence
  custom_units <- data.frame(
    PPTESTCD = c("cmax", "auclast", "cmax.wt"),
    PPORRESU = c("mg/L", "hr*mg/L", "(mg/L)/kg"),
    PPSTRESU = c("ng/mL", "hr*ng/mL", "ug/(L*kg)"),
    conversion_factor = c(1000, 1000, 1000)
  )
  res_custom <- pknca_unit_conversion(res_wt, units = custom_units)
  custom_wt <- res_custom$result[res_custom$result$PPTESTCD == "cmax.wt", ]
  expect_equal(custom_wt$PPSTRESU, c("ug/(L*kg)", "ug/(L*kg)"))
  expect_equal(custom_wt$PPSTRES[order(custom_wt$ID)], c(200, 500))

  # Missing base parameter in `units` flags both base and normalized names
  units_auc_only <- data.frame(PPTESTCD = "auclast", PPORRESU = "hr*mg/L")
  expect_error(
    pknca_unit_conversion(res_wt, units = units_auc_only),
    class = "pknca_error_units_partial_missing",
    regexp = "missing for: cmax, cmax.wt",
    fixed = TRUE
  )
  expect_warning(
    res_miss_warn <- pknca_unit_conversion(
      res_wt,
      units = units_auc_only,
      allow_partial_missing_units = TRUE
    ),
    class = "pknca_warning_units_partial_missing",
    regexp = "missing for: cmax, cmax.wt",
    fixed = TRUE
  )
  expect_equal(
    res_miss_warn$result$PPORRESU[res_miss_warn$result$PPTESTCD == "cmax.wt"],
    c(NA_character_, NA_character_)
  )

  # Empty (0-row) normalized results convert cleanly
  res_zero <- dplyr::filter(res_wt, ID == 999L)
  res_zero_conv <- pknca_unit_conversion(res_zero, units = units_ng)
  expect_equal(nrow(res_zero_conv$result), 0L)

  # NA PPORRES stays NA with derived units
  d_na <- d
  d_na$conc[d_na$ID == 2L] <- NA_real_
  res_na <- suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_na, conc ~ time | ID, concu = "mg/L", timeu = "hr"),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE)
  )))
  res_na_wt <- normalize_by_col(res_na, "wt", "wt_u", "cmax", ".wt")
  res_na_conv <- pknca_unit_conversion(res_na_wt, units = units_ng)
  na_wt <- res_na_conv$result[res_na_conv$result$PPTESTCD == "cmax.wt", ]
  na_wt <- na_wt[order(na_wt$ID), ]
  expect_equal(na_wt$PPORRES, c(0.2, NA_real_))
  expect_equal(na_wt$PPSTRES, c(200, NA_real_))
  expect_equal(na_wt$PPORRESU, c("(mg/L)/kg", "(mg/L)/g"))
  expect_equal(na_wt$PPSTRESU, c("(ng/mL)/kg", "(ng/mL)/g"))
})

test_that("pknca_unit_conversion follows the nearest ancestor in a normalization chain", {
  d <- data.frame(
    ID = c(1L, 1L),
    time = c(0, 1),
    conc = c(0, 10)
  )
  res <- pk.nca(PKNCAdata(
    PKNCAconc(d, conc ~ time | ID, concu = "ng/mL"),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  ))
  res_wt <- normalize(
    res,
    data.frame(ID = 1L, normalization = 2, unit = "kg"),
    parameters = "cmax",
    suffix = ".wt"
  )
  res_bsa <- normalize(
    res_wt,
    data.frame(ID = 1L, normalization = 5, unit = "m^2"),
    parameters = "cmax.wt",
    suffix = ".bsa"
  )

  # Middle row (cmax.wt) has its own preferred unit and conversion factor;
  # cmax.wt.bsa follows cmax.wt rather than cmax
  units_mid <- data.frame(
    PPTESTCD = c("cmax", "cmax.wt"),
    PPORRESU = c("ng/mL", "(ng/mL)/kg"),
    PPSTRESU = c("ng/mL", "ug/mL/kg"),
    conversion_factor = c(1, 0.001)
  )
  conv_mid <- pknca_unit_conversion(res_bsa, units = units_mid)
  df_mid <- conv_mid$result
  row_cmax <- df_mid[df_mid$PPTESTCD == "cmax", ]
  row_wt <- df_mid[df_mid$PPTESTCD == "cmax.wt", ]
  row_bsa <- df_mid[df_mid$PPTESTCD == "cmax.wt.bsa", ]
  expect_equal(row_cmax$PPORRES, 10)
  expect_equal(row_cmax$PPORRESU, "ng/mL")
  expect_equal(row_cmax$PPSTRES, 10)
  expect_equal(row_cmax$PPSTRESU, "ng/mL")
  expect_equal(row_wt$PPORRES, 5)
  expect_equal(row_wt$PPORRESU, "(ng/mL)/kg")
  expect_equal(row_wt$PPSTRES, 0.005)
  expect_equal(row_wt$PPSTRESU, "ug/mL/kg")
  expect_equal(row_bsa$PPORRES, 1)
  expect_equal(row_bsa$PPORRESU, "((ng/mL)/kg)/(m^2)")
  expect_equal(row_bsa$PPSTRES, 0.001)
  expect_equal(row_bsa$PPSTRESU, "(ug/mL/kg)/(m^2)")

  # Plain units table without PPSTRESU or conversion_factor also follows middle
  units_mid_plain <- data.frame(
    PPTESTCD = c("cmax", "cmax.wt"),
    PPORRESU = c("ng/mL", "ug/mL/kg")
  )
  conv_plain <- pknca_unit_conversion(res_bsa, units = units_mid_plain)
  bsa_plain <- conv_plain$result[conv_plain$result$PPTESTCD == "cmax.wt.bsa", ]
  expect_false("PPSTRES" %in% names(conv_plain$result))
  expect_equal(bsa_plain$PPORRESU, "(ug/mL/kg)/(m^2)")

  # Filtering out the middle parameter still uses its row in `units`
  res_no_wt <- dplyr::filter(res_bsa, PPTESTCD != "cmax.wt")
  conv_no_wt <- pknca_unit_conversion(res_no_wt, units = units_mid)
  bsa_no_wt <- conv_no_wt$result[conv_no_wt$result$PPTESTCD == "cmax.wt.bsa", ]
  expect_equal(bsa_no_wt$PPSTRES, 0.001)
  expect_equal(bsa_no_wt$PPSTRESU, "(ug/mL/kg)/(m^2)")

  # Middle row alone (without root in `units`) suffices when root is absent
  res_only_bsa <- dplyr::filter(res_bsa, PPTESTCD == "cmax.wt.bsa")
  conv_only_bsa <- pknca_unit_conversion(
    res_only_bsa,
    units = units_mid[units_mid$PPTESTCD == "cmax.wt", , drop = FALSE]
  )
  expect_equal(conv_only_bsa$result$PPSTRES, 0.001)
  expect_equal(conv_only_bsa$result$PPSTRESU, "(ug/mL/kg)/(m^2)")

  # Three-step chain picks the nearest ancestor with a row in `units`
  res_age <- normalize(
    res_bsa,
    data.frame(ID = 1L, normalization = 2, unit = "yr"),
    parameters = "cmax.wt.bsa",
    suffix = ".age"
  )
  conv_age_mid <- pknca_unit_conversion(res_age, units = units_mid)
  row_age_mid <- conv_age_mid$result[
    conv_age_mid$result$PPTESTCD == "cmax.wt.bsa.age",
  ]
  expect_equal(row_age_mid$PPORRES, 0.5)
  expect_equal(row_age_mid$PPORRESU, "(((ng/mL)/kg)/(m^2))/yr")
  expect_equal(row_age_mid$PPSTRES, 0.0005)
  expect_equal(row_age_mid$PPSTRESU, "((ug/mL/kg)/(m^2))/yr")

  units_two_mids <- rbind(
    units_mid,
    data.frame(
      PPTESTCD = "cmax.wt.bsa",
      PPORRESU = "((ng/mL)/kg)/(m^2)",
      PPSTRESU = "ug/(mL*kg*m^2)",
      conversion_factor = 2
    )
  )
  conv_age_near <- pknca_unit_conversion(res_age, units = units_two_mids)
  row_age_near <- conv_age_near$result[
    conv_age_near$result$PPTESTCD == "cmax.wt.bsa.age",
  ]
  expect_equal(row_age_near$PPSTRES, 1)
  expect_equal(row_age_near$PPSTRESU, "(ug/(mL*kg*m^2))/yr")

  # Group-varying middle row and group-varying downstream normalizer unit
  d_grp <- data.frame(
    ID = c(1L, 1L, 2L, 2L),
    time = c(0, 1, 0, 1),
    conc = c(0, 10, 0, 20)
  )
  res_grp <- pk.nca(PKNCAdata(
    PKNCAconc(d_grp, conc ~ time | ID, concu = "ng/mL"),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  ))
  res_grp_wt <- normalize(
    res_grp,
    data.frame(ID = 1:2, normalization = c(2, 4), unit = "kg"),
    parameters = "cmax",
    suffix = ".wt"
  )
  res_grp_bsa <- normalize(
    res_grp_wt,
    data.frame(ID = 1:2, normalization = c(5, 5), unit = c("m^2", "cm^2")),
    parameters = "cmax.wt",
    suffix = ".bsa"
  )
  units_grp <- data.frame(
    ID = c(1L, 2L, 1L, 2L),
    PPTESTCD = c("cmax", "cmax", "cmax.wt", "cmax.wt"),
    PPORRESU = c("ng/mL", "ng/mL", "(ng/mL)/kg", "(ng/mL)/kg"),
    PPSTRESU = c("ng/mL", "ng/mL", "ug/mL/kg", "mg/mL/kg"),
    conversion_factor = c(1, 1, 0.001, 1e-6)
  )
  conv_grp <- pknca_unit_conversion(res_grp_bsa, units = units_grp)
  grp_bsa <- conv_grp$result[conv_grp$result$PPTESTCD == "cmax.wt.bsa", ]
  grp_bsa <- grp_bsa[order(grp_bsa$ID), ]
  expect_equal(grp_bsa$PPORRES, c(1, 1))
  expect_equal(grp_bsa$PPSTRES, c(0.001, 1e-6))
  expect_equal(grp_bsa$PPSTRESU, c("(ug/mL/kg)/(m^2)", "(mg/mL/kg)/(cm^2)"))

  # Unitless step 1 overridden by middle row, vs. unitless step 2 failing
  res_nu <- pk.nca(PKNCAdata(
    PKNCAconc(d, conc ~ time | ID),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  ))
  res_nu_wt <- normalize(
    res_nu,
    data.frame(ID = 1L, normalization = 2),
    parameters = "cmax",
    suffix = ".wt"
  )
  res_nu_bsa <- normalize(
    res_nu_wt,
    data.frame(ID = 1L, normalization = 5, unit = "m^2"),
    parameters = "cmax.wt",
    suffix = ".bsa"
  )
  # Without cmax.wt row, missing step 1 unit flags both cmax.wt and cmax.wt.bsa
  expect_error(
    pknca_unit_conversion(
      res_nu_bsa,
      units = units_mid[units_mid$PPTESTCD == "cmax", , drop = FALSE]
    ),
    class = "pknca_error_units_partial_missing",
    regexp = "missing for: cmax.wt, cmax.wt.bsa",
    fixed = TRUE
  )
  # With cmax.wt row, cmax.wt.bsa follows cmax.wt and only applies step 2
  conv_nu_mid <- pknca_unit_conversion(res_nu_bsa, units = units_mid)
  nu_bsa_row <- conv_nu_mid$result[
    conv_nu_mid$result$PPTESTCD == "cmax.wt.bsa",
  ]
  expect_equal(nu_bsa_row$PPSTRES, 0.001)
  expect_equal(nu_bsa_row$PPSTRESU, "(ug/mL/kg)/(m^2)")

  # Step 1 has a unit, step 2 has no unit: cmax.wt converts, cmax.wt.bsa errors
  res_nu_wt2 <- normalize(
    res_nu,
    data.frame(ID = 1L, normalization = 2, unit = "kg"),
    parameters = "cmax",
    suffix = ".wt"
  )
  res_nu_bsa2 <- normalize(
    res_nu_wt2,
    data.frame(ID = 1L, normalization = 5),
    parameters = "cmax.wt",
    suffix = ".bsa"
  )
  expect_error(
    pknca_unit_conversion(res_nu_bsa2, units = units_mid),
    class = "pknca_error_units_partial_missing",
    regexp = "missing for: cmax.wt.bsa",
    fixed = TRUE
  )
  expect_warning(
    conv_nu_warn <- pknca_unit_conversion(
      res_nu_bsa2,
      units = units_mid,
      allow_partial_missing_units = TRUE
    ),
    class = "pknca_warning_units_partial_missing",
    regexp = "missing for: cmax.wt.bsa",
    fixed = TRUE
  )
  warn_wt <- conv_nu_warn$result[conv_nu_warn$result$PPTESTCD == "cmax.wt", ]
  warn_bsa <- conv_nu_warn$result[
    conv_nu_warn$result$PPTESTCD == "cmax.wt.bsa",
  ]
  expect_equal(warn_wt$PPSTRES, 0.005)
  expect_equal(warn_wt$PPSTRESU, "ug/mL/kg")
  expect_equal(warn_bsa$PPORRESU, NA_character_)
  expect_equal(warn_bsa$PPSTRESU, NA_character_)
  expect_equal(warn_bsa$PPSTRES, NA_real_)
})

test_that("resolve_normalization_unit_plan() and apply_normalization_units() handle degenerate inputs", {
  # Empty derived_params
  empty_plan <- PKNCA:::resolve_normalization_unit_plan(
    derived_params = character(0),
    normalized_parameters = c(cmax.wt = "cmax"),
    normalization_units = NULL,
    units_params = "cmax"
  )
  expect_equal(empty_plan$base, stats::setNames(character(0), character(0)))
  expect_equal(empty_plan$steps, stats::setNames(list(), character(0)))

  # NULL normalization_units falls back to root base and NULL steps
  null_plan <- PKNCA:::resolve_normalization_unit_plan(
    derived_params = "cmax.wt",
    normalized_parameters = c(cmax.wt = "cmax"),
    normalization_units = NULL,
    units_params = "cmax"
  )
  expect_equal(null_plan$base, c(cmax.wt = "cmax"))
  expect_equal(null_plan$steps, list(cmax.wt = NULL))

  # apply_normalization_units() with empty step list or NULL clears units and cf
  df_one <- data.frame(
    PPTESTCD = "cmax.wt",
    PPORRES = 5,
    PPORRESU = "ng/mL",
    PPSTRESU = "ug/mL",
    conversion_factor = 0.001
  )
  res_empty_steps <- PKNCA:::apply_normalization_units(
    result = df_one,
    derived_params = "cmax.wt",
    normalization_units = list(cmax.wt = list())
  )
  expect_equal(res_empty_steps$PPORRESU, NA_character_)
  expect_equal(res_empty_steps$PPSTRESU, NA_character_)
  expect_equal(res_empty_steps$conversion_factor, NA_real_)

  res_null_units <- PKNCA:::apply_normalization_units(
    result = df_one,
    derived_params = "cmax.wt",
    normalization_units = NULL
  )
  expect_equal(res_null_units$PPORRESU, NA_character_)
  expect_equal(res_null_units$PPSTRESU, NA_character_)
  expect_equal(res_null_units$conversion_factor, NA_real_)

  # 0-row result and empty derived_params return input unchanged
  expect_identical(
    PKNCA:::apply_normalization_units(df_one[0, , drop = FALSE], "cmax.wt", NULL),
    df_one[0, , drop = FALSE]
  )
  expect_identical(
    PKNCA:::apply_normalization_units(df_one, character(0), NULL),
    df_one
  )
})

test_that("pknca_unit_conversion handles factor unit columns and dropped step-group columns on normalized results", {
  d_c <- data.frame(subject = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  res <- pk.nca(PKNCAdata(
    PKNCAconc(d_c, conc ~ time | subject),
    intervals = data.frame(start = 0, end = 2, cmax = TRUE)
  ))
  res_norm <- normalize(
    res,
    data.frame(subject = 1, normalization = 2, unit = "kg"),
    parameters = "cmax",
    suffix = ".wt"
  )

  # Factor PPORRESU and PPSTRESU in the units table are coerced to character
  u_fac <- data.frame(
    PPTESTCD = "cmax",
    PPORRESU = factor("ng/mL"),
    PPSTRESU = factor("ug/mL"),
    conversion_factor = 0.001
  )
  df_fac <- as.data.frame(pknca_unit_conversion(res_norm, units = u_fac))
  expect_identical(df_fac$PPTESTCD, c("cmax", "cmax.wt"))
  expect_identical(df_fac$PPORRESU, c("ng/mL", "(ng/mL)/kg"))
  expect_identical(df_fac$PPSTRESU, c("ug/mL", "(ug/mL)/kg"))
  expect_equal(df_fac$PPSTRES, c(0.01, 0.005))

  # Dropping a group column that a recorded normalization step keys on leaves
  # the derived normalized parameter without a unit
  res_dropped <- dplyr::mutate(res_norm, subject = NULL)
  expect_warning(
    res_missing <- pknca_unit_conversion(
      res_dropped,
      units = data.frame(PPTESTCD = "cmax", PPORRESU = "ng/mL"),
      allow_partial_missing_units = TRUE
    ),
    class = "pknca_warning_units_partial_missing"
  )
  df_missing <- as.data.frame(res_missing)
  expect_identical(df_missing$PPORRESU, c("ng/mL", NA_character_))
})
