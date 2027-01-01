# Gate tests sweeping degenerate concentration-time inputs across the parameter
# registry, plus direct checks on interpolation and superposition for inputs
# emptied by data cleaning.
#
# To keep the sweep well under one minute, the main inputs take one
# representative canonical parameter per unique FUN in registry order (preferring
# a non-interval parameter when a FUN has both non-interval and interval-AUC
# members), splitting pk.calc.ratio into metabolite-ratio (mr.*) and general
# ratio (ratio.*) representatives and adding one representative of each NA-FUN
# category (half-life companion, Tobit companion, sparse-only companion,
# deprecated sparse).  The finite-end inputs (start = 0, end = 8) sweep the
# interval-AUC FUN representatives plus cav.int.last so parameters that reject
# end = Inf are exercised by the calculation engine on all-NA, all-zero, and
# single-sample profiles.

# Named list of remaining gaps in the degenerate sweep.  Each entry names the
# input, parameter, rule it exempts, observed outcome, and reason.  The gate
# fails if an entry stops violating its rule with that exact outcome, so this
# list only shrinks.
DEGENERATE_SWEEP_KNOWN_GAPS <- list(
  "all_zero::aucivpbext.last::all_zero_auc_valid::na_no_reason" = list(
    input = "all_zero",
    param = "aucivpbext.last",
    rule = "all_zero_auc_valid",
    outcome = "na_no_reason",
    reason = "pk.calc.auciv_pbext() divides 0 / 0 without a zero-AUC guard and returns NaN with no exclude reason"
  ),
  "negative_conc::auclast::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "auclast",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "log-down trapezoidal integration takes log() of a negative concentration and returns NaN"
  ),
  "negative_conc::aucall::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "aucall",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "log-down trapezoidal integration takes log() of a negative concentration and returns NaN"
  ),
  "negative_conc::aumclast::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "aumclast",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "log-down trapezoidal integration takes log() of a negative concentration and returns NaN"
  ),
  "negative_conc::aumcall::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "aumcall",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "log-down trapezoidal integration takes log() of a negative concentration and returns NaN"
  ),
  "negative_conc::cl.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "cl.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates NaN from auclast on a negative concentration"
  ),
  "negative_conc::mrt.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "mrt.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "turns NaN from auclast/aumclast into NA without an exclusion reason"
  ),
  "negative_conc::vss.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "vss.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates NaN/NA from cl.last * mrt.last without an exclusion reason"
  ),
  "negative_conc::cav.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "cav.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates NaN from auclast on a negative concentration"
  ),
  "negative_conc::deg.fluc::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "deg.fluc",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "turns NaN from cav.last into NA without an exclusion reason"
  ),
  "negative_conc::aucivlast::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "aucivlast",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates NaN from auclast on a negative concentration"
  ),
  "negative_conc::aucivpbext.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "aucivpbext.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates NaN from auclast/aucivlast on a negative concentration"
  ),
  "negative_conc::aumcivlast::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "aumcivlast",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates NaN from aumclast on a negative concentration"
  ),
  "negative_conc::thalf.eff.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "thalf.eff.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates unexplained NA from mrt.last on a negative concentration"
  ),
  "negative_conc::kel.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "kel.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates unexplained NA from mrt.last on a negative concentration"
  ),
  "negative_conc::mrt.iv.last::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "mrt.iv.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "turns NaN from auclast/aumclast into NA without an exclusion reason"
  ),
  "negative_conc::auclast.dn::no_unexplained_na_or_nan::na_no_reason" = list(
    input = "negative_conc",
    param = "auclast.dn",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason",
    reason = "propagates NaN from auclast on a negative concentration"
  )
)

