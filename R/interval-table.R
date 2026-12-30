# Building an interval specification from a description of the analysis
#
# The classification in parameter-classification.R says what each parameter is
# and where it applies.  This turns a description of an analysis -- when the
# interval runs, how the drug was given, how often, and what was collected --
# into the interval specification that describes it.
#
# Three things follow from the context rather than being asked for:
#
#   the AUC a bounded interval uses, and therefore which clearance, volume, and
#   mean residence time follow from it;
#
#   whether concentrations are back-extrapolated to the time of a bolus;
#
#   which imputation is appropriate, and which parameters must not receive it.

# The AUCs an interval is built on.  A single dose is summarized by the AUC to
# the last measurable concentration (or AUCall) and by the extrapolation to
# infinity.  A repeated dose is summarized over the interval itself, which needs
# the concentration at both boundaries, so it uses the AUCint family.  An IV
# bolus back-extrapolates C0 to the dose time, so it uses the `auciv*` /
# `aumciv*` roots; infusions and extravascular routes use the plain roots.
context_auc_basis <- function(dosing, clast_type, auc_type = "last",
                              route = "extravascular") {
  inf_suffix <- paste0("inf.", clast_type)
  prefix <- if (identical(route, "iv_bolus")) "auciv" else "auc"
  ret <-
    if (identical(dosing, "single")) {
      c(paste0(prefix, auc_type), paste0(prefix, inf_suffix))
    } else {
      c(paste0(prefix, "int.", auc_type), paste0(prefix, "int.", inf_suffix))
    }
  # The moment curve follows the same basis as the area, so that the mean
  # residence time and the volume at steady state have one to be built on
  c(ret, sub("^auc", "aumc", ret))
}

# What each AUC root is the basis for, cached because walking the dependency
# graph for every root is too slow to redo per interval.
auc_basis_families <- function(route = NULL) {
  if (!is.null(route)) {
    route <- match.arg(route, choices = pknca_routes())
  }
  all_intervals <- get.interval.cols()
  route_key <- route %||% ".all"
  cached <-
    interval_cols_cache_get(
      "auc_basis_families",
      all_intervals,
      key = route_key
    )
  if (!is.null(cached)) {
    return(cached)
  }
  roots <- pknca_auc_roots()
  ret <-
    stats::setNames(
      lapply(X = roots, FUN = parameter_deps_for_route, route = route),
      roots
    )
  interval_cols_cache_set(
    "auc_basis_families",
    ret,
    all_intervals,
    key = route_key
  )
  ret
}

# Every AUC and AUMC a parameter could be built on.  A parameter downstream of
# one of these is only offered when that one was chosen; a parameter downstream
# of none of them is offered whatever the basis.
pknca_auc_roots <- function() {
  variants <- setdiff(names(simple_auc_param_map), "sparse.last")
  ret <-
    vapply(
      X = variants,
      FUN = simple_auc_param,
      FUN.VALUE = NA_character_,
      USE.NAMES = FALSE
    )
  intersect(c(ret, sub("^auc", "aumc", ret)), names(get.interval.cols()))
}

# The interval AUCs and AUMCs among pknca_auc_roots():  the ones that
# interpolate at both interval boundaries (AUCint, and AUCivint with C0
# back-extrapolated)
pknca_interval_auc_roots <- function() {
  grep("^au(m)?c(iv)?int\\.", pknca_auc_roots(), value = TRUE)
}

# The repeated-dose parameters not built on an interval AUC (such as
# `deg.fluc`, which is built on `cav.last` or `cav.iv.last` for an IV bolus,
# and parameters calculated from no AUC such as `ctrough` and `swing`):  the
# AUC basis of an interval does not decide between them.  A repeated-dose
# parameter built on an interval AUC (the interval clearances, the
# multiple-dose MRT and Vss, and what is calculated from them) is not one of
# them.
repeated_dose_on_single_dose_aucs <- function(params, route = NULL) {
  classification <- parameter_classification()
  unknown <- setdiff(params, names(classification$dosing))
  if (length(unknown) > 0) {
    rlang::abort(
      sprintf("Not a classified NCA parameter: %s", paste(unknown, collapse = ", ")),
      class = "pknca_error_invalid_parameter"
    )
  }
  families <- auc_basis_families(route = route)
  on_interval_auc <- unique(unlist(families[intersect(pknca_interval_auc_roots(), names(families))]))
  repeated_only <-
    vapply(
      X = classification$dosing[params],
      FUN = function(d) !("single" %in% d),
      FUN.VALUE = TRUE
    )
  params[repeated_only & !(params %in% on_interval_auc)]
}

