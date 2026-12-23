#' Get the imputation methods for the intervals
#'
#' `get_impute_method()` is the rule [pk.nca()] uses to find the imputation
#' methods for each interval, from the `intervals` data.frame and the `impute`
#' argument of [PKNCAdata()].  For each row of `intervals`, it resolves the
#' imputation in this order:
#'
#' 1. Read the intervals imputation column (see [get_impute_column()]):  the
#'    column named by `impute` when `impute` is non-empty and matches a column
#'    name in `intervals`, otherwise the `"impute"` column if `intervals` has
#'    one.  When that column's value for the row is neither `NA` nor `""`, use
#'    it.
#' 2. Otherwise, when `impute` is a method string (not a column name in
#'    `intervals`, and neither `NA` nor `""`), fall back to `impute`.
#' 3. Otherwise (both the column, if present, and the argument are `NA` or
#'    `""`), no imputation (`NA_character_`).
#'
#' `get_impute_method()` only reads the specification.  It does not check that
#' the methods exist; [assert_impute_method()] does.  [get_impute_column()]
#' gives the name of the column (if any) read in step 1.
#'
#' @param intervals the data.frame of intervals
#' @param impute the imputation definition -- either the name of a column in
#'   `intervals` (character scalar), a fallback imputation method string
#'   (comma- or space-separated method names), or `NA` / `""` to fall back to
#'   the `"impute"` column (or no imputation if absent).  Must be an atomic
#'   scalar; a list (even of length 1) is rejected.
#' @returns A character vector of imputation specifications with one element
#'   per row of `intervals` (`NA_character_` for rows with no imputation).  A
#'   column that is not character is an error, except that a column of only
#'   `NA` (which is logical when made with `NA`) is treated as empty and falls
#'   back to `impute` or `NA_character_`.
#' @examples
#' intervals <- data.frame(
#'   start = c(0, 24, 48),
#'   end = c(24, 48, 72),
#'   impute = c("start_conc0", NA, "")
#' )
#' # Column values win; NA and "" rows fall back to the method argument
#' get_impute_method(intervals, impute = "start_predose")
#' # NA or "" argument uses the "impute" column (empty rows get no imputation)
#' get_impute_method(intervals, impute = NA)
#' get_impute_method(intervals, impute = "")
#' # Naming a column selects that column with no method fallback
#' intervals$my_impute <- c("start_cmin", NA, "")
#' get_impute_method(intervals, impute = "my_impute")
#' # Without an "impute" column, the method applies to every row (or NA)
#' get_impute_method(intervals[, c("start", "end")], impute = "start_predose")
#' get_impute_method(intervals[, c("start", "end")], impute = NA)
#' @family Imputation
#' @export
get_impute_method <- function(intervals, impute) {
  impute_col <- get_impute_column(intervals = intervals, impute = impute)
  impute_is_col_name <-
    !is.null(impute_col) &&
    !is_impute_empty(impute) &&
    identical(as.character(impute), impute_col)
  arg_method <-
    if (impute_is_col_name || is_impute_empty(impute)) {
      NA_character_
    } else {
      as.character(impute)
    }
  if (is.null(impute_col)) {
    impute_funs <- rep(arg_method, nrow(intervals))
  } else {
    impute_funs <- intervals[[impute_col]]
    if (!is_impute_column_valid(impute_funs)) {
      rlang::abort(
        sprintf(
          "The imputation column '%s' in the intervals data.frame must be a character column",
          impute_col
        ),
        class = "pknca_error_interval_impute_not_character"
      )
    }
    impute_funs <- as.character(impute_funs)
    impute_funs[is_impute_empty(impute_funs)] <- arg_method
  }
  checkmate::assert_character(impute_funs)
  impute_funs
}

# Whether an imputation value is empty (NULL, NA, or ""), meaning fall back to
# the other source (or no imputation when both fall through).
is_impute_empty <- function(x) {
  if (is.null(x)) {
    return(TRUE)
  }
  is.na(x) | (as.character(x) == "")
}

