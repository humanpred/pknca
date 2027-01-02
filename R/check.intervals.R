# Confirm that the required `start` and `end` columns exist in an interval
# specification.
assert_interval_required_cols <- function(x) {
  missing_required <- setdiff(c("start", "end"), names(x))
  if (length(missing_required) > 0) {
    rlang::abort(
      sprintf(
        "Column(s) %s missing from interval specification",
        paste0("'", missing_required, "'", collapse = ", ")
      ),
      class = "pknca_error_interval_missing_cols"
    )
  }
  invisible(x)
}

#' Check the formatting of a calculation interval specification data frame.
#'
#' Calculation interval specifications are data frames defining what
#' calculations will be required and summarized from all time intervals. Note:
#' parameters which are not requested may be calculated if it is required for
#' (or computed at the same time as) a requested parameter.
#'
#' `start` and `end` time must always be given as columns, and the `start` must
#' be before the `end`.  Other columns define the parameters to be calculated
#' and the groupings to apply the intervals to.  Interval AUC and AUMC
#' parameters (`aucint.*`, `aumcint.*`, `aucivint.*`, `aumcivint.*`) and
#' parameters derived from them require a finite `end`; requesting them with
#' `end = Inf` is refused by [assert_intervals()] (via [PKNCAdata()],
#' [set_intervals()], and [pk.nca()]) with `pknca_error_aucint_infinite_end`.
#'
#' Data are selected for calculation within an interval by the time of the
#' measurement or dose: a row is included when its time is at or after `start`
#' and at or before `end` (a dose exactly at `end` is not included in the
#' interval).  For duration data (for example, urine collections or intravenous
#' infusions), the time is the start of the collection or administration, and
#' the duration is not considered during selection: a collection that starts
#' within the interval and ends after `end` is included and contributes its
#' full amount to the interval.  For the simplest interpretation of results,
#' align collection start and end times with interval boundaries.
#'
#' @param x The data frame specifying what to calculate during each time
#'   interval
#' @param impute The `impute` argument of [PKNCAdata()], so that a column it
#'   names is treated as an imputation column (like `impute`) rather than as
#'   part of the definition of an interval.
#' @returns x The potentially updated data frame with the interval calculation
#'   specification.
#'
#' @family Interval specifications
#' @seealso The vignette "Selection of Calculation Intervals"
#' @export
check.interval.specification <- function(x, impute = NA_character_) {
  validate_intervals(
    intervals = x,
    data = NULL,
    impute = impute,
    coerce = TRUE,
    allow_empty = FALSE,
    expand = TRUE
  )
}

# Confirm that interval `start` and `end` columns are numeric, difftime, or
# date-time.
assert_interval_start_end_type <- function(x) {
  bad <- character(0)
  for (col in c("start", "end")) {
    if (col %in% names(x) &&
        !(is.numeric(x[[col]]) ||
          inherits(x[[col]], "difftime") ||
          is_datetime_date(x[[col]]))) {
      bad <- c(bad, col)
    }
  }
  if (length(bad) > 0L) {
    rlang::abort(
      sprintf(
        "Interval column(s) %s must be numeric (or date-time)",
        paste0("'", bad, "'", collapse = ", ")
      ),
      class = "pknca_error_interval_start_end_not_numeric"
    )
  }
  invisible(x)
}

# Confirm that every present logical-valued interval parameter column is
# logical (no coercion from 0/1, character, or factor).
assert_interval_col_logical <- function(x,
                                        interval_cols = get.interval.cols()) {
  present <- interval_param_cols(x, interval_cols = interval_cols)
  not_logical <- character(0)
  for (n in present) {
    if (is.logical(interval_cols[[n]]$values) && !is.logical(x[[n]])) {
      not_logical <- c(not_logical, n)
    }
  }
  if (length(not_logical) > 0L) {
    rlang::abort(
      sprintf(
        "Interval parameter column(s) must be logical: %s",
        paste0("'", not_logical, "'", collapse = ", ")
      ),
      class = "pknca_error_interval_col_not_logical"
    )
  }
  invisible(x)
}

