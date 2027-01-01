#' Compute noncompartmental superposition for repeated dosing
#'
#' @inheritParams assert_conc_time
#' @inheritParams assert_lambdaz
#' @inheritParams PKNCA.choose.option
#' @inheritParams choose_interval_method
#' @param dose.input The dose given to generate the `conc` and `time` inputs. If
#'   missing, output doses will be assumed to be equal to the input dose.
#' @inheritParams assert_dosetau
#' @param dose.times The time of dosing within the dosing interval. The
#'   `min(dose.times)` must be >= 0, and the `max(dose.times)` must be < `tau`.
#'   There may be more than one dose times given as a vector.
#' @param dose.amount The doses given for the output.  Linear proportionality
#'   will be used from the input to output if they are not equal.  The length of
#'   dose.amount must be either 1 or matching the length of `dose.times`.
#' @param n.tau The number of tau dosing intervals to simulate or `Inf` for
#'   steady-state.
#' @param clast.pred To use predicted as opposed to observed Clast, either set
#'   `clast.pred = TRUE` for automatic calculation from the half-life fit (when
#'   `lambda.z` and `tlast` are not given), or give a numeric value together
#'   with `lambda.z` and `tlast`.  `FALSE` (the default) and `NA` use the
#'   observed Clast when `lambda.z` and `tlast` are not given; logical values
#'   cannot be combined with a supplied `lambda.z` or `tlast`.
#' @param tlast The time of last observed concentration above the limit of
#'   quantification (between `min(time)` and `max(time)`), calculated with
#'   [pk.calc.tlast()] when not provided.  `lambda.z`, a numeric `clast.pred`,
#'   and `tlast` must all be provided together or none provided.  When provided,
#'   the measured profile counts up to `tlast` and later samples are not used;
#'   after `tlast`, concentrations are extrapolated from `clast.pred` with
#'   `lambda.z` for `auc.type = "AUCinf"`, or as zero for `auc.type = "AUClast"`
#'   and `"AUCall"` (except that when `tlast` equals the profile's observed
#'   Tlast, `"AUCall"` keeps the linear triangle to the first trailing BLQ
#'   sample).
#' @param additional.times Times to include in the final outputs in addition to
#'   the standard times (see details).  All `min(additional.times)` must be >=
#'   0, and the `max(additional.times)` must be <= `tau`.
#' @param check.blq Must the first concentration measurement be below the limit
#'   of quantification?
#' @param steady.state.tol `r lifecycle::badge("deprecated")` The steady
#'   state is computed exactly:  with `n.tau = Inf`, dosing intervals are added
#'   until every time in one is after Tlast, and the rest of the accumulation is
#'   then summed (a geometric series in \eqn{\exp(-\lambda_z \tau)} for
#'   `auc.type = "AUCinf"`, and zero for `"AUClast"` and `"AUCall"`).
#' @param ... Additional arguments passed to the `half.life` function if
#'   required to compute `lambda.z`.
#' @returns A data frame with columns named "conc" and "time".
#'
#' @details The returned superposition times will include all of the following
#' times: 0 (zero), `dose.times`, `time modulo tau` (shifting `time` for each
#' dose time as well), `additional.times`, and `tau`.
#'
#' When concentrations are extrapolated as zero after `tlast` (for example,
#' `auc.type = "AUClast"` when `tlast < tau`), some concentrations in the
#' profile can never become nonzero.  Steady-state (`n.tau = Inf`) is then
#' assessed on the nonzero concentrations, and a warning is given that zero
#' concentrations remain in the steady-state profile.
#'
#' @seealso [interp.extrap.conc()]
#' @family Superposition
#' @export
superposition <- function(conc, ...) {
  UseMethod("superposition", conc)
}

