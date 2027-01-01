#' Compute NCA parameters for each interval for each subject.
#'
#' The `pk.nca` function computes the NCA parameters from a `PKNCAdata` object.
#' All options for the calculation and input data are set in prior functions
#' (`PKNCAconc`, `PKNCAdose`, and `PKNCAdata`).  Options for calculations are
#' set either in `PKNCAdata` or with the current default options in
#' `PKNCA.options`.
#'
#' When performing calculations, all time results are relative to the start of
#' the interval.  For example, if an interval starts at 168 hours, ends at 192
#' hours, and and the maximum concentration is at 169 hours, `tmax=169-168=1`.
#'
#' Data are selected for each interval by the measurement or dose time: rows
#' with a time at or after the interval `start` and at or before the interval
#' `end` are included (a dose exactly at the interval `end` is not included in
#' the interval).  For point-in-time concentration samples, a sample at an
#' intravenous bolus dose time that is strictly above both the previous and next
#' measured samples in the same profile (or strictly above the next when there
#' is no previous sample; BLQ counts as 0 and missing values are skipped
#' regardless of `conc.blq` and `conc.na`, decided once on the measured total
#' concentrations) is
#' treated as drawn just after injection and is excluded from an interval ending
#' at that dose.  It is kept in intervals that start at or contain that dose,
#' whereas a predose sample counts for both adjacent intervals.  Requiring the
#' sample to exceed both neighbors keeps a falling metabolite's predose sample,
#' and also keeps a post-bolus sample as predose when a larger earlier dose
#' leaves a higher previous sample.  For collection data with a volume or
#' positive duration (for example, urine or feces collections) or intravenous
#' infusions, the time is the start of the collection or administration, and the
#' duration is not considered during selection: a collection that starts within
#' the interval and ends after the interval `end` contributes its full amount to
#' the interval, and no collection is excluded as post-bolus.  For the simplest
#' interpretation of results, align collection start and end times with
#' interval boundaries.
#'
#' A group without an interval or without concentration data in an interval
#' (for example, placebo) gives a warning and no results.  When there are no
#' intervals, or no group gives any results, `pk.nca()` stops with an error of
#' class `pknca_error_no_results`.
#'
#' An interval can be given in several rows of the intervals that differ only
#' in their imputation method (for example, `aucinf.obs` with
#' `impute = "start_conc0"` and `half.life` with no imputation).  Each method
#' gives its own results, even when the values agree, so the results keep the
#' imputation column (as if it were named in the `keep_interval_cols` option)
#' to tell them apart, and [summary.PKNCAresults()] summarizes each method
#' separately.
#'
#' @param data A PKNCAdata object
#' @param verbose Indicate, by `message()`, the current state of calculation.
#' @returns A `PKNCAresults` object.
#' @seealso [PKNCAdata()], [PKNCA.options()], [summary.PKNCAresults()],
#'   [as.data.frame.PKNCAresults()], [exclude()]
#' @export
pk.nca <- function(data, verbose=FALSE) {
  # PKNCAdata() refuses a table with no intervals, but set_intervals() and
  # direct assignment can give one
  if (inherits(data, "PKNCAdata") && nrow(data$intervals) == 0) {
    rlang::abort("No intervals given, so no NCA results can be calculated.", class = "pknca_error_no_results")
  }
  ret <- pk_nca_run(data = data, verbose = verbose)
  if (nrow(ret$result) == 0) {
    rlang::abort(
      "No NCA results were calculated for any group; the warnings above say why for each group.",
      class = "pknca_error_no_results"
    )
  }
  ret
}

# Validate and convert a PKNCAdata object to the numeric form pk.nca() runs on
# (non-negative doses, valid intervals, numeric times, durations, and
# intervals, and completed interval columns).  Already-converted objects pass
# through unchanged.
pknca_prepare_nca_data <- function(data, warn = TRUE) {
  assert_PKNCAdata(data)
  checkmate::assert_flag(warn)
  # PKNCAdose() refused a negative dose amount; a mutate() or join on the
  # dose data afterwards may have made one
  if (inherits(data$dose, "PKNCAdose")) {
    assert_dose_not_negative(data$dose)
  }
  # Options may have been set directly on the object after PKNCAdata()
  data$options <- validate_pknca_options(data$options %||% list())
  # Date-time times and intervals and difftime durations become numbers here,
  # so that intervals can change after PKNCAdata().  The results keep the
  # converted data, which is the data the calculations used.
  if (nrow(data$intervals) > 0) {
    validate_intervals(
      intervals = data$intervals,
      data = data,
      coerce = FALSE,
      allow_empty = TRUE,
      expand = FALSE,
      warn = warn
    )
  }
  intervals_before <- data$intervals
  data <- pknca_datetime_convert(data, warn = warn)
  # Intervals assigned directly to the object, or set before a parameter was
  # registered, may not name every parameter
  missing_cols <-
    nrow(data$intervals) > 0 &&
    !all(names(get.interval.cols()) %in% names(data$intervals))
  if (!identical(intervals_before, data$intervals) || missing_cols) {
    data$intervals <-
      validate_intervals(
        intervals = data$intervals,
        data = NULL,
        impute = data$impute,
        coerce = TRUE,
        allow_empty = FALSE,
        expand = TRUE,
        warn = warn
      )
  }
  data
}

#' Compute NCA parameters, allowing a result with no rows
#'
#' The half-life helpers calculate only the half-life intervals, which may
#' have no data.
#' @inheritParams pk.nca
#' @returns A `PKNCAresults` object, possibly with no result rows
#' @keywords Internal
#' @noRd
pk_nca_run <- function(data, verbose=FALSE) {
  data <- pknca_prepare_nca_data(data, warn = TRUE)
  # Retain the validated per-analysis options separately from the full option
  # snapshot stored in `data$options`.
  user_options <- data$options
  results <- data.frame()
  if (nrow(data$intervals) > 0) {
    if (verbose) {
      rlang::inform("Setting up options", class = "pknca_message_setup_options")
    }
    data$options <- merge_pknca_options(options = user_options)
    # A working copy: reference intervals gain the source parameters their
    # links need, results keep the columns of interval_keep_cols(), and the
    # marked options list lets PKNCA.choose.option() read values without
    # re-checking.  The PKNCAresults below keeps `data`, so none of these
    # appear in `x$data`.
    data_calc <- data
    data_calc$options <- mark_pknca_options_merged(data$options)
    data_calc$options["keep_interval_cols"] <-
      list(interval_keep_cols(data_calc))
    has_frac_unbound <- is_frac_unbound_pk(data = data_calc)
    cav_warnings <- pknca_regimen_warning_collector()
    results <-
      withCallingHandlers(
        if (has_frac_unbound) {
          pk_nca_frac_unbound(data = data_calc, verbose = verbose)
        } else {
          pk_nca_calculate(data = data_calc, verbose = verbose)
        },
        pknca_warning_cav_infinite_interval = purrr::partial(
          pknca_keep_regimen_warning,
          collector = cav_warnings
        )
      )
    if (length(cav_warnings$conditions) > 0L) {
      rlang::warn(
        paste(
          "Average concentration is 0 for intervals without a finite end",
          "(see the `exclude` column of the results)"
        ),
        class = "pknca_warning_cav_infinite_interval"
      )
    }
  }
  PKNCAresults(
    result = results,
    data = data,
    exclude = "exclude",
    user_options = user_options
  )
}

# Build a zero-row data.frame of group columns with the same column order and
# coerced types that full_join_PKNCAdata() produces across conc, dose, and
# intervals.
pk_nca_empty_groups <- function(data) {
  conc <- as_PKNCAconc(data)
  conc_df <- pknca_conc_table(conc)
  group_cols <- pknca_conc_group_cols(conc)
  groups <- conc_df[0L, group_cols, drop = FALSE]
  dose <- as_PKNCAdose(data)
  if (inherits(dose, "PKNCAdose")) {
    dose_df <- as.data.frame(dose)
    dose_group_cols <- dplyr::group_vars(dose)
    if (is_sparse_pk(conc)) {
      dose_group_cols <- setdiff(
        dose_group_cols,
        conc_original_subject_col(conc)
      )
    }
    dose_groups <- dose_df[0L, dose_group_cols, drop = FALSE]
    shared <- intersect(group_cols, dose_group_cols)
    if (length(shared) > 0L) {
      groups <- pknca_join_keyed(
        x = groups,
        y = dose_groups,
        by = shared,
        relationship = "one-to-one",
        type = "left"
      )
    } else if (ncol(dose_groups) > 0L) {
      groups <- dplyr::bind_cols(groups, dose_groups)
    }
    group_cols <- union(group_cols, dose_group_cols)
  }
  if (is.data.frame(data$intervals)) {
    shared_int <- group_cols[group_cols %in% names(data$intervals)]
    if (length(shared_int) > 0L) {
      groups <- pknca_join_keyed(
        x = groups,
        y = data$intervals[0L, shared_int, drop = FALSE],
        by = shared_int,
        relationship = "one-to-one",
        type = "left"
      )
    }
  }
  groups
}

# Build a zero-row results tibble with the columns and types that pk_nca_run()
# produces when at least one interval has results (before setExcludeColumn()
# and pknca_unit_conversion()).
pk_nca_empty_result <- function(data) {
  groups <- pk_nca_empty_groups(data)
  cols <- list()
  if (is_frac_unbound_pk(data)) {
    cols$frac_unbound <- character(0)
  }
  for (col in names(groups)) {
    cols[[col]] <- groups[[col]]
  }
  cols$start <- numeric(0)
  cols$end <- numeric(0)
  keep_cols <- interval_keep_cols(data)
  extra_keep <- setdiff(
    intersect(keep_cols, names(data$intervals)),
    names(cols)
  )
  for (col in extra_keep) {
    cols[[col]] <- data$intervals[[col]][0L]
  }
  cols$PPTESTCD <- character(0)
  cols$PPORRES <- numeric(0)
  cols$PPANMETH <- character(0)
  tibble::new_tibble(cols, nrow = 0L)
}

#' Calculate the NCA results for a PKNCAdata object
#'
#' @param data A PKNCAdata object with merged options
#' @param verbose Print progress messages?
#' @returns A data.frame of results including secondary parameters
#' @keywords Internal
#' @noRd
pk_nca_calculate <- function(data, verbose) {
  data_calc <- expand_secondary_intervals(data)
  # The unit column comes along so that each group's tau can be matched to the
  # nominal intervals for its time unit
  splitdata <-
    full_join_PKNCAdata(
      data_calc,
      extra_conc_cols = pknca_timeu_extra_col(as_PKNCAconc(data_calc))
    )
  pk_nca_run_splitdata(
    splitdata = splitdata,
    data = data,
    data_calc = data_calc,
    verbose = verbose
  )
}

#' Run the NCA calculations on joined group data
#'
#' @param splitdata The result of `full_join_PKNCAdata()` (possibly restricted)
#' @param data The PKNCAdata object with merged options
#' @param data_calc The working copy of `data` with expanded secondary intervals
#' @param verbose Print progress messages?
#' @param skip_empty_auto_failures Skip automatic secondary-link failure
#'   warnings for intervals that have no rows in `results`?
#' @param post_bolus_times Optional list of precomputed post-bolus sample times
#'   (one numeric vector per row of `splitdata`), decided on measured total
#'   concentrations
#' @returns A data.frame of results including secondary parameters
#' @keywords Internal
#' @noRd
pk_nca_run_splitdata <- function(splitdata, data, data_calc, verbose,
                                 skip_empty_auto_failures = FALSE,
                                 post_bolus_times = NULL) {
  group_info <-
    splitdata[
      ,
      setdiff(names(splitdata), c("data_conc", "data_sparse_conc", "data_dose", "data_intervals")),
      drop=FALSE
    ]
  # Calculate the results.  Sparse data reach the calculations as two
  # representations of the same samples: the pooled individual measurements
  # and the arithmetic-mean profile that prepare_PKNCAconc_sparse() built from
  # them.  Both are in scope for every interval, and each parameter draws from
  # the one its registration calls for.
  sparse <- is_sparse_pk(data)
  if (sparse) {
    inform_sparse_auc_method(data_calc$intervals, options = data$options)
  }
  data_sparse_conc <-
    if (sparse) splitdata$data_sparse_conc else rep(list(NULL), nrow(splitdata))
  if (is.null(post_bolus_times)) {
    post_bolus_times <- splitdata_post_bolus_times(
      splitdata = splitdata, sparse = sparse
    )
  }
  group_timeu <-
    pknca_split_timeu(
      splitdata = splitdata, group_info = group_info, o_conc = as_PKNCAconc(data_calc)
    )
  group_warning_prefix <-
    vapply(
      X = split(group_info, seq_len(nrow(group_info))),
      FUN = pknca_group_warning_prefix,
      FUN.VALUE = ""
    )
  assert_splitdata_conc_na(
    splitdata = splitdata,
    data_sparse_conc = data_sparse_conc,
    sparse = sparse,
    options = data$options,
    impute = data$impute %||% NA_character_,
    group_warning_prefix = unname(group_warning_prefix),
    post_bolus_times = post_bolus_times
  )
  if (verbose) {
    rlang::inform("Starting PK NCA calculations.", class = "pknca_message_pk_start")
  }
  results_all <-
    tryCatch(
      purrr::pmap(
        .l = list(
          data_conc = splitdata$data_conc,
          data_sparse_conc = data_sparse_conc,
          data_dose = splitdata$data_dose,
          data_intervals = splitdata$data_intervals,
          timeu = group_timeu,
          warning_prefix = unname(group_warning_prefix),
          post_bolus_times = post_bolus_times
        ),
        .f = pk.nca.intervals,
        options = data$options,
        # A PKNCAdata object without an impute setting has no whole-dataset
        # imputation
        impute = data$impute %||% NA_character_,
        verbose = verbose,
        .progress = data$options$progress
      ),
      purrr_error_indexed = purrr::partial(
        pk_nca_unwrap_pmap_error,
        group_prefixes = unname(group_warning_prefix)
      )
    )
  if (verbose) {
    rlang::inform("Combining completed dense PK calculation results.", class = "pknca_message_dense_pk_combine")
  }
  # Every dense result comes before every sparse one in the output, so the two
  # are gathered separately even though they were calculated together.
  results <- pk_nca_result_to_df(group_info, lapply(results_all, `[[`, "dense"))
  if (sparse) {
    if (verbose) {
      rlang::inform("Combining completed sparse PK calculation results.", class = "pknca_message_sparse_pk_combine")
    }
    results <-
      dplyr::bind_rows(
        results,
        pk_nca_result_to_df(group_info, lapply(results_all, `[[`, "sparse"))
      )
  }
  results <- pk_nca_secondary(
    results,
    data_calc,
    skip_empty_auto_failures = skip_empty_auto_failures
  )
  results
}

