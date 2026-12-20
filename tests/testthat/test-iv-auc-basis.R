# Gate tests enforcing the IV AUC-basis and c0 imputation rules across the
# parameter registry (design/iv-auc-basis.md):
#   1. IV bolus tables select C0-back-extrapolated AUC parameters (auciv*,
#      aumciv*, aucivint.*, aumcivint.*) for every AUC-dependent parameter and
#      no plain AUC parameter that has a C0 counterpart.
#   2. Non-bolus routes (iv_infusion, iv_continuous_infusion, extravascular)
#      never select a parameter that descends from c0 or a bolus-only seed on
#      that route's dependency graph.
#   3. On iv_bolus tables, c0 is always on an impute = NA row and is never
#      imputed at run time; any c0 descendant sitting on an imputed row is
#      tracked in IV_BOLUS_C0_IMPUTE_KNOWN_GAPS.
#   4. pknca_check_parameter_classification() reports zero unclassified
#      parameters.
#   5. Analytic 1-compartment truth cases for IV bolus (with and without a
#      predose zero row, and with and without a measured t = 0 sample) and IV
#      infusion verify CL, Vz, MRT, and Vss end-to-end.

# Plain-only AUC-dependent parameters with no C0-back-extrapolated counterpart
# in the registry that appear on iv_bolus tables.  Every entry must have no IV
# counterpart and must still be selected on at least one iv_bolus table.
IV_BOLUS_PLAIN_AUC_EXCEPTIONS <- c(
  deg.fluc = paste(
    "depends on cav.last (auclast); no C0-back-extrapolated",
    "counterpart or by_route$iv_bolus override exists"
  )
)

# Known gaps against the strict table-level rule that every selected parameter
# descending from c0 sits on an impute = NA row for route = "iv_bolus".  Each
# entry names the case, the exempted assertion, and the reason.  The gate fails
# if any entry stops triggering, so this list only shrinks.
IV_BOLUS_C0_IMPUTE_KNOWN_GAPS <- list(
  "single::common::sparse=FALSE" = list(
    case = "pknca_interval_table(0, 24, dosing = 'single', route = 'iv_bolus')",
    assertion = "all_c0_descendants_impute_na",
    reason = paste(
      "composite c0 + AUC parameters (auciv*, cl.iv.*, aucivpext.*,",
      "aucivpbext.*) stay on the start_predose_conc0 row while c0 is",
      "split to impute = NA and guarded at run time by c0_only_params()"
    )
  ),
  "single::common::sparse=TRUE" = list(
    case = paste(
      "pknca_interval_table(0, 24, dosing = 'single', route = 'iv_bolus',",
      "sparse = TRUE)"
    ),
    assertion = "all_c0_descendants_impute_na",
    reason = paste(
      "composite c0 + AUC parameters stay on the start_conc0 row while",
      "c0 is split to impute = NA and guarded at run time by c0_only_params()"
    )
  ),
  "single::all::sparse=FALSE" = list(
    case = paste(
      "pknca_interval_table(0, 24, dosing = 'single', route = 'iv_bolus',",
      "tier = 'all')"
    ),
    assertion = "all_c0_descendants_impute_na",
    reason = paste(
      "composite c0 + AUC parameters stay on the start_predose_conc0 row",
      "while c0 is split to impute = NA and guarded at run time by",
      "c0_only_params()"
    )
  ),
  "single::all::sparse=TRUE" = list(
    case = paste(
      "pknca_interval_table(0, 24, dosing = 'single', route = 'iv_bolus',",
      "tier = 'all', sparse = TRUE)"
    ),
    assertion = "all_c0_descendants_impute_na",
    reason = paste(
      "composite c0 + AUC parameters stay on the start_conc0 row while",
      "c0 is split to impute = NA and guarded at run time by c0_only_params()"
    )
  ),
  "steady_state::all::sparse=FALSE" = list(
    case = paste(
      "pknca_interval_table(0, 24, dosing = 'steady_state',",
      "route = 'iv_bolus', tier = 'all')"
    ),
    assertion = "all_c0_descendants_impute_na",
    reason = paste(
      "mrt.ivmd.inf.* and vss.ivmd.inf.* combine aucivint.* with",
      "aucivinf.* (descending from c0) and stay on the start_predose row",
      "while c0 is split to impute = NA"
    )
  ),
  "single::include_c0_secondary::sparse=FALSE" = list(
    case = paste(
      "pknca_interval_table(0, 24, dosing = 'single', route = 'iv_bolus',",
      "include = c('ratio.c0', 'mr.c0'))"
    ),
    assertion = "c0_only_params_impute_na",
    reason = paste(
      "impute_exclusions_method() excludes only 'c0', not secondary",
      "c0_only_params() (ratio.c0, mr.c0); pk.nca.interval() still guards",
      "them at run time"
    )
  )
)

