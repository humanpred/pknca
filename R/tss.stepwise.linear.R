#' Compute the time to steady state using stepwise test of linear trend
#'
#' A linear slope is fit through the data to find when it becomes
#' non-significant.  Note that this is less preferred than the
#' `pk.tss.monoexponential` due to the fact that with more time or more subjects
#' the performance of the test changes (see reference).
#'
#' Trough concentrations are selected at dosing times and shifted to time since
#' each subject's first dose before pooling.  When subjects' dose times differ
#' slightly, doses closer together than half the usual dosing interval are
#' treated as the same dose (never two from one subject).  Each step drops one
#' such dose from all subjects, `min.points` counts doses, the model uses
#' actual times, and the reported time is the median across subjects.
#'
#' The model is fit with a different magnitude by treatment (as a factor, if
#' given and more than one treatment remains from the candidate start dose) and
#' a random intercept and slope by subject (if given).  When treatment arms
#' have unequal lengths, late start times may hold troughs from only a subset
#' of treatments (fitting without the `treatment` term when only one treatment
#' remains), so an estimate found at a late start time may describe the longer
#' arm(s) only; in that case, `message` in `attr(result, "estimates")` names
#' the treatment(s) the estimate came from.  The slope test uses a t interval
#' on the residual degrees of freedom (`lm()` and `confint()` without
#' `subject`; `nlme::intervals()` with `subject`).  An exact plateau (a zero
#' slope fitted exactly) counts as steady state, and zero residual degrees of
#' freedom gives `"insufficient_data"`.
#'
#' @param \dots See [pk.tss.data.prep()]
#' @param check See [pk.tss.data.prep()]
#' @param min.points The minimum number of doses (distinct dose times when all
#'   subjects share the same times or without `subject`) required for the fit
#'   (a finite whole number of at least 3)
#' @param level The confidence level required for assessment of steady-state
#' @param verbose Emit messages naming the median time since first dose of each
#'   candidate start dose tried (`pknca_message_tss_trying_time`) and, when
#'   the model fits, the slope estimate and confidence interval
#'   (`pknca_message_tss_interval`).
#' @returns A data frame with one row and the column `tss.stepwise.linear`:
#'   the median time since first dose of the earliest dose from which the
#'   slope is not significant, or `NA` when there is none (steady state is not
#'   observed, the models could not be fit, or there are fewer than
#'   `min.points` doses).  The slope is common to the treatments present from
#'   that start dose, so a single estimate is returned; when treatment arms
#'   have unequal lengths and steady state is found after shorter arms have
#'   ended, the estimate describes only the remaining longer arm(s), and
#'   `message` in the `"estimates"` attribute names them.  The attribute
#'   `"estimates"` says which of these it is (see [pk.tss()]), with `estimate`
#'   and any times in `message` on the time-since-first-dose scale.  There is
#'   no confidence interval for the estimate:  it is the earliest dose time of
#'   a sequence of tests, which has no derived sampling distribution.
#' @family Time to steady-state calculations
#' @references Maganti L, Panebianco DL, Maes AL.  Evaluation of Methods for
#' Estimating Time to Steady State with Examples from Phase 1 Studies. AAPS
#' Journal 10(1):141-7. doi:10.1208/s12248-008-9014-y
#' @export
pk.tss.stepwise.linear <- function(...,
                                   min.points=3, level=0.95, verbose=FALSE,
                                   check=TRUE) {
  validated <-
    pk.tss.check_arguments(
      level = level,
      min.points = min.points
    )
  pk.tss.stepwise.linear_run(
    ...,
    .validated = validated,
    verbose = verbose,
    check = check
  )
}