# Check upfront whether a numeric `conc.na` option would hit missing
# concentrations in any group/interval that runs Tobit half-life or a sparse
# AUC/AUMC estimator, so multi-group or mixed-method analyses fail immediately
# with the group and interval named.
assert_splitdata_conc_na <- function(splitdata, data_sparse_conc, sparse,
                                     options, impute, group_warning_prefix,
                                     post_bolus_times,
                                     call = rlang::caller_env()) {
  conc.na <- options$conc.na
  if (!is.numeric(conc.na)) {
    return(invisible(NULL))
  }
  is_tobit <- identical(options$hl_method, "tobit")
  if (!is_tobit && !sparse) {
    return(invisible(NULL))
  }
  sparse_params <- if (sparse) fun_sparse_params() else character(0)
  for (idx in seq_len(nrow(splitdata))) {
    conc_g <- splitdata$data_conc[[idx]]
    sparse_g <- data_sparse_conc[[idx]]
    intervals_g <- splitdata$data_intervals[[idx]]
    if (is.null(conc_g) || nrow(conc_g) == 0L ||
        is.null(intervals_g) || nrow(intervals_g) == 0L) {
      next
    }
    has_dense_na <- is_tobit && anyNA(conc_g$conc)
    has_sparse_na <-
      sparse && !is.null(sparse_g) && nrow(sparse_g) > 0L &&
      anyNA(sparse_g$conc)
    if (!has_dense_na && !has_sparse_na) {
      next
    }
    conc_g <- conc_g[order(conc_g$time), , drop = FALSE]
    if (has_sparse_na) {
      sparse_g <- sparse_g[order(sparse_g$time), , drop = FALSE]
    }
    pb_times <- post_bolus_times[[idx]]
    for (i in seq_len(nrow(intervals_g))) {
      cur_iv <- intervals_g[i, , drop = FALSE]
      req <- setdiff(
        interval_requested_params(cur_iv, expand = TRUE),
        interval_deferred_params(cur_iv)
      )
      needs_tobit <- has_dense_na && ("half.life" %in% req)
      needs_sparse <- has_sparse_na && any(req %in% sparse_params)
      if (!needs_tobit && !needs_sparse) {
        next
      }
      include_end <- !time_in_times(cur_iv$end[1], pb_times)
      impute_method <- get_impute_method(intervals = cur_iv, impute = impute)
      impute_funs <- PKNCA_impute_fun_list(impute_method)[[1]]
      has_imputation <- !all(is.na(impute_funs))
      err_prefix <- paste0(
        group_warning_prefix[[idx]],
        "Error with interval ",
        name_value_text(cur_iv[, c("start", "end")]),
        ": "
      )
      if (needs_tobit) {
        conc_iv <- filter_interval(
          conc_g,
          start = cur_iv$start[1],
          end = cur_iv$end[1],
          include_end = include_end
        )
        if (nrow(conc_iv) > 0L && anyNA(conc_iv$conc)) {
          hl_conc <- conc_iv$conc
          inc_hl <- conc_iv[["include_half.life"]]
          exc_hl <- conc_iv[["exclude_half.life"]]
          if (has_imputation) {
            obs <- impute_obs_values(
              time = conc_iv$time,
              volume = conc_iv[["volume"]],
              duration.conc = conc_iv[["duration"]],
              include_half.life = inc_hl,
              exclude_half.life = exc_hl,
              lloq = conc_iv[["lloq"]]
            )
            imp <- suppressWarnings(
              impute_conc_time(
                impute_funs = impute_funs,
                conc = conc_iv$conc,
                time = conc_iv$time,
                start = cur_iv$start[1],
                end = cur_iv$end[1],
                conc.group = conc_g$conc,
                time.group = conc_g$time,
                options = options,
                drop_missing_start = FALSE,
                obs_values = obs$values,
                obs_fill = obs$fill
              )
            )
            hl_conc <- imp$conc
            if ("include_half.life" %in% names(imp)) {
              inc_hl <- imp$include_half.life
            }
            if ("exclude_half.life" %in% names(imp)) {
              exc_hl <- imp$exclude_half.life
            }
          }
          uses_inc <- !is.null(inc_hl) && !all(is.na(inc_hl))
          uses_exc <- !is.null(exc_hl) && !all(is.na(exc_hl))
          if (!(uses_inc && uses_exc)) {
            sel <- hl_manual_selection(inc_hl, exc_hl, n = length(hl_conc))
            assert_conc_na_drop(
              conc = hl_conc[sel$keep],
              conc.na = conc.na,
              context = "Tobit half-life (hl_method = 'tobit')",
              hint = paste0(
                "Set conc.na = 'drop', use hl_method = 'log-linear', or ",
                "replace missing concentrations before calculation."
              ),
              class = c(
                "pknca_error_tobit_conc_na_numeric",
                "pknca_error_conc_na_numeric",
                "pknca_error_interval_calculation"
              ),
              prefix = err_prefix,
              call = call
            )
          }
        }
      }
      if (needs_sparse) {
        sp_iv <- filter_interval(
          sparse_g,
          start = cur_iv$start[1],
          end = cur_iv$end[1],
          include_end = include_end,
          by = sparse_g$subject
        )
        if (nrow(sp_iv) > 0L && anyNA(sp_iv$conc)) {
          sp_conc <- sp_iv$conc
          if (has_imputation) {
            imp_sp <- suppressWarnings(
              impute_conc_time(
                impute_funs = impute_funs,
                conc = sp_iv$conc,
                time = sp_iv$time,
                start = cur_iv$start[1],
                end = cur_iv$end[1],
                conc.group = sparse_g$conc,
                time.group = sparse_g$time,
                options = options,
                drop_missing_start = FALSE
              )
            )
            sp_conc <- imp_sp$conc
          }
          assert_conc_na_drop(
            conc = sp_conc,
            conc.na = conc.na,
            context = "Sparse AUC and AUMC calculation",
            hint = paste0(
              "Set conc.na = 'drop' or replace missing concentrations ",
              "before calculation."
            ),
            class = c(
              "pknca_error_sparse_conc_na_numeric",
              "pknca_error_conc_na_numeric",
              "pknca_error_interval_calculation"
            ),
            prefix = err_prefix,
            call = call
          )
        }
      }
    }
  }
  invisible(NULL)
}

# Post-bolus sample times for each group row of `splitdata`, decided once on
# the group's measured total concentrations.
splitdata_post_bolus_times <- function(splitdata, sparse) {
  n <- nrow(splitdata)
  if (n == 0L) return(list())
  sparse_list <- if (sparse) splitdata$data_sparse_conc else rep(list(NULL), n)
  Map(
    f = group_post_bolus_times,
    data_conc = splitdata$data_conc,
    data_dose = splitdata$data_dose,
    data_sparse_conc = sparse_list
  )
}

# Match precomputed total-concentration post-bolus times onto another splitdata
# table (such as the unbound subset).
match_splitdata_post_bolus_times <- function(target, ref, pb_ref) {
  if (nrow(target) == 0L) return(list())
  data_cols <- c("data_conc", "data_sparse_conc", "data_dose", "data_intervals")
  group_cols <- intersect(
    setdiff(names(target), data_cols),
    setdiff(names(ref), data_cols)
  )
  idx <- match(
    pknca_interval_group_key(target, group_cols),
    pknca_interval_group_key(ref, group_cols)
  )
  out <- pb_ref[idx]
  out[is.na(idx)] <- list(numeric(0))
  out
}

#' Does the PKNCAconc object carry a frac_unbound column?
#' @keywords Internal
#' @noRd
is_frac_unbound_pk <- function(data) {
  !is.null(as_PKNCAconc(data)$columns$frac_unbound)
}

#' Calculate total and unbound concentration results
#'
#' The NCA is run on the total concentrations and then on the unbound
#' concentrations.  Each group is handled with its own intervals.  Only the
#' intervals that have an unbound concentration are calculated for the unbound
#' run, so a group or interval without fraction unbound produces no unbound
#' results and no warnings.  The results are separated by a new first grouping
#' column, `frac_unbound`.
#' @keywords Internal
#' @noRd
pk_nca_frac_unbound <- function(data, verbose) {
  sparse <- is_sparse_pk(data)
  data_calc <- expand_secondary_intervals(data)
  splitdata <-
    full_join_PKNCAdata(
      data_calc,
      extra_conc_cols = pknca_timeu_extra_col(as_PKNCAconc(data_calc))
    )
  # Decide post-bolus sample ownership once on the measured total
  # concentrations and reuse that decision across total, unbound, and sparse.
  pb_total <- splitdata_post_bolus_times(
    splitdata = splitdata, sparse = sparse
  )
  assert_frac_unbound_intervals(
    splitdata = splitdata, sparse = sparse, post_bolus_times = pb_total
  )
  results_total <-
    pk_nca_add_frac_unbound_group(
      results = pk_nca_run_splitdata(
        splitdata = splitdata,
        data = data,
        data_calc = data_calc,
        verbose = verbose,
        post_bolus_times = pb_total
      ),
      label = "total concentration"
    )

  data_unbound <- pk_nca_frac_unbound_data(data = data)
  if (is.null(data_unbound)) {
    # No fraction unbound values in the data, so there is no unbound result
    return(results_total)
  }
  data_unbound_calc <- expand_secondary_intervals(data_unbound)
  # The total run already checked the user's full data for absent inputs; an
  # input absent only because its rows carry NA frac_unbound is not an error
  # on the unbound subset.
  splitdata_unbound <-
    full_join_PKNCAdata(
      data_unbound_calc,
      extra_conc_cols = pknca_timeu_extra_col(as_PKNCAconc(data_unbound_calc)),
      check_inputs = FALSE
    )
  pb_unbound <- match_splitdata_post_bolus_times(
    target = splitdata_unbound, ref = splitdata, pb_ref = pb_total
  )
  splitdata_unbound <-
    pk_nca_keep_unbound_intervals(
      splitdata = splitdata_unbound, sparse = sparse,
      post_bolus_times = pb_unbound
    )
  if (nrow(splitdata_unbound) == 0L) {
    # No interval has unbound observations, so there is no unbound result
    return(results_total)
  }
  pb_unbound <- match_splitdata_post_bolus_times(
    target = splitdata_unbound, ref = splitdata, pb_ref = pb_total
  )
  results_unbound <-
    pk_nca_run_splitdata(
      splitdata = splitdata_unbound,
      data = data_unbound,
      data_calc = data_unbound_calc,
      verbose = verbose,
      skip_empty_auto_failures = TRUE,
      post_bolus_times = pb_unbound
    )
  results_unbound_labeled <-
    pk_nca_add_frac_unbound_group(
      results = results_unbound,
      label = "unbound concentration"
    )
  combined <- dplyr::bind_rows(results_total, results_unbound_labeled)
  links <-
    c(
      attr(results_total, "secondary_links", exact = TRUE),
      attr(results_unbound_labeled, "secondary_links", exact = TRUE)
    )
  if (length(links) > 0) {
    attr(combined, "secondary_links") <- links
  }
  combined
}

#' Concentration representation used for the frac_unbound checks
#'
#' Dense PK uses the concentrations of each group.  Sparse PK uses the pooled
#' individual samples of each group, because the unbound mean profile is built
#' from them.
#' @keywords Internal
#' @noRd
frac_unbound_conc_rows <- function(splitdata, idx, sparse) {
  if (sparse) splitdata$data_sparse_conc[[idx]] else splitdata$data_conc[[idx]]
}

#' Make the unbound concentration data
#'
#' Rows without fraction unbound are removed, and the concentration (and LLOQ)
#' of the others are multiplied by fraction unbound.  Dense PK scales `data`
#' and sparse PK scales the individual samples in `data_sparse`.
#' @param data A `PKNCAdata` object
#' @returns The PKNCAdata object with unbound concentrations, or `NULL` when
#'   there are no fraction unbound values
#' @keywords Internal
#' @noRd
pk_nca_frac_unbound_data <- function(data) {
  conc <- as_PKNCAconc(data)
  dat <- pknca_conc_table(conc)
  fu_col <- conc$columns$frac_unbound
  conc_col <- conc$columns$concentration
  lloq_col <- conc$columns$lloq
  if (all(is.na(dat[[fu_col]]))) {
    return(NULL)
  }
  dat <- dat[!is.na(dat[[fu_col]]), , drop = FALSE]
  fu <- dat[[fu_col]]
  dat[[conc_col]] <- dat[[conc_col]] * fu
  if (isTRUE(lloq_col %in% names(dat))) {
    dat[[lloq_col]] <- dat[[lloq_col]] * fu
  }
  data$conc <- pknca_replace_data(conc, dat)
  data
}