# Validate registered interval column values and fill absent columns with their
# default value.
check_interval_col_values <- function(x, interval_cols) {
  assert_interval_col_logical(x, interval_cols)
  for (n in names(interval_cols)) {
    if (!(n %in% names(x))) {
      if (is.vector(interval_cols[[n]]$values)) {
        # Set missing columns to the default value
        x[[n]] <- interval_cols[[n]]$values[1]
      } else {
        # nocov start
        # Only reachable by mutating the registry outside add.interval.col()
        rlang::abort(
          sprintf("Cannot assign default value for interval column %s", n),
          class = "pknca_error_interval_default_value"
        )
        # nocov end
      }
    } else if (is.vector(interval_cols[[n]]$values)) {
      if (!all(x[[n]] %in% interval_cols[[n]]$values)) {
        invalid_vals <- unique(setdiff(x[[n]], interval_cols[[n]]$values))
        rlang::abort(
          sprintf(
            "Invalid value(s) in column %s:%s", n,
            paste(invalid_vals, collapse = ", ")
          ),
          class = "pknca_error_interval_invalid_value"
        )
      }
    } else if (is.function(interval_cols[[n]]$values)) {
      if (is.factor(x[[n]])) {
        rlang::abort(
          sprintf("Interval column '%s' should not be a factor", n),
          class = "pknca_error_interval_factor_col"
        )
      }
      interval_cols[[n]]$values(x[[n]])
    } else {
      # nocov start
      msg <- paste0(
        "Invalid 'values' for column specification %s ",
        "(please report this as a bug)."
      )
      rlang::abort(
        sprintf(msg, n),
        class = "pknca_error_interval_invalid_col_spec"
      )
      # nocov end
    }
  }
  x
}

# Confirm that interval `start` and `end` columns have no missing values.
assert_interval_start_end_no_na <- function(x) {
  if (anyNA(x$start)) {
    rlang::abort(
      "Interval specification may not have NA for the starting time",
      class = "pknca_error_interval_na_start"
    )
  }
  if (anyNA(x$end)) {
    rlang::abort(
      "Interval specification may not have NA for the end time",
      class = "pknca_error_interval_na_end"
    )
  }
  invisible(x)
}

# Check interval start and end bounds without requiring a PKNCAdata object.
# Missing bounds are checked earlier by assert_interval_start_end_no_na().
assert_interval_spec_bounds <- function(x) {
  if (any(is.infinite(x$start))) {
    rlang::abort(
      "start may not be infinite",
      class = "pknca_error_interval_infinite_start"
    )
  }
  # Date-time bounds (checked by assert_intervals()) compare as instants;
  # pk.nca() checks again after converting them.
  start_num <- pknca_interval_bound_number(x$start)
  end_num <- pknca_interval_bound_number(x$end)
  if (any(start_num >= end_num)) {
    rlang::abort(
      "start must be < end",
      class = "pknca_error_interval_start_gte_end"
    )
  }
  invisible(x)
}

# Warn if any interval row requests no parameters.
warn_interval_nothing_calculated <- function(x, interval_cols) {
  mask_calculated <- rep(FALSE, nrow(x))
  for (n in setdiff(names(interval_cols), c("start", "end"))) {
    mask_calculated <- mask_calculated | !(x[[n]] %in% c(NA, FALSE))
  }
  if (any(!mask_calculated)) {
    rlang::warn(
      sprintf(
        "Nothing to be calculated in interval specification number(s): %s",
        paste(seq_len(nrow(x))[!mask_calculated], collapse = ", ")
      ),
      class = "pknca_warning_interval_nothing_calculated"
    )
  }
  invisible(x)
}

# How a linkage column's class reads in an error message
interval_id_class_text <- function(value) {
  if (is.factor(value)) {
    sprintf("a factor with levels %s", paste(levels(value), collapse = ", "))
  } else {
    class(value)[1]
  }
}

