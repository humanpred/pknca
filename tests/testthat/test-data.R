test_that("horseshoe_crab_enrofloxacin has the contributed data", {
  d <- horseshoe_crab_enrofloxacin
  expect_s3_class(d, "data.frame")
  expect_named(
    d,
    c("subject", "analyte", "time", "conc", "concu", "timeu", "dose", "doseu", "route")
  )
  expect_equal(nrow(d), 216L)
  expect_equal(sort(unique(d$subject)), c(2L, 3L, 5L, 7L, 8L, 9L, 11L, 12L, 13L, 14L, 15L, 16L))
  expect_equal(sort(unique(d$analyte)), c("ciprofloxacin", "enrofloxacin"))
  expect_equal(sort(unique(d$time)), c(0.5, 1.5, 4, 10, 24, 48, 72, 96, 120))
  expect_equal(unique(d$concu), "ug/mL")
  expect_equal(unique(d$timeu), "hr")
  expect_equal(unique(d$dose), 5)
  expect_equal(unique(d$doseu), "mg/kg")
  expect_equal(unique(d$route), "intravascular")
  # One row per subject, analyte, and time
  expect_false(anyDuplicated(d[, c("subject", "analyte", "time")]) > 0)
  # Both analytes come from the same samples, so the missing samples coincide:
  # crab 14 at 4 hours and crab 3 from 10 hours on.
  d_missing <- d[is.na(d$conc), ]
  expect_equal(nrow(d_missing), 14L)
  expect_equal(
    unique(d_missing[, c("subject", "time")]),
    data.frame(subject = c(3L, 3L, 3L, 3L, 3L, 3L, 14L), time = c(10, 24, 48, 72, 96, 120, 4)),
    ignore_attr = TRUE
  )
  expect_true(all(d$conc > 0, na.rm = TRUE))
  # Spot checks against the source spreadsheets
  expect_equal(d$conc[d$subject == 2 & d$analyte == "enrofloxacin" & d$time == 0.5], 10.23041838)
  expect_equal(d$conc[d$subject == 16 & d$analyte == "ciprofloxacin" & d$time == 120], 0.630941706)
})

test_that("horseshoe_crab_enrofloxacin gives metabolite ratios", {
  d <- horseshoe_crab_enrofloxacin
  o_conc <- PKNCAconc(d, conc~time|subject/analyte, concu = "concu", timeu = "timeu")
  d_dose <- unique(d[d$analyte == "enrofloxacin", c("subject", "dose", "doseu", "route")])
  o_dose <- PKNCAdose(d_dose, dose~.|subject, doseu = "doseu", route = "route")
  d_intervals <-
    data.frame(
      analyte = c("enrofloxacin", "ciprofloxacin"),
      start = 0, end = Inf,
      cmax = TRUE, aucinf.obs = TRUE,
      mr.cmax = c(FALSE, TRUE), mr.aucinf.obs = c(FALSE, TRUE),
      impute = "start_conc0"
    )
  o_data <-
    PKNCAdata(
      o_conc, o_dose, intervals = d_intervals,
      group_ref = data.frame(analyte = "enrofloxacin")
    )
  # Crab 3 (both analytes) and ciprofloxacin in crab 14 have too few points for
  # a half-life.
  acc <- new.env(parent = emptyenv())
  acc$warning_classes <- character()
  o_nca <-
    withCallingHandlers(
      suppressMessages(pk.nca(o_data)),
      warning = function(w) {
        acc$warning_classes <- c(acc$warning_classes, class(w)[1])
        invokeRestart("muffleWarning")
      }
    )
  expect_equal(acc$warning_classes, rep("pknca_warning_halflife_too_few_points", 3))
  r <- as.data.frame(o_nca)
  r_mr_cmax <- r[r$PPTESTCD == "mr.cmax", ]
  expect_equal(nrow(r_mr_cmax), 12L)
  expect_equal(unique(r_mr_cmax$analyte), "ciprofloxacin")
  expect_equal(unique(r_mr_cmax$analyte_ref), "enrofloxacin")
  expect_equal(unique(r_mr_cmax$PPORRESU), "g/g")
  expect_equal(r_mr_cmax$PPORRES[r_mr_cmax$subject == 2], 2.566624756 / 11.00486293)
  r_mr_auc <- r[r$PPTESTCD == "mr.aucinf.obs", ]
  expect_equal(r_mr_auc$subject[is.na(r_mr_auc$PPORRES)], c(3L, 14L))
  auc <- r[r$PPTESTCD == "aucinf.obs" & r$subject == 2, ]
  expect_equal(
    r_mr_auc$PPORRES[r_mr_auc$subject == 2],
    auc$PPORRES[auc$analyte == "ciprofloxacin"] / auc$PPORRES[auc$analyte == "enrofloxacin"]
  )
  expect_equal(r_mr_auc$PPORRES[r_mr_auc$subject == 2], 0.8148079, tolerance = 1e-6)
})
