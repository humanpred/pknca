# Shared package-availability mocks and time-unit fixtures for tests

pknca_test_has_package_except <- function(pkg, excluded) {
  !(pkg %in% excluded) && requireNamespace(pkg, quietly = TRUE)
}

# Mock pknca_has_package() in the PKNCA namespace so that every package in
# `pkgs` reports as unavailable for the remainder of the calling frame.
local_without_package <- function(pkgs = "units", env = parent.frame()) {
  checkmate::assert_character(pkgs, min.len = 1L, any.missing = FALSE)
  testthat::local_mocked_bindings(
    pknca_has_package = purrr::partial(
      pknca_test_has_package_except,
      excluded = pkgs
    ),
    .package = "PKNCA",
    .env = env
  )
}

# Mock base::requireNamespace() to report the units package as unavailable
# while treating all other packages as available.
mock_require_namespace_no_units <- function(package, ...) {
  !identical(package, "units")
}

# Accepted base-R difftime unit names and their common spellings, grouped by
# canonical difftime unit.
time_unit_spelling_groups <- list(
  secs = c("secs", "sec", "s"),
  mins = c("mins", "min", "minute", "minutes"),
  hours = c("hours", "hour", "hr", "h"),
  days = c("days", "day"),
  weeks = c("weeks", "week", "wk")
)
