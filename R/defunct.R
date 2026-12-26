#' The following functions are defunct
#' @name defunct
#' @param ... Ignored
NULL

#' @describeIn defunct Defunct as of version 0.11
#' @export
check.conc.time <- function(...) {
  .Defunct("assert_conc_time") # nocov
}

#' Check object provenance (defunct)
#'
#' `r lifecycle::badge("defunct")`
#'
#' `checkProvenance()` is defunct as of version 0.13.0.  Provenance records the
#' session that created an object and is no longer hashed, so there is nothing
#' to check.
#'
#' @param object Ignored
#' @returns Does not return; always raises a defunct error.
#' @seealso [addProvenance()]
#' @export
checkProvenance <- function(object) {
  lifecycle::deprecate_stop(
    when = "0.13.0",
    what = "checkProvenance()",
    details = paste(
      "Provenance records the session that created an object and is no longer",
      "hashed, so there is nothing to check."
    )
  )
}
