#' Generate a PKNCAresults object
#'
#' This function should not be run directly.  The object is created for
#' summarization.
#'
#' @param result a data frame with NCA calculation results and groups. Each row
#'   is one interval and each column is a group name or the name of an NCA
#'   parameter.
#' @param data The PKNCAdata used to generate the result
#' @param exclude (optional) The name of a column with concentrations to exclude
#'   from calculations and summarization.  If given, the column should have
#'   values of `NA` or `""` for concentrations to include and non-empty text for
#'   concentrations to exclude.
#' @param user_options Optional named list of per-analysis options supplied to
#'   [PKNCAdata()], stored separately from `data$options` so
#'   [summary.PKNCAresults()] can merge them over the current
#'   [PKNCA.options()].
#' @returns A PKNCAresults object with each of the above within.
#' @family PKNCA objects
#' @export
PKNCAresults <- function(result, data, exclude = NULL, user_options = NULL) {
  checkmate::assert_list(
    user_options,
    names = if (length(user_options) > 0L) "named" else NULL,
    null.ok = TRUE
  )
  secondary_links <- attr(result, "secondary_links", exact = TRUE)
  if (!is.null(secondary_links)) {
    attr(result, "secondary_links") <- NULL
  }
  if (
    is.data.frame(result) &&
    nrow(result) == 0L &&
    !("PPTESTCD" %in% names(result)) &&
    inherits(data, "PKNCAdata")
  ) {
    result <- pk_nca_empty_result(data)
  }
  # Add all the parts into the object
  ret <- list(result=result,
              data=data)
  ret <- setExcludeColumn(ret, exclude = exclude, dataname = "result")
  if (length(secondary_links) > 0) {
    ret$secondary_links <- secondary_links
  }
  if (length(user_options) > 0L) {
    ret$user_options <- user_options
  }
  class(ret) <- c("PKNCAresults", class(ret))
  if (inherits(data, "PKNCAdata") && !is.null(as_PKNCAconc(data)$bootstrap)) {
    # The replicates of a sparse bootstrap (see sparse_bootstrap())
    class(ret) <- c("PKNCAresults_sparse_bootstrap", class(ret))
  }
  # Unit conversion is the last step so that it is the same step that a user
  # reruns with other units on an existing PKNCAresults object
  addProvenance(pknca_unit_conversion(ret))
}