# A logical column of all NA (the column that adding impute = NA makes) is
# accepted as an imputation column and read as character.
is_impute_column_empty <- function(x) {
  is.logical(x) && all(is.na(x))
}

# Whether `x` can be an imputation column:  character, or empty (all NA).
is_impute_column_valid <- function(x) {
  is.character(x) || is_impute_column_empty(x)
}

#' Get the name of the intervals column that the imputation methods come from
#'
#' `get_impute_column()` identifies the column of `intervals` (if any) that
#' [get_impute_method()] reads first for each row.  It does not read the
#' column, so it does not check that the column is character.
#'
#' @inheritParams get_impute_method
#' @returns The name of the column of `intervals` read first (character
#'   scalar):  `impute` when it is non-empty and names a column of `intervals`,
#'   or `"impute"` when `intervals` has a column named `"impute"`.  `NULL` when
#'   neither holds.
#' @examples
#' intervals <- data.frame(
#'   start = 0, end = 24,
#'   impute = "start_conc0", my_impute = "start_cmin"
#' )
#' get_impute_column(intervals, impute = "my_impute")
#' get_impute_column(intervals, impute = NA)
#' # Even with a method string, an existing "impute" column is read first
#' get_impute_column(intervals, impute = "start_predose")
#' # Without an "impute" column, a method string or NA reads no column
#' get_impute_column(intervals[, c("start", "end")], impute = "start_predose")
#' get_impute_column(intervals[, c("start", "end")], impute = NA)
#' @family Imputation
#' @export
get_impute_column <- function(intervals, impute) {
  # A method string that equals a column name reads as that column, as it does
  # in get_impute_method()
  checkmate::assert_scalar(impute, na.ok = TRUE)
  checkmate::assert_data_frame(intervals)
  if (!is_impute_empty(impute) && (impute %in% names(intervals))) {
    as.character(impute)
  } else if ("impute" %in% names(intervals)) {
    "impute"
  } else {
    NULL
  }
}

# The imputation column of `intervals` when an interval (the same groups,
# start, and end) is split into rows with different imputation methods, so
# that the results keep the methods apart; otherwise `character(0)`.
impute_split_column <- function(intervals, impute) {
  impute <- if (is.null(impute)) NA_character_ else impute
  impute_col <- get_impute_column(intervals = intervals, impute = impute)
  if (is.null(impute_col) || nrow(intervals) < 2L) {
    return(character(0))
  }
  # "a,b", "a b", NA, and "" name the same methods as their normalized form
  methods <-
    impute_paste(impute_split(get_impute_method(intervals = intervals, impute = impute)), empty_na = FALSE)
  window_cols <- setdiff(interval_describe_cols(intervals), c("start", "end", impute_col))
  window_methods <-
    unique(data.frame(
      window = pknca_interval_window_key(intervals, window_cols),
      method = methods
    ))
  if (anyDuplicated(window_methods$window) > 0L) {
    impute_col
  } else {
    character(0)
  }
}

# The interval columns that the results of `data` (a PKNCAdata object) keep:
# those of the keep_interval_cols option and, when imputation methods split an
# interval, the imputation column.  Results tell intervals apart by these
# columns as well as the groups, `start`, and `end`.
interval_keep_cols <- function(data) {
  keep_interval_cols <-
    PKNCA.choose.option(
      name = "keep_interval_cols",
      value = NULL,
      options = data$options
    )
  ret <- union(
    keep_interval_cols,
    impute_split_column(data$intervals, data$impute)
  )
  if (length(ret) == 0L) {
    NULL
  } else {
    ret
  }
}

#' Methods for imputation of data with PKNCA
#' @name PKNCA_impute_method
#' @return A data.frame with one column named conc with imputed concentrations
#'   and one column named time with the times.
#' @seealso [pknca_impute_methods()] lists the methods.
#' @family Imputation
NULL