# Valid PKNCAconc degenerate inputs adapted from the degenerate sweep harness
# (inputs rejected at PKNCAconc() are omitted because constructor validation is
# tested in test-class-PKNCAconc.R).
degenerate_sweep_inputs <- function() {
  norm_conc <- data.frame(
    subject = "1",
    time = c(0, 1, 2, 4, 8),
    conc = c(0, 10, 6, 3, 1.5)
  )
  norm_dose <- data.frame(subject = "1", time = 0, dose = 100)
  all_na_conc <- data.frame(
    subject = "1",
    time = c(0, 1, 2, 4, 8),
    conc = rep(NA_real_, 5)
  )
  all_zero_conc <- data.frame(
    subject = "1",
    time = c(0, 1, 2, 4, 8),
    conc = rep(0, 5)
  )
  single_conc <- data.frame(subject = "1", time = 1, conc = 5)

  list(
    empty_group = list(
      conc = data.frame(
        subject = "2",
        time = c(0, 1, 2, 4, 8),
        conc = c(0, 10, 6, 3, 1.5)
      ),
      dose = data.frame(
        subject = c("1", "2"),
        time = c(0, 0),
        dose = c(100, 100)
      ),
      start = 0, end = Inf, has_dose = TRUE, target_subject = "1",
      param_subset = "main"
    ),
    all_na = list(
      conc = all_na_conc, dose = norm_dose,
      start = 0, end = Inf, has_dose = TRUE, param_subset = "main"
    ),
    all_na_finite = list(
      conc = all_na_conc, dose = norm_dose,
      start = 0, end = 8, has_dose = TRUE, param_subset = "interval_auc"
    ),
    all_zero = list(
      conc = all_zero_conc, dose = norm_dose,
      start = 0, end = Inf, has_dose = TRUE, param_subset = "main"
    ),
    all_zero_finite = list(
      conc = all_zero_conc, dose = norm_dose,
      start = 0, end = 8, has_dose = TRUE, param_subset = "interval_auc"
    ),
    single_sample = list(
      conc = single_conc, dose = norm_dose,
      start = 0, end = Inf, has_dose = TRUE, param_subset = "main"
    ),
    single_sample_finite = list(
      conc = single_conc, dose = norm_dose,
      start = 0, end = 8, has_dose = TRUE, param_subset = "interval_auc"
    ),
    two_samples = list(
      conc = data.frame(subject = "1", time = c(0, 2), conc = c(10, 5)),
      dose = norm_dose, start = 0, end = Inf, has_dose = TRUE,
      param_subset = "main"
    ),
    unsorted_times = list(
      conc = data.frame(
        subject = "1",
        time = c(4, 0, 8, 1, 2),
        conc = c(3, 0, 1.5, 10, 6)
      ),
      dose = norm_dose, start = 0, end = Inf, has_dose = TRUE,
      param_subset = "main"
    ),
    negative_conc = list(
      conc = data.frame(
        subject = "1",
        time = c(0, 1, 2, 4, 8),
        conc = c(0, 10, -2, 4, 2)
      ),
      dose = norm_dose, start = 0, end = Inf, has_dose = TRUE,
      param_subset = "main"
    ),
    zero_length_interval = list(
      conc = norm_conc, dose = norm_dose,
      start = 2, end = 2, has_dose = TRUE, param_subset = "main"
    ),
    interval_no_samples = list(
      conc = norm_conc, dose = norm_dose,
      start = 10, end = 20, has_dose = TRUE, param_subset = "main"
    ),
    inf_no_terminal = list(
      conc = data.frame(
        subject = "1",
        time = c(0, 1, 2, 4, 8),
        conc = c(0, 2, 4, 6, 8)
      ),
      dose = norm_dose, start = 0, end = Inf, has_dose = TRUE,
      param_subset = "main"
    ),
    no_dose = list(
      conc = norm_conc, dose = NULL,
      start = 0, end = Inf, has_dose = FALSE, param_subset = "main"
    )
  )
}

degenerate_is_canonical <- function(param, all_cols) {
  is.null(all_cols[[param]]$historical_of)
}

degenerate_param_bucket <- function(param, all_cols) {
  fn <- all_cols[[param]]$FUN
  fn_str <- if (is.null(fn) || is.na(fn)) {
    if (param %in% c("tobit.residual", "adj.tobit.residual", "lambda.z.n.points.blq")) {
      "NA_tobit"
    } else if (grepl("_(se|df)$", param)) {
      "NA_sparse_companion"
    } else if (grepl("sparse", param)) {
      "NA_sparse_deprecated"
    } else {
      "NA_halflife"
    }
  } else {
    as.character(fn)
  }
  if (identical(fn_str, "pk.calc.ratio")) {
    if (startsWith(param, "mr.")) "pk.calc.ratio|mr" else "pk.calc.ratio|ratio"
  } else {
    fn_str
  }
}

