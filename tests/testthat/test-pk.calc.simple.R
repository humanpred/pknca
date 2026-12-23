test_that("adj.r.squared", {
  # Ensure correct calculation
  expect_equal(adj.r.squared(1, 5), 1)
  expect_equal(adj.r.squared(0.5, 5), 1 - 0.5 * 4 / 3)

  # Ensure that N must be an integer > 2
  expect_warning(
    expect_equal(
      adj.r.squared(1, 2),
      structure(NA_real_, exclude = "n must be > 2")
    ),
    class = "pknca_warning_adjr2_2points",
    regexp = "n must be > 2"
  )
  expect_warning(
    expect_equal(
      adj.r.squared(NA_real_, 2),
      structure(NA_real_, exclude = "n must be > 2")
    ),
    class = "pknca_warning_adjr2_2points"
  )

  # Equal-length vectors, NAs, and empty pairs
  expect_equal(
    adj.r.squared(c(1, 0.5), c(5, 5)),
    c(1, 1 / 3),
    tolerance = 1e-12
  )
  expect_equal(
    adj.r.squared(c(0.9, 0.8), c(5, 4)),
    c(1 - 0.1 * 4 / 3, 0.7),
    tolerance = 1e-12
  )
  expect_warning(
    res_vec_le2 <- adj.r.squared(c(0.5, 1), c(5, 2)),
    class = "pknca_warning_adjr2_2points"
  )
  expect_equal(res_vec_le2, c(1 / 3, NA_real_), tolerance = 1e-12)
  expect_null(attr(res_vec_le2, "exclude"))
  expect_no_warning(
    expect_identical(adj.r.squared(NA_real_, 5), NA_real_)
  )
  expect_no_warning(
    expect_identical(adj.r.squared(0.5, NA_real_), NA_real_)
  )
  expect_no_warning(
    expect_equal(
      adj.r.squared(c(0.5, 0.8), c(5, NA_real_)),
      c(1 / 3, NA_real_),
      tolerance = 1e-12
    )
  )
  expect_no_warning(
    expect_identical(adj.r.squared(numeric(0), numeric(0)), numeric(0))
  )

  # Length mismatches error before arithmetic without recycling or warning
  expect_no_warning(
    expect_error(
      adj.r.squared(c(0.9, 0.8), 5),
      class = "pknca_error_adj_r_squared_length",
      regexp = "r\\.sq and n must be the same length \\(r\\.sq: 2, n: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      adj.r.squared(0.9, c(5, 4)),
      class = "pknca_error_adj_r_squared_length",
      regexp = "r\\.sq and n must be the same length \\(r\\.sq: 1, n: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      adj.r.squared(c(0.9, 0.8), c(5, 4, 3)),
      class = "pknca_error_adj_r_squared_length",
      regexp = "r\\.sq and n must be the same length \\(r\\.sq: 2, n: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      adj.r.squared(c(0.9, 0.8), c(5, 4, 3, 6)),
      class = "pknca_error_adj_r_squared_length",
      regexp = "r\\.sq and n must be the same length \\(r\\.sq: 2, n: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      adj.r.squared(numeric(0), 5),
      class = "pknca_error_adj_r_squared_length",
      regexp = "r\\.sq and n must be the same length \\(r\\.sq: 0, n: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      adj.r.squared(0.9, numeric(0)),
      class = "pknca_error_adj_r_squared_length",
      regexp = "r\\.sq and n must be the same length \\(r\\.sq: 1, n: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      adj.r.squared(numeric(0), c(5, 4)),
      class = "pknca_error_adj_r_squared_length",
      regexp = "r\\.sq and n must be the same length \\(r\\.sq: 0, n: 2\\)\\."
    )
  )
})

test_that("na_with_reason leaves empty results unchanged and attaches reason only to length 1", {
  expect_identical(na_with_reason(numeric(0), TRUE, "reason"), numeric(0))
  expect_identical(na_with_reason(numeric(0), FALSE, "reason"), numeric(0))
  expect_identical(na_with_reason(numeric(0), logical(0), "reason"), numeric(0))
  expect_identical(
    na_with_reason(5, TRUE, "reason"),
    structure(NA_real_, exclude = "reason")
  )
  expect_identical(na_with_reason(5, FALSE, "reason"), 5)
  res_vec <- na_with_reason(c(1, 2), c(FALSE, TRUE), "reason")
  expect_identical(res_vec, c(1, NA_real_))
  expect_null(attr(res_vec, "exclude"))
})

test_that("pk.calc.cmax", {
  # Confirm that all NAs give NA as an output
  expect_warning(v1 <- pk.calc.cmax(NA))
  expect_equal(v1, structure(NA, exclude = "All concentrations are missing"))
  expect_warning(v2 <- pk.calc.cmax(c(NA, NA)))
  expect_equal(v2, structure(NA, exclude = "All concentrations are missing"))

  # Confirm that no NAs give the max value
  expect_equal(pk.calc.cmax(c(1, 2)), 2)
  expect_equal(pk.calc.cmax(c(1, 2, 3)), 3)

  # Confirm that some NAs give the NA-removed maximum value
  expect_equal(pk.calc.cmax(c(1, NA, 3)), 3)
  expect_equal(pk.calc.cmax(c(NA, NA, 3)), 3)
  expect_equal(pk.calc.cmax(c(1, NA, NA)), 1)
  expect_equal(pk.calc.cmax(c(1, NA, 3, NA)), 3)

  # Confirm that no data gives NA with a warning
  expect_warning(v3 <- pk.calc.cmax(numeric()))
  expect_equal(v3, structure(NA, exclude = "All concentrations are missing"))
})

test_that("pk.calc.cmin", {
  # Confirm that all NAs give NA as an output
  expect_warning(v1 <- pk.calc.cmin(NA))
  expect_equal(v1, structure(NA, exclude = "All concentrations are missing"))
  expect_warning(v2 <- pk.calc.cmin(c(NA, NA)))
  expect_equal(v2, structure(NA, exclude = "All concentrations are missing"))

  # Confirm that no NAs give the min value
  expect_equal(pk.calc.cmin(c(1, 2)), 1)
  expect_equal(pk.calc.cmin(c(1, 2, 3)), 1)

  # Confirm that some NAs give the NA-removed minimum value
  expect_equal(pk.calc.cmin(c(1, NA, 3)), 1)
  expect_equal(pk.calc.cmin(c(NA, NA, 3)), 3)
  expect_equal(pk.calc.cmin(c(1, NA, NA)), 1)
  expect_equal(pk.calc.cmin(c(1, NA, 3, NA)), 1)

  # Confirm that no data gives NA with a warning
  expect_warning(v3 <- pk.calc.cmin(numeric()))
  expect_equal(v3, structure(NA, exclude = "All concentrations are missing"))
})

test_that("pk.calc.tmax", {
  # No data give a warning and NA
  expect_warning(expect_warning(
    v1 <- pk.calc.tmax(numeric(), numeric()),
    class = "pknca_warning_no_concentration"),
    class = "pknca_warning_no_time"
  )
  expect_equal(v1, structure(NA, exclude = "All concentrations are missing"))

  # Either concentration or time is missing, give an error
  expect_error(
    suppressWarnings(pk.calc.tmax(conc = numeric())),
    regexp='argument "time" is missing, with no default'
  )
  expect_error(
    pk.calc.tmax(time=numeric()),
    regexp='argument "conc" is missing, with no default'
  )

  # It calculates tmax correctly based on the use.first option
  expect_equal(pk.calc.tmax(c(1, 2), c(0, 1), first.tmax=TRUE),
               1)
  expect_equal(pk.calc.tmax(c(1, 2), c(0, 1), first.tmax=FALSE),
               1)
  expect_equal(pk.calc.tmax(c(1, 1), c(0, 1), first.tmax=TRUE),
               0)
  expect_equal(pk.calc.tmax(c(1, 1), c(0, 1), first.tmax=FALSE),
               1)
})

test_that("pk.calc.tmin", {
  # No data give a warning and NA
  expect_warning(expect_warning(
    v1 <- pk.calc.tmin(numeric(), numeric()),
    class = "pknca_warning_no_concentration"),
    class = "pknca_warning_no_time"
  )
  expect_equal(v1, structure(NA, exclude = "All concentrations are missing"))

  # Either concentration or time is missing, give an error
  expect_error(
    suppressWarnings(pk.calc.tmin(conc = numeric())),
    regexp='argument "time" is missing, with no default'
  )
  expect_error(
    pk.calc.tmin(time=numeric()),
    regexp='argument "conc" is missing, with no default'
  )

  # All NA concentrations give NA
  expect_warning(
    expect_equal(pk.calc.tmin(c(NA, NA), c(0, 1), first.tmin=TRUE), structure(NA, exclude = "All concentrations are missing")),
    class = "pknca_warning_all_concentration_missing"
  )

  # It calculates tmin correctly based on the first.tmin option
  expect_equal(pk.calc.tmin(c(1, 2), c(0, 1), first.tmin=TRUE), 0)
  expect_equal(pk.calc.tmin(c(1, 2), c(0, 1), first.tmin=FALSE), 0)
  expect_equal(pk.calc.tmin(c(1, 1), c(0, 1), first.tmin=TRUE), 0)
  expect_equal(pk.calc.tmin(c(1, 1), c(0, 1), first.tmin=FALSE), 1)

  # Zero concentrations are valid minima
  expect_equal(pk.calc.tmin(c(0, 1), c(0, 1), first.tmin=TRUE), 0)
  expect_equal(pk.calc.tmin(c(1, 0), c(0, 1), first.tmin=TRUE), 1)
})

test_that("pk.calc.tlast", {
  # Either concentration or time is missing, give an error
  expect_error(
    suppressWarnings(pk.calc.tlast(conc = numeric())),
    regexp='argument "time" is missing, with no default'
  )
  expect_error(
    pk.calc.tlast(time = numeric()),
    regexp = 'argument "conc" is missing, with no default'
  )

  # It calculates tlast correctly
  expect_equal(pk.calc.tlast(c(1, 2), c(0, 1)),
               1)
  expect_equal(pk.calc.tlast(c(0, 0), c(0, 1)),
               structure(NA, exclude = "No concentration is above zero"))
  expect_equal(pk.calc.tlast(c(0, 1), c(0, 1)),
               1)
  expect_equal(pk.calc.tlast(c(1, 0), c(0, 1)),
               0)
  expect_equal(pk.calc.tlast(c(1, 1), c(0, 1)),
               1)
})

test_that("pk.calc.tfirst", {
  expect_error(
    pk.calc.tfirst(),
    regexp='argument "conc" is missing, with no default'
  )
  expect_error(
    pk.calc.tfirst(conc=1),
    regexp='argument "time" is missing, with no default'
  )
  expect_equal(
    pk.calc.tfirst(conc=1, time=2, check=TRUE),
    2
  )
})

test_that("tlast and clast.obs count a concentration replaced by the conc.blq or conc.na option", {
  conc <- c(0, 5, 9, 12, 10, 5, 1.6, 0)
  time <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  blq_last <- list(conc.blq = list(first = "keep", middle = "drop", last = 0.5))
  expect_equal(pk.calc.tlast(conc, time, options = blq_last), 24)
  expect_equal(pk.calc.clast.obs(conc, time, options = blq_last), 0.5)
  conc_na <- replace(conc, 8, NA)
  expect_equal(pk.calc.tlast(conc_na, time, options = list(conc.na = 0.5)), 24)
  expect_equal(pk.calc.clast.obs(conc_na, time, options = list(conc.na = 0.5)), 0.5)
  # The default options keep a BLQ value after Tlast as 0 and drop a missing one
  expect_equal(pk.calc.tlast(conc, time), 12)
  expect_equal(pk.calc.clast.obs(conc, time), 1.6)
  expect_equal(pk.calc.tlast(conc_na, time), 12)
  expect_equal(pk.calc.clast.obs(conc_na, time), 1.6)
  # With check = FALSE, the concentrations are used as given
  expect_equal(pk.calc.tlast(conc, time, check = FALSE, options = blq_last), 12)
  expect_equal(pk.calc.clast.obs(conc, time, check = FALSE, options = blq_last), 1.6)
  # Every value BLQ and replaced:  the last replaced value is Tlast and Clast
  expect_equal(pk.calc.tlast(c(0, 0, 0), 0:2, options = list(conc.blq = 0.5)), 2)
  expect_equal(pk.calc.clast.obs(c(0, 0, 0), 0:2, options = list(conc.blq = 0.5)), 0.5)
  # Every value missing and dropped:  no measurement is left
  expect_warning(
    tlast_all_na <- pk.calc.tlast(c(NA, NA), 0:1, options = list(conc.na = "drop")),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(tlast_all_na, structure(NA, exclude = "All concentrations are missing"))
  expect_warning(
    clast_all_na <- pk.calc.clast.obs(c(NA, NA), 0:1, options = list(conc.na = "drop")),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(clast_all_na, structure(NA_real_, exclude = "All concentrations are missing"))
})

test_that("pk.calc.clast.obs", {
  # Ensure that it handles BLQ (0) values correctly
  c1 <- c(0, 1, 2, 0)
  t1 <- c(0, 1, 2, 3)
  expect_equal(pk.calc.clast.obs(c1, t1), 2)

  # Ensure that it handles all ALQ values correctly
  c1 <- c(0, 1, 2, 3)
  t1 <- c(0, 1, 2, 3)
  expect_equal(pk.calc.clast.obs(c1, t1), 3)

  # Ensure that it handles NA values correctly
  c1 <- c(0, 1, 2, NA)
  t1 <- c(0, 1, 2, 3)
  expect_equal(pk.calc.clast.obs(c1, t1), 2)

  c1 <- c(0, 1, NA, 3)
  t1 <- c(0, 1, 2, 3)
  expect_equal(pk.calc.clast.obs(c1, t1), 3)

  c1 <- c(NA, NA, NA, NA)
  t1 <- c(0, 1, 2, 3)
  expect_warning(
    v1 <- pk.calc.clast.obs(c1, t1),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(v1, structure(NA_real_, exclude = "All concentrations are missing"))

  c1 <- rep(0, 4)
  t1 <- c(0, 1, 2, 3)
  expect_equal(pk.calc.clast.obs(c1, t1), 0)
})

test_that("pk.calc.thalf.eff", {
  # No input gives equivalent no output
  expect_equal(
    pk.calc.thalf.eff(numeric()),
    numeric()
  )

  # NA input gives equivalent NA output
  expect_equal(
    pk.calc.thalf.eff(NA),
    NA_real_
  )

  # Numbers mixed with NA give appropriate output
  d1 <- c(0, 1, NA, 3)
  r1 <- log(2)*d1
  expect_equal(pk.calc.thalf.eff(d1),
               r1)
})

test_that("pk.calc.kel", {
  # No input gives equivalent no output
  expect_equal(
    pk.calc.kel(numeric()),
    numeric()
  )

  # NA input gives equivalent NA output
  expect_equal(
    pk.calc.kel(NA),
    NA_real_
  )

  # Numbers mixed with NA give appropriate output
  d1 <- c(0, 1, NA, 3)
  r1 <- 1/d1
  expect_equal(pk.calc.kel(d1), r1)
})

test_that("pk.calc.cl", {
  # Ensure that dose and auc are required
  expect_error(pk.calc.cl(auc=NA),
               info="dose is required for clearance calculation")
  expect_error(pk.calc.cl(dose=NA),
               info="auc is required for clearance calculation")

  expect_equal(pk.calc.cl(dose=10, auc=100), 0.1,
               info="Normal clearance calculation works")
  expect_equal(pk.calc.cl(dose=c(10, 10, 10), auc=c(10, NA, 100)),
               c(1, NA, 0.1),
               info="Vectors for both dose and auc give vectors for clearance (with NAs)")
  expect_equal(pk.calc.cl(dose=c(50, 50), auc=100),
               1,
               info="Vector for dose and scalar for auc scalar output with the sum of doses")
  expect_equal(pk.calc.cl(dose=c(50, 50), auc=c(NA, 100)),
               c(NA_real_, 0.5),
               info="NA generation works with NA, including for a vector")
  expect_equal(pk.calc.cl(dose=c(50, 50), auc=c(0, 100)),
               c(NA_real_, 0.5),
               info="NA generation works with zero, including for a vector")

  # Equal-length vectors with NAs, single point, and empty pairs
  expect_identical(pk.calc.cl(numeric(0), numeric(0)), numeric(0))
  expect_equal(
    pk.calc.cl(dose = c(100, NA_real_, 50), auc = c(20, 10, 0)),
    c(5, NA_real_, NA_real_)
  )
  expect_equal(
    pk.calc.cl(dose = NA_real_, auc = 10),
    structure(NA_real_, exclude = "Dose is missing")
  )
  expect_equal(
    pk.calc.cl(dose = c(50, NA_real_), auc = 10),
    structure(NA_real_, exclude = "Dose is missing")
  )
  expect_equal(
    pk.calc.cl(dose = c(50, 50), auc = 0),
    structure(NA_real_, exclude = "AUC is zero or negative")
  )

  # Length mismatches error before arithmetic without summing or recycling
  expect_no_warning(
    expect_error(
      pk.calc.cl(dose = 10, auc = c(100, 200)),
      class = "pknca_error_cl_length",
      regexp = "dose and auc must be the same length unless auc has length 1 \\(dose: 1, auc: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cl(dose = c(10, 20), auc = c(100, 200, 300)),
      class = "pknca_error_cl_length",
      regexp = "dose and auc must be the same length unless auc has length 1 \\(dose: 2, auc: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cl(dose = c(10, 20), auc = c(100, 200, 300, 400)),
      class = "pknca_error_cl_length",
      regexp = "dose and auc must be the same length unless auc has length 1 \\(dose: 2, auc: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cl(dose = numeric(0), auc = c(100, 200)),
      class = "pknca_error_cl_length",
      regexp = "dose and auc must be the same length unless auc has length 1 \\(dose: 0, auc: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cl(dose = 10, auc = numeric(0)),
      class = "pknca_error_cl_length",
      regexp = "dose and auc must be the same length unless auc has length 1 \\(dose: 1, auc: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cl(dose = c(10, 20), auc = numeric(0)),
      class = "pknca_error_cl_length",
      regexp = "dose and auc must be the same length unless auc has length 1 \\(dose: 2, auc: 0\\)\\."
    )
  )
})

test_that("pk.calc.f", {
  expect_equal(pk.calc.f(1, 1, 1, 2), 2,
               info="Standard bioavailability calculation")
  expect_equal(pk.calc.f(NA, 1, 1, 1), structure(NA_real_, exclude = "Dose is missing"),
               info="NA handling per parameter in bioavailability (1)")
  expect_equal(pk.calc.f(1, NA, 1, 1), NA_real_,
               info="NA handling per parameter in bioavailability (2)")
  expect_equal(pk.calc.f(1, 1, NA, 1), structure(NA_real_, exclude = "Dose is missing"),
               info="NA handling per parameter in bioavailability (3)")
  expect_equal(pk.calc.f(1, 1, 1, NA), NA_real_,
               info="NA handling per parameter in bioavailability (4)")
  expect_equal(pk.calc.f(0, 1, 1, 1), structure(NA_real_, exclude = "Dose is zero or negative"),
               info="Zero handling per parameter in bioavailability (1)")
  expect_equal(pk.calc.f(1, 0, 1, 1), structure(NA_real_, exclude = "AUC is zero or negative"),
               info="Zero handling per parameter in bioavailability (2)")
  expect_equal(pk.calc.f(1, 1, 0, 1), structure(NA_real_, exclude = "Dose is zero or negative"),
               info="Zero handling per parameter in bioavailability (3)")
  expect_equal(pk.calc.f(1, 1, 1, 0), 0,
               info="Zero handling per parameter in bioavailability (4)")
})

test_that("pk.calc.aucpext", {
  expect_equal(pk.calc.aucpext(1, 2), 50)
  expect_equal(pk.calc.aucpext(1.8, 2), 10)
  expect_warning(v1 <- pk.calc.aucpext(2, 1),
                 regexp="aucpext is typically only calculated when aucinf is greater than auclast.")
  expect_equal(v1, -100)
  expect_warning(expect_warning(
    v2 <- pk.calc.aucpext(auclast=0, aucinf=0),
    class = "pknca_warning_aucpext_aucinf_le_auclast"),
    class = "pknca_warning_aucpext_aucinf_auclast_positive"
  )
  expect_equal(v2, structure(NA_real_, exclude = "AUCinf is zero"),
               info="aucinf<=0 gives NA_real_ (not infinity)")
  expect_equal(pk.calc.aucpext(NA, NA),
               NA_real_,
               info="Percent extrapolated is NA when both inputs are NA.")
  expect_equal(pk.calc.aucpext(NA, 1),
               NA_real_,
               info="Percent extrapolated is NA when input auclast is NA.")
  expect_equal(pk.calc.aucpext(1, NA),
               NA_real_,
               info="Percent extrapolated is NA when input aucinf is NA.")
  expect_error(pk.calc.aucpext(1:2, 1:3),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 2, aucinf: 3\\)\\.",
               info = "aucpext input length checks require equal lengths.")
  expect_error(pk.calc.aucpext(1:3, 1:2),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 3, aucinf: 2\\)\\.")
  expect_error(pk.calc.aucpext(c(1, 2), 4),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 2, aucinf: 1\\)\\.")
  expect_error(pk.calc.aucpext(1, c(2, 4)),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 1, aucinf: 2\\)\\.")
  expect_error(pk.calc.aucpext(numeric(0), 1:2),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 0, aucinf: 2\\)\\.")
  expect_error(pk.calc.aucpext(1:2, numeric(0)),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 2, aucinf: 0\\)\\.")
  expect_error(pk.calc.aucpext(numeric(0), 4),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 0, aucinf: 1\\)\\.")
  expect_error(pk.calc.aucpext(1, numeric(0)),
               class = "pknca_error_auclast_aucinf_length",
               regexp = "auclast and aucinf must be the same length \\(auclast: 1, aucinf: 0\\)\\.")
  expect_equal(pk.calc.aucpext(c(1, 2), c(4, 4)),
               c(75, 50),
               info = "Percent extrapolated works with equal-length vectors.")
  expect_equal(pk.calc.aucpext(c(1, 2, NA), c(4, 4, 4)),
               c(75, 50, NA_real_),
               info = "Percent extrapolated handles NA in equal-length vectors.")
  expect_equal(pk.calc.aucpext(c(1, 1), c(2, NA)),
               c(50, NA_real_),
               info = "Percent extrapolated works with vector/vector input.")
  expect_warning(
    v3 <- pk.calc.aucpext(c(1, 4), c(2, 2)),
    class = "pknca_warning_aucpext_aucinf_le_auclast"
  )
  expect_equal(v3, c(50, -100))
  expect_warning(expect_warning(
    v4 <- pk.calc.aucpext(c(1, 1), c(2, 0)),
    class = "pknca_warning_aucpext_aucinf_le_auclast"),
    class = "pknca_warning_aucpext_aucinf_auclast_positive"
  )
  expect_equal(v4, c(50, NA_real_))
  expect_warning(expect_warning(
    v5 <- pk.calc.aucpext(c(1, 2), c(0, 0)),
    class = "pknca_warning_aucpext_aucinf_le_auclast"),
    class = "pknca_warning_aucpext_aucinf_auclast_positive"
  )
  expect_equal(v5, c(NA_real_, NA_real_))
  # Degenerate empty inputs
  expect_equal(pk.calc.aucpext(numeric(0), numeric(0)), numeric(0))
})

test_that("pk.calc.mrt", {
  expect_equal(pk.calc.mrt(auc=1, aumc=2),
               2,
               info="MRT is calculated correctly")
})

test_that("pk.calc.mrt.iv", {
  expect_equal(pk.calc.mrt.iv(auc=1, aumc=2, duration.dose=1),
               1.5,
               info="MRT.iv is calculated correctly")
  expect_equal(pk.calc.mrt.iv(auc=1, aumc=2, duration.dose=0),
               2,
               info="MRT.iv is calculated correctly when duration is 0")
  expect_equal(pk.calc.mrt.iv(auc=1, aumc=2, duration.dose=NA),
               structure(NA_real_, exclude = "A dose time or duration is missing"),
               info="MRT.iv is calculated correctly when duration is missing")
  expect_equal(pk.calc.mrt.iv(auc=0, aumc=2, duration.dose=NA),
               structure(NA_real_, exclude = "A dose time or duration is missing; AUC is zero or negative"),
               info="MRT.iv is calculated correctly when auc is zero")
})

test_that("pk.calc.mrt.iv uses the dose-weighted mean input time for several doses (#694)", {
  # Two constant-rate segments: 10 mg over 1 h from time 0, then 10 mg over 2 h
  # from time 1.  MIT = (10*0.5 + 10*(1 + 1))/20 = 1.25
  expect_equal(
    pk.calc.mrt.iv(
      auc=1, aumc=6.2428, duration.dose=c(1, 2), dose=c(10, 10), time.dose=c(0, 1)
    ),
    6.2428 - 1.25
  )
  expect_length(
    pk.calc.mrt.iv(auc=1, aumc=2, duration.dose=c(1, 2), dose=c(10, 10), time.dose=c(0, 1)),
    1
  )
  # Unequal doses weight the input times
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=5, duration.dose=c(1, 2), dose=c(30, 10), time.dose=c(0, 1)),
    5 - (30*0.5 + 10*2)/40
  )
  # A single infusion at the interval start is unchanged, whatever the dose
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=2, duration.dose=4, dose=100, time.dose=0),
    pk.calc.mrt.iv(auc=1, aumc=2, duration.dose=4)
  )
  expect_equal(pk.calc.mrt.iv(auc=1, aumc=2, duration.dose=4, dose=NA_real_, time.dose=0), 0)
  # A single infusion that starts after the interval start
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=2, dose=10, time.dose=3),
    6 - (3 + 1)
  )
  # A bolus contributes its dose time; a bolus plus an infusion
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=0, dose=10, time.dose=0.5),
    6 - 0.5
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(0, 2), dose=c(10, 10), time.dose=c(0, 2)),
    6 - 1.5
  )
})

