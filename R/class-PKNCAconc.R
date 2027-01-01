#' Create a PKNCAconc object
#'
#' @param data A data frame with concentration (or amount for urine/feces),
#'   time, and the groups defined in `formula`.
#' @param formula The formula defining the `concentration~time|groups` or
#'   `amount~time|groups` for urine/feces (in the remainder of the
#'   documentation, "concentration" will be used to describe concentration or
#'   amount; see the "Formula structure" section).  One special aspect of the
#'   `groups` part of the formula is that the last group to the left of any `/`
#'   is assumed to be the `subject` unless the `subject` argument is given.
#'   The `time` may be numeric, or it may be a date-time (POSIXct) or a date
#'   (Date); see the "Date-time input" section.
#' @param subject The column indicating the subject number.  If not provided,
#'   this defaults to the last grouping variable to the left of a `/` (for
#'   example, `Subject` with `concentration~time|Study+Subject/Analyte`), or the
#'   last grouping variable when there is no `/` (for example, `Subject` with
#'   `concentration~time|Study+Subject`).  When there are no grouping variables
#'   (single-subject data), no subject column is set.
#' @param time.nominal (optional) The name of the nominal time column (if the
#'   main time variable is actual time).  Must be a column name in `data`
#'   (`pknca_error_timenominal_not_in_data` otherwise).  The `time.nominal` is
#'   not used during calculations; it is available to assist with data summary
#'   and checking.
#' @param exclude (optional) The name of a column with concentrations to exclude
#'   from calculations and summarization.  If given, the column should have
#'   values of `NA` or `""` for concentrations to include and non-empty text for
#'   concentrations to exclude.
#' @param volume (optional) The volume (or mass) of collection as is typically
#'   used for urine or feces measurements.  A `volume` column is added to the
#'   data only when this is given; requesting a parameter that needs it (`ae`,
#'   `fe`, `volpk`, and similar) without it is an error.
#' @param duration (optional) The duration of collection as is typically used
#'   for concentration measurements in urine or feces.  The `time` of a
#'   measurement is the start of the collection, and only the `time` is used
#'   when selecting data for a calculation interval; the duration is not
#'   considered.  A collection starting within an interval and ending after the
#'   interval `end` contributes its full amount to that interval, so for the
#'   simplest interpretation of results, align collection start and end times
#'   with interval boundaries.  A `duration` column is added to the data only
#'   when this is given; requesting an excretion rate parameter (`ermax`,
#'   `ertmax`, `ertlst`) without it is an error.  A numeric duration is in the
#'   time unit of the analysis; a difftime duration is converted to that unit
#'   in [PKNCAdata()].
#' @param exclude_half.life,include_half.life Manual half-life point selection,
#'   given as a logical value per concentration measurement (or, in
#'   [PKNCAconc()], the name of such a column in the data).  `exclude_half.life`
#'   drops the flagged points; automatic curve-stripping point selection is
#'   still performed on the remaining (non-excluded) points and is not bypassed.
#'   `include_half.life` names the exact points to use, bypassing automatic
#'   curve-stripping point selection; naming a point at or before the end of
#'   the last dose (including any infusion duration) is an error, because the
#'   drug is still entering the body.  Each value is `TRUE`, `FALSE`, or `NA`
#'   (undefined); the column/vector is treated as "in use" for an interval
#'   unless it is entirely `NA` (so an all-`FALSE` column still counts as in
#'   use), so leave it `NA` (rather than `FALSE`) where the mechanism should not
#'   apply.  The column must be logical and must exist in the data; anything
#'   else is an error.  Only one of `exclude_half.life` and
#'   `include_half.life` may be in use for a given interval.  See the
#'   "Half-Life Calculation" vignette for more details on the use of these
#'   arguments.
#' @param lloq (optional) The lower limit of quantification used by the Tobit
#'   half-life method (`hl_method = "tobit"`).  Either the name of a column in
#'   `data` giving the per-observation LLOQ or a numeric scalar applied to all
#'   observations.  Values must be numeric, finite, and greater than zero;
#'   missing values (`NA`) are allowed, and `NaN` is not.  A column of numbers
#'   is stored as given (an integer column stays integer and a `units` column
#'   stays a `units` column).  A column or scalar that is entirely `NA` of any
#'   class (such as the logical `NA` of a column read from a file with no LLOQ,
#'   or an all-`NA` integer column) is accepted and stored as double `NA`.
#'   Anything else is the error `pknca_error_conc_invalid_lloq`.  When provided,
#'   it is passed through to
#'   [pk.calc.half.life()].  With sparse PK, the half-life is calculated from
#'   the mean profile, and the LLOQ of each time is the median of the LLOQs of
#'   its samples (missing LLOQs are ignored).  See the "Half-Life Calculation with Tobit Regression"
#'   vignette for more details.
#' @param frac_unbound (optional) The fraction of the concentration that is
#'   unbound.  Either a numeric value or the name of a column in `data`.
#'   Values must be greater than 0 and less than or equal to 1.  `NA` is
#'   allowed for measurements where fraction unbound is not applicable (for
#'   example, urine measurements).  Within a calculation interval, the values
#'   must be either all `NA` or all non-`NA`.  When given, [pk.nca()] calculates
#'   the parameters on the total concentration and again on the unbound
#'   concentration (concentration multiplied by `frac_unbound`).  The results
#'   have a new first grouping column, `frac_unbound`, with the values
#'   `"total concentration"` and `"unbound concentration"`.  Rows with `NA`
#'   `frac_unbound` have no unbound concentration, so parameters that need an
#'   unbound value (for example, unbound renal clearance for urine rows) are not
#'   calculated for them.  The check that each interval is all `NA` or all
#'   non-`NA` uses only the intervals of each group.  This works for
#'   dense and sparse PK; for sparse PK each sample is multiplied by its own
#'   `frac_unbound` before the mean profile is calculated.
#' @param sparse Are the concentration-time data sparse PK (commonly used in
#'   small nonclinical species or with terminal or difficult sampling) or dense
#'   PK (commonly used in clinical studies or larger nonclinical species)?
#' @param ... Ignored.
#' @returns A PKNCAconc object that can be used for automated NCA.
#' @section Formula structure:
#'
#'   Formulas for [PKNCAconc()] and [PKNCAdose()] must follow the structure
#'   `dep ~ indep` or `dep ~ indep | groups`:
#'
#'   * Left of `~` (`dep`): a single column name, `.`, or omitted (one-sided).
#'     [PKNCAconc()] requires a concentration column name; [PKNCAdose()] allows
#'     omitting the dose amount or using `.`.
#'   * Right of `~`, before `|` (`indep`): a single column name or `.`.
#'     [PKNCAconc()] requires a time column name; [PKNCAdose()] allows `.` when
#'     dosing times are not given.
#'   * After `|` (`groups`, optional): column names joined with `+`, with at
#'     most one `/` separating the last group on its left (the default
#'     `subject` in [PKNCAconc()]) from the groups on its right (for example,
#'     `Study + Subject / Analyte`).  [PKNCAdose()] does not allow `/`.
#'
#'   Column names containing spaces or special characters may be wrapped in
#'   backticks (for example, `` `my group` ``).  Each column name may appear at
#'   most once across the formula (including across `/` and across `dep`,
#'   `indep`, and `groups`); `.` is not a column name and may occur twice
#'   (`. ~ .`).  Repeating a column name, parentheses, function calls (such as
#'   `log(conc)` or `I(time/24)`), numbers, additional `/` or `|` operators,
#'   other operators (`*`, `:`, `-`, `^`), and multiple names on either side of
#'   `~` before `|` are not supported and signal
#'   `pknca_error_formula_structure`.
#' @section Date-time input:
#'
#'   The concentration time (and the dose time in [PKNCAdose()]) may be a
#'   date-time (POSIXct) or a date (Date; a date is taken as 08:00 on that
#'   date, a typical time of a first PK sample, with a warning).  Date-times have no numeric unit, so
#'   they are converted directly to the time unit used for calculations and
#'   reports:  `timeu_pref` when given (it takes precedence over `timeu`, and
#'   `timeu` is set to it), otherwise `timeu`, otherwise hours (using `"hr"`
#'   in the units table when other units are given, or without units when none
#'   are).  The unit must be a single time unit value (like `"hr"` or
#'   `"day"`), not a column name.  A numeric `duration` (here or in
#'   [PKNCAdose()]) is in that unit, and a difftime `duration` is converted to
#'   it exactly.
#'
#'   The times remain date-times in the `PKNCAconc`, `PKNCAdose`, and
#'   `PKNCAdata` objects.  [pk.nca()] converts them to numeric time relative to
#'   the first dose (or first concentration) in each group; see the "Date-time
#'   input" section of [PKNCAdata()].  The nominal time (`time.nominal`) is not converted and usually
#'   stays numeric.
#' @family PKNCA objects
#' @export
PKNCAconc <- function(data, ...) {
  UseMethod("PKNCAconc")
}

