# Gate tests verifying that every registered parameter taking a dose (or
# excreted amount with dose) handles multiple doses within one interval without
# scalar-dose assumptions.

# Parameters whose calculation function is scalar by design and raises a typed
# pknca_error_* condition on a two-dose interval.  Each entry is a list with
# `reason` and `error_class`.  Empty because pk.calc.erint(ae, start, end)
# receives scalar `ae` (already summed per interval) and has no dose formal,
# and single-dose-by-design IV parameters (c0, ceoi, cl.iv.*, mrt.iv.all)
# return NA_real_ with an explicit exclude reason rather than aborting so other
# intervals of the same subject still calculate.
VECTOR_DOSE_SCALAR_EXCEPTIONS <- stats::setNames(list(), character(0))

# Known remaining gaps in the vector-dose gate.  Each entry is named by the
# parameter and is a list with `reason` and `error_class`, matching
# `VECTOR_DOSE_SCALAR_EXCEPTIONS`.  The gate fails if a listed gap passes or
# fails with a different error class, so this list only shrinks.
VECTOR_DOSE_KNOWN_GAPS <- stats::setNames(list(), character(0))

VECTOR_DOSE_EXPECTED_WARNINGS <- c(
  "pknca_warning_deprecated_parameter",
  "pknca_warning_deprecated_sparse_parameter",
  "pknca_warning_interval_nothing_calculated"
)

VECTOR_DOSE_BATCH_WARNINGS <- c(
  VECTOR_DOSE_EXPECTED_WARNINGS,
  "pknca_warning_interval_inconsistent_parameters"
)

vector_dose_resolve_fun <- function(fun_name) {
  ns <- asNamespace("PKNCA")
  if (exists(fun_name, envir = ns, mode = "function")) {
    get(fun_name, envir = ns, mode = "function")
  } else {
    get(fun_name, mode = "function")
  }
}

vector_dose_fun_formals <- function(spec, slot = "FUN") {
  fun_name <- spec[[slot]]
  if (is.character(fun_name) && length(fun_name) == 1L && !is.na(fun_name)) {
    names(formals(vector_dose_resolve_fun(fun_name)))
  } else {
    character(0)
  }
}

vector_dose_has_dose_formal <- function(spec) {
  fnames <- vector_dose_fun_formals(spec, slot = "FUN")
  any(c("dose", "dose1", "dose2") %in% fnames) ||
    ("ae" %in% fnames && "dose" %in% fnames)
}

vector_dose_has_sparse_dose_formal <- function(spec) {
  if (!is.na(spec$FUN)) {
    return(FALSE)
  }
  fnames <- vector_dose_fun_formals(spec, slot = "FUN_sparse")
  any(c("dose", "dose1", "dose2") %in% fnames) ||
    ("ae" %in% fnames && "dose" %in% fnames)
}

vector_dose_has_ae_only_formal <- function(spec) {
  fnames <- vector_dose_fun_formals(spec, slot = "FUN")
  ("ae" %in% fnames) && !any(c("dose", "dose1", "dose2") %in% fnames)
}

vector_dose_enumerate_params <- function(all_cols = get.interval.cols()) {
  keep <- vapply(all_cols, FUN = vector_dose_has_dose_formal, FUN.VALUE = logical(1))
  names(all_cols)[keep]
}

vector_dose_enumerate_sparse_params <- function(all_cols = get.interval.cols()) {
  keep <- vapply(
    all_cols,
    FUN = vector_dose_has_sparse_dose_formal,
    FUN.VALUE = logical(1)
  )
  names(all_cols)[keep]
}

vector_dose_enumerate_ae_only_params <- function(all_cols = get.interval.cols()) {
  keep <- vapply(
    all_cols,
    FUN = vector_dose_has_ae_only_formal,
    FUN.VALUE = logical(1)
  )
  names(all_cols)[keep]
}

vector_dose_muffle_warning <- function(w) {
  if (inherits(w, VECTOR_DOSE_EXPECTED_WARNINGS)) {
    invokeRestart("muffleWarning")
  }
}

vector_dose_muffle_batch_warning <- function(w) {
  if (inherits(w, VECTOR_DOSE_BATCH_WARNINGS)) {
    invokeRestart("muffleWarning")
  }
}

vector_dose_muffle_message <- function(m) {
  invokeRestart("muffleMessage")
}

vector_dose_capture_error <- function(e) {
  list(ok = FALSE, error = e)
}