test_that("pk.calc.mrt.iv returns NA when the mean input time is unknown for several doses", {
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, NA), dose=c(10, 10), time.dose=c(0, 1)),
    structure(NA_real_, exclude = "A dose time or duration is missing")
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, NA), time.dose=c(0, 1)),
    structure(NA_real_, exclude = "A dose amount is missing, or the doses sum to zero")
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(0, 0), time.dose=c(0, 1)),
    structure(NA_real_, exclude = "A dose amount is missing, or the doses sum to zero")
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, 10), time.dose=c(0, NA)),
    structure(NA_real_, exclude = "A dose time or duration is missing"),
    info="a missing dose time with several doses gives NA"
  )
  expect_equal(
    pk.calc.mrt.iv(auc=0, aumc=6, duration.dose=c(1, 2), dose=c(10, 10), time.dose=c(0, 1)),
    structure(NA_real_, exclude = "AUC is zero or negative")
  )
  # The weights are not guessed: with one dose missing, the result is NA rather than
  # the equal-weight value
  equal_weight <- 6 - mean(c(0 + 1/2, 1 + 2/2))
  expect_false(isTRUE(all.equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, NA), time.dose=c(0, 1)),
    equal_weight
  )))
  # A single dose row does not use dose, so a missing dose is fine
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=2, dose=NA_real_, time.dose=3),
    6 - (3 + 2/2)
  )
  # A single dose with a missing time or duration is NA
  expect_equal(pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=2, dose=10, time.dose=NA_real_), structure(NA_real_, exclude = "A dose time or duration is missing"))
  expect_equal(pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=NA_real_, dose=10, time.dose=0), structure(NA_real_, exclude = "A dose time or duration is missing"))
})

test_that("pk.calc.mrt.md.iv returns NA when the mean input time is unknown for several doses", {
  args <- list(auctau=10, aumctau=40, aucinf=12, tau=12)
  expect_equal(
    do.call(pk.calc.mrt.md.iv, c(args, list(duration.dose=c(1, NA), dose=c(10, 10), time.dose=c(0, 1)))),
    structure(NA_real_, exclude = "A dose time or duration is missing")
  )
  expect_equal(
    do.call(pk.calc.mrt.md.iv, c(args, list(duration.dose=c(1, 2), dose=c(10, NA), time.dose=c(0, 1)))),
    structure(NA_real_, exclude = "A dose amount is missing, or the doses sum to zero")
  )
  expect_equal(
    do.call(pk.calc.mrt.md.iv, c(args, list(duration.dose=c(1, 2), dose=c(0, 0), time.dose=c(0, 1)))),
    structure(NA_real_, exclude = "A dose amount is missing, or the doses sum to zero")
  )
  expect_equal(
    do.call(pk.calc.mrt.md.iv, c(args, list(duration.dose=c(1, 2), dose=c(10, 10), time.dose=c(0, NA)))),
    structure(NA_real_, exclude = "A dose time or duration is missing")
  )
  # A single dose row does not use dose
  expect_equal(
    do.call(pk.calc.mrt.md.iv, c(args, list(duration.dose=2, dose=NA_real_, time.dose=0))),
    40/10 + 12*(12 - 10)/10 - 1
  )
})

test_that("pk.calc.mrt.iv requires one result and consistent dose inputs (#694)", {
  # dose is required to weight more than one dose
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2)),
    regexp="Assertion on 'dose' failed"
  )
  # time.dose is not recycled; mismatched dose vectors error with a classed error
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, 10), time.dose=0:2),
    class = "pknca_error_mrt_dose_length",
    regexp = "duration\\.dose: 2, time\\.dose: 3, dose: 2"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(0, 2), dose=c(10, 10), time.dose=0),
    class = "pknca_error_mrt_dose_length",
    regexp = "duration\\.dose: 2, time\\.dose: 1, dose: 2"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, 10, 10), time.dose=c(0, 1)),
    class = "pknca_error_mrt_dose_length",
    regexp = "duration\\.dose: 2, time\\.dose: 2, dose: 3"
  )
  # A single dose or duration.dose is recycled to the number of doses
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(0, 2), dose=10, time.dose=c(0, 2)),
    4.5
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=1, dose=c(10, 30), time.dose=c(0, 2)),
    6 - (10 * 0.5 + 30 * 2.5) / 40
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=1, dose=10, time.dose=c(0, 2)),
    4.5
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=10),
    6 - 0.75
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=2, dose=c(10, 20)),
    5
  )
  # Empty dose schedule with scalar duration.dose / dose gives NA with reason
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=1, dose=10, time.dose=numeric(0)),
    structure(NA_real_, exclude = "No dose in the interval")
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=1, time.dose=numeric(0)),
    structure(NA_real_, exclude = "No dose in the interval")
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=numeric(0), dose=10),
    structure(NA_real_, exclude = "No dose in the interval")
  )
  expect_equal(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=numeric(0)),
    structure(NA_real_, exclude = "No dose in the interval")
  )
  # Empty input paired with mismatched vector or scalar time.dose errors
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=10, time.dose=numeric(0)),
    class = "pknca_error_mrt_dose_length"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=numeric(0), dose=10, time.dose=0),
    class = "pknca_error_mrt_dose_length"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=1, dose=numeric(0), time.dose=c(0, 2)),
    class = "pknca_error_mrt_dose_length"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=1, dose=numeric(0), time.dose=0),
    class = "pknca_error_mrt_dose_length"
  )
  # Other invalid dose inputs
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, -10), time.dose=c(0, 1)),
    regexp="Assertion on 'dose' failed"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, -2), dose=c(10, 10), time.dose=c(0, 1)),
    regexp="Assertion on 'duration.dose' failed"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, 10), time.dose=c("0", "1")),
    regexp="Assertion on 'time.dose' failed"
  )
  expect_error(
    pk.calc.mrt.iv(auc=1, aumc=6, duration.dose=c(1, 2), dose=c(10, 10), time.dose=c(0, Inf)),
    regexp="Assertion on 'time.dose' failed"
  )
  # More than one (or zero) AUC/AUMC errors before arithmetic with no warning
  expect_no_warning(
    expect_error(
      pk.calc.mrt(auc = c(1, 2), aumc = c(2, 4, 6)),
      class = "pknca_error_mrt_not_scalar",
      regexp = "Assertion on 'auc' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt(auc = NA_real_, aumc = numeric(0)),
      class = "pknca_error_mrt_not_scalar",
      regexp = "Assertion on 'aumc' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt(auc = numeric(0), aumc = numeric(0)),
      class = "pknca_error_mrt_not_scalar",
      regexp = "Assertion on 'auc' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.iv(auc=c(1, 2), aumc=c(2, 4), duration.dose=1),
      class="pknca_error_mrt_not_scalar",
      regexp = "Assertion on 'auc' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.iv(auc=c(1, 2), aumc=c(2, 4, 6), duration.dose=1),
      class="pknca_error_mrt_not_scalar",
      regexp = "Assertion on 'auc' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.md(auctau = c(1, 2), aumctau = c(2, 4, 6), aucinf = 1.5, tau = 24),
      class = "pknca_error_mrt_md_not_scalar",
      regexp = "Assertion on 'auctau' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.md(auctau = NA_real_, aumctau = numeric(0), aucinf = 1.5, tau = 24),
      class = "pknca_error_mrt_md_not_scalar",
      regexp = "Assertion on 'aumctau' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.md(auctau = 1, aumctau = 2, aucinf = c(1.5, 3), tau = 24),
      class = "pknca_error_mrt_md_not_scalar",
      regexp = "Assertion on 'aucinf' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.md(auctau = 1, aumctau = 2, aucinf = 1.5, tau = c(12, 24)),
      class = "pknca_error_mrt_md_not_scalar",
      regexp = "Assertion on 'tau' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.md(
        auctau = 1, aumctau = 2, aucinf = 1.5, tau = 24,
        start = c(0, 24), end = c(24, 48)
      ),
      class = "pknca_error_mrt_md_not_scalar",
      regexp = "Assertion on 'start' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.md(
        auctau = 1, aumctau = 2, aucinf = 1.5, tau = 24,
        start = 0, end = c(24, 48)
      ),
      class = "pknca_error_mrt_md_not_scalar",
      regexp = "Assertion on 'end' failed: Must have length 1"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.mrt.md.iv(
        auctau=c(1, 2), aumctau=c(2, 4), aucinf=c(1.5, 3), tau=24, duration.dose=1
      ),
      class="pknca_error_mrt_md_not_scalar"
    )
  )
  # pk.calc.mrt.md.iv recycles scalar duration.dose and dose and checks mismatches
  expect_equal(
    pk.calc.mrt.md.iv(
      auctau = 10, aumctau = 40, aucinf = 12, tau = 12,
      duration.dose = 1, dose = 10, time.dose = c(0, 2)
    ),
    40 / 10 + 12 * (12 - 10) / 10 - 1.5
  )
  expect_error(
    pk.calc.mrt.md.iv(
      auctau = 10, aumctau = 40, aucinf = 12, tau = 12,
      duration.dose = c(1, 2, 3), dose = c(10, 10), time.dose = c(0, 2)
    ),
    class = "pknca_error_mrt_dose_length"
  )
  # Direct tests of pk_mean_input_time()
  expect_equal(pk_mean_input_time(dose = 10, time.dose = c(0, 4), duration.dose = 2), 3)
  expect_equal(pk_mean_input_time(dose = c(10, 30), time.dose = c(0, 4), duration.dose = 2), 4)
  expect_equal(
    pk_mean_input_time(dose = 10, time.dose = numeric(0), duration.dose = 2),
    structure(NA_real_, exclude = "No dose in the interval")
  )
  expect_error(
    pk_mean_input_time(dose = c(10, 20), time.dose = numeric(0), duration.dose = 2),
    class = "pknca_error_mrt_dose_length"
  )
})

test_that("pk.calc.mrt.md", {
  expect_equal(pk.calc.mrt.md(1, 2, 1.5, 24), 2 + 24*0.5)
  expect_equal(
    pk.calc.mrt.md(auctau = 10, aumctau = 41.80, aucinf = 15.82, tau = 10),
    10,
    tolerance = 0.01
  )
  # The interval must be one dosing interval long
  expect_equal(
    pk.calc.mrt.md(1, 2, 1.5, 24, start = 48, end = 72),
    2 + 24*0.5
  )
  expect_equal(
    pk.calc.mrt.md(1, 2, 1.5, 24, start = 48, end = 60),
    structure(
      NA_real_,
      exclude = "The interval is not one dosing interval (end - start must equal tau)"
    )
  )
  expect_equal(
    pk.calc.mrt.md(1, 2, 1.5, 24, start = 48, end = NA_real_),
    structure(
      NA_real_,
      exclude = "The interval is not one dosing interval (end - start must equal tau)"
    )
  )
  expect_equal(
    pk.calc.mrt.md(0, 2, 1.5, 24),
    structure(NA_real_, exclude = "AUC is zero or negative"),
    info = "auctau <= 0 becomes NA (not Inf)"
  )
  expect_equal(
    pk.calc.mrt.md(NA_real_, 2, 1.5, 24),
    NA_real_,
    info = "missing auctau stays NA without overwriting its reason"
  )
  expect_equal(
    pk.calc.mrt.md(1, 2, 1.5, NA_real_),
    structure(NA_real_, exclude = "The dosing interval (tau) is not known")
  )
  expect_error(
    pk.calc.mrt.md(numeric(0), numeric(0), numeric(0), 24),
    class = "pknca_error_mrt_md_not_scalar"
  )
})

ss_bolus_conc <- function(t, dose = 1, k = 0.1, tau = 10) {
  dose * exp(-k * t) / (1 - exp(-k * tau))
}

ss_bolus_t_conc <- function(t, dose = 1, k = 0.1, tau = 10) {
  t * ss_bolus_conc(t, dose = dose, k = k, tau = tau)
}

