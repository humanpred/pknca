#' Create a PKNCAdose object
#'
#' @param data A data frame with time and the groups defined in `formula`.
#' @param formula The formula defining the `dose.amount~time|groups` where
#'   `time` is the time of the dosing and `dose.amount` is the amount
#'   administered at that time (see Details and the "Formula structure"
#'   section).  The `time` may be numeric, or it may be a date-time (POSIXct)
#'   or a date (Date) when the concentration time is too (see the "Date-time
#'   input" section of [PKNCAconc()]).
#' @param route Define the route of administration.  The value may be either a
#'   column name from the `data` (checked first) or a character string of either
#'   `"extravascular"` or `"intravascular"` (checked second).  If given as a
#'   column name, then every value of the column must be either
#'   `"extravascular"` or `"intravascular"`.  If omitted, an existing `route`
#'   column in `data` is used (with a message) and validated; otherwise
#'   `"extravascular"` is assumed.  A value given here replaces an existing
#'   `route` column.
#' @param rate,duration (optional) for `"intravascular"` dosing, the rate or
#'   duration of dosing.  If given as a character string, it is the name of a
#'   column from the `data`, and if given as a number, it is the value for all
#'   doses.  Only one may be given; if neither is given, an existing `duration`
#'   column in `data` is used (with a message) and validated, or otherwise the
#'   dose is assumed to be a bolus (`duration = 0`).  If `rate` is given, then
#'   the dose amount must be given (the left hand side of the `formula`;
#'   `pknca_error_rate_without_dose` otherwise), and the duration of each dose
#'   is its amount divided by its rate.  A missing dose amount or rate, or a
#'   rate of zero, gives no valid duration
#'   (`pknca_error_dose_invalid_duration`); a non-numeric `rate` or unknown
#'   column name signals `pknca_error_dose_invalid_rate` (inheriting from
#'   `pknca_error_dose_invalid_duration`).
#'   A numeric duration is in the time unit of the analysis; a difftime
#'   duration is converted to that unit in [PKNCAdata()].
#' @param time.nominal (optional) The name of the nominal time column (if the
#'   main time variable is actual time).  Must be a column name in `data`
#'   (`pknca_error_timenominal_not_in_data` otherwise).  The `time.nominal` is
#'   not used during calculations; it is available to assist with data summary
#'   and checking.
#' @param exclude (optional) The name of a column with doses to exclude
#'   from calculations and summarization.  If given, the column should have
#'   values of `NA` or `""` for doses to include and non-empty text for
#'   doses to exclude.
#' @param ... Ignored.
#' @returns A PKNCAdose object that can be used for automated NCA.
#' @details The `formula` for a `PKNCAdose` object can be
#'   given three ways: one-sided (missing left side), one-sided (missing
#'   right side), or two-sided.  Each of the three ways can be given
#'   with or without groups.  When given one-sided missing the left
#'   side, the left side can either be omitted or can be given as a
#'   period (`.`): `~time|treatment+subject` and
#'   `.~time|treatment+subject` are identical, and dose-related NCA
#'   parameters will all be reported as not calculable (for example,
#'   clearance).  When given one-sided missing the right side, the right
#'   side must be specified as a period (`.`):
#'   `dose~.|treatment+subject`, and only a single row may be given
#'   per group.  When the right side is missing, PKNCA assumes that the
#'   same dose is given in every interval.  When given as a two-sided
#'   formula, both the dose amount and time are used directly from the
#'   data.
#'
#'   A negative numeric dose amount is an error (`pknca_error_dose_negative`,
#'   naming the rows), here and again in [pk.nca()] for a dose made negative
#'   later (for example by `mutate()`).  A zero or missing amount is allowed,
#'   and a row excluded with `exclude` is not checked.  A dose column that is
#'   not numeric is not checked here.
#' @inheritSection PKNCAconc Formula structure
#' @family PKNCA objects
#' @export
PKNCAdose <- function(data, ...)
  UseMethod("PKNCAdose")

#' @rdname PKNCAdose
#' @export
PKNCAdose.default <- function(data, ...) {
  PKNCAdose.data.frame(as.data.frame(data), ...)
}
#' @rdname PKNCAdose
#' @export
PKNCAdose.tbl_df <- function(data, ...) {
  PKNCAdose.data.frame(as.data.frame(data), ...)
}

