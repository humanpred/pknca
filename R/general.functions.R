# Wrapper around requireNamespace() so tests can simulate missing Suggested
# packages without mocking base::requireNamespace().  For "units", also require
# the minimum supported version so older releases are treated as absent.
pknca_has_package <- function(pkg) {
  if (identical(pkg, "units")) {
    return(pknca_units_usable())
  }
  requireNamespace(pkg, quietly = TRUE)
}

# "name=value, name=value" text for messages.  A data.frame gives one string
# per row; a named list or one-row data.frame gives a single string.
name_value_text <- function(x, collapse = ", ") {
  x <- as.data.frame(x)
  vapply(
    X = seq_len(nrow(x)),
    FUN = function(row_idx) {
      values <-
        vapply(
          X = x,
          FUN = function(col) as.character(col[[row_idx]]),
          FUN.VALUE = ""
        )
      paste(names(x), values, sep = "=", collapse = collapse)
    },
    FUN.VALUE = ""
  )
}

#' Generate names guaranteed not to collide with existing names
#'
#' Appends `new_names` to the unique entries of `existing_names`,
#' disambiguates with [make.unique()], and returns the disambiguated entries
#' corresponding to `new_names`.
#'
#' @param existing_names Character vector of existing names to avoid
#' @param new_names Character vector of candidate names to make unique
#' @returns A character vector the same length as `new_names` whose values are
#'   disjoint from `existing_names` and unique among themselves
#' @keywords Internal
#' @noRd
pknca_unique_names <- function(existing_names, new_names) {
  checkmate::assert_character(existing_names, any.missing = FALSE)
  checkmate::assert_character(
    new_names,
    any.missing = FALSE,
    min.chars = 1L
  )
  if (length(new_names) == 0L) {
    return(character(0))
  }
  existing_unique <- unique(existing_names)
  unique_names <- make.unique(c(existing_unique, new_names))
  unique_names[seq_along(new_names) + length(existing_unique)]
}

#' Unique rows of a data frame, preserving zero-column inputs across R versions
#'
#' Before R 4.5, `duplicated()` on a zero-column data frame returns
#' `logical(0)`, causing `unique()` to return zero rows on a `data.frame` and
#' error on a tibble.  A zero-column data frame with one or more rows has one
#' unique empty row; an empty one has zero rows.  Inputs with one or more
#' columns delegate to [unique()].
#'
#' @param x A data.frame (including tibbles)
#' @returns A data.frame of the same class as `x` with duplicate rows removed
#' @keywords Internal
#' @noRd
pknca_unique_rows <- function(x) {
  checkmate::assert_data_frame(x)
  if (ncol(x) == 0L) {
    if (nrow(x) > 0L) x[1L, , drop = FALSE] else x[0L, , drop = FALSE]
  } else {
    unique(x)
  }
}

#' Check that the conversion to a data type does not change the number
#' of NA values
#'
#' @param x the value to convert
#' @param FUN the function to use for conversion
#' @param \dots arguments passed to `FUN`
#' @return `FUN(x, ...)` or an error if the set of NAs change.
#' @export
check.conversion <- function(x, FUN, ...) {
  ret <- FUN(x, ...)
  new.na <- sum(is.na(x) != is.na(ret))
  if (new.na != 0)
    # FIXME: It would be nice to have it give the function name as
    # part of the error
    rlang::abort(
      sprintf("%g new NA value(s) created during conversion", new.na),
      class = "pknca_error_new_na_conversion"
    )
  ret
}

# Format a single rounded non-zero value in scientific notation with `digits`
# decimal places on the original scale (`digits + logval` in the mantissa).
format_sci_scalar <- function(x, digits, sci_sep) {
  logval <- floor(log10(abs(x)))
  paste0(
    formatC(
      x / 10^logval,
      format = "f",
      digits = max(0, digits + logval)
    ),
    sci_sep,
    formatC(logval, format = "d")
  )
}

