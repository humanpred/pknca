# Calculate the simple parameters for PK.

#' Calculate the adjusted r-squared value
#'
#' @param r.sq The r-squared value
#' @param n The number of points
#' @return The numeric adjusted r-squared value.  `r.sq` and `n` must be the
#'   same length (scalars are not recycled); an empty pair gives an empty
#'   result.
#' @family Half-life and elimination
#' @export
adj.r.squared <- function(r.sq, n) {
  args <- pknca_recycle(
    r.sq = r.sq,
    n = n,
    .scalar = character(),
    .message = "r.sq and n must be the same length.",
    .class = "pknca_error_adj_r_squared_length"
  )
  r.sq <- args$r.sq
  n <- args$n
  mask_le2 <- !is.na(n) & n <= 2
  if (any(mask_le2)) {
    rlang::warn(
      "n must be > 2 for adj.r.squared",
      class = "pknca_warning_adjr2_2points"
    )
  }
  ret <- rep(NA_real_, length(r.sq))
  mask_calc <- !mask_le2
  ret[mask_calc] <-
    1 - (1 - r.sq[mask_calc]) * (n[mask_calc] - 1) / (n[mask_calc] - 2)
  na_with_reason(ret, mask = mask_le2, reason = "n must be > 2")
}

# Set the values of `ret` selected by `mask` to `NA` and, for a single value,
# add `reason` to its "exclude" attribute, which pk.nca() puts in the exclude
# column (see combine_exclude_reasons()).  An attribute describes the whole
# vector, so a longer result gets none rather than one that would also sit
# beside its valid values; pk.nca() calls with single values.  `ret` is
# unchanged when it is empty or when `mask` selects nothing.
na_with_reason <- function(ret, mask, reason) {
  if (length(ret) == 0L) {
    return(ret)
  }
  if (any(mask)) {
    ret[mask] <- NA_real_
    if (length(ret) == 1L) {
      attr(ret, "exclude") <- paste(
        c(attr(ret, "exclude"), reason),
        collapse = "; "
      )
    }
  }
  ret
}

# The result of a concentration at one dose (C0 or Ceoi) for an interval with
# more than one dose
na_multiple_doses <- function() {
  structure(
    NA_real_,
    exclude = "More than one dose in the interval (use one interval per dose)"
  )
}

#' Determine maximum observed PK concentration
#'
#' @inheritParams assert_conc_time
#' @param check Run [assert_conc()]?
#' @return a number for the maximum concentration or NA if all concentrations
#'   are missing, with the reason in its "exclude" attribute
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.cmax <- function(conc, check=TRUE) {
  if (check) {
    assert_conc(conc = conc)
  }
  if (length(conc) == 0 || all(is.na(conc))) {
    structure(NA, exclude = "All concentrations are missing")
  } else {
    max(conc, na.rm=TRUE)
  }
}

pknca_concept(pk.calc.cmax) <- "peak_conc"
# Add the column to the interval specification
add.interval.col("cmax",
                 FUN="pk.calc.cmax",
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="Cmax",
                 desc="Maximum observed concentration",
                 depends=NULL,
                 pptestcd_cdisc="CMAX",
                 pptest_cdisc="Max Conc",
                 formula="$C_{\\max} = \\max_i C_i$",
                 tier = "common")

#' @describeIn pk.calc.cmax Determine the minimum observed PK
#'   concentration
#' @family NCA parameters for concentrations during the intervals
#' @examples
#' conc_data <- Theoph[Theoph$Subject == 1,]
#' pk.calc.cmin(conc_data$conc)
#' @export
pk.calc.cmin <- function(conc, check=TRUE) {
  if (check) {
    assert_conc(conc=conc)
  }
  if (length(conc) == 0 || all(is.na(conc))) {
    structure(NA, exclude = "All concentrations are missing")
  } else {
    min(conc, na.rm=TRUE)
  }
}

pknca_concept(pk.calc.cmin) <- "min_conc"
# Add the column to the interval specification
add.interval.col("cmin",
                 FUN="pk.calc.cmin",
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="Cmin",
                 desc="Minimum observed concentration",
                 depends=NULL,
                 pptestcd_cdisc="CMIN",
                 pptest_cdisc="Min Conc",
                 formula="$C_{\\min} = \\min_i C_i$")

#' Determine time of maximum observed PK concentration
#'
#' Input restrictions are:
#' \enumerate{
#'   \item the `conc` and `time` must be the same length,
#'   \item the `time` may have no NAs,
#' }
#' `NA` will be returned if:
#' \enumerate{
#'   \item the length of `conc` and `time` is 0
#'   \item all `conc` is 0 or `NA`
#' }
#'
#' @inheritParams assert_conc_time
#' @inheritParams PKNCA.choose.option
#' @inheritParams clean.conc.blq
#' @param first.tmax If there is more than one time point with the maximum value (Cmax or ERmax),
#'   which time should be selected for Tmax/ERTmax?  If 'TRUE', the first will be selected. If not, then the
#'   last is considered Tmax/ERTmax.
#' @returns The time of the maximum concentration, or `NA` with the reason in
#'   its "exclude" attribute when no concentration is above zero
#' @family NCA time parameters
#' @examples
#' conc_data <- Theoph[Theoph$Subject == 1,]
#' pk.calc.tmax(conc = conc_data$conc, time = conc_data$Time)
#' @export
pk.calc.tmax <- function(conc, time,
                         options=list(),
                         first.tmax=NULL,
                         check=TRUE) {
  first.tmax <- PKNCA.choose.option(name="first.tmax", value=first.tmax, options=options)
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  if (length(conc) == 0 || all(is.na(conc))) {
    structure(NA, exclude = "All concentrations are missing")
  } else if (all(conc %in% c(NA, 0))) {
    structure(NA, exclude = "No concentration is above zero")
  } else {
    ret <- time[conc %in% pk.calc.cmax(conc, check=FALSE)]
    if (first.tmax) {
      ret[1]
    } else {
      ret[length(ret)]
    }
  }
}

pknca_concept(pk.calc.tmax) <- "peak_time"
# Add the column to the interval specification
add.interval.col("tmax",
                 FUN="pk.calc.tmax",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Tmax",
                 desc="Time of maximum observed conc",
                 depends=NULL,
                 pptestcd_cdisc="TMAX",
                 pptest_cdisc="Time of CMAX Observation",
                 formula="$T_{\\max} = t_{i: C_i = C_{\\max}}$",
                 tier = "common")

#' Determine time of minimum observed PK concentration
#'
#' Input restrictions are:
#' \enumerate{
#'   \item the `conc` and `time` must be the same length,
#'   \item the `time` may have no NAs,
#' }
#' `NA` will be returned if:
#' \enumerate{
#'   \item the length of `conc` and `time` is 0
#'   \item all `conc` is `NA`
#' }
#'
#' @inheritParams assert_conc_time
#' @inheritParams PKNCA.choose.option
#' @inheritParams clean.conc.blq
#' @param first.tmin If there is more than one time point with the minimum value (Cmin),
#'   which time should be selected for Tmin?  If 'TRUE', the first will be selected. If not,
#'   then the last is considered Tmin.
#' @returns The time of the minimum concentration, or `NA` with the reason in
#'   its "exclude" attribute when all concentrations are missing
#' @family NCA time parameters
#' @examples
#' conc_data <- Theoph[Theoph$Subject == 1,]
#' pk.calc.tmin(conc = conc_data$conc, time = conc_data$Time)
#' @export
pk.calc.tmin <- function(conc, time,
                         options=list(),
                         first.tmin=NULL,
                         check=TRUE) {
  first.tmin <- PKNCA.choose.option(name="first.tmin", value=first.tmin, options=options)
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  if (length(conc) == 0 || all(is.na(conc))) {
    structure(NA, exclude = "All concentrations are missing")
  } else {
    ret <- time[conc %in% pk.calc.cmin(conc, check=FALSE)]
    if (first.tmin) {
      ret[1]
    } else {
      ret[length(ret)]
    }
  }
}