# Every registered parameter calculated by the function of one of
# pknca_interval_auc_roots():  the roots, their historical aliases, and any
# parameter registered with the same calculation function
interval_auc_calc_params <- function() {
  all_intervals <- get.interval.cols()
  root_funs <-
    vapply(
      X = all_intervals[pknca_interval_auc_roots()],
      FUN = interval_col_fun,
      FUN.VALUE = NA_character_
    )
  params_by_fun(
    funs = unique(as.character(stats::na.omit(root_funs))),
    all_intervals = all_intervals
  )
}

# The parameters that need an interval with a finite end:  an average
# concentration over an infinite interval is zero (and so is everything
# calculated from one), and a repeated-dose parameter built on the single-dose
# AUCs (see repeated_dose_on_single_dose_aucs()) describes a dosing interval.
#
# `interval_aucs = TRUE` adds the interval AUCs and AUMCs and everything
# calculated from them (see interval_auc_params()), which are refused at an
# infinite end because there they equal the non-interval parameters.
finite_interval_params <- function(interval_aucs = TRUE, route = NULL) {
  classification <- parameter_classification()
  params <- names(classification$concept)
  average <- params[classification$concept %in% "average_conc"]
  from_average <-
    unlist(lapply(X = average, FUN = parameter_deps_for_route, route = route))
  repeated_only <- repeated_dose_on_single_dose_aucs(params, route = route)
  interval_auc <-
    if (interval_aucs) names(interval_auc_params(route)) else character()
  sort(unique(c(average, from_average, repeated_only, interval_auc)))
}

# The imputation an interval needs, assuming it starts at a dose.  An interval
# that starts partway through a profile has nothing to impute to, and an
# excreta analysis has no concentration to impute.  Sparse designs use the
# same default imputation as dense designs.
context_impute <- function(dosing, sample_type) {
  if (!identical(sample_type, "spot")) {
    return(NA_character_)
  }
  switch(
    dosing,
    single = "start_predose_conc0",
    first_dose = "start_predose_conc0",
    multiple = "start_cmin",
    steady_state = "start_predose",
    rlang::abort(
      sprintf("Please report a bug.  No imputation is defined for dosing '%s'", dosing),
      class = "pknca_error_internal_dosing_unknown"
    )
  )
}

# Parameters that must not be calculated from an imputed concentration, because
# the imputed point would become the value they report.
#
# This is not every parameter an imputation changes.  Imputation changes the
# AUC and everything downstream of it, and that is the point of imputing.  What
# is listed here is the case where the answer is the imputation itself.
#
# A chain of methods ("start_predose,start_cmin") excludes what any of its
# methods excludes.  A method name that is not known excludes only the
# `c0`-only parameters here; it is refused where every method is checked
# (assert_impute_method()).
impute_exclusions <- function(impute, route = NULL) {
  if (!is.null(route)) {
    route <- match.arg(route, choices = pknca_routes())
  }
  methods <- impute_method_split(impute)[[1]]
  if (all(is.na(methods))) {
    return(character(0))
  }
  methods <-
    sub(pattern = "^PKNCA_impute_method_", replacement = "", x = methods)
  all_intervals <- get.interval.cols()
  ret <-
    unique(unlist(lapply(
      X = methods,
      FUN = impute_exclusions_method,
      all_intervals = all_intervals,
      route = route
    )))
  intersect(ret, names(all_intervals))
}

# The parameters excluded for one imputation method (see impute_exclusions()).
# `c0` is the back-extrapolated concentration at the dose time from the
# post-dose samples; an imputed start point is not an observation of it, so
# `c0` and every parameter that depends on `c0` alone (`c0_only_params()`) are
# excluded from every imputation method and every dosing pattern.
impute_exclusions_method <- function(impute,
                                     all_intervals = get.interval.cols(),
                                     route = NULL) {
  ret <-
    switch(
      impute,
      # The imputed value is a measurement carried to the start time or a
      # fabricated one; either way it was not measured there
      start_predose = "count.conc.measured",
      start_predose_conc0 = "count.conc.measured",
      start_conc0 = "count.conc.measured",
      # start_cmin imputes the minimum, so a minimum calculated afterward is
      # the imputed value
      start_cmin = c("count.conc.measured", "tfirst", "cmin", "tmin"),
      # Dropping the concentration at the end of the interval removes exactly
      # the sample the trough reports
      end_conc_drop = "ctrough",
      character(0)
    )
  c0_only <-
    c0_only_params(
      setdiff(names(all_intervals), c("start", "end")),
      all_intervals = all_intervals,
      route = route
    )
  unique(c(ret, c0_only))
}

