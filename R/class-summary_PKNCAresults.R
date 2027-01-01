#' Summarize PKNCA results
#'
#' @details Excluded results will not be included in the summary.
#'
#' A parameter whose summary instructions name it as the spread of another
#' parameter (`spread_for` in [PKNCA.set.summary()], such as the standard error
#' of a sparse AUClast) has no column of its own.  Where its results are
#' present, the other parameter is summarized with its instructions instead:
#' for a sparse AUClast, the estimate with its standard error.  The caption
#' gives the summary used.  A summary row with more than one sparse estimate is
#' an error, since each standard error describes one estimate.
#'
#' Options used during summarization (such as `max.missing`) are taken from the
#' options passed to `PKNCAdata(options = )` first, with all other options
#' taken from the current [PKNCA.options()] at summary time.  A summary `point`
#' or `spread` function receives these merged options as an `options` argument
#' only if it declares an `options` formal (as functions created by
#' [pk.business()] do).
#'
#' @param object The results to summarize
#' @param drop_group Which group(s) should be dropped from the formula?
#' @param drop_param Which parameters should be excluded from the summary?
#' @param not_requested A character string to use when a parameter summary was
#'   not requested for a parameter within an interval.
#' @param not_calculated A character string to use when a parameter summary was
#'   requested, but the point estimate AND spread calculations (if applicable)
#'   returned `NA`.  It is described in the caption when it is used.
#' @param summarize_n Should a column for `N` be added (`TRUE` or `FALSE`)?
#'   `NA` means to automatically detect adding `N` if the data has a subject
#'   column indicated.  Note that `N` is maximum number of parameter results for
#'   any parameter; if no parameters are requested for a group, then `N` will be
#'   `NA`.
#' @param pretty_names Should pretty names (easier to understand in a report) be
#'   used?  `TRUE` is yes, `FALSE` is no, and `NULL` is yes if units are used
#'   and no if units are not used.
#' @param ... Ignored.
#' @param drop.group,summarize.n.per.group,not.requested.string,not.calculated.string
#' Deprecated use `drop_group`, `not_requested`, `not_calculated`, or
#' `summarize_n`, instead
#' @param caption_prefix Prefix to prepend to the generated table caption.
#' @returns A data frame of NCA parameter results summarized according to the
#'   summarization settings.
#' @seealso [PKNCA.set.summary()], [print.summary_PKNCAresults()]
#' @examples
#' conc_obj <- PKNCAconc(as.data.frame(datasets::Theoph), conc ~ Time | Subject)
#' d_dose <-
#'   unique(datasets::Theoph[
#'     datasets::Theoph$Time == 0,
#'     c("Dose", "Time", "Subject")
#'   ])
#' dose_obj <- PKNCAdose(d_dose, Dose ~ Time | Subject)
#' data_obj_automatic <- PKNCAdata(conc_obj, dose_obj)
#' results_obj_automatic <- pk.nca(data_obj_automatic)
#' # To get standard results run summary
#' summary(results_obj_automatic)
#' # To enable numeric conversion and extraction, do not give a spread function
#' # and subsequently run as.numeric on the result columns.
#' PKNCA.set.summary(
#'   name = c("auclast", "cmax", "half.life", "aucinf.obs"),
#'   point = business.geomean,
#'   description = "geometric mean"
#' )
#' PKNCA.set.summary(
#'   name = c("tmax"),
#'   point = business.median,
#'   description = "median"
#' )
#' summary(results_obj_automatic, not_requested = "NA")
#' @export
#' @importFrom lifecycle deprecated
summary.PKNCAresults <- function(object, ...,
                                 drop_group = as_PKNCAconc(object)$columns$subject,
                                 drop_param = character(),
                                 summarize_n = NA,
                                 not_requested = ".",
                                 not_calculated = "NC",

                                 drop.group = deprecated(),
                                 summarize.n.per.group = deprecated(),
                                 not.requested.string = deprecated(),
                                 not.calculated.string = deprecated(),
                                 pretty_names = NULL,
                                 caption_prefix = NULL) {
  # Process inputs ####

  ## Deprecated inputs ####
  # nocov start
  if (lifecycle::is_present(drop.group)) {
    lifecycle::deprecate_warn(
      when = "0.11.0",
      what = "PKNCA::summary.PKNCAresults(drop.group = )",
      with = "PKNCA::summary.PKNCAresults(drop_group = )"
    )
    drop_group <- drop.group
  }
  if (lifecycle::is_present(summarize.n.per.group)) {
    lifecycle::deprecate_warn(
      when = "0.11.0",
      what = "PKNCA::summary.PKNCAresults(summarize.n.per.group = )",
      with = "PKNCA::summary.PKNCAresults(summarize_n = )"
    )
    summarize_n <- summarize.n.per.group
  }
  if (lifecycle::is_present(not.requested.string)) {
    lifecycle::deprecate_warn(
      when = "0.11.0",
      what = "PKNCA::summary.PKNCAresults(not.requested.string = )",
      with = "PKNCA::summary.PKNCAresults(not_requested = )"
    )
    not_requested <- not.requested.string
  }
  if (lifecycle::is_present(not.calculated.string)) {
    lifecycle::deprecate_warn(
      when = "0.11.0",
      what = "PKNCA::summary.PKNCAresults(not.calculated.string = )",
      with = "PKNCA::summary.PKNCAresults(not_calculated = )"
    )
    not_calculated <- not.calculated.string
  }
  # nocov end
  abort_invalid(
    !is.null(not_requested) && length(not_requested) == 0, "not_requested", "Must have length 1, but has length 0",
    class = "pknca_error_summary_string_invalid"
  )
  abort_invalid(
    length(not_calculated) != 1, "not_calculated", "Must have length 1",
    class = "pknca_error_summary_string_invalid"
  )
  abort_invalid(
    !is_condition_value(summarize_n, uses = c("if", "and"), na_ok = TRUE), "summarize_n", "Must be TRUE, FALSE, or NA (one value)",
    class = "pknca_error_summary_n_invalid"
  )

  ## Simple inputs ####
  group_cols <- get_summary_PKNCAresults_drop_group(object = object, drop_group = drop_group)
  subject_col <- as_PKNCAconc(object)$columns$subject
  has_subject_col <- length(subject_col) > 0
  if (is.na(summarize_n)) {
    summarize_n <- has_subject_col
 } else if (summarize_n && !has_subject_col) {
    rlang::warn(
      "summarize_n was requested, but no subject column exists",
      class = "pknca_warning_summarize_n_no_subject"
    )
   summarize_n <- FALSE
  }

  # Preparation ####

  # Set excluded rows to NA, give the cleaned data.frame
  raw_results <- summarize_PKNCAresults_clean_exclude(object)

  # Find any parameters that request any summaries, and exclude ones that are
  # not requested
  intervals <- intervals_with_normalized(object)
  normalized_parameters <- object$normalized_parameters
  known_params <- union(
    names(get.interval.cols()),
    names(normalized_parameters)
  )
  parameter_cols <-
    setdiff(
      intersect(
        names(intervals),
        known_params
      ),
      c(c("start", "end"), drop_param, names(summary_spread_for()))
    )

  # Extract columns that have been requested by the user for summary in any
  # intervals
  result_data_cols_list <-
    lapply(
      X = intervals[, parameter_cols, drop = FALSE],
      FUN = any
    )
  # Then, filter them to the ones that have any "TRUE" values
  result_data_cols_list <- result_data_cols_list[unlist(result_data_cols_list)]

  # Prepare for unit management
  unit_col <- get_summary_PKNCAresults_result_unit_col(object = object)
  unit_list <- get_summary_PKNCAresults_result_unit_list(
    data = raw_results,
    unit_col = unit_col,
    units = object$data$units,
    params = names(result_data_cols_list)
  )
  if (is.null(pretty_names)) {
    pretty_names <- !is.null(unit_list)
  }

  ## Prepare the result data.frame ####
  # Populate the groups on the left and the results on the right.
  result_values <- as.data.frame(result_data_cols_list)
  # If no other value is filled in, then the default is that it was not
  # requested.
  result_values[, names(result_values)] <- not_requested
  # Rows that will have results
  result_groups <- pknca_unique_rows(raw_results[, group_cols, drop = FALSE])
  # result_n will be the same as result_groups if summarize_n is FALSE and have
  # an "N" column added if summarize_n is TRUE.
  result_n <-
    get_summary_PKNCAresults_count_N(
      data = raw_results,
      result_group = result_groups,
      subject_col = subject_col,
      summarize_n = summarize_n,
      not_calculated = not_calculated
    )

  # Calculation ####
  user_options <- validate_pknca_options(object$user_options %||% list())
  summary_options <- mark_pknca_options_merged(
    merge_pknca_options(options = user_options)
  )
  ret <-
    summarize_PKNCAresults_object(
      data = raw_results,
      result_group = result_n,
      subject_col = subject_col,
      result_value_template = result_values,
      result_units = unit_list,
      intervals = intervals,
      not_calculated = not_calculated,
      normalized_parameters = normalized_parameters,
      options = summary_options
    )

  # Decoration ####
  caption <-
    get_summary_PKNCAresults_caption(
      param_names = names(result_values),
      pretty_names = pretty_names,
      footnote_N = "N" %in% names(ret),
      footnote_n = attr(ret, "footnote_n", exact = TRUE),
      footnote_not_calculated = attr(ret, "footnote_not_calculated", exact = TRUE),
      not_calculated = not_calculated,
      caption_prefix = caption_prefix,
      descriptions_used = attr(ret, "descriptions", exact = TRUE),
      normalized_parameters = normalized_parameters
    )
  attr(ret, "footnote_n") <- NULL
  attr(ret, "footnote_not_calculated") <- NULL
  attr(ret, "descriptions") <- NULL
  ret_pretty <- rename_summary_PKNCAresults(data = ret, unit_list = unit_list, pretty_names = pretty_names)
  as_summary_PKNCAresults(
    ret_pretty,
    caption = caption
  )
}