#' Round a value to a defined number of digits printing out trailing zeros, if
#' applicable.
#'
#' @param x The number to round
#' @param digits integer indicating the number of decimal places
#' @param sci_range See help for [signifString()] (and you likely want
#'   to round with `signifString` if you want to use this argument)
#' @param sci_sep The separator to use for scientific notation strings
#'   (typically this will be either "e" or "x10^" for computer- or
#'   human-readable output).
#' @param si_range Deprecated, please use `sci_range`
#' @return A string with the value
#' @details Values that are not standard numbers like `Inf`, `NA`, and
#'   `NaN` are returned as `"Inf"`, `"NA"`, and `NaN`.
#' @seealso [round()], [signifString()]
#' @export
roundString <- function(x, digits=0, sci_range=Inf, sci_sep="e", si_range) {
  if (!missing(si_range)) {
    .Deprecated(new="roundString with the sci_range argument",
                msg="The si_range argument is deprecated, please use sci_range")
    sci_range <- si_range
  }
  if (length(digits) == 1) {
    mask_na <- is.na(x)
    mask_aschar <- is.nan(x) | is.infinite(x)
    mask_manip <- !(mask_na | mask_aschar)
    ret <- rep(NA_character_, length(x))
    # Put in the special values
    if (any(mask_na)) {
      ret[mask_na] <- "NA"
    }
    if (any(mask_aschar)) {
      ret[mask_aschar] <- as.character(x[mask_aschar])
    }
    if (any(mask_manip)) {
      xtmp <- round(x[mask_manip], digits)
      mask_sci <-
        xtmp != 0 &
        abs(log10(abs(xtmp))) >= sci_range
      mask_no_sci <- !mask_sci
      if (any(mask_sci)) {
        ret[mask_manip][mask_sci] <-
          vapply(
            X = xtmp[mask_sci],
            FUN = format_sci_scalar,
            FUN.VALUE = character(1),
            digits = digits,
            sci_sep = sci_sep
          )
      }
      if (any(mask_no_sci)) {
        if (digits < 0) {
          ret[mask_manip][mask_no_sci] <-
            formatC(xtmp[mask_no_sci], format='f', digits=0)
        } else {
          ret[mask_manip][mask_no_sci] <-
            formatC(xtmp[mask_no_sci], format='f', digits=digits)
        }
      }
    }
    ret
  } else if (length(x) == length(digits)) {
    if (length(x) == 0) {
      character(0)
    } else {
      mapply(
        roundString,
        x,
        digits = digits,
        sci_range = sci_range,
        sci_sep = sci_sep
      )
    }
  } else {
    rlang::abort("digits must either be a scalar or the same length as x", class = "pknca_error_digits_length")
  }
}

#' Round a value to a defined number of significant digits printing out trailing
#' zeros, if applicable.
#'
#' @param x The number to round
#' @param digits integer indicating the number of significant digits, either
#'   a scalar or a vector the same length as `x`
#' @param sci_range integer (or `Inf`) indicating when to switch to
#'   scientific notation instead of floating point. Zero indicates always use
#'   scientific; `Inf` indicates to never use scientific notation;
#'   otherwise, scientific notation is used when `abs(log10(x)) > si_range`.
#' @param sci_sep The separator to use for scientific notation strings
#'   (typically this will be either "e" or "x10^" for computer- or
#'   human-readable output).
#' @param si_range Deprecated, please use `sci_range`
#' @param ... Arguments passed to methods.
#' @return A string with the value
#' @details Values that are not standard numbers like `Inf`, `NA`, and
#'   `NaN` are returned as `"Inf"`, `"NA"`, and `NaN`.
#' @seealso [signif()], [roundString()]
#' @export
signifString <- function(x, ...)
  UseMethod("signifString")

#' @rdname signifString
#' @export
signifString.data.frame <- function(x, ...) {
  ret <- lapply(x,
                function(y) {
                  if (is.numeric(y) && !is.factor(y)) {
                    signifString(x=y, ...)
                  } else {
                    y
                  }
                })
  ret <- as.data.frame(ret)
  rownames(ret) <- rownames(x)
  colnames(ret) <- colnames(x)
  ret
}

