#' Generate a sparse_pk object
#'
#' @inheritParams assert_conc_time
#' @param subject Subject identifiers (may be any class; may not be null).  A
#'   missing subject marks an imputed concentration (such as the zero that the
#'   `start_conc0` imputation adds at the start of an interval):  a time where
#'   every subject is missing has a known concentration, which enters sparse
#'   estimates but not their variance.
#' @returns A sparse_pk object which is a list of lists.  The inner lists have
#'   elements named: "time", The time of measurement; "conc", The concentration
#'   measured; "subject", The subject identifiers; "imputed", Whether the
#'   concentration at that time is imputed (known).  The object will usually be
#'   modified by future functions to add more named elements to the inner list.
#' @family Sparse Methods
#' @export
as_sparse_pk <- function(conc, time, subject) {
  if (is.data.frame(conc) && missing(time) && missing(subject)) {
    time <- conc$time
    subject <- conc$subject
    conc <- conc$conc
  }
  assert_conc_time(conc = conc, time = time, any_missing_conc = TRUE, sorted_time = FALSE)
  checkmate::assert_vector(subject, len=length(conc), null.ok=FALSE)
  # Drop observations with missing concentrations so that per-timepoint means,
  # variances, and subject counts reflect only available data.
  mask_ok <- !is.na(conc)
  conc <- conc[mask_ok]
  time <- time[mask_ok]
  subject <- subject[mask_ok]

  unique_times <- sort(unique(time))
  ret <- list()
  for (current_time in unique_times) {
    current_mask <- time %in% current_time
    current_subject <- subject[current_mask]
    imputed <- all(is.na(current_subject))
    if (!imputed && anyNA(current_subject)) {
      rlang::abort(
        sprintf(
          "At time %g, some subjects are missing:  a time must have either all measured (non-missing subjects) or all imputed (missing subjects) concentrations",
          current_time
        ),
        class = "pknca_error_sparse_pk_mixed_imputed"
      )
    }
    if (!imputed && anyDuplicated(current_subject) > 0L) {
      dup_subjects <- unique(current_subject[duplicated(current_subject)])
      rlang::abort(
        sprintf(
          paste0(
            "At time %g, %s more than once (%s); each subject may have at ",
            "most one measurement per time point"
          ),
          current_time,
          ngettext(
            length(dup_subjects),
            "a subject appears",
            "subjects appear"
          ),
          paste(dup_subjects, collapse = ", ")
        ),
        class = "pknca_error_sparse_duplicate_subject_time"
      )
    }
    ret <-
      append(
        ret,
        list(list(
          time=current_time,
          conc=conc[current_mask],
          subject=current_subject,
          imputed=imputed
        ))
      )
  }
  class(ret) <- "sparse_pk"
  ret
}

#' Set or get a sparse_pk object attribute
#'
#' @param sparse_pk A sparse_pk object from [as_sparse_pk()]
#' @param ... Either a character string (to get that value) or a named vector
#'   the same length as `sparse_pk` to set the value.
#' @returns Either the attribute value or an updated `sparse_pk` object
#' @keywords Internal
sparse_pk_attribute <- function(sparse_pk, ...) {
  args <- list(...)
  checkmate::assert_list(args, len = 1)
  if (is.null(names(args))) {
    vapply(X=sparse_pk, FUN="[[", args[[1]], FUN.VALUE = 1)
  } else {
    if (length(args[[1]]) != length(sparse_pk)) {
      rlang::abort(
        "The length of the argument must match the length of sparse_pk",
        class = "pknca_error_sparse_pk_attribute_length"
      )
    }
    for (idx in seq_along(sparse_pk)) {
      sparse_pk[[idx]][names(args)[1]] <- args[[1]][idx]
    }
    sparse_pk
  }
}

#' Calculate the weight for sparse AUC calculation with the linear-trapezoidal
#' rule
#'
#' The weight is used as the \eqn{w_i}{w_i} parameter in [pk.calc.sparse_auc()]
#'
#' \deqn{w_i = \frac{\delta_{time,i-1,i} + \delta_{time,i,i+1}}{2}}{w_i = (d_time[i-1,i] + d_time[i,i+1])/2}
#' \deqn{\delta_{time,i,i+1} = t_{i+1} - t_i}{d_time = t_[i+1] - t_i, and zero if i < 1 or i > K}
#'
#' Where:
#'
#' \describe{
#'   \item{\eqn{w_i}{w_i}}{is the weight at time i}
#'   \item{\eqn{\delta_{time,i-1,i}}{d_time[i-1,i]} and \eqn{\delta_{time,i,i+1}}{d_time[i,i+1]}}{are the changes between time i-1 and i or i and i+1 (zero outside of the time range)}
#'   \item{\eqn{t_i}{t_i}}{is the time at time i}
#' }
#'
#' @inheritParams sparse_pk_attribute
#' @returns A numeric vector of weights for sparse AUC calculations the same
#'   length as `sparse_pk`
#' @family Sparse Methods
#' @export
sparse_auc_weight_linear <- function(sparse_pk) {
  times <- vapply(X=sparse_pk, FUN="[[", "time", FUN.VALUE = 1)
  half_diff_times <- diff(times)/2
  weights <- c(0, half_diff_times) + c(half_diff_times, 0)
  sparse_pk_attribute(sparse_pk=sparse_pk, weight=weights)
}

#' Calculate the mean concentration at all time points for use in sparse NCA
#' calculations
#'
#' Choices for the method of calculation (the argument `sparse_mean_method`)
#' are:
#'
#' \describe{
#'   \item{"arithmetic mean"}{Arithmetic mean (ignoring number of BLQ samples)}
#'   \item{"arithmetic mean, <=50% BLQ"}{If >50% of the measurements are BLQ, zero.  Otherwise, the arithmetic mean of all samples (including the BLQ as zero).}
#' }
#'
#' @inheritParams sparse_pk_attribute
#' @param sparse_mean_method The method used to calculate the sparse mean (see
#'   details)
#' @returns A vector the same length as `sparse_pk` with the mean concentration
#'   at each of those times.
#' @family Sparse Methods
#' @export
sparse_mean <- function(sparse_pk, sparse_mean_method=c("arithmetic mean, <=50% BLQ", "arithmetic mean")) {
  sparse_mean_method <- match.arg(sparse_mean_method)
  ret <-
    vapply(
      X = sparse_pk,
      FUN = function(current_time) mean(current_time$conc),
      FUN.VALUE = 1
    )
  if (sparse_mean_method == "arithmetic mean, <=50% BLQ") {
    numerator <-
      vapply(
        X=sparse_pk,
        FUN=function(current_time) sum(current_time$conc == 0),
        FUN.VALUE = 1
      )
    denominator <-
      vapply(
        X = sparse_pk,
        FUN = function(current_time) length(current_time$conc),
        FUN.VALUE = 1
      )
    frac_blq <- numerator/denominator
    ret[frac_blq > 0.5] <- 0
  }
  sparse_pk <- sparse_pk_attribute(sparse_pk, mean=ret)
  sparse_pk <- sparse_pk_attribute(sparse_pk, mean_method=rep(sparse_mean_method, length(ret)))
  sparse_pk
}

# Apply clean.conc.blq() to the mean profile of a sparse_pk object so that the
# weights, variance, and point estimate use the same cleaned profile.  Time
# points dropped by conc.blq are removed; BLQ means replaced with a numeric
# value become known constants (their individual concentrations equal the
# replacement value, contributing no variance or covariance).
sparse_clean_blq <- function(sparse_pk, conc.blq = NULL, options = list(),
                             time.dose = numeric(0)) {
  times <- sparse_pk_attribute(sparse_pk, "time")
  means <- sparse_pk_attribute(sparse_pk, "mean")
  cleaned <-
    if (length(time.dose) > 0L) {
      clean_conc_blq_by_profile(
        conc = means,
        time = times,
        idx = seq_along(sparse_pk),
        time.dose = time.dose,
        route = rep("intravascular", length(time.dose)),
        duration.dose = rep(0, length(time.dose)),
        conc.blq = conc.blq,
        options = options
      )
    } else {
      clean.conc.blq(
        conc = means,
        time = times,
        idx = seq_along(sparse_pk),
        conc.blq = conc.blq,
        options = options,
        check = FALSE
      )
    }
  ret <- sparse_pk[cleaned$idx]
  class(ret) <- class(sparse_pk)
  replaced <- cleaned$conc != means[cleaned$idx]
  for (idx in which(replaced)) {
    ret[[idx]]$conc <- rep(cleaned$conc[idx], length(ret[[idx]]$conc))
    ret[[idx]]$imputed <- TRUE
  }
  sparse_pk_attribute(ret, mean = cleaned$conc)
}

# Extract the supported `...` arguments (`conc.blq`) of sparse AUC and AUMC
# functions, and abort on any other unused argument instead of ignoring it.
sparse_check_dots <- function(..., call = rlang::caller_env()) {
  dots <- list(...)
  if (length(dots) == 0L) {
    return(list(conc.blq = NULL))
  }
  dot_names <- names(dots)
  if (is.null(dot_names) || any(!nzchar(dot_names))) {
    rlang::abort(
      "Unnamed arguments in `...` are not used by sparse AUC/AUMC functions.",
      class = "pknca_error_sparse_unused_argument",
      call = call
    )
  }
  unused <- setdiff(dot_names, "conc.blq")
  if (length(unused) > 0L) {
    rlang::abort(
      sprintf(
        paste0(
          "Unused argument(s) in sparse AUC/AUMC calculation: %s. ",
          "Only `conc.blq` is accepted in `...`."
        ),
        paste(unused, collapse = ", ")
      ),
      class = "pknca_error_sparse_unused_argument",
      call = call
    )
  }
  list(conc.blq = dots[["conc.blq"]])
}

