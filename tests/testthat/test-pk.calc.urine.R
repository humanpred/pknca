test_that("pk.calc.volpk", {
  expect_equal(pk.calc.volpk(c(1, 2, 3)), 6)
  expect_equal(pk.calc.volpk(c(1, NA, 3)), NA_real_)
  expect_equal(pk.calc.volpk(NA), NA_real_)
  expect_equal(pk.calc.volpk(numeric()), NA_real_)
})

test_that("pk.calc.ae", {
  expect_equal(
    pk.calc.ae(conc=1:5, volume=1:5),
    sum((1:5)^2)
  )
  expect_equal(
    pk.calc.ae(conc = NA, volume = NA),
    structure(NA_real_, exclude = "All concentrations and volumes are missing")
  )
  expect_equal(
    pk.calc.ae(conc = c(1, NA), volume = c(1, NA)),
    structure(NA_real_, exclude = "1 of 2 concentrations and volumes are missing")
  )
  expect_equal(
    pk.calc.ae(conc = c(NA, NA), volume = c(1, 1)),
    structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  expect_equal(
    pk.calc.ae(conc = c(1, NA), volume = c(1, 1)),
    structure(NA_real_, exclude = "1 of 2 concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  expect_equal(
    pk.calc.ae(conc = c(1, 1), volume = c(NA, NA)),
    structure(NA_real_, exclude = "All volumes are missing")
  )
  expect_equal(
    pk.calc.ae(conc = c(1, 1), volume = c(NA, 1)),
    structure(NA_real_, exclude = "1 of 2 volumes are missing")
  )
  expect_equal(
    pk.calc.ae(conc = c(NA, NA, 1, 1), volume = c(NA, 1, NA, 1)),
    structure(NA_real_, exclude = "1 of 4 concentrations and volumes are missing; 1 of 4 concentrations are missing; 1 of 4 volumes are missing; At least one concentration associated with a collection volume was missing")
  )
  # Single point
  expect_equal(pk.calc.ae(conc = 3, volume = 10), 30)

  # Length mismatches (including scalar volume) error without warning
  expect_no_warning(
    expect_error(
      pk.calc.ae(conc = c(1, 2), volume = 10),
      class = "pknca_error_ae_length",
      regexp = "conc and volume must be the same length \\(conc: 2, volume: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ae(conc = 1, volume = c(10, 20)),
      class = "pknca_error_ae_length",
      regexp = "conc and volume must be the same length \\(conc: 1, volume: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ae(conc = c(1, 2), volume = c(10, 20, 30)),
      class = "pknca_error_ae_length",
      regexp = "conc and volume must be the same length \\(conc: 2, volume: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ae(conc = c(1, 2), volume = c(10, 20, 30, 40)),
      class = "pknca_error_ae_length",
      regexp = "conc and volume must be the same length \\(conc: 2, volume: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ae(conc = numeric(0), volume = 10),
      class = "pknca_error_ae_length",
      regexp = "conc and volume must be the same length \\(conc: 0, volume: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.ae(conc = 1, volume = numeric(0)),
      class = "pknca_error_ae_length",
      regexp = "conc and volume must be the same length \\(conc: 1, volume: 0\\)\\."
    )
  )
})

test_that("pk.calc.clr", {
  expect_equal(pk.calc.clr(ae = 1, auc = 10),
               0.1,
               info = "CLr is calculated correctly with both scalars")
  expect_equal(pk.calc.clr(ae = c(1, 2), auc = 10),
               0.3,
               info = "CLr sums ae when auc has length 1")
  expect_equal(pk.calc.clr(ae = c(1, 2), auc = c(1, 10)),
               c(1, 0.2),
               info = "CLr divides element-wise without summing when auc has length > 1")
  expect_identical(pk.calc.clr(ae = numeric(0), auc = numeric(0)), numeric(0))

  # Length mismatches error before arithmetic without summing or recycling
  expect_no_warning(
    expect_error(
      pk.calc.clr(ae = 1, auc = c(1, 10)),
      class = "pknca_error_clr_length",
      regexp = "ae and auc must be the same length unless auc has length 1 \\(ae: 1, auc: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.clr(ae = c(1, 2), auc = c(1, 2, 3)),
      class = "pknca_error_clr_length",
      regexp = "ae and auc must be the same length unless auc has length 1 \\(ae: 2, auc: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.clr(ae = c(1, 2), auc = c(1, 2, 3, 4)),
      class = "pknca_error_clr_length",
      regexp = "ae and auc must be the same length unless auc has length 1 \\(ae: 2, auc: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.clr(ae = numeric(0), auc = c(1, 10)),
      class = "pknca_error_clr_length",
      regexp = "ae and auc must be the same length unless auc has length 1 \\(ae: 0, auc: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.clr(ae = 1, auc = numeric(0)),
      class = "pknca_error_clr_length",
      regexp = "ae and auc must be the same length unless auc has length 1 \\(ae: 1, auc: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.clr(ae = c(1, 2), auc = numeric(0)),
      class = "pknca_error_clr_length",
      regexp = "ae and auc must be the same length unless auc has length 1 \\(ae: 2, auc: 0\\)\\."
    )
  )
})

test_that("pk.calc.clr() with a zero or negative AUC is NA with the reason", {
  expect_equal(pk.calc.clr(ae = 10, auc = 0), structure(NA_real_, exclude = "AUC is zero or negative"))
  expect_equal(pk.calc.clr(ae = 10, auc = -1), structure(NA_real_, exclude = "AUC is zero or negative"))
  expect_equal(pk.calc.clr(ae = c(4, 6), auc = 0), structure(NA_real_, exclude = "AUC is zero or negative"))
  # Missing inputs are NA without this reason
  expect_equal(pk.calc.clr(ae = 10, auc = NA_real_), NA_real_)
  expect_equal(pk.calc.clr(ae = NA_real_, auc = 5), NA_real_)
  # A longer result divides element-wise and has no reason attribute
  expect_equal(pk.calc.clr(ae = c(1, 2), auc = c(0, 10)), c(NA_real_, 0.2))
  expect_equal(pk.calc.clr(ae = c(1, 2), auc = c(-1, 10)), c(NA_real_, 0.2))
})

# Every registered renal clearance (those calculated by pk.calc.clr()) of a
# urine collection of 350 over 0 to 24 hours, with the plasma concentrations
# `conc_plasma`
clr_registry_results <- function(conc_plasma) {
  members <- names(get.interval.cols())
  members <- members[vapply(members, function(x) identical(get.interval.cols()[[x]]$FUN, "pk.calc.clr"), TRUE)]
  d_conc <-
    rbind(
      data.frame(PCSPEC = "plasma", time = c(0, 1, 2, 4, 8, 12, 24), conc = conc_plasma, vol = NA_real_),
      data.frame(PCSPEC = "urine", time = c(0, 24), conc = c(0, 350), vol = 1)
    )
  intervals <- data.frame(PCSPEC = c("plasma", "urine"), start = 0, end = 24, ae = c(FALSE, TRUE))
  for (member in members) {
    intervals[[member]] <- c(FALSE, TRUE)
  }
  # Every member in one interval mixes AUC bases and includes the deprecated
  # names, which PKNCAdata() warns about
  o_data <-
    suppressWarnings(PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | PCSPEC, volume = "vol"),
      PKNCAdose(data.frame(time = 0, dose = 100), dose ~ time),
      intervals = intervals
    ))
  d_res <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(o_data))))
  d_res <- d_res[d_res$PPTESTCD %in% members, ]
  list(members = members, results = d_res)
}