iv_basis_is_bolus_only_seed <- function(spec) {
  identical(spec$selection$route, "iv_bolus")
}

iv_basis_bolus_seeds <- function(all_intervals) {
  names(all_intervals)[
    vapply(all_intervals, FUN = iv_basis_is_bolus_only_seed, FUN.VALUE = TRUE)
  ]
}

iv_basis_plain_counterpart_exists <- function(param, all_names) {
  candidates <- unique(c(
    sub("^au(m?)c", "au\\1civ", param),
    sub(
      "^(cl|vz|mrt|vss|cav|kel|thalf\\.eff)\\.int\\.",
      "\\1.ivint.",
      param
    ),
    sub(
      "^(cl|vz|mrt|vss|cav|kel|thalf\\.eff)\\.md\\.",
      "\\1.ivmd.",
      param
    ),
    sub(
      "^(cl|vz|mrt|vss|cav|kel|thalf\\.eff)\\.",
      "\\1.iv.",
      param
    ),
    sub("^(mr|ratio)\\.au(m?)c", "\\1.au\\2civ", param),
    sub("^(mr|ratio)\\.cav\\.", "\\1.cav.iv.", param)
  ))
  candidates <- setdiff(candidates, param)
  any(candidates %in% all_names)
}

iv_basis_imputed_params <- function(tbl) {
  if (!("impute" %in% names(tbl))) {
    return(character(0))
  }
  imputed_rows <- which(!is.na(tbl$impute))
  if (length(imputed_rows) == 0L) {
    return(character(0))
  }
  PKNCA:::interval_requested_params(
    tbl[imputed_rows, , drop = FALSE],
    expand = FALSE
  )
}

iv_basis_unimputed_params <- function(tbl) {
  if (!("impute" %in% names(tbl))) {
    return(PKNCA:::interval_requested_params(tbl, expand = FALSE))
  }
  unimputed_rows <- which(is.na(tbl$impute))
  if (length(unimputed_rows) == 0L) {
    return(character(0))
  }
  PKNCA:::interval_requested_params(
    tbl[unimputed_rows, , drop = FALSE],
    expand = FALSE
  )
}

iv_basis_bolus_conc <- function(times, dose, vol, ke) {
  (dose / vol) * exp(-ke * times)
}

iv_basis_infusion_conc <- function(times, dose, cl, vol, duration) {
  ke <- cl / vol
  rate <- dose / duration
  ifelse(
    times <= duration,
    (rate / cl) * (1 - exp(-ke * times)),
    (rate / cl) * (1 - exp(-ke * duration)) * exp(-ke * (times - duration))
  )
}

iv_basis_extract_results <- function(o_res, filter_requested = TRUE) {
  df <- as.data.frame(o_res, filter_requested = filter_requested)
  stats::setNames(df$PPORRES, df$PPTESTCD)
}

