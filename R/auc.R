#' Compute the Area Under the (Moment) Curve
#'
#' Compute the area under the curve (AUC) and the area under the moment curve
#' (AUMC) for pharmacokinetic (PK) data.  AUC and AUMC are used for many
#' purposes when analyzing PK in drug development.
#'
#' Extrapolation after Tlast uses `lambda.z` with Clast,obs (`.inf.obs`) or
#' Clast,pred (`.inf.pred`).
#'
#' For `"lin up/log down"` and `"lin-log"`, logarithmic trapezoidal integration
#' is used only when both endpoints of a step are strictly positive and
#' distinct; otherwise linear integration is used.
#'
#' If all conc input are zero, then the AU(M)C is zero.
#'
#' You probably do not want to call `pk.calc.auxc()`.  Usually, you will call
#' one of the other functions for calculating AUC like `pk.calc.auc.last()`,
#' `pk.calc.auc.inf.obs()`, etc.
#'
#' @inheritParams assert_conc_time
#' @inheritParams assert_intervaltime_single
#' @inheritParams choose_interval_method
#' @inheritParams assert_lambdaz
#' @inheritParams PKNCA.choose.option
#' @inheritParams clean.conc.blq
#' @param check Run [assert_conc_time()] and clean concentrations with
#'   [clean.conc.blq()]?  When `FALSE`, input checking and BLQ and
#'   missing-value handling are skipped: the data must already be clean, and
#'   `conc.blq` and `conc.na` (as arguments or in `options`) have no effect.
#' @param clast,clast.obs,clast.pred The last concentration above the limit of
#'   quantification; this is used for AUCinf calculations.  If provided as
#'   clast.obs (observed clast value, default), AUCinf is AUCinf,obs. If
#'   provided as clast.pred, AUCinf is AUCinf,pred.  If `clast` is not given,
#'   it is the observed Clast after `conc.blq` and `conc.na` are applied.
#' @param .clast_name The name of `clast` in an error message:  the argument
#'   as the calling function names it (such as `clast.obs`)
#' @param fun_linear The function to use for integration of the linear part of
#'   the curve (not required for AUC or AUMC functions)
#' @param fun_log The function to use for integration of the logarithmic part of
#'   the curve (if log integration is used; not required for AUC or AUMC
#'   functions)
#' @param fun_inf The function to use for extrapolation from the final
#'   measurement to infinite time (not required for AUC or AUMC functions).
#' @param ... For functions other than `pk.calc.auxc`, these values are passed
#'   to `pk.calc.auxc`
#' @returns A numeric value for the AU(M)C.
#' @aliases pk.calc.auc pk.calc.aumc pk.calc.auc.last
#' @family AUC calculations
#' @seealso [clean.conc.blq()]
#' @references
#'
#' Gabrielsson J, Weiner D.  "Section 2.8.1 Computation methods - Linear
#' trapezoidal rule."  Pharmacokinetic & Pharmacodynamic Data Analysis: Concepts
#' and Applications, 4th Edition.  Stockholm, Sweden: Swedish Pharmaceutical
#' Press, 2000.  162-4.
#'
#' Gabrielsson J, Weiner D.  "Section 2.8.3 Computation methods - Log-linear
#' trapezoidal rule."  Pharmacokinetic & Pharmacodynamic Data Analysis: Concepts
#' and Applications, 4th Edition.  Stockholm, Sweden: Swedish Pharmaceutical
#' Press, 2000.  164-7.
#' @examples
#' myconc <- c(0, 1, 2, 1, 0.5, 0.25, 0)
#' mytime <- c(0, 1, 2, 3, 4,   5,    6)
#' pk.calc.auc(myconc, mytime, interval=c(0, 6))
#' pk.calc.auc(myconc, mytime, interval=c(0, Inf))
#' @export
pk.calc.auxc <- function(conc, time, interval=c(0, Inf),
                         clast,
                         lambda.z=NA,
                         auc.type=c("AUClast", "AUCinf", "AUCall"),
                         options=list(),
                         method=NULL,
                         conc.blq=NULL,
                         conc.na=NULL,
                         check=TRUE,
                         fun_linear, fun_log, fun_inf, .clast_name = "clast") {
  auxc_calculate(
    conc = conc, time = time, interval = interval,
    clast = clast,
    lambda.z = lambda.z,
    auc.type = auc.type,
    options = options,
    method = method,
    conc.blq = conc.blq,
    conc.na = conc.na,
    check = check,
    fun_linear = fun_linear, fun_log = fun_log, fun_inf = fun_inf,
    .clast_name = .clast_name,
    .call = rlang::caller_env()
  )
}

