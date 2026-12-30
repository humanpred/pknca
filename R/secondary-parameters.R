# Secondary parameters: NCA parameters whose calculation needs a result from a
# different interval (the "reference" interval).  The interval specification
# links the two with an `interval_id` column naming the reference row and a
# `<parameter>_ref` pointer column on the row requesting the parameter.
#
# `pknca_ref()` and `is_pknca_ref()` are defined in R/001-add.interval.col.R so
# that the registrations using them can run while the package is sourced.

# What a secondary parameter's registration says about its inputs.
#
# ref_args:  named character vector, formal name -> parameter taken from the
#            reference interval.
# own_args: named character vector, formal name -> parameter taken from the
#            requesting interval's own results.
# Errors (classed) when the registration cannot be computed by the secondary
# pass: a formal that is neither covered by formalsmap nor named after a
# parameter, an unregistered ref target, or an own-interval argument not listed
# in `depends`.
secondary_param_info <- function(param) {
  all_intervals <- get.interval.cols()
  spec <- all_intervals[[param]]
  fm <- spec$formalsmap
  is_ref <- vapply(X = fm, FUN = is_pknca_ref, FUN.VALUE = TRUE)
  ref_args <- vapply(X = fm[is_ref], FUN = function(x) x$param, FUN.VALUE = "")
  plain <- fm[!is_ref]
  # An I()-wrapped value is a constant and a NULL drops the argument; neither is
  # a parameter result, and pk.nca.interval() handles both the same way.
  plain <- plain[!vapply(X = plain, FUN = inherits, FUN.VALUE = TRUE, what = "AsIs")]
  plain <- plain[!vapply(X = plain, FUN = is.null, FUN.VALUE = TRUE)]
  own_args <- unlist(plain)   # named character vector (may be empty)
  if (is.null(own_args)) {
    own_args <- stats::setNames(character(0), character(0))
  }
  # Every formal (minus ...) must resolve to a parameter result so that the pass
  # only ever needs parameter results as inputs.  A formal that formalsmap does
  # not mention keeps pk.nca.interval()'s identity mapping, so it is an own
  # argument when a parameter of the same name is registered (`ae` for `clr.*`).
  fun_formals <- setdiff(names(formals(get(spec$FUN))), "...")
  unmentioned <- setdiff(fun_formals, names(fm))
  implicit <- unmentioned[unmentioned %in% names(all_intervals)]
  own_args <- c(own_args, stats::setNames(implicit, implicit))
  uncovered <-
    unique(c(
      setdiff(unmentioned, implicit),
      names(own_args)[!(own_args %in% names(all_intervals))]
    ))
  if (length(uncovered) > 0) {
    rlang::abort(
      sprintf(
        "The secondary parameter '%s' has arguments not covered by formalsmap (%s); a secondary parameter's calculation function may only take NCA parameter values as inputs",
        param, paste(uncovered, collapse = ", ")
      ),
      class = "pknca_error_secondary_registration"
    )
  }
  unregistered <- setdiff(ref_args, names(all_intervals))
  if (length(unregistered) > 0) {
    rlang::abort(
      sprintf(
        "pknca_ref() target(s) for parameter '%s' are not registered NCA parameters: %s",
        param, paste(unregistered, collapse = ", ")
      ),
      class = "pknca_error_secondary_target_unregistered"
    )
  }
  # The interval's own values are read from what it already calculated, so they
  # have to be calculated first.
  missing_depends <- setdiff(own_args, spec$depends)
  if (length(missing_depends) > 0) {
    rlang::abort(
      sprintf(
        "The secondary parameter '%s' uses parameter(s) from its own interval not listed in `depends`: %s",
        param, paste(missing_depends, collapse = ", ")
      ),
      class = "pknca_error_secondary_registration"
    )
  }
  list(fun = spec$FUN, ref_args = ref_args, own_args = own_args)
}

# Names of all registered secondary parameters
secondary_parameter_names <- function() {
  cls <- parameter_classification()
  names(cls$secondary)[cls$secondary]
}

# Validate PKNCAdata(group_ref=) against the concentration data.  A typo in a
# column or a value would otherwise silently steer the automatic reference
# finder nowhere, so both are checked when the object is built.
#
# Three forms are accepted (see the PKNCAdata() documentation):  a data.frame
# of group values applying to every secondary parameter; a data.frame with a
# `parameter` column applying each row to the secondary parameter it names; or
# a named list of data.frames, one per parameter.
assert_group_ref <- function(group_ref, o_conc) {
  if (is.null(group_ref)) {
    return(NULL)
  }
  if (is.data.frame(group_ref)) {
    return(assert_group_ref_frame(group_ref, o_conc))
  }
  if (!is.list(group_ref)) {
    rlang::abort(
      "`group_ref` must be a data.frame or a named list of data.frames",
      class = "pknca_error_group_ref_invalid"
    )
  }
  if (!checkmate::test_names(names(group_ref), type = "unique")) {
    rlang::abort(
      "`group_ref`, when a list, must have unique names, each the name of a secondary parameter",
      class = "pknca_error_group_ref_invalid"
    )
  }
  assert_group_ref_parameters(names(group_ref))
  for (current_param in names(group_ref)) {
    current <- group_ref[[current_param]]
    if (!is.data.frame(current) || "parameter" %in% names(current)) {
      rlang::abort(
        sprintf(
          "`group_ref[[\"%s\"]]` must be a data.frame of group values without a `parameter` column",
          current_param
        ),
        class = "pknca_error_group_ref_invalid"
      )
    }
    assert_group_ref_frame(current, o_conc)
  }
  group_ref
}

# The parameters a parameter-specific group_ref names must be secondary
# parameters, or nothing would ever read their entries
assert_group_ref_parameters <- function(params) {
  assert_param_name(params)
  cls <- parameter_classification()
  not_secondary <-
    params[
      !vapply(X = params, FUN = function(p) isTRUE(cls$secondary[[p]]), FUN.VALUE = TRUE)
    ]
  if (length(not_secondary) > 0) {
    rlang::abort(
      sprintf(
        "`group_ref` steers secondary parameters only; not secondary: %s",
        paste(not_secondary, collapse = ", ")
      ),
      class = "pknca_error_group_ref_invalid"
    )
  }
  invisible(params)
}

# One data.frame of the group_ref, possibly carrying a `parameter` column.  The
# rows for one parameter must fill the same columns (their non-NA column sets
# must match), because the columns a parameter's rows leave NA do not apply to
# it and an NA that applied would match NA group values literally.
assert_group_ref_frame <- function(group_ref, o_conc) {
  if (nrow(group_ref) < 1 || ncol(group_ref) < 1) {
    rlang::abort(
      "`group_ref` must be a data.frame with at least one row and one column",
      class = "pknca_error_group_ref_invalid"
    )
  }
  has_parameter <- "parameter" %in% names(group_ref)
  if (has_parameter) {
    if (ncol(group_ref) < 2) {
      rlang::abort(
        "`group_ref` must have at least one group column besides `parameter`",
        class = "pknca_error_group_ref_invalid"
      )
    }
    if (anyNA(group_ref$parameter)) {
      rlang::abort(
        "The `parameter` column of `group_ref` may not be NA; drop the `parameter` column to steer every secondary parameter",
        class = "pknca_error_group_ref_invalid"
      )
    }
    assert_group_ref_parameters(unique(as.character(group_ref$parameter)))
    for (current_param in unique(as.character(group_ref$parameter))) {
      resolved <- group_ref_for_param(group_ref, current_param)
      if (is.null(resolved) || anyNA(resolved)) {
        rlang::abort(
          sprintf(
            "The `group_ref` rows for parameter '%s' must fill the same group column(s)",
            current_param
          ),
          class = "pknca_error_group_ref_invalid"
        )
      }
    }
  }
  group_cols <- unlist(o_conc$columns$groups)
  invalid <- setdiff(setdiff(names(group_ref), "parameter"), group_cols)
  if (length(invalid) > 0) {
    rlang::abort(
      sprintf(
        "Column(s) in `group_ref` must be group columns of the concentration data: %s",
        paste(invalid, collapse = ", ")
      ),
      class = "pknca_error_group_ref_invalid"
    )
  }
  conc_data <- as.data.frame(o_conc)
  for (col in setdiff(names(group_ref), "parameter")) {
    unknown <-
      setdiff(
        as.character(stats::na.omit(group_ref[[col]])),
        as.character(conc_data[[col]])
      )
    if (length(unknown) > 0) {
      rlang::abort(
        sprintf(
          "`group_ref` column '%s' has value(s) that are not in the concentration data: %s",
          col, paste(unknown, collapse = ", ")
        ),
        class = "pknca_error_group_ref_value"
      )
    }
  }
  group_ref
}

# The group_ref that applies to `param`.  A plain data.frame applies to every
# secondary parameter; a data.frame with a `parameter` column applies its
# matching rows, dropping the columns those rows leave all-NA so that one table
# can carry different columns for different parameters; a named list applies
# its `param` element.  NULL when nothing steers `param`.
group_ref_for_param <- function(group_ref, param) {
  if (is.null(group_ref)) {
    return(NULL)
  }
  if (!is.data.frame(group_ref)) {
    return(group_ref[[param]])
  }
  if (!("parameter" %in% names(group_ref))) {
    return(group_ref)
  }
  ret <-
    group_ref[
      group_ref$parameter %in% param,
      setdiff(names(group_ref), "parameter"),
      drop = FALSE
    ]
  keep <- vapply(X = ret, FUN = function(values) !all(is.na(values)), FUN.VALUE = TRUE)
  ret <- ret[, keep, drop = FALSE]
  if (nrow(ret) == 0 || ncol(ret) == 0) {
    NULL
  } else {
    ret
  }
}

# Group columns in which a reference may differ from the requesting group ----
#
# A link's reference is matched on every group column of the requesting
# instance except the ones the reference interval names and the ones declared
# here (the period of a crossover, where the reference treatment was given in a
# different period than the test treatment).  The declaration is the
# `<parameter>_ref_vary` column of the intervals, one per link, holding column
# names separated by commas or spaces; `NA` there takes the `ref_vary` given to
# PKNCAdata(), and `""` declares that no column varies.

# Stop when a grouping column clashes with a secondary-parameter linkage
# column:  "X_ref" or "X_ref_vary" where X is another grouping column
# (whose reference group a secondary result records as "X_ref") or an NCA
# parameter (whose link the intervals record as "X_ref" and "X_ref_vary").
# Those names cannot be told apart from linkage columns, so they are an
# error.  Any other grouping column ending in "_ref" or "_ref_vary" is
# allowed and warns once per object when `warn = TRUE`.
assert_group_cols_not_ref <- function(group_cols,
                                      warn = TRUE,
                                      call = rlang::caller_env()) {
  checkmate::assert_flag(warn)
  linked <- c(group_cols, names(get.interval.cols()))
  base_ref <- sub(pattern = "_ref$", replacement = "", x = group_cols)
  base_ref_vary <- sub(pattern = "_ref_vary$", replacement = "", x = group_cols)
  clash <-
    (endsWith(group_cols, "_ref") & base_ref %in% linked) |
    (endsWith(group_cols, "_ref_vary") & base_ref_vary %in% linked)
  if (any(clash, na.rm = TRUE)) {
    rlang::abort(
      sprintf(
        paste(
          "Grouping columns named for a group column or NCA parameter followed by",
          "'_ref' or '_ref_vary' are reserved for secondary-parameter linkage.",
          "Rename: %s"
        ),
        paste(unique(group_cols[which(clash)]), collapse = ", ")
      ),
      class = "pknca_error_group_col_ref_reserved",
      call = call
    )
  }
  suffix <-
    endsWith(group_cols, "_ref") | endsWith(group_cols, "_ref_vary")
  if (warn && any(suffix, na.rm = TRUE)) {
    rlang::warn(
      sprintf(
        paste(
          "Grouping column(s) ending in '_ref' or '_ref_vary' may be",
          "confused with secondary-parameter linkage columns: %s.",
          "Consider renaming them."
        ),
        paste(unique(group_cols[which(suffix)]), collapse = ", ")
      ),
      class = "pknca_warning_group_col_ref_suffix",
      call = call
    )
  }
  invisible(group_cols)
}

# The `<parameter>_ref` columns of an intervals or results data.frame
interval_ref_cols <- function(x) {
  intersect(names(x), paste0(names(get.interval.cols()), "_ref"))
}

# The intervals column declaring the varying group columns of `param`'s link
ref_vary_col <- function(param) {
  paste0(param, "_ref_vary")
}

# The `<parameter>_ref_vary` columns of an intervals or results data.frame
interval_ref_vary_cols <- function(intervals) {
  intersect(names(intervals), ref_vary_col(names(get.interval.cols())))
}

# The varying group columns of `param`'s link on intervals row `row`:  the
# row's own declaration, or `default` (the PKNCAdata() `ref_vary`) when the row
# declares nothing.
interval_ref_vary <- function(intervals, row, param, default = NULL) {
  col <- ref_vary_col(param)
  value <- if (col %in% names(intervals)) intervals[[col]][row] else NA
  if (is.na(value)) {
    return(if (is.null(default)) character(0) else default)
  }
  impute_method_split(as.character(value), empty_na = FALSE)[[1]]
}

# Validate varying group columns against the concentration data:  each must be
# one of its group columns, and never the subject, since a reference is always
# the subject's own profile (across-subject references are not supported).
# `what` names the argument or column in the message.  No columns at all is the
# same as NULL (nothing varies), and is returned as NULL.
assert_ref_vary <- function(ref_vary, o_conc, what = "`ref_vary`") {
  if (is.null(ref_vary)) {
    return(NULL)
  }
  if (!checkmate::test_character(ref_vary, any.missing = FALSE, min.chars = 1, unique = TRUE)) {
    rlang::abort(
      sprintf("%s must be a character vector of unique group column names", what),
      class = "pknca_error_secondary_ref_vary_invalid"
    )
  }
  group_cols <- unlist(o_conc$columns$groups)
  not_group <- setdiff(ref_vary, group_cols)
  if (length(not_group) > 0) {
    rlang::abort(
      sprintf(
        "%s must name group columns of the concentration data; not group columns: %s",
        what, paste(not_group, collapse = ", ")
      ),
      class = "pknca_error_secondary_ref_vary_invalid"
    )
  }
  subject_col <- o_conc$columns$subject
  if (any(ref_vary %in% subject_col)) {
    rlang::abort(
      sprintf(
        "%s may not name the subject column ('%s'):  a reference is always the subject's own profile",
        what, subject_col
      ),
      class = "pknca_error_secondary_ref_vary_invalid"
    )
  }
  if (length(ref_vary) == 0) NULL else ref_vary
}

# Validate every `<parameter>_ref_vary` declaration of an intervals data.frame
# against the concentration data (called by assert_intervals(), which has the
# data that check.interval.specification() does not).
assert_interval_ref_vary <- function(intervals, o_conc) {
  for (col in interval_ref_vary_cols(intervals)) {
    for (value in unique(stats::na.omit(as.character(intervals[[col]])))) {
      parsed <- impute_method_split(value, empty_na = FALSE)[[1]]
      assert_ref_vary(parsed, o_conc, what = sprintf("Column '%s'", col))
    }
  }
  invisible(intervals)
}

# Write the varying group columns of `param`'s link on `rows`.  NULL leaves the
# rows as they are; character(0) declares that nothing varies.
interval_set_ref_vary <- function(intervals, rows, param, ref_vary) {
  if (is.null(ref_vary) || length(rows) == 0) {
    return(intervals)
  }
  col <- ref_vary_col(param)
  if (!(col %in% names(intervals)) ||
      (is.logical(intervals[[col]]) && all(is.na(intervals[[col]])))) {
    intervals[[col]] <- NA_character_
  }
  intervals[[col]][rows] <- impute_paste(list(ref_vary), empty_na = FALSE)
  intervals
}

# The argument check shared by both interval_add_secondary() methods; the
# PKNCAdata method additionally checks the names against its data.  The names
# are written into one `<parameter>_ref_vary` cell separated by commas, so a
# name containing a space or comma could not be read back.
assert_ref_vary_arg <- function(ref_vary) {
  if (is.null(ref_vary)) {
    return(NULL)
  }
  if (!checkmate::test_character(ref_vary, any.missing = FALSE, min.chars = 1, unique = TRUE)) {
    rlang::abort(
      "`ref_vary` must be NULL or a character vector of unique group column names",
      class = "pknca_error_secondary_ref_vary_invalid"
    )
  }
  separated <- ref_vary[grepl(pattern = "[ ,]", x = ref_vary)]
  if (length(separated) > 0) {
    rlang::abort(
      sprintf(
        "`ref_vary` is stored per link as names separated by commas or spaces, so per-link declarations need group column names without spaces or commas: %s.  Give such a column to PKNCAdata(ref_vary = ) instead.",
        paste(sprintf("'%s'", separated), collapse = ", ")
      ),
      class = "pknca_error_secondary_ref_vary_invalid"
    )
  }
  ref_vary
}

#' Calculate the ratio of a parameter between two intervals
#'
#' @details Parameters built on `pk.calc.ratio()` (`ratio.*` and `mr.*`) are
#'   registered with `unit_type = "unitless"` because they are ratios of two
#'   quantities rather than fractions of a whole, so converting `"fraction"` to
#'   `"%"` leaves them unchanged.  Metabolite ratios (`mr.*`) take `"g/g"` or
#'   `"mol/mol"` when their base units identify a mass or amount of substance,
#'   and `"unitless"` otherwise.
#'
#' @param test The parameter value in the current (test) interval
#' @param reference The parameter value in the reference interval
#' @returns `test/reference`, or `NA` where the reference is missing or is not
#'   above zero (a ratio to a zero or negative reference is not interpretable).
#'   A single `NA` for a reference that is not above zero has the reason "The
#'   reference is zero or negative" in its "exclude" attribute; a missing
#'   reference carries its own reason from its calculation.
#' @seealso [interval_add_secondary()]
#' @examples
#' pk.calc.ratio(test = 10, reference = 20)
#' @export
pk.calc.ratio <- function(test, reference) {
  ret <- test/reference
  ret[is.na(reference)] <- NA_real_
  na_with_reason(
    ret, mask = !is.na(reference) & reference <= 0,
    reason = "The reference is zero or negative"
  )
}