#' @rdname PKNCAdose
#' @param doseu Either unit values (e.g. "mg") or column names within the data
#'   where units are provided.
#' @param doseu_pref Preferred units for reporting (not column names)
#' @export
PKNCAdose.data.frame <- function(data, formula, route, rate, duration,
                                 time.nominal, exclude = NULL, ...,
                                 doseu = NULL, doseu_pref = NULL) {
  # The data must have... data
  checkmate::assert_data_frame(data, min.rows = 1)

  # Check inputs
  if (!missing(time.nominal)) {
    assert_time_nominal_col(time.nominal = time.nominal, data = data)
  }
  # Verify that all the variables in the formula are columns in the data.
  parsed_form_raw <- parse_formula_to_cols(form = formula)
  if (length(parsed_form_raw$groups_left_of_slash) > 0) {
    rlang::abort(
      "formula for PKNCAdose may not include a slash",
      class = "pknca_error_formula_slash"
    )
  }
  assert_group_cols_not_ref(parsed_form_raw$groups)
  parsed_form <-
    list(
      dose = parsed_form_raw$lhs,
      time = parsed_form_raw$rhs,
      groups = list(
        group_vars = parsed_form_raw$groups,
        group_analyte = character()
      )
    )
  # Check that formula variables exist in the data.
  if (length(parsed_form$dose) == 1 &&
      !(parsed_form$dose %in% names(data))) {
    # the "." is handled in parse_formula_to_cols
    rlang::abort(
      sprintf(
        paste0(
          "The left side formula must be a variable in the data, empty, ",
          "or '.' (not found: '%s')."
        ),
        parsed_form$dose
      ),
      class = "pknca_error_formula_lhs_not_in_data"
    )
  }
  if (length(parsed_form$time) == 1 &&
      !(parsed_form$time %in% names(data))) {
    rlang::abort(
      sprintf(
        paste0(
          "The right side formula must be a variable in the data or '.' ",
          "(not found: '%s')."
        ),
        parsed_form$time
      ),
      class = "pknca_error_formula_rhs_not_in_data"
    )
  }
  missing_groups <- setdiff(unlist(parsed_form$groups), names(data))
  if (length(missing_groups) > 0) {
    rlang::abort(
      sprintf(
        paste0(
          "All of the variables in the groups must be in the data ",
          "(not found: %s)."
        ),
        paste(sprintf("'%s'", missing_groups), collapse = ", ")
      ),
      class = "pknca_error_groups_not_in_data"
    )
  }
  ret <-
    list(
      data = data,
      formula = formula,
      columns = parsed_form
    )
  class(ret) <- c("PKNCAdose", class(ret))
  ret <- setExcludeColumn(ret, exclude = exclude)
  # Values must be unique (one value per measurement), check after the exclusion
  # column has been added to the object so that exclusions can be accounted for
  # in duplicate checking.
  duplicate_check(object = ret, data_type = "dosing")

  # Do some general checking of the dose and time data.
  # Disregard points that will be excluded.
  is_excluded <- !is.na(normalize_exclude(ret))
  # Check for missing independent variable (time) in non-excluded rows
  mask.indep <- is.na(getIndepVar.PKNCAdose(ret)) & !is_excluded
  if (any(mask.indep) && !all(is.na(getIndepVar.PKNCAdose(ret)[!is_excluded]))) {
    rlang::abort(
      "Some but not all values are missing for the independent variable, please see the help for PKNCAdose for how to specify the formula and confirm that your data has dose times for all doses.",
      class = "pknca_error_partial_missing_indepvar"
    )
  }
  assert_dose_not_negative(ret)
  if (length(parsed_form$time) == 1 && inherits(data[[parsed_form$time]], "Date")) {
    pknca_warn_date_time(time_col = parsed_form$time, data_type = "dose")
  }
  if (missing(route)) {
    ret <- setRoute(ret)
  } else {
    ret <- setRoute(ret, route)
  }
  # The dose is the column name, which setDuration.PKNCAdose() uses by default
  ret <- setDuration.PKNCAdose(ret, duration=duration, rate=rate)
  if (!missing(time.nominal)) {
    ret <-
      setAttributeColumn(object=ret,
                         attr_name="time.nominal",
                         col_name=time.nominal)
  }

  # Unit handling
  ret <-
    pknca_set_units(
      ret,
      units_orig = list(doseu = doseu),
      units_pref = list(doseu_pref = doseu_pref)
    )

  ret
}

