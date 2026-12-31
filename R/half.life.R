#' Compute the half-life and associated parameters
#'
#' The terminal elimination half-life is estimated from the final points in the
#' concentration-time curve using semi-log regression (`log(conc)~time`, the
#' `"log-linear"` method) or Tobit regression (`"tobit"` method) with automated
#' selection of the points for calculation (unless `manually.selected.points` is
#' `TRUE`).
#'
#' See the "Half-Life Calculation" and "Half-Life Calculation with Tobit
#' Regression" vignettes for more details on the calculation methods.
#'
#' @details If `manually.selected.points` is `FALSE` (default), the
#' half-life is calculated by computing the best fit line for all points at or
#' after tmax (based on the value of `allow.tmax.in.half.life`).
#'
#' For `hl_method = "log-linear"`, the best half-life is chosen by the
#' following rules in order:
#'
#' \itemize{
#'  \item{At least `min.hl.points` and at most `max.hl.points` points included,
#'  the first of them no earlier than `min.hl.start.time`}
#'  \item{Within `adj.r.squared.factor` of the best adjusted r-squared over all
#'  candidate spans (including any with `lambda.z <= 0`), or within
#'  `r.squared.factor` of the best r-squared when `adj.r.squared.factor` is
#'  `NA`}
#'  \item{A `lambda.z` > 0}
#'  \item{The span with the most points included}
#' }
#'
#' For `hl_method = "tobit"`, BLQ observations are retained and treated as
#' left-censored.  The same selection order applies to candidate windows with at
#' least `min.hl.points` and at most `max.hl.points` above-LLOQ points and a
#' first point no earlier than `min.hl.start.time`:  windows with `NA`
#' `adj.tobit.residual` are excluded, then candidate windows within
#' `adj.tobit.residual.factor` (default 0, the exact minimum) of the
#' minimum `adj.tobit.residual * n ^ (-tobit_n_points_penalty)` over all
#' candidate windows (where `n` is `lambda.z.n.points`; default penalty 0 uses
#' `adj.tobit.residual` directly, and positive values favor larger windows) are
#' retained, then `lambda.z > 0` is required, and the largest surviving window
#' (most total points) is selected.
#'
#' If `manually.selected.points` is `TRUE`, the `conc` and `time` data are
#' used as-is without any form of point selection.  When
#' `TRUE`, `adj.r.squared.factor`, `r.squared.factor`,
#' `adj.tobit.residual.factor`, `tobit_n_points_penalty`, `min.hl.points`,
#' `max.hl.points`, `min.hl.start.time`, and `allow.tmax.in.half.life` are
#' ignored.  If the selected points give a half-life that is not positive,
#' `lambda.z` and every other value from the fit (such as `half.life`,
#' `span.ratio`, `clast.pred`, and the times and number of points used) are
#' `NA`, and the result is excluded with the reason.  If fewer than two
#' distinct times are available (for `hl_method = "tobit"`, fewer than two
#' distinct above-LLOQ times), no fit is attempted, every value from the fit is
#' `NA`, and the result is excluded with a too-few-points warning.  Points that all have the same
#' concentration are excluded for having no variability before this check, so
#' two points at one time with one concentration give that reason instead.
#'
#' When `time.dose` is given, no point at or before the end of the last dose
#' (`max(time.dose + duration.dose)`) may enter the half-life fit, because the
#' drug is still entering the body.  Automatic selection drops those points;
#' manual selection raises a `pknca_error_halflife_manual_before_end_of_dose`
#' error if any point that would enter the fit lies at or before that time.
#' Through [pk.nca()], `time.dose` and `duration.dose` are every dose of the
#' group that starts before the interval end, including a dose (such as an
#' infusion) that started before the interval and is still running at its
#' start.  `tmax` and `tlast`, when not supplied, are computed from the data before the
#' end-of-dose filter so that a direct call agrees with [pk.nca()].
#'
#' `conc` and `time` may carry `units`.  The time arguments (`tmax`, `tlast`,
#' `time.dose`, `duration.dose`, and `min.hl.start.time`) are converted to
#' `time`'s unit and `lloq` to `conc`'s unit; a plain number is taken to be in
#' that unit already, and a `units` value is an error when `time` (or `conc`)
#' has none.  The calculation uses plain numbers, so the returned data frame has
#' plain-numeric columns without `units`.
#'
#' @inheritParams assert_conc_time
#' @inheritParams choose_interval_method
#' @inheritParams PKNCA.choose.option
#' @inheritParams pk.nca.interval
#' @param tmax Time of maximum concentration (will be calculated and
#'   included in the return data frame if not given)
#' @param tlast Time of last concentration above the limit of
#'   quantification (will be calculated and included in the return data
#'   frame if not given)
#' @param lloq Lower limit of quantification.  A numeric scalar or a vector the
#'   same length as `conc` (an all-`NA` atomic value is also accepted).
#'   Required when `hl_method = "tobit"`; every non-`NA` value must be finite
#'   and greater than zero.  An observation with `NA` `lloq` and a measured
#'   concentration (`> 0`) is treated as above the LLOQ, whereas a zero or
#'   negative (BLQ) concentration with `NA` `lloq` cannot be censored and is
#'   left out of the Tobit fit with a `pknca_warning_tobit_lloq_na` warning.
#'   So with an entirely missing `lloq`, no observation is censored.
#' @param hl_method The method used to estimate the half-life: `"log-linear"`
#'   uses ordinary least-squares regression on log-transformed concentrations,
#'   and `"tobit"` uses maximum-likelihood Tobit regression that properly
#'   accounts for BLQ observations.  `NULL` (the default) uses the `hl_method`
#'   entry in `options` or [PKNCA.options()] (whose default is `"log-linear"`).
#' @param manually.selected.points Have the input points (`conc` and
#'   `time`) been manually selected?  The impact of setting this to
#'   `TRUE` is that no selection for the best points will be done.  When
#'   `TRUE`, this option causes the options of `adj.r.squared.factor`,
#'   `r.squared.factor`, `adj.tobit.residual.factor`,
#'   `tobit_n_points_penalty`, `min.hl.points`, `max.hl.points`,
#'   `min.hl.start.time`, and `allow.tmax.in.half.life` to be ignored.
#' @param min.hl.points The minimum number of points that must be
#'   included to calculate the half-life.  For `hl_method = "tobit"` this
#'   counts only above-LLOQ points, and a window also needs more than 2
#'   points at or before `tlast` for a defined `adj.tobit.residual`, without
#'   which it cannot be selected.
#' @param max.hl.points The maximum number of points that automatic point
#'   selection may use (`Inf`, the default, for no maximum).  Under automatic
#'   point selection, it must be more than `min.hl.points`.  For
#'   `hl_method = "tobit"` this counts only above-LLOQ points.
#' @param min.hl.start.time The earliest time at which automatic point
#'   selection may start the half-life:  points before it are not used.  It is
#'   on the scale of `time`, which within [pk.nca()] is the time since the start
#'   of the interval.  The default, 0, does not restrict the points.
#' @param adj.r.squared.factor The allowance in adjusted r-squared for
#'   adding another point (log-linear method only).  At most one of
#'   `adj.r.squared.factor` and `r.squared.factor` may be given as an argument
#'   (giving both is an error, `pknca_error_halflife_both_r_squared_factors`).
#'   Giving `adj.r.squared.factor` overrides `options` and [PKNCA.options()]
#'   and takes `r.squared.factor` out of use; setting it to `NA` selects points
#'   with `r.squared.factor` instead.  When neither argument is given, `options`
#'   and [PKNCA.options()] apply (if both appear in `options`, the later one
#'   wins).
#' @param r.squared.factor The allowance in r-squared for adding another point
#'   (log-linear method only).  At most one of `adj.r.squared.factor` and
#'   `r.squared.factor` may be given as an argument (giving both is an error,
#'   `pknca_error_halflife_both_r_squared_factors`).  Giving `r.squared.factor`
#'   overrides `options` and [PKNCA.options()] and takes `adj.r.squared.factor`
#'   out of use; setting it to `NA` (the option default) selects points with
#'   `adj.r.squared.factor` instead.  When neither argument is given, `options`
#'   and [PKNCA.options()] apply (if both appear in `options`, the later one
#'   wins).  Unlike the adjusted r-squared, the r-squared does not reward more
#'   points, so it generally selects fewer of them; with `min.hl.points = 2`
#'   the two-point fit has an r-squared of 1 and is therefore always selected.
#' @param adj.tobit.residual.factor The additive allowance on the Tobit
#'   window-selection criterion (log-concentration SD units) for adding another
#'   point (Tobit method only).  It is a single non-negative number; the
#'   option default, 0, selects only windows matching the exact minimum
#'   criterion.  See [PKNCA.options()].
#' @param tobit_n_points_penalty Non-negative exponent on the number of points
#'   (`n = lambda.z.n.points`) in the Tobit window-selection criterion
#'   `adj.tobit.residual * n ^ (-tobit_n_points_penalty)`.  Zero (the default)
#'   is neutral and positive values favor larger windows.  See
#'   [PKNCA.options()].
#' @param tobit_optim_control A list of control parameters passed to
#'   [stats::optim()] (method `"BFGS"`) for the Tobit fit; its entries replace
#'   the defaults `maxit = 500`, `reltol = 1e-14`, and a length-3 `parscale`.
#'   See [PKNCA.options()].
#' @inheritParams clean.conc.blq
#' @inheritParams pk.calc.tmax
#' @param allow.tmax.in.half.life Allow the concentration point for tmax
#'   to be included in the half-life slope calculation.
#' @return A data frame with one row.  Columns depend on `hl_method`:
#'
#'   Columns returned by both methods:
#'  \describe{
#'   \item{tmax}{Time of maximum observed concentration (only included
#'     if not given as an input)}
#'   \item{tlast}{Time of last observed concentration above the LOQ (only
#'     included if not given as an input)}
#'   \item{lambda.z}{elimination rate}
#'   \item{lambda.z.time.first}{first time for half-life calculation}
#'   \item{lambda.z.time.last}{last time for half-life calculation}
#'   \item{lambda.z.n.points}{number of points in half-life calculation
#'     (all points for Tobit, including BLQ)}
#'   \item{clast.pred}{Concentration at tlast as predicted by the half-life
#'     line}
#'   \item{half.life}{half-life}
#'   \item{span.ratio}{ratio of the above-LLOQ time span to the half-life
#'     (registered with `unit_type = "unitless"` because it is a ratio of two
#'     durations rather than a fraction of a whole, so converting `"fraction"`
#'     to `"%"` leaves it unchanged)}
#'  }
#'
#'   Additional columns for `hl_method = "log-linear"`:
#'  \describe{
#'   \item{r.squared}{coefficient of determination}
#'   \item{adj.r.squared}{adjusted coefficient of determination}
#'   \item{lambda.z.corrxy}{correlation between time and log-conc for the
#'     half-life points}
#'  }
#'
#'   Additional columns for `hl_method = "tobit"`:
#'  \describe{
#'   \item{lambda.z.n.points.blq}{number of BLQ points included in the fit}
#'   \item{tobit.residual}{estimated residual standard deviation from the
#'     Tobit fit (on the log-concentration scale); 0 when the above-LLOQ points
#'     lie exactly on a line and no BLQ point is predicted above its LLOQ,
#'     where the likelihood has its supremum as the standard deviation goes to
#'     0}
#'   \item{adj.tobit.residual}{adjusted Tobit residual standard deviation,
#'     `tobit.residual * sqrt((n - 1) / (n - 2))`, where `n` is the number of
#'     window points at or before `tlast` (or all points in the window when
#'     `tlast` is `NA`), and `NA` when `n <= 2`.  Because `tobit.residual` is a
#'     standard deviation while adjusted r-squared applies `(n - 1) / (n - 2)`
#'     to a variance ratio, the standard deviation takes the square root of that
#'     factor, penalizing smaller windows.}
#'  }
#' @references
#'
#' Gabrielsson J, Weiner D.  "Section 2.8.4 Strategies for estimation of
#' lambda-z."  Pharmacokinetic & Pharmacodynamic Data Analysis: Concepts
#' and Applications, 4th Edition.  Stockholm, Sweden: Swedish
#' Pharmaceutical Press, 2000.  167-9.
#' @family NCA parameter calculations
#' @family Half-life and elimination
#' @export
pk.calc.half.life <- function(conc, time, tmax, tlast,
                              time.dose=NULL,
                              duration.dose=0,
                              lloq=NULL,
                              hl_method=NULL,
                              manually.selected.points=FALSE,
                              options=list(),
                              min.hl.points=NULL,
                              max.hl.points=NULL,
                              min.hl.start.time=NULL,
                              adj.r.squared.factor=NULL,
                              r.squared.factor=NULL,
                              adj.tobit.residual.factor=NULL,
                              tobit_n_points_penalty=NULL,
                              tobit_optim_control=NULL,
                              conc.blq=NULL,
                              conc.na=NULL,
                              first.tmax=NULL,
                              allow.tmax.in.half.life=NULL,
                              check=TRUE) {
  hl_method <-
    PKNCA.choose.option(name="hl_method", value=hl_method, options=options)
  is_tobit <- hl_method == "tobit"

  # Evaluate manually.selected.points as a logical only when it is a valid
  # condition value; an invalid value is refused below after the
  # zero-variability early return.  `if ()` rather than isTRUE() so that every
  # value `if ()` accepts (such as 1 or "TRUE") counts as it does there.
  manual_selection <-
    is_condition_value(manually.selected.points) &&
      if (manually.selected.points) TRUE else FALSE

  # Resolve remaining options
  min.hl.points <-
    PKNCA.choose.option(name="min.hl.points", value=min.hl.points, options=options)
  max.hl.points <-
    PKNCA.choose.option(name="max.hl.points", value=max.hl.points, options=options)
  min.hl.start.time <-
    PKNCA.choose.option(name="min.hl.start.time", value=min.hl.start.time, options=options)
  if (!manual_selection) {
    assert_hl_points_order(
      min.hl.points = min.hl.points,
      max.hl.points = max.hl.points,
      class = "pknca_error_max_hl_points_not_above_min"
    )
  }
  has_explicit_clean <-
    !is.null(conc.blq) || !is.null(conc.na) || !is.null(first.tmax)
  conc.blq <-
    PKNCA.choose.option(name="conc.blq", value=conc.blq, options=options)
  conc.na <-
    PKNCA.choose.option(name="conc.na", value=conc.na, options=options)
  first.tmax <-
    PKNCA.choose.option(name="first.tmax", value=first.tmax, options=options)
  clean_options <-
    if (inherits(options, "pknca_options_merged") && !has_explicit_clean) {
      options
    } else {
      mark_pknca_options_merged(list(
        conc.blq = conc.blq,
        conc.na = conc.na,
        first.tmax = first.tmax
      ))
    }
  allow.tmax.in.half.life <-
    PKNCA.choose.option(name="allow.tmax.in.half.life", value=allow.tmax.in.half.life, options=options)
  if (!is_tobit) {
    factors <-
      resolve_r_squared_factors(
        adj.r.squared.factor = adj.r.squared.factor,
        r.squared.factor = r.squared.factor,
        options = options
      )
    # Points are selected on one r-squared or the other; the NA factor is the
    # one that is not in use.
    if (is.na(factors$adj.r.squared.factor)) {
      r_squared_name <- "r.squared"
      r_squared_label <- "r-squared"
      r_squared_factor <- factors$r.squared.factor
    } else {
      r_squared_name <- "adj.r.squared"
      r_squared_label <- "adjusted r-squared"
      r_squared_factor <- factors$adj.r.squared.factor
    }
  } else {
    adj.tobit.residual.factor <-
      PKNCA.choose.option(
        name = "adj.tobit.residual.factor",
        value = adj.tobit.residual.factor,
        options = options
      )
    tobit_n_points_penalty <-
      PKNCA.choose.option(name="tobit_n_points_penalty", value=tobit_n_points_penalty, options=options)
    tobit_optim_control <-
      PKNCA.choose.option(name="tobit_optim_control", value=tobit_optim_control, options=options)
    if (is.null(lloq)) {
      rlang::abort("lloq must be provided when hl_method is 'tobit'", class = "pknca_error_lloq_required_tobit")
    }
    lloq <-
      pknca_lloq_check_values(
        lloq,
        expected_length = length(conc),
        class_not_numeric = "pknca_error_lloq_not_numeric",
        class_length = "pknca_error_lloq_length",
        class_not_positive = "pknca_error_lloq_not_positive"
      )
  }

  # --- Data preparation ---
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  if (!missing(tmax)) {
    abort_invalid(
      !is.null(tmax) && length(tmax) != 1, "tmax", "Must have length 1",
      class = "pknca_error_tmax_invalid"
    )
    tmax <- units_as_numeric(tmax, reference = time, arg = "tmax", reference_arg = "time")
  }
  if (!missing(tlast)) {
    abort_invalid(
      !is.null(tlast) && length(tlast) != 1, "tlast", "Must have length 1",
      class = "pknca_error_tlast_invalid"
    )
    tlast <- units_as_numeric(tlast, reference = time, arg = "tlast", reference_arg = "time")
  }
  if (is_tobit) {
    lloq <- units_as_numeric(lloq, reference = conc, arg = "lloq", reference_arg = "conc")
  }
  time.dose <- units_as_numeric(time.dose, reference = time, arg = "time.dose", reference_arg = "time")
  duration.dose <-
    units_as_numeric(duration.dose, reference = time, arg = "duration.dose", reference_arg = "time")
  min.hl.start.time <-
    units_as_numeric(min.hl.start.time, reference = time, arg = "min.hl.start.time", reference_arg = "time")
  conc <- units_as_numeric(conc)
  time <- units_as_numeric(time)

  points <-
    hl_fit_points(
      conc = conc, time = time, lloq = lloq, is_tobit = is_tobit,
      time.dose = time.dose, duration.dose = duration.dose,
      manual_selection = manual_selection,
      check = check, options = clean_options,
      call = rlang::current_env()
    )
  data <- points$data_measured

  # Build return skeleton.  Column order must match existing behaviour for the
  # log-linear method (tests compare whole data frames including column order).
  if (!is_tobit) {
    ret <- data.frame(
      lambda.z            = NA_real_,
      r.squared           = NA_real_,
      adj.r.squared       = NA_real_,
      lambda.z.corrxy     = NA_real_,
      lambda.z.time.first = NA_real_,
      lambda.z.time.last  = NA_real_,
      lambda.z.n.points   = NA_integer_,
      clast.pred          = NA_real_,
      half.life           = NA_real_,
      span.ratio          = NA_real_
    )
  } else {
    ret <- data.frame(
      lambda.z              = NA_real_,
      lambda.z.time.first   = NA_real_,
      lambda.z.time.last    = NA_real_,
      lambda.z.n.points     = NA_integer_,
      lambda.z.n.points.blq = NA_integer_,
      clast.pred            = NA_real_,
      half.life             = NA_real_,
      span.ratio            = NA_real_,
      tobit.residual        = NA_real_,
      adj.tobit.residual    = NA_real_
    )
  }
  # The result when no fit is reported
  ret_template <- ret

  # tmax and tlast are derived from the standard (above-LOQ) data before the
  # end-of-dose filter so that a direct call agrees with pk.nca().
  if (missing(tmax)) {
    ret$tmax <- pk.calc.tmax(
      conc = data$conc,
      time = data$time,
      options = clean_options,
      check = FALSE
    )
  } else {
    ret$tmax <- tmax
  }
  if (missing(tlast)) {
    ret$tlast <- pk.calc.tlast(data$conc, data$time, check=FALSE)
  } else {
    ret$tlast <- tlast
  }

  data_tobit <- points$data_tobit
  data <- points$data

  # When all concentrations are the same (non-zero) value cannot compute half-life (#503)
  if (isTRUE(stats::sd(data$log_conc[is.finite(data$log_conc)], na.rm = TRUE) == 0)) {
    attr(ret, "exclude") <- "No point variability in concentrations for half-life calculation"
    # Drop tmax/tlast inputs before returning
    if (!missing(tmax)) ret$tmax <- NULL
    if (!missing(tlast)) ret$tlast <- NULL
    return(ret)
  }

  # Checked here, before either method uses it:  the return above does not use
  # it, so a value there still gives its result
  abort_invalid(
    !is_condition_value(manually.selected.points), "manually.selected.points",
    "Must be TRUE or FALSE (one value, not NA)",
    class = "pknca_error_manually_selected_points_invalid"
  )

  # ---- Log-linear method ----
  if (!is_tobit) {
    if (manually.selected.points) {
      attr(ret, "method") <- "Lambda z: Manual selection"
      if (nrow(data) == 0) {
        rlang::warn(
          "No data to manually fit for half-life (all concentrations may be 0 or excluded)",
          class = "pknca_warning_no_halflife_data"
        )
        ret <- structure(
          ret,
          exclude = "No data to manually fit for half-life (all concentrations may be 0 or excluded)"
        )
      } else {
        n_distinct_times <- length(unique(as.numeric(data$time)))
        if (n_distinct_times < 2) {
          attr(ret, "exclude") <-
            hl_too_few_points_exclusion(
              n = n_distinct_times,
              is_tobit = FALSE,
              manual = TRUE
            )
        } else {
          fit <- fit_half_life(data=data, tlast=ret$tlast)
          ret[, names(ret_template)] <- fit[names(ret_template)]
          if (ret$half.life <= 0) {
            ret[, names(ret_template)] <- ret_template
            attr(ret, "exclude") <- "Negative half-life estimated with manually-selected points"
          } else if (isTRUE(ret$lambda.z.n.points == 2)) {
            # Two points leave adj.r.squared undefined; signal its standard
            # warning once for the reported manual fit.
            adj.r.squared(ret$r.squared, ret$lambda.z.n.points)
          }
        }
      }
    } else {
      dfK <-
        filter_hl_candidates(
          data = data,
          tmax = ret$tmax,
          allow.tmax.in.half.life = allow.tmax.in.half.life,
          min.hl.start.time = min.hl.start.time
        )
      start_rows <-
        hl_candidate_start_rows(
          counted = rep(TRUE, nrow(dfK)),
          min.hl.points = min.hl.points,
          max.hl.points = max.hl.points
        )
      if (length(start_rows) > 0L) {
        ll_fits <- vector("list", length(start_rows))
        for (k in seq_along(start_rows)) {
          # The points go to the fit latest first; the regression's last digits
          # depend on that order.
          ll_fits[[k]] <-
            fit_half_life(
              data = dfK[nrow(dfK):start_rows[[k]], , drop = FALSE],
              tlast = ret$tlast
            )
        }
        # Binding the fits' lists at once is much faster than making each a
        # data.frame first
        all_ll <- as.data.frame(dplyr::bind_rows(ll_fits))
        # When min.hl.points == 2 and only 2 points are available, the sole span
        # has no adjusted r-squared (and no r-squared when the 2 concentrations
        # are equal), so it is judged on lambda.z > 0 alone:  every candidate
        # gets the same criterion value.
        ll_criterion <- r_squared_name
        if (min.hl.points == 2 && nrow(dfK) == 2) {
          ll_criterion <- "sole_span"
          all_ll$sole_span <- 1
        }
        chosen <-
          select_half_life_fit(
            candidates = all_ll,
            criterion = ll_criterion,
            direction = "maximize",
            tolerance = r_squared_factor
          )
        if (nrow(chosen) == 1L) {
          ret[, names(ret_template)] <- chosen[, names(ret_template)]
          if (isTRUE(ret$lambda.z.n.points == 2)) {
            rlang::warn("2 points used for half-life calculation", class = "pknca_warning_halflife_2points")
          }
        } else {
          # A well-fitting span with lambda.z <= 0 can anchor the r-squared
          # tolerance so that no span with lambda.z > 0 is within it.
          attr(ret, "exclude") <-
            sprintf(
              "No valid terminal phase: no span with lambda.z > 0 within the %s tolerance of the best fit",
              r_squared_label
            )
        }
      } else {
        attr(ret, "exclude") <-
          hl_too_few_points_exclusion(
            n = nrow(dfK),
            is_tobit = FALSE,
            manual = FALSE,
            min.hl.points = min.hl.points,
            min.hl.start.time = min.hl.start.time
          )
      }
    }

  # ---- Tobit method ----
  } else {
    if (manually.selected.points) {
      attr(ret, "method") <- "Lambda z: Manual selection"
      warn_tobit_blq_na_lloq(nrow(points$tobit_dropped))
      # Use data_tobit as-is (all non-NA points, no tmax filter applied again)
      if (nrow(data_tobit) == 0) {
        rlang::warn(
          "No data to manually fit for half-life (all concentrations may be 0 or excluded)",
          class = "pknca_warning_no_halflife_data_tobit"
        )
        ret <- structure(
          ret,
          exclude = "No data to manually fit for half-life (all concentrations may be 0 or excluded)"
        )
      } else {
        n_distinct_times <-
          length(unique(as.numeric(data_tobit$time[!data_tobit$mask_blq])))
        if (n_distinct_times < 2) {
          attr(ret, "exclude") <-
            hl_too_few_points_exclusion(
              n = n_distinct_times,
              is_tobit = TRUE,
              manual = TRUE
            )
        } else {
          fit <- fit_half_life_tobit(
            data = data_tobit,
            tlast = ret$tlast,
            optim_control = tobit_optim_control
          )
          # Only update if all fit columns are present
          common_cols <- intersect(names(ret_template), names(fit))
          ret[, common_cols] <- fit[, common_cols]
          if (!is.na(ret$half.life) && ret$half.life <= 0) {
            ret[, names(ret_template)] <- ret_template
            attr(ret, "exclude") <- "Negative half-life estimated with manually-selected points"
          }
        }
      }
    } else {
      dfK_all <-
        filter_hl_candidates(
          data = data_tobit,
          tmax = ret$tmax,
          allow.tmax.in.half.life = allow.tmax.in.half.life,
          min.hl.start.time = min.hl.start.time
        )
      dropped_candidates <-
        filter_hl_candidates(
          data = points$tobit_dropped,
          tmax = ret$tmax,
          allow.tmax.in.half.life = allow.tmax.in.half.life,
          min.hl.start.time = min.hl.start.time
        )
      warn_tobit_blq_na_lloq(nrow(dropped_candidates))

      start_rows <-
        hl_candidate_start_rows(
          counted = !dfK_all$mask_blq,
          min.hl.points = min.hl.points,
          max.hl.points = max.hl.points
        )
      if (length(start_rows) > 0L) {
        tobit_fits <- vector("list", length(start_rows))
        noconv_codes <- integer(0)
        for (k in seq_along(start_rows)) {
          fit_k <- fit_half_life_tobit(
            data = dfK_all[start_rows[[k]]:nrow(dfK_all), , drop = FALSE],
            tlast = ret$tlast,
            optim_control = tobit_optim_control,
            warn_degenerate = FALSE,
            warn_convergence = FALSE
          )
          noconv_code <- attr(fit_k, "tobit_no_convergence", exact = TRUE)
          if (!is.null(noconv_code)) {
            noconv_codes <- c(noconv_codes, as.integer(noconv_code))
          }
          tobit_fits[[k]] <- fit_k
        }
        all_tobit <- do.call(rbind, tobit_fits)

        # Selection criterion: adj.tobit.residual * n_points ^ (-penalty)
        all_tobit$selection_criterion <-
          all_tobit$adj.tobit.residual *
          (all_tobit$lambda.z.n.points ^ (-tobit_n_points_penalty))
        chosen <-
          select_half_life_fit(
            candidates = all_tobit,
            criterion = "selection_criterion",
            direction = "minimize",
            tolerance = adj.tobit.residual.factor
          )
        if (nrow(chosen) == 1L) {
          common_cols <- intersect(names(ret_template), names(chosen))
          ret[, common_cols] <- chosen[, common_cols]
        } else {
          if (length(noconv_codes) > 0L) {
            warn_tobit_no_convergence(noconv_codes)
          }
          if (all(is.na(all_tobit$selection_criterion)) &&
              any(!is.na(all_tobit$lambda.z) & all_tobit$lambda.z > 0)) {
            # Positive lambda.z spans exist, but every candidate has NA
            # adj.tobit.residual
            attr(ret, "exclude") <- paste0(
              "No valid terminal phase: ",
              "no Tobit span with a defined adj.tobit.residual"
            )
          } else {
            attr(ret, "exclude") <- paste0(
              "No valid terminal phase: ",
              "no span with lambda.z > 0 within the ",
              "adjusted Tobit residual tolerance of the best fit"
            )
          }
        }
      } else {
        attr(ret, "exclude") <-
          hl_too_few_points_exclusion(
            n = sum(!dfK_all$mask_blq),
            is_tobit = TRUE,
            manual = FALSE,
            min.hl.points = min.hl.points,
            min.hl.start.time = min.hl.start.time
          )
      }
    }
  }

  # Drop the inputs of tmax and tlast, if given.
  if (!missing(tmax)) ret$tmax <- NULL
  if (!missing(tlast)) ret$tlast <- NULL
  ret
}