# Ratios are made by rule (see R/parameter-rules.R):  `ratio.<base>` for every
# eligible base.  The six ratios in `ratio_label_overrides()` are registered
# here, among the secondary parameters; the others at the end of
# R/zzz-pk.calc.dn.R, once every base is registered.
add_parameter_rule(
  prefix = "ratio", eligible = ratio_rule_eligible, make = ratio_rule_make,
  refusal = ratio_rule_refusal
)
# Metabolite to parent ratios (`mr.<base>`) have the same bases; all of them are
# made at the end of R/zzz-pk.calc.dn.R, after the ratios.
add_parameter_rule(
  prefix = "mr", eligible = mr_rule_eligible, make = mr_rule_make,
  refusal = mr_rule_refusal
)
register_parameter_rule_members(
  prefix = "ratio",
  bases = names(ratio_label_overrides())
)

# Parameters in this one-row interval that are deferred to the cross-interval
# pass: requested, and with a non-NA reference pointer.
interval_deferred_params <- function(interval) {
  params <- intersect(names(interval), names(get.interval.cols()))
  ref_cols <- paste0(params, "_ref")
  has_ref <- ref_cols %in% names(interval)
  params <- params[has_ref]
  ref_cols <- ref_cols[has_ref]
  keep <-
    vapply(
      X = seq_along(params),
      FUN = function(i) isTRUE(interval[[params[i]]]) && !is.na(interval[[ref_cols[i]]]),
      FUN.VALUE = TRUE
    )
  params[keep]
}

# Count how many parameters in `params` are explicitly requested on row `row`.
interval_row_requests_param <- function(param, intervals, row) {
  isTRUE(intervals[[param]][row])
}

interval_row_explicit_count <- function(row, intervals, params) {
  present <- intersect(params, names(intervals))
  if (length(present) == 0L) {
    return(0L)
  }
  sum(vapply(
    X = present,
    FUN = interval_row_requests_param,
    FUN.VALUE = TRUE,
    intervals = intervals,
    row = row
  ))
}

# Count how many parameters in `params` are calculated on row `row` (directly
# or as a dependency).
interval_row_expanded_count <- function(row, intervals, params) {
  if (length(params) == 0L) {
    return(0L)
  }
  expanded <-
    interval_requested_params(intervals[row, , drop = FALSE], expand = TRUE)
  sum(params %in% expanded)
}

# Count how many parameters in `params` are excluded from imputation `imp`.
interval_impute_exclusion_count <- function(imp, params) {
  if (length(params) == 0L || is_impute_empty(imp)) {
    return(0L)
  }
  sum(params %in% impute_exclusions(imp))
}

# Pick one row of a logical interval split across `rows` (for example by
# imputation) to receive `param` (a secondary parameter or a reference source
# parameter) whose own-interval inputs are `own_args`.
interval_pick_split_row <- function(rows, intervals, param = NULL,
                                    own_args = character(0),
                                    impute = NA_character_) {
  if (length(rows) <= 1L) {
    return(rows)
  }
  candidates <- rows
  # Keep a row that already carries a reference pointer or request for `param`.
  if (!is.null(param)) {
    ref_col <- paste0(param, "_ref")
    if (ref_col %in% names(intervals)) {
      has_ptr <- !is.na(intervals[[ref_col]][candidates])
      if (any(has_ptr)) {
        candidates <- candidates[has_ptr]
      }
    }
    if (length(candidates) > 1L && param %in% names(intervals)) {
      has_req <- vapply(
        X = intervals[[param]][candidates],
        FUN = isTRUE,
        FUN.VALUE = TRUE
      )
      if (any(has_req)) {
        candidates <- candidates[has_req]
      }
    }
  }
  if (length(candidates) == 1L) {
    return(candidates[1L])
  }
  # Prefer the row that explicitly requests the most own-interval inputs.
  own_args <- unique(as.character(own_args))
  if (length(own_args) > 0L) {
    explicit_n <- vapply(
      X = candidates,
      FUN = interval_row_explicit_count,
      FUN.VALUE = 1L,
      intervals = intervals,
      params = own_args
    )
    if (max(explicit_n) > 0L) {
      candidates <- candidates[explicit_n == max(explicit_n)]
    }
  }
  if (length(candidates) == 1L) {
    return(candidates[1L])
  }
  # Prefer rows whose imputation does not exclude `param` or `own_args`.
  check_params <- unique(c(param, own_args))
  impute_col <- get_impute_column(intervals = intervals, impute = impute)
  has_valid_impute <-
    !is.null(impute_col) && is_impute_column_valid(intervals[[impute_col]])
  row_imputes <- NULL
  min_excluded <- 0L
  if (has_valid_impute) {
    row_imputes <-
      get_impute_method(
        intervals = intervals[candidates, , drop = FALSE],
        impute = impute
      )
    excluded_n <- vapply(
      X = row_imputes,
      FUN = interval_impute_exclusion_count,
      FUN.VALUE = 1L,
      params = check_params
    )
    min_excluded <- min(excluded_n)
    keep <- excluded_n == min_excluded
    candidates <- candidates[keep]
    row_imputes <- row_imputes[keep]
  }
  if (length(candidates) == 1L) {
    return(candidates[1L])
  }
  # Prefer the row that already calculates `own_args` as dependencies.
  if (length(own_args) > 0L) {
    expanded_n <- vapply(
      X = candidates,
      FUN = interval_row_expanded_count,
      FUN.VALUE = 1L,
      intervals = intervals,
      params = own_args
    )
    if (max(expanded_n) > 0L) {
      keep <- expanded_n == max(expanded_n)
      candidates <- candidates[keep]
      if (!is.null(row_imputes)) {
        row_imputes <- row_imputes[keep]
      }
    }
  }
  if (length(candidates) == 1L) {
    return(candidates[1L])
  }
  # Among rows that do not exclude `param` or `own_args`, prefer an imputed row
  # over an unimputed split created for parameters excluded from imputation.
  if (!is.null(row_imputes) && min_excluded == 0L) {
    has_impute <- !is_impute_empty(row_imputes)
    if (any(has_impute) && !all(has_impute)) {
      candidates <- candidates[has_impute]
    }
  }
  candidates[1L]
}

# Collapse split test rows to one chosen row per logical test interval.
interval_select_test_rows <- function(intervals, test_rows, param,
                                      own_args = character(0),
                                      impute = NA_character_) {
  if (length(test_rows) <= 1L) {
    return(test_rows)
  }
  groups <- interval_reference_groups(intervals, test_rows, impute = impute)
  vapply(
    X = groups,
    FUN = interval_pick_split_row,
    FUN.VALUE = 1L,
    intervals = intervals,
    param = param,
    own_args = own_args,
    impute = impute
  )
}

# The reference interval gains whatever the link reads from it.  Silent by
# design:  adding a needed source parameter to a reference interval is
# dependency calculation, which PKNCA never announces.
#
# One reference interval can span several rows (an impute-split reference).  A
# source parameter not yet explicitly requested on any split row goes on the
# single row chosen by interval_pick_split_row() (preferring a row that already
# calculates it as a dependency or whose imputation does not exclude it).
interval_complete_source_params <- function(intervals, ref_rows, source_params,
                                            impute = NA_character_) {
  intervals <- interval_ensure_param_cols(intervals, source_params)
  for (target in source_params) {
    target_requested <-
      vapply(X = intervals[[target]][ref_rows], FUN = isTRUE, FUN.VALUE = TRUE)
    if (!any(target_requested)) {
      chosen <-
        interval_pick_split_row(
          rows = ref_rows,
          intervals = intervals,
          param = target,
          own_args = target,
          impute = impute
        )
      intervals[[target]][chosen] <- TRUE
    }
  }
  intervals
}

# The secondary parameters an intervals data.frame requests anywhere
interval_requested_secondary <- function(intervals) {
  candidates <- intersect(names(intervals), secondary_parameter_names())
  candidates[
    vapply(
      X = candidates,
      FUN = function(p) any(vapply(X = intervals[[p]], FUN = isTRUE, FUN.VALUE = TRUE)),
      FUN.VALUE = TRUE
    )
  ]
}

# Vectorized isTRUE check matching vapply(x, isTRUE, TRUE) for any vector type
secondary_is_true_vec <- function(x) {
  if (is.logical(x)) {
    !is.na(x) & x
  } else {
    rep(FALSE, length(x))
  }
}

# Prefix string keys so empty-string group values stay valid env binding names
secondary_env_key <- function(keys) {
  paste0("k", keys)
}

# Build a hashed environment mapping each string key to its integer row indices
secondary_split_env <- function(keys, idx = seq_along(keys)) {
  if (length(idx) == 0L) {
    return(new.env(hash = TRUE, parent = emptyenv()))
  }
  list2env(
    split(idx, secondary_env_key(keys)),
    hash = TRUE,
    parent = emptyenv()
  )
}

# Build a hashed set environment containing `values`
secondary_set_env <- function(values) {
  env <- new.env(hash = TRUE, parent = emptyenv())
  if (length(values) > 0L) {
    vals <- stats::setNames(
      as.list(rep(TRUE, length(values))),
      secondary_env_key(values)
    )
    list2env(vals, envir = env)
  }
  env
}

# Look up `key` in a hashed environment built with secondary_split_env()
secondary_env_get <- function(env, key) {
  get0(secondary_env_key(key), envir = env, inherits = FALSE)
}

# Store `value` under `key` in a hashed environment built with
# secondary_split_env()
secondary_env_set <- function(env, key, value) {
  assign(secondary_env_key(key), value, envir = env)
}

# Build a hashed index from non-NA interval_id values (as character) to rows
secondary_interval_id_index <- function(intervals) {
  ids <- intervals[["interval_id"]]
  if (is.null(ids) || length(ids) == 0L) {
    return(new.env(hash = TRUE, parent = emptyenv()))
  }
  keep <- which(!is.na(ids))
  if (length(keep) == 0L) {
    return(new.env(hash = TRUE, parent = emptyenv()))
  }
  secondary_split_env(as.character(ids[keep]), keep)
}

# Parameter columns of `intervals` that are TRUE on at least one row
secondary_active_param_cols <- function(intervals,
                                        all_intervals = get.interval.cols()) {
  param_names <- setdiff(names(all_intervals), c("start", "end"))
  col_names <- names(intervals)
  present <- param_names[param_names %in% col_names]
  active <- logical(length(present))
  for (i in seq_along(present)) {
    active[i] <- any(intervals[[present[i]]] %in% TRUE)
  }
  present[active]
}

# Transitive dependency closure of `direct` parameters
secondary_expand_depends <- function(direct,
                                     all_intervals = get.interval.cols()) {
  if (length(direct) == 0L) {
    return(character(0))
  }
  seen <- unique(direct)
  queue <- seen
  while (length(queue) > 0L) {
    next_queue <- character(0)
    for (p in queue) {
      deps <- spec_all_depends(all_intervals[[p]])
      new_deps <- deps[!(deps %in% seen)]
      if (length(new_deps) > 0L) {
        seen <- c(seen, new_deps)
        next_queue <- c(next_queue, new_deps)
      }
    }
    queue <- unique(next_queue)
  }
  seen
}

# Parameters requested on row `row` (directly or through dependencies),
# inspecting only columns known to be active in `intervals`
secondary_row_expanded_params <- function(intervals, row, active_cols,
                                          all_intervals = get.interval.cols()) {
  if (length(active_cols) == 0L) {
    return(character(0))
  }
  direct <- character(0)
  for (col in active_cols) {
    if (intervals[[col]][row] %in% TRUE) {
      direct <- c(direct, col)
    }
  }
  secondary_expand_depends(direct, all_intervals = all_intervals)
}

# Ensure every pointed-at reference interval requests the source parameters the
# link needs, and derive a reference for every request that has none.  Operates
# on (and returns) a working copy; pk.nca() never stores the modified intervals
# in the returned PKNCAresults.
#
# The automatic linkage is recorded in `data$secondary_auto`, a plain list
# element of the working copy (never an attribute on the intervals, which
# subsetting or joining could silently strip) that pk_nca_secondary() reads.
expand_secondary_intervals <- function(data) {
  current_intervals <- data$intervals
  requested_secondary <- interval_requested_secondary(current_intervals)
  if (length(requested_secondary) == 0) {
    return(data)
  }
  # Sparse data cannot supply a cross-interval reference at all, so any request
  # for a secondary parameter stops here whether or not it names a reference.
  if (is_sparse_pk(data)) {
    rlang::abort(
      "Secondary parameters are not yet supported with sparse data",
      class = "pknca_error_secondary_sparse_unsupported"
    )
  }
  impute <- data$impute %||% NA_character_
  id_index <- secondary_interval_id_index(current_intervals)
  for (p in requested_secondary) {
    rc <- paste0(p, "_ref")
    if (!(rc %in% names(current_intervals))) {
      next
    }
    rows <-
      which(
        !is.na(current_intervals[[rc]]) &
          secondary_is_true_vec(current_intervals[[p]])
      )
    if (length(rows) == 0L) {
      next
    }
    info <- secondary_param_info(p)
    source_params <- unname(info$ref_args)
    ref_ids <- unique(as.character(current_intervals[[rc]][rows]))
    for (ref_id in ref_ids) {
      ref_rows <- secondary_env_get(id_index, ref_id)
      if (is.null(ref_rows)) {
        ref_rows <- integer(0)
      }
      current_intervals <-
        interval_complete_source_params(
          current_intervals, ref_rows, source_params, impute = impute
        )
    }
  }
  found <-
    expand_secondary_auto(
      current_intervals, requested_secondary, conc = as_PKNCAconc(data),
      group_ref = data$group_ref, ref_vary = data$ref_vary, impute = impute
    )
  data$intervals <- found$intervals
  data$secondary_auto <- found$secondary_auto
  data
}

# Derive a reference interval for every request that has no pointer, creating or
# reusing the interval it needs.  Returns the working-copy intervals and the
# automatic-linkage ledgers.
#
# A request the finder cannot resolve is un-requested here so that the
# in-interval `pknca_error_secondary_needs_ref` abort never fires for it; the
# ledger carries the reason to pk_nca_secondary(), which reports it as an NA
# result (decision 5:  explicit links fail loud, automatic links degrade).
# `ref_vary` is the PKNCAdata() default for the varying group columns.
expand_secondary_auto <- function(intervals, requested_secondary, conc,
                                  group_ref, ref_vary = NULL,
                                  impute = NA_character_) {
  all_intervals <- get.interval.cols()
  describe_cols <-
    interval_describe_cols(
      intervals, impute = impute, all_intervals = all_intervals
    )
  interval_names <- names(intervals)
  conc_ctx <-
    secondary_conc_context(
      conc = conc,
      interval_names = interval_names,
      intervals = intervals,
      all_intervals = all_intervals
    )
  builder <-
    secondary_ref_builder_init(
      intervals = intervals,
      conc_ctx = conc_ctx,
      describe_cols = describe_cols
    )
  active_cols <- secondary_active_param_cols(intervals, all_intervals)
  row_own_keys <-
    if (length(conc_ctx$own_group_cols) > 0L) {
      pknca_interval_group_key(
        intervals[, conc_ctx$own_group_cols, drop = FALSE],
        conc_ctx$own_group_cols
      )
    } else {
      NULL
    }
  link_params <- character(0)
  link_rows <- integer(0)
  link_ref_ids <- character(0)
  failure_params <- character(0)
  failure_reasons <- character(0)
  # Each failure's reasons by group, when the finder judged the row's groups
  # (NULL for a failure of the row as a whole), in the order of `failures`
  failure_groups <- list()
  failure_rows <- integer(0)
  group_entries <- list()
  original_rows <- seq_len(nrow(intervals))
  for (p in requested_secondary) {
    ref_col <- paste0(p, "_ref")
    has_ref_col <- ref_col %in% names(intervals)
    info <- secondary_param_info(p)
    source_params <- unname(info$ref_args)
    group_ref_p <- group_ref_for_param(group_ref, p)
    param_ctx <-
      secondary_param_context(
        conc_ctx = conc_ctx,
        param = p,
        info = info,
        group_ref = group_ref_p,
        interval_names = interval_names,
        ref_vary_default = ref_vary
      )
    p_deps <- spec_all_depends(all_intervals[[p]])
    p_requested <- secondary_is_true_vec(intervals[[p]])
    unlinked_rows <-
      if (has_ref_col) {
        original_rows[p_requested & is.na(intervals[[ref_col]])]
      } else {
        original_rows[p_requested]
      }
    ptr_rows <- integer(0)
    ptr_vals <-
      if (identical(builder$id_kind, "numeric")) numeric(0) else character(0)
    for (r in unlinked_rows) {
      expanded <-
        secondary_row_expanded_params(intervals, r, active_cols, all_intervals)
      if (secondary_legacy_resolvable(intervals, info, expanded = expanded)) {
        next
      }
      row_ref_vary <- interval_ref_vary(intervals, r, p, default = ref_vary)
      by_group <- NULL
      found <-
        find_secondary_reference_groups(
          intervals, r, p, info, conc,
          group_ref = group_ref_p,
          ref_vary = row_ref_vary,
          conc_ctx = conc_ctx,
          param_ctx = param_ctx,
          expanded = expanded,
          row_own_key = if (is.null(row_own_keys)) NULL else row_own_keys[r]
        )
      if (is.list(found)) {
        # The row is judged group by group.  When every group has the same
        # reference, and it is not the row itself, one pointer names it, as for
        # a row with one group; with no reference for any group, the row fails
        # as a whole.
        if (!any(is.na(found$reasons))) {
          by_group <- found
          found <- paste(unique(found$reasons), collapse = "; ")
        } else if (
          all(is.na(found$reasons)) &&
            !any(found$same_row) &&
            (length(found$overrides) == 1L ||
              length(unique(secondary_override_signatures(found$overrides))) ==
                1L)
        ) {
          found <- found$overrides[[1L]]
        } else {
          linked_groups <-
            expand_secondary_groups(
              intervals, r, p, info, found, conc,
              impute = impute,
              builder = builder,
              conc_ctx = conc_ctx,
              is_int_over_spot = param_ctx$st_applicable
            )
          intervals <- linked_groups$intervals
          if (length(linked_groups$added_params) > 0L) {
            active_cols <- union(active_cols, linked_groups$added_params)
          }
          link_params <- c(link_params, linked_groups$link_params)
          link_rows <- c(link_rows, linked_groups$link_rows)
          link_ref_ids <- c(link_ref_ids, linked_groups$link_ref_ids)
          ptr_rows <- c(ptr_rows, r)
          ptr_vals <- c(ptr_vals, linked_groups$ptr_id)
          group_entries <- c(group_entries, linked_groups$entries)
          next
        }
      }
      if (is.null(found)) {
        if (is_metabolite_ratio(p)) {
          # Only `group_ref` can say which analyte is the parent
          abort_mr_needs_parent(p)
        }
        # Not applicable:  the in-interval abort tells the user to give a
        # reference, because there is nothing in the data to derive one from.
        next
      } else if (is.character(found)) {
        failure_params <- c(failure_params, p)
        failure_reasons <- c(failure_reasons, found)
        failure_groups[length(failure_groups) + 1L] <- list(by_group)
        failure_rows <- c(failure_rows, r)
        intervals[[p]][r] <- FALSE
        # The parameter's dependencies stay requested, as they are for a linked
        # request, so that the row has results to report the failure on:  a
        # request alone on its row would otherwise give no result at all
        intervals <-
          interval_ensure_param_cols(
            intervals, p_deps, all_intervals = all_intervals
          )
        for (dep in p_deps) {
          intervals[[dep]][r] <- TRUE
        }
        active_cols <- union(active_cols, p_deps)
      } else {
        linked <-
          interval_link_found_reference(
            intervals, r, p, found, source_params, conc,
            prefix = "autoref", impute = impute,
            builder = builder, conc_ctx = conc_ctx,
            is_int_over_spot = param_ctx$st_applicable
          )
        intervals <- linked$intervals
        if (!linked$created && linked$ref_rows[1L] <= builder$n_orig) {
          active_cols <- union(active_cols, source_params)
        }
        ptr_rows <- c(ptr_rows, r)
        ptr_vals <- c(ptr_vals, linked$id)
        link_params <- c(link_params, p)
        link_rows <- c(link_rows, r)
        link_ref_ids <- c(link_ref_ids, as.character(linked$id))
        rlang::inform(
          secondary_ref_created_text(p, linked),
          class = "pknca_message_secondary_ref_created"
        )
      }
    }
    if (length(ptr_rows) > 0L) {
      intervals <- secondary_builder_flush_orig_ids(builder, intervals)
      intervals <- interval_sync_ref_cols(intervals, p)
      intervals[[p]][ptr_rows] <- TRUE
      intervals[[ref_col]][ptr_rows] <- ptr_vals
      active_cols <- union(active_cols, p)
    }
  }
  intervals <- secondary_builder_finalize(builder, intervals, all_intervals)
  links <-
    data.frame(param = link_params, row = link_rows, ref_id = link_ref_ids)
  failures <-
    cbind(
      intervals[failure_rows, describe_cols, drop = FALSE],
      data.frame(param = failure_params, reason = failure_reasons)
    )
  rownames(failures) <- NULL
  list(
    intervals = intervals,
    secondary_auto =
      list(
        links = links,
        failures = failures,
        failure_groups = failure_groups,
        failure_rows = failure_rows,
        groups = group_entries
      )
  )
}