#' @rdname superposition
#' @export
superposition.PKNCAconc <- function(conc, ...) {
  if (is_datetime_date(as.data.frame(conc)[[conc$columns$time]])) {
    rlang::abort(
      "superposition() requires numeric times; date-time times become numeric in PKNCAdata(), relative to the first dose.",
      class = "pknca_error_datetime_superposition"
    )
  }
  # Split the data by grouping and extract just the concentration and
  # time columns
  nested_data <- prepare_PKNCAconc(conc)
  # parallel::mclapply() forks on every platform except Windows, and a
  # condition raised in a forked worker never reaches the parent, so each
  # worker captures its conditions and printed output for re-signalling below.
  tmp_results <-
    parallel::mclapply(
      X = nested_data$data_conc,
      FUN = superposition_run_worker,
      dots = list(...)
    )
  nested_data$data_conc <- superposition_unwrap_results(tmp_results)
  tidyr::unnest(nested_data, cols = "data_conc")
}

# Record a warning or message condition from a superposition worker and muffle
# it so the parent process can re-signal it with its class intact.
superposition_record_condition <- function(cnd, state, slot) {
  state[[slot]][[length(state[[slot]]) + 1L]] <- cnd
  rlang::cnd_muffle(cnd)
}

# Record an error condition from a superposition worker and return NULL as the
# failed calculation result.
superposition_record_error <- function(cnd, state) {
  state$error <- cnd
  NULL
}

# Run superposition.numeric() for one grouped profile, capturing its result,
# error condition, warnings, messages, and printed output so they cross
# parallel::mclapply() without losing condition classes.
superposition_run_worker <- function(profile, dots) {
  state <- new.env(parent = emptyenv())
  state$warnings <- list()
  state$messages <- list()
  state$error <- NULL
  on_warning <- purrr::partial(
    superposition_record_condition,
    state = state,
    slot = "warnings"
  )
  on_message <- purrr::partial(
    superposition_record_condition,
    state = state,
    slot = "messages"
  )
  on_error <- purrr::partial(
    superposition_record_error,
    state = state
  )
  result <- NULL
  output <- utils::capture.output(
    result <- tryCatch(
      withCallingHandlers(
        rlang::inject(
          superposition.numeric(
            conc = profile$conc,
            time = profile$time,
            !!!dots
          )
        ),
        warning = on_warning,
        message = on_message
      ),
      error = on_error
    )
  )
  list(
    result = result,
    error = state$error,
    warnings = state$warnings,
    messages = state$messages,
    output = output
  )
}

# Validate and unwrap parallel::mclapply() worker results, re-signalling any
# captured conditions with their original classes.
superposition_unwrap_results <- function(tmp_results) {
  for (current in tmp_results) {
    if (is.null(current)) {
      rlang::abort(
        "A superposition worker failed without returning a result.",
        class = "pknca_error_superposition_worker"
      )
    }
    if (inherits(current, "try-error")) {
      parent <- attr(current, "condition")
      if (!inherits(parent, "condition")) {
        parent <- NULL
      }
      rlang::abort(
        "A superposition worker failed unexpectedly.",
        class = "pknca_error_superposition_worker",
        parent = parent
      )
    }
    for (current_warning in current$warnings) {
      rlang::cnd_signal(current_warning)
    }
    for (current_message in current$messages) {
      rlang::cnd_signal(current_message)
    }
    if (length(current$output) > 0L) {
      writeLines(current$output)
    }
    if (!is.null(current$error)) {
      rlang::cnd_signal(current$error)
    }
  }
  lapply(tmp_results, FUN = "[[", "result")
}