# The parameters a context can calculate, before include/exclude
#
# Sparseness is not one of the dimensions.  A sparse analysis reports the same
# parameters as the dense one it corresponds to:  the ones with a sparse
# estimator are estimated sparsely under their own names, and the rest are
# calculated from the arithmetic-mean profile.  What is never chosen is a
# parameter that *needs* sparse data -- the deprecated `sparse_*` family and
# the standard errors and degrees of freedom that arrive as estimator output
# without being asked for.
context_parameters <- function(dosing, route, sample_type, tier, auc_basis) {
  classification <- parameter_classification()
  params <- names(classification$concept)
  keep <-
    vapply(
      X = params,
      FUN = function(n) {
        # A NULL route or sample type matches any
        (is.null(route) || route %in% classification$route[[n]]) &&
          dosing %in% classification$dosing[[n]] &&
          (is.null(sample_type) || identical(classification$sample_type[[n]], sample_type)) &&
          !classification$sparse[[n]] &&
          # A secondary parameter needs inputs from another profile, which one
          # interval cannot supply; it is reached by name through `include`
          !classification$secondary[[n]]
      },
      FUN.VALUE = TRUE
    )
  # A deprecated name duplicates the parameter that replaced it
  params <- setdiff(params[keep], names(parameter_renames()))
  if (identical(tier, "common")) {
    params <- params[classification$tier[params] %in% "common"]
  }
  # Restrict to the chosen AUC basis:  a parameter built on an AUC that was not
  # chosen would duplicate one that was.
  #
  # The repeated-dose parameters built on the single-dose AUCs are exempt (see
  # repeated_dose_on_single_dose_aucs()).
  families <- auc_basis_families(route = route)
  basis_dependent <- sort(unique(unlist(families)))
  chosen <- sort(unique(unlist(families[intersect(auc_basis, names(families))])))
  exempt <- repeated_dose_on_single_dose_aucs(params, route = route)
  params[!(params %in% basis_dependent) | params %in% chosen | params %in% exempt]
}

# The two choices of AUC basis, each as the name part that differs between its
# alternatives:  AUClast or AUCall, and the extrapolation to infinity from the
# observed or the predicted last concentration
basis_name_parts <- function(auc_type, clast_type) {
  list(
    auc = c(from = if (auc_type == "last") "all" else "last", to = auc_type),
    clast = c(
      from = if (clast_type == "obs") "inf.pred" else "inf.obs",
      to = paste0("inf.", clast_type)
    )
  )
}

# The name of each parameter on the chosen basis.  Only a parameter calculated
# from an AUC root of the other alternative is renamed, so a name that merely
# contains "last" (`tlast`, `clast.obs`) is left alone.
basis_twin_names <- function(params, auc_type, clast_type, route = NULL) {
  families <- auc_basis_families(route = route)
  ret <- stats::setNames(params, params)
  for (part in basis_name_parts(auc_type = auc_type, clast_type = clast_type)) {
    roots <- names(families)[endsWith(names(families), part[["from"]])]
    on_roots <- unique(unlist(families[roots]))
    rename <- ret %in% on_roots & grepl(part[["from"]], ret, fixed = TRUE)
    ret[rename] <- sub(part[["from"]], part[["to"]], ret[rename], fixed = TRUE)
  }
  ret
}

# The parameters built on the other alternative of a basis whose twin on the
# chosen basis is a parameter too, such as `aucpext.inf.obs` (built on AUClast
# and AUCinf,obs) when the extrapolation uses the predicted last concentration
basis_twin_duplicates <- function(params, auc_type, clast_type, route = NULL) {
  twins <-
    basis_twin_names(
      params, auc_type = auc_type, clast_type = clast_type, route = route
    )
  params[twins != params & twins %in% names(get.interval.cols())]
}

# The common tier is classified on the AUClast and AUCinf,obs basis (and the
# matching C0-back-extrapolated `aucivlast`/`aucivinf.obs` basis for an IV
# bolus):  the AUCall and AUCinf,pred parameters are in the uncommon tier.  On
# another basis, the common parameters are the twins of the common parameters
# on the default basis (`aucall` for `auclast`, `cl.inf.pred` for `cl.inf.obs`,
# and their `iv` counterparts for an IV bolus), where the context can calculate
# them.
common_basis_counterparts <- function(dosing, route, sample_type, auc_type,
                                      clast_type, available) {
  basis_default <-
    context_auc_basis(
      dosing = dosing, clast_type = "obs", auc_type = "last", route = route
    )
  params_default <-
    context_parameters(
      dosing = dosing, route = route, sample_type = sample_type,
      tier = "common", auc_basis = basis_default
    )
  twins <-
    basis_twin_names(
      params_default,
      auc_type = auc_type,
      clast_type = clast_type,
      route = route
    )
  intersect(unname(twins[twins != params_default]), available)
}

