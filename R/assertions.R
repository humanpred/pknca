#' Assert that an interval is accurately defined as an interval, and return the
#' interval
#'
#' @param interval Numeric vector of two numbers for the start and end time of
#'   integration
#' @param start The start time of the interval
#' @param end The end time of the interval
#' @returns `interval` (or `c(start, end)`)
#' @keywords Internal
assert_intervaltime_single <- function(interval = NULL, start = NULL, end = NULL) {
  if (is.null(interval) && is.null(start) && is.null(end)) {
    rlang::abort("One of `interval` or `start` and `end` must be given", class = "pknca_error_missing_interval")
  }

  if (xor(is.null(start), is.null(end))) {
    rlang::abort("Both `start` and `end` or neither must be given", class = "pknca_error_partial_interval")
  }
  if (!is.null(interval)) {
    abort_check(
      checkmate::check_numeric(
        x = interval,
        sorted = TRUE,
        unique = TRUE,
        any.missing = FALSE,
        len = 2
      ),
      .var.name = "interval",
      class = "pknca_error_interval_invalid"
    )
    abort_check(
      checkmate::check_number(x = interval[1], na.ok = FALSE, finite = TRUE),
      .var.name = "interval[1]",
      class = c(
        "pknca_error_interval_infinite_start",
        "pknca_error_interval_invalid"
      )
    )
  }

  if (!is.null(start)) {
    # Check start and end
    abort_check(
      checkmate::check_number(
        start,
        na.ok = FALSE,
        finite = FALSE,
        null.ok = FALSE
      ),
      .var.name = "start",
      class = "pknca_error_interval_start_invalid"
    )
    abort_check(
      checkmate::check_number(
        start,
        na.ok = FALSE,
        finite = TRUE,
        null.ok = FALSE
      ),
      .var.name = "start",
      class = c(
        "pknca_error_interval_infinite_start",
        "pknca_error_interval_start_invalid"
      )
    )
    abort_check(
      checkmate::check_number(
        end,
        na.ok = FALSE,
        finite = FALSE,
        lower = start,
        null.ok = FALSE
      ),
      .var.name = "end",
      class = "pknca_error_interval_end_invalid"
    )

    if (is.null(interval)) {
      interval <- c(start, end)
    } else if (start != interval[1]) {
      rlang::abort(
        sprintf(
          "`start` must be the same as the first value in the interval if both are given: %s!=%s",
          start,
          interval[1]
        ),
        class = "pknca_error_interval_start_mismatch"
      )
    } else if (end != interval[2]) {
      rlang::abort(
        sprintf(
          "`end` must be the same as the second value in the interval if both are given: %s!=%s",
          end,
          interval[2]
        ),
        class = "pknca_error_interval_end_mismatch"
      )
    }
  }

  interval
}

#' Verify that concentration measurements are valid
#'
#' @param conc Measured concentrations
#' @param any_missing_conc Are any concentration values allowed to be `NA`?
#' @returns `conc` or give an informative error
#' @rdname assert_conc_time
assert_conc <- function(conc, any_missing_conc = TRUE) {
  if (length(conc) == 0) {
    rlang::warn("No concentration data given", class = "pknca_warning_no_concentration")
  } else {
    abort_check(
      checkmate::check_numeric(conc, any.missing = any_missing_conc),
      .var.name = "conc",
      class = "pknca_error_conc_invalid"
    )
    abort_check(
      checkmate::check_numeric(conc, finite = TRUE),
      .var.name = "conc",
      class = c("pknca_error_conc_not_finite", "pknca_error_conc_invalid")
    )
    if (all(is.na(conc))) {
      rlang::warn("All concentration data are missing", class = "pknca_warning_all_concentration_missing")
    } else if (any(!is.na(conc) & as.numeric(conc) < 0)) {
      # as.numeric(conc) is required for compatibility with units
      rlang::warn("Negative concentrations found", class = "pknca_warning_negative_concentration")
    }
  }
  conc
}

