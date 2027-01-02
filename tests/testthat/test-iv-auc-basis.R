# Gate tests enforcing the IV AUC-basis and c0 imputation rules across the
# parameter registry (design/iv-auc-basis.md):
#   1. IV bolus tables select C0-back-extrapolated AUC parameters (auciv*,
#      aumciv*, aucivint.*, aumcivint.*) for every AUC-dependent parameter and
#      no plain AUC parameter that has a C0 counterpart.
#   2. Non-bolus routes (iv_infusion, iv_continuous_infusion, extravascular)
#      never select a parameter that descends from c0 or a bolus-only seed on
#      that route's dependency graph.
#   3. On iv_bolus tables, every c0_only_params() member (c0, ratio.c0, mr.c0)
#      is always on an impute = NA row and is never imputed at run time.  By
#      design (design/iv-auc-basis.md), composite c0 + AUC parameters stay on
#      imputed rows for the table configurations enumerated in
#      IV_BOLUS_C0_COMPOSITES_ON_IMPUTED_ROW while pk.nca.interval() guards c0
#      via c0_only_params() (verified by an exact run-time test).
#   4. pknca_check_parameter_classification() reports zero unclassified
#      parameters.
#   5. Analytic 1-compartment truth cases for IV bolus (with and without a
#      predose zero row, and with and without a measured t = 0 sample) and IV
#      infusion verify CL, Vz, MRT, and Vss end-to-end.

# Plain-only AUC-dependent parameters with no C0-back-extrapolated counterpart
# in the registry that appear on iv_bolus tables.  Every entry must have no IV
# counterpart and must still be selected on at least one iv_bolus table.
IV_BOLUS_PLAIN_AUC_EXCEPTIONS <- stats::setNames(character(0), character(0))

