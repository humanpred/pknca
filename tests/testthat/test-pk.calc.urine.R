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
  expect_warning(
    expect_equal(
      pk.calc.ae(conc = NA, volume = NA),
      structure(NA_real_, exclude = "All concentrations and volumes are missing")
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(
    pk.calc.ae(conc = c(1, NA), volume = c(1, NA)),
    structure(NA_real_, exclude = "1 of 2 concentrations and volumes are missing")
  )
  expect_warning(
    expect_equal(
      pk.calc.ae(conc = c(NA, NA), volume = c(1, 1)),
      structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
    ),
    class = "pknca_warning_all_concentration_missing"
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
})

test_that("pk.calc.clr", {
  expect_equal(pk.calc.clr(ae=1, auc=10),
               0.1,
               info="CLr is calculated correctly with both scalars")
  expect_equal(pk.calc.clr(ae=c(1, 2), auc=10),
               0.3,
               info="CLr is calculated correctly with a vector Ae and a scalar AUC")
  expect_equal(pk.calc.clr(ae=c(1, 2), auc=c(1, 10)),
               c(3, 0.3),
               info="CLr is calculated correctly with both vectors (but that is not the likely calculation method)")
})

test_that("pk.calc.clr() with a zero or negative AUC is NA with the reason", {
  expect_equal(pk.calc.clr(ae = 10, auc = 0), structure(NA_real_, exclude = "AUC is zero or negative"))
  expect_equal(pk.calc.clr(ae = 10, auc = -1), structure(NA_real_, exclude = "AUC is zero or negative"))
  expect_equal(pk.calc.clr(ae = c(4, 6), auc = 0), structure(NA_real_, exclude = "AUC is zero or negative"))
  # Missing inputs are NA without this reason
  expect_equal(pk.calc.clr(ae = 10, auc = NA_real_), NA_real_)
  expect_equal(pk.calc.clr(ae = NA_real_, auc = 5), NA_real_)
  # A longer result has no reason, which would also describe its other values
  expect_equal(pk.calc.clr(ae = c(1, 2), auc = c(0, 10)), c(NA, 0.3))
  expect_equal(pk.calc.clr(ae = c(1, 2), auc = c(-1, 10)), c(NA, 0.3))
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
  expect_equal(pk.calc.fe(10, numeric(0)), numeric(0))
  expect_equal(pk.calc.fe(c(5, 5), c(0, 10)), c(NA_real_, 1))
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
  expect_warning(
    expect_equal(
      pk.calc.ertlst(conc = c(NA, NA), volume = c(1, 1), time = c(0, 1), duration.conc = c(1, 1)),
      structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_warning(
    expect_equal(
      pk.calc.ertlst(conc = c(NA, NA), volume = c(NA, NA), time = c(0, 1), duration.conc = c(1, 1)),
      structure(NA_real_, exclude = "All concentrations and volumes are missing")
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  # A collection with a volume and no concentration has an unknown amount, so
  # the rate is unknown
  expect_equal(
    pk.calc.ertlst(conc = c(0, NA), volume = c(1, 1), time = c(0, 1), duration.conc = c(1, 1)),
    structure(NA_real_, exclude = "1 of 2 concentrations are missing; At least one concentration associated with a collection volume was missing")
  )
  # All 0 with a missing volume: follows tlast in plasma for all-BLQ urine
  expect_equal(
    pk.calc.ertlst(
      conc = c(0, 0),
      volume = c(1, NA),
      time = c(0, 1),
      duration.conc = c(1, 1)
    ),
    structure(
      NA_real_,
      exclude = "1 of 2 volumes are missing; No concentration is above zero"
    )
  )
  # Normal case
  expect_equal(
    pk.calc.ertlst(conc = c(1, 2, 0), volume = c(1, 1, 1), time = c(0, 1, 2), duration.conc = c(1, 1, 1)),
    max(c(0, 1) + 1/2)
  )
})

test_that("pk.calc.ermax", {
  # All NA
  expect_warning(
    expect_equal(
      pk.calc.ermax(conc = c(NA, NA), volume = c(1, 1), time = c(0, 1), duration.conc = c(1, 1)),
      structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
    ),
    class = "pknca_warning_all_concentration_missing"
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

test_that("generate_missing_messages", {
  # Ensure that the deparse(substitute()) methods work
  conc <- NA_real_
  volume <- NA_real_
  expect_equal(
    as.character(PKNCA:::generate_missing_messages(conc, volume)),
    "All conc and volume are missing"
  )
})

test_that("zero-length input gives NA rather than zero (issue 601)", {
  # pk.calc.ae() also attaches the reason for the exclusion
  expect_warning(
    expect_equal(
      pk.calc.ae(conc = numeric(0), volume = numeric(0)),
      structure(NA_real_, exclude = "All concentrations and volumes are missing")
    ),
    class = "pknca_warning_no_concentration"
  )
  expect_warning(
    expect_equal(
      pk.calc.ae(conc = NULL, volume = NULL),
      structure(NA_real_, exclude = "All concentrations and volumes are missing")
    ),
    class = "pknca_warning_no_concentration"
  )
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

test_that("pk.calc.erint gives NA for zero-length input", {
  expect_equal(pk.calc.erint(numeric(), 0, 24), NA_real_)
  expect_equal(pk.calc.erint(3000, numeric(), 24), NA_real_)
  expect_equal(pk.calc.erint(3000, 0, numeric()), NA_real_)
})

test_that("pk.calc.erint propagates a missing amount", {
  expect_equal(pk.calc.erint(ae = NA_real_, start = 0, end = 24), NA_real_)
  expect_equal(pk.calc.erint(ae = 3000, start = NA_real_, end = 24), NA_real_)
  expect_equal(pk.calc.erint(ae = 3000, start = 0, end = NA_real_), NA_real_)
})

test_that("pk.calc.erint validates scalar numeric start and end with classed errors", {
  expect_error(
    pk.calc.erint(ae = 10, start = 0, end = c(1, 2)),
    regexp = "Assertion on 'end' failed: Must have length 1.",
    fixed = TRUE,
    class = "pknca_error_interval_end_invalid"
  )
  expect_error(
    pk.calc.erint(ae = 10, start = c(0, 1), end = 2),
    regexp = "Assertion on 'start' failed: Must have length 1.",
    fixed = TRUE,
    class = "pknca_error_interval_start_invalid"
  )
  expect_error(
    pk.calc.erint(ae = 10, start = "0", end = 2),
    class = "pknca_error_interval_start_invalid"
  )
  expect_error(
    pk.calc.erint(ae = 10, start = 0, end = "2"),
    class = "pknca_error_interval_end_invalid"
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
  # Sorted start times whose midpoints (6 and 5) are in reverse order
  expect_equal(
    pk.calc.erlst(c(12, 10), c(100, 100), c(0, 4), c(12, 2)),
    100
  )
  expect_equal(
    pk.calc.ertlst(c(12, 10), c(100, 100), c(0, 4), c(12, 2)),
    6
  )
  # Collections given out of order work when check = FALSE; check = TRUE errors
  conc <- c(1, 3, 2)
  volume <- c(100, 100, 100)
  time <- c(0, 8, 4)
  duration.conc <- c(4, 4, 4)
  expect_error(
    pk.calc.erlst(conc, volume, time, duration.conc),
    class = "pknca_error_time_invalid"
  )
  expect_equal(pk.calc.erlst(conc, volume, time, duration.conc, check = FALSE), 75)
  expect_equal(pk.calc.ertlst(conc, volume, time, duration.conc, check = FALSE), 10)
})

test_that("pk.calc.erlst ignores trailing zero excretion rates", {
  conc <- c(10, 0, 0)
  volume <- c(100, 100, 100)
  time <- c(0, 4, 8)
  duration.conc <- c(4, 4, 4)
  expect_equal(pk.calc.erlst(conc, volume, time, duration.conc), 250)
})

test_that("all-BLQ urine gives 0 for erlst and ermax, and NA with reason for ertlst and ertmax", {
  # Follows plasma clast.obs/cmax (0) and tlast/tmax (NA with reason)
  expect_equal(pk.calc.erlst(c(0, 0), c(1, 1), c(0, 4), c(4, 4)), 0)
  expect_equal(pk.calc.ermax(c(0, 0), c(1, 1), c(0, 4), c(4, 4)), 0)
  expect_equal(
    pk.calc.ertlst(c(0, 0), c(1, 1), c(0, 4), c(4, 4)),
    structure(NA_real_, exclude = "No concentration is above zero")
  )
  expect_equal(
    pk.calc.ertmax(c(0, 0), c(1, 1), c(0, 4), c(4, 4)),
    structure(NA_real_, exclude = "No concentration is above zero")
  )
})

test_that("pk.calc.erlst gives NA when everything is missing", {
  expect_warning(
    expect_equal(
      pk.calc.erlst(c(NA, NA), c(1, 1), c(0, 4), c(4, 4)),
      structure(NA_real_, exclude = "All concentrations are missing; At least one concentration associated with a collection volume was missing")
    ),
    class = "pknca_warning_all_concentration_missing"
  )
  # Zero-length input is reported the same way as by the sibling parameters
  expect_equal(
    pk.calc.erlst(numeric(), numeric(), numeric(), numeric(), check = FALSE),
    pk.calc.ermax(numeric(), numeric(), numeric(), numeric(), check = FALSE)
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

test_that("pk.nca never excludes collection data at an IV bolus dose time", {
  d_dose <- data.frame(id = 1, time = c(0, 24), dose = 100)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular")
  times <- c(0, 6, 12, 24, 36)
  durs <- c(6, 6, 12, 12, 12)

  # Volume + duration: ae keeps the t = 24 collection whether conc[4] is
  # falling, rising, or strictly above both neighbors.
  u_dec <- data.frame(
    id = 1, time = times, conc = c(50, 20, 10, 5, 3), vol = 100, dur = durs
  )
  u_inc <- data.frame(
    id = 1, time = times, conc = c(50, 20, 10, 3, 5), vol = 100, dur = durs
  )
  u_peak <- data.frame(
    id = 1, time = times, conc = c(50, 20, 10, 15, 3), vol = 100, dur = durs
  )
  res_dec <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(u_dec, conc ~ time | id, volume = "vol", duration = "dur"),
    o_dose,
    intervals = data.frame(start = 0, end = 24, ae = TRUE)
  )))
  res_inc <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(u_inc, conc ~ time | id, volume = "vol", duration = "dur"),
    o_dose,
    intervals = data.frame(start = 0, end = 24, ae = TRUE)
  )))
  res_peak <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(u_peak, conc ~ time | id, volume = "vol", duration = "dur"),
    o_dose,
    intervals = data.frame(start = 0, end = 24, ae = TRUE)
  )))
  expect_equal(res_dec$PPORRES, 8500)
  expect_equal(res_inc$PPORRES, 8300)
  expect_equal(res_peak$PPORRES, 9500)

  # Volume only (no duration column) also keeps the t = 24 peak collection.
  res_vol <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(u_peak, conc ~ time | id, volume = "vol"),
    o_dose,
    intervals = data.frame(start = 0, end = 24, ae = TRUE, ctrough = TRUE)
  )))
  expect_equal(res_vol$PPORRES[res_vol$PPTESTCD == "ae"], 9500)
  expect_equal(res_vol$PPORRES[res_vol$PPTESTCD == "ctrough"], 15)

  # Positive duration only (no volume column) also keeps t = 24, including in
  # aucint.last (linear: (50+20)/2*6 + (20+10)/2*6 + (10+15)/2*12 = 450).
  res_dur <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(u_peak, conc ~ time | id, duration = "dur"),
    o_dose,
    intervals = data.frame(start = 0, end = 24, ctrough = TRUE, aucint.last = TRUE),
    options = list(auc.method = "linear")
  )))
  expect_equal(res_dur$PPORRES[res_dur$PPTESTCD == "ctrough"], 15)
  expect_equal(res_dur$PPORRES[res_dur$PPTESTCD == "aucint.last"], 450)

  # Control: duration = 0 without volume marks point-in-time samples, so
  # (24, 15) (above both 10 and 3) is excluded as post-bolus (linear [0, 12] = 300).
  u_pt <- u_peak
  u_pt$dur <- 0
  res_pt <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(u_pt, conc ~ time | id, duration = "dur"),
    o_dose,
    intervals = data.frame(start = 0, end = 24, ctrough = TRUE, aucint.last = TRUE),
    options = list(auc.method = "linear")
  )))
  expect_true(is.na(res_pt$PPORRES[res_pt$PPTESTCD == "ctrough"]))
  expect_equal(res_pt$PPORRES[res_pt$PPTESTCD == "aucint.last"], 300)
})