#' Extract the parameter results from a PKNCAresults and return them as a
#' data.frame.
#'
#' @param x The object to extract results from
#' @param ... Ignored (for compatibility with generic [as.data.frame()])
#' @param out_format Should the output be 'long' (default), 'wide', or 'cdisc'?
#'
#'   When 'wide', the output has one row per group and interval, with one
#'   column per parameter (named `"<parameter> (<unit>)"` when units are
#'   present).  With `filter_excluded = FALSE`, excluded parameter values stay
#'   in their columns and the exclude column (named `"exclude"` unless a
#'   grouping column took that name) describes the row: `NA` when nothing is
#'   excluded, otherwise each distinct reason listed after the comma-separated
#'   PKNCA parameter names without units to which it applies, in result order
#'   and separated by `"; "` (for example
#'   `"cmax, tmax: reason; half.life: other reason"`).  Because [exclude()]
#'   joins multiple reasons with `"; "`, a single reason containing `"; "` is
#'   split and listed as separate reasons.  With `filter_excluded = TRUE`,
#'   excluded parameter rows are removed before widening and the exclude column
#'   is `NA`.
#'
#'   When 'cdisc', the original PKNCA parameter name is kept in a new
#'   `pknca_parameter` column (lowercase so it cannot be mistaken for an SDTM
#'   PP variable; drop it before submission), the PPTESTCD column is
#'   translated to CDISC standard codes, and a PPTEST column with the CDISC
#'   test name is added.  The translation is many-to-one -- several PKNCA
#'   parameters can resolve to the same PPTESTCD (every AUCint variant to
#'   "AUCINT", for example) -- so `pknca_parameter` is the only column that
#'   still identifies which PKNCA calculation produced a row.
#'   Route-dependent parameters (e.g. CL, VZ, MRT) are resolved per result row
#'   from the last included dose at or before the interval start, or with none,
#'   the first dose in the interval (the group's included doses when doses have
#'   no time).
#'
#'   Each row also gets its time point reference, as SDTMIG 3.4 defines it:
#'   PPSTINT and PPENINT give the interval start and end as ISO 8601
#'   durations relative to the reference named in PPTPTREF, and PPRFTDTC gives
#'   that reference's date-time.  The reference is the dose that starts the
#'   interval:  the last included dose at or before the interval start for
#'   that subject and group (PPTPTREF `"LAST DOSE PRIOR TO INTERVAL"`), so a
#'   steady-state dosing interval reads `"PT0H"` to `"PT24H"`.  A subject (or
#'   group) without an included dose uses its first concentration instead
#'   (PPTPTREF `"FIRST OBSERVATION"`), as the date-time references of
#'   [PKNCAdata()] do.  The durations are in the preferred time unit
#'   (`timeu_pref`) when it is given; PPENINT is `NA` for an interval to
#'   infinity, and PPSTINT, PPENINT, and PPTPTREF are `NA` when the subject
#'   has doses but none at or before the interval start.  PPRFTDTC is only
#'   given when the concentration and dose times were date-times (see
#'   [PKNCAdata()]), and it can differ between the intervals of one subject.
#'
#'   PPGRPID, the record group identifier, is built from the grouping columns
#'   named in `grpid_cols` and the number of the row's interval, as
#'   `"<prefix1><value1>.<prefix2><value2>.I<nn>"` (for example `"A.P1.I01"`,
#'   `"P2.I01"`, or just `"I01"` without `grpid_cols`).  Within each
#'   combination of the subject, the analyte, and the `grpid_cols` columns, the
#'   intervals are numbered from 1 by start and then end; the rows of one
#'   interval (one per parameter) share the number.  Other grouping columns
#'   (a treatment or a matrix, for example) do not enter PPGRPID:  they stay
#'   as their own output columns, and intervals with the same window in
#'   different values of them share a number.  The number is written with at
#'   least two digits, and with as many as the largest interval number needs,
#'   so that the text sorts in time order.  The numbers, the width, and the
#'   checks of the values use every row of the results, so `filter_requested`
#'   and `filter_excluded` never renumber an interval or hide a bad value;
#'   an interval with no rows in the results has no number.  The grouping
#'   columns also remain in the output.
#' @param filter_requested Only return rows with parameters that were
#'   specifically requested?
#' @param filter_excluded Should excluded values be removed?
#' @param grpid_cols For `out_format = "cdisc"`, the grouping columns that
#'   prefix the interval number in PPGRPID:  a named character vector of
#'   grouping columns of the [PKNCAconc()] object, in prefix order, other than
#'   the subject and the analyte.  Each name is a column, and each value is the
#'   text written before that column's value, such as
#'   `c(Part = "", Period = "P")`.  The text before a value and the values may
#'   not contain `"."`, and a value may not be empty, and distinct values of a
#'   column may not give the same text.  `NULL` (the default) uses the
#'   `grpid_cols` of the [PKNCAdata()] object, and `character()` gives an
#'   interval-only identifier regardless of that default.
#' @param grpid_numeric For `out_format = "cdisc"`, the names of columns in
#'   `grpid_cols` whose values are whole numbers of at least 1 (such as the
#'   period), which are written as that number, so `"01"` becomes `1`.  A value
#'   that is not a finite whole number of at least 1 is an error.  `NULL` (the
#'   default) uses the `grpid_numeric` of the [PKNCAdata()] object for the
#'   columns of `grpid_cols` that it names, and `character()` means no
#'   columns regardless of that default.
#' @param out.format Deprecated in favor of `out_format`
#' @returns A data.frame (or usually a tibble) of results
#' @export
as.data.frame.PKNCAresults <- function(x, ..., out_format = c('long', 'wide', 'cdisc'), filter_requested = FALSE, filter_excluded = FALSE, grpid_cols = NULL, grpid_numeric = NULL, out.format = deprecated()) {
  if (!filter_excluded) {
    ret <- x$result
  } else {
    ret <- summarize_PKNCAresults_clean_exclude(x)
    ret <- ret[is.na(ret[[x$columns$exclude]]), ]
  }
  # nocov start
  if (lifecycle::is_present(out.format)) {
    lifecycle::deprecate_warn(
      when = "0.11.0",
      what = "PKNCA::as.data.frame.PKNCAresults(out.format = )",
      with = "PKNCA::as.data.frame.PKNCAresults(out_format = )"
    )
    out_format <- out.format
  }
  # nocov end
  out_format <- match.arg(out_format)

  if (filter_requested) {
    intervals_aug <- intervals_with_normalized(x)
    param_cols <- intersect(
      union(
        setdiff(names(get.interval.cols()), c("start", "end")),
        names(x$normalized_parameters)
      ),
      names(intervals_aug)
    )
    intervals_long <-
      tidyr::pivot_longer(
        intervals_aug,
        cols = dplyr::all_of(param_cols),
        names_to = "PPTESTCD",
        values_to = "keep_interval"
      )
    intervals_long_filtered <- intervals_long[intervals_long$keep_interval, , drop = FALSE]
    intervals_long_filtered$keep_interval <- NULL
    ret <-
      join_unify_factor_keys(
        ret, intervals_long_filtered,
        by = intersect(names(ret), names(intervals_long_filtered)),
        join_fun = dplyr::inner_join
      )
  }

  if (out_format %in% 'cdisc') {
    ret <- pknca_cdisc_translate(ret, x, grpid_cols = grpid_cols, grpid_numeric = grpid_numeric)
  } else if (out_format %in% 'wide') {
    param_names <- ret$PPTESTCD
    if ("PPSTRESU" %in% names(ret)) {
      # Use standardized results
      ret$PPTESTCD <- sprintf("%s (%s)", ret$PPTESTCD, ret$PPSTRESU)
      ret$PPORRES <- ret$PPSTRES
    } else if ("PPORRESU" %in% names(ret)) {
      # Use original results
      ret$PPTESTCD <- sprintf("%s (%s)", ret$PPTESTCD, ret$PPORRESU)
    }
    # Since we moved the results into PPTESTCD and PPORRES regardless of what
    # they really are in the source data, remove the extra units and unit
    # conversion columns to allow spread to work.  The reference group of a
    # secondary result (a `<group column>_ref` twin) describes that one
    # parameter, so keeping it would split its interval's row in two.
    ref_group_cols <- secondary_ref_group_col_names(ret)
    ret <-
      ret[
        ,
        setdiff(
          names(ret),
          c("PPSTRES", "PPSTRESU", "PPORRESU", "PPANMETH", ref_group_cols)
        ),
        drop = FALSE
      ]
    exclude_col <- x$columns$exclude
    if (
      !is.null(exclude_col) &&
      exclude_col %in% names(ret) &&
      nrow(ret) > 0L
    ) {
      ret[[exclude_col]] <- wide_collapse_exclude_col(
        data = ret,
        param_names = param_names,
        exclude_col = exclude_col
      )
    }
    ret <- tidyr::spread(ret, key="PPTESTCD", value="PPORRES")
  }
  ret
}