vector_dose_fixtures <- function() {
  # Plasma profile with Tmax at 12.5 h (after the second dose at 12 h) and
  # positive concentrations throughout so every concentration, AUC, AUMC, and
  # half-life parameter is finite on both the two-dose and single-dose runs.
  d_plasma <- data.frame(
    ID = 1,
    time = c(0, 0.5, 1, 2, 4, 8, 12, 12.5, 13, 16, 20, 24),
    conc = c(1, 10, 8, 6, 4, 2, 1, 11, 9, 5, 2.5, 1.25)
  )
  d_dose_two <- data.frame(ID = 1, time = c(0, 12), dose = c(50, 50))
  d_dose_one <- data.frame(ID = 1, time = 0, dose = 100)

  o_conc_plasma <- PKNCAconc(d_plasma, conc ~ time | ID)
  o_dose_ev_two <- PKNCAdose(d_dose_two, dose ~ time | ID)
  o_dose_ev_one <- PKNCAdose(d_dose_one, dose ~ time | ID)
  o_dose_iv_inf_two <- PKNCAdose(
    d_dose_two, dose ~ time | ID,
    route = "intravascular", duration = 1
  )
  o_dose_iv_inf_one <- PKNCAdose(
    d_dose_one, dose ~ time | ID,
    route = "intravascular", duration = 1
  )
  o_dose_iv_bolus_two <- PKNCAdose(
    d_dose_two, dose ~ time | ID,
    route = "intravascular", duration = 0
  )
  o_dose_iv_bolus_one <- PKNCAdose(
    d_dose_one, dose ~ time | ID,
    route = "intravascular", duration = 0
  )

  # Urine fixture: ae = 2 * 100 + 1 * 150 = 350 over [0, 24]
  d_urine <- data.frame(
    ID = 1,
    time = c(0, 12),
    conc = c(2, 1),
    vol = c(100, 150),
    dur = c(12, 12)
  )
  o_conc_urine <- PKNCAconc(
    d_urine, conc ~ time | ID,
    volume = "vol", duration = "dur"
  )

  # Bioavailability fixture: asymmetric two-dose reference (20 + 30 = 50) and
  # two-dose target (50 + 50 = 100) so dose totals do not cancel.
  d_bio_conc <- rbind(
    data.frame(
      ID = 1,
      trt = "IV",
      time = d_plasma$time,
      conc = c(20, 16, 12, 8, 4, 2, 1, 18, 14, 6, 3, 1.5)
    ),
    data.frame(
      ID = 1,
      trt = "PO",
      time = d_plasma$time,
      conc = d_plasma$conc
    )
  )
  d_bio_dose_two <- rbind(
    data.frame(
      ID = 1, trt = "IV", time = c(0, 12), dose = c(20, 30),
      route = "intravascular"
    ),
    data.frame(
      ID = 1, trt = "PO", time = c(0, 12), dose = c(50, 50),
      route = "extravascular"
    )
  )
  d_bio_dose_one <- rbind(
    data.frame(
      ID = 1, trt = "IV", time = 0, dose = 50,
      route = "intravascular"
    ),
    data.frame(
      ID = 1, trt = "PO", time = 0, dose = 100,
      route = "extravascular"
    )
  )
  o_conc_bio <- PKNCAconc(d_bio_conc, conc ~ time | trt + ID)
  o_dose_bio_two <- PKNCAdose(
    d_bio_dose_two, dose ~ time | trt + ID,
    route = "route"
  )
  o_dose_bio_one <- PKNCAdose(
    d_bio_dose_one, dose ~ time | trt + ID,
    route = "route"
  )

  # Renal clearance fixture: plasma reference + urine target, both with two doses
  d_renal_conc <- rbind(
    data.frame(
      ID = 1,
      matrix = "plasma",
      time = d_plasma$time,
      conc = d_plasma$conc,
      vol = NA_real_,
      dur = 0
    ),
    data.frame(
      ID = 1,
      matrix = "urine",
      time = d_urine$time,
      conc = d_urine$conc,
      vol = d_urine$vol,
      dur = d_urine$dur
    )
  )
  d_renal_dose_two <- rbind(
    data.frame(ID = 1, matrix = "plasma", time = c(0, 12), dose = c(50, 50)),
    data.frame(ID = 1, matrix = "urine", time = c(0, 12), dose = c(50, 50))
  )
  d_renal_dose_one <- rbind(
    data.frame(ID = 1, matrix = "plasma", time = 0, dose = 100),
    data.frame(ID = 1, matrix = "urine", time = 0, dose = 100)
  )
  o_conc_renal <- PKNCAconc(
    d_renal_conc, conc ~ time | matrix + ID,
    volume = "vol", duration = "dur"
  )
  o_dose_renal_two <- PKNCAdose(d_renal_dose_two, dose ~ time | matrix + ID)
  o_dose_renal_one <- PKNCAdose(d_renal_dose_one, dose ~ time | matrix + ID)

  # Sparse fixture: three subjects with two doses each (50 + 50 vs 100)
  d_sparse <- data.frame(
    ID = rep(1:3, each = 5L),
    time = rep(c(0, 2, 8, 14, 24), 3L),
    conc = c(0, 8, 2, 9, 1.5, 0, 10, 3, 8, 1.2, 0, 9, 2.5, 8.5, 1.4)
  )
  d_sparse_dose_two <- data.frame(
    ID = rep(1:3, each = 2L),
    time = rep(c(0, 12), 3L),
    dose = rep(c(50, 50), 3L)
  )
  d_sparse_dose_one <- data.frame(ID = 1:3, time = 0, dose = 100)
  o_conc_sparse <- PKNCAconc(d_sparse, conc ~ time | ID, sparse = TRUE)
  o_dose_sparse_two <- PKNCAdose(d_sparse_dose_two, dose ~ time | ID)
  o_dose_sparse_one <- PKNCAdose(d_sparse_dose_one, dose ~ time | ID)

  list(
    ev = list(conc = o_conc_plasma, dose_two = o_dose_ev_two, dose_one = o_dose_ev_one),
    iv_inf = list(conc = o_conc_plasma, dose_two = o_dose_iv_inf_two, dose_one = o_dose_iv_inf_one),
    iv_bolus = list(conc = o_conc_plasma, dose_two = o_dose_iv_bolus_two, dose_one = o_dose_iv_bolus_one),
    urine = list(conc = o_conc_urine, dose_two = o_dose_ev_two, dose_one = o_dose_ev_one),
    bioavail = list(conc = o_conc_bio, dose_two = o_dose_bio_two, dose_one = o_dose_bio_one),
    renal = list(conc = o_conc_renal, dose_two = o_dose_renal_two, dose_one = o_dose_renal_one),
    sparse = list(conc = o_conc_sparse, dose_two = o_dose_sparse_two, dose_one = o_dose_sparse_one)
  )
}

