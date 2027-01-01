#' Clean up the time to steady-state parameters and return a data frame for use
#' by the tss calculators.
#'
#' @inheritParams assert_conc_time
#' @inheritParams PKNCA.choose.option
#' @param subject Subject identifiers (used as a random effect in the model)
#' @param treatment Treatment description (if missing, all subjects are assumed
#'   to be on the same treatment)
#' @param subject.dosing Subject number for dosing
#' @param time.dosing Time of dosing
#' @inheritParams clean.conc.blq
#' @param \dots Discarded inputs to allow generic calls between tss methods.
#' @details The BLQ rules (`conc.blq`, see [clean.conc.blq()]) are applied to
#'   each dose profile within each concentration-time profile on its own,
#'   sorted by time:  each subject in each treatment (with `subject` and
#'   `treatment`), each subject (with `subject`), each treatment (with
#'   `treatment`), or all the concentrations (with neither).  Within each
#'   group, a sample at a dose time is predose and ends the profile of the dose
#'   before it (samples after one dose up to and including the next dose time
#'   form one dose profile, and doses at or before the earliest sample time do
#'   not split it).  So whether a BLQ concentration is first, middle, or last
#'   (or before or after Tmax) depends only on its own dose profile, not on
#'   other subjects, other doses, or the order of the rows; in particular, a
#'   zero trough between two doses is the end of the preceding dose's profile
#'   rather than a "middle" BLQ.  With trough-only data, each zero trough is a
#'   profile of its own and so follows the "first" rule.  Without
#'   `subject.dosing`, the rows are returned in the order given; with
#'   `subject.dosing`, they are ordered by time since first dose and subject.
#'
#'   When `check` is `TRUE`, `subject` and `treatment` may not have
#'   missing values (`pknca_error_tss_subject_na` and
#'   `pknca_error_tss_treatment_na`).  When `check` is `FALSE`, they are not
#'   checked, and a missing subject or treatment (`NA` or `NaN` alike) is a
#'   value of its own for the BLQ rules:  the rows without a subject in a
#'   treatment are one profile, apart from those in another treatment.
#'
#'   When `subject` is given and `check` is `TRUE`, two records for the same
#'   subject, treatment (if given), and time are an error
#'   (`pknca_error_tss_duplicate_rows`, also of class
#'   `pknca_error_duplicate_rows`): they are usually records that another
#'   group column separates (such as plasma and blood), and fitting them
#'   together gives a wrong estimate.  Every record given is checked, before
#'   missing and BLQ concentrations are handled and before the troughs are
#'   selected, so a repeated record is an error even at a time that is not a
#'   dose time or with a missing concentration.  Without `subject`, repeated
#'   times are pooled troughs and are allowed (with `treatment`).  A dose
#'   recorded more than once for a subject and time selects its trough once.
#'   The returned `time` column is the time since each subject's first dose:
#'   the earliest of that subject's `time.dosing` when `subject.dosing` is
#'   given, or the earliest `time.dosing` for all subjects otherwise.  The
#'   first dose is taken from all dose times given (before matching samples),
#'   so a missing or omitted first-dose trough still references later troughs
#'   to the first dose.  Samples before a subject's first dose have negative
#'   times relative to the first dose; as with negative times when dosing
#'   starts at 0, they form a pre-first-dose profile (ending at the first dose
#'   time) for BLQ cleaning and non-dose times are then dropped when selecting
#'   troughs at dosing times.  Subjects with
#'   samples and no dose in `subject.dosing` have no matched troughs and are
#'   dropped.  Subtracting the first dose aborts with
#'   `pknca_error_tss_time_overflow` if the resulting time overflows to a
#'   non-finite value.
#' @returns a data frame with columns for `conc`entration, `time` (time since
#'   each subject's first dose), `subject`, and `treatment`.
pk.tss.data.prep <- function(conc, time, subject, treatment,
                             subject.dosing, time.dosing,
                             options=list(),
                             conc.blq=NULL,
                             conc.na=NULL,
                             check=TRUE, ...) {
  if (check) {
    # When subject and time are not given, then monotonicity tests for
    # time are not required.
    sorted_time <- missing(subject) & missing(treatment)
    assert_conc_time(conc = conc, time = time, sorted_time = sorted_time)
  }
  if (!missing(subject.dosing) && missing(subject)) {
    rlang::abort("Cannot give subject.dosing without subject", class = "pknca_error_tss_subject_dosing_without_subject")
  }
  if (anyNA(time.dosing)) {
    rlang::abort("time.dosing may not contain any NA values", class = "pknca_error_tss_time_dosing_na")
  }
  if (check && !missing(subject) && anyNA(subject)) {
    rlang::abort("subject may not contain any NA values", class = "pknca_error_tss_subject_na")
  }
  if (check && !missing(treatment) && anyNA(treatment)) {
    rlang::abort("treatment may not contain any NA values", class = "pknca_error_tss_treatment_na")
  }
  if (check && !missing(subject)) {
    # Without a subject, repeated times are pooled (or sparse) troughs; with a
    # subject, they are records that need a group to tell them apart (such as
    # plasma and blood).  Every record given is checked, before cleaning and
    # before the troughs are selected:  repeated records are ambiguous input
    # even where they would be dropped.
    key_data <-
      if (missing(treatment)) {
        data.frame(time = time, subject = subject)
      } else {
        data.frame(time = time, subject = subject, treatment = treatment)
      }
    abort_duplicate_rows(
      mask_dup = duplicated(key_data),
      key_cols = c(setdiff(names(key_data), "time"), "time"),
      data_type = "time to steady-state concentration",
      class = "pknca_error_tss_duplicate_rows"
    )
  }
  if (!missing(subject.dosing)) {
    # A dose time only marks a trough, so repeated dose records (such as two
    # tablets recorded as two rows) select the trough once.
    dosing <-
      unique(data.frame(
        subject = subject.dosing,
        time = time.dosing
      ))
  }
  ret <-
    clean_conc_blq_by_profile(
      conc = conc,
      time = time,
      time.dose = if (missing(subject.dosing)) time.dosing else dosing,
      groups = list(
        subject = if (!missing(subject)) subject,
        treatment = if (!missing(treatment)) treatment
      ),
      conc.blq = conc.blq,
      conc.na = conc.na,
      options = options
    )
  if (missing(subject.dosing)) {
    # Shrink the data to just the predose data
    ret <- subset(ret, time %in% time.dosing)
    if (nrow(ret) > 0) {
      ret$time <- tss_time_since_first_dose(ret$time, min(time.dosing))
    }
  } else {
    # First dose is computed from all of a subject's dose times (not only those
    # with matched samples) so a missing or omitted first-dose trough keeps
    # later troughs referenced to the first dose.
    dosing$.tss_first_dose <-
      if (nrow(dosing) > 0) {
        stats::ave(dosing$time, profile_value_code(dosing$subject), FUN = min)
      } else {
        numeric(0)
      }
    # Shrink the data to just the predose data (by subject).  Default merge()
    # sorts by character (time, subject), so re-order on shifted time and
    # subject afterward so results depend neither on input row order nor on
    # input clock times.
    ret <- merge(ret, dosing)
    ret$time <- tss_time_since_first_dose(ret$time, ret$.tss_first_dose)
    ret$.tss_first_dose <- NULL
    if (nrow(ret) > 0) {
      ret <-
        ret[
          order(as.character(ret$time), as.character(ret$subject)),
          ,
          drop = FALSE
        ]
      rownames(ret) <- NULL
    }
  }
  # Clean out unnecessary parts of the output data frame
  if ("subject" %in% names(ret)) {
    if (length(unique(ret$subject)) == 1) {
      # Drop the "subject" column from single-subject data
      ret$subject <- NULL
    } else if (!is.factor(ret$subject)) {
      # Make sure that it is a factor made from a character vector because the
      # output subject numbering will come from row.names of the random
      # effects.
      ret$subject <- factor(as.character(ret$subject))
    }
  }
  if ("treatment" %in% names(ret)) {
    if (length(unique(ret$treatment)) == 1) {
      # Drop the "treatment" column from single-treatment data
      ret$treatment <- NULL
    } else if (!is.factor(ret$treatment)) {
      # Make sure that it is a factor otherwise
      ret$treatment <- factor(ret$treatment)
    }
  }
  ret
}