pknca_concept(pk.calc.tmin) <- "min_time"
# Add the column to the interval specification
add.interval.col("tmin",
                 FUN="pk.calc.tmin",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Tmin",
                 desc="Time of minimum observed conc",
                 depends=NULL,
                 pptestcd_cdisc="TMIN",
                 pptest_cdisc="Time of CMIN Observation")


#' Determine time of last observed concentration above the limit of
#' quantification.
#'
#' `NA` will be returned if all `conc` are `NA` or 0.
#'
#' A concentration that the `conc.blq` or `conc.na` option replaces with a
#' number counts as a measurement for `pk.calc.tlast()`, as it does for the AUC
#' and the half-life.
#'
#' @inheritParams assert_conc_time
#' @inheritParams clean.conc.blq
#' @param check Run [assert_conc_time()]?  For `pk.calc.tlast()` and
#'   `pk.calc.clast.obs()` (not `pk.calc.tfirst()`), this also applies the
#'   `conc.blq` and `conc.na` options (see [clean.conc.blq()]) first; with
#'   `check = FALSE`, `conc` must already be cleaned.
#' @returns The time of the last (`pk.calc.tlast()`) or first
#'   (`pk.calc.tfirst()`) observed concentration measurement, or `NA` with the
#'   reason in its "exclude" attribute when no concentration is above zero
#' @family NCA time parameters
#' @export
pk.calc.tlast <- function(conc, time, check=TRUE, options=list()) {
  if (check) {
    assert_conc_time(conc = conc, time = time)
    data <- clean.conc.blq(conc = conc, time = time, options = options, check = FALSE)
    conc <- data$conc
    time <- data$time
  }
  if (all(is.na(conc))) {
    structure(NA, exclude = "All concentrations are missing")
  } else if (all(conc %in% c(NA, 0))) {
    structure(NA, exclude = "No concentration is above zero")
  } else {
    max(time[!(conc %in% c(NA, 0))])
  }
}

pknca_concept(pk.calc.tlast) <- "last_time"
# Add the column to the interval specification
add.interval.col("tlast",
                 FUN="pk.calc.tlast",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Tlast",
                 desc="Time of last conc above LOQ",
                 depends=NULL,
                 pptestcd_cdisc="TLST",
                 pptest_cdisc="Time of Last Nonzero Conc",
                 formula="$T_{\\text{last}} = t_{i: C_i > 0, i = \\max}$")

#' @describeIn pk.calc.tlast Determine the first concentration above
#'   the limit of quantification.
#' @export
pk.calc.tfirst <- function(conc, time, check=TRUE) {
  if (check) {
    assert_conc_time(conc, time)
  }
  if (all(is.na(conc))) {
    structure(NA, exclude = "All concentrations are missing")
  } else if (all(conc %in% c(NA, 0))) {
    structure(NA, exclude = "No concentration is above zero")
  } else {
    min(time[!(conc %in% c(NA, 0))])
  }
}

pknca_concept(pk.calc.tfirst) <- "first_time"
# Add the column to the interval specification
add.interval.col("tfirst",
                 FUN="pk.calc.tfirst",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Tfirst",
                 desc="Time of first conc above LOQ",
                 depends=NULL,
                 pptestcd_cdisc="TFIRST",
                 pptest_cdisc="Time of First Nonzero Conc",
                 formula="$T_{\\text{first}} = t_{i: C_i > 0, i = \\min}$")

#' Determine the last observed concentration above the limit of quantification
#' (LOQ).
#'
#' If all concentrations are missing, `NA_real_` is returned.  If all
#' concentrations are zero (below the limit of quantification) or missing, zero
#' is returned.  If Tlast is NA (due to no non-missing above LOQ measurements),
#' this will return `NA_real_`.
#'
#' A concentration that the `conc.blq` or `conc.na` option replaces with a
#' number counts as a measurement, as it does for [pk.calc.tlast()], the AUC,
#' and the half-life.
#'
#' @inheritParams assert_conc_time
#' @inheritParams pk.calc.tlast
#' @returns The last observed concentration above the LOQ, or `NA` with the
#'   reason in its "exclude" attribute when all concentrations are missing
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.clast.obs <- function(conc, time, check=TRUE, options=list()) {
  if (check) {
    assert_conc_time(conc = conc, time = time)
    data <- clean.conc.blq(conc = conc, time = time, options = options, check = FALSE)
    conc <- data$conc
    time <- data$time
  }
  if (all(is.na(conc))) {
    structure(NA_real_, exclude = "All concentrations are missing")
  } else if (all(conc %in% c(0, NA))) {
    0
  } else {
    tlast <- pk.calc.tlast(conc, time, check = FALSE)
    if (!is.na(tlast)) {
      conc[time %in% tlast]
    } else {
      NA_real_
    }
  }
}

pknca_concept(pk.calc.clast.obs) <- "last_conc"
# Add the column to the interval specification
add.interval.col("clast.obs",
                 FUN="pk.calc.clast.obs",
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="Clast",
                 desc="Last conc observed above LOQ",
                 depends=NULL,
                 pptestcd_cdisc="CLST",
                 pptest_cdisc="Last Nonzero Conc",
                 formula="$C_{\\text{last,obs}} = C_{i: t_i = T_{\\text{last}}}$")

#' Calculate the effective half-life
#'
#' @details thalf.eff is `log(2)*mrt`.
#'
#' @param mrt the mean residence time to infinity
#' @return the numeric value of the effective half-life
#' @family Half-life and elimination
#' @export
pk.calc.thalf.eff <- function(mrt) {
  log(2)*mrt
}

pknca_concept(pk.calc.thalf.eff) <- "effective_half_life"
register_simple_family("thalf.eff")


#' Calculate the AUC percent extrapolated
#'
#' @details aucpext is `100*(1-auclast/aucinf)`.
#'
#' @param auclast the area under the curve from time 0 to the last measurement
#'   above the limit of quantification
#' @param aucinf the area under the curve from time 0 to infinity
#' @returns The numeric value of the AUC percent extrapolated, or `NA_real_`
#'   if `aucinf` or `auclast` is `NA` or `aucinf` is zero (a negative value is
#'   calculated, with a warning).  `auclast` and `aucinf` must be the same
#'   length (scalars are not recycled); an empty pair gives an empty result.
#'   A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @family Half-life and elimination
#' @export
pk.calc.aucpext <- function(auclast, aucinf) {
  args <- pknca_recycle(
    auclast = auclast,
    aucinf = aucinf,
    .scalar = character(),
    .message = "auclast and aucinf must be the same length.",
    .class = "pknca_error_auclast_aucinf_length"
  )
  auclast <- args$auclast
  aucinf <- args$aucinf
  ret <- rep(NA_real_, length(auclast))
  mask_na <-
    is.na(auclast) |
    is.na(aucinf)
  mask_negative <-
    !mask_na &
    (aucinf <= 0 |
       auclast <= 0)
  mask_greater <-
    !mask_na &
    (auclast >= aucinf)
  mask_calc <- !mask_na & !(aucinf %in% 0)
  if (any(mask_greater))
    rlang::warn(
      "aucpext is typically only calculated when aucinf is greater than auclast.",
      class = "pknca_warning_aucpext_aucinf_le_auclast"
    )
  if (any(mask_negative))
    rlang::warn(
      "aucpext is typically only calculated when both aucinf and auclast are positive.",
      class = "pknca_warning_aucpext_aucinf_auclast_positive"
    )
  ret[mask_calc] <-
    100*(1-auclast[mask_calc]/aucinf[mask_calc])
  na_with_reason(ret, mask = !mask_na & aucinf %in% 0, reason = "AUCinf is zero")
}

