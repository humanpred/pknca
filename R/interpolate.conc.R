#' Interpolate concentrations between measurements or extrapolate concentrations
#' after the last measurement.
#'
#' `interpolate.conc()` and `extrapolate.conc()` returns an interpolated (or
#' extrapolated) concentration. `interp.extrap.conc()` will choose whether
#' interpolation or extrapolation is required and will also operate on many
#' concentrations.  These will typically be used to estimate the concentration
#' between two measured concentrations or after the last measured concentration.
#' Of note, these functions will not extrapolate prior to the first point.
#'
#' An `NA` value for the `lambda.z` parameter will prevent extrapolation.
#'
#' For `"lin up/log down"` and `"lin-log"`, logarithmic interpolation is used
#' only when both endpoints of a segment are strictly positive and distinct;
#' otherwise linear interpolation is used.
#'
#' @inheritParams assert_conc_time
#' @inheritParams assert_lambdaz
#' @inheritParams PKNCA.choose.option
#' @inheritParams choose_interval_method
#' @param interp.method,extrap.method deprecated in favor of method and auc.type
#' @param time.dose Time of the dose
#' @param time.out Time when interpolation is requested (vector for
#'   `interp.extrap.conc()`, scalar otherwise)
#' @param clast The last observed concentration above the limit of
#'   quantification.  If not given, `clast` is calculated from
#'   [pk.calc.clast.obs()] after `conc.blq` and `conc.na` are applied
#' @param conc.origin The concentration before the first measurement.
#'   `conc.origin` is typically used to set predose values to zero (default),
#'   set a predose concentration for endogenous compounds, or set predose
#'   concentrations to `NA` if otherwise unknown.
#' @inheritParams clean.conc.blq
#' @param route.dose What is the route of administration ("intravascular" or
#'   "extravascular").  See the details for how this parameter is used.
#' @param duration.dose What is the duration of administration? See the details
#'   for how this parameter is used.
#' @param out.after Should interpolation occur from the data before (`FALSE`) or
#'   after (`TRUE`) the interpolated point?  See the details for how this
#'   parameter is used.  It only has a meaningful effect at the instant of an IV
#'   bolus dose.
#' @param ... Additional arguments passed to `interpolate.conc()` or
#'   `extrapolate.conc()` (`conc.origin` for `interp.extrap.conc()`, and
#'   `method`, `auc.type`, `lambda.z`, `clast`, and `conc.origin` for
#'   `interp.extrap.conc.dose()`).  Must be empty for `interpolate.conc()` and
#'   `extrapolate.conc()`; unknown arguments signal
#'   `pknca_error_unknown_argument`.
#' @returns The interpolated or extrapolated concentration value as a scalar
#'   double (or vector for `interp.extrap.conc()`).
#'
#' @details
#' \describe{
#'   \item{auc.type}{
#'     \describe{
#'       \item{'AUCinf'}{Use lambda.z to extrapolate beyond the last point with the half-life.}
#'       \item{'AUCall'}{Between the last concentration above the limit of
#'         quantification (Clast) and the first concentration below it, the
#'         concentration is interpolated linearly from Clast to 0 (the triangle
#'         that AUCall adds to AUClast).  Everywhere else after Clast, including
#'         when no concentration below the limit follows it, it is 0, as for
#'         'AUClast'; `lambda.z` is not used.  Missing concentrations are
#'         handled by `conc.na` first.}
#'       \item{'AUClast'}{Extrapolates all points after the last above the limit of quantification as 0.}
#'     }
#'   }
#' }
#'
#' `duration.dose` and `out.after` are ignored if `route.dose ==
#' "extravascular"`.  `out.after` is used only for an IV bolus
#' (`route.dose == "intravascular"` and `duration.dose == 0`), so it is ignored
#' for an infusion and when `duration.dose` is `NA`.
#'
#' `route.dose` and `duration.dose` affect how interpolation/extrapolation of
#' the concentration occurs at the time of dosing.  If `route.dose ==
#' "intravascular"` and `duration.dose == 0` then extrapolation occurs for an IV
#' bolus using [pk.calc.c0()] with the data after dosing.  Otherwise (either
#' `route.dose == "extravascular"` or `duration.dose > 0`), extrapolation occurs
#' using the concentrations before dosing and estimating the half-life (or more
#' precisely, estimating `lambda.z`).  Finally, `out.after` can change the
#' direction of interpolation in cases with `route.dose == "intravascular"` and
#' `duration.dose == 0`.  When `out.after` is `FALSE`, interpolation occurs
#' only with data before the dose (as is the case for `route.dose ==
#' "extravascular"`), and when `out.after` is `TRUE`, interpolation occurs
#' from the data after dosing.  A sample measured at an IV bolus dose time that
#' is strictly above both the previous and next measured samples in the same
#' profile (or strictly above the next when there is no previous sample; BLQ
#' counts as 0 and missing values are skipped regardless of `conc.blq` and
#' `conc.na`) is treated as drawn just after injection (`out_after = TRUE`) and
#' counts only for the new dose, so times before that bolus extrapolate from
#' the earlier dose's samples rather than interpolating to it; a sample at or
#' below a higher previous sample (such as a falling metabolite or a smaller
#' bolus after a larger earlier dose) is kept as predose.
#'
#' @seealso [pk.calc.clast.obs()], [pk.calc.half.life()], [pk.calc.c0()]
#' @family Concentration interpolation and extrapolation
#' @export
interp.extrap.conc <- function(conc, time, time.out,
                               lambda.z = NA,
                               clast,
                               options = list(),
                               method = NULL,
                               auc.type = "AUCinf",
                               interp.method,
                               extrap.method,
                               ...,
                               conc.blq = NULL,
                               conc.na = NULL,
                               check = TRUE) {
  # Defunct inputs
  if (!missing(interp.method)) {
    .Defunct(msg = "the `interp.method` has been replaced by the `method` argument for consistency with the rest of PKNCA") # nocov
  } else if (!missing(extrap.method)) {
    .Defunct(msg = "the `extrap.method` has been replaced by the `auc.type` argument for consistency with the rest of PKNCA") # nocov
  }

  dots <- assert_allowed_dots(..., allowed = "conc.origin")
  conc.origin <-
    if ("conc.origin" %in% names(dots)) {
      dots[["conc.origin"]]
    } else {
      0
    }
  abort_check(
    checkmate::check_number(conc.origin, na.ok = TRUE),
    .var.name = "conc.origin",
    class = "pknca_error_conc_origin_invalid"
  )

  # Check inputs
  method_given <- !is.null(method)
  method <- PKNCA.choose.option(name="auc.method", value=method, options=options)
  if (check) {
    assert_conc_time(conc = conc, time = time)
    data <-
      clean.conc.blq(
        conc = conc, time = time,
        conc.blq = conc.blq, conc.na = conc.na,
        options = options,
        check=FALSE
      )
    conc <- data$conc
    time <- data$time
  }
  if (missing(clast)) {
    # Clast is that of the concentrations Tlast is found from, after conc.blq
    # and conc.na are applied
    clast <- pk.calc.clast.obs(conc = conc, time = time, check = FALSE)
  }
  if (length(time.out) < 1) {
    rlang::abort(
      "time.out must be a vector with at least one element",
      class = "pknca_error_timeout_empty"
    )
  }
  if (length(conc) == 0L || all(is.na(conc))) {
    ret <- rep(NA_real_, length(time.out))
  } else if (all(conc %in% 0)) {
    # tlast would be NA in this case; times at or after the first measurement
    # are zero, and times before it take conc.origin.
    ret <- rep(0, length(time.out))
    mask_before <- !is.na(time.out) & time.out < min(time)
    ret[mask_before] <- as.numeric(conc.origin)
    if (anyNA(time.out)) {
      rlang::warn(
        "An interpolation/extrapolation time is NA",
        class = "pknca_warning_timeout_na"
      )
      ret[is.na(time.out)] <- NA_real_
    }
  } else {
    tlast <- pk.calc.tlast(conc, time, check = FALSE)
    if (inherits(options, "pknca_options_merged")) {
      interp_options <- options
      if (method_given) {
        interp_options$auc.method <- method
      }
      interp_method <- NULL
    } else {
      interp_options <- options
      interp_method <- method
    }
    ret <- rep(NA_real_, length(time.out))
    for (i in seq_len(length(time.out))) {
      if (is.na(tlast)) {
        # nocov start
        rlang::abort(
          "Please report a bug:  tlast is NA; cannot interpolate/extrapolate",
          class = "pknca_error_internal_tlast_na"
        )
        # nocov end
      } else if (is.na(time.out[i])) {
        rlang::warn(
          "An interpolation/extrapolation time is NA",
          class = "pknca_warning_timeout_na"
        )
      } else if (time.out[i] <= tlast) {
        ret[i] <-
          interpolate.conc(
            conc = conc, time = time,
            time.out = time.out[i],
            options = interp_options,
            method = interp_method,
            conc.origin = conc.origin,
            check = FALSE
          )
      } else {
        ret[i] <-
          extrapolate.conc(
            conc = conc, time = time,
            time.out = time.out[i],
            lambda.z = lambda.z,
            clast = clast,
            auc.type = auc.type,
            options = interp_options,
            check = FALSE
          )
      }
    }
  }
  ret
}