#' Verify that time values are valid
#'
#' @param time Time of the measurement of the concentrations
#' @param sorted_time Must the time be unique and monotonically increasing?
#' @returns `time` or give an informative error
#' @rdname assert_conc_time
assert_time <- function(time, sorted_time = TRUE) {
  if (length(time) == 0) {
    rlang::warn("No time data given", class = "pknca_warning_no_time")
  } else {
    abort_check(
      checkmate::check_numeric(
        time,
        any.missing = FALSE,
        sorted = sorted_time,
        unique = sorted_time
      ),
      .var.name = "time",
      class = "pknca_error_time_invalid"
    )
  }
  time
}

#' Verify that the concentrations and times are valid
#'
#' If the concentrations or times are invalid, will provide an error.
#' Reasons for being invalid are
#' \itemize{
#'   \item `time` is not a number
#'   \item `conc` is not a number
#'   \item Any `time` value is NA
#'   \item `time` is not monotonically increasing
#'   \item `conc` and `time` are not the same length
#' }
#'
#' Some cases may generate warnings but allow the data to proceed.
#' \itemize{
#'   \item A negative concentration is often but not always an
#'     error; it will generate a warning.
#' }
#'
#' @returns `NULL`, invisibly, when the data are valid; otherwise an
#'   informative error
#' @examples
#' assert_conc_time(conc = c(0, 2, 1), time = 0:2)
#' # Unsorted times are allowed when `sorted_time = FALSE`
#' assert_conc_time(conc = c(0, 2, 1), time = c(2, 0, 1), sorted_time = FALSE)
#' @export
assert_conc_time <- function(conc, time, any_missing_conc = TRUE, sorted_time = TRUE) {
  assert_conc(conc, any_missing_conc = any_missing_conc)
  assert_time(time, sorted_time = sorted_time)
  abort_check(
    checkmate::check_numeric(conc, len = length(time)),
    .var.name = "conc",
    class = "pknca_error_conc_time_length"
  )
  invisible(NULL)
}

#' Confirm that a value is greater than another value
#'
#' @inheritParams checkmate::assert_numeric
#' @param lower_eq,upper_eq Values where equality is not allowed
#' @param ... Passed to `checkmate::assert_numeric()`
#' @returns `x`
assert_numeric_between <- function(x, any.missing = FALSE, null.ok = FALSE, lower_eq = -Inf, lower = -Inf, upper = Inf, upper_eq = Inf, ..., .var.name = checkmate::vname(x)) {
  abort_check(
    checkmate::check_numeric(
      x,
      any.missing = any.missing,
      null.ok = null.ok,
      lower = lower_eq,
      upper = upper_eq,
      ...
    ),
    .var.name = .var.name,
    class = "pknca_error_numeric_between"
  )
  if (is.null(x) && null.ok) {
    # do nothing
  } else {
    # disallowed missing will have been previously caught
    mask_na <- is.na(x)
    mask_lower <- !mask_na & !is.infinite(lower) & x <= lower
    mask_upper <- !mask_na & !is.infinite(upper) & x >= upper
    msg <- NULL
    if (any(mask_lower)) {
      msg <-
        c(
          msg,
          sprintf("Assertion on '%s' failed: %s is not > %g", .var.name, element_find(mask_lower), lower)
        )
    }
    if (any(mask_upper)) {
      msg <-
        c(
          msg,
          sprintf("Assertion on '%s' failed: %s is not < %g", .var.name, element_find(mask_upper), upper)
        )
    }
    if (length(msg) > 0) {
      rlang::abort(paste(msg, collapse = "\n"), class = "pknca_error_numeric_between")
    }
  }
  x
}

element_find <- function(x) {
  values <- which(x)
  ret_values <-
    if (length(values) > 6) {
      paste(values[1:5], collapse = ", ")
    } else {
      paste(values, collapse = ", ")
    }
  paste(
    ngettext(length(values), msg1 = "Element", msg2 = "Elements"),
    ret_values
  )
}

#' Confirm that a value is greater than another value
#'
#' @inheritParams checkmate::assert_number
#' @param len Ignored (must be 1)
#' @param ... Passed to `assert_numeric_between()`
#' @returns `x` or an informative error
assert_number_between <- function(x, ..., na.ok = FALSE, len = 1, .var.name = checkmate::vname(x)) {
  assert_numeric_between(x, len = 1, .var.name = .var.name, ..., any.missing = na.ok)
}