pknca_concept(pk.calc.aucpext) <- "auc_extrapolation"

# Add the columns to the interval specification
add.interval.col("aucpext.inf.obs", historical_names = "aucpext.obs",
                 FUN="pk.calc.aucpext",
                 values=c(FALSE, TRUE),
                 unit_type="%",
                 pretty_name="AUCpext (based on AUCinf,obs)",
                 desc="% AUCinf extrap after Tlast, obs",
                 formalsmap=list(aucinf="aucinf.obs"),
                 depends=c("auclast", "aucinf.obs"),
                 pptestcd_cdisc="AUCPEO",
                 pptest_cdisc="AUC %Extrapolation Obs",
                 formula="$\\%AUC_{\\text{ext,obs}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\infty,\\text{obs}}}\\right)$",
                 tier = "common")

add.interval.col("aucpext.inf.pred", historical_names = "aucpext.pred",
                 FUN="pk.calc.aucpext",
                 values=c(FALSE, TRUE),
                 unit_type="%",
                 pretty_name="AUCpext (based on AUCinf,pred)",
                 desc="% AUCinf extrap after Tlast, pred",
                 formalsmap=list(aucinf="aucinf.pred"),
                 depends=c("auclast", "aucinf.pred"),
                 pptestcd_cdisc="AUCPEP",
                 pptest_cdisc="AUC %Extrapolation Pred",
                 formula="$\\%AUC_{\\text{ext,pred}} = 100 \\cdot \\left(1 - \\frac{AUC_{\\text{last}}}{AUC_{\\infty,\\text{pred}}}\\right)$")

add.interval.col(
  name = "aucivpext.inf.obs",
  FUN = "pk.calc.aucpext",
  values = c(FALSE, TRUE),
  unit_type = "%",
  pretty_name = "AUCpext (for IV dosing, based on AUCinf,obs)",
  desc = "% AUCinf extrap after Tlast, IV, obs",
  formalsmap = list(auclast = "aucivlast", aucinf = "aucivinf.obs"),
  depends = c("aucivlast", "aucivinf.obs"),
  # Shares the plain aucpext.inf.obs CDISC code
  pptestcd_cdisc = "AUCPEO",
  pptest_cdisc = "AUC %Extrapolation Obs",
  formula = paste0(
    "$\\%AUC_{\\text{iv,ext,obs}} = 100 \\cdot \\left(1 - ",
    "\\frac{AUC_{\\text{iv,last}}}{AUC_{\\text{iv,}\\infty\\text{,obs}}}",
    "\\right)$"
  ),
  tier = "common"
)

add.interval.col(
  name = "aucivpext.inf.pred",
  FUN = "pk.calc.aucpext",
  values = c(FALSE, TRUE),
  unit_type = "%",
  pretty_name = "AUCpext (for IV dosing, based on AUCinf,pred)",
  desc = "% AUCinf extrap after Tlast, IV, pred",
  formalsmap = list(auclast = "aucivlast", aucinf = "aucivinf.pred"),
  depends = c("aucivlast", "aucivinf.pred"),
  # Shares the plain aucpext.inf.pred CDISC code
  pptestcd_cdisc = "AUCPEP",
  pptest_cdisc = "AUC %Extrapolation Pred",
  formula = paste0(
    "$\\%AUC_{\\text{iv,ext,pred}} = 100 \\cdot \\left(1 - ",
    "\\frac{AUC_{\\text{iv,last}}}{AUC_{\\text{iv,}\\infty\\text{,pred}}}",
    "\\right)$"
  )
)


#' Calculate the elimination rate (Kel)
#'
#' @param kel is `1/mrt`, not to be confused with lambda.z.
#'
#' @param mrt the mean residence time
#' @returns the numeric value of the elimination rate
#' @family Clearance and volume parameters
#' @export
pk.calc.kel <- function(mrt) {
  1/mrt
}

pknca_concept(pk.calc.kel) <- "elimination_rate"
register_simple_family("kel")


#' Calculate the (observed oral) clearance
#'
#' @details cl is `dose/auc`.
#'
#' @param dose the dose administered
#' @param auc The area under the concentration-time curve.
#' @returns the numeric value of the total (CL) or observed oral clearance
#'   (CL/F).  A result of length one that is `NA` because of missing or unusable
#'   data has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @details If `auc` has length 1, the function assumes all values of `dose`
#'   were given in a single interval and uses `sum(dose)` (returning `NA` with
#'   an `"exclude"` reason if `dose` is empty).  Otherwise `dose` and `auc` must
#'   have the same length (scalars are not recycled and `dose` is not summed);
#'   an empty pair gives an empty result.
#' @references Gabrielsson J, Weiner D. "Section 2.5.1 Derivation of clearance."
#'   Pharmacokinetic & Pharmacodynamic Data Analysis: Concepts and Applications,
#'   4th Edition.  Stockholm, Sweden: Swedish Pharmaceutical Press, 2000. 86-7.
#' @family Clearance and volume parameters
#' @export
pk.calc.cl <- function(dose, auc) {
  if (length(auc) == 1L) {
    # sum() of nothing is 0, which would be a wrong answer, not a missing one
    if (length(dose) == 0L) {
      return(structure(NA_real_, exclude = "No dose in the interval"))
    }
    dose <- sum(dose)
  } else {
    args <- pknca_recycle(
      dose = dose,
      auc = auc,
      .scalar = character(),
      .message = paste(
        "dose and auc must be the same length unless auc has length 1."
      ),
      .class = "pknca_error_cl_length"
    )
    dose <- args$dose
    auc <- args$auc
  }
  ret <- dose / auc
  ret <- na_with_reason(
    ret,
    mask = !is.na(auc) & is.na(dose),
    reason = "Dose is missing"
  )
  na_with_reason(
    ret,
    mask = !is.na(auc) & (auc <= 0),
    reason = "AUC is zero or negative"
  )
}

pknca_concept(pk.calc.cl) <- "clearance"
register_simple_family("cl")


#' Calculate the absolute (or relative) bioavailability
#'
#' @details f is `(auc2/dose2)/(auc1/dose1)`.
#'
#' @param dose1 The dose administered in route or method 1
#' @param dose2 The dose administered in route or method 2
#' @param auc1 The AUC from 0 to infinity or 0 to tau administered in route or
#'   method 1
#' @param auc2 The AUC from 0 to infinity or 0 to tau administered in route or
#'   method 2
#' @returns The bioavailability.  `auc1` and `auc2` must be the same length
#'   (scalars are not recycled), and `dose1` and `dose2` must each be length 1
#'   or that same length.  A result of length one that is `NA` because of
#'   missing or unusable data has the reason in its "exclude" attribute, which
#'   [pk.nca()] reports.  An empty input pair gives an empty result.
#' @export
pk.calc.f <- function(dose1, auc1, dose2, auc2) {
  args <- pknca_recycle(
    dose1 = dose1,
    auc1 = auc1,
    dose2 = dose2,
    auc2 = auc2,
    .scalar = c("dose1", "dose2"),
    .message = paste(
      "auc1 and auc2 must be the same length, and dose1 and dose2 must each",
      "be length 1 or that same length."
    ),
    .class = "pknca_error_f_length"
  )
  dose1 <- args$dose1
  auc1 <- args$auc1
  dose2 <- args$dose2
  auc2 <- args$auc2
  ret <- (auc2 / dose2) / (auc1 / dose1)
  # A missing AUC carries its own reason from its calculation
  ret[is.na(auc1)] <- NA_real_
  ret <- na_with_reason(
    ret,
    mask = is.na(dose1) | is.na(dose2),
    reason = "Dose is missing"
  )
  ret <- na_with_reason(
    ret,
    mask = (!is.na(dose1) & dose1 <= 0) | (!is.na(dose2) & dose2 <= 0),
    reason = "Dose is zero or negative"
  )
  na_with_reason(
    ret,
    mask = !is.na(auc1) & auc1 <= 0,
    reason = "AUC is zero or negative"
  )
}