# Pick the first parameter in a bucket, preferring a non-interval spot parameter
# when available so end = Inf inputs exercise the calculation rather than
# stopping at interval validation.
degenerate_pick_bucket_rep <- function(bucket, params, buckets, int_auc_names, sample_types) {
  members <- params[buckets == bucket]
  non_int <- members[!(members %in% int_auc_names)]
  pool <- if (length(non_int) > 0L) non_int else members
  spot <- pool[sample_types[pool] == "spot"]
  if (length(spot) > 0L) spot[1] else pool[1]
}

degenerate_sweep_params <- function() {
  all_cols <- get.interval.cols()
  params <- setdiff(names(all_cols), c("start", "end"))
  canon <- params[
    vapply(params, degenerate_is_canonical, logical(1), all_cols = all_cols)
  ]
  int_auc_names <- names(PKNCA:::interval_auc_params())
  ptab <- pknca_parameter_table()
  sample_types <- stats::setNames(ptab$sample_type, ptab$parameter)
  buckets <- vapply(
    canon,
    degenerate_param_bucket,
    character(1),
    all_cols = all_cols
  )
  uniq_buckets <- unique(buckets)
  main_params <- unname(vapply(
    uniq_buckets,
    degenerate_pick_bucket_rep,
    character(1),
    params = canon,
    buckets = buckets,
    int_auc_names = int_auc_names,
    sample_types = sample_types
  ))
  # Interval-AUC representatives for finite-end inputs: every main representative
  # that requires a finite end plus cav.int.last to cover downstream interval Cav.
  interval_auc_params <- unique(c(
    intersect(main_params, int_auc_names),
    intersect("cav.int.last", canon)
  ))
  list(main = main_params, interval_auc = interval_auc_params)
}

degenerate_is_diagnosed_pknca_error <- function(err) {
  cls <- class(err)
  any(grepl("^pknca_error_", cls)) && !any(grepl("^pknca_error_internal_", cls))
}

# Classify an error condition as typed_error or untyped_error.  An error from
# pk.nca.interval() passes through interval_calculation_error() and
# purrr::pmap(), so purrr_error_indexed with a diagnosed pknca_error_* parent
# (and diagnosed inner cause) is typed; any simpleError, internal error,
# "Please report a bug" wrapper, or purrr_error_indexed without a pknca_error_*
# parent is untyped.
degenerate_classify_error <- function(err) {
  if (grepl("Please report a bug", conditionMessage(err), fixed = TRUE)) {
    return("untyped_error")
  }
  cur <- err
  if (inherits(cur, "purrr_error_indexed")) {
    if (is.null(cur$parent)) {
      return("untyped_error")
    }
    cur <- cur$parent
  }
  if (!degenerate_is_diagnosed_pknca_error(cur)) {
    return("untyped_error")
  }
  if (inherits(cur, "pknca_error_interval_calculation") && !is.null(cur$parent)) {
    if (!degenerate_is_diagnosed_pknca_error(cur$parent)) {
      return("untyped_error")
    }
  }
  "typed_error"
}

# NA and NaN are classified together: R does not guarantee which of the two an
# arithmetic result mixing NA and NaN returns across platforms (see ?NaN).
degenerate_classify_value <- function(v, exclude) {
  if (is.infinite(v)) {
    "inf"
  } else if (is.na(v)) {
    if (!is.na(exclude) && nzchar(exclude)) "na_with_reason" else "na_no_reason"
  } else {
    "numeric"
  }
}

degenerate_capture_error <- function(err) {
  list(ok = FALSE, error = err)
}

degenerate_muffle_warning <- function(w) {
  invokeRestart("muffleWarning")
}

degenerate_muffle_message <- function(m) {
  invokeRestart("muffleMessage")
}

degenerate_build_base_data <- function(o_conc, o_dose, inp) {
  res <- withCallingHandlers(
    tryCatch(
      {
        iv <- data.frame(start = inp$start, end = inp$end, auclast = FALSE)
        o_data <- if (inp$has_dose) {
          PKNCAdata(
            o_conc, o_dose,
            intervals = iv,
            options = list(progress = FALSE)
          )
        } else {
          PKNCAdata(
            o_conc,
            intervals = iv,
            options = list(progress = FALSE)
          )
        }
        list(ok = TRUE, data = o_data)
      },
      error = degenerate_capture_error
    ),
    warning = degenerate_muffle_warning,
    message = degenerate_muffle_message
  )
  if (isTRUE(res$ok)) res$data else NULL
}