# Shared implementation for pk.calc.auxc() and pk.calc.aucabove().
# `fun_args` forwards extra arguments (such as `conc_above`) to `fun_linear`
# and `fun_log`.  When `integrate_zero` is TRUE (used by pk.calc.aucabove()
# with a negative threshold), all-zero profiles and zero-to-zero segments
# inside the interval are integrated linearly rather than short-circuited to 0,
# while step methods and boundary interpolation follow the measured
# concentrations.
auxc_calculate <- function(conc, time, interval = c(0, Inf),
                           clast,
                           lambda.z = NA,
                           auc.type = c("AUClast", "AUCinf", "AUCall"),
                           options = list(),
                           method = NULL,
                           conc.blq = NULL,
                           conc.na = NULL,
                           check = TRUE,
                           fun_linear, fun_log, fun_inf,
                           fun_args = list(),
                           integrate_zero = FALSE,
                           .clast_name = "clast",
                           .call = rlang::caller_env()) {
  # Check the inputs
  method_given <- !is.null(method)
  method <- PKNCA.choose.option(name="auc.method", value=method, options=options)
  # The errors name the argument of the calling function (pk.calc.auc() and
  # the others), which has the same name
  assert_auc_check(check, call = .call)
  if (check) {
    assert_conc_time(conc = conc, time = time)
    data <-
      clean.conc.blq(
        conc = conc, time = time,
        conc.blq = conc.blq, conc.na = conc.na, options = options,
        check = FALSE
      )
  } else {
    data <- data.frame(conc = conc, time = time)
  }
  if (missing(clast)) {
    # Clast is that of the concentrations Tlast is found from, after conc.blq
    # and conc.na are applied
    clast <- pk.calc.clast.obs(conc = data$conc, time = data$time, check = FALSE)
  }
  if (nrow(data) == 0 || all(is.na(data$conc))) {
    # All the data were missing (with check = FALSE, missing values are not
    # removed above)
    return(
      structure(
        NA_real_,
        exclude="No data for AUC calculation"
      )
    )
  } else if (nrow(data) == 1) {
    return(
      structure(
        NA_real_,
        exclude="AUC cannot be calculated with only one measured concentration"
      )
    )
  } else if (!integrate_zero && all(data$conc %in% c(0, NA))) {
    # Every measured concentration is 0
    return(structure(0, exclude="DO NOT EXCLUDE"))
  }

  auc.type <- match.arg(auc.type)
  interval <- assert_intervaltime_single(interval = interval)
  data$time <- snap_time(data$time, interval, all_x = time)
  if (auc.type %in% "AUCinf") {
    # Only AUCinf uses lambda.z and clast; clast is checked after the
    # concentration and time checks, which its default relies on
    lambda.z <- assert_auc_lambdaz(lambda.z, call = .call)
    clast <- assert_auc_clast(clast, clast_name = .clast_name, call = .call)
  }

  if (auc.type %in% "AUCinf" && is.finite(interval[2])) {
    rlang::warn(
      "Requesting AUCinf when the end of the interval is not Inf",
      class = "pknca_warning_aucinf_finite_interval"
    )
  }

  # Subset the data to the range of interest ####
  interval_start <- interval[1]
  interval_end <- interval[2]
  # Find the first time point
  if (interval_start < min(data$time)) {
    warn_message <-
      sprintf(
        "Requesting an AUC range starting (%g) before the first measurement (%g) is not allowed",
        interval_start, min(data$time)
      )
    rlang::warn(message = warn_message, class = "pknca_warning_auc_before_first")
    return(structure(NA_real_, exclude=warn_message))
  } else if (interval_start > max(data$time)) {
    # Give this as a warning, but allow it to continue
    rlang::warn(
      sprintf(
        "AUC start time (%g) is after the maximum observed time (%g)",
        interval_start,
        max(data$time)
      ),
      class = "pknca_warning_auc_after_max_time"
    )
  }
  tlast_orig <- pk.calc.tlast(data$conc, data$time, check = FALSE)
  clast_obs_orig <- pk.calc.clast.obs(data$conc, data$time, check = FALSE)
  auc_type_calc <- resolve_aucall_type(auc.type, tlast_orig, data$time)
  lambda_z_interp <- if (auc_type_calc %in% "AUCinf") lambda.z else NA_real_
  clast_interp <- if (auc_type_calc %in% "AUCinf") clast else clast_obs_orig
  # Estimate boundary concentrations from the full cleaned profile so that
  # inserting the start point does not shift Tlast before estimating the end.
  interp_method <-
    if (inherits(options, "pknca_options_merged") && !method_given) {
      NULL
    } else {
      method
    }
  idx_start <- which(data$time == interval_start)
  need_start <- !(
    length(idx_start) == 1L &&
      (all(data$conc %in% 0) ||
         (!is.na(tlast_orig) && interval_start <= tlast_orig))
  )
  need_end <- is.finite(interval_end)
  bound_times <- c(if (need_start) interval_start, if (need_end) interval_end)
  conc_bounds <-
    if (length(bound_times) > 0L) {
      interp.extrap.conc(
        conc = data$conc, time = data$time, time.out = bound_times,
        lambda.z = lambda_z_interp, clast = clast_interp, options = options,
        method = interp_method, auc.type = auc_type_calc, check = FALSE
      )
    }
  conc_end <- if (need_end) conc_bounds[length(conc_bounds)] else NA_real_
  if (auc.type %in% "AUCinf" && !is.na(tlast_orig)) {
    # For AUCinf, the half-life describes the profile after Tlast, so trailing
    # BLQ measurements do not enter the integration.
    data <- data[data$time <= tlast_orig, , drop = FALSE]
  }
  data_profile <- data
  # Replace any existing boundary rows with the estimated values and keep data
  # sorted by time.
  if (need_start) {
    data <- data[!(data$time %in% interval_start), , drop = FALSE]
    data <-
      rbind(data.frame(conc = conc_bounds[1L], time = interval_start), data)
  }
  if (is.finite(interval_end) && !is.na(conc_end)) {
    data <- data[!(data$time %in% interval_end), , drop = FALSE]
    if (auc.type %in% "AUCinf" && !is.na(tlast_orig) &&
        interval_start <= tlast_orig && interval_end > tlast_orig &&
        conc_end > 0 &&
        isTRUE(length(clast) == 1 && !is.na(clast) &&
                 clast != clast_obs_orig)) {
      # When clast (such as clast.pred) differs from clast.obs, insert it at
      # tlast_orig so the extrapolated segment starts from clast.
      data <- rbind(data, data.frame(conc = clast, time = tlast_orig))
    }
    data <- rbind(data, data.frame(conc = conc_end, time = interval_end))
  }
  data <- data[order(data$time), , drop = FALSE]
  # Subset the conc and time data to the interval of interest
  data <-
    data[interval_start <= data$time & data$time <= interval_end, ,
         drop = FALSE]
  # Set the overall tlast and align clast with the subsetted profile when
  # subsetting or extrapolation moves tlast away from the original profile.
  tlast <- pk.calc.tlast(data$conc, data$time, check = FALSE)
  if (
    !integrate_zero && any(data$conc %in% 0) && all(data$conc %in% c(0, NA))
  ) {
    # Every measured concentration in the interval is 0
    ret <- structure(0, exclude = "DO NOT EXCLUDE")
  } else if (all(data$conc %in% 0)) {
    interval_method <- c(rep("linear", max(0L, nrow(data) - 1L)), "zero")
    ret <-
      auc_integrate(
        conc = data$conc, time = data$time,
        clast = clast, tlast = tlast, lambda.z = NA_real_,
        interval_method = interval_method,
        fun_linear = fun_linear, fun_log = fun_log, fun_inf = fun_inf,
        fun_args = fun_args
      )
  } else if (is.na(tlast)) {
    if (auc.type %in% "AUCinf" && anyNA(lambda.z)) {
      ret <- na_fallback_exclude("the half-life is NA")
    } else if (auc.type %in% "AUCinf" && anyNA(clast)) {
      ret <- na_fallback_exclude("clast is NA")
    } else {
      # All concentrations are BLQ (note that this has to be checked
      # after full subsetting and interpolation to ensure that it is
      # still true)
      # nocov start
      rlang::abort(
        "Unknown error with NA tlast but non-BLQ concentrations",
        class = "pknca_error_internal_tlast"
      )
      # nocov end
    }
  } else {
    if (!is.na(tlast_orig) && tlast != tlast_orig) {
      clast <- pk.calc.clast.obs(data$conc, data$time, check = FALSE)
    }
    if (auc.type %in% "AUCinf" && anyNA(lambda.z)) {
      ret <- na_fallback_exclude("the half-life is NA")
    } else if (auc.type %in% "AUCinf" && anyNA(clast)) {
      ret <- na_fallback_exclude("clast is NA")
    } else {
      ret <- auxc_integrate_profile(
        conc = data$conc, time = data$time, tlast = tlast,
        tlast_profile = tlast_orig, clast = clast, lambda.z = lambda.z,
        method = method, auc.type = auc_type_calc, options = options,
        profile_conc = data_profile$conc, profile_time = data_profile$time,
        fun_linear = fun_linear, fun_log = fun_log, fun_inf = fun_inf,
        fun_args = fun_args, integrate_zero = integrate_zero
      )
    }
  }
  # Add method details as an attribute
  attr(ret, "method") <- paste0("AUC: ", method)
  ret
}