#' @rdname PKNCAconc
#' @export
PKNCAconc.default <- function(data, ...) {
  PKNCAconc.data.frame(as.data.frame(data), ...)
}
#' @rdname PKNCAconc
#' @export
PKNCAconc.tbl_df <- function(data, ...) {
  PKNCAconc.data.frame(as.data.frame(data), ...)
}

#' @rdname PKNCAconc
#' @param concu,amountu,timeu Either unit values (e.g. "ng/mL") or column names
#'   within the data where units are provided.  For a date-time (POSIXct or
#'   Date) time column, `timeu` must be a unit value, and `timeu_pref` takes
#'   precedence over it (see the "Date-time input" section).
#' @param concu_pref,amountu_pref,timeu_pref Preferred units for reporting (not
#'   column names).  For a date-time time column, the times are converted
#'   directly to `timeu_pref`, which then is also `timeu`.
#' @param volumeu_pref Preferred volume units for reporting (not a column
#'   name):  with automatic unit conversion, the volume part of the volume,
#'   clearance, and collected volume (`volpk`) units (see
#'   [pknca_units_table()]).  It must be a volume.
#' @export
PKNCAconc.data.frame <- function(data, formula, subject,
                                 time.nominal, exclude = NULL, duration, volume,
                                 exclude_half.life, include_half.life, lloq,
                                 frac_unbound, sparse = FALSE, ...,
                                 concu = NULL, amountu = NULL, timeu = NULL,
                                 concu_pref = NULL, amountu_pref = NULL, timeu_pref = NULL,
                                 volumeu_pref = NULL) {
  # The data must have... data
  if (nrow(data) == 0) {
    rlang::abort("data must have at least one row.", class = "pknca_error_data_no_rows")
  }
  parsed_form_raw <- parse_formula_to_cols(form = formula)
  if (length(parsed_form_raw$lhs) == 0) {
    rlang::abort(
      "The left hand side of the formula must have exactly one variable",
      class = "pknca_error_conc_formula_lhs"
    )
  }
  if (length(parsed_form_raw$rhs) == 0) {
    rlang::abort(
      paste0(
        "The right hand side of the formula (excluding groups) ",
        "must have exactly one variable"
      ),
      class = "pknca_error_conc_formula_rhs"
    )
  }
  # Verify that all the variables in the formula are columns in the data.
  formula_vars <- unique(c(
    parsed_form_raw$lhs,
    parsed_form_raw$rhs,
    parsed_form_raw$groups,
    parsed_form_raw$groups_left_of_slash,
    parsed_form_raw$groups_right_of_slash
  ))
  missing_vars <- setdiff(formula_vars, names(data))
  if (length(missing_vars) > 0) {
    rlang::abort(
      sprintf(
        "All of the variables in the formula must be in the data.  Missing: %s",
        paste(missing_vars, collapse = ", ")
      ),
      class = "pknca_error_formula_missing_vars"
    )
  }
  assert_group_cols_not_ref(
    c(
      parsed_form_raw$groups,
      parsed_form_raw$groups_left_of_slash,
      parsed_form_raw$groups_right_of_slash
    )
  )
  parsed_form_groups <-
    if (length(parsed_form_raw$groups) > 0) {
      list(
        group_vars = parsed_form_raw$groups,
        group_analyte = character()
      )
    } else {
      list(
        group_vars = parsed_form_raw$groups_left_of_slash,
        group_analyte = parsed_form_raw$groups_right_of_slash
      )
    }
  parsed_form <-
    list(
      concentration = parsed_form_raw$lhs,
      time = parsed_form_raw$rhs,
      groups = parsed_form_groups
    )

  # Assign the subject
  if (missing(subject)) {
    subject <- parsed_form$groups$group_vars[length(parsed_form$groups$group_vars)]
  } else {
    # Ensure that the subject is part of the data definition and a scalar
    # character string.
    checkmate::assert_string(subject, null.ok = FALSE)
    if (!(subject %in% names(data)))
        rlang::abort("The subject parameter must map to a name in the data", class = "pknca_error_subject_not_in_data")
  }
  parsed_form$subject <- subject
  if (sparse) {
    ret <-
      list(
        data_sparse = data,
        formula = formula,
        columns = parsed_form
      )
  } else {
    ret <-
      list(
        data = data,
        formula = formula,
        columns = parsed_form
      )
  }
  class(ret) <- c("PKNCAconc", class(ret))
  ret <- setExcludeColumn(ret, exclude = exclude, dataname = getDataName.PKNCAconc(ret))

  # Do some general checking of the concentration and time data.
  # Do not check monotonic.time because the data may contain information
  # for more than one subject. Disregard points that will be excluded.
  is_excluded <- !is.na(normalize_exclude(ret))

  time_values <- data[[parsed_form$time]]
  # Date-time values are checked as numbers (for missing values); they become
  # numeric time relative to the first dose in PKNCAdata().
  timeu <- pknca_datetime_timeu(time = time_values, timeu = timeu, timeu_pref = timeu_pref, time_col = parsed_form$time, data = data)
  if (is_datetime_date(time_values)) {
    time_values <- as.numeric(time_values)
  }
  assert_conc_time(
    conc = data[[parsed_form$concentration]][!is_excluded],
    time = time_values[!is_excluded],
    sorted_time = FALSE
  )

  # Values must be unique (one value per measurement), check after the exclusion
  # column has been added to the object so that exclusions can be accounted for
  # in duplicate checking.
  duplicate_check(object = ret, data_type = "concentration")

  # volume and duration are only used by urine/fecal calculations, so the
  # columns are added only when the user gives them; calculations that need
  # them report their absence (see absent_conc_inputs()).
  if (!missing(volume)) {
    ret <- setAttributeColumn(ret, attr_name="volume", col_or_value=volume)
    if (!is.numeric(getAttributeColumn(ret, attr_name="volume")[[1]])) {
      rlang::abort("Volume must be numeric", class = "pknca_error_volume_not_numeric")
    }
  }
  if (!missing(duration)) {
    ret <- setDuration.PKNCAconc(ret, duration=duration)
  }
  if (!missing(time.nominal)) {
    assert_time_nominal_col(time.nominal = time.nominal, data = data)
    ret <-
      setAttributeColumn(
        object = ret,
        attr_name = "time.nominal",
        col_name = time.nominal
      )
  }
  if (!missing(exclude_half.life)) {
    ret <-
      setAttributeColumn(object=ret,
                         attr_name="exclude_half.life",
                         col_name=exclude_half.life,
                         stop_if_default=paste0(
                           "The exclude_half.life column ('", exclude_half.life,
                           "') does not exist in the data"
                         ))
  }
  if (!missing(include_half.life)) {
    ret <-
      setAttributeColumn(object=ret,
                         attr_name="include_half.life",
                         col_name=include_half.life,
                         stop_if_default=paste0(
                           "The include_half.life column ('", include_half.life,
                           "') does not exist in the data"
                         ))
  }
  if (!missing(lloq)) {
    ret <- setAttributeColumn(object=ret, attr_name="lloq", col_or_value=lloq)
    lloq_col <- ret$columns$lloq
    ret[[getDataName(ret)]][[lloq_col]] <- pknca_lloq_check_values(ret[[getDataName(ret)]][[lloq_col]])
  }
  
  if (!missing(frac_unbound)) {
    ret <- setAttributeColumn(object = ret, attr_name = "frac_unbound", col_or_value = frac_unbound)
    assert_numeric_between(
      getAttributeColumn(object = ret, attr_name = "frac_unbound")[[1]],
      lower = 0, upper_eq = 1, any.missing = TRUE,
      .var.name = "frac_unbound"
    )
    if ("frac_unbound" %in% unlist(ret$columns$groups)) {
      rlang::abort(
        "A grouping variable cannot be named 'frac_unbound' when frac_unbound is given; that name is used for the total/unbound concentration grouping.",
        class = "pknca_error_frac_unbound_group_name"
      )
    }
  }

  # Unit handling
  pknca_units_assert_volume(volumeu_pref)
  ret <-
    pknca_set_units(
      ret,
      units_orig = list(concu = concu, amountu = amountu, timeu = timeu),
      units_pref = list(
        concu_pref = concu_pref, amountu_pref = amountu_pref, timeu_pref = timeu_pref,
        volumeu_pref = volumeu_pref
      )
    )
  assert_PKNCAconc(ret)
}