#' Register an imputation method
#'
#' Each `PKNCA_impute_method_*()` function is registered right after its
#' definition (so this is defined first in the file), the way interval columns
#' are registered with [add.interval.col()], so that [pknca_impute_methods()]
#' describes every method without reading the documentation.
#'
#' The registration is the only place the description is written:  the
#' method's documentation is generated from it with
#' `@eval pknca_rd_impute_method()`.  The description is plain text (it is
#' shown as it is by [pknca_impute_methods()]); the details are documentation
#' only, so they may use markdown.
#'
#' @param fun The name of the exported method function
#' @param description The one-line description
#' @param details Further documentation, following the description
#' @param drop_missing_start Does the method treat a row at the start of the
#'   interval with a missing concentration as absent?  When `TRUE`, such rows
#'   are dropped, with their per-observation values (volume, duration,
#'   half-life inclusion and exclusion, and lloq), before the method runs in an
#'   imputation chain of [pk.nca()] with the `conc.na` option `"drop"`, so an
#'   observation it adds at the start takes the values of an added
#'   observation, as when the row is not given.  With a numeric `conc.na` the
#'   row stays, and the method itself never drops it.  The method's
#'   documentation says so (see [pknca_rd_impute_method()]).
#' @returns `NULL`, invisibly
#' @keywords Internal
#' @noRd
pknca_register_impute_method <- function(fun, description, details = NULL, drop_missing_start = FALSE) {
  checkmate::assert_string(fun, pattern = "^PKNCA_impute_method_")
  checkmate::assert_string(description, min.chars = 1)
  checkmate::assert_string(details, min.chars = 1, null.ok = TRUE)
  checkmate::assert_flag(drop_missing_start)
  current <- get("impute_methods", envir = .PKNCAEnv)
  current[[fun]] <- list(description = description, details = details, drop_missing_start = drop_missing_start)
  assign("impute_methods", current, envir = .PKNCAEnv)
  invisible(NULL)
}

#' @eval pknca_rd_impute_method("PKNCA_impute_method_start_conc0")
#' @inheritParams pk.calc.auxc
#' @inheritParams assert_intervaltime_single
#' @param ... ignored
#' @export
PKNCA_impute_method_start_conc0 <- function(conc, time, start=0, ..., options = list()) {
  args <- pknca_recycle(
    conc = conc,
    time = time,
    .scalar = character(),
    .message = "conc and time must be the same length.",
    .class = c("pknca_error_impute_length", "pknca_error_conc_time_length")
  )
  ret <- data.frame(conc = args$conc, time = args$time)
  mask_start <- ret$time %in% start
  if (any(mask_start)) {
    ret$conc[mask_start] <- 0
  } else {
    ret <- rbind(ret, data.frame(time = start, conc = 0))
    ret <- ret[order(ret$time), ]
  }
  ret
}
pknca_register_impute_method(
  fun = "PKNCA_impute_method_start_conc0",
  description = "Set the concentration at the start time to 0, even if a nonzero concentration exists at that time (usually used with single-dose data).",
  details =
    paste(
      "Forcing the start concentration to zero is intentional:  an existing",
      "start-time value is replaced with 0, including a nonzero predose",
      "measurement shifted to the start time by `start_predose`, so the",
      'imputation chain `"start_predose,start_conc0"` gives the same result as',
      '`"start_conc0"` alone.  To carry a predose measurement to the start time,',
      "use `start_predose` without `start_conc0`.  When no observation exists at",
      "the start time, a new row with a concentration of 0 is added.  A missing",
      "concentration at the start time is set to 0 as well, so a urine or feces",
      "collection at the start whose concentration is missing and whose volume",
      "is known counts as an amount of zero, where the other start methods",
      "leave the amount excreted missing."
    ),
  drop_missing_start = TRUE
)

#' Drop the rows at the start time that have a missing concentration
#'
#' A missing concentration is not a measurement, so an imputation that adds a
#' start concentration when there is none treats such a row as absent.  (For a
#' profile of collections, impute_conc_time() does not call this:  see
#' `impute_profile_is_collections()`.)
#'
#' @param ret A data frame with columns `conc` and `time` (any other columns
#'   are kept with their rows)
#' @param start The start time of the interval
#' @returns `ret` without its rows at `start` with a missing `conc`; `ret`
#'   unchanged when `start` is missing, which is invalid and identifies no rows
#' @keywords Internal
#' @noRd
impute_drop_missing_start <- function(ret, start) {
  if (anyNA(start)) {
    return(ret)
  }
  ret[!(ret$time %in% start & is.na(ret$conc)), , drop = FALSE]
}

