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
#' @param check Run [assert_conc()]?
#' @return The amount excreted during the interval
#' @details The units for the concentration and volume should match such that
#'   `sum(conc*volume)` has units of mass or moles.
#' @seealso [pk.calc.clr()], [pk.calc.fe()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.ae <- function(conc, volume, check=TRUE) {
  abort_check(
    checkmate::check_flag(check),
    .var.name = "check",
    class = "pknca_error_check_invalid"
  )
  if (check) {
    assert_conc(conc = conc)
  }
  # Generate combined missing-data messages for conc/volume using helper
  message_all <- urine_missing_messages(conc = conc, volume = volume)

  ret <-
    if (length(conc) == 0 || length(volume) == 0) {
      NA_real_
    } else {
      sum(conc * volume)
    }
  if (length(message_all) != 0) {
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
#' @details clr is `sum(ae)/auc`.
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
  if (length(ae) == 0) {
    return(NA_real_)
  }
  ret <- sum(ae)/auc
  na_with_reason(ret, mask = !is.na(auc) & auc <= 0, reason = "AUC is zero or negative")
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
#' @details `fe` is `sum(ae) / dose`.  The units for `ae` and `dose` should be
#'   the same so that `ae / dose` is a unitless fraction.  When called through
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
  if (length(ae) == 0) {
    return(NA_real_)
  }
  pk.calc.dn(parameter = sum(ae), dose = dose)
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
#' When no collection has a usable excretion rate (for example, zero rows or
#' all volumes or durations missing or zero), `NA_real_` is returned with the
#' cause in its `"exclude"` attribute.  When all usable collections have
#' concentration zero (BLQ), `NA_real_` is returned with `"No concentration is
#' above zero"`, matching [pk.calc.tlast()].
#'
#' @param conc The concentration in the excreta (e.g., urine or feces)
#' @param volume The volume (or mass) of the sample
#' @param time The starting time of the collection interval
#' @param duration.conc The duration of the collection interval
#' @param check Run [assert_conc_time()]?
#' @return The midpoint collection time of the last measurable excretion rate,
#'   or `NA_real_` with the reason in its `"exclude"` attribute when not
#'   available
#' @family Urine/Excretion parameters
#' @export
pk.calc.ertlst <- function(conc, volume, time, duration.conc, check = TRUE) {
  rates <- urine_excretion_rate(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    check = check
  )
  message_all <- rates$message_all
  if (!any(rates$usable)) {
    ret <- NA_real_
  } else if (!any(rates$er[rates$usable] > 0)) {
    ret <- NA_real_
    message_all <- c(message_all, "No concentration is above zero")
  } else {
    mask_pos <- rates$usable & rates$er > 0
    ret <- max(rates$midtime[mask_pos])
  }

  urine_rate_result(
    ret,
    conc = conc,
    volume = volume,
    message_all = message_all
  )
}

pknca_concept(pk.calc.ertlst) <- "last_time"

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
#' When no collection has a usable excretion rate (for example, zero rows or
#' all volumes or durations missing or zero), `NA_real_` is returned with the
#' cause in its `"exclude"` attribute.  When usable collections have all
#' concentrations zero (BLQ), `0` is returned, matching [pk.calc.cmax()].
#'
#' @param conc The concentration in the excreta (e.g., urine or feces)
#' @param volume The volume (or mass) of the sample
#' @param time The starting time of the collection interval
#' @param duration.conc The duration of the collection interval
#' @param check Run [assert_conc_time()]?
#' @return The maximum excretion rate, or `NA_real_` with the reason in its
#'   `"exclude"` attribute when not available
#' @family Urine/Excretion parameters
#' @export
pk.calc.ermax <- function(conc, volume, time, duration.conc, check = TRUE) {
  rates <- urine_excretion_rate(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    check = check
  )
  if (!any(rates$usable)) {
    ret <- NA_real_
  } else {
    ret <- max(rates$er[rates$usable])
  }

  urine_rate_result(
    ret,
    conc = conc,
    volume = volume,
    message_all = rates$message_all
  )
}

pknca_concept(pk.calc.ermax) <- "peak_excretion_rate"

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
#' When no collection has a usable excretion rate (for example, zero rows or
#' all volumes or durations missing or zero), `NA_real_` is returned with the
#' cause in its `"exclude"` attribute.  When all usable collections have
#' concentration zero (BLQ), `NA_real_` is returned with `"No concentration is
#' above zero"`, matching [pk.calc.tmax()].
#'
#' @param conc The concentration in the excreta (e.g., urine or feces)
#' @param volume The volume (or mass) of the sample
#' @param time The starting time of the collection interval
#' @param duration.conc The duration of the collection interval
#' @inheritParams PKNCA.choose.option
#' @param check Run [assert_conc_time()]?
#' @param first.tmax If TRUE, return the first time of maximum excretion rate;
#'   otherwise, return the last
#' @return The midpoint collection time of the maximum excretion rate, or
#'   `NA_real_` with the reason in its `"exclude"` attribute when not available
#' @family Urine/Excretion parameters
#' @export
pk.calc.ertmax <- function(conc, volume, time, duration.conc, options = list(),
                           check = TRUE, first.tmax = NULL) {
  first.tmax <- PKNCA.choose.option(
    name = "first.tmax",
    value = first.tmax,
    options = options
  )
  rates <- urine_excretion_rate(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    check = check
  )
  message_all <- rates$message_all
  if (!any(rates$usable)) {
    ret <- NA_real_
  } else if (!any(rates$er[rates$usable] > 0)) {
    ret <- NA_real_
    message_all <- c(message_all, "No concentration is above zero")
  } else {
    ermax <- max(rates$er[rates$usable])
    mask_max <- rates$usable & rates$er == ermax
    ret <- rates$midtime[mask_max]
    ret <- if (first.tmax) ret[1] else ret[length(ret)]
  }

  urine_rate_result(
    ret,
    conc = conc,
    volume = volume,
    message_all = message_all
  )
}

pknca_concept(pk.calc.ertmax) <- "peak_time"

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
#' @returns The excretion rate during the interval
#' @seealso [pk.calc.ae()], [pk.calc.ermax()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.erint <- function(ae, start, end) {
  if (length(ae) == 0 || length(start) == 0 || length(end) == 0) {
    return(NA_real_)
  }
  abort_check(
    checkmate::check_number(start, na.ok = TRUE, finite = FALSE),
    .var.name = "start",
    class = "pknca_error_interval_start_invalid"
  )
  abort_check(
    checkmate::check_number(end, na.ok = TRUE, finite = FALSE),
    .var.name = "end",
    class = "pknca_error_interval_end_invalid"
  )
  if (is.infinite(end)) {
    return(
      structure(
        NA_real_,
        exclude = "Excretion rate is not defined for an interval ending at infinity"
      )
    )
  }
  ae / (end - start)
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
#'   When no collection has a usable excretion rate (for example, zero rows or
#'   all volumes or durations missing or zero), `NA_real_` is returned with the
#'   cause in its `"exclude"` attribute.  When usable collections have all
#'   concentrations zero (BLQ), `0` is returned, matching [pk.calc.clast.obs()].
#'
#' @inheritParams pk.calc.ermax
#' @returns The last measurable (positive) excretion rate, or `NA_real_` with
#'   the reason in its `"exclude"` attribute when not available
#' @seealso [pk.calc.ertlst()], [pk.calc.ermax()]
#' @family Urine/Excretion parameters
#' @export
pk.calc.erlst <- function(conc, volume, time, duration.conc, check = TRUE) {
  rates <- urine_excretion_rate(
    conc = conc,
    volume = volume,
    time = time,
    duration.conc = duration.conc,
    check = check
  )
  if (!any(rates$usable)) {
    ret <- NA_real_
  } else {
    mask_pos <- rates$usable & rates$er > 0
    if (!any(mask_pos)) {
      ret <- 0
    } else {
      ret <- rates$er[mask_pos][which.max(rates$midtime[mask_pos])]
    }
  }

  urine_rate_result(
    ret,
    conc = conc,
    volume = volume,
    message_all = rates$message_all
  )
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
  if (length(a) == 0L || length(b) == 0L) {
    return(sprintf("All %s and %s are missing", name_a, name_b))
  }

  mask_a <- is.na(a)
  mask_b <- is.na(b)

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
  any(is.na(conc) & !is.na(volume))
}

# The missing-data messages of a collection's concentrations and volumes (see
# generate_missing_messages()), with one more when a collection has a volume
# but its concentration is missing:  the amount in that collection is
# unknown, and this reason says so
urine_missing_messages <- function(conc, volume) {
  ret <- generate_missing_messages(conc, volume, name_a = "concentrations", name_b = "volumes")
  if (urine_collection_amount_missing(conc = conc, volume = volume)) {
    ret <- c(ret, "At least one concentration associated with a collection volume was missing")
  }
  ret
}

# Name the cause when no collection yields a usable excretion rate and no
# collection has a volume with a missing concentration (which
# urine_missing_messages() already reports).  Returns NULL when all volumes are
# missing, because urine_missing_messages() already states that cause.
urine_unusable_rate_reason <- function(volume, duration.conc, has_cv) {
  if (!any(has_cv)) {
    if (all(is.na(volume))) {
      NULL
    } else if (all(!is.na(volume) & volume == 0)) {
      "All volumes are zero"
    } else {
      "No volume is above zero"
    }
  } else {
    dur_missing <- is.na(duration.conc) & has_cv
    if (all(dur_missing[has_cv])) {
      if (all(is.na(duration.conc))) {
        "All collection durations are missing"
      } else {
        "Collection duration is missing for all collections with volume"
      }
    } else if (all(!is.na(duration.conc) & duration.conc == 0)) {
      "All collection durations are zero"
    } else {
      "No collection duration is above zero"
    }
  }
}

# Compute usable excretion rates for urine/fecal collections and collect any
# exclusion messages.  A collection yields a usable excretion rate when its
# concentration is not missing, its volume is positive, and its collection
# duration is positive.  When no collection yields a usable rate, `usable` is
# all FALSE and `message_all` names the cause.
urine_excretion_rate <- function(conc, volume, time, duration.conc,
                                 check = TRUE, call = rlang::caller_env()) {
  abort_check(
    checkmate::check_flag(check),
    .var.name = "check",
    class = "pknca_error_check_invalid",
    call = call
  )
  if (check) {
    assert_conc_time(conc = conc, time = time)
  }
  message_all <- urine_missing_messages(conc = conc, volume = volume)
  if (length(conc) == 0L || length(volume) == 0L ||
      length(time) == 0L || length(duration.conc) == 0L) {
    if (length(message_all) == 0L) {
      message_all <-
        if (length(duration.conc) == 0L) {
          "All collection durations are missing"
        } else {
          "No time data in the interval"
        }
    }
    return(list(
      er = numeric(0),
      usable = logical(0),
      midtime = numeric(0),
      message_all = message_all
    ))
  }

  if (urine_collection_amount_missing(conc = conc, volume = volume)) {
    n <- length(conc)
    return(list(
      er = rep(NA_real_, n),
      usable = rep(FALSE, n),
      midtime = time + duration.conc / 2,
      message_all = message_all
    ))
  }

  has_cv <- !is.na(conc) & !is.na(volume) & volume > 0
  usable <- has_cv & !is.na(duration.conc) & duration.conc > 0
  er <- rep(NA_real_, length(usable))
  er[usable] <- (conc * volume / duration.conc)[usable]
  midtime <- time + duration.conc / 2

  if (!any(usable)) {
    reason <- urine_unusable_rate_reason(
      volume = volume,
      duration.conc = duration.conc,
      has_cv = has_cv
    )
    if (!is.null(reason)) {
      message_all <- c(message_all, reason)
    }
  }

  list(
    er = er,
    usable = usable,
    midtime = midtime,
    message_all = message_all
  )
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