vector_dose_select_fixture <- function(param, fixtures, route_iv = NULL) {
  param_routes <- PKNCA:::parameter_classification()$route[[param]]
  if ("extravascular" %in% param_routes) {
    return(list(name = "ev", fixture = fixtures$ev))
  }
  use_bolus <- identical(route_iv, "bolus") ||
    (is.null(route_iv) &&
      !("iv_infusion" %in% param_routes) &&
      ("iv_bolus" %in% param_routes))
  if (use_bolus) {
    list(name = "iv_bolus", fixture = fixtures$iv_bolus)
  } else {
    list(name = "iv_inf", fixture = fixtures$iv_inf)
  }
}

vector_dose_param_fixture <- function(param, spec, fixtures, route_iv = NULL) {
  fnames <- vector_dose_fun_formals(spec, slot = "FUN")
  is_sec <- PKNCA:::parameter_spec_is_secondary(spec)
  if (is_sec && ("ae" %in% fnames)) {
    "renal"
  } else if (is_sec) {
    "bioavail"
  } else if ("ae" %in% fnames) {
    "urine"
  } else {
    vector_dose_select_fixture(
      param = param,
      fixtures = fixtures,
      route_iv = route_iv
    )$name
  }
}

vector_dose_run_fixture_batch <- function(
  fx_name,
  params,
  fixtures,
  two_doses = TRUE,
  tau = NULL
) {
  dose_slot <- if (two_doses) "dose_two" else "dose_one"
  fx <- fixtures[[fx_name]]
  withCallingHandlers(
    tryCatch(
      {
        if (identical(fx_name, "renal")) {
          iv <- data.frame(
            matrix = c("plasma", "urine"),
            start = 0,
            end = 24,
            stringsAsFactors = FALSE
          )
          for (p in params) {
            iv[[p]] <- c(FALSE, TRUE)
          }
          o_data <- PKNCAdata(
            fx$conc, fx[[dose_slot]],
            intervals = iv,
            group_ref = data.frame(matrix = "plasma"),
            options = list(progress = FALSE)
          )
        } else if (identical(fx_name, "bioavail")) {
          iv <- data.frame(
            trt = c("IV", "PO"),
            start = 0,
            end = 24,
            stringsAsFactors = FALSE
          )
          for (p in params) {
            iv[[p]] <- c(FALSE, TRUE)
          }
          o_data <- PKNCAdata(
            fx$conc, fx[[dose_slot]],
            intervals = iv,
            group_ref = data.frame(trt = "IV"),
            options = list(progress = FALSE)
          )
        } else {
          iv <- data.frame(start = 0, end = 24)
          if (!is.null(tau)) {
            iv$tau <- tau
          }
          for (p in params) {
            iv[[p]] <- TRUE
          }
          o_data <- PKNCAdata(
            fx$conc, fx[[dose_slot]],
            intervals = iv,
            options = list(progress = FALSE)
          )
        }
        list(ok = TRUE, df = as.data.frame(pk.nca(o_data)), fixture = fx_name)
      },
      error = vector_dose_capture_error
    ),
    warning = vector_dose_muffle_batch_warning,
    message = vector_dose_muffle_message
  )
}

# Request all parameters sharing a fixture in one pk.nca() call, falling back
# to one call per parameter when a fixture batch errors.
vector_dose_run_batch <- function(
  params,
  all_cols,
  fixtures,
  two_doses = TRUE,
  route_iv = NULL,
  tau = NULL
) {
  out <- stats::setNames(vector("list", length(params)), params)
  if (length(params) == 0L) {
    return(out)
  }
  fx_names <- character(length(params))
  for (i in seq_along(params)) {
    p <- params[i]
    fx_names[i] <- vector_dose_param_fixture(
      param = p,
      spec = all_cols[[p]],
      fixtures = fixtures,
      route_iv = route_iv
    )
  }
  for (fx_name in unique(fx_names)) {
    group_params <- params[fx_names == fx_name]
    batch_res <- if (length(group_params) > 1L) {
      vector_dose_run_fixture_batch(
        fx_name = fx_name,
        params = group_params,
        fixtures = fixtures,
        two_doses = two_doses,
        tau = tau
      )
    } else {
      NULL
    }
    if (!is.null(batch_res) && isTRUE(batch_res$ok)) {
      df <- batch_res$df
      for (p in group_params) {
        sub <- if (identical(fx_name, "renal")) {
          df[df$matrix == "urine" & df$PPTESTCD == p, , drop = FALSE]
        } else if (identical(fx_name, "bioavail")) {
          df[df$trt == "PO" & df$PPTESTCD == p, , drop = FALSE]
        } else {
          df[df$PPTESTCD == p, , drop = FALSE]
        }
        out[[p]] <- list(ok = TRUE, df = df, row = sub, fixture = fx_name)
      }
    } else {
      for (p in group_params) {
        out[[p]] <- vector_dose_run_single_param(
          param = p,
          spec = all_cols[[p]],
          fixtures = fixtures,
          two_doses = two_doses,
          route_iv = route_iv,
          tau = tau
        )
      }
    }
  }
  out
}