# How the automatic linkage is announced.  Creating a whole reference interval
# is a change to the analysis, so it is disclosed (decision 4); adding a source
# parameter to it is not.
secondary_ref_created_text <- function(param, linked) {
  override_text <-
    if (length(linked$override) > 0L) {
      vals <- vapply(X = linked$override, FUN = as.character, FUN.VALUE = "")
      paste(names(linked$override), vals, sep = "=", collapse = ", ")
    } else {
      character(0)
    }
  details <-
    paste(
      c(
        override_text,
        sprintf("%s-%s", format(linked$start), format(linked$end))
      ),
      collapse = ", "
    )
  if (linked$created) {
    sprintf(
      "Secondary parameter '%s': created reference interval '%s' (%s).",
      param, as.character(linked$id), details
    )
  } else {
    sprintf(
      "Secondary parameter '%s': using (%s) as the reference interval '%s'.",
      param, details, as.character(linked$id)
    )
  }
}

# TRUE when the parameter can be calculated on this row without any
# cross-interval linkage.  It mirrors the argument-resolution ladder of
# pk.nca.interval():  a column named after the formal supplies the value
# directly, or the reference target is calculated in this same interval (the
# historical same-interval renal clearance), which is disallowed when the target
# is also an own argument because test and reference would then be one value.
# The finder may only fire where that ladder would abort.
secondary_legacy_resolvable <- function(interval_row, info, expanded = NULL) {
  if (is.null(expanded)) {
    expanded <- interval_requested_params(interval_row, expand = TRUE)
  }
  col_names <- names(interval_row)
  ref_args <- info$ref_args
  for (i in seq_along(ref_args)) {
    formal <- names(ref_args)[i]
    target <- ref_args[[i]]
    has_formal <- (formal %in% col_names) && !is.null(interval_row[[formal]])
    has_same <- !(target %in% info$own_args) && (target %in% expanded)
    if (!has_formal && !has_same) {
      return(FALSE)
    }
  }
  TRUE
}

# Rows of `data` belonging to group combination `i` of `groups`
group_row_mask <- function(data, groups, i = 1L, group_cols = names(groups)) {
  ret <- rep(TRUE, nrow(data))
  for (col in group_cols) {
    ret <- ret & (data[[col]] %in% groups[[col]][i])
  }
  ret
}

# Precompute concentration-group metadata shared across rows and parameters
secondary_conc_context <- function(conc, interval_names, intervals = NULL,
                                   all_intervals = get.interval.cols()) {
  if (is.null(conc)) {
    return(list(
      conc = NULL,
      group_cols = character(0),
      subject_col = NULL,
      has_volume_col = FALSE,
      groups = NULL,
      has_volume = logical(0),
      own_group_cols = character(0),
      groups_by_own = NULL,
      subj_keys = NULL,
      duration_index = NULL
    ))
  }
  group_cols <- unlist(conc$columns$groups)
  subject_col <- conc$columns$subject
  volume_col <- conc$columns[["volume"]]
  has_volume_col <- !is.null(volume_col)
  own_group_cols <- group_cols[group_cols %in% interval_names]
  if (length(group_cols) == 0L) {
    return(list(
      conc = conc,
      group_cols = group_cols,
      subject_col = subject_col,
      has_volume_col = has_volume_col,
      groups = NULL,
      has_volume = logical(0),
      own_group_cols = own_group_cols,
      groups_by_own = NULL,
      subj_keys = NULL,
      duration_index = NULL
    ))
  }
  conc_data <- as.data.frame(conc)
  groups <- unique(conc_data[, group_cols, drop = FALSE])
  rownames(groups) <- NULL
  has_volume <- rep(FALSE, nrow(groups))
  if (has_volume_col && nrow(groups) > 0L) {
    vol <- conc_data[[volume_col]]
    pos_rows <- !is.na(vol) & vol > 0
    if (any(pos_rows)) {
      group_keys <- pknca_interval_group_key(groups, group_cols)
      pos_keys <-
        unique(
          pknca_interval_group_key(
            conc_data[pos_rows, group_cols, drop = FALSE],
            group_cols
          )
        )
      has_volume <- group_keys %in% pos_keys
    }
  }
  groups_by_own <-
    if (length(own_group_cols) > 0L) {
      secondary_split_env(pknca_interval_group_key(groups, own_group_cols))
    } else {
      NULL
    }
  subj_keys <-
    if (length(subject_col) == 1L && subject_col %in% group_cols) {
      pknca_interval_group_key(groups, subject_col)
    } else {
      NULL
    }
  duration_index <-
    if (!is.null(intervals)) {
      secondary_duration_index(
        conc = conc, intervals = intervals, all_intervals = all_intervals
      )
    } else {
      NULL
    }
  list(
    conc = conc,
    group_cols = group_cols,
    subject_col = subject_col,
    has_volume_col = has_volume_col,
    groups = groups,
    has_volume = has_volume,
    own_group_cols = own_group_cols,
    groups_by_own = groups_by_own,
    subj_keys = subj_keys,
    duration_index = duration_index
  )
}

# Precompute non-subject keys and pool index for one `compare_cols` set
secondary_non_subj_index <- function(groups, pool_idx, compare_cols,
                                     subject_col) {
  non_subj_cols <- setdiff(compare_cols, subject_col)
  if (length(non_subj_cols) == 0L || length(pool_idx) == 0L) {
    return(list(cols = non_subj_cols, keys = NULL, pool_by_non_subj = NULL))
  }
  keys <- pknca_interval_group_key(groups, non_subj_cols)
  list(
    cols = non_subj_cols,
    keys = keys,
    pool_by_non_subj = secondary_split_env(keys[pool_idx], pool_idx)
  )
}

# Precompute per-parameter candidate pool and subject indices
secondary_param_context <- function(conc_ctx, param, info, group_ref,
                                    interval_names, ref_vary_default = NULL) {
  st_applicable <-
    !is.null(conc_ctx$conc) &&
    conc_ctx$has_volume_col &&
    secondary_interval_over_spot(param, info = info)
  applicable <-
    !is.null(conc_ctx$conc) && (!is.null(group_ref) || st_applicable)
  if (!applicable || length(conc_ctx$group_cols) == 0L) {
    return(list(
      st_applicable = st_applicable,
      applicable = applicable,
      group_ref = group_ref,
      group_ref_match = NULL,
      pool = logical(0),
      pool_idx = integer(0),
      own_subject_only = FALSE,
      steered_cols = character(0),
      pool_by_subj = NULL,
      default_compare_cols = character(0),
      default_non_subj = NULL
    ))
  }
  groups <- conc_ctx$groups
  group_ref_match <-
    if (!is.null(group_ref)) interval_match_groups(groups, group_ref) else NULL
  pool <- rep(TRUE, nrow(groups))
  if (st_applicable) {
    pool <- pool & !conc_ctx$has_volume
  }
  if (!is.null(group_ref_match)) {
    pool <- pool & group_ref_match
  }
  pool_idx <- which(pool)
  subject_col <- conc_ctx$subject_col
  own_subject_only <-
    length(subject_col) == 1L &&
    subject_col %in% conc_ctx$group_cols &&
    !(subject_col %in% names(group_ref))
  steered_cols <-
    if (is.null(group_ref)) conc_ctx$group_cols else names(group_ref)
  pool_by_subj <-
    if (own_subject_only && length(pool_idx) > 0L) {
      secondary_split_env(conc_ctx$subj_keys[pool_idx], pool_idx)
    } else {
      NULL
    }
  default_vary <-
    if (is.null(ref_vary_default)) character(0) else ref_vary_default
  default_compare_cols <-
    setdiff(conc_ctx$group_cols, setdiff(default_vary, interval_names))
  default_non_subj <-
    if (own_subject_only && (subject_col %in% default_compare_cols)) {
      secondary_non_subj_index(
        groups, pool_idx, default_compare_cols, subject_col
      )
    } else {
      NULL
    }
  list(
    st_applicable = st_applicable,
    applicable = applicable,
    group_ref = group_ref,
    group_ref_match = group_ref_match,
    pool = pool,
    pool_idx = pool_idx,
    own_subject_only = own_subject_only,
    steered_cols = steered_cols,
    pool_by_subj = pool_by_subj,
    default_compare_cols = default_compare_cols,
    default_non_subj = default_non_subj
  )
}

secondary_empty_candidates <- function(n_col, other_subj) {
  list(
    candidates = integer(0),
    distance = integer(0),
    diff_mat = matrix(logical(0), nrow = 0L, ncol = n_col),
    has_other_subject = other_subj
  )
}

# Candidate reference indices, differing-column matrix, and distances for
# group `i`
secondary_group_candidates <- function(groups, i, compare_cols, pool_idx,
                                       own_subject_only, subject_col,
                                       subj_keys, pool_by_subj,
                                       non_subj_info) {
  n_col <- length(compare_cols)
  use_subj_filter <- own_subject_only && (subject_col %in% compare_cols)
  same_subj <- NULL
  has_non_subj <- FALSE
  if (use_subj_filter) {
    same_subj <- secondary_env_get(pool_by_subj, subj_keys[i])
    if (is.null(same_subj)) {
      same_subj <- integer(0)
    }
    has_non_subj <- length(non_subj_info$cols) > 0L
    if (!has_non_subj) {
      raw_cand <- setdiff(pool_idx, c(same_subj, i))
    } else {
      same_non_subj <-
        secondary_env_get(non_subj_info$pool_by_non_subj, non_subj_info$keys[i])
      raw_cand <- sort(unique(c(same_subj, same_non_subj)))
      raw_cand <- raw_cand[raw_cand != i]
    }
  } else {
    raw_cand <- pool_idx[pool_idx != i]
  }
  if (length(raw_cand) == 0L || n_col == 0L) {
    other_subj <-
      use_subj_filter && has_non_subj &&
      (sum(pool_idx != i) > sum(same_subj != i))
    return(secondary_empty_candidates(n_col, other_subj))
  }
  n_c <- length(raw_cand)
  diff_mat <- matrix(FALSE, nrow = n_c, ncol = n_col)
  distance <- integer(n_c)
  for (m in seq_len(n_col)) {
    col <- compare_cols[m]
    col_diff <- !(groups[[col]][raw_cand] %in% groups[[col]][i])
    diff_mat[, m] <- col_diff
    distance <- distance + col_diff
  }
  keep <- distance > 0L
  if (!any(keep)) {
    other_subj <-
      use_subj_filter && has_non_subj &&
      (sum(pool_idx != i) > sum(same_subj != i))
    return(secondary_empty_candidates(n_col, other_subj))
  }
  list(
    candidates = raw_cand[keep],
    distance = distance[keep],
    diff_mat = diff_mat[keep, , drop = FALSE],
    has_other_subject = FALSE
  )
}

# The reference group's values as they have to be written into the intervals:  a
# factor in the concentration data becomes the character the intervals hold.
interval_override_values <- function(groups, j, cols) {
  ret <- list()
  for (col in cols) {
    value <- groups[[col]][j]
    ret[[col]] <- if (is.factor(value)) as.character(value) else value
  }
  ret
}

