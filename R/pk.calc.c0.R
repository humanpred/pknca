#' Estimate the concentration at dosing time for an IV bolus dose.
#'
#' @inheritParams assert_conc_time
#' @inheritParams clean.conc.blq
#' @param time.dose The time when dosing occurred
#' @param method The order of methods to test (see details)
#' @inheritParams PKNCA.choose.option
#' @returns The estimated concentration at time 0.  With more than one
#'   `time.dose` (more than one dose in the interval), `NA` with the reason in
#'   its "exclude" attribute:  define one interval per dose.
#'
#' @family NCA parameters for concentrations during the intervals
#' @details Methods available for interpolation are below, and each
#' has its own specific function.
#'
#' \describe{
#'   \item{`c0_above_c1`}{If the observed `conc` at `time.dose` is nonzero and
#'     above the first concentration measured after `time.dose`, return that.
#'     One at or below it is a trough measured before the dose (as at steady
#'     state when the predose sample is recorded at the dose time), not the
#'     concentration after the bolus.  This method should usually be used
#'     first for IV bolus data in case nominal time zero is measured.}
#'   \item{`c0`}{If the observed `conc` at `time.dose` is nonzero, return that,
#'     whatever the concentrations after it.  It is not in the default order.}
#'   \item{`logslope`}{Compute the semilog line between the first two measured times, and use that line to extrapolate backward to `time.dose`}
#'   \item{`c1`}{Use the first point after `time.dose`}
#'   \item{`cmin`}{Set c0 to cmin during the interval.  This method should usually be used for multiple-dose oral data and IV infusion data.}
#'   \item{`set0`}{Set c0 to zero (regardless of any other data).  This method should usually be used first for single-dose oral data.}
#' }
#'
#' The methods see the concentrations after the BLQ and missing-value rules
#' (`conc.blq` and `conc.na` of [PKNCA.options()], applied with
#' [clean.conc.blq()]), as the AUCs do:  a BLQ value just after the dose is
#' dropped by the default rules rather than taken as the concentration after
#' the bolus.
#'
#' With the default `method` and no measured concentration (every `conc` is
#' `NA`), the result is `NA`:  the other methods need a measurement, and `set0`
#' is not used to make up a C0.  Giving `method` explicitly with `set0` in it
#' returns 0 in that case.
#' @export
pk.calc.c0 <- function(conc, time, time.dose=0,
                       method=c(
                         "c0_above_c1", "logslope", "c1", "cmin", "set0"
                       ),
                       check=TRUE, options = list()) {
  # Check the inputs
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  if (length(time.dose) > 1L) {
    abort_check(
      checkmate::check_numeric(time.dose),
      .var.name = "time.dose",
      class = "pknca_error_time_dose_invalid"
    )
    match.arg(method, choices = c0_methods, several.ok = TRUE)
    return(na_multiple_doses())
  }
  abort_check(
    checkmate::check_number(time.dose, na.ok = TRUE, finite = FALSE),
    .var.name = "time.dose",
    class = "pknca_error_time_dose_invalid"
  )
  if (is.na(time.dose)) {
    rlang::warn("time.dose is NA", class = "pknca_warning_timedose_na")
    return(structure(NA_real_, exclude = "dose time is missing"))
  }
  time <- snap_time(time, time.dose)
  if (time.dose > max(time)) {
    rlang::warn("time.dose is after all available data", class = "pknca_warning_timedose_after_data")
    return(structure(NA_real_, exclude = "dose time is after all available concentration data"))
  }
  if (missing(method) && all(is.na(conc))) {
    # With no measured concentration, every method of the default order gives
    # NA until set0, which would report a C0 of 0 that nothing measured.  A
    # caller who lists set0 gets it.
    return(structure(NA_real_, exclude = "All concentrations are missing"))
  }
  method <- match.arg(method, choices = c0_methods, several.ok = TRUE)
  # The concentrations after the BLQ and missing-value rules, as the AUCs use
  # them, so that a BLQ value after the dose is not the concentration that the
  # one at the dose time is compared with
  data <-
    clean.conc.blq(conc = conc, time = time, options = options, check = FALSE)
  c0_first_method(
    conc = data$conc, time = data$time, time.dose = time.dose, method = method
  )
}

# The value of the first of `method` (pk.calc.c0() methods) that gives one, NA
# when none does.  The concentrations are used as given:  pk.calc.c0() checks
# and cleans them first.
c0_first_method <- function(conc, time, time.dose, method) {
  ret <- NA
  while (is.na(ret) &&
         length(method) > 0) {
    current.method <- method[1]
    method <- method[-1]
    ret <- do.call(
      paste("pk.calc.c0.method", current.method, sep="."),
      args=list(
        conc=conc,
        time=time,
        time.dose=time.dose,
        check=FALSE
      )
    )
  }
  ret
}