vector_dose_run_single_param <- function(
  param,
  spec,
  fixtures,
  two_doses = TRUE,
  route_iv = NULL,
  tau = NULL
) {
  fnames <- vector_dose_fun_formals(spec, slot = "FUN")
  is_sec <- PKNCA:::parameter_spec_is_secondary(spec)
  dose_slot <- if (two_doses) "dose_two" else "dose_one"

  withCallingHandlers(
    tryCatch(
      {
        fx_name <- NULL
        if (is_sec && ("ae" %in% fnames)) {
          fx_name <- "renal"
          fx <- fixtures$renal
          iv <- data.frame(
            matrix = c("plasma", "urine"),
            start = 0,
            end = 24,
            stringsAsFactors = FALSE
          )
          iv[[param]] <- c(FALSE, TRUE)
          o_data <- PKNCAdata(
            fx$conc, fx[[dose_slot]],
            intervals = iv,
            group_ref = data.frame(matrix = "plasma"),
            options = list(progress = FALSE)
          )
          df <- as.data.frame(pk.nca(o_data))
          sub <- df[df$matrix == "urine" & df$PPTESTCD == param, , drop = FALSE]
        } else if (is_sec) {
          fx_name <- "bioavail"
          fx <- fixtures$bioavail
          iv <- data.frame(
            trt = c("IV", "PO"),
            start = 0,
            end = 24,
            stringsAsFactors = FALSE
          )
          iv[[param]] <- c(FALSE, TRUE)
          o_data <- PKNCAdata(
            fx$conc, fx[[dose_slot]],
            intervals = iv,
            group_ref = data.frame(trt = "IV"),
            options = list(progress = FALSE)
          )
          df <- as.data.frame(pk.nca(o_data))
          sub <- df[df$trt == "PO" & df$PPTESTCD == param, , drop = FALSE]
        } else if ("ae" %in% fnames) {
          fx_name <- "urine"
          fx <- fixtures$urine
          iv <- data.frame(start = 0, end = 24)
          iv[[param]] <- TRUE
          o_data <- PKNCAdata(
            fx$conc, fx[[dose_slot]],
            intervals = iv,
            options = list(progress = FALSE)
          )
          df <- as.data.frame(pk.nca(o_data))
          sub <- df[df$PPTESTCD == param, , drop = FALSE]
        } else {
          fx_choice <- vector_dose_select_fixture(
            param = param,
            fixtures = fixtures,
            route_iv = route_iv
          )
          fx_name <- fx_choice$name
          fx <- fx_choice$fixture
          iv <- data.frame(start = 0, end = 24)
          if (!is.null(tau)) {
            iv$tau <- tau
          }
          iv[[param]] <- TRUE
          o_data <- PKNCAdata(
            fx$conc, fx[[dose_slot]],
            intervals = iv,
            options = list(progress = FALSE)
          )
          df <- as.data.frame(pk.nca(o_data))
          sub <- df[df$PPTESTCD == param, , drop = FALSE]
        }
        list(ok = TRUE, df = df, row = sub, fixture = fx_name)
      },
      error = vector_dose_capture_error
    ),
    warning = vector_dose_muffle_warning,
    message = vector_dose_muffle_message
  )
}

vector_dose_validate_error_entries <- function(entries, enumerated) {
  entry_names <- as.character(names(entries))
  expect_identical(setdiff(entry_names, enumerated), character(0))
  for (p in entry_names) {
    entry <- entries[[p]]
    expect_true(
      is.character(entry$reason) && length(entry$reason) == 1L && nzchar(entry$reason),
      info = p
    )
    expect_true(
      is.character(entry$error_class) && length(entry$error_class) == 1L && nzchar(entry$error_class),
      info = p
    )
  }
}

vector_dose_matches_known_gap <- function(param, err, known_gaps) {
  (param %in% names(known_gaps)) &&
    condition_has_class(err, known_gaps[[param]]$error_class)
}

vector_dose_check_exception_list <- function(exceptions, enumerated, fixtures, all_cols = get.interval.cols()) {
  vector_dose_validate_error_entries(exceptions, enumerated)
  exc_names <- as.character(names(exceptions))
  for (p in exc_names) {
    entry <- exceptions[[p]]
    res <- vector_dose_run_single_param(
      param = p,
      spec = all_cols[[p]],
      fixtures = fixtures,
      two_doses = TRUE
    )
    expect_false(isTRUE(res$ok), info = p)
    expect_true(
      condition_has_class(res$error, entry$error_class),
      info = sprintf(
        "%s: expected error class %s, got %s",
        p,
        entry$error_class,
        paste(class(res$error), collapse = "|")
      )
    )
  }
}

vector_dose_param_val <- function(df, testcd, filter_col = NULL, filter_val = NULL) {
  mask <- df$PPTESTCD == testcd
  if (!is.null(filter_col)) {
    mask <- mask & (df[[filter_col]] == filter_val)
  }
  vals <- df$PPORRES[mask]
  expect_length(vals, 1L)
  expect_true(is.finite(vals[1]), info = testcd)
  vals[1]
}