#' @describeIn pk.calc.auxc Compute the area under the curve
#' @export
pk.calc.auc <- function(conc, time, ..., options=list()) {
  pk.calc.auxc(
    conc=conc, time=time, ...,
    options=options,
    fun_linear=aucintegrate_linear,
    fun_log=aucintegrate_log,
    fun_inf=aucintegrate_inf
  )
}

# Abort when a fixed-auc.type wrapper receives `auc.type` in `...`.
assert_fixed_auc_type <- function(..., .fun, .use_fun, .class_suffix,
                                  .call = rlang::caller_env()) {
  if ("auc.type" %in% ...names()) {
    checkmate::assert_string(.fun, min.chars = 1L)
    checkmate::assert_string(.use_fun, min.chars = 1L)
    checkmate::assert_character(
      .class_suffix,
      min.len = 1L,
      any.missing = FALSE,
      min.chars = 1L
    )
    rlang::abort(
      sprintf(
        "auc.type cannot be changed when calling %s, please use %s",
        .fun, .use_fun
      ),
      class = paste0("pknca_error_", .class_suffix),
      call = .call
    )
  }
  invisible(NULL)
}

# Note that lambda.z is set to NA for both auc.last and auc.all because all
# interpolation should happen within given points. lambda.z should not be used,
# and if it is used, that should be caught as an error.
#' @describeIn pk.calc.auxc Compute the AUClast.
#' @export
pk.calc.auc.last <- function(conc, time, ..., options=list()) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.auc.last",
    .use_fun = "pk.calc.auc",
    .class_suffix = "auc_last_type_override"
  )
  pk.calc.auc(conc=conc, time=time, ...,
              options=options,
              auc.type="AUClast",
              lambda.z=NA)
}

pknca_concept(pk.calc.auc.last) <- "auc"

#' @describeIn pk.calc.auxc Compute the AUCinf
#' @export
pk.calc.auc.inf <- function(conc, time, ..., options=list(), lambda.z) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.auc.inf",
    .use_fun = "pk.calc.auc",
    .class_suffix = "auc_inf_type_override"
  )
  pk.calc.auc(conc=conc, time=time, ...,
              options=options,
              auc.type="AUCinf",
              lambda.z=lambda.z)
}