pknca_concept(pk.calc.f) <- "bioavailability"
register_simple_family("f")


#' Calculate the mean residence time (MRT) for single-dose or multiple-dose
#' data.
#'
#' @details mrt is `aumc/auc - MIT` where `MIT` is the mean input time of the
#'   dose.  `MIT = 0` for oral administration.  For an IV infusion that starts
#'   at the beginning of the interval, `MIT = duration.dose/2`.
#'
#'   When an interval holds more than one dose row (for example, a variable-rate
#'   infusion given as one row per constant-rate segment, or a bolus plus an
#'   infusion), the mean input time is the dose-weighted mean of the midpoints
#'   of the inputs, with times relative to the interval start (the same origin
#'   as the AUMC): `MIT = sum(dose*(time.dose + duration.dose/2))/sum(dose)`.
#'   A bolus (`duration.dose = 0`) contributes its dose time.  The result is a
#'   single value per interval.
#'
#' @param auc the AUC from 0 to infinity or 0 to tau (length 1)
#' @param aumc the AUMC from 0 to infinity or 0 to tau (length 1)
#' @param duration.dose The duration of the dose (usually an infusion duration
#'   for an IV infusion).  May be a vector with one value per dose in the
#'   interval, or a single value recycled to the number of doses.
#' @param dose The dose amount(s) in the interval, used to weight the mean input
#'   time when there is more than one dose.  It is required when there is more
#'   than one dose (a single value is recycled to the number of doses); with a
#'   single dose it does not affect the result.
#' @param time.dose The time(s) of the dose(s) relative to the start of the
#'   interval (the same origin as `aumc`).  When missing, the dose is assumed to
#'   be at the interval start (time 0).  When given, its length sets the number
#'   of doses and is not recycled.
#' @returns the numeric value of the mean residence time (a single value per
#'   call).  A result of length one that is `NA` because of missing or unusable
#'   data has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @family Mean residence time
#' @export
pk.calc.mrt <- function(auc, aumc) {
  pk.calc.mrt.iv(auc, aumc, duration.dose=0)
}

pknca_concept(pk.calc.mrt) <- "mrt"


#' @describeIn pk.calc.mrt MRT for an IV infusion or IV bolus
#' @export
pk.calc.mrt.iv <- function(auc, aumc, duration.dose, dose = NULL, time.dose = NULL) {
  if (length(auc) != 1L || length(aumc) != 1L) {
    rlang::abort(
      sprintf(
        "MRT must be a single value per interval (auc: %d, aumc: %d).",
        length(auc), length(aumc)
      ),
      class = "pknca_error_mrt_not_scalar"
    )
  }
  mit <- pk_mean_input_time(dose, time.dose, duration.dose)
  ret <- aumc/auc - as.numeric(mit)
  # A missing AUC carries its own reason from its calculation
  ret[is.na(auc)] <- NA_real_
  ret <- na_with_reason(ret, mask = !is.na(auc) & is.na(mit), reason = attr(mit, "exclude"))
  na_with_reason(
    ret,
    mask = !is.na(auc) & auc <= 0,
    reason = "AUC is zero or negative"
  )
}

# The mean input time (MIT) of all of the doses in an interval.
#
# The MIT is the dose-weighted mean of the midpoint of each input, with times
# relative to the interval start (the same origin as the AUMC).  For a single
# infusion at the start of the interval, it is `duration.dose/2`.  A bolus
# (`duration.dose = 0`) contributes its dose time.
#
# @param dose The dose amounts (used as weights; not required for a single dose).
#   Length 1 (recycled) or one value per dose.
# @param time.dose The dose times relative to the interval start (pk.nca() has
#   already subtracted the interval start, so do not subtract it again).  One
#   value per dose (not recycled).  `NULL` means that the dose(s) are at the
#   interval start.
# @param duration.dose The dose durations; length 1 (recycled) or one value per
#   dose.
# @param call Calling environment for length errors.
# @returns A scalar mean input time, `NA_real_` when it cannot be determined
#   (with the reason in its "exclude" attribute)
# @noRd
pk_mean_input_time <- function(dose = NULL,
                               time.dose = NULL,
                               duration.dose,
                               call = rlang::caller_env()) {
  checkmate::assert_numeric(duration.dose, lower = 0, finite = TRUE)
  if (!is.null(time.dose)) {
    checkmate::assert_numeric(time.dose, finite = TRUE)
  }
  if (!is.null(dose)) {
    checkmate::assert_numeric(dose, lower = 0, finite = TRUE)
  }
  recycle_args <- list(duration.dose = duration.dose)
  scalar_args <- "duration.dose"
  if (!is.null(time.dose)) {
    recycle_args$time.dose <- time.dose
  }
  if (!is.null(dose)) {
    recycle_args$dose <- dose
    scalar_args <- c(scalar_args, "dose")
  }
  recycled <- do.call(
    pknca_recycle,
    c(
      recycle_args,
      list(
        .scalar = scalar_args,
        .message = paste(
          "duration.dose and dose must each be length 1 or match the",
          "number of doses."
        ),
        .class = "pknca_error_mrt_dose_length",
        .call = call
      )
    )
  )
  duration.dose <- recycled$duration.dose
  n_dose <- length(duration.dose)
  if (n_dose == 0L) {
    return(structure(NA_real_, exclude = "No dose in the interval"))
  }
  time.dose <-
    if (is.null(time.dose)) rep(0, n_dose) else recycled$time.dose
  if (is.null(dose)) {
    # dose is only used as a weight, so it is required for more than one dose
    checkmate::assert_numeric(
      dose, len = n_dose, lower = 0, finite = TRUE, null.ok = n_dose == 1L
    )
  } else {
    dose <- recycled$dose
  }

  midpoint <- time.dose + duration.dose/2
  if (anyNA(midpoint)) {
    return(structure(NA_real_, exclude = "A dose time or duration is missing"))
  }
  if (n_dose == 1L) {
    # The weight does not matter for a single dose
    return(as.numeric(midpoint))
  }
  if (anyNA(dose) || sum(dose) <= 0) {
    return(structure(NA_real_, exclude = "A dose amount is missing, or the doses sum to zero"))
  }
  as.numeric(sum(dose*midpoint)/sum(dose))
}

pknca_concept(pk.calc.mrt.iv) <- "mrt"