test_that("every registered renal clearance with a zero AUC is NA with the reason", {
  zero <- clr_registry_results(rep(0, 7))
  expect_setequal(
    zero$members,
    c(
      "clr.last", "clr.all", "clr.inf.obs", "clr.inf.pred", "clr.obs", "clr.pred",
      "clr.int.last", "clr.int.all", "clr.int.inf.obs", "clr.int.inf.pred"
    )
  )
  expect_setequal(zero$results$PPTESTCD, zero$members)
  expect_equal(zero$results$PPORRES, rep(NA_real_, length(zero$members)))
  expect_equal(zero$results$exclude, rep("AUC is zero or negative", length(zero$members)))
  # A positive AUC is unchanged:  350 over the plasma AUC
  conc_positive <- c(0, 6, 8, 6, 4, 2.5, 1)
  positive <- clr_registry_results(conc_positive)
  expect_equal(nrow(positive$results), length(positive$members))
  expect_true(all(is.na(positive$results$exclude)))
  clr_last <- positive$results$PPORRES[positive$results$PPTESTCD == "clr.last"]
  expect_equal(clr_last, 350/as.numeric(pk.calc.auc.last(conc = conc_positive, time = c(0, 1, 2, 4, 8, 12, 24))))
})

test_that("pk.calc.fe", {
  expect_equal(pk.calc.fe(1, 10),
               0.1,
               info="fe is calculated correctly with both scalars")
  expect_equal(pk.calc.fe(c(1, 2), 10),
               0.3,
               info="fe is calculated correctly with both vector/scalar")
})