#' @describeIn pk.calc.auxc Compute the AUCinf with the observed Clast.
#' @export
pk.calc.auc.inf.obs <- function(conc, time, clast.obs, ..., options=list(),
                                lambda.z) {
  pk.calc.auc.inf(conc=conc, time=time, clast=clast.obs, .clast_name = "clast.obs", ...,
                  options=options,
                  lambda.z=lambda.z)
}

pknca_concept(pk.calc.auc.inf.obs) <- "auc"

#' @describeIn pk.calc.auxc Compute the AUCinf with the predicted Clast.
#' @export
pk.calc.auc.inf.pred <- function(conc, time, clast.pred, ..., options=list(),
                                 lambda.z) {
  pk.calc.auc.inf(conc=conc, time=time, clast=clast.pred, .clast_name = "clast.pred", ...,
                  options=options,
                  lambda.z=lambda.z)
}

pknca_concept(pk.calc.auc.inf.pred) <- "auc"

#' @describeIn pk.calc.auxc Compute the AUCall.
#' @export
pk.calc.auc.all <- function(conc, time, ..., options=list()) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.auc.all",
    .use_fun = "pk.calc.auc",
    .class_suffix = "auc_all_type_override"
  )
  pk.calc.auc(conc=conc, time=time, ..., options=options,
              auc.type="AUCall",
              lambda.z=NA)
}

pknca_concept(pk.calc.auc.all) <- "auc"


#' @describeIn pk.calc.auxc Compute the area under the moment curve
#' @export
pk.calc.aumc <- function(conc, time, ..., options=list()) {
  pk.calc.auxc(conc=conc, time=time, ..., options=options,
    fun_linear = aumcintegrate_linear,
    fun_log = aumcintegrate_log,
    fun_inf = aumcintegrate_inf
  )
}

#' @describeIn pk.calc.auxc Compute the AUMClast.
#' @export
pk.calc.aumc.last <- function(conc, time, ..., options=list()) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.aumc.last",
    .use_fun = "pk.calc.aumc",
    .class_suffix = "aumc_last_type_override"
  )
  pk.calc.aumc(conc=conc, time=time, ..., options=options,
               auc.type="AUClast",
               lambda.z=NA)
}

pknca_concept(pk.calc.aumc.last) <- "aumc"

#' @describeIn pk.calc.auxc Compute the AUMCinf
#' @export
pk.calc.aumc.inf <- function(conc, time, ..., options=list(),
                             lambda.z) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.aumc.inf",
    .use_fun = "pk.calc.aumc",
    .class_suffix = "aumc_inf_type_override"
  )
  pk.calc.aumc(conc=conc, time=time, ..., options=options,
               auc.type="AUCinf",
               lambda.z=lambda.z)
}

#' @describeIn pk.calc.auxc Compute the AUMCinf with the observed Clast.
#' @export
pk.calc.aumc.inf.obs <- function(conc, time, clast.obs, ..., options=list(),
                                 lambda.z) {
  pk.calc.aumc.inf(conc=conc, time=time, clast=clast.obs, .clast_name = "clast.obs", ..., options=options,
                   lambda.z=lambda.z)
}

pknca_concept(pk.calc.aumc.inf.obs) <- "aumc"

#' @describeIn pk.calc.auxc Compute the AUMCinf with the predicted Clast.
#' @export
pk.calc.aumc.inf.pred <- function(conc, time, clast.pred, ..., options=list(),
                             lambda.z) {
  pk.calc.aumc.inf(conc=conc, time=time, clast=clast.pred, .clast_name = "clast.pred", ..., options=options,
                   lambda.z=lambda.z)
}

pknca_concept(pk.calc.aumc.inf.pred) <- "aumc"

#' @describeIn pk.calc.auxc Compute the AUMCall.
#' @export
pk.calc.aumc.all <- function(conc, time, ..., options=list()) {
  assert_fixed_auc_type(
    ...,
    .fun = "pk.calc.aumc.all",
    .use_fun = "pk.calc.aumc",
    .class_suffix = "aumc_all_type_override"
  )
  pk.calc.aumc(conc=conc, time=time, ..., options=options,
               auc.type="AUCall",
               lambda.z=NA)
}

pknca_concept(pk.calc.aumc.all) <- "aumc"

# Move a sparse estimator's result into the unified parameter's namespace:  the
# point estimate keeps the parameter's own name and the standard error and
# degrees of freedom take the `_se` and `_df` suffixes.  The method annotation
# moves from the individual columns onto the data.frame, which is where
# pk.nca.interval() reads it for PPANMETH.
unify_sparse_result <- function(x, name, method) {
  if (!is.data.frame(x) || (ncol(x) != 3)) {
    rlang::abort(
      "Please report a bug.  A sparse estimator must return a three-column data.frame of estimate, standard error, and degrees of freedom.",
      class = "pknca_error_internal_sparse_result_shape"
    )
  }
  excl <- attr(x[[1]], "exclude", exact = TRUE)
  ret <-
    stats::setNames(
      # as.numeric() drops the per-column method attributes
      data.frame(as.numeric(x[[1]]), as.numeric(x[[2]]), as.numeric(x[[3]])),
      nm = paste0(name, c("", "_se", "_df"))
    )
  attr(ret, "method") <- method
  if (!is.null(excl)) {
    attr(ret, "exclude") <- excl
  }
  ret
}