#' @describeIn pk.calc.mrt MRT for steady-state multiple-dose data with linear
#'   (time-invariant) kinetics
#'
#' @details `mrt.md` is `aumctau/auctau + tau*(aucinf - auctau)/auctau` and
#'   applies to steady-state multiple dosing with equal intervals (`tau`) under
#'   linear (time-invariant) kinetics.  The relation follows from linear
#'   superposition: `aucinf` is the area to infinity at steady state (`auctau`
#'   plus the tail extrapolated after `tau`), not a single-dose AUC.  When PK
#'   are linear, this equation recovers the same MRT (and Vss) from a
#'   steady-state dosing interval as from a single-dose profile; it does not
#'   apply when PK are nonlinear.  The ratio `aumctau/auctau` on its own
#'   (`mrt.int.last` or `mrt.last` over a dosing interval) leaves out the drug
#'   still in the body at the end of the interval and underestimates MRT
#'   substantially; the `tau*(aucinf - auctau)/auctau` term accounts for it.
#'
#'   Within [pk.nca()], `tau` is detected from the dose times of the group with
#'   [find.tau()].  When the dosing data hold a single dose (a common
#'   steady-state design where only the profiled dose is recorded), nothing
#'   repeats and nothing can be detected, so give `tau` as a column of the
#'   interval specification instead; a `tau` column always takes precedence
#'   over detection.  If `tau` can be neither given nor detected, the parameter
#'   is `NA` with a warning.
#'
#' @param auctau the AUC from time 0 to the end of the dosing interval (tau).
#' @param aumctau the AUMC from time 0 to the end of the dosing interval (tau).
#' @param aucinf the AUC from time 0 to infinity at steady state (i.e. `auctau`
#'   plus the tail extrapolated after `tau`, not a single-dose AUC).
#' @inheritParams assert_dosetau
#' @param start,end The start and end of the interval, which must be one dosing
#'   interval apart (`end - start` equal to `tau`).  When either is `NULL`, the
#'   length of the interval is not checked.
#' @returns The mean residence time.  A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @export
pk.calc.mrt.md <- function(auctau, aumctau, aucinf, tau, start = NULL,
                           end = NULL) {
  pk.calc.mrt.md.iv(
    auctau=auctau, aumctau=aumctau, aucinf=aucinf, tau=tau, duration.dose=0,
    start = start, end = end
  )
}

pknca_concept(pk.calc.mrt.md) <- "mrt"


#' @describeIn pk.calc.mrt MRT for steady-state multiple-dose data with linear
#'   (time-invariant) kinetics given as an IV infusion or IV bolus
#'
#' @details mrt.ivmd is mrt.md less the mean input time, the same correction
#'   that mrt.iv applies to the single-dose MRT (half of the infusion duration
#'   for a single infusion at the start of the interval).  Without it, MRT and
#'   everything derived from it are high by the mean input time.
#'
#' @export
pk.calc.mrt.md.iv <- function(auctau, aumctau, aucinf, tau, duration.dose,
                              dose = NULL, time.dose = NULL,
                              start = NULL, end = NULL) {
  scalar_bad <-
    length(auctau) != 1L ||
    length(aumctau) != 1L ||
    length(aucinf) != 1L ||
    length(tau) != 1L ||
    (!is.null(start) && length(start) != 1L) ||
    (!is.null(end) && length(end) != 1L)
  if (scalar_bad) {
    lens <- c(
      sprintf("auctau: %d", length(auctau)),
      sprintf("aumctau: %d", length(aumctau)),
      sprintf("aucinf: %d", length(aucinf)),
      sprintf("tau: %d", length(tau)),
      if (!is.null(start)) sprintf("start: %d", length(start)),
      if (!is.null(end)) sprintf("end: %d", length(end))
    )
    rlang::abort(
      sprintf(
        "MRT must be a single value per interval (%s).",
        paste(lens, collapse = ", ")
      ),
      class = "pknca_error_mrt.md_not_scalar"
    )
  }
  mit <- pk_mean_input_time(dose, time.dose, duration.dose)
  ret <- aumctau/auctau + tau*(aucinf-auctau)/auctau - as.numeric(mit)
  # A missing AUC carries its own reason from its calculation
  ret[is.na(auctau)] <- NA_real_
  ret <- na_with_reason(ret, mask = !is.na(auctau) & is.na(tau), reason = "The dosing interval (tau) is not known")
  if (!is.null(start) && !is.null(end)) {
    # `auctau` and `aumctau` are the interval AUC and AUMC, which are over
    # exactly one dosing interval only when the interval is `tau` long (a
    # missing start or end cannot show that it is)
    is_tau <-
      abs(end - start - tau) <= sqrt(.Machine$double.eps) * pmax(abs(tau), 1)
    not_tau <- !is.na(auctau) & !is.na(tau) & !(is_tau %in% TRUE)
    ret <-
      na_with_reason(
        ret, mask = not_tau,
        reason =
          "The interval is not one dosing interval (end - start must equal tau)"
      )
  }
  ret <- na_with_reason(ret, mask = !is.na(auctau) & is.na(mit), reason = attr(mit, "exclude"))
  na_with_reason(
    ret,
    mask = !is.na(auctau) & auctau <= 0,
    reason = "AUC is zero or negative"
  )
}

pknca_concept(pk.calc.mrt.md.iv) <- "mrt"
register_simple_family("mrt")


#' Calculate the terminal volume of distribution (Vz)
#'
#' @details vz is `cl/lambda.z`.
#'
#' @inheritParams assert_lambdaz
#' @param cl the clearance (or apparent observed clearance)
#' @returns The terminal volume of distribution.  `cl` and `lambda.z` must be
#'   the same length (scalars are not recycled); an empty pair gives an empty
#'   result.
#' @family Clearance and volume parameters
#' @export
pk.calc.vz <- function(cl, lambda.z) {
  assert_lambdaz(lambda.z)
  args <- pknca_recycle(
    cl = cl,
    lambda.z = lambda.z,
    .scalar = character(),
    .message = "cl and lambda.z must be the same length.",
    .class = "pknca_error_cl_lambdaz_length"
  )
  args$cl / args$lambda.z
}

pknca_concept(pk.calc.vz) <- "volume_z"
register_simple_family("vz")


#' @describeIn pk.calc.vz Steady-state volume of distribution (Vss)
#'
#' @details vss is `cl*mrt`.
#' @param mrt the mean residence time
#' @return the volume of distribution at steady-state.  `cl` and `mrt` must be
#'   the same length (scalars are not recycled); an empty pair gives an empty
#'   result.
#' @export
pk.calc.vss <- function(cl, mrt) {
  args <- pknca_recycle(
    cl = cl,
    mrt = mrt,
    .scalar = character(),
    .message = "cl and mrt must be the same length.",
    .class = "pknca_error_vss_length"
  )
  args$cl * args$mrt
}

pknca_concept(pk.calc.vss) <- "volume_ss"
register_simple_family("vss")


#' Calculate the average concentration during an interval.
#'
#' @details cav is `auc/(end-start)`.
#'
#' @param auc The area under the curve during the interval
#' @inheritParams assert_intervaltime_single
#' @returns The Cav (average concentration during the interval).  `start` and
#'   `end` must each be length 1 or the same length as `auc` (`auc` is not
#'   recycled); an empty `auc` with scalar or empty `start` and `end` gives an
#'   empty result.  A result of length one that is `NA` because of missing or
#'   unusable data has the reason in its "exclude" attribute, which [pk.nca()]
#'   reports.
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.cav <- function(auc, start, end) {
  args <- pknca_recycle(
    auc = auc,
    start = start,
    end = end,
    .scalar = c("start", "end"),
    .message = paste(
      "start and end must each be length 1 or the same length as auc."
    ),
    .class = "pknca_error_cav_length"
  )
  auc <- args$auc
  start <- args$start
  end <- args$end
  ret <- auc / (end - start)
  ret <- na_with_reason(
    ret,
    mask = is.na(end) | is.na(start),
    reason = "The interval start or end is missing"
  )
  na_with_reason(
    ret,
    mask = !is.na(end) & !is.na(start) & end == start,
    reason = "The interval has zero duration"
  )
}

