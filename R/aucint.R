#' Calculate AUXC (AUC or AUMC) over an interval with interpolation/extrapolation
#'
#' Calculates AUC or AUMC over a given interval, optionally interpolating or
#' extrapolating concentrations.
#'
#' @details
#' # Doses bound the profile
#'
#' When dose times are given, the concentrations used to extrapolate the
#' profile being integrated, if extrapolation is required, end at the first
#' dose at or after `end`:  a concentration measured after that dose is
#' affected by the dose and is neither integrated nor used for
#' interpolation/extrapolation into this interval.  Concentrations from before
#' the interval are used to estimate the concentration at `start`, and that
#' estimate does not interpolate across a dose either (see
#' [interp.extrap.conc.dose()]).
#'
#' Only `start` and `end` are estimated.  A dose within the interval is
#' integrated across using the concentrations measured on either side of it,
#' because the interval asks for the profiles on both sides of that dose to be
#' integrated together.  A sample measured at an IV bolus dose time that is
#' strictly above both the previous and next measured samples in the same
#' profile (or strictly above the next when there is no previous sample; BLQ
#' counts as 0 and missing values are skipped regardless of `conc.blq` and
#' `conc.na`) belongs only to
#' that bolus:  an interval ending at or before the bolus excludes it (so
#' `AUCall` and `AUCinf` extrapolate from the earlier dose's last sample), and
#' when the bolus falls inside the interval the interval is split at the bolus
#' so the piece before it is integrated as if the interval ended there.  A
#' sample at or below the previous sample (such as a falling metabolite, or a
#' smaller bolus after a larger earlier dose whose sample is higher) is kept as
#' predose.
#'
#' # The region after Tlast
#'
#' The region of the interval after the last measurable concentration is handled
#' the same way as the matching AUC parameter:
#'
#' \describe{
#'   \item{`AUClast`}{contributes zero.}
#'   \item{`AUCall`}{contributes the triangle from `clast` to the first
#'     below-the-limit-of-quantification measurement and zero after that.}
#'   \item{`AUCinf`}{is extrapolated with `lambda.z` (in other words, with the
#'     half-life), always using the logarithmic trapezoidal rule to align with
#'     the exponential decay that the half-life describes.  When `lambda.z` is
#'     not estimable and the interval is finite, `AUCall` is used instead.}
#' }
#'
#' When the interval ends at or before Tlast, no extrapolation happens and
#' `lambda.z` is not used at all, with one exception:  a concentration at `start`
#' that is estimated from the profile before a dose (the trough before the dose
#' that starts the interval, when it was not measured) is past the Tlast of that
#' profile, so `AUCinf` extrapolates it with `lambda.z` wherever the interval
#' ends.  The extrapolation that was used is reported in the method (`PPANMETH`)
#' column.
#'
#' # Finite interval end in interval specifications
#'
#' In an interval specification checked by [assert_intervals()] (via
#' [PKNCAdata()], [set_intervals()], or [pk.nca()]), interval AUC and AUMC
#' parameters (`aucint.*`, `aumcint.*`, `aucivint.*`, `aumcivint.*`) and
#' parameters derived from them cannot be requested on a row whose `end` is
#' `Inf` (`pknca_error_aucint_infinite_end`).  Use the matching non-interval
#' parameter (`auclast`, `aucall`, `aucinf.obs`, `aucinf.pred`, `auciv*`, and
#' so on) for an infinite interval, or give the interval a finite `end`.
#'
#' # Single measured concentration
#'
#' When only one measured concentration is present and no sample is at the dose
#' time (or `start` precedes that sample), `pk.calc.auxcint()` assumes
#' `conc.origin` (default `0`) at the dose time so the triangle from
#' `conc.origin` to the measured concentration is integrated (for example, a
#' concentration of 4 at 2 h over 0 to 24 h gives 4).  To exclude such
#' single-concentration results in an analysis, request `count.conc.measured`
#' and apply [exclude_nca_count_conc_measured()] with `min_count = 2`.  When a
#' boundary cannot be estimated from a single measured concentration (for
#' example, a concentration of 4 at 0 h over 0 to 24 h with a dose at 0 h),
#' `NA` is returned with the reason `"AUC cannot be calculated with only one
#' measured concentration"`.
#'
#' # The time origin of the AUMC
#'
#' The AUMC is weighted by the time since `start`, which is what `aumclast`
#' gives for the interval's own data in [pk.nca()] (where times are relative to
#' the start of the interval).  The AUC does not depend on the time origin.
#' [pk.calc.aumc()] weights by the times as given, so with an `interval` that
#' does not start at time 0 it differs from the AUMC over the same interval
#' here.
#'
#' @inheritParams pk.calc.auxc
#' @inheritParams assert_intervaltime_single
#' @inheritParams assert_lambdaz
#' @param clast,clast.obs,clast.pred The last concentration above the limit of
#'   quantification; this is used for AUCinf calculations. If provided as
#'   `clast.obs` (observed clast value, default), AUCinf is AUCinf,obs. If
#'   provided as `clast.pred`, AUCinf is AUCinf,pred.  If `clast` is not given,
#'   it is the observed Clast of the concentrations before the next dose after
#'   the interval, after `conc.blq` and `conc.na` are applied.
#' @param time.dose,route,duration.dose The time of doses, route of
#'   administration, and duration of dose used with interpolation and
#'   extrapolation of concentration data (see [interp.extrap.conc.dose()]).
#'   If `time.dose` is `NULL` or if every `time.dose` is `NA` (an analysis
#'   with no dosing data), [interp.extrap.conc()] is used instead and the
#'   calculation is not dose-aware.  If only some `time.dose` values are `NA`,
#'   the result is `NA` because that dose cannot be placed on the timeline.
#'   A `NULL` `route` or `duration.dose` gives the default (`"extravascular"`,
#'   `0`).
#' @param .clast_name The name of `clast` in an error message:  the argument
#'   as the calling function names it (such as `clast.obs`)
#' @param fun_linear,fun_log,fun_inf Integration functions for linear,
#'   logarithmic, and infinite extrapolation methods.
#' @param ... For `pk.calc.auxcint()`, only `conc.origin` (passed to
#'   [interp.extrap.conc()] or [interp.extrap.conc.dose()]) is accepted; any
#'   other argument (including unnamed or duplicate arguments) signals
#'   `pknca_error_unknown_argument`.  For the other functions documented here,
#'   arguments passed to `pk.calc.auxcint()` (including `conc.origin`); any
#'   argument not accepted by `pk.calc.auxcint()` signals
#'   `pknca_error_unknown_argument`.
#'
#' @return The AUXC for an interval of time as a number
#'
#' @family AUC calculations
#' @family AUMC calculations
#' @seealso [PKNCA.options()], [interp.extrap.conc.dose()]
#' @export
pk.calc.auxcint <- function(conc, time,
                            interval=NULL, start=NULL, end=NULL,
                            clast,
                            lambda.z=NA,
                            time.dose=NULL,
                            route="extravascular",
                            duration.dose=0,
                            auc.type=c("AUClast", "AUCinf", "AUCall"),
                            options=list(),
                            method=NULL,
                            conc.blq=NULL,
                            conc.na=NULL,
                            check=TRUE,
                            fun_linear,
                            fun_log,
                            fun_inf,
                            ...,
                            .clast_name = "clast") {
  # Check inputs
  call <- rlang::caller_env()
  dots <- assert_unknown_dots(NULL, ..., allowed = "conc.origin", call = call)
  if ("conc.origin" %in% names(dots)) {
    abort_check(
      checkmate::check_number(dots[["conc.origin"]], na.ok = TRUE),
      .var.name = "conc.origin",
      class = "pknca_error_conc_origin_invalid",
      call = call
    )
  }
  auc.type <- match.arg(auc.type)
  method <- PKNCA.choose.option(name="auc.method", value=method, options=options)
  assert_auc_check(check, call = call)
  if (is.null(route)) {
    route <- "extravascular"
  }
  if (is.null(duration.dose)) {
    duration.dose <- 0
  }
  dose_aware <- !is.null(time.dose) && !all(is.na(time.dose))
  if (!dose_aware) {
    # No dose time is known at all, which is what an analysis without dosing
    # data gives, so the calculation simply is not dose-aware.
    time.dose <- NULL
  } else if (anyNA(time.dose)) {
    # Dose-aware interpolation cannot place a dose at an unknown time, and the
    # unknown time must not become a point to interpolate to.
    rlang::warn("time.dose is NA", class = "pknca_warning_timedose_na")
    return(structure(NA_real_, exclude = "dose time is missing"))
  }
  if (check) {
    assert_conc_time(conc, time)
  }
  interval <- assert_intervaltime_single(interval = interval, start = start, end = end)
  win <- auxcint_clean_window(
    conc = conc, time = time, interval = interval,
    time.dose = time.dose, route = route, duration.dose = duration.dose,
    conc.blq = conc.blq, conc.na = conc.na, options = options,
    check = check, dose_aware = dose_aware
  )
  if (win$no_data_before_dose) {
    return(structure(
      NA_real_,
      exclude = "no concentration data before the dose after the interval"
    ))
  }
  data <- win$data
  post_bolus <- win$post_bolus
  time.dose <- win$time.dose
  route <- win$route
  duration.dose <- win$duration.dose
  if (
    dose_aware && is.null(attr(options, "pknca_post_bolus_times", exact = TRUE))
  ) {
    attr(options, "pknca_post_bolus_times") <- win$post_bolus_times
  }
  if (nrow(data) == 0L || all(is.na(data$conc))) {
    return(structure(NA_real_, exclude = "No data for AUC calculation"))
  }
  if (all(data$conc %in% c(0, NA))) {
    return(structure(0, exclude = "DO NOT EXCLUDE"))
  }
  clast_given <- !missing(clast)
  clast_val <- if (clast_given) clast else NA_real_
  if (auc.type %in% "AUCinf") {
    lambda.z <- assert_auc_lambdaz(lambda.z, call = call)
    if (clast_given) {
      clast_val <- assert_auc_clast(
        clast_val, clast_name = .clast_name, call = call
      )
    }
  }
  inner_pb <-
    sort(unique(data$time[
      post_bolus & data$time > interval[1L] & data$time < interval[2L]
    ]))
  bounds <- c(interval[1L], inner_pb, interval[2L])
  n_pieces <- length(bounds) - 1L
  pieces <- vector("list", n_pieces)
  for (k in seq_len(n_pieces)) {
    sub_int <- c(bounds[k], bounds[k + 1L])
    is_last <- k == n_pieces
    sub_data <- if (n_pieces == 1L) {
      data
    } else {
      keep_lo <- if (k == 1L) TRUE else data$time >= sub_int[1L]
      keep_hi <- if (is_last) {
        TRUE
      } else {
        data$time < sub_int[2L] | (data$time == sub_int[2L] & !post_bolus)
      }
      data[keep_lo & keep_hi, , drop = FALSE]
    }
    if (nrow(sub_data) == 0L || all(is.na(sub_data$conc))) {
      return(structure(NA_real_, exclude = "No data for AUC calculation"))
    }
    sub_doses <- if (is_last) {
      list(time.dose = time.dose, route = route, duration.dose = duration.dose)
    } else {
      auxcint_slice_dose_args(
        time.dose, route, duration.dose, time.dose <= sub_int[2L]
      )
    }
    pieces[[k]] <- auxcint_single(
      data = sub_data, interval = sub_int, time_origin = interval[1L],
      clast_given = is_last && clast_given, clast = clast_val,
      lambda.z = lambda.z, dose_aware = dose_aware,
      time.dose = sub_doses$time.dose, route = sub_doses$route,
      duration.dose = sub_doses$duration.dose, auc.type = auc.type,
      method = method, options = options, fun_linear = fun_linear,
      fun_log = fun_log, fun_inf = fun_inf, call = call,
      .clast_name = .clast_name, ...
    )
    if (n_pieces == 1L || is.na(pieces[[k]])) return(pieces[[k]])
  }
  ret <- sum(vapply(X = pieces, FUN = as.numeric, FUN.VALUE = 0))
  used_hl <- any(vapply(pieces, auxcint_piece_used_hl, FUN.VALUE = TRUE))
  any_extrap <- any(vapply(
    pieces, auxcint_piece_extrapolated, FUN.VALUE = TRUE
  ))
  auxcint_attach_attrs(ret, method, dose_aware, auc.type, used_hl, any_extrap)
}

