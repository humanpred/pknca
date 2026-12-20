# Calculate the simple parameters for PK.

#' Calculate the adjusted r-squared value
#'
#' @param r.sq The r-squared value
#' @param n The number of points
#' @return The numeric adjusted r-squared value
#' @family Half-life and elimination
#' @export
adj.r.squared <- function(r.sq, n) {
  if (n <= 2) {
    rlang::warn("n must be > 2 for adj.r.squared", class = "pknca_warning_adjr2_2points")
    structure(NA_real_, exclude="n must be > 2")
  } else {
    1-(1-r.sq)*(n-1)/(n-2)
  }
}

# Set the values of `ret` selected by `mask` to `NA` and, for a single value,
# add `reason` to its "exclude" attribute, which pk.nca() puts in the exclude
# column (see combine_exclude_reasons()).  An attribute describes the whole
# vector, so a longer result gets none rather than one that would also sit
# beside its valid values; pk.nca() calls with single values.  `ret` is
# unchanged when `mask` selects nothing.
na_with_reason <- function(ret, mask, reason) {
  if (any(mask)) {
    ret[mask] <- NA_real_
    if (length(ret) == 1) {
      attr(ret, "exclude") <- paste(c(attr(ret, "exclude"), reason), collapse = "; ")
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
# Add the columns to the interval specification
add.interval.col("thalf.eff.inf.obs", historical_names = "thalf.eff.obs",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 desc="Effective half-life, MRTobs",
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRT,obs)",
                 formalsmap=list(mrt="mrt.inf.obs"),
                 depends="mrt.inf.obs",
                 pptestcd_cdisc="EFFOHL",
                 pptest_cdisc="Effective Half-Life Obs",
                 formula="$t_{1/2,\\text{eff,obs}} = \\ln(2) \\cdot MRT_{\\text{obs}}$")

add.interval.col("thalf.eff.inf.pred", historical_names = "thalf.eff.pred",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRT,pred)",
                 desc="Effective half-life, MRTpred",
                 formalsmap=list(mrt="mrt.inf.pred"),
                 depends="mrt.inf.pred",
                 pptestcd_cdisc="EFFPHL",
                 pptest_cdisc="Effective Half-Life Pred",
                 formula="$t_{1/2,\\text{eff,pred}} = \\ln(2) \\cdot MRT_{\\text{pred}}$")

add.interval.col("thalf.eff.last",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRTlast)",
                 desc="Effective half-life, MRTlast",
                 formalsmap=list(mrt="mrt.last"),
                 depends="mrt.last",
                 pptestcd_cdisc="EFFHL",
                 pptest_cdisc="Effective Half-Life (based on AUClast)",
                 formula="$t_{1/2,\\text{eff,last}} = \\ln(2) \\cdot MRT_{\\text{last}}$")

add.interval.col("thalf.eff.int.inf.pred",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRTint,inf,pred)",
                 desc="Effective half-life, MRTint,inf,pred",
                 formalsmap=list(mrt="mrt.int.inf.pred"),
                 depends="mrt.int.inf.pred",
                 pptestcd_cdisc="EFFIPHL",
                 pptest_cdisc="Effective HL (based on AUCint,inf,pred)",
                 formula="$t_{1/2,\\text{eff,int,inf,pred}} = \\ln(2) \\cdot MRT_{\\text{int,inf,pred}}$")

add.interval.col("thalf.eff.int.inf.obs",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRTint,inf,obs)",
                 desc="Effective half-life, MRTint,inf,obs",
                 formalsmap=list(mrt="mrt.int.inf.obs"),
                 depends="mrt.int.inf.obs",
                 pptestcd_cdisc="EFFIOHL",
                 pptest_cdisc="Effective HL (based on AUCint,inf,obs)",
                 formula="$t_{1/2,\\text{eff,int,inf,obs}} = \\ln(2) \\cdot MRT_{\\text{int,inf,obs}}$")

add.interval.col("thalf.eff.int.all",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRTint,all)",
                 desc="Effective half-life, MRTint,all",
                 formalsmap=list(mrt="mrt.int.all"),
                 depends="mrt.int.all",
                 pptestcd_cdisc="EFFIAHL",
                 pptest_cdisc="Effective HL (based on AUCint,all)",
                 formula="$t_{1/2,\\text{eff,int,all}} = \\ln(2) \\cdot MRT_{\\text{int,all}}$")

add.interval.col("thalf.eff.int.last",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRTint,last)",
                 desc="Effective half-life, MRTint,last",
                 formalsmap=list(mrt="mrt.int.last"),
                 depends="mrt.int.last",
                 pptestcd_cdisc="EFFILHL",
                 pptest_cdisc="Effective HL (based on AUCint,last)",
                 formula="$t_{1/2,\\text{eff,int,last}} = \\ln(2) \\cdot MRT_{\\text{int,last}}$")

add.interval.col("thalf.eff.all",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (based on MRTall)",
                 desc="Effective half-life, MRTall",
                 formalsmap=list(mrt="mrt.all"),
                 depends="mrt.all",
                 pptestcd_cdisc="EFFAHL",
                 pptest_cdisc="Effective Half-Life (based on AUCall)",
                 formula="$t_{1/2,\\text{eff,all}} = \\ln(2) \\cdot MRT_{\\text{all}}$")

add.interval.col("thalf.eff.iv.inf.obs", historical_names = "thalf.eff.iv.obs",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRT,obs)",
                 desc="Effective half-life, IV MRTobs",
                 formalsmap=list(mrt="mrt.iv.inf.obs"),
                 depends="mrt.iv.inf.obs",
                 pptestcd_cdisc="EFFIVOHL",
                 pptest_cdisc="Effective HL (IV dosing, MRT Obs)",
                 formula="$t_{1/2,\\text{eff,iv,obs}} = \\ln(2) \\cdot MRT_{\\text{iv,obs}}$")

add.interval.col("thalf.eff.iv.inf.pred", historical_names = "thalf.eff.iv.pred",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRT,pred)",
                 desc="Effective half-life, IV MRTpred",
                 formalsmap=list(mrt="mrt.iv.inf.pred"),
                 depends="mrt.iv.inf.pred",
                 pptestcd_cdisc="EFFIVPHL",
                 pptest_cdisc="Effective HL (IV dosing, MRT Pred)",
                 formula="$t_{1/2,\\text{eff,iv,pred}} = \\ln(2) \\cdot MRT_{\\text{iv,pred}}$")

add.interval.col("thalf.eff.iv.last",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRTlast)",
                 desc="Effective half-life, IV MRTlast",
                 formalsmap=list(mrt="mrt.iv.last"),
                 depends="mrt.iv.last",
                 pptestcd_cdisc="EFFIVLHL",
                 pptest_cdisc="Effective HL (IV dosing, MRT last)",
                 formula="$t_{1/2,\\text{eff,iv,last}} = \\ln(2) \\cdot MRT_{\\text{iv,last}}$")

add.interval.col("thalf.eff.ivint.inf.pred",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRTint,inf,pred)",
                 desc="Effective half-life, IV MRTint,inf,pred",
                 formalsmap=list(mrt="mrt.ivint.inf.pred"),
                 depends="mrt.ivint.inf.pred",
                 pptestcd_cdisc="EFFWPHL",
                 pptest_cdisc="Effective HL (IV, MRTint,inf,pred)",
                 formula="$t_{1/2,\\text{eff,iv,int,inf,pred}} = \\ln(2) \\cdot MRT_{\\text{iv,int,inf,pred}}$")

add.interval.col("thalf.eff.ivint.inf.obs",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRTint,inf,obs)",
                 desc="Effective half-life, IV MRTint,inf,obs",
                 formalsmap=list(mrt="mrt.ivint.inf.obs"),
                 depends="mrt.ivint.inf.obs",
                 pptestcd_cdisc="EFFWOHL",
                 pptest_cdisc="Effective HL (IV, MRTint,inf,obs)",
                 formula="$t_{1/2,\\text{eff,iv,int,inf,obs}} = \\ln(2) \\cdot MRT_{\\text{iv,int,inf,obs}}$")

add.interval.col("thalf.eff.ivint.all",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRTint,all)",
                 desc="Effective half-life, IV MRTint,all",
                 formalsmap=list(mrt="mrt.ivint.all"),
                 depends="mrt.ivint.all",
                 pptestcd_cdisc="EFFWAHL",
                 pptest_cdisc="Effective HL (IV, MRTint,all)",
                 formula="$t_{1/2,\\text{eff,iv,int,all}} = \\ln(2) \\cdot MRT_{\\text{iv,int,all}}$")

add.interval.col("thalf.eff.ivint.last",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRTint,last)",
                 desc="Effective half-life, IV MRTint,last",
                 formalsmap=list(mrt="mrt.ivint.last"),
                 depends="mrt.ivint.last",
                 pptestcd_cdisc="EFFWLHL",
                 pptest_cdisc="Effective HL (IV, MRTint,last)",
                 formula="$t_{1/2,\\text{eff,iv,int,last}} = \\ln(2) \\cdot MRT_{\\text{iv,int,last}}$")

add.interval.col("thalf.eff.iv.all",
                 FUN="pk.calc.thalf.eff",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="Effective half-life (for IV dosing, based on MRTall)",
                 desc="Effective half-life, IV MRTall",
                 formalsmap=list(mrt="mrt.iv.all"),
                 depends="mrt.iv.all",
                 pptestcd_cdisc="EFFIVAHL",
                 pptest_cdisc="Effective HL (IV dosing, MRT all)",
                 formula="$t_{1/2,\\text{eff,iv,all}} = \\ln(2) \\cdot MRT_{\\text{iv,all}}$")


