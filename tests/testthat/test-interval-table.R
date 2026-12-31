# Helper:  the parameters an interval specification asks for, per row
params_of <- function(x, row = 1) {
  cols <- intersect(names(x), names(get.interval.cols()))
  sort(cols[unlist(x[row, cols]) %in% TRUE])
}

# ... and across every row
params_of_all <- function(x) {
  cols <- intersect(names(x), names(get.interval.cols()))
  sort(cols[vapply(cols, function(n) any(x[[n]] %in% TRUE), TRUE)])
}

# Golden contexts ---------------------------------------------------------
#
# The exact parameter set for each common context.  Changing one of these
# changes what a default analysis reports, so it is deliberate.

test_that("single dose, extravascular", {
  ret <- pknca_interval_table(0, 24, dosing = "single", route = "extravascular")
  expect_equal(nrow(ret), 1L)
  expect_equal(
    params_of(ret),
    sort(c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs", "cmax", "tmax",
           "count.conc", "half.life"))
  )
  expect_equal(ret$impute, "start_predose_conc0")
})

test_that("single dose, IV bolus, uses the C0-back-extrapolated family and splits c0 out of the imputation", {
  ret <- pknca_interval_table(0, 24, dosing = "single", route = "iv_bolus")
  expect_equal(nrow(ret), 2L)
  # IV bolus uses the C0-back-extrapolated AUC and clearance family; c0 is
  # calculated from the unimputed data on its own row
  expect_equal(params_of(ret, 1), "c0")
  expect_equal(
    params_of(ret, 2),
    sort(c("aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs",
           "cl.iv.inf.obs", "cmax", "tmax", "count.conc", "half.life"))
  )
  expect_equal(ret$impute, c(NA_character_, "start_predose_conc0"))
})

test_that("single dose, IV infusion, adds ceoi and no c0", {
  ret <- pknca_interval_table(0, 24, dosing = "single", route = "iv_infusion")
  expect_equal(nrow(ret), 1L)
  expect_true("ceoi" %in% params_of(ret))
  expect_false("c0" %in% params_of(ret))
})

test_that("a continuous infusion has no end of infusion concentration", {
  ret <-
    pknca_interval_table(0, 24, dosing = "single", route = "iv_continuous_infusion")
  expect_false("ceoi" %in% params_of(ret))
})

test_that("steady state uses the interval AUCs and their clearance", {
  ret <-
    pknca_interval_table(144, 168, dosing = "steady_state", route = "extravascular")
  expect_equal(
    params_of(ret),
    sort(c("aucint.inf.obs", "cl.int.inf.obs", "cmax", "tmax",
           "ctrough", "count.conc", "half.life"))
  )
  # Not the single-dose AUCs, which would need data past the last dose
  expect_false(any(c("auclast", "aucinf.obs", "cl.inf.obs") %in% params_of(ret)))
  expect_equal(ret$impute, "start_predose")
})

test_that("multiple dosing before steady state reports no clearance", {
  # Before steady state, the dose over the AUC of one dosing interval is larger
  # than the clearance, so the interval clearances are steady-state only
  repeated <- sort(c("aucint.inf.obs", "cmax", "tmax", "ctrough",
                     "count.conc", "half.life"))
  expect_equal(
    params_of(pknca_interval_table(0, 24, dosing = "multiple", route = "extravascular")),
    repeated
  )
  expect_equal(
    params_of(pknca_interval_table(0, 24, dosing = "steady_state", route = "extravascular")),
    sort(c(repeated, "cl.int.inf.obs"))
  )
  repeated_iv <- sort(c("aucivint.inf.obs", "cmax", "tmax", "ctrough",
                        "count.conc", "half.life"))
  ret_multiple <- pknca_interval_table(0, 24, dosing = "multiple", route = "iv_bolus")
  expect_equal(nrow(ret_multiple), 2L)
  expect_equal(params_of(ret_multiple, 1), "c0")
  expect_equal(params_of(ret_multiple, 2), repeated_iv)
  expect_equal(ret_multiple$impute, c(NA_character_, "start_cmin"))
  ret_ss <- pknca_interval_table(0, 24, dosing = "steady_state", route = "iv_bolus")
  expect_equal(nrow(ret_ss), 2L)
  expect_equal(params_of(ret_ss, 1), "c0")
  expect_equal(params_of(ret_ss, 2), sort(c(repeated_iv, "cl.ivint.inf.obs")))
  expect_equal(ret_ss$impute, c(NA_character_, "start_predose"))
  # Every interval clearance, and what is calculated from one, follows the
  # same rule when all tiers are asked for
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  non_ss_dosings <- expect_registry_members(
    setdiff(pknca_dosing(), "steady_state"),
    required = c("single", "multiple")
  )
  for (route in routes) {
    for (dosing in non_ss_dosings) {
      expect_false(
        any(grepl("^(cl|vz|vss)\\.(int|ivint)\\.", params_of_all(
          pknca_interval_table(0, 24, dosing = dosing, route = route, tier = "all")
        ))),
        info = paste(route, dosing)
      )
    }
  }
})

test_that("the interval clearances at steady state follow the chosen AUC basis", {
  # They apply to repeated dosing only, like the mean residence times after
  # repeated dosing, but unlike those they are built on an interval AUC, so
  # the basis still chooses between them
  ret <- params_of_all(pknca_interval_table(0, 24, dosing = "steady_state", tier = "all"))
  expect_equal(
    grep("^cl\\.int\\.", ret, value = TRUE),
    c("cl.int.inf.obs", "cl.int.last")
  )
  ret_pred_all <-
    params_of_all(
      pknca_interval_table(0, 24, dosing = "steady_state", tier = "all", auc_type = "all", clast_type = "pred")
    )
  expect_equal(
    grep("^cl\\.int\\.", ret_pred_all, value = TRUE),
    c("cl.int.all", "cl.int.inf.pred")
  )
})

test_that("multiple dosing without steady state uses the minimum to impute", {
  ret <- pknca_interval_table(24, 48, dosing = "multiple", route = "extravascular")
  expect_equal(ret$impute, "start_cmin")
})

test_that("each dosing pattern gives its common parameters and imputation on each route", {
  # Named by dosing pattern, so a new pattern fails here until its set is
  # reviewed.  IV bolus uses the C0-back-extrapolated family; infusions and
  # extravascular routes keep the plain family.
  by_dosing <-
    list(
      single = list(
        plain = c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs", "cmax", "tmax", "count.conc", "half.life"),
        iv_bolus = c("aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs", "cl.iv.inf.obs", "cmax", "tmax", "count.conc", "half.life"),
        impute = "start_predose_conc0"
      ),
      first_dose = list(
        plain = c("aucint.inf.obs", "cmax", "tmax", "count.conc"),
        iv_bolus = c("aucivint.inf.obs", "cmax", "tmax", "count.conc"),
        impute = "start_predose_conc0"
      ),
      multiple = list(
        plain = c("aucint.inf.obs", "cmax", "tmax", "count.conc", "ctrough", "half.life"),
        iv_bolus = c("aucivint.inf.obs", "cmax", "tmax", "count.conc", "ctrough", "half.life"),
        impute = "start_cmin"
      ),
      steady_state = list(
        plain = c("aucint.inf.obs", "cl.int.inf.obs", "cmax", "tmax", "count.conc", "ctrough", "half.life"),
        iv_bolus = c("aucivint.inf.obs", "cl.ivint.inf.obs", "cmax", "tmax", "count.conc", "ctrough", "half.life"),
        impute = "start_predose"
      )
    )
  expect_setequal(names(by_dosing), pknca_dosing())
  by_route <- list(
    extravascular = character(0),
    iv_bolus = "c0",
    iv_infusion = "ceoi",
    iv_continuous_infusion = character(0)
  )
  for (dosing in names(by_dosing)) {
    for (route in names(by_route)) {
      info <- paste(dosing, route)
      ret <- pknca_interval_table(0, 24, dosing = dosing, route = route)
      expected_base <- if (route == "iv_bolus") by_dosing[[dosing]]$iv_bolus else by_dosing[[dosing]]$plain
      expect_equal(params_of_all(ret), sort(c(expected_base, by_route[[route]])), info = info)
      # c0 is back-extrapolated from post-dose samples, never calculated from an
      # imputed start concentration
      if (route == "iv_bolus") {
        expect_equal(params_of(ret[ret$c0 %in% TRUE, ]), "c0", info = info)
        expect_equal(ret$impute[ret$c0 %in% TRUE], NA_character_, info = info)
        expect_equal(nrow(ret), 2L, info = info)
      } else {
        expect_equal(nrow(ret), 1L, info = info)
      }
      expect_equal(stats::na.omit(unique(ret$impute))[[1]], by_dosing[[dosing]]$impute, info = info)
    }
  }
})

test_that("the common tables give no lag time and no AUCint over the observations", {
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  for (dosing in dosing_patterns) {
    for (route in routes) {
      ret <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = route))
      expect_false(
        any(c("tlag", "aucint.last", "aucint.all", "aucivint.last", "aucivint.all") %in% ret),
        info = paste(dosing, route)
      )
    }
  }
  # Still given when asked for
  ret <- pknca_interval_table(0, 24, dosing = "single", route = "extravascular", include = "tlag")
  expect_true("tlag" %in% params_of(ret))
  ret <- pknca_interval_table(0, 24, dosing = "first_dose", include = c("aucint.last", "half.life", "ctrough", "ptr", "swing"))
  expect_true(all(c("aucint.last", "half.life", "ctrough", "ptr", "swing") %in% params_of(ret)))
  expect_true("tlag" %in% params_of_all(pknca_interval_table(0, 24, dosing = "multiple", tier = "all")))
})

test_that("auc_type = \"all\" adds aucint.all to a repeated dose on request and leaves the clearance", {
  for (dosing in c("first_dose", "multiple", "steady_state")) {
    ret <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, auc_type = "all"))
    expect_true(all(c("aucint.all", "aucint.inf.obs") %in% ret), info = dosing)
    expect_false("aucint.last" %in% ret, info = dosing)
  }
  # The interval clearance is extrapolated to the end of the interval, so it
  # has no AUCall twin and stays as it is
  steady_state_all <- params_of_all(pknca_interval_table(0, 24, dosing = "steady_state", auc_type = "all"))
  expect_true("cl.int.inf.obs" %in% steady_state_all)
  expect_false(any(c("cl.int.all", "cl.int.last") %in% steady_state_all))
  # It stays uncommon
  expect_equal(pknca_parameter_table("aucint.all")$tier, "uncommon")
})

test_that("an interval collection gives the excreta parameters and no imputation", {
  ret <-
    pknca_interval_table(
      0, 24, dosing = "single", route = "extravascular", sample_type = "interval"
    )
  # Renal clearance needs a plasma AUC as well as the amount excreted, so it
  # is secondary and is not chosen automatically
  expect_equal(params_of(ret), sort(c("ae", "fe", "volpk")))
  expect_false("impute" %in% names(ret))
})

test_that("a sparse design gives the same parameters and imputation as the matching dense design", {
  # Sparse and dense designs share the same parameters and default imputation
  # across every dosing pattern, route, sample type, and tier; sparse designs
  # differ only in the sparse estimators pk.nca() uses.
  ret <-
    pknca_interval_table(0, 24, dosing = "single", route = "extravascular", sparse = TRUE)
  dense <-
    pknca_interval_table(0, 24, dosing = "single", route = "extravascular", sparse = FALSE)
  expect_equal(
    params_of(ret),
    sort(c("aucinf.obs", "auclast", "aucpext.inf.obs", "cl.inf.obs", "cmax", "count.conc",
           "half.life", "tmax"))
  )
  expect_equal(ret, dense)
  expect_equal(unique(ret$impute), "start_predose_conc0")
  # The sparse_single_dose preset matches single_dose
  preset <- pknca_interval_table(0, 24, preset = "sparse_single_dose")
  expect_equal(preset, pknca_interval_table(0, 24, preset = "single_dose"))
  expect_equal(unique(preset$impute), "start_predose_conc0")
  # For every design, sparse and dense imputation (and tables) are equal
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  sample_types <- expect_registry_members(
    pknca_sample_types(),
    required = c("spot", "interval")
  )
  for (dosing in dosing_patterns) {
    for (route in routes) {
      for (sample_type in sample_types) {
        for (tier in c("common", "all")) {
          info <- paste(dosing, route, sample_type, tier)
          tbl_sparse <- pknca_interval_table(
            0, 24,
            dosing = dosing, route = route, sample_type = sample_type,
            sparse = TRUE, tier = tier
          )
          tbl_dense <- pknca_interval_table(
            0, 24,
            dosing = dosing, route = route, sample_type = sample_type,
            sparse = FALSE, tier = tier
          )
          expect_equal(tbl_sparse, tbl_dense, info = info)
          if ("impute" %in% names(tbl_dense)) {
            expect_equal(tbl_sparse$impute, tbl_dense$impute, info = info)
          } else {
            expect_false("impute" %in% names(tbl_sparse), info = info)
          }
        }
      }
    }
  }
})