# Turn `include`/`exclude` into parameter names.  A concept expands to the
# parameters of that concept the context can calculate; a parameter name is
# taken as-is.
resolve_selection <- function(x, available, arg_name) {
  if (is.null(x)) {
    return(character(0))
  }
  checkmate::assert_character(x, any.missing = FALSE, min.chars = 1)
  classification <- parameter_classification()
  known_params <- names(classification$concept)
  unknown <- setdiff(x, c(known_params, pknca_concepts()))
  if (length(unknown) > 0) {
    rlang::abort(
      sprintf(
        "`%s` must name NCA parameters or concepts; unknown: %s",
        arg_name, paste(unknown, collapse = ", ")
      ),
      class = "pknca_error_interval_unknown_selection"
    )
  }
  concepts <- intersect(x, pknca_concepts())
  from_concepts <-
    available[classification$concept[available] %in% concepts]
  unique(c(intersect(x, known_params), from_concepts))
}

# Validate and expand extra `...` columns for pknca_interval_table() to one
# value per interval.  Each argument must be uniquely named, must not collide
# with an NCA parameter or internal long-form column, and must have length 1
# or `n_intervals`.
interval_extra_cols <- function(extra,
                                n_intervals,
                                call = rlang::caller_env()) {
  if (length(extra) == 0L) {
    return(list())
  }
  extra_names <- names(extra)
  if (is.null(extra_names) || any(is.na(extra_names) | extra_names == "")) {
    rlang::abort(
      "All extra columns passed via `...` must be named.",
      class = "pknca_error_interval_extra_unnamed",
      call = call
    )
  }
  dup_names <- unique(extra_names[duplicated(extra_names)])
  if (length(dup_names) > 0L) {
    rlang::abort(
      sprintf(
        "Duplicate extra column name(s) in `...`: %s.",
        paste0("'", dup_names, "'", collapse = ", ")
      ),
      class = "pknca_error_interval_extra_duplicate_name",
      call = call
    )
  }
  reserved <- c(
    names(get.interval.cols()),
    "param",
    "calculate",
    pknca_interval_row_col
  )
  bad_names <- intersect(extra_names, reserved)
  if (length(bad_names) > 0L) {
    rlang::abort(
      sprintf(
        paste0(
          "Extra column(s) in `...` cannot reuse an NCA parameter or ",
          "internal interval column name: %s. ",
          "Use `include` or `exclude` to choose parameters."
        ),
        paste0("'", bad_names, "'", collapse = ", ")
      ),
      class = "pknca_error_interval_extra_reserved_name",
      call = call
    )
  }
  for (n in extra_names) {
    val <- extra[[n]]
    len <- length(val)
    if (len == 1L) {
      extra[[n]] <- rep(val, times = n_intervals)
    } else if (len != n_intervals) {
      interval_label <-
        if (n_intervals == 1L) {
          "1 interval"
        } else {
          sprintf("%d intervals", n_intervals)
        }
      rlang::abort(
        sprintf(
          paste0(
            "Extra column '%s' has length %d, which does not match %s. ",
            "Each column in `...` must have length 1 or match the number ",
            "of intervals (repeat `start` and `end` to create more ",
            "intervals)."
          ),
          n, len, interval_label
        ),
        class = "pknca_error_interval_extra_length",
        call = call
      )
    }
  }
  extra
}

# Cache key for one pknca_interval_context() call without include/exclude.
pknca_interval_context_key <- function(dosing, route, sample_type, sparse,
                                       tier, impute, clast_type, auc_type) {
  imp_key <-
    if (is.na(impute)) {
      "NA"
    } else {
      paste0("S", nchar(impute), ":", impute)
    }
  paste(
    dosing, route, sample_type, sparse, tier, clast_type, auc_type, imp_key,
    sep = "|"
  )
}

# Single-interval template data.frame for `params` under `impute`, with one row
# per distinct imputation value in order of first appearance in `params`.
# Returns NULL when `params` is empty.
pknca_interval_template <- function(params, excluded_from_impute, impute,
                                    all_intervals) {
  if (length(params) == 0L) {
    return(NULL)
  }
  param_impute <-
    ifelse(params %in% excluded_from_impute, NA_character_, impute)
  row_imputes <- unique(param_impute)
  n_rows <- length(row_imputes)
  col_names <- names(all_intervals)
  cols <- vector("list", length(col_names) + 1L)
  names(cols) <- c(col_names, "impute")
  for (idx in seq_along(col_names)) {
    n <- col_names[[idx]]
    if (identical(n, "start")) {
      cols[[idx]] <- rep(0, n_rows)
    } else if (identical(n, "end")) {
      cols[[idx]] <- rep(1, n_rows)
    } else {
      cols[[idx]] <- rep(all_intervals[[idx]]$values[1], n_rows)
    }
  }
  for (k in seq_len(n_rows)) {
    target_imp <- row_imputes[[k]]
    row_params <-
      if (is.na(target_imp)) {
        params[is.na(param_impute)]
      } else {
        params[!is.na(param_impute) & param_impute == target_imp]
      }
    for (p in row_params) {
      cols[[p]][[k]] <- TRUE
    }
  }
  cols$impute <- row_imputes
  structure(cols, class = "data.frame", row.names = .set_row_names(n_rows))
}