#' Sparse estimators for the AUC and AUMC to the last measured concentration
#'
#' These are the `FUN_sparse` of `auclast`, `aumclast`, `aucall`, and
#' `aumcall`:  with sparse PK, [pk.nca()] estimates those parameters from the
#' pooled individual samples with the Bailer point estimate and the
#' Nedelman-Jia/Holder standard error rather than integrating the
#' arithmetic-mean profile.  They wrap [pk.calc.sparse_auc()] and
#' [pk.calc.sparse_aumc()] (with `auc.type = "AUClast"` or `"AUCall"`),
#' reporting the results under the unified parameter names.  AUCall adds the
#' triangle from tlast to the next time, whose mean is zero.
#'
#' @inheritParams pk.calc.sparse_auc
#' @returns A data.frame with the point estimate, its standard error, and the
#'   degrees of freedom, named for the parameter (for example, `auclast`,
#'   `auclast_se`, and `auclast_df`)
#' @details The sparse variance theory is defined for the linear trapezoidal
#'   rule only, so these ignore the `auc.method` option; [pk.nca()] says so when
#'   the option is set to anything else.
#' @family Sparse Methods
#' @export
pk.calc.auclast_sparse <- function(conc, time, subject, ..., options=list()) {
  unify_sparse_result(
    pk.calc.sparse_auclast(conc=conc, time=time, subject=subject, ..., options=options),
    name="auclast",
    method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
  )
}

#' @describeIn pk.calc.auclast_sparse Sparse AUMClast
#' @export
pk.calc.aumclast_sparse <- function(conc, time, subject, ..., options=list()) {
  unify_sparse_result(
    pk.calc.sparse_aumclast(conc=conc, time=time, subject=subject, ..., options=options),
    name="aumclast",
    method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
  )
}

#' @describeIn pk.calc.auclast_sparse Sparse AUCall
#' @export
pk.calc.aucall_sparse <- function(conc, time, subject, ..., options=list()) {
  unify_sparse_result(
    pk.calc.sparse_auc(conc=conc, time=time, subject=subject, ..., auc.type="AUCall", options=options),
    name="aucall",
    method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
  )
}

#' @describeIn pk.calc.auclast_sparse Sparse AUMCall
#' @export
pk.calc.aumcall_sparse <- function(conc, time, subject, ..., options=list()) {
  unify_sparse_result(
    pk.calc.sparse_aumc(conc=conc, time=time, subject=subject, ..., auc.type="AUCall", options=options),
    name="aumcall",
    method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
  )
}

#' Sparse estimators for the AUC and AUMC to infinity
#'
#' These are the `FUN_sparse` of `aucinf.obs` and `aumcinf.obs`:  with sparse
#' PK, [pk.nca()] estimates them as the sparse AUClast or AUMClast (see
#' [pk.calc.auclast_sparse()]) plus the extrapolation from the mean
#' concentration at tlast with the `lambda.z` of the mean profile, with the
#' standard error of Yuan (1993) and its extension to the AUMC.  The
#' `sparse_lambda_z_se` option of [PKNCA.options()] chooses whether the standard
#' error adds the uncertainty of `lambda.z` with the delta method (`"delta"`,
#' the default) or treats it as known (`"none"`, Yuan's method); see
#' `vignette("v24-sparse-auc-to-infinity")`.
#'
#' @inheritParams pk.calc.sparse_auc
#' @inheritParams pk.calc.half.life
#' @param ... Additional arguments.  Only `conc.blq` (see [clean.conc.blq()])
#'   is accepted; any other argument raises
#'   `pknca_error_sparse_unused_argument`.
#' @param lambda.z The elimination rate of the mean profile
#' @param lambda.z.time.first,lambda.z.time.last,lambda.z.n.points The first
#'   and last time and the number of points of the half-life fit to the mean
#'   profile
#' @returns A data.frame with the point estimate, its standard error, and the
#'   degrees of freedom, named for the parameter (`aucinf.obs`, `aucinf.obs_se`,
#'   and `aucinf.obs_df`, or the `aumcinf.obs` equivalents)
#' @details The sparse variance theory is defined for the linear trapezoidal
#'   rule only, so these use the linear trapezoidal rule on the BLQ-cleaned
#'   mean profile and ignore the `auc.method` option; [pk.nca()] says so when
#'   the option is set to anything else.
#' @references
#' Yuan J. Estimation of variance for AUC in animal studies.  Journal of
#' Pharmaceutical Sciences.  1993;82(7):761-763. doi:10.1002/jps.2600820718
#' @family Sparse Methods
#' @export
pk.calc.aucinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                      lambda.z.time.first, lambda.z.time.last,
                                      lambda.z.n.points, ..., options=list()) {
  sparse_auxc_result(
    conc=conc, time=time, subject=subject, lambda.z=lambda.z,
    lambda.z.time.first=lambda.z.time.first, lambda.z.time.last=lambda.z.time.last,
    lambda.z.n.points=lambda.z.n.points, moment=FALSE, extrapolate=TRUE, name="aucinf.obs",
    ..., options=options
  )
}

#' @describeIn pk.calc.aucinf.obs_sparse Sparse AUMCinf,obs
#' @export
pk.calc.aumcinf.obs_sparse <- function(conc, time, subject, lambda.z,
                                       lambda.z.time.first, lambda.z.time.last,
                                       lambda.z.n.points, ..., options=list()) {
  sparse_auxc_result(
    conc=conc, time=time, subject=subject, lambda.z=lambda.z,
    lambda.z.time.first=lambda.z.time.first, lambda.z.time.last=lambda.z.time.last,
    lambda.z.n.points=lambda.z.n.points, moment=TRUE, extrapolate=TRUE, name="aumcinf.obs",
    ..., options=options
  )
}