#' Extract the formula from a PKNCAconc object.
#'
#' @param x The object to extract the formula from.
#' @param \dots Unused
#' @return A formula object
#' @export
#' @importFrom stats formula
formula.PKNCAconc <- function(x, ...) {
  x$formula
}

#' Extract the columns used in the formula (in order) from a PKNCAconc
#' or PKNCAdose object.
#'
#' @param formula The object to use (parameter name is `formula` to use the
#'   generic function)
#' @param \dots Unused
#' @returns A data frame with the columns from the object in formula order.
#' @export
#' @importFrom stats model.frame
#' @method model.frame PKNCAconc
model.frame.PKNCAconc <- function(formula, ...) {
  as.data.frame(formula)[, all.vars(formula$formula), drop=FALSE]
}

#' @export
getDepVar.PKNCAconc <- function(x, ...) {
  as.data.frame(x)[[x$columns$concentration]]
}

#' @export
getIndepVar.PKNCAconc <- function(x, ...) {
  as.data.frame(x)[[x$columns$time]]
}

#' Get the groups (right hand side after the `|` from a PKNCA
#' object).
#'
#' @param object The object to extract the data from
#' @param form Unused (kept for compatibility with the nlme package; groups are
#'   always taken from `object`)
#' @param level optional.  If included, this specifies the level(s) of the
#'   groups to include.  If a numeric scalar, include the first `level` number
#'   of groups.  If a numeric vector, include each of the groups specified by
#'   the number.  If a character vector, include the named group levels.
#' @param data The data to extract the groups from (defaults to the data from
#'   `object`)
#' @param sep Unused (kept for compatibility with the nlme package)
#' @param ... Arguments passed to other getGroups functions
#' @returns A data frame with the (selected) group columns.
#' @export
getGroups.PKNCAconc <- function(object, form=stats::formula(object), level,
                                data=as.data.frame(object), sep) {
  grpnames <- select_group_levels(
    grpnames = unlist(object$columns$groups),
    level = level,
    error_class = "pknca_error_conc_missing_group_levels"
  )
  data[, grpnames, drop = FALSE]
}