auxcint_attach_attrs <- function(
  ret, method, dose_aware, auc.type, used_hl, extrapolates
) {
  extrap_method <-
    if (used_hl) {
      pknca_extrap_method_halflife
    } else if (!extrapolates) {
      "none"
    } else if (auc.type %in% "AUCinf") {
      "AUCall (half-life not estimable)"
    } else {
      auc.type
    }
  interp_txt <-
    if (dose_aware) "dose-aware" else "not dose-aware (no dosing data)"
  attr(ret, "method") <- c(
    paste0("AUC: ", method),
    paste0("Interpolation: ", interp_txt),
    paste0(pknca_extrap_method_prefix, extrap_method)
  )
  if (auc.type %in% "AUCinf" && !used_hl) {
    # Half-life did not enter the result, so its exclusions do not apply.
    attr(ret, "exclude") <- "DO NOT EXCLUDE"
  }
  ret
}

auxcint_slice_dose_args <- function(time.dose, route, duration.dose, mask) {
  n <- length(time.dose)
  list(
    time.dose = time.dose[mask],
    route = if (length(route) == n) route[mask] else route,
    duration.dose =
      if (length(duration.dose) == n) duration.dose[mask] else duration.dose
  )
}

auxcint_piece_used_hl <- function(piece) {
  hl_tag <- paste0(pknca_extrap_method_prefix, pknca_extrap_method_halflife)
  hl_tag %in% attr(piece, "method")
}