# Collapse per-parameter exclusions into one description per wide row so that
# the exclude column does not split an interval across rows in tidyr::spread().
# Returns a character vector aligned with `data` where every row of the same
# group and interval carries the same collapsed summary.
wide_collapse_exclude_col <- function(data, param_names, exclude_col) {
  excludes <- normalize_exclude(as.character(data[[exclude_col]]))
  if (all(is.na(excludes))) {
    return(rep(NA_character_, nrow(data)))
  }
  id_cols <- setdiff(names(data), c("PPTESTCD", "PPORRES", exclude_col))
  group_rows <-
    if (length(id_cols) == 0L) {
      list(seq_len(nrow(data)))
    } else {
      dplyr::group_rows(dplyr::grouped_df(data, id_cols))
    }
  collapsed <- rep(NA_character_, nrow(data))
  for (rows in group_rows) {
    collapsed[rows] <- collapse_wide_exclude(
      params = param_names[rows],
      excludes = excludes[rows]
    )
  }
  collapsed
}

# Format the exclusion reasons of one group and interval as a single string:
# NA when nothing is excluded, otherwise each distinct reason (split on "; ",
# the separator used by exclude() and combine_exclude_reasons()) listed once
# after the comma-separated PKNCA parameter names it applies to, in result
# order.
collapse_wide_exclude <- function(params, excludes) {
  excludes <- normalize_exclude(as.character(excludes))
  keep <- !is.na(excludes)
  if (!any(keep)) {
    return(NA_character_)
  }
  split_reasons <- strsplit(excludes[keep], split = "; ", fixed = TRUE)
  kept_params <- as.character(params[keep])
  reason_list <- unlist(split_reasons, use.names = FALSE)
  param_list <- rep(kept_params, lengths(split_reasons))
  non_empty <- nzchar(reason_list)
  reason_list <- reason_list[non_empty]
  param_list <- param_list[non_empty]
  if (length(reason_list) == 0L) {
    return(NA_character_)
  }
  distinct_reasons <- unique(reason_list)
  parts <- character(length(distinct_reasons))
  for (i in seq_along(distinct_reasons)) {
    reason_params <- unique(param_list[reason_list == distinct_reasons[i]])
    parts[i] <- sprintf(
      "%s: %s",
      paste(reason_params, collapse = ", "),
      distinct_reasons[i]
    )
  }
  paste(parts, collapse = "; ")
}