#' Get grouping variables for a PKNCA object
#'
#' @param x The PKNCA object
#' @returns A character vector (possibly empty) of the grouping variables
#' @exportS3Method dplyr::group_vars
group_vars.PKNCAconc <- function(x) {
  unname(unlist(x$columns$groups))
}

#' @rdname getDataName
#' @export
getDataName.PKNCAconc <- function(object) {
  if (is_sparse_pk(object)) {
    "data_sparse"
  } else {
    "data"
  }
}

#' @rdname setDuration
#' @export
setDuration.PKNCAconc <- function(object, duration, ...) {
  if (missing(duration)) {
    object <-
      setAttributeColumn(
        object=object,
        attr_name="duration",
        default_value=0,
        message_if_default="Assuming point rather than interval concentration measurement"
      )
  } else {
    object <-
      setAttributeColumn(object=object, attr_name="duration", col_or_value=duration)
  }
  duration.val <- pknca_duration_check_values(getAttributeColumn(object=object, attr_name="duration")[[1]])
  if (is.numeric(duration.val) &&
      !anyNA(duration.val) &&
      !any(is.infinite(duration.val)) &&
      all(duration.val >= 0)) {
    # It passes the test
  } else {
    rlang::abort(
      "duration must be numeric without missing (NA) or infinite values, and all values must be >= 0",
      class = "pknca_error_conc_invalid_duration"
    )
  }
  object
}