vector_dose_check_value_oracle <- function(
  param,
  spec,
  res2,
  val1,
  fixtures,
  c0_dependents,
  res2_tau = NULL,
  res1_tau = NULL
) {
  val2 <- res2$row$PPORRES[1]
  excl2 <- res2$row$exclude[1]

  if (PKNCA:::is_dose_normalized(spec)) {
    base_param <- spec$formalsmap$parameter
    base_val2 <- vector_dose_param_val(res2$df, base_param)
    expect_true(is.na(excl2), info = param)
    expect_equal(val2, base_val2 / 100, tolerance = 1e-10, info = param)
    expect_equal(val2, val1, tolerance = 1e-10, info = param)
  } else if (identical(spec$FUN, "pk.calc.fe")) {
    ae_val2 <- vector_dose_param_val(res2$df, "ae")
    expect_true(is.na(excl2), info = param)
    expect_equal(val2, ae_val2 / 100, tolerance = 1e-10, info = param)
    expect_equal(val2, 3.5, tolerance = 1e-10, info = param)
    expect_equal(val2, val1, tolerance = 1e-10, info = param)
  } else if (identical(spec$FUN, "pk.calc.totdose")) {
    expect_equal(val2, 100, info = param)
    expect_equal(val2, val1, info = param)
    expect_true(is.na(excl2), info = param)
  } else if (identical(spec$FUN, "pk.calc.cl")) {
    if (param %in% c0_dependents) {
      expect_identical(val2, NA_real_, info = param)
      expect_identical(
        excl2,
        "More than one dose in the interval (use one interval per dose); c0 is not calculated",
        info = param
      )
    } else {
      auc_val2 <- vector_dose_param_val(res2$df, spec$formalsmap$auc)
      expect_true(is.na(excl2), info = param)
      expect_equal(val2, 100 / auc_val2, tolerance = 1e-10, info = param)
      expect_equal(val2, val1, tolerance = 1e-10, info = param)
    }
  } else if (identical(spec$FUN, "pk.calc.f")) {
    auc_ref_name <- spec$formalsmap$auc1$param
    auc_tgt_name <- spec$formalsmap$auc2
    auc_ref <- vector_dose_param_val(res2$df, auc_ref_name, "trt", "IV")
    auc_tgt <- vector_dose_param_val(res2$df, auc_tgt_name, "trt", "PO")
    expect_true(is.na(excl2), info = param)
    expect_equal(val2, (auc_tgt / 100) / (auc_ref / 50), tolerance = 1e-10, info = param)
    expect_equal(val2, val1, tolerance = 1e-10, info = param)
  } else if (identical(spec$FUN, "pk.calc.mrt.iv")) {
    if (param %in% c0_dependents) {
      expect_identical(val2, NA_real_, info = param)
      expect_identical(
        excl2,
        "More than one dose in the interval (use one interval per dose); c0 is not calculated",
        info = param
      )
    } else {
      # Two doses of 50 at t = 0 and t = 12 have dose-weighted MIT = 6 h for
      # boluses (duration 0) and 6.5 h for 1-h infusions (both 6 h greater
      # than the single-dose MIT).
      expected_mit <- if (identical(res2$fixture, "iv_bolus")) 6 else 6.5
      auc_val2 <- vector_dose_param_val(res2$df, spec$formalsmap$auc)
      aumc_val2 <- vector_dose_param_val(res2$df, spec$formalsmap$aumc)
      expect_true(is.na(excl2), info = param)
      expect_equal(
        val2,
        aumc_val2 / auc_val2 - expected_mit,
        tolerance = 1e-10,
        info = param
      )
      expect_equal(val2, val1 - 6, tolerance = 1e-10, info = param)
    }
  } else if (identical(spec$FUN, "pk.calc.mrt.md.iv")) {
    # Doses at 0 and 12 give tau = 12, so [0, 24] spans two dosing intervals.
    expect_identical(val2, NA_real_, info = param)
    expect_identical(
      excl2,
      "The interval is not one dosing interval (end - start must equal tau)",
      info = param
    )
    # With tau = 24 specified explicitly, both doses fall within one interval
    # and contribute a dose-weighted MIT of 6.5 h.
    if (is.null(res2_tau)) {
      res2_tau <- vector_dose_run_single_param(
        param = param, spec = spec, fixtures = fixtures,
        two_doses = TRUE, tau = 24
      )
    }
    if (is.null(res1_tau)) {
      res1_tau <- vector_dose_run_single_param(
        param = param, spec = spec, fixtures = fixtures,
        two_doses = FALSE, tau = 24
      )
    }
    expect_true(isTRUE(res2_tau$ok), info = param)
    expect_equal(nrow(res2_tau$row), 1L, info = param)
    v2_tau <- res2_tau$row$PPORRES[1]
    v1_tau <- res1_tau$row$PPORRES[1]
    auctau <- vector_dose_param_val(res2_tau$df, spec$formalsmap$auctau)
    aumctau <- vector_dose_param_val(res2_tau$df, spec$formalsmap$aumctau)
    aucinf <- vector_dose_param_val(res2_tau$df, spec$formalsmap$aucinf)
    expect_true(is.na(res2_tau$row$exclude[1]), info = param)
    expect_equal(
      v2_tau,
      aumctau / auctau + 24 * (aucinf - auctau) / auctau - 6.5,
      tolerance = 1e-10,
      info = param
    )
    expect_equal(v2_tau, v1_tau - 6, tolerance = 1e-10, info = param)
  } else {
    fail(sprintf("no value oracle for FUN %s", spec$FUN))
  }
}

vector_dose_bad_scalar_fn <- function(cmax, dose) {
  cmax / dose
}

vector_dose_scalar_abort_fn <- function(cmax, dose) {
  if (length(dose) != 1L) {
    rlang::abort(
      "Scalar dose only",
      class = "pknca_error_test_scalar_dose_only"
    )
  }
  cmax / dose
}

vector_dose_unoracled_fn <- function(cmax, dose) {
  cmax / sum(dose)
}

vector_dose_bolus_fn <- function(cmax, dose) {
  cmax / sum(dose)
}