# The shared body of the sparse estimators that use sparse_auxc_obs():
# pk.calc.aucinf.obs_sparse(), pk.calc.aumcinf.obs_sparse(), and their IV bolus
# versions
sparse_auxc_result <- function(conc, time, subject, lambda.z = NA,
                               lambda.z.time.first = NA, lambda.z.time.last = NA,
                               lambda.z.n.points = NA, moment, extrapolate,
                               auc.type = "AUClast", bolus_times = numeric(0),
                               dose_times = bolus_times,
                               start_conc = NA_real_, start_exclude = NULL,
                               time_offset = 0, name, ..., options,
                               exclude = NULL, call = rlang::caller_env()) {
  dots <- sparse_check_dots(..., call = call)
  if (!is.null(exclude)) {
    used_hl <- FALSE
    ret <- unify_sparse_result(
      data.frame(NA_real_, NA_real_, NA_real_),
      name = name,
      method = c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
    )
    attr(ret, "exclude") <- exclude
  } else {
    abort_invalid(
      length(lambda.z) != 1 ||
        !(is.numeric(lambda.z) || is.logical(lambda.z) || is.na(lambda.z)),
      "lambda.z", "Must be one number (or NA)",
      class = "pknca_error_lambdaz_invalid", call = call
    )
    for (current_name in c("lambda.z.time.first", "lambda.z.time.last")) {
      current <- get(current_name)
      abort_invalid(
        (is.character(current) && !(length(current) == 1 && is.na(current))) ||
          is.list(current),
        current_name, "Must be a number (or NA)",
        class = "pknca_error_lambdaz_invalid", call = call
      )
    }
    abort_invalid(
      length(lambda.z.n.points) != 1 || is.character(lambda.z.n.points) ||
        is.list(lambda.z.n.points) ||
        (is.numeric(lambda.z.n.points) && !is.na(lambda.z.n.points) &&
           (!is.finite(lambda.z.n.points) ||
              lambda.z.n.points != round(lambda.z.n.points))),
      "lambda.z.n.points", "Must be one whole number (or NA)",
      class = "pknca_error_lambdaz_invalid", call = call
    )
    lambda_z_se <- PKNCA.choose.option(
      name = "sparse_lambda_z_se", options = options
    )
    result <-
      sparse_auxc_obs(
        conc = conc, time = time, subject = subject, lambda.z = lambda.z,
        lambda.z.time.first = lambda.z.time.first,
        lambda.z.time.last = lambda.z.time.last,
        lambda.z.n.points = lambda.z.n.points, moment = moment,
        extrapolate = extrapolate, auc.type = auc.type,
        bolus_times = bolus_times, dose_times = dose_times,
        start_conc = start_conc,
        start_exclude = start_exclude, time_offset = time_offset,
        lambda_z_se = lambda_z_se,
        hl_method = PKNCA.choose.option(name = "hl_method", options = options),
        conc.blq = dots$conc.blq, options = options, .call = call
      )
    used_hl <- isTRUE(result$used_hl)
    ret <- unify_sparse_result(
      data.frame(result$estimate, result$se, result$df),
      name = name,
      method =
        c(
          "AUC: linear", "Sparse: arithmetic mean, <=50% BLQ",
          if (!is.na(result$c0_method)) {
            paste0("Sparse C0: ", result$c0_method, " on the mean profile")
          },
          if (!extrapolate && used_hl) {
            paste0(pknca_extrap_method_prefix, pknca_extrap_method_halflife)
          },
          if (used_hl && lambda_z_se == "delta") {
            "Sparse SE: delta method for lambda.z"
          } else if (used_hl) {
            "Sparse SE: lambda.z treated as known (Yuan 1993)"
          }
        )
    )
  }
  if ((!extrapolate || !is.null(exclude)) && !used_hl) {
    attr(ret, "exclude_unused_args") <- c(
      "lambda.z", "lambda.z.time.first", "lambda.z.time.last",
      "lambda.z.n.points"
    )
  }
  ret
}

# Add the columns to the interval specification
add.interval.col("aucinf.obs",
                 FUN="pk.calc.auc.inf.obs",
                 FUN_sparse="pk.calc.aucinf.obs_sparse",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCinf,obs",
                 desc="AUC start to inf, obs Clast extrap",
                 depends=c("lambda.z", "clast.obs"),
                 pptestcd_cdisc="AUCIFO",
                 pptest_cdisc="AUC Infinity Obs",
                 formula="$AUC_{\\infty,\\text{obs}} = AUC_{0-\\text{last}} + \\frac{C_{\\text{last,obs}}}{\\lambda_z}$",
                 tier = "common")

add.interval.col("aucinf.obs_se",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCinf,obs standard error",
                 desc="SE of AUCinf,obs (sparse PK only)",
                 depends="aucinf.obs",
                 pptestcd_cdisc="AUCIFOSE",
                 pptest_cdisc="Sparse AUCinf obs standard error",
                 formula="$SE(AUC_{\\infty,\\text{obs}}) = \\sqrt{\\sum_{i,j} g_i g_j \\hat{\\sigma}_{ij} r_{ij} / (r_i r_j)}$",
                 formula_note="Weights g are the trapezoidal weights plus the extrapolation weight at tlast (Yuan 1993), with the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\"")