#' Require frac_unbound to be all NA or all non-NA within each interval
#'
#' Checked for each group against that group's own intervals (from
#' `full_join_PKNCAdata()`).  Excluded concentrations were already removed when
#' the data were prepared, so they are not considered.
#' @keywords Internal
#' @noRd
assert_frac_unbound_intervals <- function(
  splitdata, sparse, post_bolus_times
) {
  for (idx in seq_len(nrow(splitdata))) {
    conc_rows <- frac_unbound_conc_rows(splitdata = splitdata, idx = idx, sparse = sparse)
    intervals <- splitdata$data_intervals[[idx]]
    if (is.null(conc_rows) || nrow(conc_rows) == 0 || is.null(intervals)) {
      next
    }
    pb_times <- post_bolus_times[[idx]]
    for (i in seq_len(nrow(intervals))) {
      fu <-
        filter_interval(
          conc_rows,
          start = intervals$start[i],
          end = intervals$end[i],
          include_end = !time_in_times(intervals$end[i], pb_times),
          by = if (sparse) conc_rows$subject else NULL
        )$frac_unbound
      if (anyNA(fu) && !all(is.na(fu))) {
        rlang::abort(
          sprintf(
            "frac_unbound must be either all NA or all non-NA within an interval (interval start=%g, end=%g).",
            intervals$start[i], intervals$end[i]
          ),
          class = "pknca_error_frac_unbound_mixed_na"
        )
      }
    }
  }
  invisible(splitdata)
}

#' Does one interval contain any non-missing unbound concentration?
#'
#' @param i Row index into `intervals`
#' @param conc_rows Concentration rows for the group
#' @param intervals Interval table for the group
#' @param pb_times Post-bolus sample times excluded when matching interval end
#' @param sparse Are the rows pooled samples of several subjects?
#' @returns Logical scalar
#' @keywords Internal
#' @noRd
interval_has_unbound_conc <- function(
  i, conc_rows, intervals, pb_times = numeric(0), sparse = FALSE
) {
  rows <- filter_interval(
    conc_rows,
    start = intervals$start[i],
    end = intervals$end[i],
    include_end = !time_in_times(intervals$end[i], pb_times),
    by = if (sparse) conc_rows$subject else NULL
  )
  any(!is.na(rows$frac_unbound))
}

#' Keep only the intervals that have unbound concentrations for each group
#'
#' Groups without any remaining concentration rows, and intervals without any
#' remaining concentration rows, are removed so that the unbound run does not
#' report missing data for them.
#' @returns `splitdata` restricted to the groups and intervals with unbound data
#' @keywords Internal
#' @noRd
pk_nca_keep_unbound_intervals <- function(
  splitdata, sparse, post_bolus_times
) {
  keep <- rep(FALSE, nrow(splitdata))
  for (idx in seq_len(nrow(splitdata))) {
    conc_rows <- frac_unbound_conc_rows(splitdata = splitdata, idx = idx, sparse = sparse)
    intervals <- splitdata$data_intervals[[idx]]
    if (is.null(conc_rows) || nrow(conc_rows) == 0 ||
        is.null(intervals) || nrow(intervals) == 0) {
      next
    }
    pb_times <- post_bolus_times[[idx]]
    has_rows <- vapply(
      X = seq_len(nrow(intervals)),
      FUN = interval_has_unbound_conc,
      FUN.VALUE = logical(1),
      conc_rows = conc_rows,
      intervals = intervals,
      pb_times = pb_times,
      sparse = sparse
    )
    splitdata$data_intervals[[idx]] <- intervals[has_rows, , drop = FALSE]
    keep[idx] <- any(has_rows)
  }
  splitdata[keep, , drop = FALSE]
}

#' Add the frac_unbound grouping column as the first column of results
#'
#' Keeps the class of `results` (a tibble stays a tibble).
#' @keywords Internal
#' @noRd
secondary_link_add_frac_unbound <- function(link, label) {
  link$own_group$frac_unbound <- label
  link$ref_group$frac_unbound <- label
  link$group_cols <- c("frac_unbound", link$group_cols)
  link
}

pk_nca_add_frac_unbound_group <- function(results, label) {
  if (nrow(results) == 0) {
    return(results)
  }
  links <- attr(results, "secondary_links", exact = TRUE)
  ret <- tibble::add_column(results, frac_unbound = rep(label, nrow(results)), .before = 1)
  if (length(links) > 0) {
    attr(ret, "secondary_links") <-
      lapply(X = links, FUN = secondary_link_add_frac_unbound, label = label)
  }
  ret
}

#' Convert the grouping info and list of results for each group into a results
#' data.frame
#'
#' @param group_info A data.frame of grouping columns
#' @param result A list of data.frames with the results from NCA parameter
#'   calculations
#' @return A data.frame with group_info and result combined, warnings filtered
#'   out, and results unnested.
#' @keywords Internal
pk_nca_result_to_df <- function(group_info, result) {
  ret <- group_info
  ret$data_result <- result
  # Gather, report, and remove warnings
  mask_warning <- vapply(X=ret$data_result, inherits, what="warning", TRUE)
  ret_warnings <- ret[mask_warning, ]
  if (nrow(ret_warnings) > 0) {
    group_names <- setdiff(names(ret_warnings), "data_result")
    # Tell the user where the warning comes from
    warning_preamble <- name_value_text(ret_warnings[group_names], collapse="; ")
    invisible(lapply(
      X=seq_along(warning_preamble),
      FUN=function(idx) {
        warning_prep <- ret_warnings$data_result[[idx]]
        warning_prep$message <- sprintf("%s: %s", warning_preamble[idx], warning_prep$message)
        rlang::warn(warning_prep$message, class = c("pknca_warning_parameter_calculation", class(warning_prep)))
      }
    ))
  }
  ret_nowarning <- ret[!mask_warning, ]
  # Generate the outputs
  if (nrow(ret_nowarning) == 0) {
    rlang::warn("All results generated warnings or errors; no results generated", class = "pknca_warning_no_results")
    results <- data.frame()
  } else {
    results <- tidyr::unnest(ret_nowarning, cols="data_result")
    rownames(results) <- NULL
  }
  results
}

#' Subset data to the rows used for calculations within an interval
#'
#' Rows are selected by their `time` falling within the interval: `start <=
#' time` and `time <= end` (or `time < end` when `include_end=FALSE`).  For
#' duration data (for example, urine collections or intravenous infusions),
#' `time` is the start of the collection or administration, and the `duration`
#' column is not consulted during selection: a record whose duration starts
#' within the interval and ends after the interval `end` is selected and
#' contributes its full amount to calculations within the interval.  For the
#' simplest interpretation of results, align collection start and end times
#' with interval boundaries.
#'
#' @param data A data.frame with a column named `time` (and, for duration data,
#'   a column named `duration`, which is ignored during selection)
#' @param start,end The beginning and end times of the interval
#' @param include_na Should rows with an `NA` `time` be kept?
#' @param include_end Should a row with `time == end` be kept?
#' @param by Optional grouping vector (such as subject identifiers for sparse
#'   PK) passed to `snap_time()` so boundary snapping runs within each group
#' @param snap Should `data$time` be snapped to `c(start, end)` before
#'   filtering? Pass `FALSE` when the caller already snapped `data$time`.
#' @returns The rows of `data` selected for the interval
#' @keywords Internal
filter_interval <- function(data, start, end, include_na=FALSE,
                            include_end=TRUE, by=NULL, snap=TRUE) {
  if (snap) {
    data$time <- snap_time(data$time, c(start, end), by = by)
  }
  mask_na <- include_na & is.na(data$time)
  mask_keep_start <- data$time >= start
  mask_keep_end <-
    if (include_end) {
      data$time <= end
    } else {
      data$time < end
    }
  mask_time <- (mask_keep_start & mask_keep_end) %in% TRUE
  data[mask_na | mask_time, , drop = FALSE]
}

# Dose start times and infusion end times (for nonzero finite durations) from
# a dose schedule, used to snap concentration times to matching dose events.
interval_dose_targets <- function(time.dose, duration.dose = NULL) {
  if (is.null(time.dose) || length(time.dose) == 0L) {
    return(numeric(0))
  }
  valid_t <- is.finite(time.dose)
  starts <- time.dose[valid_t]
  targets <- starts
  if (!is.null(duration.dose) && length(duration.dose) > 0L) {
    dur <-
      if (length(duration.dose) == 1L) {
        rep(duration.dose, length(time.dose))
      } else if (length(duration.dose) == length(time.dose)) {
        duration.dose
      } else {
        rep(NA_real_, length(time.dose))
      }
    has_dur <- valid_t & is.finite(dur) & (dur > 0)
    if (any(has_dur)) {
      ends <- snap_time(time.dose[has_dur] + dur[has_dur], starts)
      targets <- c(targets, ends)
    }
  }
  unique(targets)
}

# Interval bounds, dose times, and infusion ends on the original time scale,
# with dose targets aligned to the exact bounds so a dose ending at a bound
# yields a single target.
unshifted_interval_targets <- function(start, end,
                                       time.dose = NULL,
                                       duration.dose = NULL,
                                       time.dose.group = NULL,
                                       duration.dose.group = NULL) {
  bounds <- c(start, end)
  dose_targets <-
    c(
      interval_dose_targets(time.dose, duration.dose),
      interval_dose_targets(time.dose.group, duration.dose.group)
    )
  unique(c(bounds, snap_time(dose_targets, bounds)))
}

# Snap pooled sparse concentration times within each subject against an
# interval's bounds, dose times, and infusion ends, and rebuild the mean
# profile whenever any sample moved so replicates at one target time pool
# together.
snap_sparse_interval_data <- function(data_sparse_conc, data_conc, start, end,
                                      data_dose = NULL, dose_interval = NULL) {
  bounds <- c(start, end)
  dose_group_times <-
    if (is.data.frame(data_dose) && nrow(data_dose) > 0L) {
      snap_time(data_dose$time, bounds)
    } else {
      NULL
    }
  dose_group_dur <-
    if (is.data.frame(data_dose) && nrow(data_dose) > 0L) {
      data_dose[["duration"]]
    } else {
      NULL
    }
  dose_iv_times <-
    if (is.data.frame(dose_interval) && nrow(dose_interval) > 0L) {
      dose_interval$time
    } else {
      NULL
    }
  dose_iv_dur <-
    if (is.data.frame(dose_interval) && nrow(dose_interval) > 0L) {
      dose_interval[["duration"]]
    } else {
      NULL
    }
  targets <-
    unshifted_interval_targets(
      start = start,
      end = end,
      time.dose = dose_iv_times,
      duration.dose = dose_iv_dur,
      time.dose.group = dose_group_times,
      duration.dose.group = dose_group_dur
    )
  snapped_time <-
    snap_time(data_sparse_conc$time, targets, by = data_sparse_conc$subject)
  if (!identical(snapped_time, data_sparse_conc$time)) {
    data_sparse_conc$time <- snapped_time
    data_sparse_conc <-
      data_sparse_conc[order(data_sparse_conc$time), , drop = FALSE]
    if (!is.null(data_conc)) {
      data_conc <- sparse_mean_profile(data_sparse_conc)
    }
  }
  list(data_sparse_conc = data_sparse_conc, data_conc = data_conc)
}

# Snap sparse observation times within each subject, using the group's times
# for the same subject as context when subject identifiers match both vectors.
snap_sparse_times <- function(time, targets, subject = NULL,
                              time_group = NULL, subject_group = NULL) {
  by_sparse <-
    if (!is.null(subject) && length(subject) == length(time)) {
      subject
    } else {
      NULL
    }
  has_group_by <-
    !is.null(by_sparse) &&
    !is.null(time_group) &&
    !is.null(subject_group) &&
    length(subject_group) == length(time_group)
  if (has_group_by) {
    snap_time(
      time,
      targets,
      all_x = time_group,
      by = by_sparse,
      all_by = subject_group
    )
  } else if (!is.null(by_sparse)) {
    snap_time(time, targets, by = by_sparse)
  } else {
    sparse_all <- if (is.null(time_group)) time else time_group
    snap_time(time, targets, all_x = sparse_all)
  }
}

# Interval bounds, dose times, and infusion ends on the shifted scale
# (`time - start`), including spanning infusions that started before `start`.
shifted_interval_targets <- function(start, end,
                                     time.dose = NULL,
                                     duration.dose = NULL,
                                     time.dose.group = NULL,
                                     duration.dose.group = NULL) {
  dose_targets <- interval_dose_targets(time.dose - start, duration.dose)
  if (!is.null(time.dose.group)) {
    hl_doses <-
      hl_doses_before_end(
        time.dose = time.dose.group,
        duration.dose = duration.dose.group,
        start = start,
        end = end
      )
    dose_targets <-
      c(
        dose_targets,
        interval_dose_targets(hl_doses$time.dose, hl_doses$duration.dose)
      )
  }
  bounds <- c(0, end - start)
  unique(c(bounds, snap_time(dose_targets, bounds)))
}

# Select all doses of a group that start before `end` (excluding NA times and a
# dose exactly at `end`, which belongs to the next interval) and shift their
# start times to be relative to `start`.  Half-life uses this wider dose set so
# that an infusion starting before the interval start and still running at it
# bounds the earliest half-life point by its end (`time.dose + duration.dose`).
hl_doses_before_end <- function(time.dose, duration.dose, start, end) {
  if (!is.null(duration.dose) && !(length(duration.dose) %in% c(1L, length(time.dose)))) {
    rlang::abort(
      sprintf(
        "duration.dose must have length 1 or the length of time.dose (%d), not %d",
        length(time.dose), length(duration.dose)
      ),
      class = "pknca_error_hl_dose_duration_length"
    )
  }
  time.dose <- snap_time(time.dose, c(start, end))
  mask <- (time.dose < end) %in% TRUE
  if (!any(mask)) {
    return(list(time.dose = NA_real_, duration.dose = NA_real_))
  }
  duration <-
    if (is.null(duration.dose)) {
      rep(0, sum(mask))
    } else if (length(duration.dose) == 1L) {
      rep(duration.dose, sum(mask))
    } else {
      duration.dose[mask]
    }
  list(
    time.dose = time.dose[mask] - start,
    duration.dose = duration
  )
}