#' Is a profile a set of urine or feces collections?
#'
#' A profile (one group in one interval) is a set of collections when any of
#' its rows has a volume that is not missing.  A missing start concentration
#' in a collection is an amount that is unknown, not absent, so the start
#' methods never drop that row, whatever its own volume.  A profile with no
#' volume, or with every volume missing, is not:  the plasma groups of an
#' object that also holds urine groups give what they give alone.
#'
#' @param data The profile, a data frame with `conc`, `time`, and optionally
#'   `volume`
#' @returns `TRUE` or `FALSE`
#' @keywords Internal
#' @noRd
impute_profile_is_collections <- function(data) {
  "volume" %in% names(data) && any(!is.na(data$volume))
}

#' Does an imputation method treat a missing start concentration as absent?
#'
#' @param fun The function name of the method
#' @returns The `drop_missing_start` of its registration (see
#'   `pknca_register_impute_method()`), or `FALSE` for a method that is not
#'   registered
#' @keywords Internal
#' @noRd
impute_method_drops_missing_start <- function(fun) {
  registered <- get("impute_methods", envir = .PKNCAEnv)[[fun]]
  isTRUE(registered$drop_missing_start)
}

#' @eval pknca_rd_impute_method("PKNCA_impute_method_start_cmin")
#' @export
PKNCA_impute_method_start_cmin <- function(conc, time, start, end, ..., options = list()) {
  args <- pknca_recycle(
    conc = conc,
    time = time,
    .scalar = character(),
    .message = "conc and time must be the same length.",
    .class = c("pknca_error_impute_length", "pknca_error_conc_time_length")
  )
  conc <- args$conc
  time <- args$time
  ret <- data.frame(conc = conc, time = time)
  mask_start <- ret$time %in% start
  if (!any(mask_start)) {
    all_concs <- conc[start <= time & time <= end]
    if (!all(is.na(all_concs))) {
      cmin <- min(all_concs, na.rm = TRUE)
      ret <- rbind(ret, data.frame(time = start, conc = cmin))
      ret <- ret[order(ret$time), ]
    }
  }
  ret
}
pknca_register_impute_method(
  fun = "PKNCA_impute_method_start_cmin",
  description = "Add a new concentration of the minimum during the interval at the start time (usually used with multiple-dose data).",
  drop_missing_start = TRUE
)