test_that("iv_bolus interval tables select only C0-back-extrapolated AUC parameters", {
  all_intervals <- get.interval.cols()
  all_names <- setdiff(names(all_intervals), c("start", "end"))
  families_bolus <- PKNCA:::auc_basis_families(route = "iv_bolus")
  iv_roots <- grep("^au(m)?civ", names(families_bolus), value = TRUE)
  plain_roots <- setdiff(names(families_bolus), iv_roots)

  expect_true(length(iv_roots) > 0L)
  expect_true(length(plain_roots) > 0L)

  on_iv <- unique(unlist(families_bolus[iv_roots], use.names = FALSE))
  on_plain <- unique(unlist(families_bolus[plain_roots], use.names = FALSE))
  on_any_auc <- union(on_iv, on_plain)
  plain_only <- setdiff(on_plain, on_iv)
  has_iv_counterpart <- vapply(
    plain_only,
    FUN = iv_basis_plain_counterpart_exists,
    FUN.VALUE = logical(1),
    all_names = all_names
  )
  plain_with_counterpart <- plain_only[has_iv_counterpart]

  # Every documented exception must truly lack an IV counterpart in the registry
  for (exc in names(IV_BOLUS_PLAIN_AUC_EXCEPTIONS)) {
    expect_false(
      iv_basis_plain_counterpart_exists(exc, all_names),
      info = paste("Exception has an IV counterpart:", exc)
    )
  }

  seen_exceptions <- character(0)
  for (dosing in pknca_dosing()) {
    ends <- if (identical(dosing, "single")) c(24, Inf) else 24
    for (end_val in ends) {
      for (tier in c("common", "all")) {
        for (auc_type in c("last", "all")) {
          for (clast_type in c("obs", "pred")) {
            for (sparse in c(FALSE, TRUE)) {
              tbl <- pknca_interval_table(
                start = 0,
                end = end_val,
                dosing = dosing,
                route = "iv_bolus",
                tier = tier,
                auc_type = auc_type,
                clast_type = clast_type,
                sparse = sparse
              )
              selected <- PKNCA:::interval_requested_params(tbl, expand = FALSE)
              ctx <- sprintf(
                "dosing=%s end=%s tier=%s auc=%s clast=%s sparse=%s",
                dosing, end_val, tier, auc_type, clast_type, sparse
              )

              # At least one IV AUC parameter is selected for every spot table
              auc_selected <- intersect(selected, on_any_auc)
              expect_true(length(auc_selected) > 0L, info = ctx)
              expect_true(
                length(intersect(auc_selected, on_iv)) > 0L,
                info = ctx
              )

              # No plain parameter that has a C0 counterpart is ever selected
              expect_equal(
                intersect(selected, plain_with_counterpart),
                character(0),
                info = ctx
              )

              # Any AUC-dependent parameter outside the IV family must be an
              # explicit documented exception with no IV counterpart
              plain_only_sel <- setdiff(auc_selected, on_iv)
              seen_exceptions <- union(seen_exceptions, plain_only_sel)
              unexpected <- setdiff(
                plain_only_sel,
                names(IV_BOLUS_PLAIN_AUC_EXCEPTIONS)
              )
              expect_equal(unexpected, character(0), info = ctx)
            }
          }
        }
      }
    }
  }

  # Every listed exception must still be observed so stale entries fail
  expect_setequal(seen_exceptions, names(IV_BOLUS_PLAIN_AUC_EXCEPTIONS))

  # choose.auc.intervals() delegates to pknca_interval_table() with route
  ivl_choose <- choose.auc.intervals(
    time.conc = c(0.25, 0.5, 1, 2, 4, 8, 12, 24),
    time.dosing = 0,
    single.dose.aucs = NULL,
    route = "iv_bolus"
  )
  choose_sel <- PKNCA:::interval_requested_params(ivl_choose, expand = FALSE)
  expect_true(length(intersect(choose_sel, on_iv)) > 0L)
  expect_equal(intersect(choose_sel, plain_with_counterpart), character(0))
})

test_that("non-bolus interval tables never select c0 or bolus-only descendants", {
  all_intervals <- get.interval.cols()
  all_intervals <- all_intervals[setdiff(names(all_intervals), c("start", "end"))]
  bolus_seeds <- iv_basis_bolus_seeds(all_intervals)
  expect_true(length(bolus_seeds) > 0L)

  pt <- pknca_parameter_table()
  bolus_only_classified <- pt$parameter[pt$route == "iv_bolus"]
  expect_true("c0" %in% bolus_only_classified)

  non_bolus_routes <- setdiff(pknca_routes(), "iv_bolus")
  expect_setequal(
    non_bolus_routes,
    c("iv_infusion", "iv_continuous_infusion", "extravascular")
  )

  for (route in non_bolus_routes) {
    bolus_desc <- PKNCA:::deps_union(
      params = c("c0", bolus_seeds),
      all_intervals = all_intervals,
      route = route
    )
    expect_true("c0" %in% bolus_desc, info = route)

    for (dosing in pknca_dosing()) {
      for (tier in c("common", "all")) {
        for (auc_type in c("last", "all")) {
          for (clast_type in c("obs", "pred")) {
            for (sparse in c(FALSE, TRUE)) {
              tbl <- pknca_interval_table(
                start = 0,
                end = 24,
                dosing = dosing,
                route = route,
                tier = tier,
                auc_type = auc_type,
                clast_type = clast_type,
                sparse = sparse
              )
              selected <- PKNCA:::interval_requested_params(tbl, expand = FALSE)
              ctx <- sprintf(
                "route=%s dosing=%s tier=%s auc=%s clast=%s sparse=%s",
                route, dosing, tier, auc_type, clast_type, sparse
              )
              expect_equal(
                intersect(selected, bolus_desc),
                character(0),
                info = ctx
              )
              expect_equal(
                intersect(selected, bolus_only_classified),
                character(0),
                info = ctx
              )
            }
          }
        }
      }
    }
  }
})