pknca_concept(pk.calc.half.life) <- "half_life"

# Filter candidate half-life observations to those at/after tmax and
# min.hl.start.time, sorted ascending by time.  Shared between log-linear and
# Tobit automatic selection.
filter_hl_candidates <- function(data, tmax, allow.tmax.in.half.life, min.hl.start.time) {
  time_num <- as.numeric(data$time)
  tmax_num <- as.numeric(tmax)
  min_start <- as.numeric(min.hl.start.time)
  # Snap separately against tmax and min.hl.start.time so an exact match on
  # tmax (such as (24 + 0.2) - 24) does not block snapping to min.hl.start.time.
  time_tmax <- snap_time(time_num, tmax_num)
  # A missing Tmax leaves no point after it (`%in% TRUE`), so too few points.
  keep <-
    if (allow.tmax.in.half.life) {
      (time_tmax >= tmax_num) %in% TRUE
    } else {
      (time_tmax > tmax_num) %in% TRUE
    }
  # Every candidate span ends at the last point, so a span that may not start
  # before min.hl.start.time cannot include any point before it (0 does not
  # restrict the span, even for negative times).
  if (min_start > 0) {
    time_min <- snap_time(time_num, min_start)
    keep <- keep & ((time_min >= min_start) %in% TRUE)
  }
  out <- data[keep, , drop = FALSE]
  out[order(as.numeric(out$time)), , drop = FALSE]
}

