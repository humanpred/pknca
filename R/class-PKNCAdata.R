#' Create a PKNCAdata object.
#'
#' `PKNCAdata()` combines `PKNCAconc` and `PKNCAdose` objects and adds in the
#' intervals for PK calculations.
#'
#' @inheritParams PKNCA.choose.option
#' @param data.conc Concentration data as a `PKNCAconc` object or a data frame
#' @param data.dose Dosing data as a `PKNCAdose` object (see details)
#' @param impute Methods for imputation.  Per interval row, PKNCA reads the
#'   imputation column of `intervals` first (the column named by `impute` when
#'   `impute` matches a column name in `intervals`, otherwise the `"impute"`
#'   column when present), and falls back to the `impute` argument when the
#'   column is absent or a row's value is `NA` or `""`.  An `NA`, `NULL`, or
#'   `""` argument falls back to the intervals column, and if both fall
#'   through, no imputation is performed.  When `intervals` is omitted and
#'   generated automatically, `NA`, `NULL`, or `""` writes the builder's
#'   context-specific default into the `impute` column, whereas a method
#'   string leaves the generated intervals without a column default so the
#'   argument applies to every generated interval.  [get_impute_method()]
#'   gives the exact rule, and [assert_impute_method()] verifies that every
#'   resolved method function exists (`pknca_error_impute_funs_not_found`
#'   otherwise), so custom `PKNCA_impute_method_*()` functions must be defined
#'   before calling `PKNCAdata()`.  See
#'   `vignette("v08-data-imputation", package = "PKNCA")` for more details.
#' @param formula.conc Formula for making a `PKNCAconc` object with `data.conc`.
#'   This must be given if `data.conc` is a data.frame, and it must not be given
#'   if `data.conc` is a `PKNCAconc` object.
#' @param formula.dose Formula for making a `PKNCAdose` object with `data.dose`.
#'   This must be given if `data.dose` is a data.frame, and it must not be given
#'   if `data.dose` is a `PKNCAdose` object.
#' @param intervals A data frame with the AUC interval specifications as defined
#'   in [check.interval.specification()].  If missing, this will be
#'   automatically chosen by [choose.auc.intervals()]. (see details)  For
#'   single-dose groups, setting `single.dose.aucs` in `options` or via
#'   [PKNCA.options()] (to a value other than the default) uses those intervals
#'   as given, shifted to the dose time with no automatic imputation added,
#'   across all routes and sparse designs; `options` wins over the global
#'   option, and setting `PKNCA.options(single.dose.aucs = )` to the exact
#'   default cannot be told apart from leaving it unset (use
#'   `auto.interval.method = "legacy"` for the default table).  A
#'   `single.dose.aucs` entry in `options` counts as set by the user even when
#'   it has the default value (for example, with `options = PKNCA.options()`).
#'   With date-time data, `start` and `end` may be date-times (see the
#'   "Date-time input" section).
#' @param units A data.frame of unit assignments and conversions as created by
#'   [pknca_units_table()]
#' @param group_ref The reference profiles for automatically-linked secondary
#'   parameters, as a data.frame of group values, optionally
#'   parameter-specific (see Details).  `NULL` (the default) derives the
#'   reference from the data.
#' @param ref_vary The group columns in which every secondary parameter's
#'   reference may differ from the interval calculating it, such as `"period"`
#'   for a crossover where the reference treatment was given in another period
#'   (see "Group columns that may differ" in [interval_add_secondary()]).  It
#'   applies to every link whose `<parameter>_ref_vary` column in the intervals
#'   is `NA` (or absent), whether the link is explicit or derived from the
#'   data.  The default of `NULL` (or `character(0)`) lets no column differ.
#' @param grpid_cols The grouping columns that prefix the interval number in
#'   the PPGRPID column of `as.data.frame(results, out_format = "cdisc")`, as a
#'   named character vector of [PKNCAconc()] grouping columns (other than the
#'   subject and analyte), each with the text written before its value (see
#'   [as.data.frame.PKNCAresults()]).  It is the default for the `grpid_cols`
#'   argument there, so every output of one analysis agrees.  `NULL` (the
#'   default) gives an interval-only identifier.
#' @param grpid_numeric The names of the columns in `grpid_cols` whose values
#'   are whole numbers of at least 1, such as the period, written as that
#'   number in PPGRPID.  It is the default for the `grpid_numeric` argument of
#'   [as.data.frame.PKNCAresults()].  `NULL` (the default) names no columns.
#' @param ... arguments passed to `PKNCAdata.default`
#' @returns A PKNCAdata object with concentration, dose, interval, and
#'   calculation options stored (note that PKNCAdata objects can also have
#'   results after a NCA calculations are done to the data).
#' @details If `data.dose` is not given or is `NA`, then the `intervals` must be
#'   given.  At least one of `data.dose` and `intervals` must be given.
#'
#'   A secondary parameter is calculated from a result in another interval, and
#'   the interval specification links the two with an `interval_id` column and a
#'   `<parameter>_ref` pointer (see [interval_add_secondary()]).  An
#'   `interval_id` identifies one interval:  rows that share it (an interval
#'   split by imputation, for example) may differ only in the parameters they
#'   request, never in `start`, `end`, or the groups.  Where a request
#'   has no pointer and could not otherwise be calculated, [pk.nca()] derives the
#'   reference profile from the data:  a parameter measured on an interval
#'   collection whose inputs are spot samples (renal clearance) takes the nearest
#'   profile with no collection volume, and `group_ref` restricts -- or, for
#'   anything else, supplies -- the profiles that may be used.  A reference is
#'   always the subject's own profile:  a profile that differs in the subject
#'   column and in another group column is another subject's and is not used,
#'   unless `group_ref` names the subject column.  (The subject column is the
#'   last group column unless [PKNCAconc()] is told otherwise, so a profile
#'   differing in it alone is the subject's own.)  A profile with no collection
#'   volume is not given a renal clearance:  it is the reference itself.  The
#'   derived reference interval is created for the calculation only and is not added to
#'   the intervals in the result.  When more than one profile is equally close,
#'   the affected results are `NA` with the reason in the `exclude` column and a
#'   `pknca_warning_secondary_auto_reference` warning.
#'
#'   `group_ref` takes three forms.  A data.frame of group values applies to
#'   every secondary parameter:  its columns must be group columns of the
#'   concentration data, every column must match (and) for at least one of its
#'   rows (or), and every value must appear in the data -- for example, with
#'   groups crossing `TRTP`, `PCTEST`, and `PCSPEC`,
#'   `group_ref = data.frame(PCSPEC = "PLASMA")` directs renal-clearance
#'   references to the plasma profiles and
#'   `group_ref = data.frame(PCTEST = "midazolam")` directs metabolite ratios
#'   (`mr.<parameter>`) to the parent analyte.  A metabolite ratio requires
#'   `group_ref` or a `<parameter>_ref` pointer
#'   (`pknca_error_mr_needs_parent`).  An intervals row is judged group by
#'   group:  in a row that covers every analyte, each metabolite gets its ratio
#'   to the parent, and the parent's own result is `NA` with the reason "The
#'   profile is the reference itself (it matches `group_ref`)".  When the
#'   reference differs only in group columns the intervals do not have, the
#'   row is its own reference if `group_ref` names those columns and the row
#'   calculates the values the reference supplies; if not, the result is `NA`
#'   with a reason naming the columns to add to the intervals.  The
#'   groups of one row may have different references.  The same data.frame with
#'   a `parameter` column
#'   applies each row only to the secondary parameter it names, and the columns
#'   a parameter's rows leave `NA` do not apply to it, so one table can steer
#'   renal clearance by `PCSPEC` and a metabolite ratio by `PCTEST`:
#'   `group_ref = data.frame(parameter = c("clr.inf.obs", "mr.aucinf.obs"),
#'   PCSPEC = c("PLASMA", NA), PCTEST = c(NA, "midazolam"))`.  A named list of
#'   data.frames, one per parameter, says the same thing:
#'   `group_ref = list(clr.inf.obs = data.frame(PCSPEC = "PLASMA"),
#'   mr.aucinf.obs = data.frame(PCTEST = "midazolam"))`.
#' @section Date-time input:
#'
#'   The concentration and dose times may be date-times (POSIXct) or dates
#'   (Date).  `PKNCAdata()` checks them and keeps them as they are, and
#'   [pk.nca()] converts them to numeric time before it calculates, so the
#'   intervals can still be changed after `PKNCAdata()`:
#'
#'   * The time reference is the first dose (ignoring excluded doses) within
#'     each combination of the grouping variables (and the subject) shared by
#'     the concentration and dose formulas.  With `dose~time|Part+Subject`,
#'     each subject's first dose in each study part (or period, for a
#'     crossover) is time 0; with `dose~time|Subject`, each subject's first
#'     dose of the study is time 0.  The dose formula must include the subject,
#'     so that one reference is never shared by several subjects.
#'   * A subject (group) without an included dose time uses its first
#'     concentration (the first one not excluded) as the reference, with a
#'     warning.  Without dosing data, every reference is the first
#'     concentration, within each combination of the concentration grouping
#'     variables to the left of any `/` (so analytes share their subject's
#'     reference).
#'   * Sparse data use one reference per group rather than per subject, because
#'     every subject in a sparse group shares the group's dosing.
#'   * Numeric time is in the time unit of the [PKNCAconc()] object:
#'     `timeu_pref` when given, otherwise `timeu`, otherwise hours (using `"hr"`
#'     in the units table when other units are given, or without units when none
#'     are).  Numeric concentration collection and dosing durations are in
#'     that unit, and difftime durations are converted to it.
#'   * Manually specified `intervals` may be numeric times relative to the
#'     time reference, in that unit, or date-times.  Date-time `start` and
#'     `end` (POSIXct, or Date for 08:00, with a warning) are converted
#'     relative to the reference of the group each row applies to.  A row that
#'     does not name every reference group (for example, a row without
#'     `Subject`) applies to every matching group and becomes one row per
#'     group, because one absolute window is a different relative window for
#'     each subject.  A date-time `start` may pair with `end = Inf` (or a
#'     POSIXct `Inf`), which stays infinite; the start must be finite, both
#'     bounds must otherwise be date-times, and the time zone must match the
#'     data.  `PKNCAdata()` and [set_intervals()] check date-time intervals,
#'     and [pk.nca()] converts them; converted intervals have an
#'     `interval_time_kind` column (`"datetime"`, or `"relative"` for numeric
#'     rows added later).  The conversion gives the window only:  a window
#'     starting before a subject's first measurement still needs an
#'     imputation rule (`impute`) for a concentration at its start.
#'   * The results of [pk.nca()] keep the converted data that the calculation
#'     used (`results$data`), with the time reference of each group in its
#'     `time_reference` element and the `time_reference_type` column saying
#'     whether it is the `"first_dose"` or the `"first_conc"`;
#'     `as.data.frame(results, out_format = "cdisc")` gives, in the PPRFTDTC
#'     column, the date-time of the reference of each row:  the dose that
#'     starts its interval, or the first concentration for a `"first_conc"`
#'     group (see [as.data.frame.PKNCAresults()]).
#'
#'   Both times must be date-times (or dates), not one numeric and one
#'   date-time; date-times must have the same time zone; and the dose formula
#'   must include the subject of dense data.  Otherwise, it is an error.
#'   Differences are elapsed time, so a change to or from daylight saving time
#'   is handled correctly when the time zone is a named zone (like
#'   `"America/New_York"`).
#' @family PKNCA objects
#' @seealso [choose.auc.intervals()], [pk.nca()], [pknca_units_table()]
#' @export
PKNCAdata <- function(data.conc, data.dose, ...) {
  UseMethod("PKNCAdata", data.conc)
}