test_that("iv_bolus c0 rows are unimputed and any imputed c0 descendants are tracked", {
  all_intervals <- get.interval.cols()
  all_names <- setdiff(names(all_intervals), c("start", "end"))
  c0_desc <- PKNCA:::parameter_deps_for_route("c0", route = "iv_bolus")
  c0_only <- PKNCA:::c0_only_params(
    all_names,
    all_intervals = all_intervals,
    route = "iv_bolus"
  )
  families_bolus <- PKNCA:::auc_basis_families(route = "iv_bolus")
  iv_roots <- grep("^au(m)?civ", names(families_bolus), value = TRUE)
  on_iv <- unique(unlist(families_bolus[iv_roots], use.names = FALSE))

  triggered_gaps <- character(0)

  for (dosing in pknca_dosing()) {
    for (tier in c("common", "all")) {
      for (sparse in c(FALSE, TRUE)) {
        gap_key <- sprintf("%s::%s::sparse=%s", dosing, tier, sparse)
        saw_imputed_c0_desc <- FALSE

        for (auc_type in c("last", "all")) {
          for (clast_type in c("obs", "pred")) {
            tbl <- pknca_interval_table(
              start = 0,
              end = 24,
              dosing = dosing,
              route = "iv_bolus",
              tier = tier,
              auc_type = auc_type,
              clast_type = clast_type,
              sparse = sparse
            )
            ctx <- sprintf(
              "%s auc=%s clast=%s",
              gap_key, auc_type, clast_type
            )
            imputed <- iv_basis_imputed_params(tbl)
            unimputed <- iv_basis_unimputed_params(tbl)

            # c0 (and every selected c0-only parameter) is always on impute = NA
            expect_true("c0" %in% unimputed, info = ctx)
            expect_equal(intersect(imputed, c0_only), character(0), info = ctx)

            c0_desc_imputed <- intersect(imputed, c0_desc)
            if (gap_key %in% names(IV_BOLUS_C0_IMPUTE_KNOWN_GAPS)) {
              # Even for exempted composite cases, every imputed c0 descendant
              # must also belong to an IV AUC family (never a c0-only param)
              expect_equal(
                setdiff(c0_desc_imputed, on_iv),
                character(0),
                info = ctx
              )
              if (length(c0_desc_imputed) > 0L) {
                saw_imputed_c0_desc <- TRUE
              }
            } else {
              expect_equal(c0_desc_imputed, character(0), info = ctx)
            }
          }
        }

        if (saw_imputed_c0_desc) {
          triggered_gaps <- c(triggered_gaps, gap_key)
        }
      }
    }
  }

  # Secondary c0-only parameters (ratio.c0, mr.c0) included explicitly
  sec_gap_key <- "single::include_c0_secondary::sparse=FALSE"
  tbl_sec <- pknca_interval_table(
    start = 0,
    end = 24,
    dosing = "single",
    route = "iv_bolus",
    include = c("ratio.c0", "mr.c0")
  )
  sec_imputed <- intersect(
    iv_basis_imputed_params(tbl_sec),
    c("ratio.c0", "mr.c0")
  )
  if (sec_gap_key %in% names(IV_BOLUS_C0_IMPUTE_KNOWN_GAPS)) {
    if (length(sec_imputed) > 0L) {
      triggered_gaps <- c(triggered_gaps, sec_gap_key)
    }
  } else {
    expect_equal(sec_imputed, character(0))
  }

  # Every known gap must still fire so resolved gaps are removed immediately
  expect_setequal(triggered_gaps, names(IV_BOLUS_C0_IMPUTE_KNOWN_GAPS))
})