test_that("excretion rates agree and name the cause when no rate can be calculated", {
  rate_funs <- c("pk.calc.ertmax", "pk.calc.ertlst", "pk.calc.ermax", "pk.calc.erlst")

  # All volumes missing
  args_vol_na <- list(
    conc = c(1, 2),
    volume = c(NA_real_, NA_real_),
    time = c(0, 1),
    duration.conc = c(1, 1)
  )
  for (fn in rate_funs) {
    expect_equal(
      do.call(fn, args_vol_na),
      structure(NA_real_, exclude = "All volumes are missing"),
      info = paste(fn, "all volumes missing")
    )
  }
  expect_equal(
    pk.calc.ertmax(
      conc = c(1, 2),
      volume = c(NA_real_, NA_real_),
      time = c(0, 1),
      duration.conc = c(1, 1),
      first.tmax = FALSE
    ),
    structure(NA_real_, exclude = "All volumes are missing")
  )

  # All volumes zero (with positive or zero concentrations)
  for (conc_vals in list(c(1, 2), c(0, 0))) {
    args_vol_zero <- list(
      conc = conc_vals,
      volume = c(0, 0),
      time = c(0, 1),
      duration.conc = c(1, 1)
    )
    for (fn in rate_funs) {
      expect_equal(
        do.call(fn, args_vol_zero),
        structure(NA_real_, exclude = "All volumes are zero"),
        info = paste(fn, "all volumes zero")
      )
    }
  }
  expect_equal(
    pk.calc.ertmax(
      conc = c(1, 2),
      volume = c(0, 0),
      time = c(0, 1),
      duration.conc = c(1, 1),
      first.tmax = FALSE
    ),
    structure(NA_real_, exclude = "All volumes are zero")
  )

  # Mix of zero and missing volumes
  args_vol_zero_na <- list(
    conc = c(1, 2),
    volume = c(0, NA_real_),
    time = c(0, 1),
    duration.conc = c(1, 1)
  )
  for (fn in rate_funs) {
    expect_equal(
      do.call(fn, args_vol_zero_na),
      structure(
        NA_real_,
        exclude = "1 of 2 volumes are missing; No volume is above zero"
      ),
      info = paste(fn, "zero and missing volume")
    )
  }

  # All collection durations missing
  args_dur_na <- list(
    conc = c(1, 2),
    volume = c(10, 20),
    time = c(0, 1),
    duration.conc = c(NA_real_, NA_real_)
  )
  for (fn in rate_funs) {
    expect_equal(
      do.call(fn, args_dur_na),
      structure(NA_real_, exclude = "All collection durations are missing"),
      info = paste(fn, "all durations missing")
    )
  }

  # Missing duration on the only row with volume, missing volume on the other
  args_dur_vol_mix <- list(
    conc = c(1, 2),
    volume = c(10, NA_real_),
    time = c(0, 1),
    duration.conc = c(NA_real_, 1)
  )
  expected_dur_vol <- structure(
    NA_real_,
    exclude = paste(
      "1 of 2 volumes are missing",
      "Collection duration is missing for all collections with volume",
      sep = "; "
    )
  )
  for (fn in rate_funs) {
    expect_equal(
      do.call(fn, args_dur_vol_mix),
      expected_dur_vol,
      info = paste(fn, "mixed missing duration and volume")
    )
  }
  expect_equal(
    pk.calc.ertmax(
      conc = c(1, 2),
      volume = c(10, NA_real_),
      time = c(0, 1),
      duration.conc = c(NA_real_, 1),
      first.tmax = FALSE
    ),
    expected_dur_vol
  )

  # All collection durations zero, or mix of zero and missing durations
  args_dur_zero <- list(
    conc = c(1, 2),
    volume = c(10, 20),
    time = c(0, 1),
    duration.conc = c(0, 0)
  )
  for (fn in rate_funs) {
    expect_equal(
      do.call(fn, args_dur_zero),
      structure(NA_real_, exclude = "All collection durations are zero"),
      info = paste(fn, "all durations zero")
    )
  }
  args_dur_zero_na <- list(
    conc = c(1, 2),
    volume = c(10, 20),
    time = c(0, 1),
    duration.conc = c(0, NA_real_)
  )
  for (fn in rate_funs) {
    expect_equal(
      do.call(fn, args_dur_zero_na),
      structure(NA_real_, exclude = "No collection duration is above zero"),
      info = paste(fn, "zero and missing duration")
    )
  }
})