#' @eval pknca_rd_impute_method("PKNCA_impute_method_start_predose")
#' @param max_shift The maximum amount of time to shift a concentration forward,
#'   measured back from `start` (so a predose sample is shifted when
#'   `start - time <= max_shift`).  Defaults to 5% of the interval duration,
#'   i.e. `0.05*(end - start)`, if `is.finite(end)`, and when
#'   `is.infinite(end)`, defaults to 5% of the time from start to `max(time)`.
#' @inheritParams pk.nca.interval
#' @export
PKNCA_impute_method_start_predose <- function(conc, time, start, end, conc.group, time.group, ..., max_shift = NA_real_, options = list()) {
  args <- pknca_recycle(
    conc = conc,
    time = time,
    .scalar = character(),
    .message = "conc and time must be the same length.",
    .class = c("pknca_error_impute_length", "pknca_error_conc_time_length")
  )
  conc <- args$conc
  time <- args$time
  group_args <- pknca_recycle(
    conc.group = conc.group,
    time.group = time.group,
    .scalar = character(),
    .message = "conc.group and time.group must be the same length.",
    .class = c("pknca_error_impute_length", "pknca_error_conc_time_length")
  )
  conc.group <- group_args$conc.group
  time.group <- group_args$time.group
  ret <- data.frame(conc = conc, time = time)
  if (is.na(max_shift)) {
    if (is.infinite(end)) {
      # A measurement at an unknown time cannot bound the shift window, so
      # fall back to the start when no time is known
      time_known <- time[!is.na(time)]
      shift_end <- if (length(time_known) > 0) max(time_known) else start
    } else {
      shift_end <- end
    }
    max_shift <- 0.05 * (shift_end - start)
  }
  # determine if the start time is already in the
  mask_start <- ret$time %in% start
  if (!any(mask_start)) {
    # A measurement at an unknown time cannot be known to be predose, and a
    # missing concentration carries nothing to shift, so the predose sample is
    # the most recent one with both a known time and a measured concentration
    mask_predose <- !is.na(time.group) & !is.na(conc.group) & time.group < start
    if (any(mask_predose)) {
      time_predose <- max(time.group[mask_predose])
      # The shift is measured from the start of the interval, not from time 0
      if ((start - time_predose) <= max_shift) {
        mask_predose_change <- time.group %in% time_predose & !is.na(conc.group)
        ret_predose <- data.frame(conc = conc.group[mask_predose_change], time = start)
        ret <- dplyr::bind_rows(ret_predose, ret)
      }
    }
  }
  ret
}
pknca_register_impute_method(
  fun = "PKNCA_impute_method_start_predose",
  description = "Shift a predose concentration to become the time zero concentration (only if a time zero concentration does not exist).",
  details =
    paste(
      "The most recent predose sample with a measured concentration is shifted;",
      "samples with a missing concentration are skipped."
    ),
  drop_missing_start = TRUE
)

#' @eval pknca_rd_impute_method("PKNCA_impute_method_start_predose_conc0")
#' @export
PKNCA_impute_method_start_predose_conc0 <- function(conc, time, start, end,
                                                    conc.group, time.group, ...,
                                                    max_shift = NA_real_,
                                                    options = list()) {
  args <- pknca_recycle(
    conc = conc,
    time = time,
    .scalar = character(),
    .message = "conc and time must be the same length.",
    .class = c("pknca_error_impute_length", "pknca_error_conc_time_length")
  )
  group_args <- pknca_recycle(
    conc.group = conc.group,
    time.group = time.group,
    .scalar = character(),
    .message = "conc.group and time.group must be the same length.",
    .class = c("pknca_error_impute_length", "pknca_error_conc_time_length")
  )
  ret <-
    PKNCA_impute_method_start_predose(
      conc = args$conc, time = args$time, start = start, end = end,
      conc.group = group_args$conc.group, time.group = group_args$time.group,
      max_shift = max_shift, options = options
    )
  if (!any(ret$time %in% start)) {
    # No measurement at the start and no predose sample to shift there
    ret <-
      PKNCA_impute_method_start_conc0(
        conc = ret$conc, time = ret$time, start = start, options = options
      )
  }
  ret
}
pknca_register_impute_method(
  fun = "PKNCA_impute_method_start_predose_conc0",
  description = "Use a predose concentration as the start concentration when one is available and 0 when it is not.",
  details =
    paste(
      "A concentration measured at the start time is kept as-is, which is what",
      "distinguishes this from `start_conc0`:  a measured concentration at the",
      "time of an intravenous bolus dose may be the C0 for that dose, and",
      '`start_conc0` would replace it with 0.  The chain',
      '`"start_predose,start_conc0"` cannot express this, because `start_conc0`',
      "overwrites whatever `start_predose` shifted."
    ),
  drop_missing_start = TRUE
)

#' @eval pknca_rd_impute_method("PKNCA_impute_method_end_conc_drop")
#' @export
PKNCA_impute_method_end_conc_drop <- function(conc, time, end, ..., options = list()) {
  args <- pknca_recycle(
    conc = conc,
    time = time,
    .scalar = character(),
    .message = "conc and time must be the same length.",
    .class = c("pknca_error_impute_length", "pknca_error_conc_time_length")
  )
  conc <- args$conc
  time <- args$time
  ret <- data.frame(conc = conc, time = time)
  mask_end <- time %in% end
  if (any(mask_end)) {
    ret <- ret[!mask_end, , drop = FALSE]
  }
  ret
}
pknca_register_impute_method(
  fun = "PKNCA_impute_method_end_conc_drop",
  description = "Drop a concentration measured exactly at the end of the interval, if one is present (usually used with multiple-dose data when a point at the interval boundary belongs to the next dose, e.g. an imputed C0)"
)