# Enumerate starting row indices for trailing half-life candidate windows in
# time-ascending data; each window runs from `start_row` through `nrow(data)`.
#
# Shared across methods: both log-linear and Tobit enumerate every trailing
# window whose count of qualifying points lies in [min.hl.points, max.hl.points].
# Where the two methods differ: log-linear drops BLQ rows before candidate
# selection, so every row qualifies (`counted = rep(TRUE, nrow(dfK))`) and each
# start row corresponds to a trailing span of k points; Tobit keeps BLQ rows as
# left-censored observations, so only above-LLOQ rows (`counted = !mask_blq`)
# count toward min.hl.points and max.hl.points, and windows may start at a BLQ
# row preceding the earliest counted observation.
hl_candidate_start_rows <- function(counted, min.hl.points, max.hl.points) {
  checkmate::assert_logical(counted, any.missing = FALSE)
  checkmate::assert_number(min.hl.points, lower = 1, finite = TRUE)
  checkmate::assert_number(max.hl.points, lower = min.hl.points)
  counted_idx <- which(counted)
  n_counted <- length(counted_idx)
  if (n_counted < min.hl.points) {
    return(integer(0))
  }
  max_start_row <- counted_idx[[n_counted - min.hl.points + 1L]]
  min_start_row <-
    if (n_counted > max.hl.points) {
      counted_idx[[n_counted - max.hl.points]] + 1L
    } else {
      1L
    }
  seq.int(min_start_row, max_start_row)
}

# Select the best half-life candidate fit using one rule for both log-linear
# and Tobit regression:
#   1. drop candidates whose criterion is NA or non-finite, then keep the best
#      and those strictly within `tolerance` of it over all remaining
#      candidates (including any with lambda.z <= 0);
#   2. require lambda.z > 0;
#   3. prefer the candidate with the most points (`lambda.z.n.points`).
# Returns a 1-row data.frame with the chosen candidate, or a 0-row data.frame
# when no candidate survives.
select_half_life_fit <- function(candidates,
                                 criterion,
                                 direction = c("maximize", "minimize"),
                                 tolerance = 0) {
  checkmate::assert_data_frame(candidates)
  checkmate::assert_string(criterion, min.chars = 1)
  direction <- match.arg(direction)
  checkmate::assert_number(tolerance, lower = 0, finite = TRUE)
  checkmate::assert_names(
    names(candidates),
    must.include = c(criterion, "lambda.z", "lambda.z.n.points")
  )
  if (nrow(candidates) == 0L) {
    return(candidates[0, , drop = FALSE])
  }

  crit <- candidates[[criterion]]
  has_crit <- is.finite(crit)
  if (!any(has_crit)) {
    return(candidates[0, , drop = FALSE])
  }

  # Strictly within the tolerance, as the log-linear selection always was; the
  # best candidate itself is always kept, so a tolerance of 0 keeps the best.
  within_tol <-
    if (direction == "maximize") {
      best <- max(crit[has_crit])
      has_crit & (crit > best - tolerance | crit == best)
    } else {
      best <- min(crit[has_crit])
      has_crit & (crit < best + tolerance | crit == best)
    }

  mask <- within_tol & !is.na(candidates$lambda.z) & (candidates$lambda.z > 0)
  if (!any(mask)) {
    return(candidates[0, , drop = FALSE])
  }

  # pk.calc.half.life() never gives two candidates the same number of points
  # (trailing spans and windows with distinct starts); the tie-breaks after the
  # point count make a direct call with tied counts return one row.
  if (sum(mask) > 1L) {
    n_points <- candidates$lambda.z.n.points
    if (any(!is.na(n_points[mask]))) {
      max_points <- max(n_points[mask], na.rm = TRUE)
      mask <- mask & !is.na(n_points) & (n_points == max_points)
    }
    if (sum(mask) > 1L) {
      best_remaining <-
        if (direction == "maximize") max(crit[mask]) else min(crit[mask])
      mask <- mask & (crit == best_remaining)
    }
    if (sum(mask) > 1L) {
      chosen_idx <- which(mask)[[1L]]
      mask <- seq_len(nrow(candidates)) == chosen_idx
    }
  }

  candidates[mask, , drop = FALSE]
}