# Translate PPTESTCD to CDISC standard codes and add PPTEST column
#
# Also adds a `pknca_parameter` column carrying the original PKNCA interval
# column name (the CDISC translation is many-to-one -- several PKNCA
# parameters can resolve to the same PPTESTCD, e.g. every AUCint variant to
# "AUCINT" -- so this is the only column that still identifies which PKNCA
# calculation produced a row), and the time point reference columns of each
# row (see pknca_cdisc_add_interval_reference()) and PPGRPID (see
# pknca_cdisc_add_grpid()).
#
# `pknca_parameter` is lowercase and snake_case specifically so it cannot be
# mistaken for an SDTM PP variable (which are always uppercase); it is a
# PKNCA-internal column, not part of the CDISC standard, and downstream
# datasets built from this output should drop it before submission.
#
# @param ret The long-format result data.frame
# @param x The PKNCAresults object (for accessing dose/route data)
# @param grpid_cols,grpid_numeric See pknca_cdisc_add_grpid()
# @returns The data.frame with `pknca_parameter` added, PPTESTCD translated,
#   PPTEST added, the time point reference columns, and PPGRPID
# @keywords Internal
# @noRd
pknca_cdisc_translate <- function(ret, x, grpid_cols = NULL, grpid_numeric = NULL) {
  all_intervals <- get.interval.cols()
  # Determine route for each result row
  route_per_row <- pknca_cdisc_get_route(ret, x)
  # A PKNCAconc is entirely sparse or entirely dense, and a parameter with a
  # sparse estimator used it throughout a sparse analysis, so sparseness is
  # settled once for the whole result
  sparse <- is_sparse_pk(x)
  # Build CDISC PPTESTCD and PPTEST for each row
  pknca_parameter <- ret$PPTESTCD
  cdisc_pptestcd <- character(nrow(ret))
  cdisc_pptest <- character(nrow(ret))
  for (i in seq_len(nrow(ret))) {
    pknca_name <- ret$PPTESTCD[i]
    col_def <- all_intervals[[pknca_name]]
    if (is.null(col_def) || is.null(col_def$pptestcd_cdisc)) {
      # No mapping available, keep original
      cdisc_pptestcd[i] <- pknca_name
      cdisc_pptest[i] <- if (!is.null(col_def$desc)) col_def$desc else ""
      next
    }
    route <- route_per_row[i]
    cdisc_pptestcd[i] <- resolve_cdisc_value(col_def$pptestcd_cdisc, route, sparse = sparse)
    cdisc_pptest[i] <- resolve_cdisc_value(col_def$pptest_cdisc, route, sparse = sparse)
  }
  ret$PPTESTCD <- cdisc_pptestcd
  # Insert pknca_parameter before PPTESTCD and PPTEST after it
  pptestcd_pos <- which(names(ret) == "PPTESTCD")
  if (length(pptestcd_pos) == 1) {
    before <- ret[, seq_len(pptestcd_pos - 1), drop = FALSE]
    after <- ret[, seq(pptestcd_pos + 1, ncol(ret)), drop = FALSE]
    ret <- cbind(before, pknca_parameter = pknca_parameter, ret[, "PPTESTCD", drop = FALSE], PPTEST = cdisc_pptest, after)
  } else {
    # ret$PPTESTCD <- cdisc_pptestcd above guarantees PPTESTCD is present
    # and PKNCAresults tables have unique column names, so length is 1.
    ret$pknca_parameter <- pknca_parameter # nocov
    ret$PPTEST <- cdisc_pptest # nocov
  }
  ret <- pknca_cdisc_add_interval_reference(ret, x)
  ret <- pknca_cdisc_add_grpid(ret, x, grpid_cols = grpid_cols, grpid_numeric = grpid_numeric)
  # Unbound results are marked as a category (PPCAT); total results and output
  # without frac_unbound get no PPCAT column
  if ("frac_unbound" %in% names(ret)) {
    ret$PPCAT <-
      if (nrow(ret) == 0L) {
        character(0)
      } else {
        ifelse(
          ret$frac_unbound %in% "unbound concentration",
          "UNBOUND CONCENTRATION",
          "TOTAL CONCENTRATION"
        )
      }
  }
  ret
}

# The PPTPTREF text for each kind of time point reference (see
# pknca_cdisc_interval_reference())
pknca_cdisc_tptref <- c(
  dose = "LAST DOSE PRIOR TO INTERVAL",
  first_conc = "FIRST OBSERVATION"
)

# Add the time point reference columns:  PPSTINT, PPENINT, PPTPTREF, and (for
# date-time input) PPRFTDTC
#
# SDTMIG 3.4 defines PPSTINT and PPENINT as the start and end of the interval
# relative to the time point reference named by PPTPTREF, whose date-time is
# PPRFTDTC.  The reference of each row is the dose that starts its interval
# (see pknca_cdisc_interval_reference()), so all four columns describe the
# same reference and a steady-state interval reads PT0H to PT24H.
#
# PPSTINT and PPENINT are ISO 8601 durations in the preferred time unit
# (`timeu_pref`, when it can be converted to); PPENINT is NA for an interval to
# infinity, and both are NA for a row without a reference.  PPRFTDTC is only
# added when the concentration and dose times were date-times, because numeric
# times have no date-time to report.
#
# @param ret The result data.frame (already has PPTESTCD translated)
# @param x The PKNCAresults object
# @returns The data.frame with the reference columns added
# @keywords Internal
# @noRd
pknca_cdisc_add_interval_reference <- function(ret, x) {
  ref <- pknca_cdisc_interval_reference(ret, x)
  # Interval times are in the time unit of the analysis; report them in the
  # preferred one.
  timeu_report <- pknca_cdisc_get_timeu(x)
  start_rel <- (ret$start - ref$time) * timeu_report$factor
  end_rel <- (ret$end - ref$time) * timeu_report$factor
  ret$PPSTINT <- vapply(X = start_rel, FUN = format_iso8601_duration, FUN.VALUE = "", timeu = timeu_report$unit)
  ret$PPENINT <- vapply(X = end_rel, FUN = format_iso8601_duration, FUN.VALUE = "", timeu = timeu_report$unit)
  ret$PPTPTREF <- unname(pknca_cdisc_tptref[ref$type])
  time_reference <- as_PKNCAdata(x)$time_reference
  if (!is.null(time_reference)) {
    # Date-time times were converted to the time unit of the analysis relative
    # to each group's time reference, so the date-time of a row's reference is
    # the group's time reference plus the reference's converted time.
    ref_groups <- setdiff(names(time_reference), c("time_reference", "time_reference_type"))
    group_reference <-
      pknca_datetime_match_reference(
        groups_data = as.data.frame(ret)[, ref_groups, drop = FALSE],
        time_reference = time_reference
      )
    seconds_per_unit <- 3600 * pknca_hours_factor(pknca_datetime_time_unit(as_PKNCAconc(x)))
    # Rounding drops the floating-point noise of the unit conversion (a second
    # dose 24 hours later must not print as 23:59:59).
    ret$PPRFTDTC <-
      lubridate::format_ISO8601(
        group_reference + round(ref$time * seconds_per_unit, 6),
        precision = "ymdhms"
      )
  }
  ret
}