#' List the imputation methods
#'
#' Every `PKNCA_impute_method_*()` function is registered with its
#' description; its arguments and their defaults come from the function
#' itself.  The `method` names are what imputation strings use (see
#' [PKNCA_impute_fun_list()] and the `impute` argument of [PKNCAdata()]).
#'
#' Registration only describes PKNCA's own methods.  A method is still found by
#' its function name:  a user-defined `PKNCA_impute_method_<name>()` function
#' that PKNCA can see (for example, in the global environment) is used by the
#' imputation string `"<name>"` without being registered, and it is not listed
#' here.
#'
#' @returns A tibble with one row per method, sorted by method, and the
#'   columns:
#' \describe{
#'   \item{method}{The name used in imputation strings (for example,
#'   `"start_conc0"`)}
#'   \item{fun}{The function name (for example,
#'   `"PKNCA_impute_method_start_conc0"`)}
#'   \item{description}{The one-line description}
#'   \item{drop_missing_start}{`TRUE` when the method treats a row at the
#'   start of the interval with a missing concentration as absent:  the row is
#'   dropped, with its other per-observation values, before the method runs}
#'   \item{arguments}{A list column of data.frames with one row per argument
#'   and the columns `argument` and `default` (the deparsed default, or `NA`
#'   when there is none)}
#' }
#' @eval pknca_rd_impute_methods_table()
#' @examples
#' pknca_impute_methods()[, c("method", "description")]
#' @family Imputation
#' @export
pknca_impute_methods <- function() {
  registry <- get("impute_methods", envir = .PKNCAEnv)
  funs <- names(registry)
  methods <- sub(pattern = "^PKNCA_impute_method_", replacement = "", x = funs)
  ord <- order(methods)
  funs <- funs[ord]
  tibble::tibble(
    method = methods[ord],
    fun = funs,
    description = vapply(X = registry[funs], FUN = "[[", "description", FUN.VALUE = "", USE.NAMES = FALSE),
    drop_missing_start = vapply(X = funs, FUN = impute_method_drops_missing_start, FUN.VALUE = TRUE, USE.NAMES = FALSE),
    arguments = lapply(X = funs, FUN = pknca_function_arguments)
  )
}

#' Describe the arguments of an exported PKNCA function
#'
#' @param fun The function name
#' @returns A data.frame with the columns `argument` and `default` (the
#'   deparsed default, or `NA` when there is none)
#' @keywords Internal
#' @noRd
pknca_function_arguments <- function(fun) {
  fmls <- formals(getExportedValue("PKNCA", fun))
  arg_names <- as.character(names(fmls))
  data.frame(
    argument = arg_names,
    default =
      vapply(
        X = arg_names,
        FUN = function(nm) {
          if (identical(fmls[[nm]], quote(expr = ))) {
            NA_character_
          } else {
            paste(trimws(deparse(fmls[[nm]])), collapse = " ")
          }
        },
        FUN.VALUE = "",
        USE.NAMES = FALSE
      )
  )
}