#' @rdname superposition
#' @export
superposition.numeric <- function(conc, time, dose.input = NULL,
                                  tau, dose.times=0, dose.amount, n.tau=Inf,
                                  options=list(),
                                  lambda.z, clast.pred=FALSE, tlast,
                                  additional.times=numeric(),
                                  check.blq=TRUE,
                                  method = NULL,
                                  auc.type = "AUCinf",
                                  steady.state.tol = lifecycle::deprecated(), ...) {
  # Check the inputs
  # Concentration and time
  assert_conc_time(conc = conc, time = time)
  # Missing concentrations would otherwise reach the half-life fit and the
  # interpolation as NA.
  clean_conc <- clean.conc.na(
    conc = conc, time = time, options = options, check = FALSE
  )
  if (nrow(clean_conc) == 0) {
    rlang::abort(
      "No concentration data available for superposition.",
      class = "pknca_error_superposition_no_data"
    )
  }
  if (check.blq) {
    if (!(conc[1] %in% 0)) {
      rlang::abort(
        "The first concentration must be 0 (and not NA).  To change this set check.blq=FALSE.",
        class = "pknca_error_superposition_blq"
      )
    }
  }
  conc <- clean_conc$conc
  time <- clean_conc$time
  assert_number_between(dose.input, na.ok = FALSE, null.ok = TRUE, lower = 0)
  assert_dosetau(tau)
  assert_numeric_between(x = dose.times, lower_eq = 0, min.len = 1, upper = tau)
  # dose.amount
  if (!missing(dose.amount)) {
    if (missing(dose.input)) {
      rlang::abort(
        "must give dose.input to give dose.amount",
        class = "pknca_error_superposition_dose_amount_without_input"
      )
    }
    assert_numeric_between(x = dose.amount, lower = 0, finite = TRUE)
    if (!(length(dose.amount) %in% c(1, length(dose.times))))
      rlang::abort(
        "dose.amount must either be a scalar or match the length of dose.times",
        class = "pknca_error_superposition_dose_amount_length"
      )
  }
  abort_check(
    checkmate::check_number(n.tau, lower = 1),
    .var.name = "n.tau",
    class = "pknca_error_superposition_ntau_invalid"
  )
  if (is.finite(n.tau)) {
    abort_check(
      checkmate::check_integerish(n.tau, lower = 1),
      .var.name = "n.tau",
      class = "pknca_error_superposition_ntau_invalid"
    )
  }
  # lambda.z
  if (!missing(lambda.z)) {
    lambda.z <- assert_number_between(x = lambda.z, lower = 0)
  }
  # clast.pred
  check_clast_num <- checkmate::check_number(
    clast.pred,
    lower = 0,
    na.ok = TRUE
  )
  check_clast_lgl <- checkmate::check_logical(
    clast.pred,
    any.missing = TRUE,
    len = 1
  )
  if (!isTRUE(check_clast_num) && !isTRUE(check_clast_lgl)) {
    abort_check(
      paste0(
        "One of the following must apply:\n",
        " * check_number: ", check_clast_num, "\n",
        " * check_logical: ", check_clast_lgl
      ),
      .var.name = "clast.pred",
      class = "pknca_error_superposition_clast_pred_invalid"
    )
  }
  if (is.na(clast.pred)) {
    clast.pred <- FALSE
  } else if (!is.numeric(clast.pred)) {
    abort_check(
      checkmate::check_logical(clast.pred, any.missing = FALSE, len = 1),
      .var.name = "clast.pred",
      class = "pknca_error_superposition_clast_pred_invalid"
    )
  }
  # tlast
  if (!missing(tlast)) {
    abort_check(
      checkmate::check_number(
        tlast,
        lower = min(time),
        upper = max(time),
        finite = TRUE
      ),
      .var.name = "tlast",
      class = "pknca_error_superposition_tlast_invalid"
    )
  }
  # method and auc.type are used by interp.extrap.conc(), which only sees them
  # when interpolation or extrapolation is required; resolve and check them here
  # so that an invalid value is an error for every input.
  method <- PKNCA.choose.option(name = "auc.method", value = method, options = options)
  abort_check(
    checkmate::check_choice(
      auc.type,
      choices = c("AUCinf", "AUClast", "AUCall")
    ),
    .var.name = "auc.type",
    class = "pknca_error_superposition_auc_type_invalid"
  )
  # additional.times
  if (length(additional.times) > 0) {
    if (any(is.na(additional.times))) {
      rlang::abort(
        "No additional.times may be NA (to not include any additional.times, enter c() as the function argument)",
        class = "pknca_error_superposition_additional_times_na"
      )
    }
    abort_check(
      checkmate::check_numeric(additional.times, lower = 0, upper = tau),
      .var.name = "additional.times",
      class = "pknca_error_superposition_additional_times_invalid"
    )
  }
  if (lifecycle::is_present(steady.state.tol)) {
    lifecycle::deprecate_warn(
      when = "1.0.0",
      what = "superposition(steady.state.tol = )",
      details = "The steady state is computed exactly, so the tolerance has no effect."
    )
  }
  # We get all or none of lambda.z, clast, and tlast
  has.lambda.z <- !missing(lambda.z)
  has.clast.pred <- !is.logical(clast.pred)
  has.tlast <- !missing(tlast)
  if (any(c(has.lambda.z, has.clast.pred, has.tlast)) &&
      !all(c(has.lambda.z, has.clast.pred, has.tlast)))
    rlang::abort(
      "Either give all or none of the values for these arguments: lambda.z, clast.pred, and tlast",
      class = "pknca_error_superposition_lambdaz_clast_tlast_incomplete"
    )
  # combine dose.input and dose.amount as applicable to scale the
  # outputs.
  if (!missing(dose.amount)) {
    dose.scaling <- dose.amount / dose.input
    if (length(dose.scaling) != length(dose.times)) {
      if (length(dose.scaling) != 1)
        rlang::abort("bug in dose.amount, dose.times, and dose.input handling", class = "pknca_error_internal_dose_scaling")  # nocov
      # it is a scalar and there is more than one dose
      dose.scaling <- rep(dose.scaling, length(dose.times))
    }
  } else {
    dose.scaling <- rep(1, length(dose.times))
  }
  # Determine the output times
  tmp.times <- c(0, tau, dose.times, additional.times)
  # For the output, ensure that we have each of the input times
  # shifted for the dosing times.
  for (d in dose.times)
    tmp.times <- c(tmp.times, (d + time) %% tau)
  ret <- data.frame(conc=0, time=sort(unique(tmp.times)))
  # Check if all the input concentrations are 0, and if so, give that
  # simple answer.
  if (all(conc == 0)) {
    return(ret)
  } else {
    # Check if we will need lambda.z to extrapolate (only AUCinf uses it).
    tlast_obs <- pk.calc.tlast(conc, time, check = FALSE)
    if (!has.tlast) {
      tlast <- tlast_obs
    }
    needs_lambdaz <- identical(auc.type, "AUCinf") && (tau * n.tau) > tlast
    if (identical(auc.type, "AUCinf") && has.lambda.z) {
      clast <- clast.pred
    } else if (needs_lambdaz) {
      tmp <- pk.calc.half.life(
        conc, time, options = options, ..., check = FALSE
      )
      lambda.z <- tmp$lambda.z
      if (identical(clast.pred, FALSE)) {
        clast <- pk.calc.clast.obs(conc, time, check = FALSE)
      } else {
        clast <- tmp$clast.pred
      }
    } else {
      # lambda.z and clast are not used when no AUCinf extrapolation occurs.
      lambda.z <- NA_real_
      clast <- NA_real_
    }
  }
  # Restrict the measured profile to observations at or before a caller-given
  # tlast so later samples do not enter interpolation, Tmax, or extrapolation.
  # When tlast matches the data's observed Tlast, trailing BLQ rows stay so
  # AUCall preserves its linear triangle to the first trailing BLQ sample.
  if (has.tlast && !isTRUE(tlast == tlast_obs)) {
    keep_prof <- time <= tlast
    conc_prof <- conc[keep_prof]
    time_prof <- time[keep_prof]
  } else {
    conc_prof <- conc
    time_prof <- time
  }
  # Cannot extrapolate with AUCinf when half-life is not estimable.
  if (needs_lambdaz && is.na(lambda.z)) {
    ret$conc <- NA
  } else {
    # Do the math! (Finally)
    tau.count <- 0
    # Determine where the extrapolation tail starts: after tlast for AUCinf and
    # AUClast, and at or after the first BLQ following tlast for AUCall.
    if (identical(auc.type, "AUCall") && any(time_prof > tlast)) {
      tail.time <- min(time_prof[time_prof > tlast])
      tail.strict <- FALSE
    } else {
      tail.time <- tlast
      tail.strict <- TRUE
    }
    max.dose.time <- max(dose.times)
    reached.steady.state <- FALSE
    # Stop either for reaching steady-state or for reaching the requested number of doses
    while (tau.count < n.tau && !reached.steady.state) {
      inc.conc <- rep(0, nrow(ret))
      # Perform the dosing for a single dosing interval.
      for (i in seq_along(dose.times)) {
        tmp.time <- ret$time - dose.times[i] + (tau * tau.count)
        # For the first dosing interval, make sure that we do not
        # assign concentrations before the dose is given.
        mask.time <- tmp.time >= 0
        # Accumulate the concentration increment from this dosing interval
        inc.conc[mask.time] <-
          inc.conc[mask.time] +
          dose.scaling[i] *
          superposition_interp_extrap(
            conc = conc_prof, time = time_prof,
            time.out = tmp.time[mask.time],
            tlast = tlast,
            lambda.z = lambda.z, clast = clast,
            options = options,
            method = method, auc.type = auc.type
          )
      }
      ret$conc <- ret$conc + inc.conc
      tau.count <- tau.count + 1
      min.time <- tau * (tau.count - 1) - max.dose.time
      past.tail <- if (tail.strict) {
        min.time > tail.time
      } else {
        min.time >= tail.time
      }
      if (is.infinite(n.tau) && past.tail) {
        # Every later dosing interval is in the half-life extrapolation (or the
        # zero after Tlast for AUClast and AUCall), so each one adds the last
        # increment times r = exp(-lambda.z * tau).  The geometric sum of the
        # rest is the increment times r / (1 - r) = 1 / expm1(lambda.z * tau).
        if (identical(auc.type, "AUCinf")) {
          ret$conc <- ret$conc + inc.conc / expm1(lambda.z * tau)
        }
        reached.steady.state <- TRUE
      }
    }
    if (reached.steady.state && any(ret$conc %in% 0)) {
      rlang::warn(
        paste0(
          "Zero concentrations remain in the steady-state superposition ",
          "profile.  They come from concentrations extrapolated as zero ",
          "after tlast (", signif(tlast, 6), ") with auc.type=",
          dQuote(auc.type, q = FALSE), "."
        ),
        class = "pknca_warning_superposition_zero_conc"
      )
    }
  }
  ret
}