auxcint_piece_extrapolated <- function(piece) {
  m <- attr(piece, "method")
  !is.null(m) && !(paste0(pknca_extrap_method_prefix, "none") %in% m)
}

# Snap sample and dose times on direct entry, decide post-bolus samples on the
# measured profile, clean BLQ/NA on the full profile, and drop observations
# after the first dose at or after `end` (and a post-bolus sample at that
# dose): they belong to the later dose, and dropping them keeps Tlast on the
# profile being integrated.  Observations before `start` stay so
# interp.extrap.conc.dose() can estimate the start concentration; a non-post-
# bolus sample at a dose time counts as predose.
auxcint_clean_window <- function(
  conc, time, interval, time.dose, route, duration.dose,
  conc.blq = NULL, conc.na = NULL, options = list(),
  check = TRUE, dose_aware = TRUE
) {
  pb_times <- attr(options, "pknca_post_bolus_times", exact = TRUE)
  window_end <- Inf
  if (dose_aware) {
    blq_iv_bolus_times(time.dose, route, duration.dose)
    if (is.null(pb_times)) {
      time.dose <- snap_time(time.dose, interval)
      time <- snap_time(time, c(interval, time.dose))
    }
    dose_after <- time.dose[!is.na(time.dose) & time.dose >= interval[2L]]
    if (length(dose_after) > 0L) window_end <- min(dose_after)
    if (!any((time <= window_end) %in% TRUE)) {
      return(list(no_data_before_dose = TRUE))
    }
    pb_raw <- post_bolus_sample_mask(
      conc, time, time.dose, route, duration.dose,
      post_bolus_times = pb_times, snap = FALSE
    )
    pb_eff <- unique(time[pb_raw])
  } else {
    if (is.null(pb_times)) {
      time <- snap_time(time, interval)
    }
    pb_eff <- NULL
  }
  data <- if (check) {
    clean_conc_blq_by_profile(
      conc = conc, time = time,
      time.dose = if (dose_aware) time.dose else NULL,
      route = route, duration.dose = duration.dose,
      conc.blq = conc.blq, conc.na = conc.na, options = options,
      post_bolus_times = pb_eff
    )
  } else {
    clean_conc_blq_df(conc, time)
  }
  if (!dose_aware) {
    return(list(
      data = data, post_bolus = logical(nrow(data)),
      post_bolus_times = numeric(0), time.dose = NULL,
      route = route, duration.dose = duration.dose, no_data_before_dose = FALSE
    ))
  }
  pb <- if (length(pb_eff) == 0L) {
    logical(nrow(data))
  } else {
    data$time %in% pb_eff
  }
  mask_win <- data$time < window_end | (data$time == window_end & !pb)
  if (nrow(data) > 0L && !any(mask_win)) {
    return(list(no_data_before_dose = TRUE))
  }
  win_d <- auxcint_slice_dose_args(
    time.dose, route, duration.dose, time.dose <= window_end
  )
  list(
    data = if (all(mask_win)) data else data[mask_win, , drop = FALSE],
    post_bolus = pb[mask_win], post_bolus_times = pb_eff,
    time.dose = win_d$time.dose, route = win_d$route,
    duration.dose = win_d$duration.dose, no_data_before_dose = FALSE
  )
}