# The linkage columns hold identifiers of any comparable class -- character
# names, numbers (such as row indices), or factors -- so what is required is
# not one specific class but that the values can be compared to each other:
# `interval_id` and every pointer column share one class, and factors share one
# level set.  An all-NA logical column is what an intervals data.frame gets
# from an unfilled column and is compatible with anything.
check_interval_id_classes <- function(x, ref_cols) {
  cols <- intersect(c("interval_id", ref_cols), names(x))
  for (col in cols) {
    if (!is.atomic(x[[col]])) {
      rlang::abort(
        sprintf(
          "Interval column '%s' must be an atomic vector of interval identifiers; it is of class '%s'",
          col, class(x[[col]])[1]
        ),
        class = "pknca_error_secondary_interval_id_invalid"
      )
    }
  }
  is_wildcard <-
    vapply(
      X = x[cols],
      FUN = function(value) is.logical(value) && all(is.na(value)),
      FUN.VALUE = TRUE
    )
  compare_cols <- cols[!is_wildcard]
  if (length(compare_cols) > 1) {
    first_col <- compare_cols[1]
    for (col in compare_cols[-1]) {
      compatible <-
        if (is.factor(x[[first_col]]) || is.factor(x[[col]])) {
          is.factor(x[[first_col]]) && is.factor(x[[col]]) &&
            identical(levels(x[[first_col]]), levels(x[[col]]))
        } else if (is.numeric(x[[first_col]])) {
          is.numeric(x[[col]])
        } else {
          identical(class(x[[first_col]])[1], class(x[[col]])[1])
        }
      if (!compatible) {
        rlang::abort(
          sprintf(
            "Interval linkage columns must hold comparable identifiers: '%s' is %s and '%s' is %s",
            first_col, interval_id_class_text(x[[first_col]]),
            col, interval_id_class_text(x[[col]])
          ),
          class = "pknca_error_secondary_ref_class_mismatch"
        )
      }
    }
  }
  x
}

# An `interval_id` names one logical interval, so rows sharing it may differ
# only in what they calculate:  the parameter request columns, the reference
# pointers, and `impute`.
# Rows with the same start, end, and groups but different ids are different
# intervals, and an id on rows with different times or groups is an error.
# Called by assert_intervals() and, through check_interval_secondary_cols(), by
# check.interval.specification().  The column that `impute` names (see
# get_impute_method()) is an imputation column too.  Returns `x` invisibly.
assert_interval_ids_identify_one <- function(x, impute = NA_character_) {
  if (!("interval_id" %in% names(x))) {
    return(invisible(x))
  }
  interval_cols <- names(get.interval.cols())
  request_cols <- setdiff(intersect(names(x), interval_cols), c("start", "end"))
  # The rows of one interval may point at different references
  pointer_cols <-
    grep(pattern = "_ref$", x = names(x), value = TRUE)
  pointer_cols <-
    pointer_cols[sub(pattern = "_ref$", replacement = "", x = pointer_cols) %in% interval_cols]
  compare_cols <-
    setdiff(
      names(x),
      c(
        request_cols, pointer_cols, interval_ref_vary_cols(x),
        "impute", impute_column_names(impute), "interval_id"
      )
    )
  # Only an id on more than one row can describe different intervals
  ids <- as.character(x$interval_id)
  rows <- which(ids %in% ids[duplicated(ids) & !is.na(ids)])
  if (length(rows) == 0 || length(compare_cols) == 0) {
    return(invisible(x))
  }
  description <-
    do.call(
      paste,
      c(lapply(X = x[rows, compare_cols, drop = FALSE], FUN = as.character), sep = "\r")
    )
  distinct <- !duplicated(data.frame(id = ids[rows], description = description))
  conflicting <- unique(ids[rows][distinct & duplicated(ids[rows])])
  if (length(conflicting) > 0) {
    shown <- paste0("'", utils::head(conflicting, 5), "'", collapse = ", ")
    rlang::abort(
      sprintf(
        "Rows sharing interval_id %s%s must describe the same interval; they differ outside the parameter and impute columns",
        shown, if (length(conflicting) > 5) ", ..." else ""
      ),
      class = "pknca_error_secondary_id_conflict"
    )
  }
  invisible(x)
}

