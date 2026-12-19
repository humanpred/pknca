# Whether the parameters an interval requests are calculated on one basis
#
# pknca_interval_table() builds an interval on one set of AUCs (see
# context_auc_basis()):  a single dose on AUClast (or AUCall) and the
# extrapolation to infinity with the observed (or predicted) last
# concentration, and a repeated dose on the AUCint family with the same
# choices.  A parameter calculated from AUCs is on a basis when an AUC it is
# calculated from is in that basis (as pknca_interval_table() chooses them; the
# percent extrapolated is calculated from AUClast and AUCinf, for example), and
# two parameters are consistent when one basis holds both.  So `aucint.all` (a
# repeated-dose basis with AUCall) and `cav.last` (calculated from AUClast) are
# not, nor are `cl.inf.obs` (AUCinf,obs) and `vz.inf.pred` (AUCinf,pred).
#
# The AUCs and AUMCs, and their percent extrapolated (the AUC reports), are not
# judged against each other, because reporting AUClast with AUCall, or
# AUCinf,obs with AUCinf,pred, is common; for the same reason, an AUC report is
# judged against a parameter calculated from AUCs only on whether they are
# single-dose or interval AUCs and AUClast or AUCall, not on AUCinf,obs or
# AUCinf,pred.  A parameter calculated from no AUC (Cmax, Ctrough, the swing) is
# consistent with every basis, and so, as pknca_interval_table() treats them,
# is a repeated-dose parameter built on the single-dose AUCs (such as
# `deg.fluc`).  The interval clearances and the multiple-dose MRT and Vss are
# built on interval AUCs, so they are judged; because the multiple-dose MRT and
# Vss combine an interval AUC with the extrapolation to infinity, they fit both
# the repeated-dose and single-dose bases on their own Clast basis (obs or
# pred).  The route and the sample type are
# not judged:  one interval commonly applies to IV and oral groups of a
# crossover, or to plasma and urine, and each parameter is only calculated for
# the profiles it applies to.
#
# Every requested parameter is also judged against the end of its interval:  a
# parameter that needs a finite end (see finite_interval_params()) cannot be
# requested for an interval that ends at infinity.

# The concepts of the AUC reports, which are not judged against each other
auc_report_concepts <- c("auc", "aumc", "auc_extrapolation")

# How a mixture of the values of each dimension of the basis is described
consistency_dimensions <-
  c(
    dosing = "single-dose AUCs (AUClast, AUCall, AUCinf) mixed with interval AUCs (AUCint)",
    auc_type = "AUClast mixed with AUCall",
    clast_type = "AUCinf,obs mixed with AUCinf,pred",
    end = "a parameter that needs a finite interval end"
  )

# The most problems listed in one warning
max_consistency_problems <- 20

# The IV bolus AUC (or AUMC) that back-extrapolates the given one, when
# registered:  auclast -> aucivlast, aucint.inf.obs -> aucivint.inf.obs
auc_iv_counterpart <- function(x) {
  intersect(sub("^au(m?)c", "au\\1civ", x), names(get.interval.cols()))
}