# Integrate one AUXC interval containing no inner post-bolus sample, weighting
# AUMC relative to `time_origin`.
auxcint_single <- function(
  data, interval, time_origin, clast_given, clast, lambda.z,
  dose_aware, time.dose, route, duration.dose, auc.type, method,
  options, fun_linear, fun_log, fun_inf, call, .clast_name, ...
) {
  if (!clast_given) {
    clast <- pk.calc.clast.obs(data$conc, data$time, check = FALSE)
  }
  # The piece before an inner post-bolus sample can be all BLQ even when the
  # full profile has positive concentrations after the bolus.
  if (all(data$conc %in% c(0, NA))) {
    return(structure(0, exclude = "DO NOT EXCLUDE"))
  }
  tlast <- pk.calc.tlast(conc = data$conc, time = data$time, check = FALSE)
  extrapolates <- is.infinite(interval[2L]) || interval[2L] > tlast
  auc_type_calc <- auc.type
  lambda_z_used <- FALSE
  lambda_z_used_start <- FALSE
  if (auc.type %in% "AUCinf") {
    if (!extrapolates) {
      auc_type_calc <- "AUClast"
    } else if (is.na(lambda.z)) {
      if (is.infinite(interval[2L])) {
        return(na_fallback_exclude("the half-life is NA"))
      }
      auc_type_calc <- "AUCall"
    } else {
      lambda_z_used <- TRUE
    }
  }
  if (auc_type_calc %in% "AUCinf") {
    # Drop post-tlast BLQ rows; AUCinf extrapolates from tlast with lambda.z.
    data <- data[data$time <= tlast, , drop = FALSE]
  }
  # No BLQ after tlast means no AUCall triangle, the same as AUClast.
  auc_type_calc <- resolve_aucall_type(auc_type_calc, tlast, data$time)
  missing_times <-
    if (is.infinite(interval[2L])) {
      setdiff(interval[1L], data$time)
    } else {
      setdiff(interval, data$time)
    }
  conc_clast <- NULL
  time_clast <- NULL
  if (auc_type_calc %in% "AUCinf") {
    clast_obs <- pk.calc.clast.obs(data$conc, data$time, check = FALSE)
    all_times <- c(data$time, missing_times)
    time_after_tlast <- all_times[all_times > tlast & all_times <= interval[2L]]
    if (is.na(clast)) {
      return(na_fallback_exclude("clast is NA"))
    } else if (clast != clast_obs && length(time_after_tlast) > 0L) {
      # With clast.pred, tlast appears twice: clast.obs ends the observed curve
      # and clast.pred starts the extrapolated segment.  Only add it when a
      # later point in the interval integrates from clast.pred (an infinite tail
      # is analytic and a trailing duplicate makes tlast ambiguous).
      conc_clast <- clast
      time_clast <- tlast
    }
  }
  extrap_times <- numeric()
  if (length(missing_times) > 0L) {
    if (!dose_aware) {
      missing_conc <-
        interp.extrap.conc(
          conc = data$conc, time = data$time, time.out = missing_times,
          method = method, auc.type = auc_type_calc, clast = clast,
          lambda.z = lambda.z, options = options, check = FALSE, ...
        )
    } else {
      missing_conc <-
        interp.extrap.conc.dose(
          conc = data$conc, time = data$time, time.out = missing_times,
          method = method, auc.type = auc_type_calc, clast = clast,
          lambda.z = lambda.z, options = options, check = FALSE,
          time.dose = time.dose, route.dose = route,
          duration.dose = duration.dose, out.after = FALSE, ...
        )
      mask_start <- missing_times == interval[1L]
      if (
        auc.type %in% "AUCinf" && !extrapolates && any(mask_start) &&
          !is.na(lambda.z)
      ) {
        # `start` may extrapolate past Tlast of the predose profile, so apply
        # half-life extrapolation even when `end <= tlast` (otherwise the start
        # concentration depends on `end`).  Any warnings were already given.
        conc_start <-
          suppressWarnings(
            interp.extrap.conc.dose(
              conc = data$conc, time = data$time, time.out = interval[1L],
              method = method, auc.type = "AUCinf", clast = clast,
              lambda.z = lambda.z, options = options, check = FALSE,
              time.dose = time.dose, route.dose = route,
              duration.dose = duration.dose, out.after = FALSE, ...
            )
          )
        same_start <- identical(
          as.numeric(conc_start), as.numeric(missing_conc[mask_start])
        )
        if (!same_start) {
          missing_conc[mask_start] <- conc_start
          lambda_z_used_start <- TRUE
        }
      }
    }
    new_data <- data.frame(
      conc = c(data$conc, conc_clast, missing_conc),
      time = c(data$time, time_clast, missing_times)
    )
    extrap_times <- missing_times[missing_times > tlast]
    new_data <- new_data[
      new_data$time >= interval[1L] & new_data$time <= interval[2L],
      ,
      drop = FALSE
    ]
    new_data <- new_data[order(new_data$time), , drop = FALSE]
    conc_interp <- new_data$conc
    time_interp <- new_data$time
    if (any(mask_na_conc <- is.na(conc_interp))) {
      missing_times <- time_interp[mask_na_conc]
      warning_message <-
        if (any(is.na(lambda.z))) {
          paste(
            "Some interpolated/extrapolated concentration values are missing",
            "(may be due to interpolating or extrapolating over a dose with lambda.z=NA).",
            "Time points with missing data are: ",
            paste(missing_times, collapse = ", ")
          )
        } else {
          paste(
            "Some interpolated/extrapolated concentration values are missing",
            "Time points with missing data are: ",
            paste(missing_times, collapse = ", ")
          )
        }
      rlang::warn(
        warning_message,
        class = "pknca_warning_missing_interpolated_concentrations"
      )
      exclude_msg <-
        if (nrow(data) == 1L) {
          "AUC cannot be calculated with only one measured concentration"
        } else {
          warning_message
        }
      return(structure(NA_real_, exclude = exclude_msg))
    }
  } else {
    mask_time <- data$time >= interval[1L] & data$time <= interval[2L]
    conc_interp <- data$conc[mask_time]
    time_interp <- data$time[mask_time]
  }
  all_zero_sub <-
    any(conc_interp %in% 0) && all(conc_interp %in% c(0, NA))
  if (all_zero_sub) {
    ret <- 0
  } else {
    tlast_integrate <-
      if (lambda_z_used) {
        max(time_interp)
      } else {
        pk.calc.tlast(conc = conc_interp, time = time_interp, check = FALSE)
      }
    interval_method <-
      choose_interval_method_profile(
        conc = conc_interp, time = time_interp, tlast = tlast_integrate,
        method = method, auc.type = auc_type_calc, options = options,
        profile_conc = data$conc, profile_time = data$time,
        time_dose = if (dose_aware) time.dose else numeric()
      )
    if (is.finite(interval[2L])) {
      interval_method[length(interval_method)] <- "zero"
    }
    if (
      lambda_z_used && length(extrap_times) > 0L && length(conc_interp) > 1L
    ) {
      # Extrapolated segments after tlast follow exponential decay (log step).
      extrap_method <-
        choose_interval_method(
          conc = conc_interp, time = time_interp, tlast = tlast_integrate,
          method = "lin-log", auc.type = auc_type_calc, options = options,
          tmax = -Inf
        )
      idx_extrap <- which(time_interp %in% extrap_times) - 1L
      idx_extrap <- idx_extrap[idx_extrap >= 1L]
      interval_method[idx_extrap] <- extrap_method[idx_extrap]
    }
    # An infinite interval starting after tlast tails from the start estimate.
    clast_tail <- clast
    tlast_tail <- tlast
    if (is.infinite(interval[2L]) && isTRUE(max(time_interp) > tlast)) {
      clast_tail <- conc_interp[length(conc_interp)]
      tlast_tail <- max(time_interp)
    }
    ret <- auc_integrate(
      conc = conc_interp, time = time_interp - time_origin,
      clast = clast_tail, tlast = tlast_tail - time_origin,
      lambda.z = if (lambda_z_used) lambda.z else NA_real_,
      interval_method = interval_method,
      fun_linear = fun_linear, fun_log = fun_log, fun_inf = fun_inf
    )
  }
  ret <- auxcint_attach_attrs(
    ret, method, dose_aware, auc.type,
    used_hl = lambda_z_used || lambda_z_used_start,
    extrapolates = extrapolates
  )
  if (all_zero_sub && isTRUE(ret == 0)) {
    attr(ret, "exclude") <- "DO NOT EXCLUDE"
  }
  ret
}

