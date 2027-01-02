#' Exclude NCA parameters based on examining the parameter set.
#'
#' Rules that take a limit from an option (`exclude_nca_span.ratio()`,
#' `exclude_nca_max.aucinf.pext()`, and `exclude_nca_min.hl.r.squared()`)
#' use an explicit argument first, then the option recorded by [pk.nca()]
#' in the results, and otherwise the [PKNCA.options()] value when the rule
#' was created.
#'
#' @returns A function to give to [exclude()] as `FUN`.  Its
#'   `pknca_affected_parameters` attribute lists the parameters it can exclude,
#'   its `pknca_judged_by` attribute maps each parameter the rule reads to the
#'   parameters it judges, and its `pknca_options` attribute lists the
#'   [PKNCA.options()] entries its thresholds came from (see
#'   [pknca_exclude_rules()]).
#' @section Half-life fit rules:
#'
#'   The half-life goodness-of-fit rules check that the results were fitted with
#'   the matching half-life method (`hl_method` in [PKNCA.options()]), inferred
#'   for each group from the half-life parameters present in its results:
#'
#'   * `exclude_nca_min.hl.r.squared()` and `exclude_nca_min.hl.adj.r.squared()`
#'     apply to log-linear half-life results and raise
#'     `pknca_error_exclude_halflife_method_mismatch` if the results contain
#'     Tobit-only half-life parameters (`tobit.residual`, `adj.tobit.residual`,
#'     or `lambda.z.n.points.blq`).
#'   * `exclude_nca_max.hl.tobit.residual()` and
#'     `exclude_nca_max.hl.adj.tobit.residual()` apply to Tobit half-life results
#'     and raise `pknca_error_exclude_halflife_method_mismatch` if the results
#'     contain log-linear half-life parameters (`r.squared` or `adj.r.squared`).
#'     Their default threshold is `NA`, which excludes nothing.
#'   * Results without half-life parameters raise no error and are left
#'     unchanged, and so are results holding both sets of parameters, which
#'     [pk.nca()] does not produce.
#'   * None of the half-life QC rules (`exclude_nca_span.ratio()`,
#'     `exclude_nca_min.hl.r.squared()`, `exclude_nca_min.hl.adj.r.squared()`,
#'     `exclude_nca_max.hl.tobit.residual()`, and
#'     `exclude_nca_max.hl.adj.tobit.residual()`) exclude interval AUCs or AUMCs
#'     (`aucint.inf.*`, `aumcint.inf.*`, `aucivint.inf.*`, `aumcivint.inf.*`) or
#'     parameters whose only dependency on the half-life runs through them (such
#'     as `cl.int.inf.*`, `cav.int.inf.*`, `mrt.int.inf.*`, `vss.int.inf.*`,
#'     `kel.int.inf.*`, and `thalf.eff.int.inf.*`).  Parameters that also depend
#'     on the half-life by another route (such as `vz.int.inf.*`, which depends
#'     on `lambda.z` directly, or `aucinf.*`) are still excluded.  The IV AUCs
#'     and AUMCs to last or all (`aucivlast`, `aucivall`, `aucivint.last`,
#'     `aucivint.all`, and the matching `aumciv*`) and parameters calculated
#'     only from them are excluded by half-life QC rules only when `lambda.z`
#'     entered the calculation to extrapolate before a later IV bolus (recorded
#'     as `"Extrapolation: half-life"` in `PPANMETH`).
#' @section Tmax coverage:
#'
#'   `exclude_nca_tmax_coverage()` compares each subject's samples with the
#'   Tmax values of its group; it flags a subject whose samples miss the usual
#'   Tmax times, and excludes only beyond the outer fences.  The group is the
#'   summary group of [summary.PKNCAresults()]:  every grouping column except
#'   the subject, with the interval start and end (so each part, treatment,
#'   analyte, and interval is its own group).  From the first and third
#'   quartiles of the Tmax values of every subject in the group (the subject
#'   being judged included), Tukey's inner fences are the quartiles extended
#'   by `k_warn` times the interquartile range, and the outer fences by
#'   `k_exclude` times it.  The quartiles are those of
#'   `stats::quantile(type = 7)`, the default type; with few subjects, the
#'   types differ (Tmax values of 1, 1, 2, 2, 1, and 8 give a third quartile
#'   of 2 with type 7, 3.5 with type 6, and 2.5 with type 8).  Tmax values
#'   that are missing or already excluded are not used.  The ranges never
#'   start before the interval start, where a reported range starts when its
#'   lower fence is below it.  Each range `[a, b]` (inner and outer) is then
#'   widened by the relative tolerance `range_tolerance` (default `0.1`, 10%)
#'   to `[a * (1 - range_tolerance), b * (1 + range_tolerance)]`, for actual
#'   and nominal times alike (`range_tolerance = 0` applies no widening), so
#'   small sampling deviations are kept for a shared Tmax after the interval
#'   start.  When a range is `0` to `0` (at the interval start) and
#'   `range_tolerance > 0`, a subject for whom a sample at the interval start
#'   counts is still kept if its earliest sample after `0` comes before the
#'   group's next sampling time after `0` (the earliest post-start sample of
#'   the other subjects sampled at `0`, on the same time basis); a subject
#'   first sampled at or after that time is judged against `0` to `0`.
#'   The exclusion reasons, warnings, and messages show the widened range.  A
#'   sample at the interval start counts when the results have no dosing data
#'   (or the subject has no dose at or before the interval start), or when that
#'   dose is an intravascular bolus (route intravascular and no duration or a
#'   duration of zero in [PKNCAdose()]); after an extravascular dose or an
#'   intravascular infusion, it is taken as predose and does not count.
#'
#'   The samples are the concentration rows with an actual time within the
#'   interval (the rows that [pk.nca()] used) that have a concentration and
#'   are not excluded.  When the concentration data have a nominal time
#'   (`time.nominal` in [PKNCAconc()]), the samples are placed by their
#'   nominal time minus the interval start, so the nominal times must share
#'   the origin of the interval times (for example, the nominal time since the
#'   first dose); otherwise, they are placed by their actual time.  The
#'   Tmax values are placed the same way:  with nominal times, a subject's
#'   Tmax is the nominal time of the sample it was found at, so an offset
#'   between the actual and nominal times moves the fences and the samples
#'   together.  A subject whose Tmax sample has no nominal time does not enter
#'   the fences, and a subject whose samples in the interval have no nominal
#'   time at all is not judged, with a
#'   `pknca_message_tmax_coverage_no_nominal_subject` message.  Times are
#'   never converted between units, and the time unit is only used in the
#'   text.
#'
#'   * A subject with no sample within the outer fences is excluded:  every
#'     parameter of that interval is excluded with a reason that gives the
#'     outer range and the subject's sample nearest to it.
#'   * A subject with a sample within the outer fences but none within the
#'     inner fences is flagged as a possible data issue and not excluded:  a
#'     `pknca_warning_tmax_coverage_outlier` warning has the fields `group` (a
#'     one-row data.frame with the group and subject), `tmax_range` (the inner
#'     range, relative to the interval start), and `nearest_sample` (the
#'     subject's sample nearest to it, relative to the interval start).
#'   * With nominal times, a subject with a sample within the inner fences
#'     that is missing some of the group's nominal times within them (see
#'     [pknca_missing_samples()]) gets a `pknca_message_tmax_coverage_partial`
#'     message that Cmax and Tmax may be unreliable.  Its fields are `group`,
#'     `tmax_range`, `time_nominal_missing`, and `reason` (as in
#'     [pknca_missing_samples()]).  Without nominal times, there is no
#'     schedule to compare with, and no message is given.
#'   * The warnings and messages can be caught with [withCallingHandlers()].
#'   * A group with fewer than `min_subjects` subjects with a Tmax on the
#'     basis of the fences (one subject, for example) is not checked, and a
#'     `pknca_message_tmax_coverage_few_subjects` message says so once per
#'     group.  Quartiles of fewer than four values describe the spread of the
#'     group poorly.
#'   * When the nominal times disagree with the interval, the group is not
#'     checked, and a `pknca_warning_tmax_coverage_no_nominal` warning says so
#'     once per group.  They disagree when no nominal time of the group is
#'     after the interval start, when most samples of the group with an
#'     actual time in the interval have a nominal time outside it, or when a
#'     subject's nominal times go back to the start of its schedule while its
#'     actual times increase within the interval, as when the nominal times
#'     restart at each dose.
#'   * Sparse data have one Tmax per group, from the mean profile, so they are
#'     not checked, and a `pknca_message_tmax_coverage_sparse` message says so
#'     once per call to [exclude()].
#' @examples
#' my_conc <- PKNCAconc(data.frame(conc=1.1^(3:0),
#'                                 time=0:3,
#'                                 subject=1),
#'                      conc~time|subject)
#' my_data <- PKNCAdata(my_conc,
#'                      intervals=data.frame(start=0, end=Inf,
#'                                           aucinf.obs=TRUE,
#'                                           aucpext.inf.obs=TRUE))
#' my_result <- pk.nca(my_data)
#' my_result_excluded <- exclude(my_result,
#'                               FUN=exclude_nca_max.aucinf.pext())
#' as.data.frame(my_result_excluded)
#' @name exclude_nca
#' @family Result exclusions
NULL