# For one requesting intervals row and secondary parameter, derive the reference
# group's values from the data, for each group the row covers.  Returns NULL when
# the finder does not apply (the caller then leaves the request alone for the
# in-interval needs-reference abort), a character string holding the reason when
# no group of the row can have a reference judged at all, or a list with one
# element per group the row covers:
#
# * `groups`:  the groups (a data.frame of the group columns);
# * `overrides`:  the group-column values of each group's reference, NULL where
#   it has none;
# * `reasons`:  why a group has no reference (NA where it has one);
# * `is_reference`:  the group matches `group_ref`, so it is a reference itself;
# * `same_row`:  the reference differs only in group columns that the intervals
#   do not have, so the requesting row covers the reference itself.
#
# A reference is always the subject's own profile (decision 10), so the
# profiles of other subjects are not candidates, unless `group_ref` names the
# subject column itself.  Another subject's profile is one that differs in the
# subject column and in another group column:  the subject column is the last
# group column unless PKNCAconc() is told otherwise, so it can be what tells
# the profiles of one subject apart (the sample type or the analyte), and a
# profile differing in it alone is then the same subject's.  Under the
# sample-type rule a spot-sample profile is the reference itself.  A reference
# within the requesting row may differ only in the columns that `group_ref`
# names (any column for the sample-type rule, which names none):  the row
# covers every value of the columns the intervals do not have, so a difference
# in another of them would take a profile that the row's own group does not
# have from an unrelated group.
#
# The rule is mechanical, never a list of parameter names:  the finder applies
# where the parameter measures an interval collection while everything it
# references is a spot sample (renal clearance) and the concentration data
# declare the collection volume that tells the two kinds of profile apart, or
# wherever `group_ref` names the reference profiles itself.
#
# The group columns in `ref_vary` (a crossover's period) are not differences:
# they neither count towards a candidate's distance nor become overrides, and a
# candidate differing from the interval's own profile only in them is the same
# profile at another time rather than a reference.  Candidates that differ from
# each other only in them describe one reference interval, and pk.nca() picks
# the profile (or reports the ambiguity) per instance.  A varying column that
# the intervals carry is pinned by the reference interval, as in pk.nca(), so
# it is an ordinary difference here.
find_secondary_reference_groups <- function(intervals, row, param, info, conc,
                                            group_ref, ref_vary = character(0),
                                            conc_ctx = NULL, param_ctx = NULL,
                                            expanded = NULL,
                                            row_own_key = NULL) {
  interval_names <- names(intervals)
  if (is.null(conc_ctx)) {
    conc_ctx <-
      secondary_conc_context(conc = conc, interval_names = interval_names)
  }
  if (is.null(param_ctx)) {
    param_ctx <-
      secondary_param_context(
        conc_ctx = conc_ctx,
        param = param,
        info = info,
        group_ref = group_ref,
        interval_names = interval_names,
        ref_vary_default = ref_vary
      )
  }
  if (!param_ctx$applicable) {
    return(NULL)
  }
  group_cols <- conc_ctx$group_cols
  if (length(group_cols) == 0L) {
    return(
      paste(
        "The concentration data have no groups, so no reference profile",
        "can be distinguished"
      )
    )
  }
  groups <- conc_ctx$groups
  st_applicable <- param_ctx$st_applicable
  group_ref_match <- param_ctx$group_ref_match
  pool <- param_ctx$pool
  pool_idx <- param_ctx$pool_idx
  if (length(pool_idx) == 0L) {
    return(
      if (is.null(group_ref)) {
        "No candidate reference profile is available in the data"
      } else {
        "No profile in the data matches `group_ref`"
      }
    )
  }
  own_group_cols <- conc_ctx$own_group_cols
  own_idx <-
    if (length(own_group_cols) == 0L) {
      seq_len(nrow(groups))
    } else {
      if (is.null(row_own_key)) {
        row_vals <- vector(mode = "list", length = length(own_group_cols))
        names(row_vals) <- own_group_cols
        for (col in own_group_cols) {
          row_vals[[col]] <- intervals[[col]][row]
        }
        row_own_key <- pknca_interval_group_key(row_vals, own_group_cols)
      }
      secondary_env_get(conc_ctx$groups_by_own, row_own_key)
    }
  if (length(own_idx) == 0L) {
    return("The interval matches no group in the concentration data")
  }
  compare_cols <- setdiff(group_cols, setdiff(ref_vary, interval_names))
  subject_col <- conc_ctx$subject_col
  own_subject_only <- param_ctx$own_subject_only
  steered_cols <- param_ctx$steered_cols
  non_subj_info <-
    if (own_subject_only && (subject_col %in% compare_cols)) {
      if (identical(compare_cols, param_ctx$default_compare_cols)) {
        param_ctx$default_non_subj
      } else {
        secondary_non_subj_index(groups, pool_idx, compare_cols, subject_col)
      }
    } else {
      NULL
    }
  # The requesting row can be its own groups' reference only when it calculates
  # what the reference supplies, so that nothing the row did not request is
  # added to its results
  if (is.null(expanded)) {
    expanded <-
      interval_requested_params(intervals[row, , drop = FALSE], expand = TRUE)
  }
  row_has_sources <- all(unname(info$ref_args) %in% expanded)
  n_own <- length(own_idx)
  overrides <- vector(mode = "list", length = n_own)
  reasons <- rep(NA_character_, n_own)
  is_reference <- rep(FALSE, n_own)
  same_row <- rep(FALSE, n_own)
  for (k in seq_len(n_own)) {
    i <- own_idx[k]
    if (!is.null(group_ref) && group_ref_match[i]) {
      reasons[k] <- secondary_reference_itself_text("it matches `group_ref`")
      is_reference[k] <- TRUE
      next
    }
    if (st_applicable && pool[i]) {
      # A spot-sample profile is what an interval collection references
      reasons[k] <-
        secondary_reference_itself_text("it has no collection volume")
      is_reference[k] <- TRUE
      next
    }
    cand_info <-
      secondary_group_candidates(
        groups = groups,
        i = i,
        compare_cols = compare_cols,
        pool_idx = pool_idx,
        own_subject_only = own_subject_only,
        subject_col = subject_col,
        subj_keys = conc_ctx$subj_keys,
        pool_by_subj = param_ctx$pool_by_subj,
        non_subj_info = non_subj_info
      )
    candidates <- cand_info$candidates
    if (length(candidates) == 0L) {
      reasons[k] <-
        sprintf(
          "No reference profile is available for %s%s",
          name_value_text(groups[i, , drop = FALSE]),
          if (cand_info$has_other_subject) {
            " (a reference is the subject's own profile)"
          } else {
            ""
          }
        )
      next
    }
    min_dist <- min(cand_info$distance)
    nearest_pos <- which(cand_info$distance == min_dist)
    nearest <- candidates[nearest_pos]
    if (length(nearest) > 1L) {
      nearest_overrides <- character(length(nearest))
      for (m in seq_along(nearest)) {
        diff_cols_m <- compare_cols[cand_info$diff_mat[nearest_pos[m], ]]
        nearest_overrides[m] <-
          name_value_text(groups[nearest[m], diff_cols_m, drop = FALSE])
      }
      if (length(unique(nearest_overrides)) > 1L) {
        tied_cols <- character(0)
        for (m in seq_along(nearest)) {
          tied_cols <-
            c(tied_cols, compare_cols[cand_info$diff_mat[nearest_pos[m], ]])
        }
        tied_cols <- unique(tied_cols)
        reasons[k] <-
          sprintf(
            "More than one reference profile is equally close (%s)",
            paste(
              sprintf(
                "(%s)",
                name_value_text(groups[nearest, tied_cols, drop = FALSE])
              ),
              collapse = ", "
            )
          )
        next
      }
    }
    differing <- compare_cols[cand_info$diff_mat[nearest_pos[1L], ]]
    inexpressible <- setdiff(differing, interval_names)
    unsteered <- setdiff(inexpressible, steered_cols)
    if (length(unsteered) > 0L && length(inexpressible) == length(differing)) {
      # The nearest profile would be within the requesting row, but it differs
      # in a column that `group_ref` does not steer, so it is not this group's
      # reference
      reasons[k] <-
        sprintf(
          paste0(
            "No reference profile is available for %s:  the nearest (%s) ",
            "also differs in %s, which `group_ref` does not name (a column ",
            "belongs in `ref_vary` only when the same subject's profile at ",
            "another value of it is a valid reference, as another period of ",
            "a crossover is)"
          ),
          name_value_text(groups[i, , drop = FALSE]),
          name_value_text(groups[nearest[1L], differing, drop = FALSE]),
          paste(sprintf("'%s'", unsteered), collapse = ", ")
        )
      next
    }
    if (length(inexpressible) > 0L &&
        (length(inexpressible) < length(differing) || !row_has_sources)) {
      # The reference differs in a column the intervals pin as well, so it is
      # not within the requesting row, or the row does not calculate what the
      # reference supplies, or it differs in a column that is not steered; and
      # a reference interval cannot name the columns the intervals do not have
      reasons[k] <- secondary_inexpressible_text(inexpressible, param)
      next
    }
    # A reference differing only in columns the intervals do not have is within
    # the requesting row, which covers every value of those columns
    same_row[k] <- length(inexpressible) > 0L
    overrides[[k]] <- interval_override_values(groups, nearest[1L], differing)
  }
  groups_own <- groups[own_idx, , drop = FALSE]
  rownames(groups_own) <- NULL
  list(
    groups = groups_own, overrides = overrides, reasons = reasons,
    is_reference = is_reference, same_row = same_row
  )
}

# The reason a group that is a reference itself has no result, and `why` it is
# one
secondary_reference_itself_text <- function(why) {
  sprintf("The profile is the reference itself (%s)", why)
}

secondary_inexpressible_text <- function(cols, param) {
  sprintf(
    "Add %s to the intervals so the reference can be expressed, or set '%s_ref'",
    paste(sprintf("'%s'", cols), collapse = ", "), param
  )
}

# The one reference of every group an intervals row covers, as a pointer can
# name it:  a named list of group-column overrides, a character string holding
# the reason there is none, or NULL when the finder does not apply.  A pointer
# names one reference interval for the whole row, so every group needs the same
# reference, and the reference cannot be the requesting row itself.
find_secondary_reference <- function(intervals, row, param, info, conc,
                                     group_ref, ref_vary = character(0),
                                     conc_ctx = NULL, param_ctx = NULL,
                                     expanded = NULL, row_own_key = NULL) {
  found <-
    find_secondary_reference_groups(
      intervals, row, param, info, conc,
      group_ref = group_ref, ref_vary = ref_vary,
      conc_ctx = conc_ctx, param_ctx = param_ctx,
      expanded = expanded, row_own_key = row_own_key
    )
  if (!is.list(found)) {
    return(found)
  }
  reasons <- found$reasons
  for (k in which(found$same_row)) {
    reasons[k] <-
      secondary_inexpressible_text(names(found$overrides[[k]]), param)
  }
  reasons <- reasons[!is.na(reasons)]
  if (length(reasons) > 0L) {
    return(paste(unique(reasons), collapse = "; "))
  }
  if (length(found$overrides) > 1L) {
    signatures <- secondary_override_signatures(found$overrides)
    if (length(unique(signatures)) > 1L) {
      return(
        sprintf(
          paste0(
            "The interval's groups need different reference profiles (%s); ",
            "set '%s_ref' or give `group_ref` to PKNCAdata()"
          ),
          paste(unique(signatures), collapse = "; "), param
        )
      )
    }
  }
  found$overrides[[1L]]
}

secondary_override_one_signature <- function(x) {
  if (is.null(x)) {
    NA_character_
  } else {
    vals <- vapply(X = x, FUN = as.character, FUN.VALUE = "")
    paste(names(x), vals, sep = "=", collapse = ", ")
  }
}

# The text of each reference's group-column overrides (NA where there is none),
# which tells the distinct references apart
secondary_override_signatures <- function(overrides) {
  vapply(
    X = overrides,
    FUN = secondary_override_one_signature,
    FUN.VALUE = ""
  )
}

# Link the request for `param` on `row` group by group:  each distinct
# reference of the groups the finder judged (`found`, from
# find_secondary_reference_groups()) is reused or created, or is the requesting
# row itself, and announced.  The row's pointer names the first of them, which
# defers the request to pk_nca_secondary(); the returned entries give each
# group its own reference, or the reason it has none.
expand_secondary_groups <- function(intervals, row, param, info, found, conc,
                                    impute = NA_character_, builder, conc_ctx,
                                    is_int_over_spot) {
  source_params <- unname(info$ref_args)
  ids <- list()
  link_params <- character(0)
  link_rows <- integer(0)
  link_ref_ids <- character(0)
  entries <- list()
  added_params <- character(0)
  signatures <- secondary_override_signatures(found$overrides)
  group_keys <-
    pknca_interval_group_key(found$groups, names(found$groups))
  # The requesting row as a reference, once it is linked:  groups whose
  # references within the row differ in their overrides share its identifier
  same_row_id <- NULL
  for (k in seq_len(nrow(found$groups))) {
    entry <-
      list(
        param = param, row = row, group = found$groups[k, , drop = FALSE],
        key = group_keys[k],
        ref_id = NULL, override = list(), reason = found$reasons[k],
        is_reference = found$is_reference[k]
      )
    if (is.na(entry$reason)) {
      override <- found$overrides[[k]]
      sig <- signatures[k]
      if (is.null(ids[[sig]]) && found$same_row[k] && !is.null(same_row_id)) {
        ids[[sig]] <- same_row_id
      } else if (is.null(ids[[sig]])) {
        if (found$same_row[k]) {
          id <- secondary_builder_orig_id(builder, row, prefix = "autoref")
          intervals <-
            interval_complete_source_params(
              intervals, row, source_params, impute = impute
            )
          added_params <- union(added_params, source_params)
          linked <-
            list(
              id = id, created = FALSE, override = override,
              start = intervals$start[row], end = intervals$end[row]
            )
          same_row_id <- linked$id
        } else {
          linked <-
            interval_link_found_reference(
              intervals, row, param, override, source_params, conc,
              prefix = "autoref", impute = impute,
              builder = builder, conc_ctx = conc_ctx,
              is_int_over_spot = is_int_over_spot
            )
          intervals <- linked$intervals
          if (!linked$created && linked$ref_rows[1L] <= builder$n_orig) {
            added_params <- union(added_params, source_params)
          }
        }
        ids[[sig]] <- linked$id
        link_params <- c(link_params, param)
        link_rows <- c(link_rows, as.integer(row))
        link_ref_ids <- c(link_ref_ids, as.character(linked$id))
        rlang::inform(
          secondary_ref_created_text(param, linked),
          class = "pknca_message_secondary_ref_created"
        )
      }
      entry$ref_id <- ids[[sig]]
      entry$override <- override
    }
    entries[[k]] <- entry
  }
  list(
    intervals = intervals,
    link_params = link_params,
    link_rows = link_rows,
    link_ref_ids = link_ref_ids,
    ptr_id = ids[[1L]],
    added_params = added_params,
    entries = entries
  )
}

# Build a hashed map from group key to entry for O(1) lookup per instance
secondary_group_entry_map <- function(entries) {
  env <- new.env(hash = TRUE, parent = emptyenv())
  for (i in seq_along(entries)) {
    key <- entries[[i]]$key
    if (is.null(secondary_env_get(env, key))) {
      secondary_env_set(env, key, entries[[i]])
    }
  }
  list(env = env, group_cols = names(entries[[1L]]$group))
}

# The entry of `entry_map` (from secondary_group_entry_map()) for `own_group`
secondary_group_entry_lookup <- function(entry_map, own_group) {
  key <- pknca_interval_group_key(own_group, entry_map$group_cols)
  entry <- secondary_env_get(entry_map$env, key)
  if (is.null(entry)) {
    # Every group with results is a group of the concentration data, which the
    # finder judged
    rlang::abort(
      "Please report a bug:  no reference was judged for a group",
      class = "pknca_error_internal_secondary_group"
    ) # nocov
  }
  entry
}

# Initialize batched state for automatic reference creation and reuse so that
# created rows are materialized once and lookup/ID generation stay O(1)
secondary_ref_builder_init <- function(intervals, conc_ctx, describe_cols) {
  builder <- new.env(parent = emptyenv())
  n_orig <- nrow(intervals)
  builder$n_orig <- n_orig
  builder$describe_cols <- describe_cols
  own_group_cols <- conc_ctx$own_group_cols
  builder$own_group_cols <- own_group_cols
  orig_keys <- pknca_interval_window_key(intervals, own_group_cols)
  builder$ref_index <- secondary_split_env(orig_keys)
  existing_id <- intervals[["interval_id"]]
  if (is.null(existing_id) ||
      (is.logical(existing_id) && all(is.na(existing_id)))) {
    builder$id_kind <- "character"
    builder$orig_id_vals <- rep(NA_character_, n_orig)
    builder$id_touched <- FALSE
    builder$used_ids <- new.env(hash = TRUE, parent = emptyenv())
  } else if (is.factor(existing_id)) {
    builder$id_kind <- "factor"
    builder$orig_id_vals <- as.character(existing_id)
    builder$id_touched <- TRUE
    builder$base_levels <- levels(existing_id)
    builder$new_levels <- character(0)
    used <- unique(c(builder$base_levels, stats::na.omit(builder$orig_id_vals)))
    builder$used_ids <- secondary_set_env(used)
  } else if (is.numeric(existing_id)) {
    builder$id_kind <- "numeric"
    builder$orig_id_vals <- existing_id
    builder$id_touched <- TRUE
    builder$max_id <-
      if (all(is.na(existing_id))) 0 else max(existing_id, na.rm = TRUE)
  } else {
    builder$id_kind <- "character"
    builder$orig_id_vals <- as.character(existing_id)
    builder$id_touched <- TRUE
    builder$used_ids <-
      secondary_set_env(unique(stats::na.omit(builder$orig_id_vals)))
  }
  builder$prefix_counters <- new.env(hash = TRUE, parent = emptyenv())
  builder$created <- list()
  builder$created_n <- 0L
  builder$source_params_needed <- character(0)
  builder
}

# Allocate the next unused interval identifier matching `builder$id_kind`
secondary_builder_next_id <- function(builder, prefix) {
  builder$id_touched <- TRUE
  if (identical(builder$id_kind, "numeric")) {
    builder$max_id <- builder$max_id + 1L
    return(builder$max_id)
  }
  k <- get0(prefix, envir = builder$prefix_counters, inherits = FALSE)
  if (is.null(k)) {
    k <- 0L
  }
  repeat {
    k <- k + 1L
    cand <- paste0(prefix, k)
    if (is.null(secondary_env_get(builder$used_ids, cand))) {
      break
    }
  }
  assign(prefix, k, envir = builder$prefix_counters)
  secondary_env_set(builder$used_ids, cand, TRUE)
  if (identical(builder$id_kind, "factor")) {
    builder$new_levels <- c(builder$new_levels, cand)
  }
  cand
}

# Return the existing identifier of original rows `ref_rows`, or allocate one
# and fill any blank entries in `builder$orig_id_vals`
secondary_builder_orig_id <- function(builder, ref_rows, prefix) {
  current <- stats::na.omit(builder$orig_id_vals[ref_rows])
  id <-
    if (length(current) > 0L) {
      current[1L]
    } else {
      secondary_builder_next_id(builder, prefix)
    }
  blank <- ref_rows[is.na(builder$orig_id_vals[ref_rows])]
  if (length(blank) > 0L) {
    builder$orig_id_vals[blank] <- id
  }
  id
}

# Write `builder`'s original-row interval identifiers (and any new factor
# levels) into `intervals`
secondary_builder_flush_orig_ids <- function(builder, intervals) {
  if (!builder$id_touched) {
    return(intervals)
  }
  if (identical(builder$id_kind, "factor")) {
    all_levels <- c(builder$base_levels, builder$new_levels)
    intervals$interval_id <- factor(builder$orig_id_vals, levels = all_levels)
  } else {
    intervals$interval_id <- builder$orig_id_vals
  }
  intervals
}

# Combine one describe-column's values across all pending created rows
secondary_collect_desc_col <- function(created, col) {
  m <- length(created)
  vals <- vector(mode = "list", length = m)
  has_factor <- FALSE
  all_factor <- TRUE
  for (i in seq_len(m)) {
    v <- created[[i]]$desc[[col]]
    vals[[i]] <- v
    if (is.factor(v)) {
      has_factor <- TRUE
    } else {
      all_factor <- FALSE
    }
  }
  if (has_factor && !all_factor) {
    return(vapply(X = vals, FUN = as.character, FUN.VALUE = ""))
  }
  out <- do.call(c, vals)
  if (inherits(vals[[1L]], "POSIXct")) {
    attr(out, "tzone") <- attr(vals[[1L]], "tzone")
  }
  out
}

# Materialize all pending created reference rows in one vectorized pass and
# bind them onto `intervals` once
secondary_builder_finalize <- function(builder, intervals, all_intervals) {
  intervals <- secondary_builder_flush_orig_ids(builder, intervals)
  intervals <-
    interval_ensure_param_cols(
      intervals, builder$source_params_needed, all_intervals = all_intervals
    )
  m <- builder$created_n
  if (m > 0L) {
    col_names <- names(intervals)
    param_names <- names(all_intervals)
    desc_cols <- builder$describe_cols
    source_needed <- builder$source_params_needed
    source_masks <- vector(mode = "list", length = length(source_needed))
    names(source_masks) <- source_needed
    for (sp in source_needed) {
      mask <- logical(m)
      for (i in seq_len(m)) {
        mask[i] <- sp %in% builder$created[[i]]$source_params
      }
      source_masks[[sp]] <- mask
    }
    cols <- vector(mode = "list", length = length(col_names))
    names(cols) <- col_names
    for (col in col_names) {
      if (col %in% desc_cols) {
        cols[[col]] <- secondary_collect_desc_col(builder$created, col)
      } else if (identical(col, "interval_id")) {
        id_vals <-
          if (identical(builder$id_kind, "numeric")) {
            do.call(c, lapply(X = builder$created, FUN = "[[", "id"))
          } else {
            vapply(
              X = builder$created, FUN = "[[", "id", FUN.VALUE = ""
            )
          }
        cols[[col]] <-
          if (identical(builder$id_kind, "factor")) {
            factor(id_vals, levels = c(builder$base_levels, builder$new_levels))
          } else {
            id_vals
          }
      } else if (col %in% source_needed) {
        vec <- rep(all_intervals[[col]]$values[1L], m)
        vec[source_masks[[col]]] <- TRUE
        cols[[col]] <- vec
      } else if (col %in% param_names) {
        cols[[col]] <- rep(all_intervals[[col]]$values[1L], m)
      } else if (identical(col, "impute")) {
        cols[[col]] <- rep(NA_character_, m)
      } else {
        cols[[col]] <- intervals[[col]][rep(NA_integer_, m)]
      }
    }
    created_df <- list2DF(cols)
    intervals <- rbind(intervals, created_df)
    rownames(intervals) <- NULL
  }
  if (identical(builder$id_kind, "factor") && builder$id_touched) {
    all_ref_cols <- interval_ref_cols(intervals)
    id_levels <- levels(intervals$interval_id)
    for (col in all_ref_cols) {
      if (is.factor(intervals[[col]]) &&
          !identical(levels(intervals[[col]]), id_levels)) {
        intervals[[col]] <-
          factor(as.character(intervals[[col]]), levels = id_levels)
      }
    }
  }
  intervals
}