test_that("pk.calc.fe excludes zero and missing doses and handles degenerate inputs", {
  expect_equal(pk.calc.fe(5, 0), structure(NA_real_, exclude = "Dose is zero"))
  expect_equal(pk.calc.fe(0, 0), structure(NA_real_, exclude = "Dose is zero"))
  expect_equal(pk.calc.fe(c(2, 3), 0), structure(NA_real_, exclude = "Dose is zero"))
  expect_equal(pk.calc.fe(10, NA_real_), structure(NA_real_, exclude = "Dose is missing"))
  expect_equal(pk.calc.fe(c(4, 6), NA_real_), structure(NA_real_, exclude = "Dose is missing"))
  expect_equal(pk.calc.fe(NA_real_, 0), NA_real_)
  expect_equal(pk.calc.fe(NA_real_, NA_real_), NA_real_)
  expect_equal(pk.calc.fe(numeric(0), 0), NA_real_)
  expect_identical(pk.calc.fe(numeric(0), numeric(0)), numeric(0))
  expect_equal(pk.calc.fe(c(5, 5), c(0, 10)), c(NA_real_, 0.5))
  expect_equal(pk.calc.fe(c(2, 6), c(10, 20)), c(0.2, 0.3))

  # Length mismatches error before arithmetic without summing or recycling
  expect_no_warning(
    expect_error(
      pk.calc.fe(10, numeric(0)),
      class = "pknca_error_fe_length",
      regexp = "ae and dose must be the same length unless dose has length 1 \\(ae: 1, dose: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.fe(1, c(10, 20)),
      class = "pknca_error_fe_length",
      regexp = "ae and dose must be the same length unless dose has length 1 \\(ae: 1, dose: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.fe(c(1, 2), c(10, 20, 30)),
      class = "pknca_error_fe_length",
      regexp = "ae and dose must be the same length unless dose has length 1 \\(ae: 2, dose: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.fe(c(1, 2), c(10, 20, 30, 40)),
      class = "pknca_error_fe_length",
      regexp = "ae and dose must be the same length unless dose has length 1 \\(ae: 2, dose: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.fe(numeric(0), c(10, 20)),
      class = "pknca_error_fe_length",
      regexp = "ae and dose must be the same length unless dose has length 1 \\(ae: 0, dose: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.fe(c(1, 2), numeric(0)),
      class = "pknca_error_fe_length",
      regexp = "ae and dose must be the same length unless dose has length 1 \\(ae: 2, dose: 0\\)\\."
    )
  )
})

test_that("fe uses the total dose in a two-dose interval and excludes zero or missing doses in pk.nca", {
  du <- data.frame(
    ID = 1,
    time = c(0, 12),
    conc = c(2, 1),
    vol = c(100, 150),
    dur = 12
  )
  o_conc <- PKNCAconc(du, conc ~ time | ID, volume = "vol", duration = "dur")
  iv <- data.frame(start = 0, end = 24, fe = TRUE)

  # Two doses in one interval: sum(ae) / sum(dose) = 350 / 100 = 3.5
  res_two <- as.data.frame(pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(ID = 1, time = c(0, 12), dose = c(50, 50)), dose ~ time | ID),
    intervals = iv
  )))
  vals_two <- stats::setNames(res_two$PPORRES, res_two$PPTESTCD)
  expect_equal(vals_two[["totdose"]], 100)
  expect_equal(vals_two[["ae"]], 350)
  expect_equal(vals_two[["fe"]], 3.5)
  expect_true(all(is.na(res_two$exclude)))

  # Single dose
  res_one <- as.data.frame(pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(ID = 1, time = 0, dose = 100), dose ~ time | ID),
    intervals = iv
  )))
  expect_equal(res_one$PPORRES[res_one$PPTESTCD == "fe"], 3.5)

  # Zero dose -> NA with "Dose is zero"
  res_zero <- as.data.frame(pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(ID = 1, time = 0, dose = 0), dose ~ time | ID),
    intervals = iv
  )))
  row_zero <- res_zero[res_zero$PPTESTCD == "fe", , drop = FALSE]
  expect_equal(row_zero$PPORRES, NA_real_)
  expect_equal(row_zero$exclude, "Dose is zero")

  # Missing dose -> NA with "Dose is missing"
  res_na <- as.data.frame(pk.nca(PKNCAdata(
    o_conc,
    PKNCAdose(data.frame(ID = 1, time = 0, dose = NA_real_), dose ~ time | ID),
    intervals = iv
  )))
  row_na <- res_na[res_na$PPTESTCD == "fe", , drop = FALSE]
  expect_equal(row_na$PPORRES, NA_real_)
  expect_equal(row_na$exclude, "Dose is missing")

  # No dose in the interval -> NA with "Dose is missing"
  du_later <- data.frame(
    ID = 1,
    time = c(24, 36),
    conc = c(2, 1),
    vol = c(100, 150),
    dur = 12
  )
  o_conc_later <- PKNCAconc(du_later, conc ~ time | ID, volume = "vol", duration = "dur")
  res_nodose <- as.data.frame(pk.nca(PKNCAdata(
    o_conc_later,
    PKNCAdose(data.frame(ID = 1, time = 0, dose = 100), dose ~ time | ID),
    intervals = data.frame(start = 24, end = 48, fe = TRUE)
  )))
  row_nodose <- res_nodose[res_nodose$PPTESTCD == "fe", , drop = FALSE]
  expect_equal(row_nodose$PPORRES, NA_real_)
  expect_equal(row_nodose$exclude, "Dose is missing")
})