# Parameters, imputation, and single-interval templates for one interval
# context.  Cached in the registry cache when `include` and `exclude` are NULL.
pknca_interval_context <- function(dosing = "single",
                                   route = "extravascular",
                                   sample_type = "spot",
                                   sparse = FALSE,
                                   tier = "common",
                                   include = NULL,
                                   exclude = NULL,
                                   impute = NULL,
                                   clast_type = "obs",
                                   auc_type = "last") {
  conflict <- intersect(include, exclude)
  if (length(conflict) > 0) {
    rlang::abort(
      sprintf(
        "The following are in both `include` and `exclude`: %s",
        paste(conflict, collapse = ", ")
      ),
      class = "pknca_error_interval_include_exclude_conflict"
    )
  }

  all_intervals <- get.interval.cols()
  use_cache <- is.null(include) && is.null(exclude)
  if (use_cache) {
    if (is.null(impute)) {
      impute <- context_impute(dosing = dosing, sample_type = sample_type)
    }
    checkmate::assert_string(impute, na.ok = TRUE)
    if (is_impute_empty(impute)) {
      impute <- NA_character_
    }
    cache_key <-
      pknca_interval_context_key(
        dosing = dosing,
        route = route,
        sample_type = sample_type,
        sparse = sparse,
        tier = tier,
        impute = impute,
        clast_type = clast_type,
        auc_type = auc_type
      )
    cached <-
      interval_cols_cache_get(
        "interval_table_context",
        all_intervals,
        key = cache_key
      )
    if (!is.null(cached)) {
      return(cached)
    }
  }

  auc_basis <-
    context_auc_basis(
      dosing = dosing, clast_type = clast_type, auc_type = auc_type,
      route = route
    )
  available <-
    context_parameters(
      dosing = dosing, route = route, sample_type = sample_type,
      tier = "all", auc_basis = auc_basis
    )
  params <-
    context_parameters(
      dosing = dosing, route = route, sample_type = sample_type,
      tier = tier, auc_basis = auc_basis
    )
  # A parameter whose twin on the chosen basis exists would duplicate it
  params <-
    setdiff(
      params,
      basis_twin_duplicates(
        params, auc_type = auc_type, clast_type = clast_type, route = route
      )
    )
  if (identical(tier, "common") &&
      !(identical(auc_type, "last") && identical(clast_type, "obs"))) {
    params <-
      union(
        params,
        common_basis_counterparts(
          dosing = dosing, route = route, sample_type = sample_type,
          auc_type = auc_type, clast_type = clast_type, available = available
        )
      )
    # Asking for AUCall is a request for the AUCall of the basis itself,
    # which for a repeated dose no common parameter is the twin of
    if (identical(auc_type, "all")) {
      params <- union(params, intersect(auc_basis[1], available))
    }
  }
  included <- resolve_selection(include, available, "include")
  excluded <- resolve_selection(exclude, available, "exclude")
  params <- union(params, included)
  params <- setdiff(params, excluded)
  if (length(params) == 0) {
    rlang::abort(
      "No parameters are left to calculate",
      class = "pknca_error_interval_no_parameters"
    )
  }

  if (!use_cache) {
    if (is.null(impute)) {
      impute <- context_impute(dosing = dosing, sample_type = sample_type)
    }
    checkmate::assert_string(impute, na.ok = TRUE)
    if (is_impute_empty(impute)) {
      impute <- NA_character_
    }
  }
  excluded_from_impute <-
    intersect(params, impute_exclusions(impute, route = route))
  finite_only <- finite_interval_params(route = route)
  params_inf <- setdiff(params, finite_only)
  template_finite <-
    pknca_interval_template(
      params = params,
      excluded_from_impute = excluded_from_impute,
      impute = impute,
      all_intervals = all_intervals
    )
  template_infinite <-
    if (identical(params_inf, params)) {
      template_finite
    } else {
      pknca_interval_template(
        params = params_inf,
        excluded_from_impute = excluded_from_impute,
        impute = impute,
        all_intervals = all_intervals
      )
    }
  ret <-
    list(
      template_finite = template_finite,
      template_infinite = template_infinite,
      dropped_include = intersect(included, finite_only)
    )
  if (use_cache) {
    interval_cols_cache_set(
      "interval_table_context",
      ret,
      all_intervals,
      key = cache_key
    )
  }
  ret
}

