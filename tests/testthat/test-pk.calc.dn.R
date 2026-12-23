test_that("pk.calc.dn", {
  # Ensure correct calculation
  expect_equal(pk.calc.dn(1, 5), 0.2)
  expect_equal(pk.calc.dn(NA, 5), NA_real_)
  expect_equal(pk.calc.dn(1, NA), structure(NA_real_, exclude = "Dose is missing"))
})

test_that("pk.calc.cmax", {
  # Ensure that the formalsmap functionality works within pk.nca
  tmpconc <- generate.conc(2, 2, 0:24)
  tmpdose <- generate.dose(tmpconc)
  tmpconc <- merge(tmpconc, tmpdose[,c("ID", "treatment", "dose")])
  myconc <- PKNCAconc(tmpconc,
                      conc~time|treatment+dose+ID)
  mydose <- PKNCAdose(tmpdose,
                      dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose,
                      intervals=data.frame(start=0, end=24, auclast.dn=TRUE))
  myres <- pk.nca(mydata)
  expect_equal(myres$result$PPORRES[myres$result$PPTESTCD %in% "auclast"]/
                 myres$result$PPORRES[myres$result$PPTESTCD %in% "auclast.dn"],
               myres$result$dose[myres$result$PPTESTCD %in% "auclast"],
               info="Dose normalization works when requested as a parameter in pk.nca")
})

test_that("dose-normalized CDISC codes derive from dense/sparse mappings elementwise", {
  # auclast's own pptestcd_cdisc/pptest_cdisc are plain strings (CDISC has no
  # code distinguishing a sparse AUClast from one integrated per subject), so
  # auclast.dn gets the simple suffix behavior on both.
  expect_equal(get.interval.cols()[["auclast.dn"]]$pptestcd_cdisc, "AUCLSTD")
  expect_equal(
    get.interval.cols()[["auclast.dn"]]$pptest_cdisc,
    "AUC to Last Nonzero Conc by Dose"
  )
  # aumclast carries a dense/sparse *test name* mapping (CDISC has no separate
  # code for a sparsely estimated AUMClast, so only the test name
  # distinguishes it); the derived aumclast.dn test name must stay
  # elementwise distinguishable, while its code keeps the simple suffix
  # behavior.
  expect_equal(get.interval.cols()[["aumclast.dn"]]$pptestcd_cdisc, "AUMCLSTD")
  expect_equal(
    get.interval.cols()[["aumclast.dn"]]$pptest_cdisc,
    list(dense = "AUMC to Last Nonzero Conc by Dose", sparse = "Sparse AUMClast by Dose")
  )
})

test_that("pk.calc.dn excludes zero and missing doses and handles degenerate inputs", {
  expect_equal(pk.calc.dn(1, 0), structure(NA_real_, exclude = "Dose is zero"))
  expect_equal(pk.calc.dn(0, 0), structure(NA_real_, exclude = "Dose is zero"))
  expect_equal(pk.calc.dn(1, NA_real_), structure(NA_real_, exclude = "Dose is missing"))
  expect_equal(pk.calc.dn(NA_real_, 0), NA_real_)
  expect_equal(pk.calc.dn(NA_real_, NA_real_), NA_real_)
  expect_equal(pk.calc.dn(numeric(0), numeric(0)), numeric(0))
  # Direct calls stay vectorized, with no exclude attribute when length > 1
  expect_equal(pk.calc.dn(c(1, 1), c(50, 50)), c(0.02, 0.02))
  expect_equal(pk.calc.dn(c(10, 20, 30), c(5, 0, NA_real_)), c(2, NA_real_, NA_real_))
  # Scalar dose recycles to match parameter (including empty parameter)
  expect_equal(pk.calc.dn(c(10, 20, 30), 5), c(2, 4, 6))
  res_zero_dose <- pk.calc.dn(c(10, 20), 0)
  expect_identical(res_zero_dose, c(NA_real_, NA_real_))
  expect_null(attr(res_zero_dose, "exclude"))
  res_na_dose <- pk.calc.dn(c(10, 20), NA_real_)
  expect_identical(res_na_dose, c(NA_real_, NA_real_))
  expect_null(attr(res_na_dose, "exclude"))
  expect_identical(pk.calc.dn(numeric(0), 5), numeric(0))
  expect_identical(pk.calc.dn(numeric(0), 0), numeric(0))
  expect_identical(pk.calc.dn(numeric(0), NA_real_), numeric(0))

  # Scalar parameter is never recycled and mismatched lengths error without warning
  expect_no_warning(
    expect_error(
      pk.calc.dn(10, c(5, 10)),
      class = "pknca_error_dn_length",
      regexp = "dose must be length 1 or the same length as parameter \\(parameter: 1, dose: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.dn(c(10, 20), c(5, 10, 20)),
      class = "pknca_error_dn_length",
      regexp = "dose must be length 1 or the same length as parameter \\(parameter: 2, dose: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.dn(c(10, 20), c(5, 10, 20, 40)),
      class = "pknca_error_dn_length",
      regexp = "dose must be length 1 or the same length as parameter \\(parameter: 2, dose: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.dn(10, numeric(0)),
      class = "pknca_error_dn_length",
      regexp = "dose must be length 1 or the same length as parameter \\(parameter: 1, dose: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.dn(numeric(0), c(5, 10)),
      class = "pknca_error_dn_length",
      regexp = "dose must be length 1 or the same length as parameter \\(parameter: 0, dose: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.dn(c(10, 20), numeric(0)),
      class = "pknca_error_dn_length",
      regexp = "dose must be length 1 or the same length as parameter \\(parameter: 2, dose: 0\\)\\."
    )
  )
})