# Validate auc.type for sparse AUC and AUMC calculations.
assert_sparse_auc_type <- function(auc.type, call = rlang::caller_env()) {
  if (length(auc.type) != 1L || !is.character(auc.type) ||
      !(auc.type %in% c("AUClast", "AUCall"))) {
    rlang::abort(
      sprintf(
        paste0(
          "The sparse AUC and AUMC are calculated with auc.type ",
          "'AUClast' or 'AUCall', not '%s'"
        ),
        paste(as.character(auc.type), collapse = ", ")
      ),
      class = "pknca_error_sparse_auc_type",
      call = call
    )
  }
  invisible(auc.type)
}

# The trapezoidal weights of the mean profile for an AUC or AUMC: AUClast
# integrates to tlast, the last time with a nonzero mean (matching
# pk.calc.tlast()), and AUCall adds the triangle from tlast to the next time.
# That next time's mean is zero by the definition of tlast, so it carries no
# weight either; neither do later times. Times without weight do not enter the
# variance or its degrees of freedom.
sparse_auc_weight_type <- function(sparse_pk, auc.type) {
  assert_sparse_auc_type(auc.type)
  times <- sparse_pk_attribute(sparse_pk, "time")
  means <- sparse_pk_attribute(sparse_pk, "mean")
  idx_last <- max(c(0L, which(!(means %in% c(NA, 0)))))
  idx_end <-
    if (auc.type == "AUCall") {
      min(idx_last + 1L, length(times))
    } else {
      idx_last
    }
  weights <- rep(0, length(times))
  if (idx_end > 1L) {
    half_diff_times <- diff(times[seq_len(idx_end)]) / 2
    weights[seq_len(idx_end)] <-
      c(0, half_diff_times) + c(half_diff_times, 0)
  }
  weights[seq_along(weights) > idx_last] <- 0
  sparse_pk_attribute(sparse_pk = sparse_pk, weight = weights)
}

# The times of a sparse_pk object that enter the variance of an estimate:  those
# with a nonzero weight and measured concentrations (an imputed concentration is
# known, so it has no variance)
sparse_pk_weighted <- function(sparse_pk) {
  imputed <- vapply(X = sparse_pk, FUN = function(current_time) isTRUE(current_time$imputed), FUN.VALUE = TRUE)
  ret <- sparse_pk[sparse_pk_attribute(sparse_pk, "weight") != 0 & !imputed]
  class(ret) <- class(sparse_pk)
  ret
}