# Replicate one single-interval template across `interval_starts` and
# `interval_ends` of equal length.
pknca_interval_replicate_template <- function(tmpl, interval_starts,
                                              interval_ends) {
  k <- nrow(tmpl)
  n_intervals <- length(interval_starts)
  if (n_intervals == 1L) {
    ret <- tmpl
    ret$start <- rep(interval_starts, k)
    ret$end <- rep(interval_ends, k)
  } else {
    ret <- tmpl[rep(seq_len(k), times = n_intervals), , drop = FALSE]
    ret$start <- rep(interval_starts, each = k)
    ret$end <- rep(interval_ends, each = k)
    rownames(ret) <- NULL
  }
  ret
}

# Materialize interval rows for `start` and `end` from a precomputed context
# (see pknca_interval_context()), attaching any extra `...` columns.
pknca_interval_rows <- function(context, start, end, extra = list(),
                                call = rlang::caller_env()) {
  n_intervals <- max(length(start), length(end))
  interval_starts <- rep(start, length.out = n_intervals)
  interval_ends <- rep(end, length.out = n_intervals)
  extra <- interval_extra_cols(extra, n_intervals = n_intervals, call = call)
  is_inf <- is.infinite(interval_ends)
  if (any(is_inf) && length(context$dropped_include) > 0L) {
    rlang::warn(
      sprintf(
        paste0(
          "These parameters need a finite interval end, so they are not ",
          "given for an interval that ends at infinity: %s"
        ),
        paste(context$dropped_include, collapse = ", ")
      ),
      class = "pknca_warning_interval_include_finite_end"
    )
  }
  if (!any(is_inf)) {
    tmpl <- context$template_finite
    row_counts <- rep(nrow(tmpl), n_intervals)
    ret <-
      pknca_interval_replicate_template(
        tmpl, interval_starts = interval_starts, interval_ends = interval_ends
      )
  } else if (all(is_inf)) {
    tmpl <- context$template_infinite
    if (is.null(tmpl)) {
      rlang::abort(
        "No parameters remain to calculate in any interval",
        class = "pknca_error_interval_nothing_remains"
      )
    }
    row_counts <- rep(nrow(tmpl), n_intervals)
    ret <-
      pknca_interval_replicate_template(
        tmpl, interval_starts = interval_starts, interval_ends = interval_ends
      )
  } else {
    parts <- vector("list", n_intervals)
    row_counts <- integer(n_intervals)
    for (i in seq_len(n_intervals)) {
      tmpl <-
        if (is_inf[[i]]) {
          context$template_infinite
        } else {
          context$template_finite
        }
      if (is.null(tmpl)) {
        next
      }
      k <- nrow(tmpl)
      part <- tmpl
      part$start <- rep(interval_starts[[i]], k)
      part$end <- rep(interval_ends[[i]], k)
      parts[[i]] <- part
      row_counts[[i]] <- k
    }
    parts <- parts[row_counts > 0L]
    ret <- do.call(rbind, parts)
    rownames(ret) <- NULL
  }
  if (all(is.na(ret$impute))) {
    ret$impute <- NULL
  }
  if (length(extra) > 0L) {
    extra_cols <- vector("list", length(extra))
    names(extra_cols) <- names(extra)
    for (n in names(extra)) {
      extra_cols[[n]] <- rep(extra[[n]], times = row_counts)
    }
    ret[names(extra_cols)] <- extra_cols
  }
  assert_interval_end_after_start(start = ret$start, end = ret$end)
  if (length(extra) > 0L) {
    ret <- check_interval_secondary_cols(ret)
  }
  ret
}