test_that("excretion rates handle all-BLQ urine with partial missingness, one valid row among bad ones, single rows, and zero rows", {
  rate_funs <- c("pk.calc.ertmax", "pk.calc.ertlst", "pk.calc.ermax", "pk.calc.erlst")

  # All-BLQ urine with one missing volume: ermax/erlst are 0, ertmax/ertlst are NA
  expect_equal(
    pk.calc.ermax(c(0, 0), c(1, NA_real_), c(0, 1), c(1, 1)),
    structure(0, exclude = "1 of 2 volumes are missing")
  )
  expect_equal(
    pk.calc.erlst(c(0, 0), c(1, NA_real_), c(0, 1), c(1, 1)),
    structure(0, exclude = "1 of 2 volumes are missing")
  )
  expect_equal(
    pk.calc.ertmax(c(0, 0), c(1, NA_real_), c(0, 1), c(1, 1)),
    structure(
      NA_real_,
      exclude = "1 of 2 volumes are missing; No concentration is above zero"
    )
  )
  expect_equal(
    pk.calc.ertlst(c(0, 0), c(1, NA_real_), c(0, 1), c(1, 1)),
    structure(
      NA_real_,
      exclude = "1 of 2 volumes are missing; No concentration is above zero"
    )
  )

  # One valid row among missing volume, zero volume, BLQ, and missing duration
  conc_mix <- c(1, 2, 0, 5, 3)
  vol_mix <- c(NA_real_, 0, 10, 10, 4)
  time_mix <- c(0, 1, 2, 3, 4)
  dur_mix <- c(1, 1, 1, NA_real_, 2)
  expect_equal(
    pk.calc.ermax(conc_mix, vol_mix, time_mix, dur_mix),
    structure(6, exclude = "1 of 5 volumes are missing")
  )
  expect_equal(
    pk.calc.erlst(conc_mix, vol_mix, time_mix, dur_mix),
    structure(6, exclude = "1 of 5 volumes are missing")
  )
  expect_equal(
    pk.calc.ertmax(conc_mix, vol_mix, time_mix, dur_mix),
    structure(5, exclude = "1 of 5 volumes are missing")
  )
  expect_equal(
    pk.calc.ertlst(conc_mix, vol_mix, time_mix, dur_mix),
    structure(5, exclude = "1 of 5 volumes are missing")
  )

  # One valid row among zero volume, BLQ, missing duration, and zero duration
  # (no missing concentrations or volumes -> no exclude attribute)
  conc_clean_mix <- c(2, 0, 5, 7, 3)
  vol_clean_mix <- c(0, 10, 10, 10, 4)
  time_clean_mix <- c(0, 1, 2, 3, 4)
  dur_clean_mix <- c(1, 1, NA_real_, 0, 2)
  expect_equal(pk.calc.ermax(conc_clean_mix, vol_clean_mix, time_clean_mix, dur_clean_mix), 6)
  expect_equal(pk.calc.erlst(conc_clean_mix, vol_clean_mix, time_clean_mix, dur_clean_mix), 6)
  expect_equal(pk.calc.ertmax(conc_clean_mix, vol_clean_mix, time_clean_mix, dur_clean_mix), 5)
  expect_equal(pk.calc.ertlst(conc_clean_mix, vol_clean_mix, time_clean_mix, dur_clean_mix), 5)

  # Single-row degenerate inputs
  expect_equal(pk.calc.ermax(4, 10, 0, 2), 20)
  expect_equal(pk.calc.ertmax(4, 10, 0, 2), 1)
  expect_equal(pk.calc.ertlst(4, 10, 0, 2), 1)
  expect_equal(pk.calc.erlst(4, 10, 0, 2), 20)
  expect_equal(
    pk.calc.ertmax(4, 0, 0, 2),
    structure(NA_real_, exclude = "All volumes are zero")
  )
  expect_equal(
    pk.calc.ertmax(0, 10, 0, 2),
    structure(NA_real_, exclude = "No concentration is above zero")
  )
  expect_equal(
    pk.calc.ermax(0, 10, 0, 2),
    0
  )

  # Zero rows: all four agree with a clean non-duplicated exclude reason
  args_empty <- list(
    conc = numeric(0),
    volume = numeric(0),
    time = numeric(0),
    duration.conc = numeric(0)
  )
  for (fn in rate_funs) {
    expect_warning(
      expect_warning(
        res_empty <- do.call(fn, args_empty),
        class = "pknca_warning_no_concentration"
      ),
      class = "pknca_warning_no_time"
    )
    expect_equal(
      res_empty,
      structure(NA_real_, exclude = "All concentrations and volumes are missing"),
      info = paste(fn, "zero rows")
    )
  }
  expect_equal(
    pk.calc.ermax(c(1, 2), c(1, 2), c(0, 1), numeric(0)),
    structure(NA_real_, exclude = "All collection durations are missing")
  )
  expect_warning(
    expect_error(
      pk.calc.ertmax(c(1, 2), c(1, 2), numeric(0), c(1, 1)),
      class = "pknca_error_conc_time_length"
    ),
    class = "pknca_warning_no_time"
  )
  expect_equal(
    pk.calc.ertmax(c(1, 2), c(1, 2), numeric(0), c(1, 1), check = FALSE),
    structure(NA_real_, exclude = "No time data in the interval")
  )
})