# A helper function for summary.PKNCAresults to find the groups to drop
get_summary_PKNCAresults_drop_group <- function(object, drop_group) {
  all_group_cols <- getGroups(object)
  if (any(c("start", "end") %in% drop_group)) {
    rlang::warn(
      "drop.group including start or end may result in incorrect groupings (such as inaccurate comparison of intervals).  Drop these with care.",
      class = "pknca_warning_drop_start_end"
    )
  }
  ret <-
    unique(
      setdiff(
        c(
          "start", "end",
          interval_keep_cols(object$data),
          names(all_group_cols)
        ),
        drop_group
      )
    )
  ret
}

# Get the column name with the results to use for summarization
get_summary_PKNCAresults_result_number_col <- function(object) {
  data <- if (is.data.frame(object)) object else as.data.frame(object)
  intersect(c("PPSTRES", "PPORRES"), names(data))[1]
}

# Get the column name with the result units to use for summarization
get_summary_PKNCAresults_result_unit_col <- function(object) {
  data <- if (is.data.frame(object)) object else as.data.frame(object)
  # This will return NULL if neither column is present
  ret <- intersect(c("PPSTRESU", "PPORRESU"), names(data))[1]
  if (is.na(ret)) {
    ret <- NULL
  }
  ret
}

# Get the list of units for each parameter to use for summarization.  When
# `data` has no rows, fall back to the units table for the requested parameters
# so each parameter with a single unit keeps its unit in the column header.
get_summary_PKNCAresults_result_unit_list <- function(
  data,
  unit_col,
  units = NULL,
  params = NULL
) {
  unit_list <- NULL
  if (!is.null(unit_col)) {
    use_units_table <-
      nrow(data) == 0L &&
      is.data.frame(units) &&
      all(c("PPTESTCD", unit_col) %in% names(units))
    source_data <- if (use_units_table) units else data
    all_params <- unique(as.character(source_data$PPTESTCD))
    if (use_units_table) {
      all_params <-
        if (is.null(params)) {
          setdiff(all_params, c("start", "end", NA_character_))
        } else {
          intersect(all_params, params)
        }
    }
    unit_list <-
      stats::setNames(
        as.list(rep(NA_character_, length(all_params))),
        nm = all_params
      )
    source_units <- as.character(source_data[[unit_col]])
    for (nm in names(unit_list)) {
      # Get all of the units for a given parameter that will be summarized
      unit_list[[nm]] <- unique(source_units[source_data$PPTESTCD %in% nm])
    }
  }
  unit_list
}