test_that("multiple-dose MRT and Vss use the interval AUC/AUMC basis when tlast < tau", {
  # Steady-state one-compartment IV bolus: k = 0.1, tau = 10, D = 1 (true MRT = 10, Vss = 1)
  k <- 0.1
  tau <- 10
  dose <- 1
  auctau_exact <- stats::integrate(ss_bolus_conc, lower = 0, upper = tau, dose = dose, k = k, tau = tau)$value
  aumctau_exact <- stats::integrate(ss_bolus_t_conc, lower = 0, upper = tau, dose = dose, k = k, tau = tau)$value
  aucinf_ss_exact <- auctau_exact + ss_bolus_conc(tau, dose = dose, k = k, tau = tau) / k
  expect_equal(
    pk.calc.mrt.md(auctau_exact, aumctau_exact, aucinf_ss_exact, tau),
    10,
    tolerance = 1e-10
  )

  o_dose <- PKNCAdose(
    data.frame(ID = 1, time = 0, dose = dose),
    dose ~ time | ID,
    route = "intravascular",
    duration = 0
  )
  iv_obs <- data.frame(
    start = 0, end = tau, tau = tau,
    aucint.inf.obs = TRUE, aumcint.inf.obs = TRUE,
    mrt.md.inf.obs = TRUE, vss.md.inf.obs = TRUE,
    mrt.ivmd.inf.obs = TRUE, vss.ivmd.inf.obs = TRUE
  )
  iv_pred <- data.frame(
    start = 0, end = tau, tau = tau,
    aucint.inf.pred = TRUE, aumcint.inf.pred = TRUE,
    mrt.md.inf.pred = TRUE, vss.md.inf.pred = TRUE,
    mrt.ivmd.inf.pred = TRUE, vss.ivmd.inf.pred = TRUE
  )

  # Sample at tau (tlast = 10)
  times_full <- seq(0, 10, by = 0.5)
  co_full <- PKNCAconc(
    data.frame(ID = 1, time = times_full, conc = ss_bolus_conc(times_full, dose, k, tau)),
    conc ~ time | ID
  )
  res_full_obs <- as.data.frame(pk.nca(PKNCAdata(
    co_full, o_dose, intervals = iv_obs, options = list(auc.method = "linear")
  )))
  vals_full_obs <- stats::setNames(res_full_obs$PPORRES, res_full_obs$PPTESTCD)
  expect_equal(vals_full_obs[["aucint.inf.obs"]], auctau_exact, tolerance = 0.02)
  expect_equal(vals_full_obs[["aumcint.inf.obs"]], aumctau_exact, tolerance = 0.05)
  expect_equal(vals_full_obs[["mrt.md.inf.obs"]], 10, tolerance = 0.02)
  expect_equal(vals_full_obs[["vss.md.inf.obs"]], 1, tolerance = 0.02)
  expect_equal(vals_full_obs[["mrt.ivmd.inf.obs"]], 10, tolerance = 0.02)
  expect_equal(vals_full_obs[["vss.ivmd.inf.obs"]], 1, tolerance = 0.02)

  # Last sample at 8 h (tlast = 8 < tau = 10)
  times_trunc <- seq(0, 8, by = 0.5)
  co_trunc <- PKNCAconc(
    data.frame(ID = 1, time = times_trunc, conc = ss_bolus_conc(times_trunc, dose, k, tau)),
    conc ~ time | ID
  )
  res_trunc_obs <- as.data.frame(pk.nca(PKNCAdata(
    co_trunc, o_dose, intervals = iv_obs, options = list(auc.method = "linear")
  )))
  vals_trunc_obs <- stats::setNames(res_trunc_obs$PPORRES, res_trunc_obs$PPTESTCD)
  expect_equal(vals_trunc_obs[["aucint.inf.obs"]], auctau_exact, tolerance = 0.02)
  expect_equal(vals_trunc_obs[["aumcint.inf.obs"]], aumctau_exact, tolerance = 0.05)
  expect_equal(vals_trunc_obs[["mrt.md.inf.obs"]], 10, tolerance = 0.02)
  expect_equal(vals_trunc_obs[["vss.md.inf.obs"]], 1, tolerance = 0.02)
  expect_equal(vals_trunc_obs[["mrt.ivmd.inf.obs"]], 10, tolerance = 0.02)
  expect_equal(vals_trunc_obs[["vss.ivmd.inf.obs"]], 1, tolerance = 0.02)

  res_trunc_pred <- as.data.frame(pk.nca(PKNCAdata(
    co_trunc, o_dose, intervals = iv_pred, options = list(auc.method = "linear")
  )))
  vals_trunc_pred <- stats::setNames(res_trunc_pred$PPORRES, res_trunc_pred$PPTESTCD)
  expect_equal(vals_trunc_pred[["mrt.md.inf.pred"]], 10, tolerance = 0.02)
  expect_equal(vals_trunc_pred[["vss.md.inf.pred"]], 1, tolerance = 0.02)
  expect_equal(vals_trunc_pred[["mrt.ivmd.inf.pred"]], 10, tolerance = 0.02)
  expect_equal(vals_trunc_pred[["vss.ivmd.inf.pred"]], 1, tolerance = 0.02)

  # aucinf.obs less the interval AUC is the tail after tau
  expect_equal(
    vals_trunc_obs[["aucinf.obs"]] - vals_trunc_obs[["aucint.inf.obs"]],
    aucinf_ss_exact - auctau_exact,
    tolerance = 0.02
  )

  # An interval longer than tau is not one dosing interval
  times_long <- seq(0, 14, by = 0.5)
  co_long <- PKNCAconc(
    data.frame(ID = 1, time = times_long, conc = ss_bolus_conc(times_long, dose, k, tau)),
    conc ~ time | ID
  )
  iv_long <- iv_obs
  iv_long$end <- 14
  res_long <- as.data.frame(pk.nca(PKNCAdata(
    co_long, o_dose, intervals = iv_long, options = list(auc.method = "linear")
  )))
  for (current in c("mrt.md.inf.obs", "vss.md.inf.obs", "mrt.ivmd.inf.obs", "vss.ivmd.inf.obs")) {
    expect_equal(res_long$PPORRES[res_long$PPTESTCD == current], NA_real_, info = current)
    expect_equal(
      res_long$exclude[res_long$PPTESTCD == current],
      "The interval is not one dosing interval (end - start must equal tau)",
      info = current
    )
  }
})

test_that("multiple-dose MRT and Vss registry entries depend on interval AUCs", {
  ic <- get.interval.cols()
  for (p in c("mrt.md.inf.obs", "mrt.ivmd.inf.obs")) {
    expect_setequal(
      ic[[p]]$depends,
      c("aucint.inf.obs", "aumcint.inf.obs", "aucinf.obs")
    )
    expect_false(any(c("auclast", "aumclast") %in% ic[[p]]$depends))
    expect_equal(
      ic[[p]]$formalsmap,
      list(
        auctau = "aucint.inf.obs",
        aumctau = "aumcint.inf.obs",
        aucinf = "aucinf.obs"
      )
    )
  }
  for (p in c("mrt.md.inf.pred", "mrt.ivmd.inf.pred")) {
    expect_setequal(
      ic[[p]]$depends,
      c("aucint.inf.pred", "aumcint.inf.pred", "aucinf.pred")
    )
    expect_false(any(c("auclast", "aumclast") %in% ic[[p]]$depends))
  }
  expect_setequal(ic[["vss.md.inf.obs"]]$depends, c("cl.int.inf.obs", "mrt.md.inf.obs"))
  expect_setequal(ic[["vss.md.inf.pred"]]$depends, c("cl.int.inf.pred", "mrt.md.inf.pred"))
  expect_setequal(ic[["vss.ivmd.inf.obs"]]$depends, c("cl.int.inf.obs", "mrt.ivmd.inf.obs"))
  expect_setequal(ic[["vss.ivmd.inf.pred"]]$depends, c("cl.int.inf.pred", "mrt.ivmd.inf.pred"))
  expect_false("cl.last" %in% ic[["vss.md.inf.obs"]]$depends)
  # IV MRT/Vss carry iv_bolus overrides on the C0-back-extrapolated basis
  expect_equal(
    ic[["mrt.ivmd.inf.obs"]]$by_route$iv_bolus,
    list(
      formalsmap = list(
        auctau = "aucivint.inf.obs",
        aumctau = "aumcivint.inf.obs",
        aucinf = "aucivinf.obs"
      ),
      depends = c("aucivint.inf.obs", "aumcivint.inf.obs", "aucivinf.obs")
    )
  )
  expect_equal(
    ic[["mrt.ivmd.inf.pred"]]$by_route$iv_bolus,
    list(
      formalsmap = list(
        auctau = "aucivint.inf.pred",
        aumctau = "aumcivint.inf.pred",
        aucinf = "aucivinf.pred"
      ),
      depends = c("aucivint.inf.pred", "aumcivint.inf.pred", "aucivinf.pred")
    )
  )
  expect_equal(
    ic[["vss.ivmd.inf.obs"]]$by_route$iv_bolus,
    list(
      formalsmap = list(cl = "cl.ivint.inf.obs", mrt = "mrt.ivmd.inf.obs"),
      depends = c("cl.ivint.inf.obs", "mrt.ivmd.inf.obs")
    )
  )
  expect_equal(
    ic[["vss.ivmd.inf.pred"]]$by_route$iv_bolus,
    list(
      formalsmap = list(cl = "cl.ivint.inf.pred", mrt = "mrt.ivmd.inf.pred"),
      depends = c("cl.ivint.inf.pred", "mrt.ivmd.inf.pred")
    )
  )
  # Single-dose MRT family keeps plain defaults; IV forms override iv_bolus
  expect_setequal(ic[["mrt.inf.obs"]]$depends, c("aucinf.obs", "aumcinf.obs"))
  expect_setequal(ic[["mrt.last"]]$depends, c("auclast", "aumclast"))
  expect_setequal(ic[["mrt.iv.inf.obs"]]$depends, c("aucinf.obs", "aumcinf.obs"))
  expect_equal(
    ic[["mrt.iv.inf.obs"]]$by_route$iv_bolus,
    list(
      formalsmap = list(auc = "aucivinf.obs", aumc = "aumcivinf.obs"),
      depends = c("aucivinf.obs", "aumcivinf.obs")
    )
  )
  expect_equal(
    ic[["mrt.iv.inf.pred"]]$by_route$iv_bolus,
    list(
      formalsmap = list(auc = "aucivinf.pred", aumc = "aumcivinf.pred"),
      depends = c("aucivinf.pred", "aumcivinf.pred")
    )
  )
  expect_equal(
    ic[["mrt.iv.last"]]$by_route$iv_bolus,
    list(
      formalsmap = list(auc = "aucivlast", aumc = "aumcivlast"),
      depends = c("aucivlast", "aumcivlast")
    )
  )
  expect_equal(
    ic[["vss.iv.inf.obs"]]$by_route$iv_bolus,
    list(
      formalsmap = list(cl = "cl.iv.inf.obs", mrt = "mrt.iv.inf.obs"),
      depends = c("cl.iv.inf.obs", "mrt.iv.inf.obs")
    )
  )
  expect_equal(
    ic[["vss.iv.inf.pred"]]$by_route$iv_bolus,
    list(
      formalsmap = list(cl = "cl.iv.inf.pred", mrt = "mrt.iv.inf.pred"),
      depends = c("cl.iv.inf.pred", "mrt.iv.inf.pred")
    )
  )
  expect_equal(
    ic[["vss.iv.last"]]$by_route$iv_bolus,
    list(
      formalsmap = list(cl = "cl.iv.last", mrt = "mrt.iv.last"),
      depends = c("cl.iv.last", "mrt.iv.last")
    )
  )
})

test_that("pk.calc.mrt.md.iv", {
  expect_equal(pk.calc.mrt.md.iv(1, 2, 1.5, 24, duration.dose=4), 2 + 24*0.5 - 2)
  expect_equal(pk.calc.mrt.md.iv(1, 2, 1.5, 24, duration.dose=0),
               pk.calc.mrt.md(1, 2, 1.5, 24),
               info="a zero infusion duration is the same as the non-IV form")
  expect_equal(pk.calc.mrt.md.iv(0, 2, 1.5, 24, duration.dose=4), structure(NA_real_, exclude = "AUC is zero or negative"),
               info="auctau <= 0 becomes NA (not Inf)")
  expect_equal(pk.calc.mrt.md.iv(1, 2, 1.5, 24, duration.dose=NA), structure(NA_real_, exclude = "A dose time or duration is missing"),
               info="a missing infusion duration becomes NA")
})

test_that("pk.calc.mrt.md.iv uses the dose-weighted mean input time for several doses (#694)", {
  # The issue example: previously 5.9 and 5.4 (one value per duration)
  expect_equal(
    pk.calc.mrt.md.iv(
      auctau=10, aumctau=40, aucinf=12, tau=12,
      duration.dose=c(1, 2), dose=c(10, 10), time.dose=c(0, 1)
    ),
    40/10 + 12*(12 - 10)/10 - 1.25
  )
  # A single infusion at the interval start is unchanged
  expect_equal(
    pk.calc.mrt.md.iv(1, 2, 1.5, 24, duration.dose=4, dose=100, time.dose=0),
    pk.calc.mrt.md.iv(1, 2, 1.5, 24, duration.dose=4)
  )
  # Bolus plus infusion
  expect_equal(
    pk.calc.mrt.md.iv(
      1, 2, 1.5, 24, duration.dose=c(0, 2), dose=c(10, 10), time.dose=c(0, 2)
    ),
    2 + 24*0.5 - 1.5
  )
  expect_error(
    pk.calc.mrt.md.iv(1, 2, 1.5, 24, duration.dose=c(1, 2)),
    regexp="Assertion on 'dose' failed"
  )
  expect_error(
    pk.calc.mrt.md.iv(1, 2, 1.5, 24, duration.dose=c(1, 2), dose=c(10, 10), time.dose=0),
    class = "pknca_error_mrt_dose_length",
    regexp = "duration\\.dose: 2, time\\.dose: 1, dose: 2"
  )
})

test_that("pk.calc.vz", {
  # Ensure that cl and lambda.z are required
  expect_equal(pk.calc.vz(cl=NA, lambda.z=NA), NA_integer_)
  expect_error(pk.calc.vz(cl=NA),
               info="lambda.z required for Vz calculation")
  expect_error(pk.calc.vz(lambda.z=NA),
               info="CL required for Vz calculation")

  # Ensure that cl and lambda.z are the same length
  expect_no_warning(
    expect_error(
      pk.calc.vz(cl = 1:2, lambda.z = 1:3),
      class = "pknca_error_cl_lambdaz_length",
      regexp = "cl and lambda\\.z must be the same length \\(cl: 2, lambda\\.z: 3\\)\\.",
      info = "CL and lambda.z must be the same length (CL shorter)"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vz(cl = 1:3, lambda.z = 1:2),
      class = "pknca_error_cl_lambdaz_length",
      regexp = "cl and lambda\\.z must be the same length \\(cl: 3, lambda\\.z: 2\\)\\.",
      info = "CL and lambda.z must be the same length (lambda.z shorter)"
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vz(cl = 1:2, lambda.z = 1:4),
      class = "pknca_error_cl_lambdaz_length",
      regexp = "cl and lambda\\.z must be the same length \\(cl: 2, lambda\\.z: 4\\)\\."
    )
  )

  # Estimate a single Vz (with permutations to ensure the right math
  # is happening)
  expect_equal(pk.calc.vz(cl=1, lambda.z=1), 1,
               info="vz math test 1")
  expect_equal(pk.calc.vz(cl=1, lambda.z=2), 0.5,
               info="vz math test 2")
  expect_equal(pk.calc.vz(cl=2, lambda.z=1), 2,
               info="vz math test 3")
  expect_equal(pk.calc.vz(cl=2, lambda.z=2), 1,
               info="vz math test 4")

  # Ensure that NA can go into either position or both
  expect_equal(pk.calc.vz(cl=NA, lambda.z=1), NA_integer_,
               info="Vz with missing (NA) cl")
  expect_equal(pk.calc.vz(cl=1, lambda.z=NA), NA_integer_,
               info="Vz with missing (NA) lambda.z")
  expect_equal(pk.calc.vz(cl=NA, lambda.z=NA), NA_integer_,
               info="Vz with missing (NA) lambda.z and cl")

  # vectorized vz calculation works
  expect_equal(pk.calc.vz(cl=
                            c(1, 1, 1, 2, 2, 2, NA, NA, NA),
                          lambda.z=
                            c(1, 2, NA, 1, 2, NA, 1, 2, NA)),
               c(1, 0.5, NA, 2, 1, NA, NA, NA, NA),
               info="Vz with vector inputs including missing values for both parameters (cl and lambda.z)")
})

test_that("pk.calc.vss and its wrappers", {
  expect_equal(pk.calc.vss(1, 1), 1)
  expect_equal(pk.calc.vss(2, 1), 2)
  expect_equal(pk.calc.vss(1, 2), 2)
  expect_identical(pk.calc.vss(NA_real_, 2), NA_real_)
  expect_identical(pk.calc.vss(2, NA_real_), NA_real_)
  expect_equal(pk.calc.vss(c(2, 4, NA), c(3, 5, 2)), c(6, 20, NA_real_))
  expect_identical(pk.calc.vss(numeric(0), numeric(0)), numeric(0))

  # Length mismatches error before arithmetic without recycling or warning
  expect_no_warning(
    expect_error(
      pk.calc.vss(2, c(3, 4)),
      class = "pknca_error_vss_length",
      regexp = "cl and mrt must be the same length \\(cl: 1, mrt: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vss(c(2, 3), 4),
      class = "pknca_error_vss_length",
      regexp = "cl and mrt must be the same length \\(cl: 2, mrt: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vss(c(2, 3), c(4, 5, 6)),
      class = "pknca_error_vss_length",
      regexp = "cl and mrt must be the same length \\(cl: 2, mrt: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vss(c(2, 3), c(4, 5, 6, 7)),
      class = "pknca_error_vss_length",
      regexp = "cl and mrt must be the same length \\(cl: 2, mrt: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vss(numeric(0), 2),
      class = "pknca_error_vss_length",
      regexp = "cl and mrt must be the same length \\(cl: 0, mrt: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vss(2, numeric(0)),
      class = "pknca_error_vss_length",
      regexp = "cl and mrt must be the same length \\(cl: 1, mrt: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.vss(numeric(0), c(2, 3)),
      class = "pknca_error_vss_length",
      regexp = "cl and mrt must be the same length \\(cl: 0, mrt: 2\\)\\."
    )
  )
})

test_that("pk.calc.cav", {
  expect_equal(pk.calc.cav(2, 0, 1), 2)
  expect_equal(pk.calc.cav(NA, 0, 1), NA_real_)
  expect_equal(pk.calc.cav(2, 1, 1), structure(NA_real_, exclude = "The interval has zero duration"),
               info="If end == start, return NA_real_")
  expect_equal(
    pk.calc.cav(2, NA_real_, 1),
    structure(NA_real_, exclude = "The interval start or end is missing")
  )
  expect_equal(
    pk.calc.cav(2, 0, NA_real_),
    structure(NA_real_, exclude = "The interval start or end is missing")
  )

  # Equal-length vectors and scalar start/end recycling
  expect_equal(pk.calc.cav(c(10, 20), c(0, 4), c(5, 8)), c(2, 5))
  expect_equal(pk.calc.cav(c(10, 20), 0, 5), c(2, 4))
  expect_equal(pk.calc.cav(c(10, 20), c(0, 5), 5), c(2, NA_real_))
  expect_equal(pk.calc.cav(c(10, 20), 0, c(5, 10)), c(2, 2))
  res_vec_na <- pk.calc.cav(c(10, 20, 30), c(0, 5, NA_real_), c(5, 5, 10))
  expect_equal(res_vec_na, c(2, NA_real_, NA_real_))
  expect_null(attr(res_vec_na, "exclude"))

  # Empty auc with scalar or empty start/end gives numeric(0)
  expect_identical(pk.calc.cav(numeric(0), numeric(0), numeric(0)), numeric(0))
  expect_identical(pk.calc.cav(numeric(0), 0, 5), numeric(0))
  expect_identical(pk.calc.cav(numeric(0), 5, 5), numeric(0))
  expect_identical(pk.calc.cav(numeric(0), NA_real_, 5), numeric(0))

  # Scalar auc is never recycled and mismatched lengths error without warning
  expect_no_warning(
    expect_error(
      pk.calc.cav(10, c(0, 5), 5),
      class = "pknca_error_cav_length",
      regexp = "start and end must each be length 1 or the same length as auc \\(auc: 1, start: 2, end: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cav(10, 0, c(5, 10)),
      class = "pknca_error_cav_length",
      regexp = "start and end must each be length 1 or the same length as auc \\(auc: 1, start: 1, end: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cav(c(10, 20), c(0, 1, 2), 5),
      class = "pknca_error_cav_length",
      regexp = "start and end must each be length 1 or the same length as auc \\(auc: 2, start: 3, end: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cav(c(10, 20), 0, c(5, 10, 15, 20)),
      class = "pknca_error_cav_length",
      regexp = "start and end must each be length 1 or the same length as auc \\(auc: 2, start: 1, end: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cav(10, numeric(0), 5),
      class = "pknca_error_cav_length",
      regexp = "start and end must each be length 1 or the same length as auc \\(auc: 1, start: 0, end: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cav(10, 0, numeric(0)),
      class = "pknca_error_cav_length",
      regexp = "start and end must each be length 1 or the same length as auc \\(auc: 1, start: 1, end: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.cav(numeric(0), c(0, 5), 5),
      class = "pknca_error_cav_length",
      regexp = "start and end must each be length 1 or the same length as auc \\(auc: 0, start: 2, end: 1\\)\\."
    )
  )
})