# Signal one classed warning when candidate BLQ observations without an LLOQ
# are left out of the Tobit half-life fit.
warn_tobit_blq_na_lloq <- function(n_drop, call = rlang::caller_env()) {
  if (n_drop > 0L) {
    rlang::warn(
      sprintf(
        "Leaving %d BLQ %s without an LLOQ out of the Tobit half-life fit",
        n_drop,
        ngettext(n_drop, "observation", "observations")
      ),
      class = "pknca_warning_tobit_lloq_na",
      call = call
    )
  }
  invisible(NULL)
}

# Exclude points at or before the latest end of any dose
# (max(time.dose + duration.dose)), because the drug is still entering the body.
# Through pk.nca(), time.dose and duration.dose cover every dose of the group
# that starts before the interval end (including an infusion that started before
# the interval start and is still running at it), shifted to the interval's time
# scale.  This filter is the only way the dosing route enters the half-life
# calculation (there is no route argument, and allow.tmax.in.half.life stays
# route-independent):
#   - extravascular dosing: duration.dose is 0, so the boundary is the latest
#     dose time before the interval end;
#   - IV bolus: duration.dose is 0, so the boundary is the latest dose time
#     before the interval end;
#   - IV infusion: duration.dose > 0, so the boundary is the latest infusion end
#     (max(time.dose + duration.dose)) among doses starting before the interval
#     end.
# Under manual selection, supplying a point at or before that time is an error
# rather than silently dropping it.
filter_hl_after_dose <- function(data, time.dose, duration.dose,
                                 manually.selected.points = FALSE,
                                 time_all = NULL,
                                 call = rlang::caller_env()) {
  if (is.null(time.dose)) {
    return(data)
  }
  duration_dose <- as.numeric(duration.dose)
  # A dose with an unknown duration still ends no earlier than its start.
  end_dose <-
    as.numeric(time.dose) + ifelse(is.na(duration_dose), 0, duration_dose)
  if (!any(!is.na(end_dose))) {
    return(data)
  }
  last_end_dose <- max(end_dose, na.rm = TRUE)
  time_num <- as.numeric(data$time)
  all_num <- if (is.null(time_all)) time_num else as.numeric(time_all)
  # Snap for direct calls (such as (0.1 + 0.2) - 0.1 against 0.2) without
  # equating two distinct samples.
  time_cmp <- snap_time(time_num, last_end_dose, all_x = all_num)
  before_end <- (time_cmp <= last_end_dose) %in% TRUE
  if (manually.selected.points && any(before_end)) {
    bad_times <- data$time[before_end]
    rlang::abort(
      sprintf(
        paste0(
          "Manually selected half-life %s %s cannot be at or before ",
          "the end of the last dose (%s)"
        ),
        ngettext(length(bad_times), "point at time", "points at times"),
        paste(bad_times, collapse = ", "),
        last_end_dose
      ),
      class = "pknca_error_halflife_manual_before_end_of_dose",
      call = call
    )
  }
  data[!before_end, , drop = FALSE]
}

# Resolve the log-linear r-squared selection factors for pk.calc.half.life():
# - At most one of adj.r.squared.factor and r.squared.factor may be given as a
#   non-NULL formal argument; giving both is an error.
# - A single non-NA formal overrides options and PKNCA.options(), taking the
#   other factor out of use (NA).  A single formal equal to NA disables that
#   factor and hands selection to the other factor (keeping any tolerance
#   resolved from options or PKNCA.options(), or falling back to the default).
# - With neither formal given, options apply on top of PKNCA.options() in the
#   order of names(options), so the later factor wins.
resolve_r_squared_factors <- function(adj.r.squared.factor = NULL,
                                      r.squared.factor = NULL,
                                      options = list(),
                                      call = rlang::caller_env()) {
  has_adj <- !is.null(adj.r.squared.factor)
  has_r2 <- !is.null(r.squared.factor)
  if (has_adj && has_r2) {
    rlang::abort(
      "Give at most one of adj.r.squared.factor and r.squared.factor, not both",
      class = "pknca_error_halflife_both_r_squared_factors",
      call = call
    )
  }
  # options are checked even when a given factor overrides them, so an invalid
  # value there is an error rather than silently ignored.
  from_options <- apply_r_squared_factor_options(options = options)
  if (has_adj || has_r2) {
    given_name <- if (has_adj) "adj.r.squared.factor" else "r.squared.factor"
    given_val <- if (has_adj) adj.r.squared.factor else r.squared.factor
    checked_val <- PKNCA.options(name = given_name, value = given_val, check = TRUE)
    if (!is.na(checked_val)) {
      factors <- list(adj.r.squared.factor = NA_real_, r.squared.factor = NA_real_)
      factors[[given_name]] <- checked_val
      return(pair_r_squared_factors(factors, given_name))
    }
    factors <- from_options
    factors[[given_name]] <- NA_real_
    return(pair_r_squared_factors(factors, given_name))
  }
  from_options
}

# Says why points are missing from a too-few-points message when
# min.hl.start.time removed some
hl_start_time_note <- function(min.hl.start.time) {
  if (min.hl.start.time > 0) {
    sprintf(" at or after min.hl.start.time=%g", min.hl.start.time)
  } else {
    ""
  }
}

# The points a half-life fit chooses its window from.  For the log-linear
# method these are the concentrations above zero after the BLQ and
# missing-value rules (`check = TRUE`); for Tobit, every observation with a
# concentration and a time, with its LLOQ (a concentration at or below zero is
# censored, and a BLQ observation without an LLOQ is dropped into
# `tobit_dropped` because it cannot be left-censored).  Neither keeps a point
# at or before the end of the last dose, because the drug is still entering
# the body.  `idx` is each point's position in `conc`, and `data_measured` is
# the log-linear set before the end-of-dose filter, from which tmax and tlast
# are found.  `call` is the function an error is reported from.
hl_fit_points <- function(conc, time, lloq, is_tobit, time.dose, duration.dose,
                          manual_selection, check, options = list(),
                          call = rlang::caller_env()) {
  idx <- seq_along(conc)
  if (check) {
    data <-
      clean.conc.blq(
        conc = conc,
        time = time,
        idx = idx,
        options = options,
        check = FALSE
      )
  } else {
    data <- data.frame(conc = conc, time = time, idx = idx)
  }
  # as.numeric() handles units objects
  data <- data[!is.na(data$conc) & !is.na(data$time) & as.numeric(data$conc) > 0, , drop = FALSE]
  data$log_conc <- log(data$conc)
  data_measured <- data

  data_tobit <- NULL
  tobit_dropped <- NULL
  if (is_tobit) {
    lloq_vec <- if (length(lloq) == 1) rep(as.numeric(lloq), length(conc)) else as.numeric(lloq)
    keep_tobit <- !is.na(conc) & !is.na(time)
    data_tobit <- data.frame(
      conc = as.numeric(conc)[keep_tobit],
      time = as.numeric(time)[keep_tobit],
      lloq = lloq_vec[keep_tobit],
      idx = idx[keep_tobit]
    )
    # Measured concentrations (> 0) with NA lloq are treated as above the LLOQ;
    # BLQ observations (<= 0) with NA lloq cannot be censored and are dropped
    # after the end-of-dose check.
    data_tobit$mask_blq <- !is.na(data_tobit$lloq) & data_tobit$conc < data_tobit$lloq
    data_tobit$log_lloq <- log(data_tobit$lloq)
    # -Inf for a concentration at or below zero; mask_blq governs usage
    data_tobit$log_conc <- log(pmax(data_tobit$conc, 0))
    data_tobit <-
      filter_hl_after_dose(
        data = data_tobit,
        time.dose = time.dose,
        duration.dose = duration.dose,
        manually.selected.points = manual_selection,
        time_all = time,
        call = call
      )
    blq_na_lloq <- is.na(data_tobit$lloq) & data_tobit$conc <= 0
    tobit_dropped <- data_tobit[blq_na_lloq, , drop = FALSE]
    data_tobit <- data_tobit[!blq_na_lloq, , drop = FALSE]
  }
  data <-
    filter_hl_after_dose(
      data = data,
      time.dose = time.dose,
      duration.dose = duration.dose,
      manually.selected.points = !is_tobit && manual_selection,
      time_all = time,
      call = call
    )
  list(
    data_measured = data_measured,
    data = data,
    data_tobit = data_tobit,
    tobit_dropped = tobit_dropped
  )
}

# Which observations a half-life calculation receives:  with include_half.life
# only the included points, which the fit then uses as given (`manual`);
# otherwise every point but those with exclude_half.life.
hl_manual_selection <- function(include_half.life, exclude_half.life, n) {
  uses_include <- !is.null(include_half.life) && !all(is.na(include_half.life))
  uses_exclude <- !is.null(exclude_half.life) && !all(is.na(exclude_half.life))
  if (uses_include) {
    list(keep = include_half.life %in% TRUE, manual = TRUE)
  } else if (uses_exclude) {
    list(keep = !(exclude_half.life %in% TRUE), manual = FALSE)
  } else {
    list(keep = rep(TRUE, n), manual = FALSE)
  }
}

# The too-few-points exclusion text for pk.calc.half.life(), given with its
# classed warning.  Manual selection ignores min.hl.points and
# min.hl.start.time and requires at least two distinct times (above LLOQ for
# Tobit); automatic selection reports min.hl.points.
hl_too_few_points_exclusion <- function(n, is_tobit = FALSE, manual = FALSE,
                                        min.hl.points = NULL, min.hl.start.time = 0) {
  if (!manual) {
    checkmate::assert_number(min.hl.points)
  }
  stem <-
    if (is_tobit) {
      "Too few above-LLOQ points for Tobit half-life"
    } else {
      "Too few points for half-life calculation"
    }
  detail <-
    if (manual) {
      sprintf(
        "only %g distinct %s; at least 2 required",
        n, ngettext(n, "time", "times")
      )
    } else if (is_tobit) {
      sprintf(
        "min.hl.points=%g with only %g above-LLOQ points%s",
        min.hl.points, n, hl_start_time_note(min.hl.start.time)
      )
    } else {
      sprintf(
        "min.hl.points=%g with only %g points%s",
        min.hl.points, n, hl_start_time_note(min.hl.start.time)
      )
    }
  msg <- sprintf("%s (%s)", stem, detail)
  warn_class <-
    if (is_tobit) {
      "pknca_warning_halflife_too_few_points_tobit"
    } else {
      "pknca_warning_halflife_too_few_points"
    }
  rlang::warn(msg, class = warn_class)
  msg
}