#' Set the dosing route
#'
#' @param object A PKNCAdose object
#' @param route A character string indicating one of the following:  the column
#'   from the data which indicates the route of administration, a scalar
#'   indicating the route of administration for all subjects, or a vector
#'   indicating the route of administration for each dose in the dataset.
#' @param ... Arguments passed to another setRoute function
#' @returns The object with an updated route
#' @export
setRoute <- function(object, ...) {
  UseMethod("setRoute")
}
#' @rdname setRoute
#' @export
setRoute.PKNCAdose <- function(object, route, ...) {
  orig_names <- names(object$data)
  if (missing(route)) {
    # The route silently defaults to extravascular by design.
    object <-
      setAttributeColumn(object=object,
                         attr_name="route",
                         default_value="extravascular")
  } else {
    object <-
      setAttributeColumn(object=object,
                         attr_name="route",
                         col_or_value=route)
  }
  route_vals <- getAttributeColumn(object = object, attr_name = "route")[[1]]
  bad_mask <- !(tolower(route_vals) %in% c("extravascular", "intravascular"))
  if (any(bad_mask)) {
    bad_vals <- unique(route_vals[bad_mask])
    bad_labels <- ifelse(
      is.na(bad_vals),
      "NA",
      sprintf("'%s'", as.character(bad_vals))
    )
    shown <- paste(utils::head(bad_labels, 5L), collapse = ", ")
    if (length(bad_labels) > 5L) {
      shown <- paste0(shown, ", ...")
    }
    col_hint <-
      if (!missing(route) && is_missing_col_name(route, orig_names)) {
        " (not found as a column name in the input data)"
      } else {
        ""
      }
    rlang::abort(
      sprintf(
        paste0(
          "route must have values of either 'extravascular' or ",
          "'intravascular'.  Please set to one of those values and retry.  ",
          "Invalid value(s): %s%s."
        ),
        shown,
        col_hint
      ),
      class = "pknca_error_invalid_route"
    )
  }
  object
}

#' Set the duration of dosing or measurement
#'
#' @param object An object to set a duration on
#' @param duration The value to set for the duration or the name of the column
#'   in the data to use for the duration.
#' @param rate (for PKNCAdose objects only) The rate of infusion
#' @param dose (for PKNCAdose objects only) The name of the dose column (the
#'   default, from the formula), or the dose amounts (a value, or one per
#'   row); used with `rate`
#' @param ... Arguments passed to another setDuration function
#' @returns The object with duration set
#' @export
setDuration <- function(object, ...)
  UseMethod("setDuration")
#' Resolve a numeric dosing argument (`rate` or `dose`) from a column or value
#'
#' Validates that `value` names an existing numeric column of `data` or supplies
#' numeric values directly, aborting with `err_class` naming any missing column.
#'
#' @param data Dosing data frame.
#' @param value Column name or numeric value(s).
#' @param arg_name Argument name for messages (`"rate"` or `"dose"`).
#' @param err_class Condition class vector for [rlang::abort()].
#' @param call Calling environment passed to [rlang::abort()].
#' @returns Numeric vector of resolved values.
#' @keywords Internal
#' @noRd
resolve_dose_numeric_arg <- function(data,
                                     value,
                                     arg_name,
                                     err_class,
                                     call = rlang::caller_env()) {
  orig_names <- names(data)
  if (is_missing_col_name(value, orig_names)) {
    rlang::abort(
      sprintf(
        paste0(
          "%s must be numeric or a column name in the input data ",
          "(not found: '%s')."
        ),
        arg_name,
        as.character(value)
      ),
      class = err_class,
      call = call
    )
  }
  resolved <- getColumnValueOrNot(data, value, arg_name)
  vals <- resolved$data[[resolved$name]]
  if (!is.numeric(vals)) {
    is_col <-
      is.character(value) &&
      length(value) == 1L &&
      (value %in% orig_names)
    msg <-
      if (is_col) {
        sprintf(
          "%s (column '%s') must be numeric (got %s).",
          arg_name,
          value,
          class(vals)[1L]
        )
      } else {
        sprintf("%s must be numeric (got %s).", arg_name, class(vals)[1L])
      }
    rlang::abort(msg, class = err_class, call = call)
  }
  vals
}

