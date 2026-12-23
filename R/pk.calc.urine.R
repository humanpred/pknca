#' Calculate the total urine volume
#'
#' @param volume The volume (or mass) of the sample
#' @return The sum of urine volumes for the interval
#' @family Urine/Excretion parameters
#' @export
pk.calc.volpk <- function(volume) {
  if (length(volume) == 0) return(NA_real_)
  sum(volume)
}

pknca_concept(pk.calc.volpk) <- "collected_volume"
add.interval.col("volpk",
                 FUN="pk.calc.volpk",
                 values=c(FALSE, TRUE),
                 unit_type="collected_volume",
                 pretty_name="Total urine volume",
                 desc="Sum of urine volumes for interval",
                 pptestcd_cdisc="VOLPK",
                 pptest_cdisc="Sum of Urine Vol",
                 formula="$V_{\\text{urine}} = \\sum_i V_i$",
                 tier = "common")

#' Calculate amount excreted (typically in urine or feces)
#'
#' @details ae is `sum(conc*volume)`.
#'
#' @inheritParams assert_conc_time
#' @param volume The volume (or mass) of the sample
#' @param check Should the concentration and volume data be checked?
#' @return The amount excreted during the interval.  `conc` and `volume` must
#'   be the same length (scalars are not recycled).
#' @details The units for the concentration and volume should match such that
#'   `sum(conc*volume)` has units of mass or moles.
#' @seealso [pk.calc.clr()], [pk.calc.fe()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.ae <- function(conc, volume, check = TRUE) {
  args <- pknca_recycle(
    conc = conc,
    volume = volume,
    .scalar = character(),
    .message = "conc and volume must be the same length.",
    .class = "pknca_error_ae_length"
  )
  conc <- args$conc
  volume <- args$volume
  # Generate combined missing-data messages for conc/volume using helper
  message_all <- urine_missing_messages(conc = conc, volume = volume)

  ret <-
    if (length(conc) == 0L) {
      NA_real_
    } else {
      sum(conc * volume)
    }
  if (length(message_all) != 0L) {
    message <- paste(message_all, collapse = "; ")
    ret <- structure(ret, exclude = message)
  }
  ret
}

pknca_concept(pk.calc.ae) <- "excreted_amount"
add.interval.col("ae",
                 FUN="pk.calc.ae",
                 values=c(FALSE, TRUE),
                 unit_type="amount",
                 pretty_name="Amount excreted",
                 desc="Amount excreted (urine/feces)",
                 pptestcd_cdisc="RCAMINT",
                 pptest_cdisc="Amt Rec from T1 to T2",
                 formula="$AE = \\sum_i C_i V_i$",
                 tier = "common")

#' Calculate renal clearance
#'
#' @details When `auc` has length 1, `ae` is summed across collections so
#'   `clr` is `sum(ae) / auc` (returning `NA_real_` if `ae` is empty).
#'   Otherwise `ae` and `auc` must have the same length (scalars are not
#'   recycled and `ae` is not summed), and `ae / auc` is computed element-wise;
#'   an empty pair gives an empty result.
#'
#' @param ae The amount excreted in urine (as a numeric scalar or vector)
#' @param auc The area under the curve (as a numeric scalar or vector)
#' @returns The renal clearance as a number.  A zero or negative `auc` gives
#'   `NA`, as for [pk.calc.cl()]; a result of length one has the reason, "AUC
#'   is zero or negative", in its "exclude" attribute, which [pk.nca()]
#'   reports.
#' @details The units for the `ae` and `auc` should match such that `ae/auc` has
#'   units of volume/time.
#' @seealso [pk.calc.ae()], [pk.calc.fe()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.clr <- function(ae, auc) {
  if (length(auc) == 1L) {
    if (length(ae) == 0L) {
      return(NA_real_)
    }
    ae <- sum(ae)
  } else {
    args <- pknca_recycle(
      ae = ae,
      auc = auc,
      .scalar = character(),
      .message = paste(
        "ae and auc must be the same length unless auc has length 1."
      ),
      .class = "pknca_error_clr_length"
    )
    ae <- args$ae
    auc <- args$auc
  }
  ret <- ae / auc
  na_with_reason(
    ret,
    mask = !is.na(auc) & auc <= 0,
    reason = "AUC is zero or negative"
  )
}