#' @describeIn interp.extrap.conc Interpolate concentrations through Tlast (inclusive)
#' @export
interpolate.conc <- function(conc, time, time.out,
                             options=list(),
                             method = NULL,
                             interp.method,
                             conc.blq=NULL,
                             conc.na=NULL,
                             conc.origin=0,
                             ...,
                             check=TRUE) {
  # Defunct inputs
  if (!missing(interp.method)) {
    .Defunct(msg = "the `interp.method` has been replaced by the `method` argument for consistency with the rest of PKNCA") # nocov
  }
  assert_allowed_dots(...)
  # Check the inputs
  method <-
    tolower(PKNCA.choose.option(
      name="auc.method", value=method, options=options
    ))
  if (check) {
    assert_conc_time(conc, time)
    data <-
      clean.conc.blq(
        conc=conc, time=time,
        conc.blq=conc.blq,
        conc.na=conc.na,
        options = options,
        check=FALSE
      )
    conc <- data$conc
    time <- data$time
  }
  abort_check(
    checkmate::check_number(conc.origin, na.ok = TRUE),
    .var.name = "conc.origin",
    class = "pknca_error_conc_origin_invalid"
  )
  checkmate::assert_number(x = time.out, na.ok = FALSE)
  if (length(conc) == 0L || all(is.na(conc))) {
    return(NA_real_)
  }
  if (time.out > max(time)) {
    rlang::abort(
      "`interpolate.conc()` does not extrapolate, use `interp.extrap.conc()`",
      class = "pknca_error_interpolate_beyond_maxtime"
    )
  }
  # Verify that we are interpolating between the first concentration
  # and the last above LOQ concentration
  tlast <- pk.calc.tlast(conc = conc, time = time, check = FALSE)
  if (time.out < min(time)) {
    ret <- conc.origin
  } else if (all(conc == 0)) {
    ret <- 0
  } else if (time.out > tlast) {
    rlang::abort(
      paste(
        "`interpolate.conc()` only works through Tlast, please use",
        "`interp.extrap.conc()` to combine both interpolation and",
        "extrapolation."
      ),
      class = "pknca_error_interpolate_beyond_tlast"
    )
  } else if (time.out %in% time) {
    # See if there is an exact time match and return that if it
    # exists.
    ret <- conc[time.out == time]
  } else {
    interp_methods_all <-
      choose_interval_method(
        conc = conc,
        time = time,
        method = method,
        # AUClast because it doesn't affect the output for interpolation
        auc.type = "AUClast",
        options = options
      )
    # Find the last time before and the first time after the output
    # time, then interpolate.
    idx_before <- rev(which(time <= time.out))[1]
    idx_after <- which(time.out <= time)[1]
    time_1 <- time[idx_before]
    time_2 <- time[idx_after]
    conc_1 <- conc[idx_before]
    conc_2 <- conc[idx_after]
    interp_method <- interp_methods_all[idx_before]
    ret <-
      if (interp_method == "linear") {
        interpolate_conc_linear(
          conc_1 = conc_1, conc_2 = conc_2,
          time_1 = time_1, time_2 = time_2, time_out = time.out
        )
      } else if (interp_method == "log") {
        interpolate_conc_log(
          conc_1 = conc_1, conc_2 = conc_2,
          time_1 = time_1, time_2 = time_2, time_out = time.out
        )
      } else if (interp_method == "zero") {
        0
      } else {
        # nocov start
        rlang::abort(
          "Please report a bug: invalid interp_method",
          class = "pknca_error_internal_invalid_interp_method"
        )
        # nocov end
      }
  }
  ret
}