test_that("every cav variant is its AUC divided by the interval duration", {
  # Every registered cav variant (other than the dose-normalized and deprecated
  # ones), so that a new variant is checked without editing this test
  all_cols <- get.interval.cols()
  not_dn <- grep("[.]dn$", names(all_cols), value = TRUE, invert = TRUE)
  cav_params <- setdiff(grep("^cav", not_dn, value = TRUE), names(parameter_renames()))
  expect_true(length(cav_params) >= 12)
  auc_of <- vapply(lapply(all_cols[cav_params], `[[`, "formalsmap"), `[[`, "", "auc")
  d_conc <- as.data.frame(datasets::Indometh)[datasets::Indometh$Subject == 1, ]
  d_dose <- data.frame(dose = 25, time = 0)
  intervals <- data.frame(start = 0, end = 8)
  intervals[, c(cav_params, unique(auc_of))] <- TRUE
  # One interval holding every variant mixes single-dose and interval AUCs
  expect_warning(
    o_data <-
      PKNCAdata(
        PKNCAconc(d_conc, conc ~ time),
        PKNCAdose(d_dose, dose ~ time, route = "intravascular"),
        intervals = intervals,
        impute = "start_conc0"
      ),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_warning(
    o_nca <- pk.nca(o_data),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  results <- as.data.frame(o_nca)
  value <- stats::setNames(results$PPORRES, results$PPTESTCD)
  for (p in cav_params) {
    expect_true(is.finite(value[[p]]), info = p)
    expect_equal(value[[p]], value[[auc_of[[p]]]] / 8, info = p)
  }
})

test_that("cav is deprecated in favor of cav.last, which gives the same value", {
  # Every deprecated name points at a registered replacement that is not
  # itself deprecated
  expect_equal(parameter_renames()[c("cav", "cav.dn")], c(cav = "cav.last", cav.dn = "cav.last.dn"))
  expect_true(all(parameter_renames() %in% names(get.interval.cols())))
  expect_true(all(names(parameter_renames()) %in% names(get.interval.cols())))

  d_conc <- data.frame(conc = c(0, 2, 4, 3, 1), time = c(0, 1, 2, 4, 8))
  o_conc <- PKNCAconc(d_conc, conc ~ time)
  o_dose <- PKNCAdose(data.frame(dose = 10, time = 0), dose ~ time)
  rlang::reset_warning_verbosity("pknca_deprecated_renamed_cav")
  expect_warning(
    o_data <-
      PKNCAdata(
        o_conc, o_dose,
        intervals = data.frame(start = 0, end = 8, cav = TRUE, cav.last = TRUE)
      ),
    regexp = "deprecated, and the old name keeps working.*cav -> cav[.]last",
    class = "pknca_warning_deprecated_parameter"
  )
  r <- as.data.frame(pk.nca(o_data))
  value <- stats::setNames(r$PPORRES, r$PPTESTCD)
  expect_equal(value[["cav.last"]], value[["auclast"]] / 8)
  expect_equal(value[["cav"]], value[["cav.last"]])

  # The new names are silent
  expect_no_warning(
    PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 8, cav.last = TRUE, cav.last.dn = TRUE)),
    class = "pknca_warning_deprecated_parameter"
  )
  # No context offers a deprecated name
  it <- pknca_interval_table(start = 0, end = 24, dosing = "single", route = "extravascular", tier = "all")
  expect_false(any(unlist(it[intersect(names(parameter_renames()), names(it))])))
  expect_true(any(it$cav.last))
})

test_that("pk.calc.ctrough", {
  expect_equal(pk.calc.ctrough(1:5, 0:4, 0), 1,
               info="Found and it's the first time")
  expect_equal(pk.calc.ctrough(1:5, 0:4, 1), 2,
               info="Found and it's not the first time")
  expect_equal(pk.calc.ctrough(1:5, 0:4, 1.5), structure(NA_real_, exclude = "No non-missing concentration at the end of the interval"),
               info="Not found")
  expect_error(
    pk.calc.ctrough(1:5, c(0, 0:3), 0),
    regexp = "Assertion on 'time' failed: Contains duplicated values, position 2."
  )
})

test_that("pk.calc.ptr", {
  expect_equal(pk.calc.ptr(cmax = 2, ctrough = 1), 2,
               info = "Confirm that the ratio goes the right way")
  expect_equal(pk.calc.ptr(2, 0), structure(NA_real_, exclude = "Ctrough is zero"),
               info = "Division by zero returns NA")
  expect_identical(pk.calc.ptr(NA_real_, 2), NA_real_)
  expect_identical(pk.calc.ptr(10, NA_real_), NA_real_)
  res_vec <- pk.calc.ptr(c(10, 20, NA, 5), c(2, 0, 2, NA))
  expect_equal(res_vec, c(5, NA_real_, NA_real_, NA_real_))
  expect_null(attr(res_vec, "exclude"))
  expect_identical(pk.calc.ptr(numeric(0), numeric(0)), numeric(0))

  # Length mismatches error before arithmetic without recycling or warning
  expect_no_warning(
    expect_error(
      pk.calc.ptr(10, c(2, 5)),
      class = "pknca_error_ptr_length",
      regexp = "cmax and ctrough must be the same length \\(cmax: 1, ctrough: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ptr(c(10, 20), 5),
      class = "pknca_error_ptr_length",
      regexp = "cmax and ctrough must be the same length \\(cmax: 2, ctrough: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ptr(c(10, 20), c(2, 4, 5)),
      class = "pknca_error_ptr_length",
      regexp = "cmax and ctrough must be the same length \\(cmax: 2, ctrough: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ptr(c(10, 20), c(2, 4, 5, 10)),
      class = "pknca_error_ptr_length",
      regexp = "cmax and ctrough must be the same length \\(cmax: 2, ctrough: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ptr(numeric(0), 0),
      class = "pknca_error_ptr_length",
      regexp = "cmax and ctrough must be the same length \\(cmax: 0, ctrough: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ptr(10, numeric(0)),
      class = "pknca_error_ptr_length",
      regexp = "cmax and ctrough must be the same length \\(cmax: 1, ctrough: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ptr(numeric(0), c(2, 5)),
      class = "pknca_error_ptr_length",
      regexp = "cmax and ctrough must be the same length \\(cmax: 0, ctrough: 2\\)\\."
    )
  )
})

test_that("pk.calc.tlag", {
  expect_equal(pk.calc.tlag(1:5, 0:4), 0,
               info="find the first point")
  expect_equal(pk.calc.tlag(c(0, 0, 0, 0, 1), 0:4), 3,
               info="find the next to last point")
  expect_equal(pk.calc.tlag(c(0, 0, 0, 0, 0), 0:4), structure(NA_real_, exclude = "Concentrations never increase"),
               info="No increase gives NA")
  expect_equal(pk.calc.tlag(5:1, 0:4), structure(NA_real_, exclude = "Concentrations never increase"),
               info="No increase gives NA")
})

test_that("pk.calc.tlag skips missing concentrations, as the other simple parameters do", {
  # At the start:  the first increase among the measured values is 40 to 80
  expect_equal(pk.calc.tlag(c(NA, 40, 80, 10), c(0, 2, 4, 8)), 2)
  # At the start with no increase among the measured values
  expect_equal(pk.calc.tlag(c(NA, 40, 20, 10), c(0, 2, 4, 8)), structure(NA_real_, exclude = "Concentrations never increase"))
  # In the middle:  10 and 5 are not an increase, 5 to 8 is
  expect_equal(pk.calc.tlag(c(10, NA, 5, 8), 0:3), 2)
  # At the end
  expect_equal(pk.calc.tlag(c(0, 5, 10, NA), 0:3), 0)
  # Between the last zero and the first increase:  the lag is the time of the
  # last measured zero
  expect_equal(pk.calc.tlag(c(0, NA, 5, 8), c(0, 1, 2, 4)), 0)
  # Everywhere, with a warning from the check, and without it
  expect_warning(
    value_all_missing <- pk.calc.tlag(c(NA_real_, NA_real_, NA_real_), 0:2),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(value_all_missing, structure(NA_real_, exclude = "All concentrations are missing"))
  expect_equal(pk.calc.tlag(c(NA_real_, NA_real_, NA_real_), 0:2, check = FALSE), structure(NA_real_, exclude = "All concentrations are missing"))
  # check = FALSE skips the assertions, not the missing values
  expect_equal(pk.calc.tlag(c(10, NA, 5, 8), 0:3, check = FALSE), 2)
})

# tlag from 0 to 8 of one profile with the conc.na option `conc_na`
tlag_test_nca <- function(conc, conc_na) {
  o_data <-
    PKNCAdata(
      PKNCAconc(data.frame(id = 1, time = c(0, 2, 4, 8), conc = conc), conc ~ time | id),
      PKNCAdose(data.frame(id = 1, time = 0, dose = 1), dose ~ time | id),
      intervals = data.frame(start = 0, end = 8, tlag = TRUE),
      options = list(conc.na = conc_na)
    )
  res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  res$PPORRES[res$PPTESTCD == "tlag"]
}

test_that("tlag in pk.nca with missing concentrations", {
  # The missing value is skipped at either conc.na, as for cmax
  for (conc_na in list("drop", 0)) {
    expect_equal(tlag_test_nca(c(NA, 40, 80, 10), conc_na), 2, info = as.character(conc_na))
    # No increase among the measured values:  NA, where the interval stopped
    # with "Please report a bug"
    expect_equal(tlag_test_nca(c(NA, 40, 20, 10), conc_na), NA_real_, info = as.character(conc_na))
  }
  # Every concentration missing:  NA, where the interval stopped with "Please
  # report a bug" (the data checks warn that every concentration is missing)
  expect_warning(
    value_all_missing <- tlag_test_nca(rep(NA_real_, 4), "drop"),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(value_all_missing, NA_real_)
})

test_that("pk.calc.deg.fluc", {
  expect_equal(pk.calc.deg.fluc(cmax = 100, cmin = 10, cav = 45), 200,
               info = "Degree of fluctuation math works")
  expect_equal(pk.calc.deg.fluc(cmax = 100, cmin = 10, cav = 0), structure(NA_real_, exclude = "Cav is zero"),
               info = "Degree of fluctuation returns NA when cav=0")
  expect_identical(pk.calc.deg.fluc(100, 10, NA_real_), NA_real_)
  expect_identical(pk.calc.deg.fluc(NA_real_, 10, 45), NA_real_)
  expect_identical(pk.calc.deg.fluc(100, NA_real_, 45), NA_real_)
  res_vec <- pk.calc.deg.fluc(
    cmax = c(100, 50, NA, 20),
    cmin = c(10, 10, 5, 10),
    cav = c(45, 0, 10, NA)
  )
  expect_equal(res_vec, c(200, NA_real_, NA_real_, NA_real_))
  expect_null(attr(res_vec, "exclude"))
  expect_identical(pk.calc.deg.fluc(numeric(0), numeric(0), numeric(0)), numeric(0))

  # Length mismatches error before arithmetic without recycling or warning
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(c(100, 50), 10, c(45, 20)),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 2, cmin: 1, cav: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(100, c(10, 5), c(45, 20)),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 1, cmin: 2, cav: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(c(100, 50), c(10, 5), 45),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 2, cmin: 2, cav: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(c(100, 50), c(10, 5, 2), c(45, 20)),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 2, cmin: 3, cav: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(c(100, 50), c(10, 5), c(45, 20, 10, 5)),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 2, cmin: 2, cav: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(numeric(0), 10, 0),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 0, cmin: 1, cav: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(100, numeric(0), numeric(0)),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 1, cmin: 0, cav: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.deg.fluc(numeric(0), c(10, 5), c(45, 20)),
      class = "pknca_error_deg_fluc_length",
      regexp = "cmax, cmin, and cav must be the same length \\(cmax: 0, cmin: 2, cav: 2\\)\\."
    )
  )
})

test_that("deg.fluc uses cav.iv.last for IV bolus and cav.last for other routes", {
  # Exact monoexponential profile C(t) = 160 * 2^(-t) at t = 1..4 with predose
  # trough 10 at t = 0:
  #   cmax = 80, cmin = 10, back-extrapolated c0 = 160
  #   linear aucivlast(0, 4) = (160+80)/2 + (80+40)/2 + (40+20)/2 + (20+10)/2 = 225
  #   cav.iv.last = 225 / 4 = 56.25 -> deg.fluc = 100 * (80 - 10) / 56.25 = 1120 / 9
  #   linear auclast(0, 4) = (10+80)/2 + 60 + 30 + 15 = 150
  #   cav.last = 150 / 4 = 37.5 -> deg.fluc = 100 * (80 - 10) / 37.5 = 560 / 3
  d_conc <- data.frame(
    id = 1,
    time = c(0, 1, 2, 3, 4),
    conc = c(10, 80, 40, 20, 10)
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  ivl <- data.frame(
    start = 0,
    end = 4,
    deg.fluc = TRUE,
    cmax = TRUE,
    cmin = TRUE
  )

  # IV bolus: uses cav.iv.last (back-extrapolated C0 basis)
  o_dose_bolus <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular"
  )
  res_bolus <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc,
        o_dose_bolus,
        intervals = ivl,
        options = list(auc.method = "linear")
      )
    )
  )
  vals_bolus <- stats::setNames(res_bolus$PPORRES, res_bolus$PPTESTCD)
  expect_equal(vals_bolus[["cav.iv.last"]], 56.25, tolerance = 1e-12)
  expect_equal(vals_bolus[["deg.fluc"]], 1120 / 9, tolerance = 1e-12)
  expect_false("cav.last" %in% names(vals_bolus))

  # IV bolus without a t = 0 sample still computes deg.fluc via cav.iv.last
  o_conc_no0 <- PKNCAconc(d_conc[d_conc$time > 0, ], conc ~ time | id)
  res_bolus_no0 <- suppressWarnings(
    as.data.frame(
      pk.nca(
        PKNCAdata(
          o_conc_no0,
          o_dose_bolus,
          intervals = ivl,
          options = list(auc.method = "linear")
        )
      )
    )
  )
  vals_bolus_no0 <- stats::setNames(res_bolus_no0$PPORRES, res_bolus_no0$PPTESTCD)
  expect_equal(vals_bolus_no0[["cav.iv.last"]], 56.25, tolerance = 1e-12)
  expect_equal(vals_bolus_no0[["deg.fluc"]], 1120 / 9, tolerance = 1e-12)

  # Extravascular: unchanged (uses cav.last)
  o_dose_ev <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "extravascular"
  )
  res_ev <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc,
        o_dose_ev,
        intervals = ivl,
        options = list(auc.method = "linear")
      )
    )
  )
  vals_ev <- stats::setNames(res_ev$PPORRES, res_ev$PPTESTCD)
  expect_equal(vals_ev[["cav.last"]], 37.5, tolerance = 1e-12)
  expect_equal(vals_ev[["deg.fluc"]], 560 / 3, tolerance = 1e-12)
  expect_false("cav.iv.last" %in% names(vals_ev))

  # IV infusion: unchanged (uses cav.last)
  o_dose_inf <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100, dur = 0.5),
    dose ~ time | id,
    route = "intravascular",
    duration = "dur"
  )
  res_inf <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc,
        o_dose_inf,
        intervals = ivl,
        options = list(auc.method = "linear")
      )
    )
  )
  vals_inf <- stats::setNames(res_inf$PPORRES, res_inf$PPTESTCD)
  expect_equal(vals_inf[["cav.last"]], 37.5, tolerance = 1e-12)
  expect_equal(vals_inf[["deg.fluc"]], 560 / 3, tolerance = 1e-12)
  expect_false("cav.iv.last" %in% names(vals_inf))

  # Degenerate all-zero IV bolus profile gives NA deg.fluc with Cav is zero
  o_conc_zero <- PKNCAconc(
    data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(0, 0, 0, 0)),
    conc ~ time | id
  )
  res_zero <- as.data.frame(
    pk.nca(
      PKNCAdata(
        o_conc_zero,
        o_dose_bolus,
        intervals = data.frame(start = 0, end = 4, deg.fluc = TRUE)
      )
    )
  )
  row_df <- res_zero[res_zero$PPTESTCD == "deg.fluc", , drop = FALSE]
  expect_true(is.na(row_df$PPORRES))
  expect_identical(row_df$exclude, "Cav is zero")
})

test_that("pk.calc.swing", {
  # A missing cmin or cmax gives NA_real_, not an error, and not the infinity
  # of a zero cmin
  expect_identical(pk.calc.swing(10, NA), NA_real_)
  expect_identical(pk.calc.swing(NA, 2), NA_real_)
  expect_identical(pk.calc.swing(NA, 0), NA_real_)
  expect_identical(pk.calc.swing(NA, NA), NA_real_)
  expect_identical(pk.calc.swing(10, NA_integer_), NA_real_)
  expect_equal(pk.calc.swing(100, 10), 900,
               info="Swing math works")
  expect_equal(pk.calc.swing(100, 0), Inf,
               info="Swing handle Ctrough=0")
  expect_equal(pk.calc.swing(100, -1), Inf,
               info="Swing handle Ctrough<0")
  expect_identical(pk.calc.swing(0, 0), Inf)
  # Equal-length pairs and empty pairs
  expect_identical(
    pk.calc.swing(cmax = c(10, 20, NA, 5, 5, 0), cmin = c(1, 4, 1, NA, 0, 0)),
    c(900, 400, NA, NA, Inf, Inf)
  )
  expect_identical(pk.calc.swing(numeric(0), numeric(0)), numeric(0))

  # Length mismatches error before arithmetic without recycling or warning
  expect_no_warning(
    expect_error(
      pk.calc.swing(cmax = c(10, 20), cmin = 1),
      class = "pknca_error_swing_length",
      regexp = "cmax and cmin must be the same length \\(cmax: 2, cmin: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.swing(cmax = 10, cmin = c(1, 2)),
      class = "pknca_error_swing_length",
      regexp = "cmax and cmin must be the same length \\(cmax: 1, cmin: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.swing(cmax = c(10, 20), cmin = c(1, 2, 3)),
      class = "pknca_error_swing_length",
      regexp = "cmax and cmin must be the same length \\(cmax: 2, cmin: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.swing(cmax = c(10, 20), cmin = c(1, 2, 3, 4)),
      class = "pknca_error_swing_length",
      regexp = "cmax and cmin must be the same length \\(cmax: 2, cmin: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.swing(cmax = numeric(0), cmin = 1),
      class = "pknca_error_swing_length",
      regexp = "cmax and cmin must be the same length \\(cmax: 0, cmin: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.swing(cmax = 10, cmin = numeric(0)),
      class = "pknca_error_swing_length",
      regexp = "cmax and cmin must be the same length \\(cmax: 1, cmin: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.swing(cmax = numeric(0), cmin = c(1, 2)),
      class = "pknca_error_swing_length",
      regexp = "cmax and cmin must be the same length \\(cmax: 0, cmin: 2\\)\\."
    )
  )
})