test_that("pk.nca() never imputes c0 across iv_bolus dosing patterns", {
  dose_amt <- 100
  vol <- 10
  ke <- 0.2
  times_post <- c(0.25, 0.5, 1, 2, 4, 8, 12)
  concs_post <- iv_basis_bolus_conc(times_post, dose_amt, vol, ke)
  expected_c0 <- dose_amt / vol

  # Predose trough at t = -0.1 (conc = 2) would corrupt c0 if imputed
  d_conc <- data.frame(
    id = 1,
    time = c(-0.1, times_post),
    conc = c(2, concs_post)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = dose_amt)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(
    d_dose,
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )

  for (dosing in pknca_dosing()) {
    ivl <- pknca_interval_table(
      start = 0,
      end = 12,
      dosing = dosing,
      route = "iv_bolus"
    )
    o_res <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl))
    df_all <- as.data.frame(o_res)
    c0_rows <- df_all[df_all$PPTESTCD == "c0", , drop = FALSE]
    expect_true(nrow(c0_rows) >= 1L, info = dosing)
    expect_equal(
      c0_rows$PPORRES,
      rep(expected_c0, nrow(c0_rows)),
      tolerance = 1e-6,
      info = dosing
    )
    expect_false(
      any(grepl("^Imputation:", c0_rows$PPANMETH)),
      info = dosing
    )
  }
})

test_that("pknca_check_parameter_classification() reports no inconsistencies", {
  unclassified <- pknca_check_parameter_classification()
  expect_s3_class(unclassified, "data.frame")
  expect_equal(nrow(unclassified), 0L)
})

test_that("IV bolus default table matches analytic truth across predose and t = 0 variants", {
  dose_amt <- 100
  vol <- 10
  ke <- 0.2
  # Analytic 1-compartment IV bolus values
  cl_true <- vol * ke
  vz_true <- vol
  mrt_true <- 1 / ke
  vss_true <- vol
  c0_true <- dose_amt / vol

  expect_equal(cl_true, 2)
  expect_equal(vz_true, 10)
  expect_equal(mrt_true, 5)
  expect_equal(vss_true, 10)

  times_pos <- c(0.25, 0.5, 1, 2, 4, 6, 8, 12, 16, 24, 36)
  concs_pos <- iv_basis_bolus_conc(times_pos, dose_amt, vol, ke)

  tlast <- max(times_pos)
  auc_last_true <- (dose_amt / (vol * ke)) * (1 - exp(-ke * tlast))
  aumc_last_true <-
    (dose_amt / (vol * ke^2)) * (1 - (1 + ke * tlast) * exp(-ke * tlast))
  mrt_last_true <- aumc_last_true / auc_last_true
  vss_last_true <- (dose_amt / auc_last_true) * mrt_last_true

  # Four combinations of (predose zero row absent/present) x (t = 0 sample
  # absent/present), plus a predose zero recorded directly at t = 0
  profiles <- list(
    no_predose_no_t0 = list(time = times_pos, conc = concs_pos),
    predose_zero_no_t0 = list(
      time = c(-0.1, times_pos),
      conc = c(0, concs_pos)
    ),
    zero_at_t0 = list(time = c(0, times_pos), conc = c(0, concs_pos)),
    no_predose_with_t0 = list(
      time = c(0, times_pos),
      conc = c(c0_true, concs_pos)
    ),
    predose_zero_with_t0 = list(
      time = c(-0.1, 0, times_pos),
      conc = c(0, c0_true, concs_pos)
    )
  )

  d_dose <- data.frame(id = 1, time = 0, dose = dose_amt)
  o_dose <- PKNCAdose(
    d_dose,
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )

  ivl_obs <- pknca_interval_table(
    start = 0,
    end = Inf,
    dosing = "single",
    route = "iv_bolus",
    include = c("vz.iv.inf.obs", "mrt", "volume_ss")
  )
  ivl_pred <- pknca_interval_table(
    start = 0,
    end = Inf,
    dosing = "single",
    route = "iv_bolus",
    clast_type = "pred",
    include = c("vz.iv.inf.pred", "mrt", "volume_ss")
  )

  for (case_name in names(profiles)) {
    prof <- profiles[[case_name]]
    o_conc <- PKNCAconc(
      data.frame(id = 1, time = prof$time, conc = prof$conc),
      conc ~ time | id
    )

    # Default auto-generated intervals from PKNCAdata()
    vals_auto <- iv_basis_extract_results(pk.nca(PKNCAdata(o_conc, o_dose)))
    expect_equal(
      vals_auto[["cl.iv.inf.obs"]],
      cl_true,
      tolerance = 0.05,
      info = paste(case_name, "auto cl.iv.inf.obs")
    )
    expect_equal(
      vals_auto[["c0"]],
      c0_true,
      tolerance = 1e-6,
      info = paste(case_name, "auto c0")
    )
    expect_false(
      "cl.inf.obs" %in% names(vals_auto),
      info = paste(case_name, "auto plain cl")
    )

    # Default table with Vz, MRT, and Vss added (obs and pred bases)
    vals_obs <- iv_basis_extract_results(
      pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl_obs))
    )
    expect_equal(
      vals_obs[["cl.iv.inf.obs"]],
      cl_true,
      tolerance = 0.05,
      info = paste(case_name, "cl.iv.inf.obs")
    )
    expect_equal(
      vals_obs[["vz.iv.inf.obs"]],
      vz_true,
      tolerance = 0.05,
      info = paste(case_name, "vz.iv.inf.obs")
    )
    expect_equal(
      vals_obs[["mrt.iv.inf.obs"]],
      mrt_true,
      tolerance = 0.05,
      info = paste(case_name, "mrt.iv.inf.obs")
    )
    expect_equal(
      vals_obs[["mrt.iv.last"]],
      mrt_true,
      tolerance = 0.05,
      info = paste(case_name, "mrt.iv.last vs inf")
    )
    expect_equal(
      vals_obs[["mrt.iv.last"]],
      mrt_last_true,
      tolerance = 1e-3,
      info = paste(case_name, "mrt.iv.last analytic")
    )
    expect_equal(
      vals_obs[["vss.iv.inf.obs"]],
      vss_true,
      tolerance = 0.05,
      info = paste(case_name, "vss.iv.inf.obs")
    )
    expect_equal(
      vals_obs[["vss.iv.last"]],
      vss_true,
      tolerance = 0.05,
      info = paste(case_name, "vss.iv.last vs inf")
    )
    expect_equal(
      vals_obs[["vss.iv.last"]],
      vss_last_true,
      tolerance = 1e-3,
      info = paste(case_name, "vss.iv.last analytic")
    )

    vals_pred <- iv_basis_extract_results(
      pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl_pred))
    )
    expect_equal(
      vals_pred[["mrt.iv.inf.pred"]],
      mrt_true,
      tolerance = 0.05,
      info = paste(case_name, "mrt.iv.inf.pred")
    )
    expect_equal(
      vals_pred[["vss.iv.inf.pred"]],
      vss_true,
      tolerance = 0.05,
      info = paste(case_name, "vss.iv.inf.pred")
    )
  }
})