pknca_concept(pk.calc.clr) <- "renal_clearance"
add.interval.col("clr.last",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUClast)",
                 formalsmap=list(auc=pknca_ref("auclast")),
                 depends="ae",
                 desc="Renal clearance, AUClast",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{last}} = \\frac{AE}{AUC_{\\text{last}}}$",
                 selection = list(secondary = TRUE))

add.interval.col("clr.int.inf.pred",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUCint,inf,pred)",
                 formalsmap=list(auc=pknca_ref("aucint.inf.pred")),
                 depends="ae",
                 desc="Renal clearance, AUCint,inf,pred",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{int,inf,pred}} = \\frac{AE}{AUC_{\\text{int,inf,pred}}}$",
                 selection = list(secondary = TRUE))

add.interval.col("clr.int.inf.obs",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUCint,inf,obs)",
                 formalsmap=list(auc=pknca_ref("aucint.inf.obs")),
                 depends="ae",
                 desc="Renal clearance, AUCint,inf,obs",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{int,inf,obs}} = \\frac{AE}{AUC_{\\text{int,inf,obs}}}$",
                 selection = list(secondary = TRUE))

add.interval.col("clr.int.all",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUCint,all)",
                 formalsmap=list(auc=pknca_ref("aucint.all")),
                 depends="ae",
                 desc="Renal clearance, AUCint,all",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{int,all}} = \\frac{AE}{AUC_{\\text{int,all}}}$",
                 selection = list(secondary = TRUE))

add.interval.col("clr.int.last",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUCint,last)",
                 formalsmap=list(auc=pknca_ref("aucint.last")),
                 depends="ae",
                 desc="Renal clearance, AUCint,last",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{int,last}} = \\frac{AE}{AUC_{\\text{int,last}}}$",
                 selection = list(secondary = TRUE))

add.interval.col("clr.all",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUCall)",
                 formalsmap=list(auc=pknca_ref("aucall")),
                 depends="ae",
                 desc="Renal clearance, AUCall",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{all}} = \\frac{AE}{AUC_{\\text{all}}}$",
                 selection = list(secondary = TRUE))

add.interval.col("clr.inf.obs", historical_names = "clr.obs",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUCinf,obs)",
                 formalsmap=list(auc=pknca_ref("aucinf.obs")),
                 depends="ae",
                 desc="Renal clearance, AUCinf,obs",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{obs}} = \\frac{AE}{AUC_{\\infty,\\text{obs}}}$",
                 tier = "common",
                 selection = list(secondary = TRUE))

add.interval.col("clr.inf.pred", historical_names = "clr.pred",
                 FUN="pk.calc.clr",
                 values=c(FALSE, TRUE),
                 unit_type="renal_clearance",
                 pretty_name="Renal clearance (based on AUCinf,pred)",
                 formalsmap=list(auc=pknca_ref("aucinf.pred")),
                 depends="ae",
                 desc="Renal clearance, AUCinf,pred",
                 pptestcd_cdisc="RENALCL",
                 pptest_cdisc="Renal CL",
                 formula="$CL_{R,\\text{pred}} = \\frac{AE}{AUC_{\\infty,\\text{pred}}}$",
                 selection = list(secondary = TRUE))