# Ensure that arguments are reversible
#' @rdname PKNCAdata
#' @export
PKNCAdata.PKNCAconc <- function(data.conc, data.dose, ...) {
  PKNCAdata.default(data.conc=data.conc, data.dose=data.dose, ...)
}

#' @rdname PKNCAdata
#' @export
PKNCAdata.PKNCAdose <- function(data.conc, data.dose, ...) {
  # Swap the arguments
  PKNCAdata.default(data.dose=data.conc, data.conc=data.dose, ...)
}

#' @rdname PKNCAdata
#' @export
PKNCAdata.default <- function(data.conc, data.dose, ...,
                              formula.conc, formula.dose,
                              impute = NA_character_,
                              intervals, units, options=list(), group_ref = NULL,
                              ref_vary = NULL, grpid_cols = NULL, grpid_numeric = NULL) {
  assert_unknown_dots(
    "PKNCAdata", ...,
    unnamed_hint = paste(
      "  All arguments other than `data.conc` and `data.dose`",
      "must be named."
    )
  )
  ret <- list()
  # Generate the conc element
  if (inherits(data.conc, "PKNCAconc")) {
    if (!missing(formula.conc)) {
      rlang::warn(
        "data.conc was given as a PKNCAconc object.  Ignoring formula.conc",
        class = "pknca_warning_dataconc_formulaconc"
      )
    }
    ret$conc <- data.conc
  } else {
    ret$conc <- PKNCAconc(data.conc, formula=formula.conc)
  }
  # Generate the dose element
  if (missing(data.dose)) {
    ret$dose <- NA
  } else if (identical(data.dose, NA)) {
    ret$dose <- NA
  } else if (inherits(data.dose, "PKNCAdose")) {
    if (!missing(formula.dose))
      rlang::warn(
        "data.dose was given as a PKNCAdose object.  Ignoring formula.dose",
        class = "pknca_warning_dataconc_formuladose"
      )
    ret$dose <- data.dose
  } else {
    ret$dose <- PKNCAdose(data.dose, formula.dose)
  }
  # The concentration and dose groups are checked together for cross-object
  # clashes; each object already warned for any `_ref` suffix on its own.
  if (inherits(ret$dose, "PKNCAdose")) {
    assert_group_cols_not_ref(
      union(group_vars.PKNCAconc(ret$conc), group_vars.PKNCAdose(ret$dose)),
      warn = FALSE
    )
    assert_dose_join_keys(o_conc = ret$conc, o_dose = ret$dose)
  }
  # Check and normalize the options once; keep a plain list on the object and
  # use a marked merged copy for internal option reads below.
  ret$options <- validate_pknca_options(options)
  options_merged <- mark_pknca_options_merged(
    merge_pknca_options(options = ret$options),
    user_names = names(ret$options)
  )

  # Which profiles the automatic reference finder may use for secondary
  # parameters
  ret$group_ref <- assert_group_ref(group_ref, ret$conc)
  # The group columns in which those references may differ from the
  # requesting interval
  ret$ref_vary <- assert_ref_vary(ref_vary, ret$conc)

  # Which grouping columns prefix the CDISC PPGRPID
  ret$grpid_cols <- assert_grpid_cols(grpid_cols, ret$conc, grpid_numeric)
  ret$grpid_numeric <- grpid_numeric

  # Assign the class and give it all back to the user.
  class(ret) <- c("PKNCAdata", class(ret))

  # The object keeps date-time times and difftime durations, and pk.nca()
  # converts them to numbers.  Converting a copy here checks them now and gives
  # the numeric times that automatic intervals are chosen from.
  ret_numeric <- pknca_datetime_convert(ret, warn = FALSE)

  # Check the intervals
  if (missing(intervals) && identical(ret$dose, NA)) {
    rlang::abort("If data.dose is not given, intervals must be given", class = "pknca_error_missing_intervals")
  }
  # NULL, logical NA, and "" fall back to the intervals column (or, when
  # intervals are generated, the builder's context defaults).
  if (is.null(impute) || identical(impute, NA) || identical(impute, "")) {
    impute <- NA_character_
  }
  checkmate::assert_character(impute, len = 1)
  if (missing(intervals)) {
    # Generate the intervals for each grouping of concentration and
    # dosing.
    if (length(ret$dose$columns$time) == 0) {
      rlang::abort(
        "Dose times were not given, so intervals must be manually specified.",
        class = "pknca_error_missing_dose_times"
      )
    }
    o_conc_numeric <- as_PKNCAconc(ret_numeric)
    # The unit column comes along so that each group's dosing interval can be
    # matched to the nominal intervals for its time unit
    n_conc_dose <-
      full_join_PKNCAconc_PKNCAdose(
        o_conc = o_conc_numeric,
        o_dose = as_PKNCAdose(ret_numeric),
        extra_cols_conc = pknca_timeu_extra_col(o_conc_numeric)
      )
    # Each group's generated intervals, with the group's columns in front
    generated <- list()
    # Warn about the default 0 to 24 hour `single.dose.aucs` table only when
    # `auto.interval.method = "legacy"` uses that global default (never for a
    # user-supplied value, and never for the builder's single-dose interval to
    # infinity).
    auto_interval_method <-
      PKNCA.choose.option(
        name = "auto.interval.method",
        options = options_merged
      )
    user_single_dose_aucs <- ret$options[["single.dose.aucs"]]
    # Bring a stored global single.dose.aucs table up to date with any
    # parameters registered after it was set, once before the group loop.
    if (!interval_spec_has_current_cols(options_merged[["single.dose.aucs"]])) {
      options_merged[["single.dose.aucs"]] <-
        check.interval.specification(options_merged[["single.dose.aucs"]])
    }
    used_single_dose_aucs <- FALSE
    for (idx in seq_len(nrow(n_conc_dose))) {
      current_conc <- n_conc_dose$data_conc[[idx]]
      current_dose <- n_conc_dose$data_dose[[idx]]
      current_group <-
        n_conc_dose[
          idx,
          setdiff(names(n_conc_dose), c("data_conc", "data_dose", "data_sparse_conc")),
          drop=FALSE
        ]
      warning_prefix <- pknca_group_warning_prefix(current_group)
      if (!is.null(current_conc)) {
        group_timeu <- pknca_group_timeu(
          o_conc = o_conc_numeric,
          data_conc = current_conc,
          data_sparse_conc = n_conc_dose[["data_sparse_conc"]][[idx]],
          group = current_group
        )
        if (identical(auto_interval_method, "legacy")) {
          generated_intervals <-
            pknca_with_regimen_warnings(
              prefix = warning_prefix,
              choose.auc.intervals(
                current_conc$time,
                current_dose$time,
                options = options_merged,
                sparse = is_sparse_pk(ret$conc),
                time.conc.nominal = current_conc[["time.nominal"]],
                time.dosing.nominal = current_dose[["time.nominal"]],
                conc = current_conc$conc,
                timeu = group_timeu
              )
            )
        } else {
          generated_intervals <-
            pknca_with_regimen_warnings(
              prefix = warning_prefix,
              choose.auc.intervals(
                current_conc$time,
                current_dose$time,
                options = options_merged,
                route = dose_route_for_intervals(
                  route = current_dose$route,
                  duration = current_dose$duration
                ),
                sparse = is_sparse_pk(ret$conc),
                time.conc.nominal = current_conc[["time.nominal"]],
                time.dosing.nominal = current_dose[["time.nominal"]],
                conc = current_conc$conc,
                duration.dosing = current_dose[["duration"]],
                route.dosing = current_dose[["route"]],
                timeu = group_timeu,
                impute = if (is_impute_empty(impute)) NULL else NA_character_
              )
            )
        }
        # Only the global default single.dose.aucs under "legacy" triggers the
        # non-hours warning (user-supplied tables never warn).
        used_single_dose_aucs <-
          used_single_dose_aucs ||
          (identical(auto_interval_method, "legacy") &&
             is.null(user_single_dose_aucs) &&
             length(unique(current_dose$time)) == 1)
        if (nrow(generated_intervals) > 0) {
          generated[[length(generated) + 1L]] <-
            dplyr::bind_cols(
              current_group[rep(1L, nrow(generated_intervals)), , drop=FALSE],
              generated_intervals
            )
        } else {
          rlang::warn(
            sprintf(
              "%sNo intervals generated likely due to limited concentration data",
              warning_prefix
            ),
            class = "pknca_warning_no_intervals_limited_data"
          )
        }
      } else {
        rlang::warn(
          sprintf(
            "%sNo intervals generated due to no concentration data",
            warning_prefix
          ),
          class = "pknca_warning_no_intervals_generated"
        )
      }
    }
    if (length(generated) == 0) {
      rlang::abort(
        paste(
          "No intervals could be generated for any group; the warnings above say why for each group.",
          "Give `intervals` to PKNCAdata() to choose them."
        ),
        class = "pknca_error_no_intervals"
      )
    }
    intervals <- dplyr::bind_rows(generated)
    if (used_single_dose_aucs) {
      pknca_warn_single_dose_aucs_unit(
        o_conc = ret$conc,
        options = options_merged
      )
    }
  }
  # The intervals check allows the column that the imputation setting names, so
  # it sees the setting; the setting itself is stored after the units
  ret_with_impute <- ret
  ret_with_impute$options <- options_merged
  ret_with_impute$impute <- impute
  # Date-time interval bounds are checked here and converted by pk.nca()
  ret$intervals <-
    validate_intervals(
      intervals = intervals,
      data = ret_with_impute,
      coerce = FALSE,
      allow_empty = FALSE,
      expand = TRUE
    )

  # Insert the unit conversion table
  if (missing(units)) {
    # Use the new automatic units table builder
    ret$units <- pknca_units_table(
      ret,
      auto_convert = options_merged[["auto_convert_units"]]
    )
  } else {

    checkmate::assert_data_frame(units)

    missing_unit_cols <- setdiff(c("PPTESTCD", "PPORRESU"), names(units))
    if (length(missing_unit_cols) > 0) {
      rlang::abort(
        "`units` data.frame must have at least names 'PPTESTCD' and 'PPORRESU'",
        class = "pknca_error_units_missing_cols"
      )
    }

    checkmate::assert_data_frame(units, min.rows = 1)

    ret$units <- units
  }

  # Insert the imputation methods
  ret$impute <- impute

  ret
}