# Count the number of subjects in each group, always return a data.frame with
# the right number of rows so that it can go into cbind
get_summary_PKNCAresults_count_N <- function(data, result_group, subject_col, summarize_n, not_calculated) {
  # subject_col %in% names(data) handles sparse data where the subject column
  # may be imputed rather than present in the data.  And, adding the `any()`
  # outside that ensures that single-subject data (with no subject column) also
  # returns FALSE.
  if (summarize_n && any(subject_col %in% names(data))) {
    # R CMD Check hack
    N <- NULL
    ret <-
      data %>%
      dplyr::grouped_df(vars = names(result_group)) %>%
      dplyr::summarize(
        N = length(unique(.data[[subject_col]]))
      ) %>%
      dplyr::ungroup()
    # Align subject counts to result_group row order by comparing group columns
    if (ncol(result_group) > 0L) {
      ret <- pknca_join_keyed(
        x = result_group,
        y = ret,
        by = names(result_group),
        relationship = "one-to-one",
        type = "left"
      )
    } else if (nrow(result_group) == 0L) {
      ret <- ret[0L, , drop = FALSE]
    }

    ret$N <- as.character(ret$N)
    if (anyNA(ret$N)) {
      rlang::abort("Please report a bug. If N is requested, but it is not provided, then it should be set to not calculated.", class = "pknca_error_internal_n_is_na")  # nocov
    }
  } else {
    ret <- result_group
  }
  ret
}