# Validate the cross-interval linkage columns of an interval specification:
# `interval_id` and the `<parameter>_ref` pointers naming it.  Called from
# check.interval.specification() after every registered parameter column exists.
# Returns the (possibly coerced) interval specification.
check_interval_secondary_cols <- function(x, impute = NA_character_) {
  interval_cols <- get.interval.cols()
  x <- check_interval_ref_vary_cols(x)
  candidate <- grep(pattern = "_ref$", x = names(x), value = TRUE)
  # A `<something>_ref` column whose prefix is not a parameter is the user's own
  # data and is left alone.
  ref_cols <-
    candidate[
      sub(pattern = "_ref$", replacement = "", x = candidate) %in% names(interval_cols)
    ]
  if (length(ref_cols) == 0 && !("interval_id" %in% names(x))) {
    return(x)
  }
  secondary_params <- secondary_parameter_names()
  for (col in ref_cols) {
    prefix <- sub(pattern = "_ref$", replacement = "", x = col)
    if (!(prefix %in% secondary_params)) {
      rlang::abort(
        sprintf(
          "Column '%s' is a reference pointer for '%s', which is not a secondary parameter",
          col, prefix
        ),
        class = "pknca_error_secondary_ref_not_secondary"
      )
    }
  }
  x <- check_interval_id_classes(x, ref_cols)
  if (length(ref_cols) > 0 && !("interval_id" %in% names(x))) {
    # Every non-NA pointer then fails the unknown-id check below, which is the
    # correct error: the intervals say what to reference but nothing carries
    # the id.  The created column takes the pointer columns' class (including
    # factor levels) so it stays comparable.
    x$interval_id <- x[[ref_cols[1]]][rep(NA_integer_, nrow(x))]
  }
  assert_interval_ids_identify_one(x, impute = impute)
  for (col in ref_cols) {
    prefix <- sub(pattern = "_ref$", replacement = "", x = col)
    unknown <- setdiff(stats::na.omit(x[[col]]), stats::na.omit(x$interval_id))
    if (length(unknown) > 0) {
      rlang::abort(
        sprintf(
          "Column '%s' references interval_id value(s) that no interval has: %s",
          col, paste(unique(unknown), collapse = ", ")
        ),
        class = "pknca_error_secondary_ref_unknown"
      )
    }
    mask_pointer <- !is.na(x[[col]])
    mask_requested <- vapply(X = x[[prefix]], FUN = isTRUE, FUN.VALUE = TRUE)
    if (any(mask_pointer & !mask_requested)) {
      rlang::abort(
        sprintf(
          "Column '%s' gives a reference interval in row(s) %s where '%s' is not requested. Request the parameter or clear the pointer.",
          col, paste(which(mask_pointer & !mask_requested), collapse = ", "), prefix
        ),
        class = "pknca_error_secondary_ref_without_request"
      )
    }
    mask_self <- mask_pointer & !is.na(x$interval_id) & (x$interval_id == x[[col]])
    if (any(mask_self)) {
      rlang::abort(
        sprintf(
          "Column '%s' in row(s) %s must reference a different interval than the row's own interval_id",
          col, paste(which(mask_self), collapse = ", ")
        ),
        class = "pknca_error_secondary_ref_self"
      )
    }
  }
  x
}

# Validate the `<parameter>_ref_vary` columns:  each belongs to a secondary
# parameter, holds group column names as text, and is set only where its
# parameter is requested.  Whether the names are group columns needs the data,
# so assert_intervals() checks that.  An all-NA logical column is an unfilled
# column and becomes character.
check_interval_ref_vary_cols <- function(x) {
  secondary_params <- secondary_parameter_names()
  for (col in interval_ref_vary_cols(x)) {
    prefix <- sub(pattern = "_ref_vary$", replacement = "", x = col)
    if (!(prefix %in% secondary_params)) {
      rlang::abort(
        sprintf(
          "Column '%s' declares varying reference groups for '%s', which is not a secondary parameter",
          col, prefix
        ),
        class = "pknca_error_secondary_ref_not_secondary"
      )
    }
    if (is.logical(x[[col]]) && all(is.na(x[[col]]))) {
      x[[col]] <- as.character(x[[col]])
    }
    if (!is.character(x[[col]])) {
      rlang::abort(
        sprintf(
          "Column '%s' must be character, holding group column names separated by commas",
          col
        ),
        class = "pknca_error_secondary_ref_vary_invalid"
      )
    }
    mask_declared <- !is.na(x[[col]])
    mask_requested <- vapply(X = x[[prefix]], FUN = isTRUE, FUN.VALUE = TRUE)
    if (any(mask_declared & !mask_requested)) {
      rlang::abort(
        sprintf(
          "Column '%s' declares varying reference groups in row(s) %s where '%s' is not requested. Request the parameter or clear the declaration.",
          col, paste(which(mask_declared & !mask_requested), collapse = ", "), prefix
        ),
        class = "pknca_error_secondary_ref_without_request"
      )
    }
  }
  x
}