#' Calculate the AUC percent extrapolated
#'
#' @details aucpext is `100*(1-auclast/aucinf)`.
#'
#' @param auclast the area under the curve from time 0 to the last measurement
#'   above the limit of quantification
#' @param aucinf the area under the curve from time 0 to infinity
#' @returns The numeric value of the AUC percent extrapolated, or `NA_real_`
#'   if `aucinf` or `auclast` is `NA` or `aucinf` is zero (a negative value is
#'   calculated, with a warning).  A scalar argument is recycled to the length
#'   of the other; two arguments of different lengths, both longer than one,
#'   are an error, and an empty argument gives an empty result.  A result of
#'   length one that is `NA` because of missing or unusable data has the
#'   reason in its "exclude" attribute, which [pk.nca()] reports.
#' @family Half-life and elimination
#' @export
pk.calc.aucpext <- function(auclast, aucinf) {
  len_auclast <- length(auclast)
  len_aucinf <- length(aucinf)
  if (len_auclast != 1L && len_aucinf != 1L && len_auclast != len_aucinf) {
    rlang::abort(
      "auclast and aucinf must either be a scalar or the same length.",
      class = "pknca_error_auclast_aucinf_length"
    )
  }
  n <-
    if (len_auclast == 0L || len_aucinf == 0L) {
      0L
    } else {
      max(len_auclast, len_aucinf)
    }
  if (len_auclast != n) {
    auclast <- rep(auclast, length.out = n)
  }
  if (len_aucinf != n) {
    aucinf <- rep(aucinf, length.out = n)
  }
  ret <- rep(NA_real_, n)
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
# Add the columns to the interval specification
add.interval.col("kel.inf.obs", historical_names = "kel.obs",
                 FUN="pk.calc.kel",
                 values=c(FALSE, TRUE),
                 unit_type="inverse_time",
                 pretty_name="Kel (based on AUCinf,obs)",
                 desc="Elim rate, MRT w/ obs Clast",
                 formalsmap=list(mrt="mrt.inf.obs"),
                 depends="mrt.inf.obs",
                 pptestcd_cdisc="KELOS",
                 pptest_cdisc="Kel (based on AUCinf,obs)",
                 formula="$k_{el,\\text{obs}} = \\frac{1}{MRT_{\\text{obs}}}$")

add.interval.col("kel.inf.pred", historical_names = "kel.pred",
                 FUN="pk.calc.kel",
                 values=c(FALSE, TRUE),
                 unit_type="inverse_time",
                 pretty_name="Kel (based on AUCinf,pred)",
                 desc="Elim rate, MRT w/ pred Clast",
                 formalsmap=list(mrt="mrt.inf.pred"),
                 depends="mrt.inf.pred",
                 pptestcd_cdisc="KELP",
                 pptest_cdisc="Kel (based on AUCinf,pred)",
                 formula="$k_{el,\\text{pred}} = \\frac{1}{MRT_{\\text{pred}}}$")

add.interval.col("kel.last",
                 FUN="pk.calc.kel",
                 values=c(FALSE, TRUE),
                 unit_type="inverse_time",
                 pretty_name="Kel (based on AUClast)",
                 desc="Elim rate, MRT via AUClast",
                 formalsmap=list(mrt="mrt.last"),
                 depends="mrt.last",
                 pptestcd_cdisc="KELLST",
                 pptest_cdisc="Kel (based on AUClast)",
                 formula="$k_{el,\\text{last}} = \\frac{1}{MRT_{\\text{last}}}$")

add.interval.col("kel.iv.inf.obs", historical_names = "kel.iv.obs",
                 FUN="pk.calc.kel",
                 values=c(FALSE, TRUE),
                 unit_type="inverse_time",
                 pretty_name="Kel (for IV dosing, based on AUCinf,obs)",
                 desc="Elim rate, IV MRTobs",
                 formalsmap=list(mrt="mrt.iv.inf.obs"),
                 depends="mrt.iv.inf.obs",
                 pptestcd_cdisc="KELIVOS",
                 pptest_cdisc="Kel (for IV dosing, based on AUCinf,obs)",
                 formula="$k_{el,\\text{iv,obs}} = \\frac{1}{MRT_{\\text{iv,obs}}}$")

add.interval.col("kel.iv.inf.pred", historical_names = "kel.iv.pred",
                 FUN="pk.calc.kel",
                 values=c(FALSE, TRUE),
                 unit_type="inverse_time",
                 pretty_name="Kel (for IV dosing, based on AUCinf,pred)",
                 desc="Elim rate, IV MRTpred",
                 formalsmap=list(mrt="mrt.iv.inf.pred"),
                 depends="mrt.iv.inf.pred",
                 pptestcd_cdisc="KELIVP",
                 pptest_cdisc="Kel (for IV dosing, AUCinf,pred)",
                 formula="$k_{el,\\text{iv,pred}} = \\frac{1}{MRT_{\\text{iv,pred}}}$")

add.interval.col("kel.iv.last",
                 FUN="pk.calc.kel",
                 values=c(FALSE, TRUE),
                 unit_type="inverse_time",
                 pretty_name="Kel (for IV dosing, based on AUClast)",
                 desc="Elim rate, IV MRTlast",
                 formalsmap=list(mrt="mrt.iv.last"),
                 depends="mrt.iv.last",
                 pptestcd_cdisc="KELIVLT",
                 pptest_cdisc="Kel (for IV dosing, based on AUClast)",
                 formula="$k_{el,\\text{iv,last}} = \\frac{1}{MRT_{\\text{iv,last}}}$")

add.interval.col("kel.all",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (based on AUCall)",
                 desc = "Elim rate, MRTall",
                 formalsmap = list(mrt = "mrt.all"),
                 depends = "mrt.all",
                 formula = "$k_{el,\\text{all}} = \\frac{1}{MRT_{\\text{all}}}$")

add.interval.col("kel.int.all",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (based on AUCint,all)",
                 desc = "Elim rate, MRTint,all",
                 formalsmap = list(mrt = "mrt.int.all"),
                 depends = "mrt.int.all",
                 pptestcd_cdisc = "KELIA",
                 pptest_cdisc = "Kel (based on AUCint,all)",
                 formula = "$k_{el,\\text{int,all}} = \\frac{1}{MRT_{\\text{int,all}}}$")

add.interval.col("kel.int.inf.obs",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (based on AUCint,inf,obs)",
                 desc = "Elim rate, MRTint,inf,obs",
                 formalsmap = list(mrt = "mrt.int.inf.obs"),
                 depends = "mrt.int.inf.obs",
                 pptestcd_cdisc = "KELIO",
                 pptest_cdisc = "Kel (based on AUCint,inf,obs)",
                 formula = "$k_{el,\\text{int,}\\infty\\text{,obs}} = \\frac{1}{MRT_{\\text{int,}\\infty\\text{,obs}}}$")

add.interval.col("kel.int.inf.pred",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (based on AUCint,inf,pred)",
                 desc = "Elim rate, MRTint,inf,pred",
                 formalsmap = list(mrt = "mrt.int.inf.pred"),
                 depends = "mrt.int.inf.pred",
                 pptestcd_cdisc = "KELIP",
                 pptest_cdisc = "Kel (based on AUCint,inf,pred)",
                 formula = "$k_{el,\\text{int,}\\infty\\text{,pred}} = \\frac{1}{MRT_{\\text{int,}\\infty\\text{,pred}}}$")

add.interval.col("kel.int.last",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (based on AUCint,last)",
                 desc = "Elim rate, MRTint,last",
                 formalsmap = list(mrt = "mrt.int.last"),
                 depends = "mrt.int.last",
                 pptestcd_cdisc = "KELIL",
                 pptest_cdisc = "Kel (based on AUCint,last)",
                 formula = "$k_{el,\\text{int,last}} = \\frac{1}{MRT_{\\text{int,last}}}$")

add.interval.col("kel.iv.all",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (for IV dosing, based on AUCall)",
                 desc = "Elim rate, IV MRTall",
                 formalsmap = list(mrt = "mrt.iv.all"),
                 depends = "mrt.iv.all",
                 pptestcd_cdisc = "KELVA",
                 pptest_cdisc = "Kel (for IV dosing, AUCall)")

add.interval.col("kel.ivint.all",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (for IV dosing, based on AUCint,all)",
                 desc = "Elim rate, IV MRTint,all",
                 formalsmap = list(mrt = "mrt.ivint.all"),
                 depends = "mrt.ivint.all",
                 pptestcd_cdisc = "KELWA",
                 pptest_cdisc = "Kel (IV dose interval, AUCint,all)")

add.interval.col("kel.ivint.last",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (for IV dosing, based on AUCint,last)",
                 desc = "Elim rate, IV MRTint,last",
                 formalsmap = list(mrt = "mrt.ivint.last"),
                 depends = "mrt.ivint.last",
                 pptestcd_cdisc = "KELWL",
                 pptest_cdisc = "Kel (IV dose interval, AUCint,last)")

add.interval.col("kel.ivint.inf.pred",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (for IV dosing, based on AUCint,inf,pred)",
                 desc = "Elim rate, IV MRTint,inf,pred",
                 formalsmap = list(mrt = "mrt.ivint.inf.pred"),
                 depends = "mrt.ivint.inf.pred",
                 pptestcd_cdisc = "KELWP",
                 pptest_cdisc = "Kel (IV dose interval, AUCint,inf,pred)")

add.interval.col("kel.ivint.inf.obs",
                 FUN = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (for IV dosing, based on AUCint,inf,obs)",
                 desc = "Elim rate, IV MRTint,inf,obs",
                 formalsmap = list(mrt = "mrt.ivint.inf.obs"),
                 depends = "mrt.ivint.inf.obs",
                 pptestcd_cdisc = "KELWO",
                 pptest_cdisc = "Kel (IV dose interval, AUCint,inf,obs)")

add.interval.col("kel.sparse.last",
                 FUN = NA,
                 FUN_sparse = "pk.calc.kel",
                 values = c(FALSE, TRUE),
                 unit_type = "inverse_time",
                 pretty_name = "Kel (for sparse data, based on AUClast)",
                 desc = "Elim rate, sparse MRTlast",
                 formalsmap_sparse = list(mrt = "mrt.sparse.last"),
                 depends = "mrt.sparse.last",
                 pptestcd_cdisc = "KELSL",
                 pptest_cdisc = "Kel (for sparse data, AUClast)")


#' Calculate the (observed oral) clearance
#'
#' @details cl is `dose/auc`.
#'
#' @param dose the dose administered
#' @param auc The area under the concentration-time curve.
#' @returns the numeric value of the total (CL) or observed oral clearance
#'   (CL/F).  A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @details If `dose` is the same length as the other inputs, then the output
#'   will be the same length as all of the inputs; the function assumes that you
#'   are calculating for multiple intervals simultaneously.  If the inputs other
#'   than `dose` are scalars and `dose` is a vector, then the function assumes
#'   multiple doses were given in a single interval, and the sum of the `dose`s
#'   will be used for the calculation.
#' @references Gabrielsson J, Weiner D. "Section 2.5.1 Derivation of clearance."
#'   Pharmacokinetic & Pharmacodynamic Data Analysis: Concepts and Applications,
#'   4th Edition.  Stockholm, Sweden: Swedish Pharmaceutical Press, 2000. 86-7.
#' @family Clearance and volume parameters
#' @export
pk.calc.cl <- function(dose, auc) {
  # sum() of nothing is 0, which would be a wrong answer, not a missing one
  if (length(dose) == 0) {
    return(structure(NA_real_, exclude = "No dose in the interval"))
  }
  if (length(auc) == 1) {
    dose <- sum(dose)
  }
  ret <- dose/auc
  ret <- na_with_reason(ret, mask = !is.na(auc) & is.na(dose), reason = "Dose is missing")
  na_with_reason(ret, mask = !is.na(auc) & (auc <= 0), reason = "AUC is zero or negative")
}

pknca_concept(pk.calc.cl) <- "clearance"

# Add the columns to the interval specification
add.interval.col("cl.last",
                 FUN="pk.calc.cl",
                 values=c(FALSE, TRUE),
                 unit_type="clearance",
                 pretty_name="CL (based on AUClast)",
                 desc="Clearance, AUClast",
                 formalsmap=list(auc="auclast"),
                 depends="auclast",
                 pptestcd_cdisc=list(route=list(extravascular="CLFLST", intravascular="CLLST")),
                 pptest_cdisc=list(route=list(extravascular="CL by F (based on AUClast)", intravascular="CL (based on AUClast)")),
                 formula="$CL_{\\text{last}} = \\frac{Dose}{AUC_{\\text{last}}}$")

add.interval.col("cl.all",
                 FUN="pk.calc.cl",
                 values=c(FALSE, TRUE),
                 unit_type="clearance",
                 pretty_name="CL (based on AUCall)",
                 desc="Clearance, AUCall",
                 formalsmap=list(auc="aucall"),
                 depends="aucall",
                 pptestcd_cdisc=list(route=list(extravascular="CLFALL", intravascular="CLALL")),
                 pptest_cdisc=list(route=list(extravascular="CL by F (based on AUCall)", intravascular="CL (based on AUCall)")),
                 formula="$CL_{\\text{all}} = \\frac{Dose}{AUC_{\\text{all}}}$")

add.interval.col("cl.inf.obs", historical_names = "cl.obs",
                 FUN="pk.calc.cl",
                 values=c(FALSE, TRUE),
                 unit_type="clearance",
                 pretty_name="CL (based on AUCinf,obs)",
                 desc="Clearance, observed Clast",
                 formalsmap=list(auc="aucinf.obs"),
                 depends="aucinf.obs",
                 pptestcd_cdisc=list(route=list(extravascular="CLFO", intravascular="CLO")),
                 pptest_cdisc=list(route=list(extravascular="Total CL Obs by F", intravascular="Total CL Obs")),
                 formula="$CL_{\\text{obs}} = \\frac{Dose}{AUC_{\\infty,\\text{obs}}}$",
                 tier = "common")

add.interval.col("cl.inf.pred", historical_names = "cl.pred",
                 FUN="pk.calc.cl",
                 values=c(FALSE, TRUE),
                 unit_type="clearance",
                 pretty_name="CL (based on AUCinf,pred)",
                 desc="Clearance, predicted Clast",
                 formalsmap=list(auc="aucinf.pred"),
                 depends="aucinf.pred",
                 pptestcd_cdisc=list(route=list(extravascular="CLFP", intravascular="CLP")),
                 pptest_cdisc=list(route=list(extravascular="Total CL Pred by F", intravascular="Total CL Pred")),
                 formula="$CL_{\\text{pred}} = \\frac{Dose}{AUC_{\\infty,\\text{pred}}}$")

add.interval.col("cl.int.all",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (based on AUCint,all)",
                 desc = "Clearance, AUCint,all",
                 formalsmap = list(auc = "aucint.all"),
                 depends = "aucint.all",
                 pptestcd_cdisc = "CLIA",
                 pptest_cdisc = "CL (based on AUCint,all)",
                 formula = "$CL_{\\text{int,all}} = \\frac{Dose}{AUC_{\\text{int,all}}}$",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.int.inf.obs",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (based on AUCint,inf,obs)",
                 desc = "Clearance, AUCint,inf,obs",
                 formalsmap = list(auc = "aucint.inf.obs"),
                 depends = "aucint.inf.obs",
                 # No CDISC PKPARMCD code exists for a clearance based on an
                 # interval AUC (only tau-, last-, all-, and inf-basis whole
                 # profile clearances are coded); this is a sponsor-defined
                 # code despite the "common" tier.
                 pptestcd_cdisc = "CLIO",
                 pptest_cdisc = "CL (based on AUCint,inf,obs)",
                 formula = "$CL_{\\text{int,}\\infty\\text{,obs}} = \\frac{Dose}{AUC_{\\text{int,}\\infty\\text{,obs}}}$",
                 tier = "common",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.int.inf.pred",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (based on AUCint,inf,pred)",
                 desc = "Clearance, AUCint,inf,pred",
                 formalsmap = list(auc = "aucint.inf.pred"),
                 depends = "aucint.inf.pred",
                 pptestcd_cdisc = "CLIP",
                 pptest_cdisc = "CL (based on AUCint,inf,pred)",
                 formula = "$CL_{\\text{int,}\\infty\\text{,pred}} = \\frac{Dose}{AUC_{\\text{int,}\\infty\\text{,pred}}}$",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.int.last",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (based on AUCint,last)",
                 desc = "Clearance, AUCint,last",
                 formalsmap = list(auc = "aucint.last"),
                 depends = "aucint.last",
                 pptestcd_cdisc = "CLIL",
                 pptest_cdisc = "CL (based on AUCint,last)",
                 formula = "$CL_{\\text{int,last}} = \\frac{Dose}{AUC_{\\text{int,last}}}$",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.iv.all",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUCall)",
                 desc = "IV clearance, AUCall",
                 formalsmap = list(auc = "aucivall"),
                 depends = "aucivall",
                 pptestcd_cdisc = "CLVA",
                 pptest_cdisc = "CL (for IV dosing, AUCall)",
                 formula = "$CL_{\\text{iv,all}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,all}}}$")

add.interval.col("cl.iv.last",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUClast)",
                 desc = "IV clearance, AUClast",
                 formalsmap = list(auc = "aucivlast"),
                 depends = "aucivlast",
                 pptestcd_cdisc = "CLVL",
                 pptest_cdisc = "CL (for IV dosing, AUClast)",
                 formula = "$CL_{\\text{iv,last}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,last}}}$")