# Reuse or create the reference interval the finder derived, recording pending
# created rows in `builder` so they are materialized once.  A created
# interval-over-spot reference spans the requesting row's collections whole, as
# a reference created by interval_add_secondary() does.
interval_link_found_reference <- function(intervals, row, param, override,
                                          source_params, conc, prefix = "ref",
                                          impute = NA_character_, builder,
                                          conc_ctx, is_int_over_spot) {
  ref_end <-
    if (is_int_over_spot && !is.null(conc_ctx$duration_index)) {
      secondary_collection_end_row(intervals, row, conc_ctx$duration_index)
    } else {
      intervals$end[row]
    }
  own_group_cols <- builder$own_group_cols
  key_vals <- vector(mode = "list", length = length(own_group_cols) + 2L)
  names(key_vals) <- c("start", "end", own_group_cols)
  key_vals$start <- intervals$start[row]
  key_vals$end <- ref_end
  override_names <- names(override)
  for (col in own_group_cols) {
    key_vals[[col]] <-
      if (col %in% override_names) override[[col]] else intervals[[col]][row]
  }
  key <- pknca_interval_window_key(key_vals, own_group_cols)
  matched <- secondary_env_get(builder$ref_index, key)
  ref_rows <- if (is.null(matched)) integer(0) else matched[matched != row]
  created <- length(ref_rows) == 0L
  if (created) {
    desc_cols <- builder$describe_cols
    desc <- vector(mode = "list", length = length(desc_cols))
    names(desc) <- desc_cols
    for (col in desc_cols) {
      desc[[col]] <- intervals[[col]][row]
    }
    desc$end <- ref_end
    for (col in override_names) {
      desc[[col]] <- override[[col]]
    }
    id <- secondary_builder_next_id(builder, prefix)
    builder$created_n <- builder$created_n + 1L
    new_row_idx <- builder$n_orig + builder$created_n
    builder$created[[builder$created_n]] <-
      list(
        desc = desc,
        id = id,
        source_params = unique(source_params),
        start = desc$start,
        end = desc$end
      )
    builder$source_params_needed <-
      union(builder$source_params_needed, source_params)
    secondary_env_set(builder$ref_index, key, c(matched, new_row_idx))
    return(list(
      intervals = intervals,
      id = id,
      created = TRUE,
      ref_rows = new_row_idx,
      override = override,
      start = desc$start,
      end = desc$end,
      desc = desc
    ))
  }
  if (ref_rows[1L] > builder$n_orig) {
    c_idx <- ref_rows[1L] - builder$n_orig
    rec <- builder$created[[c_idx]]
    rec$source_params <- union(rec$source_params, source_params)
    builder$created[[c_idx]] <- rec
    builder$source_params_needed <-
      union(builder$source_params_needed, source_params)
    return(list(
      intervals = intervals,
      id = rec$id,
      created = FALSE,
      ref_rows = ref_rows,
      override = override,
      start = rec$start,
      end = rec$end,
      desc = rec$desc
    ))
  }
  id <- secondary_builder_orig_id(builder, ref_rows, prefix)
  intervals <-
    interval_complete_source_params(
      intervals, ref_rows, source_params, impute = impute
    )
  list(
    intervals = intervals,
    id = id,
    created = FALSE,
    ref_rows = ref_rows,
    override = override,
    start = intervals$start[ref_rows[1L]],
    end = intervals$end[ref_rows[1L]],
    desc = NULL
  )
}

# Clear reference pointers and varying-column declarations whose parameter is
# no longer requested on the row.  interval_remove_param() calls this so that
# removing a secondary parameter also removes its linkage instead of leaving a
# pointer that fails check.interval.specification().
clear_orphan_ref_pointers <- function(intervals) {
  params <- intersect(names(intervals), names(get.interval.cols()))
  for (current_param in params) {
    not_requested <- !vapply(X = intervals[[current_param]], FUN = isTRUE, FUN.VALUE = TRUE)
    for (link_col in intersect(c(paste0(current_param, "_ref"), ref_vary_col(current_param)), names(intervals))) {
      orphan <- !is.na(intervals[[link_col]]) & not_requested
      intervals[[link_col]][orphan] <- NA
    }
  }
  intervals
}

# Text key of PPTESTCD, start, end and the group columns, one per row of
# `values` (a data.frame of results or a list holding one instance).
secondary_lookup_key <- function(values, group_cols) {
  if (length(values$start) == 0L) {
    return(character(0))
  }
  paste(
    pknca_grpid_key_text(values$PPTESTCD),
    pknca_interval_window_key(values, group_cols),
    sep = "\r"
  )
}

# Row indices of `results` for each key in a hashed environment, so that many
# lookups in one table cost one pass over it rather than one pass each.
secondary_lookup_index <- function(results, group_cols) {
  idx_list <-
    split(seq_len(nrow(results)), secondary_lookup_key(results, group_cols))
  list2env(idx_list, hash = TRUE, parent = emptyenv())
}

# Retrieve or build the lookup index for `cols` in hashed map `indices`
secondary_get_lookup_index <- function(indices, results, cols) {
  key <- secondary_index_key(cols)
  idx <- get0(key, envir = indices, inherits = FALSE)
  if (is.null(idx)) {
    idx <- secondary_lookup_index(results, cols)
    assign(key, idx, envir = indices)
  }
  idx
}

# Retrieve or build the window index `(start, end, scope_cols)` in hashed map
# `window_indices`
secondary_get_window_index <- function(window_indices, results, scope_cols) {
  key <- secondary_index_key(scope_cols)
  idx <- get0(key, envir = window_indices, inherits = FALSE)
  if (is.null(idx)) {
    keys <- pknca_interval_window_key(results, scope_cols)
    idx <- secondary_split_env(keys)
    assign(key, idx, envir = window_indices)
  }
  idx
}

# Build the window key for a single row of `data` without slicing the data.frame
secondary_window_row_key <- function(data, row, scope_cols) {
  vals <- vector(mode = "list", length = length(scope_cols) + 2L)
  names(vals) <- c("start", "end", scope_cols)
  vals$start <- data$start[row]
  vals$end <- data$end[row]
  for (col in scope_cols) {
    vals[[col]] <- data[[col]][row]
  }
  pknca_interval_window_key(vals, scope_cols)
}

# Row indices of `results` matching `param`, `start`, `end`, and `group_values`
# across `group_cols` using `index` from secondary_lookup_index().
secondary_lookup_idx <- function(results, group_values, start, end, param,
                                 group_cols, index) {
  key <-
    secondary_lookup_key(
      c(
        list(PPTESTCD = param, start = start, end = end),
        as.list(group_values)[group_cols]
      ),
      group_cols
    )
  ret <- get0(key, envir = index, inherits = FALSE)
  if (is.null(ret)) integer(0) else ret
}

# The single result value of `param` for one instance.  Returns
# list(value, exclude, n) with n the number of matching rows; the caller decides
# what n != 1 means.
secondary_lookup <- function(results, group_values, start, end, param,
                             group_cols, exclude_col = "exclude", index) {
  idx <-
    secondary_lookup_idx(
      results, group_values, start, end, param, group_cols, index = index
    )
  list(
    value = if (length(idx) == 1L) results$PPORRES[idx] else NA_real_,
    exclude = if (length(idx) == 1L) {
      results[[exclude_col]][idx]
    } else {
      NA_character_
    },
    n = length(idx)
  )
}

# Combine group values with kept interval column values (if any) for a lookup.
secondary_combine_key_values <- function(group_values, keep_values) {
  if (is.null(keep_values) || ncol(keep_values) == 0L) {
    return(group_values)
  }
  if (ncol(group_values) == 0L) {
    return(keep_values)
  }
  cbind(group_values, keep_values)
}

# Cache key for one column set in propagate_secondary_exclusions().
secondary_index_key <- function(cols) {
  paste(c("groups", cols), collapse = "\r")
}

# The single row of a reference interval that owns `target` when kept interval
# columns distinguish split rows in `results`:  the only row of `ref_rows` when
# there is one, or the single row that explicitly requests `target` when
# `ref_rows` spans multiple split rows.  Returns NA_integer_ when no single row
# owns `target` (for example when more than one split row requests it, which
# remains ambiguous).
secondary_ref_target_row <- function(intervals, ref_rows, target) {
  if (length(ref_rows) == 1L) {
    return(ref_rows[1L])
  }
  if (length(ref_rows) > 1L && target %in% names(intervals)) {
    requested <-
      ref_rows[
        vapply(
          X = intervals[[target]][ref_rows],
          FUN = isTRUE,
          FUN.VALUE = TRUE
        )
      ]
    if (length(requested) == 1L) {
      return(requested[1L])
    }
  }
  NA_integer_
}

interval_col_constant_on_rows <- function(col, intervals, rows) {
  length(unique(intervals[[col]][rows])) == 1L
}

# Columns of `keep_cols` that take one value across all `ref_rows`.
secondary_ref_constant_keep_cols <- function(intervals, ref_rows, keep_cols) {
  if (length(keep_cols) == 0L || length(ref_rows) == 0L) {
    return(character(0))
  }
  keep_cols[
    vapply(
      X = keep_cols,
      FUN = interval_col_constant_on_rows,
      FUN.VALUE = TRUE,
      intervals = intervals,
      rows = ref_rows
    )
  ]
}

# Look up one parameter row, scoping by `keep_values` (a 1-row data.frame of
# kept interval columns) when provided and present in `results`.
secondary_lookup_with_keep <- function(results, group_values, keep_values,
                                       start, end, param, group_cols,
                                       exclude_col = "exclude", indices) {
  use_keep <-
    !is.null(keep_values) &&
    ncol(keep_values) > 0L &&
    all(names(keep_values) %in% names(results))
  if (use_keep) {
    lookup_group <- secondary_combine_key_values(group_values, keep_values)
    lookup_cols <- c(group_cols, names(keep_values))
  } else {
    lookup_group <- group_values
    lookup_cols <- group_cols
  }
  lookup_index <- secondary_get_lookup_index(indices, results, lookup_cols)
  secondary_lookup(
    results, lookup_group, start, end, param, lookup_cols,
    exclude_col = exclude_col, index = lookup_index
  )
}

# The values of the varying columns `free_cols` that the reference of one
# instance can take:  the distinct `free_cols` combinations among the results of
# the source parameters `targets` in the reference interval's times, matching
# `ref_group` on every other group column.  The caller needs exactly one.
secondary_ref_candidates <- function(results, ref_group, free_cols, start, end,
                                     targets, result_group_cols,
                                     keep_values = NULL, indices) {
  fixed_cols <- setdiff(result_group_cols, free_cols)
  use_keep <- !is.null(keep_values) && ncol(keep_values) > 0L
  lookup_cols <-
    if (use_keep) c(fixed_cols, names(keep_values)) else fixed_cols
  lookup_group <-
    if (use_keep) {
      secondary_combine_key_values(
        ref_group[, fixed_cols, drop = FALSE], keep_values
      )
    } else {
      ref_group[, fixed_cols, drop = FALSE]
    }
  fixed_index <- secondary_get_lookup_index(indices, results, lookup_cols)
  idx_list <- list()
  for (target in unique(targets)) {
    hit <-
      secondary_lookup_idx(
        results, lookup_group, start, end, target, lookup_cols,
        index = fixed_index
      )
    if (length(hit) > 0L) {
      idx_list[[length(idx_list) + 1L]] <- hit
    }
  }
  idx <-
    if (length(idx_list) == 0L) {
      integer(0)
    } else {
      sort(unique(unlist(idx_list, use.names = FALSE)))
    }
  ret <- unique(results[idx, free_cols, drop = FALSE])
  rownames(ret) <- NULL
  ret
}

stop_secondary_ref_vary_ambiguous <- function(param, own_group, candidates) {
  rlang::abort(
    sprintf(
      "The secondary parameter '%s' has more than one reference for group %s, because %s may differ from the interval's own:  %s. Name the reference more narrowly (for example, add the column that tells the candidates apart to the intervals and to `reference`) or stop that column from varying.",
      param, name_value_text(own_group),
      paste(sprintf("'%s'", names(candidates)), collapse = ", "),
      paste(sprintf("(%s)", name_value_text(candidates)), collapse = ", ")
    ),
    class = "pknca_error_secondary_ref_vary_ambiguous"
  )
}

# First row index in `results` for each distinct group combination among
# `own_idx`, in order of first appearance.  Each index gives both the instance's
# group values and its template row.
secondary_instance_first_idx <- function(results, own_idx, result_group_cols) {
  if (length(own_idx) == 0L) {
    return(integer(0))
  }
  if (length(result_group_cols) == 0L) {
    return(own_idx[1L])
  }
  keys <-
    pknca_interval_group_key(
      results[own_idx, result_group_cols, drop = FALSE],
      result_group_cols
    )
  own_idx[!duplicated(keys)]
}

# Short description of a reference interval relative to the requesting
# interval:  differing group column values and the reference interval times,
# e.g. "PCSPEC=plasma, 0-24" or "0-24".
secondary_ref_label <- function(override_cols, own_group, ref_group, ref_start, ref_end) {
  differing <-
    override_cols[
      vapply(
        X = override_cols,
        FUN = function(col) !(ref_group[[col]] %in% own_group[[col]]),
        FUN.VALUE = TRUE
      )
    ]
  details <-
    c(
      if (length(differing) > 0) name_value_text(ref_group[differing]),
      sprintf("%s-%s", format(ref_start), format(ref_end))
    )
  paste(details, collapse = ", ")
}

# Format exclusion reason(s) carried from one referenced parameter, prefixing
# each individual reason with the referenced parameter and interval label so
# repeated propagation deduplicates cleanly under combine_exclude_reasons().
secondary_format_ref_exclude <- function(target, ref_label, exclude) {
  reasons <- stats::na.omit(as.character(exclude))
  reasons <- reasons[nzchar(reasons)]
  if (length(reasons) == 0) {
    return(character(0))
  }
  parts <- unique(unlist(strsplit(reasons, split = "; ", fixed = TRUE)))
  parts <- parts[nzchar(parts)]
  if (length(parts) == 0) {
    return(character(0))
  }
  sprintf("Reference %s (%s): %s", target, ref_label, parts)
}

# Collect formatted exclusion reasons from a link's reference parameter rows in
# `results`.  Used by propagate_secondary_exclusions() after exclude() with the
# same formatting helper as pk_nca_secondary().
secondary_ref_exclusions <- function(results, ref_group, ref_start, ref_end,
                                     ref_targets, ref_label, group_cols,
                                     exclude_col = "exclude",
                                     ref_keep = NULL, indices) {
  excludes <- character(0)
  for (target in unique(ref_targets)) {
    target_keep <- if (is.null(ref_keep)) NULL else ref_keep[[target]]
    found <-
      secondary_lookup_with_keep(
        results, ref_group, target_keep, ref_start, ref_end, target,
        group_cols, exclude_col = exclude_col, indices = indices
      )
    if (found$n == 1L) {
      excludes <-
        c(
          excludes,
          secondary_format_ref_exclude(target, ref_label, found$exclude)
        )
    }
  }
  excludes
}

# Propagate exclusions from reference parameters to the secondary parameter
# rows that reference them, repeating until a fixed point for chained links.
# Reasons are only added:  a reference whose exclusion is later cleared by hand
# leaves its reason on the secondary row.  A link whose rows are no longer
# found (filtered out, or group columns renamed or rewritten) is skipped
# quietly, as the rows it would change are gone.
propagate_secondary_exclusions <- function(object) {
  links <- object$secondary_links
  if (length(links) == 0) {
    return(object)
  }
  dataname <- getDataName(object)
  results <- object[[dataname]]
  exclude_col <- object$columns$exclude
  if (nrow(results) == 0 || is.null(exclude_col) || !(exclude_col %in% names(results))) {
    return(object)
  }
  # The keys do not change while exclusions are added, so each set of group
  # columns is indexed once.
  indices <- new.env(hash = TRUE, parent = emptyenv())
  repeat {
    changed <- FALSE
    for (link in links) {
      if (!all(link$group_cols %in% names(results))) {
        next
      }
      own_keep <- link$own_keep
      use_own_keep <- !is.null(own_keep) && ncol(own_keep) > 0L
      if (use_own_keep && !all(names(own_keep) %in% names(results))) {
        next
      }
      own_cols <-
        if (use_own_keep) {
          c(link$group_cols, names(own_keep))
        } else {
          link$group_cols
        }
      own_key <-
        if (use_own_keep) {
          secondary_combine_key_values(link$own_group, own_keep)
        } else {
          link$own_group
        }
      own_index <- secondary_get_lookup_index(indices, results, own_cols)
      own_idx <-
        secondary_lookup_idx(
          results, own_key, link$own_start, link$own_end,
          link$param, own_cols,
          index = own_index
        )
      if (length(own_idx) == 0L) {
        next
      }
      ref_excludes <-
        secondary_ref_exclusions(
          results = results,
          ref_group = link$ref_group,
          ref_start = link$ref_start,
          ref_end = link$ref_end,
          ref_targets = link$ref_targets,
          ref_label = link$ref_label,
          group_cols = link$group_cols,
          exclude_col = exclude_col,
          ref_keep = link$ref_keep,
          indices = indices
        )
      if (length(ref_excludes) == 0) {
        next
      }
      for (idx in own_idx) {
        current <- results[[exclude_col]][idx]
        current_nonempty <- if (is.na(current) || !nzchar(current)) NULL else current
        updated <- combine_exclude_reasons(c(current_nonempty, ref_excludes), NULL)
        if (!identical(updated, current)) {
          results[[exclude_col]][idx] <- updated
          changed <- TRUE
        }
      }
    }
    if (!changed) {
      break
    }
  }
  object[[dataname]] <- results
  object
}

