test_that("as_PKNCA*", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula=conc~time|treatment+ID)
  mydose <- PKNCAdose(tmpdose, formula=dose~time|treatment+ID)
  mydata <- PKNCAdata(myconc, mydose)
  myresult <- pk.nca(mydata)

  # as_PKNCAconc
  expect_equal(as_PKNCAconc(myconc), myconc)
  expect_error(as_PKNCAconc(mydose))
  expect_equal(as_PKNCAconc(mydata), myconc)
  expect_equal(as_PKNCAconc(myresult), myconc)

  # as_PKNCAdose
  expect_error(as_PKNCAdose(myconc))
  expect_equal(as_PKNCAdose(mydose), mydose)
  expect_equal(as_PKNCAdose(mydata), mydose)
  expect_equal(as_PKNCAdose(myresult), mydose)

  # as_PKNCAdata
  expect_equal(as_PKNCAdata(mydata), mydata)
  expect_equal(as_PKNCAdata(myresult), mydata)
  expect_identical(as_PKNCAdata(myresult)$options, list())

  # as_PKNCAresults
  # Ignore the provenance as that may differ due to recalculation and loaded packages
  expect_equal(as_PKNCAresults(mydata), myresult, ignore_attr = TRUE)
  expect_equal(as_PKNCAresults(myresult), myresult)
})

test_that("as_PKNCAdata() on PKNCAresults returns the user options", {
  tmpconc <- generate.conc(2, 1, 0:24)
  tmpdose <- generate.dose(tmpconc)
  myconc <- PKNCAconc(tmpconc, formula = conc ~ time | treatment + ID)
  mydose <- PKNCAdose(tmpdose, formula = dose ~ time | treatment + ID)

  user_opts <- list(max.missing = 0.2, min.hl.points = 4)
  mydata_opt <- PKNCAdata(myconc, mydose, options = user_opts)
  myresult_opt <- pk.nca(mydata_opt)
  expect_identical(as_PKNCAdata(myresult_opt)$options, user_opts)
  expect_equal(as_PKNCAdata(myresult_opt), mydata_opt)
  # The calculation-time snapshot remains on myresult_opt$data$options
  expect_equal(myresult_opt$data$options$max.missing, 0.2)
  expect_equal(myresult_opt$data$options$min.hl.points, 4)
  expect_true("auc.method" %in% names(myresult_opt$data$options))

  # Results without user_options return an empty options list
  res_legacy <- myresult_opt
  res_legacy$user_options <- NULL
  expect_identical(as_PKNCAdata(res_legacy)$options, list())

  # Non-PKNCAdata data slot is returned unchanged
  minimal_result <- PKNCAresults(data.frame(a = 1), data = list())
  expect_identical(as_PKNCAdata(minimal_result), list())
})