#' Shift trough times to time since first dose, guarding against overflow
#'
#' Subtracts `first_dose` from `time`, aborts with
#' `pknca_error_tss_time_overflow` if any shifted time is non-finite, and
#' collapses floating-point rounding noise with `canonical_time()`.
#'
#' @param time Numeric vector of trough times.
#' @param first_dose Numeric scalar or vector of first-dose times.
#' @returns Numeric vector of finite shifted times.
#' @keywords Internal
#' @noRd
tss_time_since_first_dose <- function(time, first_dose) {
  if (length(time) == 0L) {
    return(time)
  }
  shifted <- time - first_dose
  if (any(!is.finite(shifted))) {
    rlang::abort(
      paste(
        "Time since first dose overflows to a non-finite value;",
        "reduce the span between time and the first dose time"
      ),
      class = "pknca_error_tss_time_overflow"
    )
  }
  canonical_time(shifted)
}

#' Compute the time to steady-state (tss)
#'
#' Every time that `pk.tss()`, [pk.tss.monoexponential()], and
#' [pk.tss.stepwise.linear()] use and return is the time since each subject's
#' first dose:  the earliest of that subject's `time.dosing` when
#' `subject.dosing` is given, or the earliest `time.dosing` for all subjects
#' otherwise.  Subjects are aligned to their own first dose before any troughs
#' are pooled, so staggered cohorts or small differences in first dose times
#' share a common time origin.  All returned estimates, confidence intervals,
#' `"estimates"` attribute values (including the last-trough time in
#' `message`), warnings, and messages are on this time-since-first-dose scale.
#'
#' @param \dots Passed to [pk.tss.monoexponential()] or
#'   [pk.tss.stepwise.linear()].  Arguments belonging only to an unrequested
#'   `type`, or any unrecognized argument, signal
#'   `pknca_error_unknown_argument`.
#' @param check See [pk.tss.data.prep()]
#' @param type The type of Tss to calculate, either `stepwise.linear` or
#'   `monoexponential`
#' @param level Both the confidence level of the monoexponential intervals and
#'   the level of the stepwise linear test (see [pk.tss.monoexponential()] and
#'   [pk.tss.stepwise.linear()])
#' @returns A data frame with columns as defined from `pk.tss.monoexponential`
#'   and/or `pk.tss.stepwise.linear` (all times are time since each subject's
#'   first dose), with an attribute `"estimates"` that says how each estimate
#'   came about (see below).
#'
#' @section The estimates attribute:
#'
#' `attr(result, "estimates")` is a data frame with one row per estimate:  one
#' for each output of the monoexponential method (one row for the population
#' Tss, or one per treatment when the selected model has a Tss by treatment;
#' one per subject for `popind` and `individual`; one per treatment for
#' `single`) and one for the stepwise linear method.  Its columns are:
#'
#' \describe{
#'   \item{type}{`"monoexponential"` or `"stepwise.linear"`}
#'   \item{output}{The monoexponential output (`"population"`, `"popind"`,
#'     `"individual"`, or `"single"`), `NA` for stepwise linear}
#'   \item{treatment, subject}{The treatment and subject of the estimate, or
#'     `NA` when it is for all of them (always `NA` for stepwise linear; when
#'     treatment arms have unequal lengths and only a subset remains at the
#'     estimated start time, `message` names the treatments used)}
#'   \item{estimate}{The time to steady state since first dose, the value in
#'     the result's column}
#'   \item{lower, upper}{The confidence interval of the estimate (on the
#'     time-since-first-dose scale), `NA` where there is none (see the section
#'     "Confidence intervals" of [pk.tss.monoexponential()]; there is none for
#'     stepwise linear)}
#'   \item{level}{The confidence level:  of the interval, or for stepwise
#'     linear, of its test}
#'   \item{status}{Why the estimate is or is not there:
#'     \describe{
#'       \item{`"estimated"`}{Steady state is estimated within the data.}
#'       \item{`"not_reached"`}{Steady state is not observed in the data.  A
#'         monoexponential estimate is still given:  it is extrapolated from
#'         the fitted curve beyond the last trough.  The stepwise linear
#'         estimate is `NA`:  the slope of the troughs is significant from every
#'         start time.}
#'       \item{`"fit_failed"`}{The model could not be fit (for stepwise linear,
#'         from at least one start time, so steady state may have been missed);
#'         the estimate is `NA`.}
#'       \item{`"insufficient_data"`}{Fewer dose times than `min.points` or no
#'         residual degrees of freedom (stepwise linear), troughs from one
#'         subject for the `population`, `popind`, or `individual` output,
#'         which need several, or fewer than three troughs for an `individual`
#'         or `single` fit (which is then not run); the estimate is `NA`.  When
#'         another output is requested, those outputs are left out of the
#'         result and are only in this table.}
#'       \item{`"no_random_effect"`}{`popind` was requested, but the selected
#'         population model has no random effect on Tss; the estimate is `NA`.}
#'     }}
#'   \item{fit_warning}{The warnings from fitting the model that gave the
#'     estimate (separated by "; "), or `NA`.  An estimate with a warning is
#'     still given; whether to report it is the caller's choice.}
#'   \item{message}{Why there is no estimate or no interval, or what the
#'     status means for the estimate, or `NA`}
#' }
#'
#' The `treatment` and `subject` columns of the attribute are character, while
#' those of the result are factors:  compare them with `as.character()`.
#'
#' An `NA` estimate never means "steady state not reached" by itself:  use
#' `status`.  Read the attribute from the result of the call:  some later
#' operations drop it (`merge()`, selecting columns, `subset()`, `cbind()`)
#' and others keep it unchanged (selecting rows, `rbind()`, and dplyr verbs),
#' so after any operation it may be missing or describe rows that are no
#' longer there.
#' @family Time to steady-state calculations
#' @export
pk.tss <- function(...,
                   type=c("monoexponential", "stepwise.linear"),
                   check=TRUE,
                   level=0.95) {
  type <- match.arg(type, several.ok=TRUE)
  has_mono <- "monoexponential" %in% type
  has_step <- "stepwise.linear" %in% type
  allowed_dots <- c(
    "verbose",
    if (has_mono) c("tss.fraction", "output"),
    if (has_step) "min.points"
  )
  unrequested <- list()
  if (!has_mono) unrequested$monoexponential <- c("tss.fraction", "output")
  if (!has_step) unrequested$stepwise.linear <- "min.points"
  tss_assert_dots(
    .fun = "pk.tss",
    ...,
    .allowed = allowed_dots,
    .valid_args = c(
      tss_prep_arg_names(), "type", "check", "level", allowed_dots
    ),
    .unrequested = unrequested
  )
  dot_names <- ...names()
  check_args <- list(level = level, call = rlang::current_env())
  if (has_step) {
    check_args["min.points"] <-
      if ("min.points" %in% dot_names) {
        list(...elt(match("min.points", dot_names)))
      } else {
        list(3)
      }
  }
  if (has_mono) {
    check_args["tss.fraction"] <-
      if ("tss.fraction" %in% dot_names) {
        list(...elt(match("tss.fraction", dot_names)))
      } else {
        list(0.9)
      }
    check_args["output"] <-
      if ("output" %in% dot_names) {
        list(...elt(match("output", dot_names)))
      } else {
        list(c("population", "popind", "individual", "single"))
      }
  }
  validated <- do.call(pk.tss.check_arguments, check_args)
  ret <- NA
  if (has_mono) {
    ret_monoexponential <-
      pk.tss.monoexponential_run(..., .validated = validated, check = check)
    if (identical(NA, ret)) {
      ret <- ret_monoexponential
    } else {
      rlang::abort("Bug in pk.tss where ret is set to non-NA too early. Please report the bug with a reproducible example.", class = "pknca_error_internal_pk_tss_ret_non_na")  # nocov
    }
    # Set check to FALSE if it has already been checked (so that it
    # doesn't happen again in stepwise.linear)
    check <- FALSE
  }
  if (has_step) {
    ret_stepwise <-
      pk.tss.stepwise.linear_run(..., .validated = validated, check = check)
    if (identical(NA, ret)) {
      ret <- ret_stepwise
    } else {
      # merge() drops the "estimates" attribute, so it is set again below
      estimates <- rbind(attr(ret, "estimates"), attr(ret_stepwise, "estimates"))
      ret <- tss_set_estimates(merge(ret, ret_stepwise, all=TRUE), estimates)
    }
  }
  ret
}