#' Determine if there are any sparse or dense calculations requested within an interval
#'
#' A calculation is sparse when only sparse data can produce it, which is a
#' property of the registration rather than a flag; see [add.interval.col()].
#'
#' @param interval An interval specification
#' @inheritParams PKNCAconc
#' @return A logical value indicating if the interval requests any sparse (if
#'   `sparse=TRUE`) or dense (if `sparse=FALSE`) calculations.
#' @keywords Internal
any_sparse_dense_in_interval <- function(interval, sparse) {
  all_intervals <- get.interval.cols()
  interval_subset <- interval[, names(interval) %in% names(all_intervals)]
  requested <- vapply(X = interval_subset, FUN = isTRUE, FUN.VALUE = TRUE)
  # Extract if the parameters to be calculated (`names(requested[requested])`)
  # are sparse, and compare that to if the request is for sparse or dense
  any(
    vapply(
      X=all_intervals[names(requested[requested])],
      FUN=spec_is_sparse_only,
      FUN.VALUE = TRUE
    ) %in% sparse
  )
}

# The sparse estimators are defined for the linear trapezoidal rule only (the
# Nedelman-Jia/Holder variance needs fixed per-time-point weights), so
# `auc.method` does not reach them.  Say so once per pk.nca() call when the
# option asks for something else and an estimator is actually going to run,
# because the same parameter calculated on dense data would have honored it.
inform_sparse_auc_method <- function(intervals, options) {
  auc_method <- PKNCA.choose.option("auc.method", options = options)
  if (identical(auc_method, "linear")) {
    return(invisible(NULL))
  }
  # Only the areas:  `auc.method` chooses how a curve is integrated, so saying
  # it does not apply to a clearance or a mean residence time built on one of
  # them would be noise.
  all_intervals <- get.interval.cols()
  integrated <-
    Filter(
      f = function(n) all_intervals[[n]]$unit_type %in% c("auc", "aumc"),
      x = fun_sparse_params()
    )
  affected <- intersect(integrated, interval_requested_params(intervals))
  if (length(affected) == 0) {
    return(invisible(NULL))
  }
  rlang::inform(
    sprintf(
      "The sparse estimators use the linear trapezoidal rule, so the auc.method option (\"%s\") does not apply to: %s",
      auc_method, paste(affected, collapse=", ")
    ),
    class = "pknca_message_sparse_auc_method"
  )
}

# Every parameter an interval specification asks for.  With `expand`, the ones
# needed only as a dependency of something else are included:  the registry is
# sorted so that a parameter comes after everything it depends on, so one
# reverse pass closes the dependencies of dependencies -- the same expansion
# pk.nca.interval() does for a single interval, here over the whole
# specification.  Without it, only what the specification names itself, which is
# what a message about the request should talk about.
interval_requested_params <- function(intervals, expand = TRUE,
                                      all_intervals = get.interval.cols(),
                                      row = NULL, cols = NULL) {
  param_names <- setdiff(names(all_intervals), c("start", "end"))
  check_cols <-
    if (is.null(cols)) intersect(param_names, names(intervals)) else cols
  requested <- stats::setNames(logical(length(param_names)), param_names)
  for (n in check_cols) {
    requested[[n]] <-
      if (is.null(row)) {
        any(intervals[[n]] %in% TRUE)
      } else {
        isTRUE(intervals[[n]][row])
      }
  }
  if (expand && any(requested)) {
    for (idx in rev(seq_len(max(which(requested))))) {
      if (requested[idx]) {
        requested[spec_all_depends(all_intervals[[param_names[idx]]])] <- TRUE
      }
    }
  }
  param_names[requested]
}

# The data source a sparse parameter's calculation function reads when its
# formals map names the dense one.  A sparse calculation function names its
# inputs `conc`/`time` the way a dense one does, but takes them from the pooled
# individual samples rather than from the arithmetic-mean profile that
# prepare_PKNCAconc_sparse() built out of them.
sparse_source_names <-
  c(
    conc="conc.sparse",
    time="time.sparse",
    conc.group="conc.sparse.group",
    time.group="time.sparse.group"
  )

# Point a sparse parameter's resolved formals map (see parameter_arg_spec()) at
# the pooled samples.  A formals map entry that is already a sparse source, a
# constant (I()-wrapped), a reference-interval pointer, or the name of another
# parameter is left alone.
remap_sparse_sources <- function(arglist) {
  for (idx in seq_along(arglist)) {
    current <- arglist[[idx]]
    if (is.character(current) && !inherits(current, "AsIs") &&
        (length(current) == 1) && (current %in% names(sparse_source_names))) {
      arglist[[idx]] <- unname(sparse_source_names[current])
    }
  }
  arglist
}

# Run one imputation chain (a vector of function names from
# PKNCA_impute_fun_list()) over a single concentration-time profile, giving the
# data.frame of imputed `conc` and `time`.  `obs_values` is a data.frame of
# per-observation values (one row per element of `conc`; see
# impute_obs_values()), which follow their observation through each step and
# are returned as columns after `conc` and `time`; `obs_fill` gives the value
# of each column for an observation that imputation adds.  With
# `drop_missing_start` TRUE (the `conc.na` option is "drop"), the rows at the
# start time with a missing concentration are dropped, with their values,
# right before the first PKNCA start method that registers
# `drop_missing_start` (see pknca_register_impute_method()):  the methods
# before it in the chain (a user's method, end_conc_drop) receive them, and
# those after it do not.  A profile of urine or feces collections keeps them;
# one row with a volume makes a profile one of collections
# (impute_profile_is_collections()).
impute_conc_time <- function(impute_funs, conc, time, start, end,
                             conc.group, time.group, options,
                             drop_missing_start,
                             obs_values = NULL, obs_fill = list()) {
  impute_data <- data.frame(conc=conc, time=time)
  if (!is.null(obs_values)) {
    impute_data <- cbind(impute_data, obs_values)
  }
  # Decided once, on the profile as given:  a row that a method adds has the
  # fill volume, which would make any profile look like one of collections
  drop_missing_start <- drop_missing_start && !impute_profile_is_collections(impute_data)
  plain_options <- unmark_pknca_options(options)
  for (current_fun_nm in impute_funs) {
    if (drop_missing_start && impute_method_drops_missing_start(current_fun_nm)) {
      # The method treats a missing start concentration as no row, so the
      # row's per-observation values leave with it, and the lloq of an added
      # observation is the one of the rows left, as when it is not given
      kept <- impute_drop_missing_start(impute_data, start = start)
      if (nrow(kept) < nrow(impute_data) && "lloq" %in% names(obs_fill)) {
        obs_fill$lloq <- impute_fill_lloq(kept$lloq)
      }
      impute_data <- kept
    }
    impute_args <- list(conc = impute_data$conc, time = impute_data$time)
    impute_args$start <- start
    impute_args$end <- end
    impute_args$conc.group <- conc.group
    impute_args$time.group <- time.group
    impute_args$options <- plain_options
    new_data <- do.call(current_fun_nm, args=impute_args)
    impute_data <-
      impute_align_obs(
        before = impute_data, after = new_data, fill = obs_fill, method = current_fun_nm
      )
  }
  impute_data
}

# The group's data with the part within the interval (from `start` to `end`,
# inclusive) replaced by the interval's imputed data, in time order.  `group`
# and `imputed` are lists of the per-observation vectors named `conc`, `time`,
# `volume`, and `duration.conc`; one that is NULL in either is NULL in the
# result.  A group observation with a missing time is kept, as it is not within
# the interval.
#
# When the imputation sets the concentration at `start` (adding it or changing
# a measured one), the group's observations before `start` are dropped:  they
# only estimate the concentration at `start`, which is now given, and a
# concentration of 0 imputed after a positive one would otherwise be cleaned
# away as a BLQ value in the middle of the profile.
impute_group_data <- function(group, imputed, start, end) {
  if (!(length(start) == 1 && length(end) == 1 && !is.na(start) && !is.na(end) && start < end)) {
    rlang::abort(
      "Please report a bug.  impute_group_data() needs one interval with start < end",
      class = "pknca_error_internal_impute_group_interval"
    )
  }
  mask_outside <- !((group$time >= start & group$time <= end) %in% TRUE)
  imputed_start <- imputed$conc[imputed$time %in% start]
  group_start <- group$conc[group$time %in% start]
  if (length(imputed_start) > 0 && !identical(imputed_start, group_start)) {
    mask_outside <- mask_outside & !((group$time < start) %in% TRUE)
  }
  ret <- list()
  for (current_name in names(group)) {
    if (!is.null(group[[current_name]]) && !is.null(imputed[[current_name]])) {
      ret[[current_name]] <- c(group[[current_name]][mask_outside], imputed[[current_name]])
    }
  }
  time_order <- order(ret$time)
  lapply(ret, `[`, time_order)
}

# The values given to pk.nca.interval() one per observation, as a data.frame
# whose rows imputation adds and drops with their observation (see
# impute_align_obs()), and the value each column takes for an observation that
# imputation adds.  An added observation was not collected, so it has a volume
# of 0 (adding nothing to the amount excreted or the volume collected) and no
# duration (so it has no excretion rate); it is neither included in nor
# excluded from the half-life; and it has the profile's lloq when that is
# constant.  A value not given per observation (NULL, or one lloq for the
# profile) is left out.
impute_obs_values <- function(time, volume, duration.conc, include_half.life,
                              exclude_half.life, lloq) {
  values <-
    list(
      volume = volume, duration.conc = duration.conc,
      include_half.life = include_half.life, exclude_half.life = exclude_half.life,
      lloq = lloq
    )
  fill <-
    list(
      volume = 0, duration.conc = NA_real_,
      include_half.life = NA, exclude_half.life = NA,
      lloq = impute_fill_lloq(lloq)
    )
  per_obs <- vapply(X = values, FUN = length, FUN.VALUE = 1L) == length(time)
  if (!any(per_obs)) {
    return(list(values = NULL, fill = list()))
  }
  list(
    values = as.data.frame(values[per_obs], optional = TRUE),
    fill = fill[per_obs]
  )
}

# The lloq of an observation that imputation adds:  the profile's lloq when it
# is constant, otherwise missing
impute_fill_lloq <- function(lloq) {
  if (length(unique(lloq)) == 1) lloq[1] else NA_real_
}

# Align the per-observation columns of `before` (a data.frame with `conc`,
# `time`, and those columns) with the result of one imputation step (`after`,
# with `conc` and `time`).  An observation is identified by its time:  one whose
# time is in `after` keeps its values, and one the step added takes the `fill`
# value of each column.  A step that keeps the number of observations and the
# position of every observation whose time it kept modified them in place
# (changing a concentration or a time), so the values stay in order; that also
# covers repeated times, which identify no single observation.  Otherwise, a
# step that both adds and drops observations cannot say whether it moved an
# observation to a new time or dropped one and added another, so the
# observation at the new time is an added one; that is said with a warning
# when a value of a dropped observation differs from the value an added one
# gets.
impute_align_obs <- function(before, after, fill, method) {
  value_cols <- setdiff(names(before), c("conc", "time"))
  ret <- data.frame(conc = after$conc, time = after$time)
  if (length(value_cols) == 0) {
    return(ret)
  }
  idx <- match(after$time, before$time)
  in_place <-
    nrow(after) == nrow(before) &&
    (identical(after$time, before$time) || all(idx == seq_along(idx), na.rm = TRUE))
  if (in_place) {
    idx <- seq_len(nrow(after))
  } else if (anyNA(idx)) {
    dropped <- before[setdiff(seq_len(nrow(before)), idx), , drop = FALSE]
    lost <-
      value_cols[
        vapply(X = value_cols, FUN = impute_obs_differs, values = dropped, fill = fill, FUN.VALUE = TRUE)
      ]
    if (length(lost) > 0) {
      rlang::warn(
        sprintf(
          paste(
            "Imputation with %s both added and dropped observations, so the values",
            "of %s of the dropped observations (at times %s) are not carried to the",
            "added observations (at times %s).  An observation is identified by its",
            "time, so an observation moved to a new time cannot be told apart from",
            "one dropped and another added; a method that changes the time of an",
            "observation should keep the number of observations."
          ),
          method, paste(lost, collapse = ", "),
          paste(dropped$time, collapse = ", "),
          paste(after$time[is.na(idx)], collapse = ", ")
        ),
        class = "pknca_warning_impute_obs_values_dropped"
      )
    }
  }
  for (col in value_cols) {
    ret[[col]] <- before[[col]][idx]
    ret[[col]][is.na(idx)] <- fill[[col]]
  }
  ret
}

# Whether any value in column `col` of the data.frame `values` differs from
# `fill[[col]]`.  A logical column is a flag that applies only where it is
# TRUE, so FALSE and NA are the same there.
impute_obs_differs <- function(col, values, fill) {
  current <- values[[col]]
  current_fill <- fill[[col]]
  if (is.logical(current)) {
    any((current %in% TRUE) != (current_fill %in% TRUE))
  } else if (is.na(current_fill)) {
    any(!is.na(current))
  } else {
    any(is.na(current) | current != current_fill)
  }
}