#' The prefix that names a group in a warning
#'
#' @param group A one-row data.frame of the group columns
#' @returns `"name=value; name=value: "`, or `""` without group columns
#' @keywords Internal
#' @noRd
pknca_group_warning_prefix <- function(group) {
  if (ncol(group) == 0) {
    return("")
  }
  paste0(name_value_text(group, collapse = "; "), ": ")
}

#' Warn when the default single-dose intervals are used with a time unit that is
#' not hours
#'
#' The default `single.dose.aucs` option is written for hours (0 to 24 and 0 to
#' infinity), so with another time unit its 24 means 24 of that unit.  Only the
#' `"legacy"` value of the `auto.interval.method` option uses that default
#' table (a user-supplied `single.dose.aucs` never triggers this warning, and
#' the builder's single-dose interval runs from the dose to infinity and
#' assumes no time unit).
#'
#' @param o_conc The PKNCAconc object (after any date-time conversion)
#' @param options The `options` argument given to [PKNCAdata()]
#' @returns `NULL`, invisibly (after a warning, when it applies)
#' @keywords Internal
#' @noRd
pknca_warn_single_dose_aucs_unit <- function(o_conc, options) {
  single_dose_aucs <- PKNCA.choose.option(
    name = "single.dose.aucs",
    options = options
  )
  if (!is_default_single_dose_aucs(single_dose_aucs)) {
    return(invisible(NULL))
  }
  timeu_val <- o_conc$units[["timeu"]]
  timeu_col <- o_conc$columns[["timeu"]]
  timeu <-
    if (!is.null(timeu_val)) {
      as.vector(timeu_val)
    } else if (!is.null(timeu_col)) {
      unique(as.character(as.data.frame(o_conc)[[timeu_col]]))
    }
  timeu <- timeu[!is.na(timeu)]
  if (length(timeu) == 0L) {
    return(invisible(NULL))
  }
  # Units that are not recognizable as time units cannot be judged
  hours_factor <- vapply(X = timeu, FUN = pknca_hours_factor, FUN.VALUE = 1)
  not_hours <- timeu[!is.na(hours_factor) & abs(hours_factor - 1) > 1e-8]
  if (length(not_hours) > 0) {
    rlang::warn(
      sprintf(
        paste(
          "The default single-dose intervals (the `single.dose.aucs` option, from 0 to 24 and 0 to Inf) assume hours, but the time unit is %s, so they end at 24 %s.",
          "Give `intervals` or set the `single.dose.aucs` option for this time unit."
        ),
        paste0("'", not_hours, "'", collapse = ", "),
        not_hours[1]
      ),
      class = "pknca_warning_single_dose_aucs_unit"
    )
  }
  invisible(NULL)
}

