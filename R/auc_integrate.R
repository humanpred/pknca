# Internal methods for AUC integration

aucintegrate_linear <- function(conc.1, conc.2, time.1, time.2) {
  (time.2-time.1) * (conc.2+conc.1)/2
}

# Are two positive concentrations so close that a log step has to use the linear
# trapezoid?  Rounding in the log formula for the AUMC grows as the
# concentrations get closer, while the linear and log trapezoids become the
# same.  For non-negative times, both errors of the AUMC were below 1e-7 in
# numerical testing near this limit.
conc_nearly_equal <- function(conc.1, conc.2) {
  abs(conc.2 - conc.1) <= 1e-7 * pmax(conc.1, conc.2)
}

# log(conc.2 / conc.1), also accurate for nearly equal concentrations (where the
# ratio is rounded to near 1) and for steep declines
log_conc_ratio <- function(conc.1, conc.2) {
  delta <- conc.2 - conc.1
  sign(delta) * log1p(abs(delta) / pmin(conc.1, conc.2))
}

aucintegrate_log <- function(conc.1, conc.2, time.1, time.2) {
  ret <- (time.2-time.1) * (conc.2-conc.1)/log_conc_ratio(conc.1, conc.2)
  mask_linear <- conc_nearly_equal(conc.1, conc.2)
  ret[mask_linear] <-
    aucintegrate_linear(conc.1, conc.2, time.1, time.2)[mask_linear]
  ret
}

aucintegrate_inf <- function(clast, tlast, lambda.z) {
  clast/lambda.z
}

#' Integrate the area above a concentration within each interval
#'
#' @param conc.1,conc.2 The concentration at `time.1` and `time.2`
#' @param time.1,time.2 The time at the start and end of each interval
#' @param conc_above The concentration to integrate above
#' @returns The area between the interpolated concentrations and `conc_above`
#'   while the concentration is above `conc_above`
#' @keywords Internal
#' @name aucaboveintegrate
NULL

#' @rdname aucaboveintegrate
aucaboveintegrate_linear <- function(conc.1, conc.2, time.1, time.2, conc_above) {
  conc_high <- pmax(conc.1, conc.2)
  conc_low <- pmin(conc.1, conc.2)
  conc_floor <- pmax(conc_low, conc_above)
  fraction_above <-
    ifelse(conc_low >= conc_above, 1, (conc_high - conc_floor)/(conc_high - conc_low))
  ret <- (time.2 - time.1) * fraction_above * ((conc_high + conc_floor)/2 - conc_above)
  ifelse(conc_high > conc_above, ret, 0)
}

#' @rdname aucaboveintegrate
aucaboveintegrate_log <- function(conc.1, conc.2, time.1, time.2, conc_above) {
  ret <- aucaboveintegrate_linear(conc.1, conc.2, time.1, time.2, conc_above)
  conc_high <- pmax(conc.1, conc.2)
  conc_low <- pmin(conc.1, conc.2)
  # Guard direct calls as well as steps where both endpoints are at or below
  # conc_above (which have zero area above conc_above).
  mask_log <-
    conc_low > 0 &
    !conc_nearly_equal(conc_low, conc_high) &
    conc_high > conc_above
  conc_high <- conc_high[mask_log]
  conc_low <- conc_low[mask_log]
  conc_floor <- pmax(conc_low, conc_above)
  time_per_log <-
    (time.2 - time.1)[mask_log]/log_conc_ratio(conc_low, conc_high)
  ret[mask_log] <-
    time_per_log *
    (conc_high - conc_floor - conc_above*log_conc_ratio(conc_floor, conc_high))
  ret
}

aumcintegrate_linear <- function(conc.1, conc.2, time.1, time.2) {
  (time.2-time.1) * (conc.2*time.2+conc.1*time.1)/2
}

aumcintegrate_log <- function(conc.1, conc.2, time.1, time.2) {
  log_ratio <- log_conc_ratio(conc.1, conc.2)
  ret <-
    (time.2-time.1) * (conc.2*time.2-conc.1*time.1) / log_ratio-
    (time.2-time.1)^2 * (conc.2-conc.1) / log_ratio^2
  mask_linear <- conc_nearly_equal(conc.1, conc.2)
  ret[mask_linear] <-
    aumcintegrate_linear(conc.1, conc.2, time.1, time.2)[mask_linear]
  ret
}

aumcintegrate_inf <- function(conc.last, time.last, lambda.z) {
  (conc.last*time.last/lambda.z) + conc.last/(lambda.z^2)
}

#' Interpolate or extrapolate concentrations using the provided method
#'
#' @param conc_1,conc_2 The concentration at time1 and time2
#' @param time_1,time_2 The time value associated with conc1 and conc2
#' @param time_out Time when interpolation is requested
#' @param tlast The time of the last concentration above the lower limit of
#'   quantification (LOQ)
#' @returns The interpolated or extrapolated value using the correct method
#' @keywords Internal
#' @name interp_extrap_conc_method
NULL

