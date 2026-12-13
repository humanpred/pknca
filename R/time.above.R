#' Determine time at or above a set value
#'
#' Interpolation is performed aligning with `PKNCA.options("auc.method")`, and
#' concentrations are cleaned with [clean.conc.blq()] (honoring the `conc.blq`
#' and `conc.na` options).  Extrapolation outside of the measured times is not
#' yet implemented.  The `method`, `conc.blq`, and `conc.na` settings may also
#' be passed directly via `...`.
#'
#' For `'lin up/log down'` and `'lin-log'`, if `clast` is above `conc_above`
#' and there are concentrations BLQ after that, linear down is used to
#' extrapolate to the BLQ concentration (equivalent to AUCall).  Logarithmic
#' crossing interpolation is used only when both endpoints of a segment are
#' strictly positive; otherwise linear interpolation is used.
#'
#' @inheritParams pk.calc.auxc
#' @param conc_above The concentration to be above
#' @param ... Extra arguments.  Currently used extra arguments are `method`,
#'   `conc.blq`, and `conc.na`.
#' @returns the time above the given concentration
#' @export
pk.calc.time_above <- function(conc, time,
                               conc_above,
                               ...,
                               options=list(),
                               check=TRUE) {
  arglist <- list(...)
  method <- PKNCA.choose.option(
    name = "auc.method",
    value = arglist[["method"]],
    options = options
  )
  if (missing(conc)) {
    rlang::abort("conc must be given", class = "pknca_error_time_above_missing_conc")
  }
  if (missing(time)) {
    rlang::abort("time must be given", class = "pknca_error_time_above_missing_time")
  }
  checkmate::assert_number(conc_above, na.ok = FALSE)
  if (check) {
    assert_conc_time(conc = conc, time = time)
    data <-
      clean.conc.blq(
        conc = conc,
        time = time,
        conc.blq = arglist[["conc.blq"]],
        conc.na = arglist[["conc.na"]],
        options = options,
        check = FALSE
      )
  } else {
    # Unchecked input is not cleaned, but a missing concentration cannot be
    # interpolated
    data <- data.frame(conc = conc, time = time)[!is.na(conc), , drop = FALSE]
  }
  if (nrow(data) < 2) {
    return(
      structure(
        NA_real_,
        exclude = "Too few measured concentrations to assess time.above"
      )
    )
  }
  if (!(method %in% c("linear", "lin up/log down", "lin-log"))) {
    # Should be caught by the method assignment above
    rlang::abort(
      sprintf("Invalid 'method', please report this as a bug: %s", method),
      class = "pknca_error_internal_invalid_time_above_method"
    ) # nocov
  }
  seg_method <-
    choose_interval_method(
      conc = data$conc,
      time = data$time,
      method = method,
      auc.type = "AUCall",
      options = options
    )[-nrow(data)]
  conc1 <- data$conc[-nrow(data)]
  conc2 <- data$conc[-1]
  dt <- data$time[-1] - data$time[-nrow(data)]
  conc_high <- pmax(conc1, conc2)
  conc_low <- pmin(conc1, conc2)
  mask_both <- conc_low >= conc_above
  mask_cross <- conc_high >= conc_above & conc_low < conc_above
  # Log crossing requires both endpoints positive; non-positive endpoints use
  # linear interpolation.
  idx_log <- mask_cross & seg_method == "log" & conc_low > 0
  idx_linear <- mask_cross & !idx_log
  time_log <-
    if (any(idx_log)) {
      sum(
        (log(conc_high[idx_log]) - log(conc_above)) /
          (log(conc_high[idx_log]) - log(conc_low[idx_log])) *
          dt[idx_log]
      )
    } else {
      0
    }
  time_linear <-
    if (any(idx_linear)) {
      sum(
        (conc_high[idx_linear] - conc_above) /
          (conc_high[idx_linear] - conc_low[idx_linear]) *
          dt[idx_linear]
      )
    } else {
      0
    }
  sum(dt[mask_both]) + time_log + time_linear
}

pknca_concept(pk.calc.time_above) <- "time_above_conc"
# Add the column to the interval specification
add.interval.col("time.above", historical_names = "time_above",
                 FUN="pk.calc.time_above",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Time above concentration",
                 desc="Time above a given concentration",
                 pptestcd_cdisc="TAT",
                 pptest_cdisc="Time Above Threshold",
                 formula="$T_{\\text{above}} = \\sum \\Delta t_{i: C_i \\geq C_{\\text{ref}}}$",
                 formula_note="Crossing times interpolated using the AUC method (linear or log-linear)")
PKNCA.set.summary(
  name="time.above",
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