test_that("registry gate: every parameter with a dose formal returns one valid row on a two-dose interval", {
  local_pknca_options(.default = TRUE, progress = FALSE)

  all_cols <- get.interval.cols()
  params <- vector_dose_enumerate_params(all_cols)
  expect_gt(length(params), 0L)
  expect_true(all(c(
    "auclast.dn", "cmax.dn", "fe", "cl.last", "totdose",
    "f.last", "mrt.iv.last", "mrt.ivmd.inf.obs"
  ) %in% params))

  fixtures <- vector_dose_fixtures()

  # Every scalar-by-design exception must exist in the enumerated registry and
  # raise its declared typed error on two doses.
  vector_dose_check_exception_list(
    exceptions = VECTOR_DOSE_SCALAR_EXCEPTIONS,
    enumerated = params,
    fixtures = fixtures,
    all_cols = all_cols
  )

  # Known-gap entries must refer to enumerated parameters and declare both a
  # reason and an error class (matching the exception list).
  vector_dose_validate_error_entries(VECTOR_DOSE_KNOWN_GAPS, params)
  gap_names <- as.character(names(VECTOR_DOSE_KNOWN_GAPS))
  expect_identical(
    intersect(gap_names, as.character(names(VECTOR_DOSE_SCALAR_EXCEPTIONS))),
    character(0)
  )
  c0_dependents <- PKNCA:::parameter_deps_for_route("c0", route = "iv_infusion")

  active_params <- setdiff(params, as.character(names(VECTOR_DOSE_SCALAR_EXCEPTIONS)))
  triggered_gaps <- character(0)

  batch2 <- vector_dose_run_batch(
    params = active_params,
    all_cols = all_cols,
    fixtures = fixtures,
    two_doses = TRUE
  )
  finite_params <- character(0)
  mrt_md_params <- character(0)
  for (p in active_params) {
    res2 <- batch2[[p]]
    if (isTRUE(res2$ok) && nrow(res2$row) >= 1L && is.finite(res2$row$PPORRES[1])) {
      finite_params <- c(finite_params, p)
    }
    if (isTRUE(res2$ok) && identical(all_cols[[p]]$FUN, "pk.calc.mrt.md.iv")) {
      mrt_md_params <- c(mrt_md_params, p)
    }
  }
  batch1 <- vector_dose_run_batch(
    params = finite_params,
    all_cols = all_cols,
    fixtures = fixtures,
    two_doses = FALSE
  )
  batch2_tau <- vector_dose_run_batch(
    params = mrt_md_params,
    all_cols = all_cols,
    fixtures = fixtures,
    two_doses = TRUE,
    tau = 24
  )
  batch1_tau <- vector_dose_run_batch(
    params = mrt_md_params,
    all_cols = all_cols,
    fixtures = fixtures,
    two_doses = FALSE,
    tau = 24
  )

  for (p in active_params) {
    spec <- all_cols[[p]]
    res2 <- batch2[[p]]
    if (!isTRUE(res2$ok)) {
      if (vector_dose_matches_known_gap(p, res2$error, VECTOR_DOSE_KNOWN_GAPS)) {
        triggered_gaps <- c(triggered_gaps, p)
        next
      }
      if (p %in% gap_names) {
        fail(sprintf(
          "%s failed with unexpected error class: expected %s, got [%s] %s",
          p,
          VECTOR_DOSE_KNOWN_GAPS[[p]]$error_class,
          paste(class(res2$error), collapse = "|"),
          conditionMessage(res2$error)
        ))
      }
      fail(sprintf(
        "%s failed on two-dose interval: [%s] %s",
        p,
        paste(class(res2$error), collapse = "|"),
        conditionMessage(res2$error)
      ))
    }

    sub2 <- res2$row
    expect_equal(nrow(sub2), 1L, info = p)
    val2 <- sub2$PPORRES[1]
    excl2 <- sub2$exclude[1]
    valid_outcome <- (is.finite(val2) && is.na(excl2)) ||
      (is.na(val2) && !is.nan(val2) && !is.na(excl2) && nzchar(excl2))
    expect_true(valid_outcome, info = sprintf("%s: val=%s excl=%s", p, val2, excl2))

    # Single-dose-100 run of the same profile for finite parameters
    val1 <- NA_real_
    if (is.finite(val2)) {
      res1 <- batch1[[p]]
      expect_true(isTRUE(res1$ok), info = p)
      val1 <- res1$row$PPORRES[1]
    }

    vector_dose_check_value_oracle(
      param = p,
      spec = spec,
      res2 = res2,
      val1 = val1,
      fixtures = fixtures,
      c0_dependents = c0_dependents,
      res2_tau = if (p %in% mrt_md_params) batch2_tau[[p]] else NULL,
      res1_tau = if (p %in% mrt_md_params) batch1_tau[[p]] else NULL
    )
  }

  stale_gaps <- setdiff(gap_names, triggered_gaps)
  expect_identical(
    stale_gaps,
    character(0),
    info = paste(
      "Remove passing entries from VECTOR_DOSE_KNOWN_GAPS:",
      paste(stale_gaps, collapse = ", ")
    )
  )
})