# Find the time point reference of each result row
#
# The reference of a row is the dose that starts its interval:  the last
# included dose at or before the interval start, within the row's groups.  A
# row whose groups have no included dose (including all rows when there are no
# dose times) uses the first concentration of its groups instead:  the first
# included one, or the first one when all are excluded.  The groups and the
# fallback are those of the date-time references (pknca_datetime_ref_groups()
# and pknca_datetime_reference()), so for date-time input a row's reference
# type agrees with its group's `time_reference_type`.  A row whose groups have
# doses, but none at or before its start, has no reference.
#
# @param ret The result data.frame
# @param x The PKNCAresults object
# @returns A data.frame with one row per row of `ret`:  `time`, the time of the
#   reference on the same scale as `ret$start` (NA without a reference), and
#   `type`, `"dose"`, `"first_conc"`, or NA (the names of
#   `pknca_cdisc_tptref`)
# @keywords Internal
# @noRd
pknca_cdisc_interval_reference <- function(ret, x) {
  if (nrow(ret) == 0L) {
    return(data.frame(time = numeric(0), type = character(0)))
  }
  o_conc <- as_PKNCAconc(x)
  o_dose <- as_PKNCAdose(x)
  has_dose_time <-
    !is.null(o_dose) && !identical(o_dose, NA) && length(o_dose$columns$time) == 1
  groups <-
    intersect(
      pknca_datetime_ref_groups(o_conc, o_dose, has_dose_time = has_dose_time, check_subject = FALSE),
      names(ret)
    )
  rows <- as.data.frame(ret)[, groups, drop = FALSE]
  ref <- data.frame(time = rep(NA_real_, nrow(rows)), type = rep(NA_character_, nrow(rows)))
  has_dose <- rep(FALSE, nrow(rows))
  if (has_dose_time) {
    dose_match <- pknca_cdisc_governing_dose(
      ret = ret,
      o_dose = o_dose,
      groups = groups,
      has_dose_time = TRUE
    )
    has_dose <- dose_match$has_dose
    ref$time <- dose_match$time
    ref$type[!is.na(ref$time)] <- "dose"
  }
  if (!all(has_dose)) {
    conc_data <- as.data.frame(o_conc)
    concs <- conc_data[, groups, drop = FALSE]
    concs$time_reference <- conc_data[[o_conc$columns$time]]
    mask_time <- !is.na(concs$time_reference)
    first_conc <-
      pknca_datetime_first_included(
        concs[mask_time, , drop = FALSE],
        groups,
        included = is.na(normalize_exclude(o_conc))[mask_time]
      )
    ref$time[!has_dose] <-
      pknca_datetime_match_reference(rows[!has_dose, groups, drop = FALSE], first_conc)
    ref$type[!has_dose & !is.na(ref$time)] <- "first_conc"
  }
  ref
}

# Get the time unit for ISO 8601 formatting and the factor converting interval
# times (which are in the original time unit, timeu) to it
#
# The unit is timeu_pref when it is set and timeu can be converted to it, and
# otherwise timeu.
#
# @param x The PKNCAresults object
# @returns A list with `unit`, a character string with the time unit (e.g.
#   "hr", "min", "day") or NA_character_ if not set, and `factor`, the number
#   that interval times are multiplied by to express them in `unit`
# @keywords Internal
# @noRd
pknca_cdisc_get_timeu <- function(x) {
  timeu <- pknca_cdisc_get_timeu_orig(x)
  timeu_pref <- pknca_results_conc(x)$units[["timeu_pref"]]
  factor <-
    if (is.null(timeu_pref) || is.na(timeu_pref)) {
      NA_real_
    } else {
      pknca_unit_reconcile_factor(from = timeu, to = timeu_pref)
    }
  if (is.na(factor)) {
    list(unit = timeu, factor = 1)
  } else {
    list(unit = as.vector(timeu_pref), factor = factor)
  }
}

# The PKNCAconc or PKNCAdose object of a PKNCAresults object, or NULL when the
# results have none (as for a PKNCAresults object made directly from a data
# frame, or a PKNCAdata object without doses)
pknca_results_conc <- function(x) {
  data <- as_PKNCAdata(x)
  if (inherits(data, "PKNCAdata")) as_PKNCAconc(data) else NULL
}
pknca_results_dose <- function(x) {
  data <- as_PKNCAdata(x)
  dose <- if (inherits(data, "PKNCAdata")) as_PKNCAdose(data) else NULL
  if (inherits(dose, "PKNCAdose")) dose else NULL
}