test_that("pk.calc.ceoi is NA with a reason for more than one dose row (#695)", {
  expect_equal(
    pk.calc.ceoi(conc = 10 * (0:5), time = 0:5, duration.dose = c(1, 2)),
    structure(NA_real_, exclude = "More than one dose in the interval (use one interval per dose)")
  )
  # The other inputs are still checked
  expect_error(
    pk.calc.ceoi(c(1, 2), c(0, 1), duration.dose = c(-1, 1), time.dose = c(0, 1)),
    class = "pknca_error_ceoi_negative_duration",
    regexp = "got -1, 1."
  )
  expect_error(
    pk.calc.ceoi(c(1, 2), c(0, 1), duration.dose = 1, time.dose = c(0, Inf)),
    class = "pknca_error_time_dose_invalid"
  )
  expect_error(
    pk.calc.ceoi(c(1, 2), c(0, 1), duration.dose = 1, time.dose = c(0, 1), check = "x"),
    class = "pknca_error_check_invalid"
  )
  expect_error(
    pk.calc.ceoi(c(2, 1), c(1, 0), duration.dose = 1, time.dose = c(0, 1)),
    regexp = "Must be sorted"
  )
})

test_that("pk.calc.ceoi is unchanged for a single infusion", {
  expect_equal(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = 1), 1,
    info="Ceoi returns the concentration at the end of the dosing duration"
  )
  expect_equal(pk.calc.ceoi(conc = c(1, 2, 3), time = c(0, 1, 2), duration.dose = 2), 3)
  expect_equal(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = 1.5),
    structure(NA_real_, exclude = "No non-missing concentration at the end of the infusion")
  )
  expect_equal(
    pk.calc.ceoi(conc = c(0, 10, NA, 30), time = 0:3, duration.dose = 2),
    structure(NA_real_, exclude = "No non-missing concentration at the end of the infusion")
  )
  expect_equal(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = NA),
    structure(NA_real_, exclude = "Dose duration is missing (or there is no dose in the interval)")
  )
})

test_that("pk.nca() gives ceoi NA with a reason for more than one dose row (#695)", {
  # Another interval of the same subject is still calculated
  o_conc <- data.frame(ID = 1, time = c(0, 1, 2, 3, 4, 6), conc = c(0, 5, 8, 10, 6, 3))
  o_dose <- data.frame(ID = 1, time = c(0, 1), dose = c(100, 200), duration = c(1, 2))
  res <- as.data.frame(suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(o_conc, conc ~ time | ID),
    PKNCAdose(o_dose, dose ~ time | ID, duration = "duration"),
    intervals = data.frame(start = c(0, 1), end = c(Inf, Inf), ceoi = TRUE)
  ))))
  expect_equal(res$start, c(0, 1))
  expect_equal(res$PPORRES, c(NA, 10))
  expect_equal(res$exclude, c("More than one dose in the interval (use one interval per dose)", NA))
})

test_that("pk.calc.ceoi requires a non-negative duration", {
  expect_error(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = -1),
    regexp = "non-negative",
    class = "pknca_error_ceoi_negative_duration"
  )
  # Zero (a bolus) is valid, and is matched at time 0
  expect_equal(pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = 0), 0)
  # NA keeps its existing behaviour
  expect_equal(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = NA),
    structure(NA_real_, exclude = "Dose duration is missing (or there is no dose in the interval)")
  )
  # Infinite duration has no finite end of infusion to sample
  expect_equal(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = Inf),
    structure(NA_real_, exclude = "No non-missing concentration at the end of the infusion"),
    info = "An infinite duration has no end of infusion to sample"
  )
})

test_that("pk.calc.ceoi uses time.dose to locate the end of infusion (#695)", {
  expect_equal(
    pk.calc.ceoi(conc = 10 * (0:5), time = 0:5, duration.dose = 2, time.dose = 1), 30,
    info = "An infusion starting after the interval start ends at time.dose + duration.dose"
  )
  expect_equal(
    pk.calc.ceoi(conc = 10 * (0:5), time = 0:5, duration.dose = 2), 20,
    info = "The default time.dose of 0 keeps the previous result"
  )
  expect_equal(
    pk.calc.ceoi(conc = c(0, 1, 2, 3), time = c(0, 0.1, 0.2, 0.3), duration.dose = 0.2, time.dose = 0.1), 3,
    info = "Floating point sums still match the sampled time"
  )
  expect_equal(
    pk.calc.ceoi(conc = 10 * (0:5), time = 0:5, duration.dose = 2, time.dose = 1), 30,
    info = "An infusion starting after the interval start ends at time.dose + duration.dose"
  )
  expect_equal(
    pk.calc.ceoi(conc = 10 * (0:5), time = 0:5, duration.dose = 2), 20,
    info = "The default time.dose of 0 keeps the previous result"
  )
  expect_equal(
    pk.calc.ceoi(conc = 10 * (0:5), time = 0:5, duration.dose = 0, time.dose = 2), 20,
    info = "A bolus is located at its dose time"
  )
  expect_equal(
    pk.calc.ceoi(conc = 10 * (0:5), time = 0:5, duration.dose = 2, time.dose = 1.5),
    structure(NA_real_, exclude = "No non-missing concentration at the end of the infusion"),
    info = "An unsampled end of a late-starting infusion gives NA with a reason"
  )
  expect_equal(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = 1, time.dose = NA),
    structure(NA_real_, exclude = "Dose time is missing")
  )
  expect_equal(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = 1, time.dose = c(0, 1)),
    structure(NA_real_, exclude = "More than one dose in the interval (use one interval per dose)")
  )
  expect_error(
    pk.calc.ceoi(conc = 0:5, time = 0:5, duration.dose = 1, time.dose = Inf),
    class = "pknca_error_time_dose_invalid"
  )
})

test_that("pk.nca() locates the end of a late-starting infusion (#695)", {
  o_conc <- PKNCAconc(
    data.frame(ID = 1, time = 0:4, conc = c(0, 5, 8, 6, 3)),
    conc ~ time | ID
  )
  run_ceoi <- function(dose_time, start = 0) {
    o_dose <- PKNCAdose(
      data.frame(ID = 1, time = dose_time, dose = 100, duration = 2),
      dose ~ time | ID, duration = "duration"
    )
    res <- as.data.frame(pk.nca(PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = start, end = Inf, ceoi = TRUE)
    )))
    res$PPORRES[res$PPTESTCD == "ceoi"]
  }
  # An infusion at the interval start runs 0 to 2 h
  expect_equal(run_ceoi(dose_time = 0), 8)
  # A late-starting infusion runs 1 to 3 h
  expect_equal(run_ceoi(dose_time = 1), 6)
  # An interval that starts at the dose gives the same answer, because the
  # interval start is subtracted from both the sample times and the dose time
  expect_equal(run_ceoi(dose_time = 1, start = 1), 6)
})

test_that("pk.calc.aucabove", {
  expect_equal(
    pk.calc.aucabove(conc = c(0:5, 1), time = 0:6, conc_above = 2),
    structure(4.5 + (3 - 2*log(5/2))/log(5), method = "AUC: lin up/log down")
  )

  expect_equal(
  pk.calc.aucabove(conc = c(0:5, 1), time = 0:6, conc_above = NA_real_),
  structure(NA_real_, exclude = "Missing concentration to be above")
  )

  # Confirm that it works through NCA calculations
  d_conc <- data.frame(conc = c(2, 1:5, 3), time = 0:6)
  d_intervals <- data.frame(start = 0, end = 6, aucabove.trough.all = TRUE, aucabove.predose.all = TRUE)
  o_conc <- PKNCAconc(d_conc, conc~time)
  o_data <- PKNCAdata(o_conc, intervals = d_intervals)
  suppressMessages(
    o_nca <- pk.nca(o_data)
  )
  expect_equal(
    as.data.frame(o_nca),
    tibble::tibble(
      start = 0, end = 6,
      PPTESTCD = c("ctrough", "cstart", "aucabove.predose.all", "aucabove.trough.all"),
      PPORRES =
        c(
          3, 2,
          pk.calc.aucabove(conc = d_conc$conc, time = d_conc$time, conc_above = 2),
          pk.calc.aucabove(conc = d_conc$conc, time = d_conc$time, conc_above = 3)
        ),
      PPANMETH = c("", "", "AUC: lin up/log down", "AUC: lin up/log down"),
      exclude = NA_character_
    )
  )
})

test_that("pk.calc.count_conc", {
  expect_equal(pk.calc.count_conc(1:5), 5)
  expect_equal(pk.calc.count_conc(c(1:2, NA)), 2)
  expect_equal(pk.calc.count_conc(c(1:2, NA, 0)), 3)
  expect_equal(suppressWarnings(pk.calc.count_conc(numeric())), 0)
  expect_equal(suppressWarnings(pk.calc.count_conc(NA)), 0)
})

test_that("pk.calc.count_conc_measured", {
  expect_equal(pk.calc.count_conc_measured(1:5), 5)
  expect_equal(pk.calc.count_conc_measured(c(1:2, NA)), 2)
  # including BLQ
  expect_equal(pk.calc.count_conc_measured(c(1:2, NA, 0)), 2)
  # Other
  expect_equal(suppressWarnings(pk.calc.count_conc_measured(numeric())), 0)
  expect_equal(suppressWarnings(pk.calc.count_conc_measured(NA)), 0)
})

test_that("pk.calc.totdose", {
  expect_equal(pk.calc.totdose(1), 1)
  expect_equal(pk.calc.totdose(c(1, 1)), 2)
})

test_that("pk.calc.cstart", {
  expect_equal(pk.calc.cstart(1:5, 0:4, 0), 1)
  expect_equal(pk.calc.cstart(1:5, 0:4, 1), 2)
  expect_equal(pk.calc.cstart(1:5, 0:4, 1.5), structure(NA_real_, exclude = "No non-missing concentration at the start of the interval"))
  expect_error(
    pk.calc.cstart(1:5, c(0, 0:3), 0),
    regexp = "Assertion on 'time' failed: Contains duplicated values, position 2."
  )
})

test_that("pk.calc.aucabove interpolates when the threshold is crossed (issue 696)", {
  aucabove <- function(...) as.numeric(pk.calc.aucabove(...))
  expect_equal(aucabove(conc = c(12, 8), time = 0:1, conc_above = 10, method = "linear"), 0.5)
  expect_equal(aucabove(conc = c(8, 12), time = 0:1, conc_above = 10, method = "linear"), 0.5)
  expect_equal(
    aucabove(conc = c(12, 8), time = 0:1, conc_above = 10, method = "lin up/log down"),
    (2 - 10*log(12/10))/log(12/8)
  )
  expect_equal(
    aucabove(conc = c(20, 15), time = 0:1, conc_above = 10, method = "lin up/log down"),
    5/log(20/15) - 10
  )
})

test_that("pk.calc.aucabove matches numerical integration with several crossings (issue 696)", {
  conc <- c(0, 6, 1, 8, 5, 3, 7, 2, 0.5, 0)
  time <- c(0, 1, 2, 4, 5, 8, 9, 12, 16, 24)
  width <- 0.001
  time_mid <- seq(width/2, 24, by = width)
  for (method in c("linear", "lin up/log down", "lin-log")) {
    conc_mid <-
      interp.extrap.conc(
        conc = conc, time = time, time.out = time_mid, method = method, auc.type = "AUCall"
      )
    for (conc_above in c(0, 2, 4.5, 7.5)) {
      expect_equal(
        as.numeric(pk.calc.aucabove(conc = conc, time = time, conc_above = conc_above, method = method)),
        sum(pmax(as.numeric(conc_mid) - conc_above, 0))*width,
        tolerance = 1e-5,
        info = paste(method, conc_above)
      )
    }
    expect_equal(
      pk.calc.aucabove(conc = conc, time = time, conc_above = 0, method = method),
      pk.calc.auc.all(conc = conc, time = time, method = method)
    )
  }
})

test_that("pk.calc.aucabove keeps measured values below the threshold (issue 696)", {
  aucabove <- function(...) as.numeric(pk.calc.aucabove(...))
  expect_equal(
    aucabove(conc = c(0, 4, 1, 4, 0), time = 0:4, conc_above = 2, method = "linear"),
    1 + 2*2/3
  )
  expect_equal(
    aucabove(conc = c(0, 4, NA, 4, 0), time = 0:4, conc_above = 2, method = "linear"),
    5
  )
  expect_equal(
    aucabove(conc = c(0, 4, 4, 0), time = 0:3, conc_above = 2, method = "linear", interval = c(0, 2)),
    2.5
  )
  expect_equal(
    aucabove(conc = c(0, 10, 10, 5), time = 0:3, conc_above = 2, method = "lin-log"),
    3.2 + 8 + 5/log(2) - 2
  )
})

test_that("pk.calc.aucabove works with negative values (issue 696)", {
  aucabove <- function(...) as.numeric(pk.calc.aucabove(...))
  for (method in c("linear", "lin up/log down")) {
    expect_warning(
      val_cross <- aucabove(
        conc = c(-5, 5, -5), time = 0:2, conc_above = 0, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(val_cross, 2.5, info = method)
    expect_warning(
      val_neg <- aucabove(
        conc = c(-1, -3), time = 0:1, conc_above = -2, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(val_neg, 0.25, info = method)
    expect_no_warning(
      val_zero <- aucabove(
        conc = c(0, 0, 0), time = 0:2, conc_above = -5, method = method
      )
    )
    expect_equal(val_zero, 10, info = method)
  }
})

test_that("pk.calc.aucabove step method follows the measured concentrations", {
  # Partial intervals cutting a 10 -> -2 declining step stay linear under both
  # log methods (linear value at t = 1.5 is 4; at t = 1.6 is 2.8; at t = 1.8 is
  # 0.4; crosses 0 at t = 11/6)
  conc_neg <- c(0, 10, -2)
  time_neg <- c(0, 1, 2)
  for (method in c("lin up/log down", "lin-log")) {
    expect_warning(
      res_1_15 <- pk.calc.aucabove(
        conc = conc_neg, time = time_neg, interval = c(1, 1.5),
        conc_above = 0, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_1_15), 3.5, info = method)
    expect_equal(attr(res_1_15, "method"), paste0("AUC: ", method), info = method)

    expect_warning(
      res_15_2 <- pk.calc.aucabove(
        conc = conc_neg, time = time_neg, interval = c(1.5, 2),
        conc_above = 0, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_15_2), 2 / 3, tolerance = 1e-12, info = method)

    expect_warning(
      res_1_2 <- pk.calc.aucabove(
        conc = conc_neg, time = time_neg, interval = c(1, 2),
        conc_above = 0, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_1_2), 25 / 6, tolerance = 1e-12, info = method)
    expect_equal(
      as.numeric(res_1_15) + as.numeric(res_15_2),
      as.numeric(res_1_2),
      tolerance = 1e-12,
      info = method
    )

    expect_warning(
      res_0_15 <- pk.calc.aucabove(
        conc = conc_neg, time = time_neg, interval = c(0, 1.5),
        conc_above = 0, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_0_15), 8.5, info = method)

    expect_warning(
      res_thr2 <- pk.calc.aucabove(
        conc = conc_neg, time = time_neg, interval = c(1, 1.5),
        conc_above = 2, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_thr2), 2.5, info = method)

    # Interior sub-interval where both linearly interpolated endpoints (2.8 and
    # 0.4) are positive still inherits linear from the parent 10 -> -2 step
    expect_warning(
      res_mid <- pk.calc.aucabove(
        conc = conc_neg, time = time_neg, interval = c(1.6, 1.8),
        conc_above = 0, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_mid), 0.32, tolerance = 1e-12, info = method)

    # Negative threshold on the same partial interval
    expect_warning(
      res_neg_thr <- pk.calc.aucabove(
        conc = conc_neg, time = time_neg, interval = c(1, 1.5),
        conc_above = -5, method = method
      ),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_neg_thr), 6, info = method)
  }

  # Zero endpoint with a negative threshold stays linear on partial intervals,
  # and zero-to-zero segments above a negative threshold are integrated linearly
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = c(0, 10, 0), time = c(0, 1, 2), interval = c(1, 1.5),
      conc_above = -5, method = "lin up/log down"
    )),
    6.25
  )
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = c(10, 0, 0), time = c(0, 1, 2),
      conc_above = -5, method = "lin up/log down"
    )),
    15
  )
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = c(0, 0, 10), time = c(0, 1, 2),
      conc_above = -5, method = "lin up/log down"
    )),
    15
  )

  # All-positive declining step keeps log interpolation and log integration
  c_mid <- sqrt(40)
  expected_pos_1_15 <- (10 - c_mid - 2 * log(10 / c_mid)) / log(10 / 4)
  expected_pos_15_2 <- (c_mid - 4 - 2 * log(c_mid / 4)) / log(10 / 4)
  expected_pos_1_2 <- (6 - 2 * log(10 / 4)) / log(10 / 4)
  res_pos_1_15 <- pk.calc.aucabove(
    conc = c(0, 10, 4), time = c(0, 1, 2), interval = c(1, 1.5),
    conc_above = 2, method = "lin up/log down"
  )
  res_pos_15_2 <- pk.calc.aucabove(
    conc = c(0, 10, 4), time = c(0, 1, 2), interval = c(1.5, 2),
    conc_above = 2, method = "lin up/log down"
  )
  res_pos_1_2 <- pk.calc.aucabove(
    conc = c(0, 10, 4), time = c(0, 1, 2), interval = c(1, 2),
    conc_above = 2, method = "lin up/log down"
  )
  expect_equal(as.numeric(res_pos_1_15), expected_pos_1_15, tolerance = 1e-12)
  expect_equal(as.numeric(res_pos_15_2), expected_pos_15_2, tolerance = 1e-12)
  expect_equal(as.numeric(res_pos_1_2), expected_pos_1_2, tolerance = 1e-12)

  # Degenerate inputs: empty, all-NA, single point, all-zero partial interval
  expect_warning(
    expect_warning(
      res_empty <- pk.calc.aucabove(
        conc = numeric(0), time = numeric(0), conc_above = 2
      ),
      class = "pknca_warning_no_concentration"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(
    res_empty,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_warning(
    res_na <- pk.calc.aucabove(
      conc = c(NA_real_, NA_real_), time = 0:1, conc_above = -5
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(
    res_na,
    structure(NA_real_, exclude = "No data for AUC calculation")
  )
  expect_equal(
    pk.calc.aucabove(conc = 10, time = 0, conc_above = 2),
    structure(
      NA_real_,
      exclude = "AUC cannot be calculated with only one measured concentration"
    )
  )
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = c(0, 0, 0), time = 0:2, interval = c(0.5, 1.5), conc_above = -5
    )),
    5
  )
})