test_that("sibling ae-based, sparse dose, and IV bolus multi-dose parameters return one valid row", {
  local_pknca_options(.default = TRUE, progress = FALSE)

  all_cols <- get.interval.cols()
  fixtures <- vector_dose_fixtures()

  # Candidate siblings with an `ae` formal (clr.* and erint)
  ae_only_params <- vector_dose_enumerate_ae_only_params(all_cols)
  expect_true(all(c("clr.last", "clr.inf.obs", "erint") %in% ae_only_params))

  ae_batch2 <- vector_dose_run_batch(
    params = ae_only_params,
    all_cols = all_cols,
    fixtures = fixtures,
    two_doses = TRUE
  )
  ae_batch1 <- vector_dose_run_batch(
    params = ae_only_params,
    all_cols = all_cols,
    fixtures = fixtures,
    two_doses = FALSE
  )
  for (p in ae_only_params) {
    spec <- all_cols[[p]]
    res2 <- ae_batch2[[p]]
    res1 <- ae_batch1[[p]]
    expect_true(isTRUE(res2$ok), info = p)
    expect_equal(nrow(res2$row), 1L, info = p)
    val2 <- res2$row$PPORRES[1]
    val1 <- res1$row$PPORRES[1]
    expect_true(is.na(res2$row$exclude[1]), info = p)
    expect_equal(val2, val1, tolerance = 1e-10, info = p)
    if (identical(spec$FUN, "pk.calc.clr")) {
      auc_ref <- vector_dose_param_val(
        res2$df, spec$formalsmap$auc$param, "matrix", "plasma"
      )
      expect_equal(val2, 350 / auc_ref, tolerance = 1e-10, info = p)
    } else if (identical(spec$FUN, "pk.calc.erint")) {
      expect_equal(val2, 350 / 24, tolerance = 1e-10, info = p)
    } else {
      fail(sprintf("no value oracle for FUN %s", spec$FUN))
    }
  }

  # Sparse-only parameter with a dose formal (cl.sparse.last)
  sparse_params <- vector_dose_enumerate_sparse_params(all_cols)
  expect_true("cl.sparse.last" %in% sparse_params)
  for (p in sparse_params) {
    spec <- all_cols[[p]]
    iv <- data.frame(start = 0, end = 24)
    iv[[p]] <- TRUE
    res2 <- without_sparse_deprecation(without_sparse_auc_method_note(
      as.data.frame(pk.nca(PKNCAdata(
        fixtures$sparse$conc, fixtures$sparse$dose_two,
        intervals = iv, options = list(progress = FALSE)
      )))
    ))
    res1 <- without_sparse_deprecation(without_sparse_auc_method_note(
      as.data.frame(pk.nca(PKNCAdata(
        fixtures$sparse$conc, fixtures$sparse$dose_one,
        intervals = iv, options = list(progress = FALSE)
      )))
    ))
    sub2 <- res2[res2$PPTESTCD == p, , drop = FALSE]
    sub1 <- res1[res1$PPTESTCD == p, , drop = FALSE]
    expect_equal(nrow(sub2), 1L, info = p)
    expect_true(is.na(sub2$exclude[1]), info = p)
    expect_equal(sub2$PPORRES[1], sub1$PPORRES[1], tolerance = 1e-10, info = p)
    if (identical(spec$FUN_sparse, "pk.calc.cl")) {
      auc_sp <- vector_dose_param_val(res2, spec$formalsmap_sparse$auc)
      expect_equal(sub2$PPORRES[1], 100 / auc_sp, tolerance = 1e-10, info = p)
    } else {
      fail(sprintf("no value oracle for FUN %s", spec$FUN_sparse))
    }
  }

  # IV bolus two-dose interval: cl.ivint.* matches single-dose total, while
  # mrt.iv.last uses the plain basis with MIT = (50 * 0 + 50 * 12) / 100 = 6.
  res_ivint2 <- vector_dose_run_single_param(
    param = "cl.ivint.last",
    spec = all_cols[["cl.ivint.last"]],
    fixtures = fixtures,
    two_doses = TRUE,
    route_iv = "bolus"
  )
  res_ivint1 <- vector_dose_run_single_param(
    param = "cl.ivint.last",
    spec = all_cols[["cl.ivint.last"]],
    fixtures = fixtures,
    two_doses = FALSE,
    route_iv = "bolus"
  )
  expect_true(isTRUE(res_ivint2$ok))
  expect_equal(nrow(res_ivint2$row), 1L)
  expect_equal(res_ivint2$row$PPORRES[1], res_ivint1$row$PPORRES[1], tolerance = 1e-10)
  expect_equal(
    res_ivint2$row$PPORRES[1],
    100 / vector_dose_param_val(res_ivint2$df, "aucivint.last"),
    tolerance = 1e-10
  )

  res_mrt_bolus2 <- vector_dose_run_single_param(
    param = "mrt.iv.last",
    spec = all_cols[["mrt.iv.last"]],
    fixtures = fixtures,
    two_doses = TRUE,
    route_iv = "bolus"
  )
  expect_true(isTRUE(res_mrt_bolus2$ok))
  expect_equal(nrow(res_mrt_bolus2$row), 1L)
  expect_equal(
    res_mrt_bolus2$row$PPORRES[1],
    vector_dose_param_val(res_mrt_bolus2$df, "aumclast") /
      vector_dose_param_val(res_mrt_bolus2$df, "auclast") - 6,
    tolerance = 1e-10
  )
})