#' Register an automatic NCA result exclusion rule
#'
#' Each `exclude_nca_*()` factory is registered right after its definition (so
#' this is defined first in the file), the way interval columns are registered
#' with [add.interval.col()].  The registry holds only what the factory cannot
#' say about itself, its descriptions; the parameters a rule can exclude and
#' the options it uses are read from the function the factory returns (see
#' `exclude_nca_describe()`).
#'
#' The registration is the only place the descriptions are written:  the
#' factory's documentation is generated from it with
#' `@eval pknca_rd_exclude_rule()`, so the descriptions are plain text (they
#' are shown as they are by [pknca_exclude_rules()]).
#'
#' @param name The name of the exported factory function
#' @param description The one-line description ("Exclude based on ...")
#' @param arguments A named character vector with the description of each
#'   argument of the factory, named by argument
#' @param parameters Character vector of NCA parameters the rule reads from
#'   the results (empty when the parameter is chosen by an argument)
#' @returns `NULL`, invisibly
#' @keywords Internal
#' @noRd
pknca_register_exclude_rule <- function(
  name,
  description,
  arguments = character(),
  parameters = character()
) {
  checkmate::assert_string(name, pattern = "^exclude_nca_")
  checkmate::assert_string(description, pattern = "^Exclude based on ")
  checkmate::assert_character(
    arguments, min.chars = 1, any.missing = FALSE, names = "unique"
  )
  checkmate::assert_character(parameters, min.chars = 1, any.missing = FALSE)
  current <- get("exclude_rules", envir = .PKNCAEnv)
  current[[name]] <- list(
    description = description,
    arguments = arguments,
    parameters = parameters
  )
  assign("exclude_rules", current, envir = .PKNCAEnv)
  invisible(NULL)
}

#' Get a threshold from PKNCA.options(), remembering which option it came from
#'
#' @param name The option name
#' @returns The option value, with the option name in its `pknca_option`
#'   attribute, which [exclude_nca_by_param()] records on the exclusion
#'   function and `exclude_nca_resolve_threshold()` uses to look up the value
#'   recorded by [pk.nca()]
#' @keywords Internal
#' @noRd
exclude_nca_option <- function(name) {
  structure(PKNCA.options(name), pknca_option = name)
}

#' Resolve an exclusion threshold against the results object
#'
#' An explicit threshold has no `pknca_option` attribute and is returned
#' unchanged.  An option-backed threshold (from `exclude_nca_option()`) reads
#' the recorded value from `object$data$options` (validated via
#' [PKNCA.choose.option()]) when present, and otherwise uses the global value
#' captured when the rule was created.
#'
#' @param threshold A numeric threshold (possibly marked with `pknca_option`)
#'   or `NULL`
#' @param object The `PKNCAresults` object passed by [exclude()], or `NULL`
#' @returns The numeric threshold to apply, or `NULL`
#' @keywords Internal
#' @noRd
exclude_nca_resolve_threshold <- function(threshold, object = NULL) {
  opt_name <- attr(threshold, "pknca_option", exact = TRUE)
  if (is.null(opt_name)) {
    return(threshold)
  }
  opts <-
    if (is.list(object) && is.list(object$data)) {
      object$data$options
    }
  if (is.list(opts) && opt_name %in% names(opts)) {
    return(
      suppressWarnings(
        PKNCA.choose.option(
          name = opt_name,
          options = unmark_pknca_options(opts)
        )
      )
    )
  }
  attr(threshold, "pknca_option") <- NULL
  threshold
}

#' Record what an exclusion function can exclude and the options it uses
#'
#' @param fun The exclusion function that a factory returns
#' @param affected The parameters it can exclude
#' @param options The `PKNCA.options()` names its thresholds came from
#' @param judged_by Optional named list mapping each parameter the rule reads
#'   to the parameters it judges
#' @returns `fun` with the attributes `pknca_affected_parameters`,
#'   `pknca_options`, and (when supplied) `pknca_judged_by`
#' @keywords Internal
#' @noRd
exclude_nca_describe <- function(
  fun,
  affected,
  options = character(),
  judged_by = NULL
) {
  attr(fun, "pknca_affected_parameters") <- sort(unique(as.character(affected)))
  attr(fun, "pknca_options") <- sort(unique(as.character(options)))
  if (!is.null(judged_by)) {
    attr(fun, "pknca_judged_by") <- judged_by
  }
  fun
}

#' The judging-parameter map of an exclusion function
#'
#' @inheritParams exclude_nca_affected_parameters
#' @returns A named list mapping each parameter the rule reads to the
#'   parameters it judges, or `NULL` when the function does not carry one
#' @keywords Internal
#' @noRd
exclude_nca_judged_by <- function(fun) {
  attr(fun, "pknca_judged_by", exact = TRUE)
}

#' The parameters an exclusion function can exclude
#'
#' @param fun A function returned by an `exclude_nca_*()` factory
#' @returns A sorted character vector of parameter names
#' @keywords Internal
#' @noRd
exclude_nca_affected_parameters <- function(fun) {
  attr(fun, "pknca_affected_parameters", exact = TRUE)
}

#' The PKNCA options that an exclusion function's thresholds came from
#'
#' @inheritParams exclude_nca_affected_parameters
#' @returns A sorted character vector of option names (empty when every
#'   threshold was given)
#' @keywords Internal
#' @noRd
exclude_nca_options_used <- function(fun) {
  attr(fun, "pknca_options", exact = TRUE)
}

# Parameters that half-life QC exclusion rules (span.ratio, r.squared,
# adj.r.squared, tobit.residual, adj.tobit.residual) can exclude.
#
# Interval AUCs and AUMCs that extrapolate with the half-life (aucint.inf.*,
# aumcint.inf.*, aucivint.inf.*, aumcivint.inf.*) and any parameter reached from
# half.life only through them (such as cl.int.inf.*, cav.int.inf.*,
# mrt.int.inf.*, vss.int.inf.*, kel.int.inf.*, thalf.eff.int.inf.*, and any
# newly registered parameter built on them) are never excluded by half-life QC
# rules:  a poor half-life fit can still give good extrapolation over the short
# span after Tlast within a finite interval.  Parameters that also depend on the
# half-life by another route (such as vz.int.inf.*, which depends on lambda.z
# directly, or aucinf.*) stay in the affected set.
#
# Computed from the parameter registry by searching the dependency graph from
# "half.life" with the interval AUC/AUMC roots removed, so any parameter
# reachable only through those roots is omitted while any parameter reachable by
# another route is kept.
# IV AUCs and AUMCs to last or all that take `lambda.z` only to extrapolate a
# gap before an interior IV bolus.  Half-life QC rules exclude them (and
# parameters reached from half.life only through them) only when their
# `PPANMETH` records `"Extrapolation: half-life"`.
exclude_nca_conditional_halflife_roots <- function(
  all_intervals = get.interval.cols()
) {
  grep(
    x = names(all_intervals),
    pattern = "^aum?civ(int\\.)?(last|all)$",
    value = TRUE
  )
}

# Parameters in a result slice `x` that depend on a conditional half-life root
# whose `PPANMETH` records that the half-life entered its result.
exclude_nca_halflife_used_deps <- function(x) {
  if (!("PPANMETH" %in% names(x)) || nrow(x) == 0L) {
    return(character(0))
  }
  all_intervals <- get.interval.cols()
  roots <- exclude_nca_conditional_halflife_roots(all_intervals)
  hl_tag <- paste0(pknca_extrap_method_prefix, pknca_extrap_method_halflife)
  used_roots <- unique(as.character(x$PPTESTCD[
    x$PPTESTCD %in% roots &
      grepl(hl_tag, as.character(x$PPANMETH), fixed = TRUE)
  ]))
  if (length(used_roots) == 0L) {
    return(character(0))
  }
  deps <- deps_union(used_roots, all_intervals)
  renames <- parameter_renames(all_intervals)
  unique(unlist(
    lapply(X = deps, FUN = parameter_and_deprecated_names, renames = renames)
  ))
}

# Extend a half-life QC rule's per-slice exclusion vector to conditional
# half-life roots (and their dependents) when half-life entered them.
exclude_nca_apply_halflife_conditional <- function(ret, x) {
  if (any(!is.na(ret))) {
    extra <- exclude_nca_halflife_used_deps(x)
    if (length(extra) > 0L) {
      reason <- ret[!is.na(ret)][1L]
      ret[is.na(ret) & x$PPTESTCD %in% extra] <- reason
    }
  }
  ret
}

# Wrap a half-life QC rule with runtime conditional exclusion while preserving
# its self-description attributes.
exclude_nca_halflife_conditional <- function(FUN) {
  ret_fun <- function(x, ...) {
    exclude_nca_apply_halflife_conditional(FUN(x, ...), x)
  }
  ret_fun <- exclude_nca_describe(
    ret_fun,
    affected = exclude_nca_affected_parameters(FUN),
    options = exclude_nca_options_used(FUN),
    judged_by = exclude_nca_judged_by(FUN)
  )
  attr(ret_fun, "pknca_halflife_conditional") <- TRUE
  ret_fun
}

# Search the dependency graph from `"half.life"` with `excluded_roots` removed.
pknca_halflife_deps_excluding <- function(
  excluded_roots, all_intervals = get.interval.cols()
) {
  # The dependency index is built from the full registry, so a companion
  # parameter (FUN = NA) depending on a removed root still resolves cleanly;
  # the search then runs on the subgraph without the omitted roots.
  index <- parameter_deps_index()
  keep <- setdiff(names(all_intervals), excluded_roots)
  mask_edge <- index$from %in% keep & index$to %in% keep
  index_keep <-
    list(
      fun_key = index$fun_key[keep],
      from = index$from[mask_edge],
      to = index$to[mask_edge]
    )
  sort(get.parameter.deps_helper_searchdeps("half.life", index_keep))
}