#' Build an interval specification from a description of the analysis
#'
#' Chooses the NCA parameters to calculate for an interval, and the imputation
#' to calculate them from, given when the interval runs and how the drug was
#' given.  The result is a data.frame suitable for the `intervals` argument of
#' [PKNCAdata()].
#'
#' @param start,end The start and end time of the interval.  Both may be
#'   vectors, giving one set of rows per interval.
#' @param dosing Was the drug given once (`"single"`), as the first dose of a
#'   repeated-dose regimen, up to the second dose (`"first_dose"`), repeatedly
#'   without assuming steady state (`"multiple"`), or repeatedly at steady state
#'   (`"steady_state"`)?  A first dose is imputed as a single dose is, since
#'   nothing was given before it, and its parameters are those of a dosing
#'   interval except the half-life, the trough, and the steady-state measures.
#'   Although `half.life` is not requested for `"first_dose"`, `aucint.inf.obs`
#'   still calculates it as a dependency to extrapolate to the interval end;
#'   when the half-life cannot be estimated, that failure is visible only in
#'   `as.data.frame()` (with its `exclude` reason) and in the warning from
#'   [pk.nca()], not in `summary()`, and `aucint.inf.obs` then extrapolates
#'   with the `AUCall` tail.  Asking for `"steady_state"` also gives the
#'   parameters that apply to any repeated dose, and adds those that apply only
#'   at steady state, such as the interval clearances (`cl.int.*`), which before
#'   steady state would exceed the clearance.  See [pknca_dosing()].
#' @param route How the drug was given; see [pknca_routes()].
#' @param sample_type Were concentrations measured in samples taken at a point
#'   in time (`"spot"`, the usual case for blood, plasma, and serum) or in a
#'   collection over an interval (`"interval"`, the usual case for urine and
#'   feces)?  See [pknca_sample_types()].
#' @param sparse Is this a sparse sampling design?  The parameters and default
#'   imputation chosen are the same either way:  the AUCs and AUMCs with a
#'   sparse estimator are estimated with the sparse methods when the data are
#'   sparse (and support the same start-time imputations), and the rest are
#'   calculated from the arithmetic-mean profile.
#' @param tier `"common"` (the default) gives the parameters usually reported
#'   for the context; `"all"` gives every parameter it can calculate.
#' @param include,exclude NCA parameters or concepts (see [pknca_concepts()])
#'   to add to or remove from what the context gives.  A parameter name in
#'   `include` is calculated whenever the interval can give it (an interval
#'   ending at infinity cannot give a parameter that needs a finite end, which
#'   is dropped with a `pknca_warning_interval_include_finite_end` warning).  A
#'   concept in `include` or `exclude` expands to the parameters of that
#'   concept that the context (`dosing`, `route`, `sample_type`, and AUC basis,
#'   across both tiers) offers -- so `include = "half_life"` adds nothing for
#'   `dosing = "first_dose"` while `include = "half.life"` adds `half.life`,
#'   and a concept whose offered parameters need a finite end drops them with
#'   the same warning when `end = Inf`.  A parameter or concept named in both
#'   is an error.
#' @param impute The imputation to use, as for [PKNCAdata()].  The default of
#'   `NULL` chooses one from the context; `NA` or `""` uses none.
#' @param preset A named set of arguments to start from; see
#'   [pknca_presets()].  Arguments given explicitly override the preset.
#' @param clast_type Should the extrapolation to infinity use the observed
#'   (`"obs"`) or predicted (`"pred"`) last concentration?  With `"pred"`, each
#'   parameter extrapolated from the observed last concentration is replaced by
#'   its twin from the predicted one (`aucinf.pred` for `aucinf.obs`,
#'   `cl.inf.pred` for `cl.inf.obs`, and their `iv` counterparts for
#'   `route = "iv_bolus"`), in either tier.
#' @param auc_type Which AUC over the observations to build the interval on:
#'   the AUC to the last measurable concentration (`"last"`, the default) or
#'   AUCall (`"all"`).  With `tier = "common"`, a single dose gets `auclast`
#'   (`aucivlast` for `route = "iv_bolus"`) for `"last"` and `aucall`
#'   (`aucivall` for `"iv_bolus"`) for `"all"`; a first, multiple, or
#'   steady-state dose gets only the extrapolated interval AUC
#'   (`aucint.inf.obs`, or `aucivint.inf.obs` for `"iv_bolus"`, and the
#'   `.pred` twin with `clast_type = "pred"`) for `"last"`, and adds
#'   `aucint.all` (`aucivint.all` for `"iv_bolus"`) beside it for `"all"`.
#'   With `tier = "all"`, `"last"` gives `auclast` (`aucivlast`) for a single
#'   dose or `aucint.last` (`aucivint.last`) for a repeated dose and what
#'   follows from it, and `"all"` gives `aucall` (`aucivall`) or `aucint.all`
#'   (`aucivint.all`) and what follows from it instead.  Has no effect for
#'   interval collections (`sample_type = "interval"`).
#' @param ... Named extra columns to add to each interval, typically the groups
#'   the interval applies to.  Each value must have length 1 (applied to every
#'   interval) or the number of intervals (the longest of `start` and `end`),
#'   and is carried onto every row produced for its interval.  All arguments in
#'   `...` must be uniquely named and must not reuse an NCA parameter or
#'   internal interval column name (use `include` and `exclude` to select
#'   parameters).
#' @returns A data.frame with one or more rows per interval:  `start`, `end`, a
#'   logical column per parameter, an `impute` column when any imputation
#'   applies, and any columns given in `...`.  An interval is split into more
#'   than one row when some of its parameters must not be calculated from the
#'   imputed data.
#' @details The interval is assumed to start at a dose, which is what makes an
#'   imputation at the start meaningful.  Pass `impute = NA` for an interval
#'   that starts partway through a profile.
#'
#'   Which AUC the interval is built on follows from `dosing` and `route`:  a
#'   single dose uses AUClast and the extrapolation to infinity, and a first,
#'   multiple, or steady-state dose uses the AUCint family, which interpolates
#'   at both interval boundaries.  An IV bolus (`route = "iv_bolus"`) uses the
#'   C0-back-extrapolated family (`aucivlast`, `aucivinf.obs`, `aucivint.*`,
#'   `cl.iv.*`, `cl.ivint.*`, `aucivpext.*`, `aucivpbext.*`), while infusions
#'   and extravascular routes use the plain family.  The clearance, volume, and
#'   mean residence time that follow from that AUC are chosen to match.
#'
#'   An interval that ends at infinity gets no parameter that needs a finite
#'   end:  no average concentration (which would be zero) or anything
#'   calculated from one, no parameter that applies only to repeated
#'   dosing, and no interval AUC (`aucint.*`, `aumcint.*`, `aucivint.*`,
#'   `aumcivint.*`) or anything calculated from one, which there would equal
#'   the non-interval parameter (`aucint.inf.obs` is `aucinf.obs`).
#' @seealso [pknca_parameter_table()] for how each parameter is classified,
#'   [PKNCAdata()], and the vignette "Selection of Calculation Intervals"
#' @examples
#' # A single oral dose
#' pknca_interval_table(0, 24, dosing = "single", route = "extravascular")
#'
#' # At steady state, with the fluctuation parameters added
#' pknca_interval_table(
#'   144, 168,
#'   dosing = "steady_state", route = "extravascular",
#'   include = "fluctuation"
#' )
#'
#' # A urine collection
#' pknca_interval_table(0, 24, dosing = "single", route = "extravascular",
#'                      sample_type = "interval")
#' @family Interval specifications
#' @export
pknca_interval_table <- function(start, end,
                                 dosing = "single",
                                 route = "extravascular",
                                 sample_type = "spot",
                                 sparse = FALSE,
                                 tier = "common",
                                 include = NULL,
                                 exclude = NULL,
                                 impute = NULL,
                                 preset = NULL,
                                 clast_type = "obs",
                                 auc_type = "last",
                                 ...) {
  if (!is.null(preset)) {
    args <- pknca_preset_args(preset)
    given <- names(as.list(match.call())[-1])
    for (n in setdiff(names(args), given)) {
      assign(n, args[[n]])
    }
  }
  checkmate::assert_numeric(
    start, any.missing = FALSE, finite = TRUE, min.len = 1
  )
  checkmate::assert_numeric(end, any.missing = FALSE, min.len = 1)
  dosing <- match.arg(dosing, choices = pknca_dosing())
  route <- match.arg(route, choices = pknca_routes())
  sample_type <- match.arg(sample_type, choices = pknca_sample_types())
  tier <- match.arg(tier, choices = c("common", "all"))
  clast_type <- match.arg(clast_type, choices = c("obs", "pred"))
  auc_type <- match.arg(auc_type, choices = c("last", "all"))
  checkmate::assert_flag(sparse)

  context <-
    pknca_interval_context(
      dosing = dosing,
      route = route,
      sample_type = sample_type,
      sparse = sparse,
      tier = tier,
      include = include,
      exclude = exclude,
      impute = impute,
      clast_type = clast_type,
      auc_type = auc_type
    )
  pknca_interval_rows(
    context = context,
    start = start,
    end = end,
    extra = list(...)
  )
}