#' Perform the half-life fit given the data.  The function simply fits
#' the data without any validation.  No selection of points or any other
#' components are done.
#'
#' @param data The data to fit.  Must have two columns named "log_conc"
#'   and "time"
#' @param tlast The time of last observed concentration above the limit
#'   of quantification.
#' @return A named list with one value each for "r.squared", "adj.r.squared",
#'   "lambda.z.corrxy", "lambda.z", "clast.pred", "lambda.z.time.first",
#'   "lambda.z.time.last", "lambda.z.n.points", "half.life", and "span.ratio".
#'   [pk.calc.half.life()] fits one candidate per span of terminal points and
#'   builds a data.frame from the candidate it selects.
#' @seealso [pk.calc.half.life()]
fit_half_life <- function(data, tlast) {
  fit <- stats::.lm.fit(x=cbind(1, data$time), y=data$log_conc)

  # as.numeric is so that it works for units objects
  n <- nrow(data)
  r_squared <- 1 - as.numeric(sum(fit$residuals^2))/as.numeric(sum((data$log_conc - mean(data$log_conc))^2))
  clast_pred <- exp(sum(fit$coefficients*c(1, as.numeric(tlast))))
  lambda_z <- -fit$coefficients[2]
  half_life <- log(2)/lambda_z
  # Adjusted r-squared is undefined for n <= 2; pk.calc.half.life() warns
  # once if a two-point fit is reported (pknca_warning_halflife_2points for
  # automatic selection, pknca_warning_adjr2_2points for manual selection).
  adj_r_squared <- if (n > 2L) adj.r.squared(r_squared, n) else NA_real_
  # Correlation is undefined when time or log-concentration is constant.
  lambda_z_corrxy <-
    if (n > 1L &&
        isTRUE(stats::sd(as.numeric(data$time)) > 0) &&
        isTRUE(stats::sd(as.numeric(data$log_conc)) > 0)) {
      stats::cor(data$time, data$log_conc)
    } else {
      NA_real_
    }
  list(
    r.squared=r_squared,
    adj.r.squared=adj_r_squared,
    lambda.z.corrxy=lambda_z_corrxy,
    lambda.z=lambda_z,
    clast.pred=clast_pred,
    lambda.z.time.first=min(data$time, na.rm=TRUE),
    lambda.z.time.last=max(data$time, na.rm=TRUE),
    lambda.z.n.points=n,
    half.life=half_life,
    span.ratio=(max(data$time) - min(data$time))/half_life
  )
}

# Inverse Mills ratio dnorm(z) / pnorm(z) for left-censored Tobit observations.
# Uses log-space subtraction where accurate and switches to the asymptotic
# expansion in the far lower tail (z < -60) to avoid catastrophic cancellation
# when both log density and log CDF are large and negative.
tobit_inv_mills_ratio <- function(z) {
  out <- numeric(length(z))
  extreme_neg <- z < -60
  if (any(extreme_neg)) {
    zn <- z[extreme_neg]
    z2 <- zn * zn
    out[extreme_neg] <- -zn * (1 + (1 - (2 - (10 - 74 / z2) / z2) / z2) / z2)
  }
  rest <- !extreme_neg
  if (any(rest)) {
    zr <- z[rest]
    out[rest] <- exp(stats::dnorm(zr, log = TRUE) - stats::pnorm(zr, log.p = TRUE))
  }
  out
}

#' Negative log-likelihood and gradient for Tobit half-life regression
#'
#' Helper functions used by `fit_half_life_tobit()` via [stats::optim()].
#' Parameterized in Olsen's (1978) coordinates `alpha = a / sigma`,
#' `beta = b / sigma`, and `h = 1 / sigma` (passed as `log_h = log(h)` so
#' `h > 0` is unconstrained), where the mean log-concentration is
#' `a - b * time`.  In `(alpha, beta, h)` the Tobit log-likelihood is globally
#' concave.  For observations above the LLOQ, the normal density contributes to
#' the likelihood; for censored (BLQ) observations, the normal CDF up to the
#' LLOQ contributes.
#'
#' @param par A 3-element numeric vector: `c(alpha, beta, log_h)` where
#'   `h = exp(log_h) = 1 / sigma`, `alpha = a * h`, and `beta = b * h`.
#' @param log_conc Natural log of observed concentration (may be `-Inf` for
#'   BLQ; those values are not used when `mask_blq` is `TRUE`)
#' @param time Numeric time vector (typically centered at a reference time)
#' @param mask_blq Logical vector; `TRUE` where the observation is below the
#'   LLOQ
#' @param log_lloq Natural log of the lower limit of quantification
#' @return For `fit_half_life_tobit_LL()`, the negative sum of the
#'   log-likelihood (a scalar).  For `fit_half_life_tobit_grad()`, a length-3
#'   numeric vector of partial derivatives with respect to `par`.
#' @seealso `fit_half_life_tobit()`
fit_half_life_tobit_LL <- function(par, log_conc, time, mask_blq, log_lloq) {
  alpha <- par[[1]]
  beta <- par[[2]]
  log_h <- par[[3]]
  h <- exp(log_h)
  if (!is.finite(h) || h == 0) {
    return(Inf)
  }
  nll <- 0
  above_lloq <- !mask_blq
  if (any(above_lloq)) {
    r <- h * log_conc[above_lloq] - alpha + beta * time[above_lloq]
    nll <- nll - sum(log_h + stats::dnorm(r, log = TRUE))
  }
  if (any(mask_blq)) {
    z <- h * log_lloq[mask_blq] - alpha + beta * time[mask_blq]
    nll <- nll - sum(stats::pnorm(z, log.p = TRUE))
  }
  if (is.nan(nll)) Inf else nll
}

#' @rdname fit_half_life_tobit_LL
fit_half_life_tobit_grad <- function(par, log_conc, time, mask_blq, log_lloq) {
  alpha <- par[[1]]
  beta <- par[[2]]
  log_h <- par[[3]]
  h <- exp(log_h)
  if (!is.finite(h) || h == 0) {
    return(c(alpha = NA_real_, beta = NA_real_, log_h = NA_real_))
  }
  g_alpha <- 0
  g_beta <- 0
  g_log_h <- 0
  above_lloq <- !mask_blq
  if (any(above_lloq)) {
    y_u <- log_conc[above_lloq]
    t_u <- time[above_lloq]
    r <- h * y_u - alpha + beta * t_u
    g_alpha <- g_alpha - sum(r)
    g_beta <- g_beta + sum(r * t_u)
    g_log_h <- g_log_h - length(y_u) + h * sum(r * y_u)
  }
  if (any(mask_blq)) {
    l_c <- log_lloq[mask_blq]
    t_c <- time[mask_blq]
    z <- h * l_c - alpha + beta * t_c
    lam <- tobit_inv_mills_ratio(z)
    g_alpha <- g_alpha + sum(lam)
    g_beta <- g_beta - sum(lam * t_c)
    g_log_h <- g_log_h - h * sum(lam * l_c)
  }
  c(alpha = g_alpha, beta = g_beta, log_h = g_log_h)
}

# Signal pknca_warning_tobit_no_convergence once for one or more non-zero
# stats::optim() convergence codes.
warn_tobit_no_convergence <- function(codes, call = rlang::caller_env()) {
  codes <- unique(codes)
  rlang::warn(
    sprintf(
      "Tobit half-life optimization did not converge (%s %s)",
      ngettext(length(codes), "code", "codes"),
      paste(codes, collapse = ", ")
    ),
    class = "pknca_warning_tobit_no_convergence",
    call = call
  )
}