# Parameters whose dependency on half.life is not solely through conditional
# IV AUC/AUMC roots (cached in interval.cols_derived per registry state).
pknca_unconditional_halflife_params <- function() {
  all_intervals <- get.interval.cols()
  cached <- interval_cols_derived(all_intervals)$unconditional_halflife$params
  if (!is.null(cached)) {
    return(cached)
  }
  val <- pknca_halflife_deps_excluding(
    exclude_nca_conditional_halflife_roots(all_intervals),
    all_intervals = all_intervals
  )
  set_interval_cols_derived("unconditional_halflife", list(params = val))
  val
}

exclude_nca_halflife_affected_parameters <- function() {
  all_intervals <- get.interval.cols()
  # Every interval AUC and AUMC (aucint.*, aumcint.*, aucivint.*, aumcivint.*)
  # and the conditional IV AUC/AUMC roots (aucivlast, aucivall, aumcivlast,
  # aumcivall) are omitted from the static affected set.  Conditional roots are
  # added back per interval at run time when half-life entered their result.
  excluded_roots <- union(
    grep(x = names(all_intervals), pattern = "^aum?c(iv)?int\\.", value = TRUE),
    exclude_nca_conditional_halflife_roots(all_intervals)
  )
  pknca_halflife_deps_excluding(excluded_roots, all_intervals = all_intervals)
}

# Parameters (with their deprecated names) that only a Tobit or only a
# log-linear half-life fit reports.
exclude_nca_halflife_method_params <- function() {
  tobit <- c("tobit.residual", "adj.tobit.residual", "lambda.z.n.points.blq")
  log_linear <- c("r.squared", "adj.r.squared")
  renames <- parameter_renames()
  list(
    tobit = unique(unlist(
      lapply(
        X = tobit,
        FUN = parameter_and_deprecated_names,
        renames = renames
      )
    )),
    "log-linear" = unique(unlist(
      lapply(
        X = log_linear,
        FUN = parameter_and_deprecated_names,
        renames = renames
      )
    ))
  )
}

# Abort when the half-life method found in one group's results slice `x`
# disagrees with `expected_method`.  A slice without half-life fit rows, or
# with both parameter sets, is not rejected.
exclude_nca_check_halflife_method <- function(x, expected_method, rule_name, suggested_rules) {
  params <- exclude_nca_halflife_method_params()
  has_tobit <- any(x$PPTESTCD %in% params$tobit)
  has_log_linear <- any(x$PPTESTCD %in% params[["log-linear"]])
  actual_method <-
    if (has_tobit && !has_log_linear) {
      "tobit"
    } else if (has_log_linear && !has_tobit) {
      "log-linear"
    } else {
      NA_character_
    }
  if (!is.na(actual_method) && !identical(actual_method, expected_method)) {
    method_label <- c("log-linear" = "log-linear", "tobit" = "Tobit")
    rlang::abort(
      sprintf(
        "%s() applies to %s half-life results, but these results were fitted with the %s method; use %s instead.",
        rule_name,
        method_label[[expected_method]],
        method_label[[actual_method]],
        suggested_rules
      ),
      class = "pknca_error_exclude_halflife_method_mismatch",
      rule = rule_name,
      expected_method = expected_method,
      actual_method = actual_method
    )
  }
  invisible(NULL)
}

# Wrap a half-life exclusion function so that it rejects results fitted with the
# other half-life method while preserving its self-description attributes.
exclude_nca_halflife_method <- function(FUN, expected_method, rule_name, suggested_rules) {
  ret_fun <- function(x, ...) {
    exclude_nca_check_halflife_method(
      x = x,
      expected_method = expected_method,
      rule_name = rule_name,
      suggested_rules = suggested_rules
    )
    exclude_nca_apply_halflife_conditional(FUN(x, ...), x)
  }
  ret_fun <- exclude_nca_describe(
    ret_fun,
    affected = exclude_nca_affected_parameters(FUN),
    options = exclude_nca_options_used(FUN),
    judged_by = exclude_nca_judged_by(FUN)
  )
  attr(ret_fun, "pknca_halflife_conditional") <- TRUE
  ret_fun
}