# Helper function to get.parameter.deps to determine the function map.  When
# `route` is a route class from pknca_routes(), uses that route's formalsmap;
# when `route` is NULL (union over routes), includes any `by_route` overrides
# so parameters only share a key when their route behavior matches too.
get.parameter.deps_helper_funmap <- function(x, all_intervals, route = NULL) {
  own_fun <- interval_col_fun(x)
  if (!is.na(own_fun)) {
    # Its own calculation function, which for a sparse-only parameter is its
    # sparse estimator
    fm <- spec_formalsmap_for_route(x, route = route)
    ret <- append(list(own_fun), fm)
    if (is.null(route) && length(x$by_route) > 0L) {
      ret <- append(ret, list(by_route = x$by_route))
    }
    return(ret)
  }
  if (is.null(x$depends)) {
    # For columnns like "start" and "end"
    retfun <- NA
  } else if (length(x$depends) == 1) {
    # When the value is calculated by the same function as
    # another parameter.
    retfun <- interval_col_fun(all_intervals[[x$depends]])
  } else {
    # It would probably take malicious code to get here (an
    # example of malicious code could be altering the
    # intervals without using add.interval.col)
    rlang::abort("Invalid interval definition with no function and multiple dependencies.", class = "pknca_error_interval_invalid_def")  # nocov
  }
  # Define a function call by its function name and the
  # changes to the formal arguments made.
  append(list(retfun), x$formalsmap)
}
# Helper function to get.parameter.deps to name the calculation in a function
# map entry:  two parameters share a calculation when their entries are
# identical.  A parameter with no calculation (such as "start") shares none.
# "digits17" keeps numbers that differ only past 15 significant digits apart.
get.parameter.deps_helper_funkey <- function(x) {
  if (is.na(x[[1]])) {
    return(NA_character_)
  }
  control <- c("keepNA", "keepInteger", "niceNames", "showAttributes", "digits17")
  paste(deparse(x, control = control), collapse = "\n")
}

# The index get.parameter.deps() searches, built once per state of the
# registry and route class:  the calculation of each parameter
# (get.parameter.deps_helper_funkey()) and each dependency as a pair of
# parameter names (`from` depends on `to`).  With `route = NULL`, edges are
# the union across the default and every `by_route` override; with a route
# class from pknca_routes(), edges follow that route's `depends`.
parameter_deps_index <- function(route = NULL) {
  if (!is.null(route)) {
    route <- match.arg(route, choices = pknca_routes())
  }
  all_intervals <- get.interval.cols()
  route_key <- route %||% ".all"
  cached <-
    interval_cols_cache_get(
      "parameter_deps_index",
      all_intervals,
      key = route_key
    )
  if (!is.null(cached)) {
    return(cached)
  }
  funmap <-
    lapply(
      X = all_intervals,
      FUN = get.parameter.deps_helper_funmap,
      all_intervals = all_intervals,
      route = route
    )
  depends <-
    if (is.null(route)) {
      lapply(X = all_intervals, FUN = spec_all_depends)
    } else {
      lapply(X = all_intervals, FUN = spec_depends_for_route, route = route)
    }
  value <-
    list(
      fun_key = vapply(X = funmap, FUN = get.parameter.deps_helper_funkey, FUN.VALUE = ""),
      from = rep(names(depends), lengths(depends)),
      to = unlist(depends, use.names = FALSE)
    )
  interval_cols_cache_set(
    "parameter_deps_index",
    value,
    all_intervals,
    key = route_key
  )
  value
}

# Confirm that `x` names a registered NCA parameter and return the registry.
assert_deps_parameter <- function(x, all_intervals = get.interval.cols()) {
  if (!(x %in% names(all_intervals))) {
    rlang::abort(
      paste0(
        "`x` must be the name of an NCA parameter listed by the function ",
        "`get.interval.cols()`"
      ),
      class = "pknca_error_invalid_parameter"
    )
  }
  invisible(all_intervals)
}

# Parameters depending on `x` for one route class (from pknca_routes()), or
# the union over every route when `route` is NULL.
parameter_deps_for_route <- function(x, route = NULL) {
  assert_deps_parameter(x)
  sort(
    get.parameter.deps_helper_searchdeps(
      x, parameter_deps_index(route = route)
    )
  )
}

# Helper function to get.parameter.deps to find all parameters that are
# calculated by the same function call as any of `n`
get.parameter.deps_helper_samefun <- function(n, index) {
  keys <- index$fun_key[n]
  names(index$fun_key)[index$fun_key %in% keys[!is.na(keys)]]
}

# Helper function to get.parameter.deps to search all dependencies:  the
# parameters calculated with `current`, those that depend on them, and so on
# downstream
get.parameter.deps_helper_searchdeps <- function(current, index) {
  ret <- character(0)
  visited <- character(0)
  while (length(current) > 0) {
    visited <- c(visited, current)
    start <- get.parameter.deps_helper_samefun(current, index)
    added <- setdiff(unique(index$from[index$to %in% start]), start)
    ret <- c(ret, start, added)
    current <- setdiff(added, visited)
  }
  unique(ret)
}