test_that("sparse multiple-dose design computes through pk.nca() with default intervals", {
  # Daily dosing at 0, 24, 48 h with sparse profiles on all three days and no
  # sample sitting at 0, 24, or 48 h:
  # - Day 1 [0, 24] (first_dose): start_predose_conc0 shifts -0.5 (mean 0) to 0
  # - Day 2 [24, 48] (multiple): start_cmin adds Cmin (1.5) at 24
  # - Day 3 [48, 72] (steady_state): start_predose shifts 47.5 (mean 1.5) to 48
  times <- c(
    -0.5, 1, 2, 4, 8, 12, 23.5,
    25, 26, 28, 32, 36, 47.5,
    49, 50, 52, 56, 60, 72
  )
  concs <- c(
    0, 0, 0,
    7, 8, 9,  5, 6, 7,  3.5, 4, 4.5,  1.8, 2, 2.2,  0.9, 1, 1.1,  0.4, 0.5, 0.6,
    8, 9, 10,  6, 7, 8,  4.5, 5, 5.5,  2.8, 3, 3.2,  1.9, 2, 2.1,  1.4, 1.5, 1.6,
    8, 9, 10,  6, 7, 8,  4.5, 5, 5.5,  2.8, 3, 3.2,  1.9, 2, 2.1,  1.4, 1.5, 1.6
  )
  n_id <- length(concs)
  d_conc <- data.frame(
    id = seq_len(n_id),
    time = rep(times, each = 3L),
    conc = concs
  )
  d_dose <- data.frame(
    id = rep(seq_len(n_id), each = 3L),
    time = rep(c(0, 24, 48), times = n_id),
    dose = 100
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | id, sparse = TRUE)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id)
  o_data <- PKNCAdata(o_conc, o_dose)
  expect_equal(o_data$intervals$start, c(0, 24, 48))
  expect_equal(o_data$intervals$end, c(24, 48, 72))
  expect_equal(
    o_data$intervals$impute,
    c("start_predose_conc0", "start_cmin", "start_predose")
  )
  expect_no_warning(
    expect_no_error(
      o_res <- suppressMessages(pk.nca(o_data))
    )
  )
  df <- as.data.frame(o_res, filter_requested = TRUE)
  for (s in c(0, 24, 48)) {
    sub <- df[df$start == s, ]
    vals <- stats::setNames(sub$PPORRES, sub$PPTESTCD)
    expect_true(is.finite(vals[["aucint.inf.obs"]]), info = paste("start =", s))
  }
  expect_true(is.finite(
    df$PPORRES[df$start == 48 & df$PPTESTCD == "cl.int.inf.obs"]
  ))

  # Running the sparse auclast estimator under those same default imputations
  # computes exact values with finite SE and df (no pknca_error_sparse_impute)
  iv_sparse_auc <- data.frame(
    start = o_data$intervals$start,
    end = o_data$intervals$end,
    auclast = TRUE,
    impute = o_data$intervals$impute
  )
  expect_no_warning(
    expect_no_error(
      o_res_auc <- pk.nca(PKNCAdata(
        o_conc, o_dose,
        intervals = iv_sparse_auc,
        options = list(auc.method = "linear")
      ))
    )
  )
  df_auc <- as.data.frame(o_res_auc)
  expected_auclast <- c("0" = 47.625, "24" = 71.375, "48" = 72.25)
  for (s in c(0, 24, 48)) {
    sub <- df_auc[df_auc$start == s, ]
    vals <- stats::setNames(sub$PPORRES, sub$PPTESTCD)
    expect_equal(
      vals[["auclast"]],
      expected_auclast[[as.character(s)]],
      tolerance = 1e-12,
      info = paste("start =", s)
    )
    expect_true(is.finite(vals[["auclast_se"]]), info = paste("start =", s))
    expect_true(is.finite(vals[["auclast_df"]]), info = paste("start =", s))
  }
})

test_that("no context chooses a parameter that needs sparse data", {
  # The deprecated sparse_* family and the standard errors and degrees of
  # freedom that arrive as sparse estimator output are all reached by name, not
  # by selection.  Derived from the classification so that a newly registered
  # sparse-only parameter does not need this test edited.
  parameter_table <- pknca_parameter_table()
  needs_sparse <- parameter_table$parameter[parameter_table$sparse]
  expect_true(all(c("sparse_auclast", "sparse_auc_se", "auclast_se", "vz.sparse.last") %in% needs_sparse))
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (d in dosing_patterns) {
    for (sp in c(FALSE, TRUE)) {
      ret <-
        pknca_interval_table(
          0, 24, dosing = d, route = "extravascular", sparse = sp, tier = "all"
        )
      expect_equal(intersect(params_of_all(ret), needs_sparse), character(), info = paste(d, sp))
    }
  }
})

# Intervals and extra columns --------------------------------------------

test_that("start and end may be vectors", {
  ret <- pknca_interval_table(c(0, 144), c(24, 168), dosing = "single")
  expect_equal(ret$start, c(0, 144))
  expect_equal(ret$end, c(24, 168))
  expect_equal(params_of(ret, 1), params_of(ret, 2))
})

test_that("extra columns are carried onto every row", {
  ret <-
    pknca_interval_table(
      0, 24, dosing = "single", route = "iv_bolus", analyte = "parent"
    )
  expect_equal(ret$analyte, rep("parent", nrow(ret)))

  expected_single <- sort(c(
    "auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs",
    "cmax", "tmax", "count.conc", "half.life"
  ))
  ret_multi_scalar <-
    pknca_interval_table(
      c(0, 24), c(24, 48), dosing = "single", analyte = "parent"
    )
  expect_equal(nrow(ret_multi_scalar), 2L)
  expect_equal(ret_multi_scalar$analyte, c("parent", "parent"))
  expect_equal(params_of(ret_multi_scalar, 1), expected_single)
  expect_equal(params_of(ret_multi_scalar, 2), expected_single)
})

test_that("length-n extra columns map to intervals without splitting parameters", {
  expected_single <- sort(c(
    "auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs",
    "cmax", "tmax", "count.conc", "half.life"
  ))
  ret <-
    pknca_interval_table(
      c(0, 24), c(24, 48),
      dosing = "single",
      treatment = c("A", "B"),
      analyte = "parent"
    )
  expect_equal(nrow(ret), 2L)
  expect_equal(ret$start, c(0, 24))
  expect_equal(ret$end, c(24, 48))
  expect_equal(ret$treatment, c("A", "B"))
  expect_equal(ret$analyte, c("parent", "parent"))
  expect_equal(params_of(ret, 1), expected_single)
  expect_equal(params_of(ret, 2), expected_single)

  # Repeated start/end for multiple treatments keeps all parameters per row
  ret_same_window <-
    pknca_interval_table(
      c(0, 0), c(24, 24),
      dosing = "single",
      treatment = c("A", "B")
    )
  expect_equal(nrow(ret_same_window), 2L)
  expect_equal(ret_same_window$treatment, c("A", "B"))
  expect_equal(params_of(ret_same_window, 1), expected_single)
  expect_equal(params_of(ret_same_window, 2), expected_single)

  # Number of intervals follows max(length(start), length(end))
  ret_recycled_start <-
    pknca_interval_table(
      0, c(12, 24),
      dosing = "single",
      treatment = c("A", "B")
    )
  expect_equal(nrow(ret_recycled_start), 2L)
  expect_equal(ret_recycled_start$start, c(0, 0))
  expect_equal(ret_recycled_start$end, c(12, 24))
  expect_equal(ret_recycled_start$treatment, c("A", "B"))
  expect_equal(params_of(ret_recycled_start, 1), expected_single)
  expect_equal(params_of(ret_recycled_start, 2), expected_single)

  # Split imputation rows for IV bolus inherit their interval's extra value
  expected_iv <- sort(c(
    "aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs",
    "cl.iv.inf.obs", "cmax", "tmax", "count.conc", "half.life"
  ))
  ret_iv <-
    pknca_interval_table(
      c(0, 24), c(24, 48),
      dosing = "single", route = "iv_bolus",
      treatment = c("A", "B")
    )
  expect_equal(nrow(ret_iv), 4L)
  expect_equal(ret_iv$start, c(0, 0, 24, 24))
  expect_equal(ret_iv$end, c(24, 24, 48, 48))
  expect_equal(ret_iv$treatment, c("A", "A", "B", "B"))
  expect_equal(params_of(ret_iv, 1), "c0")
  expect_equal(params_of(ret_iv, 2), expected_iv)
  expect_equal(params_of(ret_iv, 3), "c0")
  expect_equal(params_of(ret_iv, 4), expected_iv)
})

test_that("extra columns preserve factor, Date, POSIXct, and NA values", {
  expected_single <- sort(c(
    "auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs",
    "cmax", "tmax", "count.conc", "half.life"
  ))
  fac_scalar <- factor("A", levels = c("A", "B"))
  ret_fac_scalar <-
    pknca_interval_table(
      c(0, 24), c(24, 48), dosing = "single", treatment = fac_scalar
    )
  expect_s3_class(ret_fac_scalar$treatment, "factor")
  expect_identical(
    ret_fac_scalar$treatment,
    factor(c("A", "A"), levels = c("A", "B"))
  )

  fac_vec <- factor(c("A", "B"), levels = c("A", "B", "C"))
  date_vec <- as.Date(c("2026-01-01", "2026-01-02"))
  posix_vec <- as.POSIXct(
    c("2026-01-01 08:00:00", "2026-01-02 08:00:00"),
    tz = "UTC"
  )
  ret_typed <-
    pknca_interval_table(
      c(0, 24), c(24, 48),
      dosing = "single",
      treatment = fac_vec,
      dose_date = date_vec,
      dose_time = posix_vec
    )
  expect_s3_class(ret_typed$treatment, "factor")
  expect_identical(ret_typed$treatment, fac_vec)
  expect_s3_class(ret_typed$dose_date, "Date")
  expect_identical(ret_typed$dose_date, date_vec)
  expect_s3_class(ret_typed$dose_time, "POSIXct")
  expect_identical(ret_typed$dose_time, posix_vec)
  expect_equal(params_of(ret_typed, 1), expected_single)
  expect_equal(params_of(ret_typed, 2), expected_single)

  # Scalar Date and POSIXct recycle while keeping class and timezone
  ret_dt_scalar <-
    pknca_interval_table(
      c(0, 24), c(24, 48),
      dosing = "single",
      dose_date = date_vec[1],
      dose_time = posix_vec[1]
    )
  expect_s3_class(ret_dt_scalar$dose_date, "Date")
  expect_identical(ret_dt_scalar$dose_date, rep(date_vec[1], 2))
  expect_s3_class(ret_dt_scalar$dose_time, "POSIXct")
  expect_identical(ret_dt_scalar$dose_time, rep(posix_vec[1], 2))

  # Split imputation rows (IV bolus) keep factor, Date, and POSIXct per interval
  ret_typed_iv <-
    pknca_interval_table(
      c(0, 24), c(24, 48),
      dosing = "single", route = "iv_bolus",
      treatment = fac_vec,
      dose_date = date_vec,
      dose_time = posix_vec
    )
  expect_identical(ret_typed_iv$treatment, rep(fac_vec, each = 2))
  expect_identical(ret_typed_iv$dose_date, rep(date_vec, each = 2))
  expect_identical(ret_typed_iv$dose_time, rep(posix_vec, each = 2))

  ret_na_scalar <-
    pknca_interval_table(0, 24, dosing = "single", treatment = NA)
  expect_identical(ret_na_scalar$treatment, NA)
  expect_equal(params_of(ret_na_scalar, 1), expected_single)

  ret_na_vec <-
    pknca_interval_table(
      c(0, 24), c(24, 48),
      dosing = "single",
      treatment = c("A", NA_character_),
      dose_date = c(date_vec[1], as.Date(NA)),
      dose_time = c(posix_vec[1], as.POSIXct(NA, tz = "UTC"))
    )
  expect_identical(ret_na_vec$treatment, c("A", NA_character_))
  expect_identical(ret_na_vec$dose_date, c(date_vec[1], as.Date(NA)))
  expect_identical(
    ret_na_vec$dose_time,
    c(posix_vec[1], as.POSIXct(NA, tz = "UTC"))
  )
  expect_equal(params_of(ret_na_vec, 1), expected_single)
  expect_equal(params_of(ret_na_vec, 2), expected_single)
})

test_that("extra columns with wrong length signal a classed error", {
  err_one <- expect_error(
    pknca_interval_table(0, 24, treatment = c("A", "B")),
    class = "pknca_error_interval_extra_length"
  )
  expect_match(conditionMessage(err_one), "'treatment'")
  expect_match(conditionMessage(err_one), "length 2")
  expect_match(conditionMessage(err_one), "1 interval")
  expect_match(conditionMessage(err_one), "repeat `start` and `end`")

  err_multi <- expect_error(
    pknca_interval_table(c(0, 24), c(24, 48), treatment = c("A", "B", "C")),
    class = "pknca_error_interval_extra_length"
  )
  expect_match(conditionMessage(err_multi), "'treatment'")
  expect_match(conditionMessage(err_multi), "length 3")
  expect_match(conditionMessage(err_multi), "2 intervals")
  expect_match(conditionMessage(err_multi), "repeat `start` and `end`")

  err_empty <- expect_error(
    pknca_interval_table(0, 24, treatment = character(0)),
    class = "pknca_error_interval_extra_length"
  )
  expect_match(conditionMessage(err_empty), "'treatment'")
  expect_match(conditionMessage(err_empty), "length 0")
  expect_match(conditionMessage(err_empty), "1 interval")
})

test_that("extra columns with dimensions or non-vector values signal a classed error", {
  bad_cases <- list(
    list(val = tibble::tibble(treatment = c("A", "B")), cls = "tbl_df"),
    list(val = data.frame(treatment = c("A", "B")), cls = "data.frame"),
    list(val = data.frame(a = c("A", "B"), b = 1:2), cls = "data.frame"),
    list(val = data.frame(treatment = character(0)), cls = "data.frame"),
    list(val = matrix(c("A", "B"), nrow = 2, ncol = 1), cls = "matrix"),
    list(val = matrix("A", nrow = 1, ncol = 1), cls = "matrix"),
    list(val = array(c("A", "B"), dim = c(2, 1, 1)), cls = "array"),
    list(val = array(c("A", "B"), dim = 2), cls = "array"),
    list(val = list("A", "B"), cls = "list"),
    list(val = list("A"), cls = "list"),
    list(val = list(), cls = "list"),
    list(val = mean, cls = "function"),
    list(val = NULL, cls = "NULL"),
    list(
      val = as.POSIXlt(
        c("2026-01-01 08:00:00", "2026-01-02 08:00:00"),
        tz = "UTC"
      ),
      cls = "POSIXlt"
    )
  )
  for (case in bad_cases) {
    err <- expect_error(
      pknca_interval_table(c(0, 24), c(24, 48), treatment = case$val),
      class = "pknca_error_interval_extra_type"
    )
    expect_equal(
      conditionMessage(err),
      sprintf(
        paste0(
          "Extra column 'treatment' must be a vector ",
          "(an atomic vector, factor, Date, or POSIXct), not '%s'."
        ),
        case$cls
      )
    )
  }
})