test_that("pk.calc.ertlst", {
  # All NA
  expect_equal(
    pk.calc.ertlst(conc = c(NA, NA), volume = c(1, 1), time = c(0, 1), duration.conc = c(1, 1)),
    structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  expect_equal(
    pk.calc.ertlst(conc = c(NA, NA), volume = c(NA, NA), time = c(0, 1), duration.conc = c(1, 1)),
    structure(NA_real_, exclude = "All concentrations and volumes are missing")
  )
  # A collection with a volume and no concentration has an unknown amount, so
  # the rate is unknown
  expect_equal(
    pk.calc.ertlst(conc = c(0, NA), volume = c(1, 1), time = c(0, 1), duration.conc = c(1, 1)),
    structure(NA_real_, exclude = "1 of 2 concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  # All 0 with a missing volume:  the concentration is known, so the rate is
  expect_equal(
    pk.calc.ertlst(conc = c(0, 0), volume = c(1, NA), time = c(0, 1), duration.conc = c(1, 1)),
    structure(0, exclude = "1 of 2 volumes are missing")
  )
  # Normal case
  expect_equal(
    pk.calc.ertlst(conc = c(1, 2, 0), volume = c(1, 1, 1), time = c(0, 1, 2), duration.conc = c(1, 1, 1)),
    max(c(0, 1) + 1/2)
  )
})

test_that("pk.calc.ermax", {
  # All NA
  expect_equal(
    pk.calc.ermax(conc = c(NA, NA), volume = c(1, 1), time = c(0, 1), duration.conc = c(1, 1)),
    structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  # Concentrations present but all volumes NA → all er values are NA
  expect_equal(
    pk.calc.ermax(conc = c(1, 2), volume = c(NA, NA), time = c(0, 1), duration.conc = c(1, 1)),
    structure(NA_real_, exclude = "All volumes are missing")
  )
  # Normal case
  expect_equal(
    pk.calc.ermax(conc = c(1, 2, 3), volume = c(2, 2, 2), time = c(0, 1, 2), duration.conc = c(2, 2, 2)),
    max(c(1, 2, 3) * 2 / 2)
  )
})

test_that("pk.calc.ertmax", {
  # All NA or 0
  expect_equal(
    pk.calc.ertmax(conc = c(NA, 0), volume = c(1, 1), time = c(0, 1), duration.conc = c(1, 1)),
    structure(NA_real_, exclude = "1 of 2 concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  # Normal case, last tmax
  expect_equal(
    pk.calc.ertmax(conc = c(1, 3, 2), volume = c(2, 2, 2), time = c(0, 1, 2), duration.conc = c(2, 2, 2), first.tmax = FALSE),
    (1 + 2/2)
  )
  # Normal case, first tmax
  expect_equal(
    pk.calc.ertmax(conc = c(1, 3, 2), volume = c(2, 2, 2), time = c(0, 1, 2), duration.conc = c(2, 2, 2), first.tmax = TRUE),
    (1 + 2/2)
  )
  # Multiple maxima
  expect_equal(
    pk.calc.ertmax(conc = c(1, 3, 3), volume = c(2, 2, 2), time = c(0, 1, 2), duration.conc = c(2, 2, 2), first.tmax = TRUE),
    (1 + 2/2)
  )
  expect_equal(
    pk.calc.ertmax(conc = c(1, 3, 3), volume = c(2, 2, 2), time = c(0, 1, 2), duration.conc = c(2, 2, 2), first.tmax = FALSE),
    (2 + 2/2)
  )
})

test_that("generate_missing_messages and urine missing helpers enforce equal lengths", {
  # Ensure that the deparse(substitute()) methods work
  conc <- NA_real_
  volume <- NA_real_
  expect_equal(
    as.character(PKNCA:::generate_missing_messages(conc, volume)),
    "All conc and volume are missing"
  )
  expect_no_warning(
    expect_error(
      PKNCA:::generate_missing_messages(c(1, NA), 1),
      class = "pknca_error_urine_length",
      regexp = "a and b must be the same length \\(a: 2, b: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      PKNCA:::urine_collection_amount_missing(c(1, NA), 1),
      class = "pknca_error_urine_length",
      regexp = "conc and volume must be the same length \\(conc: 2, volume: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      PKNCA:::urine_missing_messages(c(1, NA), c(1, 2, 3)),
      class = "pknca_error_urine_length",
      regexp = "conc and volume must be the same length \\(conc: 2, volume: 3\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      PKNCA:::urine_rate_result(1, conc = c(1, NA), volume = 1, message_all = character()),
      class = "pknca_error_urine_length",
      regexp = "conc and volume must be the same length \\(conc: 2, volume: 1\\)\\."
    )
  )
})

test_that("zero-length input gives NA rather than zero (issue 601)", {
  # pk.calc.ae() also attaches the reason for the exclusion
  ae_empty <- pk.calc.ae(conc = numeric(0), volume = numeric(0))
  expect_equal(as.numeric(ae_empty), NA_real_)
  expect_match(attr(ae_empty, "exclude"), "missing")
  expect_equal(as.numeric(pk.calc.ae(conc = NULL, volume = NULL)), NA_real_)
  expect_equal(pk.calc.clr(ae = numeric(0), auc = 10), NA_real_)
  expect_equal(pk.calc.fe(ae = numeric(0), dose = 100), NA_real_)
  # Unchanged for real input
  expect_equal(pk.calc.ae(conc = c(1, 2), volume = c(10, 10)), 30)
  expect_equal(pk.calc.clr(ae = c(5, 5), auc = 10), 1)
  expect_equal(pk.calc.fe(ae = c(5, 5), dose = 100), 0.1)
})

test_that("pk.calc.erint", {
  # The amount recovered divided by the duration of the interval, not by the
  # sum of the collection durations
  expect_equal(pk.calc.erint(ae = 3000, start = 0, end = 24), 125)
  expect_equal(pk.calc.erint(ae = 3000, start = 12, end = 24), 250)
  expect_equal(pk.calc.erint(ae = 0, start = 0, end = 24), 0)
})

test_that("pk.calc.erint has no answer for an interval ending at infinity", {
  expect_equal(
    pk.calc.erint(ae = 3000, start = 0, end = Inf),
    structure(
      NA_real_,
      exclude = "Excretion rate is not defined for an interval ending at infinity"
    )
  )
})

test_that("pk.calc.erint handles vector, recycled scalar, and empty inputs", {
  expect_equal(pk.calc.erint(c(3000, 6000), 0, 24), c(125, 250))
  expect_equal(pk.calc.erint(c(3000, 3000), c(0, 12), c(24, 24)), c(125, 250))
  expect_equal(pk.calc.erint(c(3000, 3000), c(0, 12), 24), c(125, 250))
  expect_equal(pk.calc.erint(c(3000, 3000), 0, c(12, 24)), c(250, 125))
  res_inf_vec <- pk.calc.erint(c(3000, 6000), 0, c(24, Inf))
  expect_equal(res_inf_vec, c(125, NA_real_))
  expect_null(attr(res_inf_vec, "exclude"))
  res_inf_scalar <- pk.calc.erint(c(3000, 6000), 0, Inf)
  expect_identical(res_inf_scalar, c(NA_real_, NA_real_))
  expect_null(attr(res_inf_scalar, "exclude"))

  # Empty ae with scalar or empty start/end returns numeric(0)
  expect_identical(pk.calc.erint(numeric(), 0, 24), numeric(0))
  expect_identical(pk.calc.erint(numeric(), 0, Inf), numeric(0))
  expect_identical(pk.calc.erint(numeric(), numeric(), numeric()), numeric(0))
})

test_that("pk.calc.erint propagates a missing amount", {
  expect_equal(pk.calc.erint(ae = NA_real_, start = 0, end = 24), NA_real_)
  expect_equal(pk.calc.erint(ae = 3000, start = NA_real_, end = 24), NA_real_)
  expect_equal(pk.calc.erint(ae = 3000, start = 0, end = NA_real_), NA_real_)
})

test_that("pk.calc.erint validates numeric start/end and argument lengths with classed errors", {
  expect_error(
    pk.calc.erint(ae = 10, start = "0", end = 2),
    class = "pknca_error_interval_start_invalid"
  )
  expect_error(
    pk.calc.erint(ae = 10, start = 0, end = "2"),
    class = "pknca_error_interval_end_invalid"
  )
  expect_no_warning(
    expect_error(
      pk.calc.erint(ae = 10, start = 0, end = c(1, 2)),
      class = "pknca_error_erint_length",
      regexp = "start and end must each be length 1 or the same length as ae \\(ae: 1, start: 1, end: 2\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.erint(ae = 10, start = c(0, 1), end = 2),
      class = "pknca_error_erint_length",
      regexp = "start and end must each be length 1 or the same length as ae \\(ae: 1, start: 2, end: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.erint(ae = c(10, 20), start = c(0, 1, 2), end = 24),
      class = "pknca_error_erint_length",
      regexp = "start and end must each be length 1 or the same length as ae \\(ae: 2, start: 3, end: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.erint(ae = c(10, 20), start = 0, end = c(1, 2, 3, 4)),
      class = "pknca_error_erint_length",
      regexp = "start and end must each be length 1 or the same length as ae \\(ae: 2, start: 1, end: 4\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.erint(ae = 3000, start = numeric(), end = 24),
      class = "pknca_error_erint_length",
      regexp = "start and end must each be length 1 or the same length as ae \\(ae: 1, start: 0, end: 1\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.erint(ae = 3000, start = 0, end = numeric()),
      class = "pknca_error_erint_length",
      regexp = "start and end must each be length 1 or the same length as ae \\(ae: 1, start: 1, end: 0\\)\\."
    )
  )
  expect_no_warning(
    expect_error(
      pk.calc.erint(ae = numeric(), start = c(0, 12), end = 24),
      class = "pknca_error_erint_length",
      regexp = "start and end must each be length 1 or the same length as ae \\(ae: 0, start: 2, end: 1\\)\\."
    )
  )
})

test_that("pk.calc.erlst", {
  conc <- c(10, 20, 5, 1)
  volume <- c(100, 50, 200, 100)
  time <- c(0, 4, 8, 12)
  duration.conc <- c(4, 4, 4, 12)
  # Excretion rates are 250, 250, 250, 8.333...
  expect_equal(
    pk.calc.erlst(conc, volume, time, duration.conc),
    100 / 12
  )
})

test_that("pk.calc.erlst uses the collection midpoint to order, matching ertlst", {
  # Collections given out of order; the last by midpoint is the one at time 8
  conc <- c(1, 3, 2)
  volume <- c(100, 100, 100)
  time <- c(0, 8, 4)
  duration.conc <- c(4, 4, 4)
  expect_equal(pk.calc.erlst(conc, volume, time, duration.conc), 75)
  expect_equal(pk.calc.ertlst(conc, volume, time, duration.conc), 10)
})

test_that("pk.calc.erlst ignores trailing zero excretion rates", {
  conc <- c(10, 0, 0)
  volume <- c(100, 100, 100)
  time <- c(0, 4, 8)
  duration.conc <- c(4, 4, 4)
  expect_equal(pk.calc.erlst(conc, volume, time, duration.conc), 250)
})

test_that("pk.calc.erlst is 0 when no collection has a positive rate", {
  # Matches pk.calc.ertlst(), which also gives 0 in this case
  expect_equal(pk.calc.erlst(c(0, 0), c(1, 1), c(0, 4), c(4, 4)), 0)
  expect_equal(pk.calc.ertlst(c(0, 0), c(1, 1), c(0, 4), c(4, 4)), 0)
})

test_that("pk.calc.erlst gives NA when everything is missing", {
  expect_equal(
    pk.calc.erlst(c(NA, NA), c(1, 1), c(0, 4), c(4, 4)),
    structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  # Zero-length input is reported the same way as by the sibling parameters
  expect_equal(
    pk.calc.erlst(numeric(), numeric(), numeric(), numeric()),
    pk.calc.ermax(numeric(), numeric(), numeric(), numeric())
  )
})

test_that("erint and erlst use the CDISC codes for their calculations", {
  ic <- get.interval.cols()
  expect_equal(ic$erint$pptestcd_cdisc, "ERINT")
  expect_equal(ic$erint$pptest_cdisc, "Excret Rate from T1 to T2")
  expect_equal(ic$erlst$pptestcd_cdisc, "ERLST")
  expect_equal(ic$erlst$pptest_cdisc, "Last Meas Excretion Rate")
})

test_that("the excretion parameter CDISC names match the standard", {
  # ertlst and ertmax both return the collection midpoint, which is what the
  # CDISC names say; volpk returns the summed volume
  ic <- get.interval.cols()
  expect_equal(ic$ertlst$pptest_cdisc, "Midpoint of Interval of Last Nonzero ER")
  expect_equal(ic$ertmax$pptest_cdisc, "Midpoint of Interval of Maximum ER")
  expect_equal(ic$volpk$pptest_cdisc, "Sum of Urine Vol")
})

test_that("erint and erlst are calculated by pk.nca()", {
  d_conc <-
    data.frame(
      conc = c(10, 20, 5, 1),
      time = c(0, 4, 8, 12),
      volume = c(100, 50, 200, 100),
      duration = 4,
      ID = 1
    )
  d_dose <- data.frame(dose = 100, time = 0, ID = 1)
  o_conc <-
    PKNCAconc(d_conc, conc ~ time | ID, volume = "volume", duration = "duration")
  o_dose <- PKNCAdose(d_dose, dose ~ time | ID)
  o_data <-
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = 24, erint = TRUE, erlst = TRUE, ae = TRUE)
    )
  result <- as.data.frame(pk.nca(o_data))
  expect_setequal(result$PPTESTCD, c("erint", "erlst", "ae"))
  ae <- result$PPORRES[result$PPTESTCD == "ae"]
  expect_equal(result$PPORRES[result$PPTESTCD == "erint"], ae / 24)
  expect_equal(result$PPORRES[result$PPTESTCD == "erlst"], 100 / 4)
})

test_that("every excretion rate is NA when a collection with a volume has no concentration", {
  reason <- "1 of 3 concentrations are missing; At least one concentration associated with a collection volume was missing"
  args <- list(conc = c(40, NA, 10), volume = c(1, 2, 3), time = c(0, 2, 4), duration.conc = c(2, 2, 2))
  for (fun in c("pk.calc.ertlst", "pk.calc.ermax", "pk.calc.ertmax", "pk.calc.erlst")) {
    expect_equal(do.call(fun, args), structure(NA_real_, exclude = reason), info = fun)
  }
  # A missing volume with a known concentration leaves the rates calculated
  # from the other collections, with the reason, as before
  args_volume <- list(conc = c(40, 5, 10), volume = c(1, NA, 3), time = c(0, 2, 4), duration.conc = c(2, 2, 2))
  expect_equal(pk.calc.ermax(conc = args_volume$conc, volume = args_volume$volume, time = args_volume$time, duration.conc = args_volume$duration.conc), structure(20, exclude = "1 of 3 volumes are missing"))
  # A collection missing both its concentration and its volume is not one with
  # a volume:  the rates are calculated from the others, as before
  expect_equal(
    pk.calc.ermax(conc = c(40, NA, 10), volume = c(1, NA, 3), time = c(0, 2, 4), duration.conc = c(2, 2, 2)),
    structure(20, exclude = "1 of 3 concentrations and volumes are missing")
  )
})

test_that("urine excretion-rate functions require equal lengths and handle degenerate inputs", {
  # Single point gives exact values
  expect_equal(pk.calc.ertlst(2, 10, 0, 4), 2)
  expect_equal(pk.calc.ermax(2, 10, 0, 4), 5)
  expect_equal(pk.calc.ertmax(2, 10, 0, 4), 2)
  expect_equal(pk.calc.erlst(2, 10, 0, 4), 5)

  # All-empty inputs return NA_real_ consistently across all four functions
  expected_empty <- pk.calc.ermax(numeric(), numeric(), numeric(), numeric())
  expect_identical(as.numeric(expected_empty), NA_real_)
  expect_equal(pk.calc.ertlst(numeric(), numeric(), numeric(), numeric()), expected_empty)
  expect_equal(pk.calc.ertmax(numeric(), numeric(), numeric(), numeric()), expected_empty)
  expect_equal(pk.calc.erlst(numeric(), numeric(), numeric(), numeric()), expected_empty)

  funs <- list(
    ertlst = list(fn = pk.calc.ertlst, cls = "pknca_error_ertlst_length"),
    ermax = list(fn = pk.calc.ermax, cls = "pknca_error_ermax_length"),
    ertmax = list(fn = pk.calc.ertmax, cls = "pknca_error_ertmax_length"),
    erlst = list(fn = pk.calc.erlst, cls = "pknca_error_erlst_length")
  )
  for (nm in names(funs)) {
    fn <- funs[[nm]]$fn
    cls <- funs[[nm]]$cls
    # Scalar volume is not recycled
    expect_no_warning(
      expect_error(
        fn(c(1, 2), 10, c(0, 4), c(4, 4)),
        class = cls,
        regexp = "\\(conc: 2, volume: 1, time: 2, duration\\.conc: 2\\)\\."
      )
    )
    # Scalar duration.conc is not recycled
    expect_no_warning(
      expect_error(
        fn(c(1, 2), c(10, 20), c(0, 4), 4),
        class = cls,
        regexp = "\\(conc: 2, volume: 2, time: 2, duration\\.conc: 1\\)\\."
      )
    )
    # Scalar conc is not recycled
    expect_no_warning(
      expect_error(
        fn(1, c(10, 20), c(0, 4), c(4, 4)),
        class = cls,
        regexp = "\\(conc: 1, volume: 2, time: 2, duration\\.conc: 2\\)\\."
      )
    )
    # Scalar time is not recycled
    expect_no_warning(
      expect_error(
        fn(c(1, 2), c(10, 20), 0, c(4, 4)),
        class = cls,
        regexp = "\\(conc: 2, volume: 2, time: 1, duration\\.conc: 2\\)\\."
      )
    )
    # Mismatched vectors > 1 (non-multiple and multiple)
    expect_no_warning(
      expect_error(
        fn(c(1, 2), c(10, 20, 30), c(0, 4), c(4, 4)),
        class = cls,
        regexp = "\\(conc: 2, volume: 3, time: 2, duration\\.conc: 2\\)\\."
      )
    )
    expect_no_warning(
      expect_error(
        fn(c(1, 2), c(10, 20), c(0, 4, 8, 12), c(4, 4)),
        class = cls,
        regexp = "\\(conc: 2, volume: 2, time: 4, duration\\.conc: 2\\)\\."
      )
    )
    # Empty paired with scalar or vector errors
    expect_no_warning(
      expect_error(
        fn(numeric(), 10, numeric(), 4),
        class = cls,
        regexp = "\\(conc: 0, volume: 1, time: 0, duration\\.conc: 1\\)\\."
      )
    )
    expect_no_warning(
      expect_error(
        fn(c(1, 2), numeric(), c(0, 4), c(4, 4)),
        class = cls,
        regexp = "\\(conc: 2, volume: 0, time: 2, duration\\.conc: 2\\)\\."
      )
    )
  }
})

test_that("pk.nca calculates clr.* cleanly with two doses in target and reference intervals", {
  d_conc <- rbind(
    data.frame(
      ID = 1,
      matrix = "plasma",
      time = c(0, 1, 2, 4, 8, 12, 13, 16, 20, 24),
      conc = c(0, 10, 8, 4, 2, 1, 9, 5, 2.5, 1.25),
      vol = NA_real_,
      dur = 0
    ),
    data.frame(
      ID = 1,
      matrix = "urine",
      time = c(0, 12),
      conc = c(2, 1),
      vol = c(100, 150),
      dur = c(12, 12)
    )
  )
  d_dose <- rbind(
    data.frame(ID = 1, matrix = "plasma", time = c(0, 12), dose = c(50, 50)),
    data.frame(ID = 1, matrix = "urine", time = c(0, 12), dose = c(50, 50))
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | matrix + ID, volume = "vol", duration = "dur")
  o_dose <- PKNCAdose(d_dose, dose ~ time | matrix + ID)
  iv <- data.frame(
    matrix = c("plasma", "urine"),
    start = c(0, 0),
    end = c(24, 24),
    clr.last = c(FALSE, TRUE),
    clr.inf.obs = c(FALSE, TRUE),
    stringsAsFactors = FALSE
  )
  o_data <- suppressWarnings(
    PKNCAdata(
      o_conc, o_dose,
      intervals = iv,
      group_ref = data.frame(matrix = "plasma"),
      options = list(auc.method = "linear")
    ),
    classes = "pknca_warning_interval_nothing_calculated"
  )
  res <- suppressMessages(as.data.frame(pk.nca(o_data)))
  clr_last <- res[res$PPTESTCD == "clr.last", , drop = FALSE]
  clr_inf <- res[res$PPTESTCD == "clr.inf.obs", , drop = FALSE]
  expect_equal(nrow(clr_last), 1L)
  expect_equal(nrow(clr_inf), 1L)
  expect_equal(clr_last$PPORRES, 350 / 92.5, tolerance = 1e-10)
  expect_equal(clr_inf$PPORRES, 350 / (92.5 + 5 / log(2)), tolerance = 1e-10)
  expect_true(is.na(clr_last$exclude))
  expect_true(is.na(clr_inf$exclude))
})