#' Named argument sets for building an interval specification
#'
#' @returns A named list of the arguments each preset gives to
#'   [pknca_interval_table()].  Arguments given to that function directly
#'   override the preset.
#' @seealso [pknca_interval_table()]
#' @examples
#' names(pknca_presets())
#' pknca_presets()$bioequivalence
#' @family Interval specifications
#' @export
pknca_presets <- function() {
  list(
    single_dose =
      list(dosing = "single", route = "extravascular"),
    steady_state =
      list(dosing = "steady_state", route = "extravascular"),
    bioequivalence =
      list(
        dosing = "single", route = "extravascular",
        include = c("aucall", "clast.obs", "tlast")
      ),
    first_in_human =
      list(
        dosing = "single", route = "extravascular",
        include = c("clast.obs", "tlast", "span.ratio")
      ),
    mass_balance =
      list(
        dosing = "single", route = "extravascular", sample_type = "interval",
        include = c(
          "excretion_rate", "peak_excretion_rate", "peak_time", "last_time"
        )
      ),
    sparse_single_dose =
      list(dosing = "single", route = "extravascular", sparse = TRUE)
  )
}

pknca_preset_args <- function(preset) {
  checkmate::assert_string(preset)
  definitions <- pknca_presets()
  if (!(preset %in% names(definitions))) {
    rlang::abort(
      sprintf(
        "`preset` must be one of: %s",
        paste(names(definitions), collapse = ", ")
      ),
      class = "pknca_error_interval_unknown_preset"
    )
  }
  definitions[[preset]]
}