test_that("unnamed, duplicate, and reserved extra column names signal classed errors", {
  expect_error(
    pknca_interval_table(
      0, 24, "single", "extravascular", "spot", FALSE, "common",
      NULL, NULL, NULL, NULL, "obs", "last", "A"
    ),
    class = "pknca_error_interval_extra_unnamed"
  )
  expect_error(
    pknca_interval_table(
      0, 24, "single", "extravascular", "spot", FALSE, "common",
      NULL, NULL, NULL, NULL, "obs", "last",
      treatment = "A", "B"
    ),
    class = "pknca_error_interval_extra_unnamed"
  )

  err_dup <- expect_error(
    pknca_interval_table(0, 24, treatment = "A", treatment = "B"),
    class = "pknca_error_interval_extra_duplicate_name"
  )
  expect_match(conditionMessage(err_dup), "'treatment'")

  for (bad in list(
    list(aucall = TRUE),
    list(aucall = FALSE),
    list(c0 = TRUE),
    list(cmax = "foo"),
    list(param = "foo"),
    list(calculate = "foo"),
    list(.pknca_interval_row = 1L)
  )) {
    col_name <- names(bad)[[1]]
    err_res <- expect_error(
      do.call(pknca_interval_table, c(list(0, 24), bad)),
      class = "pknca_error_interval_extra_reserved_name"
    )
    expect_match(conditionMessage(err_res), col_name, fixed = TRUE)
  }
})

test_that("the result is a valid interval specification", {
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  for (d in dosing_patterns) {
    for (r in routes) {
      ret <- pknca_interval_table(0, 24, dosing = d, route = r)
      expect_no_error(check.interval.specification(ret))
      expect_no_warning(check.interval.specification(ret))
    }
  }
})

# include and exclude ----------------------------------------------------

test_that("include accepts a concept", {
  ret <-
    pknca_interval_table(
      144, 168, dosing = "steady_state", route = "extravascular",
      include = "fluctuation"
    )
  expect_true(all(c("ptr", "swing") %in% params_of(ret)))
})

test_that("include accepts a parameter name", {
  ret <- pknca_interval_table(0, 24, dosing = "single", include = "aucall")
  expect_true("aucall" %in% params_of(ret))
})

test_that("exclude removes a parameter and a concept", {
  ret <- pknca_interval_table(0, 24, dosing = "single", exclude = "tlag")
  expect_false("tlag" %in% params_of(ret))
  ret2 <- pknca_interval_table(0, 24, dosing = "single", exclude = "half_life")
  expect_false("half.life" %in% params_of(ret2))
})

test_that("naming something in both include and exclude is an error", {
  expect_error(
    pknca_interval_table(0, 24, dosing = "single", include = "aucall", exclude = "aucall"),
    class = "pknca_error_interval_include_exclude_conflict"
  )
})

test_that("an unknown name in include or exclude is an error", {
  expect_error(
    pknca_interval_table(0, 24, dosing = "single", include = "nonexistent"),
    class = "pknca_error_interval_unknown_selection"
  )
  expect_error(
    pknca_interval_table(0, 24, dosing = "single", exclude = "nonexistent"),
    class = "pknca_error_interval_unknown_selection"
  )
})

test_that("excluding everything is an error", {
  expect_error(
    pknca_interval_table(
      0, 24, dosing = "single", route = "extravascular",
      exclude = c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs", "cmax",
                  "tmax", "count.conc", "half.life", "tlag")
    ),
    class = "pknca_error_interval_no_parameters"
  )
})

# tier -------------------------------------------------------------------

test_that("tier = all gives more than tier = common", {
  common <- params_of(pknca_interval_table(0, 24, dosing = "single"))
  all_of <- params_of(pknca_interval_table(0, 24, dosing = "single", tier = "all"))
  expect_true(all(common %in% all_of))
  expect_gt(length(all_of), length(common))
})

# Imputation pairing -----------------------------------------------------

test_that("impute may be given explicitly or turned off", {
  expect_equal(
    pknca_interval_table(0, 24, dosing = "single", impute = "start_conc0")$impute,
    "start_conc0"
  )
  expect_false(
    "impute" %in% names(pknca_interval_table(0, 24, dosing = "single", impute = NA))
  )
})

test_that("start_cmin does not calculate the minimum from the imputed minimum", {
  ret <-
    pknca_interval_table(
      24, 48, dosing = "multiple", route = "extravascular", tier = "all"
    )
  expect_equal(ret$impute[params_of_row <- 1], "start_cmin")
  cols <- intersect(names(ret), names(get.interval.cols()))
  row_of <- function(p) which(unlist(ret[, p]) %in% TRUE)
  # cmin and tmin are calculated on a row with no imputation
  expect_true(is.na(ret$impute[row_of("cmin")]))
  expect_true(is.na(ret$impute[row_of("tmin")]))
  # ... while the AUC is calculated with it
  expect_equal(ret$impute[row_of("aucint.last")], "start_cmin")
})

test_that("count.conc.measured is never calculated from imputed data", {
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (d in dosing_patterns) {
    ret <- pknca_interval_table(0, 24, dosing = d, tier = "all")
    row <- which(unlist(ret[, "count.conc.measured"]) %in% TRUE)
    expect_true(is.na(ret$impute[row]), info = d)
  }
})

test_that("c0 is never calculated from imputed data for any dosing pattern", {
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (dosing in dosing_patterns) {
    for (tier in c("common", "all")) {
      ret <- pknca_interval_table(
        144, 168, dosing = dosing, route = "iv_bolus", tier = tier
      )
      row <- which(unlist(ret[, "c0"]) %in% TRUE)
      expect_length(row, 1L)
      expect_true(is.na(ret$impute[row]), info = paste(dosing, tier))
    }
    ret_sparse <- pknca_interval_table(
      144, 168, dosing = dosing, route = "iv_bolus", sparse = TRUE
    )
    row_sparse <- which(unlist(ret_sparse[, "c0"]) %in% TRUE)
    expect_length(row_sparse, 1L)
    if ("impute" %in% names(ret_sparse)) {
      expect_true(is.na(ret_sparse$impute[row_sparse]), info = paste("sparse", dosing))
    }
  }
})

# Presets ----------------------------------------------------------------

test_that("presets are named argument sets", {
  expect_true(all(c("single_dose", "steady_state", "bioequivalence",
                    "first_in_human", "mass_balance") %in% names(pknca_presets())))
})

test_that("mass_balance preset and excretion-rate concept selection work as expected", {
  mb <- pknca_interval_table(0, 24, preset = "mass_balance")
  expect_equal(
    params_of(mb),
    sort(c("ae", "erint", "erlst", "ermax", "ertlst", "ertmax", "fe", "volpk"))
  )
  expect_equal(
    params_of(pknca_interval_table(0, 24, sample_type = "interval", include = "excretion_rate")),
    sort(c("ae", "erint", "erlst", "fe", "volpk"))
  )
  expect_equal(
    params_of(pknca_interval_table(0, 24, sample_type = "interval", include = "peak_excretion_rate")),
    sort(c("ae", "ermax", "fe", "volpk"))
  )
  expect_equal(
    params_of(pknca_interval_table(0, 24, sample_type = "interval", include = "peak_time")),
    sort(c("ae", "ertmax", "fe", "volpk"))
  )
  expect_equal(
    params_of(pknca_interval_table(0, 24, sample_type = "interval", include = "last_time")),
    sort(c("ae", "ertlst", "fe", "volpk"))
  )
})

test_that("a preset supplies arguments and explicit arguments win", {
  be <- pknca_interval_table(0, 24, preset = "bioequivalence")
  expect_true(all(c("aucall", "clast.obs", "tlast") %in% params_of(be)))
  # The preset is extravascular; asking for IV bolus overrides it and switches
  # the default basis to the C0-back-extrapolated family while keeping explicit
  # preset inclusions
  iv <- pknca_interval_table(0, 24, preset = "bioequivalence", route = "iv_bolus")
  expect_false("tlag" %in% params_of_all(iv))
  expect_true(all(c("aucivlast", "aucivinf.obs", "cl.iv.inf.obs", "c0", "aucall", "clast.obs", "tlast") %in% params_of_all(iv)))
  expect_false(any(c("auclast", "aucinf.obs", "cl.inf.obs") %in% params_of_all(iv)))
  # Single-dose, steady-state, and sparse presets also switch to the IV bolus
  # basis when route = "iv_bolus" is supplied
  iv_sd <- pknca_interval_table(0, 24, preset = "single_dose", route = "iv_bolus")
  expect_equal(iv_sd, pknca_interval_table(0, 24, dosing = "single", route = "iv_bolus"))
  iv_ss <- pknca_interval_table(0, 24, preset = "steady_state", route = "iv_bolus")
  expect_equal(iv_ss, pknca_interval_table(0, 24, dosing = "steady_state", route = "iv_bolus"))
  iv_sp <- pknca_interval_table(0, 24, preset = "sparse_single_dose", route = "iv_bolus")
  expect_equal(iv_sp, pknca_interval_table(0, 24, dosing = "single", route = "iv_bolus", sparse = TRUE))
})

test_that("an unknown preset is an error", {
  expect_error(
    pknca_interval_table(0, 24, preset = "nonexistent"),
    class = "pknca_error_interval_unknown_preset"
  )
})

# Reachability -----------------------------------------------------------

test_that("every parameter is reachable from some context, or documented as not", {
  emitted <- character(0)
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  sample_types <- expect_registry_members(
    pknca_sample_types(),
    required = c("spot", "interval")
  )
  for (d in dosing_patterns) {
    for (r in routes) {
      for (s in sample_types) {
        for (sp in c(FALSE, TRUE)) {
          for (at in c("last", "all")) {
            ret <-
              tryCatch(
                pknca_interval_table(
                  0, 24, dosing = d, route = r, sample_type = s, sparse = sp,
                  tier = "all", clast_type = "obs", auc_type = at
                ),
                error = function(e) NULL
              )
            if (!is.null(ret)) emitted <- union(emitted, params_of_all(ret))
            ret_pred <-
              tryCatch(
                pknca_interval_table(
                  0, 24, dosing = d, route = r, sample_type = s, sparse = sp,
                  tier = "all", clast_type = "pred", auc_type = at
                ),
                error = function(e) NULL
              )
            if (!is.null(ret_pred)) emitted <- union(emitted, params_of_all(ret_pred))
          }
        }
      }
    }
  }
  unreachable <- sort(setdiff(setdiff(names(get.interval.cols()), c("start", "end")), emitted))
  parameter_table <- pknca_parameter_table()
  # Every parameter is reachable from some context (AUCall through
  # `auc_type = "all"`) except the ones below.
  expect_equal(
    unreachable,
    sort(unique(c(
      # Deprecated names duplicate the parameters that replaced them
      names(parameter_renames()),
      # Secondary parameters need inputs from more than one profile, which one
      # interval cannot supply.  Derived from the classification so that a newly
      # registered secondary parameter does not need this list edited.
      parameter_table$parameter[parameter_table$secondary],
      # A parameter that needs sparse data is either deprecated or arrives as
      # sparse estimator output without being asked for, so no context chooses
      # one.  Derived for the same reason.
      parameter_table$parameter[parameter_table$sparse]
    )))
  )
  # Asking for it by name works
  expect_true(
    "aucall" %in% params_of(pknca_interval_table(0, 24, dosing = "single", include = "aucall"))
  )
})

# Secondary parameters ---------------------------------------------------

test_that("a secondary parameter is not chosen automatically", {
  for (tier in c("common", "all")) {
    expect_false(
      "f.inf.obs" %in% params_of_all(pknca_interval_table(0, 24, dosing = "single", tier = tier)),
      info = tier
    )
    expect_false(
      "clr.inf.obs" %in%
        params_of_all(pknca_interval_table(
          0, 24, dosing = "single", sample_type = "interval", tier = tier
        )),
      info = tier
    )
  }
})

test_that("a secondary parameter is still available by name", {
  expect_true(
    "f.inf.obs" %in% params_of_all(pknca_interval_table(0, 24, dosing = "single", include = "f.inf.obs"))
  )
  expect_true(
    "clr.inf.obs" %in%
      params_of_all(pknca_interval_table(
        0, 24, dosing = "single", sample_type = "interval", include = "clr.inf.obs"
      ))
  )
})

# End to end -------------------------------------------------------------

test_that("every dosing pattern has an AUC basis, an imputation, and imputation exclusions", {
  # Named by dosing pattern, so a new pattern fails here until each is decided
  expected <-
    list(
      single = list(basis = "auclast", iv_basis = "aucivlast", impute = "start_predose_conc0", c0_excluded = TRUE),
      first_dose = list(basis = "aucint.last", iv_basis = "aucivint.last", impute = "start_predose_conc0", c0_excluded = TRUE),
      multiple = list(basis = "aucint.last", iv_basis = "aucivint.last", impute = "start_cmin", c0_excluded = TRUE),
      steady_state = list(basis = "aucint.last", iv_basis = "aucivint.last", impute = "start_predose", c0_excluded = TRUE)
    )
  expect_setequal(names(expected), pknca_dosing())
  for (dosing in names(expected)) {
    expect_equal(context_auc_basis(dosing, clast_type = "obs")[1], expected[[dosing]]$basis, info = dosing)
    expect_equal(context_auc_basis(dosing, clast_type = "obs", route = "iv_bolus")[1], expected[[dosing]]$iv_basis, info = dosing)
    expect_equal(context_auc_basis(dosing, clast_type = "obs", route = "iv_infusion")[1], expected[[dosing]]$basis, info = dosing)
    expect_equal(context_auc_basis(dosing, clast_type = "obs", route = "iv_continuous_infusion")[1], expected[[dosing]]$basis, info = dosing)
    expect_equal(context_impute(dosing, sample_type = "spot"), expected[[dosing]]$impute, info = dosing)
    expect_equal(context_impute(dosing, sample_type = "interval"), NA_character_, info = dosing)
    expect_equal(
      "c0" %in% impute_exclusions(expected[[dosing]]$impute),
      expected[[dosing]]$c0_excluded,
      info = dosing
    )
    # Every pattern gives a valid specification in either tier
    for (tier in c("common", "all")) {
      expect_s3_class(pknca_interval_table(0, 24, dosing = dosing, tier = tier), "data.frame")
    }
  }
  expect_error(
    context_impute("sometimes", sample_type = "spot"),
    class = "pknca_error_internal_dosing_unknown"
  )
  expect_error(pknca_interval_table(0, 24, dosing = "sometimes"), regexp = "should be one of")
})