# The AUC bases, which parameters fit each, and which parameters are judged.
# Cached per route class (NULL for the union across routes), and dropped when
# the registry changes, because it is built from the whole registry.
interval_consistent_sets <- function(route = NULL) {
  if (!is.null(route)) {
    route <- match.arg(route, choices = pknca_routes())
  }
  all_intervals <- get.interval.cols()
  route_key <- route %||% ".all"
  cached <- get0("interval_consistent_sets", envir = .PKNCAEnv)
  if (!is.null(cached) && identical(cached$registry, all_intervals)) {
    hit <- cached$by_route[[route_key]]
    if (!is.null(hit)) {
      return(hit)
    }
  } else {
    cached <- list(registry = all_intervals, by_route = list())
  }
  bases <-
    expand.grid(
      dosing = c("single", "multiple"),
      auc_type = c("last", "all"),
      clast_type = c("obs", "pred"),
      stringsAsFactors = FALSE
    )
  basis_aucs <-
    lapply(
      X = seq_len(nrow(bases)),
      FUN = basis_aucs_for,
      bases = bases
    )
  aucs_of <- parameter_basis_aucs(route = route)
  params <- names(aucs_of)
  # Which bases hold an AUC of each parameter
  fits <- matrix(FALSE, nrow = length(params), ncol = nrow(bases), dimnames = list(params, NULL))
  for (p in params) {
    for (i in seq_len(nrow(bases))) {
      fits[p, i] <- any(aucs_of[[p]] %in% basis_aucs[[i]])
    }
  }
  # A repeated-dose parameter built on the single-dose AUCs is not judged (see
  # above)
  judged <-
    setdiff(
      params[rowSums(fits) > 0],
      repeated_dose_on_single_dose_aucs(params, route = route)
    )
  fits <- fits[judged, , drop = FALSE]
  # Which bases each parameter fits when AUCinf,obs and AUCinf,pred are not
  # told apart
  basis_without_clast <- paste(bases$dosing, bases$auc_type)
  fits_without_clast <-
    vapply(
      X = unique(basis_without_clast),
      FUN = fits_any_basis,
      fits = fits, basis_group = basis_without_clast,
      FUN.VALUE = logical(length(judged))
    )
  fits_without_clast <-
    matrix(fits_without_clast, nrow = length(judged), dimnames = list(judged, NULL))
  value <-
    list(
      bases = bases,
      fits = fits,
      compatible = tcrossprod(fits * 1) > 0,
      compatible_with_report = tcrossprod(fits_without_clast * 1) > 0,
      judged = judged,
      is_report = stats::setNames(parameter_classification()$concept[judged] %in% auc_report_concepts, judged),
      finite_only = finite_interval_params(route = route)
    )
  cached$by_route[[route_key]] <- value
  assign("interval_consistent_sets", cached, envir = .PKNCAEnv)
  value
}

# The AUCs each parameter is calculated from (an AUC is calculated from itself),
# for the AUC families given as a list named by the AUC of the parameters found
# from it by get.parameter.deps().  auc_basis_families() follows `depends`; a
# parameter that takes an AUC through pknca_ref() (renal clearance) and the
# parameters calculated from it are added by following every parameter's
# references until none is added.
parameter_basis_aucs <- function(families = auc_basis_families(route = route),
                                 route = NULL) {
  all_intervals <- get.interval.cols()
  ret <- list()
  for (root in names(families)) {
    for (p in families[[root]]) {
      ret[[p]] <- union(ret[[p]], root)
    }
  }
  refs <-
    lapply(
      X = stats::setNames(nm = names(all_intervals)),
      FUN = parameter_direct_refs,
      all_intervals = all_intervals, optional_dose = TRUE, route = route
    )
  repeat {
    added <- FALSE
    for (p in names(refs)) {
      inherited <- unique(unlist(ret[intersect(refs[[p]], names(ret))], use.names = FALSE))
      new_aucs <- setdiff(inherited, ret[[p]])
      if (length(new_aucs) > 0) {
        ret[[p]] <- c(ret[[p]], new_aucs)
        added <- TRUE
      }
    }
    if (!added) {
      break
    }
  }
  ret[sort(names(ret))]
}

# Whether each parameter fits any basis in one group of bases
fits_any_basis <- function(group, fits, basis_group) {
  rowSums(fits[, basis_group == group, drop = FALSE]) > 0
}

# The AUCs and AUMCs of one basis, with their IV bolus counterparts
basis_aucs_for <- function(i, bases) {
  ret <-
    context_auc_basis(
      dosing = bases$dosing[i], clast_type = bases$clast_type[i], auc_type = bases$auc_type[i]
    )
  ret <- intersect(ret, names(get.interval.cols()))
  c(ret, auc_iv_counterpart(ret))
}

# The problems with the parameters of one interval, as text
interval_param_problems <- function(params, infinite_end, consistent) {
  ret <- character()
  if (infinite_end) {
    needs_finite <- intersect(params, consistent$finite_only)
    if (length(needs_finite) > 0) {
      ret <-
        sprintf(
          "%s (%s)", paste(needs_finite, collapse = ", "), consistency_dimensions[["end"]]
        )
    }
  }
  judged <- intersect(params, consistent$judged)
  for (a in seq_along(judged)) {
    for (b in seq_along(judged)[-seq_len(a)]) {
      pair <- judged[c(a, b)]
      any_report <- any(consistent$is_report[pair])
      if (all(consistent$is_report[pair])) {
        next
      }
      compatible <- if (any_report) consistent$compatible_with_report else consistent$compatible
      if (compatible[pair[1], pair[2]]) {
        next
      }
      pair <- sort(pair)
      reason <- pair_reason(pair, consistent, any_report)
      ret <- c(ret, sprintf("%s with %s (%s)", pair[1], pair[2], reason))
    }
  }
  ret
}