#' @describeIn interp.extrap.conc Extrapolate concentrations after Tlast
#' @export
extrapolate.conc <- function(conc, time, time.out,
                             lambda.z=NA, clast,
                             auc.type = "AUCinf",
                             extrap.method,
                             options=list(),
                             conc.na=NULL,
                             conc.blq=NULL,
                             ...,
                             check=TRUE) {
  if (!missing(extrap.method)) {
    .Defunct(msg = "the `extrap.method` has been replaced by the `auc.type` argument for consistency with the rest of PKNCA") # nocov
  }
  assert_allowed_dots(...)
  assert_lambdaz(lambda.z)
  if (check) {
    assert_conc_time(conc, time)
    data <-
      clean.conc.blq(
        conc = conc, time = time,
        conc.blq = conc.blq, conc.na = conc.na,
        options = options,
        check = FALSE
      )
  } else {
    data <- data.frame(conc, time)
  }
  if (missing(clast)) {
    # Clast is that of the concentrations Tlast is found from, after conc.blq
    # and conc.na are applied
    clast <- pk.calc.clast.obs(conc = data$conc, time = data$time, check = FALSE)
  }
  auc.type <- tolower(auc.type)
  if (!(auc.type %in% c("aucinf", "aucall", "auclast")))
    rlang::abort("`auc.type` must be one of 'AUCinf', 'AUClast', or 'AUCall'", class = "pknca_error_invalid_auc_type")
  if (length(time.out) != 1)
    rlang::abort("Only one time.out value may be estimated at once.", class = "pknca_error_timeout_length")
  tlast <- pk.calc.tlast(conc=data$conc, time=data$time, check=FALSE)
  if (is.na(tlast)) {
    # If there are no observed concentrations, return NA
    ret <- NA
  } else if (time.out <= tlast) {
    rlang::abort(
      "extrapolate.conc can only work beyond Tlast, please use interp.extrap.conc to combine both interpolation and extrapolation.",
      class = "pknca_error_extrapolate_before_tlast"
    )
  } else {
    # Start the interpolation
    if (auc.type %in% "aucinf") {
      # If AUCinf is requested, extrapolate using the half-life
      ret <- extrapolate_conc_lambdaz(clast=clast, lambda.z=lambda.z, tlast=tlast, time_out=time.out)
    } else if (auc.type %in% "auclast" ||
                 (auc.type %in% "aucall" &&
                    tlast == max(data$time))) {
      # If AUClast is requested or AUCall is requested and there are
      # no BLQ at the end, we are already certain that we are after
      # Tlast, so the answer is 0.
      ret <- 0
    } else if (auc.type %in% "aucall") {
      # If the last non-missing concentration is below the limit of
      # quantification, extrapolate with the triangle method of
      # AUCall.
      time_prev <- max(data$time[data$time <= time.out])
      conc_prev <- data$conc[data$time %in% time_prev]
      if (conc_prev %in% 0) {
        # If we are already BLQ, then we have confirmed that there
        # are no more ALQ measurements (because we are beyond
        # Tlast) and therefore we can extrapolate as 0.
        ret <- 0
      } else {
        if (time_prev != max(data$time)) {
          time_next <- min(data$time[data$time >= time.out])
        }
        # If we are not already BLQ, then we have confirmed that we
        # are in the triangle extrapolation region and need to draw
        # a line.
        ret <-
          interpolate_conc_linear(
            conc_1 = conc_prev, conc_2 = 0,
            time_1 = time_prev, time_2 = time_next,
            time_out = time.out
          )
      }
    } else {
      rlang::abort("Invalid auc.type caught too late (seeing this error indicates a software bug)", class = "pknca_error_invalid_auc_type_late")  # nocov
    }
  }
  ret
}