#' Separate out a vector of PKNCA imputation methods into a list of functions
#'
#' Each imputation string is split at commas and spaces, and each method name
#' is expanded to its function name by adding `PKNCA_impute_method_` to the
#' beginning.  An error will be raised if the functions are not found.
#'
#' @param x The character vector of PKNCA imputation method strings (without
#'   the `PKNCA_impute_method_` part, like `"start_predose,start_conc0"`)
#' @return A list with one element per element of `x`, each a character vector
#'   of function names to run in order (or `NA_character_` for no imputation).
#' @seealso [assert_impute_method()], [PKNCA_impute_method]
#' @examples
#' PKNCA_impute_fun_list(c("start_predose,start_conc0", NA))
#' @family Imputation
#' @export
PKNCA_impute_fun_list <- function(x) {
  ret <- impute_method_split(x)
  ret <- lapply(X = ret, FUN = PKNCA_impute_fun_list_paste)
  # Confirm that the functions exist and are functions
  # Sort will ensure that the results are not NA
  all_funs <- sort(unlist(ret))
  bad_fun <- all_funs[!vapply(X = all_funs, FUN = PKNCA_impute_fun_exists, FUN.VALUE = TRUE)]
  if (length(bad_fun) > 0) {
    rlang::abort(
      sprintf(
        paste0(
          "The following imputation functions were not found: %s.  ",
          "The imputation setting must be an imputation method or a column of the intervals."
        ),
        paste(bad_fun, collapse = ", ")
      ),
      class = "pknca_error_impute_funs_not_found"
    )
  }
  ret
}

#' Check an imputation specification
#'
#' The specification is resolved the way [PKNCAdata()] and [pk.nca()] resolve
#' it (see [get_impute_method()]):  per interval row, from the imputation
#' column in `intervals` when non-empty (`NA` and `""` fall back), then from a
#' method-string `impute` argument.  Every method named must exist.
#'
#' @param impute The imputation specification (a character scalar or `NA`)
#' @param intervals The intervals data.frame (if the specification may name or
#'   fall back from one of its columns)
#' @returns The resolved imputation strings (one per row of `intervals`, or a
#'   scalar when `intervals` is omitted), invisibly, or an error
#' @seealso [PKNCA_impute_fun_list()], [PKNCA_impute_method]
#' @examples
#' assert_impute_method("start_predose,start_conc0")
#' assert_impute_method(
#'   "method",
#'   intervals = data.frame(start = 0, end = 24, method = "start_conc0")
#' )
#' try(assert_impute_method("start_misspelled"))
#' @family Imputation
#' @export
assert_impute_method <- function(impute, intervals = data.frame()) {
  empty_default <-
    is.data.frame(intervals) && nrow(intervals) == 0 && ncol(intervals) == 0
  if (missing(intervals) || empty_default) {
    intervals <- data.frame(row.names = 1L)
  }
  ret <- get_impute_method(intervals = intervals, impute = impute)
  # A method string is checked even when every interval has its own method, so
  # that a misspelled one is not accepted unused
  impute_is_method <-
    !is_impute_empty(impute) && !(impute %in% names(intervals))
  PKNCA_impute_fun_list(c(ret, if (impute_is_method) as.character(impute)))
  invisible(ret)
}

# Split each imputation specification in `x` into its method names, as written
# (with or without the "PKNCA_impute_method_" prefix), separated by commas or
# spaces.  A specification with no names in it (NA or "") is NA_character_.
impute_method_split <- function(x) {
  if (all(is.na(x))) {
    x <- rep(NA_character_, length(x))
  }
  ret <- strsplit(x = x, split = "[, ]+", perl = TRUE)
  # A separator at the start splits off an empty name before the first method
  ret <- lapply(X = ret, FUN = function(v) v[nzchar(v)])
  mask_none <- vapply(X = ret, FUN = length, FUN.VALUE = 1L) == 0
  ret[mask_none] <- NA_character_
  ret
}

# A helper for PKNCA_impute_fun_list that reports whether an imputation method
# name resolves to a function.  The name is looked up starting from PKNCA's
# namespace and working outward through the imports, base, the global
# environment, and the attached packages, which is the same search that
# pk.nca.interval() uses when it calls the method by name.
PKNCA_impute_fun_exists <- function(x) {
  exists(x, mode = "function")
}

# A helper for PKNCA_impute_fun_list that pastes PKNCA_impute_method_ to the
# beginning of everything but NA
PKNCA_impute_fun_list_paste <- function(x) {
  mask_paste <- !is.na(x) & !startsWith(x, "PKNCA_impute_method_")
  if (any(mask_paste)) {
    x[mask_paste] <- paste0("PKNCA_impute_method_", x[mask_paste])
  }
  x
}