test_that("a first dose calculates its AUC with the half-life that it does not report", {
  # The last sample is before the end of the interval, so aucint.inf.obs
  # extrapolates to 24 hours with lambda.z
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2, 4, 6, 8, 12), conc = c(0, 50, 60, 40, 30, 20, 10))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(data.frame(subject = 1, dose = 100, time = c(0, 24)), dose ~ time | subject)
  first_dose <- pknca_interval_table(0, 24, dosing = "first_dose")
  with_half_life <- pknca_interval_table(0, 24, dosing = "first_dose", include = "half.life")
  o_data <- PKNCAdata(o_conc, o_dose, intervals = first_dose)
  expect_no_warning(
    o_result <- pk.nca(o_data),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  res <- as.data.frame(o_result)
  res <- stats::setNames(res$PPORRES, res$PPTESTCD)
  # The half-life is calculated, as every dependency is, and the summary
  # reports what was asked for
  expect_true(all(c("aucint.inf.obs", "cmax", "tmax", "count.conc", "half.life") %in% names(res)))
  expect_equal(
    setdiff(names(summary(o_result)), c("start", "end", "N")),
    c("cmax", "tmax", "count.conc", "aucint.inf.obs")
  )
  # Extrapolated from 12 to 24 hours with lambda.z
  expect_false(is.na(res[["half.life"]]))
  lambda_z <- log(2) / res[["half.life"]]
  auc_to_12 <- pk.calc.auc.last(conc = d_conc$conc, time = d_conc$time)
  expect_equal(
    res[["aucint.inf.obs"]],
    auc_to_12 + 10 / lambda_z * (1 - exp(-lambda_z * 12)),
    ignore_attr = TRUE
  )
  # Not requested by the table
  expect_false(any(c("half.life", "lambda.z", "span.ratio") %in% params_of_all(first_dose)))
  # Asked for by name, it is calculated and reported, with the same AUC
  expect_true("half.life" %in% params_of_all(with_half_life))
  o_result_half_life <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = with_half_life))
  res_half_life <- as.data.frame(o_result_half_life)
  expect_true("half.life" %in% names(summary(o_result_half_life)))
  expect_equal(res_half_life$PPORRES[res_half_life$PPTESTCD == "half.life"], res[["half.life"]])
  expect_equal(
    res[["aucint.inf.obs"]],
    res_half_life$PPORRES[res_half_life$PPTESTCD == "aucint.inf.obs"]
  )
})

test_that("a failed half-life fit at a first dose is visible in as.data.frame and warnings, not summary", {
  d_conc <- data.frame(subject = 1, time = c(0, 1, 2, 4), conc = c(0, 5, 8, 9))
  d_dose <- data.frame(subject = 1, time = c(0, 24), dose = 1)
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(d_dose, dose ~ time | subject)
  o_data_fd <- PKNCAdata(o_conc, o_dose, intervals = pknca_interval_table(0, 24, dosing = "first_dose"))
  expect_warning(
    o_result_fd <- pk.nca(o_data_fd),
    regexp = "Too few points for half-life calculation \\(min\\.hl\\.points=3 with only 0 points\\)"
  )
  res_fd <- as.data.frame(o_result_fd)
  auc_row <- res_fd[res_fd$PPTESTCD == "aucint.inf.obs", ]
  expect_equal(auc_row$PPORRES, 26)
  expect_equal(
    auc_row$PPANMETH,
    paste(
      "Imputation: start_predose_conc0.",
      "AUC: lin up/log down.",
      "Interpolation: dose-aware.",
      "Extrapolation: AUCall (half-life not estimable)"
    )
  )
  hl_row <- res_fd[res_fd$PPTESTCD == "half.life", ]
  expect_equal(hl_row$PPORRES, NA_real_)
  expect_equal(
    hl_row$exclude,
    "Too few points for half-life calculation (min.hl.points=3 with only 0 points)"
  )
  sum_fd <- summary(o_result_fd)
  expect_equal(
    names(sum_fd),
    c("start", "end", "N", "cmax", "tmax", "count.conc", "aucint.inf.obs")
  )
  expect_equal(
    as.data.frame(sum_fd),
    data.frame(
      start = 0, end = 24, N = "1", cmax = "9.00", tmax = "4.00",
      count.conc = "4.00", aucint.inf.obs = "26.0"
    ),
    ignore_attr = "caption"
  )

  # With dosing = "multiple", half.life and ctrough are requested and appear as NC
  o_data_md <- PKNCAdata(o_conc, o_dose, intervals = pknca_interval_table(0, 24, dosing = "multiple"))
  expect_warning(
    o_result_md <- pk.nca(o_data_md),
    regexp = "Too few points for half-life calculation \\(min\\.hl\\.points=3 with only 0 points\\)"
  )
  sum_md <- summary(o_result_md)
  expect_equal(
    names(sum_md),
    c("start", "end", "N", "cmax", "tmax", "ctrough", "count.conc", "half.life", "aucint.inf.obs")
  )
  expect_equal(sum_md$half.life, "NC")
  expect_equal(sum_md$ctrough, "NC")
})

test_that("a first interval of data that start partway through a regimen uses the predose sample", {
  # The first dose in the data is not the first of the regimen:  the
  # concentration before it is not zero, and the imputation carries it to the
  # dose rather than imputing zero
  d_conc <- data.frame(subject = 1, time = c(-0.5, 1, 2, 4, 8, 12, 23.5, 25, 26, 28, 32, 36, 47.5),
                       conc = c(10, 60, 70, 50, 35, 22, 12, 62, 72, 52, 36, 23, 12))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(data.frame(subject = 1, dose = 100, time = c(0, 24)), dose ~ time | subject)
  o_data <- suppressWarnings(PKNCAdata(o_conc, o_dose))
  first <- o_data$intervals[o_data$intervals$start == 0, ]
  expect_equal(first$end, 24)
  expect_equal(first$impute, "start_predose_conc0")
  expect_true(first$aucint.inf.obs)
  expect_false(first$ctrough)
  expect_false(first$half.life)
  res <- as.data.frame(suppressWarnings(pk.nca(o_data)))
  auc_generated <- res$PPORRES[res$start == 0 & res$PPTESTCD == "aucint.inf.obs"]
  o_data_predose <-
    PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 24, aucint.inf.obs = TRUE, impute = "start_predose"))
  res_predose <- as.data.frame(suppressWarnings(pk.nca(o_data_predose)))
  expect_equal(auc_generated, res_predose$PPORRES[res_predose$PPTESTCD == "aucint.inf.obs"])
  o_data_zero <-
    PKNCAdata(o_conc, o_dose, intervals = data.frame(start = 0, end = 24, aucint.inf.obs = TRUE, impute = "start_conc0"))
  res_zero <- as.data.frame(suppressWarnings(pk.nca(o_data_zero)))
  expect_true(auc_generated > res_zero$PPORRES[res_zero$PPTESTCD == "aucint.inf.obs"])
})

test_that("multiple dosing still describes a first interval when it is asked for", {
  ret <- pknca_interval_table(0, 24, dosing = "multiple")
  expect_equal(params_of(ret), sort(c("aucint.inf.obs", "cmax", "tmax", "count.conc", "ctrough", "half.life")))
  expect_equal(ret$impute, "start_cmin")
})

test_that("a generated specification calculates in pk.nca", {
  d_conc <-
    data.frame(
      subject = 1,
      time = c(0, 1, 2, 4, 8, 12, 24),
      conc = c(0, 50, 40, 30, 15, 8, 2)
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <- PKNCAdose(data.frame(subject = 1, dose = 100, time = 0), dose ~ time | subject)
  intervals <- pknca_interval_table(0, 24, dosing = "single", route = "extravascular")
  o_data <- suppressMessages(PKNCAdata(o_conc, o_dose, intervals = intervals))
  res <- as.data.frame(suppressMessages(suppressWarnings(pk.nca(o_data))))
  # Every requested parameter is calculated
  expect_true(all(params_of(intervals) %in% res$PPTESTCD))
  # ... and produces a value
  requested <- res[res$PPTESTCD %in% params_of(intervals), ]
  expect_false(anyNA(requested$PPORRES))
})

test_that("a parameter kept out of the imputation gives the unimputed answer", {
  # The point of splitting the rows:  c0 must not see the imputed start
  d_conc <-
    data.frame(subject = 1, time = c(-0.5, 1, 2, 4, 8, 12, 24),
               conc = c(2, 50, 40, 30, 15, 8, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  o_dose <-
    PKNCAdose(data.frame(subject = 1, dose = 100, time = 0), dose ~ time | subject,
              route = "intravascular")
  c0_from <- function(intervals) {
    o_data <- suppressMessages(PKNCAdata(o_conc, o_dose, intervals = intervals))
    res <- as.data.frame(
      suppressMessages(suppressWarnings(pk.nca(o_data))),
      filter_requested = TRUE
    )
    res$PPORRES[res$PPTESTCD == "c0"]
  }
  generated <- pknca_interval_table(0, 24, dosing = "single", route = "iv_bolus")
  unimputed <- data.frame(start = 0, end = 24, c0 = TRUE)
  expect_equal(c0_from(generated), c0_from(unimputed))
})

test_that("auc_type chooses the AUClast or AUCall basis", {
  last <- pknca_interval_table(0, 24, dosing = "single", tier = "all")
  all <- pknca_interval_table(0, 24, dosing = "single", tier = "all", auc_type = "all")
  requested <- params_of_all(last)
  requested_all <- params_of_all(all)
  expect_true(all(c("auclast", "cl.last") %in% requested))
  expect_false(any(c("aucall", "cl.all") %in% requested))
  expect_true(all(c("aucall", "cl.all") %in% requested_all))
  expect_false(any(c("auclast", "cl.last") %in% requested_all))
  repeated <- pknca_interval_table(0, 24, dosing = "steady_state", tier = "all", auc_type = "all")
  expect_true(all(c("aucint.all", "cl.int.all") %in% params_of_all(repeated)))
  expect_false(any(c("aucint.last", "cl.int.last") %in% params_of_all(repeated)))
  expect_error(pknca_interval_table(0, 24, auc_type = "inf"), regexp = "should be one of")
})

test_that("auc_type = \"all\" with the common tier gives the AUCall counterparts of the common AUClast parameters", {
  # The AUCall parameters are in the uncommon tier, so they come from their
  # AUClast counterparts in the common tier.  No common repeated-dose
  # parameter is an AUC over the observations alone, so there asking for
  # AUCall adds aucint.all beside the AUC extrapolated to the interval end.
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  for (dosing in dosing_patterns) {
    for (route in routes) {
      info <- paste(dosing, route)
      prefix <- if (route == "iv_bolus") "auciv" else "auc"
      basis_last <- if (dosing == "single") paste0(prefix, "last") else character()
      basis_all <- if (dosing == "single") paste0(prefix, "all") else paste0(prefix, "int.all")
      params_last <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = route))
      params_all <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = route, auc_type = "all"))
      expect_equal(setdiff(params_last, params_all), basis_last, info = info)
      expect_equal(setdiff(params_all, params_last), basis_all, info = info)
    }
  }
  # A urine collection has no AUC to choose between
  expect_equal(
    params_of_all(pknca_interval_table(0, 24, sample_type = "interval", auc_type = "all")),
    params_of_all(pknca_interval_table(0, 24, sample_type = "interval"))
  )
  # A preset gets the same substitution
  preset_last <- params_of_all(pknca_interval_table(0, 24, preset = "single_dose"))
  preset_all <- params_of_all(pknca_interval_table(0, 24, preset = "single_dose", auc_type = "all"))
  expect_equal(setdiff(preset_last, preset_all), "auclast")
  expect_equal(setdiff(preset_all, preset_last), "aucall")
  # `include` and `exclude` still decide by name
  expect_false(
    "aucall" %in% params_of_all(pknca_interval_table(0, 24, auc_type = "all", exclude = "aucall"))
  )
  expect_true(
    all(c("aucall", "auclast") %in% params_of_all(pknca_interval_table(0, 24, auc_type = "all", include = "auclast")))
  )
})

test_that("first_dose at tier = \"all\" contains none of the half-life family", {
  # The half-life family is what its non-propagating first-dose exclusion
  # covers
  hl_family <- dosing_reported_with("half.life", get.interval.cols())
  expect_true(
    all(c("half.life", "lambda.z", "r.squared", "adj.r.squared", "span.ratio", "clast.pred", "clast.pred.dn") %in% hl_family)
  )
  offered <- params_of_all(pknca_interval_table(0, 24, tier = "all", dosing = "first_dose"))
  expect_equal(intersect(offered, hl_family), character())
})