#' Calculate fraction excreted (typically in urine or feces)
#'
#' @details When `dose` has length 1, `ae` is summed across collections so `fe`
#'   is `sum(ae) / dose` (returning `NA_real_` if `ae` is empty).  Otherwise
#'   `ae` and `dose` must have the same length (scalars are not recycled and
#'   `ae` is not summed), and `ae / dose` is computed element-wise; an empty
#'   pair gives an empty result.  The units for `ae` and `dose` should be the
#'   same so that `ae / dose` is a unitless fraction.  When called through
#'   [pk.nca()], `dose` is the total dose in the interval (`totdose`, the sum
#'   of all doses in the interval).
#'
#' @param ae The amount excreted (as a numeric scalar or vector)
#' @param dose The dose (as a numeric scalar or vector)
#' @returns The fraction of dose excreted.  A missing or zero `dose` gives
#'   `NA`; a result of length one has the reason (`"Dose is missing"` or
#'   `"Dose is zero"`) in its `"exclude"` attribute, which [pk.nca()] reports.
#' @seealso [pk.calc.ae()], [pk.calc.clr()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.fe <- function(ae, dose) {
  if (length(dose) == 1L) {
    if (length(ae) == 0L) {
      return(NA_real_)
    }
    ae <- sum(ae)
  } else {
    args <- pknca_recycle(
      ae = ae,
      dose = dose,
      .scalar = character(),
      .message = paste(
        "ae and dose must be the same length unless dose has length 1."
      ),
      .class = "pknca_error_fe_length"
    )
    ae <- args$ae
    dose <- args$dose
  }
  pk.calc.dn(parameter = ae, dose = dose)
}

pknca_concept(pk.calc.fe) <- "excreted_fraction"
add.interval.col("fe",
                 FUN="pk.calc.fe",
                 unit_type="amount_dose",
                 pretty_name="Fraction excreted",
                 values=c(FALSE, TRUE),
                 formalsmap=list(dose="totdose"),
                 depends=c("ae", "totdose"),
                 desc="Fraction of dose excreted",
                 pptestcd_cdisc="FREXINT",
                 pptest_cdisc="Fract Excr from T1 to T2",
                 formula="$f_e = \\frac{AE}{Dose}$",
                 tier = "common")

#' Calculate the midpoint collection time of the last measurable excretion rate
#'
#' @param conc The concentration in the excreta (e.g., urine or feces)
#' @param volume The volume (or mass) of the sample
#' @param time The starting time of the collection interval
#' @param duration.conc The duration of the collection interval
#' @param check Should the concentration and time data be checked?
#' @return The midpoint collection time of the last measurable excretion rate,
#'   or NA/0 if not available.  `conc`, `volume`, `time`, and `duration.conc`
#'   must all be the same length (scalars are not recycled).
#' @family Urine/Excretion parameters
#' @export
pk.calc.ertlst <- function(conc, volume, time, duration.conc, check = TRUE) {
  args <- pknca_recycle(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    .scalar = character(),
    .message = paste(
      "conc, volume, time, and duration.conc must be the same length."
    ),
    .class = "pknca_error_ertlst_length"
  )
  conc <- args$conc
  volume <- args$volume
  time <- args$time
  duration.conc <- args$duration.conc

  # Generate messages about missing concentrations/volumes
  message_all <- urine_missing_messages(conc = conc, volume = volume)

  er <- conc * volume / duration.conc

  if (all(is.na(er))) {
    ret <- NA_real_
  } else if (all(er %in% c(0, NA))) {
    ret <- 0
  } else {
    midtime <- time + duration.conc / 2
    ret <- max(midtime[!is.na(er) & er != 0])
  }

  urine_rate_result(ret, conc = conc, volume = volume, message_all = message_all)
}

pknca_concept(pk.calc.ertlst) <- "excretion_rate"

# Add the column to the interval specification
add.interval.col("ertlst",
                 FUN="pk.calc.ertlst",
                 unit_type="time",
                 pretty_name="Tlast excretion rate",
                 desc="Midpoint time of last excr rate",
                 pptestcd_cdisc="ERTLST",
                 pptest_cdisc="Midpoint of Interval of Last Nonzero ER",
                 formula="$T_{\\text{last,ER}} = t_{\\text{mid},i: ER_i > 0, i = \\max}$")


