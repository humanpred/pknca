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
#' @param clast.pred To use predicted as opposed to observed Clast, either give
#'   the value for clast.pred here or set it to true (for automatic calculation
#'   from the half-life).
#' @param tlast The time of last observed concentration above the limit of
#'   quantification.  This is calculated if not provided.
#' @param additional.times Times to include in the final outputs in addition to
#'   the standard times (see details).  All `min(additional.times)` must be >=
#'   0, and the `max(additional.times)` must be <= `tau`.
#' @param check.blq Must the first concentration measurement be below the limit
#'   of quantification?
#' @param steady.state.tol The tolerance for assessing if steady-state has been
#'   achieved (between 0 and 1, exclusive).  Once all dosing-interval times lie
#'   in the extrapolation tail, superposition stops when the estimated
#'   remaining relative distance to steady-state is below `steady.state.tol`:
#'   for `auc.type = "AUCinf"`, the maximum relative increment across nonzero
#'   concentrations multiplied by \eqn{r / (1 - r)} where
#'   \eqn{r = \exp(-\lambda_z \tau)}; for `"AUClast"` and `"AUCall"`, when the
#'   increment reaches zero.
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
  # condition raised in a forked worker never reaches the parent, so collect
  # each worker's conditions with the result and re-emit them below.
  # purrr::quietly() also captures messages and printed output, so those are
  # re-emitted as well; otherwise adding a message() to the calculation later
  # would silently discard it on every platform.
  quiet_superposition <- purrr::quietly(superposition.numeric)
  tmp_results <-
    parallel::mclapply(
      X=seq_len(nrow(nested_data)),
      FUN=function(idx) {
        quiet_superposition(
          conc=nested_data$data_conc[[idx]]$conc,
          time=nested_data$data_conc[[idx]]$time,
          ...
        )
      }
    )
  for (current_warning in unlist(lapply(tmp_results, FUN="[[", "warnings"))) {
    warning(current_warning, call.=FALSE)
  }
  # `messages` keep their trailing newline; `output` has it stripped.
  for (current_message in unlist(lapply(tmp_results, FUN="[[", "messages"))) {
    message(current_message, appendLF=FALSE)
  }
  current_output <- unlist(lapply(tmp_results, FUN="[[", "output"))
  current_output <- current_output[nzchar(current_output)]
  if (length(current_output) > 0) {
    writeLines(current_output)
  }
  # Replace the concentration data with the new results
  nested_data$data_conc <- lapply(tmp_results, FUN="[[", "result")
  tidyr::unnest(nested_data, cols="data_conc")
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
                                  steady.state.tol=1e-3, ...) {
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
  checkmate::assert_number(n.tau, lower = 1)
  if (is.finite(n.tau)) {
    n.tau <- checkmate::assert_integerish(n.tau, lower = 1)
  }
  # lambda.z
  if (!missing(lambda.z)) {
    lambda.z <- assert_number_between(x = lambda.z, lower = 0)
  }
  # clast.pred
  checkmate::assert(
    checkmate::check_number(clast.pred, lower = 0, na.ok = TRUE),
    checkmate::check_logical(clast.pred, any.missing = TRUE, len = 1),
    .var.name = "clast.pred"
  )
  if (is.na(clast.pred)) {
    clast.pred <- FALSE
  } else if (!is.numeric(clast.pred)) {
    checkmate::assert_logical(clast.pred, any.missing = FALSE, len = 1)
  }
  # tlast
  if (!missing(tlast)) {
    checkmate::assert_number(tlast)
  }
  # method and auc.type are used by interp.extrap.conc(), which only sees them
  # when interpolation or extrapolation is required; resolve and check them here
  # so that an invalid value is an error for every input.
  method <- PKNCA.choose.option(name = "auc.method", value = method, options = options)
  checkmate::assert_choice(auc.type, choices = c("AUCinf", "AUClast", "AUCall"))
  # additional.times
  if (length(additional.times) > 0) {
    if (any(is.na(additional.times))) {
      rlang::abort(
        "No additional.times may be NA (to not include any additional.times, enter c() as the function argument)",
        class = "pknca_error_superposition_additional_times_na"
      )
    }
    checkmate::assert_numeric(additional.times, lower = 0, upper = tau)
  }
  # steady.state.tol
  checkmate::assert_number(steady.state.tol, na.ok = FALSE)
  if (steady.state.tol <= 0 || steady.state.tol >= 1)
    rlang::abort(
      "steady.state.tol must be between 0 and 1, exclusive.",
      class = "pknca_error_superposition_steady_state_tol_range"
    )
  if (steady.state.tol > 0.01) {
    rlang::warn("steady.state.tol is usually <= 0.01", class = "pknca_warning_superposition_steady_state_tol_large")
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
    # Check if we will need to extrapolate
    tlast <- pk.calc.tlast(conc, time, check=FALSE)
    if ((tau*n.tau) > tlast) {
      if (missing(lambda.z)) {
        tmp <- pk.calc.half.life(conc, time, options=options,
                                 ..., check=FALSE)
        lambda.z <- tmp$lambda.z
      }
      if (identical(clast.pred, FALSE)) {
        clast <- pk.calc.clast.obs(conc, time, check=FALSE)
      } else if (identical(clast.pred, TRUE)) {
        clast <- tmp$clast.pred
      } else {
        # Use the provided clast.pred
        clast <- clast.pred
      }
    } else {
      # We don't need lambda.z for calculations, but it is simpler to
      # define it.
      lambda.z <- NA
    }
  }
  # cannot continue extrapolating due to missing data (likely due to
  # half-life not calculable)
  if ((n.tau * tau) > tlast && is.na(lambda.z)) {
    ret$conc <- NA
  } else {
    # Do the math! (Finally)
    current.tol <- steady.state.tol + 1
    tau.count <- 0
    # Generous backstop so that a case that cannot reach steady-state errors
    # instead of looping forever.
    max.tau.count <- 10000L
    # Determine where the extrapolation tail starts: after tlast for AUCinf and
    # AUClast, and at or after the first BLQ following tlast for AUCall.
    if (identical(auc.type, "AUCall") && any(time > tlast)) {
      tail.time <- min(time[time > tlast])
      tail.strict <- FALSE
    } else {
      tail.time <- tlast
      tail.strict <- TRUE
    }
    max.dose.time <- max(dose.times)
    # Stop either for reaching steady-state or for reaching the requested number of doses
    while (tau.count < n.tau &
           !is.na(current.tol) &
           current.tol >= steady.state.tol) {
      if (is.infinite(n.tau) && tau.count >= max.tau.count) {
        stop(
          "Superposition did not reach steady-state within ", max.tau.count,
          " dosing intervals (steady.state.tol=", steady.state.tol,
          ").  Check the lambda.z, tau, and steady.state.tol inputs, or use a finite n.tau."
        )
      }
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
          interp.extrap.conc(
            conc = conc, time = time,
            time.out = tmp.time[mask.time],
            lambda.z = lambda.z, clast = clast,
            options = options, check = FALSE,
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
      current.tol <-
        superposition_remaining_tol(
          conc = ret$conc,
          inc.conc = inc.conc,
          lambda.z = lambda.z,
          tau = tau,
          auc.type = auc.type,
          past.tail = past.tail
        )
    }
    if (!is.na(current.tol) && current.tol < steady.state.tol && any(ret$conc %in% 0)) {
      warning(
        "Zero concentrations remain in the steady-state superposition profile.  ",
        "They come from concentrations extrapolated as zero after tlast (",
        signif(tlast, 6), ") with auc.type=", dQuote(auc.type, q = FALSE), "."
      )
    }
  }
  ret
}

#' Estimate remaining relative distance to steady-state for superposition
#'
#' Computes the maximum over nonzero concentrations of the relative increment
#' multiplied by \eqn{r / (1 - r)} where \eqn{r = \exp(-\lambda_z \tau)} once
#' all dosing-interval times lie in the extrapolation tail.
#'
#' @param conc Current cumulative concentration vector.
#' @param inc.conc Concentration increment added in the latest dosing interval.
#' @param lambda.z Terminal elimination rate constant (or `NA`).
#' @param tau Dosing interval duration.
#' @param auc.type Extrapolation method (`"AUCinf"`, `"AUClast"`, or
#'   `"AUCall"`).
#' @param past.tail Logical scalar; `TRUE` when every time evaluated in the
#'   latest dosing interval lies in the extrapolation tail.
#' @returns Scalar numeric estimated remaining relative distance to
#'   steady-state, `Inf` when steady-state cannot yet be assessed, or
#'   `NA_real_` on empty or missing inputs.
#' @keywords Internal
#' @noRd
superposition_remaining_tol <- function(conc, inc.conc, lambda.z, tau,
                                        auc.type, past.tail) {
  if (!past.tail) {
    return(Inf)
  }
  if (length(conc) == 0) {
    return(NA_real_)
  }
  nonzero <- !(conc %in% 0)
  if (!any(nonzero)) {
    return(0)
  }
  inc.rel <- max(abs(inc.conc[nonzero] / conc[nonzero]))
  if (is.na(inc.rel)) {
    return(NA_real_)
  }
  if (inc.rel == 0 || !identical(auc.type, "AUCinf")) {
    return(inc.rel)
  }
  if (is.na(lambda.z)) {
    return(Inf)
  }
  # r / (1 - r) for r = exp(-lambda.z * tau) equals 1 / expm1(lambda.z * tau),
  # avoiding cancellation for small lambda.z * tau and returning 0 when
  # lambda.z * tau overflows or is Inf.
  inc.rel / expm1(lambda.z * tau)
}