# Stub whose formals are the data-preparation arguments of pk.tss.data.prep()
# (excluding `check` and `...`), used to match positional and named data
# arguments before rejecting unrecognized names.
tss_prep_formals_stub <- function(conc, time, subject, treatment,
                                  subject.dosing, time.dosing,
                                  options, conc.blq, conc.na, ...) {
  NULL
}

tss_prep_arg_names <- function() {
  setdiff(names(formals(tss_prep_formals_stub)), "...")
}

# Validate `...` for pk.tss(), pk.tss.monoexponential(), and
# pk.tss.stepwise.linear(): match positional and named data arguments against
# pk.tss.data.prep(), then reject any leftover unknown or duplicate names.
tss_assert_dots <- function(.fun, ..., .allowed = character(),
                            .valid_args = character(),
                            .unrequested = list(),
                            .call = rlang::caller_env()) {
  if (...length() == 0L) {
    return(invisible(NULL))
  }
  mc <- match.call(
    definition = tss_prep_formals_stub,
    call = quote(tss_prep_formals_stub(...)),
    expand.dots = FALSE
  )
  extra <- mc[["..."]]
  if (is.null(extra) || length(extra) == 0L) {
    return(invisible(NULL))
  }
  dot_names <- names(extra)
  if (is.null(dot_names)) {
    dot_names <- rep("", length(extra))
  }
  hint <- ""
  if (length(.unrequested) > 0L) {
    hints <- character()
    for (method_name in names(.unrequested)) {
      hit <- intersect(unique(dot_names), .unrequested[[method_name]])
      if (length(hit) > 0L) {
        hints <- c(
          hints,
          sprintf(
            " %s %s only when `type` includes \"%s\".",
            paste0("`", hit, "`", collapse = ", "),
            ngettext(length(hit), "applies", "apply"),
            method_name
          )
        )
      }
    }
    hint <- paste(hints, collapse = "")
  }
  assert_unknown_dot_names(
    dot_names = dot_names,
    fun = .fun,
    allowed = .allowed,
    valid_args = .valid_args,
    hint = hint,
    call = .call
  )
}