test_that("pk.calc.aucabove with negative threshold interpolates on measured concentrations", {
  # Positive declining step 5 -> 1 over [1, 2] with conc_above = -1.
  # Log interpolation on measured concentrations gives C(1.5) = sqrt(5).
  conc_pos <- c(0, 5, 1)
  time_pos <- c(0, 1, 2)
  c_mid <- sqrt(5)
  exp_log_1_15 <- (5 - c_mid) / log(5) + 0.5
  exp_log_15_2 <- (c_mid - 1) / log(5) + 0.5
  exp_log_1_2 <- 4 / log(5) + 1
  exp_log_0_15 <- 3.5 + exp_log_1_15
  for (method in c("lin up/log down", "lin-log")) {
    expect_no_warning(
      r_1_15 <- pk.calc.aucabove(
        conc = conc_pos, time = time_pos, interval = c(1, 1.5),
        conc_above = -1, method = method
      )
    )
    expect_no_warning(
      r_15_2 <- pk.calc.aucabove(
        conc = conc_pos, time = time_pos, interval = c(1.5, 2),
        conc_above = -1, method = method
      )
    )
    expect_no_warning(
      r_1_2 <- pk.calc.aucabove(
        conc = conc_pos, time = time_pos, interval = c(1, 2),
        conc_above = -1, method = method
      )
    )
    expect_no_warning(
      r_0_15 <- pk.calc.aucabove(
        conc = conc_pos, time = time_pos, interval = c(0, 1.5),
        conc_above = -1, method = method
      )
    )
    expect_equal(as.numeric(r_1_15), exp_log_1_15, tolerance = 1e-12, info = method)
    expect_equal(as.numeric(r_15_2), exp_log_15_2, tolerance = 1e-12, info = method)
    expect_equal(as.numeric(r_1_2), exp_log_1_2, tolerance = 1e-12, info = method)
    expect_equal(as.numeric(r_0_15), exp_log_0_15, tolerance = 1e-12, info = method)
  }
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = conc_pos, time = time_pos, interval = c(1, 1.5),
      conc_above = -1, method = "linear"
    )),
    2.5
  )
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = conc_pos, time = time_pos, interval = c(1.5, 2),
      conc_above = -1, method = "linear"
    )),
    1.5
  )
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = conc_pos, time = time_pos, interval = c(1, 2),
      conc_above = -1, method = "linear"
    )),
    4
  )

  # Step to zero 5 -> 0 over [1, 2] with conc_above = -1 stays linear for every
  # method, including interior sub-intervals with positive interpolated ends
  # (C(1.2) = 4, C(1.5) = 2.5, C(1.8) = 1).
  conc_zero <- c(0, 5, 0)
  time_zero <- c(0, 1, 2)
  for (method in c("linear", "lin up/log down", "lin-log")) {
    expect_no_warning(
      rz_1_15 <- pk.calc.aucabove(
        conc = conc_zero, time = time_zero, interval = c(1, 1.5),
        conc_above = -1, method = method
      )
    )
    expect_no_warning(
      rz_15_2 <- pk.calc.aucabove(
        conc = conc_zero, time = time_zero, interval = c(1.5, 2),
        conc_above = -1, method = method
      )
    )
    expect_no_warning(
      rz_1_2 <- pk.calc.aucabove(
        conc = conc_zero, time = time_zero, interval = c(1, 2),
        conc_above = -1, method = method
      )
    )
    expect_no_warning(
      rz_mid <- pk.calc.aucabove(
        conc = conc_zero, time = time_zero, interval = c(1.2, 1.8),
        conc_above = -1, method = method
      )
    )
    expect_equal(as.numeric(rz_1_15), 2.375, info = method)
    expect_equal(as.numeric(rz_15_2), 1.125, info = method)
    expect_equal(as.numeric(rz_1_2), 3.5, info = method)
    expect_equal(as.numeric(rz_mid), 2.1, tolerance = 1e-12, info = method)
  }

  # Interval end past the last sample (interval = c(0, 3)) with conc_above = -1:
  # AUCall extrapolates the concentration to 0 at t = 3.
  # 5 -> 1 at t = 0, 1 then 1 -> 0 over [1, 3] (linear triangle area above -1 = 3).
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = c(5, 1), time = c(0, 1), interval = c(0, 3),
      conc_above = -1, method = "linear"
    )),
    7
  )
  for (method in c("lin up/log down", "lin-log")) {
    expect_equal(
      as.numeric(pk.calc.aucabove(
        conc = c(5, 1), time = c(0, 1), interval = c(0, 3),
        conc_above = -1, method = method
      )),
      4 / log(5) + 4,
      tolerance = 1e-12,
      info = method
    )
  }
  # 5 -> 0 at t = 0, 1 then 0 -> 0 over [1, 3] (area above -1 = 3.5 + 2 = 5.5).
  for (method in c("linear", "lin up/log down", "lin-log")) {
    expect_equal(
      as.numeric(pk.calc.aucabove(
        conc = c(5, 0), time = c(0, 1), interval = c(0, 3),
        conc_above = -1, method = method
      )),
      5.5,
      info = method
    )
  }
  # 5 -> 1 -> 0 at t = 0, 1, 2 then 0 -> 0 over [2, 3] (area above -1 = 1).
  expect_equal(
    as.numeric(pk.calc.aucabove(
      conc = c(5, 1, 0), time = c(0, 1, 2), interval = c(0, 3),
      conc_above = -1, method = "linear"
    )),
    6.5
  )
  for (method in c("lin up/log down", "lin-log")) {
    expect_equal(
      as.numeric(pk.calc.aucabove(
        conc = c(5, 1, 0), time = c(0, 1, 2), interval = c(0, 3),
        conc_above = -1, method = method
      )),
      4 / log(5) + 3.5,
      tolerance = 1e-12,
      info = method
    )
  }

  # check = FALSE suppresses the negative-concentration input warning
  expect_no_warning(
    res_nocheck <- pk.calc.aucabove(
      conc = c(-1, -3), time = c(0, 1), conc_above = -2, check = FALSE
    )
  )
  expect_equal(as.numeric(res_nocheck), 0.25)
})

test_that("pk.calc.aucabove is zero when nothing is above the threshold", {
  zero <- structure(0, exclude = "DO NOT EXCLUDE")
  expect_equal(pk.calc.aucabove(conc = c(1, 2, 1), time = 0:2, conc_above = 5), zero)
  expect_equal(pk.calc.aucabove(conc = c(2, 2, 2), time = 0:2, conc_above = 2), zero)
  expect_equal(pk.calc.aucabove(conc = c(0, 0, 0), time = 0:2, conc_above = 5), zero)
})

test_that("pk.calc.aucabove rejects non-finite conc_above", {
  # This is a deliberate tightening from the previous stopifnot()-based check,
  # which allowed conc_above = Inf (silently yielding AUC = 0 for all
  # profiles, since conc - Inf is always -Inf). Pinned here so it isn't
  # accidentally reverted.
  expect_error(
    pk.calc.aucabove(conc = c(1, 2, 3), time = c(0, 1, 2), conc_above = Inf),
    regexp = "finite"
  )
  expect_error(
    pk.calc.aucabove(conc = c(1, 2, 3), time = c(0, 1, 2), conc_above = -Inf),
    regexp = "finite"
  )
})

test_that("zero-length input gives NA rather than zero (issue 601)", {
  no_dose <- structure(NA_real_, exclude = "No dose in the interval")
  expect_equal(pk.calc.cl(dose = numeric(0), auc = 10), no_dose)
  expect_equal(pk.calc.cl(dose = NULL, auc = 10), no_dose)
  expect_equal(pk.calc.totdose(dose = numeric(0)), no_dose)
  expect_equal(pk.calc.totdose(dose = NULL), no_dose)
  # Unchanged for real input, including multiple doses in one interval
  expect_equal(pk.calc.cl(dose = 100, auc = 10), 10)
  expect_equal(pk.calc.cl(dose = c(50, 50), auc = 10), 10)
  expect_equal(pk.calc.totdose(dose = c(50, 50)), 100)
  # Counting parameters legitimately return zero for no measurements
  expect_warning(
    expect_equal(pk.calc.count_conc(conc = numeric(0)), 0),
    class = "pknca_warning_no_concentration"
  )
})

test_that("count.conc and count.conc.measured count imputed concentrations by value", {
  # Documented in the "Imputed concentrations" section:  neither count knows
  # whether a concentration was imputed, so count.conc.measured includes an
  # imputed concentration that is above the limit of quantification and
  # excludes an imputed zero
  d_conc <-
    data.frame(
      subject = 1,
      time = c(-0.5, 1, 2, 4, 8, 12, 24),
      conc = c(2, 50, 40, 30, 15, 8, 2)
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(data.frame(subject = 1, dose = 100, time = 0), dose ~ time | subject)
  intervals <-
    data.frame(start = 0, end = 24, count.conc = TRUE, count.conc.measured = TRUE)
  counts <- function(impute) {
    o_data <- suppressMessages(PKNCAdata(o_conc, o_dose, intervals = intervals, impute = impute))
    res <- as.data.frame(suppressMessages(suppressWarnings(pk.nca(o_data))))
    c(
      conc = res$PPORRES[res$PPTESTCD == "count.conc"],
      measured = res$PPORRES[res$PPTESTCD == "count.conc.measured"]
    )
  }
  # Six samples are in the 0-24 interval; the predose sample at -0.5 is not
  expect_equal(counts(NA_character_), c(conc = 6, measured = 6))
  # A zero is added:  counted by count.conc, not by count.conc.measured
  expect_equal(counts("start_conc0"), c(conc = 7, measured = 6))
  # A measured concentration is carried to the start time:  counted by both
  expect_equal(counts("start_predose"), c(conc = 7, measured = 7))
  # A fabricated minimum is above the limit of quantification, so it is counted
  # by both even though it was not measured at that time
  expect_equal(counts("start_cmin"), c(conc = 7, measured = 7))
})

test_that("ceoi refuses a dose duration that is not one number", {
  expect_error(
    pk.calc.ceoi(conc = c(0, 5, 3), time = c(0, 1, 2), duration.dose = numeric(0)),
    class = "pknca_error_duration_dose_invalid"
  )
  expect_equal(pk.calc.ceoi(conc = c(0, 5, 3), time = c(0, 1, 2), duration.dose = 1), 5)
})

test_that("swing in pk.nca() with every concentration missing is NA", {
  # The data checks warn that every concentration is missing
  res <-
    suppressWarnings(
      as.data.frame(pk.nca(PKNCAdata(
        PKNCAconc(data.frame(id = 1, time = c(0, 2, 4), conc = NA_real_), conc ~ time | id),
        PKNCAdose(data.frame(id = 1, time = 0, dose = 1), dose ~ time | id),
        intervals = data.frame(start = 0, end = 4, swing = TRUE)
      ))),
      classes = "pknca_warning_all_concentration_missing"
    )
  expect_equal(res$PPORRES[res$PPTESTCD == "swing"], NA_real_)
})

# The tlag or swing results of pk.nca() for concentration data with the columns
# id, time, and conc, on one interval from 0 to `end`, in the order of id
tlag_swing_results <- function(d_conc, parameter, conc.na, end) {
  d_interval <- data.frame(start = 0, end = end)
  d_interval[[parameter]] <- TRUE
  o_data <-
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | id),
      intervals = d_interval,
      options = list(conc.na = conc.na)
    )
  res <-
    suppressWarnings(
      as.data.frame(pk.nca(o_data)),
      classes = "pknca_warning_all_concentration_missing"
    )
  res <- res[res$PPTESTCD == parameter, ]
  res$PPORRES[order(res$id)]
}

test_that("a profile with missing concentrations does not stop tlag or swing for the other profiles (#723)", {
  # The profile with missing concentrations gets NA, and the other subject's
  # result is calculated, at any conc.na.

  # tlag: a falling profile, with one sample missing for the second subject
  d_falling <-
    data.frame(
      id = rep(1:2, each = 5),
      time = rep(c(0.25, 1, 2, 4, 8), 2),
      conc = c(10, 8, 6, 4, 2, 10, 8, NA, 4, 2)
    )
  expect_identical(tlag_swing_results(d_falling, "tlag", conc.na = "drop", end = Inf), c(NA_real_, NA_real_))
  expect_identical(tlag_swing_results(d_falling, "tlag", conc.na = 0, end = Inf), c(NA_real_, NA_real_))
  expect_identical(pk.calc.tlag(conc = c(10, 8, NA, 4, 2), time = c(0.25, 1, 2, 4, 8)), structure(NA_real_, exclude = "Concentrations never increase"))

  # tlag: no measurable concentration and one missing sample for the second
  # subject
  d_none_measurable <-
    data.frame(
      id = rep(1:2, each = 4),
      time = rep(c(0, 1, 2, 4), 2),
      conc = c(0, 5, 3, 1, 0, 0, NA, 0)
    )
  expect_identical(tlag_swing_results(d_none_measurable, "tlag", conc.na = "drop", end = Inf), c(0, NA_real_))

  # swing: every sample of the second subject's interval is missing
  d_all_missing <-
    data.frame(
      id = rep(1:2, each = 4),
      time = rep(c(0, 1, 2, 4), 2),
      conc = c(1, 5, 3, 1, NA, NA, NA, NA)
    )
  expect_identical(tlag_swing_results(d_all_missing, "swing", conc.na = "drop", end = 4), c(400, NA_real_))
  expect_identical(tlag_swing_results(d_all_missing, "swing", conc.na = 0, end = 4), c(400, NA_real_))
})

# Results of `parameters` from pk.nca() for one subject, dosed at time 0, over
# the interval 0 to 24.
simple_reason_results <- function(conc, parameters, dose = 100, duration = 0,
                                  route = "extravascular", conc.na = "drop",
                                  time = c(0, 1, 2, 4, 8, 24)) {
  d_interval <- data.frame(start = 0, end = 24)
  for (current_parameter in parameters) {
    d_interval[[current_parameter]] <- TRUE
  }
  # The profiles are degenerate on purpose, so the warnings they give are
  # expected
  res <-
    suppressWarnings(
      {
        o_data <-
          PKNCAdata(
            PKNCAconc(data.frame(id = 1, time = time, conc = conc), conc ~ time | id),
            PKNCAdose(
              data.frame(id = 1, time = 0, dose = dose, duration = duration),
              dose ~ time | id, route = route, duration = "duration"
            ),
            intervals = d_interval,
            options = list(conc.na = conc.na)
          )
        as.data.frame(pk.nca(o_data))
      },
      classes = c(
        "pknca_warning_all_concentration_missing",
        "pknca_warning_deprecated_parameter",
        "pknca_warning_interval_inconsistent_parameters",
        "pknca_warning_auc_before_first",
        "pknca_warning_tau_undetermined",
        "pknca_warning_halflife_too_few_points",
        "pknca_warning_aucpext_aucinf_le_auclast",
        "pknca_warning_aucpext_aucinf_auclast_positive"
      )
    )
  as.data.frame(res[res$PPTESTCD %in% parameters, c("PPTESTCD", "PPORRES", "exclude")])
}

test_that("a simple parameter that is NA because of missing or unusable data says why in pk.nca()", {
  all_missing <-
    simple_reason_results(
      conc = rep(NA_real_, 6),
      parameters = c("cmax", "cmin", "tmax", "tmin", "tlast", "tfirst", "clast.obs", "tlag", "swing", "cmax.dn")
    )
  expect_true(all(is.na(all_missing$PPORRES)))
  expect_equal(unique(all_missing$exclude), "All concentrations are missing")

  all_zero <-
    simple_reason_results(
      conc = rep(0, 6),
      parameters = c("tmax", "tlast", "tfirst", "tlag", "cl.last", "mrt.last", "ptr", "deg.fluc", "aucpext.inf.obs", "mrt.md.inf.obs")
    )
  expect_true(all(is.na(all_zero$PPORRES)))
  expect_equal(
    all_zero$exclude[match(c("tmax", "tlast", "tfirst", "tlag", "cl.last", "mrt.last", "ptr", "deg.fluc", "aucpext.inf.obs", "mrt.md.inf.obs"), all_zero$PPTESTCD)],
    c(
      rep("No concentration is above zero", 3),
      "Concentrations never increase",
      "AUC is zero or negative", "AUC is zero or negative",
      "Ctrough is zero",
      "Cav is zero",
      "AUCinf is zero",
      "The dosing interval (tau) is not known; AUC is zero or negative"
    )
  )

  missing_ends <-
    simple_reason_results(conc = c(NA, 5, 8, 6, 3, NA), parameters = c("cstart", "ctrough", "ptr"))
  expect_true(all(is.na(missing_ends$PPORRES)))
  expect_equal(
    missing_ends$exclude[match(c("cstart", "ctrough", "ptr"), missing_ends$PPTESTCD)],
    c(
      "No non-missing concentration at the start of the interval",
      "No non-missing concentration at the end of the interval",
      "No non-missing concentration at the end of the interval"
    )
  )

  dose_missing <-
    simple_reason_results(conc = c(0, 5, 8, 6, 3, 1), parameters = c("cl.last", "cmax.dn", "totdose", "vss.last"), dose = NA)
  expect_true(all(is.na(dose_missing$PPORRES)))
  expect_equal(unique(dose_missing$exclude), "Dose is missing")

  infusion <-
    simple_reason_results(
      conc = c(0, 5, 8, 6, 3, 1), parameters = "ceoi", duration = 1.5, route = "intravascular"
    )
  expect_equal(infusion$PPORRES, NA_real_)
  expect_equal(infusion$exclude, "No non-missing concentration at the end of the infusion")
})

test_that("every registered parameter gives a reason with each NA in pk.nca()", {
  all_intervals <- get.interval.cols()
  parameters <-
    names(all_intervals)[vapply(all_intervals, function(x) !is.null(x$FUN) && !is.na(x$FUN), logical(1))]
  # Parameters these fixtures cannot calculate:  they need a urine collection
  # (volume), a reference interval, or a concentration threshold
  not_exercised <- c(
    "ae", "fe", "volpk", "ertlst", "ermax", "ertmax", "erint", "erlst",
    grep("^clr[.]", parameters, value = TRUE),
    grep("^(f|ratio|mr)[.]", parameters, value = TRUE),
    "time.above", "time_above"
  )
  expect_true(all(not_exercised %in% parameters))
  parameters <- setdiff(parameters, not_exercised)
  # Known to give NA without a reason in these fixtures, from the IV
  # back-extrapolation functions (and cl.iv.* calculated from them).  When they
  # gain reasons, this test fails until they are removed from the list.
  known_without_reason <- c(
    "aucivinf.obs", "aucivinf.pred", "aumcivinf.obs", "aumcivinf.pred",
    "cl.iv.inf.obs", "cl.iv.inf.pred", "cl.iv.obs", "cl.iv.pred",
    "aucivpext.inf.obs", "aucivpext.inf.pred"
  )
  fixtures <- list(
    all_missing = list(conc = rep(NA_real_, 6), dose = 100),
    all_zero = list(conc = rep(0, 6), dose = 100),
    missing_ends = list(conc = c(NA, 5, 8, 6, 3, NA), dose = 100),
    one_measured = list(conc = c(0, 0, 5, 0, 0, 0), dose = 100),
    dose_zero = list(conc = c(0, 5, 8, 6, 3, 1), dose = 0),
    dose_missing = list(conc = c(0, 5, 8, 6, 3, 1), dose = NA)
  )
  found_without_reason <- character(0)
  for (current_route in c("extravascular", "intravascular")) {
    for (current_fixture in names(fixtures)) {
      for (current_conc_na in list("drop", 0)) {
        current_info <- paste(current_route, current_fixture, current_conc_na)
        res <-
          simple_reason_results(
            conc = fixtures[[current_fixture]]$conc, parameters = parameters,
            dose = fixtures[[current_fixture]]$dose,
            duration = if (current_route == "intravascular") 1.5 else 0,
            route = current_route, conc.na = current_conc_na
          )
        # The fixture calculates and has NA results to check
        expect_gt(nrow(res), 0)
        expect_true(any(is.na(res$PPORRES)), info = current_info)
        no_reason <- unique(res$PPTESTCD[is.na(res$PPORRES) & is.na(res$exclude)])
        expect_equal(setdiff(no_reason, known_without_reason), character(0), info = current_info)
        found_without_reason <- union(found_without_reason, no_reason)
      }
    }
  }
  expect_setequal(found_without_reason, known_without_reason)
})