degenerate_run_one <- function(param, spec, o_conc, o_dose, base_data, inp, input_name) {
  val_to_set <- if (is.logical(spec$values)) TRUE else 1
  run_res <- withCallingHandlers(
    tryCatch(
      {
        if (!is.null(base_data)) {
          # pk.nca() re-runs assert_intervals() on every call, so toggling one
          # parameter column on a pre-built PKNCAdata object exercises the full
          # validation and calculation pipeline without repeating
          # check.interval.specification() for every parameter.
          o_data <- base_data
          o_data$intervals[[param]] <- val_to_set
        } else {
          iv <- data.frame(start = inp$start, end = inp$end)
          iv[[param]] <- val_to_set
          o_data <- if (inp$has_dose) {
            PKNCAdata(
              o_conc, o_dose,
              intervals = iv,
              options = list(progress = FALSE)
            )
          } else {
            PKNCAdata(
              o_conc,
              intervals = iv,
              options = list(progress = FALSE)
            )
          }
        }
        list(ok = TRUE, result = as.data.frame(pk.nca(o_data)))
      },
      error = degenerate_capture_error
    ),
    warning = degenerate_muffle_warning,
    message = degenerate_muffle_message
  )

  fn_str <- if (is.null(spec$FUN) || is.na(spec$FUN)) {
    NA_character_
  } else {
    as.character(spec$FUN)
  }

  if (!isTRUE(run_res$ok)) {
    err_obj <- run_res$error
    return(data.frame(
      input = input_name,
      param = param,
      FUN = fn_str,
      outcome = degenerate_classify_error(err_obj),
      value = NA_real_,
      exclude = NA_character_,
      error_class = paste(class(err_obj), collapse = "|"),
      error_msg = substr(gsub("[\r\n]+", " ", conditionMessage(err_obj)), 1, 200),
      stringsAsFactors = FALSE
    ))
  }

  target_subj <- if (!is.null(inp$target_subject)) inp$target_subject else "1"
  res_df <- run_res$result
  sub <- res_df[res_df$subject == target_subj & res_df$PPTESTCD == param, , drop = FALSE]
  if (nrow(sub) == 0L) {
    return(data.frame(
      input = input_name,
      param = param,
      FUN = fn_str,
      outcome = "no_row",
      value = NA_real_,
      exclude = NA_character_,
      error_class = "",
      error_msg = "",
      stringsAsFactors = FALSE
    ))
  }

  v <- sub$PPORRES[1]
  ex <- sub$exclude[1]
  outcome <- degenerate_classify_value(v = v, exclude = ex)

  data.frame(
    input = input_name,
    param = param,
    FUN = fn_str,
    outcome = outcome,
    value = as.numeric(v),
    exclude = if (is.na(ex)) NA_character_ else as.character(ex),
    error_class = "",
    error_msg = "",
    stringsAsFactors = FALSE
  )
}

degenerate_run_input <- function(input_name, inputs, param_sets, all_cols) {
  inp <- inputs[[input_name]]
  params <- param_sets[[inp$param_subset]]
  o_conc <- withCallingHandlers(
    PKNCAconc(inp$conc, conc ~ time | subject),
    warning = degenerate_muffle_warning,
    message = degenerate_muffle_message
  )
  o_dose <- if (inp$has_dose) {
    withCallingHandlers(
      PKNCAdose(inp$dose, dose ~ time | subject),
      warning = degenerate_muffle_warning,
      message = degenerate_muffle_message
    )
  } else {
    NA
  }
  base_data <- degenerate_build_base_data(o_conc = o_conc, o_dose = o_dose, inp = inp)
  rows <- vector("list", length(params))
  for (i in seq_along(params)) {
    p <- params[i]
    rows[[i]] <- degenerate_run_one(
      param = p,
      spec = all_cols[[p]],
      o_conc = o_conc,
      o_dose = o_dose,
      base_data = base_data,
      inp = inp,
      input_name = input_name
    )
  }
  do.call(rbind, rows)
}