#' Validate scalar and choice arguments for time-to-steady-state estimators
#'
#' Validates any of `min.points`, `level`, `tss.fraction`, and `output` that
#' are supplied so that [pk.tss()], [pk.tss.monoexponential()], and
#' [pk.tss.stepwise.linear()] share one set of checks, warnings, and classed
#' errors before data preparation.
#'
#' @param level Confidence level, strictly between 0 and 1.
#' @param tss.fraction Fraction of steady state, strictly between 0 and 1.
#' @param min.points Minimum number of dosing times (at least 3).
#' @param output Monoexponential output types.
#' @param ... Unused; reserved for additional argument checks.
#' @param call Calling environment passed to error helpers.
#' @returns A named list containing the validated values of the supplied
#'   arguments.
#' @keywords Internal
#' @noRd
pk.tss.check_arguments <- function(level,
                                   tss.fraction,
                                   min.points,
                                   output,
                                   ...,
                                   call = rlang::caller_env()) {
  ret <- list()
  if (!missing(min.points)) {
    min_points_err_class <- c(
      "pknca_error_tss_min_points_invalid",
      "pknca_error_tss_argument_invalid"
    )
    abort_check(
      checkmate::check_vector(min.points, min.len = 1),
      "min.points",
      class = min_points_err_class,
      call = call
    )
    if (length(min.points) > 1) {
      rlang::warn(
        "Only first value of min.points is used",
        class = "pknca_warning_min_points_length"
      )
      min.points <- min.points[1]
    }
    abort_check(
      checkmate::check_int(min.points, lower = 3),
      "min.points",
      class = min_points_err_class,
      call = call
    )
    ret$min.points <- min.points
  }
  if (!missing(level)) {
    ret$level <-
      tss_check_unit_interval(
        x = level,
        name = "level",
        multiple_class = "pknca_warning_tss_level_multiple",
        range_class = "pknca_error_tss_level_range",
        call = call
      )
  }
  if (!missing(tss.fraction)) {
    tss.fraction <-
      tss_check_unit_interval(
        x = tss.fraction,
        name = "tss.fraction",
        multiple_class = "pknca_warning_tss_fraction_multiple",
        range_class = "pknca_error_tss_fraction_range",
        call = call
      )
    if (tss.fraction < 0.8) {
      rlang::warn(
        "tss.fraction is usually >= 0.8",
        class = "pknca_warning_tss_fraction_small"
      )
    }
    ret$tss.fraction <- tss.fraction
  }
  if (!missing(output)) {
    output_choices <- c("population", "popind", "individual", "single")
    ret$output <-
      tss_match_output(output, choices = output_choices, call = call)
  }
  ret
}