add.interval.col("cl.iv.inf.obs", historical_names = "cl.iv.obs",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUCinf,obs)",
                 desc = "IV clearance, AUCinf,obs",
                 formalsmap = list(auc = "aucivinf.obs"),
                 depends = "aucivinf.obs",
                 # Shares the plain intravascular cl.inf.obs CDISC code
                 pptestcd_cdisc = "CLO",
                 pptest_cdisc = "Total CL Obs",
                 formula = "$CL_{\\text{iv,obs}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,}\\infty\\text{,obs}}}$",
                 tier = "common")

add.interval.col("cl.iv.inf.pred", historical_names = "cl.iv.pred",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUCinf,pred)",
                 desc = "IV clearance, AUCinf,pred",
                 formalsmap = list(auc = "aucivinf.pred"),
                 depends = "aucivinf.pred",
                 # Shares the plain intravascular cl.inf.pred CDISC code
                 pptestcd_cdisc = "CLP",
                 pptest_cdisc = "Total CL Pred",
                 formula = "$CL_{\\text{iv,pred}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,}\\infty\\text{,pred}}}$")

add.interval.col("cl.ivint.all",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUCint,all)",
                 desc = "IV clearance, AUCint,all",
                 formalsmap = list(auc = "aucivint.all"),
                 depends = "aucivint.all",
                 pptestcd_cdisc = "CLWA",
                 pptest_cdisc = "CL (IV dose interval, AUCint,all)",
                 formula = "$CL_{\\text{iv,int,all}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,int,all}}}$",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.ivint.last",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUCint,last)",
                 desc = "IV clearance, AUCint,last",
                 formalsmap = list(auc = "aucivint.last"),
                 depends = "aucivint.last",
                 pptestcd_cdisc = "CLWL",
                 pptest_cdisc = "CL (IV dose interval, AUCint,last)",
                 formula = "$CL_{\\text{iv,int,last}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,int,last}}}$",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.ivint.inf.pred",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUCint,inf,pred)",
                 desc = "IV clearance, AUCint,inf,pred",
                 formalsmap = list(auc = "aucivint.inf.pred"),
                 depends = "aucivint.inf.pred",
                 pptestcd_cdisc = "CLWP",
                 pptest_cdisc = "CL (IV dose interval, AUCint,inf,pred)",
                 formula = "$CL_{\\text{iv,int,inf,pred}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,int,inf,pred}}}$",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.ivint.inf.obs",
                 FUN = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for IV dosing, based on AUCint,inf,obs)",
                 desc = "IV clearance, AUCint,inf,obs",
                 formalsmap = list(auc = "aucivint.inf.obs"),
                 depends = "aucivint.inf.obs",
                 # No CDISC PKPARMCD term is a clearance from an interval AUC
                 # extrapolated to infinity, so the code is sponsor-defined
                 pptestcd_cdisc = "CLWO",
                 pptest_cdisc = "CL (IV dose interval, AUCint,inf,obs)",
                 formula = "$CL_{\\text{iv,int,inf,obs}} = \\frac{Dose_{\\text{iv}}}{AUC_{\\text{iv,int,inf,obs}}}$",
                 tier = "common",
                 selection = list(dosing = "steady_state"))

add.interval.col("cl.sparse.last",
                 FUN = NA,
                 FUN_sparse = "pk.calc.cl",
                 values = c(FALSE, TRUE),
                 unit_type = "clearance",
                 pretty_name = "CL (for sparse data, based on AUClast)",
                 desc = "Clearance, sparse AUClast",
                 formalsmap_sparse = list(auc = "sparse_auclast"),
                 depends = "sparse_auclast",
                 pptestcd_cdisc = "CLSL",
                 pptest_cdisc = "CL (for sparse data, AUClast)",
                 formula = "$CL_{\\text{sparse,last}} = \\frac{Dose}{AUC_{\\text{sparse,last}}}$")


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
#' @returns The bioavailability.  A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.  An
#'   empty input gives an empty result.
#' @export
pk.calc.f <- function(dose1, auc1, dose2, auc2) {
  ret <- (auc2/dose2)/(auc1/dose1)
  if (length(ret) == 0L) {
    return(numeric(0))
  }
  # A missing AUC carries its own reason from its calculation
  ret[is.na(auc1)] <- NA_real_
  ret <- na_with_reason(ret, mask = is.na(dose1) | is.na(dose2), reason = "Dose is missing")
  ret <- na_with_reason(ret, mask = (!is.na(dose1) & dose1 <= 0) | (!is.na(dose2) & dose2 <= 0), reason = "Dose is zero or negative")
  na_with_reason(ret, mask = !is.na(auc1) & auc1 <= 0, reason = "AUC is zero or negative")
}

pknca_concept(pk.calc.f) <- "bioavailability"
# The AUC a bioavailability is built on is a choice of the analysis, so each
# basis is its own parameter.  They share the CDISC code, as the clr.* family
# shares RENALCL.
add.interval.col("f.inf.obs", historical_names = "f.obs",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUCinf,obs)",
                 desc="Bioavailability from AUCinf,obs",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("aucinf.obs"),
                                 dose2="totdose",
                                 auc2="aucinf.obs"),
                 depends=c("totdose", "aucinf.obs"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{\\infty,obs,2} / Dose_2}{AUC_{\\infty,obs,1} / Dose_1}$",
                 selection = list(secondary = TRUE))

add.interval.col("f.inf.pred", historical_names = "f.pred",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUCinf,pred)",
                 desc="Bioavailability from AUCinf,pred",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("aucinf.pred"),
                                 dose2="totdose",
                                 auc2="aucinf.pred"),
                 depends=c("totdose", "aucinf.pred"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{\\infty,pred,2} / Dose_2}{AUC_{\\infty,pred,1} / Dose_1}$",
                 selection = list(secondary = TRUE))

add.interval.col("f.last",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUClast)",
                 desc="Bioavailability from AUClast",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("auclast"),
                                 dose2="totdose",
                                 auc2="auclast"),
                 depends=c("totdose", "auclast"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{last,2} / Dose_2}{AUC_{last,1} / Dose_1}$",
                 selection = list(secondary = TRUE))

add.interval.col("f.all",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUCall)",
                 desc="Bioavailability from AUCall",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("aucall"),
                                 dose2="totdose",
                                 auc2="aucall"),
                 depends=c("totdose", "aucall"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{all,2} / Dose_2}{AUC_{all,1} / Dose_1}$",
                 selection = list(secondary = TRUE))

add.interval.col("f.int.last",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUCint,last)",
                 desc="Bioavailability from AUCint,last",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("aucint.last"),
                                 dose2="totdose",
                                 auc2="aucint.last"),
                 depends=c("totdose", "aucint.last"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{int,last,2} / Dose_2}{AUC_{int,last,1} / Dose_1}$",
                 selection = list(secondary = TRUE))

add.interval.col("f.int.all",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUCint,all)",
                 desc="Bioavailability from AUCint,all",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("aucint.all"),
                                 dose2="totdose",
                                 auc2="aucint.all"),
                 depends=c("totdose", "aucint.all"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{int,all,2} / Dose_2}{AUC_{int,all,1} / Dose_1}$",
                 selection = list(secondary = TRUE))

add.interval.col("f.int.inf.obs", historical_names = "f.int.obs",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUCint,inf,obs)",
                 desc="Bioavailability from AUCint,inf,obs",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("aucint.inf.obs"),
                                 dose2="totdose",
                                 auc2="aucint.inf.obs"),
                 depends=c("totdose", "aucint.inf.obs"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{int,\\infty,obs,2} / Dose_2}{AUC_{int,\\infty,obs,1} / Dose_1}$",
                 selection = list(secondary = TRUE))

add.interval.col("f.int.inf.pred", historical_names = "f.int.pred",
                 FUN="pk.calc.f",
                 values=c(FALSE, TRUE),
                 unit_type="fraction",
                 pretty_name="Bioavailability (based on AUCint,inf,pred)",
                 desc="Bioavailability from AUCint,inf,pred",
                 formalsmap=list(dose1=pknca_ref("totdose"),
                                 auc1=pknca_ref("aucint.inf.pred"),
                                 dose2="totdose",
                                 auc2="aucint.inf.pred"),
                 depends=c("totdose", "aucint.inf.pred"),
                 pptestcd_cdisc="FAB",
                 pptest_cdisc="Absolute Bioavailability",
                 formula="$F = \\frac{AUC_{int,\\infty,pred,2} / Dose_2}{AUC_{int,\\infty,pred,1} / Dose_1}$",
                 selection = list(secondary = TRUE))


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
#' @param auc the AUC from 0 to infinity or 0 to tau
#' @param aumc the AUMC from 0 to infinity or 0 to tau
#' @param duration.dose The duration of the dose (usually an infusion duration
#'   for an IV infusion).  May be a vector with one value per dose in the
#'   interval.
#' @param dose The dose amount(s) in the interval, used to weight the mean input
#'   time when there is more than one dose.  It is required when
#'   `duration.dose` has more than one value; with a single dose it does not
#'   affect the result.
#' @param time.dose The time(s) of the dose(s) relative to the start of the
#'   interval (the same origin as `aumc`).  When missing, the dose is assumed to
#'   be at the interval start (time 0).
#' @returns the numeric value of the mean residence time.  A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @family Mean residence time
#' @export
pk.calc.mrt <- function(auc, aumc) {
  pk.calc.mrt.iv(auc, aumc, duration.dose=0)
}