#' @eval pknca_rd_exclude_rule("exclude_nca_span.ratio")
#' @export
exclude_nca_span.ratio <- function(min.span.ratio) {
  if (missing(min.span.ratio)) {
    min.span.ratio <- exclude_nca_option("min.span.ratio")
  }
  exclude_nca_halflife_conditional(
    exclude_nca_by_param(
      parameter = "span.ratio",
      min_thr = min.span.ratio,
      affected_parameters = exclude_nca_halflife_affected_parameters()
    )
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_span.ratio",
  description = "Exclude based on the half-life span ratio",
  arguments =
    c(
      min.span.ratio = paste(
        "The minimum acceptable span ratio; if not provided, uses the",
        '"min.span.ratio" option recorded by pk.nca(), or',
        'PKNCA.options("min.span.ratio") when the rule is created.'
      )
    ),
  parameters = "span.ratio"
)

has_infusion_route <- function(route_vec) {
  "iv_infusion" %in% route_vec
}

# Parameters judged by plain `aucpext.inf.*`: everything depending on
# `plain_param` except bolus-only IV parameters (those that do not apply to
# infusions, such as `aucivinf.*` and `cl.iv.inf.*`), which are judged by
# `aucivpext.inf.*` alone.  All-IV parameters (such as `mrt.iv.inf.*` and
# `vss.iv.inf.*`) stay in both sets so `aucpext.inf.*` judges them on infusions
# and `aucivpext.inf.*` takes precedence on boluses when present and non-NA.
exclude_nca_plain_aucinf_deps <- function(plain_param, iv_param, routes) {
  iv_deps <- get.parameter.deps(iv_param)
  infusion_iv <- iv_deps[
    vapply(X = routes[iv_deps], FUN = has_infusion_route, FUN.VALUE = TRUE)
  ]
  bolus_only_iv <- setdiff(iv_deps, infusion_iv)
  setdiff(get.parameter.deps(plain_param), bolus_only_iv)
}

#' @eval pknca_rd_exclude_rule("exclude_nca_max.aucinf.pext")
#' @export
exclude_nca_max.aucinf.pext <- function(max.aucinf.pext) {
  if (missing(max.aucinf.pext)) {
    max.aucinf.pext <- exclude_nca_option("max.aucinf.pext")
  }
  routes <- classify_routes(get.interval.cols())
  plain_obs_deps <- exclude_nca_plain_aucinf_deps(
    "aucinf.obs", "aucivinf.obs", routes
  )
  plain_pred_deps <- exclude_nca_plain_aucinf_deps(
    "aucinf.pred", "aucivinf.pred", routes
  )
  iv_obs_deps <- get.parameter.deps("aucivinf.obs")
  iv_pred_deps <- get.parameter.deps("aucivinf.pred")
  dual_obs <- intersect(plain_obs_deps, iv_obs_deps)
  dual_pred <- intersect(plain_pred_deps, iv_pred_deps)
  exc_obs <-
    exclude_nca_by_param(
      parameter = "aucpext.inf.obs",
      max_thr = max.aucinf.pext,
      affected_parameters = plain_obs_deps
    )
  exc_pred <-
    exclude_nca_by_param(
      parameter = "aucpext.inf.pred",
      max_thr = max.aucinf.pext,
      affected_parameters = plain_pred_deps
    )
  exc_iv_obs <-
    exclude_nca_by_param(
      parameter = "aucivpext.inf.obs",
      max_thr = max.aucinf.pext,
      affected_parameters = iv_obs_deps
    )
  exc_iv_pred <-
    exclude_nca_by_param(
      parameter = "aucivpext.inf.pred",
      max_thr = max.aucinf.pext,
      affected_parameters = iv_pred_deps
    )
  ret_fun <- function(x, object = NULL, ...) {
    limit <- exclude_nca_resolve_threshold(max.aucinf.pext, object = object)
    res_obs <- exc_obs(x, object = object, ...)
    if (any(x$PPTESTCD == "aucivpext.inf.obs" & !is.na(x$PPORRES))) {
      res_obs[x$PPTESTCD %in% dual_obs] <- NA_character_
    }
    res_pred <- exc_pred(x, object = object, ...)
    if (any(x$PPTESTCD == "aucivpext.inf.pred" & !is.na(x$PPORRES))) {
      res_pred[x$PPTESTCD %in% dual_pred] <- NA_character_
    }
    res_plain <- dplyr::coalesce(res_obs, res_pred)
    if (any(!is.na(res_plain))) {
      res_plain[!is.na(res_plain)] <- sprintf("aucpext > %g", limit)
    }
    res_iv <- dplyr::coalesce(
      exc_iv_obs(x, object = object, ...),
      exc_iv_pred(x, object = object, ...)
    )
    if (any(!is.na(res_iv))) {
      res_iv[!is.na(res_iv)] <- sprintf("aucivpext > %g", limit)
    }
    dplyr::coalesce(res_iv, res_plain)
  }
  exclude_nca_describe(
    ret_fun,
    affected = c(
      exclude_nca_affected_parameters(exc_obs),
      exclude_nca_affected_parameters(exc_pred),
      exclude_nca_affected_parameters(exc_iv_obs),
      exclude_nca_affected_parameters(exc_iv_pred)
    ),
    options = c(
      exclude_nca_options_used(exc_obs),
      exclude_nca_options_used(exc_pred),
      exclude_nca_options_used(exc_iv_obs),
      exclude_nca_options_used(exc_iv_pred)
    ),
    judged_by = c(
      exclude_nca_judged_by(exc_obs),
      exclude_nca_judged_by(exc_pred),
      exclude_nca_judged_by(exc_iv_obs),
      exclude_nca_judged_by(exc_iv_pred)
    )
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_max.aucinf.pext",
  description = paste(
    "Exclude based on the percent of AUC extrapolated to infinity",
    "(observed and predicted, plain and IV bolus)"
  ),
  arguments =
    c(
      max.aucinf.pext = paste(
        "The maximum acceptable percent AUC extrapolation for",
        "aucpext.inf.obs, aucpext.inf.pred, aucivpext.inf.obs, and",
        "aucivpext.inf.pred; if not provided, uses the",
        '"max.aucinf.pext" option recorded by pk.nca(), or',
        'PKNCA.options("max.aucinf.pext") when the rule is created.'
      )
    ),
  parameters = c(
    "aucpext.inf.obs",
    "aucpext.inf.pred",
    "aucivpext.inf.obs",
    "aucivpext.inf.pred"
  )
)

#' @eval pknca_rd_exclude_rule("exclude_nca_count_conc_measured")
#' @export
exclude_nca_count_conc_measured <- function(min_count, exclude_param_pattern = c("^aucall", "^aucinf", "^aucint", "^auciv", "^auclast", "^aumc", "^sparse_auc")) {
  all_parameters <- names(get.interval.cols())
  affected_parameters_base <-
    sort(unique(unlist(
      lapply(
        X = exclude_param_pattern,
        FUN = grep,
        x = all_parameters,
        value = TRUE
      )
    )))
  affected_parameters <-
    sort(unique(unlist(
      lapply(
        X = affected_parameters_base,
        FUN = get.parameter.deps
      )
    )))
  exclude_nca_by_param(
    parameter = "count.conc.measured",
    min_thr = min_count,
    affected_parameters = affected_parameters
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_count_conc_measured",
  description = "Exclude based on the count of concentrations measured and not below the lower limit of quantification (affects AUC and AUMC parameters)",
  arguments =
    c(
      min_count = "Minimum number of measured concentrations",
      exclude_param_pattern = "Character vector of regular expression patterns to exclude"
    ),
  parameters = "count.conc.measured"
)

#' @eval pknca_rd_exclude_rule("exclude_nca_min.hl.r.squared")
#' @export
exclude_nca_min.hl.r.squared <- function(min.hl.r.squared) {
  if (missing(min.hl.r.squared)) {
    min.hl.r.squared <- exclude_nca_option("min.hl.r.squared")
  }
  exclude_nca_halflife_method(
    exclude_nca_by_param(
      parameter = "r.squared",
      min_thr = min.hl.r.squared,
      affected_parameters = exclude_nca_halflife_affected_parameters()
    ),
    expected_method = "log-linear",
    rule_name = "exclude_nca_min.hl.r.squared",
    suggested_rules = "exclude_nca_max.hl.tobit.residual() or exclude_nca_max.hl.adj.tobit.residual()"
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_min.hl.r.squared",
  description = "Exclude based on half-life r-squared",
  arguments =
    c(
      min.hl.r.squared = paste(
        "The minimum acceptable r-squared value for half-life; if not",
        'provided, uses the "min.hl.r.squared" option recorded by',
        'pk.nca(), or PKNCA.options("min.hl.r.squared") when the rule',
        "is created."
      )
    ),
  parameters = "r.squared"
)

#' @eval pknca_rd_exclude_rule("exclude_nca_min.hl.adj.r.squared")
#' @export
exclude_nca_min.hl.adj.r.squared <- function(min.hl.adj.r.squared = 0.9) {
  exclude_nca_halflife_method(
    exclude_nca_by_param(
      parameter = "adj.r.squared",
      min_thr = min.hl.adj.r.squared,
      affected_parameters = exclude_nca_halflife_affected_parameters()
    ),
    expected_method = "log-linear",
    rule_name = "exclude_nca_min.hl.adj.r.squared",
    suggested_rules = "exclude_nca_max.hl.adj.tobit.residual() or exclude_nca_max.hl.tobit.residual()"
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_min.hl.adj.r.squared",
  description = "Exclude based on half-life adjusted r-squared",
  arguments =
    c(min.hl.adj.r.squared = "The minimum acceptable adjusted r-squared for half-life (uses 0.9 if not provided)."),
  parameters = "adj.r.squared"
)

#' @eval pknca_rd_exclude_rule("exclude_nca_max.hl.tobit.residual")
#' @export
exclude_nca_max.hl.tobit.residual <- function(max.hl.tobit.residual = NA) {
  checkmate::assert_number(max.hl.tobit.residual, lower = 0, finite = TRUE, na.ok = TRUE)
  max_thr <- if (is.na(max.hl.tobit.residual)) NULL else max.hl.tobit.residual
  exclude_nca_halflife_method(
    exclude_nca_by_param(
      parameter = "tobit.residual",
      max_thr = max_thr,
      affected_parameters = exclude_nca_halflife_affected_parameters()
    ),
    expected_method = "tobit",
    rule_name = "exclude_nca_max.hl.tobit.residual",
    suggested_rules = "exclude_nca_min.hl.r.squared() or exclude_nca_min.hl.adj.r.squared()"
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_max.hl.tobit.residual",
  description = "Exclude based on half-life Tobit residual standard deviation",
  arguments =
    c(max.hl.tobit.residual = "The maximum acceptable Tobit residual standard deviation for half-life (NA, the default, excludes nothing)."),
  parameters = "tobit.residual"
)

#' @eval pknca_rd_exclude_rule("exclude_nca_max.hl.adj.tobit.residual")
#' @export
exclude_nca_max.hl.adj.tobit.residual <- function(max.hl.adj.tobit.residual = NA) {
  checkmate::assert_number(max.hl.adj.tobit.residual, lower = 0, finite = TRUE, na.ok = TRUE)
  max_thr <- if (is.na(max.hl.adj.tobit.residual)) NULL else max.hl.adj.tobit.residual
  exclude_nca_halflife_method(
    exclude_nca_by_param(
      parameter = "adj.tobit.residual",
      max_thr = max_thr,
      affected_parameters = exclude_nca_halflife_affected_parameters()
    ),
    expected_method = "tobit",
    rule_name = "exclude_nca_max.hl.adj.tobit.residual",
    suggested_rules = "exclude_nca_min.hl.adj.r.squared() or exclude_nca_min.hl.r.squared()"
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_max.hl.adj.tobit.residual",
  description = "Exclude based on half-life adjusted Tobit residual standard deviation",
  arguments =
    c(max.hl.adj.tobit.residual = "The maximum acceptable adjusted Tobit residual standard deviation for half-life (NA, the default, excludes nothing)."),
  parameters = "adj.tobit.residual"
)

#' @eval pknca_rd_exclude_rule("exclude_nca_tmax_early")
#' @export
exclude_nca_tmax_early <- function(tmax_early = 0) {

    exc_fun <- exclude_nca_by_param(
      parameter = "tmax",
      min_thr = tmax_early,
      # start and end are interval columns, never result parameters
      affected_parameters = setdiff(names(get.interval.cols()), c("start", "end"))
    )

    ret_fun <- function(x, ...) {
    # Get the exclusion messages
    ret <- exc_fun(x, ...)
    # Add the special annotation for tmax_early cases (if not already annotated)
    tmax_cases <- grepl(pattern = "^tmax < ", x = ret)
    tmax_already_annotated <- grepl("(likely missed dose, insufficient PK samples, or PK sample swap)", x = ret, fixed = TRUE)
    ret <- ifelse(
        test = tmax_cases & !tmax_already_annotated & !is.na(ret),
        yes = gsub(
          pattern = paste0("^tmax < ", tmax_early),
          replacement = paste0("tmax < ", tmax_early, " (likely missed dose, insufficient PK samples, or PK sample swap)"),
          x = ret
        ),
        no = ret
      )
    ret
    }
    exclude_nca_describe(
      ret_fun,
      affected = exclude_nca_affected_parameters(exc_fun),
      options = exclude_nca_options_used(exc_fun),
      judged_by = exclude_nca_judged_by(exc_fun)
    )
}
pknca_register_exclude_rule(
  name = "exclude_nca_tmax_early",
  description = "Exclude based on implausibly early Tmax (a Tmax below tmax_early; the default of 0 excludes only a negative Tmax, so use exclude_nca_tmax_0() to exclude a Tmax of 0 as well)",
  arguments =
    c(tmax_early = "The time for Tmax which is considered too early to be a valid NCA result; a Tmax below it is excluded (a Tmax equal to it is not)"),
  parameters = "tmax"
)

#' @eval pknca_rd_exclude_rule("exclude_nca_tmax_0")
#' @export
exclude_nca_tmax_0 <- function() {
  exc_fun <- exclude_nca_tmax_early(1e-99)
  ret_fun <- function(x, ...) {
    ret <- exc_fun(x, ...)

    # Replace the messages
    ret <- gsub(
      pattern = "^tmax < 1e-99",
      replacement = "tmax <= 0",
      x = ret
    )
    ret
  }
  exclude_nca_describe(
    ret_fun,
    affected = exclude_nca_affected_parameters(exc_fun),
    options = exclude_nca_options_used(exc_fun),
    judged_by = exclude_nca_judged_by(exc_fun)
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_tmax_0",
  description = "Exclude based on a Tmax of 0 or less (unlike exclude_nca_tmax_early() with its default of 0, which excludes only a Tmax below 0)",
  parameters = "tmax"
)


#' @eval pknca_rd_exclude_rule("exclude_nca_tmax_coverage")
#' @export
exclude_nca_tmax_coverage <- function(
  min_subjects = 4,
  k_warn = 1.5,
  k_exclude = 3,
  range_tolerance = 0.1
) {
  checkmate::assert_int(min_subjects, lower = 2)
  checkmate::assert_number(k_warn, lower = 0, finite = TRUE)
  checkmate::assert_number(k_exclude, lower = k_warn, finite = TRUE)
  assert_number_between(
    range_tolerance,
    lower_eq = 0,
    upper = 1,
    finite = TRUE
  )
  affected_parameters <- setdiff(names(get.interval.cols()), c("start", "end"))
  # The inputs shared by the subjects of one exclude() call, and each group's
  # verdicts, are kept here so that each is computed once per call
  cache <- new.env(parent = emptyenv())
  ret_fun <- function(x, object, ...) {
    exclude_nca_tmax_coverage_subject(
      x = x,
      object = object,
      settings = list(
        min_subjects = min_subjects,
        k_warn = k_warn,
        k_exclude = k_exclude,
        range_tolerance = range_tolerance
      ),
      affected_parameters = affected_parameters,
      cache = cache
    )
  }
  exclude_nca_describe(
    ret_fun,
    affected = affected_parameters,
    judged_by = list(tmax = affected_parameters)
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_tmax_coverage",
  description = paste(
    "Exclude based on whether a subject has a sample within Tukey's fences",
    "around the Tmax values of its group (widened by range_tolerance); the",
    "rule flags a subject with no sample within the inner fences, and",
    "excludes only a subject with no sample within the outer fences"
  ),
  arguments =
    c(
      min_subjects = "The fewest subjects with a Tmax in a group for the group to be checked (smaller groups are not checked, with a message)",
      k_warn = "The multiple of the interquartile range that sets the inner fences; a subject with no sample within them gets a warning",
      k_exclude = paste(
        "The multiple of the interquartile range that sets the outer fences",
        "(at least k_warn); a subject with no sample within them is excluded"
      ),
      range_tolerance = paste(
        "The relative tolerance (at least 0 and less than 1, default 0.1)",
        "that widens each Tmax range by lowering its start by this fraction",
        "and raising its end by this fraction; when a range is 0 to 0 and a",
        "sample at the interval start counts (an intravascular bolus or no",
        "dosing data), a positive value keeps a subject first sampled before",
        "the group's next sampling time after 0, and 0 switches both off"
      )
    ),
  parameters = "tmax"
)

#' Judge the Tmax coverage of one subject and interval
#'
#' [exclude()] calls the rule once for each subject and interval.  The inputs
#' that every subject shares are prepared on the first call for an object, and
#' the verdicts of a whole group on the first call for a subject of that group;
#' later calls look their verdict up.  A call for a subject and interval that
#' was already seen starts a new [exclude()] call, so the cache is prepared
#' again and the group-level messages and warnings are given again.
#'
#' @param x The results of one subject and interval (one group of
#'   [exclude()])
#' @param object The PKNCAresults object
#' @param settings A list of the `min_subjects`, `k_warn`, `k_exclude`, and
#'   `range_tolerance` arguments of [exclude_nca_tmax_coverage()]
#' @param affected_parameters The parameters that an exclusion applies to
#' @param cache The environment that holds the prepared inputs and verdicts
#' @returns The exclusion reasons for the rows of `x`
#' @keywords Internal
#' @noRd
exclude_nca_tmax_coverage_subject <- function(x, object, settings, affected_parameters, cache) {
  if (!inherits(object, "PKNCAresults")) {
    rlang::abort(
      "exclude_nca_tmax_coverage() checks NCA results; use it with exclude() on a PKNCAresults object",
      class = "pknca_error_tmax_coverage_not_results"
    )
  }
  ret <- rep(NA_character_, nrow(x))
  idx_tmax <- which(x$PPTESTCD == "tmax")
  if (length(idx_tmax) > 1) {
    rlang::abort(
      "Should not see more than one tmax (please report this as a bug)",
      class = "pknca_error_internal_duplicate_parameter"
    )
  }
  # identical() first compares the objects' addresses, so it is quick for the
  # object that exclude() gives to every call
  if (!identical(cache$object, object)) {
    exclude_nca_tmax_coverage_prepare(object = object, cache = cache)
  }
  call_key <- pknca_interval_group_key(x[1, , drop = FALSE], cache$call_cols)
  if (exists(call_key, envir = cache$seen, inherits = FALSE)) {
    exclude_nca_tmax_coverage_prepare(object = object, cache = cache)
  }
  assign(call_key, TRUE, envir = cache$seen)
  if (cache$sparse) {
    return(ret)
  }
  # A subject without a usable Tmax of its own is not judged
  if (length(idx_tmax) == 0 || is.na(x$PPORRES[idx_tmax]) || !(x[[object$columns$exclude]][idx_tmax] %in% c(NA, ""))) {
    return(ret)
  }
  current <- x[idx_tmax, , drop = FALSE]
  group_key <- pknca_interval_group_key(current, cache$summary_group_cols)
  if (is.null(cache$groups[[group_key]])) {
    cache$groups[[group_key]] <-
      exclude_nca_tmax_coverage_group(current = current, group_key = group_key, settings = settings, cache = cache)
  }
  verdict <- cache$groups[[group_key]][[pknca_interval_group_key(current, cache$conc_group_cols)]]
  if (!is.null(verdict$reason)) {
    ret[x$PPTESTCD %in% affected_parameters] <- verdict$reason
  }
  if (!is.null(verdict$warning)) {
    do.call(rlang::warn, verdict$warning)
  }
  if (!is.null(verdict$message)) {
    do.call(rlang::inform, verdict$message)
  }
  ret
}

#' Prepare the inputs that every subject of an exclude() call shares
#'
#' @inheritParams exclude_nca_tmax_coverage_subject
#' @returns `NULL`, invisibly; `cache` is filled in
#' @keywords Internal
#' @noRd
exclude_nca_tmax_coverage_prepare <- function(object, cache) {
  # The inputs are built here and put into the cache together, so an error
  # partway through leaves the cache as it was (and it is prepared again on
  # the next call, since its object differs)
  prepared <- list(object = object, seen = new.env(parent = emptyenv()), groups = list())
  o_conc <- as_PKNCAconc(object)
  prepared$sparse <- is_sparse_pk(object)
  results <- as.data.frame(object)
  # The groups that exclude() calls the rule with
  prepared$call_cols <- exclude_group_cols(object)
  if (prepared$sparse) {
    rm(list = ls(cache), envir = cache)
    list2env(prepared, envir = cache)
    rlang::inform(
      "Tmax coverage is not checked for sparse data:  each group has one Tmax, from its mean profile",
      class = "pknca_message_tmax_coverage_sparse"
    )
    return(invisible(NULL))
  }
  prepared$subject_col <- o_conc$columns$subject
  prepared$conc_group_cols <- group_vars(o_conc)
  prepared$conc_peer_cols <- setdiff(prepared$conc_group_cols, prepared$subject_col)
  prepared$summary_group_cols <- get_summary_PKNCAresults_drop_group(object = object, drop_group = prepared$subject_col)

  all_tmax <- results[results$PPTESTCD == "tmax", , drop = FALSE]
  all_tmax <- all_tmax[!is.na(all_tmax$PPORRES) & all_tmax[[object$columns$exclude]] %in% c(NA, ""), , drop = FALSE]
  prepared$all_tmax <- all_tmax
  prepared$all_tmax_key <- pknca_interval_group_key(all_tmax, prepared$summary_group_cols)

  conc_data <- as.data.frame(o_conc)
  prepared$conc_data <- conc_data
  prepared$conc_excluded <- !is.na(normalize_exclude(o_conc))
  prepared$conc_peer_key <- pknca_interval_group_key(conc_data, prepared$conc_peer_cols)
  prepared$conc_col <- o_conc$columns$concentration
  prepared$actual_col <- o_conc$columns$time
  prepared$nominal_col <- o_conc$columns$time.nominal
  prepared$volume_col <- o_conc$columns[["volume"]]
  prepared$duration_col <- o_conc$columns$duration
  prepared$use_nominal <- !is.null(prepared$nominal_col)
  prepared$time_col <- if (prepared$use_nominal) prepared$nominal_col else prepared$actual_col
  prepared$time_type <- if (prepared$use_nominal) "nominal" else "actual"
  timeu <- pknca_cdisc_get_timeu_orig(object)
  prepared$unit_text <- if (is.na(timeu)) "" else paste0(" ", timeu)

  # The doses, to find each subject's route at the interval start
  o_dose <- as_PKNCAdose(object)
  prepared$has_dose <- !is.null(o_dose) && !identical(o_dose, NA)
  if (prepared$has_dose) {
    keep <- is.na(normalize_exclude(o_dose))
    dose_data <- as.data.frame(o_dose)[keep, , drop = FALSE]
    prepared$dose_key_cols <- intersect(
      unlist(o_dose$columns$groups),
      prepared$conc_group_cols
    )
    prepared$dose_key <- pknca_interval_group_key(
      dose_data, prepared$dose_key_cols
    )
    prepared$dose_time <-
      if (length(o_dose$columns$time) == 1L) {
        pknca_interval_bound_number(dose_data[[o_dose$columns$time]])
      } else {
        NULL
      }
    route_col <- getAttributeColumn(
      o_dose, attr_name = "route", warn_missing = character()
    )
    dur_col <- getAttributeColumn(
      o_dose, attr_name = "duration", warn_missing = character()
    )
    prepared$dose_route <-
      if (is.null(route_col)) NULL else route_col[[1L]][keep]
    prepared$dose_duration <-
      if (is.null(dur_col)) NULL else dur_col[[1L]][keep]
  }
  rm(list = ls(cache), envir = cache)
  list2env(prepared, envir = cache)
  invisible(NULL)
}

#' Does a sample at the interval start count toward a subject's coverage?
#'
#' It does when the results have no dosing data (or the subject has no dose at
#' or before the interval start), or when that dose is an intravascular bolus
#' (as [PKNCAdose()] records it:  route intravascular with no duration or a
#' duration of zero), since the concentration then peaks at the start.  After
#' an extravascular dose or an intravascular infusion, it is taken as predose
#' and does not count.
#'
#' @param subject The subject's Tmax row of the results
#' @param start The interval start
#' @inheritParams exclude_nca_tmax_coverage_subject
#' @returns `TRUE` or `FALSE`
#' @keywords Internal
#' @noRd
exclude_nca_tmax_coverage_start_counts <- function(subject, start, cache) {
  if (!cache$has_dose || is.null(cache$dose_route)) {
    return(TRUE)
  }
  subject_key <- pknca_interval_group_key(subject, cache$dose_key_cols)
  subject_idx <- which(cache$dose_key == subject_key)
  if (length(subject_idx) == 0L) {
    return(TRUE)
  }
  if (is.null(cache$dose_time)) {
    last_dose <- subject_idx
  } else {
    gov <- governing_dose_indices(
      dose_time = cache$dose_time[subject_idx],
      start = start,
      end = NA_real_
    )
    if (length(gov) == 0L) {
      return(TRUE)
    }
    last_dose <- subject_idx[gov]
  }
  dur <-
    if (is.null(cache$dose_duration)) NULL else cache$dose_duration[last_dose]
  identical(
    dose_route_for_intervals(
      route = cache$dose_route[last_dose],
      duration = dur
    ),
    "iv_bolus"
  )
}

#' The verdicts for every subject of one group and interval
#'
#' Messages and warnings about the whole group are given here, so once per
#' group in an exclude() call.
#'
#' @param current The tmax row of the first subject of the group to be judged
#' @param group_key The key of the group (see `pknca_interval_group_key()`)
#' @inheritParams exclude_nca_tmax_coverage_subject
#' @returns A list named by the subject's key (of the concentration grouping
#'   columns) with, for each subject, `reason` (the exclusion reason),
#'   `warning` (the arguments to [rlang::warn()]), and `message` (the arguments
#'   to [rlang::inform()]), each `NULL` when there is none; an empty list when
#'   the group is not checked
#' @keywords Internal
#' @noRd
exclude_nca_tmax_coverage_group <- function(current, group_key, settings, cache) {
  peers <- cache$all_tmax[cache$all_tmax_key == group_key, , drop = FALSE]
  group_text <- name_value_text(current[, cache$summary_group_cols, drop = FALSE])
  unit_text <- cache$unit_text
  start <- current$start
  end <- current$end
  # Times relative to the interval start are differences, which can differ
  # from the Tmax values in the last bits
  time_scale <- c(1, abs(start), abs(peers$PPORRES))
  if (is.finite(end)) {
    time_scale <- c(time_scale, abs(end))
  }
  tolerance <- sqrt(.Machine$double.eps) * max(time_scale)

  time_col <- cache$time_col
  conc_data <- cache$conc_data
  peer_key <- pknca_interval_group_key(current, cache$conc_peer_cols)
  is_group <- cache$conc_peer_key == peer_key
  # The samples of the interval are those that pk.nca() used, selected by
  # their actual time; with nominal times, they are then placed by those
  actual <- conc_data[[cache$actual_col]]
  in_interval <- is_group & !is.na(actual) & actual >= start - tolerance & actual <= end + tolerance
  if (cache$has_dose && is.finite(end)) {
    in_interval <- exclude_nca_tmax_coverage_drop_post_bolus(
      in_interval = in_interval, end = end, cache = cache
    )
  }
  if (cache$use_nominal) {
    mismatch <-
      exclude_nca_tmax_coverage_nominal_mismatch(
        cache = cache, is_group = is_group, in_interval = in_interval,
        start = start, end = end, tolerance = tolerance
      )
    if (!is.null(mismatch)) {
      rlang::warn(
        sprintf(
          "Tmax coverage is not checked for %s:  %s, so the nominal times may not share the origin of the actual times and the interval (%g to %g%s)",
          group_text, mismatch, start, end, unit_text
        ),
        class = "pknca_warning_tmax_coverage_no_nominal"
      )
      return(list())
    }
  }
  group_conc <- conc_data[in_interval, , drop = FALSE]
  group_excluded <- cache$conc_excluded[in_interval]
  subject_rows <- split(seq_len(nrow(group_conc)), pknca_interval_group_key(group_conc, cache$conc_group_cols))

  # Each subject's samples and Tmax, placed on one basis:  the nominal times
  # when there are any, and the actual times otherwise
  peer_subject_key <- pknca_interval_group_key(peers, cache$conc_group_cols)
  subjects <- vector(mode = "list", length = nrow(peers))
  for (idx_peer in seq_len(nrow(peers))) {
    rows <- subject_rows[[peer_subject_key[idx_peer]]]
    # pk.nca() skips intervals with no samples, so every peer has a row.
    if (is.null(rows)) rows <- integer() # nocov
    rows <- rows[!is.na(group_conc[[cache$conc_col]][rows]) & !group_excluded[rows]]
    subjects[[idx_peer]] <-
      exclude_nca_tmax_coverage_subject_samples(
        sample_conc = group_conc[rows, , drop = FALSE],
        tmax = peers$PPORRES[idx_peer],
        start = start,
        tolerance = tolerance,
        start_counts = exclude_nca_tmax_coverage_start_counts(
          subject = peers[idx_peer, , drop = FALSE],
          start = start,
          cache = cache
        ),
        cache = cache
      )
  }
  tmax_position <- vapply(X = subjects, FUN = "[[", "tmax_position", FUN.VALUE = 1)
  tmax_position <- tmax_position[!is.na(tmax_position)]
  if (length(tmax_position) < settings$min_subjects) {
    rlang::inform(
      sprintf(
        "Tmax coverage is not checked for %s:  %d subject(s) have a Tmax, fewer than the %d needed (min_subjects)",
        group_text, length(tmax_position), settings$min_subjects
      ),
      class = "pknca_message_tmax_coverage_few_subjects"
    )
    return(list())
  }
  # Type 7 is the default of stats::quantile(); with few subjects, the types
  # give different quartiles, so it is fixed here and in the documentation
  quartiles <- stats::quantile(tmax_position, probs = c(0.25, 0.75), names = FALSE, type = 7)
  iqr <- quartiles[2] - quartiles[1]
  # Samples before the interval start are not in the interval, so the ranges
  # start at the interval start at the earliest; each range is then widened
  # by the relative tolerance at its beginning and end
  widen <- c(1 - settings$range_tolerance, 1 + settings$range_tolerance)
  inner_range <-
    c(
      max(quartiles[1] - settings$k_warn * iqr, 0),
      quartiles[2] + settings$k_warn * iqr
    ) * widen
  outer_range <-
    c(
      max(quartiles[1] - settings$k_exclude * iqr, 0),
      quartiles[2] + settings$k_exclude * iqr
    ) * widen
  inner_text <-
    sprintf("%s time %g to %g%s after the interval start", cache$time_type, inner_range[1], inner_range[2], unit_text)
  outer_text <-
    sprintf("%s time %g to %g%s after the interval start", cache$time_type, outer_range[1], outer_range[2], unit_text)
  next_time_after_start <-
    if (
      settings$range_tolerance > 0 &&
        (all(abs(outer_range) <= tolerance) ||
          all(abs(inner_range) <= tolerance))
    ) {
      exclude_nca_tmax_next_time_after_start(
        subjects = subjects,
        tolerance = tolerance
      )
    } else {
      NA_real_
    }
  status_rows <- list()
  if (cache$use_nominal) {
    status <-
      pknca_nominal_sample_status(
        data = group_conc,
        group_cols = cache$conc_peer_cols,
        subject_col = cache$subject_col,
        nominal_col = cache$nominal_col,
        conc_col = cache$conc_col,
        excluded = group_excluded,
        complete = TRUE
      )
    status_rows <- split(seq_len(nrow(status)), pknca_interval_group_key(status, cache$conc_group_cols))
  }

  ret <- list()
  for (idx_peer in seq_len(nrow(peers))) {
    current_key <- peer_subject_key[idx_peer]
    subject_group <- as.data.frame(peers[idx_peer, unique(c(cache$summary_group_cols, cache$subject_col)), drop = FALSE])
    rownames(subject_group) <- NULL
    current_subject <- subjects[[idx_peer]]
    position <- current_subject$position
    start_counts <- current_subject$start_counts
    verdict <- list(reason = NULL, warning = NULL, message = NULL)
    if (current_subject$no_nominal) {
      verdict$message <-
        list(
          message =
            sprintf(
              "Tmax coverage is not checked for %s:  its samples in the interval have no nominal time",
              name_value_text(subject_group)
            ),
          class = "pknca_message_tmax_coverage_no_nominal_subject",
          group = subject_group
        )
      ret[[current_key]] <- verdict
      next
    }
    in_outer <-
      any(exclude_nca_tmax_in_range(
        position,
        tmax_range = outer_range,
        start_counts = start_counts,
        tolerance = tolerance
      )) ||
      exclude_nca_tmax_zero_range_covered(
        position = position,
        tmax_range = outer_range,
        start_counts = start_counts,
        next_time = next_time_after_start,
        range_tolerance = settings$range_tolerance,
        tolerance = tolerance
      )
    if (!in_outer) {
      nearest_text <-
        if (length(position) == 0 && !start_counts) {
          "no sample after the interval start"
        } else if (length(position) == 0) {
          "no sample in the interval"
        } else {
          sprintf(
            "nearest sample at %g%s",
            exclude_nca_tmax_coverage_nearest(position, outer_range),
            unit_text
          )
        }
      if (
        !start_counts &&
          current_subject$has_start_sample &&
          all(abs(outer_range) <= tolerance)
      ) {
        nearest_text <- paste0(
          nearest_text,
          "; sample at time 0 is taken as predose"
        )
      }
      verdict$reason <- sprintf(
        "no sample in the outer Tmax range of the group (%s, %s)",
        outer_text,
        nearest_text
      )
    } else if (
      !any(exclude_nca_tmax_in_range(
        position,
        tmax_range = inner_range,
        start_counts = start_counts,
        tolerance = tolerance
      )) &&
        !exclude_nca_tmax_zero_range_covered(
          position = position,
          tmax_range = inner_range,
          start_counts = start_counts,
          next_time = next_time_after_start,
          range_tolerance = settings$range_tolerance,
          tolerance = tolerance
        )
    ) {
      nearest_inner <- exclude_nca_tmax_coverage_nearest(position, inner_range)
      verdict$warning <-
        list(
          message =
            sprintf(
              "Possible data issue for %s:  no sample in the inner Tmax range of the group (%s, nearest sample at %g%s); not excluded, since a sample is in the outer range",
              name_value_text(subject_group), inner_text, nearest_inner, unit_text
            ),
          class = "pknca_warning_tmax_coverage_outlier",
          group = subject_group,
          tmax_range = inner_range,
          nearest_sample = nearest_inner
        )
    } else if (cache$use_nominal) {
      current_status <- status[status_rows[[current_key]], , drop = FALSE]
      missing_in_range <-
        current_status$status != "present" &
        exclude_nca_tmax_in_range(current_status[[cache$nominal_col]] - start, tmax_range = inner_range, start_counts = start_counts, tolerance = tolerance)
      if (any(missing_in_range)) {
        missing_times <- current_status[[cache$nominal_col]][missing_in_range]
        verdict$message <-
          list(
            message =
              sprintf(
                "Cmax and Tmax may be unreliable for %s:  no usable sample at nominal time %s%s, within the inner Tmax range of the group (%s)",
                name_value_text(subject_group),
                paste(sprintf("%g", missing_times), collapse = ", "),
                unit_text,
                inner_text
              ),
            class = "pknca_message_tmax_coverage_partial",
            group = subject_group,
            tmax_range = inner_range,
            time_nominal_missing = missing_times,
            reason = current_status$status[missing_in_range]
          )
      }
    }
    ret[[current_key]] <- verdict
  }
  ret
}

#' A subject's usable samples and Tmax, placed relative to the interval start
#'
#' With nominal times, the samples are placed by their nominal times, and the
#' Tmax by the nominal time of the sample it was found at (the usable sample
#' whose actual time is the interval start plus the Tmax; the first of them,
#' and the one with the highest concentration, when there are several).  The
#' fences and the samples are then on one basis, so an offset between the
#' actual and nominal times does not move one against the other.  Without
#' nominal times, both are actual times.
#'
#' @param sample_conc The subject's usable concentration rows in the interval
#' @param tmax The subject's Tmax (relative to the interval start)
#' @param start The interval start
#' @param tolerance The tolerance for comparing times
#' @param start_counts Does a sample at the interval start count (see
#'   `exclude_nca_tmax_coverage_start_counts()`)?
#' @inheritParams exclude_nca_tmax_coverage_subject
#' @returns A list with `position` (the sample times that count), `tmax_position`
#'   (the Tmax on the same basis, `NA` when its sample has no nominal time),
#'   `start_counts`, `has_start_sample` (does the subject have a sample at the
#'   interval start?), and `no_nominal` (does the subject have usable samples
#'   but none with a nominal time?)
#' @keywords Internal
#' @noRd
exclude_nca_tmax_coverage_subject_samples <- function(sample_conc, tmax, start, tolerance, start_counts, cache) {
  ret <- list(
    position = numeric(),
    tmax_position = tmax,
    start_counts = start_counts,
    has_start_sample = FALSE,
    no_nominal = FALSE
  )
  if (cache$use_nominal) {
    nominal <- sample_conc[[cache$nominal_col]]
    ret$no_nominal <- nrow(sample_conc) > 0 && all(is.na(nominal))
    at_tmax <- which(abs(sample_conc[[cache$actual_col]] - (start + tmax)) <= tolerance)
    ret$tmax_position <-
      if (length(at_tmax) == 0) {
        NA_real_
      } else {
        at_tmax <- at_tmax[which.max(sample_conc[[cache$conc_col]][at_tmax])]
        nominal[at_tmax] - start
      }
    position <- nominal - start
  } else {
    position <- sample_conc[[cache$actual_col]] - start
  }
  # Unscheduled samples have no nominal time to place them by
  position <- position[!is.na(position)]
  ret$has_start_sample <- any(abs(position) <= tolerance)
  if (!start_counts) {
    position <- position[position > tolerance]
  }
  ret$position <- position
  ret
}

#' The sample time nearest to a range
#'
#' @param position Sample times relative to the interval start
#' @param tmax_range The lower and upper bounds of the range
#' @returns The time in `position` nearest to the range (the first of equally
#'   near times), or `NA` when there is none
#' @keywords Internal
#' @noRd
exclude_nca_tmax_coverage_nearest <- function(position, tmax_range) {
  if (length(position) == 0) {
    return(NA_real_)
  }
  distance <- pmax(tmax_range[1] - position, position - tmax_range[2], 0)
  position[which.min(distance)]
}

#' Do the nominal times of a group disagree with its interval?
#'
#' The nominal times are compared with the interval as they are, so they must
#' share the origin of the actual times.  Nominal times relative to each dose
#' instead (restarting at every dose) disagree:  most samples whose actual time
#' is after the interval start then have a nominal time outside the interval,
#' no nominal time of the group is after the interval start at all, or, for an
#' interval with more than one dose, a subject's nominal times restart while
#' its actual times increase (see `pknca_nominal_restart_keys()`).
#'
#' @param is_group A logical vector:  is the concentration row in the group?
#' @param in_interval A logical vector:  is the concentration row in the group
#'   and the interval (by its actual time)?
#' @param start,end The interval
#' @param tolerance The tolerance for comparing times
#' @inheritParams exclude_nca_tmax_coverage_subject
#' @returns `NULL` when they agree, or text describing the disagreement
#' @keywords Internal
#' @noRd
exclude_nca_tmax_coverage_nominal_mismatch <- function(cache, is_group, in_interval, start, end, tolerance) {
  nominal <- cache$conc_data[[cache$nominal_col]][is_group]
  actual <- cache$conc_data[[cache$actual_col]][is_group]
  nominal_after_start <- !is.na(nominal) & nominal > start + tolerance & nominal <= end + tolerance
  if (!any(nominal_after_start)) {
    return("no nominal time of the group is after the interval start")
  }
  actual_after_start <- !is.na(actual) & actual > start + tolerance & actual <= end + tolerance
  outside <- actual_after_start & !is.na(nominal) & (nominal < start - tolerance | nominal > end + tolerance)
  # A few samples drawn near the interval bounds can disagree when the doses
  # were not given at their nominal times; most of them disagree when the
  # origins differ
  if (sum(outside) > sum(actual_after_start) / 2) {
    return(
      sprintf(
        "%d of the %d samples of the group with an actual time in the interval have a nominal time outside it",
        sum(outside), sum(actual_after_start)
      )
    )
  }
  restarts <-
    pknca_nominal_restart_keys(
      data = cache$conc_data[in_interval, , drop = FALSE],
      id_cols = cache$conc_group_cols,
      actual_col = cache$actual_col,
      nominal_col = cache$nominal_col
    )
  if (length(restarts) > 0) {
    return(
      sprintf(
        "the nominal times of %d subject(s) go back to the start of the schedule while the actual times increase within the interval",
        length(restarts)
      )
    )
  }
  NULL
}

#' Which times are within the Tmax range
#'
#' @param position Times relative to the interval start
#' @param tmax_range The lower and upper bounds of the range
#' @param start_counts Does a time at the interval start count (see
#'   `exclude_nca_tmax_coverage_start_counts()`)?
#' @param tolerance The tolerance for comparing times
#' @returns A logical vector, one value per `position`
#' @keywords Internal
#' @noRd
exclude_nca_tmax_in_range <- function(position, tmax_range, start_counts, tolerance) {
  position >= tmax_range[1] - tolerance &
    position <= tmax_range[2] + tolerance &
    (start_counts | position > tolerance)
}

# Drop post-bolus samples at `end` from `in_interval`, matching pk.nca().
exclude_nca_tmax_coverage_drop_post_bolus <- function(
  in_interval, end, cache
) {
  actual <- cache$conc_data[[cache$actual_col]]
  at_end <- which(in_interval & (time_same(actual, end) %in% TRUE))
  dose_at_end <-
    !is.na(cache$dose_time) & (time_same(cache$dose_time, end) %in% TRUE) &
    as.character(cache$dose_route) %in% "intravascular" &
    (is.na(cache$dose_duration) | cache$dose_duration %in% 0)
  if (length(at_end) == 0L || !any(dose_at_end)) return(in_interval)
  subj_keys <- pknca_interval_group_key(cache$conc_data, cache$conc_group_cols)
  dose_keys <- pknca_interval_group_key(cache$conc_data, cache$dose_key_cols)
  for (sk in unique(subj_keys[at_end])) {
    s_rows <- which(subj_keys == sk & !cache$conc_excluded)
    d_rows <- which(cache$dose_key == dose_keys[s_rows[1L]])
    subj_conc <- data.frame(
      conc = cache$conc_data[[cache$conc_col]][s_rows],
      time = actual[s_rows]
    )
    if (!is.null(cache$volume_col)) {
      subj_conc$volume <- cache$conc_data[[cache$volume_col]][s_rows]
    }
    if (!is.null(cache$duration_col)) {
      subj_conc$duration <- cache$conc_data[[cache$duration_col]][s_rows]
    }
    pb_times <- group_post_bolus_times(
      subj_conc,
      data.frame(
        time = cache$dose_time[d_rows], route = cache$dose_route[d_rows],
        duration = cache$dose_duration[d_rows]
      )
    )
    if (time_in_times(end, pb_times)) {
      snapped <- snap_time(actual[s_rows], end)
      in_interval[s_rows[snapped %in% end]] <- FALSE
    }
  }
  in_interval
}

#' The earliest post-start sample time among subjects sampled at interval start
#'
#' For a 0-to-0 Tmax range, subjects without a sample at the interval start are
#' compared against the earliest post-start sample time of the subjects that
#' were sampled at the interval start.
#'
#' @param subjects The list of per-subject sample records from
#'   `exclude_nca_tmax_coverage_subject_samples()`
#' @param tolerance The tolerance for comparing times
#' @returns The smallest time greater than `tolerance` among subjects with a
#'   sample at the interval start, or `NA_real_` when there is none
#' @keywords Internal
#' @noRd
exclude_nca_tmax_next_time_after_start <- function(subjects, tolerance) {
  next_time <- Inf
  for (subj in subjects) {
    pos <- subj$position
    if (!any(abs(pos) <= tolerance)) {
      next
    }
    after <- pos[pos > tolerance]
    if (length(after) > 0) {
      next_time <- min(next_time, after)
    }
  }
  if (is.finite(next_time)) next_time else NA_real_
}

#' Does an early post-start sample cover a 0-to-0 Tmax range?
#'
#' When the group's Tmax range is at the interval start (`0` to `0`),
#' `range_tolerance > 0`, and a sample at the interval start counts for the
#' subject (an intravascular bolus or no dosing data), a subject whose earliest
#' sample after the interval start comes before `next_time` is kept.
#'
#' @param position The subject's sample times relative to the interval start
#' @param tmax_range The lower and upper bounds of the Tmax range
#' @param start_counts Does a sample at the interval start count?
#' @param next_time The earliest post-start sample time among subjects sampled
#'   at the interval start (`NA_real_` when there is none)
#' @param range_tolerance The `range_tolerance` setting
#' @param tolerance The tolerance for comparing times
#' @returns `TRUE` or `FALSE`
#' @keywords Internal
#' @noRd
exclude_nca_tmax_zero_range_covered <- function(
  position,
  tmax_range,
  start_counts,
  next_time,
  range_tolerance,
  tolerance
) {
  if (
    !start_counts ||
      range_tolerance <= 0 ||
      !all(abs(tmax_range) <= tolerance) ||
      is.na(next_time)
  ) {
    return(FALSE)
  }
  after_start <- position[position > tolerance]
  length(after_start) > 0 && min(after_start) < next_time - tolerance
}

#' @eval pknca_rd_exclude_rule("exclude_nca_by_param", describe_in = NULL)
#' @description
#' Exclude rows from NCA results based on specified thresholds for a given parameter.
#' This function allows users to define minimum and/or maximum acceptable values
#' for a parameter and excludes rows that fall outside these thresholds.
#'
#' @returns A function that can be used with `PKNCA::exclude` to mark through
#'   the 'exclude' column the rows in the PKNCA results based on the specified
#'   thresholds for a parameter.  Its `pknca_affected_parameters` attribute
#'   lists the parameters it can mark, and its `pknca_judged_by` attribute
#'   records `parameter` and the parameters it judges (see
#'   [pknca_exclude_rules()]).
#' @examples
#' # Example dataset
#' my_data <- PKNCA::PKNCAdata(
#'   PKNCA::PKNCAconc(data.frame(conc = 5:1,
#'                               time = 0:4,
#'                               subject = 1),
#'                    conc ~ time | subject),
#'   PKNCA::PKNCAdose(data.frame(subject = 1, dose = 100, time = 0),
#'                    dose ~ time | subject)
#' )
#' my_result <- PKNCA::pk.nca(my_data)
#'
#' # Exclude rows where span.ratio is less than 2
#' excluded_result <- PKNCA::exclude(
#'   my_result,
#'   FUN = exclude_nca_by_param("span.ratio", min_thr = 2)
#' )
#' as.data.frame(excluded_result)
#'
#' @export

exclude_nca_by_param <- function(
  parameter,
  min_thr = NULL,
  max_thr = NULL,
  affected_parameters = parameter
) {
  # Check that defined thresholds are single numeric objects (assert_*, not
  # expect_*:  checkmate's expect_* functions are testthat expectations)
  checkmate::assert_number(min_thr, finite = TRUE, null.ok = TRUE)
  checkmate::assert_number(max_thr, finite = TRUE, null.ok = TRUE)

  if (isTRUE(min_thr > max_thr)) {
    rlang::abort("if both defined min_thr must be less than max_thr", class = "pknca_error_min_thr_gt_max_thr")
  }

  # A deprecated name gives the same value as the parameter that replaced it,
  # so the parameter is read under its old name when it was requested only by
  # that name, and the old names of the affected parameters are affected too
  renames <- parameter_renames()
  parameter_names <-
    parameter_and_deprecated_names(parameter, renames = renames)
  affected_names <- unique(unlist(
    lapply(
      X = affected_parameters,
      FUN = parameter_and_deprecated_names,
      renames = renames
    )
  ))
  ret_fun <- function(x, object = NULL, ...) {
    min_limit <- exclude_nca_resolve_threshold(min_thr, object = object)
    max_limit <- exclude_nca_resolve_threshold(max_thr, object = object)
    ret <- rep(NA_character_, nrow(x))
    found_name <- intersect(parameter_names, x$PPTESTCD)
    idx_param <- if (length(found_name) == 0) integer(0) else which(x$PPTESTCD == found_name[1])
    idx_aff_params <- which(x$PPTESTCD %in% affected_names)

    if (length(idx_param) > 1) {
      rlang::abort(
        sprintf(
          "Should not see more than one %s (please report this as a bug)",
          parameter
        ),
        class = "pknca_error_internal_duplicate_parameter"
      )
    }

    if (length(idx_param) == 1 && !is.na(x$PPORRES[idx_param]) && length(idx_aff_params) > 0) {
      current_value <- x$PPORRES[idx_param]
      pretty_name <- parameter # Pretty name did not convince me for some parameters (e.g, "r.squared")
      if (isTRUE(current_value < min_limit)) {
        ret[idx_aff_params] <- sprintf("%s < %g", pretty_name, min_limit)
      } else if (isTRUE(current_value > max_limit)) {
        ret[idx_aff_params] <- sprintf("%s > %g", pretty_name, max_limit)
      }
    }
    ret
  }
  exclude_nca_describe(
    ret_fun,
    affected = affected_parameters,
    options = c(
      attr(min_thr, "pknca_option", exact = TRUE),
      attr(max_thr, "pknca_option", exact = TRUE)
    ),
    judged_by = stats::setNames(
      list(as.character(affected_parameters)),
      parameter
    )
  )
}
pknca_register_exclude_rule(
  name = "exclude_nca_by_param",
  description = "Exclude based on NCA parameter thresholds",
  arguments =
    c(
      parameter = 'The name of the PKNCA parameter to evaluate (e.g., "span.ratio").',
      min_thr = "The minimum acceptable value for the parameter. If not provided, is not applied.",
      max_thr = "The maximum acceptable value for the parameter. If not provided, is not applied.",
      affected_parameters = "Character vector of PKNCA parameters that will be marked as excluded. By default is the defined parameter."
    )
)