#' Validate a scalar TSS argument strictly between 0 and 1
#'
#' @param x Candidate numeric value (if length > 1, warns and uses `x[1]`).
#' @param name Argument name for messages.
#' @param multiple_class Warning class when `length(x) > 1`.
#' @param range_class Error class when `x <= 0 || x >= 1`.
#' @param call Calling environment for error reporting.
#' @returns The validated scalar numeric value.
#' @keywords Internal
#' @noRd
tss_check_unit_interval <- function(x,
                                    name,
                                    multiple_class,
                                    range_class,
                                    call = rlang::caller_env()) {
  abort_check(
    checkmate::check_vector(x, min.len = 1),
    name,
    class = "pknca_error_tss_argument_invalid",
    call = call
  )
  if (length(x) > 1) {
    rlang::warn(
      sprintf("Only first value of %s is being used", name),
      class = multiple_class
    )
    x <- x[1]
  }
  abort_check(
    checkmate::check_number(x, na.ok = FALSE),
    name,
    class = "pknca_error_tss_argument_invalid",
    call = call
  )
  if (x <= 0 || x >= 1) {
    rlang::abort(
      sprintf("%s must be between 0 and 1, exclusive", name),
      class = range_class,
      call = call
    )
  }
  x
}

#' Match monoexponential TSS `output` choices with a classed error
#'
#' @param output Candidate `output` argument.
#' @param choices Allowed output names.
#' @param call Calling environment for error reporting.
#' @returns Character vector of matched output names (`choices[1]` for `NULL`).
#' @keywords Internal
#' @noRd
tss_match_output <- function(output, choices, call = rlang::caller_env()) {
  res <-
    tryCatch(
      match.arg(output, choices = choices, several.ok = TRUE),
      error = identity
    )
  if (inherits(res, "error")) {
    rlang::abort(
      conditionMessage(res),
      class = "pknca_error_tss_argument_invalid",
      call = call
    )
  }
  res
}

#' Rows of the table of time-to-steady-state estimates
#'
#' The table is the "estimates" attribute of the result of [pk.tss()] and its
#' methods.  The arguments are recycled to the same length.
#'
#' @param type The method (`"monoexponential"` or `"stepwise.linear"`)
#' @param output The monoexponential output (`"population"`, `"popind"`,
#'   `"individual"`, or `"single"`), or `NA` for stepwise linear
#' @param treatment,subject The treatment and subject of the estimate, or `NA`
#'   when the estimate is for all of them
#' @param estimate The time to steady state, or `NA` when there is none
#' @param lower,upper The confidence interval of the estimate, or `NA` when
#'   there is none
#' @param level The confidence level (of the interval, or of the stepwise
#'   linear test)
#' @param status Why the estimate is or is not there:  `"estimated"`,
#'   `"not_reached"` (steady state is not observed in the data),
#'   `"fit_failed"`, `"insufficient_data"`, or `"no_random_effect"`
#' @param fit_warning The warnings from fitting the model that gave the
#'   estimate, or `NA`
#' @param message Why there is no estimate or no interval, or what the status
#'   means for the estimate, or `NA`
#' @returns A data frame with one row per estimate and the arguments as columns
#'   (`treatment` and `subject` as character)
#' @keywords Internal
#' @noRd
tss_estimates_table <- function(type, output=NA_character_, treatment=NA, subject=NA, estimate,
                                lower=NA_real_, upper=NA_real_, level,
                                status, fit_warning=NA_character_, message=NA_character_) {
  data.frame(
    type=type,
    output=as.character(output),
    treatment=as.character(treatment),
    subject=as.character(subject),
    estimate=as.numeric(estimate),
    lower=as.numeric(lower),
    upper=as.numeric(upper),
    level=as.numeric(level),
    status=status,
    fit_warning=as.character(fit_warning),
    message=as.character(message)
  )
}

