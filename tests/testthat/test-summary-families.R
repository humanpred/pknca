test_that("the families of parameters are summarized as their members are", {
  descriptions <-
    vapply(
      X = PKNCA.set.summary(),
      FUN = getElement,
      name = "description",
      FUN.VALUE = ""
    )
  geometric <- "geometric mean and geometric coefficient of variation"
  arithmetic <- "arithmetic mean and standard deviation"
  for (p in c("auclast", "aumcivint.inf.pred", "cav.int.last", "cav.ivint.all",
              "cl.ivint.inf.obs", "clr.int.last", "kel.sparse.last",
              "mrt.ivmd.inf.pred", "vss.md.inf.obs", "vz.iv.all",
              "thalf.eff.iv.all", "ptr", "f.int.all")) {
    expect_equal(descriptions[[p]], geometric, info = p)
  }
  for (p in c("aucivpbext.int.all", "aumcinf.obs_df", "aucivall_df")) {
    expect_equal(descriptions[[p]], arithmetic, info = p)
  }
  # Members registered elsewhere keep their own summaries
  expect_equal(descriptions[["cmax"]], geometric)
  expect_equal(descriptions[["tmax"]], "median and range")
  expect_equal(descriptions[["aucinf.obs_se"]], "estimate and standard error")
})

test_that("a parameter registered in a family gets the family's summary", {
  local_interval_cols()
  add.interval.col(
    "vz.pknca_test", FUN = NA, values = c(FALSE, TRUE),
    unit_type = "volume", pretty_name = "Test", desc = "Test",
    depends = "vz.inf.obs"
  )
  add.interval.col(
    "aucivpbext.pknca_test", FUN = NA, values = c(FALSE, TRUE),
    unit_type = "%", pretty_name = "Test", desc = "Test",
    depends = "aucivpbext.last"
  )
  PKNCA:::set_summary_families()
  summaries <- PKNCA.set.summary()
  expect_equal(
    summaries[["vz.pknca_test"]]$description,
    "geometric mean and geometric coefficient of variation"
  )
  expect_identical(summaries[["vz.pknca_test"]]$point, business.geomean)
  expect_equal(
    summaries[["aucivpbext.pknca_test"]]$description,
    "arithmetic mean and standard deviation"
  )
  expect_identical(summaries[["aucivpbext.pknca_test"]]$spread, business.sd)
})

test_that("a standard error in a family keeps the summary it registers", {
  local_interval_cols()
  add.interval.col(
    "vz.pknca_test_se", FUN = NA, values = c(FALSE, TRUE),
    unit_type = "volume", pretty_name = "Test", desc = "Test",
    depends = "vz.inf.obs"
  )
  PKNCA.set.summary(
    name = "vz.pknca_test_se",
    description = "estimate and standard error",
    point = business.mean,
    spread = summary_spread_one_se,
    spread_for = "vz.inf.obs"
  )
  PKNCA:::set_summary_families()
  expect_equal(
    PKNCA.set.summary()[["vz.pknca_test_se"]]$description,
    "estimate and standard error"
  )
})