# Get the original time unit (timeu) of the concentration data
#
# @param x The PKNCAresults object
# @returns A character string with the time unit or NA_character_ if not set
#   (or not the same for all concentration data)
# @keywords Internal
# @noRd
pknca_cdisc_get_timeu_orig <- function(x) {
  conc <- pknca_results_conc(x)
  if (is.null(conc)) {
    return(NA_character_)
  }
  timeu <- conc$units[["timeu"]]
  if (!is.null(timeu) && !is.na(timeu)) {
    return(as.vector(timeu))
  }
  # Check if timeu is stored as a column attribute
  timeu_col <- conc$columns[["timeu"]]
  if (!is.null(timeu_col) && length(timeu_col) > 0) {
    # Column-based: take the first value
    vals <- unique(as.character(as.data.frame(conc)[[timeu_col]]))
    vals <- vals[!is.na(vals)]
    if (length(vals) == 1) return(vals)
  }
  NA_character_
}

# Format a numeric duration as an ISO 8601 duration string
#
# A negative duration (an interval that starts before its time point
# reference, as one can before a first observation) takes a leading minus sign,
# the ISO 8601-2 form SDTM uses ("-PT0.5H").
#
# @param value Numeric duration value
# @param timeu The time unit (e.g. "hr", "h", "min", "day", "d", "wk", "s")
# @returns An ISO 8601 duration string (e.g. "PT0H", "PT24H", "P1D", "P1W")
# @keywords Internal
# @noRd
format_iso8601_duration <- function(value, timeu) {
  if (is.na(value) || is.infinite(value)) return(NA_character_)
  # Unit conversion leaves floating-point noise (120 minutes as
  # 1.9999999999999998 hours) that must not reach the text.
  value <- round(value, 10)
  sign <- if (value < 0) "-" else ""
  # format() rather than as.character(), which writes 100000 as "1e+05"
  value <- format(abs(value), scientific = FALSE, digits = 15, trim = TRUE)
  timeu_lower <- tolower(timeu)
  if (is.na(timeu_lower)) {
    # No unit info: assume hours
    timeu_lower <- "hr"
  }
  # Map time unit to ISO 8601 designator
  canon <- pknca_difftime_unit(timeu_lower)
  if (is.na(canon)) {
    if (timeu_lower %in% c("second", "seconds")) {
      canon <- "secs"
    } else if (identical(timeu_lower, "d")) {
      canon <- "days"
    } else {
      # Unknown unit: default to hours
      canon <- "hours"
    }
  }
  switch(
    canon,
    hours = paste0(sign, "PT", value, "H"),
    mins = paste0(sign, "PT", value, "M"),
    secs = paste0(sign, "PT", value, "S"),
    days = paste0(sign, "P", value, "D"),
    weeks = paste0(sign, "P", value, "W")
  )
}

# Resolve a CDISC value that may be a simple string, a route-dependent list, or
# a list keyed by whether the analysis is sparse
#
# @param value A character string, a list with a "route" element, or a list
#   with exactly the elements "dense" and "sparse"
# @param route The route for the current row ("extravascular" or "intravascular")
# @param sparse Is the analysis sparse PK?  A parameter with a sparse estimator
#   used it for every row of a sparse analysis, so this is a property of the
#   analysis rather than of the row.
# @returns A character string with the resolved CDISC value
# @keywords Internal
# @noRd
resolve_cdisc_value <- function(value, route, sparse = FALSE) {
  if (is.character(value)) {
    return(value)
  }
  if (is.list(value) && setequal(names(value), c("dense", "sparse"))) {
    return(value[[if (isTRUE(sparse)) "sparse" else "dense"]])
  }
  if (is.list(value) && !is.null(value$route)) {
    route_lower <- tolower(route)
    if (route_lower %in% names(value$route)) {
      return(value$route[[route_lower]])
    }
    # Default to first element (extravascular) if route not found
    return(value$route[[1]])
  }
  # Fallback
  as.character(value)
}