#' Calculate the maximum excretion rate
#'
#' @param conc The concentration in the excreta (e.g., urine or feces)
#' @param volume The volume (or mass) of the sample
#' @param time The starting time of the collection interval
#' @param duration.conc The duration of the collection interval
#' @param check Should the concentration data be checked?
#' @return The maximum excretion rate, or NA if not available.  `conc`,
#'   `volume`, `time`, and `duration.conc` must all be the same length (scalars
#'   are not recycled).
#' @family Urine/Excretion parameters
#' @export
pk.calc.ermax <- function(conc, volume, time, duration.conc, check = TRUE) {
  args <- pknca_recycle(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    .scalar = character(),
    .message = paste(
      "conc, volume, time, and duration.conc must be the same length."
    ),
    .class = "pknca_error_ermax_length"
  )
  conc <- args$conc
  volume <- args$volume
  time <- args$time
  duration.conc <- args$duration.conc

  # Generate messages about missing concentrations/volumes
  message_all <- urine_missing_messages(conc = conc, volume = volume)

  if (length(conc) == 0L || all(is.na(conc))) {
    ret <- NA_real_
  } else {
    er <- conc * volume / duration.conc
    if (all(is.na(er))) {
      ret <- NA_real_
    } else {
      ret <- max(er, na.rm = TRUE)
    }
  }

  urine_rate_result(ret, conc = conc, volume = volume, message_all = message_all)
}

pknca_concept(pk.calc.ermax) <- "excretion_rate"

add.interval.col("ermax",
                 FUN="pk.calc.ermax",
                 unit_type="amount_time",
                 pretty_name="Maximum excretion rate",
                 desc="Maximum excretion rate",
                 pptestcd_cdisc="ERMAX",
                 pptest_cdisc="Max Excretion Rate",
                 formula="$ER_{\\max} = \\max_i \\left( \\frac{C_i V_i}{d_i} \\right)$")


#' Calculate the midpoint collection time of the maximum excretion rate
#'
#' @param conc The concentration in the excreta (e.g., urine or feces)
#' @param volume The volume (or mass) of the sample
#' @param time The starting time of the collection interval
#' @param duration.conc The duration of the collection interval
#' @inheritParams PKNCA.choose.option
#' @param check Should the concentration and time data be checked?
#' @param first.tmax If TRUE, return the first time of maximum excretion rate; otherwise, return the last
#' @return The midpoint collection time of the maximum excretion rate, or NA if
#'   not available.  `conc`, `volume`, `time`, and `duration.conc` must all be
#'   the same length (scalars are not recycled).
#' @family Urine/Excretion parameters
#' @export
pk.calc.ertmax <- function(conc, volume, time, duration.conc,
                           options = list(), check = TRUE,
                           first.tmax = NULL) {
  args <- pknca_recycle(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    .scalar = character(),
    .message = paste(
      "conc, volume, time, and duration.conc must be the same length."
    ),
    .class = "pknca_error_ertmax_length"
  )
  conc <- args$conc
  volume <- args$volume
  time <- args$time
  duration.conc <- args$duration.conc

  first.tmax <- PKNCA.choose.option(
    name = "first.tmax", value = first.tmax, options = options
  )

  # Generate messages about missing concentrations/volumes
  message_all <- urine_missing_messages(conc = conc, volume = volume)

  if (length(conc) == 0L || all(conc %in% c(NA, 0))) {
    ret <- NA_real_
  } else {
    er <- conc * volume / duration.conc
    ermax <- pk.calc.ermax(conc, volume, time, duration.conc, check = FALSE)
    midtime <- time + duration.conc / 2
    ret <- midtime[er %in% ermax]

    if (first.tmax) {
      ret <- ret[1]
    } else {
      ret <- ret[length(ret)]
    }
  }

  urine_rate_result(ret, conc = conc, volume = volume, message_all = message_all)
}

pknca_concept(pk.calc.ertmax) <- "excretion_rate"

add.interval.col("ertmax",
                 FUN="pk.calc.ertmax",
                 unit_type="time",
                 pretty_name="Tmax excretion rate",
                 desc="Midpoint time of max excr rate",
                 pptestcd_cdisc="ERTMAX",
                 pptest_cdisc="Midpoint of Interval of Maximum ER",
                 formula="$T_{\\max,ER} = t_{\\text{mid},i: ER_i = ER_{\\max}}$")