# How pk.calc.auxcint() names, in the method (PPANMETH) column, the way it
# handled the interval after Tlast.  pk.calc.auxciv.int() shares these constants
# when replacing the half-life entry with "none" for an IV bolus whose start
# concentration came from C0 rather than the half-life.
pknca_extrap_method_prefix <- "Extrapolation: "
pknca_extrap_method_halflife <- "half-life"

#' @describeIn pk.calc.auxcint Calculate AUC over an interval
#' @export
pk.calc.aucint <- function(conc, time, ..., options=list()) {
  pk.calc.auxcint(
    conc = conc, time = time, ...,
    options = options,
    fun_linear = aucintegrate_linear,
    fun_log = aucintegrate_log,
    fun_inf = aucintegrate_inf
  )
}

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUClast
#' @export
pk.calc.aucint.last <- function(conc, time, start=NULL, end=NULL, time.dose,
                                route="extravascular", duration.dose=0,
                                ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 options=options,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 ...,
                 auc.type="AUClast")
}

pknca_concept(pk.calc.aucint.last) <- "auc"
#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUCall
#' @export
pk.calc.aucint.all <- function(conc, time, start=NULL, end=NULL, time.dose,
                               route="extravascular", duration.dose=0,
                               ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 options=options,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 ...,
                 auc.type="AUCall")
}