#' Perform a Tobit half-life fit given the data.  The function fits the data
#' using maximum likelihood without any point selection or validation.
#'
#' @param data The data to fit.  Must have columns named `"log_conc"`,
#'   `"time"`, `"log_lloq"`, and `"mask_blq"`.  `log_conc` for BLQ
#'   observations is not used (the likelihood uses `log_lloq` instead).
#' @param tlast The time of last observed concentration above the lower limit
#'   of quantification.
#' @param optim_control A list of control parameters passed to [stats::optim()].
#' @param warn_degenerate Logical flag; if `TRUE` (the default), warn when the
#'   data cannot be fitted because there are too few above-LLOQ points, no
#'   variability in above-LLOQ concentrations, or only one distinct above-LLOQ
#'   time.  Automatic candidate search sets this to `FALSE` so degenerate
#'   windows that are not chosen do not warn.
#' @param warn_convergence Logical flag; if `TRUE` (the default), warn when
#'   [stats::optim()] returns a non-zero convergence code.  Automatic candidate
#'   search sets this to `FALSE` so windows that are not chosen do not warn,
#'   and warns once itself if no fit can be chosen and at least one candidate
#'   failed to converge.
#' @return A data.frame with one row and columns named `"lambda.z"`,
#'   `"clast.pred"`, `"lambda.z.time.first"`, `"lambda.z.time.last"`,
#'   `"lambda.z.n.points"`, `"lambda.z.n.points.blq"`, `"half.life"`,
#'   `"span.ratio"`, `"tobit.residual"`, and `"adj.tobit.residual"`.
#'   Returns `NA` for all fit columns (with the non-zero convergence code in
#'   attribute `"tobit_no_convergence"`) if [stats::optim()] does not converge,
#'   emitting `pknca_warning_tobit_no_convergence` when `warn_convergence` is
#'   `TRUE`.
#' @seealso [pk.calc.half.life()], `fit_half_life_tobit_LL()`,
#'   `fit_half_life_tobit_grad()`
fit_half_life_tobit <- function(data, tlast, optim_control = list(),
                                warn_degenerate = TRUE,
                                warn_convergence = TRUE) {
  checkmate::assert_flag(warn_degenerate)
  checkmate::assert_flag(warn_convergence)
  above_lloq <- !data$mask_blq
  above_lloq_log_conc <- data$log_conc[above_lloq]
  above_lloq_times <- as.numeric(data$time[above_lloq])
  has_time <- any(!is.na(data$time))
  na_ret <- data.frame(
    lambda.z = NA_real_,
    clast.pred = NA_real_,
    lambda.z.time.first = if (has_time) min(data$time, na.rm = TRUE) else NA_real_,
    lambda.z.time.last = if (has_time) max(data$time, na.rm = TRUE) else NA_real_,
    lambda.z.n.points = nrow(data),
    lambda.z.n.points.blq = sum(data$mask_blq),
    half.life = NA_real_,
    span.ratio = NA_real_,
    tobit.residual = NA_real_,
    adj.tobit.residual = NA_real_
  )
  # Guard: need at least 2 above-LLOQ points for initial parameter estimation
  n_above <- length(above_lloq_log_conc)
  if (n_above < 2) {
    if (warn_degenerate) {
      rlang::warn(
        paste0(
          "Too few above-LLOQ points for Tobit half-life initial parameter ",
          "estimation"
        ),
        class = "pknca_warning_tobit_too_few_points"
      )
    }
    return(na_ret)
  }
  # Guard: all above-LLOQ log-concentrations identical -> no fit possible
  sd_above <- stats::sd(above_lloq_log_conc)
  if (!is.finite(sd_above) || sd_above == 0) {
    if (warn_degenerate) {
      rlang::warn(
        "No variability in above-LLOQ concentrations for Tobit half-life fit",
        class = "pknca_warning_tobit_no_variability"
      )
    }
    return(na_ret)
  }

  # Center time at the mean above-LLOQ time for numerical conditioning.
  t_ref <- mean(above_lloq_times)
  time_c <- as.numeric(data$time) - t_ref
  t_above_c <- time_c[above_lloq]
  t_ss <- sum(t_above_c^2)

  # Above-LLOQ points at a single time give no slope (the likelihood has no
  # finite maximum in lambda.z).
  if (t_ss == 0) {
    if (warn_degenerate) {
      rlang::warn(
        paste0(
          "Too few distinct above-LLOQ times for Tobit half-life ",
          "(at least 2 required)"
        ),
        class = "pknca_warning_tobit_too_few_points"
      )
    }
    return(na_ret)
  }

  # Ordinary least-squares starting values on the above-LLOQ points.
  ols <- stats::.lm.fit(x = cbind(1, t_above_c), y = above_lloq_log_conc)
  a0 <- ols$coefficients[[1]]
  b0 <- -ols$coefficients[[2]]
  rss <- sum(ols$residuals^2)
  sigma_ols <- if (n_above > 2) sqrt(rss / (n_above - 2)) else NA_real_
  t_scale <- sqrt(t_ss / n_above)

  # Shift log concentrations and log LLOQs by the OLS baseline y_hat = a0 - b0 * time_c.
  # This is an affine reparameterization of Olsen's coordinates; at the OLS
  # starting point (alpha = 0, beta = 0) the Hessian of the above-LLOQ part is
  # diagonal (centred times and the OLS normal equations).
  y_hat <- a0 - b0 * time_c
  y_shift <- data$log_conc - y_hat
  lloq_shift <- data$log_lloq - y_hat

  # When above-LLOQ points are collinear to machine precision and no BLQ point
  # is predicted above its LLOQ, the log-likelihood is unbounded as sigma -> 0
  # along the OLS line (a0, b0), which is the boundary MLE with residual SD 0.
  scale_y <- max(1, abs(a0), sd_above)
  exact_tol <- 100 * .Machine$double.eps * scale_y
  exact_line <- sqrt(rss / n_above) <= exact_tol
  blq_compatible <- !any(data$mask_blq) || all(lloq_shift[data$mask_blq] >= -exact_tol)

  if (exact_line && blq_compatible) {
    a_hat <- a0
    lambda_z <- b0
    tobit.residual <- 0
  } else {
    # Incorporate any BLQ observations whose OLS prediction exceeds LLOQ so the
    # initial SD is well-scaled even when above-LLOQ residuals are tiny or n == 2.
    blq_viol <- if (any(data$mask_blq)) pmax(0, -lloq_shift[data$mask_blq]) else numeric(0)
    n_viol <- sum(blq_viol > 0)
    sigma0 <-
      if (n_viol > 0) {
        sqrt((rss + sum(blq_viol^2)) / (n_above + n_viol))
      } else {
        sigma_ols
      }
    default_control <- list(
      maxit = 500,
      reltol = 1e-14,
      parscale = c(1, 1 / t_scale, 1)
    )
    effective_control <- utils::modifyList(default_control, optim_control)
    fit <- stats::optim(
      par = c(alpha = 0, beta = 0, log_h = -log(sigma0)),
      fn = fit_half_life_tobit_LL,
      gr = fit_half_life_tobit_grad,
      log_conc = y_shift,
      time = time_c,
      mask_blq = data$mask_blq,
      log_lloq = lloq_shift,
      method = "BFGS",
      control = effective_control
    )
    # code 0 = converged; any other code = failure
    if (fit$convergence != 0) {
      if (warn_convergence) {
        warn_tobit_no_convergence(fit$convergence)
      }
      attr(na_ret, "tobit_no_convergence") <- fit$convergence
      return(na_ret)
    }
    h_hat <- exp(fit$par[["log_h"]])
    tobit.residual <- 1 / h_hat
    a_hat <- a0 + fit$par[["alpha"]] / h_hat
    lambda_z <- b0 + fit$par[["beta"]] / h_hat
  }

  # adj.tobit.residual scales the residual SD by the square root of the
  # adjusted r-squared degrees-of-freedom factor (n - 1) / (n - 2), where n is
  # the number of window points at or before tlast (all points when tlast is NA).
  n_before_tlast <-
    if (is.na(tlast)) {
      nrow(data)
    } else {
      tlast_num <- as.numeric(tlast)
      time_cmp <- snap_time(as.numeric(data$time), tlast_num)
      sum(time_cmp <= tlast_num, na.rm = TRUE)
    }
  adj.tobit.residual <-
    if (n_before_tlast > 2) {
      tobit.residual * sqrt((n_before_tlast - 1) / (n_before_tlast - 2))
    } else {
      NA_real_
    }
  # The intercept at time 0 is `a_hat + lambda_z * t_ref`; evaluating at
  # `tlast - t_ref` gives the same value without cancellation for a large tlast.
  clast_pred <- exp(a_hat - lambda_z * (as.numeric(tlast) - t_ref))
  ret <- data.frame(
    lambda.z = lambda_z,
    clast.pred = clast_pred,
    lambda.z.time.first = min(data$time, na.rm = TRUE),
    lambda.z.time.last = max(data$time, na.rm = TRUE),
    lambda.z.n.points = nrow(data),
    lambda.z.n.points.blq = sum(data$mask_blq),
    half.life = log(2) / lambda_z,
    tobit.residual = tobit.residual,
    adj.tobit.residual = adj.tobit.residual
  )
  # span.ratio uses only above-LLOQ time range (same as reference implementation)
  ret$span.ratio <- diff(range(above_lloq_times)) / ret$half.life
  ret
}

# Add the column to the interval specification
add.interval.col("half.life",
                 FUN="pk.calc.half.life",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Half-life",
                 desc="The (terminal) half-life",
                 depends=c("tmax", "tlast"),
                 pptestcd_cdisc="LAMZHL",
                 pptest_cdisc="Half-Life Lambda z",
                 formula="$t_{1/2} = \\frac{\\ln(2)}{\\lambda_z}$",
                 tier = "common",
                 # A half-life fitted within the first dosing interval is
                 # usually of low quality (a low span ratio, for example), so
                 # it is not reported there; aucint.inf.obs still uses it.
                 # When the half-life cannot be estimated for a first dose, the
                 # failure appears only in as.data.frame() (with its exclude
                 # reason) and in the warning from pk.nca(), not in summary(),
                 # and aucint.inf.obs extrapolates with the AUCall tail.
                 selection = list(
                   dosing = c("single", "multiple", "steady_state"),
                   dosing_propagates = FALSE
                 ))