# Match each result row to the included dose that governs its interval
#
# When `has_dose_time` is TRUE, the governing dose is the last included dose
# (with a non-missing time) at or before `ret$start` within `groups`; `time`
# is its time.  For the route only, an interval with no such dose takes the
# first included dose within [start, end), the dose `pk.nca()` gives the
# interval's calculation.  When
# `has_dose_time` is FALSE, all included doses of the group govern the row and
# `time` is NA.  The route is resolved with `governing_route()` (using
# `interval_last_sample_time()` on `o_conc` when given, so continuous infusions
# follow the same rule as `pk.nca()`), and the per-key lookup table is joined
# back to `ret` with `pknca_join_keyed()` so row order and row count are
# preserved.
#
# @param ret The result data.frame
# @param o_dose A PKNCAdose object
# @param groups Character vector of grouping column names shared by `ret` and
#   `o_dose`
# @param has_dose_time Logical scalar: does `o_dose` have a time column to
#   compare against `ret$start`?
# @param route_values Optional vector of route values (one per row of
#   `o_dose`), or `NULL` when only dose presence and time are needed
# @param duration_values Optional vector of dose durations (one per row of
#   `o_dose`), passed to `governing_route()` when `route_values` is given
# @param o_conc Optional PKNCAconc object providing concentration sample times
#   so `governing_route()` can identify continuous infusions
# @returns A data.frame with one row per row of `ret` and columns `has_dose`
#   (logical), `time` (numeric), and (when `route_values` is non-NULL) `route`
#   (character: `"extravascular"` or `"intravascular"`) and `route_class`
#   (character from `pknca_routes()`)
# @keywords Internal
# @noRd
pknca_cdisc_governing_dose <- function(
  ret,
  o_dose,
  groups,
  has_dose_time,
  route_values = NULL,
  duration_values = NULL,
  o_conc = NULL
) {
  checkmate::assert_data_frame(ret)
  checkmate::assert_character(groups, any.missing = FALSE)
  checkmate::assert_flag(has_dose_time)
  n_ret <- nrow(ret)
  need_route <- !is.null(route_values)
  if (n_ret == 0L) {
    out <- data.frame(
      has_dose = logical(0),
      time = numeric(0),
      stringsAsFactors = FALSE
    )
    if (need_route) {
      out$route <- character(0)
      out$route_class <- character(0)
    }
    return(out)
  }

  dose_data <- as.data.frame(o_dose)
  keep <- is.na(normalize_exclude(o_dose))
  dose_time <- if (has_dose_time) dose_data[[o_dose$columns$time]] else NULL
  if (has_dose_time) {
    keep <- keep & !is.na(dose_time)
    dose_time <- dose_time[keep]
  }
  dose_groups_df <- dose_data[keep, groups, drop = FALSE]
  if (need_route) {
    route_values <- route_values[keep]
    if (!is.null(duration_values)) {
      duration_values <- duration_values[keep]
    }
  }

  # Without groups or dose times, all included doses apply to every row
  if (!has_dose_time && length(groups) == 0L) {
    out <- data.frame(
      has_dose = rep(nrow(dose_groups_df) > 0L, n_ret),
      time = rep(NA_real_, n_ret),
      stringsAsFactors = FALSE
    )
    if (need_route) {
      interval_route <- governing_route(
        route = route_values,
        duration = duration_values
      )
      out$route <- rep(pknca_match_route(interval_route)$dose_route, n_ret)
      out$route_class <- rep(interval_route, n_ret)
    }
    return(out)
  }

  has_conc_time <-
    need_route &&
    has_dose_time &&
    !is.null(o_conc) &&
    !identical(o_conc, NA) &&
    length(o_conc$columns$time) == 1L
  conc_groups <-
    if (has_conc_time) {
      intersect(unlist(o_conc$columns$groups, use.names = FALSE), names(ret))
    } else {
      character(0)
    }
  key_cols <-
    if (has_dose_time) {
      unique(c(groups, conc_groups, "start", "end"))
    } else {
      groups
    }
  ret_keys <- as.data.frame(ret)[, key_cols, drop = FALSE]
  lookup <- ret_keys[!duplicated(ret_keys), , drop = FALSE]
  n_keys <- nrow(lookup)

  has_dose <- rep(FALSE, n_keys)
  last_time <- rep(NA_real_, n_keys)
  interval_route <- if (need_route) rep("extravascular", n_keys) else NULL

  conc_times_by_group <- NULL
  lookup_conc_idx <- NULL
  if (has_conc_time) {
    conc_keep <- is.na(normalize_exclude(o_conc))
    if (any(conc_keep)) {
      conc_df <- as.data.frame(o_conc)[conc_keep, , drop = FALSE]
      conc_time <- pknca_interval_bound_number(conc_df[[o_conc$columns$time]])
      conc_group_key <- pknca_interval_group_key(conc_df, conc_groups)
      unique_conc_keys <- unique(conc_group_key)
      conc_times_by_group <- split(
        conc_time,
        match(conc_group_key, unique_conc_keys)
      )
      lookup_conc_idx <- match(
        pknca_interval_group_key(lookup, conc_groups),
        unique_conc_keys
      )
    }
  }

  if (nrow(dose_groups_df) > 0L) {
    dose_group_key <- pknca_interval_group_key(dose_groups_df, groups)
    unique_dose_keys <- unique(dose_group_key)
    doses_by_group <- split(
      seq_len(nrow(dose_groups_df)),
      match(dose_group_key, unique_dose_keys)
    )
    lookup_group_idx <- match(
      pknca_interval_group_key(lookup, groups),
      unique_dose_keys
    )
    for (i in seq_len(n_keys)) {
      g_idx <- lookup_group_idx[i]
      if (is.na(g_idx)) {
        next
      }
      idx <- doses_by_group[[g_idx]]
      has_dose[i] <- TRUE
      if (has_dose_time) {
        start_i <- lookup$start[i]
        if (is.na(start_i)) {
          next
        }
        gov <- governing_dose_indices(
          dose_time = dose_time[idx],
          start = start_i,
          end = lookup$end[i]
        )
        if (length(gov) == 0L) {
          next
        }
        last_idx <- idx[gov]
        gov_time <- dose_time[last_idx[1L]]
        if (gov_time <= start_i) {
          last_time[i] <- gov_time
        }
        if (need_route) {
          last_t <-
            if (!is.null(conc_times_by_group) && !is.na(lookup_conc_idx[i])) {
              interval_last_sample_time(
                conc_times_by_group[[lookup_conc_idx[i]]],
                start = start_i,
                end = lookup$end[i]
              )
            } else {
              NULL
            }
          interval_route[i] <- governing_route(
            route = route_values[idx],
            duration = if (is.null(duration_values)) {
              NULL
            } else {
              duration_values[idx]
            },
            time.dose = dose_time[idx],
            start = start_i,
            end = lookup$end[i],
            last_sample_time = last_t
          )
        }
      } else if (need_route) {
        interval_route[i] <- governing_route(
          route = route_values[idx],
          duration = if (is.null(duration_values)) {
            NULL
          } else {
            duration_values[idx]
          }
        )
      }
    }
  }

  # Pick internal column names that cannot collide with any key column
  val_names <-
    pknca_unique_names(
      existing_names = c(names(ret_keys), names(lookup)),
      new_names = c(".has_dose", ".dose_time", ".dose_route", ".route_class")
    )
  col_has_dose <- val_names[1L]
  col_time <- val_names[2L]
  col_route <- val_names[3L]
  col_route_class <- val_names[4L]

  lookup[[col_has_dose]] <- has_dose
  lookup[[col_time]] <- last_time
  if (need_route) {
    lookup[[col_route]] <- pknca_match_route(interval_route)$dose_route
    lookup[[col_route_class]] <- interval_route
  }

  joined <- pknca_join_keyed(
    x = ret_keys,
    y = lookup,
    by = key_cols,
    relationship = "many-to-one",
    type = "left"
  )
  out <- data.frame(
    has_dose = joined[[col_has_dose]],
    time = joined[[col_time]],
    stringsAsFactors = FALSE
  )
  if (need_route) {
    out$route <- joined[[col_route]]
    out$route_class <- joined[[col_route_class]]
  }
  out
}