# The inputs a calculation can require, each mapped to the source-input names
# that show the requirement.  Every entry becomes a `requires_<name>` value
# reported by set_requires_inputs(), so a new input type is added here and
# nowhere else.
pknca_requires_inputs <-
  list(
    dose_amt = c("dose", "dose.group"),
    dose_time = c("time.dose", "time.dose.group"),
    dose_dur = c("duration.dose", "duration.dose.group"),
    volume = c("volume", "volume.group"),
    conc_dur = c("duration.conc", "duration.conc.group")
  )

# The registry entries for `params`, each with its `requires_*` values added.
# Those are worked out on first use, because a parameter may be registered
# before what it depends on, and cached outside the registry (see
# interval_cols_derived()).  When `route` is a route class from
# pknca_routes(), requirements follow that route's inputs; when NULL, the
# union over all routes is used.
set_requires_inputs <- function(params, route = NULL) {
  if (!is.null(route)) {
    route <- match.arg(route, choices = pknca_routes())
  }
  all_intervals <- get.interval.cols()
  params <- intersect(params, names(all_intervals))
  cache_type <- if (is.null(route)) "requires" else paste0("requires_", route)
  known <- interval_cols_derived(all_intervals)[[cache_type]] %||% list()
  unknown <- setdiff(params, names(known))
  if (length(unknown) > 0) {
    new_requires <- list()
    for (current_param in unknown) {
      current_src <-
        parameter_source_inputs(
          current_param,
          all_intervals = all_intervals,
          optional_dose = FALSE,
          route = route
        )
      current_requires <- list()
      for (current_input in names(pknca_requires_inputs)) {
        current_requires[[paste0("requires_", current_input)]] <-
          any(pknca_requires_inputs[[current_input]] %in% current_src)
      }
      new_requires[[current_param]] <- current_requires
    }
    set_interval_cols_derived(cache_type, new_requires)
    known[names(new_requires)] <- new_requires
  }
  ret <- all_intervals[params]
  for (current_param in params) {
    ret[[current_param]] <- c(ret[[current_param]], known[[current_param]])
  }
  ret
}

# The parameters requested by at least one interval
requested_parameters <- function(intervals) {
  candidates <- intersect(names(intervals), names(get.interval.cols()))
  keep <-
    vapply(
      X = candidates,
      FUN = function(x) any(intervals[[x]] %in% TRUE),
      FUN.VALUE = TRUE
    )
  candidates[keep]
}

# Which requested parameters need any of `absent`, the inputs that were not
# given.  Names are those of `pknca_requires_inputs`.
uncalculable_without <- function(intervals, absent, route = NULL) {
  checkmate::assert_subset(absent, names(pknca_requires_inputs))
  params <- requested_parameters(intervals)
  if (length(params) == 0 || length(absent) == 0) {
    return(character(0))
  }
  specs <- set_requires_inputs(params, route = route)
  keep <-
    vapply(
      X = specs,
      FUN = function(x) any(unlist(x[paste0("requires_", absent)])),
      FUN.VALUE = TRUE
    )
  sort(names(specs)[keep])
}

# Dose inputs that were not given.  Amount, time, and duration are supplied
# independently (e.g. `PKNCAdose(data, ~time)` gives timing without an amount),
# so each is reported separately: c0 needs the dose time but not the amount,
# and ceoi needs the duration.
absent_dose_inputs <- function(o_dose) {
  has_dose <- !identical(o_dose, NA)
  present <-
    c(
      dose_amt = has_dose && length(o_dose$columns$dose) > 0,
      dose_time = has_dose && length(o_dose$columns$time) > 0,
      dose_dur = has_dose && length(o_dose$columns$duration) > 0
    )
  names(present)[!present]
}

# Concentration inputs a calculation can require, each mapped to the
# `PKNCAconc()` argument (and attribute column name) that supplies it.
pknca_conc_input_args <- c(volume = "volume", conc_dur = "duration")

# Concentration inputs that were not given.  An all-NA column is treated the
# same as a column that was never set, since neither can be calculated from.
# Values missing for only some measurements are reported per-interval by the
# calculations themselves.
absent_conc_inputs <- function(o_conc) {
  present <-
    vapply(
      X = pknca_conc_input_args,
      FUN = function(x) {
        current <- getAttributeColumn(o_conc, attr_name = x, warn_missing = character())
        !is.null(current) && !all(is.na(current[[1]]))
      },
      FUN.VALUE = TRUE
    )
  names(present)[!present]
}