#' Join messages, leaving out the missing ones
#'
#' @param ... Character vectors of messages (`NA` for none), recycled to the
#'   same length
#' @returns The non-missing messages of each element joined with "; ", or `NA`
#'   when all are missing
#' @keywords Internal
#' @noRd
tss_join_messages <- function(...) {
  parts <- list(...)
  n <- max(lengths(parts))
  ret <- rep(NA_character_, n)
  for (part in parts) {
    part <- rep_len(as.character(part), n)
    mask_part <- !is.na(part)
    ret[mask_part] <- ifelse(is.na(ret[mask_part]), part[mask_part], paste(ret[mask_part], part[mask_part], sep="; "))
  }
  ret
}

#' The confidence interval of a fitted Tss from nlme::intervals()
#'
#' @param model An `nlme` or `gnls` model
#' @param name The names of the Tss coefficients
#' @param level The confidence level
#' @returns A list with `lower` and `upper` (one per `name`), `error` (`NA` or
#'   the error of nlme::intervals()), and `message` (`NA` or the message for
#'   the estimates table).  The caller gives the warning, because it knows which
#'   estimate the interval is for.
#' @keywords Internal
#' @noRd
tss_model_interval <- function(model, name, level) {
  tryCatch(
    {
      ci <-
        if (inherits(model, "gnls")) {
          nlme::intervals(model, level=level)$coef
        } else {
          nlme::intervals(model, level=level, which="fixed")$fixed
        }
      list(
        lower=unname(ci[name, "lower"]), upper=unname(ci[name, "upper"]),
        error=NA_character_, message=NA_character_
      )
    },
    error=function(e) {
      list(
        lower=rep(NA_real_, length(name)), upper=rep(NA_real_, length(name)),
        error=conditionMessage(e),
        message=paste("The confidence interval could not be computed:", conditionMessage(e))
      )
    }
  )
}

#' Evaluate a model fit, keeping all of its warnings
#'
#' Every warning raised while `expr` runs is a warning of that fit (nlme's
#' warnings have no class of their own), so all are kept in `collector`, each
#' once, and muffled.  It uses the collector of the dose regimen warnings
#' (`pknca_regimen_warning_collector()` and `pknca_keep_regimen_warning()`),
#' which keeps and muffles any condition it is given.
#'
#' @param expr The fit
#' @param collector From `pknca_regimen_warning_collector()`
#' @returns The value of `expr`
#' @keywords Internal
#' @noRd
tss_collect_warnings <- function(expr, collector) {
  withCallingHandlers(
    expr,
    warning = function(cnd) pknca_keep_regimen_warning(cnd, collector)
  )
}

#' Set the "estimates" attribute of a time-to-steady-state result
#'
#' @param ret The result
#' @param estimates The `tss_estimates_table()` rows
#' @returns `ret` with the attribute
#' @keywords Internal
#' @noRd
tss_set_estimates <- function(ret, estimates) {
  rownames(estimates) <- NULL
  attr(ret, "estimates") <- estimates
  ret
}

#' The status of monoexponential estimates
#'
#' @param estimate The Tss estimates
#' @param last_time The time of the last trough that each estimate came from
#' @returns `"fit_failed"` for a missing estimate, `"not_reached"` for an
#'   estimate later than the last trough (steady state is extrapolated from the
#'   fitted curve, not observed), and `"estimated"` otherwise
#' @keywords Internal
#' @noRd
tss_estimate_status <- function(estimate, last_time) {
  ifelse(
    is.na(estimate), "fit_failed",
    ifelse(estimate > last_time, "not_reached", "estimated")
  )
}

#' The message for a monoexponential estimate that is not reached
#'
#' @inheritParams tss_estimate_status
#' @param status The status from `tss_estimate_status()`
#' @returns The message for each `"not_reached"` status, `NA` for the others
#' @keywords Internal
#' @noRd
tss_not_reached_message <- function(status, last_time) {
  ifelse(
    status %in% "not_reached",
    sprintf("The estimate is later than the last trough (time %g), so steady state was not observed", last_time),
    NA_character_
  )
}