#' Sparse AUC or AUMC with its standard error, to tlast or to infinity
#'
#' The estimate is the AUClast (or AUMClast) of the mean profile, plus with
#' `extrapolate = TRUE` its extrapolation from tlast with `lambda.z`:
#' \eqn{C_{last}/\lambda_z} for the AUC (Yuan 1993) and \eqn{t_{last}
#' C_{last}/\lambda_z + C_{last}/\lambda_z^2} for the AUMC, where
#' \eqn{C_{last}} is the mean concentration at tlast.  Both are linear in the
#' means at each time (the moment means \eqn{t_i \bar{y}_i} for the AUMC), so
#' the variance is that of [var_sparse_auc()] (or [var_sparse_aumc()]) with the
#' trapezoidal weights plus the extrapolation weight at tlast.
#'
#' With `lambda_z_se = "none"` (Yuan 1993), `lambda.z` is treated as known.  With
#' `"delta"`, its uncertainty is added with the delta method:  `lambda.z` is minus
#' the least-squares slope of the log mean concentrations on time over the
#' half-life points, \eqn{\lambda_z = -\sum_j c_j \log \bar{y}_j} with
#' \eqn{c_j = (t_j - \bar{t})/\sum_k (t_k - \bar{t})^2}, so the estimate is a
#' smooth function of the means, and its gradient takes the place of the weights.
#' For the AUC, the weight of the mean at time \eqn{j} is
#' \deqn{w_j + \frac{\delta_{j,last}}{\lambda_z} + \frac{C_{last}}{\lambda_z^2} \frac{c_j}{\bar{y}_j}.}
#' The gradient covers the covariance of `lambda.z` with \eqn{C_{last}} and the
#' AUClast, which come from the same samples.  The half-life points are taken as
#' fixed:  the uncertainty of choosing them is not included.
#'
#' The area starts at time 0.  Without a concentration at time 0 (measured or
#' imputed), the result is `NA`, except when `0` is in `bolus_times` (an IV
#' bolus at time 0) or when a non-missing `start_conc` is supplied (as for an
#' IV infusion).  At an IV bolus at time 0, when time 0 is absent or its mean
#' is zero (as an imputed zero is) or not above the next mean (a trough),
#' \eqn{C_0} is estimated from the mean profile as [pk.calc.c0()] does
#' (see `sparse_c0()`), and the AUC from time 0 to the first sample is added.
#' \eqn{C_0} is a smooth function of the means, so its gradient adds to the
#' weights of the means it comes from.  The AUMC from time 0 to the first sample
#' is \eqn{t_1^2 \bar{y}_1/2} with the linear trapezoidal rule whatever
#' \eqn{C_0} is, so \eqn{C_0} does not change the AUMC.  When `bolus_times`
#' includes later IV boluses inside the interval, the profile is split at each
#' interior bolus; without a concentration directly before the bolus (other than
#' a post-bolus sample, unless the preceding piece ends in BLQ), the gap is
#' extrapolated to the bolus with `lambda.z` (including that contribution in
#' the standard error), and `NA` is returned without a half-life.
#'
#' @param moment Calculate the AUMC (`TRUE`) or the AUC (`FALSE`)?
#' @param extrapolate Extrapolate to infinity (`TRUE`) or stop at tlast
#'   (`FALSE`)?
#' @param auc.type Without extrapolation, `"AUClast"` or `"AUCall"` (see
#'   [pk.calc.sparse_auc()])
#' @param bolus_times Numeric vector of IV bolus times relative to the interval
#'   start (`0`).  Empty (`numeric(0)`, default) means no IV boluses.
#' @param dose_times Numeric vector of all dose times relative to the interval
#'   start (`0`), used to tell whether a dose precedes an interior IV bolus
#'   (defaults to `bolus_times`).
#' @param start_conc Optional numeric concentration to place at time `0` as a
#'   known (zero-variance) value when `0` is not in `bolus_times` and the first
#'   sample is after time `0` (used for IV infusions without a time-0 sample).
#' @param start_exclude Optional exclusion/warning message used when
#'   `time_first > 0`, `0` is not in `bolus_times`, and `start_conc` is `NA`
#'   (used when dose-aware interpolation at the infusion start returns `NA`).
#' @param time_offset Interval start time added to relative bolus times when
#'   formatting exclusion reasons (default `0`).
#' @param lambda_z_se How the standard error accounts for `lambda.z` (see
#'   Details and the `sparse_lambda_z_se` option of [PKNCA.options()])
#' @inheritParams pk.calc.sparse_auc
#' @inheritParams pk.calc.half.life
#' @param lambda.z The elimination rate of the mean profile
#' @param lambda.z.time.first,lambda.z.time.last,lambda.z.n.points The first
#'   and last time and the number of points of the half-life fit to the mean
#'   profile (used with `lambda_z_se = "delta"`).  When `lambda.z.n.points` is
#'   `NA`, the estimate is returned with the standard error and degrees of
#'   freedom `NA` and a `pknca_warning_sparse_lambda_z_points` warning.
#' @returns A list with the `estimate`, its standard error (`se`), the
#'   degrees of freedom (`df`), and the method used for \eqn{C_0}
#'   (`c0_method`, `NA` when \eqn{C_0} was not back-extrapolated)
#' @references
#' Yuan J. Estimation of variance for AUC in animal studies.  Journal of
#' Pharmaceutical Sciences.  1993;82(7):761-763. doi:10.1002/jps.2600820718
#'
#' Wolfsegger MJ, Jaki T.  Estimation of AUC from 0 to infinity in serial
#' sacrifice designs.  Journal of Pharmacokinetics and Pharmacodynamics.
#' 2005;32(5-6):757-766.  doi:10.1007/s10928-005-0044-0  (The AUC to infinity
#' with `lambda.z` fit to the time points after the trapezoidal sum, so the two
#' are independent; the delta method here uses the same samples for both and
#' their covariance.)
#'
#' Jaki T, Wolfsegger MJ.  Non-compartmental estimation of pharmacokinetic
#' parameters for flexible sampling designs.  Statistics in Medicine.
#' 2012;31(11-12):1059-1073.  doi:10.1002/sim.4386
#' @keywords Internal
#' @noRd
sparse_auxc_obs <- function(conc, time, subject, lambda.z = NA,
                            lambda.z.time.first = NA, lambda.z.time.last = NA,
                            lambda.z.n.points = NA,
                            moment = FALSE, extrapolate = TRUE, auc.type = "AUClast",
                            bolus_times = numeric(0), dose_times = bolus_times,
                            start_conc = NA_real_,
                            start_exclude = NULL, time_offset = 0,
                            lambda_z_se = "delta",
                            hl_method = "log-linear",
                            conc.blq = NULL, options = list(),
                            .call = rlang::caller_env()) {
  if (!extrapolate) {
    assert_sparse_auc_type(auc.type, call = .call)
  }
  na_ret <- list(
    estimate = NA_real_,
    se = NA_real_,
    df = NA_real_,
    c0_method = NA_character_,
    used_hl = FALSE
  )
  conc.na <- PKNCA.choose.option(name = "conc.na", options = options)
  sparse_pk <- as_sparse_pk(conc = conc, time = time, subject = subject)
  assert_conc_na_drop(
    conc = conc,
    conc.na = conc.na,
    context = "Sparse AUC and AUMC calculation",
    class = "pknca_error_sparse_conc_na_numeric",
    call = .call
  )
  # Drop predose (negative) times so the estimate and its standard error cover
  # [0, Inf), matching pk.calc.auxc()'s default interval.
  if (length(sparse_pk) > 0L) {
    times_raw <- sparse_pk_attribute(sparse_pk, "time")
    sparse_pk <- sparse_pk[times_raw >= 0]
    class(sparse_pk) <- "sparse_pk"
  }
  if (length(sparse_pk) == 0L) {
    na_ret$estimate <- structure(
      NA_real_,
      exclude = "No data for AUC calculation"
    )
    return(na_ret)
  }
  sparse_pk <- sparse_mean(
    sparse_pk = sparse_pk,
    sparse_mean_method = "arithmetic mean, <=50% BLQ"
  )
  if (is.null(bolus_times)) {
    bolus_times <- numeric(0)
  }
  bolus_at_zero <- any(bolus_times == 0)
  inner_boluses <- sort(unique(bolus_times[bolus_times > 0]))
  raw_times <- sparse_pk_attribute(sparse_pk, "time")
  raw_means <- sparse_pk_attribute(sparse_pk, "mean")
  sparse_pk <-
    sparse_clean_blq(
      sparse_pk = sparse_pk,
      conc.blq = conc.blq,
      options = options,
      time.dose = inner_boluses
    )
  if (length(sparse_pk) == 0L) {
    na_ret$estimate <- structure(
      NA_real_,
      exclude = "No data for AUC calculation"
    )
    return(na_ret)
  }
  if (length(sparse_pk) == 1L) {
    na_ret$estimate <-
      structure(
        NA_real_,
        exclude = paste0(
          "AUC cannot be calculated with only one measured concentration"
        )
      )
    return(na_ret)
  }
  # The area starts at time 0 (the start of the interval in pk.nca()), as for
  # the sparse AUClast
  times <- sparse_pk_attribute(sparse_pk, "time")
  time_first <- min(times)
  means <- sparse_pk_attribute(sparse_pk, "mean")
  pb_times <-
    if (length(inner_boluses) > 0L) {
      pb_mask <- post_bolus_sample_mask(
        conc = means,
        time = times,
        time.dose = inner_boluses,
        route = rep("intravascular", length(inner_boluses)),
        duration.dose = rep(0, length(inner_boluses)),
        include_first = TRUE,
        snap = FALSE
      )
      times[pb_mask]
    } else {
      numeric(0)
    }
  c0_at_zero <-
    pk.calc.c0.method.c0_above_c1(
      conc = means, time = times,
      time.dose = 0, check = FALSE
    )
  if (bolus_at_zero && time_first == 0 && is.na(c0_at_zero)) {
    # As in pk.calc.c0(), a mean at time 0 is C0 after an IV bolus only when
    # it is above the next mean: a zero (measured or imputed, as by
    # start_conc0) or a trough is not, so C0 is back-extrapolated.
    sparse_pk <- sparse_pk[times > 0]
    class(sparse_pk) <- "sparse_pk"
    time_first <- min(sparse_pk_attribute(sparse_pk, "time"))
  }
  c0 <- list(c0 = NA_real_, gradient = numeric(), method = NA_character_)
  if (time_first > 0 && bolus_at_zero) {
    first_c0_end <- if (length(inner_boluses) > 0L) inner_boluses[1L] else Inf
    first_end_is_pb <- is.finite(first_c0_end) && (first_c0_end %in% pb_times)
    t_sp <- sparse_pk_attribute(sparse_pk, "time")
    c0_mask <-
      if (first_end_is_pb) t_sp < first_c0_end else t_sp <= first_c0_end
    if (!any(c0_mask)) {
      na_ret$estimate <- structure(
        NA_real_,
        exclude = "No concentration after the IV bolus dose in the interval"
      )
      return(na_ret)
    }
    sub_pk_0 <- sparse_pk[c0_mask]
    class(sub_pk_0) <- "sparse_pk"
    c0 <- sparse_c0(sub_pk_0, time.dose = 0)
    # C0 enters the mean profile as a known (imputed) concentration; its
    # uncertainty is in its gradient below
    c0_entry <-
      list(list(
        time = 0,
        conc = c0$c0,
        subject = NA,
        imputed = TRUE,
        mean = c0$c0,
        mean_method = "arithmetic mean, <=50% BLQ"
      ))
    sparse_pk <- c(c0_entry, sparse_pk)
    class(sparse_pk) <- "sparse_pk"
  } else if (time_first > 0 && !is.na(start_conc)) {
    # IV infusion without a sample at time 0: insert the start concentration as
    # a known fixed point (zero variance), matching dense aucivint/auciv.
    start_entry <-
      list(list(
        time = 0,
        conc = start_conc,
        subject = NA,
        imputed = TRUE,
        mean = start_conc,
        mean_method = "arithmetic mean, <=50% BLQ"
      ))
    sparse_pk <- c(start_entry, sparse_pk)
    class(sparse_pk) <- "sparse_pk"
  } else if (time_first > 0 && !is.null(start_exclude)) {
    rlang::warn(
      start_exclude,
      class = "pknca_warning_missing_interpolated_concentrations"
    )
    na_ret$estimate <- structure(NA_real_, exclude = start_exclude)
    return(na_ret)
  } else if (time_first > 0) {
    warn_message <-
      sprintf(
        paste0(
          "Requesting an AUC range starting (0) before the first ",
          "measurement (%g) is not allowed"
        ),
        time_first
      )
    rlang::warn(warn_message, class = "pknca_warning_auc_before_first")
    na_ret$estimate <- structure(NA_real_, exclude = warn_message)
    return(na_ret)
  }
  # The extrapolation to infinity starts from tlast; the profile is already
  # cleaned above so a prepended C0 is not removed by conc.blq.
  times <- sparse_pk_attribute(sparse_pk, "time")
  means <- sparse_pk_attribute(sparse_pk, "mean")
  idx_last <- max(c(0L, which(!(means %in% c(NA, 0)))))
  if (idx_last == 0L) {
    if (extrapolate) {
      return(na_ret)
    }
    return(list(
      estimate = structure(0, exclude = "DO NOT EXCLUDE"),
      se = 0,
      df = NA_real_,
      c0_method = c0$method,
      used_hl = FALSE
    ))
  }
  if (moment) {
    # Moment means and the AUMClast of the mean profile (linear trapezoidal)
    values <- times * means
  } else {
    values <- means
  }
  auc_type_wt <- if (extrapolate) "AUClast" else auc.type
  piece_d_lambda_z <- 0
  piece_used_hl <- FALSE
  piece_t0_conc_weight <- 0
  piece_t0_idx <- NA_integer_
  if (length(inner_boluses) == 0L) {
    sparse_pk <- sparse_auc_weight_type(sparse_pk, auc.type = auc_type_wt)
    weights <- sparse_pk_attribute(sparse_pk, "weight")
    estimate <- sum(weights * values)
    if (!is.na(c0$c0) && !moment) {
      # The weight of C0 (the first trapezoid) passes to the means it comes
      # from; time 0 is first, and the gradient is over the measured times
      # after it.
      n_grad <- length(c0$gradient)
      idx_grad <- seq.int(2L, 1L + n_grad)
      weights[idx_grad] <- weights[idx_grad] + weights[1L] * c0$gradient
    }
  } else {
    piece_res <- sparse_auxc_inner_boluses(
      sparse_pk = sparse_pk,
      times = times,
      means = means,
      values = values,
      c0_start = c0,
      inner_boluses = inner_boluses,
      dose_times = dose_times,
      pb_times = pb_times,
      moment = moment,
      auc_type_wt = auc_type_wt,
      lambda.z = lambda.z,
      raw_times = raw_times,
      raw_means = raw_means,
      time_offset = time_offset
    )
    if (!is.null(piece_res$exclude)) {
      na_ret$estimate <- structure(NA_real_, exclude = piece_res$exclude)
      na_ret$used_hl <- isTRUE(piece_res$used_hl)
      return(na_ret)
    }
    estimate <- piece_res$estimate
    weights <- piece_res$weights
    piece_d_lambda_z <- piece_res$d_lambda_z
    piece_used_hl <- isTRUE(piece_res$used_hl)
    piece_t0_conc_weight <- piece_res$t0_conc_weight
    piece_t0_idx <- piece_res$t0_idx
  }
  if (extrapolate) {
    if (is.na(lambda.z) || lambda.z <= 0) {
      na_ret$used_hl <- TRUE
      return(na_ret)
    }
    tlast <- times[idx_last]
    extrapolation_weight <-
      if (moment) {
        1/lambda.z + 1/(tlast*lambda.z^2)
      } else {
        1/lambda.z
      }
    estimate <- estimate + values[idx_last]*extrapolation_weight
    weights[idx_last] <- weights[idx_last] + extrapolation_weight
  }
  used_hl <- extrapolate || piece_used_hl
  if (used_hl && lambda_z_se == "delta") {
    if (hl_method != "log-linear") {
      rlang::warn(
        "The delta-method standard error for lambda.z needs the log-linear half-life (the hl_method option), so it is not calculated",
        class = "pknca_warning_sparse_lambda_z_se_hl_method"
      )
      return(list(
        estimate = estimate, se = NA_real_, df = NA_real_,
        c0_method = c0$method, used_hl = used_hl
      ))
    }
    # The half-life points of the mean profile (the half-life is fit to the
    # positive means from lambda.z.time.first through lambda.z.time.last)
    tolerance <- sqrt(.Machine$double.eps)*max(1, abs(times))
    idx_hl <-
      which(
        times >= lambda.z.time.first - tolerance &
          times <= lambda.z.time.last + tolerance &
          means > 0
      )
    if (is.na(lambda.z.n.points)) {
      rlang::warn(
        "The number of half-life points is missing, so the delta-method standard error is not calculated",
        class = "pknca_warning_sparse_lambda_z_points"
      )
      return(list(
        estimate = estimate, se = NA_real_, df = NA_real_,
        c0_method = c0$method, used_hl = used_hl
      ))
    }
    if (length(idx_hl) != lambda.z.n.points) {
      rlang::warn(
        sprintf(
          "The %d half-life points of the mean profile could not be identified (%d positive means are between %g and %g), so the delta-method standard error is not calculated",
          lambda.z.n.points, length(idx_hl), lambda.z.time.first, lambda.z.time.last
        ),
        class = "pknca_warning_sparse_lambda_z_points"
      )
      return(list(
        estimate = estimate, se = NA_real_, df = NA_real_,
        c0_method = c0$method, used_hl = used_hl
      ))
    }
    time_hl <- times[idx_hl]
    slope_weights <- (time_hl - mean(time_hl))/sum((time_hl - mean(time_hl))^2)
    # d(estimate)/d(lambda.z) times d(lambda.z)/d(value_j) = -c_j/value_j; the
    # log of a moment mean differs from the log of the mean by the constant
    # log(t_j), so the same holds for moment means
    d_estimate_d_lambda_z <- piece_d_lambda_z
    if (extrapolate) {
      d_tail <-
        if (moment) {
          -values[idx_last]*(1/lambda.z^2 + 2/(tlast*lambda.z^3))
        } else {
          -values[idx_last]/lambda.z^2
        }
      d_estimate_d_lambda_z <- d_estimate_d_lambda_z + d_tail
    }
    weights[idx_hl] <-
      weights[idx_hl] + d_estimate_d_lambda_z*(-slope_weights/values[idx_hl])
  }
  if (moment && piece_t0_conc_weight != 0) {
    # Moment weights scale each concentration by `times`; adding the time-0
    # concentration derivative directly avoids dividing by zero at `t = 0`.
    conc_weights <- weights * times
    conc_weights[piece_t0_idx] <-
      conc_weights[piece_t0_idx] + piece_t0_conc_weight
    sparse_pk <- sparse_pk_attribute(sparse_pk, weight = conc_weights)
    variance <- var_sparse_auc(sparse_pk)
  } else {
    sparse_pk <- sparse_pk_attribute(sparse_pk, weight = weights)
    variance <-
      if (moment) {
        var_sparse_aumc(sparse_pk)
      } else {
        var_sparse_auc(sparse_pk)
      }
  }
  list(
    estimate = estimate,
    se = sqrt(as.numeric(variance)),
    df = attr(variance, "df"),
    c0_method = c0$method,
    used_hl = used_hl
  )
}