#' Assert that a value is a dosing interval
#'
#' @param tau The dosing interval
#' @returns `tau` or an informative error
assert_dosetau <- function(tau) {
  assert_number_between(x = tau, lower = 0, .var.name = checkmate::vname(tau), finite = TRUE)
}

#' Assert that a lambda.z value is valid
#'
#' @inheritParams assert_numeric_between
#' @param lambda.z The elimination rate (in units of inverse time) for
#'   extrapolation
#' @returns `lambda.z` or an informative error
assert_lambdaz <- function(lambda.z, any.missing = TRUE, .var.name = checkmate::vname(lambda.z)) {
  assert_numeric_between(x = lambda.z, lower = 0, any.missing = any.missing, .var.name = .var.name, finite = TRUE)
}

# Stop with the classed error `class` when `check_result`, the result of a
# checkmate check_*() function, is not TRUE.  The message is checkmate's, so the
# error reads as checkmate's assert_*() would, and a test can match the class.
abort_check <- function(check_result, .var.name, class, call = rlang::caller_env()) {
  if (!isTRUE(check_result)) {
    rlang::abort(
      message = sprintf("Assertion on '%s' failed: %s.", .var.name, check_result),
      class = class,
      call = call
    )
  }
  invisible(TRUE)
}

#' Build the condition class vector for an invalid PKNCA option value
#'
#' @param name Option name (dots are replaced with underscores in the class).
#' @param subclass Optional more-specific condition class(es) prepended to the
#'   vector.
#' @returns Character vector of condition classes.
#' @keywords Internal
#' @noRd
option_error_class <- function(name, subclass = NULL) {
  c(
    subclass,
    paste0("pknca_error_invalid_option_", gsub(".", "_", name, fixed = TRUE)),
    "pknca_error_invalid_option"
  )
}

#' Validate a single-string choice option
#'
#' Preserves [match.arg()] wording while signaling a classed option error.
#'
#' @param x Value to validate.
#' @param choices Allowed character choices.
#' @param name Option name for error reporting and condition class.
#' @param call Calling environment passed to [rlang::abort()].
#' @returns The matched choice string.
#' @keywords Internal
#' @noRd
match_option_choice <- function(x, choices, name, call = rlang::caller_env()) {
  err_class <- option_error_class(name)
  abort_check(
    checkmate::check_string(x),
    .var.name = name,
    class = err_class,
    call = call
  )
  matched <- pmatch(x, choices)
  if (is.na(matched)) {
    rlang::abort(
      sprintf(
        "'arg' should be one of %s",
        paste(dQuote(choices, q = FALSE), collapse = ", ")
      ),
      class = err_class,
      call = call
    )
  }
  choices[[matched]]
}

#' Assert that a value is a valid AUC method
#'
#' @param method The method for integration (one of 'lin up/log down',
#'   'lin-log', or 'linear')
#' @returns `method` or an informative error
assert_aucmethod <- function(
  method = c("lin up/log down", "linear", "lin-log")
) {
  choices <- eval(formals(assert_aucmethod)$method)
  if (missing(method)) {
    return(choices[[1]])
  }
  match_option_choice(method, choices = choices, name = "auc.method")
}

#' Assert that a character vector only contains PKNCA parameter names
#'
#' @param param A vector of parameter names to check
#' @returns `param` or give an informative error
#' @keywords Internal
assert_param_name <- function(param) {
  abort_check(
    checkmate::check_character(param, any.missing = FALSE, min.chars = 1),
    .var.name = "param",
    class = "pknca_error_invalid_param_name"
  )
  missing_param <- setdiff(param, names(get.interval.cols()))
  if (length(missing_param) > 0) {
    refusals <- parameter_rule_refusals(missing_param)
    rlang::abort(
      paste0(
        sprintf(
          ngettext(
            length(missing_param),
            msg1 = "%s is not a valid PKNCA parameter name",
            msg2 = "%s are not valid PKNCA parameter names"
          ),
          paste(missing_param, collapse = ", ")
        ),
        if (length(refusals) > 0) paste0("  ", paste(refusals, collapse = "  "))
      ),
      class =
        c(
          if (length(refusals) > 0) "pknca_error_parameter_rule_ineligible",
          "pknca_error_invalid_param_name"
        )
    )
  }
  param
}