# Choices for events in interp.extrap.conc.dose.  This is included here to
# assist with testing later.
event_choices_interp.extrap.conc.dose <-
  list(conc_dose="conc_dose",
       dose_iv_bolus_after="dose_iv_bolus_after",
       dose="dose",
       conc="conc",
       output_only="output_only",
       none="none")

#' @describeIn interp.extrap.conc Interpolate and extrapolate concentrations
#'   without interpolating or extrapolating beyond doses.
#' @export
interp.extrap.conc.dose <- function(conc, time,
                                    time.dose, route.dose = "extravascular", duration.dose = NA,
                                    time.out, out.after = FALSE,
                                    options = list(),
                                    conc.blq = NULL,
                                    conc.na = NULL,
                                    ...,
                                    check = TRUE) {
  dots <- assert_allowed_dots(
    ...,
    allowed = c("lambda.z", "clast", "method", "auc.type", "conc.origin")
  )
  if ("conc.origin" %in% names(dots)) {
    abort_check(
      checkmate::check_number(dots[["conc.origin"]], na.ok = TRUE),
      .var.name = "conc.origin",
      class = "pknca_error_conc_origin_invalid"
    )
  }
  # Check inputs
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  # Check other inputs
  if (!is.character(route.dose)) {
    route.dose <- as.character(route.dose)
  }
  if (!(all(route.dose %in% c("extravascular", "intravascular")))) {
    rlang::abort(
      "route.dose must be either 'extravascular' or 'intravascular'",
      class = "pknca_error_invalid_route_dose"
    )
  }
  if (!(length(route.dose) %in% c(1, length(time.dose)))) {
    rlang::abort(
      "route.dose must either be a scalar or the same length as time.dose",
      class = "pknca_error_route_dose_length"
    )
  }
  if (!all(is.na(duration.dose) | (is.numeric(duration.dose) & !is.factor(duration.dose)))) {
    rlang::abort("duration.dose must be NA or a number.", class = "pknca_error_invalid_duration_dose")
  }
  if (!(length(duration.dose) %in% c(1, length(time.dose)))) {
    rlang::abort(
      "duration.dose must either be a scalar or the same length as time.dose",
      class = "pknca_error_duration_dose_length"
    )
  }
  pb_times <- attr(options, "pknca_post_bolus_times", exact = TRUE)
  if (is.null(pb_times)) {
    time <- snap_time(time, time.dose)
    time.out <- snap_time(time.out, c(time.dose, time))
  }
  bolus_times <- blq_iv_bolus_times(time.dose, route.dose, duration.dose)
  pb_raw <- post_bolus_sample_mask(
    conc = conc,
    time = time,
    time.dose = time.dose,
    route = route.dose,
    duration.dose = duration.dose,
    post_bolus_times = pb_times,
    snap = FALSE
  )
  pb_eff <- unique(time[pb_raw])
  data_conc <-
    if (check) {
      clean_conc_blq_by_profile(
        conc = conc,
        time = time,
        time.dose = time.dose,
        route = route.dose,
        duration.dose = duration.dose,
        conc.blq = conc.blq,
        conc.na = conc.na,
        options = options,
        post_bolus_times = pb_eff
      )
    } else {
      data.frame(conc, time)
    }
  post_bolus <- if (length(pb_eff) == 0L) {
    logical(nrow(data_conc))
  } else {
    data_conc$time %in% pb_eff
  }

  if (nrow(data_conc) == 0 || all(is.na(data_conc$conc))) {
    # Nothing to interpolate from, as in interp.extrap.conc()
    ret <- rep(NA_real_, length(time.out))
    attr(ret, "Method") <- rep("No concentration data", length(time.out))
    return(ret)
  }

  # Generate a single timeline

  # Concentrations at a dose time are predose unless they are post-bolus
  # (strictly above both the previous and next samples at an IV bolus, or above
  # the next when there is no previous sample), in which case they belong only
  # to the new dose.
  data_conc$out_after <- post_bolus
  unique_dose_time <- sort(unique(time.dose), na.last = TRUE)
  tl <- iecd_build_timeline(
    data_conc = data_conc, unique_dose_time = unique_dose_time,
    bolus_times = bolus_times, time.out = time.out, out.after = out.after
  )
  data_all <- tl$data_all
  out_row <- tl$out_row
  data_all$dose_count <- cumsum(data_all$dose_event)
  mask_include_before <-
    data_all$dose_event & data_all$conc_event & !data_all$out_after
  data_all$dose_count_prev <- data_all$dose_count - mask_include_before
  ch <- event_choices_interp.extrap.conc.dose
  ev <- rep("unknown", nrow(data_all))
  ev[data_all$out] <- ch$output_only
  ev[data_all$conc_event] <- ch$conc
  ev[data_all$dose_event] <- ch$dose
  ev[data_all$dose_event & data_all$iv_bolus & data_all$out_after] <-
    ch$dose_iv_bolus_after
  ev[data_all$dose_event & data_all$conc_event] <- ch$conc_dose
  data_all$event <- ev
  if (any(mask_unknown <- data_all$event %in% "unknown")) {
    # All events should be accounted for already
    msg <- paste(unique(data_all$time[mask_unknown]), collapse = ", ")
    rlang::abort(
      sprintf("Unknown event in interp.extrap.conc.dose at time(s): %s", msg),
      class = "pknca_error_internal_unknown_event"
    ) # nocov
  }
  # Remove "output_only" from event_before and event_after
  data_all$event_before <- iecd_locf(
    c(ch$none, data_all$event[-nrow(data_all)]), "output_only"
  )
  data_all$event_after <- rev(iecd_locf(
    rev(c(data_all$event[-1], ch$none)), "output_only"
  ))

  # Loop through the methods until all have been tested or no missing values
  # remain.  Only iecd_dose_conc_value reads non-output dose concentrations.
  has_dose_conc <- any(iecd_dose_conc_select(data_all) & data_all$out)
  data_all$method <- NA_character_
  for (nm in names(interp.extrap.conc.dose.select)) {
    sel <- interp.extrap.conc.dose.select[[nm]]
    mask <- is.na(data_all$method) & do.call(sel$select, list(x = data_all))
    if (!any(mask)) next
    if ("warning" %in% names(sel)) {
      n_warn <- sum(out_row %in% which(mask))
      if (n_warn > 0L) {
        rlang::warn(
          sprintf("%s: %d data points", sel$warning, n_warn),
          class = "pknca_warning_interp_extrap_conc_dose"
        )
      }
    } else if (!identical(sel$value, "iecd_observed_value")) {
      eval_all <- has_dose_conc || identical(sel$value, "iecd_impossible_value")
      for (idx in which(if (eval_all) mask else mask & data_all$out)) {
        data_all$conc[idx] <- do.call(
          sel$value,
          list(data_all = data_all, current_idx = idx, options = options, ...)
        )
      }
    }
    data_all$method[mask] <- nm
  }
  if (any(mask_no_method <- is.na(data_all$method))) {
    # This should never happen, all eventualities should be covered
    rlang::abort(sprintf("No method for imputing concentration at time(s): %s", paste(unique(data_all$time[mask_no_method]), collapse = ", ")), class = "pknca_error_internal_no_interp_method")  # nocov
  }
  # Map the requested output times back to input order (including duplicates)
  ret <- data_all$conc[out_row]
  attr(ret, "Method") <- data_all$method[out_row]
  ret
}

