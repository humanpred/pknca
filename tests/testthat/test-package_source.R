package_source_test_state <- new.env(parent = emptyenv())

package_source_mock_test_path <- function(...) {
  package_source_test_state$path
}

make_fake_package_dir <- function(
  desc_lines = c("Package: PKNCA", "Version: 0.0.1"),
  r_files = "example.R",
  create_r_dir = TRUE,
  env = parent.frame()
) {
  root <- withr::local_tempdir(.local_envir = env)
  if (!is.null(desc_lines)) {
    writeLines(desc_lines, con = file.path(root, "DESCRIPTION"))
  }
  if (create_r_dir) {
    r_dir <- file.path(root, "R")
    dir.create(r_dir, recursive = TRUE)
    for (current_file in r_files) {
      writeLines("# empty", con = file.path(r_dir, current_file))
    }
  }
  root
}

test_that("package_source_dir finds a fake source via PKNCA_SOURCE_DIR", {
  fake_src <- make_fake_package_dir(r_files = "example.R")
  withr::local_envvar(PKNCA_SOURCE_DIR = fake_src)
  expected <- normalizePath(fake_src, winslash = "/", mustWork = TRUE)
  expect_equal(package_source_dir(), expected)
  expect_invisible(found <- skip_if_no_package_source())
  expect_equal(found, expected)

  # Lowercase .r files also qualify
  fake_src_lower <- make_fake_package_dir(r_files = "example.r")
  withr::local_envvar(PKNCA_SOURCE_DIR = fake_src_lower)
  expected_lower <- normalizePath(
    fake_src_lower,
    winslash = "/",
    mustWork = TRUE
  )
  expect_equal(package_source_dir(), expected_lower)
})

test_that("package_source_dir errors when PKNCA_SOURCE_DIR is not the package source", {
  # Installed-like folder: DESCRIPTION and R/PKNCA.rdb only, no .R files
  fake_installed <- make_fake_package_dir(r_files = c("PKNCA", "PKNCA.rdb", "PKNCA.rdx"))
  withr::local_envvar(PKNCA_SOURCE_DIR = fake_installed)
  expect_error(
    package_source_dir(),
    regexp = fake_installed,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )
  expect_error(
    skip_if_no_package_source(),
    regexp = fake_installed,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )

  # Nonexistent directory
  missing_dir <- file.path(withr::local_tempdir(), "does-not-exist")
  withr::local_envvar(PKNCA_SOURCE_DIR = missing_dir)
  expect_error(
    package_source_dir(),
    regexp = missing_dir,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )

  # Different Package field in DESCRIPTION
  other_pkg <- make_fake_package_dir(desc_lines = "Package: OtherPkg")
  withr::local_envvar(PKNCA_SOURCE_DIR = other_pkg)
  expect_error(
    package_source_dir(),
    regexp = other_pkg,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )

  # Empty or malformed DESCRIPTION
  empty_desc <- make_fake_package_dir(desc_lines = character())
  withr::local_envvar(PKNCA_SOURCE_DIR = empty_desc)
  expect_error(
    package_source_dir(),
    regexp = empty_desc,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )

  bad_desc <- make_fake_package_dir(desc_lines = "not valid dcf")
  withr::local_envvar(PKNCA_SOURCE_DIR = bad_desc)
  expect_error(
    package_source_dir(),
    regexp = bad_desc,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )

  # Missing R/ directory or empty R/ directory
  no_r_dir <- make_fake_package_dir(create_r_dir = FALSE)
  withr::local_envvar(PKNCA_SOURCE_DIR = no_r_dir)
  expect_error(
    package_source_dir(),
    regexp = no_r_dir,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )

  empty_r_dir <- make_fake_package_dir(r_files = character())
  withr::local_envvar(PKNCA_SOURCE_DIR = empty_r_dir)
  expect_error(
    package_source_dir(),
    regexp = empty_r_dir,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )

  # Subdirectory matching .R$ inside R/ is not an R source file
  subdir_r <- make_fake_package_dir(r_files = character())
  dir.create(file.path(subdir_r, "R", "nested.R"))
  withr::local_envvar(PKNCA_SOURCE_DIR = subdir_r)
  expect_error(
    package_source_dir(),
    regexp = subdir_r,
    fixed = TRUE,
    class = "pknca_error_invalid_package_source"
  )
})

test_that("empty or unset PKNCA_SOURCE_DIR falls back to test_path('..', '..')", {
  fake_src <- make_fake_package_dir(r_files = "example.R")
  expected_src <- normalizePath(fake_src, winslash = "/", mustWork = TRUE)
  package_source_test_state$path <- fake_src
  local_mocked_bindings(
    test_path = package_source_mock_test_path,
    .package = "testthat"
  )

  withr::local_envvar(PKNCA_SOURCE_DIR = "")
  expect_equal(package_source_dir(), expected_src)
  expect_invisible(found <- skip_if_no_package_source())
  expect_equal(found, expected_src)

  withr::local_envvar(PKNCA_SOURCE_DIR = NA)
  expect_equal(package_source_dir(), expected_src)

  # Falling back to an installed-like directory returns NULL and skips
  fake_installed <- make_fake_package_dir(r_files = "PKNCA.rdb")
  package_source_test_state$path <- fake_installed
  withr::local_envvar(PKNCA_SOURCE_DIR = "")
  expect_null(package_source_dir())
  expect_condition(
    skip_if_no_package_source(),
    regexp = "The package source is needed",
    fixed = TRUE,
    class = "skip"
  )
})

test_that("is_package_source_dir handles degenerate path inputs", {
  expect_false(is_package_source_dir(NULL))
  expect_false(is_package_source_dir(character()))
  expect_false(is_package_source_dir(NA_character_))
  expect_false(is_package_source_dir(""))
  expect_false(is_package_source_dir(c("a", "b")))
  expect_false(is_package_source_dir(1L))
})