test_that("pk.nca reports consistent excretion rate exclusions for all-BLQ, zero-volume, and missing-volume urine", {
  ivl <- data.frame(
    start = 0,
    end = 12,
    ermax = TRUE,
    ertmax = TRUE,
    ertlst = TRUE,
    erlst = TRUE
  )

  # All-BLQ urine
  d_blq <- data.frame(
    id = 1,
    time = c(0, 4, 8),
    conc = c(0, 0, 0),
    vol = c(100, 100, 100),
    dur = c(4, 4, 4)
  )
  res_blq <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_blq, conc ~ time | id, volume = "vol", duration = "dur"),
    intervals = ivl
  )))
  vals_blq <- stats::setNames(res_blq$PPORRES, res_blq$PPTESTCD)
  excl_blq <- stats::setNames(res_blq$exclude, res_blq$PPTESTCD)
  expect_equal(
    vals_blq[c("ermax", "ertmax", "ertlst", "erlst")],
    c(ermax = 0, ertmax = NA_real_, ertlst = NA_real_, erlst = 0)
  )
  expect_equal(
    excl_blq[c("ermax", "ertmax", "ertlst", "erlst")],
    c(
      ermax = NA_character_,
      ertmax = "No concentration is above zero",
      ertlst = "No concentration is above zero",
      erlst = NA_character_
    )
  )

  # All-zero-volume urine
  d_zvol <- data.frame(
    id = 1,
    time = c(0, 4),
    conc = c(1, 2),
    vol = c(0, 0),
    dur = c(4, 4)
  )
  res_zvol <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_zvol, conc ~ time | id, volume = "vol", duration = "dur"),
    intervals = ivl
  )))
  expect_equal(res_zvol$PPORRES, rep(NA_real_, 4L))
  expect_equal(res_zvol$exclude, rep("All volumes are zero", 4L))

  # One subject with valid volumes and one subject with all-missing volumes
  d_navol <- data.frame(
    id = c(1, 1, 2, 2),
    time = c(0, 4, 0, 4),
    conc = c(1, 2, 1, 2),
    vol = c(100, 100, NA_real_, NA_real_),
    dur = c(4, 4, 4, 4)
  )
  res_navol <- as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_navol, conc ~ time | id, volume = "vol", duration = "dur"),
    intervals = ivl
  )))
  res_navol_s2 <- res_navol[res_navol$id == 2, , drop = FALSE]
  expect_equal(res_navol_s2$PPORRES, rep(NA_real_, 4L))
  expect_equal(res_navol_s2$exclude, rep("All volumes are missing", 4L))
})