stop_secondary_ambiguous <- function(param, target, group_values) {
  rlang::abort(
    sprintf(
      "More than one result found for '%s' (needed by secondary parameter '%s') for group %s. Differentiate the intervals (for example with distinct start/end or groups) so the reference is unique; if the reference interval is split for imputation, request '%s' on only one of its rows.",
      target, param, name_value_text(group_values), target
    ),
    class = "pknca_error_secondary_ambiguous_reference"
  )
}

stop_secondary_value_missing <- function(param, target, ref_id, group_values, side) {
  source_text <-
    if (identical(side, "reference")) {
      sprintf("the reference interval ('%s')", ref_id)
    } else {
      "this interval"
    }
  rlang::abort(
    sprintf(
      "The secondary parameter '%s' could not be calculated for group %s: the value '%s' from %s is not available. Calculate it in the linked intervals, restrict the interval rows to groups that have the data, or remove the request.",
      param, name_value_text(group_values), target, source_text
    ),
    class = "pknca_error_secondary_ref_value_missing"
  )
}

# The group of the reference of the instance `own_group`:  its own group with
# the values the reference interval `ref_row` names, and the values of a
# group-by-group link (`override`, which names the columns that the intervals do
# not have as well)
secondary_ref_group <- function(own_group, intervals, ref_row, override_cols, override) {
  ret <- own_group
  for (col in override_cols) {
    ret[[col]] <- intervals[[col]][ref_row]
  }
  for (col in names(override)) {
    ret[[col]] <- override[[col]]
  }
  ret
}

# The group values a secondary result took its reference side from, as the
# `<group column>_ref` columns of the result row.  They make the linkage
# machine-readable (`PPANMETH` says the same thing in prose) and are what the
# units table keys its reference-side unit strings on.
secondary_ref_group_cols <- function(template, ref_group, result_group_cols) {
  for (col in result_group_cols) {
    template[[paste0(col, "_ref")]] <-
      if (is.null(ref_group)) {
        # No reference was found, so there is no reference group to name.  The
        # NA keeps the column's type and joins to the reference-free units row.
        template[[col]][NA_integer_]
      } else {
        ref_group[[col]]
      }
  }
  template
}

# The `<group column>_ref` twin columns of a results or units data.frame:
# a column ending in `_ref` counts only when its base name is also a column.
secondary_ref_group_col_names <- function(x) {
  cols <- names(x)
  cols <- cols[!is.na(cols)]
  if (length(cols) == 0L) {
    return(character(0))
  }
  intersect(paste0(cols, "_ref"), cols)
}

# Index `auto$groups` by (param, row) so pk_nca_secondary() fetches each row's
# entries in O(1)
secondary_index_auto_groups <- function(groups) {
  env <- new.env(hash = TRUE, parent = emptyenv())
  if (length(groups) == 0L) {
    return(env)
  }
  keys <- character(length(groups))
  for (i in seq_along(groups)) {
    keys[i] <- paste(groups[[i]]$param, groups[[i]]$row, sep = "\r")
  }
  by_key <- split(seq_along(groups), secondary_env_key(keys))
  for (nm in names(by_key)) {
    assign(nm, groups[by_key[[nm]]], envir = env)
  }
  env
}

# Build a hashed map from group key to failure reason for a group-judged row
secondary_failure_reason_map <- function(by_group) {
  env <- new.env(hash = TRUE, parent = emptyenv())
  g_cols <- names(by_group$groups)
  keys <- pknca_interval_group_key(by_group$groups, g_cols)
  for (j in seq_along(keys)) {
    if (is.null(secondary_env_get(env, keys[j]))) {
      secondary_env_set(env, keys[j], by_group$reasons[j])
    }
  }
  list(env = env, group_cols = g_cols)
}

# Compute deferred secondary parameters from the combined results and append
# their rows.  `results` is the data.frame produced inside pk.nca() (group
# columns + start/end + keep_interval_cols + PPTESTCD/PPORRES/PPANMETH/exclude);
# `data_calc` is the PKNCAdata whose intervals carry the pointers (the expanded
# working copy).
pk_nca_secondary <- function(results, data_calc,
                             skip_empty_auto_failures = FALSE) {
  checkmate::assert_flag(skip_empty_auto_failures)
  if (nrow(results) == 0 || !("PPTESTCD" %in% names(results))) {
    return(results)
  }
  current_intervals <- data_calc$intervals
  # The automatic-linkage ledger arrives as a list element of the working-copy
  # PKNCAdata (never as an attribute, which subsetting could strip); NULL when
  # no secondary parameter was requested at all.
  auto <- data_calc$secondary_auto
  params <- intersect(names(current_intervals), names(get.interval.cols()))
  ref_cols <- paste0(params, "_ref")
  present <- ref_cols %in% names(current_intervals)
  if (!any(present) && is.null(auto)) {
    return(results)
  }
  keep_cols <- data_calc$options$keep_interval_cols
  result_group_cols <-
    setdiff(
      names(results),
      c("start", "end", "PPTESTCD", "PPORRES", "PPANMETH", "exclude", keep_cols)
    )
  override_cols <- intersect(names(current_intervals), result_group_cols)
  interval_names <- names(current_intervals)
  result_names <- names(results)
  own_keep_cols <-
    keep_cols[(keep_cols %in% interval_names) & (keep_cols %in% result_names)]
  own_scope_cols <- c(override_cols, own_keep_cols)
  indices <- new.env(hash = TRUE, parent = emptyenv())
  window_indices <- new.env(hash = TRUE, parent = emptyenv())
  own_window_index <-
    secondary_get_window_index(window_indices, results, own_scope_cols)
  ref_id_index <- secondary_interval_id_index(current_intervals)
  auto_groups_env <-
    if (!is.null(auto)) secondary_index_auto_groups(auto$groups) else NULL
  auto_link_set <-
    if (!is.null(auto) && nrow(auto$links) > 0L) {
      secondary_set_env(
        paste(auto$links$param, auto$links$row, auto$links$ref_id, sep = "\r")
      )
    } else {
      NULL
    }
  # Reasons an automatically linked parameter could not be calculated, by
  # parameter:  one warning per parameter is raised for all of them together.
  auto_reasons <- list()
  new_rows <- list()
  resolved_links <- list()
  for (i in which(present)) {
    p <- params[i]
    rc <- ref_cols[i]
    requested_rows <-
      which(
        !is.na(current_intervals[[rc]]) &
          secondary_is_true_vec(current_intervals[[p]])
      )
    if (length(requested_rows) == 0L) {
      next
    }
    info <- secondary_param_info(p)
    own_formal_names <- names(info$own_args)
    ref_formal_names <- names(info$ref_args)
    ref_targets <- unique(unname(info$ref_args))
    for (r in requested_rows) {
      ref_id <- current_intervals[[rc]][r]
      # A row judged group by group gives each group its own reference
      entries <-
        if (!is.null(auto_groups_env)) {
          secondary_env_get(auto_groups_env, paste(p, r, sep = "\r"))
        } else {
          NULL
        }
      entry_map <-
        if (length(entries) > 0L) secondary_group_entry_map(entries) else NULL
      is_auto <-
        !is.null(auto_link_set) &&
        !is.null(
          secondary_env_get(
            auto_link_set,
            paste(p, r, as.character(ref_id), sep = "\r")
          )
        )
      ref_rows <- secondary_env_get(ref_id_index, as.character(ref_id))
      if (is.null(ref_rows)) {
        ref_rows <- integer(0)
      }
      ref_row <- ref_rows[1L]
      # Home instances: distinct group combinations with any result for this
      # row's scope, kept interval columns, and times
      own_key_r <-
        secondary_window_row_key(current_intervals, r, own_scope_cols)
      own_idx <- secondary_env_get(own_window_index, own_key_r)
      if (is.null(own_idx)) {
        own_idx <- integer(0)
      }
      own_keep <-
        if (length(own_keep_cols) > 0L) {
          current_intervals[r, own_keep_cols, drop = FALSE]
        } else {
          NULL
        }
      # Group columns the reference may take from another profile than the
      # interval's own (a crossover's period).  A column the reference interval
      # names is pinned by it instead.
      free_cols <-
        setdiff(
          intersect(
            result_group_cols,
            interval_ref_vary(
              current_intervals, r, p, default = data_calc$ref_vary
            )
          ),
          override_cols
        )
      first_idx <-
        secondary_instance_first_idx(results, own_idx, result_group_cols)
      for (k in seq_along(first_idx)) {
        row_idx <- first_idx[k]
        own_group <-
          if (length(result_group_cols) > 0L) {
            results[row_idx, result_group_cols, drop = FALSE]
          } else {
            data.frame(row.names = 1L)
          }
        inputs <- list()      # formal -> value
        excludes <- character(0)
        failed_reason <- NULL
        is_reference <- FALSE
        ref_rows_k <- ref_rows
        ref_row_k <- ref_row
        entry_override <- list()
        if (!is.null(entry_map)) {
          entry <- secondary_group_entry_lookup(entry_map, own_group)
          if (is.na(entry$reason)) {
            ref_rows_k <-
              secondary_env_get(ref_id_index, as.character(entry$ref_id))
            if (is.null(ref_rows_k)) {
              ref_rows_k <- integer(0)
            }
            ref_row_k <- ref_rows_k[1L]
            entry_override <- entry$override
          } else {
            failed_reason <- entry$reason
            is_reference <- entry$is_reference
          }
        }
        ref_group <-
          if (is.null(failed_reason)) {
            secondary_ref_group(
              own_group, current_intervals, ref_row_k,
              override_cols, entry_override
            )
          } else {
            NULL
          }
        if (is.null(failed_reason) && length(free_cols) > 0L) {
          ref_const_cols <-
            secondary_ref_constant_keep_cols(
              current_intervals, ref_rows_k, own_keep_cols
            )
          ref_const_keep <-
            if (length(ref_const_cols) > 0L) {
              current_intervals[ref_row_k, ref_const_cols, drop = FALSE]
            } else {
              NULL
            }
          candidates <-
            secondary_ref_candidates(
              results, ref_group, free_cols,
              current_intervals$start[ref_row_k],
              current_intervals$end[ref_row_k],
              unname(info$ref_args), result_group_cols,
              keep_values = ref_const_keep,
              indices = indices
            )
          if (nrow(candidates) == 1L) {
            ref_group[free_cols] <- candidates
          } else if (nrow(candidates) > 1L) {
            if (!is_auto) {
              stop_secondary_ref_vary_ambiguous(p, own_group, candidates)
            }
            failed_reason <-
              sprintf(
                paste0(
                  "More than one reference profile matches where %s may ",
                  "differ (%s)"
                ),
                paste(sprintf("'%s'", free_cols), collapse = ", "),
                paste(
                  sprintf("(%s)", name_value_text(candidates)),
                  collapse = ", "
                )
              )
            # No reference group was chosen, so the result names none
            ref_group <- NULL
          }
          # With no candidate, the lookups below find no reference value and
          # report it as for any other link.
        }
        for (formal in own_formal_names) {
          found <-
            secondary_lookup_with_keep(
              results, own_group, own_keep,
              current_intervals$start[r], current_intervals$end[r],
              info$own_args[[formal]], result_group_cols,
              indices = indices
            )
          if (found$n > 1L) {
            stop_secondary_ambiguous(p, info$own_args[[formal]], own_group)
          }
          if (found$n == 0L) {
            # `depends` puts the interval's own value in the same interval, so
            # an instance with no own-side value has no result rows at all and
            # is not an instance:  the explicit-link abort defends a results
            # table that no calculation produces, while the automatic reason
            # below is reached through a results table built by hand.
            # nocov start
            if (!is_auto) {
              stop_secondary_value_missing(
                p, info$own_args[[formal]], ref_id, own_group, side = "own"
              )
            }
            # nocov end
            failed_reason <-
              sprintf(
                "Value '%s' is not available for the interval",
                info$own_args[[formal]]
              )
          }
          inputs[[formal]] <- found$value
          excludes <- c(excludes, found$exclude)
        }
        # An automatic link whose reference is ambiguous has no reference group
        # to read values from.
        ref_formals <-
          if (is.null(failed_reason)) ref_formal_names else character(0)
        ref_label <-
          if (is.null(ref_group)) {
            NULL
          } else {
            secondary_ref_label(
              unique(c(override_cols, names(entry_override), free_cols)),
              own_group, ref_group,
              current_intervals$start[ref_row_k],
              current_intervals$end[ref_row_k]
            )
          }
        ref_keep <- list()
        ref_found <- list()
        for (formal in ref_formals) {
          target <- info$ref_args[[formal]]
          ref_target_row <-
            secondary_ref_target_row(current_intervals, ref_rows_k, target)
          target_keep <-
            if (!is.na(ref_target_row) && length(own_keep_cols) > 0L) {
              current_intervals[ref_target_row, own_keep_cols, drop = FALSE]
            } else {
              NULL
            }
          ref_keep[[target]] <- target_keep
          found <-
            secondary_lookup_with_keep(
              results, ref_group, target_keep,
              current_intervals$start[ref_row_k],
              current_intervals$end[ref_row_k],
              target, result_group_cols,
              indices = indices
            )
          ref_found[[target]] <- found
          if (found$n > 1L) {
            stop_secondary_ambiguous(p, target, ref_group)
          }
          if (found$n == 0L) {
            if (!is_auto) {
              stop_secondary_value_missing(
                p, target, ref_id, own_group, side = "reference"
              )
            }
            # An explicit link aborted just above, so a recorded reason belongs
            # to an automatic link, which degrades to NA instead (decision 5).
            failed_reason <-
              sprintf(
                paste0(
                  "Reference value '%s' is not available from the ",
                  "reference interval"
                ),
                target
              )
          }
          inputs[[formal]] <- found$value
        }
        if (length(ref_formals) > 0L) {
          for (target in ref_targets) {
            found_t <- ref_found[[target]]
            if (!is.null(found_t) && found_t$n == 1L) {
              excludes <-
                c(
                  excludes,
                  secondary_format_ref_exclude(
                    target, ref_label, found_t$exclude
                  )
                )
            }
          }
          if (is.null(failed_reason)) {
            resolved_links[[length(resolved_links) + 1L]] <-
              list(
                param = p,
                own_group = own_group,
                own_keep = own_keep,
                own_start = current_intervals$start[r],
                own_end = current_intervals$end[r],
                ref_group = ref_group,
                ref_keep = ref_keep,
                ref_start = current_intervals$start[ref_row_k],
                ref_end = current_intervals$end[ref_row_k],
                ref_targets = ref_targets,
                ref_label = ref_label,
                group_cols = result_group_cols
              )
          }
        }
        if (is.null(failed_reason)) {
          value <- do.call(info$fun, inputs)
          excl <- combine_exclude_reasons(excludes, attr(value, "exclude"))
          value <- as.numeric(value)
        } else {
          # An automatic link with a value missing degrades to NA with the
          # reason, and is counted into the one-per-parameter warning below.
          value <- NA_real_
          excl <- combine_exclude_reasons(c(excludes, failed_reason), NULL)
          if (!is_reference) {
            # A group that is the reference itself is expected to have no
            # result where its row's other groups have theirs
            auto_reasons[[p]] <- c(auto_reasons[[p]], failed_reason)
          }
        }
        template <- results[row_idx, , drop = FALSE]
        template <-
          secondary_ref_group_cols(template, ref_group, result_group_cols)
        template$PPTESTCD <- p
        template$PPORRES <- value
        template$PPANMETH <-
          if (is.null(ref_label)) {
            NA_character_
          } else {
            sprintf("Reference interval: %s", ref_label)
          }
        template$exclude <- excl
        new_rows[[length(new_rows) + 1L]] <- template
      }
    }
  }
  # Requests the finder could not resolve were un-requested on the working copy,
  # so nothing calculated them; they are reported as NA with the reason.
  if (!is.null(auto) && nrow(auto$failures) > 0L) {
    fail_names <- names(auto$failures)
    failure_cols <-
      setdiff(fail_names, c("param", "reason"))
    failure_cols <-
      failure_cols[failure_cols %in% c(result_group_cols, own_keep_cols)]
    extra_keep_cols <- setdiff(own_keep_cols, failure_cols)
    for (i in seq_len(nrow(auto$failures))) {
      p <- auto$failures$param[i]
      fail_reason <- auto$failures$reason[i]
      failure_row <-
        if (i <= length(auto$failure_rows)) {
          auto$failure_rows[i]
        } else {
          NA_integer_
        }
      use_extra_keep <- !is.na(failure_row) && length(extra_keep_cols) > 0L
      scope_cols <-
        if (use_extra_keep) {
          c(failure_cols, extra_keep_cols)
        } else {
          failure_cols
        }
      win_idx <-
        secondary_get_window_index(window_indices, results, scope_cols)
      key_vals <- vector(mode = "list", length = length(scope_cols) + 2L)
      names(key_vals) <- c("start", "end", scope_cols)
      key_vals$start <- auto$failures$start[i]
      key_vals$end <- auto$failures$end[i]
      for (col in failure_cols) {
        key_vals[[col]] <- auto$failures[[col]][i]
      }
      if (use_extra_keep) {
        for (col in extra_keep_cols) {
          key_vals[[col]] <- current_intervals[[col]][failure_row]
        }
      }
      own_idx <-
        secondary_env_get(
          win_idx,
          pknca_interval_window_key(key_vals, scope_cols)
        )
      if (is.null(own_idx)) {
        own_idx <- integer(0)
      }
      first_idx <-
        secondary_instance_first_idx(results, own_idx, result_group_cols)
      if (length(first_idx) == 0L && skip_empty_auto_failures) {
        # The unbound run drops intervals without unbound data; the total run
        # already reported any automatic-link warning for them.
        next
      }
      auto_reasons[[p]] <- c(auto_reasons[[p]], fail_reason)
      # Each group gives its own reason when the finder judged the row's groups
      by_group <-
        if (i <= length(auto$failure_groups)) {
          auto$failure_groups[[i]]
        } else {
          NULL
        }
      reason_map <-
        if (is.null(by_group)) {
          NULL
        } else {
          secondary_failure_reason_map(by_group)
        }
      for (k in seq_along(first_idx)) {
        row_idx <- first_idx[k]
        template <- results[row_idx, , drop = FALSE]
        template <- secondary_ref_group_cols(template, NULL, result_group_cols)
        template$PPTESTCD <- p
        template$PPORRES <- NA_real_
        template$PPANMETH <- NA_character_
        template$exclude <-
          if (is.null(reason_map)) {
            fail_reason
          } else {
            own_group <- results[row_idx, reason_map$group_cols, drop = FALSE]
            g_key <-
              pknca_interval_group_key(own_group, reason_map$group_cols)
            res_reason <- secondary_env_get(reason_map$env, g_key)
            if (is.null(res_reason)) {
              rlang::abort( # nocov start
                "Please report a bug:  no reference was judged for a group",
                class = "pknca_error_internal_secondary_group"
              ) # nocov end
            }
            res_reason
          }
        new_rows[[length(new_rows) + 1L]] <- template
      }
    }
  }
  for (p in names(auto_reasons)) {
    rlang::warn(
      sprintf(
        paste0(
          "Secondary parameter '%s': no reference value could be determined ",
          "for %d interval(s), so the results are NA (see the exclude ",
          "column).  %s.  Set '%s_ref' in the interval specification, give ",
          "`group_ref` to PKNCAdata(), or use interval_add_secondary()."
        ),
        p, length(auto_reasons[[p]]),
        paste(unique(auto_reasons[[p]]), collapse = ".  "), p
      ),
      class = "pknca_warning_secondary_auto_reference"
    )
  }
  ret <-
    if (length(new_rows) == 0L) {
      results
    } else {
      dplyr::bind_rows(results, new_rows)
    }
  if (length(resolved_links) > 0L) {
    attr(ret, "secondary_links") <- resolved_links
  }
  ret
}