#' @rdname is_sparse_pk
#' @export
is_sparse_pk.PKNCAdata <- function(object) {
  is_sparse_pk(as_PKNCAconc(object))
}

#' Print a PKNCAdata object
#' @param x The object to print
#' @param ... Arguments passed on to [print.PKNCAconc()] and [print.PKNCAdose()]
#' @returns `x`, invisibly.
#' @export
print.PKNCAdata <- function(x, ...) {
  print.PKNCAconc(as_PKNCAconc(x), ...)
  dose <- as_PKNCAdose(x)
  if (identical(NA, dose)) {
    cat("No dosing information.\n")
  } else {
    print.PKNCAdose(dose, ...)
  }
  cat(sprintf("\nWith %d rows of interval specifications.\n",
              nrow(x$intervals)))
  times <- pknca_datetime_times(x)
  if (times$is_datetime) {
    group_cols <-
      pknca_datetime_ref_groups(
        as_PKNCAconc(x), as_PKNCAdose(x),
        has_dose_time = !is.null(times$dose_time)
      )
    cat(sprintf(
      "Times are date-times; pk.nca() makes them relative to the first dose (or first concentration)%s.\n",
      if (length(group_cols) > 0) paste0(" within each ", paste(group_cols, collapse = "+")) else ""
    ))
  } else if (!is.null(x$time_reference)) {
    group_cols <- setdiff(names(x$time_reference), c("time_reference", "time_reference_type"))
    n_first_conc <- sum(x$time_reference$time_reference_type %in% "first_conc")
    cat(sprintf(
      "Times are relative to the first dose%s (date-time input)%s.\n",
      if (length(group_cols) > 0) paste0(" within each ", paste(group_cols, collapse = "+")) else "",
      if (n_first_conc > 0) {
        sprintf(
          "; %d of %d groups have no dose and use the first concentration",
          n_first_conc, nrow(x$time_reference)
        )
      } else {
        ""
      }
    ))
  }
  if (!is.null(x$units)) {
    cat("With units\n")
  }
  # PKNCAdata() stores NA_character_ when no argument-level imputation is set
  if (!is_impute_empty(x$impute)) {
    cat(sprintf("With imputation: %s\n", x$impute))
  }
  if (!is.null(x$group_ref)) {
    group_ref_text <-
      if (is.data.frame(x$group_ref) && !("parameter" %in% names(x$group_ref))) {
        paste(name_value_text(x$group_ref), collapse = "; ")
      } else {
        # Parameter-specific forms print one entry per parameter, dropping the
        # columns that do not apply to it
        params <-
          if (is.data.frame(x$group_ref)) {
            unique(as.character(x$group_ref$parameter))
          } else {
            names(x$group_ref)
          }
        paste(
          vapply(
            X = params,
            FUN = function(p) {
              sprintf(
                "%s: %s",
                p,
                paste(name_value_text(group_ref_for_param(x$group_ref, p)), collapse = "; ")
              )
            },
            FUN.VALUE = ""
          ),
          collapse = "; "
        )
      }
    cat(
      sprintf(
        "With reference profiles for secondary parameters (group_ref): %s\n",
        group_ref_text
      )
    )
  }
  if (length(x$ref_vary) > 0) {
    cat(
      sprintf(
        "With secondary-parameter references that may differ in (ref_vary): %s\n",
        paste(x$ref_vary, collapse = ", ")
      )
    )
  }
  if (length(x$options) == 0) {
    cat("No options are set differently than default.\n")
  } else {
    cat("Options changed from default are:\n")
    print(x$options)
  }
  invisible(x)
}

#' Summarize a PKNCAdata object showing important details about the
#' concentration, dosing, and interval information.
#' @param object The PKNCAdata object to summarize.
#' @param ... arguments passed on to [print.PKNCAdata()]
#' @returns `object`, invisibly.
#' @export
summary.PKNCAdata <- function(object, ...) {
  print.PKNCAdata(object, summarize=TRUE, ...)
}

#' Get the groups (right hand side after the `|` from a PKNCA
#' object).
#'
#' @rdname getGroups.PKNCAconc
#' @param object The object to extract the data from
#' @param ... Arguments passed to other getGroups functions
#' @returns A data frame with the (selected) group columns.
#' @export
getGroups.PKNCAdata <- function(object, ...) {
  getGroups(as_PKNCAconc(object), ...)
}

#' @describeIn group_vars.PKNCAconc Get group_vars for a PKNCAdata object
#'   from the PKNCAconc object within
#' @exportS3Method dplyr::group_vars
group_vars.PKNCAdata <- function(x) {
  group_vars.PKNCAconc(as_PKNCAconc(x))
}
