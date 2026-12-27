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
if (requireNamespace("units", quietly = TRUE)) {
  d_conc <- data.frame(ID = c(1, 1, 2, 2), analyte = c("A", "B"), time = 0:1, conc = c(10, 20, 30, 40))
  o_conc <- PKNCAconc(d_conc, conc ~ time | ID / analyte, concu = "ng/mL", concu_pref = "g/mL")
  d_dose <- data.frame(ID = c(1, 2), dose = c(100, 200), time = 0, doseu = "mg")
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(cmax = TRUE, start = 0, end = 1))
  o_nca <- pk.nca(o_data)
}

test_that("normalize.PKNCAresults appends normalized parameters", {
  skip_if_not_installed("units")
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
  skip_if_not_installed("units")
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

# Create a basic PKNCAresults object for use in tests (its preferred units
# need the units package)
if (requireNamespace("units", quietly = TRUE)) {
  d_conc <- data.frame(
    ID = c(1, 1, 2, 2),
    weight = c(2, 2, 4, 4),
    analyte = c("A", "B", "A", "B"),
    analyte_mw = c(200, 300, 200, 300),
    analyte_mw_unit = c("g/mol", "kg/mol", "g/mol", "kg/mol"),
    time = 0:1,
    conc = c(10, 20, 30, 40),
    weight = c(2, 2, 4, 4), weight_unit = c("kg", "kg", "kg", "kg")
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | ID / analyte, concu = "ng/mL", concu_pref = "g/mL")
  d_dose <- data.frame(ID = c(1, 2), dose = c(100, 200), time = 0, doseu = "mg")
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = data.frame(cmax = TRUE, start = 0, end = 1))
  o_nca <- pk.nca(o_data)
}


test_that("normalize_by_col errors when object is not PKNCAresults", {
  expect_error(
    normalize_by_col("not_a_results_object", col = "weight", unit = "kg", parameters = "cmax", suffix = ".wn"),
    regexp = "Must be a PKNCAresults object"
  )
})

test_that("normalize_by_col normalizes by a numeric column in PKNCAconc data", {
  skip_if_not_installed("units")
  res <- normalize_by_col(o_nca, col = "weight", unit = "kg", parameters = "cmax", suffix = ".wn")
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
  skip_if_not_installed("units")
  # Normalize by the 'analyte_mw' column; each analyte has its own unit
  res <- normalize_by_col(
    o_nca,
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
  skip_if_not_installed("units")
  expect_error(
    normalize_by_col(o_nca, col = "not_a_column", unit = "kg", parameters = "cmax", suffix = ".wn"),
    "Column not_a_column not found"
  )
})

test_that("normalize_by_col errors for duplicate normalizations per PKNCAconc group", {
  skip_if_not_installed("units")
  # Duplicate group: all rows have same ID and weight
  d_conc_dup <- d_conc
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
  skip_if_not_installed("units")
  d_bad <- d_conc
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
      o_dose,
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