# Reconcile imputed pooled sparse samples with the original pooled samples and
# their `subject` identifiers:
# - Unchanged times keep their concentrations and subjects.
# - Measured concentrations at `start` forced to 0 (as by start_conc0) become
#   known zeros with missing subjects (see as_sparse_pk()), so `start`
#   contributes zero variance whatever its number of subjects while every other
#   time keeps its subjects for covariance.
# - A concentration added at `start` (when `start` has no samples, as by
#   start_conc0, start_cmin, or start_predose) enters once as a fixed value
#   with a missing subject (see as_sparse_pk()), taking the imputed mean
#   profile's value at `start` so sparse AUCs match the dense mean-profile AUC.
# - Known zeros added at other times without samples enter with a missing
#   subject.
# Returns NULL when the imputation drops samples, alters samples outside those
# rules, or adds a missing or nonzero value outside `start`.
sparse_impute_samples <- function(conc, time, subject,
                                  conc_imputed, time_imputed,
                                  conc_mean_imputed, time_mean_imputed,
                                  start,
                                  force_zero_start = FALSE) {
  conc_out <- conc
  subject_out <- subject
  has_start <- length(start) == 1L && !is.na(start)
  for (current_time in unique(time)) {
    orig_mask <- time %in% current_time
    orig_vals <- conc[orig_mask]
    imp_vals <- conc_imputed[time_imputed %in% current_time]
    zeroed_start <-
      has_start &&
      (current_time %in% start) &&
      length(imp_vals) == length(orig_vals) &&
      !anyNA(imp_vals) &&
      all(imp_vals == 0)
    same_vals <-
      length(orig_vals) == length(imp_vals) &&
      isTRUE(all.equal(
        sort(orig_vals, na.last = TRUE),
        sort(imp_vals, na.last = TRUE)
      ))
    if (zeroed_start && (!same_vals || isTRUE(force_zero_start))) {
      conc_out[orig_mask] <- 0
      subject_out[orig_mask] <- NA
    } else if (same_vals) {
      next
    } else {
      return(NULL)
    }
  }
  mask_added <- !(time_imputed %in% time)
  if (!any(mask_added)) {
    return(list(conc = conc_out, time = time, subject = subject_out))
  }
  added_conc <- numeric(0)
  added_time <- numeric(0)
  mask_added_start <-
    if (has_start) {
      mask_added & (time_imputed %in% start)
    } else {
      rep(FALSE, length(time_imputed))
    }
  if (any(mask_added_start)) {
    if (anyNA(conc_imputed[mask_added_start])) {
      return(NULL)
    }
    mean_start <- conc_mean_imputed[time_mean_imputed %in% start]
    if (length(mean_start) != 1L || is.na(mean_start)) {
      return(NULL)
    }
    added_conc <- c(added_conc, mean_start)
    added_time <- c(added_time, start)
  }
  mask_added_other <- mask_added & !mask_added_start
  if (any(mask_added_other)) {
    other_vals <- conc_imputed[mask_added_other]
    if (anyNA(other_vals) || any(other_vals != 0)) {
      return(NULL)
    }
    added_conc <- c(added_conc, other_vals)
    added_time <- c(added_time, time_imputed[mask_added_other])
  }
  list(
    conc = c(conc_out, added_conc),
    time = c(time, added_time),
    subject = c(subject_out, rep(NA, length(added_time)))
  )
}

# TRUE when `e` is a diagnosed PKNCA error (has a `pknca_error_*` class and no
# `pknca_error_internal_*` class).
is_diagnosed_pknca_error <- function(e) {
  cls <- class(e)
  any(grepl("^pknca_error_", cls)) &&
    !any(grepl("^pknca_error_internal_", cls))
}

# Re-signal any diagnosed `pknca_error_*` raised inside `purrr::pmap()` so
# callers see the PKNCA class directly, with the failing group named in the
# message and the `purrr_error_indexed` error kept as the parent.  Internal
# errors (`pknca_error_internal_*`), bug wrappers around undiagnosed interval
# errors, and non-PKNCA errors remain `purrr_error_indexed`.
pk_nca_unwrap_pmap_error <- function(e, group_prefixes = character()) {
  parent <- e$parent
  is_bug_wrapper <-
    inherits(parent, "pknca_error_interval_calculation") &&
    !is.null(parent$parent) &&
    !is_diagnosed_pknca_error(parent$parent)
  if (is_diagnosed_pknca_error(parent) && !is_bug_wrapper) {
    idx <- e$location
    prefix <-
      if (
        checkmate::test_int(idx, lower = 1L, upper = length(group_prefixes))
      ) {
        group_prefixes[[idx]]
      } else {
        ""
      }
    err_class <- grep("^pknca_error_", class(parent), value = TRUE)
    rlang::abort(
      paste0(prefix, parent$message),
      class = err_class,
      parent = e
    )
  }
  rlang::cnd_signal(e)
}

# Run one interval calculation, rejecting intervals that use both half-life
# inclusion and exclusion flags.
pk_nca_run_interval <- function(args, uses_include_hl, uses_exclude_hl,
                                regimen_warnings) {
  if (uses_include_hl && uses_exclude_hl) {
    rlang::abort(
      paste(
        "Cannot both include and exclude half-life points for the same",
        "interval"
      ),
      class = "pknca_error_include_exclude_halflife"
    )
  }
  pknca_collect_regimen_warnings(
    do.call(pk.nca.interval, args),
    regimen_warnings
  )
}

# Re-raise an error from a single interval calculation with the interval named.
#
# PKNCA raises a `pknca_error_*` condition wherever it has diagnosed the problem
# itself, and those messages already say what the user has to change.  A
# `pknca_error_internal_*` condition, or anything unclassed arriving from base R
# or another package, is a case PKNCA did not anticipate, so only those ask for a
# bug report.
interval_calculation_error <- function(e, error_preamble) {
  diagnosed <- is_diagnosed_pknca_error(e)
  msg <- sprintf("%s: %s", error_preamble, e$message)
  if (diagnosed) {
    orig_classes <- setdiff(
      grep("^pknca_error_", class(e), value = TRUE),
      "pknca_error_interval_calculation"
    )
    err_class <- c(orig_classes, "pknca_error_interval_calculation")
  } else {
    msg <- paste("Please report a bug.", msg, sep = "\n")
    err_class <- "pknca_error_interval_calculation"
  }
  rlang::abort(msg, class = err_class, parent = e)
}

# How a parameter is calculated in the interval at hand:  which function runs,
# whether that function reads the pooled sparse samples, and whether it can run
# at all.  A parameter with a sparse estimator uses it when the pooled samples
# are in scope and otherwise falls back to its dense function on the mean
# profile; a sparse-only parameter has nothing to calculate from without them.
#
# Shared by pk.nca.interval()'s calculation loop and its check that an
# imputation has not silently changed what a sparse estimator will see, so that
# the two cannot disagree about which parameters are calculated sparsely.
parameter_dispatch <- function(spec, has_sparse_conc) {
  use_fun_sparse <-
    has_sparse_conc && !is.null(spec$FUN_sparse) && !is.na(spec$FUN_sparse)
  current_fun <- if (use_fun_sparse) spec$FUN_sparse else spec$FUN
  list(
    FUN = current_fun,
    # The sparse estimator ran, so the result came from the pooled samples and
    # the sparse formals map is the one that resolves its arguments.  A
    # sparse-only parameter has no `FUN` to fall back to, which is what makes it
    # uncalculable for dense data.
    sparse = use_fun_sparse,
    calculable = !is.na(current_fun)
  )
}

# Subset data down to just the times of interest and then pass it
# further to the calculation routines.
#
# This is simply a helper for pk.nca
#' Compute NCA for multiple intervals
#'
#' @param data_conc A data.frame or tibble with standardized column names as
#'   output from `prepare_PKNCAconc()`.  With sparse PK this is the
#'   arithmetic-mean profile.
#' @param data_sparse_conc For sparse PK, a data.frame or tibble of the pooled
#'   individual samples (including a `subject` column) as output from
#'   `prepare_PKNCAconc()`; `NULL` for dense PK
#' @param data_dose A data.frame or tibble with standardized column names as
#'   output from `prepare_PKNCAdose()`
#' @param data_intervals A data.frame or tibble with standardized column names
#'   as output from `prepare_PKNCAintervals()`
#' @param impute The imputation specification passed to [get_impute_method()]
#' @param warning_prefix The text naming the group, put before each dose regimen
#'   warning
#' @param post_bolus_times Optional numeric vector of precomputed post-bolus
#'   sample times for this group, decided on measured total concentrations
#' @inheritParams PKNCAdata
#' @inheritParams pk.nca
#' @inheritParams pk.nca.interval
#' @return A list with elements "dense" and "sparse", each a data.frame of the
#'   NCA results calculated from that concentration representation (or, when no
#'   calculation was possible at all, the warning condition saying why)
pk.nca.intervals <- function(data_conc, data_dose, data_intervals,
                             options, impute, data_sparse_conc=NULL, verbose=FALSE,
                             timeu=NULL, warning_prefix="",
                             post_bolus_times=numeric(0)) {
  if (is.null(data_conc) || (nrow(data_conc) == 0)) {
    # No concentration data; potentially placebo data
    no_data <- rlang::warning_cnd(class="pknca_warning_no_conc_data", message="No concentration data")
    return(list(dense=no_data, sparse=no_data))
  } else if (is.null(data_intervals) || (nrow(data_intervals) == 0)) {
    # No intervals; potentially placebo data
    no_intervals <- rlang::warning_cnd(class="pknca_warning_no_intervals", message="No intervals for data")
    return(list(dense=no_intervals, sparse=no_intervals))
  }
  # Sort the group-level concentration data in time order.  The interval-level
  # data are sorted below (per interval), but the group-level data are passed
  # as-is to parameters that use `conc.group`/`time.group` (e.g. aucint*), and
  # several of those (via interp.extrap.conc()) require time-sorted input.  See
  # https://github.com/humanpred/pknca/issues/568.
  data_conc <- data_conc[order(data_conc$time), , drop=FALSE]
  has_sparse_data <- !is.null(data_sparse_conc) && (nrow(data_sparse_conc) > 0)
  if (has_sparse_data) {
    data_sparse_conc <- data_sparse_conc[order(data_sparse_conc$time), , drop=FALSE]
  }
  NA_data_dose_ <- data.frame(
    dose = NA_real_, time = NA_real_, duration = NA_real_, route = NA_real_
  )
  has_dose_data <- !(is.null(data_dose) || identical(data_dose, NA))
  if (!has_dose_data) data_dose <- NA_data_dose_
  # Carry the group's single post-bolus decision into interval parameters
  # (aucint*, aucivint*, interp.extrap.conc.dose) via an attribute so names()
  # of `options` stay unchanged and unbound/collection runs never re-decide.
  interval_options <- options
  attr(interval_options, "pknca_post_bolus_times") <- post_bolus_times
  # Hoist the debug check: options is already the fully-merged options object
  # (merged at the top of pk.nca()), so there is no need to re-query
  # PKNCA.options() from the environment on every iteration.
  use_debug <- isTRUE(options$debug)
  ret_dense <- list()
  ret_sparse <- list()
  # The dose regimen warnings that detecting tau gives are the same for every
  # interval of the group, so they are given once, naming the group, on the way
  # out (so that an error does not lose them)
  regimen_warnings <- pknca_regimen_warning_collector()
  on.exit(pknca_emit_regimen_warnings(regimen_warnings, prefix = warning_prefix), add = TRUE)
  for (i in seq_len(nrow(data_intervals))) {
    current_interval <- data_intervals[i, , drop=FALSE]
    has_calc_dense <- any_sparse_dense_in_interval(current_interval, sparse=FALSE)
    has_calc_sparse <-
      has_sparse_data && any_sparse_dense_in_interval(current_interval, sparse=TRUE)
    # Choose only times between the start and end; a sample drawn just after an
    # IV bolus at the end belongs to the next dose.
    include_end <- !time_in_times(data_intervals$end[i], post_bolus_times)
    dose_data_interval <- if (!has_dose_data) {
      NA_data_dose_
    } else {
      # include_end=FALSE so a dose at the end of an interval is not included
      filter_interval(
        data_dose,
        start = data_intervals$start[i],
        end = data_intervals$end[i],
        include_na = TRUE,
        include_end = FALSE
      )
    }
    if (nrow(dose_data_interval) > 0) {
      dose_data_interval <-
        dose_data_interval[order(dose_data_interval$time), , drop = FALSE]
    } else {
      # When all data are filtered out
      dose_data_interval <- NA_data_dose_
    }
    if (has_sparse_data) {
      snapped_sparse <-
        snap_sparse_interval_data(
          data_sparse_conc = data_sparse_conc,
          data_conc = data_conc,
          start = data_intervals$start[i],
          end = data_intervals$end[i],
          data_dose = data_dose,
          dose_interval = dose_data_interval
        )
      conc_group_i <- snapped_sparse$data_conc
      sparse_group_i <- snapped_sparse$data_sparse_conc
      conc_sparse_interval <-
        filter_interval(
          sparse_group_i,
          start = data_intervals$start[i],
          end = data_intervals$end[i],
          include_end = include_end,
          by = sparse_group_i$subject,
          snap = FALSE
        )
      conc_sparse_interval <-
        conc_sparse_interval[order(conc_sparse_interval$time), , drop = FALSE]
    } else {
      conc_group_i <- data_conc
      sparse_group_i <- NULL
      conc_sparse_interval <- NULL
    }
    conc_data_interval <-
      filter_interval(
        conc_group_i,
        start = data_intervals$start[i],
        end = data_intervals$end[i],
        include_end = include_end,
        snap = !has_sparse_data
      )
    # Sort the data in time order
    conc_data_interval <-
      conc_data_interval[order(conc_data_interval$time), , drop = FALSE]
    # Setup for detailed error reporting in case it's needed
    error_preamble <-
      paste(
        "Error with interval",
        name_value_text(current_interval[, c("start", "end")])
      )
    if (nrow(conc_data_interval) == 0) {
      rlang::warn(sprintf("%s: No data for interval", error_preamble), class = "pknca_warning_no_data_for_interval")
    } else {
      if (verbose && !has_calc_dense) {
        rlang::inform(
          "No dense calculations requested for an interval",
          class = "pknca_message_no_interval_calculations"
        )
      }
      if (verbose && has_sparse_data && !has_calc_sparse) {
        rlang::inform(
          "No sparse calculations requested for an interval",
          class = "pknca_message_no_interval_calculations"
        )
      }
    }
    if ((nrow(conc_data_interval) > 0) && (has_calc_dense || has_calc_sparse)) {
      impute_method <- get_impute_method(intervals = current_interval, impute = impute)
      # volume and duration are read with `[[` rather than the `$` used for
      # every column around them because they are the only ones that may not be
      # there: PKNCAconc() adds them to the data only when the user gives them.
      # Both accessors give NULL for an absent column, but `$` on a tibble also
      # warns.  NULL is the right answer here -- a parameter that needs either
      # one stops the calculation in full_join_PKNCAdata() long before this.
      args <- list(
        # Interval-level data
        conc=conc_data_interval$conc,
        time=conc_data_interval$time,
        volume=conc_data_interval[["volume"]],
        duration.conc=conc_data_interval[["duration"]],
        dose=dose_data_interval$dose,
        time.dose=dose_data_interval$time,
        duration.dose=dose_data_interval$duration,
        route=dose_data_interval$route,
        impute_method=impute_method,
        # Group-level data
        conc.group = conc_group_i$conc,
        time.group = conc_group_i$time,
        volume.group = conc_group_i[["volume"]],
        duration.conc.group = conc_group_i[["duration"]],
        dose.group=data_dose$dose,
        time.dose.group=data_dose$time,
        duration.dose.group=data_dose$duration,
        route.group=data_dose$route,
        # Generic data
        interval=current_interval,
        options=interval_options,
        timeu=timeu)
      if (has_sparse_data) {
        # The pooled individual samples that the mean profile in `conc`/`time`
        # was built from.  Only a sparse-flagged parameter reads them.
        args$conc.sparse <- conc_sparse_interval$conc
        args$time.sparse <- conc_sparse_interval$time
        args$subject <- conc_sparse_interval$subject
        args$conc.sparse.group <- sparse_group_i$conc
        args$time.sparse.group <- sparse_group_i$time
        args$subject.group <- sparse_group_i$subject
      }
      uses_include_hl <- FALSE
      if ("include_half.life" %in% names(conc_data_interval)) {
        args$include_half.life <- conc_data_interval$include_half.life
        uses_include_hl <- !is.null(args$include_half.life) && !all(is.na(args$include_half.life))
      }
      uses_exclude_hl <- FALSE
      if ("exclude_half.life" %in% names(conc_data_interval)) {
        args$exclude_half.life <- conc_data_interval$exclude_half.life
        uses_exclude_hl <- !is.null(args$exclude_half.life) && !all(is.na(args$exclude_half.life))
      }
      if ("lloq" %in% names(conc_data_interval)) {
        args$lloq <- conc_data_interval$lloq
      }
      # Try the calculation
      if (use_debug) {
        # debugging mode does not need coverage
        # nocov start
        calculated_interval <- pk_nca_run_interval(
          args = args,
          uses_include_hl = uses_include_hl,
          uses_exclude_hl = uses_exclude_hl,
          regimen_warnings = regimen_warnings
        )
        # nocov end
      } else {
        calculated_interval <-
          tryCatch(
            pk_nca_run_interval(
              args = args,
              uses_include_hl = uses_include_hl,
              uses_exclude_hl = uses_exclude_hl,
              regimen_warnings = regimen_warnings
            ),
            error = purrr::partial(
              interval_calculation_error,
              error_preamble = error_preamble
            )
          )
      }
      # Add all the new data into the output, keeping the dense and sparse
      # results apart (pk.nca() reports every dense result before any sparse
      # one)
      interval_cols <-
        current_interval[
          ,
          c("start", "end", options$keep_interval_cols),
          drop = FALSE
        ]
      sparse_row <- attr(calculated_interval, "sparse")
      if (any(!sparse_row)) {
        ret_dense[[length(ret_dense) + 1L]] <-
          bind_interval_result(interval_cols, calculated_interval[!sparse_row, , drop=FALSE])
      }
      if (any(sparse_row)) {
        ret_sparse[[length(ret_sparse) + 1L]] <-
          bind_interval_result(interval_cols, calculated_interval[sparse_row, , drop=FALSE])
      }
    }
  }
  list(
    dense=if (length(ret_dense) == 0L) data.frame() else dplyr::bind_rows(ret_dense),
    sparse=if (length(ret_sparse) == 0L) data.frame() else dplyr::bind_rows(ret_sparse)
  )
}