#' Execute stepwise-linear Tss estimation with validated arguments
#'
#' @param ... Passed to [pk.tss.data.prep()].
#' @param .validated List returned by [pk.tss.check_arguments()] containing
#'   `level` and `min.points`.
#' @param verbose See [pk.tss.stepwise.linear()].
#' @param check See [pk.tss.data.prep()].
#' @returns A data frame with `"estimates"` attribute.
#' @keywords Internal
#' @noRd
pk.tss.stepwise.linear_run <- function(...,
                                       .validated,
                                       verbose = FALSE,
                                       check = TRUE) {
  min.points <- .validated$min.points
  level <- .validated$level
  modeldata <- pk.tss.data.prep(..., check = check)

  dose_group <- tss_dose_group(modeldata$time, modeldata[["subject"]])
  remaining_groups <- sort(unique(dose_group))
  # Confirm that we may have sufficient data to complete the
  # modeling.  Because of the variety of methods used for estimating
  # time to steady-state, assurance that we have enough data is more
  # simply determined by model convergence.
  if (length(remaining_groups) < min.points) {
    msg_insufficient <- "After removing non-dosing time points, insufficient data remains for tss calculation"
    rlang::warn(
      msg_insufficient,
      class = "pknca_warning_tss_insufficient_data"
    )
    return(
      tss_set_estimates(
        data.frame(tss.stepwise.linear=NA_real_),
        tss_estimates_table(
          type="stepwise.linear", estimate=NA_real_, level=level,
          status="insufficient_data",
          message=sprintf("%s (fewer than %g dose times)", msg_insufficient, min.points)
        )
      )
    )
  }
  has_treatment <- "treatment" %in% names(modeldata)
  all_treatments <-
    if (has_treatment) {
      tss_present_treatments(modeldata$treatment)
    } else {
      character(0)
    }
  formula_time_only <- stats::as.formula("conc~time")
  formula_with_treatment <- stats::as.formula("conc~time+treatment")
  has_subject <- "subject" %in% names(modeldata)
  ret <- NA_real_
  ret_treatments <- character(0)
  # Start times whose model could not be fit, with the reason
  fit_failures <- character()
  insufficient_df <- character()
  while (is.na(ret) &&
         (length(remaining_groups) >= min.points)) {
    current_group <- remaining_groups[1L]
    in_current <- !is.na(dose_group) & dose_group == current_group
    current_start <-
      tss_group_median_time(
        time = modeldata$time[in_current],
        subject = if (has_subject) modeldata$subject[in_current]
      )
    if (verbose) {
      rlang::inform(
        sprintf("Trying %s", current_start),
        class = "pknca_message_tss_trying_time"
      )
    }
    current.modeldata <-
      modeldata[
        !is.na(dose_group) & dose_group >= current_group,
        ,
        drop = FALSE
      ]
    current_treatments <-
      if (has_treatment) {
        tss_present_treatments(current.modeldata$treatment)
      } else {
        character(0)
      }
    # Fit without treatment when fewer than two treatments remain from this
    # start dose; drop unused factor levels otherwise so contrasts match the
    # active arms.
    if (length(current_treatments) >= 2L) {
      current_formula <- formula_with_treatment
      if (is.factor(current.modeldata$treatment)) {
        current.modeldata$treatment <- droplevels(current.modeldata$treatment)
      }
    } else {
      current_formula <- formula_time_only
    }
    current.interval <-
      tryCatch(
        pk.tss.stepwise.linear_interval(
          modeldata = current.modeldata,
          formula.to.fit = current_formula,
          level = level
        ),
        error = identity
      )
    if (
      inherits(current.interval, "pknca_error_tss_stepwise_insufficient_df")
    ) {
      insufficient_df <-
        c(
          insufficient_df,
          sprintf(
            "from time %g: %s",
            current_start,
            conditionMessage(current.interval)
          )
        )
    } else if (inherits(current.interval, "error")) {
      fit_failures <-
        c(
          fit_failures,
          sprintf(
            "from time %g: %s",
            current_start,
            conditionMessage(current.interval)
          )
        )
    } else {
      if (verbose) {
        rlang::inform(
          sprintf(
            "Current interval %g [%g, %g]",
            current.interval[2],
            current.interval[1],
            current.interval[3]
          ),
          class = "pknca_message_tss_interval"
        )
      }
      # A confidence interval that includes zero (including [0, 0] on an exact
      # plateau) indicates a non-significant slope, i.e. steady state.
      if (tss_interval_includes_zero(current.interval, current.modeldata)) {
        ret <- current_start
        ret_treatments <- current_treatments
      }
    }
    remaining_groups <- remaining_groups[-1L]
  }
  # Early start times often fail to converge (the concentrations are still
  # rising), and later ones decide the result, so failures matter only when
  # nothing was found:  then NA could be from failures, not from the data.
  if (!is.na(ret)) {
    status <- "estimated"
    subset_msg <-
      tss_stepwise_treatment_message(
        used_treatments = ret_treatments,
        all_treatments = all_treatments
      )
    message <-
      tss_join_messages(
        subset_msg,
        paste(
          "No confidence interval: the estimate is the earliest dose time of a",
          "sequence of tests, which has no derived sampling distribution"
        )
      )
  } else if (length(fit_failures) > 0) {
    status <- "fit_failed"
    message <-
      sprintf(
        "Steady state was not found, and the stepwise linear model could not be fit for %d start time(s), which were skipped:\n%s",
        length(fit_failures),
        paste(fit_failures, collapse = "\n")
      )
    rlang::warn(message, class = "pknca_warning_tss_stepwise_fit_failed")
  } else if (length(insufficient_df) > 0) {
    status <- "insufficient_data"
    message <-
      sprintf(
        paste(
          "Steady state was not found, and the stepwise linear model had",
          "insufficient residual degrees of freedom for %d start time(s):\n%s"
        ),
        length(insufficient_df),
        paste(insufficient_df, collapse = "\n")
      )
    rlang::warn(message, class = "pknca_warning_tss_insufficient_data")
  } else {
    status <- "not_reached"
    message <- "The slope of the troughs is significant from every start time, so steady state was not observed"
  }
  tss_set_estimates(
    data.frame(
      tss.stepwise.linear=ret
    ),
    tss_estimates_table(type="stepwise.linear", estimate=ret, level=level, status=status, message=message)
  )
}