#' The concentration at time 0 of a sparse mean profile after an IV bolus
#'
#' The methods of [pk.calc.c0()] are tried in its default order on the mean
#' profile (`"c0_above_c1"` does not apply, since there is no concentration at
#' time 0):
#' `"logslope"`, `"c1"`, `"cmin"`, then `"set0"`.  The first that gives a value
#' is used, with its gradient with respect to the means.  With `"logslope"`,
#' \eqn{C_0 = \bar{y}_1 (\bar{y}_1/\bar{y}_2)^{t_1/(t_2 - t_1)}}, so
#' \eqn{\partial C_0/\partial \bar{y}_1 = C_0 t_2/((t_2 - t_1)\bar{y}_1)} and
#' \eqn{\partial C_0/\partial \bar{y}_2 = -C_0 t_1/((t_2 - t_1)\bar{y}_2)}.
#'
#' @param sparse_pk A sparse_pk object with means (from [sparse_mean()]) and no
#'   time 0
#' @returns A list with `c0`, its `gradient` with respect to the means of
#'   `sparse_pk`, and the `method` used
#' @keywords Internal
#' @noRd
sparse_c0 <- function(sparse_pk, time.dose = 0) {
  times <- sparse_pk_attribute(sparse_pk, "time")
  means <- sparse_pk_attribute(sparse_pk, "mean")
  gradient <- rep(0, length(means))
  for (method in c("logslope", "c1", "cmin", "set0")) {
    c0 <-
      c0_first_method(
        conc = means, time = times, time.dose = time.dose, method = method
      )
    if (!is.na(c0)) {
      break
    }
  }
  if (method == "logslope") {
    dt1 <- times[1L] - time.dose
    dt2 <- times[2L] - time.dose
    gradient[1L] <- c0 * dt2 / ((dt2 - dt1) * means[1L])
    gradient[2L] <- -c0 * dt1 / ((dt2 - dt1) * means[2L])
  } else if (method == "c1") {
    gradient[1L] <- 1
  } else if (method == "cmin" && c0 > 0) {
    # A mean of zero is set by the BLQ rule, not estimated, so it has no gradient
    gradient[which.min(means)] <- 1
  }
  list(c0 = c0, gradient = gradient, method = method)
}

# Exponential AUC or AUMC integral from `t_e` (mean `c_e`) to interior IV bolus
# `t_hi` using `lambda.z`, with the weight on `values[idx_e]` (`c_e` for AUC,
# `t_e * c_e` for AUMC) and the derivative with respect to `lambda.z`.
sparse_piece_extrapolate_bolus <- function(c_e, t_e, t_hi, lambda.z, moment) {
  delta <- t_hi - t_e
  exp_d <- exp(-lambda.z * delta)
  if (moment) {
    d_c_e <- (t_e - t_hi * exp_d) / lambda.z + (1 - exp_d) / lambda.z^2
    est <- c_e * d_c_e
    wt <- if (t_e > 0) d_c_e / t_e else 0
    d_lz <- c_e * (
      (t_hi * (1 + lambda.z * delta) * exp_d - t_e) / lambda.z^2 +
        ((2 + lambda.z * delta) * exp_d - 2) / lambda.z^3
    )
  } else {
    d_c_e <- (1 - exp_d) / lambda.z
    wt <- d_c_e
    est <- c_e * d_c_e
    d_lz <- c_e * ((1 + lambda.z * delta) * exp_d - 1) / lambda.z^2
  }
  list(estimate = est, weight = wt, d_c_e = d_c_e, d_lambda_z = d_lz)
}

