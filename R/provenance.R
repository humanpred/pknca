#' Record session information as object provenance
#'
#' Adds a `"provenance"` attribute (class `"provenance"`) containing
#' `sessionInfo`, `datetime`, and `sysInfo` from the session that created the
#' object.
#'
#' @param object The object to add provenance to
#' @param replace Replace provenance if the object already has a provenance
#'   attribute.  (If the object already has provenance and `replace` is `FALSE`,
#'   then an error will be raised.)
#' @returns `object` with a `"provenance"` attribute added
#' @export
addProvenance <- function(object, replace = FALSE) {
  checkmate::assert_flag(replace)
  if (replace) {
    attr(object, "provenance") <- NULL
  }
  if (is.null(attr(object, "provenance", exact = TRUE))) {
    tmp.prov <- list(
      sessionInfo = utils::sessionInfo(),
      datetime = Sys.time(),
      sysInfo = Sys.info()
    )
    class(tmp.prov) <- c("provenance", class(tmp.prov))
    attr(object, "provenance") <- tmp.prov
  } else {
    rlang::abort(
      paste(
        "object already has provenance and the option to replace it was",
        "not selected."
      ),
      class = "pknca_error_provenance_already_exists"
    )
  }
  object
}

#' Print the summary of a provenance object
#'
#' @param x The object to be printed
#' @param ... Ignored
#' @returns invisible text of the printed information
#' @export
print.provenance <- function(x, ...) {
  ret <- sprintf(
    "Provenance generated on %s with %s.",
    x$datetime,
    x$sessionInfo$R.version[["version.string"]]
  )
  cat(ret, "\n", sep = "")
  invisible(ret)
}
