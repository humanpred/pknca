test_that("pknca_install_units installs fraction, unitless, and mcg when absent", {
  skip_if_not_installed("units")
  withr::defer(PKNCA:::pknca_install_units())

  units::remove_unit("mcg")
  expect_false(units::ud_are_convertible("mcg", "ug"))

  ret <- expect_invisible(PKNCA:::pknca_install_units())
  expect_null(ret)
  expect_true(units::ud_are_convertible("mcg", "ug"))
  expect_equal(
    as.numeric(units::set_units(units::set_units(5, "mcg"), "ug")),
    5
  )
  expect_true(units::ud_are_convertible("fraction", "1"))
  expect_true(units::ud_are_convertible("unitless", "1"))

  # Re-running when mcg is already installed leaves the definitions intact
  expect_null(expect_invisible(PKNCA:::pknca_install_units()))
  expect_true(units::ud_are_convertible("mcg", "ug"))
})