# Carry the last observation forward, skipping `missing_val`.
iecd_locf <- function(x, missing_val) {
  keep <- !(x %in% missing_val)
  x[keep][cumsum(keep)]
}

# Build the numerically sorted (time, out_after) timeline of concentrations,
# doses, and requested output times, plus `out_row` mapping each `time.out`
# entry to its row in `data_all`.
iecd_build_timeline <- function(
  data_conc, unique_dose_time, bolus_times, time.out, out.after
) {
  dose_time <- c(unique_dose_time, bolus_times)
  dose_oa <- c(
    rep(FALSE, length(unique_dose_time)), rep(TRUE, length(bolus_times))
  )
  dose_iv <- dose_time %in% bolus_times
  n1 <- nrow(data_conc)
  n2 <- length(dose_time)
  n3 <- length(time.out)
  t_all <- c(data_conc$time, dose_time, time.out)
  if (length(out.after) %in% c(1L, n3) && !anyNA(t_all) && !anyNA(out.after)) {
    oa_all <- c(data_conc$out_after, dose_oa, rep_len(out.after, n3))
    ord <- order(t_all, oa_all)
    t_s <- t_all[ord]
    oa_s <- oa_all[ord]
    n_all <- length(t_s)
    is_new <- c(TRUE, t_s[-1L] != t_s[-n_all] | oa_s[-1L] != oa_s[-n_all])
    pos <- replace(integer(n_all), ord, cumsum(is_new))
    p1 <- pos[seq_len(n1)]
    p2 <- pos[n1 + seq_len(n2)]
    p3 <- pos[n1 + n2 + seq_len(n3)]
    if (!anyDuplicated(p1)) {
      n_u <- sum(is_new)
      conc_col <- replace(rep(NA_real_, n_u), p1, data_conc$conc)
      return(list(
        data_all = structure(
          list(
            time = t_s[is_new], out_after = oa_s[is_new], conc = conc_col,
            dose_event = replace(logical(n_u), p2, TRUE),
            conc_event = !is.na(conc_col),
            iv_bolus = replace(logical(n_u), p2, dose_iv),
            out = replace(logical(n_u), p3, TRUE)
          ),
          class = "data.frame", row.names = .set_row_names(n_u)
        ),
        out_row = p3
      ))
    }
  }
  d_dose <- data.frame(
    dose = rep(TRUE, n2), time = dose_time,
    iv_bolus = dose_iv, out_after = dose_oa
  )
  d_out <- data.frame(
    out = TRUE, out_after = out.after, out_order = seq_len(n3), time = time.out
  )
  d <- merge(merge(data_conc, d_dose, all = TRUE), d_out, all = TRUE)
  # merge() sorts multi-column keys as character; restore numeric time order.
  d <- d[order(d$time, d$out_after), , drop = FALSE]
  rownames(d) <- NULL
  d$dose_event <- d$dose %in% TRUE
  d$conc_event <- !is.na(d$conc)
  d$iv_bolus <- d$iv_bolus %in% TRUE
  d$out <- d$out %in% TRUE
  out_idx <- which(d$out)
  list(data_all = d, out_row = out_idx[order(d$out_order[out_idx])])
}