degenerate_run_sweep <- function(inputs, param_sets) {
  all_cols <- get.interval.cols()
  parts <- lapply(
    names(inputs),
    degenerate_run_input,
    inputs = inputs,
    param_sets = param_sets,
    all_cols = all_cols
  )
  grid <- do.call(rbind, parts)
  rownames(grid) <- NULL
  grid
}

degenerate_make_violation <- function(sub_df, rule) {
  if (nrow(sub_df) == 0L) {
    return(data.frame(
      key = character(0),
      input = character(0),
      param = character(0),
      rule = character(0),
      outcome = character(0),
      detail = character(0),
      stringsAsFactors = FALSE
    ))
  }
  detail <- ifelse(
    nzchar(sub_df$error_msg),
    paste0(sub_df$error_class, ": ", sub_df$error_msg),
    paste0("value=", sub_df$value, ", exclude=", sub_df$exclude)
  )
  data.frame(
    key = paste(sub_df$input, sub_df$param, rule, sub_df$outcome, sep = "::"),
    input = sub_df$input,
    param = sub_df$param,
    rule = rep(rule, nrow(sub_df)),
    outcome = sub_df$outcome,
    detail = detail,
    stringsAsFactors = FALSE
  )
}

degenerate_check_rules <- function(grid, ptab) {
  concept_map <- stats::setNames(ptab$concept, ptab$parameter)
  concepts <- unname(concept_map[grid$param])

  # Rule 1: no untyped errors anywhere.
  v_untyped <- degenerate_make_violation(
    grid[grid$outcome == "untyped_error", , drop = FALSE],
    "no_untyped_error"
  )

  # Rule 2: all-NA input never returns a number without an exclusion reason
  # (outside observation counts and dose totals, which do not depend on
  # measurable concentrations).
  is_all_na <- grid$input %in% c("all_na", "all_na_finite")
  is_conc_independent <- concepts %in% c("observation_count", "total_dose")
  bad_all_na <- is_all_na &
    !is_conc_independent &
    !(grid$outcome %in% c("na_with_reason", "typed_error", "no_row"))
  v_all_na <- degenerate_make_violation(
    grid[bad_all_na, , drop = FALSE],
    "all_na_no_spurious_value"
  )

  # Rule 3: all-zero input gives 0, NA/NaN with a reason, or a typed error for
  # AUC-type parameters (never unexplained NA/NaN, Inf, nonzero, or an untyped
  # error).
  is_all_zero <- grid$input %in% c("all_zero", "all_zero_finite")
  is_auc_type <- concepts %in% c("auc", "aumc", "auc_above_conc", "auc_extrapolation")
  ok_all_zero_auc <- (grid$outcome == "numeric" & grid$value == 0) |
    (grid$outcome %in% c("na_with_reason", "typed_error"))
  bad_all_zero <- is_all_zero & is_auc_type & !ok_all_zero_auc
  v_all_zero <- degenerate_make_violation(
    grid[bad_all_zero, , drop = FALSE],
    "all_zero_auc_valid"
  )

  # Rule 4: empty or single-sample inputs produce valid NA-with-reason,
  # expected numeric/no_row, or typed errors (never na_no_reason, Inf, or
  # untyped errors).
  bad_empty_group <- grid$input == "empty_group" &
    !(grid$outcome %in% c("no_row", "typed_error"))
  bad_empty_ivl <- grid$input %in% c("interval_no_samples", "zero_length_interval") &
    grid$outcome != "typed_error"
  bad_single <- grid$input %in% c("single_sample", "single_sample_finite") &
    !(grid$outcome %in% c("numeric", "na_with_reason", "typed_error", "no_row"))
  v_empty_single <- degenerate_make_violation(
    grid[bad_empty_group | bad_empty_ivl | bad_single, , drop = FALSE],
    "empty_or_single_valid"
  )

  # Rule 5: no unexplained NA or NaN (na_no_reason) on any remaining cell.
  already_flagged <- paste(
    c(v_untyped$input, v_all_na$input, v_all_zero$input, v_empty_single$input),
    c(v_untyped$param, v_all_na$param, v_all_zero$param, v_empty_single$param),
    sep = "::"
  )
  row_pair <- paste(grid$input, grid$param, sep = "::")
  bad_na_nan <- (grid$outcome == "na_no_reason") &
    !(row_pair %in% already_flagged)
  v_na_nan <- degenerate_make_violation(
    grid[bad_na_nan, , drop = FALSE],
    "no_unexplained_na_or_nan"
  )

  do.call(rbind, list(v_untyped, v_all_na, v_all_zero, v_empty_single, v_na_nan))
}

