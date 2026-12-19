#' Validate and recycle vector arguments to a common length
#'
#' Checks that all named inputs in `...` have compatible lengths and recycles
#' any length-1 input listed in `.scalar` to the common length `n` with
#' [rep()].
#'
#' Length rules:
#' * If every input has length 1, the common length is `1`.
#' * Otherwise, all inputs whose length is not 1 must share one length `n`
#'   (including `0` when an input is empty).
#' * An input whose name is in `.scalar` may have length 1 and is recycled to
#'   length `n` with `rep(x, times = n)`, preserving S3 vector classes such as
#'   `factor`, `Date`, `POSIXct`, and `units`.
#' * An input whose name is not in `.scalar` must have length `n`; a length-1
#'   input not in `.scalar` is an error whenever `n != 1` (both `n > 1` and
#'   `n == 0`).
#'
#' @param ... Named inputs to check and optionally recycle: atomic vectors or
#'   S3 vectors (not data frames, matrices or lists).  Unnamed inputs raise a
#'   `pknca_error_recycle_unnamed` programming error; the names must be
#'   unique.
#' @param .scalar Character vector of argument names in `...` that may be
#'   recycled from length 1 to the common length; each must name an input.
#'   Defaults to all argument names in `...`; pass `character()` to require every input to have the
#'   same length with no recycling.
#' @param .message Single non-empty character string describing the length
#'   requirement, shown before the observed lengths on error.
#' @param .class Non-empty character vector of condition classes for
#'   [rlang::abort()] on a length violation.
#' @param .call Call environment passed to [rlang::abort()] so the error
#'   attributes the failure to the calling function.
#' @returns A named list of the inputs from `...`, each of length `n`.
#' @keywords Internal
#' @noRd
pknca_recycle <- function(...,
                          .scalar = names(list(...)),
                          .message,
                          .class,
                          .call = rlang::caller_env()) {
  inputs <- list(...)
  arg_names <- names(inputs)
  if (length(inputs) > 0L &&
      (is.null(arg_names) || any(is.na(arg_names) | arg_names == ""))) {
    rlang::abort(
      "All inputs to pknca_recycle() must be named.",
      class = "pknca_error_recycle_unnamed"
    )
  }
  if (length(inputs) > 0L) {
    checkmate::assert_names(arg_names, type = "unique", .var.name = "...")
  }
  checkmate::assert_string(.message, min.chars = 1L)
  checkmate::assert_character(
    .class,
    min.len = 1L,
    any.missing = FALSE,
    min.chars = 1L
  )
  if (length(inputs) == 0L) {
    return(list())
  }
  checkmate::assert_character(.scalar, any.missing = FALSE)
  checkmate::assert_subset(.scalar, arg_names)
  lens <- lengths(inputs)
  is_scalar_ok <- arg_names %in% .scalar
  non_one <- unique(lens[lens != 1L])
  n <-
    if (length(non_one) == 0L) {
      1L
    } else if (length(non_one) == 1L) {
      non_one
    } else {
      NA_integer_
    }
  valid <- !is.na(n) && all(lens == n | (lens == 1L & is_scalar_ok))
  if (!valid) {
    lengths_text <- paste(sprintf("%s: %d", arg_names, lens), collapse = ", ")
    msg <- sprintf("%s (%s).", sub("[.]$", "", .message), lengths_text)
    rlang::abort(msg, class = .class, call = .call)
  }
  for (i in seq_along(inputs)) {
    if (lens[i] != n) {
      inputs[[i]] <- rep(inputs[[i]], times = n)
    }
  }
  inputs
}