#' The time of the last trough of each group
#'
#' @param data The data prepared by [pk.tss.data.prep()]
#' @param treatment,subject The treatment and subject of each group (recycled
#'   to the same length); `NA` is all treatments or all subjects
#' @returns The latest `time` of each group
#' @keywords Internal
#' @noRd
tss_last_time <- function(data, treatment=NA, subject=NA) {
  n <- max(length(treatment), length(subject))
  treatment <- rep_len(as.character(treatment), n)
  subject <- rep_len(as.character(subject), n)
  ret <- numeric(n)
  for (idx in seq_len(n)) {
    mask <- rep(TRUE, nrow(data))
    if (!is.na(treatment[idx])) {
      mask <- mask & as.character(data$treatment) %in% treatment[idx]
    }
    if (!is.na(subject[idx])) {
      mask <- mask & as.character(data$subject) %in% subject[idx]
    }
    ret[idx] <- max(data$time[mask])
  }
  ret
}

#' Group trough dose times across subjects into candidate dosing times
#'
#' Pooled times since first dose are sorted and split into a new group wherever
#' the gap between consecutive distinct times exceeds half of the typical dosing
#' interval (the median, over all subjects, of the differences between
#' consecutive distinct times within a subject).  Any group that still contains
#' two distinct times from the same subject is split by
#' `tss_split_same_subject_groups()` using the fewest cuts that leave no subject
#' with two times in one group and, among those, the largest sum of cut gaps.
#' Without `subject`, or when no subject has two distinct times, every distinct
#' time is its own group.
#'
#' @param time Numeric vector of times since first dose.
#' @param subject Optional vector or factor of subject identifiers (same length
#'   as `time`), or `NULL`.
#' @returns An integer vector of group indices (starting at `1L` and increasing
#'   with `time`), with `NA_integer_` wherever `time` is `NA`.
#' @keywords Internal
#' @noRd
tss_dose_group <- function(time, subject = NULL) {
  if (is.logical(time) && all(is.na(time))) {
    time <- as.numeric(time)
  }
  abort_check(
    checkmate::check_numeric(time, finite = TRUE),
    "time",
    class = "pknca_error_tss_dose_group_time"
  )
  if (!is.null(subject) && length(subject) != length(time)) {
    rlang::abort(
      sprintf(
        "subject (length %d) must have the same length as time (length %d)",
        length(subject),
        length(time)
      ),
      class = "pknca_error_tss_dose_group_length"
    )
  }
  out <- rep(NA_integer_, length(time))
  valid <- which(!is.na(time))
  if (length(valid) == 0L) {
    return(out)
  }
  t_valid <- time[valid]
  u_times <- sort(unique(t_valid))
  time_idx <- match(t_valid, u_times)
  if (length(u_times) == 1L || is.null(subject)) {
    out[valid] <- time_idx
    return(out)
  }
  subj_code <- profile_value_code(subject[valid])
  within_diffs <- tss_within_subject_diffs(t_valid, subj_code)
  if (length(within_diffs) == 0L) {
    out[valid] <- time_idx
    return(out)
  }
  # Start a new group where the gap exceeds half the typical dosing interval.
  gaps <- diff(u_times)
  half_tau <- stats::median(within_diffs) / 2
  is_cut <- gaps > half_tau
  # Ensure each subject contributes at most one distinct dose time per group.
  is_cut <- tss_split_same_subject_groups(is_cut, gaps, time_idx, subj_code)
  u_group <- c(1L, 1L + cumsum(is_cut))
  out[valid] <- u_group[time_idx]
  out
}

#' Consecutive distinct time differences within each subject
#'
#' @param time Numeric vector of non-missing times.
#' @param subj_code Integer subject codes from `profile_value_code()`.
#' @returns Numeric vector of positive differences between consecutive distinct
#'   times within each subject, pooled across all subjects.
#' @keywords Internal
#' @noRd
tss_within_subject_diffs <- function(time, subj_code) {
  n <- length(time)
  ord <- order(subj_code, time)
  s_ord <- subj_code[ord]
  t_ord <- time[ord]
  same_subj <- s_ord[-1L] == s_ord[-n]
  dt <- diff(t_ord)
  dt[same_subj & dt > 0]
}