#' Calculate the excretion rate over the interval
#'
#' @details The excretion rate is the amount recovered during the interval
#'   divided by the duration of the interval, `ae/(end - start)`.  It uses the
#'   interval rather than the sum of the collection durations, so a gap between
#'   collections lowers the rate.  An interval ending at infinity has no
#'   duration to divide by and gives `NA`.
#'
#' @param ae The amount excreted during the interval (see [pk.calc.ae()])
#' @inheritParams assert_intervaltime_single
#' @returns The excretion rate during the interval.  `start` and `end` must
#'   each be numeric and of length 1 or the same length as `ae` (`ae` is not
#'   recycled); an empty `ae` with scalar or empty `start` and `end` gives an
#'   empty result.  An interval ending at infinity gives `NA`; a result of
#'   length one has the reason in its `"exclude"` attribute, which [pk.nca()]
#'   reports.
#' @seealso [pk.calc.ae()], [pk.calc.ermax()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.erint <- function(ae, start, end) {
  abort_check(
    checkmate::check_numeric(start, any.missing = TRUE),
    .var.name = "start",
    class = "pknca_error_interval_start_invalid"
  )
  abort_check(
    checkmate::check_numeric(end, any.missing = TRUE),
    .var.name = "end",
    class = "pknca_error_interval_end_invalid"
  )
  args <- pknca_recycle(
    ae = ae,
    start = start,
    end = end,
    .scalar = c("start", "end"),
    .message = paste(
      "start and end must each be length 1 or the same length as ae."
    ),
    .class = "pknca_error_erint_length"
  )
  ret <- args$ae / (args$end - args$start)
  na_with_reason(
    ret,
    mask = is.infinite(args$end),
    reason = "Excretion rate is not defined for an interval ending at infinity"
  )
}

pknca_concept(pk.calc.erint) <- "excretion_rate"

add.interval.col("erint",
                 FUN="pk.calc.erint",
                 unit_type="amount_time",
                 pretty_name="Excretion rate",
                 desc="Excretion rate from T1 to T2",
                 depends="ae",
                 pptestcd_cdisc="ERINT",
                 pptest_cdisc="Excret Rate from T1 to T2",
                 formula="$ER_{T_1 \\rightarrow T_2} = \\frac{A_e}{T_2 - T_1}$",
                 formula_note="Amount recovered during the interval divided by the interval duration")

#' Calculate the last measurable excretion rate
#'
#' @details Collections are ordered by their midpoint time, matching
#'   [pk.calc.ertlst()], which gives the midpoint time of this same collection.
#'   When no collection has a positive excretion rate, the result is 0.
#'
#' @inheritParams pk.calc.ermax
#' @returns The last measurable (positive) excretion rate, or `NA` if not
#'   available.  `conc`, `volume`, `time`, and `duration.conc` must all be the
#'   same length (scalars are not recycled).
#' @seealso [pk.calc.ertlst()], [pk.calc.ermax()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.erlst <- function(conc, volume, time, duration.conc, check = TRUE) {
  args <- pknca_recycle(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    .scalar = character(),
    .message = paste(
      "conc, volume, time, and duration.conc must be the same length."
    ),
    .class = "pknca_error_erlst_length"
  )
  conc <- args$conc
  volume <- args$volume
  time <- args$time
  duration.conc <- args$duration.conc

  # Generate messages about missing concentrations/volumes
  message_all <- urine_missing_messages(conc = conc, volume = volume)

  er <- conc * volume / duration.conc

  if (length(er) == 0L || all(is.na(er))) {
    ret <- NA_real_
  } else {
    mask_measurable <- !is.na(er) & er != 0
    if (!any(mask_measurable)) {
      ret <- 0
    } else {
      midtime <- time + duration.conc / 2
      ret <- er[mask_measurable][which.max(midtime[mask_measurable])]
    }
  }

  urine_rate_result(ret, conc = conc, volume = volume, message_all = message_all)
}

pknca_concept(pk.calc.erlst) <- "excretion_rate"

add.interval.col("erlst",
                 FUN="pk.calc.erlst",
                 unit_type="amount_time",
                 pretty_name="Last measurable excretion rate",
                 desc="Last measurable excretion rate",
                 pptestcd_cdisc="ERLST",
                 pptest_cdisc="Last Meas Excretion Rate",
                 formula="$ER_{\\text{last}} = \\frac{C_l V_l}{d_l}$",
                 formula_note="The last collection with a nonzero excretion rate, ordered by collection midpoint")