pknca_concept(pk.calc.cav) <- "average_conc"
register_simple_family("cav")


#' Determine the trough (end of interval) concentration
#'
#' @details `time` and `end` (or `start`) must be on the same time scale.
#'   [pk.nca()] gives `time` relative to the start of the interval, so it gives
#'   these functions the bounds of the interval on that scale (the `time.end`
#'   and `time.start` sources of [add.interval.col()]).
#'
#' @inheritParams assert_conc_time
#' @inheritParams assert_intervaltime_single
#' @returns The concentration when `time == end` (`pk.calc.ctrough()`) or
#'   `time == start` (`pk.calc.cstart()`).  If none match, or that
#'   concentration is missing, then `NA` with the reason in its "exclude"
#'   attribute
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.ctrough <- function(conc, time, end) {
  assert_conc_time(conc = conc, time = time)
  mask_end <- time %in% end
  if (sum(mask_end) == 1 && !is.na(conc[mask_end])) {
    conc[mask_end]
  } else if (sum(mask_end) == 0 && length(end) == 1 && is.infinite(end)) {
    structure(NA_real_, exclude = "The interval has no finite end")
  } else if (sum(mask_end) <= 1) {
    structure(
      if (sum(mask_end) == 1) conc[mask_end] else NA_real_,
      exclude = "No non-missing concentration at the end of the interval"
    )
  } else {
    # This should be impossible as assert_conc_time should catch
    # duplicates.
    rlang::abort("More than one time matches the starting time.  Please report this as a bug with a reproducible example.", class = "pknca_error_ctrough_multiple_start_times")  # nocov
  }
}

pknca_concept(pk.calc.ctrough) <- "trough_conc"
add.interval.col("ctrough",
                 FUN="pk.calc.ctrough",
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="Ctrough",
                 desc="Trough (end of interval) conc",
                 depends=NULL,
                 formalsmap=list(end="time.end"),
                 pptestcd_cdisc="CTROUGH",
                 pptest_cdisc="Conc Trough",
                 formula="$C_{\\text{trough}} = C(t_{\\text{end}})$",
                 tier = "common",
                 selection = list(dosing = c("multiple", "steady_state")))


#' @describeIn pk.calc.ctrough Concentration at the beginning of the interval
#'
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.cstart <- function(conc, time, start) {
  assert_conc_time(conc = conc, time = time)
  mask_start <- time %in% start
  if (sum(mask_start) == 1 && !is.na(conc[mask_start])) {
    conc[mask_start]
  } else if (sum(mask_start) <= 1) {
    structure(
      if (sum(mask_start) == 1) conc[mask_start] else NA_real_,
      exclude = "No non-missing concentration at the start of the interval"
    )
  } else {
    # This should be impossible as assert_conc_time should catch
    # duplicates.
    rlang::abort("More than one time matches the starting time.  Please report this as a bug with a reproducible example.", class = "pknca_error_cstart_multiple_start_times")  # nocov
  }
}

pknca_concept(pk.calc.cstart) <- "start_conc"
add.interval.col("cstart",
                 FUN="pk.calc.cstart",
                 values=c(FALSE, TRUE),
                 unit_type="conc",
                 pretty_name="Cstart",
                 desc="The predose concentration",
                 depends=NULL,
                 formalsmap=list(start="time.start"),
                 pptestcd_cdisc="CSTART",
                 pptest_cdisc="Cstart",
                 formula="$C_{\\text{start}} = C(t_{\\text{start}})$")


#' Determine the peak-to-trough ratio
#'
#' @details `ptr` is `cmax/ctrough`.  It is registered with
#'   `unit_type = "unitless"` because it is a ratio of two concentrations
#'   rather than a fraction of a whole, so converting `"fraction"` to `"%"`
#'   leaves it unchanged.
#'
#' @param cmax The maximum observed concentration
#' @param ctrough The last concentration in an interval
#' @return The ratio of cmax to ctrough (if ctrough == 0, NA).  `cmax` and
#'   `ctrough` must be the same length (scalars are not recycled); an empty
#'   pair gives an empty result.  A result of length one that is `NA` because
#'   of missing or unusable data has the reason in its "exclude" attribute,
#'   which [pk.nca()] reports.
#' @family Multiple-dose PK parameters
#' @export
pk.calc.ptr <- function(cmax, ctrough) {
  args <- pknca_recycle(
    cmax = cmax,
    ctrough = ctrough,
    .scalar = character(),
    .message = "cmax and ctrough must be the same length.",
    .class = "pknca_error_ptr_length"
  )
  ret <- args$cmax / args$ctrough
  na_with_reason(ret, mask = args$ctrough %in% 0, reason = "Ctrough is zero")
}

pknca_concept(pk.calc.ptr) <- "fluctuation"
add.interval.col("ptr",
                 FUN="pk.calc.ptr",
                 values=c(FALSE, TRUE),
                 unit_type="unitless",
                 pretty_name="Peak-to-trough ratio",
                 desc="Peak-to-trough ratio",
                 depends=c("cmax", "ctrough"),
                 pptestcd_cdisc="PTROUGHR",
                 pptest_cdisc="Peak Trough Ratio",
                 formula="$PTR = \\frac{C_{\\max}}{C_{\\text{trough}}}$")


#' Determine the observed lag time (time before the first
#' concentration above the limit of quantification or above the first
#' concentration in the interval)
#'
#' Missing concentrations are skipped, as in [pk.calc.cmax()] and the other
#' simple parameters:  the increase is looked for among the measured
#' concentrations.  `NA` is returned when no measured concentration increases
#' (including when every concentration is missing).  Because the lag is found
#' among the measured samples only, a missing sample between the last zero and
#' the first increase can move it:  `pk.calc.tlag(c(0, NA, 5, 8), c(0, 1, 2, 4))`
#' is 0, the time of the last measured zero.
#'
#' @inheritParams assert_conc_time
#' @param check Run [assert_conc_time()]?
#' @returns The time associated with the first increasing concentration, or
#'   `NA` with the reason in its "exclude" attribute when concentrations never
#'   increase
#' @family NCA time parameters
#' @export
pk.calc.tlag <- function(conc, time, check = TRUE) {
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  mask_measured <- !is.na(conc)
  conc <- conc[mask_measured]
  time <- time[mask_measured]
  mask.increase <- c(conc[-1] > conc[-length(conc)], FALSE)
  if (any(mask.increase)) {
    time[mask.increase][1]
  } else if (length(conc) == 0) {
    structure(NA_real_, exclude = "All concentrations are missing")
  } else {
    structure(NA_real_, exclude = "Concentrations never increase")
  }
}

pknca_concept(pk.calc.tlag) <- "lag_time"
add.interval.col("tlag",
                 FUN="pk.calc.tlag",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Tlag",
                 desc="Lag time",
                 depends=NULL,
                 pptestcd_cdisc="TLAG",
                 pptest_cdisc="Time Until First Nonzero Conc",
                 formula="$T_{\\text{lag}} = t_{i: C_{i+1} > C_i, i = \\min}$",
                 selection = list(route = "extravascular"))