# The inputs pk.nca.interval() supplies directly rather than calculating, so a
# backward dependency search ends when it reaches one of these.
pknca_source_inputs <- c(
  "conc", "time", "volume", "duration.conc", "dose", "time.dose", "duration.dose",
  "route", "subject", "options", "lloq", "interval", "start", "end",
  paste0(
    c("conc", "time", "volume", "duration.conc", "dose", "time.dose", "duration.dose", "route"),
    ".group"
  ),
  # The pooled individual samples for sparse PK
  "conc.sparse", "time.sparse", "conc.sparse.group", "time.sparse.group"
)

# Dose inputs a calculation accepts but does not require.  pk.calc.half.life()
# refines its point selection with the dose timing when it is available and
# returns the same answer without it, so treating it as required would report
# the whole terminal-phase family as uncalculable whenever dosing is absent.
# The AUCint family bounds its interpolation and extrapolation by the doses
# around the interval when dosing is available and falls back to interpolating
# across the whole profile when it is not (#539).  The IV interval AUCs need the
# dose times to find the bolus that starts the interval, but take the route and
# duration only to tell a bolus from an infusion, so those do not make them
# infusion parameters.
pknca_optional_dose_args <-
  c(
    list(pk.calc.half.life = c("time.dose", "duration.dose")),
    list(
      pk.calc.auciv.int = c("route", "duration.dose"),
      pk.calc.aumciv.int = c("route", "duration.dose")
    ),
    stats::setNames(
      rep(list(c("time.dose", "route", "duration.dose")), 8),
      c(
        "pk.calc.aucint.last", "pk.calc.aucint.all",
        "pk.calc.aucint.inf.obs", "pk.calc.aucint.inf.pred",
        "pk.calc.aumcint.last", "pk.calc.aumcint.all",
        "pk.calc.aumcint.inf.obs", "pk.calc.aumcint.inf.pred"
      )
    )
  )

# Direct references of one (formalsmap, depends) combination for `fun`.
parameter_direct_refs_one <- function(spec_fun, fun, spec_formalsmap, deps,
                                      optional_dose) {
  arg_names <- setdiff(names(formals(fun)), "...")
  args <- stats::setNames(as.list(arg_names), arg_names)
  if (length(spec_formalsmap) > 0) {
    args[names(spec_formalsmap)] <- spec_formalsmap
  }
  args <- args[!vapply(X = args, FUN = is.null, FUN.VALUE = TRUE)]
  # I()-wrapped formalsmap values are constants, not references to a data source
  # or another parameter.
  args <- args[!vapply(X = args, FUN = inherits, FUN.VALUE = TRUE, what = "AsIs")]
  # A pknca_ref() value names a parameter like a plain reference does; the
  # interval it comes from does not change what the calculation is made of.
  args <- lapply(X = args, FUN = function(a) if (is_pknca_ref(a)) a$param else a)
  if (!optional_dose) {
    drop_args <- pknca_optional_dose_args[[spec_fun]]
    if (!is.null(drop_args)) {
      args <- args[!(names(args) %in% drop_args)]
    }
  }
  unique(c(unlist(args, use.names = FALSE), deps))
}

# What a single parameter is calculated from: its function's formals after the
# formalsmap is applied, plus the parameters it declares a dependency on.  A
# parameter with `FUN = NA` is produced by another parameter's function, so the
# chain continues through `depends`.  With `route = NULL`, returns the union
# over the default and all `by_route` variants; with a route class from
# pknca_routes(), uses that route's `formalsmap` and `depends`.
parameter_direct_refs <- function(x, all_intervals, optional_dose,
                                  route = NULL) {
  spec <- all_intervals[[x]]
  if (is.null(spec)) {
    return(character(0))
  }
  spec_fun <- interval_col_fun(spec)
  if (length(spec_fun) != 1 || is.na(spec_fun)) {
    return(unique(spec$depends))
  }
  fun <- tryCatch(get(spec_fun), error = function(e) NULL)
  if (is.null(fun)) {
    return(unique(spec$depends))  # nocov
  }
  if (!is.null(route)) {
    return(
      parameter_direct_refs_one(
        spec_fun = spec_fun,
        fun = fun,
        spec_formalsmap = spec_formalsmap_for_route(spec, route = route),
        deps = spec_depends_for_route(spec, route = route),
        optional_dose = optional_dose
      )
    )
  }
  ret <-
    parameter_direct_refs_one(
      spec_fun = spec_fun,
      fun = fun,
      spec_formalsmap = interval_col_formalsmap(spec),
      deps = spec$depends,
      optional_dose = optional_dose
    )
  if (length(spec$by_route) > 0L) {
    for (current_route in names(spec$by_route)) {
      ret <-
        c(
          ret,
          parameter_direct_refs_one(
            spec_fun = spec_fun,
            fun = fun,
            spec_formalsmap =
              spec_formalsmap_for_route(spec, route = current_route),
            deps = spec_depends_for_route(spec, route = current_route),
            optional_dose = optional_dose
          )
        )
    }
  }
  unique(ret)
}