# The dimensions on which the bases that one parameter fits and the bases that
# the other fits do not overlap
pair_reason <- function(pair, consistent, any_report) {
  fits_first <- consistent$fits[pair[1], ]
  fits_second <- consistent$fits[pair[2], ]
  dims <- if (any_report) c("dosing", "auc_type") else c("dosing", "auc_type", "clast_type")
  disjoint <-
    dims[vapply(
      X = dims,
      FUN = dimension_disjoint,
      bases = consistent$bases, fits_first = fits_first, fits_second = fits_second,
      FUN.VALUE = TRUE
    )]
  if (length(disjoint) == 0) {
    return("not calculated on one basis")
  }
  paste(consistency_dimensions[disjoint], collapse = "; ")
}

dimension_disjoint <- function(dim, bases, fits_first, fits_second) {
  length(intersect(bases[[dim]][fits_first], bases[[dim]][fits_second])) == 0
}

# Convert a dose duration column to the same numeric scale as
# pknca_interval_bound_number(raw_dose_time).
dose_duration_for_bound <- function(d_vals, raw_dose_time, o_conc) {
  if (is.null(d_vals)) {
    return(NULL)
  }
  is_dt <- !is.null(raw_dose_time) && is_datetime_date(raw_dose_time)
  if (inherits(d_vals, "difftime")) {
    if (is_dt) {
      return(as.numeric(d_vals, units = "secs"))
    }
    time_unit <-
      if (!is.null(o_conc)) {
        pknca_datetime_time_unit(o_conc)
      } else {
        "hr"
      }
    return(pknca_difftime_to_unit(d_vals, unit = time_unit))
  }
  if (is_dt && is.numeric(d_vals)) {
    time_unit <-
      if (!is.null(o_conc)) {
        pknca_datetime_time_unit(o_conc)
      } else {
        "hr"
      }
    hrs <- pknca_hours_factor(time_unit)
    if (!is.na(hrs)) {
      return(d_vals * hrs * 3600)
    }
  }
  as.numeric(d_vals)
}

# Last sample time per matching concentration group in [start_i, end_i], or
# list(NULL) when no concentration times are available or none match.
interval_group_last_sample_times <- function(conc_info, dose_row_idx,
                                             int_row_idx, start_i, end_i) {
  if (is.null(conc_info)) {
    return(list(NULL))
  }
  keep <-
    conc_info$conc_int_key == conc_info$int_conc_key[int_row_idx] &
    conc_info$conc_dose_key == conc_info$dose_conc_key[dose_row_idx]
  c_matched <- which(keep)
  if (length(c_matched) == 0L) {
    return(list(NULL))
  }
  c_keys <- unique(conc_info$conc_full_key[c_matched])
  ret <- vector("list", length(c_keys))
  for (j in seq_along(c_keys)) {
    c_idx <- c_matched[conc_info$conc_full_key[c_matched] == c_keys[j]]
    t_c <- conc_info$conc_time[c_idx]
    at_end <- if (is.finite(end_i)) time_same(t_c, end_i) else FALSE
    in_ivl <-
      !is.na(t_c) &
      (t_c >= start_i | time_same(t_c, start_i)) &
      (t_c <= end_i | at_end)
    ret[[j]] <- if (any(in_ivl)) max(t_c[in_ivl]) else NULL
  }
  ret
}

# Base route class for one dose row (without concentration sample times).
dose_route_at <- function(k, route, duration) {
  dose_route_for_intervals(route = route[k], duration = duration[k])
}