# Piecewise linear-trapezoidal estimate and delta-method weights when one or
# more IV boluses fall inside the interval (at `inner_boluses > 0`).
sparse_auxc_inner_boluses <- function(sparse_pk, times, means, values,
                                      c0_start, inner_boluses,
                                      dose_times = inner_boluses,
                                      pb_times, moment, auc_type_wt,
                                      lambda.z = NA,
                                      raw_times = NULL, raw_means = NULL,
                                      time_offset = 0) {
  bounds <- c(0, inner_boluses, Inf)
  n_pieces <- length(bounds) - 1L
  weights <- rep(0, length(sparse_pk))
  estimate <- 0
  d_lambda_z <- 0
  used_hl <- FALSE
  t0_conc_weight <- 0
  t0_idx <- NA_integer_
  for (k in seq_len(n_pieces)) {
    t_lo <- bounds[k]
    t_hi <- bounds[k + 1L]
    is_last <- k == n_pieces
    hi_is_pb <- is.finite(t_hi) && (t_hi %in% pb_times)
    in_hi <- if (hi_is_pb) times < t_hi else times <= t_hi
    piece_wt_type <-
      if (!is_last && identical(auc_type_wt, "AUClast") &&
          any(means[times > t_hi] > 0, na.rm = TRUE)) {
        "AUCall"
      } else {
        auc_type_wt
      }
    is_first <- k == 1L
    if (is_first) {
      piece_idx <- which(times >= t_lo & in_hi)
    } else {
      idx_after <- which(times > t_lo & in_hi)
      if (length(idx_after) == 0L) {
        return(list(
          exclude = "No concentration after the IV bolus dose in the interval"
        ))
      }
      idx_at <- which(times == t_lo)
      c0_at <- pk.calc.c0.method.c0_above_c1(
        conc = means[c(idx_at, idx_after)],
        time = times[c(idx_at, idx_after)],
        time.dose = t_lo, check = FALSE
      )
      piece_idx <- if (!is.na(c0_at)) c(idx_at, idx_after) else idx_after
    }
    needs_extrap <- FALSE
    append_zero_end <- FALSE
    if (!is_last) {
      p_times <- times[piece_idx]
      p_means <- means[piece_idx]
      has_prebolus <- !hi_is_pb && any(p_times == t_hi)
      earlier_doses <- dose_times[dose_times < t_hi]
      has_earlier_dose <- length(earlier_doses) > 0L
      if (!has_earlier_dose) {
        if (length(piece_idx) == 0L || all(p_means %in% c(0, NA))) {
          next
        }
        append_zero_end <- !has_prebolus
      } else {
        prev_dose <- max(earlier_doses)
        ends_blq <- auxciv_piece_ends_blq(
          p_times = p_times, p_conc = p_means,
          t_lo = prev_dose, t_hi = t_hi,
          raw_times = raw_times, raw_conc = raw_means, hi_is_pb = hi_is_pb
        )
        if (!has_prebolus && !ends_blq) {
          has_after <- length(piece_idx) > 0L && any(p_times > prev_dose)
          if (!has_after || is.na(lambda.z) || lambda.z <= 0) {
            return(list(
              exclude = auxciv_missing_prebolus_reason(t_hi + time_offset),
              used_hl = has_after
            ))
          }
          needs_extrap <- TRUE
        }
      }
    }
    if (is_first) {
      if (append_zero_end) {
        end_entry <- list(list(
          time = t_hi, conc = 0, subject = NA, imputed = TRUE,
          mean = 0, mean_method = "arithmetic mean, <=50% BLQ"
        ))
        sub_pk <- c(sparse_pk[piece_idx], end_entry)
        class(sub_pk) <- "sparse_pk"
        sub_pk <- sparse_auc_weight_type(sub_pk, auc.type = piece_wt_type)
        w_p <- sparse_pk_attribute(sub_pk, "weight")[seq_along(piece_idx)]
        estimate <- estimate + sum(w_p * values[piece_idx])
        weights[piece_idx] <- weights[piece_idx] + w_p
      } else if (length(piece_idx) >= 2L) {
        sub_pk <- sparse_pk[piece_idx]
        class(sub_pk) <- "sparse_pk"
        sub_pk <- sparse_auc_weight_type(sub_pk, auc.type = piece_wt_type)
        w_p <- sparse_pk_attribute(sub_pk, "weight")
        estimate <- estimate + sum(w_p * values[piece_idx])
        weights[piece_idx] <- weights[piece_idx] + w_p
        if (!is.na(c0_start$c0) && !moment) {
          n_grad <- length(c0_start$gradient)
          idx_g <- piece_idx[seq.int(2L, 1L + n_grad)]
          weights[idx_g] <- weights[idx_g] + w_p[1L] * c0_start$gradient
        }
      }
    } else if (!is.na(c0_at)) {
      sub_pk <- sparse_pk[piece_idx]
      class(sub_pk) <- "sparse_pk"
      sub_pk <- sparse_auc_weight_type(sub_pk, auc.type = piece_wt_type)
      w_p <- sparse_pk_attribute(sub_pk, "weight")
      estimate <- estimate + sum(w_p * values[piece_idx])
      weights[piece_idx] <- weights[piece_idx] + w_p
    } else {
      sub_after <- sparse_pk[idx_after]
      class(sub_after) <- "sparse_pk"
      c0_k <- sparse_c0(sub_after, time.dose = t_lo)
      c0_entry <- list(list(
        time = t_lo,
        conc = c0_k$c0,
        subject = NA,
        imputed = TRUE,
        mean = c0_k$c0,
        mean_method = "arithmetic mean, <=50% BLQ"
      ))
      sub_pk <- c(c0_entry, sub_after)
      class(sub_pk) <- "sparse_pk"
      sub_pk <- sparse_auc_weight_type(sub_pk, auc.type = piece_wt_type)
      w_p <- sparse_pk_attribute(sub_pk, "weight")
      val_c0 <- if (moment) t_lo * c0_k$c0 else c0_k$c0
      estimate <- estimate + w_p[1L] * val_c0 +
        sum(w_p[-1L] * values[idx_after])
      grad_scale <- if (moment) t_lo / times[idx_after] else 1
      weights[idx_after] <-
        weights[idx_after] + w_p[-1L] + w_p[1L] * grad_scale * c0_k$gradient
    }
    if (needs_extrap) {
      used_hl <- TRUE
      idx_e <- piece_idx[length(piece_idx)]
      ext <- sparse_piece_extrapolate_bolus(
        c_e = means[idx_e], t_e = times[idx_e], t_hi = t_hi,
        lambda.z = lambda.z, moment = moment
      )
      estimate <- estimate + ext$estimate
      if (moment && times[idx_e] == 0) {
        t0_conc_weight <- t0_conc_weight + ext$d_c_e
        t0_idx <- idx_e
      } else {
        weights[idx_e] <- weights[idx_e] + ext$weight
      }
      d_lambda_z <- d_lambda_z + ext$d_lambda_z
    }
  }
  list(
    estimate = estimate,
    weights = weights,
    d_lambda_z = d_lambda_z,
    used_hl = used_hl,
    t0_conc_weight = t0_conc_weight,
    t0_idx = t0_idx,
    exclude = NULL
  )
}

#' Calculate the variance for the AUC of sparsely sampled PK
#'
#' Equation 7.vii in Nedelman and Jia, 1998 is used for this calculation:
#'
#' \deqn{var\left(\hat{AUC}\right) = \sum\limits_{i=0}^m\left(\frac{w_i^2 s_i^2}{r_i}\right) + 2\sum\limits_{i<j}\left(\frac{w_i w_j r_{ij} s_{ij}}{r_i r_j}\right)}{var(AUC) = sum_(i=0)^(m) ((w_i^2 * s_i^2)/(r_i) + + 2*sum_(i<j)((w_i * w_j * r_ij * s_ij)/(r_i * r_j))}
#'
#' The degrees of freedom are the Satterthwaite approximation of equation 6 of
#' the same paper for any sampling design, including subjects with more than
#' one sample (see the `"df"` attribute of the return value and Details of
#' [cov_holder()] for the covariance).
#'
#' When the animals form groups sampled at exactly the same times, with no time
#' sampled in more than one group (serial sacrifice, batch, and complete
#' designs), the same variance and degrees of freedom are calculated from the
#' weighted sum of each animal's samples, which is much faster for many
#' animals.  For serial sacrifice, the degrees of freedom are then equation 6a
#' of Nedelman, Gibiansky, and Lau (1995).  Jaki and Wolfsegger (2009) give an
#' estimator and asymptotic variance of the AUC to the last time for the same
#' three designs.
#'
#' @inheritParams sparse_pk_attribute
#' @returns The variance of the AUC estimate with a `"df"` attribute containing
#'   its degrees of freedom.
#' @references
#' Nedelman JR, Jia X. An extension of Satterthwaite’s approximation applied to
#' pharmacokinetics. Journal of Biopharmaceutical Statistics. 1998;8(2):317-328.
#' doi:10.1080/10543409808835241
#'
#' Holder DJ. Comments on Nedelman and Jia’s Extension of Satterthwaite’s
#' Approximation Applied to Pharmacokinetics. Journal of Biopharmaceutical
#' Statistics. 2001;11(1-2):75-79. doi:10.1081/BIP-100104199
#'
#' Nedelman JR, Gibiansky E, Lau DTW.  Applying Bailer's method for AUC
#' confidence intervals to sparse sampling.  Pharmaceutical Research.
#' 1995;12(1):124-128.
#'
#' Jaki T, Wolfsegger MJ.  A theoretical framework for estimation of AUCs in
#' complete and incomplete sampling designs.  Statistics in Biopharmaceutical
#' Research.  2009;1(2):176-184.  doi:10.1198/sbr.2009.0025
#' @export
var_sparse_auc <- function(sparse_pk) {
  # Times with no weight in the AUC or an imputed (known) concentration do not
  # contribute to its variance
  sparse_pk <- sparse_pk_weighted(sparse_pk)
  if (length(sparse_pk) == 0) {
    return(structure(0, df = NA_real_))
  }
  var_sparse_weighted_sum(sparse_pk)
}