add.interval.col("aucinf.obs_df",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="AUCinf,obs degrees of freedom",
                 desc="DF for AUCinf,obs (sparse PK only)",
                 depends="aucinf.obs",
                 pptestcd_cdisc="AUCIFODF",
                 pptest_cdisc="Sparse AUCinf obs degrees of freedom",
                 formula="$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
                 formula_note="Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col("aucinf.pred",
                 FUN="pk.calc.auc.inf.pred",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCinf,pred",
                 desc="AUC start to inf, pred Clast extrap",
                 depends=c("lambda.z", "clast.pred"),
                 pptestcd_cdisc="AUCIFP",
                 pptest_cdisc="AUC Infinity Pred",
                 formula="$AUC_{\\infty,\\text{pred}} = AUC_{0-\\text{last}} + \\frac{C_{\\text{last,pred}}}{\\lambda_z}$")

add.interval.col("auclast",
                 FUN="pk.calc.auc.last",
                 FUN_sparse="pk.calc.auclast_sparse",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUClast",
                 desc="AUC start to last conc above LOQ",
                 # CDISC PKPARMCD has no code distinguishing a sparsely
                 # estimated AUClast from one integrated per subject; both use
                 # AUCLST, and PPANMETH (set at calculation time; see
                 # pk.calc.sparse_auc()) records the sparse estimation method.
                 pptestcd_cdisc="AUCLST",
                 pptest_cdisc="AUC to Last Nonzero Conc",
                 formula="$AUC_{\\text{last}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule (linear-up/log-down by default)",
                 tier = "common")

add.interval.col("auclast_se",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUClast standard error",
                 desc="SE of AUClast (sparse PK only)",
                 depends="auclast",
                 pptestcd_cdisc="SPARSEAS",
                 pptest_cdisc="Sparse AUClast standard error",
                 formula="$SE(AUC_{\\text{last}}) = \\sqrt{\\sum_{i,j} w_i w_j \\hat{\\sigma}_{ij} / n}$",
                 formula_note="Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001)")

add.interval.col("auclast_df",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="AUClast degrees of freedom",
                 desc="DF for AUClast (sparse PK only)",
                 depends="auclast",
                 pptestcd_cdisc="SPARSEAD",
                 pptest_cdisc="Sparse AUClast degrees of freedom",
                 formula="$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
                 formula_note="Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col("aucall",
                 FUN="pk.calc.auc.all",
                 FUN_sparse="pk.calc.aucall_sparse",
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCall",
                 desc="AUClast plus triangle, 0 at BLQ",
                 pptestcd_cdisc="AUCALL",
                 pptest_cdisc="AUC All",
                 formula="$AUC_{\\text{all}} = \\sum_{k} AUC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule (linear-up/log-down by default)")

add.interval.col("aucall_se",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="auc",
                 pretty_name="AUCall standard error",
                 desc="SE of AUCall (sparse PK only)",
                 depends="aucall",
                 pptestcd_cdisc="AUCALLSE",
                 pptest_cdisc="Sparse AUCall standard error",
                 formula_note="Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001), with the trapezoidal weights to the time after tlast")

add.interval.col("aucall_df",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="AUCall degrees of freedom",
                 desc="DF for AUCall (sparse PK only)",
                 depends="aucall",
                 pptestcd_cdisc="AUCALLDF",
                 pptest_cdisc="Sparse AUCall degrees of freedom",
                 formula="$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
                 formula_note="Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col("aumcinf.obs",
                 FUN="pk.calc.aumc.inf.obs",
                 FUN_sparse="pk.calc.aumcinf.obs_sparse",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCinf,obs",
                 desc="AUMC start to inf, obs Clast extrap",
                 depends=c("lambda.z", "clast.obs"),
                 pptestcd_cdisc="AUMCIFO",
                 pptest_cdisc="AUMC Infinity Obs",
                 formula="$AUMC_{\\infty,\\text{obs}} = AUMC_{0-\\text{last}} + \\frac{C_{\\text{last,obs}} T_{\\text{last}}}{\\lambda_z} + \\frac{C_{\\text{last,obs}}}{\\lambda_z^2}$")

add.interval.col("aumcinf.obs_se",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCinf,obs standard error",
                 desc="SE of AUMCinf,obs (sparse PK only)",
                 depends="aumcinf.obs",
                 pptestcd_cdisc="AUMIFOSE",
                 pptest_cdisc="Sparse AUMCinf obs standard error",
                 formula="$SE(AUMC_{\\infty,\\text{obs}}) = \\sqrt{\\sum_{i,j} g_i g_j \\hat{\\sigma}^{m}_{ij} r_{ij} / (r_i r_j)}$",
                 formula_note="Weights g on the moment means are the trapezoidal weights plus the extrapolation weight at tlast, with the delta-method gradient for lambda.z when the sparse_lambda_z_se option is \"delta\"")

add.interval.col("aumcinf.obs_df",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="AUMCinf,obs degrees of freedom",
                 desc="DF for AUMCinf,obs (sparse PK only)",
                 depends="aumcinf.obs",
                 pptestcd_cdisc="AUMIFODF",
                 pptest_cdisc="Sparse AUMCinf obs degrees of freedom",
                 formula="$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
                 formula_note="Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col("aumcinf.pred",
                 FUN="pk.calc.aumc.inf.pred",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCinf,pred",
                 desc="AUMC start to inf, pred Clast extrap",
                 depends=c("lambda.z", "clast.pred"),
                 pptestcd_cdisc="AUMCIFP",
                 pptest_cdisc="AUMC Infinity Pred",
                 formula="$AUMC_{\\infty,\\text{pred}} = AUMC_{0-\\text{last}} + \\frac{C_{\\text{last,pred}} T_{\\text{last}}}{\\lambda_z} + \\frac{C_{\\text{last,pred}}}{\\lambda_z^2}$")