# Resolve the parameter name to look up in PKNCA.set.summary():  a registered
# parameter uses its own entry, and a normalized parameter falls back to its
# base parameter.
resolve_summary_param <- function(parameter, normalized_parameters = NULL) {
  if (parameter %in% names(PKNCA.set.summary())) {
    parameter
  } else {
    resolve_normalized_base(parameter, normalized_parameters)
  }
}

# Provide a clean caption for summarized parameters
get_summary_PKNCAresults_caption <- function(param_names,
                                             pretty_names,
                                             footnote_N,
                                             footnote_n,
                                             footnote_not_calculated,
                                             not_calculated,
                                             caption_prefix,
                                             descriptions_used = list(),
                                             normalized_parameters = NULL) {
  # Extract the summarization descriptions for the caption
  summary_lookup <- vapply(
    X = param_names,
    FUN = resolve_summary_param,
    FUN.VALUE = character(1),
    normalized_parameters = normalized_parameters
  )
  desc_list <- lapply(
    X = PKNCA.set.summary()[summary_lookup],
    FUN = "[[",
    i = "description"
  )
  names(desc_list) <- param_names
  summary_descriptions <- unlist(desc_list)
  # A parameter summarized with another parameter's instructions (see
  # summary_spread_for()) is described by the summaries actually used; a name
  # repeats when its cells used more than one.
  for (nm in intersect(names(descriptions_used), param_names)) {
    summary_descriptions <-
      c(
        summary_descriptions[names(summary_descriptions) != nm],
        stats::setNames(descriptions_used[[nm]], rep(nm, length(descriptions_used[[nm]])))
      )
  }
  summary_descriptions <- summary_descriptions[order(match(names(summary_descriptions), param_names))]

  if (pretty_names) {
    # Make the caption use pretty names if they're used in the header
    all_intervals <- get.interval.cols()
    for (idx in seq_along(summary_descriptions)) {
      pretty_nm <-
        all_intervals[[names(summary_descriptions)[idx]]]$pretty_name
      if (!is.null(pretty_nm)) {
        names(summary_descriptions)[idx] <- pretty_nm
      }
    }
  }
  # Remove duplicate descriptions and then find all the ones that are duplicates
  simplified_summary_descriptions <- summary_descriptions[!duplicated(summary_descriptions)]
  for (idx in seq_along(simplified_summary_descriptions)) {
    names(simplified_summary_descriptions)[idx] <-
      paste(names(summary_descriptions)[summary_descriptions %in% simplified_summary_descriptions[idx]],
            collapse = ", "
      )
  }
  ret <-
    if (length(simplified_summary_descriptions) > 0L) {
      paste(
        names(simplified_summary_descriptions),
        simplified_summary_descriptions,
        sep = ": ",
        collapse = "; "
      )
    } else {
      character(0)
    }
  if (footnote_N) {
    ret <- c(ret, "N: number of subjects")
  }
  if (footnote_n) {
    ret <- c(ret, "n: number of measurements included in summary")
  }
  if (footnote_not_calculated) {
    ret <- c(ret, paste0(not_calculated, ": not calculated"))
  }
  current_caption <- paste(ret, collapse = "; ")
  
  if (is.null(caption_prefix)) {
    current_caption
  } else {
    paste(caption_prefix, current_caption)
  }
}