# The variance of the weighted sum of the means, sum_i w_i ybar_i (equation
# 7.vii of Nedelman and Jia 1998), with its Satterthwaite degrees of freedom.
# `sparse_pk` has the weights and the means of the values (concentrations for
# the AUC, or moments t*C for the AUMC).
#
# When the animals form strata sampled at exactly the same times, with no time
# sampled in more than one stratum (serial sacrifice, batch, and complete
# designs), Holder's covariance within a stratum is the sample covariance, so
# the variance is sum_b a_b with a_b = s_b^2/n_b, where s_b^2 is the sample
# variance of the animals' weighted sums sum_i w_i y_i over the n_b animals of
# stratum b, and the degrees of freedom are (sum_b a_b)^2/sum_b (a_b^2/(n_b - 1))
# (equation 6a of Nedelman, Gibiansky, and Lau 1995 for serial sacrifice).
# This equals the general calculation below without its matrices over every
# pair of measurements.
var_sparse_weighted_sum <- function(sparse_pk) {
  weights <- sparse_pk_attribute(sparse_pk, "weight")
  strata <- sparse_pk_strata(sparse_pk)
  if (!is.null(strata)) {
    a <- numeric(length(strata))
    n <- integer(length(strata))
    for (idx_stratum in seq_along(strata)) {
      subjects <- strata[[idx_stratum]]$subjects
      weighted_sum <- rep(0, length(subjects))
      for (idx_time in strata[[idx_stratum]]$times) {
        current <- sparse_pk[[idx_time]]
        weighted_sum <- weighted_sum + weights[idx_time]*current$conc[match(subjects, as.character(current$subject))]
      }
      n[idx_stratum] <- length(subjects)
      a[idx_stratum] <- stats::var(weighted_sum)/n[idx_stratum]
    }
    ret <- sum(a)
    denom <- sum(a^2 / (n - 1))
    attr(ret, "df") <-
      if (anyNA(a) || denom == 0) NA_real_ else sum(a)^2 / denom
    return(ret)
  }
  covariance <- cov_holder(sparse_pk)
  ret <- 0
  for (idx1 in seq_along(sparse_pk)) {
    n_idx1 <- length(unique(sparse_pk[[idx1]]$subject))
    ret <-
      ret +
      weights[idx1]^2*covariance[idx1, idx1]/n_idx1
    for (idx2 in seq_len(idx1 - 1)) {
      n_idx2 <- length(unique(sparse_pk[[idx2]]$subject))
      n_both <- length(unique(intersect(sparse_pk[[idx1]]$subject, sparse_pk[[idx2]]$subject)))
      ret <-
        ret +
        2*weights[idx1]*weights[idx2]*n_both*covariance[idx1, idx2]/(n_idx1*n_idx2)
    }
  }
  attr(ret, "df") <-
    sparse_satterthwaite_df(sparse_pk = sparse_pk, weights = weights, covariance = covariance)
  ret
}

# The strata of animals sampled at exactly the same times (each a list of the
# time indices and the subjects), when no time is sampled in more than one
# stratum and every time's mean is the mean of its values; NULL otherwise.  A
# mean set to zero by the BLQ rule of sparse_mean() is not the sample mean
# that the stratum calculation of var_sparse_weighted_sum() centers on.
sparse_pk_strata <- function(sparse_pk) {
  subjects <- lapply(sparse_pk, `[[`, "subject")
  for (idx in seq_along(sparse_pk)) {
    if (anyNA(subjects[[idx]]) || anyDuplicated(subjects[[idx]]) > 0 ||
        !identical(sparse_pk[[idx]]$mean, mean(sparse_pk[[idx]]$conc))) {
      return(NULL)
    }
  }
  time_idx <- rep(seq_along(sparse_pk), lengths(subjects))
  subject <- as.character(unlist(subjects))
  # The times of each subject, in order, as one string
  signature <- vapply(split(time_idx, subject), FUN = paste, collapse = ",", FUN.VALUE = "")
  time_signature <- unique(data.frame(time_idx = time_idx, signature = signature[subject]))
  if (anyDuplicated(time_signature$time_idx) > 0) {
    # A time is sampled in more than one stratum
    return(NULL)
  }
  ret <- list()
  for (current_signature in unique(signature)) {
    ret[[length(ret) + 1]] <-
      list(
        times = time_signature$time_idx[time_signature$signature == current_signature],
        subjects = names(signature)[signature == current_signature]
      )
  }
  ret
}

#' Satterthwaite degrees of freedom for the variance of a sparse AUC or AUMC
#'
#' The variance estimate is a quadratic form in the individual measurements,
#' \eqn{\hat{V} = y^T M y} with
#' \eqn{M = (I - P)^T \Delta B \Delta (I - P)} in the notation of equation 6 of
#' Nedelman and Jia (1998):  \eqn{(I - P)} subtracts the mean at each time, and
#' \eqn{B} pairs the measurements of each subject with the weights
#' \eqn{A_{ij} = w_i w_j r_{ij} / (r_i r_j h_{ij})}, where \eqn{h_{ij}} is the
#' divisor of Holder's covariance (see [cov_holder()]) and \eqn{A_{ij} = 0} where
#' fewer than two subjects are sampled at both times (where [cov_holder()] gives
#' 0).  With \eqn{\Omega} the covariance of the measurements (`covariance` for
#' the measurements of one subject, 0 between subjects), the degrees of freedom
#' are \eqn{2 E^2 / V} with \eqn{E = tr(M\Omega)}, which equals the variance
#' estimate, and \eqn{V = 2 tr(M\Omega M\Omega)}.  When each subject has one
#' sample, this is equation 6a of Nedelman, Gibiansky, and Lau (1995).
#'
#' The matrices have one row per measurement, so they are only built for the
#' measurements of one group.
#'
#' @inheritParams sparse_pk_attribute
#' @param weights The weight of each time in the estimate (such as the
#'   trapezoidal weights)
#' @param covariance The covariance matrix of the times from [cov_holder()]
#' @returns The degrees of freedom, or `NA` if a time has fewer than two
#'   subjects (when its variance cannot be estimated)
#' @references
#' Nedelman JR, Jia X. An extension of Satterthwaite’s approximation applied to
#' pharmacokinetics. Journal of Biopharmaceutical Statistics. 1998;8(2):317-328.
#' doi:10.1080/10543409808835241
#'
#' Nedelman JR, Gibiansky E, Lau DTW. Applying Bailer’s method for AUC
#' confidence intervals to sparse sampling. Pharmaceutical Research.
#' 1995;12(1):124-128.
#' @keywords Internal
#' @noRd
sparse_satterthwaite_df <- function(sparse_pk, weights, covariance) {
  if (anyNA(covariance)) {
    return(NA_real_)
  }
  n_times <- length(sparse_pk)
  subject <- unlist(lapply(sparse_pk, `[[`, "subject"))
  time_idx <- rep(seq_len(n_times), lengths(lapply(sparse_pk, `[[`, "subject")))
  # Subjects at each time (r_i) and at both of two times (r_ij)
  incidence <- unclass(table(factor(time_idx, levels = seq_len(n_times)), subject) > 0) * 1
  r_both <- incidence %*% t(incidence)
  r <- diag(r_both)
  holder_divisor <- (r_both - 1) + (1 - r_both/r) * (1 - t(t(r_both)/r))
  weight_pairs <- outer(weights, weights) * r_both / (outer(r, r) * holder_divisor)
  weight_pairs[r_both < 2] <- 0
  # One row and column per measurement
  same_subject <- outer(subject, subject, "==")
  center <- diag(length(subject)) - outer(time_idx, time_idx, "==")/r[time_idx]
  omega <- covariance[time_idx, time_idx] * same_subject
  b_matrix <- weight_pairs[time_idx, time_idx] * same_subject
  m_omega <- t(center) %*% b_matrix %*% center %*% omega
  expected <- sum(diag(m_omega))
  # tr(X X) is the sum of the elementwise product of X and its transpose
  variance <- 2 * sum(m_omega * t(m_omega))
  if (is.na(variance) || variance == 0) {
    return(NA_real_)
  }
  2 * expected^2 / variance
}