#' Assert that an object is a PKNCAdata object
#' @param object The PKNCAdata object
#' @returns The object
assert_PKNCAdata <- function(object) {
  if (!inherits(object, "PKNCAdata")) {
    rlang::abort("Must be a PKNCAdata object", class = "pknca_error_not_PKNCAdata")
  }
  if (nrow(object$intervals) == 0) {
    rlang::warn("No intervals given; no calculations will be done.", class = "pknca_warning_no_intervals")
  }
  assert_PKNCAconc(as_PKNCAconc(object))
  object
}

#' @describeIn assert_PKNCAdata Assert that an object is a PKNCAresults object
#' @param object The PKNCAresults object
#' @export
assert_PKNCAresults <- function(object) {
  if (!inherits(object, "PKNCAresults")) {
    rlang::abort("Must be a PKNCAresults object", class = "pknca_error_not_pkncaresults")
  }
  object
}

#' Assert that an object inherits from `PKNCAconc`
#'
#' Checks class membership only without validating half-life columns.
#'
#' @param object Candidate object to validate.
#' @param call Calling environment passed to [rlang::abort()].
#' @returns `object`, invisibly, or aborts with `pknca_error_not_concdata`.
#' @keywords Internal
#' @noRd
assert_PKNCAconc_class <- function(object, call = rlang::caller_env()) {
  if (!inherits(object, "PKNCAconc")) {
    rlang::abort(
      "Must be a PKNCAconc object",
      class = "pknca_error_not_concdata",
      call = call
    )
  }
  invisible(object)
}

#' @describeIn assert_PKNCAdata Assert that an object is a PKNCAconc object
#' @param object The PKNCAconc object
#' @export
assert_PKNCAconc <- function(object) {
  assert_PKNCAconc_class(object)
  # A half-life point selection column of any other type selects nothing
  # rather than erroring, so require logical here.  PKNCAconc() validates at
  # construction and pk.nca() re-checks, catching a column replaced after.
  data_name <- getDataName(object)
  for (attr_name in c("exclude_half.life", "include_half.life")) {
    col_name <- object$columns[[attr_name]]
    if (!is.null(col_name) && all(col_name %in% names(object[[data_name]]))) {
      current_col <- object[[data_name]][[col_name]]
      if (!is.logical(current_col)) {
        rlang::abort(
          sprintf(
            "The %s column ('%s') must be a logical (TRUE/FALSE/NA) column, not %s",
            attr_name, col_name, class(current_col)[1]
          ),
          class = "pknca_error_half_life_column_not_logical"
        )
      }
    }
  }
  object
}

#' @describeIn assert_PKNCAdata Assert that an object is a PKNCAdose object
#' @param object The PKNCAdose object
#' @export
assert_PKNCAdose <- function(object) {
  if (!inherits(object, "PKNCAdose")) {
    rlang::abort("Must be a PKNCAdose object", class = "pknca_error_not_dosedata")
  }
  object
}

#' @describeIn assert_unit Assert that a column name contains character or
#'   factor data (that could be a unit specification)
assert_unit_col <- function(unit, data) {
  abort_check(
    checkmate::check_character(unit, len = 1),
    .var.name = "unit",
    class = "pknca_error_invalid_unit"
  )
  abort_check(
    checkmate::check_data_frame(data),
    .var.name = "data",
    class = "pknca_error_invalid_unit"
  )
  abort_check(
    checkmate::check_names(names(data), must.include = unit),
    .var.name = "names(data)",
    class = "pknca_error_invalid_unit"
  )
  # Coerce factor columns to character so unit labels are read as a column.
  # Other column types stay rejected because a non-character column (such as
  # a numeric column) may share its name with a unit value.
  col_vals <- data[[unit]]
  if (is.factor(col_vals)) {
    col_vals <- as.character(col_vals)
  }
  abort_check(
    checkmate::check_character(col_vals),
    .var.name = "data[[unit]]",
    class = "pknca_error_invalid_unit"
  )
  structure(unit, unit_type = "column")
}

