package_source_read_dcf_error <- function(e) {
  NULL
}

is_package_source_dir <- function(path) {
  if (!checkmate::test_string(path, min.chars = 1L)) {
    return(FALSE)
  }
  if (!dir.exists(path)) {
    return(FALSE)
  }
  desc_path <- file.path(path, "DESCRIPTION")
  if (!file.exists(desc_path) || dir.exists(desc_path)) {
    return(FALSE)
  }
  dcf <- tryCatch(
    read.dcf(desc_path, fields = "Package"),
    error = package_source_read_dcf_error
  )
  pkg_name <- if (!is.null(dcf) && nrow(dcf) >= 1L) {
    unname(dcf[1L, "Package"])
  }
  if (!identical(pkg_name, "PKNCA")) {
    return(FALSE)
  }
  r_dir <- file.path(path, "R")
  if (!dir.exists(r_dir)) {
    return(FALSE)
  }
  r_files <- list.files(r_dir, pattern = "\\.[Rr]$", full.names = TRUE)
  length(r_files) > 0L && any(!dir.exists(r_files))
}

# Locate the PKNCA package source directory, or return NULL when running from
# an installed package without R source files.  An explicit PKNCA_SOURCE_DIR
# that is not the PKNCA source stops with a classed error so a misconfigured
# CI job fails instead of skipping.
package_source_dir <- function() {
  env_dir <- Sys.getenv("PKNCA_SOURCE_DIR", unset = "")
  if (nzchar(env_dir)) {
    if (!is_package_source_dir(env_dir)) {
      rlang::abort(
        sprintf(
          "PKNCA_SOURCE_DIR (%s) is not the PKNCA package source directory",
          env_dir
        ),
        class = "pknca_error_invalid_package_source"
      )
    }
    return(normalizePath(env_dir, winslash = "/", mustWork = TRUE))
  }
  candidate <- testthat::test_path("..", "..")
  if (is_package_source_dir(candidate)) {
    return(normalizePath(candidate, winslash = "/", mustWork = TRUE))
  }
  NULL
}

skip_if_no_package_source <- function() {
  pkg_dir <- package_source_dir()
  if (is.null(pkg_dir)) {
    testthat::skip("The package source is needed")
  }
  invisible(pkg_dir)
}

# Return the assigned symbol name of a top-level expression in a parsed R
# source file, or "<top-level>" for expressions that are not simple
# assignments.
source_top_level_name <- function(expr) {
  if (
    is.call(expr) &&
      length(expr) >= 3L &&
      is.symbol(expr[[1L]]) &&
      as.character(expr[[1L]]) %in% c("<-", "=", "<<-")
  ) {
    lhs <- expr[[2L]]
    if (is.symbol(lhs)) {
      return(as.character(lhs))
    }
    if (is.character(lhs) && length(lhs) == 1L) {
      return(lhs)
    }
  }
  "<top-level>"
}