# Quietly resolve one route class per row of `intervals` from `o_dose` (and
# `o_conc`, to distinguish continuous infusions) for consistency checking.  A
# row that applies to doses of one route class gets that class; a row spanning
# multiple routes gets NA_character_ (so the union over routes is used).
intervals_route_classes <- function(intervals, o_dose, o_conc = NULL) {
  n_rows <- nrow(intervals)
  if (n_rows == 0L) {
    return(character(0))
  }
  if (is.null(o_dose) || identical(o_dose, NA)) {
    return(rep("extravascular", n_rows))
  }
  route_data <-
    getAttributeColumn(
      object = o_dose, attr_name = "route", warn_missing = character()
    )
  if (is.null(route_data)) {
    return(rep("extravascular", n_rows))
  }
  keep <- is.na(normalize_exclude(o_dose))
  if (!any(keep)) {
    return(rep("extravascular", n_rows))
  }
  duration_data <-
    getAttributeColumn(
      object = o_dose, attr_name = "duration", warn_missing = character()
    )
  dose_df <- as.data.frame(o_dose)[keep, , drop = FALSE]
  has_dose_time <-
    length(o_dose$columns$time) == 1L &&
    all(c("start", "end") %in% names(intervals))
  raw_dose_time <- if (has_dose_time) dose_df[[o_dose$columns$time]] else NULL
  dose_time <-
    if (has_dose_time) pknca_interval_bound_number(raw_dose_time) else NULL
  r_vals <- as.character(route_data[[1]][keep])
  d_vals <-
    if (is.null(duration_data)) {
      rep(NA_real_, sum(keep))
    } else {
      dose_duration_for_bound(
        duration_data[[1]][keep], raw_dose_time = raw_dose_time, o_conc = o_conc
      )
    }
  base_classes <-
    vapply(
      X = seq_along(r_vals),
      FUN = dose_route_at,
      route = r_vals,
      duration = d_vals,
      FUN.VALUE = ""
    )
  has_infusion <- any(base_classes == "iv_infusion")
  has_conc_time <-
    has_dose_time &&
    !is.null(o_conc) &&
    !identical(o_conc, NA) &&
    length(o_conc$columns$time) == 1L
  if (length(unique(base_classes)) == 1L &&
      (!has_infusion || !has_conc_time)) {
    return(rep(base_classes[1L], n_rows))
  }
  all_dose_groups <- unlist(o_dose$columns$groups, use.names = FALSE)
  shared_groups <- intersect(all_dose_groups, names(intervals))
  dose_shared_key <-
    if (length(shared_groups) > 0L) {
      pknca_interval_group_key(dose_df, shared_groups)
    } else {
      rep("", nrow(dose_df))
    }
  int_shared_key <-
    if (length(shared_groups) > 0L) {
      pknca_interval_group_key(intervals, shared_groups)
    } else {
      rep("", n_rows)
    }
  dose_full_key <-
    if (length(all_dose_groups) > 0L) {
      pknca_interval_group_key(dose_df, all_dose_groups)
    } else {
      rep("", nrow(dose_df))
    }
  conc_info <- NULL
  if (has_conc_time && has_infusion) {
    conc_keep <- is.na(normalize_exclude(o_conc))
    if (any(conc_keep)) {
      conc_df <- as.data.frame(o_conc)[conc_keep, , drop = FALSE]
      conc_groups <- unlist(o_conc$columns$groups, use.names = FALSE)
      conc_int_cols <- intersect(conc_groups, names(intervals))
      conc_dose_cols <- intersect(conc_groups, all_dose_groups)
      conc_info <- list(
        conc_time = pknca_interval_bound_number(conc_df[[o_conc$columns$time]]),
        conc_full_key =
          if (length(conc_groups) > 0L) {
            pknca_interval_group_key(conc_df, conc_groups)
          } else {
            rep("", nrow(conc_df))
          },
        conc_int_key =
          if (length(conc_int_cols) > 0L) {
            pknca_interval_group_key(conc_df, conc_int_cols)
          } else {
            rep("", nrow(conc_df))
          },
        int_conc_key =
          if (length(conc_int_cols) > 0L) {
            pknca_interval_group_key(intervals, conc_int_cols)
          } else {
            rep("", n_rows)
          },
        conc_dose_key =
          if (length(conc_dose_cols) > 0L) {
            pknca_interval_group_key(conc_df, conc_dose_cols)
          } else {
            rep("", nrow(conc_df))
          },
        dose_conc_key =
          if (length(conc_dose_cols) > 0L) {
            pknca_interval_group_key(dose_df, conc_dose_cols)
          } else {
            rep("", nrow(dose_df))
          }
      )
    }
  }
  start_num <-
    if (has_dose_time) pknca_interval_bound_number(intervals$start) else NULL
  end_num <-
    if (has_dose_time) pknca_interval_bound_number(intervals$end) else NULL
  ret <- rep(NA_character_, n_rows)
  for (i in seq_len(n_rows)) {
    matched <- which(dose_shared_key == int_shared_key[i])
    if (length(matched) == 0L) {
      ret[i] <- "extravascular"
      next
    }
    if (!has_dose_time) {
      u <- unique(base_classes[matched])
      ret[i] <- if (length(u) == 1L) u else NA_character_
      next
    }
    if (is.na(start_num[i]) || is.na(end_num[i])) {
      next
    }
    row_classes <- character(0)
    for (g_key in unique(dose_full_key[matched])) {
      g_idx <- matched[dose_full_key[matched] == g_key]
      gov <-
        governing_dose_indices(
          dose_time = dose_time[g_idx],
          start = start_num[i],
          end = end_num[i]
        )
      if (length(gov) == 0L) {
        u_g <- "extravascular"
      } else {
        gov_idx <- g_idx[gov]
        last_times <-
          interval_group_last_sample_times(
            conc_info = conc_info,
            dose_row_idx = g_idx[1L],
            int_row_idx = i,
            start_i = start_num[i],
            end_i = end_num[i]
          )
        u_g <- character(0)
        for (lt in last_times) {
          for (k in gov_idx) {
            u_g <-
              c(
                u_g,
                dose_route_for_intervals(
                  route = r_vals[k],
                  duration = d_vals[k],
                  time.dose = dose_time[k],
                  last_sample_time = lt
                )
              )
          }
        }
        u_g <- unique(u_g)
      }
      row_classes <- unique(c(row_classes, u_g))
    }
    ret[i] <- if (length(row_classes) == 1L) row_classes else NA_character_
  }
  ret
}