test_that("vector-dose gate catches a newly registered scalar-dose parameter and validates exceptions", {
  local_interval_cols()
  local_pknca_options(.default = TRUE, progress = FALSE)

  assign("vector_dose_bad_scalar_fn", vector_dose_bad_scalar_fn, envir = globalenv())
  assign("vector_dose_scalar_abort_fn", vector_dose_scalar_abort_fn, envir = globalenv())
  assign("vector_dose_unoracled_fn", vector_dose_unoracled_fn, envir = globalenv())
  assign("vector_dose_bolus_fn", vector_dose_bolus_fn, envir = globalenv())
  withr::defer(rm(
    list = c(
      "vector_dose_bad_scalar_fn",
      "vector_dose_scalar_abort_fn",
      "vector_dose_unoracled_fn",
      "vector_dose_bolus_fn"
    ),
    envir = globalenv()
  ))

  add.interval.col(
    "test.scalar.dn",
    FUN = "vector_dose_bad_scalar_fn",
    values = c(FALSE, TRUE),
    unit_type = "conc_dose",
    pretty_name = "Test scalar dose param",
    desc = "Test parameter with a scalar-dose bug",
    depends = "cmax"
  )
  add.interval.col(
    "test.scalar.abort",
    FUN = "vector_dose_scalar_abort_fn",
    values = c(FALSE, TRUE),
    unit_type = "conc_dose",
    pretty_name = "Test scalar abort param",
    desc = "Test param rejecting multiple doses",
    depends = "cmax"
  )
  add.interval.col(
    "test.active.dn",
    FUN = "vector_dose_unoracled_fn",
    values = c(FALSE, TRUE),
    unit_type = "conc_dosenorm",
    pretty_name = "Test unoracled dose param",
    desc = "Test param without a value oracle",
    depends = "cmax"
  )
  add.interval.col(
    "test.bolus.dn",
    FUN = "vector_dose_bolus_fn",
    values = c(FALSE, TRUE),
    unit_type = "conc_dosenorm",
    pretty_name = "Test bolus dose param",
    desc = "Test bolus param without iv in name",
    depends = "cmax",
    selection = list(route = "iv_bolus")
  )

  all_cols <- get.interval.cols()
  enumerated <- vector_dose_enumerate_params(all_cols)
  expect_true(all(c(
    "test.scalar.dn", "test.scalar.abort", "test.active.dn", "test.bolus.dn"
  ) %in% enumerated))

  fixtures <- vector_dose_fixtures()

  # Fixture selection follows registry routes, not parameter names: a name
  # containing "iv" ("test.active.dn") stays on the extravascular fixture while
  # a bolus-only parameter without "iv" ("test.bolus.dn") selects iv_bolus.
  expect_identical(vector_dose_select_fixture("test.active.dn", fixtures)$name, "ev")
  expect_identical(vector_dose_select_fixture("test.bolus.dn", fixtures)$name, "iv_bolus")
  expect_identical(vector_dose_select_fixture("cl.ivint.last", fixtures)$name, "iv_bolus")
  expect_identical(vector_dose_select_fixture("mrt.iv.last", fixtures)$name, "iv_inf")

  # A scalar-dose bug passes on one dose (cmax / 100 = 0.11) and fails with
  # pknca_error_calc_result_shape on two doses.
  res_one <- vector_dose_run_single_param(
    param = "test.scalar.dn",
    spec = all_cols[["test.scalar.dn"]],
    fixtures = fixtures,
    two_doses = FALSE
  )
  expect_true(isTRUE(res_one$ok))
  expect_equal(res_one$row$PPORRES[1], 0.11)

  res_two <- vector_dose_run_single_param(
    param = "test.scalar.dn",
    spec = all_cols[["test.scalar.dn"]],
    fixtures = fixtures,
    two_doses = TRUE
  )
  expect_false(isTRUE(res_two$ok))
  expect_true(condition_has_class(res_two$error, "pknca_error_calc_result_shape"))

  # Known-gap matching requires both the parameter and the declared error class.
  test_gaps_match <- list(
    test.scalar.dn = list(
      reason = "Synthetic gap with matching error class",
      error_class = "pknca_error_calc_result_shape"
    )
  )
  test_gaps_wrong_class <- list(
    test.scalar.dn = list(
      reason = "Synthetic gap with wrong error class",
      error_class = "pknca_error_other"
    )
  )
  vector_dose_validate_error_entries(test_gaps_match, enumerated)
  expect_true(vector_dose_matches_known_gap("test.scalar.dn", res_two$error, test_gaps_match))
  expect_false(vector_dose_matches_known_gap("test.scalar.dn", res_two$error, test_gaps_wrong_class))

  # A dose-taking function that returns one finite row but has no value oracle
  # fails the gate with the missing-oracle message.
  res_unoracled2 <- vector_dose_run_single_param(
    param = "test.active.dn",
    spec = all_cols[["test.active.dn"]],
    fixtures = fixtures,
    two_doses = TRUE
  )
  res_unoracled1 <- vector_dose_run_single_param(
    param = "test.active.dn",
    spec = all_cols[["test.active.dn"]],
    fixtures = fixtures,
    two_doses = FALSE
  )
  expect_true(isTRUE(res_unoracled2$ok))
  expect_equal(res_unoracled2$row$PPORRES[1], 0.11)
  expect_failure(
    vector_dose_check_value_oracle(
      param = "test.active.dn",
      spec = all_cols[["test.active.dn"]],
      res2 = res_unoracled2,
      val1 = res_unoracled1$row$PPORRES[1],
      fixtures = fixtures,
      c0_dependents = PKNCA:::parameter_deps_for_route("c0", route = "iv_infusion")
    ),
    message = "no value oracle for FUN vector_dose_unoracled_fn"
  )

  # A declared scalar-by-design exception is verified to raise its typed error.
  test_exceptions <- list(
    test.scalar.abort = list(
      reason = "Scalar dose only by design in synthetic test parameter",
      error_class = "pknca_error_test_scalar_dose_only"
    )
  )
  vector_dose_check_exception_list(
    exceptions = test_exceptions,
    enumerated = enumerated,
    fixtures = fixtures,
    all_cols = all_cols
  )
})