degenerate_gap_key <- function(entry) {
  paste(entry$input, entry$param, entry$rule, entry$outcome, sep = "::")
}

test_that("degenerate-input registry sweep upholds fail-loud and empty-after-cleaning contracts", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  inputs <- degenerate_sweep_inputs()
  param_sets <- degenerate_sweep_params()
  ptab <- pknca_parameter_table()

  grid <- degenerate_run_sweep(inputs = inputs, param_sets = param_sets)

  # Sanity checks on observation-count and total-dose values for all-NA input
  sub_na <- grid[grid$input == "all_na", , drop = FALSE]
  expect_equal(sub_na$value[sub_na$param == "count.conc"], 0)
  expect_equal(sub_na$value[sub_na$param == "count.conc.measured"], 0)
  expect_equal(sub_na$value[sub_na$param == "totdose"], 100)

  # Verify finite-end all-NA interval-AUC parameters return NA with a reason
  sub_na_fin <- grid[grid$input == "all_na_finite", , drop = FALSE]
  expect_equal(nrow(sub_na_fin), 13L)
  expect_true(all(sub_na_fin$outcome == "na_with_reason"))

  # Every known-gap entry must refer to a swept (input, param) pair and match
  # its own list name.
  gap_keys <- vapply(DEGENERATE_SWEEP_KNOWN_GAPS, degenerate_gap_key, character(1))
  expect_identical(unname(gap_keys), names(DEGENERATE_SWEEP_KNOWN_GAPS))
  gap_pairs <- paste(
    vapply(DEGENERATE_SWEEP_KNOWN_GAPS, FUN = "[[", FUN.VALUE = "", "input"),
    vapply(DEGENERATE_SWEEP_KNOWN_GAPS, FUN = "[[", FUN.VALUE = "", "param"),
    sep = "::"
  )
  swept_pairs <- paste(grid$input, grid$param, sep = "::")
  expect_true(all(gap_pairs %in% swept_pairs))

  violations <- degenerate_check_rules(grid = grid, ptab = ptab)

  unexpected <- violations[!(violations$key %in% names(DEGENERATE_SWEEP_KNOWN_GAPS)), , drop = FALSE]
  expect_equal(
    nrow(unexpected),
    0L,
    info = paste(
      sprintf(
        "%s (%s)",
        unexpected$key, unexpected$detail
      ),
      collapse = "\n"
    )
  )

  # Known gaps only shrink: fail if any listed entry passes or changes outcome.
  stale_gaps <- setdiff(names(DEGENERATE_SWEEP_KNOWN_GAPS), violations$key)
  expect_identical(
    stale_gaps,
    character(0),
    info = paste(
      "Remove or update entries in DEGENERATE_SWEEP_KNOWN_GAPS:",
      paste(stale_gaps, collapse = ", ")
    )
  )
})