# Prefix the columns that identify an interval onto the results calculated
# within it, repeated to one row per result.
bind_interval_result <- function(interval_cols, calculated) {
  cbind(
    # The rep(1, ...) is to fix #381 where attributes on an interval column
    # cause cbind to fail
    interval_cols[rep(1, nrow(calculated)), , drop=FALSE],
    calculated,
    row.names=NULL
  )
}

# Split exclusion reason strings on "; ", dropping NA and empty entries while
# keeping each distinct reason in the order it first appears.
split_exclude_reasons <- function(reasons) {
  reasons <- stats::na.omit(as.character(reasons))
  if (length(reasons) == 0L) {
    return(character(0))
  }
  parts <- unique(unlist(strsplit(reasons, split = "; ", fixed = TRUE)))
  parts[nzchar(parts)]
}

# Return NA_real_ with a fallback exclusion reason: direct calls carry it in
# their "exclude" attribute, while pk.nca() adds it only when no used input
# already gave an exclusion reason.
na_fallback_exclude <- function(reason) {
  structure(NA_real_, exclude = reason, exclude_fallback = TRUE)
}

# Combine exclusion reasons from a calculation's inputs with the exclusion the
# calculation itself set (the "exclude" attribute).  "DO NOT EXCLUDE" on the
# result wins and clears everything.  When `fallback` is TRUE, `from_result`
# is used only when no input gave an exclusion reason.  Each input's exclusion
# may already be several reasons joined with "; ", so they are split before a
# reason given by more than one input (cmax and cmin of an all-missing
# profile) is listed once.
# Documented in vignettes/v80-writing-parameter-functions.Rmd.
combine_exclude_reasons <- function(
  from_inputs, from_result, fallback = FALSE
) {
  if (identical(from_result, "DO NOT EXCLUDE")) {
    return(NA_character_)
  }
  input_reasons <- split_exclude_reasons(from_inputs)
  if (isTRUE(fallback) && length(input_reasons) > 0L) {
    return(paste(input_reasons, collapse = "; "))
  }
  reasons <- unique(c(input_reasons, split_exclude_reasons(from_result)))
  if (length(reasons) > 0L) {
    paste(reasons, collapse = "; ")
  } else {
    NA_character_
  }
}

# How a parameter's calculation function is called: `arglist` maps each of its
# formals to the name of the data source or parameter that supplies the value
# (`...` removed, and the formals that `formalsmap` sets to NULL dropped), and
# `required` names the formals that have no default, so that an argument which
# cannot be found can be told from an optional one.
#
# Both depend only on the registry entry, so they are worked out on first use
# and cached outside the registry (see interval_cols_derived()) until the
# registry changes.  A parameter with a sparse estimator has a separate spec
# for `sparse = TRUE`, and a parameter with a `by_route` formalsmap override
# caches a spec per route class.
parameter_arg_spec <- function(param, sparse = FALSE, route = NULL) {
  if (!is.null(route)) {
    route <- match.arg(route, choices = pknca_routes())
  }
  all_intervals <- get.interval.cols()
  spec <- all_intervals[[param]]
  has_route_formalsmap <-
    !sparse &&
    !is.null(route) &&
    !is.null(spec$by_route) &&
    (route %in% names(spec$by_route)) &&
    ("formalsmap" %in% names(spec$by_route[[route]]))
  cache_name <-
    if (sparse) {
      "arg_spec_sparse"
    } else if (has_route_formalsmap) {
      paste0("arg_spec_", route)
    } else {
      "arg_spec"
    }
  cached <- interval_cols_derived(all_intervals)[[cache_name]][[param]]
  if (!is.null(cached)) {
    return(cached)
  }
  if (sparse) {
    fun_formals <- formals(get(spec$FUN_sparse))
    formalsmap <- spec$formalsmap_sparse
  } else {
    fun_formals <- formals(get(spec$FUN))
    formalsmap <- spec_formalsmap_for_route(spec, route = route)
  }
  arg_names <- setdiff(names(fun_formals), "...")
  arglist <- stats::setNames(object = as.list(arg_names), arg_names)
  arglist[names(formalsmap)] <- formalsmap
  # Drop arguments that were set to NULL by the formalsmap
  arglist <- arglist[!vapply(X = arglist, FUN = is.null, FUN.VALUE = TRUE)]
  has_no_default <-
    vapply(
      X = names(arglist),
      FUN = function(x) inherits(fun_formals[[x]], "name"),
      FUN.VALUE = TRUE
    )
  ret <- list(arglist = arglist, required = names(arglist)[has_no_default])
  set_interval_cols_derived(cache_name, stats::setNames(list(ret), param))
  ret
}

# Does a registry entry have any route-specific input overrides?
spec_has_by_route <- function(spec) {
  length(spec$by_route) > 0L
}

# Route class for one interval (one of pknca_routes()), delegating to
# governing_route().  Uses the group's doses when present (matching
# resolve_interval_governing_doses()), falling back to the interval's own dose
# arguments in direct pk.nca.interval() calls.
interval_route_class <- function(route, duration.dose,
                                 time.dose = NULL,
                                 route.group = NULL,
                                 duration.dose.group = NULL,
                                 time.dose.group = NULL,
                                 start = NULL,
                                 end = Inf,
                                 last_sample_time = NULL) {
  use_group <-
    !is.null(route.group) &&
    length(route.group) > 0L &&
    !all(is.na(route.group))
  governing_route(
    route = if (use_group) route.group else route,
    duration = if (use_group) duration.dose.group else duration.dose,
    time.dose = if (use_group) time.dose.group else time.dose,
    start = start,
    end = end,
    last_sample_time = last_sample_time
  )
}

# Parameters in `params` (in registry topological order) that are `c0`, are
# calculated by `pk.calc.c0`, or depend on `c0` alone (for `route` when
# given).  They are always calculated from unimputed data (see
# design/iv-auc-basis.md).
c0_only_params <- function(params, all_intervals = get.interval.cols(),
                           route = NULL) {
  c0_fun_params <-
    params_by_fun("pk.calc.c0", all_intervals = all_intervals[params])
  is_c0_only <- stats::setNames(logical(length(params)), params)
  for (nm in params) {
    spec <- all_intervals[[nm]]
    deps <- spec_depends_for_route(spec, route = route)
    if (identical(nm, "c0") ||
        (nm %in% c0_fun_params) ||
        (length(deps) > 0L &&
         all(deps %in% names(is_c0_only)) &&
         all(is_c0_only[deps]))) {
      is_c0_only[[nm]] <- TRUE
    }
  }
  names(is_c0_only)[is_c0_only]
}

# Every data source a calculation function can name, under the name that
# add.interval.col() uses for it.  A source that was not given is NULL, which
# leaves the argument off the call so that the function's own default applies.
# The interval's own times (`time`, `time.dose`, and `time.sparse`) are
# relative to the start of the interval; `start`, `end`, and the group times
# keep the original scale.  `time.start` and `time.end` are the interval's
# bounds on the scale of `time`, for a function that compares the interval's
# own times to its bounds (ctrough and cstart).
pk_nca_source_map <- function(conc, time, volume, duration.conc,
                              dose, time.dose, duration.dose, route,
                              conc.group, time.group,
                              conc.group.measured, time.group.measured,
                              volume.group, duration.conc.group,
                              dose.group, time.dose.group,
                              duration.dose.group, route.group,
                              conc.sparse, time.sparse,
                              conc.sparse.group, time.sparse.group,
                              subject, lloq, interval, options,
                              has_sparse_conc, subject.group = NULL) {
  iv_start <- interval$start[1]
  iv_end <- interval$end[1]
  time_start <- interval[["start"]] - iv_start
  time_end <- interval[["end"]] - iv_start
  shifted_targets <-
    shifted_interval_targets(
      start = iv_start,
      end = iv_end,
      time.dose = time.dose,
      duration.dose = duration.dose,
      time.dose.group = time.dose.group,
      duration.dose.group = duration.dose.group
    )
  time_all_shifted <-
    if (is.null(time.group)) time - iv_start else time.group - iv_start
  time_shifted <-
    snap_time(time - iv_start, shifted_targets, all_x = time_all_shifted)
  dose_all_shifted <-
    if (is.null(time.dose.group)) {
      time.dose - iv_start
    } else {
      time.dose.group - iv_start
    }
  time_dose_shifted <-
    snap_time(
      time.dose - iv_start,
      c(time_start, time_end),
      all_x = dose_all_shifted
    )
  time_sparse_shifted <-
    if (has_sparse_conc) {
      sparse_group_shifted <-
        if (is.null(time.sparse.group)) {
          NULL
        } else {
          time.sparse.group - iv_start
        }
      snap_sparse_times(
        time = time.sparse - iv_start,
        targets = shifted_targets,
        subject = subject,
        time_group = sparse_group_shifted,
        subject_group = subject.group
      )
    } else {
      NULL
    }
  list(
    conc = conc,
    time = time_shifted,
    volume = volume,
    duration.conc = duration.conc,
    dose = dose,
    time.dose = time_dose_shifted,
    duration.dose = duration.dose,
    route = route,
    conc.group = conc.group,
    time.group = time.group,
    conc.group.measured = conc.group.measured,
    time.group.measured = time.group.measured,
    volume.group = volume.group,
    duration.conc.group = duration.conc.group,
    dose.group = dose.group,
    time.dose.group = time.dose.group,
    duration.dose.group = duration.dose.group,
    route.group = route.group,
    # The pooled individual samples and their subject identifiers are given
    # only for sparse PK
    conc.sparse = conc.sparse,
    time.sparse = time_sparse_shifted,
    conc.sparse.group = conc.sparse.group,
    time.sparse.group = time.sparse.group,
    subject = subject,
    lloq = lloq,
    start = interval[["start"]],
    end = interval[["end"]],
    time.start = time_start,
    time.end = time_end,
    options = options
  )
}