#' Clean up the exclusions in the object
#'
#' @param object The PKNCAresults object to clean
#' @returns The results data.frame with exclusions set to `NA`
#' @noRd
summarize_PKNCAresults_clean_exclude <- function(object) {
  result_number_col <- get_summary_PKNCAresults_result_number_col(object)
  exclude_col <- object$columns$exclude
  # Ensure that the exclude_col is NA instead of "" for subsequent processing.
  raw_results <- as.data.frame(object)
  raw_results[[exclude_col]] <- normalize_exclude(raw_results[[exclude_col]])
  raw_results[[result_number_col]][!is.na(raw_results[[exclude_col]])] <- NA
  raw_results
}

# A helper function for summary.PKNCAresults to summarize everything
summarize_PKNCAresults_object <- function(data,
                                          result_group,
                                          subject_col,
                                          result_value_template,
                                          result_units,
                                          intervals,
                                          not_calculated,
                                          normalized_parameters = NULL,
                                          options = list()) {
  ret_values_list <- list()
  footnote_n <- FALSE
  footnote_not_calculated <- FALSE
  descriptions <- list()
  for (idx in seq_len(nrow(result_group))) {
    ret_idx <-
      summarize_PKNCAresults_group(
        data = data,
        current_group = result_group[idx,],
        subject_col = subject_col,
        result_value_template = result_value_template,
        result_units = result_units,
        intervals = intervals,
        not_calculated = not_calculated,
        normalized_parameters = normalized_parameters,
        options = options
      )
    ret_values_list <- append(ret_values_list, list(ret_idx))
    if (attr(ret_idx, "footnote_n", exact = TRUE)) {
      footnote_n <- TRUE
    }
    if (attr(ret_idx, "footnote_not_calculated", exact = TRUE)) {
      footnote_not_calculated <- TRUE
    }
    group_descriptions <- attr(ret_idx, "descriptions", exact = TRUE)
    for (nm in names(group_descriptions)) {
      descriptions[[nm]] <- unique(c(descriptions[[nm]], group_descriptions[[nm]]))
    }
  }
  ret_values <-
    if (length(ret_values_list) == 0L) {
      result_value_template[0L, , drop = FALSE]
    } else {
      dplyr::bind_rows(ret_values_list)
    }
  ret <- cbind(result_group, ret_values)
  attr(ret, "footnote_n") <- footnote_n
  attr(ret, "footnote_not_calculated") <- footnote_not_calculated
  attr(ret, "descriptions") <- descriptions
  ret
}