#' Fit the stepwise linear model for one start time
#'
#' @param modeldata The data from the start time on
#' @param formula.to.fit The fixed-effects formula
#' @param level The confidence level
#' @returns A numeric vector of the lower confidence bound, estimate, and upper
#'   confidence bound of the slope with time
#' @keywords Internal
#' @noRd
pk.tss.stepwise.linear_interval <- function(modeldata, formula.to.fit, level) {
  if ("subject" %in% names(modeldata)) {
    # With a subject column, fit a linear mixed-effects model
    current.model <-
      nlme::lme(
        formula.to.fit,
        random=~time|subject,
        data=modeldata
      )
    nlme::intervals(current.model, level=level, which="fixed")$fixed["time",]
  } else {
    # Without a subject column, fit a linear model and compute the exact t
    # confidence interval for the time slope using the residual degrees of
    # freedom.
    current.model <- stats::lm(formula.to.fit, data = modeldata)
    if (current.model$df.residual <= 0) {
      rlang::abort(
        paste(
          "Insufficient residual degrees of freedom to compute a confidence",
          "interval"
        ),
        class = "pknca_error_tss_stepwise_insufficient_df"
      )
    }
    slope <- stats::coef(current.model)[["time"]]
    rss <- sum(stats::residuals(current.model)^2)
    resvar <- rss / current.model$df.residual
    # On an exact (or floating-point-exact) linear fit, summary.lm() warns in
    # the active locale; return [slope, slope] directly without calling
    # confint().
    ci <-
      if (is.finite(resvar) && sqrt(resvar) <= tss_conc_tol(modeldata)) {
        c(slope, slope)
      } else {
        as.vector(stats::confint(current.model, "time", level = level))
      }
    if (any(!is.finite(ci))) {
      rlang::abort(
        "Could not compute a finite confidence interval for the time slope",
        class = "pknca_error_tss_stepwise_nonfinite_ci"
      )
    }
    c(ci[1], slope, ci[2])
  }
}

#' Concentration-scale tolerance for floating-point-exact fits
#'
#' @param modeldata The subset of trough data fitted for one start time
#' @returns Non-negative numeric scalar tolerance on the concentration scale
#' @keywords Internal
#' @noRd
tss_conc_tol <- function(modeldata) {
  if (length(modeldata$conc) == 0 || all(is.na(modeldata$conc))) {
    return(0)
  }
  conc_scale <- max(abs(modeldata$conc), na.rm = TRUE)
  if (is.finite(conc_scale)) {
    100 * .Machine$double.eps * conc_scale
  } else {
    0
  }
}

#' Test whether a slope confidence interval includes zero
#'
#' Checks whether the confidence interval is within floating-point tolerance of
#' `[0, 0]` (exact plateau) before applying the opposite-signs rule.
#'
#' @param interval Numeric vector `c(lower, estimate, upper)` for the time slope
#' @param modeldata The subset of trough data fitted for this interval
#' @returns Logical scalar; `TRUE` when the slope is not significantly different
#'   from zero
#' @keywords Internal
#' @noRd
tss_interval_includes_zero <- function(interval, modeldata) {
  lower <- interval[1]
  upper <- interval[3]
  time_span <- diff(range(modeldata$time, na.rm = TRUE))
  slope_tol <-
    if (is.finite(time_span) && time_span > 0) {
      tss_conc_tol(modeldata) / time_span
    } else {
      0
    }
  if (abs(lower) <= slope_tol && abs(upper) <= slope_tol) {
    return(TRUE)
  }
  sign(lower) != sign(upper)
}

#' Present non-missing treatment labels in data
#'
#' Returns the treatments actually represented in `treatment` (excluding unused
#' factor levels and `NA`), preserving factor level order when `treatment` is
#' a factor.
#'
#' @param treatment A treatment vector or factor, or `NULL`.
#' @returns Character vector of present treatment labels.
#' @keywords Internal
#' @noRd
tss_present_treatments <- function(treatment) {
  if (is.null(treatment) || length(treatment) == 0L) {
    return(character(0))
  }
  if (is.factor(treatment)) {
    levels(droplevels(treatment))
  } else {
    unique(as.character(treatment[!is.na(treatment)]))
  }
}

#' Message naming the treatments used when fewer than all treatments remain
#'
#' @param used_treatments Character vector of treatments present in the fitted
#'   subset.
#' @param all_treatments Character vector of all treatments present in the
#'   prepared trough data.
#' @returns A character scalar naming the remaining treatment(s) when
#'   `used_treatments` is a proper subset of `all_treatments`, or
#'   `NA_character_` when all treatments are represented (or no treatment
#'   column is present).
#' @keywords Internal
#' @noRd
tss_stepwise_treatment_message <- function(used_treatments, all_treatments) {
  if (length(all_treatments) == 0L ||
      length(used_treatments) == 0L ||
      all(all_treatments %in% used_treatments)) {
    return(NA_character_)
  }
  if (length(used_treatments) == 1L) {
    sprintf(
      paste(
        "Estimate is from treatment %s only (not all treatments have troughs",
        "from this start time)"
      ),
      used_treatments
    )
  } else {
    sprintf(
      paste(
        "Estimate is from treatments %s only (not all treatments have troughs",
        "from this start time)"
      ),
      paste(used_treatments, collapse = ", ")
    )
  }
}