# Authoring the linkage ---------------------------------------------------
#
# interval_add_secondary() writes the `interval_id` and `<parameter>_ref`
# columns the engine above reads.  Unlike the engine's expansion, everything it
# does is visible in the intervals it returns.

# The columns that say *which* interval a row is:  not the parameter requests,
# not the linkage columns (the pointers, their varying-column declarations, and
# `interval_id`), and not the imputation.
interval_describe_cols <- function(intervals, impute = NA_character_,
                                   all_intervals = get.interval.cols()) {
  all_params <- names(all_intervals)
  setdiff(
    names(intervals),
    c(
      setdiff(all_params, c("start", "end")),
      paste0(all_params, "_ref"),
      ref_vary_col(all_params),
      "interval_id", "impute", impute_column_names(impute)
    )
  )
}

# The value an interval column takes when it is not requested, as
# check.interval.specification() assigns it for an absent column.  `start` and
# `end` are the only columns validated by a function instead of a set of allowed
# values, and neither is ever defaulted here.
interval_default_value <- function(param, all_intervals = get.interval.cols()) {
  all_intervals[[param]]$values[1]
}

# Ensure the named parameter columns exist, unrequested
interval_ensure_param_cols <- function(intervals, params,
                                       all_intervals = get.interval.cols()) {
  missing_params <- setdiff(params, names(intervals))
  for (current_param in missing_params) {
    intervals[[current_param]] <-
      interval_default_value(current_param, all_intervals = all_intervals)
  }
  intervals
}

# Keep the pointer columns comparable with `interval_id`:  create the one for
# `param` when it is absent or unfilled, and give every pointer column the
# identifier column's levels, since generating an identifier adds one.
interval_sync_ref_cols <- function(intervals, param) {
  ref_col <- paste0(param, "_ref")
  if (!(ref_col %in% names(intervals)) ||
      (is.logical(intervals[[ref_col]]) && all(is.na(intervals[[ref_col]])))) {
    intervals[[ref_col]] <- intervals$interval_id[rep(NA_integer_, nrow(intervals))]
  }
  if (is.factor(intervals$interval_id)) {
    all_ref_cols <- interval_ref_cols(intervals)
    for (col in all_ref_cols) {
      if (is.factor(intervals[[col]]) &&
          !identical(levels(intervals[[col]]), levels(intervals$interval_id))) {
        intervals[[col]] <-
          factor(as.character(intervals[[col]]), levels = levels(intervals$interval_id))
      }
    }
  }
  intervals
}

# "ref1", "ref2", ... skipping any identifier already in use.  `prefix` is
# "autoref" for the identifiers the automatic reference finder generates, so
# that an engine-generated identifier is told apart from a user-visible one.
interval_next_ref_names <- function(used, n, prefix = "ref") {
  ret <- character(0)
  k <- 0L
  while (length(ret) < n) {
    k <- k + 1L
    candidate <- paste0(prefix, k)
    if (!(candidate %in% used)) {
      ret <- c(ret, candidate)
    }
  }
  ret
}

# `n` new interval identifiers matching the class of the `interval_id` column,
# because identifiers may be of any comparable class:  "ref1", "ref2", ... for
# character (skipping ids already in use), `max + 1` for numbers, and new levels
# for a factor.  An absent or unfilled (all-NA logical) column takes character
# identifiers, and is created here so the caller can assign into it.
interval_new_ids <- function(intervals, n, prefix = "ref") {
  existing <- intervals[["interval_id"]]
  if (is.null(existing) || (is.logical(existing) && all(is.na(existing)))) {
    intervals$interval_id <- NA_character_
    existing <- character(0)
  }
  if (is.factor(existing)) {
    ids <-
      interval_next_ref_names(
        unique(c(levels(existing), as.character(stats::na.omit(existing)))), n,
        prefix = prefix
      )
    # Appending keeps every existing level at its position, so the values in
    # this and every other linkage column are unchanged; the pointer columns
    # gain the new levels in interval_sync_ref_cols(), which runs after every
    # id assignment, so the shared-levels comparability rule of
    # check_interval_id_classes() still holds.
    levels(intervals$interval_id) <- c(levels(existing), ids)
  } else if (is.numeric(existing)) {
    highest <- if (all(is.na(existing))) 0 else max(existing, na.rm = TRUE)
    ids <- highest + seq_len(n)
  } else {
    ids <- interval_next_ref_names(as.character(stats::na.omit(existing)), n, prefix = prefix)
  }
  list(intervals = intervals, ids = ids)
}

# Give every reference interval an identifier:  `ref_id` when the user named
# one, the identifier the rows already share, or a newly generated one.
#
# `ref_id = NULL` (the default) takes the third branch for any reference
# interval with no identifier:  `need_new` marks it and interval_new_ids()
# generates one, creating the `interval_id` column itself when the intervals
# have none.  The `!is.null(ref_id)` block below only covers the user-named
# case, where the column must exist (matching `ref_id`'s class) before the
# assignment loop writes into it.
interval_assign_ref_ids <- function(intervals, ref_groups, ref_id, prefix = "ref") {
  ids <- vector(mode = "list", length = length(ref_groups))
  need_new <- rep(FALSE, length(ref_groups))
  for (i in seq_along(ref_groups)) {
    current <-
      if (is.null(intervals[["interval_id"]])) {
        NULL
      } else {
        stats::na.omit(intervals$interval_id[ref_groups[[i]]])
      }
    if (!is.null(ref_id)) {
      # Rows of one reference group that already carry different identifiers
      # are different intervals sharing a window; giving them all `ref_id`
      # would merge them.
      found <- unique(as.character(current))
      if (length(found) > 1) {
        rlang::abort(
          sprintf(
            "`reference` matched rows of more than one interval ('%s'), so `ref_id` cannot name a single reference interval. Leave `ref_id` unset (the existing `interval_id`s are kept), or give the intervals distinct windows or groups first.",
            paste(found, collapse = "', '")
          ),
          class = "pknca_error_secondary_ref_ambiguous_spec"
        )
      }
      ids[[i]] <- ref_id
    } else if (length(current) > 0) {
      ids[[i]] <- current[1]
    } else {
      need_new[i] <- TRUE
    }
  }
  if (!is.null(ref_id) &&
      (is.null(intervals[["interval_id"]]) ||
       (is.logical(intervals[["interval_id"]]) && all(is.na(intervals[["interval_id"]]))))) {
    intervals$interval_id <- ref_id[rep(NA_integer_, nrow(intervals))]
  }
  if (any(need_new)) {
    generated <- interval_new_ids(intervals, sum(need_new), prefix = prefix)
    intervals <- generated$intervals
    ids[need_new] <- as.list(generated$ids)
  }
  for (i in seq_along(ref_groups)) {
    rows <- ref_groups[[i]]
    blank_rows <- if (is.null(ref_id)) rows[is.na(intervals$interval_id[rows])] else rows
    intervals$interval_id[blank_rows] <- ids[[i]]
  }
  list(intervals = intervals, ids = ids)
}

interval_rows_for_signature <- function(sig, rows, signature) {
  rows[signature %in% sig]
}

# Rows grouped into the distinct logical intervals they describe
interval_reference_groups <- function(intervals, ref_rows,
                                      impute = NA_character_) {
  describe_cols <- interval_describe_cols(intervals, impute = impute)
  signature <- pknca_interval_group_key(
    intervals[ref_rows, describe_cols, drop = FALSE],
    describe_cols
  )
  lapply(
    X = unique(signature),
    FUN = interval_rows_for_signature,
    rows = ref_rows,
    signature = signature
  )
}

# Which of the reference intervals a test row uses.  One reference serves every
# test row.  Several are first narrowed to those sharing the test row's values
# in `match_cols` (the group columns that `reference` does not name and that may
# not vary), so per-subject intervals each take their own subject's reference;
# the engine reads the group values of the reference row it is pointed at.
# When none shares them, all are candidates.  The candidates are then told
# apart by matching the test row's own times, or by a single reference covering
# them (a created reference can be wider than its test interval when it spans
# whole collections).
interval_pick_reference <- function(intervals, row, ref_groups, param,
                                    match_cols = character(0)) {
  if (length(ref_groups) == 1) {
    return(1L)
  }
  candidates <- seq_along(ref_groups)
  if (length(match_cols) > 0) {
    first_rows <- vapply(X = ref_groups, FUN = `[`, 1L, FUN.VALUE = 1L)
    same_group <-
      which(interval_match_groups(
        intervals[first_rows, match_cols, drop = FALSE],
        intervals[row, match_cols, drop = FALSE]
      ))
    if (length(same_group) == 1) {
      return(same_group)
    } else if (length(same_group) > 1) {
      candidates <- same_group
    }
  }
  same_time <-
    candidates[vapply(
      X = ref_groups[candidates],
      FUN = function(rows) {
        (intervals$start[rows[1]] %in% intervals$start[row]) &&
          (intervals$end[rows[1]] %in% intervals$end[row])
      },
      FUN.VALUE = TRUE
    )]
  if (length(same_time) == 1) {
    return(same_time)
  }
  covering <-
    candidates[vapply(
      X = ref_groups[candidates],
      FUN = function(rows) {
        (intervals$start[rows[1]] <= intervals$start[row]) &&
          (intervals$end[rows[1]] >= intervals$end[row])
      },
      FUN.VALUE = TRUE
    )]
  if (length(covering) == 1) {
    return(covering)
  }
  rlang::abort(
    sprintf(
      "`reference` matched %d reference intervals and none of them is the single reference for '%s' in interval row %d. Narrow `reference` (for example by adding `start` and `end` columns) so that each interval has one reference.",
      length(ref_groups), param, row
    ),
    class = "pknca_error_secondary_ref_ambiguous_spec"
  )
}

secondary_target_is_spot <- function(target, sample_type) {
  identical(sample_type[[target]], "spot")
}

# Does `param` pair an interval collection with spot-sample references?  Renal
# clearance is the case in PKNCA:  an amount excreted against a plasma AUC.
secondary_interval_over_spot <- function(param, info = NULL) {
  cls <- parameter_classification()
  if (is.null(info)) {
    info <- secondary_param_info(param)
  }
  targets <- unname(info$ref_args)
  identical(cls$sample_type[[param]], "interval") &&
    length(targets) > 0L &&
    all(vapply(
      X = targets,
      FUN = secondary_target_is_spot,
      FUN.VALUE = TRUE,
      sample_type = cls$sample_type
    ))
}

# Pre-index non-excluded concentration rows with positive duration by scope
# columns so collection end times are found in O(1) per interval row
secondary_duration_index <- function(conc, intervals,
                                     all_intervals = get.interval.cols()) {
  duration_col <- conc$columns$duration
  time_col <- conc$columns$time
  if (is.null(duration_col) || is.null(time_col)) {
    return(NULL)
  }
  conc_table <- pknca_conc_table(conc)
  desc_cols <- interval_describe_cols(intervals, all_intervals = all_intervals)
  scope_cols <- setdiff(desc_cols, c("start", "end"))
  conc_names <- names(conc_table)
  scope_cols <- scope_cols[scope_cols %in% conc_names]
  keep <-
    is.na(normalize_exclude(conc)) &
    !is.na(conc_table[[time_col]]) &
    !is.na(conc_table[[duration_col]]) &
    conc_table[[duration_col]] > 0
  if (!any(keep)) {
    return(list(
      scope_cols = scope_cols,
      time = numeric(0),
      end_time = numeric(0),
      by_scope = NULL
    ))
  }
  conc_dur <- conc_table[keep, , drop = FALSE]
  t_vals <- conc_dur[[time_col]]
  end_vals <- t_vals + conc_dur[[duration_col]]
  by_scope <-
    if (length(scope_cols) > 0L) {
      secondary_split_env(pknca_interval_group_key(conc_dur, scope_cols))
    } else {
      NULL
    }
  list(
    scope_cols = scope_cols,
    time = t_vals,
    end_time = end_vals,
    by_scope = by_scope
  )
}

# Collection-extended end time for a single interval row using a prebuilt
# duration index from secondary_duration_index()
secondary_collection_end_row <- function(intervals, row, duration_index) {
  row_end <- intervals$end[row]
  if (length(duration_index$time) == 0L) {
    return(row_end)
  }
  scope_cols <- duration_index$scope_cols
  idx <-
    if (length(scope_cols) == 0L) {
      seq_along(duration_index$time)
    } else {
      row_vals <- vector(mode = "list", length = length(scope_cols))
      names(row_vals) <- scope_cols
      for (col in scope_cols) {
        row_vals[[col]] <- intervals[[col]][row]
      }
      secondary_env_get(
        duration_index$by_scope,
        pknca_interval_group_key(row_vals, scope_cols)
      )
    }
  if (length(idx) == 0L) {
    return(row_end)
  }
  t_sub <- duration_index$time[idx]
  in_win <- t_sub >= intervals$start[row] & t_sub <= row_end
  if (any(in_win)) {
    max(row_end, max(duration_index$end_time[idx[in_win]]))
  } else {
    row_end
  }
}

# The end each test interval's spot-sample reference must reach so that it
# spans the test interval's collections whole.  A collection that begins inside
# the interval contributes its full amount (see filter_interval()), so a
# collection running past `end` extends what the paired spot-sample
# calculations must cover.
interval_collection_ends <- function(intervals, test_rows, conc) {
  duration_index <- secondary_duration_index(conc, intervals)
  if (is.null(duration_index)) {
    return(NULL)
  }
  ret <- intervals$end[test_rows]
  for (i in seq_along(test_rows)) {
    ret[i] <-
      secondary_collection_end_row(intervals, test_rows[i], duration_index)
  }
  ret
}

# Build the reference rows for an interval specification that has none:  the
# test rows with the `reference` values applied.  `impute` is dropped, so a
# created row takes the whole-dataset imputation.  `ends` (when given) widens
# each created row to span the test row's collections; an explicit `end` in
# `reference` still overrides it below.
interval_create_reference <- function(intervals, test_rows, reference,
                                      ends = NULL, impute = NA_character_) {
  base <-
    intervals[
      test_rows,
      interval_describe_cols(intervals, impute = impute),
      drop = FALSE
    ]
  if (!is.null(ends)) {
    base$end <- ends
  }
  ret_list <- list()
  for (i in seq_len(nrow(reference))) {
    current <- base
    for (col in names(reference)) {
      current[[col]] <- reference[[col]][i]
    }
    ret_list[[i]] <- current
  }
  ret <- unique(do.call(rbind, ret_list))
  rownames(ret) <- NULL
  ret
}

# Fill the columns a created reference row does not have:  nothing is
# calculated on it but the source parameters the linkage needs.
interval_complete_reference <- function(created, intervals, source_params,
                                        all_intervals = get.interval.cols()) {
  n <- nrow(created)
  col_names <- names(intervals)
  created_names <- names(created)
  param_names <- names(all_intervals)
  cols <- vector(mode = "list", length = length(col_names))
  names(cols) <- col_names
  for (col in col_names) {
    if (col %in% created_names) {
      cols[[col]] <- created[[col]]
    } else if (col %in% param_names) {
      cols[[col]] <- rep(all_intervals[[col]]$values[1L], n)
    } else if (identical(col, "impute")) {
      cols[[col]] <- rep(NA_character_, n)
    } else {
      cols[[col]] <- intervals[[col]][rep(NA_integer_, n)]
    }
  }
  for (target in source_params[source_params %in% col_names]) {
    cols[[target]] <- rep(TRUE, n)
  }
  list2DF(cols)
}

assert_secondary_param <- function(intervals, param) {
  checkmate::assert_data_frame(intervals, min.rows = 1)
  checkmate::assert_character(param, len = 1, any.missing = FALSE)
  assert_param_name(param)
  if (!isTRUE(parameter_classification()$secondary[[param]])) {
    rlang::abort(
      sprintf(
        "'%s' is not a secondary parameter; use interval_add_param() instead",
        param
      ),
      class = "pknca_error_secondary_not_secondary_param"
    )
  }
  invisible(param)
}

interval_secondary_validate <- function(intervals, param, reference, ref_id,
                                        impute = NA_character_) {
  reference <- as.data.frame(reference)
  checkmate::assert_data_frame(reference, min.rows = 1, min.cols = 1)
  invalid <-
    setdiff(
      names(reference),
      interval_describe_cols(intervals, impute = impute)
    )
  if (length(invalid) > 0) {
    rlang::abort(
      sprintf(
        "Column(s) in `reference` must be `start`, `end`, or a group column of the intervals: %s",
        paste(invalid, collapse = ", ")
      ),
      class = "pknca_error_interval_target_groups_cols"
    )
  }
  checkmate::assert_scalar(ref_id, na.ok = FALSE, null.ok = TRUE)
  reference
}