# Dose-aware interpolation/extrapolation functions ####

# Observed concentrations in the dosing interval of `current_idx`, including a
# sample measured at the next dose time (`dose_count_prev` equals the current
# `dose_count`).
iecd_dose_interval_conc <- function(data_all, current_idx) {
  current_dose <- data_all$dose_count[current_idx]
  mask <-
    data_all$conc_event &
    (data_all$dose_count %in% current_dose |
      data_all$dose_count_prev %in% current_dose)
  data_all[mask, c("conc", "time"), drop = FALSE]
}

# Impossible combinations ####
iecd_impossible_select <- function(x) {
  x$event_before %in% "output_only" | # Restricted in code
    x$event %in% "none" | # "none" events do not occur, they are before or after the timeline
    x$event_after %in% "output_only" | # Restricted in code
    (x$event %in% "output_only" &
       x$event_after %in% "dose_iv_bolus_after") |
    (x$event_before %in% "dose_iv_bolus_after" &
       x$event %in% "dose_iv_bolus_after") |
    (x$event %in% "dose_iv_bolus_after" &
       x$event_after %in% "dose_iv_bolus_after") |
    (x$event_before %in% "dose_iv_bolus_after" &
       x$event %in% c("none", "output_only") &
       x$event_after %in% "dose_iv_bolus_after")
}
iecd_impossible_value <- function(data_all, current_idx, ...) {
  rlang::abort(sprintf("Impossible combination requested for interp.extrap.conc.dose (please report this as a bug).  event_before: %s, event: %s, event_after: %s", data_all$event_before[current_idx], data_all$event[current_idx], data_all$event_after[current_idx]), class = "pknca_error_internal_impossible_event_combination")  # nocov
}

# Observed concentration ####
iecd_observed_select <- function(x) {
  x$event %in% c("conc_dose", "conc") &
    !do.call(interp.extrap.conc.dose.select[["Impossible combinations"]]$select, list(x=x))
}
iecd_observed_value <- function(data_all, current_idx, ...) {
  data_all$conc[current_idx]
}

# Before all events ####
iecd_before_select <- function(x) {
  x$event_before %in% "none" &
    !(x$event %in% c("conc_dose", "conc", "dose_iv_bolus_after", "none")) &
    !(x$event_after %in% "output_only" |
        # These combinations are impossible
        (x$event %in% "output_only" &
           x$event_after %in% "dose_iv_bolus_after"))
}
iecd_before_value <- function(data_all, current_idx, conc.origin=0, ...) {
  conc.origin
}

# Interpolation ####
iecd_interp_select <- function(x) {
  x$event_before %in% c("conc_dose", "conc") &
    x$event %in% "output_only" &
    x$event_after %in% c("conc_dose", "conc")
}
iecd_interp_value <- function(data_all, current_idx, ...) {
  tmp_conc <- iecd_dose_interval_conc(data_all, current_idx)
  # interp.extrap.conc() rather than interpolate.conc() because the
  # concentrations on both sides of the output time may both be after Tlast (a
  # run of values below the limit of quantification), and that is extrapolation.
  interp.extrap.conc(conc=tmp_conc$conc, time=tmp_conc$time,
                     time.out=data_all$time[current_idx],
                     check=FALSE, ...)
}

