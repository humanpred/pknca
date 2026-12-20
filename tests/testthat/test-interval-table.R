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

test_that("single dose, IV bolus, uses the C0-back-extrapolated family and splits c0 and aucivpbext out of the imputation", {
  ret <- pknca_interval_table(0, 24, dosing = "single", route = "iv_bolus")
  expect_equal(nrow(ret), 2L)
  # IV bolus uses the C0-back-extrapolated AUC and clearance family; c0 and
  # aucivpbext.inf.obs are calculated from the unimputed data on their own row
  expect_equal(params_of(ret, 1), c("aucivpbext.inf.obs", "c0"))
  expect_equal(
    params_of(ret, 2),
    sort(c("aucivlast", "aucivinf.obs", "aucivpext.inf.obs",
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
  for (route in pknca_routes()) {
    for (dosing in setdiff(pknca_dosing(), "steady_state")) {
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
      # c0 and aucivpbext.* are never calculated from an imputed start
      # concentration
      if (route == "iv_bolus") {
        expected_unimputed <-
          if (identical(dosing, "single")) {
            c("aucivpbext.inf.obs", "c0")
          } else {
            "c0"
          }
        expect_equal(params_of(ret[ret$c0 %in% TRUE, ]), expected_unimputed, info = info)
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
  for (dosing in pknca_dosing()) {
    for (route in pknca_routes()) {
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

test_that("a sparse design reports the same parameters as the dense one, imputing only a zero", {
  # The AUCs with a sparse estimator are estimated with the sparse methods and
  # the rest are calculated from the arithmetic-mean profile, so the parameter
  # set does not change; only the imputation does, because the sparse
  # estimators accept only an imputed zero
  ret <-
    pknca_interval_table(0, 24, dosing = "single", route = "extravascular", sparse = TRUE)
  dense <-
    pknca_interval_table(0, 24, dosing = "single", route = "extravascular", sparse = FALSE)
  expect_equal(
    params_of(ret),
    sort(c("aucinf.obs", "auclast", "aucpext.inf.obs", "cl.inf.obs", "cmax", "count.conc",
           "half.life", "tmax"))
  )
  expect_equal(params_of(ret), params_of(dense))
  expect_equal(unique(ret$impute), "start_conc0")
  expect_equal(unique(dense$impute), "start_predose_conc0")
  # The preset gives the same thing
  preset <- pknca_interval_table(0, 24, preset = "sparse_single_dose")
  expect_equal(params_of(preset), params_of(ret))
  expect_equal(unique(preset$impute), "start_conc0")
  # Nothing was given before a first dose, so it imputes zero too
  expect_equal(
    unique(pknca_interval_table(0, 24, dosing = "first_dose", route = "extravascular", sparse = TRUE)$impute),
    "start_conc0"
  )
  # Repeated sparse doses after the first would need a nonzero imputation,
  # which the sparse estimators refuse, so they impute nothing
  for (dosing in c("multiple", "steady_state")) {
    expect_false(
      "impute" %in% names(pknca_interval_table(0, 24, dosing = dosing, route = "extravascular", sparse = TRUE)),
      info = dosing
    )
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
  for (d in pknca_dosing()) {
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
})

test_that("the result is a valid interval specification", {
  for (d in pknca_dosing()) {
    for (r in pknca_routes()) {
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
  for (d in pknca_dosing()) {
    ret <- pknca_interval_table(0, 24, dosing = d, tier = "all")
    row <- which(unlist(ret[, "count.conc.measured"]) %in% TRUE)
    expect_true(is.na(ret$impute[row]), info = d)
  }
})

test_that("c0 is never calculated from imputed data for any dosing pattern", {
  for (dosing in pknca_dosing()) {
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
  for (d in pknca_dosing()) {
    for (r in pknca_routes()) {
      for (s in pknca_sample_types()) {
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
      single = list(basis = "auclast", iv_basis = "aucivlast", impute = "start_predose_conc0", sparse = "start_conc0", c0_excluded = TRUE),
      first_dose = list(basis = "aucint.last", iv_basis = "aucivint.last", impute = "start_predose_conc0", sparse = "start_conc0", c0_excluded = TRUE),
      multiple = list(basis = "aucint.last", iv_basis = "aucivint.last", impute = "start_cmin", sparse = NA_character_, c0_excluded = TRUE),
      steady_state = list(basis = "aucint.last", iv_basis = "aucivint.last", impute = "start_predose", sparse = NA_character_, c0_excluded = TRUE)
    )
  expect_setequal(names(expected), pknca_dosing())
  for (dosing in names(expected)) {
    expect_equal(context_auc_basis(dosing, clast_type = "obs")[1], expected[[dosing]]$basis, info = dosing)
    expect_equal(context_auc_basis(dosing, clast_type = "obs", route = "iv_bolus")[1], expected[[dosing]]$iv_basis, info = dosing)
    expect_equal(context_auc_basis(dosing, clast_type = "obs", route = "iv_infusion")[1], expected[[dosing]]$basis, info = dosing)
    expect_equal(context_auc_basis(dosing, clast_type = "obs", route = "iv_continuous_infusion")[1], expected[[dosing]]$basis, info = dosing)
    expect_equal(context_impute(dosing, sample_type = "spot", sparse = FALSE), expected[[dosing]]$impute, info = dosing)
    expect_equal(context_impute(dosing, sample_type = "spot", sparse = TRUE), expected[[dosing]]$sparse, info = dosing)
    expect_equal(context_impute(dosing, sample_type = "interval", sparse = FALSE), NA_character_, info = dosing)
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
    context_impute("sometimes", sample_type = "spot", sparse = FALSE),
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
  for (dosing in pknca_dosing()) {
    for (route in pknca_routes()) {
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
  for (dosing in pknca_dosing()) {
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
  for (dosing in pknca_dosing()) {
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
  for (dosing in pknca_dosing()) {
    for (route in pknca_routes()) {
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
  for (dosing in pknca_dosing()) {
    for (route in pknca_routes()) {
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
  for (dosing in pknca_dosing()) {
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
  pbext_set <- auciv_pbext_params()
  always_excluded <- c(c0_only_set, pbext_set)
  start_cmin_set <- c("count.conc.measured", "tfirst", "cmin", "tmin", always_excluded)
  # Every non-empty imputation method excludes c0-only and aucivpbext.* parameters
  expect_equal(impute_exclusions("start_predose"), c("count.conc.measured", always_excluded))
  expect_equal(impute_exclusions("start_predose_conc0"), c("count.conc.measured", always_excluded))
  expect_equal(impute_exclusions("start_conc0"), c("count.conc.measured", always_excluded))
  expect_equal(impute_exclusions("start_cmin"), start_cmin_set)
  expect_equal(impute_exclusions("end_conc_drop"), c("ctrough", always_excluded))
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
    c("count.conc.measured", "ctrough", always_excluded)
  )
  # An unknown method excludes only the always-excluded parameters here, and
  # the chain is refused where every method is checked, as an unknown single
  # method is
  expect_equal(impute_exclusions("start_misspelled"), always_excluded)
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

  for (inf_route in c("iv_infusion", "iv_continuous_infusion")) {
    for (dosing in pknca_dosing()) {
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
  expect_warning(
    o_res_single <- pk.nca(PKNCAdata(o_conc_ss, o_dose, intervals = iv_single)),
    class = "pknca_warning_auc_before_first"
  )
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

  expect_warning(
    o_res_bolus <- pk.nca(dat_bolus),
    class = "pknca_warning_auc_before_first"
  )
  res_bolus <- as.data.frame(o_res_bolus)
  res_bolus_req <- as.data.frame(o_res_bolus, filter_requested = TRUE)
  expect_false("aucpext.inf.obs" %in% res_bolus$PPTESTCD)
  expect_false(any(c("auclast", "aucinf.obs", "aucpext.inf.obs", "cl.inf.obs") %in% res_bolus_req$PPTESTCD))
  val_bolus <- stats::setNames(res_bolus_req$PPORRES, res_bolus_req$PPTESTCD)
  lambda_z_bolus <- res_bolus$PPORRES[
    res_bolus$PPTESTCD == "lambda.z" & !is.na(res_bolus$impute)
  ]
  expect_true(is.na(val_bolus[["aucivpbext.inf.obs"]]))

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
  for (dosing in pknca_dosing()) {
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

test_that("sparse IV bolus intervals with start_conc0 calculate C0-back-extrapolated parameters", {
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
  expect_equal(dat_sp$intervals$impute, c(NA_character_, "start_conc0"))
  expect_warning(
    res_sp <- as.data.frame(suppressMessages(pk.nca(dat_sp))),
    class = "pknca_warning_auc_before_first"
  )
  val_sp <- stats::setNames(res_sp$PPORRES, res_sp$PPTESTCD)
  expect_equal(val_sp[["c0"]], 100, tolerance = 1e-6)
  expect_false(is.na(val_sp[["aucivlast"]]))
  expect_false(is.na(val_sp[["aucivlast_se"]]))
  expect_false(is.na(val_sp[["aucivinf.obs"]]))
  expect_false(is.na(val_sp[["aucivinf.obs_se"]]))
  expect_true(is.na(val_sp[["aucivpbext.inf.obs"]]))
  expect_true(grepl(
    "Percent back-extrapolated requires a measured concentration at time 0",
    res_sp$exclude[res_sp$PPTESTCD == "aucivpbext.inf.obs"],
    fixed = TRUE
  ))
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
  expect_equal(params_of(tbl, 1), c("aucivpbext.inf.obs", "c0", "mr.c0", "ratio.c0"))
  expect_equal(
    params_of(tbl, 2),
    sort(c(
      "aucivlast", "aucivinf.obs", "aucivpext.inf.obs",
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
  for (dosing in pknca_dosing()) {
    ret_d <- pknca_interval_table(
      0, 24,
      dosing = dosing,
      route = "iv_bolus",
      include = c("ratio.c0", "mr.c0")
    )
    expect_equal(nrow(ret_d), 2L, info = dosing)
    expect_true(is.na(ret_d$impute[1]), info = dosing)
    expected_row1 <-
      if (identical(dosing, "single")) {
        c("aucivpbext.inf.obs", "c0", "mr.c0", "ratio.c0")
      } else {
        c("c0", "mr.c0", "ratio.c0")
      }
    expect_equal(params_of(ret_d, 1), expected_row1, info = dosing)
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
    sort(c(
      "aucivpbext.inf.obs", "c0",
      "pknca_test_c0_only_tbl", "pknca_test_c0_route_tbl"
    ))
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

test_that("auciv_pbext_params() reads pk.calc.auciv_pbext parameters from the registry", {
  expect_equal(auciv_pbext_params(list()), character(0))
  expect_equal(auciv_pbext_params(get.interval.cols()["cmax"]), character(0))
  expect_setequal(
    auciv_pbext_params(),
    c(
      "aucivpbext.last", "aucivpbext.all",
      "aucivpbext.int.last", "aucivpbext.int.all",
      "aucivpbext.inf.obs", "aucivpbext.inf.pred",
      "aucivpbextlast", "aucivpbextall",
      "aucivpbextint.last", "aucivpbextint.all",
      "aucivpbextinf.obs", "aucivpbextinf.pred"
    )
  )

  local_interval_cols()
  add.interval.col(
    "pknca_test_pbext_custom",
    FUN = "pk.calc.auciv_pbext",
    values = c(FALSE, TRUE),
    unit_type = "%",
    pretty_name = "Custom pbext",
    desc = "Custom percent back-extrapolated",
    depends = c("auclast", "aucivlast"),
    formalsmap = list(auc = "auclast", auciv = "aucivlast"),
    selection = list(concept = "auc_extrapolation")
  )
  expect_true("pknca_test_pbext_custom" %in% auciv_pbext_params())
  tbl_custom <- pknca_interval_table(
    0, 24,
    dosing = "single",
    route = "iv_bolus",
    include = "pknca_test_pbext_custom"
  )
  expect_true("pknca_test_pbext_custom" %in% params_of(tbl_custom, 1))
  expect_true(is.na(tbl_custom$impute[1]))
  expect_false("pknca_test_pbext_custom" %in% params_of(tbl_custom, 2))
})

test_that("pknca_interval_table() places every aucivpbext.* on impute = NA and pk.nca() sees only measured t = 0", {
  # Every aucivpbext.* sits on the impute = NA row across bases and dosings
  tbl_single_last_obs <- pknca_interval_table(
    0, 24, dosing = "single", route = "iv_bolus", tier = "all"
  )
  expect_equal(tbl_single_last_obs$impute, c(NA_character_, "start_predose_conc0"))
  expect_true(all(c("aucivpbext.last", "aucivpbext.inf.obs") %in% params_of(tbl_single_last_obs, 1)))
  expect_false(any(c("aucivpbext.last", "aucivpbext.inf.obs") %in% params_of(tbl_single_last_obs, 2)))

  tbl_single_all_pred <- pknca_interval_table(
    0, 24, dosing = "single", route = "iv_bolus", tier = "all",
    auc_type = "all", clast_type = "pred"
  )
  expect_equal(tbl_single_all_pred$impute, c(NA_character_, "start_predose_conc0"))
  expect_true(all(c("aucivpbext.all", "aucivpbext.inf.pred") %in% params_of(tbl_single_all_pred, 1)))
  expect_false(any(c("aucivpbext.all", "aucivpbext.inf.pred") %in% params_of(tbl_single_all_pred, 2)))

  tbl_ss_last <- pknca_interval_table(
    0, 24, dosing = "steady_state", route = "iv_bolus", tier = "all"
  )
  expect_setequal(tbl_ss_last$impute, c(NA_character_, "start_predose"))
  ss_last_na <- which(is.na(tbl_ss_last$impute))
  ss_last_imp <- which(!is.na(tbl_ss_last$impute))
  expect_true("aucivpbext.int.last" %in% params_of(tbl_ss_last, ss_last_na))
  expect_false("aucivpbext.int.last" %in% params_of(tbl_ss_last, ss_last_imp))

  tbl_ss_all <- pknca_interval_table(
    0, 24, dosing = "steady_state", route = "iv_bolus", tier = "all",
    auc_type = "all"
  )
  expect_setequal(tbl_ss_all$impute, c(NA_character_, "start_predose"))
  ss_all_na <- which(is.na(tbl_ss_all$impute))
  ss_all_imp <- which(!is.na(tbl_ss_all$impute))
  expect_true("aucivpbext.int.all" %in% params_of(tbl_ss_all, ss_all_na))
  expect_false("aucivpbext.int.all" %in% params_of(tbl_ss_all, ss_all_imp))

  # 1-compartment IV bolus: D = 100, V = 10, k = 0.2 -> C(t) = 10 * exp(-0.2*t)
  dose_amt <- 100
  vol <- 10
  ke <- 0.2
  times <- c(0.25, 0.5, 1, 2, 4, 6, 8, 12, 16, 24, 36)
  concs <- (dose_amt / vol) * exp(-ke * times)
  o_dose <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = dose_amt),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )

  # Without a t = 0 sample, default intervals put aucivpbext.inf.obs on the
  # impute = NA row so pk.nca() returns NA with the missing-t0 reason
  o_conc_no_t0 <- PKNCAconc(
    data.frame(id = 1, time = times, conc = concs),
    conc ~ time | id
  )
  o_data_no_t0 <- PKNCAdata(o_conc_no_t0, o_dose)
  expect_equal(o_data_no_t0$intervals$impute, c(NA_character_, "start_predose_conc0"))
  expect_equal(o_data_no_t0$intervals$aucivpbext.inf.obs, c(TRUE, FALSE))

  expect_warning(
    o_res_no_t0 <- pk.nca(o_data_no_t0),
    class = "pknca_warning_auc_before_first"
  )
  df_no_t0 <- as.data.frame(o_res_no_t0, filter_requested = TRUE)
  row_pbext_no_t0 <- df_no_t0[df_no_t0$PPTESTCD == "aucivpbext.inf.obs", , drop = FALSE]
  expect_equal(nrow(row_pbext_no_t0), 1L)
  expect_true(is.na(row_pbext_no_t0$impute))
  expect_true(is.na(row_pbext_no_t0$PPORRES))
  expect_equal(
    row_pbext_no_t0$exclude,
    paste(
      "Requesting an AUC range starting (0) before the first measurement (0.25) is not allowed",
      "Percent back-extrapolated requires a measured concentration at time 0",
      sep = "; "
    )
  )
  # The imputed row still computes aucivinf.obs = D / (V * k) = 50 and CL = 2
  expect_equal(
    df_no_t0$PPORRES[df_no_t0$PPTESTCD == "aucivinf.obs"],
    50,
    tolerance = 1e-10
  )
  expect_equal(
    df_no_t0$PPORRES[df_no_t0$PPTESTCD == "cl.iv.inf.obs"],
    2,
    tolerance = 1e-10
  )

  # With a measured t = 0 sample C(0) = 10 (> C(0.25)): c0 = 10, so
  # aucinf.obs == aucivinf.obs == 50 and aucivpbext.inf.obs == 0
  o_conc_t0_10 <- PKNCAconc(
    data.frame(id = 1, time = c(0, times), conc = c(10, concs)),
    conc ~ time | id
  )
  o_res_t0_10 <- expect_no_warning(pk.nca(PKNCAdata(o_conc_t0_10, o_dose)))
  df_t0_10 <- as.data.frame(o_res_t0_10, filter_requested = TRUE)
  row_pbext_10 <- df_t0_10[df_t0_10$PPTESTCD == "aucivpbext.inf.obs", , drop = FALSE]
  expect_equal(nrow(row_pbext_10), 1L)
  expect_true(is.na(row_pbext_10$impute))
  expect_equal(row_pbext_10$PPORRES, 0, tolerance = 1e-12)
  expect_true(is.na(row_pbext_10$exclude))

  # With a measured t = 0 sample C(0) = 0 (<= C(0.25)): c0 is back-extrapolated
  # as 10 (aucivinf.obs = 50), while aucinf.obs integrates [0, 0.25] linearly
  # from 0 to C(0.25) = 10 * exp(-0.05) plus the exact [0.25, Inf) tail
  # 50 * exp(-0.05), giving 100 * (1 - 1.025 * exp(-0.05))
  o_conc_t0_0 <- PKNCAconc(
    data.frame(id = 1, time = c(0, times), conc = c(0, concs)),
    conc ~ time | id
  )
  o_res_t0_0 <- expect_no_warning(pk.nca(PKNCAdata(o_conc_t0_0, o_dose)))
  df_t0_0 <- as.data.frame(o_res_t0_0, filter_requested = TRUE)
  row_pbext_0 <- df_t0_0[df_t0_0$PPTESTCD == "aucivpbext.inf.obs", , drop = FALSE]
  expected_pbext_0 <- 100 * (1 - (0.5 * 0.25 * 10 * exp(-0.05) + 50 * exp(-0.05)) / 50)
  expect_equal(nrow(row_pbext_0), 1L)
  expect_true(is.na(row_pbext_0$impute))
  expect_equal(row_pbext_0$PPORRES, expected_pbext_0, tolerance = 1e-10)
  expect_true(is.na(row_pbext_0$exclude))
})