# Link `param` on the test rows to the reference the automatic finder derives
# from the data.  Everything the finder decides is written into the returned
# intervals, and a test row it cannot resolve is an error:  this is an explicit
# request for the linkage, not the engine's opportunistic pass, so there is no
# result to degrade to NA.  `ref_vary` is written onto the linked rows;
# `ref_vary_default` (the PKNCAdata() `ref_vary`) only steers the derivation.
interval_secondary_auto <- function(intervals, param, target_groups, conc,
                                    ref_vary = NULL, ref_vary_default = NULL,
                                    impute = NA_character_) {
  all_intervals <- get.interval.cols()
  info <- secondary_param_info(param)
  source_params <- unname(info$ref_args)
  test_rows <-
    if (is.null(target_groups)) {
      seq_len(nrow(intervals))
    } else {
      which(interval_match_groups(intervals, target_groups))
    }
  if (length(test_rows) == 0L) {
    rlang::warn(
      sprintf(
        "No intervals are left to calculate '%s' on.  No changes made.", param
      ),
      class = "pknca_warning_interval_no_target_rows"
    )
    return(intervals)
  }
  intervals <-
    interval_ensure_param_cols(
      intervals, c(param, source_params), all_intervals = all_intervals
    )
  test_rows <-
    interval_select_test_rows(
      intervals = intervals,
      test_rows = test_rows,
      param = param,
      own_args = unname(info$own_args),
      impute = impute
    )
  describe_cols <-
    interval_describe_cols(
      intervals, impute = impute, all_intervals = all_intervals
    )
  interval_names <- names(intervals)
  conc_ctx <-
    secondary_conc_context(
      conc = conc,
      interval_names = interval_names,
      intervals = intervals,
      all_intervals = all_intervals
    )
  default_vary <- if (is.null(ref_vary)) ref_vary_default else ref_vary
  param_ctx <-
    secondary_param_context(
      conc_ctx = conc_ctx,
      param = param,
      info = info,
      group_ref = NULL,
      interval_names = interval_names,
      ref_vary_default = default_vary
    )
  builder <-
    secondary_ref_builder_init(
      intervals = intervals,
      conc_ctx = conc_ctx,
      describe_cols = describe_cols
    )
  active_cols <- secondary_active_param_cols(intervals, all_intervals)
  row_own_keys <-
    if (length(conc_ctx$own_group_cols) > 0L) {
      pknca_interval_group_key(
        intervals[, conc_ctx$own_group_cols, drop = FALSE],
        conc_ctx$own_group_cols
      )
    } else {
      NULL
    }
  ptr_vals <-
    if (identical(builder$id_kind, "numeric")) {
      numeric(length(test_rows))
    } else {
      character(length(test_rows))
    }
  created_text <- character(0)
  for (i in seq_along(test_rows)) {
    row <- test_rows[i]
    expanded <-
      secondary_row_expanded_params(intervals, row, active_cols, all_intervals)
    found <-
      find_secondary_reference(
        intervals, row, param, info, conc, group_ref = NULL,
        ref_vary =
          if (is.null(ref_vary)) {
            interval_ref_vary(intervals, row, param, default = ref_vary_default)
          } else {
            ref_vary
          },
        conc_ctx = conc_ctx,
        param_ctx = param_ctx,
        expanded = expanded,
        row_own_key = if (is.null(row_own_keys)) NULL else row_own_keys[row]
      )
    if (is.null(found) && is_metabolite_ratio(param)) {
      abort_mr_needs_parent(param)
    }
    if (is.null(found) || is.character(found)) {
      rlang::abort(
        sprintf(
          paste0(
            "The reference interval for '%s' could not be determined from ",
            "the data for interval row %d%s. Give `reference`, give ",
            "`group_ref` to PKNCAdata(), or restrict the rows with ",
            "`target_groups`."
          ),
          param, row,
          if (is.character(found)) sprintf(": %s", found) else ""
        ),
        class = "pknca_error_secondary_needs_ref"
      )
    }
    linked <-
      interval_link_found_reference(
        intervals, row, param, found, source_params, conc, impute = impute,
        builder = builder, conc_ctx = conc_ctx,
        is_int_over_spot = param_ctx$st_applicable
      )
    intervals <- linked$intervals
    if (!linked$created && linked$ref_rows[1L] <= builder$n_orig) {
      active_cols <- union(active_cols, source_params)
    }
    ptr_vals[i] <- linked$id
    if (linked$created) {
      created_text <-
        c(created_text, name_value_text(list2DF(linked$desc)))
    }
  }
  intervals <- secondary_builder_flush_orig_ids(builder, intervals)
  intervals <- interval_sync_ref_cols(intervals, param)
  intervals[[param]][test_rows] <- TRUE
  intervals[[paste0(param, "_ref")]][test_rows] <- ptr_vals
  intervals <- interval_set_ref_vary(intervals, test_rows, param, ref_vary)
  intervals <- secondary_builder_finalize(builder, intervals, all_intervals)
  if (length(created_text) > 0L) {
    rlang::inform(
      sprintf(
        "Created reference interval(s) for '%s': %s",
        param, paste(unique(created_text), collapse = "; ")
      ),
      class = "pknca_message_secondary_created_interval"
    )
  }
  rownames(intervals) <- NULL
  check.interval.specification(intervals, impute = impute)
}

# Link `param` on the test rows to the reference interval `reference` describes,
# creating that interval when the specification does not have it yet.  `conc`
# (a PKNCAconc, given by the PKNCAdata method) lets a created spot-sample
# reference span the test rows' collections whole, and `group_ref` (from the
# same object) names the reference profiles when `reference` does not.
# `ref_vary` is written onto every row the call links; `ref_vary_default` (the
# same object's `ref_vary`) steers the derivation only.
interval_edit_secondary <- function(intervals, param, reference, target_groups,
                                    ref_id, conc = NULL, group_ref = NULL,
                                    ref_vary = NULL, ref_vary_default = NULL,
                                    impute = NA_character_) {
  assert_secondary_param(intervals, param)
  assert_ref_vary_arg(ref_vary)
  if (is.null(reference) && !is.null(group_ref)) {
    group_ref <- group_ref_for_param(group_ref, param)
  }
  if (is.null(reference) && !is.null(group_ref)) {
    # `group_ref` steers the engine's finder; naming it here is the same
    # statement, so it describes the reference interval directly.
    reference <- group_ref
  }
  if (is.null(reference)) {
    return(
      interval_secondary_auto(
        intervals, param, target_groups, conc,
        ref_vary = ref_vary, ref_vary_default = ref_vary_default,
        impute = impute
      )
    )
  }
  reference <-
    interval_secondary_validate(
      intervals, param, reference, ref_id, impute = impute
    )
  info <- secondary_param_info(param)
  source_params <- unname(info$ref_args)
  ref_rows <- which(interval_match_groups(intervals, reference))
  test_rows <-
    if (is.null(target_groups)) {
      setdiff(seq_len(nrow(intervals)), ref_rows)
    } else {
      setdiff(which(interval_match_groups(intervals, target_groups)), ref_rows)
    }
  if (length(test_rows) == 0) {
    rlang::warn(
      sprintf("No intervals are left to calculate '%s' on.  No changes made.", param),
      class = "pknca_warning_interval_no_target_rows"
    )
    return(intervals)
  }
  intervals <- interval_ensure_param_cols(intervals, c(param, source_params))
  test_rows <-
    interval_select_test_rows(
      intervals = intervals,
      test_rows = test_rows,
      param = param,
      own_args = unname(info$own_args),
      impute = impute
    )
  if (length(ref_rows) == 0) {
    creation_ends <-
      if (!is.null(conc) && secondary_interval_over_spot(param)) {
        interval_collection_ends(intervals, test_rows, conc)
      } else {
        NULL
      }
    created <-
      interval_create_reference(
        intervals, test_rows, reference, ends = creation_ends, impute = impute
      )
    created <- interval_complete_reference(created, intervals, source_params)
    rlang::inform(
      sprintf(
        "Created reference interval(s) for '%s': %s",
        param,
        paste(
          name_value_text(
            created[
              ,
              interval_describe_cols(created, impute = impute),
              drop = FALSE
            ]
          ),
          collapse = "; "
        )
      ),
      class = "pknca_message_secondary_created_interval"
    )
    intervals <- rbind(intervals, created)
    rownames(intervals) <- NULL
    ref_rows <- seq(to = nrow(intervals), length.out = nrow(created))
  }
  ref_groups <-
    interval_reference_groups(intervals, ref_rows, impute = impute)
  if (!is.null(ref_id) && length(ref_groups) > 1) {
    rlang::abort(
      sprintf(
        "`ref_id` names one reference interval, but `reference` matched %d of them. Narrow `reference` (for example by adding `start` and `end` columns) or leave `ref_id` unset.",
        length(ref_groups)
      ),
      class = "pknca_error_secondary_ref_ambiguous_spec"
    )
  }
  assigned <- interval_assign_ref_ids(intervals, ref_groups, ref_id)
  intervals <- interval_sync_ref_cols(assigned$intervals, param)
  ref_col <- paste0(param, "_ref")
  used_groups <- integer(0)
  for (row in test_rows) {
    row_ref_vary <-
      if (is.null(ref_vary)) {
        interval_ref_vary(intervals, row, param, default = ref_vary_default)
      } else {
        ref_vary
      }
    current_group <-
      interval_pick_reference(
        intervals, row, ref_groups, param,
        match_cols =
          setdiff(
            interval_describe_cols(intervals, impute = impute),
            c("start", "end", names(reference), row_ref_vary)
          )
      )
    current_id <- assigned$ids[[current_group]]
    current_pointer <- intervals[[ref_col]][row]
    if (!is.na(current_pointer) &&
        !identical(as.character(current_pointer), as.character(current_id))) {
      rlang::warn(
        sprintf(
          "Interval row %d already gives a reference interval ('%s') for '%s'; it was left unchanged.",
          row, as.character(current_pointer), param
        ),
        class = "pknca_warning_secondary_ref_exists"
      )
      next
    }
    intervals[[param]][row] <- TRUE
    intervals[[ref_col]][row] <- current_id
    intervals <- interval_set_ref_vary(intervals, row, param, ref_vary)
    used_groups <- c(used_groups, current_group)
  }
  # An impute-split reference interval spans several rows:
  # interval_reference_groups() groups by everything except the parameter
  # requests and `impute`, so all of its rows arrive together here.
  for (current_group in unique(used_groups)) {
    intervals <-
      interval_complete_source_params(
        intervals, ref_groups[[current_group]], source_params, impute = impute
      )
  }
  rownames(intervals) <- NULL
  check.interval.specification(intervals, impute = impute)
}

#' Link a secondary parameter to the interval it is calculated against
#'
#' A secondary parameter needs a result from a second profile:  renal clearance
#' divides an amount excreted in urine by a plasma AUC, an accumulation ratio
#' compares one dosing interval with another, and a metabolite ratio compares
#' two analytes.  This adds the request and the linkage columns
#' (`interval_id` on the reference interval and `<param>_ref` on the intervals
#' calculating the parameter) that [pk.nca()] reads.
#'
#' @inheritParams interval_add_impute
#' @param param The name of one secondary NCA parameter (see
#'   [pknca_parameter_table()] for which parameters are secondary).
#' @param reference A data.frame describing the reference interval:  its
#'   columns are `start`, `end`, and/or group columns of the intervals, every
#'   column must match (and) for at least one of its rows (or).  A named list is
#'   accepted and coerced.  When no interval matches, one is created and the
#'   creation is reported with a `pknca_message_secondary_created_interval`
#'   message.  `NULL` (the default) takes the `group_ref` given to
#'   [PKNCAdata()] (resolved for `param` when it is parameter-specific), or
#'   derives the reference from the data (see Details).
#' @param target_groups A data.frame of group values restricting the parameter
#'   request to matching intervals, with the same matching rules as `reference`.
#'   `NULL` (the default) requests it on every interval that is not a reference
#'   interval.
#' @param ref_id The `interval_id` to give the reference interval.  The default
#'   of `NULL` keeps an identifier the reference rows already have and
#'   otherwise generates one matching the class of the `interval_id` column.
#'   A `ref_id` that differs from the identifier the reference rows already
#'   have renames that interval, which is an error when another interval points
#'   at the old identifier or already has `ref_id`.  Reference rows that
#'   already carry more than one `interval_id` are an error
#'   (`pknca_error_secondary_ref_ambiguous_spec`) when `ref_id` is given, as it
#'   cannot name more than one interval.
#' @param ref_vary The group columns in which the reference may differ from
#'   the interval calculating `param`, such as `"period"` in a crossover (see
#'   "Group columns that may differ").  They are written into the
#'   `<param>_ref_vary` column of the linked intervals, so the names may not
#'   contain spaces or commas (per-link declarations need group column names
#'   without spaces or commas; give such a column to [PKNCAdata()] instead).
#'   The default of `NULL` writes nothing, so the `ref_vary` given to
#'   [PKNCAdata()] applies, and `character(0)` declares that no column may
#'   differ (overriding that default).
#' @returns The input with the parameter requested and the linkage columns set,
#'   after [check.interval.specification()].
#' @details The reference interval gains whatever the linked calculation reads
#'   from it (the plasma AUC for a renal clearance, for example) without being
#'   announced, as calculating any dependency is.
#'
#'   An interval that already names a different reference for `param` is left
#'   alone with a `pknca_warning_secondary_ref_exists` warning, so that the
#'   helper never silently re-points an analysis.
#'
#'   With `reference = NULL` the reference is derived from the data, which needs
#'   a `PKNCAdata` object (a bare intervals data.frame carries no concentrations
#'   to derive it from).  The `group_ref` given to [PKNCAdata()] is used when it
#'   is set.  Otherwise the derivation applies where the parameter is measured on
#'   an interval collection while everything it references is a spot sample
#'   (renal clearance) and the concentration data declare a collection `volume`:
#'   each interval takes the profile with no collection volume that differs from
#'   its own in the fewest group columns.  This is the same derivation
#'   [pk.nca()] makes on its own, written out into the returned intervals
#'   instead of being ephemeral.  Anything the derivation cannot resolve is an
#'   error here (`pknca_error_secondary_needs_ref`) rather than the `NA` result
#'   the automatic path gives, so narrow the request with `target_groups` when
#'   some intervals are not meant to calculate `param`.
#'
#'   When the parameter pairs an interval collection with spot-sample
#'   references (renal clearance:  an amount excreted against a plasma AUC)
#'   and the reference interval is created by the `PKNCAdata` method, the
#'   created interval spans the collections whole:  a collection that begins
#'   inside the interval contributes its full amount (see [pk.nca()]), so a
#'   collection running past the interval's `end` extends the created
#'   reference's `end` to `time + duration` of the latest collection.  An
#'   explicit `end` in `reference` overrides the extension, and the data.frame
#'   method (which has no concentration data) copies the test interval's times
#'   unchanged.
#' @section Group columns that may differ:
#'
#'   A reference is matched on the requesting group's own values in every
#'   group column except the ones the reference interval names:  with groups
#'   `treatment+subject` and `reference = data.frame(treatment = "iv")`, each
#'   subject's oral profile uses that subject's IV profile.  When the
#'   concentration data are also grouped by a column that the reference
#'   treatment does not share, such as the period of a crossover, the IV
#'   profile is in a different period than the oral one and is not found
#'   (`pknca_error_secondary_ref_value_missing`).
#'
#'   `ref_vary` names such columns.  The reference is then matched on every
#'   other group column and on the reference interval's own columns, and takes
#'   whichever value of the varying columns has the reference interval's
#'   results.  Exactly one may:  more than one (a replicate design giving the
#'   reference twice) is an error (`pknca_error_secondary_ref_vary_ambiguous`)
#'   naming the requesting group and the candidates.  A candidate counts when
#'   the reference interval has a result row for it, even an `NA` one, so a
#'   replicate design with one administration that could not be fitted is
#'   still ambiguous rather than silently using the other.  It is resolved by
#'   adding a group column that tells them apart to the intervals and naming
#'   it in `reference`.  A varying column that the reference interval names
#'   is pinned by it.  The subject column cannot vary, as a reference is always
#'   the subject's own profile.
#'
#'   The declaration is stored per link as column names separated by commas
#'   in the `<param>_ref_vary` column of the intervals, so it can also be
#'   written by hand.  `NA` there takes the `ref_vary` of [PKNCAdata()] (which
#'   declares the varying columns once for every link of the data), and `""`
#'   declares that no column varies.  The result names the reference's group
#'   in its `<group column>_ref` columns and in `PPANMETH`
#'   (`"Reference interval: treatment=iv, period=1, 0-Inf"`).
#' @seealso [interval_add_param()], [pknca_ref()], [pk.nca()]
#' @family Interval specifications
#' @examples
#' intervals <-
#'   data.frame(
#'     PCSPEC = c("plasma", "urine"),
#'     start = 0, end = 24,
#'     auclast = c(TRUE, FALSE),
#'     ae = c(FALSE, TRUE)
#'   )
#' interval_add_secondary(
#'   intervals,
#'   param = "clr.last",
#'   reference = data.frame(PCSPEC = "plasma")
#' )
#'
#' # A crossover where each subject received the IV reference in a different
#' # period than the oral treatment
#' intervals_crossover <-
#'   data.frame(treatment = c("iv", "oral"), start = 0, end = Inf, aucinf.obs = TRUE)
#' interval_add_secondary(
#'   intervals_crossover,
#'   param = "f.inf.obs",
#'   reference = data.frame(treatment = "iv"),
#'   ref_vary = "period"
#' )
#' @export
interval_add_secondary <- function(data, param, reference = NULL,
                                   target_groups = NULL, ref_id = NULL, ref_vary = NULL,
                                   ...) {
  UseMethod("interval_add_secondary", data)
}

#' @export
interval_add_secondary.data.frame <- function(data, param, reference = NULL,
                                              target_groups = NULL, ref_id = NULL,
                                              ref_vary = NULL, ...) {
  assert_interval_edit_dots("interval_add_secondary", ...)
  interval_edit_secondary(
    data, param = param, reference = reference, target_groups = target_groups,
    ref_id = ref_id, ref_vary = ref_vary
  )
}

#' @export
interval_add_secondary.PKNCAdata <- function(data, param, reference = NULL,
                                             target_groups = NULL, ref_id = NULL,
                                             ref_vary = NULL, ...) {
  assert_interval_edit_dots("interval_add_secondary", ...)
  conc <- as_PKNCAconc(data)
  assert_ref_vary(assert_ref_vary_arg(ref_vary), conc)
  data$intervals <-
    interval_edit_secondary(
      data$intervals, param = param, reference = reference,
      target_groups = target_groups, ref_id = ref_id,
      conc = conc, group_ref = data$group_ref,
      ref_vary = ref_vary, ref_vary_default = data$ref_vary,
      impute = data$impute %||% NA_character_
    )
  data
}