pknca_concept(pk.calc.aucint.all) <- "auc"
#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUCinf.obs
#' @export
pk.calc.aucint.inf.obs <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.obs,
                                   route="extravascular", duration.dose=0,
                                   ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 lambda.z=lambda.z, clast=clast.obs, .clast_name = "clast.obs",
                 options=options, ...,
                 auc.type="AUCinf")
}

pknca_concept(pk.calc.aucint.inf.obs) <- "auc"
#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUCinf.pred
#' @export
pk.calc.aucint.inf.pred <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.pred,
                                    route="extravascular", duration.dose=0,
                                    ..., options=list()) {
  if (missing(time.dose)) {
    time.dose <- NULL
  }
  pk.calc.aucint(conc=conc, time=time,
                 start=start, end=end,
                 time.dose=time.dose,
                 route=route, duration.dose=duration.dose,
                 lambda.z=lambda.z, clast=clast.pred, .clast_name = "clast.pred",
                 options=options, ...,
                 auc.type="AUCinf")
}

pknca_concept(pk.calc.aucint.inf.pred) <- "auc"

add.interval.col("aucint.last", historical_names = "aucint.last.dose",
                 FUN="pk.calc.aucint.last",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUClast extrapolation)",
                 desc="AUC from T1 to T2 (zero extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 pptestcd_cdisc="AUCINT",
                 pptest_cdisc="AUC from T1 to T2",
                 formula="$AUC_{\\text{int,last}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries")