add.interval.col("aumclast",
                 FUN="pk.calc.aumc.last",
                 FUN_sparse="pk.calc.aumclast_sparse",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMClast",
                 desc="AUMC start to last conc above LOQ",
                 # CDISC has no separate code for a sparsely estimated AUMClast
                 # the way SPARSEAL covers the AUC, so only the test name says
                 # which estimator produced the row
                 pptestcd_cdisc="AUMCLST",
                 pptest_cdisc=list(dense="AUMC to Last Nonzero Conc", sparse="Sparse AUMClast"),
                 formula="$AUMC_{\\text{last}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule (linear-up/log-down by default)")

add.interval.col("aumclast_se",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMClast standard error",
                 desc="SE of AUMClast (sparse PK only)",
                 depends="aumclast",
                 pptestcd_cdisc="AUMCLSES",
                 pptest_cdisc="Sparse AUMClast standard error",
                 formula="$SE(AUMC_{\\text{last}}) = \\sqrt{\\sum_{i,j} w_i w_j \\hat{\\sigma}_{ij} / n}$",
                 formula_note="Variance from the weighted covariance of the moment curve across subjects")

add.interval.col("aumclast_df",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="AUMClast degrees of freedom",
                 desc="DF for AUMClast (sparse PK only)",
                 depends="aumclast",
                 pptestcd_cdisc="AUMCLSED",
                 pptest_cdisc="Sparse AUMClast degrees of freedom",
                 formula="$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
                 formula_note="Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

add.interval.col("aumcall",
                 FUN="pk.calc.aumc.all",
                 FUN_sparse="pk.calc.aumcall_sparse",
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCall",
                 desc="AUMClast plus triangle moment, 0 at BLQ",
                 pptestcd_cdisc="AUMCALL",
                 pptest_cdisc="AUMC All",
                 formula="$AUMC_{\\text{all}} = \\sum_{k} AUMC_k(C_k, C_{k+1}, t_k, t_{k+1})$",
                 formula_note="Trapezoidal rule (linear-up/log-down by default)")

add.interval.col("aumcall_se",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="aumc",
                 pretty_name="AUMCall standard error",
                 desc="SE of AUMCall (sparse PK only)",
                 depends="aumcall",
                 pptestcd_cdisc="AUMCALSE",
                 pptest_cdisc="Sparse AUMCall standard error",
                 formula_note="Variance from weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001), with the trapezoidal weights to the time after tlast")

add.interval.col("aumcall_df",
                 FUN=NA,
                 values=c(FALSE, TRUE),
                 unit_type="count",
                 pretty_name="AUMCall degrees of freedom",
                 desc="DF for AUMCall (sparse PK only)",
                 depends="aumcall",
                 pptestcd_cdisc="AUMCALDF",
                 pptest_cdisc="Sparse AUMCall degrees of freedom",
                 formula="$df = \\frac{\\left(tr(M\\Omega)\\right)^2}{tr\\left(\\left(M\\Omega\\right)^2\\right)}$",
                 formula_note="Satterthwaite approximation for any sampling design (Nedelman and Jia 1998, eq. 6)")

PKNCA.set.summary(
  name=
    c(
      "aucinf.obs", "aucinf.pred", "auclast", "aucall",
      "aumcinf.obs", "aumcinf.pred", "aumclast", "aumcall"
    ),
  description="geometric mean and geometric coefficient of variation",
  point=business.geomean,
  spread=business.geocv
)

PKNCA.set.summary(
  name=c("auclast_df", "aumclast_df", "aucall_df", "aumcall_df"),
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)

# A sparse AUClast is one estimate per group with its standard error on another
# result row, so it is summarized as the estimate with its standard error
PKNCA.set.summary(
  name="auclast_se",
  description="estimate and standard error",
  point=business.mean,
  spread=summary_spread_one_se,
  spread_for="auclast"
)
PKNCA.set.summary(
  name=c("aucinf.obs_df", "aumcinf.obs_df"),
  description="arithmetic mean and standard deviation",
  point=business.mean,
  spread=business.sd
)
PKNCA.set.summary(
  name="aucinf.obs_se",
  description="estimate and standard error",
  point=business.mean,
  spread=summary_spread_one_se,
  spread_for="aucinf.obs"
)
PKNCA.set.summary(
  name="aumcinf.obs_se",
  description="estimate and standard error",
  point=business.mean,
  spread=summary_spread_one_se,
  spread_for="aumcinf.obs"
)
PKNCA.set.summary(
  name="aumclast_se",
  description="estimate and standard error",
  point=business.mean,
  spread=summary_spread_one_se,
  spread_for="aumclast"
)
PKNCA.set.summary(
  name="aucall_se",
  description="estimate and standard error",
  point=business.mean,
  spread=summary_spread_one_se,
  spread_for="aucall"
)
PKNCA.set.summary(
  name="aumcall_se",
  description="estimate and standard error",
  point=business.mean,
  spread=summary_spread_one_se,
  spread_for="aumcall"
)