test_that("auc_type = \"all\" handles exclude, tier = \"all\", interval collections, and infinite ends", {
  # Excluding aucint.all on a repeated dose drops it and leaves the default set
  for (dosing in c("first_dose", "multiple", "steady_state")) {
    ret_excl <- pknca_interval_table(0, 24, dosing = dosing, auc_type = "all", exclude = "aucint.all")
    ret_last <- pknca_interval_table(0, 24, dosing = dosing, auc_type = "last")
    expect_false("aucint.all" %in% params_of_all(ret_excl), info = dosing)
    expect_equal(ret_excl, ret_last, info = dosing)
  }
  # At tier = "all", no parameter column is duplicated and no parameter is
  # requested on more than one row
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (dosing in dosing_patterns) {
    tbl <- pknca_interval_table(0, 24, dosing = dosing, tier = "all", auc_type = "all")
    expect_equal(anyDuplicated(names(tbl)), 0L, info = dosing)
    param_cols <- setdiff(intersect(names(tbl), names(get.interval.cols())), c("start", "end"))
    expect_true(all(colSums(tbl[, param_cols, drop = FALSE] == TRUE) <= 1L), info = dosing)
    offered <- params_of_all(tbl)
    if (dosing == "single") {
      expect_true("aucall" %in% offered, info = dosing)
      expect_false("auclast" %in% offered, info = dosing)
    } else {
      expect_true("aucint.all" %in% offered, info = dosing)
      expect_false("aucint.last" %in% offered, info = dosing)
    }
  }
  # Interval sample type (urine/feces) has no AUC basis, at either tier
  for (dosing in dosing_patterns) {
    for (tier in c("common", "all")) {
      expect_equal(
        pknca_interval_table(0, 24, dosing = dosing, sample_type = "interval", tier = tier, auc_type = "all"),
        pknca_interval_table(0, 24, dosing = dosing, sample_type = "interval", tier = tier, auc_type = "last"),
        info = paste(dosing, tier)
      )
    }
  }
  # Infinite end (a single dose; a dosing interval has a finite end):  aucall
  # takes the place of auclast
  single_inf_last <- params_of_all(pknca_interval_table(0, Inf, dosing = "single", auc_type = "last"))
  single_inf_all <- params_of_all(pknca_interval_table(0, Inf, dosing = "single", auc_type = "all"))
  expect_equal(setdiff(single_inf_all, single_inf_last), "aucall")
  expect_equal(setdiff(single_inf_last, single_inf_all), "auclast")
})

test_that("clast_type = \"pred\" gives the predicted twins of the observed parameters", {
  # The common tier is classified on the observed basis, so the predicted twins
  # come from the common observed ones, in every context
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  for (dosing in dosing_patterns) {
    for (route in routes) {
      info <- paste(dosing, route)
      obs <-
        if (route == "iv_bolus") {
          switch(
            dosing,
            single = c("aucivinf.obs", "aucivpbext.inf.obs", "aucivpext.inf.obs", "cl.iv.inf.obs"),
            first_dose = "aucivint.inf.obs",
            multiple = "aucivint.inf.obs",
            steady_state = c("aucivint.inf.obs", "cl.ivint.inf.obs")
          )
        } else {
          switch(
            dosing,
            single = c("aucinf.obs", "aucpext.inf.obs", "cl.inf.obs"),
            first_dose = "aucint.inf.obs",
            multiple = "aucint.inf.obs",
            steady_state = c("aucint.inf.obs", "cl.int.inf.obs")
          )
        }
      params_obs <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = route))
      params_pred <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = route, clast_type = "pred"))
      expect_equal(setdiff(params_obs, params_pred), obs, info = info)
      expect_equal(setdiff(params_pred, params_obs), sort(sub("inf.obs", "inf.pred", obs, fixed = TRUE)), info = info)
      # Both choices of basis at once
      params_both <-
        params_of_all(
          pknca_interval_table(0, 24, dosing = dosing, route = route, clast_type = "pred", auc_type = "all")
        )
      prefix <- if (route == "iv_bolus") "auciv" else "auc"
      basis_last <- if (dosing == "single") paste0(prefix, "last") else character()
      basis_all <- if (dosing == "single") paste0(prefix, "all") else paste0(prefix, "int.all")
      expect_equal(setdiff(params_obs, params_both), sort(c(basis_last, obs)), info = info)
      expect_equal(
        setdiff(params_both, params_obs),
        sort(c(basis_all, sub("inf.obs", "inf.pred", obs, fixed = TRUE))),
        info = info
      )
    }
  }
  # A preset gets the same substitution
  preset_obs <- params_of_all(pknca_interval_table(0, 24, preset = "single_dose"))
  preset_pred <- params_of_all(pknca_interval_table(0, 24, preset = "single_dose", clast_type = "pred"))
  expect_equal(setdiff(preset_obs, preset_pred), c("aucinf.obs", "aucpext.inf.obs", "cl.inf.obs"))
  expect_equal(setdiff(preset_pred, preset_obs), c("aucinf.pred", "aucpext.inf.pred", "cl.inf.pred"))
  # A urine collection has no extrapolation to choose between
  expect_equal(
    params_of_all(pknca_interval_table(0, 24, sample_type = "interval", clast_type = "pred")),
    params_of_all(pknca_interval_table(0, 24, sample_type = "interval"))
  )
  # `include` and `exclude` still decide by name
  expect_true("aucinf.obs" %in% params_of_all(pknca_interval_table(0, 24, clast_type = "pred", include = "aucinf.obs")))
  expect_false("aucinf.pred" %in% params_of_all(pknca_interval_table(0, 24, clast_type = "pred", exclude = "aucinf.pred")))
})

test_that("a parameter built on the other clast_type is not given beside its twin", {
  # `aucpext.inf.*` and the multiple-dose MRT and Vss are each built on AUClast
  # or the single-dose AUCs as well as an extrapolation, so they reach the
  # chosen basis through more than one AUC
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  for (dosing in dosing_patterns) {
    for (route in routes) {
      info <- paste(dosing, route)
      params_obs <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = route, tier = "all"))
      params_pred <-
        params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = route, tier = "all", clast_type = "pred"))
      # Each parameter extrapolated from the observed last concentration has
      # exactly its predicted twin in its place
      expect_equal(grep("inf.pred", params_obs, fixed = TRUE, value = TRUE), character(), info = info)
      expect_equal(grep("inf.obs", params_pred, fixed = TRUE, value = TRUE), character(), info = info)
      expect_equal(params_pred, sort(sub("inf.obs", "inf.pred", params_obs, fixed = TRUE)), info = info)
      if (route == "iv_bolus") {
        expect_equal("aucivpbext.inf.pred" %in% params_pred, dosing == "single", info = info)
        expect_equal("aucivpext.inf.pred" %in% params_pred, dosing == "single", info = info)
        expect_equal("mrt.ivint.inf.pred" %in% params_pred, dosing != "single", info = info)
        expect_equal("vss.ivint.inf.pred" %in% params_pred, dosing == "steady_state", info = info)
      } else {
        expect_equal("aucpext.inf.pred" %in% params_pred, dosing == "single", info = info)
        expect_equal(
          c("mrt.md.inf.pred", "vss.md.inf.pred") %in% params_pred,
          rep(dosing == "steady_state", 2),
          info = info
        )
      }
    }
  }
  # Both choices of basis at once with every parameter
  params_both_all <- params_of_all(pknca_interval_table(0, 24, tier = "all", clast_type = "pred", auc_type = "all"))
  expect_true(all(c("aucall", "aucinf.pred", "aucpext.inf.pred", "cl.all", "cl.inf.pred") %in% params_both_all))
  expect_false(any(c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.last", "cl.inf.obs") %in% params_both_all))
  # Asked for by name, a twin is still given
  expect_true(
    "aucpext.inf.obs" %in% params_of_all(pknca_interval_table(0, 24, clast_type = "pred", include = "aucpext.inf.obs"))
  )
})

test_that("an interval ending at infinity gets no parameter that needs a finite end", {
  finite <- params_of_all(pknca_interval_table(0, 24, dosing = "steady_state", tier = "all"))
  infinite <- params_of_all(pknca_interval_table(0, Inf, dosing = "steady_state", tier = "all"))
  expect_true(all(c("cav.int.last", "deg.fluc", "swing", "ptr") %in% finite))
  expect_false(any(finite_interval_params() %in% infinite))
  single_infinite <- params_of_all(pknca_interval_table(0, Inf, dosing = "single", tier = "all"))
  expect_false("cav" %in% single_infinite)
  expect_true("auclast" %in% single_infinite)
})

test_that("an interval clearance named in include is calculated for any dosing over a finite interval", {
  # The dosing classification decides what is offered, not what may be asked
  # for by name.  At an infinite end an interval clearance would equal the
  # clearance (cl.int.inf.obs is cl.inf.obs), so it needs a finite end.
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (dosing in dosing_patterns) {
    expect_no_warning(
      ret <- pknca_interval_table(0, 24, dosing = dosing, include = "cl.int.inf.obs")
    )
    expect_true(any(ret$cl.int.inf.obs), info = dosing)
    expect_warning(
      ret <- pknca_interval_table(0, Inf, dosing = dosing, include = "cl.int.inf.obs"),
      regexp = "need a finite interval end, so they are not given for an interval that ends at infinity: cl.int.inf.obs",
      class = "pknca_warning_interval_include_finite_end"
    )
    expect_identical(ret$cl.int.inf.obs, rep(FALSE, nrow(ret)), info = dosing)
  }
  expect_true(
    "cl.int.inf.obs" %in% params_of(pknca_interval_table(0, 24, dosing = "steady_state", route = "extravascular"))
  )
  expect_false(
    "cl.int.inf.obs" %in% params_of(pknca_interval_table(0, Inf, dosing = "steady_state", route = "extravascular"))
  )
})

test_that("only repeated-dose parameters not built on an interval AUC are exempt from the AUC basis", {
  params <- setdiff(names(get.interval.cols()), c("start", "end"))
  exempt <- repeated_dose_on_single_dose_aucs(params)
  classification <- parameter_classification()
  on_interval_auc <- unique(unlist(auc_basis_families()[pknca_interval_auc_roots()]))
  for (p in exempt) {
    expect_false("single" %in% classification$dosing[[p]], info = p)
    expect_false(p %in% on_interval_auc, info = p)
  }
  # Multiple-dose MRT and Vss are built on the interval AUCs, so they are not
  # exempt; deg.fluc is still built on cav.last
  expect_true("deg.fluc" %in% exempt)
  expect_false(any(c(
    "mrt.md.inf.obs", "vss.md.inf.obs", "mrt.ivmd.inf.pred",
    "cl.int.inf.obs", "cl.ivint.last", "vz.int.all", "vss.int.inf.obs"
  ) %in% exempt))
  expect_error(
    repeated_dose_on_single_dose_aucs(c("cmax", "not_a_parameter")),
    regexp = "not_a_parameter",
    class = "pknca_error_invalid_parameter"
  )
})

test_that("pknca_auc_roots() matches the literal AUC and AUMC root list in order", {
  expected <- c(
    "auclast", "aucall", "aucinf.obs", "aucinf.pred",
    "aucint.last", "aucint.all", "aucint.inf.obs", "aucint.inf.pred",
    "aucivlast", "aucivall", "aucivinf.obs", "aucivinf.pred",
    "aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred",
    "aumclast", "aumcall", "aumcinf.obs", "aumcinf.pred",
    "aumcint.last", "aumcint.all", "aumcint.inf.obs", "aumcint.inf.pred",
    "aumcivlast", "aumcivall", "aumcivinf.obs", "aumcivinf.pred",
    "aumcivint.last", "aumcivint.all", "aumcivint.inf.obs", "aumcivint.inf.pred"
  )
  expect_identical(pknca_auc_roots(), expected)
  expect_false("sparse_auclast" %in% pknca_auc_roots())
})

test_that("the interval AUC roots are the AUCint and AUCivint roots and their AUMCs", {
  roots <- pknca_interval_auc_roots()
  expect_true(all(roots %in% pknca_auc_roots()))
  expect_true(all(c("aucint.last", "aucint.inf.pred", "aucivint.all", "aumcint.inf.obs", "aumcivint.last") %in% roots))
  expect_false(any(c("auclast", "aucinf.obs", "aucivlast", "aucivinf.pred", "aumclast") %in% roots))
})

test_that("a parameter included by name but dropped at an infinite end is said to be dropped", {
  expect_warning(
    ret <- pknca_interval_table(0, Inf, include = c("cav", "ctrough")),
    regexp = "need a finite interval end, so they are not given for an interval that ends at infinity: cav, ctrough",
    class = "pknca_warning_interval_include_finite_end"
  )
  expect_false(any(unlist(ret[intersect(c("cav", "ctrough"), names(ret))])))
  # The same request with a finite end gives them, silently
  expect_no_warning(ret_finite <- pknca_interval_table(0, 24, include = c("cav", "ctrough")))
  expect_true(any(ret_finite$cav) && any(ret_finite$ctrough))
  # A concept expands to what the context offers: half_life adds nothing for a
  # first dose, while naming half.life adds it; average_conc at an infinite end
  # warns naming the context parameters that were dropped
  expect_no_warning(
    ret_concept <- pknca_interval_table(0, 24, dosing = "first_dose", include = "half_life")
  )
  expect_equal(ret_concept, pknca_interval_table(0, 24, dosing = "first_dose"))
  ret_named <- pknca_interval_table(0, 24, dosing = "first_dose", include = "half.life")
  expect_equal(setdiff(params_of_all(ret_named), params_of_all(ret_concept)), "half.life")
  expect_warning(
    ret_avg_inf <- pknca_interval_table(0, Inf, include = "average_conc"),
    regexp = "need a finite interval end, so they are not given for an interval that ends at infinity: cav\\.last, cav\\.last\\.dn",
    class = "pknca_warning_interval_include_finite_end"
  )
  expect_equal(ret_avg_inf, pknca_interval_table(0, Inf))
})