# Get the route of administration for each row in the results
#
# @param ret The long-format result data.frame
# @param x The PKNCAresults object
# @returns A character vector of routes, one per row
# @keywords Internal
# @noRd
pknca_cdisc_get_route <- function(ret, x) {
  default_route <- "extravascular"
  if (nrow(ret) == 0L) {
    return(character(0))
  }
  dose <- pknca_results_dose(x)
  if (is.null(dose)) {
    return(rep(default_route, nrow(ret)))
  }
  route_data <- getAttributeColumn(
    object = dose, attr_name = "route", warn_missing = character()
  )
  if (is.null(route_data)) {
    # PKNCAdose() always calls setRoute(), so route_data is never NULL.
    return(rep(default_route, nrow(ret))) # nocov
  }
  duration_data <- getAttributeColumn(
    object = dose, attr_name = "duration", warn_missing = character()
  )
  o_conc <- pknca_results_conc(x)
  has_dose_time <-
    length(dose$columns$time) == 1L && all(c("start", "end") %in% names(ret))
  groups <-
    if (is.null(o_conc)) {
      # PKNCAdata() always sets $conc when dose is a PKNCAdose.
      intersect(unlist(dose$columns$groups), names(ret)) # nocov
    } else {
      intersect(
        pknca_datetime_ref_groups(
          o_conc, dose,
          has_dose_time = TRUE, check_subject = FALSE
        ),
        names(ret)
      )
    }
  dose_match <- pknca_cdisc_governing_dose(
    ret = ret,
    o_dose = dose,
    groups = groups,
    has_dose_time = has_dose_time,
    route_values = route_data[[1]],
    duration_values = if (is.null(duration_data)) NULL else duration_data[[1]],
    o_conc = o_conc
  )
  dose_match$route
}

#' @rdname getDataName
#' @export
getDataName.PKNCAresults <- function(object) {
  "result"
}

#' @rdname is_sparse_pk
#' @export
is_sparse_pk.PKNCAresults <- function(object) {
  is_sparse_pk(as_PKNCAdata(object))
}

#' @rdname getGroups.PKNCAconc
#' @export
getGroups.PKNCAresults <- function(object,
                                   form=formula(as_PKNCAconc(object)), level,
                                   data=as.data.frame(object), sep) {
  conc <- as_PKNCAconc(object)
  # Include the start time as a group; this may be dropped later
  grpnames <- c(pknca_conc_group_cols(conc), "start", "end")
  # The total/unbound concentration grouping comes first when frac_unbound is used
  if ("frac_unbound" %in% names(data)) {
    grpnames <- c("frac_unbound", grpnames)
  }
  grpnames <- select_group_levels(
    grpnames = grpnames,
    level = level,
    error_class = "pknca_error_results_missing_group_levels"
  )
  data[, grpnames, drop = FALSE]
}

#' @describeIn group_vars.PKNCAconc Get group_vars for a PKNCAresults object
#'   from the PKNCAconc object within
#' @exportS3Method dplyr::group_vars
group_vars.PKNCAresults <- function(x) {
  conc <- as_PKNCAconc(x)
  conc_groups <- pknca_conc_group_cols(conc)
  c(
    if ("frac_unbound" %in% names(as.data.frame(x))) "frac_unbound",
    "start", "end", conc_groups
  )
}