#' Calculate the covariance for two time points with sparse sampling
#'
#' The calculation follows equation A3 in Holder 2001 (see references below):
#'
#' \deqn{\hat{\sigma}_{ij} = \sum\limits_{k=1}^{r_{ij}}{\frac{\left(x_{ik} - \bar{x}_i\right)\left(x_{jk} - \bar{x}_j\right)}{\left(r_{ij} - 1\right) + \left(1 - \frac{r_{ij}}{r_i}\right)\left(1 - \frac{r_{ij}}{r_j}\right)}}}{sigma_ij = sum_(k=1)^(r_ij)((x_ik-xbar_i)(x_jk-xbar_j)/((r_ij-1)+(1-r_ij/r_i)*(1-r_ij/r_j)))}
#'
#' If \eqn{r_{ij} = 0}{r_ij = 0}, then \eqn{\hat{\sigma}_{ij}}{sigma_ij} is
#' defined as zero (rather than dividing by zero).
#'
#' Where:
#' \describe{
#'   \item{\eqn{\hat{\sigma}_{ij}}{sigma_ij}}{The covariance of times i and j}
#'   \item{\eqn{r_i}{r_i} and \eqn{r_j}{r_j}}{The number of subjects (usually animals) at times i and j, respectively}
#'   \item{\eqn{r_{ij}{r_ij}}}{The number of subjects (usually animals) at both times i and j}
#'   \item{\eqn{x_{ik}}{x_ik} and \eqn{x_{jk}}{x_jk}}{The concentration measured for animal k at times i and j, respectively}
#'   \item{\eqn{\bar{x}_i}{xbar_i} and \eqn{\bar{x}_j}{xbar_j}}{The mean of the concentrations at times i and j, respectively}
#' }
#'
#' The Cauchy-Schwartz inequality is enforced for covariances to keep
#' correlation coefficients between -1 and 1, inclusive, as described in
#' equations 8 and 9 of Nedelman and Jia 1998.
#'
#' @inheritParams sparse_pk_attribute
#' @returns A matrix with one row and one column for each element of
#'   `sparse_pk_attribute`.  The covariances are on the off diagonals, and for
#'   simplicity of use, it also calculates the variance on the diagonal
#'   elements.
#' @keywords Internal
#' @references
#' Holder DJ. Comments on Nedelman and Jia’s Extension of Satterthwaite’s
#' Approximation Applied to Pharmacokinetics. Journal of Biopharmaceutical
#' Statistics. 2001;11(1-2):75-79. doi:10.1081/BIP-100104199
#'
#' Nedelman JR, Jia X. An extension of Satterthwaite’s approximation applied to
#' pharmacokinetics. Journal of Biopharmaceutical Statistics. 1998;8(2):317-328.
#' doi:10.1080/10543409808835241
#' @export
cov_holder <- function(sparse_pk) {
  ret <-
    matrix(
      data=0,
      nrow=length(sparse_pk),
      ncol=length(sparse_pk)
    )
  
  time_means <- sparse_pk_attribute(sparse_pk, "mean")
  
  for (idx1 in seq_along(sparse_pk)) {
    # Variance on the diagonal
    ret[idx1, idx1] <- stats::var(sparse_pk[[idx1]]$conc)
    for (idx2 in seq_len(idx1 - 1)) {
      subject_idx1 <- sparse_pk[[idx1]]$subject
      subject_idx2 <- sparse_pk[[idx2]]$subject
      subject_both <- intersect(subject_idx1, subject_idx2)
      if (length(subject_both) > 1) {
        # Holder covariance on the off-diagonals when there is more than one
        # subject in both times
        cov_ij <- 0
        for (current_subject in subject_both) {
          cov_ij <-
            cov_ij +
            (sparse_pk[[idx1]]$conc[sparse_pk[[idx1]]$subject %in% current_subject] - time_means[[idx1]]) *
            (sparse_pk[[idx2]]$conc[sparse_pk[[idx2]]$subject %in% current_subject] - time_means[[idx2]])
        }
        # Apply the common denominator
        cov_ij <-
          cov_ij /
          (
            (length(subject_both) - 1) + (1 - length(subject_both)/length(subject_idx1))*(1 - length(subject_both)/length(subject_idx2))
          )
        # Enforce the Cauchy-Schwartz inequality
        cov_cs <- sqrt(ret[idx1, idx1] * ret[idx2, idx2])
        if (abs(cov_ij) > cov_cs) {
          cov_ij <- sign(cov_ij)*cov_cs
        }
        # The matrix is symmetric
        ret[idx1, idx2] <- ret[idx2, idx1] <- cov_ij
      }
    }
  }
  ret
}

#' Extract the mean concentration-time profile as a data.frame
#'
#' @inheritParams sparse_pk_attribute
#' @return A data.frame with names of "conc" and "time"
#' @keywords Internal
sparse_to_dense_pk <- function(sparse_pk) {
  data.frame(
    conc=sparse_pk_attribute(sparse_pk, "mean"),
    time=sparse_pk_attribute(sparse_pk, "time")
  )
}

# Shared body for pk.calc.sparse_auc() and pk.calc.sparse_aumc(): validate
# `method` and `...`, delegate to sparse_auxc_obs(extrapolate = FALSE), and
# return the three-column data.frame with per-column "method" attributes.
sparse_auxc_direct <- function(conc, time, subject, method, auc.type,
                               moment, ..., options,
                               call = rlang::caller_env()) {
  if (!identical(method, "linear")) {
    kind <- if (moment) "AUMC" else "AUC"
    err_class <-
      if (moment) {
        "pknca_error_sparse_aumc_method"
      } else {
        "pknca_error_sparse_auc_method"
      }
    rlang::abort(
      sprintf(
        'Sparse %s calculation only supports `method = "linear"`.',
        kind
      ),
      class = err_class,
      call = call
    )
  }
  dots <- sparse_check_dots(..., call = call)
  result <-
    sparse_auxc_obs(
      conc = conc,
      time = time,
      subject = subject,
      moment = moment,
      extrapolate = FALSE,
      auc.type = auc.type,
      conc.blq = dots$conc.blq,
      options = options,
      .call = call
    )
  prefix <- if (moment) "sparse_aumc" else "sparse_auc"
  ret <-
    stats::setNames(
      data.frame(result$estimate, result$se, result$df),
      nm = paste0(prefix, c("", "_se", "_df"))
    )
  method_attr <-
    c(paste0("AUC: ", method), "Sparse: arithmetic mean, <=50% BLQ")
  for (col in names(ret)) {
    attr(ret[[col]], "method") <- method_attr
  }
  ret
}

#' Calculate AUC and related parameters using sparse NCA methods
#'
#' The AUC is calculated as:
#'
#' \deqn{AUC=\sum\limits_{i} w_i \bar{C}_i}{AUC = sum(w_i * Cbar_i)}
#'
#' Where:
#'
#' \describe{
#'   \item{\eqn{AUC}{AUC}}{is the estimated area under the concentration-time curve}
#'   \item{\eqn{w_i}{w_i}}{is the weight applied to the concentration at time i (related to the time which it affects, see [sparse_auc_weight_linear()])}
#'   \item{\eqn{\bar{C}_i}{Cbar_i}}{is the average concentration at time i}
#' }
#' @inheritParams pk.calc.auc
#' @inheritParams as_sparse_pk
#' @param ... Additional arguments.  Only `conc.blq` (see [clean.conc.blq()])
#'   is accepted here (wrappers also forward `method`, where only `"linear"`
#'   is supported); any other argument raises
#'   `pknca_error_sparse_unused_argument`.
#' @family Sparse Methods
#' @export
pk.calc.sparse_auc <- function(conc, time, subject,
                               method="linear",
                               auc.type="AUClast",
                               ...,
                               options=list()) {
  sparse_auxc_direct(
    conc = conc,
    time = time,
    subject = subject,
    method = method,
    auc.type = auc.type,
    moment = FALSE,
    ...,
    options = options
  )
}

#' @describeIn pk.calc.sparse_auc Compute the AUClast for sparse PK
#' @export
pk.calc.sparse_auclast <- function(conc, time, subject, ..., options=list()) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.sparse_auclast",
    .use_fun = "pk.calc.sparse_auc",
    .class_suffix = "sparse_auclast_change_auclast"
  )
  ret <-
    pk.calc.sparse_auc(
      conc=conc, time=time, subject=subject, ...,
      options=options,
      auc.type="AUClast"
    )
  names(ret)[names(ret) == "sparse_auc"] <- "sparse_auclast"
  ret
}

pknca_concept(pk.calc.sparse_auclast) <- "auc"

add.interval.col(
  "sparse_auclast",
  FUN=NA,
  FUN_sparse="pk.calc.sparse_auclast",
  values=c(FALSE, TRUE),
  unit_type="auc",
  pretty_name="Sparse AUClast",
  desc="Sparse AUC to last conc above LOQ",
  # Deprecated in favor of auclast's own sparse estimator (see
  # deprecated_sparse_parameters below), and computes the identical value;
  # shares its CT code (CDISC has no sparse-specific AUClast code).
  pptestcd_cdisc="AUCLST",
  pptest_cdisc="AUC to Last Nonzero Conc",
  formula="$AUC_{\\text{sparse}} = \\sum_k \\frac{\\bar{C}_k + \\bar{C}_{k+1}}{2} \\Delta t_k$",
  formula_note="Linear trapezoidal using population mean concentrations")

add.interval.col(
  "sparse_auc_se",
  FUN=NA,
  values=c(FALSE, TRUE),
  unit_type="auc",
  pretty_name="Sparse AUClast standard error",
  desc="SE of sparse AUC to last conc above LOQ",
  depends="sparse_auclast",
  # No CDISC PKPARMCD code exists for the standard error of a PK parameter
  # (real submissions carry this in SUPPPP, not as its own PP record), so this
  # is a sponsor-defined code.
  pptestcd_cdisc="SPARSEAS",
  pptest_cdisc="Sparse AUClast standard error",
  formula="$SE(AUC_{\\text{sparse}}) = \\sqrt{\\sum_{i,j} w_i w_j \\hat{\\sigma}_{ij} / n}$",
  formula_note="Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001)")