test_that("a chain of imputation methods excludes what any of its methods excludes", {
  c0_only_set <- c("c0", "ratio.c0", "mr.c0")
  start_cmin_set <- c("count.conc.measured", "tfirst", "cmin", "tmin", c0_only_set)
  # Every non-empty imputation method excludes c0 and every c0-only parameter
  expect_equal(impute_exclusions("start_predose"), c("count.conc.measured", c0_only_set))
  expect_equal(impute_exclusions("start_predose_conc0"), c("count.conc.measured", c0_only_set))
  expect_equal(impute_exclusions("start_conc0"), c("count.conc.measured", c0_only_set))
  expect_equal(impute_exclusions("start_cmin"), start_cmin_set)
  expect_equal(impute_exclusions("end_conc_drop"), c("ctrough", c0_only_set))
  expect_equal(impute_exclusions(NA_character_), character(0))
  expect_equal(impute_exclusions(""), character(0))
  expect_equal(impute_exclusions(NA_character_, route = "iv_bolus"), character(0))
  # A chain is the union, in either order and with either separator or the
  # function name prefix
  expect_setequal(impute_exclusions("start_predose,start_cmin"), start_cmin_set)
  expect_setequal(impute_exclusions("start_cmin,start_predose"), start_cmin_set)
  expect_setequal(impute_exclusions("start_predose start_cmin"), start_cmin_set)
  expect_setequal(
    impute_exclusions("PKNCA_impute_method_start_predose, PKNCA_impute_method_start_cmin"),
    start_cmin_set
  )
  expect_setequal(impute_exclusions("PKNCA_impute_method_start_cmin"), start_cmin_set)
  expect_setequal(
    impute_exclusions("start_predose,start_cmin"),
    start_cmin_set
  )
  expect_setequal(
    impute_exclusions("start_predose,end_conc_drop"),
    c("count.conc.measured", "ctrough", c0_only_set)
  )
  # An unknown method excludes only the c0-only parameters here, and the chain
  # is refused where every method is checked, as an unknown single method is
  expect_equal(impute_exclusions("start_misspelled"), c0_only_set)
  expect_setequal(impute_exclusions("start_cmin,start_misspelled"), start_cmin_set)
  expect_error(assert_impute_method("start_misspelled"), class = "pknca_error_impute_funs_not_found")
  expect_error(assert_impute_method("start_cmin,start_misspelled"), class = "pknca_error_impute_funs_not_found")
})

test_that("the interval table splits a chain's rows as it splits its methods' rows", {
  chain <-
    pknca_interval_table(
      24, 48, dosing = "multiple", route = "extravascular", tier = "all",
      impute = "start_predose,start_cmin"
    )
  single <-
    pknca_interval_table(
      24, 48, dosing = "multiple", route = "extravascular", tier = "all",
      impute = "start_cmin"
    )
  # The union for the chain is start_cmin's set, so the rows are the same but
  # for the imputation named on them
  single$impute[!is.na(single$impute)] <- "start_predose,start_cmin"
  expect_equal(chain, single)
  cmin_row <- which(unlist(chain[, "cmin"]) %in% TRUE)
  expect_true(is.na(chain$impute[cmin_row]))
  auc_row <- which(unlist(chain[, "aucint.last"]) %in% TRUE)
  expect_equal(chain$impute[auc_row], "start_predose,start_cmin")
})

test_that("infusion interval tables exclude C0-based bolus-only parameters while keeping plain IV MRT/Vss", {
  classification <- PKNCA:::parameter_classification()
  bolus_only <-
    names(classification$route)[
      vapply(classification$route, identical, TRUE, y = "iv_bolus")
    ]
  single_bolus_duration <- c("mrt.iv.all", "vss.iv.all", "kel.iv.all", "thalf.eff.iv.all")
  ss_bolus_duration <- c(
    "mrt.ivint.all", "vss.ivint.all", "kel.ivint.all", "thalf.eff.ivint.all",
    "mrt.ivint.inf.obs", "vss.ivint.inf.obs", "kel.ivint.inf.obs", "thalf.eff.ivint.inf.obs"
  )

  single_inf <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_infusion", tier = "all", auc_type = "all")
  )
  expect_equal(intersect(single_inf, bolus_only), character(0))
  expect_true(all(c("mrt.iv.inf.obs", "vss.iv.inf.obs") %in% single_inf))

  single_bolus <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_bolus", tier = "all", auc_type = "all")
  )
  # Bolus uses the C0-back-extrapolated family and excludes plain AUCs/CL
  expect_true(all(c(single_bolus_duration, "aucivall", "cl.iv.inf.obs", "vz.iv.inf.obs") %in% single_bolus))
  expect_false(any(c("aucall", "auclast", "cl.inf.obs") %in% single_bolus))
  # MRT and Vss to infinity use the C0 basis for a bolus, so they are offered
  # alongside the C0-back-extrapolated AUCs; mrt.iv.last / vss.iv.last are
  # offered when auc_type = "last"
  expect_true(all(c("mrt.iv.inf.obs", "vss.iv.inf.obs") %in% single_bolus))
  expect_false(any(c("mrt.iv.last", "vss.iv.last") %in% single_bolus))
  single_bolus_last <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_bolus", tier = "all", auc_type = "last")
  )
  expect_true(
    all(c("mrt.iv.last", "mrt.iv.inf.obs", "vss.iv.last", "vss.iv.inf.obs") %in% single_bolus_last)
  )
  expect_false(any(c("mrt.iv.all", "vss.iv.all") %in% single_bolus_last))

  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (inf_route in c("iv_infusion", "iv_continuous_infusion")) {
    for (dosing in dosing_patterns) {
      offered <- params_of_all(
        pknca_interval_table(0, 24, dosing, route = inf_route, tier = "all", auc_type = "all")
      )
      expect_equal(
        intersect(offered, bolus_only),
        character(0),
        info = paste(inf_route, dosing)
      )
    }
  }

  ss_bolus <- params_of_all(
    pknca_interval_table(0, 24, "steady_state", route = "iv_bolus", tier = "all", auc_type = "all")
  )
  expect_true(all(c(ss_bolus_duration, "mrt.ivmd.inf.obs", "vss.ivmd.inf.obs") %in% ss_bolus))
  ss_bolus_pred <- params_of_all(
    pknca_interval_table(0, 24, "steady_state", route = "iv_bolus", tier = "all", clast_type = "pred")
  )
  expect_true(all(c("mrt.ivmd.inf.pred", "vss.ivmd.inf.pred") %in% ss_bolus_pred))
  expect_false(any(c("mrt.ivmd.inf.obs", "vss.ivmd.inf.obs") %in% ss_bolus_pred))
})

test_that("IV bolus c0 is back-extrapolated rather than imputed at steady state and multiple dosing", {
  d_post <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  expected_c0 <- pk.calc.c0(conc = d_post$conc, time = d_post$time)
  expect_equal(expected_c0, 100)

  # Steady-state profile with a predose trough before dose time 0
  d_ss <- rbind(data.frame(id = 1, time = -0.1, conc = 2), d_post)
  o_conc_ss <- PKNCAconc(d_ss, conc ~ time | id)
  o_dose <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )
  iv_ss <- pknca_interval_table(0, 8, dosing = "steady_state", route = "iv_bolus")
  res_ss <- as.data.frame(pk.nca(PKNCAdata(o_conc_ss, o_dose, intervals = iv_ss)))
  c0_ss <- res_ss[res_ss$PPTESTCD == "c0", ]
  expect_equal(c0_ss$PPORRES, expected_c0)
  expect_true(is.na(c0_ss$impute))

  # Multiple-dose profile with start_cmin imputation (minimum is 0.7)
  o_conc_mult <- PKNCAconc(d_post, conc ~ time | id)
  iv_mult <- pknca_interval_table(0, 8, dosing = "multiple", route = "iv_bolus")
  res_mult <- as.data.frame(pk.nca(PKNCAdata(o_conc_mult, o_dose, intervals = iv_mult)))
  c0_mult <- res_mult[res_mult$PPTESTCD == "c0", ]
  expect_equal(c0_mult$PPORRES, expected_c0)
  expect_true(is.na(c0_mult$impute))

  # Single-dose behaviour: c0 is requested on the unimputed row and also
  # computed unimputed as a dependency of aucivlast/aucivinf.obs on the imputed
  # row
  iv_single <- pknca_interval_table(0, 8, dosing = "single", route = "iv_bolus")
  o_res_single <- pk.nca(PKNCAdata(o_conc_ss, o_dose, intervals = iv_single))
  res_single_req <- as.data.frame(o_res_single, filter_requested = TRUE)
  c0_single <- res_single_req[res_single_req$PPTESTCD == "c0", ]
  expect_equal(c0_single$PPORRES, expected_c0)
  expect_true(is.na(c0_single$impute))
  res_single_all <- as.data.frame(o_res_single)
  expect_true(all(res_single_all$PPORRES[res_single_all$PPTESTCD == "c0"] == expected_c0))
})

test_that("steady-state interval table selects multiple-dose MRT and Vss on the interval AUC basis", {
  ss_obs_last <- params_of_all(
    pknca_interval_table(0, 24, dosing = "steady_state", tier = "all", auc_type = "last", clast_type = "obs")
  )
  ss_obs_all <- params_of_all(
    pknca_interval_table(0, 24, dosing = "steady_state", tier = "all", auc_type = "all", clast_type = "obs")
  )
  ss_pred_all <- params_of_all(
    pknca_interval_table(0, 24, dosing = "steady_state", tier = "all", auc_type = "all", clast_type = "pred")
  )
  expect_true(all(c("mrt.md.inf.obs", "vss.md.inf.obs") %in% ss_obs_last))
  expect_true(all(c("mrt.md.inf.obs", "vss.md.inf.obs") %in% ss_obs_all))
  expect_false(any(c("mrt.md.inf.pred", "vss.md.inf.pred") %in% ss_obs_all))
  expect_true(all(c("mrt.md.inf.pred", "vss.md.inf.pred") %in% ss_pred_all))
  expect_false(any(c("mrt.md.inf.obs", "vss.md.inf.obs") %in% ss_pred_all))
  # Not offered for non-steady-state multiple dosing
  mult_obs <- params_of_all(
    pknca_interval_table(0, 24, dosing = "multiple", tier = "all")
  )
  expect_false(any(c("mrt.md.inf.obs", "vss.md.inf.obs") %in% mult_obs))
})