# A helper function for summary.PKNCAresults to summarize one group
summarize_PKNCAresults_group <- function(data,
                                         current_group,
                                         subject_col,
                                         result_value_template,
                                         result_units,
                                         intervals,
                                         not_calculated,
                                         normalized_parameters = NULL,
                                         options = list()) {
  ret <- result_value_template

  data_by <- intersect(names(data), names(current_group))
  current_data <-
    if (length(data_by) == 0L) {
      data
    } else {
      join_unify_factor_keys(
        data, current_group,
        by = data_by, join_fun = dplyr::inner_join
      )
    }
  if (nrow(current_data) == 0) {
    # I don't think that a user can get here
    # nocov start
    rlang::warn(
      "No results to summarize for result row, please report a bug",
      class = "pknca_warning_no_results_to_summarize"
    )
    attr(ret, "footnote_n") <- FALSE
    attr(ret, "footnote_not_calculated") <- FALSE
    return(ret)
    # nocov end
  }
  interval_by <- intersect(names(intervals), names(current_group))
  current_interval <-
    if (length(interval_by) == 0L) {
      intervals
    } else {
      join_unify_factor_keys(
        intervals, current_group,
        by = interval_by, join_fun = dplyr::inner_join
      )
    }
  interval_param_cols <- intersect(
    names(current_interval),
    setdiff(
      union(names(get.interval.cols()), names(normalized_parameters)),
      c("start", "end")
    )
  )
  current_param_prep <-
    vapply(
      X = current_interval[, interval_param_cols, drop = FALSE],
      FUN = any,
      FUN.VALUE = TRUE
    )
  current_param_all <-
    intersect(
      names(current_param_prep[current_param_prep]),
      # This ensures that parameters that were dropped with drop_param
      # previously are not summarized
      names(ret)
    )

  footnote_n <- FALSE
  footnote_not_calculated <- FALSE
  descriptions <- list()
  for (current_param in current_param_all) {
    current_summary <-
      summarize_PKNCAresults_parameter(
        data = current_data,
        subject_col = subject_col,
        parameter = current_param,
        include_units = length(result_units[[current_param]]) > 1,
        not_calculated = not_calculated,
        normalized_parameters = normalized_parameters,
        options = options
      )
    # Read the attributes before `sprintf()` below drops them
    if (attr(current_summary, "not_calculated", exact = TRUE)) {
      footnote_not_calculated <- TRUE
    }
    descriptions[[current_param]] <- attr(current_summary, "description", exact = TRUE)
    # summarize N, if requested and there is a value for calculation
    if (("N" %in% names(current_group)) && !(current_summary %in% not_calculated)) {
      N_group <- as.integer(current_group$N)
      n_summary <- attr(current_summary, "n", exact = TRUE)
      if (N_group != n_summary) {
        current_summary <- sprintf("%s, n=%d", current_summary, n_summary)
        footnote_n <- TRUE
      }
    }
    # use `as.character()` to ensure that the output stays a data.frame rather
    # than a complicated list.
    ret[[current_param]] <- as.character(current_summary)
  }
  attr(ret, "footnote_n") <- footnote_n
  attr(ret, "footnote_not_calculated") <- footnote_not_calculated
  attr(ret, "descriptions") <- descriptions
  ret
}

# TRUE when `fun` is a PKNCA namespace function or a closure created by
# `pk.business()`.
is_pknca_summary_fun <- function(fun) {
  if (!is.function(fun)) {
    return(FALSE)
  }
  pkg_ns <- topenv()
  fun_env <- environment(fun)
  if (is.null(fun_env) || identical(fun_env, emptyenv())) {
    return(FALSE)
  }
  identical(fun_env, pkg_ns) ||
    (identical(parent.env(fun_env), pkg_ns) &&
       setequal(ls(fun_env, all.names = TRUE), names(formals(pk.business))))
}

# Call a summary point or spread function, forwarding `options` when the
# function declares an `options` formal (as functions returned by
# `pk.business()` do).  User-defined functions receive a plain list.
call_summary_fun <- function(fun, x, options = list()) {
  if ("options" %in% names(formals(fun))) {
    fun_options <-
      if (is_pknca_summary_fun(fun)) {
        options
      } else {
        unmark_pknca_options(options)
      }
    fun(x, options = fun_options)
  } else {
    fun(x)
  }
}