add.interval.col(
  "sparse_auc_df",
  FUN=NA,
  values=c(FALSE, TRUE),
  unit_type="count",
  pretty_name="Sparse AUClast degrees of freedom",
  desc="DF for sparse AUC to last conc above LOQ",
  depends="sparse_auclast",
  pptestcd_cdisc="SPARSEAD",
  pptest_cdisc="Sparse AUClast degrees of freedom",
  formula="$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
  formula_note="Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

# The interval-specification names that the unified sparse parameters replace.
# Each still calculates and gives the same value as its unified replacement,
# but is deprecated:  see warn_deprecated_sparse_parameters().
#
# `kel.sparse.last` maps to `kel.last` because both are 1/MRT, and
# `vz.sparse.last` maps to `vz.last` because both divide clearance by the
# terminal rate constant (`lambda.z`) fitted on the mean profile.
deprecated_sparse_parameters <- c(
  sparse_auclast = "auclast",
  sparse_auc_se = "auclast_se",
  sparse_auc_df = "auclast_df",
  sparse_aumclast = "aumclast",
  sparse_aumc_se = "aumclast_se",
  sparse_aumc_df = "aumclast_df",
  cl.sparse.last = "cl.last",
  mrt.sparse.last = "mrt.last",
  kel.sparse.last = "kel.last",
  vss.sparse.last = "vss.last",
  vz.sparse.last = "vz.last"
)

# Warn once per session for each set of deprecated parameter names an interval
# specification requests.  These are interval-specification columns rather than
# functions, so there is no function call for lifecycle to attach itself to.
warn_deprecated_sparse_parameters <- function(requested) {
  warn_deprecated_parameter_names(
    requested = requested,
    replacements = deprecated_sparse_parameters,
    new_name = c("the unified name", "the unified names"),
    class = "pknca_warning_deprecated_sparse_parameter",
    frequency_id = "pknca_deprecated_sparse"
  )
}

#' Warn that requested NCA parameter names are deprecated
#'
#' @param requested The parameter names an interval specification requests
#' @param replacements A named character vector:  the names are the deprecated
#'   parameters and the values their replacements
#' @param notes A named character vector of text to add after the replacement
#'   of a deprecated parameter (the names are deprecated parameters)
#' @param new_name How to describe the replacement, singular then plural
#' @param class The class of the warning
#' @param frequency_id The prefix of the `.frequency_id`, which is completed
#'   with the deprecated names so that each set warns once per session
#' @returns `NULL`, invisibly, after warning when any requested name is
#'   deprecated
#' @keywords Internal
#' @noRd
warn_deprecated_parameter_names <- function(requested, replacements, notes = character(),
                                            new_name, class, frequency_id) {
  deprecated <- intersect(names(replacements), requested)
  if (length(deprecated) == 0) {
    return(invisible(NULL))
  }
  note <- ifelse(deprecated %in% names(notes), notes[deprecated], "")
  rlang::warn(
    sprintf(
      "%s deprecated, and %s; use %s instead:\n%s",
      ngettext(length(deprecated), msg1="This NCA parameter is", msg2="These NCA parameters are"),
      ngettext(length(deprecated), msg1="the old name keeps working", msg2="the old names keep working"),
      ngettext(length(deprecated), msg1=new_name[1], msg2=new_name[2]),
      paste0("  ", deprecated, " -> ", replacements[deprecated], note, collapse = "\n")
    ),
    class = class,
    .frequency = "once",
    .frequency_id = paste(c(frequency_id, sort(deprecated)), collapse = "_")
  )
}

#' Is a PKNCA object used for sparse PK?
#'
#' @param object The object to see if it includes sparse PK
#' @returns `TRUE` if sparse and `FALSE` if dense (not sparse)
#' @export
is_sparse_pk <- function(object) {
  UseMethod("is_sparse_pk")
}

#' Calculate the variance for the AUMC of sparsely sampled PK
#'
#' This function calculates the variance of the area under the first moment
#' curve (AUMC) for sparse PK data. It follows the same methodology as
#' [var_sparse_auc()] but applies to the moment curve (time × concentration).
#'
#' Equation 7.vii in Nedelman and Jia, 1998 is adapted for AUMC:
#'
#' \deqn{var\left(\hat{AUMC}\right) = \sum\limits_{i=0}^m\left(\frac{w_i^2 s_i^2}{r_i}\right) + 2\sum\limits_{i<j}\left(\frac{w_i w_j r_{ij} s_{ij}}{r_i r_j}\right)}{var(AUMC) = sum_(i=0)^(m) ((w_i^2 * s_i^2)/(r_i) + + 2*sum_(i<j)((w_i * w_j * r_ij * s_ij)/(r_i * r_j))}
#'
#' where the variance and covariance terms are calculated on the moment curve
#' (time × concentration) rather than concentration alone.
#'
#' The degrees of freedom are calculated as described in equation 6 of the same
#' paper, reusing the structure from [var_sparse_auc()].
#'
#' @inheritParams sparse_pk_attribute
#' @returns The variance of the AUMC estimate with a "df" attribute containing
#'   the degrees of freedom
#' @references
#' Nedelman JR, Jia X. An extension of Satterthwaite's approximation applied to
#' pharmacokinetics. Journal of Biopharmaceutical Statistics. 1998;8(2):317-328.
#' doi:10.1080/10543409808835241
#' @keywords internal
#' @export
var_sparse_aumc <- function(sparse_pk) {
  # Times with no weight in the AUMC or an imputed (known) concentration do not
  # contribute to its variance
  sparse_pk <- sparse_pk_weighted(sparse_pk)
  if (length(sparse_pk) == 0) {
    return(structure(0, df = NA_real_))
  }
  # Transform individual concentrations and cleaned means to moments (t * C) so
  # the AUMC variance uses the same cleaned profile as the AUMC point estimate
  moment_sparse_pk <- sparse_pk
  for (idx in seq_along(moment_sparse_pk)) {
    time_i <- moment_sparse_pk[[idx]]$time
    conc_i <- moment_sparse_pk[[idx]]$conc
    mean_i <- moment_sparse_pk[[idx]]$mean
    moment_conc <- conc_i * time_i
    moment_sparse_pk[[idx]]$conc <- moment_conc
    moment_sparse_pk[[idx]]$mean <- mean_i * time_i
  }
  # Variance of AUMC via the weighted sum of the moment means (equation 7.vii
  # of Nedelman and Jia 1998, applied to moment data, with the Holder
  # covariance and the Satterthwaite degrees of freedom of equation 6); the
  # weights are carried over from sparse_pk
  var_sparse_weighted_sum(moment_sparse_pk)
}

#' Calculate AUMC and related parameters using sparse NCA methods
#'
#' The AUMC is calculated as:
#'
#' \deqn{AUMC=\sum\limits_{i} w_i \overline{t_i C_i}}{AUMC = sum(w_i * mean(t_i * C_i))}
#'
#' Where:
#'
#' \describe{
#'   \item{\eqn{AUMC}{AUMC}}{is the estimated area under the first moment curve}
#'   \item{\eqn{w_i}{w_i}}{is the weight applied to time i (same as for AUC, see [sparse_auc_weight_linear()])}
#'   \item{\eqn{\overline{t_i C_i}}{mean(t_i * C_i)}}{is the average of the moment (time × concentration) at time i}
#' }
#'
#' @inheritParams pk.calc.sparse_auc
#' @returns A data.frame with columns:
#'   \item{sparse_aumc}{The estimated AUMC}
#'   \item{sparse_aumc_se}{Standard error of the AUMC estimate}
#'   \item{sparse_aumc_df}{Degrees of freedom for the variance estimate}
#' @family Sparse Methods
#' @export
pk.calc.sparse_aumc <- function(conc, time, subject,
                                method = "linear",
                                auc.type = "AUClast",
                                ...,
                                options = list()) {
  sparse_auxc_direct(
    conc = conc,
    time = time,
    subject = subject,
    method = method,
    auc.type = auc.type,
    moment = TRUE,
    ...,
    options = options
  )
}

#' @describeIn pk.calc.sparse_aumc Compute the AUMClast for sparse PK
#' @export
pk.calc.sparse_aumclast <- function(conc, time, subject, ..., options = list()) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.sparse_aumclast",
    .use_fun = "pk.calc.sparse_aumc",
    .class_suffix = "sparse_aumclast_change_auc_type"
  )
  ret <- pk.calc.sparse_aumc(
    conc = conc, time = time, subject = subject,
    ..., options = options,
    auc.type = "AUClast"
  )
  names(ret)[names(ret) == "sparse_aumc"] <- "sparse_aumclast"
  ret
}

pknca_concept(pk.calc.sparse_aumclast) <- "aumc"

add.interval.col(
  "sparse_aumclast",
  FUN = NA,
  FUN_sparse = "pk.calc.sparse_aumclast",
  values = c(FALSE, TRUE),
  unit_type = "aumc",
  pretty_name = "Sparse AUMClast",
  desc = "Sparse AUMC to last conc above LOQ",
  depends     = "sparse_auclast",
  # CDISC has no code for a sparse AUMC estimate (only SPARSEAL/AS/AD cover
  # sparse AUC); sponsor-defined, consistent with those.
  pptestcd_cdisc = "SPARSEML",
  pptest_cdisc = "Sparse AUMClast"
)

add.interval.col(
  "sparse_aumc_se",
  FUN = NA,
  values = c(FALSE, TRUE),
  unit_type = "aumc",
  pretty_name = "Sparse AUMClast standard error",
  desc = "SE of sparse AUMC to last conc above LOQ",
  depends = "sparse_aumclast",
  pptestcd_cdisc = "SPARSEMS",
  pptest_cdisc = "Sparse AUMClast standard error"
)

add.interval.col(
  "sparse_aumc_df",
  FUN = NA,
  values = c(FALSE, TRUE),
  unit_type = "count",
  pretty_name = "Sparse AUMClast degrees of freedom",
  desc = "DF for sparse AUMClast",
  depends = "sparse_aumclast",
  pptestcd_cdisc = "SPARSEMD",
  pptest_cdisc = "Sparse AUMClast degrees of freedom"
)

PKNCA.set.summary(
  name = c("sparse_auclast", "sparse_aumclast"),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)

PKNCA.set.summary(
  name = c("sparse_auc_df", "sparse_aumc_df"),
  description = "arithmetic mean and standard deviation",
  point = business.mean,
  spread = business.sd
)

PKNCA.set.summary(
  name = "sparse_auc_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "sparse_auclast"
)
PKNCA.set.summary(
  name = "sparse_aumc_se",
  description = "estimate and standard error",
  point = business.mean,
  spread = summary_spread_one_se,
  spread_for = "sparse_aumclast"
)