test_that("IV bolus default pk.nca() uses C0-back-extrapolated AUC and CL while infusion keeps plain family", {
  d <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  cc <- PKNCAconc(d, conc ~ time | id)

  # IV bolus (duration = 0): default intervals request aucivlast / cl.iv.inf.obs,
  # not plain auclast / cl.inf.obs
  dd_bolus <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )
  dat_bolus <- PKNCAdata(cc, dd_bolus)
  bolus_params <- params_of_all(dat_bolus$intervals)
  expect_true(all(c("aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs", "cl.iv.inf.obs", "c0") %in% bolus_params))
  expect_false(any(c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs") %in% bolus_params))

  o_res_bolus <- pk.nca(dat_bolus)
  res_bolus <- as.data.frame(o_res_bolus)
  res_bolus_req <- as.data.frame(o_res_bolus, filter_requested = TRUE)
  expect_false("aucpext.inf.obs" %in% res_bolus$PPTESTCD)
  expect_false(any(c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs") %in% res_bolus_req$PPTESTCD))
  val_bolus <- stats::setNames(res_bolus_req$PPORRES, res_bolus_req$PPTESTCD)
  lambda_z_bolus <- res_bolus$PPORRES[res_bolus$PPTESTCD == "lambda.z"]

  # Exact expected value: log-linear back-extrapolated C0 segment [0, 0.25] plus
  # lin-up/log-down trapezoids over the observed samples [0.25, 8]
  c0_expected <- exp(log(80) - (log(64) - log(80)) / (0.5 - 0.25) * 0.25)
  seg0 <- (c0_expected - 80) / log(c0_expected / 80) * 0.25
  obs_segs <- (d$conc[-nrow(d)] - d$conc[-1]) /
    log(d$conc[-nrow(d)] / d$conc[-1]) * diff(d$time)
  expected_aucivlast <- seg0 + sum(obs_segs)
  expected_aucivinf_obs <- expected_aucivlast + 0.7 / lambda_z_bolus
  expected_aucivpext_obs <- 100 * (1 - expected_aucivlast / expected_aucivinf_obs)
  expected_cl_iv <- 100 / expected_aucivinf_obs

  expect_equal(val_bolus[["c0"]], c0_expected, tolerance = 1e-6)
  expect_equal(val_bolus[["aucivlast"]], expected_aucivlast, tolerance = 1e-6)
  expect_equal(val_bolus[["aucivlast"]], 117.1528, tolerance = 1e-3)
  expect_equal(
    val_bolus[["aucivpext.inf.obs"]],
    100 * (1 - val_bolus[["aucivlast"]] / val_bolus[["aucivinf.obs"]]),
    tolerance = 1e-12
  )
  expect_equal(val_bolus[["aucivpext.inf.obs"]], expected_aucivpext_obs, tolerance = 1e-6)
  expect_equal(val_bolus[["aucivpext.inf.obs"]], 0.983655, tolerance = 1e-5)
  expect_equal(val_bolus[["cl.iv.inf.obs"]], expected_cl_iv, tolerance = 1e-6)
  expect_equal(val_bolus[["cl.iv.inf.obs"]], 0.845, tolerance = 1e-3)

  # Same data as an IV infusion (duration = 1): keeps plain auclast / cl.inf.obs
  dd_inf <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 1
  )
  dat_inf <- PKNCAdata(cc, dd_inf)
  inf_params <- params_of_all(dat_inf$intervals)
  expect_true(all(c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs", "ceoi") %in% inf_params))
  expect_false(any(c("aucivlast", "aucivinf.obs", "cl.iv.inf.obs", "c0") %in% inf_params))
  res_inf <- as.data.frame(pk.nca(dat_inf))
  val_inf <- stats::setNames(res_inf$PPORRES, res_inf$PPTESTCD)
  expect_equal(val_inf[["auclast"]], 0.5 * 0.25 * 80 + sum(obs_segs), tolerance = 1e-6)
  expect_equal(val_inf[["cl.inf.obs"]], 100 / val_inf[["aucinf.obs"]], tolerance = 1e-6)
})

test_that("pknca_interval_table() returns exact AUC/CL/Vz sets for route = 'iv_bolus' across dosings", {
  # Exact AUC, CL, and Vz parameter names at common and all tiers
  expected_common <- list(
    single = c("aucivlast", "aucivinf.obs", "cl.iv.inf.obs"),
    first_dose = "aucivint.inf.obs",
    multiple = "aucivint.inf.obs",
    steady_state = c("aucivint.inf.obs", "cl.ivint.inf.obs")
  )
  expected_all <- list(
    single = c("aucivlast", "aucivinf.obs", "cl.iv.last", "cl.iv.inf.obs", "vz.iv.last", "vz.iv.inf.obs"),
    first_dose = c("aucivint.last", "aucivint.inf.obs"),
    multiple = c("aucivint.last", "aucivint.inf.obs"),
    steady_state = c(
      "aucivint.last", "aucivint.inf.obs",
      "cl.ivint.last", "cl.ivint.inf.obs",
      "vz.ivint.last", "vz.ivint.inf.obs"
    )
  )
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (dosing in dosing_patterns) {
    common_params <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = "iv_bolus"))
    common_mask <- grepl("^(auc|cl\\.|vz\\.)", common_params) & !grepl("above|pext|pbext", common_params)
    expect_setequal(common_params[common_mask], expected_common[[dosing]])

    all_params <- params_of_all(pknca_interval_table(0, 24, dosing = dosing, route = "iv_bolus", tier = "all"))
    all_mask <- grepl("^(auc|cl\\.|vz\\.)", all_params) & !grepl("above|pext|pbext", all_params)
    expect_setequal(all_params[all_mask], expected_all[[dosing]])
  }

  # Plain parameters are still reachable via include =
  with_plain <- pknca_interval_table(
    0, 24, dosing = "single", route = "iv_bolus",
    include = c("auclast", "cl.inf.obs")
  )
  expect_true(all(c("auclast", "cl.inf.obs", "aucivlast", "cl.iv.inf.obs") %in% params_of_all(with_plain)))
})

test_that("sparse IV bolus intervals with default imputation calculate C0-back-extrapolated parameters", {
  d_sp <- data.frame(
    id = rep(1:3, each = 6),
    time = rep(c(0.25, 0.5, 1, 2, 4, 8), 3),
    conc = c(
      80, 64, 41, 17, 3.4, 0.7,
      82, 62, 40, 18, 3.2, 0.8,
      78, 66, 42, 16, 3.6, 0.6
    )
  )
  cc_sp <- PKNCAconc(d_sp, conc ~ time | id, sparse = TRUE)
  dd_sp <- PKNCAdose(
    data.frame(id = 1:3, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )
  dat_sp <- PKNCAdata(cc_sp, dd_sp)
  expect_equal(
    as.data.frame(dat_sp$intervals),
    pknca_interval_table(0, Inf, dosing = "single", route = "iv_bolus", sparse = TRUE),
    ignore_attr = "row.names"
  )
  expect_equal(dat_sp$intervals$impute, c(NA_character_, "start_predose_conc0"))
  res_sp <- as.data.frame(suppressMessages(pk.nca(dat_sp)))
  val_sp <- stats::setNames(res_sp$PPORRES, res_sp$PPTESTCD)
  expect_equal(val_sp[["c0"]], 100, tolerance = 1e-6)
  expect_false(is.na(val_sp[["aucivlast"]]))
  expect_false(is.na(val_sp[["aucivlast_se"]]))
  expect_false(is.na(val_sp[["aucivinf.obs"]]))
  expect_false(is.na(val_sp[["aucivinf.obs_se"]]))
  expect_identical(val_sp[["aucivpbext.inf.obs"]], NA_real_)
  expect_identical(
    res_sp$exclude[res_sp$PPTESTCD == "aucivpbext.inf.obs"],
    auciv_pbext_no_t0_reason
  )
  expect_equal(
    val_sp[["aucivpext.inf.obs"]],
    100 * (1 - val_sp[["aucivlast"]] / val_sp[["aucivinf.obs"]]),
    tolerance = 1e-12
  )
  expect_equal(val_sp[["cl.iv.inf.obs"]], 100 / val_sp[["aucivinf.obs"]], tolerance = 1e-6)
})

test_that("context_auc_basis() switches roots by route, dosing, auc_type, and clast_type", {
  expect_equal(
    context_auc_basis("single", "obs", "last", "iv_bolus"),
    c("aucivlast", "aucivinf.obs", "aumcivlast", "aumcivinf.obs")
  )
  expect_equal(
    context_auc_basis("single", "pred", "all", "iv_bolus"),
    c("aucivall", "aucivinf.pred", "aumcivall", "aumcivinf.pred")
  )
  for (dosing in c("first_dose", "multiple", "steady_state")) {
    expect_equal(
      context_auc_basis(dosing, "obs", "last", "iv_bolus"),
      c("aucivint.last", "aucivint.inf.obs", "aumcivint.last", "aumcivint.inf.obs"),
      info = dosing
    )
    expect_equal(
      context_auc_basis(dosing, "pred", "all", "iv_bolus"),
      c("aucivint.all", "aucivint.inf.pred", "aumcivint.all", "aumcivint.inf.pred"),
      info = dosing
    )
  }
  for (r in c("extravascular", "iv_infusion", "iv_continuous_infusion")) {
    expect_equal(
      context_auc_basis("single", "obs", "last", r),
      c("auclast", "aucinf.obs", "aumclast", "aumcinf.obs"),
      info = r
    )
    expect_equal(
      context_auc_basis("steady_state", "obs", "last", r),
      c("aucint.last", "aucint.inf.obs", "aumcint.last", "aumcint.inf.obs"),
      info = r
    )
  }
})

pknca_test_tbl_by_route <- function(auc) {
  auc * 2
}

test_that("pknca_interval_table() selects by_route parameters using the table's route", {
  local_interval_cols()
  base_bolus_last <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_bolus", tier = "all", auc_type = "last")
  )
  base_bolus_all <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_bolus", tier = "all", auc_type = "all")
  )
  base_inf_last <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_infusion", tier = "all", auc_type = "last")
  )
  base_inf_all <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_infusion", tier = "all", auc_type = "all")
  )

  assign("pknca_test_tbl_by_route", pknca_test_tbl_by_route, envir = globalenv())
  withr::defer(rm("pknca_test_tbl_by_route", envir = globalenv()))

  # Uses auclast on non-bolus routes and aucivlast on iv_bolus
  add.interval.col(
    "pknca_test_tbl_br_auc",
    FUN = "pknca_test_tbl_by_route",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test table route AUC",
    desc = "Test table route AUC",
    formalsmap = list(auc = "auclast"),
    depends = "auclast",
    selection = list(concept = "auc"),
    by_route = list(
      iv_bolus = list(
        formalsmap = list(auc = "aucivlast"),
        depends = "aucivlast"
      )
    )
  )
  # Uses cmax (no AUC) on non-bolus routes and aucivlast on iv_bolus
  add.interval.col(
    "pknca_test_tbl_br_cmax",
    FUN = "pknca_test_tbl_by_route",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test table route Cmax",
    desc = "Test table route Cmax",
    formalsmap = list(auc = "cmax"),
    depends = "cmax",
    selection = list(concept = "peak_conc"),
    by_route = list(
      iv_bolus = list(
        formalsmap = list(auc = "aucivlast"),
        depends = "aucivlast"
      )
    )
  )

  # Offered on both iv_bolus and iv_infusion when auc_type = "last", not "all";
  # pknca_test_tbl_br_cmax is not AUC-basis-dependent on non-bolus routes so it
  # stays offered on iv_infusion even with auc_type = "all".
  bolus_last <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_bolus", tier = "all", auc_type = "last")
  )
  bolus_all <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_bolus", tier = "all", auc_type = "all")
  )
  inf_last <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_infusion", tier = "all", auc_type = "last")
  )
  inf_all <- params_of_all(
    pknca_interval_table(0, 24, "single", route = "iv_infusion", tier = "all", auc_type = "all")
  )
  expect_equal(
    sort(bolus_last),
    sort(c(base_bolus_last, "pknca_test_tbl_br_auc", "pknca_test_tbl_br_cmax"))
  )
  expect_equal(sort(bolus_all), sort(base_bolus_all))
  expect_equal(
    sort(inf_last),
    sort(c(base_inf_last, "pknca_test_tbl_br_auc", "pknca_test_tbl_br_cmax"))
  )
  expect_equal(
    sort(inf_all),
    sort(c(base_inf_all, "pknca_test_tbl_br_cmax"))
  )
})

test_that("bolus interval tables place CL, Vz, MRT, and Vss on the auciv dependency chain", {
  families_bolus <- PKNCA:::auc_basis_families(route = "iv_bolus")
  iv_roots <- grep("^au(m)?civ", names(families_bolus), value = TRUE)
  on_auciv_bolus <- unique(unlist(families_bolus[iv_roots], use.names = FALSE))

  families_inf <- PKNCA:::auc_basis_families(route = "iv_infusion")
  on_auciv_inf <- unique(unlist(families_inf[iv_roots], use.names = FALSE))

  single_bolus <- params_of_all(
    pknca_interval_table(0, Inf, dosing = "single", route = "iv_bolus", tier = "all")
  )
  single_check <- c(
    "cl.iv.last", "cl.iv.inf.obs",
    "vz.iv.last", "vz.iv.inf.obs",
    "mrt.iv.last", "mrt.iv.inf.obs",
    "vss.iv.last", "vss.iv.inf.obs"
  )
  for (p in single_check) {
    expect_true(p %in% single_bolus, info = p)
    expect_true(p %in% on_auciv_bolus, info = p)
  }

  ss_bolus <- params_of_all(
    pknca_interval_table(0, 24, dosing = "steady_state", route = "iv_bolus", tier = "all")
  )
  ss_check <- c(
    "cl.ivint.last", "cl.ivint.inf.obs",
    "vz.ivint.last", "vz.ivint.inf.obs",
    "mrt.ivint.last", "mrt.ivint.inf.obs", "mrt.ivmd.inf.obs",
    "vss.ivint.last", "vss.ivint.inf.obs", "vss.ivmd.inf.obs"
  )
  for (p in ss_check) {
    expect_true(p %in% ss_bolus, info = p)
    expect_true(p %in% on_auciv_bolus, info = p)
  }

  # On an infusion, route-switching MRT and Vss are NOT on the auciv chain
  for (p in c(
    "mrt.iv.last", "mrt.iv.inf.obs", "vss.iv.last", "vss.iv.inf.obs",
    "mrt.ivmd.inf.obs", "vss.ivmd.inf.obs"
  )) {
    expect_false(p %in% on_auciv_inf, info = p)
  }
})

test_that("pknca_interval_table() places every c0-only parameter on the impute = NA row", {
  tbl <- pknca_interval_table(
    0, 24,
    dosing = "single",
    route = "iv_bolus",
    include = c("ratio.c0", "mr.c0")
  )
  expect_equal(nrow(tbl), 2L)
  expect_equal(tbl$start, c(0, 0))
  expect_equal(tbl$end, c(24, 24))
  expect_equal(tbl$impute, c(NA_character_, "start_predose_conc0"))
  expect_equal(params_of(tbl, 1), c("c0", "mr.c0", "ratio.c0"))
  expect_equal(
    params_of(tbl, 2),
    sort(c(
      "aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs",
      "cl.iv.inf.obs", "cmax", "tmax", "count.conc", "half.life"
    ))
  )
  # Exact values of the key columns on both rows
  expect_equal(
    tbl[, c("start", "end", "impute", "c0", "ratio.c0", "mr.c0", "aucivlast")],
    data.frame(
      start = c(0, 0),
      end = c(24, 24),
      impute = c(NA_character_, "start_predose_conc0"),
      c0 = c(TRUE, FALSE),
      ratio.c0 = c(TRUE, FALSE),
      mr.c0 = c(TRUE, FALSE),
      aucivlast = c(FALSE, TRUE)
    ),
    ignore_attr = "row.names"
  )

  # Across every dosing pattern, c0-only parameters sit on the impute = NA row
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (dosing in dosing_patterns) {
    ret_d <- pknca_interval_table(
      0, 24,
      dosing = dosing,
      route = "iv_bolus",
      include = c("ratio.c0", "mr.c0")
    )
    expect_equal(nrow(ret_d), 2L, info = dosing)
    expect_true(is.na(ret_d$impute[1]), info = dosing)
    expect_equal(params_of(ret_d, 1), c("c0", "mr.c0", "ratio.c0"), info = dosing)
    expect_equal(
      intersect(params_of(ret_d, 2), c("c0", "mr.c0", "ratio.c0")),
      character(0),
      info = dosing
    )
  }

  # When imputation is turned off, all parameters share a single row without an
  # impute column
  tbl_no_imp <- pknca_interval_table(
    0, 24,
    dosing = "single",
    route = "iv_bolus",
    include = c("ratio.c0", "mr.c0"),
    impute = NA
  )
  expect_equal(nrow(tbl_no_imp), 1L)
  expect_false("impute" %in% names(tbl_no_imp))
  expect_true(all(c("c0", "mr.c0", "ratio.c0", "aucivlast") %in% params_of(tbl_no_imp, 1)))

  # When only c0-only parameters remain, the single row has no impute column
  tbl_only_c0 <- pknca_interval_table(
    0, 24,
    dosing = "single",
    route = "iv_bolus",
    include = c("ratio.c0", "mr.c0"),
    exclude = c(
      "aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs",
      "cl.iv.inf.obs", "cmax", "tmax", "count.conc", "half.life"
    )
  )
  expect_equal(nrow(tbl_only_c0), 1L)
  expect_false("impute" %in% names(tbl_only_c0))
  expect_equal(params_of(tbl_only_c0, 1), c("c0", "mr.c0", "ratio.c0"))

  # A newly registered parameter that depends only on c0 is picked up via
  # c0_only_params() without maintaining a separate list, and a route-specific
  # c0-only dependency is excluded only on that route
  local_interval_cols()
  assign("pknca_test_tbl_by_route", pknca_test_tbl_by_route, envir = globalenv())
  withr::defer(rm("pknca_test_tbl_by_route", envir = globalenv()))

  add.interval.col(
    "pknca_test_c0_only_tbl",
    FUN = "pk.calc.dn",
    values = c(FALSE, TRUE),
    unit_type = "conc_dosenorm",
    pretty_name = "Test C0 only",
    desc = "Test parameter depending on c0 alone",
    depends = "c0",
    formalsmap = list(parameter = "c0"),
    selection = list(concept = "initial_conc")
  )
  add.interval.col(
    "pknca_test_c0_route_tbl",
    FUN = "pknca_test_tbl_by_route",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test route C0 only",
    desc = "Test route-specific c0-only parameter",
    depends = "auclast",
    formalsmap = list(auc = "auclast"),
    selection = list(concept = "auc"),
    by_route = list(
      iv_bolus = list(
        depends = "c0",
        formalsmap = list(auc = "c0")
      )
    )
  )

  tbl_custom_bolus <- pknca_interval_table(
    0, 24,
    dosing = "single",
    route = "iv_bolus",
    include = c("pknca_test_c0_only_tbl", "pknca_test_c0_route_tbl")
  )
  expect_equal(nrow(tbl_custom_bolus), 2L)
  expect_equal(tbl_custom_bolus$impute, c(NA_character_, "start_predose_conc0"))
  expect_equal(
    params_of(tbl_custom_bolus, 1),
    sort(c("c0", "pknca_test_c0_only_tbl", "pknca_test_c0_route_tbl"))
  )

  tbl_custom_inf <- pknca_interval_table(
    0, 24,
    dosing = "single",
    route = "iv_infusion",
    include = "pknca_test_c0_route_tbl"
  )
  expect_equal(nrow(tbl_custom_inf), 1L)
  expect_equal(tbl_custom_inf$impute, "start_predose_conc0")
  expect_true("pknca_test_c0_route_tbl" %in% params_of(tbl_custom_inf, 1))
})