PKNCA.set.summary(
  name = c("volpk", "ae", "clr.last", "clr.int.inf.pred", "clr.int.inf.obs", "clr.int.all", "clr.int.last", "clr.all", "clr.inf.obs", "clr.inf.pred", "fe", "ermax", "erint", "erlst"),
  description = "geometric mean and geometric coefficient of variation",
  point = business.geomean,
  spread = business.geocv
)

PKNCA.set.summary(
  name = c("ertlst", "ertmax"),
  description = "median and range",
  point = business.median,
  spread = business.range
)


# Helper to generate missing-data checking messages for paired vectors
#
# This function accepts two columns/vectors (for example, concentrations
# and volumes). It computes missingness internally and produces a character
# vector of human-readable messages describing the missingness that matches
# the style used in the package (used previously in `pk.calc.ae`).
generate_missing_messages <- function(a, b,
                                      name_a = deparse(substitute(a)),
                                      name_b = deparse(substitute(b))) {
  force(name_a)
  force(name_b)
  args <- pknca_recycle(
    a = a,
    b = b,
    .scalar = character(),
    .message = "a and b must be the same length.",
    .class = "pknca_error_urine_length"
  )
  mask_a <- is.na(args$a)
  mask_b <- is.na(args$b)

  mask_both <- mask_a & mask_b
  mask_a_only <- mask_a & !mask_both
  mask_b_only <- mask_b & !mask_both

  msg_both <- msg_a <- msg_b <- NA_character_
  n <- length(mask_a)

  if (all(mask_both)) {
    msg_both <- sprintf("All %s and %s are missing", name_a, name_b)
  } else if (any(mask_both)) {
    msg_both <- sprintf("%g of %g %s and %s are missing", sum(mask_both), n, name_a, name_b)
  }

  if (all(mask_a_only)) {
    msg_a <- sprintf("All %s are missing", name_a)
  } else if (any(mask_a_only)) {
    msg_a <- sprintf("%g of %g %s are missing", sum(mask_a_only), n, name_a)
  }

  if (all(mask_b_only)) {
    msg_b <- sprintf("All %s are missing", name_b)
  } else if (any(mask_b_only)) {
    msg_b <- sprintf("%g of %g %s are missing", sum(mask_b_only), n, name_b)
  }

  # Return non-NA messages
  stats::na.omit(c(msg_both, msg_a, msg_b))
}

# Whether a collection has a volume but no concentration, so that its amount
# is unknown
urine_collection_amount_missing <- function(conc, volume) {
  args <- pknca_recycle(
    conc = conc,
    volume = volume,
    .scalar = character(),
    .message = "conc and volume must be the same length.",
    .class = "pknca_error_urine_length"
  )
  any(is.na(args$conc) & !is.na(args$volume))
}

# The missing-data messages of a collection's concentrations and volumes (see
# generate_missing_messages()), with one more when a collection has a volume
# but its concentration is missing:  the amount in that collection is
# unknown, and this reason says so
urine_missing_messages <- function(conc, volume) {
  args <- pknca_recycle(
    conc = conc,
    volume = volume,
    .scalar = character(),
    .message = "conc and volume must be the same length.",
    .class = "pknca_error_urine_length"
  )
  ret <- generate_missing_messages(
    args$conc, args$volume,
    name_a = "concentrations", name_b = "volumes"
  )
  if (urine_collection_amount_missing(conc = args$conc, volume = args$volume)) {
    ret <- c(
      ret,
      paste(
        "At least one concentration associated with a collection volume was",
        "missing"
      )
    )
  }
  ret
}

# The result of an excretion rate (ertlst, ermax, ertmax, erlst) with the
# reasons from urine_missing_messages():  a collection with a volume and no
# concentration has an unknown amount, so the rate of the interval is unknown
# too, as the amount excreted is
urine_rate_result <- function(ret, conc, volume, message_all) {
  if (urine_collection_amount_missing(conc = conc, volume = volume)) {
    ret <- NA_real_
  }
  if (length(message_all) != 0) {
    ret <- structure(ret, exclude = paste(message_all, collapse = "; "))
  }
  ret
}