#' Compute all PK parameters for a single concentration-time data set
#'
#' For one subject/time range, compute all available PK parameters. All the
#' internal options should be set by [PKNCA.options()] prior to running.  The
#' only part that changes with a call to this function is the `conc`entration
#' and `time`.
#'
#' @inheritParams assert_conc_time
#' @inheritParams PKNCA.choose.option
#' @inheritParams PKNCAconc
#' @param conc.group All concentrations measured for the group
#' @param time.group Time of all concentrations measured for the group
#' @param volume,volume.group The volume (or mass) of the concentration
#'   measurement for the current interval or all data for the group (typically
#'   for urine and fecal measurements)
#' @param duration.conc,duration.conc.group The duration of the concentration
#'   measurement for the current interval or all data for the group (typically
#'   for urine and fecal measurements)
#' @param dose,dose.group Dose amount (may be a scalar or vector) for the
#'   current interval or all data for the group
#' @param time.dose Time of the dose for the current interval (must be the same
#'   length as `dose`)
#' @param time.dose.group Time of the dose for all data for the group (must be
#'   the same length as `dose.group`)
#' @param duration.dose The duration of the dose administration for the current
#'   interval (typically zero for extravascular and intravascular bolus and
#'   nonzero for intravascular infusion)
#' @param duration.dose.group The duration of the dose administration for all
#'   data for the group (typically zero for extravascular and intravascular
#'   bolus and nonzero for intravascular infusion)
#' @param route,route.group The route of dosing for the current interval or all
#'   data for the group
#' @param impute_method The method to use for imputation as a character string
#' @param interval One row of an interval definition (see
#'   [check.interval.specification()] for how to define the interval.
#' @param lloq An optional scalar or vector (the same length as `conc`) with the
#'   lower limit of quantification passed to [pk.calc.half.life()] for the Tobit
#'   half-life method.
#' @param subject Subject identifiers for the pooled sparse samples
#' @param subject.group Subject identifiers for the pooled sparse samples for
#'   all data for the group (matching `conc.sparse.group` and
#'   `time.sparse.group`).  `NULL` for dense PK.
#' @param timeu The time unit of the group's times:  `NULL` when it is not
#'   known, which is taken to be hours, or `NA` when it cannot be used.  A
#'   \eqn{\tau} detected from the dose times is matched to the nominal dosing
#'   intervals for that unit (see [find.dose.regimen()]).
#' @param conc.sparse,time.sparse The pooled individual concentrations and their
#'   times for the current interval with sparse PK (`conc` and `time` are the
#'   arithmetic-mean profile built from them).  `NULL` for dense PK.
#' @param conc.sparse.group,time.sparse.group The pooled individual
#'   concentrations and their times for all data for the group with sparse PK.
#'   `NULL` for dense PK.
#' @returns A data frame with one row per result, with columns `PPTESTCD`,
#'   `PPORRES`, `PPANMETH`, and `exclude`.  Its "sparse" attribute is a logical
#'   vector saying, for each row, whether the parameter that produced it is
#'   registered as a sparse PK parameter.
#'
#' @seealso [check.interval.specification()]
#' @export
#' @importFrom stats na.omit
pk.nca.interval <- function(conc, time, volume, duration.conc,
                            dose, time.dose, duration.dose, route,
                            conc.group=NULL, time.group=NULL, volume.group=NULL, duration.conc.group=NULL,
                            dose.group=NULL, time.dose.group=NULL, duration.dose.group=NULL, route.group=NULL,
                            conc.sparse=NULL, time.sparse=NULL,
                            conc.sparse.group=NULL, time.sparse.group=NULL,
                            impute_method=NA_character_,
                            include_half.life=NULL, exclude_half.life=NULL, lloq=NULL,
                            subject=NULL, interval, options=list(), timeu=NULL,
                            subject.group=NULL) {
  if (!checkmate::test_data_frame(interval, nrows = 1)) {
    rlang::abort(
      "Please report a bug.  Interval must be a one-row data.frame",
      class = "pknca_error_internal_interval_not_one_row_df"
    )
  }
  # Sparse parameters are calculated from the pooled samples, so those need the
  # same imputation the mean profile gets.
  has_sparse_conc <- !is.null(conc.sparse)
  sparse_impute_changed <- FALSE
  # Snap times that agree with the interval bounds, dose times, or infusion
  # ends within floating-point tolerance to those exact values so route
  # resolution, imputation, and all parameters see exact boundary times.
  iv_start <- interval$start[1]
  iv_end <- interval$end[1]
  bounds <- c(iv_start, iv_end)
  dose_all <- if (is.null(time.dose.group)) time.dose else time.dose.group
  time.dose <- snap_time(time.dose, bounds, all_x = dose_all)
  if (!is.null(time.dose.group)) {
    time.dose.group <- snap_time(time.dose.group, bounds)
  }
  pb_times <- attr(options, "pknca_post_bolus_times", exact = TRUE)
  if (length(pb_times) > 0L) {
    attr(options, "pknca_post_bolus_times") <-
      snap_time(pb_times, bounds, all_x = dose_all)
  }
  unshifted_targets <-
    unshifted_interval_targets(
      start = iv_start,
      end = iv_end,
      time.dose = time.dose,
      duration.dose = duration.dose,
      time.dose.group = time.dose.group,
      duration.dose.group = duration.dose.group
    )
  time_all <- if (is.null(time.group)) time else time.group
  time <- snap_time(time, unshifted_targets, all_x = time_all)
  if (!is.null(time.group)) {
    time.group <- snap_time(time.group, unshifted_targets)
  }
  if (has_sparse_conc) {
    time.sparse <-
      snap_sparse_times(
        time = time.sparse,
        targets = unshifted_targets,
        subject = subject,
        time_group = time.sparse.group,
        subject_group = subject.group
      )
  }
  if (!is.null(time.sparse.group)) {
    by_sparse_group <-
      if (!is.null(subject.group) &&
          length(subject.group) == length(time.sparse.group)) {
        subject.group
      } else {
        NULL
      }
    time.sparse.group <-
      snap_time(time.sparse.group, unshifted_targets, by = by_sparse_group)
  }

  # Determine exactly what needs to be calculated in what order.  Start with
  # the interval specification and find any dependencies that are not listed
  # for calculation.  Then loop over the calculations in order confirming what
  # needs to be passed from a previous calculation to a later calculation.
  all_intervals <- get.interval.cols()
  # Set the dose to NA if its length is zero
  if (length(dose) == 0) {
    rlang::abort("Please report a bug. Length of dose should not be zero.", class = "pknca_error_internal_dose_length_zero")  # nocov
  }
  # What the interval requests, as a logical vector over the parameters (start
  # and end are times, not requests).  The expansion below and the calculation
  # loop after it read it instead of the interval's columns, and an interval
  # typically requests a handful of the few hundred registered parameters.
  param_names <- setdiff(names(all_intervals), c("start", "end"))
  requested <- vapply(X = interval[param_names], FUN = as.logical, FUN.VALUE = TRUE)
  # Expand once with the union over routes to see whether any parameter in the
  # calculation set has route-specific inputs; only then resolve the interval's
  # route class (so intervals with no by_route parameter use NULL and emit no
  # route-resolution warnings).
  requested_union <- requested
  for (n in rev(param_names)) {
    if (requested_union[[n]]) {
      deps_union_n <- spec_all_depends(all_intervals[[n]])
      if (length(deps_union_n) > 0L) {
        requested_union[deps_union_n] <- TRUE
      }
    }
  }
  needs_route <-
    any(
      vapply(
        X = all_intervals[names(requested_union)[requested_union]],
        FUN = spec_has_by_route,
        FUN.VALUE = TRUE
      )
    )
  if (needs_route) {
    last_sample_time <-
      interval_last_sample_time(
        time, start = interval$start[1], end = interval$end[1]
      )
    interval_route <-
      interval_route_class(
        route = route,
        duration.dose = duration.dose,
        time.dose = time.dose,
        route.group = route.group,
        duration.dose.group = duration.dose.group,
        time.dose.group = time.dose.group,
        start = interval$start[1],
        end = interval$end[1],
        last_sample_time = last_sample_time
      )
    # Make sure that we calculate all of the dependencies.  Do this in
    # reverse order for dependencies of dependencies.
    for (n in rev(param_names)) {
      if (requested[[n]]) {
        depends <-
          spec_depends_for_route(all_intervals[[n]], route = interval_route)
        requested[depends] <- TRUE
        interval[depends] <- TRUE
      }
    }
  } else {
    interval_route <- NULL
    requested <- requested_union
    interval[names(requested)[requested]] <- TRUE
  }
  # Parameters linked to a reference interval are calculated across intervals by
  # pk_nca_secondary() after every interval has been calculated.  Their
  # dependencies are still expanded above, because the requesting interval's own half of the
  # calculation (`ae`, `totdose`, ...) is computed here.
  deferred <- interval_deferred_params(interval)
  to_calculate <- setdiff(names(requested)[requested], deferred)
  c0_only <-
    c0_only_params(
      to_calculate,
      all_intervals = all_intervals,
      route = interval_route
    )
  # Percent back-extrapolated checks unimputed conc/time for a measured
  # concentration at time 0, while reading auc/auciv from the imputed row.
  auciv_pbext <-
    params_by_fun(
      "pk.calc.auciv_pbext",
      all_intervals = all_intervals[to_calculate]
    )

  # A method string with no method names in it (like "") is no imputation.
  # Validate the method string even when every parameter in this interval is
  # excluded from imputation.
  impute_funs <- PKNCA_impute_fun_list(impute_method)
  stopifnot(length(impute_funs) == 1)
  has_imputation <- !all(is.na(impute_funs[[1]]))
  # `c0` and parameters depending on `c0` alone are never calculated from
  # imputed concentrations (see design/iv-auc-basis.md).
  apply_imputation <- has_imputation && any(!(to_calculate %in% c0_only))
  # The group's concentrations before imputation, for a calculation that tells
  # a measured concentration from an imputed one
  conc.group.measured <- conc.group
  time.group.measured <- time.group
  source_map_unimputed <- NULL
  needs_unimputed_sources <-
    length(c0_only) > 0L || length(auciv_pbext) > 0L
  if (apply_imputation && needs_unimputed_sources) {
    source_map_unimputed <-
      pk_nca_source_map(
        conc = conc, time = time, volume = volume,
        duration.conc = duration.conc, dose = dose, time.dose = time.dose,
        duration.dose = duration.dose, route = route,
        conc.group = conc.group, time.group = time.group,
        conc.group.measured = conc.group.measured,
        time.group.measured = time.group.measured,
        volume.group = volume.group, duration.conc.group = duration.conc.group,
        dose.group = dose.group, time.dose.group = time.dose.group,
        duration.dose.group = duration.dose.group, route.group = route.group,
        conc.sparse = conc.sparse, time.sparse = time.sparse,
        conc.sparse.group = conc.sparse.group,
        time.sparse.group = time.sparse.group,
        subject = subject, lloq = lloq, interval = interval,
        options = options, has_sparse_conc = has_sparse_conc,
        subject.group = subject.group
      )
  }
  if (apply_imputation) {
    # PKNCA's start methods treat a missing start concentration as no row only
    # when missing concentrations are dropped.  A numeric conc.na is the value
    # of a missing concentration, so the row stays and the methods see it.
    drop_missing_start <- PKNCA.choose.option(name = "conc.na", options = options) %in% "drop"
    # Imputation may add or drop observations (at the start or end of the
    # interval), and every per-observation value follows its observation
    obs <-
      impute_obs_values(
        time = time, volume = volume, duration.conc = duration.conc,
        include_half.life = include_half.life, exclude_half.life = exclude_half.life,
        lloq = lloq
      )
    impute_data <-
      impute_conc_time(
        impute_funs=impute_funs[[1]], conc=conc, time=time,
        start=interval$start[1], end=interval$end[1],
        conc.group=conc.group, time.group=time.group, options=options,
        drop_missing_start = drop_missing_start,
        obs_values = obs$values, obs_fill = obs$fill
      )
    if ("volume" %in% names(impute_data)) volume <- impute_data$volume
    if ("duration.conc" %in% names(impute_data)) duration.conc <- impute_data$duration.conc
    if ("include_half.life" %in% names(impute_data)) include_half.life <- impute_data$include_half.life
    if ("exclude_half.life" %in% names(impute_data)) exclude_half.life <- impute_data$exclude_half.life
    if ("lloq" %in% names(impute_data)) lloq <- impute_data$lloq
    conc <- impute_data$conc
    time <- impute_data$time
    # The interval AUCs read the group's data, which reaches past the interval
    # for the interpolation at its ends; within the interval they read the
    # imputed data, as every other parameter does.
    group_imputed <-
      impute_group_data(
        group = list(conc = conc.group, time = time.group, volume = volume.group, duration.conc = duration.conc.group),
        imputed = list(conc = conc, time = time, volume = volume, duration.conc = duration.conc),
        start = interval$start[1], end = interval$end[1]
      )
    conc.group <- group_imputed$conc
    time.group <- group_imputed$time
    volume.group <- group_imputed$volume
    duration.conc.group <- group_imputed$duration.conc
    if (has_sparse_conc) {
      impute_sparse <-
        impute_conc_time(
          impute_funs=impute_funs[[1]], conc=conc.sparse, time=time.sparse,
          start=interval$start[1], end=interval$end[1],
          conc.group=conc.sparse.group, time.group=time.sparse.group, options=options,
          drop_missing_start = drop_missing_start
        )
      if (drop_missing_start && any(vapply(X = impute_funs[[1]], FUN = impute_method_drops_missing_start, FUN.VALUE = TRUE))) {
        # A start method in the chain dropped the missing samples at the start
        # time (impute_conc_time()), so the imputed samples are compared
        # (sparse_impute_samples()) with the samples without them.  The sparse
        # estimators skip missing samples (as_sparse_pk(), whatever conc.na
        # is), so this changes no result that does not impute at the start.
        sparse_data <-
          impute_drop_missing_start(
            data.frame(conc = conc.sparse, time = time.sparse, subject = subject),
            start = interval$start[1]
          )
        conc.sparse <- sparse_data$conc
        time.sparse <- sparse_data$time
        subject <- sparse_data$subject
      }
      # Reconcile the imputed pooled samples with the original subjects:
      # measured start samples forced to 0 become known zeros with missing
      # subjects (zero variance at `start`), and values added at the interval
      # start take the imputed mean profile's value as a fixed point with a
      # missing subject.  Any other change is refused for the sparse estimators
      # below.
      sparse_imputed <-
        sparse_impute_samples(
          conc = conc.sparse,
          time = time.sparse,
          subject = subject,
          conc_imputed = impute_sparse$conc,
          time_imputed = impute_sparse$time,
          conc_mean_imputed = conc,
          time_mean_imputed = time,
          start = interval$start[1],
          force_zero_start = "PKNCA_impute_method_start_conc0" %in%
            impute_funs[[1]]
        )
      if (is.null(sparse_imputed)) {
        sparse_impute_changed <- TRUE
        conc.sparse <- impute_sparse$conc
        time.sparse <- impute_sparse$time
      } else {
        conc.sparse <- sparse_imputed$conc
        time.sparse <- sparse_imputed$time
        subject <- sparse_imputed$subject
      }
    }
    tmp_imp_method <- paste0("Imputation: ", paste(na.omit(impute_method), collapse = ", "))
  } else {
    tmp_imp_method <- character()
  }
  # Results accumulate as parallel vectors, one element per result row, and
  # become the returned data.frame (with SDTM names) at the end.  `result_sparse`
  # records which representation of the concentrations each row came from.
  result_testcd <- NULL
  result_value <- NULL
  result_method <- NULL
  result_exclude <- NULL
  result_sparse <- NULL
  # The same values and exclusions keyed by name.  The argument resolution
  # below reads them for a parameter already calculated in this interval, so
  # they grow as the calculations proceed.
  computed_value <- list()
  computed_exclude <- list()
  dispatch <-
    lapply(
      X = stats::setNames(nm = to_calculate),
      FUN = function(n) parameter_dispatch(all_intervals[[n]], has_sparse_conc = has_sparse_conc)
    )
  if (sparse_impute_changed) {
    calculated_sparsely <-
      setdiff(
        names(dispatch)[
          vapply(dispatch, `[[`, TRUE, "calculable") &
            vapply(dispatch, `[[`, TRUE, "sparse")
        ],
        c0_only
      )
    if (length(calculated_sparsely) > 0) {
      rlang::abort(
        sprintf(
          paste0(
            "The sparse estimators support only start-time imputations ",
            "(adding a fixed value or setting measured start samples to 0) ",
            "and adding zeros at times without samples, and '%s' changed ",
            "the pooled samples in another way for the interval %s.  Either ",
            "change the imputation for the sparse data, or request only ",
            "parameters calculated from the mean profile (these are ",
            "calculated from the pooled samples: %s)."
          ),
          paste(na.omit(impute_method), collapse = ", "),
          name_value_text(interval[, c("start", "end")]),
          paste(calculated_sparsely, collapse = ", ")
        ),
        class = "pknca_error_sparse_impute"
      )
    }
  }
  source_map <-
    pk_nca_source_map(
      conc = conc, time = time, volume = volume,
      duration.conc = duration.conc, dose = dose, time.dose = time.dose,
      duration.dose = duration.dose, route = route,
      conc.group = conc.group, time.group = time.group,
      conc.group.measured = conc.group.measured,
      time.group.measured = time.group.measured,
      volume.group = volume.group, duration.conc.group = duration.conc.group,
      dose.group = dose.group, time.dose.group = time.dose.group,
      duration.dose.group = duration.dose.group, route.group = route.group,
      conc.sparse = conc.sparse, time.sparse = time.sparse,
      conc.sparse.group = conc.sparse.group,
      time.sparse.group = time.sparse.group,
      subject = subject, lloq = lloq, interval = interval,
      options = options, has_sparse_conc = has_sparse_conc,
      subject.group = subject.group
    )
  # Do the calculations
  for (n in to_calculate) {
    current_fun <- dispatch[[n]]$FUN
    # Whichever function ran, a result calculated from the pooled samples is a
    # sparse result
    from_sparse <- dispatch[[n]]$sparse
    use_unimputed <- apply_imputation && (n %in% c0_only)
    use_unimputed_sources <-
      use_unimputed || (apply_imputation && (n %in% auciv_pbext))
    current_source_map <-
      if (use_unimputed_sources) source_map_unimputed else source_map
    if (dispatch[[n]]$calculable) {
      call_args <- list()
      # The exclusion reasons of the inputs, by the argument they are given to
      exclude_from_argument <- list()
      # Prepare to call the function by setting up its arguments.
      arg_spec <-
        parameter_arg_spec(
          n, sparse = dispatch[[n]]$sparse, route = interval_route
        )
      arglist <- arg_spec$arglist
      if (from_sparse) {
        arglist <- remap_sparse_sources(arglist)
      }
      for (arg_formal in names(arglist)) {
        arg_mapped <- arglist[[arg_formal]]
        if (is_pknca_ref(arg_mapped)) {
          # A secondary parameter reaching here was requested without a
          # reference pointer, so only the historical same-interval sources can
          # supply the value.
          info <- secondary_param_info(n)
          target <- arg_mapped$param
          if (!is.null(interval[[arg_formal]])) {
            # Historical escape hatch: a value column named by the formal (e.g.
            # `dose1` for f), passed through via keep_interval_cols
            call_args[[arg_formal]] <- interval[[arg_formal]]
          } else if (!(target %in% info$own_args) &&
                     target %in% names(computed_value)) {
            # Historical same-interval behavior (e.g. clr with auclast requested
            # in the same interval).  Disallowed when the target is also an own
            # argument, because test and reference would then be the same value
            # and the result degenerate (f would always be 1).
            call_args[[arg_formal]] <- computed_value[[target]]
            exclude_from_argument[[arg_formal]] <- computed_exclude[[target]]
          } else {
            rlang::abort(
              sprintf(
                "The secondary parameter '%s' needs a reference interval for its '%s' argument (the value of '%s' from another interval). Set the '%s_ref' column in the interval specification to the 'interval_id' of the reference interval, give `group_ref` to PKNCAdata(), or use interval_add_secondary().",
                n, arg_formal, target, n
              ),
              class = "pknca_error_secondary_needs_ref"
            )
          }
        } else if (inherits(arg_mapped, "AsIs")) {
          # An I()-wrapped formalsmap value is the argument itself rather than
          # the name of a data source or another parameter.
          call_args[[arg_formal]] <- unclass(arg_mapped)
        } else if (arg_mapped == "tau") {
          # tau is derived from the dose times when the interval does not give
          # it, and that says so when it cannot be determined, so it is worked
          # out only for a parameter that asks for it.
          call_args[[arg_formal]] <-
            resolve_dose_tau(
              interval=interval,
              time.dose=time.dose.group,
              options=options,
              timeu=timeu
            )
        } else if (arg_mapped %in% names(current_source_map)) {
          val <- current_source_map[[arg_mapped]]
          if (identical(arg_mapped, "options") &&
              !is_pknca_pkg_fun_name(current_fun)) {
            val <- unmark_pknca_options(val)
          }
          call_args[[arg_formal]] <- val
        } else if (arg_mapped %in% names(computed_value)) {
          # A parameter calculated earlier in this interval carries its
          # exclusion into anything calculated from it
          call_args[[arg_formal]] <- computed_value[[arg_mapped]]
          exclude_from_argument[[arg_formal]] <- computed_exclude[[arg_mapped]]
        } else if (!is.null(interval[[arg_mapped]])) {
          call_args[[arg_formal]] <- interval[[arg_mapped]]
        } else {
          # Give an error if there is not a default argument.
          if (arg_formal %in% arg_spec$required) {
            arg_text <-
              if (arg_formal == arg_mapped) {
                sprintf("'%s'", arg_formal)
              } else {
                # Every formalsmap name resolves to a source input or to a
                # parameter calculated first, so reaching here means the
                # add.interval.col() registration is wrong, not the interval
                sprintf("'%s' mapped to '%s'", arg_formal, arg_mapped)  # nocov
              }
            # The interval specification is the last place an argument is looked
            # for, so that is where the user has to supply it.
            rlang::abort(
              sprintf(
                "Cannot find argument %s for NCA parameter '%s' (calculated by '%s'); give it as a column in the interval specification",
                arg_text, n, current_fun
              ),
              class = "pknca_error_missing_nca_argument"
            )
          }
        }
      }
      if (n %in% "half.life") {
        # Half-life cannot use points while any dose is still being given, so
        # it receives every dose of the group starting before the interval end
        # (including an infusion that started before the interval start and is
        # still running at it), shifted to the interval's time scale.  Other
        # parameters keep only the interval's own doses (for dose amounts,
        # clearance, and dose normalization).
        if (!is.null(time.dose.group)) {
          hl_doses <-
            hl_doses_before_end(
              time.dose = time.dose.group,
              duration.dose = duration.dose.group,
              start = interval$start[1],
              end = interval$end[1]
            )
          call_args$time.dose <- hl_doses$time.dose
          call_args$duration.dose <- hl_doses$duration.dose
        }
        # Apply manual inclusion and exclusion.  Keep a per-observation lloq
        # aligned with conc (a scalar lloq is broadcast by pk.calc.half.life).
        lloq_is_vector <-
          !is.null(call_args$lloq) && length(call_args$lloq) == length(call_args$conc)
        hl_selection <-
          hl_manual_selection(include_half.life, exclude_half.life, n = length(call_args$conc))
        call_args$conc <- call_args$conc[hl_selection$keep]
        call_args$time <- call_args$time[hl_selection$keep]
        if (lloq_is_vector) call_args$lloq <- call_args$lloq[hl_selection$keep]
        if (hl_selection$manual) {
          call_args$manually.selected.points <- TRUE
        }
      }
      # Do the calculation
      tmp_result <- do.call(current_fun, call_args)
      # The handling of the exclude column is documented in the
      # "vignettes/v80-writing-parameter-functions.Rmd" vignette.  Document any
      # changes to this section of code there.
      # A calculation may name arguments that did not enter its result
      # ("exclude_unused_args"), and their exclusion reasons do not apply to it
      args_used <- setdiff(
        names(exclude_from_argument),
        attr(tmp_result, "exclude_unused_args")
      )
      attr(tmp_result, "exclude_unused_args") <- NULL
      exclude_fallback <- isTRUE(attr(tmp_result, "exclude_fallback"))
      attr(tmp_result, "exclude_fallback") <- NULL
      exclude_reason <-
        combine_exclude_reasons(
          unlist(exclude_from_argument[args_used], use.names = FALSE),
          attr(tmp_result, "exclude"),
          fallback = exclude_fallback
        )
      # The handling of the method column (PPANMETH).  Not every calculation
      # function sets a "method" attribute at run time; when one does not, but
      # the parameter's own registration documents a `formula_note` (e.g.
      # c0's method-selection order), that falls back into PPANMETH so the
      # documented metadata is not silently lost.
      calc_method <- attr(tmp_result, "method")
      if (is.null(calc_method)) {
        calc_method <- all_intervals[[n]]$formula_note
      }
      current_imp_method <- if (use_unimputed) character() else tmp_imp_method
      tmp_method <- c(current_imp_method, calc_method)
      attr(tmp_result, "method") <- NULL

      # If the function returns a data frame, save all the returned values,
      # otherwise, save the value returned.
      if (is.data.frame(tmp_result)) {
        tmp_testcd <- names(tmp_result)
        tmp_result <- unlist(tmp_result, use.names=FALSE, recursive=FALSE)
      } else {
        tmp_testcd <- n
      }
      # A calculation function returning a data.frame gives one result row per
      # column of it.  The method and the exclusion belong to the calculation,
      # so they apply to every row it produced.
      n_result <- length(tmp_testcd)
      # The names and the values must pair up one to one.  A scalar on either
      # side is not recycled: a one-column, multi-row data.frame (or a vector)
      # would otherwise report several values under one parameter name, and an
      # empty or ragged return would recycle into misassigned names.
      if (n_result == 0 || length(tmp_result) != n_result) {
        rlang::abort(
          sprintf(
            "The calculation function '%s' returned %g result name(s) and %g value(s); it must return one value per name",
            current_fun, length(tmp_testcd), length(tmp_result)
          ),
          class = "pknca_error_calc_result_shape"
        )
      }
      row_testcd <- tmp_testcd
      row_value <- tmp_result
      row_exclude <- rep(exclude_reason, n_result)
      result_testcd <- c(result_testcd, row_testcd)
      result_value <- c(result_value, row_value)
      result_method <- c(result_method, rep(paste(tmp_method, collapse=". "), n_result))
      result_exclude <- c(result_exclude, row_exclude)
      result_sparse <- c(result_sparse, rep(from_sparse, n_result))
      # Two calculations giving a result the same name contribute both values,
      # in calculation order, the way a data.frame of results would.
      for (idx in seq_len(n_result)) {
        current_testcd <- row_testcd[[idx]]
        computed_value[[current_testcd]] <-
          c(computed_value[[current_testcd]], row_value[[idx]])
        computed_exclude[[current_testcd]] <-
          c(computed_exclude[[current_testcd]], row_exclude[[idx]])
      }
    }
  }
  # A deprecated name for a result that another calculation gives (registered
  # without a function of its own, such as tobit_residual from half.life)
  # repeats the rows of the name that replaced it
  for (current_old in deprecated_output_names(names(requested)[requested], all_intervals = all_intervals)) {
    idx_new <- which(result_testcd == parameter_renames(all_intervals)[[current_old]])
    result_testcd <- c(result_testcd, rep(current_old, length(idx_new)))
    result_value <- c(result_value, result_value[idx_new])
    result_method <- c(result_method, result_method[idx_new])
    result_exclude <- c(result_exclude, result_exclude[idx_new])
    result_sparse <- c(result_sparse, result_sparse[idx_new])
  }
  ret <-
    if (length(result_testcd) == 0) {
      # Nothing was calculated for this interval
      data.frame(PPTESTCD=NA, PPORRES=NA)[-1,]
    } else {
      data.frame(
        PPTESTCD=result_testcd,
        PPORRES=result_value,
        PPANMETH=result_method,
        exclude=result_exclude
      )
    }
  # Which concentration representation each row came from, so that the caller
  # can keep the dense and sparse results apart
  attr(ret, "sparse") <- if (is.null(result_sparse)) logical(0) else result_sparse
  ret
}