#' @rdname interp_extrap_conc_method
interpolate_conc_linear <- function(conc_1, conc_2, time_1, time_2, time_out) {
  conc_1+(time_out-time_1)/(time_2-time_1)*(conc_2-conc_1)
}

#' @rdname interp_extrap_conc_method
interpolate_conc_log <- function(conc_1, conc_2, time_1, time_2, time_out) {
  # conc_1 > 0, conc_2 > 0, and conc_1 != conc_2 are guaranteed by
  # choose_interval_method(), which assigns "log" only when both endpoints are
  # strictly positive and distinct.
  exp(
    log(conc_1)+
      (time_out-time_1)/(time_2-time_1)*(log(conc_2)-log(conc_1))
  )
}

#' @inheritParams assert_lambdaz
#' @param clast The concentration at the last time above the lower LOQ
#' @rdname interp_extrap_conc_method
extrapolate_conc_lambdaz <- function(clast, lambda.z, tlast, time_out) {
  clast*exp(-lambda.z*(time_out - tlast))
}

#' Choose how to interpolate, extrapolate, or integrate data in each
#' concentration interval
#'
#' @inheritParams assert_conc_time
#' @inheritParams PKNCA.choose.option
#' @inheritParams assert_aucmethod
#' @param auc.type The type of AUC to compute.  Choices are 'AUCinf', 'AUClast',
#'   and 'AUCall'.
#' @param tlast Time of last concentration above the limit of quantification
#'   (will be calculated, if not provided)
#' @param tmax For `method = "lin-log"`, the time of the maximum concentration
#'   (calculated from `conc` and `time`, if not provided)
#' @keywords Internal
#' @returns A character vector of methods for interpolation/extrapolation
#'   methods that is the same length as `conc` which indicates how to
#'   interpolate/integrate between each of the concentrations (all but the last
#'   value in the vector) and how to extrapolate after `tlast` (the last item in
#'   the vector).  Possible values in the vector are: 'zero', 'linear', 'log',
#'   and 'extrap_log'
choose_interval_method <- function(conc, time, tlast, method, auc.type, options,
                                   tmax) {
  # Input checking
  checkmate::assert_numeric(conc, any.missing = FALSE)
  checkmate::assert_numeric(time, any.missing = FALSE, len = length(conc))
  assert_aucmethod(method)
  checkmate::assert_choice(auc.type, choices = c("AUCinf", "AUClast", "AUCall"))

  if (missing(tlast)) {
    tlast <- pk.calc.tlast(conc, time, check=FALSE)
  } else {
    checkmate::assert_number(tlast)
  }

  ret <- rep(NA_character_, length(conc))
  # Handle all interpolation
  idx_1 <- seq_len(max(0L, length(conc) - 1L))
  idx_2 <- idx_1 + 1L
  mask_zero <- conc[idx_1] == 0 & conc[idx_2] == 0
  # %in% 0 is used throughout instead of == 0 because BLQ concentrations are
  # cleaned to exactly 0 upstream (by clean.conc.blq()), making exact equality
  # definitionally correct. We cannot use a tolerance here because we do not
  # know what a "low" concentration may be in all situations.
  if (all(conc %in% 0)) {
    ret[] <- "zero"
    # short circuit other options — tlast is NA for all-zero data, so
    # idx_tlast is not computed here.
    return(ret)
  }

  # Where is tlast in the data?  Must be checked after the all-zeros early
  # return above, since tlast is NA when all concentrations are zero.
  idx_tlast <- which(time == tlast)
  if (length(idx_tlast) != 1) {
    tlast_detail <-
      if (length(idx_tlast) == 0) {
        "tlast was not found in time (possible floating point issue)"
      } else {
        "tlast was found multiple times"
      }
    rlang::abort(
      sprintf("tlast (%s) must occur exactly once in time; %s", tlast, tlast_detail),
      class = "pknca_error_tlast_not_unique"
    )
  }

  # Log integration and log interpolation require both endpoints > 0.
  mask_positive <- conc[idx_1] > 0 & conc[idx_2] > 0
  if (method == "linear") {
    ret[seq_len(idx_tlast - 1)] <- "linear"
  } else if (method == "lin up/log down") {
    mask_down <- mask_positive & conc[idx_2] < conc[idx_1]
    mask_up <- !(mask_down | mask_zero)
    ret[c(mask_down, FALSE)] <- "log"
    ret[c(mask_up, FALSE)] <- "linear"
  } else if (method == "lin-log") {
    # We only need tmax for lin-log, and it is always recalculated to prevent
    # potential issues where tmax may be relative to the start of an interval vs
    # relative to absolute time.
    # check = FALSE: aucint integrates from both clast.obs and clast.pred at
    # tlast, so time may be duplicated.
    if (missing(tmax)) {
      tmax <-
        pk.calc.tmax(conc = conc, time = time, options = options, check = FALSE)
    }
    mask_pre_tmax <- time[idx_2] <= tmax
    mask_post_tmax <- !mask_pre_tmax
    # The log trapezoid is 0/0 for equal concentrations; its limit is linear.
    mask_equal <- conc[idx_1] == conc[idx_2]
    mask_log <- mask_positive & mask_post_tmax & !mask_equal
    mask_linear <- !(mask_log | mask_zero)
    ret[c(mask_linear, FALSE)] <- "linear"
    ret[c(mask_log, FALSE)] <- "log"
  } else {
    rlang::abort(sprintf("Unknown integration method, please report a bug: %s", method), class = "pknca_error_internal_unknown_integration_method")  # nocov
  }
  ret[c(mask_zero, FALSE)] <- "zero"
  # What happens after tlast?
  n_after_tlast <- length(ret) - 1L - idx_tlast
  if (n_after_tlast > 0L) {
    ret[idx_tlast + seq_len(n_after_tlast)] <- "zero"
  }
  # what happens at tlast?
  if (idx_tlast < length(conc)) {
    if (auc.type == "AUCall") {
      ret[idx_tlast] <- "linear"
    } else {
      ret[idx_tlast] <- "zero"
    }
  }

  # Handle extrapolation
  if (auc.type == "AUCinf") {
    ret[length(ret)] <- "extrap_log"
  } else {
    # Extrapolation is zero, except for AUCinf
    ret[length(ret)] <- "zero"
  }
  ret
}