test_that("a reason is given with a single value only, never beside a valid value", {
  # One value:  the reason is given
  # A zero aucinf warns as well
  aucpext_classes <- c("pknca_warning_aucpext_aucinf_le_auclast", "pknca_warning_aucpext_aucinf_auclast_positive")
  expect_equal(
    suppressWarnings(pk.calc.aucpext(1, 0), classes = aucpext_classes),
    structure(NA_real_, exclude = "AUCinf is zero")
  )
  expect_equal(pk.calc.cav(10, 5, 5), structure(NA_real_, exclude = "The interval has zero duration"))
  expect_equal(pk.calc.dn(1, NA), structure(NA_real_, exclude = "Dose is missing"))
  # Several values with one NA among them:  no attribute
  expect_equal(
    suppressWarnings(pk.calc.aucpext(c(1, 1), c(2, 0)), classes = aucpext_classes),
    c(50, NA_real_)
  )
  expect_equal(pk.calc.cav(c(10, 10), c(0, 5), 5), c(2, NA_real_))
  expect_equal(pk.calc.dn(c(1, 2), c(1, NA)), c(1, NA_real_))
  expect_equal(pk.calc.ptr(c(2, 2), c(1, 0)), c(2, NA_real_))
  expect_equal(pk.calc.deg.fluc(cmax = c(100, 100), cmin = c(10, 10), cav = c(45, 0)), c(200, NA_real_))
  expect_equal(pk.calc.f(c(1, 0), c(1, 1), 1, c(1, 1)), c(1, NA_real_))
  expect_equal(pk.calc.totdose(c(1, 2)), 3)
})

test_that("a dose-normalized value over a zero dose is NA and says why", {
  expect_equal(pk.calc.dn(0, 0), structure(NA_real_, exclude = "Dose is zero"))
  expect_equal(pk.calc.dn(1, 0), structure(NA_real_, exclude = "Dose is zero"))
})

test_that("ctrough for an interval with no finite end says so", {
  expect_equal(pk.calc.ctrough(1:5, 0:4, Inf), structure(NA_real_, exclude = "The interval has no finite end"))
})

test_that("ceoi names the input it refuses and keeps what gave a value", {
  expect_error(
    pk.calc.ceoi(conc = c(0, 5, 3), time = c(0, 1, 2), duration.dose = numeric(0)),
    class = "pknca_error_duration_dose_invalid",
    regexp = "Assertion on 'duration.dose' failed: Must have length 1.",
    fixed = TRUE
  )
  expect_error(
    pk.calc.ceoi(conc = c(0, 5, 3), time = c(0, 1, 2), duration.dose = 1, check = logical(0)),
    class = "pknca_error_check_invalid",
    regexp = "Assertion on 'check' failed: Must be TRUE or FALSE (one value, not NA).",
    fixed = TRUE
  )
  # What gave a value still gives it:  a logical duration is a number
  expect_equal(pk.calc.ceoi(conc = c(0, 5, 3), time = c(0, 1, 2), duration.dose = TRUE), 5)
})

test_that("pk.calc.vz requires equal lengths and handles degenerate inputs", {
  expect_equal(pk.calc.vz(cl = c(10, 20), lambda.z = c(0.5, 0.25)), c(20, 80))
  expect_equal(pk.calc.vz(cl = numeric(0), lambda.z = numeric(0)), numeric(0))
  # cl and lambda.z are both calculated, so a single value is not recycled
  expect_error(
    pk.calc.vz(cl = 10, lambda.z = c(0.5, 0.25)),
    class = "pknca_error_cl_lambdaz_length"
  )
  expect_error(
    pk.calc.vz(cl = c(10, 20), lambda.z = 0.5),
    class = "pknca_error_cl_lambdaz_length"
  )
  expect_error(
    pk.calc.vz(cl = numeric(0), lambda.z = 0.5),
    class = "pknca_error_cl_lambdaz_length"
  )
  expect_error(
    pk.calc.vz(cl = 10, lambda.z = numeric(0)),
    class = "pknca_error_cl_lambdaz_length"
  )
  expect_error(
    pk.calc.vz(cl = c(10, 20), lambda.z = c(0.5, 0.25, 0.1)),
    class = "pknca_error_cl_lambdaz_length"
  )
  expect_error(
    pk.calc.vz(cl = numeric(0), lambda.z = c(0.5, 0.25)),
    class = "pknca_error_cl_lambdaz_length"
  )
})

test_that("pk.calc.f requires equal-length AUCs and recycles scalar doses", {
  # Equal-length vectors
  res_vec <- pk.calc.f(
    dose1 = c(10, 20, 0, 10),
    auc1 = c(5, 10, 5, 0),
    dose2 = c(10, 40, 10, 10),
    auc2 = c(10, 40, 10, 10)
  )
  expect_equal(res_vec, c(2, 2, NA_real_, NA_real_))
  expect_null(attr(res_vec, "exclude"))

  # Scalar doses recycle to match equal-length auc1 and auc2
  expect_equal(
    pk.calc.f(dose1 = 10, auc1 = c(5, 10), dose2 = 20, auc2 = c(20, 10)),
    c(2, 0.5)
  )
  expect_equal(
    pk.calc.f(dose1 = c(10, 20), auc1 = c(5, 10), dose2 = 10, auc2 = c(10, 10)),
    c(2, 2)
  )
  expect_equal(
    pk.calc.f(dose1 = 10, auc1 = c(5, 10), dose2 = c(10, 20), auc2 = c(10, 10)),
    c(2, 0.5)
  )
  res_zero_dose <- pk.calc.f(
    dose1 = 0, auc1 = c(5, 10), dose2 = 10, auc2 = c(10, 20)
  )
  expect_identical(res_zero_dose, c(NA_real_, NA_real_))
  expect_null(attr(res_zero_dose, "exclude"))

  # Empty AUCs with empty or scalar doses return numeric(0)
  expect_identical(
    pk.calc.f(numeric(0), numeric(0), numeric(0), numeric(0)),
    numeric(0)
  )
  expect_identical(
    pk.calc.f(100, numeric(0), 50, numeric(0)),
    numeric(0)
  )
  expect_identical(
    pk.calc.f(0, numeric(0), NA_real_, numeric(0)),
    numeric(0)
  )
  expect_identical(
    pk.calc.f(numeric(0), numeric(0), 100, numeric(0)),
    numeric(0)
  )

  # Calculated auc1/auc2 are never recycled and mismatched lengths error
  expect_no_warning(
    expect_error(
      pk.calc.f(10, 5, 10, c(10, 20)),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 1, auc1: 1, dose2: 1, auc2: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(10, c(5, 10), 10, 20),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 1, auc1: 2, dose2: 1, auc2: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(c(10, 20), 5, 10, 20),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 2, auc1: 1, dose2: 1, auc2: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(10, 5, c(10, 20), 20),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 1, auc1: 1, dose2: 2, auc2: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(c(10, 20), c(5, 10, 15), 10, c(10, 20, 30)),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 2, auc1: 3, dose2: 1, auc2: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(10, c(5, 10), 10, c(10, 20, 30, 40)),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 1, auc1: 2, dose2: 1, auc2: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(numeric(0), 50, 100, 25),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 0, auc1: 1, dose2: 1, auc2: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(100, numeric(0), 100, 25),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 1, auc1: 0, dose2: 1, auc2: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(100, 50, numeric(0), 25),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 1, auc1: 1, dose2: 0, auc2: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(100, 50, 100, numeric(0)),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 1, auc1: 1, dose2: 1, auc2: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.f(c(10, 20), numeric(0), 100, numeric(0)),
      class = "pknca_error_f_length",
      regexp = "\\(dose1: 2, auc1: 0, dose2: 1, auc2: 0\\)\\."
    )
  )
})

test_that("pk.nca uses total dose for f.*, cl.*, mrt.iv.*, vz.*, vss.*, and totdose in two-dose intervals", {
  d_ev <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 12, 13, 16, 20, 24),
    conc = c(0, 10, 8, 4, 2, 1, 9, 5, 2.5, 1.25)
  )
  o_conc_ev <- PKNCAconc(d_ev, conc ~ time | ID)
  o_dose_two <- PKNCAdose(
    data.frame(ID = 1, time = c(0, 12), dose = c(50, 50)),
    dose ~ time | ID
  )
  res_ev <- as.data.frame(pk.nca(PKNCAdata(
    o_conc_ev, o_dose_two,
    intervals = data.frame(
      start = 0, end = 24,
      totdose = TRUE,
      cl.last = TRUE, cl.inf.obs = TRUE,
      vz.last = TRUE, vz.inf.obs = TRUE,
      vss.last = TRUE, vss.inf.obs = TRUE
    ),
    options = list(auc.method = "linear")
  )))
  vals_ev <- stats::setNames(res_ev$PPORRES, res_ev$PPTESTCD)
  auc_inf_expected <- 92.5 + 5 / log(2)
  lz_expected <- log(2) / 4
  expect_equal(vals_ev[["totdose"]], 100)
  expect_equal(vals_ev[["cl.last"]], 100 / 92.5, tolerance = 1e-10)
  expect_equal(vals_ev[["cl.inf.obs"]], 100 / auc_inf_expected, tolerance = 1e-10)
  expect_equal(vals_ev[["vz.last"]], (100 / 92.5) / lz_expected, tolerance = 1e-10)
  expect_equal(vals_ev[["vz.inf.obs"]], (100 / auc_inf_expected) / lz_expected, tolerance = 1e-10)
  expect_equal(vals_ev[["vss.last"]], (100 / 92.5) * (950 / 92.5), tolerance = 1e-10)
  expect_true(all(is.na(res_ev$exclude)))

  # IV infusion with two doses of 50 at t = 0 and t = 12 (duration = 1):
  # dose-weighted MIT = (50 * 0.5 + 50 * 12.5) / 100 = 6.5
  o_dose_ivi <- PKNCAdose(
    data.frame(ID = 1, time = c(0, 12), dose = c(50, 50)),
    dose ~ time | ID,
    route = "intravascular",
    duration = 1
  )
  res_ivi <- as.data.frame(pk.nca(PKNCAdata(
    o_conc_ev, o_dose_ivi,
    intervals = data.frame(start = 0, end = 24, mrt.iv.last = TRUE, mrt.ivmd.inf.obs = TRUE),
    options = list(auc.method = "linear")
  )))
  vals_ivi <- stats::setNames(res_ivi$PPORRES, res_ivi$PPTESTCD)
  expect_equal(vals_ivi[["mrt.iv.last"]], 950 / 92.5 - 6.5, tolerance = 1e-10)
  # The interval is two dosing intervals (tau = 12) long
  expect_equal(vals_ivi[["mrt.ivmd.inf.obs"]], NA_real_)

  # Bioavailability with two doses in both target (50 + 50 = 100) and reference (25 + 25 = 50)
  d_f_conc <- rbind(
    data.frame(
      ID = 1, trt = "IV",
      time = c(0, 1, 2, 4, 8, 12, 13, 16, 20, 24),
      conc = c(20, 14, 10, 6, 3, 1.5, 15, 8, 4, 2)
    ),
    data.frame(
      ID = 1, trt = "PO",
      time = c(0, 1, 2, 4, 8, 12, 13, 16, 20, 24),
      conc = c(0, 10, 8, 4, 2, 1, 9, 5, 2.5, 1.25)
    )
  )
  d_f_dose <- rbind(
    data.frame(ID = 1, trt = "IV", time = c(0, 12), dose = c(25, 25), route = "intravascular"),
    data.frame(ID = 1, trt = "PO", time = c(0, 12), dose = c(50, 50), route = "extravascular")
  )
  o_data_f <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_f_conc, conc ~ time | trt + ID),
      PKNCAdose(d_f_dose, dose ~ time | trt + ID, route = "route"),
      intervals = data.frame(
        trt = c("IV", "PO"),
        start = c(0, 0),
        end = c(24, 24),
        f.last = c(FALSE, TRUE),
        f.inf.obs = c(FALSE, TRUE),
        stringsAsFactors = FALSE
      ),
      group_ref = data.frame(trt = "IV"),
      options = list(auc.method = "linear")
    ),
    classes = "pknca_warning_interval_nothing_calculated"
  )
  res_f <- suppressMessages(as.data.frame(pk.nca(o_data_f)))
  f_last <- res_f[res_f$PPTESTCD == "f.last", , drop = FALSE]
  f_inf <- res_f[res_f$PPTESTCD == "f.inf.obs", , drop = FALSE]
  expect_equal(nrow(f_last), 1L)
  expect_equal(nrow(f_inf), 1L)
  expect_equal(f_last$PPORRES, (92.5 / 100) / (150.75 / 50), tolerance = 1e-10)
  expect_equal(
    f_inf$PPORRES,
    (auc_inf_expected / 100) / ((150.75 + 8 / log(2)) / 50),
    tolerance = 1e-10
  )
})

# The warnings that requesting many parameters together in one interval gives
two_dose_warning_classes <- c(
  "pknca_warning_deprecated_parameter",
  "pknca_warning_deprecated_sparse_parameter",
  "pknca_warning_interval_inconsistent_parameters",
  "pknca_warning_interval_nothing_calculated"
)

# pk.nca() results with the doses in `d_dose` (subject ID 1) and every one of
# `params` requested in one 0-24 interval; `...` goes to PKNCAdose()
two_dose_results <- function(o_conc, d_dose, params, ...) {
  intervals <- data.frame(start = 0, end = 24)
  intervals[params] <- TRUE
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID, ...)
  suppressMessages(suppressWarnings(
    as.data.frame(pk.nca(PKNCAdata(o_conc, o_dose, intervals = intervals))),
    classes = two_dose_warning_classes
  ))
}

# The values of pk.nca() results with one row per parameter, by parameter
two_dose_values <- function(res) {
  expect_equal(anyDuplicated(res$PPTESTCD), 0L)
  stats::setNames(res$PPORRES, res$PPTESTCD)
}

# Each of `params` has one finite value.  With the same total dose, a value
# calculated from the total is the same however the dose is split between the
# two doses (`even` and `split`); a value that weights each dose by its amount
# (`weighted`) is not.
expect_total_dose_values <- function(even, split, params, weighted) {
  for (p in params) {
    expect_true(p %in% names(even), info = p)
    expect_true(is.finite(even[p]), info = p)
    if (p %in% weighted) {
      expect_false(isTRUE(all.equal(split[[p]], even[[p]])), info = p)
    } else {
      expect_equal(split[[p]], even[[p]], info = p)
    }
  }
}