#' @rdname setDuration
#' @export
setDuration.PKNCAdose <- function(object, duration, rate, dose, ...) {
  if (missing(dose)) {
    dose <- object$columns$dose
  }
  orig_names <- names(object$data)
  if (missing(duration) && missing(rate)) {
    # The duration silently defaults to 0 (instant dosing) by design.
    object <- setAttributeColumn(object=object, attr_name="duration", default_value=0)
  } else if (!missing(duration) && !missing(rate)) {
    rlang::abort("Both duration and rate cannot be given at the same time", class = "pknca_error_duration_and_rate")
    # TODO: A consistency check could be done, but that would get into
    # requiring near-equal checks for floating point error.
  } else if (!missing(duration)) {
    if (is_missing_col_name(duration, orig_names)) {
      rlang::abort(
        sprintf(
          paste0(
            "duration must be numeric without missing (NA) or infinite ",
            "values, and all values must be >= 0 ",
            "(column '%s' was not found in the input data)."
          ),
          as.character(duration)
        ),
        class = "pknca_error_dose_invalid_duration"
      )
    }
    object <- setAttributeColumn(object=object, attr_name="duration", col_or_value=duration)
  } else if (!missing(rate)) {
    # `dose` is a column name (the default) or the dose amounts
    if (length(dose) == 0 || all(is.na(dose))) {
      rlang::abort(
        "`rate` needs the dose amount (the left side of the formula) to calculate the duration; without a dose amount, give `duration` instead",
        class = "pknca_error_rate_without_dose"
      )
    }
    rate_vals <- resolve_dose_numeric_arg(
      data = object$data,
      value = rate,
      arg_name = "rate",
      err_class = c(
        "pknca_error_dose_invalid_rate",
        "pknca_error_dose_invalid_duration"
      )
    )
    dose_vals <- resolve_dose_numeric_arg(
      data = object$data,
      value = dose,
      arg_name = "dose",
      err_class = "pknca_error_dose_invalid_duration"
    )
    duration <- dose_vals / rate_vals
    object <- setAttributeColumn(object=object, attr_name="duration", col_or_value=duration)
  }
  duration.val <- pknca_duration_check_values(getAttributeColumn(object=object, attr_name="duration")[[1]])
  if (is.numeric(duration.val) &&
      !anyNA(duration.val) &&
      !any(is.infinite(duration.val)) &&
      all(duration.val >= 0)) {
    # It passes
  } else {
    rlang::abort(
      "duration must be numeric without missing (NA) or infinite values, and all values must be >= 0",
      class = "pknca_error_dose_invalid_duration"
    )
  }
  object
}

#' @rdname formula.PKNCAconc
#' @export
#' @importFrom stats formula
formula.PKNCAdose <-  function(x, ...) {
  x$formula
}

#' @rdname model.frame.PKNCAconc
#' @export
#' @importFrom stats model.frame
#' @method model.frame PKNCAdose
model.frame.PKNCAdose <- function(formula, ...) {
  cbind(getDepVar.PKNCAdose(formula),
        getIndepVar.PKNCAdose(formula),
        getGroups.PKNCAdose(formula))
}

#' @export
getDepVar.PKNCAdose <- function(x, ...) {
  dose_col <- x$columns$dose
  if (length(dose_col) == 0) {
    rep(NA_integer_, nrow(as.data.frame(x)))
  } else {
    as.data.frame(x)[[dose_col]]
  }
}

#' Require that no dose amount is negative
#'
#' A negative dose amount is invalid input.  A zero amount and a missing
#' amount are allowed, and an excluded row is not checked, as for the dose
#' times.  A dose column that is not numeric (character, factor, difftime) is
#' not checked:  it fails later, where it is used as a number.
#'
#' @param object A PKNCAdose object
#' @returns `object`, invisibly, or the error `pknca_error_dose_negative`
#'   naming the first rows of the dose data with a negative amount and their
#'   count
#' @keywords Internal
#' @noRd
assert_dose_not_negative <- function(object) {
  dose <- getDepVar.PKNCAdose(object)
  if (!is.numeric(dose)) {
    return(invisible(object))
  }
  # The plain numbers, so that a units column needs no method
  values <- as.numeric(dose)
  rows <- which(!is.na(values) & values < 0 & is.na(normalize_exclude(object)))
  if (length(rows) > 0) {
    rlang::abort(
      sprintf(
        "Dose amounts (column '%s') must not be negative; %d row(s) of the dose data are: %s%s",
        object$columns$dose,
        length(rows),
        paste(utils::head(rows, 5), collapse = ", "),
        if (length(rows) > 5) ", ..." else ""
      ),
      class = "pknca_error_dose_negative"
    )
  }
  invisible(object)
}