#' @describeIn assert_unit Assert that a value may be a single unit
#'
#' The function does not verify that it is a real unit like "ng/mL" only that it
#' is a single character string.
assert_unit_value <- function(unit) {
  if (is.null(unit)) {
    return(unit)
  }

  abort_check(
    checkmate::check_character(unit, len = 1),
    .var.name = "unit",
    class = "pknca_error_invalid_unit"
  )

  structure(unit, unit_type = "value")
}

#' Assert that a value may either be a column name in the data (first) or a
#' single unit value (second)
#'
#' @param unit The column name or unit value
#' @param data The data.frame that contains a column named `unit`
#' @returns `unit` with an attribute of "unit_type" that is either "column" or
#'   "value", or `NULL` if `is.null(unit)`
assert_unit <- function(unit, data) {
  unit_col <- try(assert_unit_col(unit = unit, data = data), silent = TRUE)
  unit_value <- try(assert_unit_value(unit = unit), silent = TRUE)
  if (!inherits(unit_col, "try-error")) {
    unit_col
  } else if (!inherits(unit_value, "try-error")) {
    unit_value
  } else {
    # Re-raise the unit_col error. That is better than unit_value since it is
    # stricter.
    rlang::abort(unit_col, class = "pknca_error_invalid_unit")
  }
}

#' Validate the `units` argument for [time_calc()]
#'
#' @param units Candidate unit value
#' @param allow_null Is `NULL` accepted?
#' @returns `units`, invisibly, or aborts with `pknca_error_time_calc_units`
#' @keywords Internal
#' @noRd
assert_time_calc_units <- function(units, allow_null = TRUE) {
  valid_units <- names(pknca_difftime_unit_map)
  if (allow_null && is.null(units)) {
    return(invisible(units))
  }
  if (!checkmate::test_choice(units, choices = valid_units)) {
    choices_txt <- pknca_difftime_unit_choices_text()
    msg <-
      if (allow_null) {
        sprintf("`units` must be `NULL` or one of %s.", choices_txt)
      } else {
        sprintf("`units` must be one of %s.", choices_txt)
      }
    rlang::abort(msg, class = "pknca_error_time_calc_units")
  }
  invisible(units)
}

# Stop with the classed error `class` when `invalid` is TRUE, saying what
# `arg` (the argument as the user gave it) must be.  The checks of the simple
# calculation functions refuse only the inputs that already failed on R 4.3 and
# later before the checks were added, so a call that returned a value there
# keeps returning it.
abort_invalid <- function(invalid, arg, requirement, class, call = rlang::caller_env()) {
  abort_check(if (isTRUE(invalid)) requirement else TRUE, arg, class = class, call = call)
}

# Is `x` one value that the code using it can take as a condition:  `if (x)`,
# `if (!x)`, or `x && y` (`uses`)?  The rules are written out from what R does
# with one value, which is the same from R 4.1 on, so the values refused are
# the ones that stop with an R error.  A value that is not one value is
# refused on every R version (R before 4.3 used the first element of a longer
# value in some of these uses).  One NA of any type is accepted with `na_ok`.
is_condition_value <- function(x, uses = "if", na_ok = FALSE) {
  if (na_ok && length(x) == 1 && !is.list(x) && isTRUE(is.na(x))) {
    return(TRUE)
  }
  all(vapply(X = uses, FUN = condition_use_accepts, FUN.VALUE = TRUE, x = x))
}

# Does one use of a condition (see is_condition_value()) accept `x`?
condition_use_accepts <- function(use, x) {
  switch(
    use,
    "if" = condition_if_accepts(x),
    not = condition_not_accepts(x),
    and = condition_and_accepts(x)
  )
}

# The text that `if ()` reads as TRUE or FALSE (R's `StringTrue()` and
# `StringFalse()`); `if ()` refuses any other text
condition_text_values <- c("TRUE", "true", "True", "T", "FALSE", "false", "False", "F")

