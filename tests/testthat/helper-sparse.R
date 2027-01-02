# The deprecated sparse parameter names still calculate, and several tests
# exercise them on purpose.  Those silence the deprecation warning rather than
# letting it into the test output; the warning itself is tested in
# test-sparse.R.
without_sparse_deprecation <- function(expr) {
  withCallingHandlers(
    expr,
    pknca_warning_deprecated_sparse_parameter = function(w) rlang::cnd_muffle(w)
  )
}

# Likewise for the note that auc.method does not reach the sparse estimators,
# which pk.nca() emits once per run for any sparse analysis calculating an AUC.
without_sparse_auc_method_note <- function(expr) {
  withCallingHandlers(
    expr,
    pknca_message_sparse_auc_method = function(m) rlang::cnd_muffle(m)
  )
}

# Standard 21-row, 9-subject sparse PK example (batch design from vignette v04
# and the PK package reference values: AUClast = 39.4689, SE = 7.30997787038754).
sparse_example_conc <- function(id_col = "id", include_dose = TRUE) {
  checkmate::assert_string(id_col, min.chars = 1L)
  checkmate::assert_flag(include_dose)
  d <- data.frame(
    id = c(1L, 2L, 3L, 1L, 2L, 3L, 1L, 2L, 3L, 4L, 5L, 6L, 4L, 5L, 6L, 7L, 8L, 9L, 7L, 8L, 9L),
    conc = c(0, 0, 0, 1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 3.03, 1.98, 2.22, 3.34, 1.3, 1.22, 3.54, 2.84, 2.55, 0.3, 0.0421, 0.231),
    time = c(0, 0, 0, 1, 1, 1, 6, 6, 6, 2, 2, 2, 10, 10, 10, 4, 4, 4, 24, 24, 24)
  )
  names(d)[1L] <- id_col
  if (include_dose) {
    d$dose <- rep(100, nrow(d))
  }
  d
}