pknca_concept(pk.calc.mrt) <- "mrt"
# Add the columns to the interval specification
add.interval.col("mrt.inf.obs", historical_names = "mrt.obs",
                 FUN="pk.calc.mrt",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (based on AUCinf,obs)",
                 desc="MRT to inf, observed Clast",
                 formalsmap=list(auc="aucinf.obs", aumc="aumcinf.obs"),
                 depends=c("aucinf.obs", "aumcinf.obs"),
                 pptestcd_cdisc=list(route=list(extravascular="MRTEVFO", intravascular="MRTICFO")),
                 pptest_cdisc=list(route=list(extravascular="MRT Extravasc Infinity Obs", intravascular="MRT IV Cont Inf Infinity Obs")),
                 formula="$MRT_{\\text{obs}} = \\frac{AUMC_{\\infty,\\text{obs}}}{AUC_{\\infty,\\text{obs}}}$")

add.interval.col("mrt.inf.pred", historical_names = "mrt.pred",
                 FUN="pk.calc.mrt",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (based on AUCinf,pred)",
                 desc="MRT to inf, predicted Clast",
                 formalsmap=list(auc="aucinf.pred", aumc="aumcinf.pred"),
                 depends=c("aucinf.pred", "aumcinf.pred"),
                 pptestcd_cdisc=list(route=list(extravascular="MRTEVFP", intravascular="MRTICFP")),
                 pptest_cdisc=list(route=list(extravascular="MRT Extravasc Infinity Pred", intravascular="MRT IV Cont Inf Infinity Pred")),
                 formula="$MRT_{\\text{pred}} = \\frac{AUMC_{\\infty,\\text{pred}}}{AUC_{\\infty,\\text{pred}}}$")

add.interval.col("mrt.last",
                 FUN="pk.calc.mrt",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (based on AUClast)",
                 desc="MRT, AUClast/AUMClast",
                 formalsmap=list(auc="auclast", aumc="aumclast"),
                 depends=c("auclast", "aumclast"),
                 pptestcd_cdisc=list(route=list(extravascular="MRTEVLST", intravascular="MRTICLST")),
                 pptest_cdisc=list(route=list(extravascular="MRT Extravasc to Last Nonzero Conc", intravascular="MRT IV Cont Inf to Last Nonzero Conc")),
                 formula="$MRT_{\\text{last}} = \\frac{AUMC_{\\text{last}}}{AUC_{\\text{last}}}$")

add.interval.col("mrt.all",
                 FUN = "pk.calc.mrt",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (based on AUCall)",
                 desc = "MRT, AUCall/AUMCall",
                 formalsmap = list(auc = "aucall", aumc = "aumcall"),
                 depends = c("aucall", "aumcall"),
                 formula = "$MRT_{\\text{all}} = \\frac{AUMC_{\\text{all}}}{AUC_{\\text{all}}}$")

add.interval.col("mrt.int.all",
                 FUN = "pk.calc.mrt",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (based on AUCint,all)",
                 desc = "MRT, interval AUCall/AUMCall",
                 formalsmap = list(auc = "aucint.all", aumc = "aumcint.all"),
                 depends = c("aucint.all", "aumcint.all"),
                 pptestcd_cdisc = "MRTIA",
                 pptest_cdisc = "MRT (based on AUCint,all)",
                 formula = "$MRT_{\\text{int,all}} = \\frac{AUMC_{\\text{int,all}}}{AUC_{\\text{int,all}}}$")

add.interval.col("mrt.int.inf.obs",
                 FUN = "pk.calc.mrt",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (based on AUCint,inf,obs)",
                 desc = "MRT, interval AUCinf,obs/AUMCinf,obs",
                 formalsmap = list(auc = "aucint.inf.obs", aumc = "aumcint.inf.obs"),
                 depends = c("aucint.inf.obs", "aumcint.inf.obs"),
                 pptestcd_cdisc = "MRTIO",
                 pptest_cdisc = "MRT (based on AUCint,inf,obs)",
                 formula = "$MRT_{\\text{int,}\\infty\\text{,obs}} = \\frac{AUMC_{\\text{int,}\\infty\\text{,obs}}}{AUC_{\\text{int,}\\infty\\text{,obs}}}$")

add.interval.col("mrt.int.inf.pred",
                 FUN = "pk.calc.mrt",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (based on AUCint,inf,pred)",
                 desc = "MRT, interval AUCinf,pred/AUMCinf,pred",
                 formalsmap = list(auc = "aucint.inf.pred", aumc = "aumcint.inf.pred"),
                 depends = c("aucint.inf.pred", "aumcint.inf.pred"),
                 pptestcd_cdisc = "MRTIP",
                 pptest_cdisc = "MRT (based on AUCint,inf,pred)",
                 formula = "$MRT_{\\text{int,}\\infty\\text{,pred}} = \\frac{AUMC_{\\text{int,}\\infty\\text{,pred}}}{AUC_{\\text{int,}\\infty\\text{,pred}}}$")

add.interval.col("mrt.int.last",
                 FUN = "pk.calc.mrt",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (based on AUCint,last)",
                 desc = "MRT, interval AUClast/AUMClast",
                 formalsmap = list(auc = "aucint.last", aumc = "aumcint.last"),
                 depends = c("aucint.last", "aumcint.last"),
                 pptestcd_cdisc = "MRTIL",
                 pptest_cdisc = "MRT (based on AUCint,last)",
                 formula = "$MRT_{\\text{int,last}} = \\frac{AUMC_{\\text{int,last}}}{AUC_{\\text{int,last}}}$")

add.interval.col("mrt.sparse.last",
                 FUN = NA,
                 FUN_sparse = "pk.calc.mrt",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (for sparse data, based on AUClast)",
                 desc = "MRT, sparse AUClast/AUMClast",
                 formalsmap_sparse = list(auc = "sparse_auclast", aumc = "sparse_aumclast"),
                 depends = c("sparse_auclast", "sparse_aumclast"),
                 pptestcd_cdisc = "MRTSL",
                 pptest_cdisc = "MRT (for sparse data, AUClast)")


#' @describeIn pk.calc.mrt MRT for an IV infusion or IV bolus
#' @export
pk.calc.mrt.iv <- function(auc, aumc, duration.dose, dose = NULL, time.dose = NULL) {
  mit <- pk_mean_input_time(dose, time.dose, duration.dose)
  ret <- aumc/auc - as.numeric(mit)
  # A missing AUC carries its own reason from its calculation
  ret[is.na(auc)] <- NA_real_
  ret <- na_with_reason(ret, mask = !is.na(auc) & is.na(mit), reason = attr(mit, "exclude"))
  ret <- na_with_reason(ret, mask = !is.na(auc) & auc <= 0, reason = "AUC is zero or negative")
  if (length(ret) != 1) {
    rlang::abort("MRT must be a single value per interval (auc and aumc must each be one value)", class = "pknca_error_mrt_not_scalar")
  }
  ret
}

# The mean input time (MIT) of all of the doses in an interval.
#
# The MIT is the dose-weighted mean of the midpoint of each input, with times
# relative to the interval start (the same origin as the AUMC).  For a single
# infusion at the start of the interval, it is `duration.dose/2`.  A bolus
# (`duration.dose = 0`) contributes its dose time.
#
# @param dose The dose amounts (used as weights; not required for a single dose).
#   One value per dose, the same length as `duration.dose`.
# @param time.dose The dose times relative to the interval start (pk.nca() has
#   already subtracted the interval start, so do not subtract it again).  One
#   value per dose, the same length as `duration.dose`.  `NULL` means that the
#   dose(s) are at the interval start.
# @param duration.dose The dose durations
# @returns A scalar mean input time, `NA_real_` when it cannot be determined
#   (with the reason in its "exclude" attribute)
# @noRd
pk_mean_input_time <- function(dose = NULL, time.dose = NULL, duration.dose) {
  checkmate::assert_numeric(duration.dose, lower = 0, finite = TRUE)
  n_dose <- length(duration.dose)
  if (n_dose == 0) {
    return(structure(NA_real_, exclude = "No dose in the interval"))
  }
  if (is.null(time.dose)) {
    time.dose <- rep(0, n_dose)
  }
  checkmate::assert_numeric(time.dose, len = n_dose, finite = TRUE)
  # dose is only used as a weight, so it is only required for more than one dose
  checkmate::assert_numeric(dose, len = n_dose, lower = 0, finite = TRUE, null.ok = n_dose == 1)
  
  midpoint <- time.dose + duration.dose/2
  if (anyNA(midpoint)) {
    return(structure(NA_real_, exclude = "A dose time or duration is missing"))
  }
  if (n_dose == 1) {
    # The weight does not matter for a single dose
    return(as.numeric(midpoint))
  }
  if (anyNA(dose) || sum(dose) <= 0) {
    return(structure(NA_real_, exclude = "A dose amount is missing, or the doses sum to zero"))
  }
  as.numeric(sum(dose*midpoint)/sum(dose))
}

pknca_concept(pk.calc.mrt.iv) <- "mrt"

# Add the columns to the interval specification
add.interval.col("mrt.iv.inf.obs", historical_names = "mrt.iv.obs",
                 FUN="pk.calc.mrt.iv",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (for IV dosing, based on AUCinf,obs)",
                 desc="IV MRT, AUCinf,obs/AUMCinf,obs",
                 formalsmap=list(auc="aucinf.obs", aumc="aumcinf.obs"),
                 depends=c("aucinf.obs", "aumcinf.obs"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       auc = "aucivinf.obs",
                       aumc = "aumcivinf.obs"
                     ),
                     depends = c("aucivinf.obs", "aumcivinf.obs")
                   )
                 ),
                 pptestcd_cdisc="MRTIBIFO",
                 pptest_cdisc="MRT Intravasc Infinity Obs",
                 formula="$MRT_{\\text{iv,obs}} = \\frac{AUMC_{\\infty,\\text{obs}}}{AUC_{\\infty,\\text{obs}}} - \\text{MIT}$")

add.interval.col("mrt.iv.inf.pred", historical_names = "mrt.iv.pred",
                 FUN="pk.calc.mrt.iv",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (for IV dosing, based on AUCinf,pred)",
                 desc="IV MRT, AUCinf,pred/AUMCinf,pred",
                 formalsmap=list(auc="aucinf.pred", aumc="aumcinf.pred"),
                 depends=c("aucinf.pred", "aumcinf.pred"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       auc = "aucivinf.pred",
                       aumc = "aumcivinf.pred"
                     ),
                     depends = c("aucivinf.pred", "aumcivinf.pred")
                   )
                 ),
                 pptestcd_cdisc="MRTIBIFP",
                 pptest_cdisc="MRT Intravasc Infinity Pred",
                 formula="$MRT_{\\text{iv,pred}} = \\frac{AUMC_{\\infty,\\text{pred}}}{AUC_{\\infty,\\text{pred}}} - \\text{MIT}$")

add.interval.col("mrt.iv.last",
                 FUN="pk.calc.mrt.iv",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (for IV dosing, based on AUClast)",
                 desc="IV MRT, AUClast/AUMClast",
                 formalsmap=list(auc="auclast", aumc="aumclast"),
                 depends=c("auclast", "aumclast"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       auc = "aucivlast",
                       aumc = "aumcivlast"
                     ),
                     depends = c("aucivlast", "aumcivlast")
                   )
                 ),
                 pptestcd_cdisc="MRTIBLST",
                 pptest_cdisc="MRT Intravasc to Last Nonzero Conc",
                 formula="$MRT_{\\text{iv,last}} = \\frac{AUMC_{\\text{last}}}{AUC_{\\text{last}}} - \\text{MIT}$")

add.interval.col("mrt.iv.all",
                 FUN = "pk.calc.mrt.iv",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (for IV dosing, based on AUCall)",
                 desc = "IV MRT, AUCall/AUMCall",
                 formalsmap = list(auc = "aucivall", aumc = "aumcivall"),
                 depends = c("aucivall", "aumcivall"),
                 pptestcd_cdisc = "MRTVA",
                 pptest_cdisc = "MRT (for IV dosing, AUCall)")