#' Warn when an interval requests parameters calculated on different bases
#'
#' Every interval (row) of `intervals` is judged once; rows that request the
#' same parameters with the same kind of end and route are judged together,
#' and all the problems are given in one warning.
#'
#' @param intervals An interval specification
#' @param route Optional route class(es) from [pknca_routes()]: `NULL` (union
#'   over routes), a single route class applying to every row, or a character
#'   vector of length `nrow(intervals)` (`NA_character_` uses the union for
#'   that row).
#' @returns `NULL`, invisibly, after warning with the class
#'   `pknca_warning_interval_inconsistent_parameters` when any interval mixes
#'   bases
#' @keywords Internal
#' @noRd
warn_inconsistent_interval_parameters <- function(intervals, route = NULL) {
  if (nrow(intervals) == 0 || !("end" %in% names(intervals))) {
    return(invisible(NULL))
  }
  if (is.null(route)) {
    row_routes <- rep(NA_character_, nrow(intervals))
  } else if (length(route) == 1L) {
    if (!is.na(route)) {
      route <- match.arg(route, choices = pknca_routes())
    }
    row_routes <- rep(as.character(route), nrow(intervals))
  } else {
    checkmate::assert_character(route, len = nrow(intervals))
    non_na <- unique(route[!is.na(route)])
    if (length(non_na) > 0L) {
      checkmate::assert_subset(non_na, pknca_routes())
    }
    row_routes <- route
  }
  infinite_end <- is.infinite(pknca_interval_bound_number(intervals$end))
  # The number of intervals with each problem
  problems <- integer()
  for (r_key in unique(row_routes)) {
    r_rows <-
      if (is.na(r_key)) which(is.na(row_routes)) else which(row_routes == r_key)
    consistent <-
      interval_consistent_sets(route = if (is.na(r_key)) NULL else r_key)
    params <-
      intersect(
        union(consistent$judged, consistent$finite_only),
        names(intervals)
      )
    if (length(params) == 0) {
      next
    }
    requested <-
      matrix(
        FALSE,
        nrow = length(r_rows),
        ncol = length(params),
        dimnames = list(NULL, params)
      )
    for (p in params) {
      requested[, p] <- intervals[[p]][r_rows] %in% TRUE
    }
    inf_sub <- infinite_end[r_rows]
    pattern <- paste(inf_sub, apply(requested, 1, paste, collapse = ""))
    for (current in unique(pattern)) {
      rows <- which(pattern == current)
      row_problems <-
        interval_param_problems(
          params = params[requested[rows[1], ]],
          infinite_end = inf_sub[rows[1]],
          consistent = consistent
        )
      for (problem in row_problems) {
        problems[problem] <- sum(problems[problem], length(rows), na.rm = TRUE)
      }
    }
  }
  if (length(problems) == 0) {
    return(invisible(NULL))
  }
  lines <-
    sprintf(
      "%s (%d %s)", names(problems), problems,
      ifelse(problems == 1, "interval", "intervals")
    )
  if (length(lines) > max_consistency_problems) {
    lines <-
      c(
        lines[seq_len(max_consistency_problems)],
        sprintf("... and %d more", length(lines) - max_consistency_problems)
      )
  }
  rlang::warn(
    paste0(
      "Some intervals request parameters that are not calculated on one basis, ",
      "so they may not describe the same thing:\n",
      paste0("  ", lines, collapse = "\n")
    ),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  invisible(NULL)
}