#' @export
getIndepVar.PKNCAdose <- function(x, ...) {
  time_col <- x$columns$time
  if (length(time_col) == 0) {
    rep(NA_integer_, nrow(as.data.frame(x)))
  } else {
    as.data.frame(x)[[time_col]]
  }
}

#' @rdname getGroups.PKNCAconc
#' @export
getGroups.PKNCAdose <- function(...) {
  getGroups.PKNCAconc(...)
}

#' @describeIn group_vars.PKNCAconc Get group_vars for a PKNCAdose object
#' @exportS3Method dplyr::group_vars
group_vars.PKNCAdose <- function(x) {
  group_vars.PKNCAconc(x)
}

#' @rdname getDataName
#' @export
getDataName.PKNCAdose <- function(object) {
  "data"
}

#' @rdname print.PKNCAconc
#' @export
print.PKNCAdose <- function(x, n=6, summarize=FALSE, ...) {
  cat("Formula for dosing:\n ")
  print(stats::formula(x), showEnv=FALSE, ...)
  if (!is.null(time_nom_data <- getAttributeColumn(x, attr_name="time.nominal", warn_missing=character()))) {
    cat("Nominal time column is: ", names(time_nom_data), "\n", sep="")
  } else {
    cat("Nominal time column is not specified.\n")
  }
  if (summarize) {
    cat("\n")
    grp <- getGroups.PKNCAdose(x)
    if (ncol(grp) > 0) {
      tmp.summary <- as.data.frame(
        lapply(grp, FUN=function(y) length(unique(y))))
      cat("Number unique entries in each group:\n")
      print.data.frame(tmp.summary, row.names=FALSE)
    } else {
      cat("No groups.\n")
    }
  } else {
    print_pknca_head(
      data = as.data.frame(x),
      n = n,
      label = "dosing",
      ...
    )
  }
  invisible(x)
}

#' Print a summary of dosing route and duration values
#'
#' @param object A `PKNCAdose` object
#' @returns `object`, invisibly
#' @keywords Internal
#' @noRd
print_dose_route_duration <- function(object) {
  route_col <- getAttributeColumn(
    object,
    attr_name = "route",
    warn_missing = character()
  )
  if (is.null(route_col) || nrow(route_col) == 0) {
    cat("Route is not specified.\n")
  } else {
    route_vals <- unique(as.character(route_col[[1]]))
    route_vals <- ifelse(is.na(route_vals), "NA", route_vals)
    cat(sprintf("Route: %s\n", paste(route_vals, collapse = ", ")))
  }
  dur_col <- getAttributeColumn(
    object,
    attr_name = "duration",
    warn_missing = character()
  )
  if (is.null(dur_col) || nrow(dur_col) == 0) {
    cat("Duration is not specified.\n")
  } else {
    dur_vals <- dur_col[[1]]
    # Subsetting keeps the difftime class and units on R < 4.5, where unique()
    # drops them.
    dur_non_na <- dur_vals[!is.na(dur_vals)]
    non_na <- dur_non_na[!duplicated(dur_non_na)]
    has_na <- anyNA(dur_vals)
    na_suffix <- if (has_na) " (with NA)" else ""
    if (length(non_na) == 0) {
      cat("Duration: NA\n")
    } else if (length(non_na) == 1) {
      cat(sprintf("Duration: %s%s\n", format(non_na), na_suffix))
    } else {
      rng <- range(dur_vals, na.rm = TRUE)
      cat(sprintf(
        "Duration: %s to %s%s\n",
        format(rng[1]),
        format(rng[2]),
        na_suffix
      ))
    }
  }
  invisible(object)
}

#' @rdname print.PKNCAconc
#' @export
summary.PKNCAdose <- function(object, n = 0, summarize = TRUE, ...) {
  cat("Formula for dose:\n ")
  print(stats::formula(object), showEnv = FALSE, ...)
  time_nom_data <- getAttributeColumn(
    object,
    attr_name = "time.nominal",
    warn_missing = character()
  )
  if (!is.null(time_nom_data)) {
    cat("Nominal time column is: ", names(time_nom_data), "\n", sep = "")
  } else {
    cat("Nominal time column is not specified.\n")
  }
  print_dose_route_duration(object)
  if (summarize) {
    print_group_summary(object)
  }
  print_pknca_head(
    data = as.data.frame(object),
    n = n,
    label = "dosing",
    ...
  )
  invisible(object)
}

#' @export
as.data.frame.PKNCAdose <- function(x, ...) {
  x$data
}