test_that("every parameter with a dose formal gives one value on a two-dose interval, from the total dose", {
  all_cols <- get.interval.cols()
  ns <- asNamespace("PKNCA")
  dose_formals <- c("dose", "dose1", "dose2", "time.dose")
  # Concentrations at one dose, and the parameters calculated from them on a
  # multi-dose interval (which resolves to the plain infusion basis)
  one_dose_params <- c(
    PKNCA:::parameter_deps_for_route("c0", route = "iv_infusion"),
    get.parameter.deps("ceoi")
  )

  ev_params <- character(0)
  iv_params <- character(0)
  one_dose_dose_params <- character(0)
  urine_params <- character(0)
  sparse_params <- character(0)
  f_params <- character(0)
  one_tau_params <- character(0)
  weighted <- character(0)

  for (nm in sort(names(all_cols))) {
    spec <- all_cols[[nm]]
    formal_names <- character(0)
    for (slot in c("FUN", "FUN_sparse")) {
      fun_nm <- spec[[slot]]
      if (is.character(fun_nm) && !is.na(fun_nm)) {
        expect_true(exists(fun_nm, envir = ns), info = nm)
        formal_names <- c(formal_names, names(formals(get(fun_nm, envir = ns))))
      }
    }
    if (!any(dose_formals %in% formal_names)) {
      next
    }
    # The IV mean residence times weight the time of each dose by its amount
    if (spec$FUN %in% c("pk.calc.mrt.iv", "pk.calc.mrt.md.iv")) {
      weighted <- c(weighted, nm)
    }
    if (is.na(spec$FUN)) {
      sparse_params <- c(sparse_params, nm)
    } else if (identical(spec$FUN, "pk.calc.mrt.md.iv")) {
      # Over one dosing interval only, which a two-dose interval is not
      one_tau_params <- c(one_tau_params, nm)
    } else if (nm %in% one_dose_params) {
      one_dose_dose_params <- c(one_dose_dose_params, nm)
    } else if ("dose1" %in% formal_names) {
      f_params <- c(f_params, nm)
    } else if (nm %in% get.parameter.deps("ae")) {
      urine_params <- c(urine_params, nm)
    } else if (grepl("iv", nm)) {
      iv_params <- c(iv_params, nm)
    } else {
      ev_params <- c(ev_params, nm)
    }
  }
  expect_equal(
    one_dose_dose_params,
    c("c0", "ceoi", "cl.iv.all", "cl.iv.inf.obs", "cl.iv.inf.pred",
      "cl.iv.last", "cl.iv.obs", "cl.iv.pred", "mrt.iv.all")
  )
  expect_equal(sparse_params, "cl.sparse.last")
  expect_equal(
    one_tau_params,
    c("mrt.ivmd.inf.obs", "mrt.ivmd.inf.pred", "mrt.ivmd.obs", "mrt.ivmd.pred")
  )
  expect_equal(urine_params, "fe")
  expect_equal(length(f_params), 12L)
  expect_true(all(c("aucint.last", "half.life", "totdose", "cmax.dn") %in% ev_params))
  expect_true(all(c("aucivint.last", "cl.ivint.last", "mrt.ivint.last") %in% iv_params))

  d_dose_even <- data.frame(ID = 1, time = c(0, 12), dose = c(50, 50))
  d_dose_split <- data.frame(ID = 1, time = c(0, 12), dose = c(20, 80))

  # Extravascular dense parameters
  d_ev <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 12, 13, 16, 20, 24),
    conc = c(1, 10, 8, 4, 2, 1, 9, 5, 2.5, 1.25)
  )
  co_ev <- PKNCAconc(d_ev, conc ~ time | ID)
  even <- two_dose_values(two_dose_results(co_ev, d_dose_even, ev_params))
  split <- two_dose_values(two_dose_results(co_ev, d_dose_split, ev_params))
  expect_total_dose_values(even, split, ev_params, weighted)
  expect_equal(even[["totdose"]], 100)
  for (p in ev_params) {
    spec <- all_cols[[p]]
    if (is_dose_normalized(spec)) {
      expect_equal(even[[p]], even[[spec$formalsmap$parameter]] / 100, info = p)
    } else if (identical(spec$FUN, "pk.calc.cl")) {
      expect_equal(even[[p]], 100 / even[[spec$formalsmap$auc]], info = p)
    }
  }

  # IV bolus parameters not calculated from C0
  d_iv <- data.frame(
    ID = 1,
    time = c(0, 0.5, 1, 2, 4, 8, 12, 12.5, 13, 16, 20, 24),
    conc = c(20, 16, 12, 8, 4, 2, 1, 18, 14, 6, 3, 1.5)
  )
  co_iv <- PKNCAconc(d_iv, conc ~ time | ID)
  even <- two_dose_values(two_dose_results(
    co_iv, d_dose_even, iv_params, route = "intravascular", duration = 0
  ))
  split <- two_dose_values(two_dose_results(
    co_iv, d_dose_split, iv_params, route = "intravascular", duration = 0
  ))
  expect_total_dose_values(even, split, iv_params, weighted)
  for (p in iv_params) {
    spec <- all_cols[[p]]
    if (identical(spec$FUN, "pk.calc.cl")) {
      expect_equal(even[[p]], 100 / even[[spec$formalsmap$auc]], info = p)
    }
  }

  # The steady-state MRT over an interval of two dosing intervals is NA with its
  # reason
  res_tau <- two_dose_results(
    co_iv, d_dose_even, one_tau_params,
    route = "intravascular", duration = 0
  )
  for (p in one_tau_params) {
    expect_equal(
      res_tau$exclude[res_tau$PPTESTCD == p],
      "The interval is not one dosing interval (end - start must equal tau)",
      info = p
    )
    expect_equal(res_tau$PPORRES[res_tau$PPTESTCD == p], NA_real_, info = p)
  }

  # A concentration at one dose is NA with its reason, as is every parameter
  # calculated from it
  res_one <- two_dose_results(
    co_iv, d_dose_even, one_dose_dose_params,
    route = "intravascular", duration = 0
  )
  for (p in one_dose_dose_params) {
    expect_equal(
      res_one$exclude[res_one$PPTESTCD == p],
      if (p %in% c("c0", "ceoi")) {
        "More than one dose in the interval (use one interval per dose)"
      } else {
        "More than one dose in the interval (use one interval per dose); c0 is not calculated"
      },
      info = p
    )
    expect_equal(res_one$PPORRES[res_one$PPTESTCD == p], NA_real_, info = p)
  }

  # Fraction excreted:  350 excreted of a total dose of 100
  d_u <- data.frame(ID = 1, time = c(0, 12), conc = c(2, 1), vol = c(100, 150), dur = c(12, 12))
  co_u <- PKNCAconc(d_u, conc ~ time | ID, volume = "vol", duration = "dur")
  even <- two_dose_values(two_dose_results(co_u, d_dose_even, urine_params))
  split <- two_dose_values(two_dose_results(co_u, d_dose_split, urine_params))
  expect_total_dose_values(even, split, urine_params, weighted)
  expect_equal(even[["fe"]], 3.5)

  # Bioavailability, with the doses split the same way for the IV reference
  d_f_conc <- rbind(
    data.frame(ID = 1, trt = "IV", time = d_ev$time, conc = c(20, 14, 10, 6, 3, 1.5, 15, 8, 4, 2)),
    data.frame(ID = 1, trt = "PO", time = d_ev$time, conc = d_ev$conc)
  )
  co_f <- PKNCAconc(d_f_conc, conc ~ time | trt + ID)
  iv_f <- data.frame(trt = c("IV", "PO"), start = 0, end = 24)
  iv_f[f_params] <- rep(list(c(FALSE, TRUE)), length(f_params))
  f_values <- list()
  for (dosing in c("even", "split")) {
    d_dose <- if (dosing == "even") d_dose_even else d_dose_split
    d_f_dose <- rbind(
      cbind(trt = "IV", d_dose, route = "intravascular"),
      cbind(trt = "PO", d_dose, route = "extravascular")
    )
    o_dose_f <- PKNCAdose(d_f_dose, dose ~ time | trt + ID, route = "route")
    res_f <- suppressMessages(suppressWarnings(
      as.data.frame(pk.nca(PKNCAdata(
        co_f, o_dose_f, intervals = iv_f, group_ref = data.frame(trt = "IV")
      ))),
      classes = two_dose_warning_classes
    ))
    f_values[[dosing]] <- two_dose_values(res_f[res_f$trt == "PO", ])
  }
  expect_total_dose_values(f_values$even, f_values$split, f_params, weighted)

  # Sparse parameters
  d_sp <- data.frame(
    ID = rep(1:3, each = 5),
    time = rep(c(0, 2, 8, 14, 24), 3),
    conc = c(0, 8, 2, 9, 1.5, 0, 10, 3, 8, 1.2, 0, 9, 2.5, 8.5, 1.4)
  )
  co_sp <- PKNCAconc(d_sp, conc ~ time | ID, sparse = TRUE)
  res_sp_even <- two_dose_results(
    co_sp, cbind(ID = rep(1:3, each = 2), d_dose_even[c(1:2, 1:2, 1:2), -1]),
    sparse_params
  )
  res_sp_split <- two_dose_results(
    co_sp, cbind(ID = rep(1:3, each = 2), d_dose_split[c(1:2, 1:2, 1:2), -1]),
    sparse_params
  )
  expect_equal(
    res_sp_split$PPORRES[res_sp_split$PPTESTCD == "cl.sparse.last"],
    res_sp_even$PPORRES[res_sp_even$PPTESTCD == "cl.sparse.last"]
  )
  expect_equal(
    res_sp_even$PPORRES[res_sp_even$PPTESTCD == "cl.sparse.last"],
    100 / res_sp_even$PPORRES[res_sp_even$PPTESTCD == "sparse_auclast"]
  )
})

test_that("IV bolus MRT and Vss use the C0-back-extrapolated basis while infusions stay on the plain basis", {
  # 1-cpt IV bolus: D = 100, V = 10, k = 0.2 -> truth CL = 2, MRT = 5, Vss = 10
  d_dose <- data.frame(ID = 1, time = 0, dose = 100)
  o_dose_bolus <- PKNCAdose(
    d_dose, dose ~ time | ID, route = "intravascular", duration = 0
  )
  tm <- c(0, 0.25, 0.5, 1, 2, 4, 6, 8, 12, 24)
  d_predose0 <- data.frame(
    ID = 1,
    time = tm,
    conc = ifelse(tm == 0, 0, 10 * exp(-0.2 * tm))
  )
  iv_single_obs <- data.frame(
    start = 0, end = Inf,
    cl.iv.inf.obs = TRUE, vz.iv.inf.obs = TRUE,
    mrt.iv.inf.obs = TRUE, mrt.iv.last = TRUE,
    vss.iv.inf.obs = TRUE, vss.iv.last = TRUE,
    kel.iv.inf.obs = TRUE, thalf.eff.iv.inf.obs = TRUE
  )
  iv_single_pred <- data.frame(
    start = 0, end = Inf,
    mrt.iv.inf.pred = TRUE, vss.iv.inf.pred = TRUE
  )
  res_predose0 <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_predose0, conc ~ time | ID),
    o_dose_bolus,
    intervals = iv_single_obs
  )))
  res_predose0_pred <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_predose0, conc ~ time | ID),
    o_dose_bolus,
    intervals = iv_single_pred
  )))
  val_predose0 <- stats::setNames(res_predose0$PPORRES, res_predose0$PPTESTCD)
  exc_predose0 <- stats::setNames(res_predose0$exclude, res_predose0$PPTESTCD)
  val_predose0_pred <- stats::setNames(
    res_predose0_pred$PPORRES, res_predose0_pred$PPTESTCD
  )
  expect_equal(val_predose0[["cl.iv.inf.obs"]], 2, tolerance = 0.05)
  expect_equal(val_predose0[["vz.iv.inf.obs"]], 10, tolerance = 0.05)
  expect_equal(val_predose0[["mrt.iv.inf.obs"]], 5, tolerance = 0.05)
  expect_equal(val_predose0_pred[["mrt.iv.inf.pred"]], 5, tolerance = 0.05)
  expect_equal(val_predose0[["vss.iv.inf.obs"]], 10, tolerance = 0.05)
  expect_equal(val_predose0_pred[["vss.iv.inf.pred"]], 10, tolerance = 0.05)
  expect_equal(val_predose0[["kel.iv.inf.obs"]], 0.2, tolerance = 0.01)
  expect_equal(val_predose0[["thalf.eff.iv.inf.obs"]], 5 * log(2), tolerance = 0.05)
  expect_equal(
    val_predose0[["mrt.iv.last"]],
    val_predose0[["aumcivlast"]] / val_predose0[["aucivlast"]]
  )
  expect_equal(
    val_predose0[["vss.iv.last"]],
    val_predose0[["cl.iv.last"]] * val_predose0[["mrt.iv.last"]]
  )
  expect_true(is.na(exc_predose0[["mrt.iv.inf.obs"]]))
  expect_true(is.na(exc_predose0[["vss.iv.inf.obs"]]))

  # Without a t = 0 row, the bolus values match (not NA) and carry no exclusion
  d_not0 <- d_predose0[d_predose0$time > 0, ]
  res_not0 <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_not0, conc ~ time | ID),
    o_dose_bolus,
    intervals = iv_single_obs
  ))))
  res_not0_pred <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_not0, conc ~ time | ID),
    o_dose_bolus,
    intervals = iv_single_pred
  ))))
  val_not0 <- stats::setNames(res_not0$PPORRES, res_not0$PPTESTCD)
  exc_not0 <- stats::setNames(res_not0$exclude, res_not0$PPTESTCD)
  for (p in c(
    "cl.iv.inf.obs", "mrt.iv.inf.obs", "mrt.iv.last",
    "vss.iv.inf.obs", "vss.iv.last",
    "kel.iv.inf.obs", "thalf.eff.iv.inf.obs"
  )) {
    expect_equal(val_not0[[p]], val_predose0[[p]], info = p)
    expect_true(is.na(exc_not0[[p]]), info = p)
  }
  val_not0_pred <- stats::setNames(res_not0_pred$PPORRES, res_not0_pred$PPTESTCD)
  exc_not0_pred <- stats::setNames(res_not0_pred$exclude, res_not0_pred$PPTESTCD)
  for (p in c("mrt.iv.inf.pred", "vss.iv.inf.pred")) {
    expect_equal(val_not0_pred[[p]], val_predose0_pred[[p]], info = p)
    expect_true(is.na(exc_not0_pred[[p]]), info = p)
  }

  # IV infusion (duration 2 h, D = 150, CL = 1.5, V = 10 -> truth MRT = 6.667, Vss = 10)
  cl_true <- 1.5
  v_true <- 10
  k_inf <- cl_true / v_true
  dur <- 2
  rate <- 150 / dur
  tm_inf <- c(0, 0.5, 1, 2, 3, 4, 6, 8, 12, 24, 36)
  conc_inf <- ifelse(
    tm_inf <= dur,
    rate / cl_true * (1 - exp(-k_inf * tm_inf)),
    rate / cl_true * (1 - exp(-k_inf * dur)) * exp(-k_inf * (tm_inf - dur))
  )
  d_inf <- data.frame(ID = 1, time = tm_inf, conc = conc_inf)
  o_dose_inf <- PKNCAdose(
    data.frame(ID = 1, time = 0, dose = 150, dur = dur),
    dose ~ time | ID,
    route = "intravascular",
    duration = "dur"
  )
  iv_inf <- data.frame(
    start = 0, end = Inf,
    cl.inf.obs = TRUE,
    mrt.iv.inf.obs = TRUE, mrt.iv.last = TRUE,
    vss.iv.inf.obs = TRUE, vss.iv.last = TRUE
  )
  res_inf <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_inf, conc ~ time | ID),
    o_dose_inf,
    intervals = iv_inf
  )))
  val_inf <- stats::setNames(res_inf$PPORRES, res_inf$PPTESTCD)
  expect_equal(val_inf[["mrt.iv.inf.obs"]], 6.685761, tolerance = 1e-5)
  expect_equal(val_inf[["vss.iv.inf.obs"]], 10.038344, tolerance = 1e-5)
  expect_equal(val_inf[["mrt.iv.inf.obs"]], 20 / 3, tolerance = 0.05)
  expect_equal(val_inf[["vss.iv.inf.obs"]], 10, tolerance = 0.05)
  expect_equal(val_inf[["mrt.iv.last"]], 6.500353, tolerance = 1e-5)
  expect_equal(val_inf[["vss.iv.last"]], 9.811694, tolerance = 1e-5)
  expect_equal(
    val_inf[["mrt.iv.inf.obs"]],
    val_inf[["aumcinf.obs"]] / val_inf[["aucinf.obs"]] - dur / 2
  )
  expect_equal(
    val_inf[["vss.iv.inf.obs"]],
    val_inf[["cl.inf.obs"]] * val_inf[["mrt.iv.inf.obs"]]
  )
  # Infusions do not expand or report C0-basis dependencies
  expect_false(any(c("c0", "aucivinf.obs", "aumcivinf.obs", "cl.iv.inf.obs") %in% res_inf$PPTESTCD))

  # Infusion interval table does not offer bolus-only mrt.iv.all / vss.iv.all
  inf_tab <- pknca_interval_table(
    0, 24, dosing = "single", route = "iv_infusion", auc_type = "all", tier = "all"
  )
  expect_false(any(inf_tab$mrt.iv.all %in% TRUE))
  expect_false(any(inf_tab$vss.iv.all %in% TRUE))

  # Steady-state IV bolus (k = 0.1, tau = 10, D = 1 -> truth CL = 0.1, MRT = 10, Vss = 1)
  k_ss <- 0.1
  tau <- 10
  tm_ss <- c(0, 0.5, 1, 2, 4, 6, 8, 10)
  conc_ss_full <- exp(-k_ss * tm_ss) / (1 - exp(-k_ss * tau))
  d_ss_trough <- data.frame(
    ID = 1,
    time = tm_ss,
    conc = ifelse(tm_ss == 0, conc_ss_full[length(tm_ss)], conc_ss_full)
  )
  o_dose_ss <- PKNCAdose(
    data.frame(ID = 1, time = c(-tau, 0), dose = 1),
    dose ~ time | ID,
    route = "intravascular",
    duration = 0
  )
  iv_ss_obs <- data.frame(
    start = 0, end = tau, tau = tau,
    cl.ivint.inf.obs = TRUE,
    mrt.ivmd.inf.obs = TRUE, vss.ivmd.inf.obs = TRUE
  )
  iv_ss_pred <- data.frame(
    start = 0, end = tau, tau = tau,
    mrt.ivmd.inf.pred = TRUE, vss.ivmd.inf.pred = TRUE
  )
  res_ss_trough <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_ss_trough, conc ~ time | ID),
    o_dose_ss,
    intervals = iv_ss_obs
  )))
  res_ss_trough_pred <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_ss_trough, conc ~ time | ID),
    o_dose_ss,
    intervals = iv_ss_pred
  )))
  val_ss <- stats::setNames(res_ss_trough$PPORRES, res_ss_trough$PPTESTCD)
  val_ss_pred <- stats::setNames(
    res_ss_trough_pred$PPORRES, res_ss_trough_pred$PPTESTCD
  )
  expect_equal(val_ss[["cl.ivint.inf.obs"]], 0.1, tolerance = 0.05)
  expect_equal(val_ss[["mrt.ivmd.inf.obs"]], 10, tolerance = 0.05)
  expect_equal(val_ss_pred[["mrt.ivmd.inf.pred"]], 10, tolerance = 0.05)
  expect_equal(val_ss[["vss.ivmd.inf.obs"]], 1, tolerance = 0.05)
  expect_equal(val_ss_pred[["vss.ivmd.inf.pred"]], 1, tolerance = 0.05)

  # Steady-state IV bolus with a predose trough before dose time (no t = 0
  # sample) and start_predose imputation matches the exact C0 basis
  d_ss_predose <- rbind(
    data.frame(ID = 1, time = -0.1, conc = conc_ss_full[length(tm_ss)]),
    d_ss_trough[d_ss_trough$time > 0, ]
  )
  iv_ss_imp_obs <- iv_ss_obs
  iv_ss_imp_obs$impute <- "start_predose"
  iv_ss_imp_pred <- iv_ss_pred
  iv_ss_imp_pred$impute <- "start_predose"
  res_ss_predose <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_ss_predose, conc ~ time | ID),
    o_dose_ss,
    intervals = iv_ss_imp_obs
  )))
  res_ss_predose_pred <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_ss_predose, conc ~ time | ID),
    o_dose_ss,
    intervals = iv_ss_imp_pred
  )))
  val_ss_predose <- stats::setNames(
    res_ss_predose$PPORRES, res_ss_predose$PPTESTCD
  )
  exc_ss_predose <- stats::setNames(
    res_ss_predose$exclude, res_ss_predose$PPTESTCD
  )
  for (p in c("mrt.ivmd.inf.obs", "vss.ivmd.inf.obs")) {
    expect_equal(val_ss_predose[[p]], val_ss[[p]], tolerance = 1e-6, info = p)
    expect_true(is.na(exc_ss_predose[[p]]), info = p)
  }
  val_ss_predose_pred <- stats::setNames(
    res_ss_predose_pred$PPORRES, res_ss_predose_pred$PPTESTCD
  )
  exc_ss_predose_pred <- stats::setNames(
    res_ss_predose_pred$exclude, res_ss_predose_pred$PPTESTCD
  )
  for (p in c("mrt.ivmd.inf.pred", "vss.ivmd.inf.pred")) {
    expect_equal(
      val_ss_predose_pred[[p]], val_ss_pred[[p]], tolerance = 1e-6, info = p
    )
    expect_true(is.na(exc_ss_predose_pred[[p]]), info = p)
  }

  # Degenerate bolus profiles: single post-dose point (c0 falls back to c1),
  # all-zero conc, and all-NA conc
  d_one <- data.frame(ID = 1, time = 1, conc = 10)
  res_one <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_one, conc ~ time | ID),
    o_dose_bolus,
    intervals = data.frame(
      start = 0, end = Inf, mrt.iv.last = TRUE, vss.iv.last = TRUE
    )
  ))))
  val_one <- stats::setNames(res_one$PPORRES, res_one$PPTESTCD)
  exc_one <- stats::setNames(res_one$exclude, res_one$PPTESTCD)
  expect_equal(val_one[["c0"]], 10)
  expect_equal(val_one[["mrt.iv.last"]], 0.5)
  expect_equal(val_one[["vss.iv.last"]], 5)
  expect_true(is.na(exc_one[["mrt.iv.last"]]))

  d_zero <- data.frame(ID = 1, time = c(0, 1, 2), conc = c(0, 0, 0))
  res_zero <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_zero, conc ~ time | ID),
    o_dose_bolus,
    intervals = data.frame(
      start = 0, end = Inf, mrt.iv.last = TRUE, vss.iv.last = TRUE
    )
  ))))
  val_zero <- stats::setNames(res_zero$PPORRES, res_zero$PPTESTCD)
  exc_zero <- stats::setNames(res_zero$exclude, res_zero$PPTESTCD)
  expect_true(is.na(val_zero[["mrt.iv.last"]]))
  expect_true(is.na(val_zero[["vss.iv.last"]]))
  expect_false(is.na(exc_zero[["mrt.iv.last"]]))

  d_na <- data.frame(ID = 1, time = c(0, 1, 2), conc = c(NA_real_, NA_real_, NA_real_))
  res_na <- as.data.frame(suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_na, conc ~ time | ID),
    o_dose_bolus,
    intervals = data.frame(
      start = 0, end = Inf, mrt.iv.last = TRUE, vss.iv.last = TRUE
    )
  ))))
  val_na <- stats::setNames(res_na$PPORRES, res_na$PPTESTCD)
  exc_na <- stats::setNames(res_na$exclude, res_na$PPTESTCD)
  expect_true(is.na(val_na[["mrt.iv.last"]]))
  expect_true(is.na(val_na[["vss.iv.last"]]))
  expect_false(is.na(exc_na[["mrt.iv.last"]]))
})