pknca_concept(pk.calc.c0) <- "initial_conc"

# Every method of pk.calc.c0(), including those not in its default order
c0_methods <- c("c0_above_c1", "c0", "logslope", "c1", "cmin", "set0")

#' @describeIn pk.calc.c0 Semilog regress the first and second points
#' after time.dose.  This method will return `NA` if the second
#' `conc` after `time.dose` is less than or equal to 0 or greater than or
#' equal to the first.
pk.calc.c0.method.logslope <- function(conc, time, time.dose=0,
                                       check=TRUE) {
  if (check) {
    assert_conc_time(conc = conc, time = time)
    time <- snap_time(time, time.dose)
  }
  mask.positive.time <- ((time > time.dose) %in% TRUE) & !is.na(conc)
  positive.time <- time[mask.positive.time]
  if (length(positive.time) < 2)
    return(NA)
  # If there is enough data, proceed to calculate
  mask.1 <- time %in% positive.time[1]
  mask.2 <- time %in% positive.time[2]
  c1 <- conc[mask.1]
  c2 <- conc[mask.2]
  t1 <- time[mask.1]
  t2 <- time[mask.2]
  if (c2 < c1 &&
      c2 > 0) {
    exp(log(c1) - (log(c2)-log(c1))/(t2-t1)*(t1 - time.dose))
  } else {
    NA
  }
}

#' @describeIn pk.calc.c0 Use `C0` = `conc[time %in% time.dose]` if it is
#'   nonzero.
pk.calc.c0.method.c0 <- function(conc, time, time.dose=0, check=TRUE) {
  if (check) {
    assert_conc_time(conc = conc, time = time)
    time <- snap_time(time, time.dose)
  }
  # If there is a non-missing and nonzero concentration measurement
  # at time.dose, that's our answer.
  mask.dose <- (time %in% time.dose) & !(conc %in% c(NA, 0))
  if (any(mask.dose)) {
    conc[mask.dose]
  } else {
    NA
  }
}

#' @describeIn pk.calc.c0 Use `C0` = `conc[time %in% time.dose]` if it is
#'   nonzero and above the first concentration measured after `time.dose`.
pk.calc.c0.method.c0_above_c1 <- function(conc, time, time.dose = 0,
                                          check = TRUE) {
  if (check) {
    assert_conc_time(conc = conc, time = time)
    time <- snap_time(time, time.dose)
  }
  c0 <-
    pk.calc.c0.method.c0(
      conc = conc, time = time, time.dose = time.dose, check = FALSE
    )
  c1 <-
    pk.calc.c0.method.c1(
      conc = conc, time = time, time.dose = time.dose, check = FALSE
    )
  if (length(c0) == 1L && isTRUE(c0 > c1)) {
    c0
  } else {
    NA
  }
}

#' @describeIn pk.calc.c0 Use `C0` = `C1`.
pk.calc.c0.method.c1 <- function(conc, time, time.dose=0, check=TRUE) {
  if (check) {
    assert_conc_time(conc = conc, time = time)
    time <- snap_time(time, time.dose)
  }
  mask.post.dose <- ((time > time.dose) %in% TRUE) & !is.na(conc)
  if (any(mask.post.dose)) {
    conc[mask.post.dose][1]
  } else {
    NA
  }
}

#' @describeIn pk.calc.c0 Use `C0` = 0 (typically used for single dose oral and
#'   IV infusion)
pk.calc.c0.method.set0 <- function(conc, time, time.dose=0, check=TRUE) {
  0
}

#' @describeIn pk.calc.c0 Use `C0` = Cmin (typically used for multiple dose oral
#'   and IV infusion but not IV bolus)
pk.calc.c0.method.cmin <- function(conc, time, time.dose=0, check=TRUE) {
  pk.calc.cmin(conc, check=check)
}

# Add the column to the interval specification
add.interval.col("c0",
                 FUN="pk.calc.c0",
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="C0",
                 desc="Initial conc after IV bolus",
                 depends=NULL,
                 pptestcd_cdisc="C0",
                 pptest_cdisc="Initial Conc",
                 formula=paste0(
                   "$C_0 = \\text{if measured and above } C_1\\text{, } ",
                   "C_{t=0}; \\text{ else, } C_0 = C_1 \\exp\\left(",
                   "-\\frac{\\ln(C_2) - \\ln(C_1)}{t_2-t_1} ",
                   "(t_1 - t_{\\text{dose}})\\right)$"
                 ),
                 formula_note=paste(
                   "Methods are tried in order: c0_above_c1, logslope, c1,",
                   "cmin, set0; the formula shows c0_above_c1 and logslope"
                 ),
                 tier = "common")
PKNCA.set.summary(
  name="c0",
  description="geometric mean and geometric coefficient of variation",
  point=business.geomean,
  spread=business.geocv
)