test_that("IV infusion default table uses plain AUC basis and matches analytic MRT and Vss", {
  dose_amt <- 150
  cl_true <- 1.5
  vol_true <- 10
  dur <- 2
  ke_true <- cl_true / vol_true
  # Analytic 1-compartment IV infusion values: MRT = 1 / ke = 20 / 3, Vss = V
  mrt_true <- 1 / ke_true
  vss_true <- vol_true

  expect_equal(mrt_true, 20 / 3, tolerance = 1e-12)
  expect_equal(vss_true, 10)

  times_inf <- c(0, 0.5, 1, 2, 3, 4, 6, 8, 12, 24, 36, 48)
  concs_inf <- iv_basis_infusion_conc(
    times = times_inf,
    dose = dose_amt,
    cl = cl_true,
    vol = vol_true,
    duration = dur
  )

  o_conc <- PKNCAconc(
    data.frame(id = 1, time = times_inf, conc = concs_inf),
    conc ~ time | id
  )
  o_dose <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = dose_amt, dur = dur),
    dose ~ time | id,
    route = "intravascular",
    duration = "dur"
  )

  ivl_inf <- pknca_interval_table(
    start = 0,
    end = Inf,
    dosing = "single",
    route = "iv_infusion",
    include = c("mrt", "volume_ss")
  )
  o_res <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl_inf))
  vals_req <- iv_basis_extract_results(o_res, filter_requested = TRUE)
  df_all <- as.data.frame(o_res)

  expect_equal(vals_req[["cl.inf.obs"]], cl_true, tolerance = 0.05)
  expect_equal(vals_req[["mrt.iv.inf.obs"]], mrt_true, tolerance = 0.05)
  expect_equal(vals_req[["mrt.iv.last"]], mrt_true, tolerance = 0.05)
  expect_equal(vals_req[["vss.iv.inf.obs"]], vss_true, tolerance = 0.05)
  expect_equal(vals_req[["vss.iv.last"]], vss_true, tolerance = 0.05)

  # Plain basis only: c0 and auciv*/aumciv* are never expanded for an infusion
  expect_false("c0" %in% df_all$PPTESTCD)
  expect_false(any(grepl("^au(m)?civ", df_all$PPTESTCD)))
})