# Extrapolation ####
iecd_extrap_select <- function(x) {
  extrap_output_only <-
    x$event_before %in% "conc" &
    x$event %in% "output_only" &
    x$event_after %in% c("dose", "none")
  extrap_dose <-
    x$event_before %in% "conc" &
    x$event %in% "dose" &
    !(x$event_after %in% "output_only")
  extrap_output_only | extrap_dose
}
iecd_extrap_value <- function(data_all, current_idx, lambda.z = NA, clast,
                              auc.type = "AUCinf", options = list(), ...) {
  # Extrapolate from the run of measurements immediately before the output
  # time, back to the dose that started them.  Only the last of them matters for
  # AUClast and AUCinf, but AUCall draws a line from it to the first measurement
  # below the limit of quantification after it, so extrapolate.conc() has to see
  # them all.
  idx_before <- seq_len(current_idx - 1)
  idx_dose <- idx_before[data_all$dose_event[idx_before]]
  idx_conc <- max(c(1L, idx_dose)):(current_idx - 1)
  tmp_conc <- data_all[idx_conc[data_all$conc_event[idx_conc]], ]
  last_conc <- tmp_conc[nrow(tmp_conc), ]
  if (last_conc$conc %in% 0) {
    # BLQ continues to be BLQ
    0
  } else {
    # A `clast` given by the caller (clast.pred, for AUCinf,pred) describes the
    # end of the whole profile, so it only applies when this run of measurements
    # ends there.  Extrapolating to a dose partway through the data -- the
    # trough before a later dose -- uses the last measurement of the run.
    all_conc <- data_all[data_all$conc_event, ]
    tlast_all <- pk.calc.tlast(
      conc = all_conc$conc, time = all_conc$time, check = FALSE
    )
    if (missing(clast) || !isTRUE(last_conc$time == tlast_all)) {
      clast <- last_conc$conc
    }
    extrapolate.conc(
      conc = tmp_conc$conc,
      time = tmp_conc$time,
      time.out = data_all$time[current_idx],
      lambda.z = lambda.z,
      clast = clast,
      auc.type = auc.type,
      options = options,
      check = FALSE
    )
  }
}

# Immediately after an IV bolus with a concentration next ####
iecd_iv_conc_select <- function(x) {
  !(x$event_before %in% c("dose_iv_bolus_after", "output_only")) &
    x$event %in% "dose_iv_bolus_after" &
    x$event_after %in% c("conc_dose", "conc")
}
iecd_iv_conc_value <- function(data_all, current_idx, ...) {
  tmp_conc <- iecd_dose_interval_conc(data_all, current_idx)
  tmp_dose <- data_all[data_all$dose_event &
                         data_all$dose_count %in% data_all$dose_count[current_idx],]
  c0_first_method(conc=tmp_conc$conc, time=tmp_conc$time,
                  time.dose=tmp_dose$time,
                  method=c("logslope", "c1"))
}

# Immediately after an IV bolus without a concentration next ####
iecd_iv_noconc_select <- function(x) {
  bolus_is_current <-
    x$event_before %in% c("conc", "conc_dose", "dose", "none") &
    x$event %in% "dose_iv_bolus_after" &
    x$event_after %in% c("dose", "none")
  bolus_is_previous <-
    x$event_before %in% "dose_iv_bolus_after" &
    x$event %in% "dose" &
    x$event_after %in% c(
      "conc_dose", "dose_iv_bolus_after", "dose", "conc", "none"
    )
  bolus_is_current | bolus_is_previous
}

# After an IV bolus with a concentration next ####
iecd_afteriv_conc_select <- function(x) {
  x$event_before %in% "dose_iv_bolus_after" &
    x$event %in% "output_only" &
    x$event_after %in% c("conc_dose", "conc")
}
iecd_afteriv_conc_value <- function(data_all, current_idx, options = list(),
                                    method = NULL, conc.origin = 0, ...) {
  tmp_conc <- iecd_dose_interval_conc(data_all, current_idx)
  tmp_dose <- data_all[data_all$dose_event &
                         data_all$dose_count %in% data_all$dose_count[current_idx],]
  tmp_conc <- rbind(
    data.frame(
      time=tmp_dose$time,
      conc=
        c0_first_method(conc=tmp_conc$conc, time=tmp_conc$time,
                        time.dose=tmp_dose$time,
                        method=c("logslope", "c1"))),
    tmp_conc)
  interpolate.conc(
    conc = tmp_conc$conc,
    time = tmp_conc$time,
    time.out = data_all$time[current_idx],
    options = options,
    method = method,
    conc.origin = conc.origin,
    check = FALSE
  )
}

# After an IV bolus without a concentration next ####
iecd_afteriv_noconc_select <- function(x) {
  x$event_before %in% "dose_iv_bolus_after" &
    x$event %in% "output_only" &
    x$event_after %in% c("dose", "none")
}