# The types that `if ()` and `&&` read as a number
condition_number_types <- c("logical", "integer", "double", "complex")

# `if (x)`:  one value that is not NA, of a number type (whatever its class, so
# a Date and a factor, read by its code, are accepted), raw, or one of
# `condition_text_values`.  A list, a data frame included, is refused.
condition_if_accepts <- function(x) {
  if (!is.atomic(x) || length(x) != 1) {
    FALSE
  } else if (is.character(x)) {
    x %in% condition_text_values
  } else if (is.raw(x)) {
    TRUE
  } else {
    typeof(x) %in% condition_number_types && !is.na(unclass(x))
  }
}

# `if (!x)`:  `!` refuses text and a list, and a value with a class (a Date, a
# factor, a difftime) has a `!` that refuses it, except a data frame of one
# row and one column, whose `!` is that of its column.  `if ()` then refuses
# NA.
condition_not_accepts <- function(x) {
  if (is.data.frame(x)) {
    identical(dim(x), c(1L, 1L)) && condition_not_accepts(x[[1]])
  } else {
    !is.object(x) && is.atomic(x) && length(x) == 1 &&
      typeof(x) %in% c(condition_number_types, "raw") && !is.na(x)
  }
}

# `x && y`:  one value of a number type that is not a factor; text and raw are
# refused.  NA is accepted (`NA && y` is not an error); the `if ()` that uses
# the result refuses it.
condition_and_accepts <- function(x) {
  is.atomic(x) && length(x) == 1 && !is.factor(x) && typeof(x) %in% condition_number_types
}

# The c0 and AUXC of an IV correction, checked where they are used:  a value
# that is text or a list cannot be added to an AUC
abort_invalid_auxciv_values <- function(c0, auxc, auxc_name, call) {
  abort_invalid(
    is.character(c0) && !is.na(c0), "c0", "Must be one number (or NA)",
    class = "pknca_error_c0_invalid", call = call
  )
  abort_invalid(
    (is.character(auxc) && !(length(auxc) == 1 && is.na(auxc))) || (is.list(auxc) && !is.data.frame(auxc)), auxc_name,
    "Must be a number (or NA)",
    class = "pknca_error_auxc_invalid", call = call
  )
}

# Shared AUC/AUMC input checks used by pk.calc.auxc() and pk.calc.auxcint().
assert_auc_check <- function(check, call = rlang::caller_env()) {
  abort_invalid(
    !is_condition_value(check),
    "check",
    "Must be TRUE or FALSE (one value, not NA)",
    class = "pknca_error_check_invalid",
    call = call
  )
  invisible(check)
}

assert_auc_lambdaz <- function(lambda.z, call = rlang::caller_env()) {
  is_na_val <-
    !is.null(lambda.z) && is.atomic(lambda.z) && !is.object(lambda.z) &&
    all(is.na(lambda.z))
  abort_invalid(
    is.null(lambda.z) || !is.atomic(lambda.z) ||
      !(is.numeric(lambda.z) || is_na_val),
    "lambda.z",
    "Must be numeric (or NA)",
    class = "pknca_error_lambdaz_invalid",
    call = call
  )
  abort_invalid(
    length(lambda.z) != 1L,
    "lambda.z",
    sprintf("Must have length 1, but has length %d", length(lambda.z)),
    class = "pknca_error_lambdaz_invalid",
    call = call
  )
  lambda.z <- if (is.na(lambda.z)) NA_real_ else as.numeric(lambda.z)
  assert_lambdaz(lambda.z, .var.name = "lambda.z")
  invisible(lambda.z)
}

assert_auc_clast <- function(clast, clast_name = "clast",
                             call = rlang::caller_env()) {
  is_na_val <-
    !is.null(clast) && is.atomic(clast) && !is.object(clast) &&
    length(clast) == 1L && isTRUE(is.na(clast))
  invalid <-
    is.null(clast) ||
    !is.atomic(clast) ||
    length(clast) != 1L ||
    (!is.numeric(clast) && !is_na_val)
  abort_invalid(
    invalid,
    clast_name,
    "Must be one number (or NA)",
    class = "pknca_error_clast_invalid",
    call = call
  )
  clast <- if (is.na(clast)) NA_real_ else as.numeric(clast)
  invisible(clast)
}