#' Determine the degree of fluctuation
#'
#' @details deg.fluc is `100*(cmax - cmin)/cav`.
#'
#' @param cmax The maximum observed concentration
#' @param cmin The minimum observed concentration
#' @param cav The average concentration in the interval
#' @returns The degree of fluctuation around the average concentration.
#'   `cmax`, `cmin`, and `cav` must be the same length (scalars are not
#'   recycled); an empty input gives an empty result.  A result of length one
#'   that is `NA` because of missing or unusable data has the reason in its
#'   "exclude" attribute, which [pk.nca()] reports.
#' @family Multiple-dose PK parameters
#' @export
pk.calc.deg.fluc <- function(cmax, cmin, cav) {
  args <- pknca_recycle(
    cmax = cmax,
    cmin = cmin,
    cav = cav,
    .scalar = character(),
    .message = "cmax, cmin, and cav must be the same length.",
    .class = "pknca_error_deg_fluc_length"
  )
  ret <- 100 * (args$cmax - args$cmin) / args$cav
  # A missing cav carries its own reason from its calculation
  ret[is.na(args$cav)] <- NA_real_
  na_with_reason(ret, mask = args$cav %in% 0, reason = "Cav is zero")
}

pknca_concept(pk.calc.deg.fluc) <- "fluctuation"
add.interval.col(
  "deg.fluc",
  FUN = "pk.calc.deg.fluc",
  unit_type = "%",
  pretty_name = "Degree of fluctuation",
  desc = "Degree of fluctuation",
  depends = c("cmax", "cmin", "cav.last"),
  formalsmap = list(cav = "cav.last"),
  by_route = list(
    iv_bolus = list(
      formalsmap = list(cav = "cav.iv.last"),
      depends = c("cmax", "cmin", "cav.iv.last")
    )
  ),
  pptestcd_cdisc = "DEGFLUC",
  pptest_cdisc = "Degree of fluctuation",
  formula = "$DF = 100 \\cdot \\frac{C_{\\max} - C_{\\min}}{C_{av}}$",
  selection = list(dosing = c("multiple", "steady_state"))
)


#' @describeIn pk.calc.deg.fluc PK swing
#'
#' @details swing is `100*(cmax - cmin)/cmin`.
#'
#' @returns The swing above the minimum concentration, one value for each pair
#'   of `cmax` and `cmin` (which must be the same length; scalars are not
#'   recycled).  If `cmin` is zero, then the result is infinity; if `cmin` or
#'   `cmax` is missing, it is `NA`.
#' @export
pk.calc.swing <- function(cmax, cmin) {
  args <- pknca_recycle(
    cmax = cmax,
    cmin = cmin,
    .scalar = character(),
    .message = "cmax and cmin must be the same length.",
    .class = "pknca_error_swing_length"
  )
  ret <- 100 * (args$cmax - args$cmin) / args$cmin
  # A cmin at or below zero gives infinity, also where the division does not
  # (a cmax of zero, or a negative cmin)
  ret[!is.na(args$cmax) & !is.na(args$cmin) & args$cmin <= 0] <- Inf
  ret
}

pknca_concept(pk.calc.swing) <- "fluctuation"
add.interval.col("swing",
                 FUN="pk.calc.swing",
                 unit_type="%",
                 pretty_name="Swing",
                 desc="Swing relative to Cmin",
                 depends=c("cmax", "cmin"),
                 pptestcd_cdisc="SWING",
                 pptest_cdisc="Swing",
                 formula="$Swing = 100 \\cdot \\frac{C_{\\max} - C_{\\min}}{C_{\\min}}$",
                 selection = list(dosing = c("multiple", "steady_state")))


#' Determine the concentration at the end of infusion
#'
#' @details An interval with more than one dose row gives `NA` with the reason
#'   in its "exclude" attribute; use a separate interval for each infusion.
#'
#' @inheritParams assert_conc_time
#' @inheritParams clean.conc.blq
#' @param duration.dose The duration for the dosing administration (typically
#'   from IV infusion).  The duration must be non-negative (zero for a bolus)
#'   or `NA`.
#' @param time.dose The time of the dose relative to the start of the interval.
#'   It locates the end of an infusion that starts after the interval start
#'   (the end of infusion is `time.dose + duration.dose`).
#' @returns The concentration at the end of the infusion, `NA` if
#'   `duration.dose` or `time.dose` is `NA`, or `NA` if there is no sample at
#'   the end of the infusion (`time.dose + duration.dose`) or that
#'   concentration is missing; an `NA` has the reason in its "exclude" attribute
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.ceoi <- function(conc, time, duration.dose=NA, time.dose=0, check=TRUE) {
  abort_invalid(
    length(duration.dose) == 0L, "duration.dose", "Must have length 1",
    class = "pknca_error_duration_dose_invalid"
  )
  # --- Validation: duration.dose must be non-negative (or NA) ---
  if (any(!is.na(duration.dose) & duration.dose < 0)) {
    rlang::abort(
      message = paste0(
        "duration.dose must be non-negative (zero or greater); got ",
        paste(duration.dose, collapse = ", "), "."
      ),
      class = "pknca_error_ceoi_negative_duration",
      call = NULL
    )
  }
  abort_invalid(
    !is_condition_value(check), "check", "Must be TRUE or FALSE (one value, not NA)",
    class = "pknca_error_check_invalid"
  )
  # --- Validation: time.dose must be finite values (or NA) ---
  abort_invalid(
    length(time.dose) == 0L, "time.dose", "Must have length 1",
    class = "pknca_error_time_dose_invalid"
  )
  abort_invalid(
    any(!is.na(time.dose) & !is.finite(time.dose)), "time.dose",
    "Must be finite (or NA)",
    class = "pknca_error_time_dose_invalid"
  )
  
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  if (length(duration.dose) > 1L || length(time.dose) > 1L) {
    return(na_multiple_doses())
  }
  
  if (is.na(duration.dose)) {
    structure(NA_real_, exclude = "Dose duration is missing (or there is no dose in the interval)")
  } else if (is.na(time.dose)) {
    structure(NA_real_, exclude = "Dose time is missing")
  } else {
    time_eoi <- time.dose + duration.dose
    if (!is.finite(time_eoi)) {
      structure(NA_real_, exclude = "No non-missing concentration at the end of the infusion")
    } else {
      # Tolerance so that sums like 0.1 + 0.2 still match a sample at 0.3
      tol <- sqrt(.Machine$double.eps) * max(1, abs(time_eoi))
      idx <- which(!is.na(time) & !is.na(conc) & abs(time - time_eoi) <= tol)
      if (length(idx) == 0) {
        structure(NA_real_, exclude = "No non-missing concentration at the end of the infusion")
      } else {
        conc[idx[1]]
      }
    }
  }
}

pknca_concept(pk.calc.ceoi) <- "eoi_conc"
add.interval.col("ceoi",
                 FUN="pk.calc.ceoi",
                 unit_type="conc",
                 pretty_name="Ceoi",
                 desc="Concentration at the end of infusion",
                 depends=NULL,
                 pptestcd_cdisc="CONCEINF",
                 pptest_cdisc="Concentration at End Infusion",
                 formula="$C_{\\text{eoi}} = C(t = T_{\\text{inf}})$",
                 tier = "common",
                 selection = list(route = "iv_infusion"))


