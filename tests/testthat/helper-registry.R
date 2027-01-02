# Assert that a registry enumeration is non-empty and includes every known
# member in `required`, then return `x` unchanged.  Guards loops and
# vectorized checks over package registries so that an empty or truncated
# enumeration fails instead of passing vacuously.
expect_registry_members <- function(x, required, label = NULL) {
  checkmate::assert_character(required, min.len = 1L, any.missing = FALSE)
  checkmate::assert_string(label, min.chars = 1L, null.ok = TRUE)
  if (is.null(label)) {
    label <- paste(deparse(substitute(x)), collapse = " ")
  }
  missing_members <- setdiff(required, x)
  if (length(x) == 0L) {
    testthat::expect(
      FALSE,
      sprintf(
        "%s is empty (expected at least: %s).",
        label,
        paste(required, collapse = ", ")
      )
    )
  } else if (length(missing_members) > 0L) {
    testthat::expect(
      FALSE,
      sprintf(
        "%s is missing required member(s): %s.",
        label,
        paste(missing_members, collapse = ", ")
      )
    )
  } else {
    testthat::expect(TRUE, "")
  }
  x
}