add.interval.col("mrt.ivint.all",
                 FUN = "pk.calc.mrt.iv",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (for IV dosing, based on AUCint,all)",
                 desc = "IV MRT, interval AUCall/AUMCall",
                 formalsmap = list(auc = "aucivint.all", aumc = "aumcivint.all"),
                 depends = c("aucivint.all", "aumcivint.all"),
                 pptestcd_cdisc = "MRTWA",
                 pptest_cdisc = "MRT (IV dose interval, AUCint,all)")

add.interval.col("mrt.ivint.last",
                 FUN = "pk.calc.mrt.iv",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (for IV dosing, based on AUCint,last)",
                 desc = "IV MRT, interval AUClast/AUMClast",
                 formalsmap = list(auc = "aucivint.last", aumc = "aumcivint.last"),
                 depends = c("aucivint.last", "aumcivint.last"),
                 pptestcd_cdisc = "MRTWL",
                 pptest_cdisc = "MRT (IV dose interval, AUCint,last)")

add.interval.col("mrt.ivint.inf.pred",
                 FUN = "pk.calc.mrt.iv",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (for IV dosing, based on AUCint,inf,pred)",
                 desc = "IV MRT, AUCint/AUMCint,inf,pred",
                 formalsmap = list(auc = "aucivint.inf.pred", aumc = "aumcivint.inf.pred"),
                 depends = c("aucivint.inf.pred", "aumcivint.inf.pred"),
                 pptestcd_cdisc = "MRTWP",
                 pptest_cdisc = "MRT (IV dose interval, AUCint,inf,pred)")

add.interval.col("mrt.ivint.inf.obs",
                 FUN = "pk.calc.mrt.iv",
                 values = c(FALSE, TRUE),
                 unit_type = "time",
                 pretty_name = "MRT (for IV dosing, based on AUCint,inf,obs)",
                 desc = "IV MRT, AUCint/AUMCint,inf,obs",
                 formalsmap = list(auc = "aucivint.inf.obs", aumc = "aumcivint.inf.obs"),
                 depends = c("aucivint.inf.obs", "aumcivint.inf.obs"),
                 pptestcd_cdisc = "MRTWO",
                 pptest_cdisc = "MRT (IV dose interval, AUCint,inf,obs)")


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

add.interval.col("mrt.md.inf.obs", historical_names = "mrt.md.obs",
                 FUN="pk.calc.mrt.md",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (for multiple dosing, based on AUCinf,obs)",
                 desc="MRT, multi-dose AUCinf,obs/AUMCinf,obs",
                 formalsmap = list(
                   auctau = "aucint.inf.obs",
                   aumctau = "aumcint.inf.obs",
                   aucinf = "aucinf.obs"
                 ),
                 depends = c("aucint.inf.obs", "aumcint.inf.obs", "aucinf.obs"),
                 pptestcd_cdisc="MRTMDO",
                 pptest_cdisc="MRT (multiple dosing, AUCinf,obs)",
                 formula = paste0(
                   "$MRT_{\\text{md,obs}} = ",
                   "\\frac{AUMC_{\\text{int,}\\infty\\text{,obs}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,obs}}} + ",
                   "\\tau \\cdot \\frac{AUC_{\\infty,\\text{obs}} - ",
                   "AUC_{\\text{int,}\\infty\\text{,obs}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,obs}}}$"
                 ),
                 selection = list(dosing = "steady_state"))

add.interval.col("mrt.md.inf.pred", historical_names = "mrt.md.pred",
                 FUN="pk.calc.mrt.md",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (for multiple dosing, based on AUCinf,pred)",
                 desc="MRT, multi-dose AUCinf,pred/AUMCinf,pred",
                 formalsmap = list(
                   auctau = "aucint.inf.pred",
                   aumctau = "aumcint.inf.pred",
                   aucinf = "aucinf.pred"
                 ),
                 depends = c(
                   "aucint.inf.pred", "aumcint.inf.pred", "aucinf.pred"
                 ),
                 pptestcd_cdisc="MRTMDP",
                 pptest_cdisc="MRT (multiple dosing, AUCinf,pred)",
                 formula = paste0(
                   "$MRT_{\\text{md,pred}} = ",
                   "\\frac{AUMC_{\\text{int,}\\infty\\text{,pred}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,pred}}} + ",
                   "\\tau \\cdot \\frac{AUC_{\\infty,\\text{pred}} - ",
                   "AUC_{\\text{int,}\\infty\\text{,pred}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,pred}}}$"
                 ),
                 selection = list(dosing = "steady_state"))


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
  ret <- na_with_reason(ret, mask = !is.na(auctau) & auctau <= 0, reason = "AUC is zero or negative")
  if (length(ret) != 1) {
    rlang::abort("MRT must be a single value per interval (auctau, aumctau, and aucinf must each be one value)", class = "pknca_error_mrt.md_not_scalar")
  }
  ret
}

pknca_concept(pk.calc.mrt.md.iv) <- "mrt"

add.interval.col("mrt.ivmd.inf.obs", historical_names = "mrt.ivmd.obs",
                 FUN="pk.calc.mrt.md.iv",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (for multiple dosing of an IV infusion, based on AUCinf,obs)",
                 desc="IV MRT, multi-dose, AUCinf,obs",
                 formalsmap = list(
                   auctau = "aucint.inf.obs",
                   aumctau = "aumcint.inf.obs",
                   aucinf = "aucinf.obs"
                 ),
                 depends = c("aucint.inf.obs", "aumcint.inf.obs", "aucinf.obs"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       auctau = "aucivint.inf.obs",
                       aumctau = "aumcivint.inf.obs",
                       aucinf = "aucivinf.obs"
                     ),
                     depends = c(
                       "aucivint.inf.obs", "aumcivint.inf.obs", "aucivinf.obs"
                     )
                   )
                 ),
                 pptestcd_cdisc="MRTMO",
                 pptest_cdisc="MRT (IV infusion, MD, AUCinf,obs)",
                 formula = paste0(
                   "$MRT_{\\text{ivmd,obs}} = ",
                   "\\frac{AUMC_{\\text{int,}\\infty\\text{,obs}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,obs}}} + ",
                   "\\tau \\cdot \\frac{AUC_{\\infty,\\text{obs}} - ",
                   "AUC_{\\text{int,}\\infty\\text{,obs}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,obs}}} - \\text{MIT}$"
                 ),
                 selection = list(dosing = "steady_state"))

add.interval.col("mrt.ivmd.inf.pred", historical_names = "mrt.ivmd.pred",
                 FUN="pk.calc.mrt.md.iv",
                 values=c(FALSE, TRUE),
                 unit_type="time",
                 pretty_name="MRT (for multiple dosing of an IV infusion, based on AUCinf,pred)",
                 desc="IV MRT, multi-dose, AUCinf,pred",
                 formalsmap = list(
                   auctau = "aucint.inf.pred",
                   aumctau = "aumcint.inf.pred",
                   aucinf = "aucinf.pred"
                 ),
                 depends = c(
                   "aucint.inf.pred", "aumcint.inf.pred", "aucinf.pred"
                 ),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       auctau = "aucivint.inf.pred",
                       aumctau = "aumcivint.inf.pred",
                       aucinf = "aucivinf.pred"
                     ),
                     depends = c(
                       "aucivint.inf.pred", "aumcivint.inf.pred",
                       "aucivinf.pred"
                     )
                   )
                 ),
                 pptestcd_cdisc="MRTMP",
                 pptest_cdisc="MRT (IV infusion, MD, AUCinf,pred)",
                 formula = paste0(
                   "$MRT_{\\text{ivmd,pred}} = ",
                   "\\frac{AUMC_{\\text{int,}\\infty\\text{,pred}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,pred}}} + ",
                   "\\tau \\cdot \\frac{AUC_{\\infty,\\text{pred}} - ",
                   "AUC_{\\text{int,}\\infty\\text{,pred}}}",
                   "{AUC_{\\text{int,}\\infty\\text{,pred}}} - \\text{MIT}$"
                 ),
                 selection = list(dosing = "steady_state"))


#' Calculate the terminal volume of distribution (Vz)
#'
#' @details vz is `cl/lambda.z`.
#'
#' @inheritParams assert_lambdaz
#' @param cl the clearance (or apparent observed clearance)
#' @family Clearance and volume parameters
#' @export
pk.calc.vz <- function(cl, lambda.z) {
  assert_lambdaz(lambda.z)
  # cl and lambda.z are both calculated for each interval, so they pair
  # element-wise and neither is recycled
  if (length(cl) != length(lambda.z)) {
    rlang::abort(
      "'cl' and 'lambda.z' must be the same length",
      class = "pknca_error_cl_lambdaz_length"
    )
  }
  cl/lambda.z
}

pknca_concept(pk.calc.vz) <- "volume_z"

# Add the columns to the interval specification
add.interval.col("vz.inf.obs", historical_names = "vz.obs",
                 FUN="pk.calc.vz",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vz (based on AUCinf,obs)",
                 desc="Vz, observed Clast",
                 formalsmap=list(cl="cl.inf.obs"),
                 depends=c("cl.inf.obs", "lambda.z"),
                 pptestcd_cdisc=list(route=list(extravascular="VZFO", intravascular="VZO")),
                 pptest_cdisc=list(route=list(extravascular="Vz by F Obs", intravascular="Vz Obs")),
                 formula="$V_{z,\\text{obs}} = \\frac{CL_{\\text{obs}}}{\\lambda_z}$")

add.interval.col("vz.inf.pred", historical_names = "vz.pred",
                 FUN="pk.calc.vz",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vz (based on AUCinf,pred)",
                 desc="Vz, predicted Clast",
                 formalsmap=list(cl="cl.inf.pred"),
                 depends=c("cl.inf.pred", "lambda.z"),
                 pptestcd_cdisc=list(route=list(extravascular="VZFP", intravascular="VZP")),
                 pptest_cdisc=list(route=list(extravascular="Vz by F Pred", intravascular="Vz Pred")),
                 formula="$V_{z,\\text{pred}} = \\frac{CL_{\\text{pred}}}{\\lambda_z}$")

add.interval.col("vz.all",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (based on AUCall)",
                 desc = "Vz, AUCall-based CL",
                 formalsmap = list(cl = "cl.all"),
                 depends = c("cl.all", "lambda.z"),
                 formula = "$V_{z,\\text{all}} = \\frac{CL_{\\text{all}}}{\\lambda_z}$")

add.interval.col("vz.int.all",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (based on AUCint,all)",
                 desc = "Vz, interval AUCint,all",
                 formalsmap = list(cl = "cl.int.all"),
                 depends = c("cl.int.all", "lambda.z"),
                 pptestcd_cdisc = "VZIA",
                 pptest_cdisc = "Vz (based on AUCint,all)",
                 formula = "$V_{z,\\text{int,all}} = \\frac{CL_{\\text{int,all}}}{\\lambda_z}$")

add.interval.col("vz.int.inf.obs",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (based on AUCint,inf,obs)",
                 desc = "Vz, interval AUCint,inf,obs",
                 formalsmap = list(cl = "cl.int.inf.obs"),
                 depends = c("cl.int.inf.obs", "lambda.z"),
                 pptestcd_cdisc = "VZIO",
                 pptest_cdisc = "Vz (based on AUCint,inf,obs)",
                 formula = "$V_{z,\\text{int,}\\infty\\text{,obs}} = \\frac{CL_{\\text{int,}\\infty\\text{,obs}}}{\\lambda_z}$")

add.interval.col("vz.int.inf.pred",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (based on AUCint,inf,pred)",
                 desc = "Vz, interval AUCint,inf,pred",
                 formalsmap = list(cl = "cl.int.inf.pred"),
                 depends = c("cl.int.inf.pred", "lambda.z"),
                 pptestcd_cdisc = "VZIP",
                 pptest_cdisc = "Vz (based on AUCint,inf,pred)",
                 formula = "$V_{z,\\text{int,}\\infty\\text{,pred}} = \\frac{CL_{\\text{int,}\\infty\\text{,pred}}}{\\lambda_z}$")