test_that("vectors emptied by cleaning do not trigger vacuous all()/any() in AUC, interpolation, or superposition", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  t_vec <- c(0, 1, 2, 4, 8)
  c_na <- rep(NA_real_, 5)
  c_zero <- rep(0, 5)

  # All-NA concentrations: interpolation returns NA, never 0
  expect_identical(
    suppressWarnings(interp.extrap.conc(conc = c_na, time = t_vec, time.out = c(0, 3, 10))),
    rep(NA_real_, 3)
  )
  expect_identical(
    suppressWarnings(interpolate.conc(conc = c_na, time = t_vec, time.out = 3)),
    NA_real_
  )
  iecd_na <- suppressWarnings(
    interp.extrap.conc.dose(conc = c_na, time = t_vec, time.dose = 0, time.out = c(0, 3))
  )
  expect_identical(as.numeric(iecd_na), rep(NA_real_, 2))

  # All-zero concentrations emptied by conc.blq = "drop": NA, never 0
  expect_identical(
    interp.extrap.conc(conc = c_zero, time = t_vec, time.out = c(0, 3, 10), conc.blq = "drop"),
    rep(NA_real_, 3)
  )
  expect_identical(
    interpolate.conc(conc = c_zero, time = t_vec, time.out = 3, conc.blq = "drop"),
    NA_real_
  )
  iecd_drop <- interp.extrap.conc.dose(
    conc = c_zero, time = t_vec, time.dose = 0, time.out = c(0, 3), conc.blq = "drop"
  )
  expect_identical(as.numeric(iecd_drop), rep(NA_real_, 2))

  auc_drop <- pk.calc.auc.last(conc = c_zero, time = t_vec, conc.blq = "drop")
  expect_identical(as.numeric(auc_drop), NA_real_)
  expect_identical(attr(auc_drop, "exclude"), "No data for AUC calculation")

  aucint_drop <- pk.calc.aucint.last(
    conc = c_zero, time = t_vec, start = 0, end = 8, conc.blq = "drop"
  )
  expect_identical(as.numeric(aucint_drop), NA_real_)
  expect_identical(attr(aucint_drop, "exclude"), "No data for AUC calculation")

  # All-zero concentrations kept (default): interpolation returns 0 and
  # superposition returns all-zero concentrations
  expect_identical(
    interp.extrap.conc(conc = c_zero, time = t_vec, time.out = c(0, 3, 10)),
    c(0, 0, 0)
  )
  expect_identical(
    interpolate.conc(conc = c_zero, time = t_vec, time.out = 3),
    0
  )
  sup_zero <- superposition(conc = c_zero, time = t_vec, tau = 12)
  expect_equal(nrow(sup_zero), 6L)
  expect_equal(sup_zero$conc, rep(0, nrow(sup_zero)))

  # All-NA concentrations in superposition: typed error, never all-zero output
  expect_error(
    suppressWarnings(superposition(conc = c_na, time = t_vec, tau = 12, check.blq = FALSE)),
    class = "pknca_error_superposition_no_data"
  )
  expect_error(
    suppressWarnings(superposition(conc = c_na, time = t_vec, tau = 12, check.blq = TRUE)),
    class = "pknca_error_superposition_no_data"
  )
  o_conc_na <- suppressWarnings(
    PKNCAconc(data.frame(subject = "1", time = t_vec, conc = c_na), conc ~ time | subject)
  )
  expect_error(
    suppressWarnings(superposition(o_conc_na, tau = 12, check.blq = FALSE)),
    class = "pknca_error_superposition_no_data"
  )

  # Through pk.nca(): all-zero profile emptied by conc.blq = "drop" returns NA
  # with an exclusion reason for AUC/AUMC and interval-AUC/AUMC parameters
  o_conc_z <- PKNCAconc(
    data.frame(subject = "1", time = t_vec, conc = c_zero),
    conc ~ time | subject
  )
  o_dose <- PKNCAdose(data.frame(subject = "1", time = 0, dose = 100), dose ~ time | subject)
  iv_drop <- data.frame(
    start = 0, end = 8,
    auclast = TRUE, aucall = TRUE, aumclast = TRUE,
    aucint.last = TRUE, aucint.all = TRUE, aumcint.last = TRUE
  )
  res_drop <- as.data.frame(
    suppressWarnings(
      pk.nca(
        PKNCAdata(
          o_conc_z, o_dose,
          intervals = iv_drop,
          options = list(progress = FALSE, conc.blq = "drop")
        )
      )
    )
  )
  expect_equal(nrow(res_drop), 6L)
  expect_true(all(is.na(res_drop$PPORRES)))
  expect_true(all(!is.na(res_drop$exclude) & nzchar(res_drop$exclude)))
})