#' @rdname signifString
#' @export
signifString.default <- function(x, digits=6, sci_range=6, sci_sep="e", si_range, ...) {
  if (length(list(...))) {
    rlang::abort("Additional, unsupported arguments were passed", class = "pknca_error_unsupported_args")
  }
  if (!missing(si_range)) {
    .Deprecated(new="roundString with the sci_range argument",
                msg="The si_range argument is deprecated, please use sci_range")
    sci_range <- si_range
  }
  if (!(length(digits) == 1 || length(digits) == length(x))) {
    rlang::abort(
      "digits must either be a scalar or the same length as x",
      class = "pknca_error_digits_length"
    )
  }
  mask_na <- is.na(x)
  mask_aschar <- is.nan(x) | is.infinite(x)
  mask_manip <- !(mask_na | mask_aschar)
  ret <- rep(NA, length(x))
  # Put in the special values
  if (any(mask_na)) {
    ret[mask_na] <- "NA"
  }
  if (any(mask_aschar)) {
    ret[mask_aschar] <- as.character(x[mask_aschar])
  }
  if (any(mask_manip)) {
    xtmp <- x[mask_manip]
    digits_tmp <-
      if (length(digits) == 1) {
        rep(digits, length(xtmp))
      } else {
        digits[mask_manip]
      }
    toplog <- bottomlog <- rep(NA, length(xtmp))
    # When 0 give the digits as the output
    mask_zero <- xtmp %in% 0
    bottomlog[mask_zero] <- digits_tmp[mask_zero]
    # Otherwise set it to digits orders of magnitude lower than the
    # current value
    toplog <- log10(abs(xtmp))
    # When the order of magnitude is an exact log 10, move up one so
    # that the math works for determining the lower log.
    mask.exact.log <- (toplog %% 1) %in% 0
    toplog[mask.exact.log] <- toplog[mask.exact.log] + 1
    toplog <- ceiling(toplog)
    mask_nonzero <- is.na(bottomlog)
    bottomlog[mask_nonzero] <-
      digits_tmp[mask_nonzero] - toplog[mask_nonzero]
    # Find times when rounding increases the toplog and shift up the
    # bottomlog to a corresponding degree. e.g. x=0.9999 and digits=2
    # should be 1.0 not 1.00.
    newtoplog <- log10(abs(round(xtmp, digits=bottomlog)))
    mask.exact.log <- (newtoplog %% 1) %in% 0
    newtoplog[mask.exact.log] <- newtoplog[mask.exact.log] + 1
    newtoplog <- ceiling(newtoplog)
    mask.move.up <- toplog < newtoplog
    bottomlog[mask.move.up] <- bottomlog[mask.move.up] - 1
    # Do the rounding
    ret[mask_manip] <- roundString(xtmp, digits=bottomlog,
                                   sci_range=sci_range, sci_sep=sci_sep)
  }
  ret
}

#' Find the summary statistic value with a different value if the input is
#' zero-length.
#'
#' @details If `na.rm` is `TRUE`, then `NA` values will be removed prior to the
#'   check if `length(c(...)) == 0`.
#'
#' @param ... objects to find the summary_statistic for (combined with `c()`
#'   prior to calculation)
#' @param na.rm a logical indicating whether missing values should be removed
#'   (see Details).
#' @param zero_length The value to return if `length(x) == 0`
#' @param FUN the summary statistic function (such as `max` or `min`)
#' @return Either `zero_length` or `FUN(...)`
#' @noRd
zero_len_summary <- function(FUN) {
  # nocov start
  function(..., na.rm=FALSE, zero_length=NA) {
    x <- c(...)
    if (na.rm) {
      x <- stats::na.omit(x)
    }
    if (length(x) == 0) {
      zero_length
    } else {
      FUN(x)
    }
  }
  # nocov end
}

#' @describeIn zero_len_summary Find the maximum value with a different value if
#'   the input is zero-length
#' @noRd
max_zero_len <- zero_len_summary(FUN=max)
#' @describeIn zero_len_summary Find the minimum value with a different value if
#'   the input is zero-length
#' @noRd
min_zero_len <- zero_len_summary(FUN=min)