#' Calculate the AUC above a given concentration
#'
#' The area is calculated between the concentration-time curve and `conc_above`
#' while the curve is above `conc_above`. The times when the curve crosses
#' `conc_above` are interpolated using the AUC calculation method.
#'
#' Logarithmic interpolation is only used between two positive concentrations
#' that are not equal. Otherwise, linear interpolation is used. Negative
#' concentrations signal a `pknca_warning_negative_concentration` warning
#' during input checking (as in [pk.calc.auc()]), unless `check = FALSE` is
#' passed in `...`.
#' @inheritParams pk.calc.time_above
#' @param conc_above The concentration threshold to calculate AUC above.
#'   Must be finite (`Inf`/`-Inf` are not allowed); if `NA`, no AUC is
#'   calculated.
#' @param ... Passed to [pk.calc.auxc()], such as `interval`, `method`, and
#'   `conc.blq`
#' @returns The AUC of the concentration above the limit
#' @export
pk.calc.aucabove <- function(conc, time, conc_above = NA_real_, ...,
                             options = list()) {
  checkmate::assert_number(conc_above, na.ok = TRUE, finite = TRUE)
  if (is.na(conc_above)) {
    ret <- structure(NA_real_, exclude = "Missing concentration to be above")
  } else {
    ret <-
      auxc_calculate(
        conc = conc, time = time, ..., options = options,
        auc.type = "AUCall",
        lambda.z = NA,
        fun_linear = aucaboveintegrate_linear,
        fun_log = aucaboveintegrate_log,
        fun_inf = aucintegrate_inf,
        fun_args = list(conc_above = conc_above),
        integrate_zero = conc_above < 0
      )
    if (ret %in% 0) {
      ret <- structure(0, exclude = "DO NOT EXCLUDE")
    }
  }
  ret
}

pknca_concept(pk.calc.aucabove) <- "auc_above_conc"
add.interval.col(
  "aucabove.predose.all",
  FUN="pk.calc.aucabove",
  unit_type="auc",
  pretty_name="AUC above predose",
  desc="AUC above predose, floor at 0",
  depends="cstart",
  formalsmap = list(conc_above = "cstart"),
  pptestcd_cdisc="AUCABVPA",
  pptest_cdisc="AUC above predose",
  formula="$AUC_{\\text{above,predose}} = \\int \\max(C(t) - C_{\\text{start}},\\; 0)\\; dt$")

add.interval.col(
  "aucabove.trough.all",
  FUN="pk.calc.aucabove",
  unit_type="auc",
  pretty_name="AUC above trough",
  desc="AUC above trough, floor at 0",
  depends="ctrough",
  formalsmap = list(conc_above = "ctrough"),
  pptestcd_cdisc="AUCABVTA",
  pptest_cdisc="AUC above trough",
  formula="$AUC_{\\text{above,trough}} = \\int \\max(C(t) - C_{\\text{trough}},\\; 0)\\; dt$")


#' Count the number of concentration measurements in an interval
#'
#' `count.conc` and `count.conc.measured` are typically used for quality control
#' on the data to ensure that there are a sufficient number of non-missing
#' samples for a calculation and to ensure that data are consistent between
#' individuals.
#'
#' @section Imputed concentrations:
#'
#' Both counts are taken after imputation, and neither distinguishes an imputed
#' concentration from a measured one.  `count.conc` counts every non-missing
#' concentration, so any imputation that adds a point increases it.
#' `count.conc.measured` counts concentrations above the limit of
#' quantification, so whether an imputed point is counted depends on its value
#' rather than on its being imputed:  the zero added by
#' [PKNCA_impute_method_start_conc0()] is not counted, while the concentration
#' carried to the start time by [PKNCA_impute_method_start_predose()] and the
#' minimum added by [PKNCA_impute_method_start_cmin()] are.
#'
#' To count only measured samples, calculate the counts in an interval with no
#' imputation.
#'
#' @inheritParams pk.calc.cmax
#' @returns a count of the non-missing concentrations (0 if all concentrations
#'   are missing)
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.count_conc <- function(conc, check=TRUE) {
  if (check) {
    assert_conc(conc)
  }
  sum(!is.na(conc))
}

pknca_concept(pk.calc.count_conc) <- "observation_count"
# Add the column to the interval specification
add.interval.col(
  "count.conc", historical_names = "count_conc",
  FUN = "pk.calc.count_conc",
  values = c(FALSE, TRUE),
  unit_type = "count",
  pretty_name = "Concentration count",
  desc = "Count of non-missing conc",
  depends = NULL,
  # CDISC PKPARMCD has no code for a sample count (it is a data-quality
  # derivative, not a PK parameter); sponsor-defined despite the "common"
  # tier -- see the pknca_cdisc_codes() gap list.
  pptestcd_cdisc="CNTCONC",
  pptest_cdisc="Concentration count",
  formula = "$n_{\\text{conc}} = \\sum_{i} \\mathbf{1}(C_i \\neq NA)$",
  tier = "common")

#' @describeIn pk.calc.count_conc Count the number of concentration measurements
#'   that are not missing, above, or below the limit of quantification in an
#'   interval
#'
#' @returns a count of the non-missing, measured (not below or above the limit
#'   of quantification) concentrations (0 if all concentrations are missing).
#'   "Measured" here means above the limit of quantification; an imputed
#'   concentration above it is counted (see the "Imputed concentrations"
#'   section).
#' @export
pk.calc.count_conc_measured <- function(conc, check=TRUE) {
  if (check) {
    assert_conc(conc)
  }
  sum(!is.na(conc) & is.finite(conc) & conc > 0)
}

pknca_concept(pk.calc.count_conc_measured) <- "observation_count"
# Add the column to the interval specification
add.interval.col(
  "count.conc.measured", historical_names = "count_conc_measured",
  FUN="pk.calc.count_conc_measured",
  values=c(FALSE, TRUE),
  unit_type="count",
  pretty_name="Measured concentration count",
  desc="Count of measured, non-BLQ conc",
  depends=NULL,
  formula="$n_{\\text{measured}} = \\sum_{i} \\mathbf{1}(C_i > 0)$")


#' Extract the dose used for calculations
#'
#' @inheritParams pk.calc.cl
#' @returns The total dose for an interval, or `NA` with the reason in its
#'   "exclude" attribute when there is no dose or a dose is missing
#' @export
pk.calc.totdose <- function(dose) {
  if (length(dose) == 0) {
    return(structure(NA_real_, exclude = "No dose in the interval"))
  }
  na_with_reason(sum(dose), mask = anyNA(dose), reason = "Dose is missing")
}

pknca_concept(pk.calc.totdose) <- "total_dose"
add.interval.col(
  "totdose",
  FUN="pk.calc.totdose",
  values=c(FALSE, TRUE),
  unit_type="dose",
  pretty_name="Total dose",
  desc="Total dose given in interval",  
  pptestcd_cdisc="TDOSE",
  pptest_cdisc="Total dose administered",
  formula="$Dose_{\\text{total}} = \\sum_i Dose_i$")

# =============================================================================
# SET SUMMARY STATISTICS
# =============================================================================
# Explicit (non-table) parameter summaries; combinatorial families are
# registered from simple_param_registry via register_simple_summaries().
PKNCA.set.summary(
  name = c(
    "cmax", "cmin", "clast.obs",
    "ctrough", "cstart", "ceoi",
    "aucabove.predose.all", "aucabove.trough.all",
    "ptr"
  ),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)

PKNCA.set.summary(
  name = c("tfirst", "tlag", "tmin", "tmax", "tlast"),
  description = "median and range",
  point = business.median,
  spread = business.range
)

PKNCA.set.summary(
  name = c(
    "aucpext.inf.obs", "aucpext.inf.pred",
    "aucivpext.inf.obs", "aucivpext.inf.pred",
    "deg.fluc", "swing"
  ),
  description = "arithmetic mean and standard deviation",
  point = business.mean,
  spread = business.sd
)

PKNCA.set.summary(
  name = c("count.conc", "count.conc.measured", "totdose"),
  description = "median and range",
  point = business.median,
  spread = business.range
)

register_simple_summaries()