add.interval.col("aucint.all", historical_names = "aucint.all.dose",
                 FUN="pk.calc.aucint.all",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUCall extrapolation)",
                 desc="AUC from T1 to T2 (AUCall extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 pptestcd_cdisc="AUCINTA",
                 pptest_cdisc="AUCint (based on AUCall extrapolation)",
                 formula="$AUC_{\\text{int,all}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries")

add.interval.col("aucint.inf.obs", historical_names = "aucint.inf.obs.dose",
                 FUN="pk.calc.aucint.inf.obs",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUCinf,obs extrapolation)",
                 desc="AUC from T1 to T2 (AUCinf,obs extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.obs"),
                 # CDISC PKPARMCD has one code for "AUC from T1 to T2"
                 # regardless of the extrapolation basis used past Tlast;
                 # PPANMETH (set dynamically in pk.calc.auxcint()) records
                 # which basis a given row used.
                 pptestcd_cdisc="AUCINT",
                 pptest_cdisc="AUC from T1 to T2",
                 formula="$AUC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 tier = "common")

add.interval.col("aucint.inf.pred", historical_names = "aucint.inf.pred.dose",
                 FUN="pk.calc.aucint.inf.pred",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCint (based on AUCinf,pred extrapolation)",
                 desc="AUC from T1 to T2 (AUCinf,pred extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.pred"),
                 pptestcd_cdisc="AUCINTIP",
                 pptest_cdisc="AUCint (AUCinf,pred extrapolation)",
                 formula="$AUC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries")