# AUCall adds only the triangle from Clast to the first BLQ sample after it.
# With no sample after Tlast, AUCall equals AUClast so an estimated interval
# end does not become a BLQ point to draw a triangle to.
resolve_aucall_type <- function(auc.type, tlast, time) {
  if (auc.type %in% "AUCall" && length(time) > 0L &&
      isTRUE(tlast >= max(time))) {
    "AUClast"
  } else {
    auc.type
  }
}

#' Choose the integration method of each piece of an interval of a profile
#'
#' An interval that starts or ends between two measurements cuts the segment
#' between them into pieces.  Each piece through Tlast (through the first
#' measurement after Tlast for AUCall) takes the method of the segment of the
#' whole profile that holds it, so the areas of the pieces add up to the area
#' of the segment.  For `method = "lin-log"`, a piece ending at or before the
#' Tmax of the interval is linear.  Pieces after that, and pieces of a segment
#' that starts at or contains a dose (where the profile is not continuous),
#' keep the method that [choose_interval_method()] gives for the interval
#' alone.
#'
#' @inheritParams choose_interval_method
#' @param conc,time The concentrations and times of the interval, including
#'   any estimated at its ends
#' @param profile_conc,profile_time The concentrations and times of the whole
#'   cleaned profile
#' @param time_dose The times of doses within the profile
#' @returns The methods, as from [choose_interval_method()]
#' @keywords Internal
#' @noRd
choose_interval_method_profile <- function(conc, time, tlast, method, auc.type,
                                           options, profile_conc, profile_time,
                                           time_dose = numeric()) {
  ret <-
    choose_interval_method(
      conc = conc, time = time, tlast = tlast,
      method = method, auc.type = auc.type, options = options
    )
  # Unchecked input may hold missing values or repeated or unsorted times,
  # which do not define segments.
  if (length(conc) < 2 || length(profile_conc) < 2 ||
      anyNA(profile_conc) || anyNA(profile_time) ||
      is.unsorted(profile_time, strictly = TRUE)) {
    return(ret)
  }
  profile_tlast <-
    pk.calc.tlast(conc = profile_conc, time = profile_time, check = FALSE)
  if (is.na(profile_tlast)) {
    return(ret)
  }
  # The Tmax of the interval decides which pieces are before Tmax, so the
  # profile's segments are all taken as after it.
  profile_method <-
    choose_interval_method(
      conc = profile_conc, time = profile_time, tlast = profile_tlast,
      method = method, auc.type = auc.type, options = options, tmax = -Inf
    )
  mapped_end <- profile_tlast
  if (auc.type %in% "AUCall" && any(profile_time > profile_tlast)) {
    mapped_end <- min(profile_time[profile_time > profile_tlast])
  }
  idx_1 <- seq_len(length(conc) - 1L)
  idx_2 <- idx_1 + 1L
  mask_mapped <-
    time[idx_1] >= min(profile_time) &
    time[idx_2] <= mapped_end &
    time[idx_2] > time[idx_1]
  segment <- findInterval(time[idx_1], profile_time)
  segment_dose <-
    findInterval(time_dose, profile_time)[time_dose >= min(profile_time)]
  mask_mapped <- mask_mapped & !(segment %in% segment_dose)
  ret[idx_1[mask_mapped]] <- profile_method[segment[mask_mapped]]
  if (method == "lin-log") {
    tmax <-
      pk.calc.tmax(conc = conc, time = time, options = options, check = FALSE)
    mask_pre_tmax <- mask_mapped & time[idx_2] <= tmax & ret[idx_1] %in% "log"
    ret[idx_1[mask_pre_tmax]] <- "linear"
  }
  ret
}