#' Split dose-time groups that hold two distinct times of the same subject
#'
#' Identifies consecutive distinct times within each subject and, for every
#' initial group that still holds such a pair, calls `tss_dp_min_cuts()` to
#' find the fewest additional cuts that separate every same-subject pair and,
#' among minimum-cut partitions, the largest sum of cut gaps.
#'
#' @param is_cut Logical vector marking cuts between consecutive sorted unique
#'   times.
#' @param gaps Numeric vector of gaps between consecutive sorted unique times.
#' @param time_idx Integer index of each row into the sorted unique times.
#' @param subj_code Integer subject codes from `profile_value_code()`.
#' @returns Updated logical vector `is_cut` with additional cuts wherever a
#'   group held two distinct times of one subject.
#' @keywords Internal
#' @noRd
tss_split_same_subject_groups <- function(is_cut, gaps, time_idx, subj_code) {
  if (length(time_idx) < 2L) {
    return(is_cut)
  }
  ord <- order(subj_code, time_idx)
  s_u <- subj_code[ord]
  t_u <- time_idx[ord]
  n_pairs <- length(t_u)
  keep <- c(TRUE, s_u[-1L] != s_u[-n_pairs] | t_u[-1L] != t_u[-n_pairs])
  s_u <- s_u[keep]
  t_u <- t_u[keep]
  n_pairs <- length(t_u)
  if (n_pairs < 2L) {
    return(is_cut)
  }
  same_subj <- s_u[-1L] == s_u[-n_pairs]
  left_idx <- t_u[-n_pairs][same_subj]
  right_idx <- t_u[-1L][same_subj]
  if (length(left_idx) == 0L) {
    return(is_cut)
  }
  u_group <- c(1L, 1L + cumsum(is_cut))
  g_left <- u_group[left_idx]
  in_same_group <- g_left == u_group[right_idx]
  if (!any(in_same_group)) {
    return(is_cut)
  }
  bad_groups <- unique(g_left[in_same_group])
  for (g in bad_groups) {
    seg_idx <- which(u_group == g)
    seg_start <- seg_idx[1L]
    seg_end <- seg_idx[length(seg_idx)]
    in_g <- which(in_same_group & g_left == g)
    seg_cuts <-
      tss_dp_min_cuts(
        n = seg_end - seg_start + 1L,
        left_idx = left_idx[in_g] - seg_start + 1L,
        right_idx = right_idx[in_g] - seg_start + 1L,
        gaps = gaps[seq.int(seg_start, seg_end - 1L)]
      )
    is_cut[seg_start + which(seg_cuts) - 1L] <- TRUE
  }
  is_cut
}

#' Minimum-cut, maximum-gap-sum partition of one contiguous time segment
#'
#' Uses dynamic programming over sorted unique times `1..n`.  A group ending at
#' `j` cannot begin before `min_start[j] = 1 + max(0, {l : r <= j})` across all
#' same-subject pairs `(l, r)`.  For each `j`, `n_cuts[j]` is the minimum
#' number of cuts for `1..j` (non-decreasing in `j`), and `gap_sum[j]` is the
#' largest sum of cut gaps among partitions achieving `n_cuts[j]`.
#'
#' @param n Integer number of sorted unique times in the segment.
#' @param left_idx,right_idx Integer vectors of local indices
#'   (`1 <= l < r <= n`) for consecutive same-subject pairs inside the segment.
#' @param gaps Numeric vector of length `n - 1` giving gaps between consecutive
#'   times in the segment.
#' @returns Logical vector of length `max(0L, n - 1L)` marking the chosen cuts.
#' @keywords Internal
#' @noRd
tss_dp_min_cuts <- function(n, left_idx, right_idx, gaps) {
  if (n < 2L) {
    return(logical(0))
  }
  max_left <- integer(n)
  for (p in seq_along(left_idx)) {
    r <- right_idx[p]
    if (left_idx[p] > max_left[r]) {
      max_left[r] <- left_idx[p]
    }
  }
  min_start <- 1L + cummax(max_left)
  n_cuts <- integer(n)
  gap_sum <- numeric(n)
  prev_cut <- integer(n)
  for (j in seq_len(n)) {
    ms <- min_start[j]
    if (ms > 1L) {
      ks <- seq.int(ms - 1L, j - 1L)
      min_c <- n_cuts[ks[1L]]
      best_ks <- ks[n_cuts[ks] == min_c]
      scores <- gap_sum[best_ks] + gaps[best_ks]
      best_pos <- which.max(scores)
      pick <- best_ks[best_pos]
      n_cuts[j] <- min_c + 1L
      gap_sum[j] <- scores[best_pos]
      prev_cut[j] <- pick
    }
  }
  out <- logical(n - 1L)
  k <- prev_cut[n]
  while (k > 0L) {
    out[k] <- TRUE
    k <- prev_cut[k]
  }
  out
}

#' Median time of a dose-time group across its distinct subject times
#'
#' Computes the median time for one dose-time group using one time per subject
#' when `subject` is given, or over unique times otherwise.
#'
#' @param time Numeric vector of times in the group.
#' @param subject Optional vector or factor of subject identifiers in the group,
#'   or `NULL`.
#' @returns Numeric scalar median time (or `NA_real_` when empty).
#' @keywords Internal
#' @noRd
tss_group_median_time <- function(time, subject = NULL) {
  if (!is.null(subject)) {
    time <- time[!duplicated(subject)]
  } else {
    time <- unique(time)
  }
  if (length(time) == 0L) {
    return(NA_real_)
  }
  if (length(unique(time)) == 1L) {
    return(time[1L])
  }
  stats::median(time)
}