# Evaluate a single-dose profile at `time.out`, honoring `tlast` even when it
# falls between samples or on a BLQ sample so `pk.calc.tlast(conc, time)`
# differs from `tlast`.
superposition_interp_extrap <- function(conc, time, time.out, tlast,
                                        lambda.z, clast, options,
                                        method, auc.type) {
  tlast_prof <- pk.calc.tlast(conc, time, check = FALSE)
  if (isTRUE(tlast_prof == tlast)) {
    return(
      interp.extrap.conc(
        conc = conc, time = time,
        time.out = time.out,
        lambda.z = lambda.z, clast = clast,
        options = options, check = FALSE,
        method = method, auc.type = auc.type
      )
    )
  }
  ret <- rep(NA_real_, length(time.out))
  mask_after <- time.out > tlast
  if (any(mask_after)) {
    ret[mask_after] <-
      if (identical(auc.type, "AUCinf")) {
        extrapolate_conc_lambdaz(
          clast = clast,
          lambda.z = lambda.z,
          tlast = tlast,
          time_out = time.out[mask_after]
        )
      } else {
        0
      }
  }
  mask_le <- !mask_after
  if (any(mask_le)) {
    t_le <- time.out[mask_le]
    max_t <- max(time)
    mask_in <- t_le <= max_t
    vals <- rep(NA_real_, length(t_le))
    if (any(mask_in)) {
      le_type <- if (identical(auc.type, "AUCall")) "AUCall" else "AUClast"
      vals[mask_in] <- interp.extrap.conc(
        conc = conc, time = time,
        time.out = t_le[mask_in],
        lambda.z = NA_real_, clast = NA_real_,
        options = options, check = FALSE,
        method = method, auc.type = le_type
      )
    }
    mask_gap <- !mask_in
    if (any(mask_gap)) {
      vals[mask_gap] <-
        if (identical(auc.type, "AUCinf")) {
          interp.extrap.conc(
            conc = c(conc, clast),
            time = c(time, tlast),
            time.out = t_le[mask_gap],
            lambda.z = NA_real_, clast = NA_real_,
            options = options, check = FALSE,
            method = method, auc.type = "AUClast"
          )
        } else {
          0
        }
    }
    ret[mask_le] <- vals
  }
  ret
}