# Validate LLOQ values for PKNCAconc() and pk.calc.half.life().  Returns the
# values as stored (a units column stays a units column, an integer column stays
# integer), except that an entirely missing atomic vector of any class (such as
# a logical `NA` read from a file with no LLOQ) becomes `NA_real_`.  The checks
# use the plain numbers so that no method of the column's class is needed.  When
# `expected_length` is given, `x` must have length 1 or `expected_length`.
pknca_lloq_check_values <- function(x,
                                    expected_length = NULL,
                                    class_not_numeric = "pknca_error_conc_invalid_lloq",
                                    class_length = "pknca_error_lloq_length",
                                    class_not_positive = "pknca_error_conc_invalid_lloq",
                                    call = rlang::caller_env()) {
  is_all_na <-
    is.atomic(x) &&
    length(x) > 0 &&
    all(is.na(x)) &&
    (!is.numeric(x) || !any(is.nan(as.numeric(x))))
  if (!is.numeric(x) && !is_all_na) {
    rlang::abort(
      sprintf(
        "lloq must be numeric (or entirely missing, NA); its class is '%s'",
        paste(class(x), collapse = "', '")
      ),
      class = class_not_numeric,
      call = call
    )
  }
  if (!is.null(expected_length) && length(x) != 1L && length(x) != expected_length) {
    rlang::abort(
      sprintf(
        "lloq must have length 1 or the same length as conc (%d), not %d",
        expected_length,
        length(x)
      ),
      class = class_length,
      call = call
    )
  }
  if (is.numeric(x)) {
    values <- as.numeric(x)
    # NA is allowed; NaN, Inf, zero, and negative values are not.
    bad <- is.nan(values) | (!is.na(values) & (!is.finite(values) | values <= 0))
    if (any(bad)) {
      shown <- unique(values[bad])
      rlang::abort(
        sprintf(
          "lloq must be finite and greater than zero (or missing, NA); invalid value(s): %s%s",
          paste(as.character(utils::head(shown, 5)), collapse = ", "),
          if (length(shown) > 5) ", ..." else ""
        ),
        class = class_not_positive,
        call = call
      )
    }
  }
  if (is_all_na) {
    x <- rep(NA_real_, length(x))
  }
  x
}