# A helper function for summary.PKNCAresults to summarize one parameter within a
# group
summarize_PKNCAresults_parameter <- function(data,
                                             parameter,
                                             subject_col,
                                             include_units,
                                             not_calculated,
                                             normalized_parameters = NULL,
                                             options = list()) {
  current_data <- data[data$PPTESTCD %in% parameter, , drop = FALSE]
  number_col <- get_summary_PKNCAresults_result_number_col(data)
  unit_col <- get_summary_PKNCAresults_result_unit_col(data)

  units <- NULL
  if (!is.null(unit_col)) {
    units <- unique(current_data[[unit_col]])
    if (length(units) > 1) {
      rlang::abort(
        sprintf(
          "Multiple units cannot be summarized together. For %s, trying to combine: %s",
          parameter,
          paste(units, collapse = ", ")
        ),
        class = "pknca_error_multiple_units"
      )
    }
  }

  if (length(subject_col) == 1) {
    N <- length(unique(current_data[[subject_col]]))
    if (any(duplicated(current_data[[subject_col]]))) {
      rlang::warn(
        sprintf(
          "Some subjects may have more than one result for %s",
          parameter
        ),
        class = "pknca_warning_duplicate_subjects"
      )
    }
  } else {
    N <- NULL
  }
  n <- sum(!is.na(current_data[[number_col]]))

  summary_param <- resolve_summary_param(parameter, normalized_parameters)
  current_summary_instructions <- PKNCA.set.summary()[[summary_param]]
  if (is.null(current_summary_instructions)) {
    rlang::abort(sprintf("No summary function is set for parameter %s. Please set it with PKNCA.set.summary and report this as a bug in PKNCA.", parameter), class = "pknca_error_no_summary_function")  # nocov
  }
  # The spread comes from another parameter's results when that parameter gives
  # this one's spread (such as the standard error of a sparse AUClast) and has
  # results here
  spread_values <- current_data[[number_col]]
  spread_param <- names(summary_spread_for())[summary_spread_for() %in% parameter]
  spread_data <- data[data$PPTESTCD %in% spread_param, , drop = FALSE]
  use_spread_param <- nrow(spread_data) > 0
  if (use_spread_param) {
    current_summary_instructions <- PKNCA.set.summary()[[spread_param[1]]]
    spread_values <- spread_data[[number_col]]
  }

  point <- call_summary_fun(
    fun = current_summary_instructions$point,
    x = current_data[[number_col]],
    options = options
  )
  abort_check(
    checkmate::check_scalar(point, na.ok = TRUE),
    sprintf("the point summary of %s", parameter),
    class = "pknca_error_summary_point_invalid"
  )
  # We could count only the number of measurements included in the point
  # estimate which may differ when zeros are excluded, but that would likely be
  # less clear.  So, we are counting all points with available measurements.
  # point_n <- attr(point, which = "n", exact = TRUE)
  # if (!is.null(point_n)) {
  #   n <- point_n
  # }
  point_txt <- roundingSummarize(point, summary_param)
  na_point <- is.na(point)
  result_txt <- point_txt

  spread <- NULL
  spread_txt <- NULL
  na_spread <- TRUE
  used_not_calculated <- FALSE
  # A spread from another parameter exists for a single estimate, too
  if ("spread" %in% names(current_summary_instructions) && (n > 1 || use_spread_param)) {
    spread <- call_summary_fun(
      fun = current_summary_instructions$spread,
      x = spread_values,
      options = options
    )
    na_spread <- all(is.na(spread))
    if (na_spread) {
      # The spread couldn't be calculated, so show that
      spread_txt <- not_calculated
      used_not_calculated <- TRUE
    } else {
      # Round the spread
      spread_txt <- roundingSummarize(spread, summary_param)
    }
    # Collapse the spread into a usable form if it is longer than one
    # (e.g. a range or a confidence interval) and put brackets around
    # it.
    spread_txt <- paste0(" [", paste(spread_txt, collapse = ", "), "]")
    result_txt <- paste0(point_txt, spread_txt)
  }

  if (na_point && na_spread) {
    result_txt <- not_calculated
    used_not_calculated <- TRUE
  } else if (include_units) {
    result_txt <- paste(result_txt, units)
  }

  structure(
    result_txt,
    parameter = parameter,
    point = point,
    spread = spread,
    N = N,
    n = n,
    units = units,
    not_calculated = used_not_calculated,
    description = current_summary_instructions$description,
    class = "summarize_PKNCAresults_parameter"
  )
}

