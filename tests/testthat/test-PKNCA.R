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

mock_require_namespace_units_absent <- function(package, ...) {
  !identical(package, "units")
}

mock_require_namespace_units_present <- function(package, ...) {
  TRUE
}

mock_package_version_units_old <- function(pkg, ...) {
  package_version("1.0.1")
}

mock_package_version_units_new <- function(pkg, ...) {
  package_version("1.1.0")
}

mock_units_unusable <- function(version = NULL) {
  FALSE
}

test_that("pknca_units_usable() enforces units >= 1.1-0", {
  expect_true(pknca_units_usable(package_version("1.1.0")))
  expect_true(pknca_units_usable(package_version("1.1-0")))
  expect_true(pknca_units_usable(package_version("2.0.0")))
  expect_false(pknca_units_usable(package_version("1.0.1")))
  expect_false(pknca_units_usable(package_version("1.0-1")))

  # Character version strings
  expect_true(pknca_units_usable("1.1.0"))
  expect_true(pknca_units_usable("1.1-0"))
  expect_false(pknca_units_usable("1.0.1"))
  expect_false(pknca_units_usable("not-a-version"))

  # Degenerate inputs (empty, NA, NULL, non-scalar, wrong type)
  expect_false(pknca_units_usable(NULL))
  expect_false(pknca_units_usable(NA))
  expect_false(pknca_units_usable(NA_character_))
  expect_false(pknca_units_usable(""))
  expect_false(pknca_units_usable(character(0)))
  expect_false(pknca_units_usable(package_version(character(0))))
  expect_false(pknca_units_usable(package_version(NA_character_, strict = FALSE)))
  expect_false(pknca_units_usable(package_version(c("1.1.0", "2.0.0"))))
  expect_false(pknca_units_usable(1.1))
})

test_that("pknca_units_usable() and pknca_has_package() respect installed version", {
  res_absent_usable <- with_mocked_bindings(
    requireNamespace = mock_require_namespace_units_absent,
    .package = "base",
    code = pknca_units_usable()
  )
  res_absent_has <- with_mocked_bindings(
    requireNamespace = mock_require_namespace_units_absent,
    .package = "base",
    code = pknca_has_package("units")
  )
  expect_false(res_absent_usable)
  expect_false(res_absent_has)

  res_old_usable <- with_mocked_bindings(
    requireNamespace = mock_require_namespace_units_present,
    .package = "base",
    code = with_mocked_bindings(
      packageVersion = mock_package_version_units_old,
      .package = "utils",
      code = pknca_units_usable()
    )
  )
  res_old_has <- with_mocked_bindings(
    requireNamespace = mock_require_namespace_units_present,
    .package = "base",
    code = with_mocked_bindings(
      packageVersion = mock_package_version_units_old,
      .package = "utils",
      code = pknca_has_package("units")
    )
  )
  expect_false(res_old_usable)
  expect_false(res_old_has)

  res_new_usable <- with_mocked_bindings(
    requireNamespace = mock_require_namespace_units_present,
    .package = "base",
    code = with_mocked_bindings(
      packageVersion = mock_package_version_units_new,
      .package = "utils",
      code = pknca_units_usable()
    )
  )
  res_new_has <- with_mocked_bindings(
    requireNamespace = mock_require_namespace_units_present,
    .package = "base",
    code = with_mocked_bindings(
      packageVersion = mock_package_version_units_new,
      .package = "utils",
      code = pknca_has_package("units")
    )
  )
  expect_true(res_new_usable)
  expect_true(res_new_has)
})

test_that("unit-support helpers treat units < 1.1-0 the same as not installed", {
  local_mocked_bindings(pknca_units_usable = mock_units_unusable)

  # Identical units still reconcile without the units package; distinct units
  # return NA_real_.
  expect_identical(pknca_unit_reconcile_factor("ng/mL", "ng/mL"), 1)
  expect_identical(pknca_unit_reconcile_factor("ng/mL", "mg/L"), NA_real_)

  # Volume assertion is skipped when units is unavailable.
  expect_identical(pknca_units_assert_volume("not_a_volume"), "not_a_volume")

  # Automatic unit conversion in pknca_units_table() aborts with missing-units.
  expect_error(
    pknca_units_table(
      concu = "mg/L",
      conversions = data.frame(
        PPORRESU = "mg/L",
        PPSTRESU = "ng/mL",
        conversion_factor = NA_real_
      )
    ),
    class = "pknca_error_missing_units_package",
    regexp = "^The units package \\(version 1\\.1-0 or later\\) is required for automatic unit conversion$"
  )

  # Automatic clearance/volume conversions are skipped without error, and the
  # message states that version 1.1-0 or later is required.
  rlang::reset_message_verbosity("pknca_units_auto_convert_unavailable")
  msg_auto <- expect_message(
    ut <- pknca_units_table(
      concu = "ng/mL",
      doseu = "mg",
      timeu = "hr",
      auto_convert = TRUE
    ),
    class = "pknca_message_units_auto_convert_unavailable"
  )
  expect_identical(
    msg_auto$message,
    paste0(
      "Volumes and clearances are not converted automatically without ",
      "the units package (version 1.1-0 or later) installed"
    )
  )
  expect_false("L/hr" %in% ut$PPSTRESU)
})