# Half-life is deliberately summarized with the arithmetic mean and standard
# deviation, unlike lambda.z (and effective half-life, thalf.eff.*), which use
# the geometric mean and geometric coefficient of variation.
PKNCA.set.summary(
  name="half.life",
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
add.interval.col("r.squared",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="unitless",
                 pretty_name="$r^2$",
                 desc="R-squared of half-life fit",
                 depends="half.life",
                 pptestcd_cdisc="R2",
                 pptest_cdisc="R Squared",
                 formula="$r^2 = 1 - \\frac{\\sum_{i \\in \\lambda_z} (y_i - \\hat{y}_i)^2}{\\sum_{i \\in \\lambda_z} (y_i - \\bar{y})^2}$", formula_note="Regression of $y = \\log C$ on time over the terminal points")
PKNCA.set.summary(
  name="r.squared",
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
add.interval.col("adj.r.squared",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="unitless",
                 pretty_name="$r^2_{adj}$",
                 desc="Adjusted R-sq of half-life fit",
                 depends="half.life",
                 pptestcd_cdisc="R2ADJ",
                 pptest_cdisc="R Squared Adjusted",
                 formula="$r^2_{adj} = 1 - (1 - r^2) \\frac{n-1}{n-2}$")
PKNCA.set.summary(
  name="adj.r.squared",
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
add.interval.col("lambda.z.corrxy",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="unitless",
                 pretty_name="Correlation (time, log-conc)",
                 desc="Corr(time,log-conc) for lambda.z",
                 depends="half.life",
                 pptestcd_cdisc="CORRXY",
                 pptest_cdisc="Correlation Between TimeX and Log ConcY",
                 formula="$r_{t,\\log C} = \\text{cor}(t_{\\lambda_z}, \\log C_{\\lambda_z})$")
PKNCA.set.summary(
  name="lambda.z.corrxy",
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
add.interval.col("lambda.z",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="inverse_time",
                 pretty_name="$\\lambda_z$",
                 desc="Terminal elim rate (lambda.z)",
                 depends="half.life",
                 pptestcd_cdisc="LAMZ",
                 pptest_cdisc="Lambda z",
                 formula="$\\lambda_z = -\\text{slope of } \\log(C) \\text{ vs } t$")
PKNCA.set.summary(
  name="lambda.z",
  description="geometric mean and geometric coefficient of variation",
  point=business.geomean,
  spread=business.geocv
)
add.interval.col("lambda.z.time.first",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="First time for $\\lambda_z$",
                 desc="First time point for lambda.z",
                 depends="half.life",
                 pptestcd_cdisc="LAMZLL",
                 pptest_cdisc="Lambda z Lower Limit",
                 formula="$\\lambda_z t_{\\text{first}} = \\min\\left(t_{\\lambda_z}\\right)$")
PKNCA.set.summary(
  name="lambda.z.time.first",
  description="median and range",
  point=business.median,
  spread=business.range
)
add.interval.col("lambda.z.time.last",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Last time for $\\lambda_z$",
                 desc="Last time point for lambda.z",
                 depends="half.life",
                 pptestcd_cdisc="LAMZUL",
                 pptest_cdisc="Lambda z Upper Limit",
                 formula="$\\lambda_z t_{\\text{last}} = \\max\\left(t_{\\lambda_z}\\right)$")
PKNCA.set.summary(
  name="lambda.z.time.last",
  description="median and range",
  point=business.median,
  spread=business.range
)
add.interval.col("lambda.z.n.points",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="Number of points used for $\\lambda_z$",
                 desc="Number of points used, lambda.z",
                 depends="half.life",
                 pptestcd_cdisc="LAMZNPT",
                 pptest_cdisc="Number of Points for Lambda z",
                 formula="$n_{\\lambda_z} = \\left| t_{\\lambda_z} \\right|$")
PKNCA.set.summary(
  name="lambda.z.n.points",
  description="median and range",
  point=business.median,
  spread=business.range
)
add.interval.col("clast.pred",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="Clast,pred",
                 desc="Predicted Clast from half-life",
                 depends="half.life",
                 pptestcd_cdisc="CLSTP",
                 pptest_cdisc="Clast pred",
                 formula="$C_{\\text{last,pred}} = e^{\\text{intercept} - \\lambda_z \\cdot t_{\\text{last}}}$",
                 selection = list(concept = "last_conc"))
PKNCA.set.summary(
  name="clast.pred",
  description="geometric mean and geometric coefficient of variation",
  point=business.geomean,
  spread=business.geocv
)
add.interval.col("span.ratio",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="unitless",
                 pretty_name="Span ratio",
                 desc="Ratio of lambda.z time span to half-life",
                 depends="half.life",
                 pptestcd_cdisc="LAMZSPN",
                 pptest_cdisc="Lambda z Span",
                 formula="$\\text{span ratio} = \\frac{t_{\\lambda_z,\\text{last}} - t_{\\lambda_z,\\text{first}}}{t_{1/2}}$",
                 formula_note="For hl_method = \"tobit\", the time span uses only the above-LLOQ observations in the fit")
PKNCA.set.summary(
  name="span.ratio",
  description="geometric mean and geometric coefficient of variation",
  point=business.geomean,
  spread=business.geocv
)
add.interval.col("tobit.residual", historical_names = "tobit_residual",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="unitless",
                 pretty_name="Tobit residual SD",
                 desc="Tobit fit residual SD, log-conc",
                 depends="half.life",
                 # No CDISC PKPARMCD code exists for a Tobit-model diagnostic;
                 # sponsor-defined.
                 pptestcd_cdisc="TOBITRSD",
                 pptest_cdisc="Tobit residual SD",
                 formula="$\\hat{\\sigma}_{\\text{Tobit}}$",
                 formula_note="Maximum-likelihood residual standard deviation of $\\log C$ vs time from the censored Tobit regression")
PKNCA.set.summary(
  name="tobit.residual",
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
add.interval.col("adj.tobit.residual", historical_names = "adj_tobit_residual",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="unitless",
                 pretty_name="Adjusted Tobit residual SD",
                 desc="Adjusted Tobit residual SD",
                 depends="half.life",
                 pptestcd_cdisc="ATOBITRD",
                 pptest_cdisc="Adjusted Tobit residual SD",
                 formula="$\\hat{\\sigma}_{\\text{Tobit,adj}} = \\hat{\\sigma}_{\\text{Tobit}} \\sqrt{\\frac{n-1}{n-2}}$",
                 formula_note="Square root of the adjusted $r^2$ degrees-of-freedom factor $(n-1)/(n-2)$ applied to the residual SD, where $n$ is the number of window points at or before $t_{\\text{last}}$ (all points when $t_{\\text{last}}$ is NA); NA when $n \\le 2$")
PKNCA.set.summary(
  name="adj.tobit.residual",
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
add.interval.col("lambda.z.n.points.blq", historical_names = "lambda.z.n.points_blq",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="Number of BLQ points for $\\lambda_z$ (Tobit)",
                 desc="BLQ points in Tobit lambda.z",
                 depends="half.life",
                 pptestcd_cdisc="LAMZNBLQ",
                 pptest_cdisc="Number of BLQ Points for Lambda z",
                 formula="$n_{\\lambda_z,\\text{BLQ}} = \\left| \\{i \\in \\lambda_z : C_i < \\text{LLOQ}_i\\} \\right|$",
                 formula_note="Count of left-censored (below-LLOQ) observations included in the Tobit half-life fit")
PKNCA.set.summary(
  name="lambda.z.n.points.blq",
  description="median and range",
  point=business.median,
  spread=business.range
)

#' Determine which concentrations were used for half-life calculation
#'
#' @param object A PKNCAresults or PKNCAdata object
#' @returns A logical vector with one value per row of the concentration data:
#'   `TRUE` if the observation was used in a half-life fit that was not
#'   excluded, `FALSE` if it was not used in an interval where half-life was
#'   calculated (including observations outside the fitted time range, missing
#'   concentrations, BLQ or zero concentrations under `"log-linear"` half-life,
#'   BLQ concentrations without an LLOQ under `"tobit"` half-life, and every
#'   observation in an interval whose half-life failed or was excluded), and
#'   `NA` if half-life was not calculated for the interval or if the row was
#'   excluded from all calculations.  For sparse PK, half-life is fitted on the
#'   mean profile, and every non-missing individual sample at a time used in
#'   that fit is marked `TRUE`.  The points are those of the concentration
#'   data:  a point that imputation adds to an interval (see the `impute`
#'   argument of [PKNCAdata()]) has no row, so when one enters the fit,
#'   `lambda.z.n.points` counts it and the result does not.  When no interval
#'   calculates a half-life, every value is `NA`.
#' @examples
#' o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
#' o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
#' o_nca <- pk.nca(o_data)
#' get_halflife_points(o_nca)
#' @export
get_halflife_points <- function(object) {
  UseMethod("get_halflife_points")
}

#' @export
get_halflife_points.PKNCAresults <- function(object) {
  splitresults_prep <- as.data.frame(object)
  o_conc <- as_PKNCAconc(object)
  conc_df <- pknca_conc_table(o_conc)
  if (!("half.life" %in% splitresults_prep$PPTESTCD)) {
    return(rep(NA, nrow(conc_df)))
  }
  sparse <- is_sparse_pk(o_conc)
  # Insert a ROWID column into the underlying concentration table (data or
  # data_sparse) so that we can reconstruct the input row order at the end.
  rowid_col <- pknca_unique_names(names(conc_df), ".pknca_rowid")[[1L]]
  object$data$conc[[getDataName(o_conc)]][[rowid_col]] <- seq_len(nrow(conc_df))

  # Find the concentrations and results that go together
  splitdata <- full_join_PKNCAdata(as_PKNCAdata(object), extra_conc_cols = rowid_col)
  nest_keep <- c(intersect(names(splitresults_prep), names(splitdata)), "start", "end")
  splitresults <-
    tidyr::nest(
      splitresults_prep,
      data_results = !dplyr::all_of(nest_keep)
    )
  join_cols <- intersect(names(splitdata), names(splitresults))
  base_results <-
    if (length(join_cols) > 0L) {
      join_unify_factor_keys(
        splitdata, splitresults,
        by = join_cols, join_fun = dplyr::inner_join
      )
    } else {
      tidyr::crossing(splitdata, splitresults)
    }

  exclude_col <- object$columns$exclude
  options_validated <- validate_pknca_options(object$data$options %||% list())
  options <- mark_pknca_options_merged(
    merge_pknca_options(options = options_validated)
  )

  ret <- rep(NA, nrow(conc_df))
  for (idx in seq_len(nrow(base_results))) {
    ret_current <-
      get_halflife_points_single(
        conc = base_results$data_conc[[idx]],
        results = base_results$data_results[[idx]],
        time_start = base_results$start[[idx]],
        time_end = base_results$end[[idx]],
        rowid_col = rowid_col,
        data_dose = base_results$data_dose[[idx]],
        options = options,
        exclude_col = exclude_col,
        conc_sparse = if (sparse) base_results$data_sparse_conc[[idx]] else NULL
      )
    if (nrow(ret_current) == 0L || all(is.na(ret_current$hl_used))) {
      next
    }
    # Half-life calculations over the same rows (overlapping intervals, or an
    # interval split by imputation) can share one answer only when they agree
    # on every row they share.
    previous <- ret[ret_current$rowid]
    conflict <- !is.na(previous) & !is.na(ret_current$hl_used) & previous != ret_current$hl_used
    if (any(conflict)) {
      rlang::abort(
        sprintf(
          "Half-life calculations on the same rows used different points on the following rows: %s",
          paste(ret_current$rowid[conflict], collapse = ", ")
        ),
        class = "pknca_error_duplicate_halflife_rows"
      )
    }
    ret[ret_current$rowid] <- dplyr::coalesce(ret_current$hl_used, previous)
  }
  ret
}

#' @export
get_halflife_points.PKNCAdata <- function(object) {
  assert_PKNCAdata(object)
  hl_data <- halflife_only_PKNCAdata(object)
  if (nrow(hl_data$intervals) == 0L) {
    return(rep(NA, nrow(pknca_conc_table(as_PKNCAconc(object)))))
  }
  get_halflife_points(pk_nca_run(hl_data))
}

# Reduce a PKNCAdata object to calculating only `param` in every interval
only_parameter_PKNCAdata <- function(object, param) {
  if (nrow(object$intervals) == 0L) {
    return(object)
  }
  params_to_ignore <-
    setdiff(intersect(names(get.interval.cols()), names(object$intervals)), c(param, "start", "end"))
  object$intervals[, params_to_ignore] <- FALSE
  object$intervals[, param] <- TRUE
  object$intervals <- unique(object$intervals)
  object
}

# Reduce a PKNCAdata object to calculating only half-life, and only for the
# intervals where half-life (or a parameter depending on it) was requested.
halflife_only_PKNCAdata <- function(object) {
  hl_dep_cols <-
    intersect(c("half.life", get.parameter.deps("half.life")), names(object$intervals))
  int_to_keep <-
    if (length(hl_dep_cols) == 0L || nrow(object$intervals) == 0L) {
      rep(FALSE, nrow(object$intervals))
    } else {
      rowSums(object$intervals[, hl_dep_cols, drop = FALSE], na.rm = TRUE) > 0
    }
  object$intervals <- object$intervals[int_to_keep, , drop = FALSE]
  if (nrow(object$intervals) > 0L) {
    object <- only_parameter_PKNCAdata(object, "half.life")
  }
  object
}

# Test whether each time in `times` matches any time in `target` within
# floating-point tolerance (`time_same()`).
time_in_times <- function(times, target) {
  if (length(times) == 0L) {
    return(logical(0))
  }
  if (length(target) == 0L) {
    return(rep(FALSE, length(times)))
  }
  out <- rep(FALSE, length(times))
  for (t_ref in target) {
    out <- out | (time_same(times, t_ref) %in% TRUE)
  }
  out
}

# Which rows of one interval's concentrations entered its half-life fit:  `NA`
# for every row when half-life was not calculated, `FALSE` for every row when
# the fit failed or was excluded, and otherwise `TRUE` for the points of the
# selected window.  The points are prepared by hl_manual_selection() and
# hl_fit_points(), as pk.nca() prepares them, and the window is the span from
# lambda.z.time.first to lambda.z.time.last (relative to `time_start`,
# compared with time_same()).
hl_used_in_profile <- function(conc_included, results, time_start, time_end,
                               data_dose = NULL, options = list(),
                               exclude_col = "exclude") {
  n_rows <- nrow(conc_included)
  if (!("half.life" %in% results$PPTESTCD)) {
    return(rep(NA, n_rows))
  }
  hl_used <- rep(FALSE, n_rows)
  if (n_rows == 0L) {
    return(hl_used)
  }
  # Excluded half-life results have no usable fit, matching get_halflife_fit().
  if (!is.null(exclude_col) && exclude_col %in% names(results)) {
    results$PPORRES[!is.na(normalize_exclude(results[[exclude_col]]))] <- NA_real_
  }
  result_of <- stats::setNames(results$PPORRES, results$PPTESTCD)
  fit_values <- result_of[c("half.life", "lambda.z.time.first", "lambda.z.time.last")]
  if (anyNA(fit_values)) {
    return(hl_used)
  }

  # pk.nca() calculates on the interval's data sorted by time
  ord <- order(as.numeric(conc_included$time))
  work <- conc_included[ord, , drop = FALSE]
  selection <-
    hl_manual_selection(work[["include_half.life"]], work[["exclude_half.life"]], n = nrow(work))
  work <- work[selection$keep, , drop = FALSE]
  rows <- ord[selection$keep]
  if (nrow(work) == 0L) {
    return(hl_used)
  }
  hl_doses <- list(time.dose = NULL, duration.dose = NULL)
  if (is.data.frame(data_dose) && nrow(data_dose) > 0L) {
    hl_doses <-
      hl_doses_before_end(
        time.dose = as.numeric(data_dose$time),
        duration.dose = if (is.null(data_dose[["duration"]])) 0 else as.numeric(data_dose[["duration"]]),
        start = time_start,
        end = time_end
      )
  }
  is_tobit <- identical(PKNCA.choose.option(name = "hl_method", options = options), "tobit")
  shifted_targets <-
    c(
      0,
      time_end - time_start,
      interval_dose_targets(hl_doses$time.dose, hl_doses$duration.dose)
    )
  work_time <-
    snap_time(
      as.numeric(work$time) - time_start,
      shifted_targets,
      all_x = as.numeric(conc_included$time) - time_start
    )
  points <-
    hl_fit_points(
      conc = as.numeric(work$conc),
      time = work_time,
      lloq = if (is.null(work[["lloq"]])) NULL else as.numeric(work[["lloq"]]),
      is_tobit = is_tobit,
      time.dose = hl_doses$time.dose,
      duration.dose = hl_doses$duration.dose,
      manual_selection = selection$manual,
      check = TRUE,
      options = options
    )
  candidates <- if (is_tobit) points$data_tobit else points$data
  in_window <-
    (candidates$time > fit_values[["lambda.z.time.first"]] |
       time_same(candidates$time, fit_values[["lambda.z.time.first"]])) &
    (candidates$time < fit_values[["lambda.z.time.last"]] |
       time_same(candidates$time, fit_values[["lambda.z.time.last"]]))
  hl_used[rows[candidates$idx[in_window %in% TRUE]]] <- TRUE
  hl_used
}

# Get the half-life points for a single interval
get_halflife_points_single <- function(conc, results, time_start, time_end,
                                       rowid_col, data_dose = NULL,
                                       options = list(),
                                       exclude_col = "exclude",
                                       conc_sparse = NULL) {
  checkmate::assert_number(time_start, na.ok = FALSE, finite = TRUE, null.ok = FALSE)
  checkmate::assert_number(time_end, na.ok = FALSE, null.ok = FALSE)
  checkmate::assert_true(time_start < time_end)
  # Values for the current group outside of the interval time range are not
  # included in the current half-life calculations.
  if (!is.null(conc_sparse) && nrow(conc_sparse) > 0L) {
    dose_interval <-
      if (is.data.frame(data_dose) && nrow(data_dose) > 0L) {
        filter_interval(
          data_dose,
          start = time_start,
          end = time_end,
          include_na = TRUE,
          include_end = FALSE
        )
      } else {
        NULL
      }
    snapped_sparse <-
      snap_sparse_interval_data(
        data_sparse_conc = conc_sparse,
        data_conc = conc,
        start = time_start,
        end = time_end,
        data_dose = data_dose,
        dose_interval = dose_interval
      )
    conc_sparse <- snapped_sparse$data_sparse_conc
    conc <- snapped_sparse$data_conc
  }
  conc_included <-
    if (is.null(conc)) {
      data.frame()
    } else {
      filter_interval(conc, start = time_start, end = time_end)
    }
  profile_used <-
    hl_used_in_profile(
      conc_included = conc_included,
      results = results,
      time_start = time_start,
      time_end = time_end,
      data_dose = data_dose,
      options = options,
      exclude_col = exclude_col
    )
  if (!is.null(conc_sparse)) {
    sparse_included <-
      filter_interval(
        conc_sparse,
        start = time_start,
        end = time_end,
        by = conc_sparse$subject
      )
    if (!("half.life" %in% results$PPTESTCD)) {
      hl_used <- rep(NA, nrow(sparse_included))
    } else {
      used_times <- as.numeric(conc_included$time[profile_used %in% TRUE])
      hl_used <-
        !is.na(sparse_included$conc) &
        time_in_times(as.numeric(sparse_included$time), used_times)
    }
    return(data.frame(hl_used = hl_used, rowid = sparse_included[[rowid_col]]))
  }
  data.frame(hl_used = profile_used, rowid = conc_included[[rowid_col]])
}

#' Get the half-life fit line for each interval
#'
#' The half-life fit is the log-linear regression of concentration on time,
#' `log(conc) = intercept + slope*time`.  Concentrations along the line are
#' `exp(intercept + slope*time)`.
#'
#' Times in a `PKNCAresults` object are relative to the start of the interval,
#' but `time_first`, `time_last`, and the time scale of `intercept` are on the
#' same scale as the times in the concentration data so that the line can be
#' drawn with the observed concentrations.
#'
#' @inheritParams get_halflife_points
#' @returns A data.frame with one row for each group and interval of the
#'   results.  Along with the grouping columns, the interval `start` and `end`
#'   times, and the interval columns kept in the results (including the
#'   imputation column when an interval is split by imputation method; see
#'   [pk.nca()]), it has the columns:
#'
#'   * `intercept`: the natural log of the concentration where the line crosses
#'     time 0
#'   * `slope`: the slope of the line, `-lambda.z`
#'   * `time_first`, `time_last`: the first and last times of the concentrations
#'     used for the fit
#'
#'   All four are `NA` when the half-life was not calculated, could not be
#'   calculated, or was excluded.
#' @seealso [get_halflife_points()] to see which concentrations were used for
#'   the fit
#' @examples
#' o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
#' o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
#' o_nca <- pk.nca(o_data)
#' get_halflife_fit(o_nca)
#' @export
get_halflife_fit <- function(object) {
  UseMethod("get_halflife_fit")
}

#' @export
get_halflife_fit.PKNCAdata <- function(object) {
  assert_PKNCAdata(object)
  hl_data <- halflife_only_PKNCAdata(object)
  if (nrow(hl_data$intervals) == 0L) {
    # Without a half-life the fit of every interval is NA.  tlast alone gives
    # the groups and intervals that have results, and pk.nca() stops when there
    # are none.
    return(get_halflife_fit(pk.nca(only_parameter_PKNCAdata(object, "tlast"))))
  }
  get_halflife_fit(pk_nca_run(hl_data))
}

#' @export
get_halflife_fit.PKNCAresults <- function(object) {
  # clast.pred is the fitted concentration at tlast, so it is on the line
  # whether or not tlast was one of the points used for the fit.
  fit_params <-
    c("lambda.z", "clast.pred", "tlast", "lambda.z.time.first", "lambda.z.time.last")
  results <- as.data.frame(object)
  # Excluded values cannot contribute to a fit
  exclude_col <- object$columns$exclude
  if (!is.null(exclude_col) && exclude_col %in% names(results)) {
    results$PPORRES[!is.na(normalize_exclude(results[[exclude_col]]))] <- NA_real_
  }
  # PPORRES is used (rather than PPSTRES) so that the fit is on the same scale
  # as the concentration and time data.  Secondary-parameter reference columns
  # (`<group>_ref` twins and any `<param>_ref` / `<param>_ref_vary` columns)
  # describe secondary-parameter linkage rather than the half-life grouping.
  ref_cols <-
    c(
      secondary_ref_group_col_names(results),
      interval_ref_cols(results),
      interval_ref_vary_cols(results)
    )
  group_cols <-
    setdiff(
      names(results),
      c("PPTESTCD", "PPORRES", "PPSTRES", "PPORRESU", "PPSTRESU", "PPANMETH", exclude_col, ref_cols)
    )
  # Every group and interval of the results has a row; one without a
  # half-life has an NA fit.
  groups <- unique(results[, group_cols, drop = FALSE])
  ret <-
    tidyr::pivot_wider(
      results[results$PPTESTCD %in% fit_params, , drop = FALSE],
      id_cols = dplyr::all_of(group_cols),
      names_from = "PPTESTCD",
      values_from = "PPORRES"
    )
  for (current_param in setdiff(fit_params, names(ret))) {
    ret[[current_param]] <- NA_real_
  }
  ret <- dplyr::left_join(groups, ret, by = group_cols)

  # Results times are relative to the start of the interval; shift them to the
  # times in the concentration data.
  ret$slope <- -ret$lambda.z
  ret$intercept <- log(ret$clast.pred) + ret$lambda.z*(ret$tlast + ret$start)
  ret$time_first <- ret$start + ret$lambda.z.time.first
  ret$time_last <- ret$start + ret$lambda.z.time.last
  # A partial fit is not usable, so give all or nothing
  no_fit <- is.na(ret$intercept) | is.na(ret$slope)
  ret[no_fit, c("intercept", "slope", "time_first", "time_last")] <- NA_real_

  as.data.frame(ret[, c(group_cols, "intercept", "slope", "time_first", "time_last")])
}

#' Interpolate and extrapolate concentrations along the half-life fit
#'
#' Concentrations are given as concentrations, not log-concentrations.  Take the
#' natural log of `conc` if the log-concentration is wanted.
#'
#' Like [stats::approx()], give either `tout` for specific times or `n` for
#' equally-spaced times.  With `n`, the times span the concentrations used for
#' the fit (`time_first` to `time_last` from [get_halflife_fit()]), so `tout` is
#' required to extrapolate.
#'
#' @inheritParams get_halflife_points
#' @param tout Finite numeric times for output.  The same times are used for
#'   every group and interval.  If `NULL` (the default), `n` equally-spaced
#'   times spanning the concentrations used for the fit are used instead.
#' @param n The number of equally-spaced times to generate when `tout` is
#'   `NULL`.  It is ignored when `tout` is given.
#' @param extrapolate_earlier,extrapolate_later Should concentrations be
#'   extrapolated before the first (`extrapolate_earlier`) or after the last
#'   (`extrapolate_later`) concentration used for the fit?  Times outside the
#'   fit that are not extrapolated give an `NA` concentration.
#' @returns A data.frame with the grouping columns, the interval `start` and
#'   `end` times, and the columns:
#'
#'   * `time`: the time of the concentration, on the same scale as the times in
#'     the concentration data
#'   * `conc`: the concentration on the half-life fit at that time
#'
#'   `conc` is `NA` where the half-life could not be calculated or was excluded,
#'   and where extrapolation was requested but not allowed.  Groups without a
#'   fit give a single row with an `NA` `time` when `tout` is `NULL`, since no
#'   times can be generated for them.
#' @seealso [get_halflife_fit()] for the slope and intercept of the fit, and
#'   [get_halflife_points()] for the concentrations used for it
#' @examples
#' o_conc <- PKNCAconc(Theoph, conc~Time|Subject)
#' o_data <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = Inf, half.life = TRUE))
#' o_nca <- pk.nca(o_data)
#' # Equally-spaced times across the fit
#' head(get_halflife_curve(o_nca))
#' # Specific times, extrapolating past the last concentration used
#' get_halflife_curve(o_nca, tout = c(12, 24, 36))
#' @export
get_halflife_curve <- function(object, tout = NULL, n = 50,
                               extrapolate_earlier = FALSE, extrapolate_later = TRUE) {
  checkmate::assert_numeric(tout, any.missing = FALSE, finite = TRUE, min.len = 1, null.ok = TRUE)
  checkmate::assert_count(n, positive = TRUE)
  checkmate::assert_flag(extrapolate_earlier)
  checkmate::assert_flag(extrapolate_later)
  fit <- get_halflife_fit(object)
  # A group column named time or conc cannot reach here; standardize_column_names()
  # rejects it when the PKNCAdata object is made.
  group_cols <-
    setdiff(names(fit), c("intercept", "slope", "time_first", "time_last"))
  curves <-
    lapply(
      X = seq_len(nrow(fit)),
      FUN = halflife_curve_single,
      fit = fit,
      tout = tout,
      n = n,
      extrapolate_earlier = extrapolate_earlier,
      extrapolate_later = extrapolate_later
    )
  curves <- do.call(rbind, curves)
  ret <-
    cbind(
      fit[curves$idx, group_cols, drop = FALSE],
      curves[, c("time", "conc"), drop = FALSE]
    )
  rownames(ret) <- NULL
  ret
}

# Generate the concentrations along the half-life fit for one row of the fit
halflife_curve_single <- function(idx, fit, tout, n, extrapolate_earlier, extrapolate_later) {
  time_first <- fit$time_first[idx]
  time_last <- fit$time_last[idx]
  time_current <-
    if (!is.null(tout)) {
      tout
    } else if (is.na(time_first)) {
      # Without a fit there is no time range to span
      NA_real_
    } else {
      seq(from = time_first, to = time_last, length.out = n)
    }
  conc <- exp(fit$intercept[idx] + fit$slope[idx]*time_current)
  # %in% TRUE keeps an NA time or an NA fit out of the subscript
  if (!extrapolate_earlier) {
    conc[(time_current < time_first) %in% TRUE] <- NA_real_
  }
  if (!extrapolate_later) {
    conc[(time_current > time_last) %in% TRUE] <- NA_real_
  }
  data.frame(idx = idx, time = time_current, conc = conc)
}