test_that("pknca_interval_context() and pknca_interval_rows() handle mixed ends, extras, and degenerate inputs", {
  # Cache key distinguishes NA from literal string "NA"
  expect_false(
    identical(
      PKNCA:::pknca_interval_context_key(
        "single", "extravascular", "spot", FALSE, "common",
        NA_character_, "obs", "last"
      ),
      PKNCA:::pknca_interval_context_key(
        "single", "extravascular", "spot", FALSE, "common",
        "NA", "obs", "last"
      )
    )
  )

  # Repeated context calls return identical cached templates
  ctx1 <- PKNCA:::pknca_interval_context(
    dosing = "single", route = "iv_bolus", impute = NULL
  )
  ctx2 <- PKNCA:::pknca_interval_context(
    dosing = "single", route = "iv_bolus", impute = "start_predose_conc0"
  )
  expect_identical(ctx1, ctx2)

  # Mixed finite and infinite ends with extra columns on extravascular and IV bolus
  mixed_ev <- pknca_interval_table(
    start = c(0, 24),
    end = c(24, Inf),
    dosing = "steady_state",
    route = "extravascular",
    treatment = c("A", "B")
  )
  expect_equal(nrow(mixed_ev), 2L)
  expect_equal(mixed_ev$start, c(0, 24))
  expect_equal(mixed_ev$end, c(24, Inf))
  expect_equal(mixed_ev$treatment, c("A", "B"))
  expect_identical(mixed_ev$aucint.inf.obs, c(TRUE, FALSE))
  expect_identical(mixed_ev$cl.int.inf.obs, c(TRUE, FALSE))
  expect_identical(mixed_ev$cmax, c(TRUE, TRUE))
  expect_equal(mixed_ev$impute, c("start_predose", "start_predose"))

  mixed_iv <- pknca_interval_table(
    start = c(0, 24),
    end = c(24, Inf),
    dosing = "steady_state",
    route = "iv_bolus",
    treatment = c("A", "B")
  )
  expect_equal(nrow(mixed_iv), 4L)
  expect_equal(mixed_iv$start, c(0, 0, 24, 24))
  expect_equal(mixed_iv$end, c(24, 24, Inf, Inf))
  expect_equal(mixed_iv$treatment, c("A", "A", "B", "B"))
  expect_equal(
    mixed_iv$impute,
    c(NA_character_, "start_predose", NA_character_, "start_predose")
  )
  expect_identical(mixed_iv$c0, c(TRUE, FALSE, TRUE, FALSE))
  expect_identical(mixed_iv$aucivint.inf.obs, c(FALSE, TRUE, FALSE, FALSE))

  # Mixed finite/infinite where the infinite interval drops every parameter
  all_single_common <- c(
    "auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs",
    "cmax", "tmax", "count.conc", "half.life"
  )
  expect_warning(
    mixed_drop <- pknca_interval_table(
      start = c(0, 24),
      end = c(24, Inf),
      dosing = "single",
      exclude = all_single_common,
      include = "ctrough",
      treatment = c("A", "B")
    ),
    class = "pknca_warning_interval_include_finite_end"
  )
  expect_equal(nrow(mixed_drop), 1L)
  expect_equal(mixed_drop$start, 0)
  expect_equal(mixed_drop$end, 24)
  expect_equal(mixed_drop$treatment, "A")
  expect_identical(mixed_drop$ctrough, TRUE)

  # All-infinite ends dropping every parameter signal an error
  expect_warning(
    expect_error(
      pknca_interval_table(
        start = 0,
        end = Inf,
        dosing = "single",
        exclude = all_single_common,
        include = "ctrough"
      ),
      class = "pknca_error_interval_nothing_remains"
    ),
    class = "pknca_warning_interval_include_finite_end"
  )

  # Multiple infinite ends replicate cleanly
  multi_inf <- pknca_interval_table(
    start = c(0, 24),
    end = c(Inf, Inf),
    dosing = "single",
    route = "iv_bolus",
    impute = NA_character_,
    period = c(1L, 2L)
  )
  expect_equal(nrow(multi_inf), 2L)
  expect_equal(multi_inf$start, c(0, 24))
  expect_equal(multi_inf$end, c(Inf, Inf))
  expect_equal(multi_inf$period, c(1L, 2L))
  expect_false("impute" %in% names(multi_inf))
  expect_identical(multi_inf$c0, c(TRUE, TRUE))

  # Secondary linkage columns passed via ... are validated
  expect_error(
    pknca_interval_table(
      0, 24,
      dosing = "single",
      include = "ratio.cmax",
      interval_id = "id1",
      ratio.cmax_ref = "missing_id"
    ),
    class = "pknca_error_secondary_ref_unknown"
  )

  # Degenerate bounds still error with classed interval bound errors
  expect_error(
    pknca_interval_table(24, 24),
    class = "pknca_error_interval_end_not_after_start"
  )
  expect_error(
    pknca_interval_table(0, -Inf),
    class = "pknca_error_interval_end_invalid"
  )
  expect_null(
    PKNCA:::pknca_interval_template(
      params = character(0),
      excluded_from_impute = character(0),
      impute = NA_character_,
      all_intervals = get.interval.cols()
    )
  )
})

test_that("pknca_interval_table() preserves difftime, Date, and POSIXct bounds", {
  # difftime: all finite, all infinite, and mixed finite/infinite ends
  dt_start <- as.difftime(c(0, 24), units = "hours")
  dt_end_fin <- as.difftime(c(24, 48), units = "hours")
  dt_end_inf <- as.difftime(c(Inf, Inf), units = "hours")
  dt_end_mix <- as.difftime(c(24, Inf), units = "hours")

  ret_dt_fin <- pknca_interval_table(dt_start, dt_end_fin)
  expect_identical(ret_dt_fin$start, dt_start)
  expect_identical(ret_dt_fin$end, dt_end_fin)

  ret_dt_inf <- pknca_interval_table(dt_start, dt_end_inf)
  expect_identical(ret_dt_inf$start, dt_start)
  expect_identical(ret_dt_inf$end, dt_end_inf)

  ret_dt_mix <- pknca_interval_table(dt_start, dt_end_mix)
  expect_identical(ret_dt_mix$start, dt_start)
  expect_identical(ret_dt_mix$end, dt_end_mix)

  ret_dt_single <- pknca_interval_table(as.difftime(0, units = "hours"), dt_end_mix)
  expect_identical(ret_dt_single$start, as.difftime(c(0, 0), units = "hours"))
  expect_identical(ret_dt_single$end, dt_end_mix)

  dt_start_mins <- as.difftime(c(0, 1440), units = "mins")
  ret_dt_units <- pknca_interval_table(dt_start_mins, dt_end_mix)
  expect_identical(ret_dt_units$start, dt_start_mins)
  expect_identical(ret_dt_units$end, dt_end_mix)

  ret_dt_bolus <- pknca_interval_table(
    dt_start,
    dt_end_mix,
    dosing = "steady_state",
    route = "iv_bolus",
    treatment = c("A", "B")
  )
  expect_identical(ret_dt_bolus$start, as.difftime(c(0, 0, 24, 24), units = "hours"))
  expect_identical(ret_dt_bolus$end, as.difftime(c(24, 24, Inf, Inf), units = "hours"))
  expect_identical(ret_dt_bolus$treatment, c("A", "A", "B", "B"))
  expect_identical(ret_dt_bolus$c0, c(TRUE, FALSE, TRUE, FALSE))
  expect_identical(ret_dt_bolus$aucivint.inf.obs, c(FALSE, TRUE, FALSE, FALSE))

  # Date: all finite and numeric infinite ends (Date Inf is invalid)
  d_start <- as.Date(c("2026-01-01", "2026-01-02"))
  d_end_fin <- as.Date(c("2026-01-02", "2026-01-03"))

  ret_d_fin <- pknca_interval_table(d_start, d_end_fin)
  expect_identical(ret_d_fin$start, d_start)
  expect_identical(ret_d_fin$end, d_end_fin)

  ret_d_single <- pknca_interval_table(as.Date("2026-01-01"), as.Date("2026-01-02"))
  expect_identical(ret_d_single$start, as.Date("2026-01-01"))
  expect_identical(ret_d_single$end, as.Date("2026-01-02"))

  ret_d_inf <- pknca_interval_table(d_start, c(Inf, Inf))
  expect_identical(ret_d_inf$start, d_start)
  expect_identical(ret_d_inf$end, c(Inf, Inf))

  d_inf <- as.Date(Inf, origin = "1970-01-01")
  expect_error(
    pknca_interval_table(d_start, c(d_inf, d_inf)),
    class = "pknca_error_interval_end_invalid"
  )
  expect_error(
    pknca_interval_table(d_start, c(as.Date("2026-01-02"), d_inf)),
    class = "pknca_error_interval_end_invalid"
  )

  # POSIXct: all finite, all infinite (POSIXct Inf and numeric Inf), and mixed
  p_start <- as.POSIXct(
    c("2026-01-01 00:00:00", "2026-01-02 00:00:00"),
    tz = "UTC"
  )
  p_end_fin <- as.POSIXct(
    c("2026-01-02 00:00:00", "2026-01-03 00:00:00"),
    tz = "UTC"
  )
  p_inf <- as.POSIXct(Inf, origin = "1970-01-01", tz = "UTC")
  p_end_inf <- c(p_inf, p_inf)
  p_end_mix <- c(as.POSIXct("2026-01-02 00:00:00", tz = "UTC"), p_inf)

  ret_p_fin <- pknca_interval_table(p_start, p_end_fin)
  expect_identical(ret_p_fin$start, p_start)
  expect_identical(ret_p_fin$end, p_end_fin)

  ret_p_inf <- pknca_interval_table(p_start, p_end_inf)
  expect_identical(ret_p_inf$start, p_start)
  expect_identical(ret_p_inf$end, p_end_inf)

  ret_p_num_inf <- pknca_interval_table(p_start, Inf)
  expect_identical(ret_p_num_inf$start, p_start)
  expect_identical(ret_p_num_inf$end, c(Inf, Inf))

  ret_p_mix <- pknca_interval_table(p_start, p_end_mix)
  expect_identical(ret_p_mix$start, p_start)
  expect_identical(ret_p_mix$end, p_end_mix)

  p_start_ny <- as.POSIXct(
    c("2026-01-01 00:00:00", "2026-01-02 00:00:00"),
    tz = "America/New_York"
  )
  p_end_ny <- c(
    as.POSIXct("2026-01-02 00:00:00", tz = "America/New_York"),
    as.POSIXct(Inf, origin = "1970-01-01", tz = "America/New_York")
  )
  ret_p_ny <- pknca_interval_table(
    p_start_ny,
    p_end_ny,
    dosing = "steady_state",
    route = "iv_bolus"
  )
  expect_identical(ret_p_ny$start, rep(p_start_ny, each = 2L))
  expect_identical(ret_p_ny$end, rep(p_end_ny, each = 2L))
  expect_identical(ret_p_ny$aucivint.inf.obs, c(FALSE, TRUE, FALSE, FALSE))
})

test_that("pknca_interval_table() validates imputation method names", {
  expect_error(
    pknca_interval_table(0, 24, impute = "bogus_method"),
    regexp = "PKNCA_impute_method_bogus_method",
    class = "pknca_error_impute_funs_not_found"
  )
  expect_error(
    pknca_interval_table(0, 24, impute = "start_conc0,bogus_method"),
    regexp = "PKNCA_impute_method_bogus_method",
    class = "pknca_error_impute_funs_not_found"
  )
  expect_error(
    choose.auc.intervals(0:4, 0, impute = "bogus_method"),
    regexp = "PKNCA_impute_method_bogus_method",
    class = "pknca_error_impute_funs_not_found"
  )
  expect_identical(
    pknca_interval_table(0, 24, impute = "start_predose,start_conc0")$impute,
    "start_predose,start_conc0"
  )
})