add.interval.col("vz.int.last",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (based on AUCint,last)",
                 desc = "Vz, interval AUCint,last",
                 formalsmap = list(cl = "cl.int.last"),
                 depends = c("cl.int.last", "lambda.z"),
                 pptestcd_cdisc = "VZIL",
                 pptest_cdisc = "Vz (based on AUCint,last)",
                 formula = "$V_{z,\\text{int,last}} = \\frac{CL_{\\text{int,last}}}{\\lambda_z}$")

add.interval.col("vz.iv.all",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUCall)",
                 desc = "IV Vz, AUCall",
                 formalsmap = list(cl = "cl.iv.all"),
                 depends = c("cl.iv.all", "lambda.z"),
                 pptestcd_cdisc = "VZVA",
                 pptest_cdisc = "Vz (for IV dosing, AUCall)",
                 formula = "$V_{z,\\text{iv,all}} = \\frac{CL_{\\text{iv,all}}}{\\lambda_z}$")

add.interval.col("vz.iv.last",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUClast)",
                 desc = "IV Vz, AUClast",
                 formalsmap = list(cl = "cl.iv.last"),
                 depends = c("cl.iv.last", "lambda.z"),
                 pptestcd_cdisc = "VZVL",
                 pptest_cdisc = "Vz (for IV dosing, AUClast)",
                 formula = "$V_{z,\\text{iv,last}} = \\frac{CL_{\\text{iv,last}}}{\\lambda_z}$")

add.interval.col("vz.iv.inf.obs", historical_names = "vz.iv.obs",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUCinf,obs)",
                 desc = "IV Vz, observed AUCinf",
                 formalsmap = list(cl = "cl.iv.inf.obs"),
                 depends = c("cl.iv.inf.obs", "lambda.z"),
                 # Shares the plain intravascular vz.inf.obs CDISC code
                 pptestcd_cdisc = "VZO",
                 pptest_cdisc = "Vz Obs",
                 formula = "$V_{z,\\text{iv,obs}} = \\frac{CL_{\\text{iv,obs}}}{\\lambda_z}$")

add.interval.col("vz.iv.inf.pred", historical_names = "vz.iv.pred",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUCinf,pred)",
                 desc = "IV Vz, predicted AUCinf",
                 formalsmap = list(cl = "cl.iv.inf.pred"),
                 depends = c("cl.iv.inf.pred", "lambda.z"),
                 # Shares the plain intravascular vz.inf.pred CDISC code
                 pptestcd_cdisc = "VZP",
                 pptest_cdisc = "Vz Pred",
                 formula = "$V_{z,\\text{iv,pred}} = \\frac{CL_{\\text{iv,pred}}}{\\lambda_z}$")

add.interval.col("vz.ivint.all",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUCint,all)",
                 desc = "IV Vz, interval AUCint,all",
                 formalsmap = list(cl = "cl.ivint.all"),
                 depends = c("cl.ivint.all", "lambda.z"),
                 pptestcd_cdisc = "VZWA",
                 pptest_cdisc = "Vz (IV dose interval, AUCint,all)",
                 formula = "$V_{z,\\text{iv,int,all}} = \\frac{CL_{\\text{iv,int,all}}}{\\lambda_z}$")

add.interval.col("vz.ivint.last",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUCint,last)",
                 desc = "IV Vz, interval AUCint,last",
                 formalsmap = list(cl = "cl.ivint.last"),
                 depends = c("cl.ivint.last", "lambda.z"),
                 pptestcd_cdisc = "VZWL",
                 pptest_cdisc = "Vz (IV dose interval, AUCint,last)",
                 formula = "$V_{z,\\text{iv,int,last}} = \\frac{CL_{\\text{iv,int,last}}}{\\lambda_z}$")

add.interval.col("vz.ivint.inf.pred",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUCint,inf,pred)",
                 desc = "IV Vz, interval AUCint,inf,pred",
                 formalsmap = list(cl = "cl.ivint.inf.pred"),
                 depends = c("cl.ivint.inf.pred", "lambda.z"),
                 pptestcd_cdisc = "VZWP",
                 pptest_cdisc = "Vz (IV dose interval, AUCint,inf,pred)",
                 formula = "$V_{z,\\text{iv,int,inf,pred}} = \\frac{CL_{\\text{iv,int,inf,pred}}}{\\lambda_z}$")

add.interval.col("vz.ivint.inf.obs",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (for IV dosing, based on AUCint,inf,obs)",
                 desc = "IV Vz, interval AUCint,inf,obs",
                 formalsmap = list(cl = "cl.ivint.inf.obs"),
                 depends = c("cl.ivint.inf.obs", "lambda.z"),
                 pptestcd_cdisc = "VZWO",
                 pptest_cdisc = "Vz (IV dose interval, AUCint,inf,obs)",
                 formula = "$V_{z,\\text{iv,int,inf,obs}} = \\frac{CL_{\\text{iv,int,inf,obs}}}{\\lambda_z}$")

add.interval.col("vz.last",
                 FUN = "pk.calc.vz",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vz (based on AUClast)",
                 desc = "Vz, AUClast-based CL",
                 formalsmap = list(cl = "cl.last"),
                 depends = c("cl.last", "lambda.z"),
                 formula = "$V_{z,\\text{last}} = \\frac{CL_{\\text{last}}}{\\lambda_z}$")

add.interval.col("vz.sparse.last",
                 FUN         = NA,
                 FUN_sparse  = "pk.calc.vz",
                 values      = c(FALSE, TRUE),
                 unit_type   = "volume",
                 pretty_name = "Vz (for sparse data, based on AUClast)",
                 desc        = "Vz from sparse sampling",
                 formalsmap_sparse = list(cl = "cl.sparse.last"),
                 depends     = c("cl.sparse.last", "lambda.z"),
                 pptestcd_cdisc = "VZSL",
                 pptest_cdisc = "Vz (for sparse data, AUClast)",
                 formula = "$V_{z,\\text{sparse,last}} = \\frac{CL_{\\text{sparse,last}}}{\\lambda_z}$")


#' @describeIn pk.calc.vz Steady-state volume of distribution (Vss)
#'
#' @details vss is `cl*mrt`.
#' @param mrt the mean residence time
#' @return the volume of distribution at steady-state
#' @export
pk.calc.vss <- function(cl, mrt) {
  cl*mrt
}

pknca_concept(pk.calc.vss) <- "volume_ss"
# Add the columns to the interval specification
add.interval.col("vss.inf.obs", historical_names = "vss.obs",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (based on AUCinf,obs)",
                 desc="Vss, observed Clast",
                 formalsmap=list(cl="cl.inf.obs", mrt="mrt.inf.obs"),
                 depends=c("cl.inf.obs", "mrt.inf.obs"),
                 pptestcd_cdisc=list(route=list(extravascular="VSSFO", intravascular="VSSO")),
                 pptest_cdisc=list(route=list(extravascular="Vss by F Obs", intravascular="Vol Dist Steady State Obs")),
                 formula="$V_{ss,\\text{obs}} = CL_{\\text{obs}} \\cdot MRT_{\\text{obs}}$")

add.interval.col("vss.inf.pred", historical_names = "vss.pred",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (based on AUCinf,pred)",
                 desc="Vss, predicted Clast",
                 formalsmap=list(cl="cl.inf.pred", mrt="mrt.inf.pred"),
                 depends=c("cl.inf.pred", "mrt.inf.pred"),
                 pptestcd_cdisc=list(route=list(extravascular="VSSFP", intravascular="VSSP")),
                 pptest_cdisc=list(route=list(extravascular="Vss by F Pred", intravascular="Vol Dist Steady State Pred")),
                 formula="$V_{ss,\\text{pred}} = CL_{\\text{pred}} \\cdot MRT_{\\text{pred}}$")

add.interval.col("vss.last",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (based on AUClast)",
                 desc="Vss, calc from AUClast",
                 formalsmap=list(cl="cl.last", mrt="mrt.last"),
                 depends=c("cl.last", "mrt.last"),
                 pptestcd_cdisc=list(route=list(extravascular="VSSFLST", intravascular="VSSLST")),
                 pptest_cdisc=list(route=list(extravascular="Vss by F (based on AUClast)", intravascular="Vss (based on AUClast)")),
                 formula="$V_{ss,\\text{last}} = CL_{\\text{last}} \\cdot MRT_{\\text{last}}$")

add.interval.col("vss.iv.inf.obs", historical_names = "vss.iv.obs",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (for IV dosing, based on AUCinf,obs)",
                 desc="IV Vss, observed Clast",
                 formalsmap=list(cl="cl.inf.obs", mrt="mrt.iv.inf.obs"),
                 depends=c("cl.inf.obs", "mrt.iv.inf.obs"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       cl = "cl.iv.inf.obs",
                       mrt = "mrt.iv.inf.obs"
                     ),
                     depends = c("cl.iv.inf.obs", "mrt.iv.inf.obs")
                   )
                 ),
                 pptestcd_cdisc="VSSIVO",
                 pptest_cdisc="Vss (for IV dosing, based on AUCinf,obs)",
                 formula="$V_{ss,\\text{iv,obs}} = CL_{\\text{obs}} \\cdot MRT_{\\text{iv,obs}}$")

add.interval.col("vss.iv.inf.pred", historical_names = "vss.iv.pred",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (for IV dosing, based on AUCinf,pred)",
                 desc="IV Vss, predicted Clast",
                 formalsmap=list(cl="cl.inf.pred", mrt="mrt.iv.inf.pred"),
                 depends=c("cl.inf.pred", "mrt.iv.inf.pred"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       cl = "cl.iv.inf.pred",
                       mrt = "mrt.iv.inf.pred"
                     ),
                     depends = c("cl.iv.inf.pred", "mrt.iv.inf.pred")
                   )
                 ),
                 pptestcd_cdisc="VSSIVP",
                 pptest_cdisc="Vss (for IV dosing, AUCinf,pred)",
                 formula="$V_{ss,\\text{iv,pred}} = CL_{\\text{pred}} \\cdot MRT_{\\text{iv,pred}}$")

add.interval.col("vss.iv.last",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (for IV dosing, based on AUClast)",
                 desc="IV Vss, calc from AUClast",
                 formalsmap=list(cl="cl.last", mrt="mrt.iv.last"),
                 depends=c("cl.last", "mrt.iv.last"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       cl = "cl.iv.last",
                       mrt = "mrt.iv.last"
                     ),
                     depends = c("cl.iv.last", "mrt.iv.last")
                   )
                 ),
                 pptestcd_cdisc="VSSIVLST",
                 pptest_cdisc="Vss (for IV dosing, based on AUClast)",
                 formula="$V_{ss,\\text{iv,last}} = CL_{\\text{last}} \\cdot MRT_{\\text{iv,last}}$")

add.interval.col("vss.md.inf.obs", historical_names = "vss.md.obs",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (for multiple dosing, based on Clast,obs)",
                 desc="Vss, multi-dose, obs",
                 formalsmap = list(
                   cl = "cl.int.inf.obs", mrt = "mrt.md.inf.obs"
                 ),
                 depends = c("cl.int.inf.obs", "mrt.md.inf.obs"),
                 pptestcd_cdisc="VSSMDO",
                 pptest_cdisc="Vss (multiple-dose, AUCinf,obs)",
                 formula = paste0(
                   "$V_{ss,\\text{md,obs}} = ",
                   "CL_{\\text{int,}\\infty\\text{,obs}} ",
                   "\\cdot MRT_{\\text{md,obs}}$"
                 ))

add.interval.col("vss.md.inf.pred", historical_names = "vss.md.pred",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (for multiple dosing, based on Clast,pred)",
                 desc="Vss, multi-dose, pred",
                 formalsmap = list(
                   cl = "cl.int.inf.pred", mrt = "mrt.md.inf.pred"
                 ),
                 depends = c("cl.int.inf.pred", "mrt.md.inf.pred"),
                 pptestcd_cdisc="VSSMDP",
                 pptest_cdisc="Vss (multiple-dose, AUCinf,pred)",
                 formula = paste0(
                   "$V_{ss,\\text{md,pred}} = ",
                   "CL_{\\text{int,}\\infty\\text{,pred}} ",
                   "\\cdot MRT_{\\text{md,pred}}$"
                 ))