# Closest candidate name(s) in `choices` for a misspelled argument or method.
suggest_closest_arg <- function(name, choices) {
  choices <- choices[!is.na(choices)]
  if (!length(choices) || length(name) != 1L || is.na(name) ||
      nchar(name) < 2L) return(character())
  dists <- as.integer(utils::adist(name, choices, ignore.case = TRUE)[1L, ])
  best <- min(dists)
  hit <- which(dists == best)
  keep <- best <= pmin(3L, ceiling(pmin(nchar(name), nchar(choices[hit])) / 3))
  if (any(keep)) return(choices[hit[keep]])
  if (nchar(name) < 3L) return(character())
  choices[startsWith(tolower(choices), tolower(name))]
}

# Format one unrecognized name with an optional closest-match suggestion.
format_unknown_arg <- function(name, choices, label = name, quote = "`") {
  if (length(label) != 1L || is.na(label) || !nzchar(label)) return("(unnamed)")
  base <- paste0(quote, label, quote)
  suggested <- suggest_closest_arg(name, choices)
  if (!length(suggested)) return(base)
  opts <- paste0(quote, suggested, quote, collapse = " or ")
  sprintf("%s (did you mean %s?)", base, opts)
}

# Validate a character vector of argument names (empty string for unnamed)
# against `allowed`.  Unnamed, unknown, or duplicate names abort with
# `pknca_error_unknown_argument`, suggesting close matches from `valid_args`.
assert_unknown_dot_names <- function(dot_names, fun = NULL,
                                     allowed = character(),
                                     valid_args = character(), hint = "",
                                     unnamed_hint = "",
                                     call = rlang::caller_env()) {
  if (length(dot_names) == 0L) return(invisible(NULL))
  is_unnamed <- is.na(dot_names) | !nzchar(dot_names)
  dot_names[is_unnamed] <- ""
  where <- if (is.null(fun)) "" else sprintf(" to %s()", fun)
  quote <- if (is.null(fun)) "" else "`"
  is_bad <- is_unnamed | !(dot_names %in% allowed)
  if (any(is_bad)) {
    formatted <- vapply(
      unique(dot_names[is_bad]), format_unknown_arg, character(1L),
      choices = valid_args, quote = quote
    )
    extra_hint <- if (any(is_unnamed)) unnamed_hint else ""
    msg <- sprintf(
      "Unknown argument(s)%s: %s.%s%s",
      where, paste(formatted, collapse = ", "), hint, extra_hint
    )
    rlang::abort(msg, class = "pknca_error_unknown_argument", call = call)
  }
  dups <- unique(dot_names[duplicated(dot_names)])
  if (length(dups) > 0L) {
    msg <- sprintf(
      "Duplicate argument(s)%s: %s.",
      where, paste0(quote, dups, quote, collapse = ", ")
    )
    rlang::abort(msg, class = "pknca_error_unknown_argument", call = call)
  }
  invisible(NULL)
}

# Validate `...` against `allowed` and return the matched arguments invisibly.
# Unnamed, unknown, or duplicate arguments abort with
# `pknca_error_unknown_argument`, suggesting close matches from `valid_args`.
assert_unknown_dots <- function(fun = NULL, ..., allowed = character(),
                                valid_args = NULL, hint = "",
                                unnamed_hint = "",
                                call = rlang::caller_env()) {
  if (...length() == 0L) return(invisible(list()))
  dot_names <- ...names()
  if (is.null(dot_names)) dot_names <- rep("", ...length())
  if (is.null(valid_args)) {
    caller_fn <- sys.function(sys.parent())
    if (is.function(caller_fn)) valid_args <- names(formals(caller_fn))
    valid_args <- union(valid_args, allowed)
    valid_args <- valid_args[!startsWith(valid_args, ".")]
  }
  assert_unknown_dot_names(
    dot_names = dot_names,
    fun = fun,
    allowed = allowed,
    valid_args = valid_args,
    hint = hint,
    unnamed_hint = unnamed_hint,
    call = call
  )
  invisible(list(...))
}