#' Support function for AUC integration
#'
#' @inheritParams choose_interval_method
#' @inheritParams pk.calc.auxc
#' @param clast The last concentration above the limit of quantification
#' @param interval_method The method for integrating each interval of `conc`
#' @param fun_args Named list of extra arguments passed to `fun_linear` and
#'   `fun_log`
#' @keywords Internal
auc_integrate <- function(conc, time, clast, tlast, lambda.z, interval_method,
                          fun_linear, fun_log, fun_inf, fun_args = list()) {
  assert_lambdaz(lambda.z = lambda.z)
  interval_method_within <- interval_method[-length(interval_method)]
  interval_method_extrap <- interval_method[length(interval_method)]
  idx_1 <- seq_len(max(0L, length(conc) - 1L))
  idx_1_linear <- idx_1[interval_method_within == "linear"]
  idx_1_log <- idx_1[interval_method_within == "log"]

  ret <-
    c(
      do.call(
        fun_linear,
        c(
          list(
            conc[idx_1_linear], conc[idx_1_linear + 1],
            time[idx_1_linear], time[idx_1_linear + 1]
          ),
          fun_args
        )
      ),
      do.call(
        fun_log,
        c(
          list(
            conc[idx_1_log], conc[idx_1_log + 1],
            time[idx_1_log], time[idx_1_log + 1]
          ),
          fun_args
        )
      )
    )

  if (interval_method_extrap %in% "extrap_log") {
    # Whether AUCinf,obs or AUCinf,pred is calculated depends on if clast,obs
    # or clast,pred is passed in.
    ret[length(ret)+1] <- fun_inf(clast, tlast, lambda.z)
  } else if (interval_method_extrap != "zero") {
    rlang::abort(sprintf("Invalid interval_method_extrap, please report a bug: %s", interval_method_extrap), class = "pknca_error_internal_invalid_interval_method_extrap")  # nocov
  }
  ret <- sum(ret)
  ret
}

# Choose per-segment methods (preserving whole-profile segment rules and using
# log steps on post-Tlast AUCinf extrapolations), set up the infinite tail when
# requested, shift times by `time_origin`, and integrate.
auxc_integrate_profile <- function(conc, time, tlast, tlast_profile, clast,
                                   lambda.z, method, auc.type, options,
                                   profile_conc, profile_time, fun_linear,
                                   fun_log, fun_inf, fun_args = list(),
                                   time_dose = numeric(), time_origin = 0,
                                   include_tail = TRUE,
                                   integrate_zero = FALSE) {
  interval_method <- choose_interval_method_profile(
    conc = conc, time = time, tlast = tlast, method = method,
    auc.type = auc.type, options = options, profile_conc = profile_conc,
    profile_time = profile_time, time_dose = time_dose
  )
  if (!include_tail) interval_method[length(interval_method)] <- "zero"
  use_inf <- auc.type %in% "AUCinf"
  if (use_inf && !is.na(tlast_profile) && length(conc) > 1L) {
    idx_extrap <- which(time[-1L] > tlast_profile)
    if (length(idx_extrap) > 0L) {
      # Post-Tlast extrapolated segments follow exponential decay (log step
      # whenever choose_interval_method() allows one).
      extrap_method <- choose_interval_method(
        conc = conc, time = time, tlast = tlast, method = "lin-log",
        auc.type = auc.type, options = options, tmax = -Inf
      )
      interval_method[idx_extrap] <- extrap_method[idx_extrap]
    }
  }
  if (integrate_zero && length(interval_method) > 1L) {
    idx <- seq_len(length(interval_method) - 1L)
    is_zero <-
      interval_method[idx] == "zero" & conc[idx] == 0 & conc[idx + 1L] == 0
    interval_method[idx[is_zero]] <- "linear"
  }
  if (include_tail && use_inf && isTRUE(tlast > tlast_profile)) {
    clast <- pk.calc.clast.obs(conc, time, check = FALSE)
  }
  auc_integrate(
    conc = conc, time = time - time_origin, clast = clast,
    tlast = tlast - time_origin,
    lambda.z = if (use_inf) lambda.z else NA_real_,
    interval_method = interval_method, fun_linear = fun_linear,
    fun_log = fun_log, fun_inf = fun_inf, fun_args = fun_args
  )
}