add.interval.col("vss.ivmd.inf.obs", historical_names = "vss.ivmd.obs",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (for multiple dosing of an IV infusion, based on Clast,obs)",
                 desc="IV Vss, multi-dose, obs",
                 formalsmap = list(
                   cl = "cl.int.inf.obs", mrt = "mrt.ivmd.inf.obs"
                 ),
                 depends = c("cl.int.inf.obs", "mrt.ivmd.inf.obs"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       cl = "cl.ivint.inf.obs",
                       mrt = "mrt.ivmd.inf.obs"
                     ),
                     depends = c("cl.ivint.inf.obs", "mrt.ivmd.inf.obs")
                   )
                 ),
                 pptestcd_cdisc="VSSMO",
                 pptest_cdisc="Vss (IV infusion, MD, AUCinf,obs)",
                 formula = paste0(
                   "$V_{ss,\\text{ivmd,obs}} = ",
                   "CL_{\\text{int,}\\infty\\text{,obs}} ",
                   "\\cdot MRT_{\\text{ivmd,obs}}$"
                 ))

add.interval.col("vss.ivmd.inf.pred", historical_names = "vss.ivmd.pred",
                 FUN="pk.calc.vss",
                 values=c(FALSE, TRUE),
                 unit_type="volume",
                 pretty_name="Vss (for multiple dosing of an IV infusion, based on Clast,pred)",
                 desc="IV Vss, multi-dose, pred",
                 formalsmap = list(
                   cl = "cl.int.inf.pred", mrt = "mrt.ivmd.inf.pred"
                 ),
                 depends = c("cl.int.inf.pred", "mrt.ivmd.inf.pred"),
                 by_route = list(
                   iv_bolus = list(
                     formalsmap = list(
                       cl = "cl.ivint.inf.pred",
                       mrt = "mrt.ivmd.inf.pred"
                     ),
                     depends = c("cl.ivint.inf.pred", "mrt.ivmd.inf.pred")
                   )
                 ),
                 pptestcd_cdisc="VSSMP",
                 pptest_cdisc="Vss (IV infusion, MD, AUCinf,pred)",
                 formula = paste0(
                   "$V_{ss,\\text{ivmd,pred}} = ",
                   "CL_{\\text{int,}\\infty\\text{,pred}} ",
                   "\\cdot MRT_{\\text{ivmd,pred}}$"
                 ))

add.interval.col("vss.all",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (based on AUCall)",
                 desc = "Vss, calc from AUCall",
                 formalsmap = list(cl = "cl.all", mrt = "mrt.all"),
                 depends = c("cl.all", "mrt.all"),
                 formula = "$V_{ss,\\text{all}} = CL_{\\text{all}} \\cdot MRT_{\\text{all}}$")

add.interval.col("vss.int.all",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (based on AUCint,all)",
                 desc = "Vss, calc from interval AUCint,all",
                 formalsmap = list(cl = "cl.int.all", mrt = "mrt.int.all"),
                 depends = c("cl.int.all", "mrt.int.all"),
                 pptestcd_cdisc = "VSSIA",
                 pptest_cdisc = "Vss (based on AUCint,all)",
                 formula = "$V_{ss,\\text{int,all}} = CL_{\\text{int,all}} \\cdot MRT_{\\text{int,all}}$")

add.interval.col("vss.int.inf.obs",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (based on AUCint,inf,obs)",
                 desc = "Vss, calc from interval AUCint,inf,obs",
                 formalsmap = list(cl = "cl.int.inf.obs", mrt = "mrt.int.inf.obs"),
                 depends = c("cl.int.inf.obs", "mrt.int.inf.obs"),
                 pptestcd_cdisc = "VSSIO",
                 pptest_cdisc = "Vss (based on AUCint,inf,obs)",
                 formula = "$V_{ss,\\text{int,}\\infty\\text{,obs}} = CL_{\\text{int,}\\infty\\text{,obs}} \\cdot MRT_{\\text{int,}\\infty\\text{,obs}}$")

add.interval.col("vss.int.inf.pred",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (based on AUCint,inf,pred)",
                 desc = "Vss, calc from interval AUCint,inf,pred",
                 formalsmap = list(cl = "cl.int.inf.pred", mrt = "mrt.int.inf.pred"),
                 depends = c("cl.int.inf.pred", "mrt.int.inf.pred"),
                 pptestcd_cdisc = "VSSIP",
                 pptest_cdisc = "Vss (based on AUCint,inf,pred)",
                 formula = "$V_{ss,\\text{int,}\\infty\\text{,pred}} = CL_{\\text{int,}\\infty\\text{,pred}} \\cdot MRT_{\\text{int,}\\infty\\text{,pred}}$")

add.interval.col("vss.int.last",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (based on AUCint,last)",
                 desc = "Vss, calc from interval AUCint,last",
                 formalsmap = list(cl = "cl.int.last", mrt = "mrt.int.last"),
                 depends = c("cl.int.last", "mrt.int.last"),
                 pptestcd_cdisc = "VSSIL",
                 pptest_cdisc = "Vss (based on AUCint,last)",
                 formula = "$V_{ss,\\text{int,last}} = CL_{\\text{int,last}} \\cdot MRT_{\\text{int,last}}$")

add.interval.col("vss.iv.all",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (for IV dosing, based on AUCall)",
                 desc = "IV Vss, calc from AUCall",
                 formalsmap = list(cl = "cl.iv.all", mrt = "mrt.iv.all"),
                 depends = c("cl.iv.all", "mrt.iv.all"),
                 pptestcd_cdisc = "VSSVA",
                 pptest_cdisc = "Vss (for IV dosing, AUCall)")

add.interval.col("vss.ivint.all",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (for IV dosing, based on AUCint,all)",
                 desc = "IV Vss, calc from interval AUCint,all",
                 formalsmap = list(cl = "cl.ivint.all", mrt = "mrt.ivint.all"),
                 depends = c("cl.ivint.all", "mrt.ivint.all"),
                 pptestcd_cdisc = "VSSWA",
                 pptest_cdisc = "Vss (IV dose interval, AUCint,all)")

add.interval.col("vss.ivint.last",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (for IV dosing, based on AUCint,last)",
                 desc = "IV Vss, calc from interval AUCint,last",
                 formalsmap = list(cl = "cl.ivint.last", mrt = "mrt.ivint.last"),
                 depends = c("cl.ivint.last", "mrt.ivint.last"),
                 pptestcd_cdisc = "VSSWL",
                 pptest_cdisc = "Vss (IV dose interval, AUCint,last)")

add.interval.col("vss.ivint.inf.pred",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (for IV dosing, based on AUCint,inf,pred)",
                 desc = "IV Vss, from AUCint,inf,pred",
                 formalsmap = list(cl = "cl.ivint.inf.pred", mrt = "mrt.ivint.inf.pred"),
                 depends = c("cl.ivint.inf.pred", "mrt.ivint.inf.pred"),
                 pptestcd_cdisc = "VSSWP",
                 pptest_cdisc = "Vss (IV dose interval, AUCint,inf,pred)")

add.interval.col("vss.ivint.inf.obs",
                 FUN = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (for IV dosing, based on AUCint,inf,obs)",
                 desc = "IV Vss, from AUCint,inf,obs",
                 formalsmap = list(cl = "cl.ivint.inf.obs", mrt = "mrt.ivint.inf.obs"),
                 depends = c("cl.ivint.inf.obs", "mrt.ivint.inf.obs"),
                 pptestcd_cdisc = "VSSWO",
                 pptest_cdisc = "Vss (IV dose interval, AUCint,inf,obs)")

add.interval.col("vss.sparse.last",
                 FUN = NA,
                 FUN_sparse = "pk.calc.vss",
                 values = c(FALSE, TRUE),
                 unit_type = "volume",
                 pretty_name = "Vss (for sparse data, based on AUClast)",
                 desc = "Vss, calc from sparse AUClast",
                 formalsmap_sparse = list(cl = "cl.sparse.last", mrt = "mrt.sparse.last"),
                 depends = c("cl.sparse.last", "mrt.sparse.last"),
                 pptestcd_cdisc = "VSSSL",
                 pptest_cdisc = "Vss (for sparse data, AUClast)")


#' Calculate the average concentration during an interval.
#'
#' @details cav is `auc/(end-start)`.
#'
#' @param auc The area under the curve during the interval
#' @inheritParams assert_intervaltime_single
#' @returns The Cav (average concentration during the interval).  A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @family NCA parameters for concentrations during the intervals
#' @export
pk.calc.cav <- function(auc, start, end) {
  ret <- auc/(end-start)
  ret <- na_with_reason(ret, mask = is.na(end) | is.na(start), reason = "The interval start or end is missing")
  na_with_reason(ret, mask = !is.na(end) & !is.na(start) & end == start, reason = "The interval has zero duration")
}

pknca_concept(pk.calc.cav) <- "average_conc"
add.interval.col(
  "cav.last", historical_names = "cav",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (based on AUClast)",
  desc = "Avg conc in interval (AUClast)",
  depends = "auclast",
  formalsmap = list(auc = "auclast"),
  pptestcd_cdisc = "CAVG",
  pptest_cdisc = "Average Conc",
  formula = "$C_{av,\\text{last}} = \\frac{AUC_{\\text{last}}}{t_{end} - t_{start}}$")


add.interval.col(
  "cav.int.last",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (based on AUCint,last)",
  desc = "Avg conc in interval (AUCint,last)",
  depends = "aucint.last",
  formalsmap = list(auc = "aucint.last"),
  pptestcd_cdisc="CAVGINT",
  pptest_cdisc="Average Conc from T1 to T2",
  formula = "$C_{av,\\text{int,last}} = \\frac{AUC_{\\text{int,last}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.int.all",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (based on AUCint,all)",
  desc = "Avg conc in interval (AUCint,all)",
  depends = "aucint.all",
  formalsmap = list(auc = "aucint.all"),
  pptestcd_cdisc="CAVGINA",
  pptest_cdisc="Cavg All",
  formula = "$C_{av,\\text{int,all}} = \\frac{AUC_{\\text{int,all}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.int.inf.obs",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (based on AUCint,inf,obs)",
  desc = "Avg conc in interval (AUCint,inf,obs)",
  depends = "aucint.inf.obs",
  formalsmap = list(auc = "aucint.inf.obs"),
  pptestcd_cdisc="CAVGINO",
  pptest_cdisc="Cavg Infinity Obs",
  formula = "$C_{av,\\text{int,}\\infty\\text{,obs}} = \\frac{AUC_{\\text{int,}\\infty\\text{,obs}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.int.inf.pred",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (based on AUCint,inf,pred)",
  desc = "Avg conc in interval (AUCint,inf,pred)",
  depends = "aucint.inf.pred",
  formalsmap = list(auc = "aucint.inf.pred"),
  pptestcd_cdisc="CAVGINP",
  pptest_cdisc="Cavg Infinity Pred",
  formula = "$C_{av,\\text{int,}\\infty\\text{,pred}} = \\frac{AUC_{\\text{int,}\\infty\\text{,pred}}}{t_{end} - t_{start}}$")