test_that("pk.calc.ae and excretion-rate functions validate check and check conc/time when TRUE", {
  bad_checks <- list("not_a_flag", NA, c(TRUE, FALSE), 1, NULL)
  for (bad in bad_checks) {
    expect_error(
      pk.calc.ae(c(1, 2), c(10, 20), check = bad),
      class = "pknca_error_check_invalid"
    )
    for (fn in c("pk.calc.ertlst", "pk.calc.ermax", "pk.calc.ertmax", "pk.calc.erlst")) {
      expect_error(
        do.call(fn, list(c(1, 2), c(10, 20), c(0, 4), c(4, 4), check = bad)),
        class = "pknca_error_check_invalid",
        info = fn
      )
    }
  }

  # Negative concentrations warn when check = TRUE and stay silent when FALSE
  expect_warning(
    expect_equal(pk.calc.ae(c(-5, 10), c(100, 50), check = TRUE), 0),
    class = "pknca_warning_negative_concentration"
  )
  expect_no_warning(
    expect_equal(pk.calc.ae(c(-5, 10), c(100, 50), check = FALSE), 0)
  )
  expect_error(
    pk.calc.ae("bad", c(100, 50), check = TRUE),
    class = "pknca_error_conc_invalid"
  )

  for (fn in c("pk.calc.ertlst", "pk.calc.ermax", "pk.calc.ertmax", "pk.calc.erlst")) {
    expect_warning(
      do.call(fn, list(c(-5, 10), c(100, 50), c(0, 4), c(2, 2), check = TRUE)),
      class = "pknca_warning_negative_concentration",
      info = fn
    )
    expect_no_warning(
      do.call(fn, list(c(-5, 10), c(100, 50), c(0, 4), c(2, 2), check = FALSE))
    )
    # Unsorted time errors when check = TRUE, allowed when check = FALSE
    expect_error(
      do.call(fn, list(c(5, 10), c(100, 50), c(4, 0), c(2, 2), check = TRUE)),
      class = "pknca_error_time_invalid",
      info = fn
    )
    expect_no_warning(
      do.call(fn, list(c(5, 10), c(100, 50), c(4, 0), c(2, 2), check = FALSE))
    )
    # Duplicate time errors when check = TRUE
    expect_error(
      do.call(fn, list(c(5, 10), c(100, 50), c(0, 0), c(2, 2), check = TRUE)),
      class = "pknca_error_time_invalid",
      info = fn
    )
    # Mismatched conc/time lengths errors when check = TRUE
    expect_error(
      do.call(fn, list(c(5, 10), c(100, 50), 0, c(2, 2), check = TRUE)),
      class = "pknca_error_conc_time_length",
      info = fn
    )
  }

  # Valid excretion data in pk.nca() emits no warnings and matches direct calls
  d_valid <- data.frame(
    id = 1,
    time = c(0, 4, 8),
    conc = c(10, 20, 5),
    vol = c(100, 50, 200),
    dur = c(4, 4, 4)
  )
  iv_all <- data.frame(
    start = 0, end = 12,
    ae = TRUE, ertlst = TRUE, ermax = TRUE, ertmax = TRUE, erlst = TRUE
  )
  expect_no_warning(
    res_valid <- as.data.frame(pk.nca(PKNCAdata(
      PKNCAconc(d_valid, conc ~ time | id, volume = "vol", duration = "dur"),
      intervals = iv_all
    )))
  )
  vals <- stats::setNames(res_valid$PPORRES, res_valid$PPTESTCD)
  expect_equal(
    vals[c("ae", "ertlst", "ermax", "ertmax", "erlst")],
    c(ae = 3000, ertlst = 10, ermax = 250, ertmax = 2, erlst = 250)
  )
})