test_that("pk.nca divides auclast.dn and cmax.dn by the total dose in a two-dose interval", {
  d <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 12, 13, 16, 24),
    conc = c(0, 10, 8, 4, 2, 1, 9, 5, 2)
  )
  o_conc <- PKNCAconc(d, conc ~ time | ID)
  o_dose_two <- PKNCAdose(
    data.frame(ID = 1, time = c(0, 12), dose = c(50, 50)),
    dose ~ time | ID
  )
  iv <- data.frame(start = 0, end = 24, auclast.dn = TRUE, cmax.dn = TRUE)
  res_two <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose_two, intervals = iv)))
  vals_two <- stats::setNames(res_two$PPORRES, res_two$PPTESTCD)

  expect_equal(vals_two[["totdose"]], 100)
  expect_equal(vals_two[["auclast.dn"]], vals_two[["auclast"]] / 100, tolerance = 1e-10)
  expect_equal(vals_two[["auclast.dn"]], 0.944248714199, tolerance = 1e-10)
  expect_equal(vals_two[["cmax.dn"]], 0.1)
  expect_true(all(is.na(res_two$exclude)))

  # Single-dose result matches when total dose is the same
  o_dose_one <- PKNCAdose(
    data.frame(ID = 1, time = 0, dose = 100),
    dose ~ time | ID
  )
  res_one <- as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose_one, intervals = iv)))
  vals_one <- stats::setNames(res_one$PPORRES, res_one$PPTESTCD)
  expect_equal(vals_one[["auclast.dn"]], vals_two[["auclast.dn"]], tolerance = 1e-10)
  expect_equal(vals_one[["cmax.dn"]], 0.1)
})

test_that("every registered *.dn parameter divides by totdose in a two-dose interval", {
  all_cols <- get.interval.cols()
  dose_normalized <- PKNCA:::parameter_classification()$dose_normalized
  dn_params <- names(dose_normalized)[dose_normalized]
  expect_length(dn_params, 15)
  expect_true(all(c("auclast.dn", "cmax.dn", "cav.last.dn", "ctrough.dn") %in% dn_params))

  # Positive concentrations throughout so every parameter (including cmin.dn) is positive
  d <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 12, 13, 16, 24),
    conc = c(1, 10, 8, 4, 2, 1, 9, 5, 2)
  )
  o_conc <- PKNCAconc(d, conc ~ time | ID)
  o_dose <- PKNCAdose(
    data.frame(ID = 1, time = c(0, 12), dose = c(50, 50)),
    dose ~ time | ID
  )
  iv <- data.frame(start = 0, end = 24)
  for (p in dn_params) {
    iv[[p]] <- TRUE
  }
  o_data <- suppressWarnings(
    PKNCAdata(o_conc, o_dose, intervals = iv),
    classes = c("pknca_warning_deprecated_parameter", "pknca_warning_interval_inconsistent_parameters")
  )
  res <- suppressWarnings(
    as.data.frame(pk.nca(o_data)),
    classes = c("pknca_warning_deprecated_parameter", "pknca_warning_interval_inconsistent_parameters")
  )

  totdose <- res$PPORRES[res$PPTESTCD == "totdose"]
  expect_equal(totdose, 100)
  for (p in dn_params) {
    base <- all_cols[[p]]$formalsmap$parameter
    dn_rows <- res[res$PPTESTCD == p, , drop = FALSE]
    base_rows <- res[res$PPTESTCD == base, , drop = FALSE]
    expect_equal(nrow(dn_rows), 1L, info = p)
    expect_true(is.finite(dn_rows$PPORRES), info = p)
    expect_true(is.na(dn_rows$exclude), info = p)
    expect_equal(
      dn_rows$PPORRES,
      base_rows$PPORRES / totdose,
      tolerance = 1e-10,
      info = p
    )
  }
  vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
  expect_equal(vals[["cmax.dn"]], 0.1)
  expect_equal(vals[["cmin.dn"]], 0.01)
  expect_equal(vals[["clast.obs.dn"]], 0.02)
  expect_equal(vals[["ctrough.dn"]], 0.02)
})

test_that("pk.nca excludes *.dn when the interval dose is zero, missing, or absent", {
  d <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 24, 25, 26, 28),
    conc = c(0, 10, 8, 4, 2, 1, 9, 7, 3)
  )
  o_conc <- PKNCAconc(d, conc ~ time | ID)
  iv_0_24 <- data.frame(start = 0, end = 24, auclast.dn = TRUE)

  res_zero <- as.data.frame(pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(ID = 1, time = 0, dose = 0), dose ~ time | ID),
    intervals = iv_0_24
  )))
  row_zero <- res_zero[res_zero$PPTESTCD == "auclast.dn", , drop = FALSE]
  expect_equal(row_zero$PPORRES, NA_real_)
  expect_equal(row_zero$exclude, "Dose is zero")

  res_na <- as.data.frame(pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(ID = 1, time = 0, dose = NA_real_), dose ~ time | ID),
    intervals = iv_0_24
  )))
  row_na <- res_na[res_na$PPTESTCD == "auclast.dn", , drop = FALSE]
  expect_equal(row_na$PPORRES, NA_real_)
  expect_equal(row_na$exclude, "Dose is missing")

  res_nodose <- as.data.frame(pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(ID = 1, time = 0, dose = 100), dose ~ time | ID),
    intervals = data.frame(start = 24, end = 48, auclast.dn = TRUE)
  )))
  row_nodose <- res_nodose[res_nodose$PPTESTCD == "auclast.dn", , drop = FALSE]
  expect_equal(row_nodose$PPORRES, NA_real_)
  expect_equal(row_nodose$exclude, "Dose is missing")
})