# Everything `x` is calculated from, following each reference to a source input.
parameter_source_inputs <- function(x, all_intervals = get.interval.cols(),
                                    optional_dose = TRUE, seen = character(0),
                                    route = NULL) {
  if (x %in% seen) {
    return(character(0))
  }
  seen <- c(seen, x)
  ret <- character(0)
  refs <-
    parameter_direct_refs(
      x, all_intervals = all_intervals, optional_dose = optional_dose,
      route = route
    )
  for (current_ref in refs) {
    if (current_ref %in% names(all_intervals)) {
      ret <-
        c(
          ret,
          parameter_source_inputs(
            current_ref, all_intervals = all_intervals,
            optional_dose = optional_dose, seen = seen, route = route
          )
        )
    } else {
      ret <- c(ret, current_ref)
    }
  }
  unique(ret)
}

#' Get all columns that depend on a parameter
#'
#' @param x The parameter name (as a character string)
#' @param recursive Search backward to the inputs `x` is calculated from,
#'   rather than forward to the parameters calculated from `x`.  See the
#'   details.
#' @returns With `recursive = FALSE` (default), a character vector of
#'   parameter names that depend on the parameter `x`; empty if none do.
#'   With `recursive = TRUE`, the sorted, unique set of the inputs `x` is
#'   calculated from, following each dependency through the intermediate
#'   parameters to the end; empty if `x` has none (such as `"start"`).  The
#'   result never contains the name of a parameter.
#' @details The two directions answer different questions.  The default
#'   answers "what becomes invalid if `x` changes?".  `recursive = TRUE`
#'   answers "what does `x` need?".  Its result is the leaf inputs only, not
#'   the intermediate parameters on the way to them (`cl.inf.obs` gives `"dose"`
#'   and the inputs of the half-life, not `"half.life"` or `"aucinf.obs"`).
#'   The leaves are the data the calculation reads (`"conc"`, `"time"`,
#'   `"dose"`, `"time.dose"`, `"duration.dose"`, and so on) and the other
#'   arguments of the calculation functions, such as `"options"`, `"check"`,
#'   and `"manually.selected.points"`.
#'
#'   For a parameter registered with route-specific inputs (the `by_route`
#'   argument of [add.interval.col()]), both directions take the union over
#'   every route:  with `recursive = FALSE`, a parameter that depends on `x`
#'   for any route is included, and with `recursive = TRUE`, every input used
#'   on any route is included.
#'
#'   Both directions follow `depends`, which links parameters calculated in
#'   the same interval.  A secondary parameter that reads `x` from another
#'   interval through [pknca_ref()] (such as `clr.inf.obs` reading the plasma
#'   `aucinf.obs`) is not listed; [exclude()] carries an exclusion of `x` to it
#'   through the link recorded when the results were calculated.
#' @family Interval specifications
#' @export
get.parameter.deps <- function(x, recursive = FALSE) {
  checkmate::assert_flag(recursive)
  if (recursive) {
    all_intervals <- assert_deps_parameter(x)
    return(sort(parameter_source_inputs(x, all_intervals = all_intervals, optional_dose = TRUE)))
  }
  parameter_deps_for_route(x, route = NULL)
}

#' Get interval bounds as numbers for comparison
#'
#' @param x An interval `start` or `end` column
#' @returns `x` for numbers, or the seconds since the epoch for date-times (a
#'   Date at 08:00 UTC)
#' @keywords Internal
#' @noRd
pknca_interval_bound_number <- function(x) {
  if (is_datetime_date(x)) {
    as.numeric(pknca_as_posixct(x, tz = "UTC"))
  } else {
    x
  }
}