#' Print and/or summarize a PKNCAconc or PKNCAdose object.
#'
#' @param x The object to print
#' @param object The object to summarize
#' @param n The number of rows of data to show (see
#' [head()])
#' @param summarize Summarize the nested number of groups
#' @param \dots Arguments passed to `print.formula` and
#' `print.data.frame`
#' @returns `x` (or `object`), invisibly.
#' @export
print.PKNCAconc <- function(x, n=6, summarize=FALSE, ...) {
  cat(sprintf("Formula for concentration:\n "))
  print(stats::formula(x), ...)
  data_current <- as.data.frame(x)
  cat(if (is_sparse_pk(x)) "Data are sparse PK.\n" else "Data are dense PK.\n")
  single_subject <- is.na(x$columns$subject) || (length(x$columns$subject) == 0)
  if (single_subject) {
    cat("As a single-subject dataset.\n")
  } else {
    cat(sprintf("With %d subjects defined in the '%s' column.\n",
                length(unique(data_current[[x$columns$subject]])),
                x$columns$subject))
  }
  if ("time.nominal" %in% names(x$columns)) {
    cat("Nominal time column is: ", x$columns$time.nominal, "\n", sep="")
  } else {
    cat("Nominal time column is not specified.\n")
  }
  if (summarize) {
    print_group_summary(x)
  }
  print_pknca_head(
    data = data_current,
    n = n,
    label = "concentration",
    ...
  )
  invisible(x)
}

#' @rdname is_sparse_pk
#' @export
is_sparse_pk.PKNCAconc <- function(object) {
  "data_sparse" %in% names(object)
}

#' @rdname print.PKNCAconc
#' @export
summary.PKNCAconc <- function(object, n = 0, summarize = TRUE, ...) {
  print.PKNCAconc(object, n = n, summarize = summarize, ...)
}

#' Extract the concentration table from a PKNCAconc object
#'
#' Returns the underlying data frame for both dense (`data`) and sparse
#' (`data_sparse`) `PKNCAconc` objects using exact slot lookup via
#' [getDataName()].
#'
#' @param conc A `PKNCAconc` object
#' @returns The concentration data frame stored in `conc`.
#' @keywords Internal
#' @noRd
pknca_conc_table <- function(conc) {
  assert_PKNCAconc_class(conc)
  conc[[getDataName(conc)]]
}

#' Extract analysis grouping columns from a PKNCAconc object
#'
#' Returns the grouping column names used to stratify calculations, units, and
#' results for `conc`.  Dense PK keeps every grouping column from the formula;
#' sparse PK drops the subject column because sparse calculations aggregate
#' across subjects.
#'
#' @param conc A `PKNCAconc` object
#' @returns A character vector of grouping column names (possibly empty).
#' @keywords Internal
#' @noRd
pknca_conc_group_cols <- function(conc) {
  assert_PKNCAconc_class(conc)
  ret <- group_vars.PKNCAconc(conc)
  if (is_sparse_pk(conc)) {
    ret <- setdiff(ret, conc$columns$subject)
  }
  ret
}

#' @export
as.data.frame.PKNCAconc <- function(x, ...) {
  pknca_conc_table(x)
}