# Cav for the remaining AUC types.  CDISC PKPARMCD has codes only for CAVG
# (AUClast) and CAVGINT (AUCint,last), so these keep sponsor-defined codes, as
# the other cav.int.* variants do.  There is no Cav from AUCinf,obs or
# AUCinf,pred:  those include the area after the end of the interval, so
# dividing them by the interval duration is not an average over the interval
# (the AUCint,inf variants integrate only to the end of the interval).
add.interval.col(
  "cav.all",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (based on AUCall)",
  desc = "Avg conc in interval (AUCall)",
  depends = "aucall",
  formalsmap = list(auc = "aucall"),
  pptestcd_cdisc = "CAVGALL",
  pptest_cdisc = "Average Conc (AUCall)",
  formula = "$C_{av,\\text{all}} = \\frac{AUC_{\\text{all}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.iv.last",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (for IV dosing, based on AUClast)",
  desc = "Avg conc in interval (IV AUClast)",
  depends = "aucivlast",
  formalsmap = list(auc = "aucivlast"),
  pptestcd_cdisc = "CAVGIVL",
  pptest_cdisc = "Average Conc (IV, AUClast)",
  formula = "$C_{av,\\text{iv,last}} = \\frac{AUC_{\\text{iv,last}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.iv.all",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (for IV dosing, based on AUCall)",
  desc = "Avg conc in interval (IV AUCall)",
  depends = "aucivall",
  formalsmap = list(auc = "aucivall"),
  pptestcd_cdisc = "CAVGIVA",
  pptest_cdisc = "Average Conc (IV, AUCall)",
  formula = "$C_{av,\\text{iv,all}} = \\frac{AUC_{\\text{iv,all}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.ivint.last",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (for IV dosing, based on AUCint,last)",
  desc = "Avg conc in interval (IV AUCint,last)",
  depends = "aucivint.last",
  formalsmap = list(auc = "aucivint.last"),
  pptestcd_cdisc = "CAVGIVIL",
  pptest_cdisc = "Average Conc (IV, AUCint,last)",
  formula = "$C_{av,\\text{ivint,last}} = \\frac{AUC_{\\text{ivint,last}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.ivint.all",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (for IV dosing, based on AUCint,all)",
  desc = "Avg conc in interval (IV AUCint,all)",
  depends = "aucivint.all",
  formalsmap = list(auc = "aucivint.all"),
  pptestcd_cdisc = "CAVGIVIA",
  pptest_cdisc = "Average Conc (IV, AUCint,all)",
  formula = "$C_{av,\\text{ivint,all}} = \\frac{AUC_{\\text{ivint,all}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.ivint.inf.obs",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (for IV dosing, based on AUCint,inf,obs)",
  desc = "Avg conc in intvl (IV AUCint,inf,obs)",
  depends = "aucivint.inf.obs",
  formalsmap = list(auc = "aucivint.inf.obs"),
  pptestcd_cdisc = "CAVGIVIO",
  pptest_cdisc = "Average Conc (IV, AUCint,inf,obs)",
  formula = "$C_{av,\\text{ivint,}\\infty\\text{,obs}} = \\frac{AUC_{\\text{ivint,}\\infty\\text{,obs}}}{t_{end} - t_{start}}$")
add.interval.col(
  "cav.ivint.inf.pred",
  FUN = "pk.calc.cav",
  values = c(FALSE, TRUE),
  unit_type = "conc",
  pretty_name = "Cav (for IV dosing, based on AUCint,inf,pred)",
  desc = "Avg conc in intvl (IV AUCint,inf,pred)",
  depends = "aucivint.inf.pred",
  formalsmap = list(auc = "aucivint.inf.pred"),
  pptestcd_cdisc = "CAVGIVIP",
  pptest_cdisc = "Average Conc (IV, AUCint,inf,pred)",
  formula = "$C_{av,\\text{ivint,}\\infty\\text{,pred}} = \\frac{AUC_{\\text{ivint,}\\infty\\text{,pred}}}{t_{end} - t_{start}}$")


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
#' @return The ratio of cmax to ctrough (if ctrough == 0, NA).  A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @family Multiple-dose PK parameters
#' @export
pk.calc.ptr <- function(cmax, ctrough) {
  ret <- cmax/ctrough
  na_with_reason(ret, mask = ctrough %in% 0, reason = "Ctrough is zero")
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
#'   A result of length one that is `NA` because of missing or unusable data
#'   has the reason in its "exclude" attribute, which [pk.nca()] reports.
#' @family Multiple-dose PK parameters
#' @export
pk.calc.deg.fluc <- function(cmax, cmin, cav) {
  ret <- 100*(cmax - cmin)/cav
  # A missing cav carries its own reason from its calculation
  ret[is.na(cav)] <- NA_real_
  na_with_reason(ret, mask = cav %in% 0, reason = "Cav is zero")
}

pknca_concept(pk.calc.deg.fluc) <- "fluctuation"
add.interval.col("deg.fluc",
                 FUN="pk.calc.deg.fluc",
                 unit_type="%",
                 pretty_name="Degree of fluctuation",
                 desc="Degree of fluctuation",
                 depends=c("cmax", "cmin", "cav.last"),
                 formalsmap=list(cav="cav.last"),
                 pptestcd_cdisc="DEGFLUC",
                 pptest_cdisc="Degree of fluctuation",
                 formula="$DF = 100 \\cdot \\frac{C_{\\max} - C_{\\min}}{C_{av}}$",
                 selection = list(dosing = c("multiple", "steady_state")))


#' @describeIn pk.calc.deg.fluc PK swing
#'
#' @details swing is `100*(cmax - cmin)/cmin`.
#'
#' @returns The swing above the minimum concentration, one value for each pair
#'   of `cmax` and `cmin`.  If `cmin` is zero, then the result is infinity; if
#'   `cmin` or `cmax` is missing, it is `NA`.
#' @export
pk.calc.swing <- function(cmax, cmin) {
  ret <- 100*(cmax - cmin)/cmin
  # A cmin at or below zero gives infinity, also where the division does not
  # (a cmax of zero, or a negative cmin)
  ret[!is.na(cmax) & !is.na(cmin) & cmin <= 0] <- Inf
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
#' that are not equal. Otherwise, linear interpolation is used.
#' @inheritParams pk.calc.time_above
#' @param conc_above The concentration threshold to calculate AUC above.
#'   Must be finite (`Inf`/`-Inf` are not allowed); if `NA`, no AUC is
#'   calculated.
#' @param ... Passed to [pk.calc.auxc()], such as `interval`, `method`, and
#'   `conc.blq`
#' @returns The AUC of the concentration above the limit
#' @export
pk.calc.aucabove <- function(conc, time, conc_above = NA_real_, ..., options=list()) {
  checkmate::assert_number(conc_above, na.ok = TRUE, finite = TRUE)
  if (is.na(conc_above)) {
    ret <- structure(NA_real_, exclude = "Missing concentration to be above")
  } else {
    lowest <- min(conc, conc_above, na.rm = TRUE)
    shift <- if (lowest < 0) 1 - lowest else 0
    ret <-
      pk.calc.auxc(
        conc=conc + shift, time=time, ..., options=options,
        auc.type="AUCall",
        lambda.z=NA,
        fun_linear=function(conc.1, conc.2, time.1, time.2) {
          aucaboveintegrate_linear(conc.1 - shift, conc.2 - shift, time.1, time.2, conc_above)
        },
        fun_log=function(conc.1, conc.2, time.1, time.2) {
          aucaboveintegrate_log(conc.1 - shift, conc.2 - shift, time.1, time.2, conc_above)
        },
        fun_inf=aucintegrate_inf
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
#===============================================================================
# CONCENTRATION PARAMETERS
# Ordered: base → trough/start → average → interval → special
#===============================================================================
PKNCA.set.summary(
  name = c(
    # Base concentrations  - count: 3
    "cmax", "cmin", "clast.obs",
    
    # Trough and start  - count: 3
    "ctrough", "cstart", "ceoi",
    
    # Average concentrations
    "cav.last", "cav.all",
    "cav.int.all", "cav.int.last", "cav.int.inf.obs", "cav.int.inf.pred",
    "cav.iv.last", "cav.iv.all",
    "cav.ivint.last", "cav.ivint.all", "cav.ivint.inf.obs", "cav.ivint.inf.pred",
    
    # Special AUC above  - count: 2
    "aucabove.predose.all", "aucabove.trough.all"
  ),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)

#===============================================================================
# TIME PARAMETERS - count: 5
# Ordered: chronological
#===============================================================================
PKNCA.set.summary(
  name = c(
    "tfirst", "tlag", "tmin", "tmax", "tlast"
  ),
  description = "median and range",
  point = business.median,
  spread = business.range
)

#===============================================================================
# PERCENTAGE / FLUCTUATION PARAMETERS   - count: 6
#===============================================================================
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

#===============================================================================
# RATIO PARAMETERS
#===============================================================================
PKNCA.set.summary(
  name = c(
    "ptr", "f.inf.obs",
    "f.inf.pred", "f.last", "f.all", "f.int.last", "f.int.all", "f.int.inf.obs", "f.int.inf.pred"
  ),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)

#===============================================================================
# EFFECTIVE HALF-LIFE   - count: 6
# Ordered: base → IV
#===============================================================================
PKNCA.set.summary(
  name = c(
    "thalf.eff.inf.obs", "thalf.eff.inf.pred", "thalf.eff.last", "thalf.eff.int.inf.pred", "thalf.eff.int.inf.obs", "thalf.eff.int.all", "thalf.eff.int.last", "thalf.eff.all",
    "thalf.eff.iv.inf.obs", "thalf.eff.iv.inf.pred", "thalf.eff.iv.last", "thalf.eff.ivint.inf.pred", "thalf.eff.ivint.inf.obs", "thalf.eff.ivint.all", "thalf.eff.ivint.last", "thalf.eff.iv.all"
  ),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)

#===============================================================================
# COUNT PARAMETERS   - count: 3
#===============================================================================
PKNCA.set.summary(
  name = c(
    "count.conc", "count.conc.measured", "totdose"
  ),
  description = "median and range",
  point = business.median,
  spread = business.range
)

#===============================================================================
# BASIC PK PARAMETERS (CL, KEL, MRT, VZ, VSS) - count: 79
# Ordered: base → int → inf → iv → ivint → sparse → md (if applicable)
#===============================================================================
PKNCA.set.summary(
  name = c(
    
    # Clearance (CL) - count: 15
    "cl.inf.obs", "cl.inf.pred", "cl.last", "cl.all",
    "cl.int.all", "cl.int.last", "cl.int.inf.obs", "cl.int.inf.pred",
    "cl.iv.inf.obs", "cl.iv.inf.pred", "cl.iv.last", "cl.iv.all",
    "cl.ivint.all", "cl.ivint.last", "cl.ivint.inf.pred", "cl.ivint.inf.obs",
    "cl.sparse.last",
    
    # Elimination rate constant (KEL) - count: 15
    "kel.inf.obs", "kel.inf.pred", "kel.last", "kel.all",
    "kel.int.all", "kel.int.last", "kel.int.inf.obs", "kel.int.inf.pred",
    "kel.iv.inf.obs", "kel.iv.inf.pred", "kel.iv.last", "kel.iv.all",
    "kel.ivint.all", "kel.ivint.last", "kel.ivint.inf.pred", "kel.ivint.inf.obs",
    "kel.sparse.last",
    
    # Mean residence time (MRT) - count: 19
    "mrt.inf.obs", "mrt.inf.pred", "mrt.last", "mrt.all",
    "mrt.int.all", "mrt.int.last", "mrt.int.inf.obs", "mrt.int.inf.pred",
    "mrt.iv.inf.obs", "mrt.iv.inf.pred", "mrt.iv.last", "mrt.iv.all",
    "mrt.ivint.all", "mrt.ivint.last", "mrt.ivint.inf.pred", "mrt.ivint.inf.obs",
    "mrt.sparse.last",
    "mrt.md.inf.obs", "mrt.md.inf.pred",
    "mrt.ivmd.inf.obs", "mrt.ivmd.inf.pred",
    
    # Volume of distribution at steady state (VSS) - count: 19
    "vss.inf.obs", "vss.inf.pred", "vss.last", "vss.all",
    "vss.int.all", "vss.int.last", "vss.int.inf.obs", "vss.int.inf.pred",
    "vss.iv.inf.obs", "vss.iv.inf.pred", "vss.iv.last", "vss.iv.all",
    "vss.ivint.all", "vss.ivint.last", "vss.ivint.inf.pred", "vss.ivint.inf.obs",
    "vss.sparse.last",
    "vss.md.inf.obs", "vss.md.inf.pred",
    "vss.ivmd.inf.obs", "vss.ivmd.inf.pred",
    
    # Volume of distribution (VZ) - count: 15
    "vz.inf.obs", "vz.inf.pred", "vz.last", "vz.all",
    "vz.int.all", "vz.int.last", "vz.int.inf.obs", "vz.int.inf.pred",
    "vz.iv.inf.obs", "vz.iv.inf.pred", "vz.iv.last", "vz.iv.all",
    "vz.ivint.all", "vz.ivint.last", "vz.ivint.inf.pred", "vz.ivint.inf.obs",
    "vz.sparse.last"
  ),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)