# The parameters whose summary instructions give the spread of another
# parameter, named by the parameter and valued by the one they give the spread
# for (see `spread_for` in PKNCA.set.summary())
summary_spread_for <- function() {
  unlist(lapply(PKNCA.set.summary(), `[[`, "spread_for"))
}

rename_summary_PKNCAresults <- function(data, unit_list, pretty_names) {
  units_to_use <-
    stats::setNames(rep(NA_character_, ncol(data)), names(data))
  if (!is.null(unit_list)) {
    # add the units to the column header, if applicable
    for (nm in names(unit_list)) {
      if (length(unit_list[[nm]]) == 1) {
        units_to_use[nm] <- unit_list[[nm]]
      }
    }
  }
  pretty_names_to_use <-
    stats::setNames(rep(NA_character_, ncol(data)), names(data))
  if (pretty_names) {
    all_intervals <- get.interval.cols()
    for (nm in names(pretty_names_to_use)) {
      if (!is.null(all_intervals[[nm]]$pretty_name)) {
        pretty_names_to_use[nm] <- all_intervals[[nm]]$pretty_name
      }
    }
  }
  for (idx in seq_len(ncol(data))) {
    current_col <- names(data)[idx]
    first_part <- stats::na.omit(c(pretty_names_to_use[current_col], current_col))[1]
    unit_part <- units_to_use[current_col]
    names(data)[idx] <-
      if (is.na(unit_part)) {
        first_part
      } else {
        sprintf("%s (%s)", first_part, unit_part)
      }
  }
  data
}

as_summary_PKNCAresults <- function(data, caption) {
  structure(
    data,
    caption = caption,
    class = c("summary_PKNCAresults", "data.frame")
  )
}

#' Print the results summary
#' @param x A summary_PKNCAresults object
#' @param ... passed to print.data.frame (`row.names` is always set to `FALSE`)
#' @returns `x` invisibly
#' @seealso [summary.PKNCAresults()]
#' @export
print.summary_PKNCAresults <- function(x, ...) {
  print.data.frame(x, row.names = FALSE, ...)
  cat(paste0("\nCaption: ", attr(x, "caption"), "\n"), fill = TRUE)
  invisible(x)
}

#' During the summarization of PKNCAresults, do the rounding of values
#' based on the instructions given.
#'
#' @param x The values to summarize
#' @param name The NCA parameter name (matching a parameter name in
#'   [PKNCA.set.summary()])
#' @returns A string of the rounded value
#' @export
roundingSummarize <- function(x, name) {
  summary_instructions <- PKNCA.set.summary()
  if (!(name %in% names(summary_instructions))) {
    rlang::abort(
      sprintf(
        "%s is not in the summarization instructions from PKNCA.set.summary",
        name
      ),
      class = "pknca_error_missing_summary_instructions"
    )
  }
  roundingInstructions <- summary_instructions[[name]]$rounding
  if (is.function(roundingInstructions)) {
    ret <- roundingInstructions(x)
  } else if (is.list(roundingInstructions)) {
    if (length(roundingInstructions) != 1) {
      rlang::abort(sprintf("Cannot interpret rounding instructions for %s (please report this as a bug)", name), class = "pknca_error_internal_rounding_instructions")  # nocov
    }
    if ("signif" == names(roundingInstructions)) {
      ret <- signifString(x, roundingInstructions$signif)
    } else if ("round" == names(roundingInstructions)) {
      ret <- roundString(x, roundingInstructions$round)
    } else {
      rlang::abort(sprintf("Invalid rounding instruction list name for %s (please report this as a bug)", name), class = "pknca_error_internal_invalid_rounding_name")  # nocov
    }
  }
  if (!is.character(ret)) {
    ret <- as.character(ret)
  }
  ret
}