# Doses with no concentrations between ####
iecd_dose_noconc_select <- function(x) {
  dose_current <-
    x$event_before %in% c("conc_dose", "dose") &
    x$event %in% "dose" &
    !(x$event_after %in% "output_only")
  # Between a sample at one dose and a sample at the next, the dosing interval
  # has both, so that is interpolation.
  dose_around <-
    x$event_before %in% c("dose", "conc_dose") &
    x$event %in% "output_only" &
    x$event_after %in% c("dose", "conc_dose") &
    !(x$event_before %in% "conc_dose" & x$event_after %in% "conc_dose")
  dose_current | dose_around
}

# Dose as the last event in the timeline and requesting a concentration after ####
iecd_dose_last_select <- function(x) {
  x$event_before %in% c("conc_dose", "dose") &
    x$event %in% "output_only" &
    x$event_after %in% "none"
}

# Dose before, concentration after without a dose ####
iecd_dose_conc_select <- function(x) {
  x$event_before %in% "dose" &
    x$event %in% "output_only" &
    x$event_after %in% "conc"
}
iecd_dose_conc_value <- function(data_all, current_idx, options = list(),
                                 method = NULL, conc.origin = 0, ...) {
  data_tmp <- data_all[data_all$dose_event | data_all$conc_event, ]
  # The dose before the output time; with several doses at that time, any of
  # them may have the concentration
  time_dose <- max(data_all$time[data_all$dose_event & seq_len(nrow(data_all)) < current_idx])
  if (all(is.na(data_tmp$conc[data_tmp$time == time_dose]))) {
    # No concentration could be estimated at the dose
    return(NA_real_)
  }
  # A dose with no concentration (such as one of two doses with none between
  # them) is not a point to interpolate from
  data_tmp <- data_tmp[!is.na(data_tmp$conc), ]
  interpolate.conc(
    conc = data_tmp$conc,
    time = data_tmp$time,
    time.out = data_all$time[current_idx],
    options = options,
    method = method,
    conc.origin = conc.origin,
    check = FALSE
  )
}

interp.extrap.conc.dose.select <-
  list(
    "Impossible combinations"=
      list(
        select="iecd_impossible_select",
        value="iecd_impossible_value",
        description="The event combination cannot exist."),
    "Observed concentration"=
      list(
        select="iecd_observed_select",
        value="iecd_observed_value",
        description="Copy the input concentration at the given time to the output."),
    "Before all events"=
      list(
        select="iecd_before_select",
        value="iecd_before_value",
        description=paste("Interpolation before any events is NA or zero (0)",
                          "depending on the value of conc.origin.  conc.origin",
                          "defaults to zero which is the implicit assumption",
                          "that a complete washout occurred and there is no",
                          "endogenous source of the analyte.")),
    "Interpolation"=
      list(
        select="iecd_interp_select",
        value="iecd_interp_value",
        description=paste("With concentrations before and after and not an IV",
                          "bolus before, interpolate between observed concentrations.")),
    "Extrapolation"=
      list(
        select="iecd_extrap_select",
        value="iecd_extrap_value",
        description="Extrapolate from a concentration to a dose"),
    "Immediately after an IV bolus with a concentration next"=
      list(
        select="iecd_iv_conc_select",
        value="iecd_iv_conc_value",
        description=paste("Calculate C0 for the time immediately after an IV",
                          "bolus.  First, attempt using log slope",
                          "back-extrapolation.  If that fails, use the first",
                          "concentration after the dose as C0.")),
    "Immediately after an IV bolus without a concentration next"=
      list(
        select="iecd_iv_noconc_select",
        warning="Cannot interpolate immediately after an IV bolus without a concentration next.",
        description="Cannot calculate C0 without a concentration after an IV bolus; return NA."),
    "After an IV bolus with a concentration next"=
      list(
        select="iecd_afteriv_conc_select",
        value="iecd_afteriv_conc_value",
        description=paste("First, calculate C0 using log slope back-extrapolation",
                          "(falling back to the first post-dose concentration",
                          "if that fails).  Then, interpolate between C0 and",
                          "the first post-dose concentration.")),
    "After an IV bolus without a concentration next"=
      list(
        select="iecd_afteriv_noconc_select",
        warning="Cannot interpolate after an IV bolus without a concentration next.",
        description=paste("Between an IV bolus and anything other than a",
                          "concentration, interpolation cannot occur.  Return NA")),
    "Doses with no concentrations between"=
      list(
        select="iecd_dose_noconc_select",
        warning="Cannot interpolate between two doses or after a dose without a concentration after the first dose.",
        description="Two doses with no concentrations between them, return NA."),
    "Dose as the last event in the timeline and requesting a concentration after"=
      list(
        select="iecd_dose_last_select",
        warning="Cannot extrapolate from a dose without any concentrations after it.",
        description=paste("Cannot estimate the concentration after a dose",
                          "without concentrations after the dose, return NA.")),
    "Dose before, concentration after without a dose"=list(
      select="iecd_dose_conc_select",
      value="iecd_dose_conc_value",
      description="If the concentration at the dose is estimable, interpolate.  Otherwise, NA.")
  )