# By design (design/iv-auc-basis.md), composite c0 + AUC parameters stay on the
# imputed row so their AUC uses the imputed interval start while
# pk.nca.interval() evaluates c0 from unimputed data via c0_only_params().
# Each listed table configuration must place exactly its selected
# registry-derived c0 + AUC composites on imputed rows; every other
# configuration must place zero c0 descendants on imputed rows.
IV_BOLUS_C0_COMPOSITES_ON_IMPUTED_ROW <- c(
  "single::common::sparse=FALSE" = paste(
    "single-dose common dense table places single-dose auciv* composites",
    "on start_predose_conc0"
  ),
  "single::common::sparse=TRUE" = paste(
    "single-dose common sparse table places single-dose auciv* composites",
    "on start_predose_conc0"
  ),
  "single::all::sparse=FALSE" = paste(
    "single-dose all dense table places single-dose auciv*/aumciv*",
    "composites on start_predose_conc0"
  ),
  "single::all::sparse=TRUE" = paste(
    "single-dose all sparse table places single-dose auciv*/aumciv*",
    "composites on start_predose_conc0"
  ),
  "multiple::all::sparse=FALSE" = paste(
    "multiple-dose all dense table places deg.fluc on start_cmin"
  ),
  "multiple::all::sparse=TRUE" = paste(
    "multiple-dose all sparse table places deg.fluc on start_cmin"
  ),
  "steady_state::all::sparse=FALSE" = paste(
    "steady-state all dense table places deg.fluc, mrt.ivmd.inf.*, and",
    "vss.ivmd.inf.* on start_predose"
  ),
  "steady_state::all::sparse=TRUE" = paste(
    "steady-state all sparse table places deg.fluc, mrt.ivmd.inf.*, and",
    "vss.ivmd.inf.* on start_predose"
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

  expect_setequal(
    iv_roots,
    c(
      "aucivall", "aucivinf.obs", "aucivinf.pred",
      "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred", "aucivint.last",
      "aucivlast",
      "aumcivall", "aumcivinf.obs", "aumcivinf.pred",
      "aumcivint.all", "aumcivint.inf.obs", "aumcivint.inf.pred",
      "aumcivint.last", "aumcivlast"
    )
  )
  expect_setequal(
    plain_roots,
    c(
      "aucall", "aucinf.obs", "aucinf.pred",
      "aucint.all", "aucint.inf.obs", "aucint.inf.pred", "aucint.last",
      "auclast",
      "aumcall", "aumcinf.obs", "aumcinf.pred",
      "aumcint.all", "aumcint.inf.obs", "aumcint.inf.pred", "aumcint.last",
      "aumclast"
    )
  )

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
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (dosing in dosing_patterns) {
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
  expect_setequal(
    choose_sel,
    c(
      "c0", "cmax", "tmax", "count.conc", "half.life",
      "aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs",
      "cl.iv.inf.obs"
    )
  )
  expect_equal(intersect(choose_sel, plain_with_counterpart), character(0))
})

test_that("non-bolus interval tables never select c0 or bolus-only descendants", {
  all_intervals <- get.interval.cols()
  all_intervals <- all_intervals[setdiff(names(all_intervals), c("start", "end"))]
  bolus_seeds <- iv_basis_bolus_seeds(all_intervals)
  expect_setequal(
    bolus_seeds,
    c(
      "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred", "aucivint.last",
      "aumcivint.all", "aumcivint.inf.obs", "aumcivint.inf.pred",
      "aumcivint.last",
      "mr.aucivint.all", "mr.aucivint.inf.obs",
      "mr.aucivint.inf.pred", "mr.aucivint.last",
      "ratio.aucivint.all", "ratio.aucivint.inf.obs",
      "ratio.aucivint.inf.pred", "ratio.aucivint.last"
    )
  )

  pt <- pknca_parameter_table()
  bolus_only_classified <- pt$parameter[pt$route == "iv_bolus"]
  expect_true("c0" %in% bolus_only_classified)

  non_bolus_routes <- setdiff(pknca_routes(), "iv_bolus")
  expect_setequal(
    non_bolus_routes,
    c("iv_infusion", "iv_continuous_infusion", "extravascular")
  )

  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (route in non_bolus_routes) {
    bolus_desc <- PKNCA:::deps_union(
      params = c("c0", bolus_seeds),
      all_intervals = all_intervals,
      route = route
    )
    expect_true("c0" %in% bolus_desc, info = route)

    for (dosing in dosing_patterns) {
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

test_that("iv_bolus c0 rows are unimputed and imputed c0 descendants match the design set", {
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
  # Registry-derived composite set: c0 descendants that also depend on an IV
  # AUC/AUMC root (disjoint from c0_only_params()), including single-dose
  # aucivpbext.* parameters which stay on the imputed row by design.
  c0_composites <- intersect(c0_desc, on_iv)
  expect_setequal(c0_only, c("c0", "mr.c0", "ratio.c0"))
  expect_setequal(
    PKNCA:::params_by_fun("pk.calc.auciv_pbext", all_intervals = all_intervals),
    c(
      "aucivpbext.all", "aucivpbext.inf.obs", "aucivpbext.inf.pred",
      "aucivpbext.int.all", "aucivpbext.int.last", "aucivpbext.last",
      "aucivpbextall", "aucivpbextinf.obs", "aucivpbextinf.pred",
      "aucivpbextint.all", "aucivpbextint.last", "aucivpbextlast"
    )
  )
  expect_setequal(
    c0_composites,
    c(
      "aucivall", "aucivall_df", "aucivall_se",
      "aucivinf.obs", "aucivinf.obs_df", "aucivinf.obs_se",
      "aucivinf.pred",
      "aucivlast", "aucivlast_df", "aucivlast_se",
      "aucivpbext.all", "aucivpbext.inf.obs", "aucivpbext.inf.pred",
      "aucivpbext.last",
      "aucivpbextall", "aucivpbextinf.obs", "aucivpbextinf.pred",
      "aucivpbextlast",
      "aucivpext.inf.obs", "aucivpext.inf.pred",
      "aumcivall", "aumcivall_df", "aumcivall_se",
      "aumcivinf.obs", "aumcivinf.obs_df", "aumcivinf.obs_se",
      "aumcivinf.pred",
      "aumcivlast", "aumcivlast_df", "aumcivlast_se",
      "cav.iv.all", "cav.iv.last",
      "cl.iv.all", "cl.iv.inf.obs", "cl.iv.inf.pred", "cl.iv.last",
      "cl.iv.obs", "cl.iv.pred",
      "deg.fluc",
      "kel.iv.all", "kel.iv.inf.obs", "kel.iv.inf.pred", "kel.iv.last",
      "kel.iv.obs", "kel.iv.pred",
      "mr.aucivall", "mr.aucivinf.obs", "mr.aucivinf.pred", "mr.aucivlast",
      "mr.cav.iv.all", "mr.cav.iv.last",
      "mrt.iv.all", "mrt.iv.inf.obs", "mrt.iv.inf.pred", "mrt.iv.last",
      "mrt.iv.obs", "mrt.iv.pred",
      "mrt.ivmd.inf.obs", "mrt.ivmd.inf.pred", "mrt.ivmd.obs", "mrt.ivmd.pred",
      "ratio.aucivall", "ratio.aucivinf.obs", "ratio.aucivinf.pred",
      "ratio.aucivlast", "ratio.cav.iv.all", "ratio.cav.iv.last",
      "thalf.eff.iv.all", "thalf.eff.iv.inf.obs", "thalf.eff.iv.inf.pred",
      "thalf.eff.iv.last", "thalf.eff.iv.obs", "thalf.eff.iv.pred",
      "vss.iv.all", "vss.iv.inf.obs", "vss.iv.inf.pred", "vss.iv.last",
      "vss.iv.obs", "vss.iv.pred",
      "vss.ivmd.inf.obs", "vss.ivmd.inf.pred", "vss.ivmd.obs", "vss.ivmd.pred",
      "vz.iv.all", "vz.iv.inf.obs", "vz.iv.inf.pred", "vz.iv.last",
      "vz.iv.obs", "vz.iv.pred"
    )
  )
  expect_setequal(intersect(c0_composites, c0_only), character(0))

  seen_composite_configs <- character(0)
  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )

  for (dosing in dosing_patterns) {
    for (tier in c("common", "all")) {
      for (sparse in c(FALSE, TRUE)) {
        cfg_key <- sprintf("%s::%s::sparse=%s", dosing, tier, sparse)
        is_composite_cfg <-
          cfg_key %in% names(IV_BOLUS_C0_COMPOSITES_ON_IMPUTED_ROW)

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
              cfg_key, auc_type, clast_type
            )
            selected <- PKNCA:::interval_requested_params(tbl, expand = FALSE)
            imputed <- iv_basis_imputed_params(tbl)
            unimputed <- iv_basis_unimputed_params(tbl)

            # c0 (and every selected c0-only parameter) is always on impute = NA
            expect_true("c0" %in% unimputed, info = ctx)
            expect_setequal(intersect(imputed, c0_only), character(0))

            c0_desc_imputed <- intersect(imputed, c0_desc)
            if (is_composite_cfg) {
              expected_composites <- intersect(selected, c0_composites)
              expect_true(length(expected_composites) > 0L, info = ctx)
              expect_setequal(c0_desc_imputed, expected_composites)
              seen_composite_configs <- union(seen_composite_configs, cfg_key)
            } else {
              expect_setequal(c0_desc_imputed, character(0))
            }
          }
        }
      }
    }
  }

  # Every listed composite configuration must still produce imputed composites
  expect_setequal(
    seen_composite_configs,
    names(IV_BOLUS_C0_COMPOSITES_ON_IMPUTED_ROW)
  )

  # Secondary c0-only parameters (ratio.c0, mr.c0) included explicitly sit on
  # the impute = NA row alongside c0
  tbl_sec <- pknca_interval_table(
    start = 0,
    end = 24,
    dosing = "single",
    route = "iv_bolus",
    include = c("ratio.c0", "mr.c0")
  )
  expect_true(
    all(c("c0", "ratio.c0", "mr.c0") %in% iv_basis_unimputed_params(tbl_sec))
  )
  expect_setequal(
    intersect(iv_basis_imputed_params(tbl_sec), c0_only),
    character(0)
  )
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

  # Single-dose tables expand c0 as a dependency of auciv* on the imputed row
  # alongside the unimputed c0 row (2 rows); repeated-dose common tables use
  # aucivint.*, which computes C0 internally without expanding c0 (1 row).
  expected_c0_rows <- c(
    single = 2L,
    first_dose = 1L,
    multiple = 1L,
    steady_state = 1L
  )

  dosing_patterns <- expect_registry_members(
    pknca_dosing(),
    required = c("single", "steady_state")
  )
  for (dosing in dosing_patterns) {
    ivl <- pknca_interval_table(
      start = 0,
      end = 12,
      dosing = dosing,
      route = "iv_bolus"
    )
    o_res <- pk.nca(PKNCAdata(o_conc, o_dose, intervals = ivl))
    df_all <- as.data.frame(o_res)
    c0_rows <- df_all[df_all$PPTESTCD == "c0", , drop = FALSE]
    expect_equal(nrow(c0_rows), expected_c0_rows[[dosing]], info = dosing)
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

test_that("pk.nca.interval() guard computes unimputed c0 alongside imputed-start cl.iv.last", {
  # Exact 1-compartment decay C(t) = 16 * 2^(-t) with no t = 0 sample
  dose_amt <- 255
  times_post <- c(1, 2, 4, 8)
  concs_post <- c(8, 4, 1, 0.0625)

  # Hand-computed exact values under default lin up/log down:
  # c0 back-extrapolated by logslope from (1, 8) and (2, 4):
  #   exp(log(8) - (log(4) - log(8)) / (2 - 1) * 1) = 16
  expected_c0 <- 16
  # Post-dose log-trapezoidal area over [1, 8]:
  #   [1, 2]: (8 - 4) / log(8 / 4) * 1 = 4 / log(2)
  #   [2, 4]: (4 - 1) / log(4 / 1) * 2 = 3 / log(2)
  #   [4, 8]: (1 - 0.0625) / log(1 / 0.0625) * 4 = 0.9375 / log(2)
  auc_post <- (127 / 16) / log(2)
  # Without a predose sample, start_predose_conc0 imputes conc(0) = 0;
  # [0, 1] linear up from 0 to 8 adds 0.5 * (0 + 8) * 1 = 4
  expected_auclast_conc0 <- 4 + auc_post
  # With predose (t = -0.1, conc = 20 > c1 = 8) within max_shift = 0.4,
  # start_predose_conc0 shifts conc(0) = 20; [0, 1] log down adds 12 / log(2.5).
  # Without the c0_only_params() guard, c0_above_c1 would return 20 instead of 16.
  expected_auclast_predose <- 12 / log(2.5) + auc_post
  # aucivlast replaces the imputed [0, 1] segment with c0 = 16 to 8 (log down:
  # (16 - 8) / log(16 / 8) * 1 = 8 / log(2)), giving (255 / 16) / log(2),
  # so cl.iv.last = 255 / ((255 / 16) / log(2)) = 16 * log(2)
  expected_aucivlast <- (255 / 16) / log(2)
  expected_cl_iv_last <- 16 * log(2)

  o_dose <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = dose_amt),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )
  o_conc_no_predose <- PKNCAconc(
    data.frame(id = 1, time = times_post, conc = concs_post),
    conc ~ time | id
  )
  o_conc_predose <- PKNCAconc(
    data.frame(id = 1, time = c(-0.1, times_post), conc = c(20, concs_post)),
    conc ~ time | id
  )

  # Default single-dose iv_bolus table (impute = "start_predose_conc0")
  ivl_tbl <- pknca_interval_table(
    start = 0,
    end = 8,
    dosing = "single",
    route = "iv_bolus",
    include = "cl.iv.last"
  )
  df_tbl <- as.data.frame(
    pk.nca(PKNCAdata(o_conc_no_predose, o_dose, intervals = ivl_tbl))
  )
  c0_tbl <- df_tbl[df_tbl$PPTESTCD == "c0", , drop = FALSE]
  expect_equal(nrow(c0_tbl), 2L)
  expect_equal(c0_tbl$PPORRES, c(expected_c0, expected_c0), tolerance = 1e-12)
  expect_false(any(grepl("^Imputation:", c0_tbl$PPANMETH)))

  auclast_tbl <- df_tbl[df_tbl$PPTESTCD == "auclast", , drop = FALSE]
  expect_equal(nrow(auclast_tbl), 1L)
  expect_equal(auclast_tbl$PPORRES, expected_auclast_conc0, tolerance = 1e-12)
  expect_true(grepl("^Imputation: start_predose_conc0", auclast_tbl$PPANMETH))

  aucivlast_tbl <- df_tbl[df_tbl$PPTESTCD == "aucivlast", , drop = FALSE]
  expect_equal(nrow(aucivlast_tbl), 1L)
  expect_equal(aucivlast_tbl$PPORRES, expected_aucivlast, tolerance = 1e-12)

  cl_tbl <- df_tbl[df_tbl$PPTESTCD == "cl.iv.last", , drop = FALSE]
  expect_equal(nrow(cl_tbl), 1L)
  expect_equal(cl_tbl$PPORRES, expected_cl_iv_last, tolerance = 1e-12)
  expect_equal(cl_tbl$PPANMETH, "Imputation: start_predose_conc0")

  # Single imputed row requesting c0 and cl.iv.last together exercises the
  # run-time guard both when conc(0) = 0 is imputed and when a predose
  # concentration above c1 (20 > 8) is shifted to t = 0
  ivl_direct <- data.frame(
    start = 0,
    end = 8,
    c0 = TRUE,
    cl.iv.last = TRUE,
    impute = "start_predose_conc0"
  )
  direct_cases <- list(
    no_predose = list(
      conc = o_conc_no_predose,
      auclast = expected_auclast_conc0
    ),
    predose_above_c1 = list(
      conc = o_conc_predose,
      auclast = expected_auclast_predose
    )
  )
  for (case_name in names(direct_cases)) {
    cc <- direct_cases[[case_name]]
    df_dir <- as.data.frame(
      pk.nca(PKNCAdata(cc$conc, o_dose, intervals = ivl_direct))
    )
    c0_dir <- df_dir[df_dir$PPTESTCD == "c0", , drop = FALSE]
    expect_equal(nrow(c0_dir), 1L, info = case_name)
    expect_equal(c0_dir$PPORRES, expected_c0, tolerance = 1e-12, info = case_name)
    expect_false(grepl("^Imputation:", c0_dir$PPANMETH), info = case_name)

    auclast_dir <- df_dir[df_dir$PPTESTCD == "auclast", , drop = FALSE]
    expect_equal(nrow(auclast_dir), 1L, info = case_name)
    expect_equal(auclast_dir$PPORRES, cc$auclast, tolerance = 1e-12, info = case_name)

    aucivlast_dir <- df_dir[df_dir$PPTESTCD == "aucivlast", , drop = FALSE]
    expect_equal(nrow(aucivlast_dir), 1L, info = case_name)
    expect_equal(aucivlast_dir$PPORRES, expected_aucivlast, tolerance = 1e-12, info = case_name)

    cl_dir <- df_dir[df_dir$PPTESTCD == "cl.iv.last", , drop = FALSE]
    expect_equal(nrow(cl_dir), 1L, info = case_name)
    expect_equal(cl_dir$PPORRES, expected_cl_iv_last, tolerance = 1e-12, info = case_name)
    expect_equal(cl_dir$PPANMETH, "Imputation: start_predose_conc0", info = case_name)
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
    expect_no_warning(
      o_res_auto <- pk.nca(PKNCAdata(o_conc, o_dose))
    )
    df_auto <- as.data.frame(o_res_auto, filter_requested = TRUE)
    vals_auto <- stats::setNames(df_auto$PPORRES, df_auto$PPTESTCD)
    excl_auto <- stats::setNames(df_auto$exclude, df_auto$PPTESTCD)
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
    if (case_name %in% c("no_predose_no_t0", "predose_zero_no_t0")) {
      expect_identical(
        vals_auto[["aucivpbext.inf.obs"]],
        NA_real_,
        info = paste(case_name, "auto aucivpbext.inf.obs NA")
      )
      expect_identical(
        excl_auto[["aucivpbext.inf.obs"]],
        auciv_pbext_no_t0_reason,
        info = paste(case_name, "auto aucivpbext.inf.obs exclude")
      )
    } else if (identical(case_name, "zero_at_t0")) {
      expect_equal(
        vals_auto[["aucivpbext.inf.obs"]],
        100 * (1 - 1.025 * exp(-0.05)),
        tolerance = 1e-12,
        info = paste(case_name, "auto aucivpbext.inf.obs")
      )
      expect_identical(
        excl_auto[["aucivpbext.inf.obs"]],
        NA_character_,
        info = paste(case_name, "auto aucivpbext.inf.obs exclude")
      )
    } else {
      expect_equal(
        vals_auto[["aucivpbext.inf.obs"]],
        0,
        tolerance = 1e-12,
        info = paste(case_name, "auto aucivpbext.inf.obs")
      )
      expect_identical(
        excl_auto[["aucivpbext.inf.obs"]],
        NA_character_,
        info = paste(case_name, "auto aucivpbext.inf.obs exclude")
      )
    }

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