#' @describeIn pk.calc.auxcint Calculate AUMC over an interval
#' @export
pk.calc.aumcint <- function(conc, time, ..., options=list()) {
  pk.calc.auxcint(
    conc = conc, time = time, ...,
    options = options,
    fun_linear = aumcintegrate_linear,
    fun_log = aumcintegrate_log,
    fun_inf = aumcintegrate_inf
  )
}

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMClast
#' @export
pk.calc.aumcint.last <- function(conc, time, start=NULL, end=NULL, time.dose,
                                 route="extravascular", duration.dose=0,
                                 ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  options=options,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  ...,
                  auc.type="AUClast")
}

pknca_concept(pk.calc.aumcint.last) <- "aumc"

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMCall
#' @export
pk.calc.aumcint.all <- function(conc, time, start=NULL, end=NULL, time.dose,
                                route="extravascular", duration.dose=0,
                                ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  options=options,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  ...,
                  auc.type="AUCall")
}

pknca_concept(pk.calc.aumcint.all) <- "aumc"

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMCinf.obs
#' @export
pk.calc.aumcint.inf.obs <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.obs,
                                    route="extravascular", duration.dose=0,
                                    ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  lambda.z=lambda.z, clast=clast.obs, .clast_name = "clast.obs",
                  options=options, ...,
                  auc.type="AUCinf")
}

pknca_concept(pk.calc.aumcint.inf.obs) <- "aumc"

#' @describeIn pk.calc.auxcint Interpolate or extrapolate concentrations for
#'   AUMCinf.pred
#' @export
pk.calc.aumcint.inf.pred <- function(conc, time, start=NULL, end=NULL, time.dose, lambda.z, clast.pred,
                                     route="extravascular", duration.dose=0,
                                     ..., options=list()) {
  if (missing(time.dose))
    time.dose <- NULL
  pk.calc.aumcint(conc=conc, time=time,
                  start=start, end=end,
                  time.dose=time.dose,
                  route=route, duration.dose=duration.dose,
                  lambda.z=lambda.z, clast=clast.pred, .clast_name = "clast.pred",
                  options=options, ...,
                  auc.type="AUCinf")
}

pknca_concept(pk.calc.aumcint.inf.pred) <- "aumc"


add.interval.col("aumcint.last", historical_names = "aumcint.last.dose",
                 FUN="pk.calc.aumcint.last",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMClast extrapolation)",
                 desc="AUMC from T1 to T2 (zero extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 formula="$AUMC_{\\text{int,last}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTL",
                 pptest_cdisc="AUMCint (AUMClast extrapolation)")

add.interval.col("aumcint.all", historical_names = "aumcint.all.dose",
                 FUN="pk.calc.aumcint.all",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMCall extrapolation)",
                 desc="AUMC from T1 to T2 (AUMCall extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 formula="$AUMC_{\\text{int,all}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTA",
                 pptest_cdisc="AUMCint (AUMCall extrapolation)")

add.interval.col("aumcint.inf.obs", historical_names = "aumcint.inf.obs.dose",
                 FUN="pk.calc.aumcint.inf.obs",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMCinf,obs extrapolation)",
                 desc="AUMC from T1 to T2 (AUMCinf,obs extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.obs"),
                 formula="$AUMC_{\\text{int,}\\infty\\text{,obs}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTS",
                 pptest_cdisc="AUMCint (AUMCinf,obs extrapolation)")

add.interval.col("aumcint.inf.pred", historical_names = "aumcint.inf.pred.dose",
                 FUN="pk.calc.aumcint.inf.pred",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCint (based on AUMCinf,pred extrapolation)",
                 desc="AUMC from T1 to T2 (AUMCinf,pred extrap)",
                 formalsmap=list(conc="conc.group", time="time.group", time.dose="time.dose.group",
                                 route="route.group", duration.dose="duration.dose.group"),
                 depends=c("lambda.z", "clast.pred"),
                 formula="$AUMC_{\\text{int,}\\infty\\text{,pred}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule with interpolation at interval boundaries",
                 pptestcd_cdisc="AUMCINTP",
                 pptest_cdisc="AUMCint (AUMCinf,pred extrapolation)")

PKNCA.set.summary(
  name= c(
    # AUC related
    "aucint.last", "aucint.all", "aucint.inf.obs", "aucint.inf.pred",

    # AUMC related
    "aumcint.last", "aumcint.all", "aumcint.inf.obs", "aumcint.inf.pred"
  ), 
  description="geometric mean and geometric coefficient of variation",
  point=business.geomean,
  spread=business.geocv
)