test_that("degenerate_classify_error distinguishes diagnosed pknca_error_* chains from untyped errors", {
  err_simple <- simpleError("boom")
  err_diagnosed <- rlang::error_cnd(
    class = "pknca_error_secondary_needs_ref",
    message = "needs reference interval"
  )
  err_internal <- rlang::error_cnd(
    class = "pknca_error_internal_tlast",
    message = "internal state"
  )
  err_bug_wrapped <- rlang::error_cnd(
    class = "pknca_error_interval_calculation",
    message = "Please report a bug.\nError with interval: boom",
    parent = err_simple
  )
  err_ivl_diagnosed <- rlang::error_cnd(
    class = "pknca_error_interval_calculation",
    message = "Error with interval: needs reference interval",
    parent = err_diagnosed
  )
  err_purrr_typed <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    parent = err_ivl_diagnosed
  )
  err_purrr_untyped <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    parent = err_simple
  )
  err_purrr_bug <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1.",
    parent = err_bug_wrapped
  )
  err_purrr_bare <- rlang::error_cnd(
    class = "purrr_error_indexed",
    message = "In index: 1."
  )

  expect_identical(degenerate_classify_error(err_simple), "untyped_error")
  expect_identical(degenerate_classify_error(err_internal), "untyped_error")
  expect_identical(degenerate_classify_error(err_bug_wrapped), "untyped_error")
  expect_identical(degenerate_classify_error(err_purrr_untyped), "untyped_error")
  expect_identical(degenerate_classify_error(err_purrr_bug), "untyped_error")
  expect_identical(degenerate_classify_error(err_purrr_bare), "untyped_error")
  expect_identical(degenerate_classify_error(err_diagnosed), "typed_error")
  expect_identical(degenerate_classify_error(err_ivl_diagnosed), "typed_error")
  expect_identical(degenerate_classify_error(err_purrr_typed), "typed_error")
})

test_that("degenerate_classify_value treats NA and NaN alike while preserving Inf and numeric", {
  expect_identical(
    degenerate_classify_value(NA_real_, "Too few points"),
    "na_with_reason"
  )
  expect_identical(
    degenerate_classify_value(NaN, "Too few points"),
    "na_with_reason"
  )
  expect_identical(
    degenerate_classify_value(NA_real_, NA_character_),
    "na_no_reason"
  )
  expect_identical(
    degenerate_classify_value(NaN, NA_character_),
    "na_no_reason"
  )
  expect_identical(
    degenerate_classify_value(NA_real_, ""),
    "na_no_reason"
  )
  expect_identical(
    degenerate_classify_value(NaN, ""),
    "na_no_reason"
  )
  expect_identical(
    degenerate_classify_value(Inf, NA_character_),
    "inf"
  )
  expect_identical(
    degenerate_classify_value(-Inf, "reason"),
    "inf"
  )
  expect_identical(
    degenerate_classify_value(0, NA_character_),
    "numeric"
  )
  expect_identical(
    degenerate_classify_value(-2.5, NA_character_),
    "numeric"
  )
})

test_that("degenerate gap keys include outcome so a changed failure mode is flagged as stale", {
  entry <- list(
    input = "negative_conc",
    param = "mrt.last",
    rule = "no_unexplained_na_or_nan",
    outcome = "na_no_reason"
  )
  gap_key <- degenerate_gap_key(entry)
  expect_identical(
    gap_key,
    "negative_conc::mrt.last::no_unexplained_na_or_nan::na_no_reason"
  )

  same_input <- data.frame(
    input = "negative_conc",
    param = "mrt.last",
    outcome = "na_no_reason",
    value = NA_real_,
    exclude = NA_character_,
    error_class = "",
    error_msg = "",
    stringsAsFactors = FALSE
  )
  same_v <- degenerate_make_violation(same_input, "no_unexplained_na_or_nan")
  expect_identical(same_v$key, gap_key)
  expect_identical(setdiff(gap_key, same_v$key), character(0))

  empty_v <- degenerate_make_violation(
    same_input[0, , drop = FALSE],
    "no_unexplained_na_or_nan"
  )
  expect_equal(nrow(empty_v), 0L)
  expect_identical(empty_v$key, character(0))

  changed_input <- data.frame(
    input = "negative_conc",
    param = "mrt.last",
    outcome = "inf",
    value = Inf,
    exclude = NA_character_,
    error_class = "",
    error_msg = "",
    stringsAsFactors = FALSE
  )
  changed_v <- degenerate_make_violation(changed_input, "no_unexplained_na_or_nan")
  expect_identical(
    changed_v$key,
    "negative_conc::mrt.last::no_unexplained_na_or_nan::inf"
  )
  expect_identical(setdiff(gap_key, changed_v$key), gap_key)
  expect_identical(setdiff(changed_v$key, gap_key), changed_v$key)
})
