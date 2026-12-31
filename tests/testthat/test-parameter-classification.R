# Registry snapshot/restore lives in helper-interval-cols.R
# (local_interval_cols()) so that every test file restores the same way.

# Completeness ------------------------------------------------------------
#
# These are the gates:  a parameter added without a concept, or promoted into
# or out of the default report, fails here until the change is deliberate.

test_that("every PKNCA parameter resolves to a concept in the vocabulary", {
  expect_equal(
    pknca_check_parameter_classification()$parameter,
    character(0)
  )
})

test_that("every interval column except start and end has exactly one classification row", {
  # The table is the registry's parameter list in registry order, so a
  # parameter can never be calculable yet unknown to interval selection.
  expect_equal(
    pknca_parameter_table()$parameter,
    setdiff(names(get.interval.cols()), c("start", "end"))
  )
})

test_that("a parameter registered at run time has a classification row at once", {
  local_interval_cols()
  add.interval.col(
    "pknca_test_new_col_",
    FUN = NA,
    values = c(FALSE, TRUE),
    unit_type = "unitless",
    pretty_name = "Test: new parameter",
    desc = "Coverage test for a new parameter row"
  )
  row <- pknca_parameter_table("pknca_test_new_col_")
  expect_equal(row$parameter, "pknca_test_new_col_")
  expect_equal(row$tier, "uncommon")
  # Without a concept it is listed as unclassifiable, not dropped
  expect_equal(pknca_check_parameter_classification()$parameter, "pknca_test_new_col_")
})

test_that("a registry restored by assignment does not leave a stale classification", {
  # Restoring a saved registry bypasses add.interval.col()'s cache
  # invalidation, so the classification must notice the parameter set changed
  # on its own.  The mid-test restore assigns interval.cols only --
  # deliberately not the caches -- because that is what an outside restorer
  # does.
  local_interval_cols()
  saved <- get("interval.cols", envir = PKNCA:::.PKNCAEnv)
  add.interval.col(
    "pknca_test_stale_cache_col_",
    FUN = NA,
    values = c(FALSE, TRUE),
    unit_type = "unitless",
    pretty_name = "Test: stale cache",
    desc = "Coverage test for cache invalidation"
  )
  # Rebuild the cache while the temporary parameter is registered
  expect_true("pknca_test_stale_cache_col_" %in% pknca_parameter_table()$parameter)
  assign("interval.cols", saved, envir = PKNCA:::.PKNCAEnv)
  expect_false("pknca_test_stale_cache_col_" %in% pknca_parameter_table()$parameter)
  expect_equal(pknca_check_parameter_classification()$parameter, character(0))
})

test_that("every concept in the vocabulary is used by at least one parameter", {
  used <- unique(pknca_parameter_table()$concept)
  expect_equal(setdiff(pknca_concepts(), used), character(0))
})

test_that("no concept name collides with a parameter name", {
  # `include`/`exclude` accept either, so the two namespaces must not overlap
  expect_equal(
    intersect(pknca_concepts(), names(get.interval.cols())),
    character(0)
  )
})

test_that("the common tier is exactly the reviewed set", {
  # Changing this list changes what a default report contains, so it is
  # deliberate rather than incidental.  An IV bolus uses the C0-back-extrapolated
  # counterparts of the plain AUC, extrapolation, and clearance parameters.
  tbl <- pknca_parameter_table()
  expect_equal(
    sort(tbl$parameter[tbl$tier == "common"]),
    sort(c(
      # Concentrations and times
      "cmax", "tmax", "ctrough", "count.conc",
      # Exposure
      "auclast", "aucinf.obs", "aucint.inf.obs", "aucpext.inf.obs",
      "aucivlast", "aucivinf.obs", "aucivint.inf.obs",
      "aucivpext.inf.obs", "aucivpbext.inf.obs",
      # Terminal phase
      "half.life",
      # Disposition
      "cl.inf.obs", "cl.int.inf.obs", "cl.iv.inf.obs", "cl.ivint.inf.obs",
      # Intravenous
      "c0", "ceoi",
      # Excreta
      "ae", "fe", "clr.inf.obs", "volpk"
    ))
  )
})

test_that("the only common interval AUC is AUCint extrapolated with the observed last concentration", {
  # The AUC over a dosing interval is reported extrapolated to the end of the
  # interval (plain for extravascular/infusion, C0-back-extrapolated for IV
  # bolus); the AUC over the observations alone is asked for by name
  tbl <- pknca_parameter_table()
  common <- tbl$parameter[tbl$tier == "common"]
  common_interval_aucs <- grep("^au(m)?c(iv)?int", common, value = TRUE)
  expect_setequal(common_interval_aucs, c("aucint.inf.obs", "aucivint.inf.obs"))
})

test_that("every deprecated sparse parameter is in the uncommon tier", {
  # A deprecated name must not appear in a default report, so a new deprecated
  # name cannot be registered as common.
  tbl <- pknca_parameter_table()
  deprecated <- names(deprecated_sparse_parameters)
  expect_gt(length(deprecated), 0)
  expect_true(all(deprecated %in% tbl$parameter))
  expect_equal(
    tbl$tier[match(deprecated, tbl$parameter)],
    rep("uncommon", length(deprecated)),
    info = paste(deprecated, collapse = ", ")
  )
})

test_that("every parameter has a non-empty route and dosing within the vocabulary", {
  classification <- PKNCA:::parameter_classification()
  expect_registry_members(
    names(classification$route),
    required = c("auclast", "cmax")
  )
  expect_registry_members(
    names(classification$dosing),
    required = c("auclast", "cmax")
  )
  bad_route <-
    names(classification$route)[
      vapply(
        classification$route,
        function(x) length(x) == 0 || !all(x %in% pknca_routes()),
        TRUE
      )
    ]
  expect_equal(bad_route, character(0))
  bad_dosing <-
    names(classification$dosing)[
      vapply(
        classification$dosing,
        function(x) length(x) == 0 || !all(x %in% pknca_dosing()),
        TRUE
      )
    ]
  expect_equal(bad_dosing, character(0))
})

# Declared and derived must agree ----------------------------------------

test_that("sample_type is interval exactly when a volume is required", {
  tbl <- pknca_parameter_table()
  specs <- PKNCA:::set_requires_inputs(tbl$parameter)
  needs_volume <- vapply(specs, function(x) isTRUE(x$requires_volume), TRUE)
  expect_equal(
    sort(tbl$parameter[tbl$sample_type == "interval"]),
    sort(names(needs_volume)[needs_volume])
  )
})

test_that("nothing calculated from c0 is available extravascularly", {
  classification <- PKNCA:::parameter_classification()
  from_c0 <- expect_registry_members(
    intersect(
      PKNCA:::parameter_deps_for_route("c0", route = "extravascular"),
      names(classification$route)
    ),
    required = c("c0", "aucivlast")
  )
  extravascular <-
    from_c0[vapply(classification$route[from_c0], function(x) "extravascular" %in% x, TRUE)]
  expect_equal(extravascular, character(0))
})

test_that("anything needing a dose duration is intravenous", {
  classification <- PKNCA:::parameter_classification()
  specs <- PKNCA:::set_requires_inputs(names(classification$route))
  needs_duration <- expect_registry_members(
    names(specs)[vapply(specs, function(x) isTRUE(x$requires_dose_dur), TRUE)],
    required = "ceoi"
  )
  extravascular <-
    needs_duration[
      vapply(classification$route[needs_duration], function(x) "extravascular" %in% x, TRUE)
    ]
  expect_equal(extravascular, character(0))
})

test_that("the multiple-dose family is the closure of the declared seeds", {
  tbl <- pknca_parameter_table()
  expect_equal(
    sort(setdiff(tbl$parameter[tbl$dosing == "multiple,steady_state"], names(parameter_renames()))),
    sort(c(
      "ctrough", "ctrough.dn", "ptr", "deg.fluc", "swing",
      "aucabove.trough.all",
      # The ratios and metabolite ratios of two of them
      "ratio.ctrough", "ratio.aucabove.trough.all", "mr.ctrough", "mr.aucabove.trough.all"
    ))
  )
  md_steady_state <- c(
    "mrt.md.inf.obs", "mrt.md.inf.pred", "vss.md.inf.obs", "vss.md.inf.pred",
    "mrt.ivmd.inf.obs", "mrt.ivmd.inf.pred", "vss.ivmd.inf.obs", "vss.ivmd.inf.pred"
  )
  expect_true(all(tbl$dosing[match(md_steady_state, tbl$parameter)] == "steady_state"))
  # None of them is offered for a first dose, at any tier
  routes <- expect_registry_members(
    pknca_routes(),
    required = c("extravascular", "iv_bolus")
  )
  for (route in routes) {
    offered <- pknca_interval_table(0, 24, dosing = "first_dose", route = route, tier = "all")
    offered <- names(offered)[vapply(offered, function(x) any(x %in% TRUE), TRUE)]
    expect_equal(intersect(offered, tbl$parameter[tbl$dosing == "multiple,steady_state"]), character(), info = route)
  }
})

test_that("dose_normalized marks exactly the pk.calc.dn parameters", {
  tbl <- pknca_parameter_table()
  all_intervals <- get.interval.cols()
  from_dn <-
    names(all_intervals)[
      vapply(all_intervals, function(x) identical(x$FUN, "pk.calc.dn"), TRUE)
    ]
  expect_equal(sort(tbl$parameter[tbl$dose_normalized]), sort(from_dn))
})

test_that("every dose-normalized parameter takes the concept of its base parameter", {
  all_intervals <- get.interval.cols()
  dose_normalized <- PKNCA:::parameter_classification()$dose_normalized
  dn_params <- names(dose_normalized)[dose_normalized]
  expect_length(dn_params, 15)
  concepts <- PKNCA:::parameter_classification()$concept
  for (p in dn_params) {
    base <- all_intervals[[p]]$formalsmap$parameter
    expect_equal(concepts[[p]], concepts[[base]], info = p)
    expect_false(is.na(concepts[[p]]), info = p)
    expect_false(identical(concepts[[p]], "total_dose"), info = p)
  }
})

test_that("clast.pred is a concentration, not a half-life diagnostic", {
  # It is returned by pk.calc.half.life(), so it would otherwise inherit the
  # half-life concept from `depends`
  expect_equal(pknca_parameter_table("clast.pred")$concept, "last_conc")
  expect_equal(pknca_parameter_table("lambda.z")$concept, "half_life")
})

test_that("the aucint parameters are not single-dose only", {
  # The "inf" in aucint.inf.obs names the extrapolation used for the tail, not
  # the end of the interval:  over a bounded interval it extrapolates to the
  # interval end, which is how AUCtau is calculated at steady state
  for (p in c("aucint.inf.obs", "aucint.inf.pred")) {
    expect_equal(
      pknca_parameter_table(p)$dosing,
      "single,first_dose,multiple,steady_state",
      info = p
    )
  }
  # ... while extrapolating a whole profile to infinity is
  expect_equal(pknca_parameter_table("aucinf.obs")$dosing, "single")
})

test_that("the interval clearances apply to steady state only", {
  # Before steady state the dose over the AUC of a dosing interval exceeds the
  # clearance, and after a single dose over a bounded interval it does too.
  # Enumerated from the registry so that a new clearance on an interval AUC,
  # or a new parameter calculated from one, is held to the same rule.
  all_intervals <- get.interval.cols()
  interval_clearances <-
    names(all_intervals)[vapply(
      X = all_intervals,
      FUN = function(x) {
        identical(x$FUN, "pk.calc.cl") && any(x$depends %in% pknca_interval_auc_roots())
      },
      FUN.VALUE = TRUE
    )]
  # The enumeration finds the clearances it is meant to
  expect_true(all(c("cl.int.inf.obs", "cl.ivint.last") %in% interval_clearances))
  family <- unique(unlist(lapply(X = interval_clearances, FUN = get.parameter.deps)))
  expect_true(all(c("vz.int.inf.obs", "vss.ivint.all") %in% family))
  tbl <- pknca_parameter_table()
  expect_equal(
    stats::setNames(tbl$dosing[match(family, tbl$parameter)], family),
    stats::setNames(rep("steady_state", length(family)), family)
  )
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
      offered <- pknca_interval_table(0, 24, dosing = dosing, route = route, tier = "all")
      offered <- names(offered)[vapply(offered, function(x) any(x %in% TRUE), TRUE)]
      expect_equal(intersect(offered, family), character(0), info = paste(route, dosing))
    }
  }
  # The whole-profile clearances still apply wherever their AUC does
  expect_equal(pknca_parameter_table("cl.last")$dosing, "single,first_dose,multiple,steady_state")
  expect_equal(pknca_parameter_table("cl.inf.obs")$dosing, "single")
})

test_that("a declared dosing propagates as declared, intersecting declared ancestors", {
  # Each test parameter is a distinct calculation (its own formalsmap), since
  # parameters calculated by the same call are treated as one calculation
  local_interval_cols()
  add.interval.col(
    "pknca_test_seed_ss_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_a_"),
    selection = list(dosing = "steady_state")
  )
  add.interval.col(
    "pknca_test_seed_rep_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_b_"),
    selection = list(dosing = c("multiple", "steady_state"))
  )
  add.interval.col(
    "pknca_test_child_ss_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_seed_ss_"),
    depends = "pknca_test_seed_ss_"
  )
  add.interval.col(
    "pknca_test_child_rep_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_seed_rep_"),
    depends = "pknca_test_seed_rep_"
  )
  add.interval.col(
    "pknca_test_child_both_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_seed_ss_", dose = "pknca_test_seed_rep_"),
    depends = c("pknca_test_seed_ss_", "pknca_test_seed_rep_")
  )
  dosing <- PKNCA:::parameter_classification()$dosing
  expect_equal(dosing[["pknca_test_child_ss_"]], "steady_state")
  expect_equal(dosing[["pknca_test_child_rep_"]], c("multiple", "steady_state"))
  expect_equal(dosing[["pknca_test_child_both_"]], "steady_state")
  # A parameter unrelated to the seeds keeps its own classification
  expect_equal(dosing[["cmax"]], pknca_dosing())
})

test_that("a declared parameter below another keeps its declaration and passes on both", {
  local_interval_cols()
  add.interval.col(
    "pknca_test_parent_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_a_"),
    selection = list(dosing = c("multiple", "steady_state"))
  )
  add.interval.col(
    "pknca_test_declared_child_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_parent_"),
    depends = "pknca_test_parent_",
    selection = list(dosing = "steady_state")
  )
  add.interval.col(
    "pknca_test_grandchild_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_declared_child_"),
    depends = "pknca_test_declared_child_"
  )
  dosing <- PKNCA:::parameter_classification()$dosing
  expect_equal(dosing[["pknca_test_declared_child_"]], "steady_state")
  expect_equal(dosing[["pknca_test_grandchild_"]], "steady_state")
})

test_that("a declared dosing outranks the single-dose rule for extrapolation to infinity", {
  local_interval_cols()
  add.interval.col(
    "pknca_test_seed_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_a_"),
    selection = list(dosing = c("multiple", "steady_state"))
  )
  add.interval.col(
    "pknca_test_child_inf_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "aucinf.obs", dose = "pknca_test_seed_"),
    depends = c("aucinf.obs", "pknca_test_seed_")
  )
  dosing <- PKNCA:::parameter_classification()$dosing
  expect_equal(dosing[["pknca_test_child_inf_"]], c("multiple", "steady_state"))
  # Without the declared parameter above it, it would be single-dose
  expect_equal(dosing[["cl.inf.obs"]], "single")
})

test_that("declared dosings with none in common above one parameter are an error", {
  local_interval_cols()
  add.interval.col(
    "pknca_test_seed_single_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_a_"),
    selection = list(dosing = "single")
  )
  add.interval.col(
    "pknca_test_seed_ss_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_b_"),
    selection = list(dosing = "steady_state")
  )
  add.interval.col(
    "pknca_test_child_disjoint_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_seed_single_", dose = "pknca_test_seed_ss_"),
    depends = c("pknca_test_seed_single_", "pknca_test_seed_ss_")
  )
  expect_error(
    PKNCA:::parameter_classification(),
    regexp = "'pknca_test_child_disjoint_'.*pknca_test_seed_single_ [(]single[)]; pknca_test_seed_ss_ [(]steady_state[)]",
    class = "pknca_error_selection_dosing_disjoint"
  )
})

test_that("a parameter calculated from a sparse parameter is sparse", {
  # The registry flag is set only where pk.nca() needs it to route a
  # calculation, so the standard error and degrees of freedom produced
  # alongside a sparse AUC are not flagged
  tbl <- pknca_parameter_table()
  for (p in c("sparse_auc_se", "sparse_auc_df", "sparse_aumc_se", "sparse_aumc_df")) {
    expect_true(tbl$sparse[tbl$parameter == p], info = p)
  }
  expect_false(tbl$sparse[tbl$parameter == "auclast"])
})

test_that("secondary marks the parameters needing more than one profile", {
  tbl <- pknca_parameter_table()
  expect_equal(
    sort(setdiff(tbl$parameter[tbl$secondary], names(parameter_renames()))),
    sort(c(
      # Compares two administrations, on each AUC basis
      "f.inf.obs", "f.inf.pred", "f.last", "f.all", "f.int.last", "f.int.all",
      "f.int.inf.obs", "f.int.inf.pred",
      # Needs an amount excreted and a plasma AUC
      "clr.last", "clr.all", "clr.inf.obs", "clr.inf.pred",
      "clr.int.last", "clr.int.all", "clr.int.inf.obs", "clr.int.inf.pred",
      # Compares the same parameter between two profiles
      paste0(
        rep(c("ratio.", "mr."), each = 38),
        c(
          "auclast", "aucall", "aucint.last", "aucint.all", "aucivint.last", "aucivint.all", "c0",
          "cmax", "cmin", "clast.obs", "cav.last", "cav.int.last", "cav.int.all", "cav.all",
          "cav.ivint.last", "cav.ivint.all", "ctrough", "cstart", "ceoi", "aucabove.predose.all",
          "aucabove.trough.all", "ae", "aucivlast", "aucivall", "cav.iv.last", "cav.iv.all",
          "aucinf.obs", "aucinf.pred", "aucint.inf.obs", "aucint.inf.pred", "aucivint.inf.obs",
          "aucivint.inf.pred", "aucivinf.obs", "aucivinf.pred", "cav.int.inf.obs",
          "cav.int.inf.pred", "cav.ivint.inf.obs", "cav.ivint.inf.pred"
        )
      )
    ))
  )
  # Fe needs only the amount excreted and the dose, both from one profile
  expect_false(tbl$secondary[tbl$parameter == "fe"])
})

test_that("ceoi is for a finite infusion only", {
  # A continuous infusion has no end of infusion to measure a concentration at
  expect_equal(pknca_parameter_table("ceoi")$route, "iv_infusion")
})

test_that("back-extrapolation to c0 is bolus-only", {
  # There is no back-extrapolated triangle for an infusion, even when a
  # parameter also needs a dose duration
  all_iv <- "iv_bolus,iv_infusion,iv_continuous_infusion"
  expect_equal(pknca_parameter_table("c0")$route, "iv_bolus")
  expect_equal(pknca_parameter_table("aucivinf.obs")$route, "iv_bolus")
  expect_equal(pknca_parameter_table("aucivpext.inf.obs")$route, "iv_bolus")
  expect_equal(pknca_parameter_table("aucivpext.inf.pred")$route, "iv_bolus")
  expect_equal(pknca_parameter_table("cl.iv.inf.obs")$route, "iv_bolus")
  expect_equal(pknca_parameter_table("vz.iv.inf.obs")$route, "iv_bolus")
  expect_equal(pknca_parameter_table("mrt.ivint.all")$route, "iv_bolus")
  # A dose duration without C0 back-extrapolation applies to every IV route
  # (and to a bolus, where the duration is zero)
  expect_equal(pknca_parameter_table("mrt.iv.inf.obs")$route, all_iv)
  expect_equal(pknca_parameter_table("vss.iv.inf.obs")$route, all_iv)
})

test_that("classify_routes() keeps C0-based duration parameters bolus-only and plain IV parameters on all IV routes", {
  routes <- PKNCA:::classify_routes(get.interval.cols())
  bolus_targets <- c(
    "mrt.iv.all", "vss.iv.all", "kel.iv.all", "thalf.eff.iv.all",
    "mrt.ivint.all", "vss.ivint.inf.obs"
  )
  expect_equal(
    routes[bolus_targets],
    stats::setNames(rep(list("iv_bolus"), length(bolus_targets)), bolus_targets)
  )
  bolus_family <- c(
    "cav.iv.last", "cav.iv.all",
    "cav.ivint.last", "cav.ivint.all", "cav.ivint.inf.obs", "cav.ivint.inf.pred",
    "mrt.ivint.last", "mrt.ivint.inf.obs", "mrt.ivint.inf.pred",
    "vss.ivint.last", "vss.ivint.all", "vss.ivint.inf.pred",
    "kel.ivint.last", "kel.ivint.all", "kel.ivint.inf.obs", "kel.ivint.inf.pred",
    "thalf.eff.ivint.last", "thalf.eff.ivint.all", "thalf.eff.ivint.inf.obs",
    "thalf.eff.ivint.inf.pred"
  )
  for (p in bolus_family) {
    expect_equal(routes[[p]], "iv_bolus", info = p)
  }
  all_iv <- c("iv_bolus", "iv_infusion", "iv_continuous_infusion")
  iv_family <- c(
    "mrt.iv.inf.obs", "mrt.iv.inf.pred", "mrt.iv.last",
    "vss.iv.inf.obs", "vss.iv.inf.pred", "vss.iv.last",
    "kel.iv.inf.obs", "kel.iv.inf.pred", "kel.iv.last",
    "thalf.eff.iv.inf.obs", "thalf.eff.iv.inf.pred", "thalf.eff.iv.last",
    "mrt.ivmd.inf.obs", "mrt.ivmd.inf.pred",
    "vss.ivmd.inf.obs", "vss.ivmd.inf.pred"
  )
  for (p in iv_family) {
    expect_equal(routes[[p]], all_iv, info = p)
  }
})

test_that("every parameter descending from c0 on a non-bolus route is bolus-only unless it declares otherwise", {
  all_intervals <- get.interval.cols()
  routes <- PKNCA:::classify_routes(all_intervals)
  from_c0_inf <- intersect(
    PKNCA:::parameter_deps_for_route("c0", route = "iv_infusion"),
    names(routes)
  )
  expect_gt(length(from_c0_inf), 0L)
  for (p in from_c0_inf) {
    declared <- all_intervals[[p]]$selection$route
    expected <- if (is.null(declared)) "iv_bolus" else declared
    expect_equal(routes[[p]], expected, info = p)
  }
  # Parameters descending from c0 only through a by_route$iv_bolus override
  # stay on all routes that their non-bolus dependencies allow
  all_iv <- c("iv_bolus", "iv_infusion", "iv_continuous_infusion")
  bolus_only_override <- setdiff(
    intersect(get.parameter.deps("c0"), names(routes)),
    from_c0_inf
  )
  expect_true(all(c(
    "deg.fluc", "mrt.iv.inf.obs", "vss.iv.inf.obs", "kel.iv.inf.obs",
    "thalf.eff.iv.inf.obs", "mrt.ivmd.inf.obs", "vss.ivmd.inf.obs"
  ) %in% bolus_only_override))
  expect_equal(routes[["deg.fluc"]], pknca_routes())
  for (p in setdiff(bolus_only_override, "deg.fluc")) {
    expect_equal(routes[[p]], all_iv, info = p)
  }
})

test_that("classify_routes() handles empty, single-parameter, and custom registrations", {
  expect_equal(PKNCA:::classify_routes(list()), list())
  all_intervals <- get.interval.cols()
  expect_equal(
    PKNCA:::classify_routes(all_intervals["cmax"]),
    list(cmax = pknca_routes())
  )
  expect_equal(
    PKNCA:::classify_routes(all_intervals["c0"]),
    list(c0 = "iv_bolus")
  )
  expect_equal(
    PKNCA:::classify_routes(all_intervals["mrt.iv.inf.obs"]),
    list(mrt.iv.inf.obs = c("iv_bolus", "iv_infusion", "iv_continuous_infusion"))
  )

  local_interval_cols()
  add.interval.col(
    "pknca_test_c0_dur_",
    FUN = "pk.calc.mrt.iv",
    values = c(FALSE, TRUE),
    unit_type = "time",
    pretty_name = "Test C0 duration",
    desc = "Test: from c0, needs a dose duration",
    formalsmap = list(auc = "aucivall", aumc = "aumcivall"),
    depends = c("aucivall", "aumcivall")
  )
  add.interval.col(
    "pknca_test_c0_declared_",
    FUN = "pk.calc.mrt.iv",
    values = c(FALSE, TRUE),
    unit_type = "time",
    pretty_name = "Test C0 declared",
    desc = "Test: from c0, declared route",
    formalsmap = list(auc = "aucivall", aumc = "aumcivall"),
    depends = c("aucivall", "aumcivall"),
    selection = list(route = "iv_infusion")
  )
  routes <- PKNCA:::classify_routes(get.interval.cols())
  expect_equal(routes[["pknca_test_c0_dur_"]], "iv_bolus")
  expect_equal(routes[["pknca_test_c0_declared_"]], "iv_infusion")
})

test_that("the bolus-only set is exactly what back-extrapolation reaches", {
  classification <- PKNCA:::parameter_classification()
  bolus_only <-
    names(classification$route)[
      vapply(classification$route, identical, TRUE, y = "iv_bolus")
    ]
  # The c0 parameter, and the IV interval AUCs and AUMCs that back-extrapolate
  # C0 of the dose that starts the interval themselves (evaluated on a
  # non-bolus route so parameters that use C0 only via by_route$iv_bolus stay
  # on all IV routes)
  seeds <- c("c0", "aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred",
             "aumcivint.last", "aumcivint.all", "aumcivint.inf.obs", "aumcivint.inf.pred")
  from_back_extrapolation <-
    intersect(
      unique(unlist(lapply(seeds, PKNCA:::parameter_deps_for_route, route = "iv_infusion"))),
      names(classification$route)
    )
  expect_equal(sort(bolus_only), sort(from_back_extrapolation))
  bolus_only_current <- setdiff(bolus_only, names(parameter_renames()))
  expect_length(bolus_only_current, 109L)
  # 15 of them are the ratios, and 15 the metabolite ratios, of the others that
  # have one
  expect_equal(
    sort(bolus_only_current[startsWith(bolus_only_current, "ratio.")]),
    sort(intersect(paste0("ratio.", bolus_only_current), bolus_only_current))
  )
  expect_equal(
    sort(bolus_only_current[startsWith(bolus_only_current, "mr.")]),
    sort(intersect(paste0("mr.", bolus_only_current), bolus_only_current))
  )
  expect_equal(sum(startsWith(bolus_only_current, "ratio.")), 15L)
  expect_equal(sum(startsWith(bolus_only_current, "mr.")), 15L)
})

test_that("tlag is extravascular", {
  # tlag is measured from spot samples.  The equivalent for an interval
  # collection is a different calculation that PKNCA does not have.
  expect_equal(pknca_parameter_table("tlag")$route, "extravascular")
  expect_equal(pknca_parameter_table("tlag")$sample_type, "spot")
})

# pknca_concept() ---------------------------------------------------------

test_that("pknca_concept() reads the attribute from the calculation function", {
  expect_equal(pknca_concept(pk.calc.cmax), "peak_conc")
  expect_equal(pknca_concept(pk.calc.cl), "clearance")
})

test_that("excretion-rate parameters have distinct rate and time concepts", {
  expect_true("peak_excretion_rate" %in% pknca_concepts())
  expect_equal(pknca_concept(pk.calc.ermax), "peak_excretion_rate")
  expect_equal(pknca_concept(pk.calc.ertmax), "peak_time")
  expect_equal(pknca_concept(pk.calc.ertlst), "last_time")
  expect_equal(pknca_concept(pk.calc.erint), "excretion_rate")
  expect_equal(pknca_concept(pk.calc.erlst), "excretion_rate")
  tbl <- pknca_parameter_table(c("ermax", "ertmax", "ertlst", "erint", "erlst"))
  expect_equal(
    tbl$concept,
    c("peak_excretion_rate", "peak_time", "last_time", "excretion_rate", "excretion_rate")
  )
})

test_that("a function with no concept gives NULL", {
  # pk.calc.dn() computes whatever its base parameter is, so it has none
  expect_null(pknca_concept(pk.calc.dn))
})

test_that("the replacement form sets the attribute and validates", {
  f <- function(conc) max(conc)
  pknca_concept(f) <- "peak_conc"
  expect_equal(pknca_concept(f), "peak_conc")
  expect_error(pknca_concept(f) <- 1)
  expect_error(pknca_concept(f) <- c("a", "b"))
  expect_error(pknca_concept(f) <- NA_character_)
})

# add.interval.col() validation ------------------------------------------

test_that("tier must be one of the tiers", {
  local_interval_cols()
  expect_error(
    add.interval.col(
      "test_tier", FUN = "pk.calc.cmax", unit_type = "conc",
      pretty_name = "Test", tier = "sometimes"
    )
  )
})

test_that("selection must be a named list of known elements", {
  local_interval_cols()
  expect_error(
    add.interval.col(
      "test_sel", FUN = "pk.calc.cmax", unit_type = "conc",
      pretty_name = "Test", selection = "peak_conc"
    ),
    class = "pknca_error_selection_not_list"
  )
  expect_error(
    add.interval.col(
      "test_sel", FUN = "pk.calc.cmax", unit_type = "conc",
      pretty_name = "Test", selection = list(nonexistent = "x")
    ),
    class = "pknca_error_selection_unknown_element"
  )
  expect_error(
    add.interval.col(
      "test_sel", FUN = "pk.calc.cmax", unit_type = "conc",
      pretty_name = "Test", selection = list(route = "oral")
    )
  )
  expect_error(
    add.interval.col(
      "test_sel", FUN = "pk.calc.cmax", unit_type = "conc",
      pretty_name = "Test", selection = list(dosing = "sometimes")
    )
  )
})

test_that("dosing_propagates is a flag that needs a dosing", {
  local_interval_cols()
  expect_error(
    add.interval.col(
      "test_sel", FUN = "pk.calc.cmax", unit_type = "conc",
      pretty_name = "Test", selection = list(dosing_propagates = FALSE)
    ),
    class = "pknca_error_selection_dosing_propagates_without_dosing"
  )
  expect_error(
    add.interval.col(
      "test_sel", FUN = "pk.calc.cmax", unit_type = "conc",
      pretty_name = "Test", selection = list(dosing = "single", dosing_propagates = NA)
    ),
    regexp = "dosing_propagates"
  )
  expect_false("test_sel" %in% names(get.interval.cols()))
  # `dosing` is matched exactly, not by its prefix in `dosing_propagates`
  add.interval.col(
    "test_sel", FUN = "pk.calc.cmax", unit_type = "conc",
    pretty_name = "Test", selection = list(dosing = "single", dosing_propagates = FALSE)
  )
  expect_equal(get.interval.cols()$test_sel$selection$dosing_propagates, FALSE)
})

test_that("a dosing that does not propagate covers the results of its calculation only", {
  local_interval_cols()
  # A parameter reported only for steady state, with a second result of the
  # same calculation, a dose-normalized form of that result, and a parameter
  # calculated from it
  add.interval.col(
    "pknca_test_reported_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_a_"),
    selection = list(dosing = "steady_state", dosing_propagates = FALSE)
  )
  add.interval.col(
    "pknca_test_reported_output_", FUN = NA, values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    depends = "pknca_test_reported_"
  )
  add.interval.col(
    "pknca_test_reported_output_.dn", FUN = "pk.calc.dn", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(parameter = "pknca_test_reported_output_"),
    depends = "pknca_test_reported_output_"
  )
  add.interval.col(
    "pknca_test_from_reported_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_reported_"),
    depends = "pknca_test_reported_"
  )
  # A valid-only declaration below it, which the reporting one does not
  # intersect with
  add.interval.col(
    "pknca_test_valid_below_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_reported_", dose = "pknca_test_auc_b_"),
    depends = "pknca_test_reported_",
    selection = list(dosing = c("single", "first_dose"))
  )
  add.interval.col(
    "pknca_test_from_valid_below_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_valid_below_"),
    depends = "pknca_test_valid_below_"
  )
  dosing <- PKNCA:::parameter_classification()$dosing
  expect_equal(dosing[["pknca_test_reported_"]], "steady_state")
  expect_equal(dosing[["pknca_test_reported_output_"]], "steady_state")
  expect_equal(dosing[["pknca_test_reported_output_.dn"]], "steady_state")
  expect_equal(dosing[["pknca_test_from_reported_"]], pknca_dosing())
  expect_equal(dosing[["pknca_test_valid_below_"]], c("single", "first_dose"))
  expect_equal(dosing[["pknca_test_from_valid_below_"]], c("single", "first_dose"))
})

test_that("a non-propagating dosing does not intersect with propagating declarations or override a covered result's own dosing", {
  local_interval_cols()
  add.interval.col(
    "pknca_test_np_seed_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_np_"),
    selection = list(dosing = c("single", "steady_state"), dosing_propagates = FALSE)
  )
  add.interval.col(
    "pknca_test_prop_seed_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_prop_"),
    selection = list(dosing = c("multiple", "steady_state"))
  )
  # Below both a non-propagating declaration and a propagating one: gets the
  # propagating set only, not the intersection ("steady_state")
  add.interval.col(
    "pknca_test_below_both_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_np_seed_", dose = "pknca_test_prop_seed_"),
    depends = c("pknca_test_np_seed_", "pknca_test_prop_seed_")
  )
  # Non-propagating beside a disjoint propagating declaration: no error, gets
  # the propagating set
  add.interval.col(
    "pknca_test_prop_disjoint_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_auc_disjoint_"),
    selection = list(dosing = "first_dose")
  )
  add.interval.col(
    "pknca_test_below_disjoint_", FUN = "pk.calc.cl", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(auc = "pknca_test_np_seed_", dose = "pknca_test_prop_disjoint_"),
    depends = c("pknca_test_np_seed_", "pknca_test_prop_disjoint_")
  )
  # Covered results of the non-propagating seed: one without its own
  # declaration inherits the seed's dosing, while covered results with their
  # own declarations keep their own
  add.interval.col(
    "pknca_test_np_out_default_", FUN = NA, values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    depends = "pknca_test_np_seed_"
  )
  add.interval.col(
    "pknca_test_np_out_own_", FUN = NA, values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    depends = "pknca_test_np_seed_",
    selection = list(dosing = c("multiple", "steady_state"))
  )
  add.interval.col(
    "pknca_test_np_dn_own_", FUN = "pk.calc.dn", values = c(FALSE, TRUE),
    unit_type = "clearance", pretty_name = "Test", desc = "Test",
    formalsmap = list(parameter = "pknca_test_np_seed_"),
    depends = "pknca_test_np_seed_",
    selection = list(dosing = "single")
  )
  expect_no_error(dosing <- PKNCA:::parameter_classification()$dosing)
  expect_equal(dosing[["pknca_test_below_both_"]], c("multiple", "steady_state"))
  expect_equal(dosing[["pknca_test_below_disjoint_"]], "first_dose")
  expect_equal(dosing[["pknca_test_np_out_default_"]], c("single", "steady_state"))
  expect_equal(dosing[["pknca_test_np_out_own_"]], c("multiple", "steady_state"))
  expect_equal(dosing[["pknca_test_np_dn_own_"]], "single")
})

test_that("the half-life is not offered for a first dose, and what is calculated from it is", {
  # Whether a parameter is reported for a dosing pattern does not decide
  # whether what is calculated from it is:  aucint.inf.obs extrapolates with
  # lambda.z, and is offered for a first dose without the half-life
  classification <- PKNCA:::parameter_classification()
  fit_outputs <-
    c("half.life", "lambda.z", "r.squared", "adj.r.squared", "lambda.z.corrxy",
      "lambda.z.time.first", "lambda.z.time.last", "lambda.z.n.points",
      "lambda.z.n.points.blq", "clast.pred", "span.ratio", "tobit.residual",
      "adj.tobit.residual",
      # The dose-normalized form of one of them
      "clast.pred.dn")
  for (p in fit_outputs) {
    expect_equal(classification$dosing[[p]], c("single", "multiple", "steady_state"), info = p)
  }
  expect_true("aucint.inf.obs" %in% get.parameter.deps("half.life"))
  for (p in c("aucint.inf.obs", "aucint.inf.pred", "mrt.int.inf.obs", "kel.int.inf.obs")) {
    expect_equal(classification$dosing[[p]], pknca_dosing(), info = p)
  }
})

# Third-party parameters --------------------------------------------------

test_that("a parameter with no concept registers and calculates, but is not classified", {
  local_interval_cols()
  other_package_fun <- function(conc) max(conc)
  assign("other_package_fun", other_package_fun, envir = globalenv())
  withr::defer(rm("other_package_fun", envir = globalenv()))

  expect_no_error(
    add.interval.col(
      "other_package_param", FUN = "other_package_fun", unit_type = "conc",
      pretty_name = "Other package parameter"
    )
  )
  tbl <- pknca_parameter_table("other_package_param")
  expect_true(is.na(tbl$concept))
  expect_equal(tbl$tier, "uncommon")
  expect_equal(
    pknca_check_parameter_classification()$parameter,
    "other_package_param"
  )
})

test_that("a third-party parameter can declare its concept on its function", {
  local_interval_cols()
  other_package_fun2 <- function(conc) max(conc)
  pknca_concept(other_package_fun2) <- "peak_conc"
  assign("other_package_fun2", other_package_fun2, envir = globalenv())
  withr::defer(rm("other_package_fun2", envir = globalenv()))

  add.interval.col(
    "other_package_param2", FUN = "other_package_fun2", unit_type = "conc",
    pretty_name = "Other package parameter"
  )
  expect_equal(pknca_parameter_table("other_package_param2")$concept, "peak_conc")
  expect_equal(pknca_check_parameter_classification()$parameter, character(0))
})

test_that("registering a parameter invalidates the cached classification", {
  local_interval_cols()
  before <- nrow(pknca_parameter_table())
  other_package_fun3 <- function(conc) max(conc)
  assign("other_package_fun3", other_package_fun3, envir = globalenv())
  withr::defer(rm("other_package_fun3", envir = globalenv()))
  add.interval.col(
    "other_package_param3", FUN = "other_package_fun3", unit_type = "conc",
    pretty_name = "Other package parameter"
  )
  expect_equal(nrow(pknca_parameter_table()), before + 1)
})

# pknca_parameter_table() -------------------------------------------------

test_that("pknca_parameter_table() describes the requested parameters", {
  ret <- pknca_parameter_table(c("cmax", "cl.inf.obs"))
  expect_equal(ret$parameter, c("cmax", "cl.inf.obs"))
  expect_equal(ret$concept, c("peak_conc", "clearance"))
  expect_equal(
    names(ret),
    c(
      "parameter", "concept", "tier", "sample_type", "sparse", "secondary",
      "dose_normalized", "route", "dosing"
    )
  )
})

test_that("pknca_parameter_table() errors for a name that is not a parameter", {
  expect_error(
    pknca_parameter_table("nonexistent"),
    class = "pknca_error_invalid_param_name"
  )
})

pknca_test_route_cls_auc <- function(auc) {
  auc * 2
}

pknca_test_route_cls_iv <- function(auc, duration.dose) {
  auc + duration.dose
}

test_that("classify_routes() uses per-route dependency graphs for by_route parameters", {
  local_interval_cols()
  assign("pknca_test_route_cls_auc", pknca_test_route_cls_auc, envir = globalenv())
  assign("pknca_test_route_cls_iv", pknca_test_route_cls_iv, envir = globalenv())
  withr::defer(rm(list = c("pknca_test_route_cls_auc", "pknca_test_route_cls_iv"), envir = globalenv()))

  # Reaches c0/aucivlast only on iv_bolus; default reaches auclast -> all 4 routes
  add.interval.col(
    "pknca_test_cls_all_routes",
    FUN = "pknca_test_route_cls_auc",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test all routes",
    desc = "Test all routes",
    formalsmap = list(auc = "auclast"),
    depends = "auclast",
    by_route = list(
      iv_bolus = list(
        formalsmap = list(auc = "aucivlast"),
        depends = "aucivlast"
      )
    )
  )
  # Also takes duration.dose -> all 3 IV routes, not extravascular, not bolus-only
  add.interval.col(
    "pknca_test_cls_iv_routes",
    FUN = "pknca_test_route_cls_iv",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test IV routes",
    desc = "Test IV routes",
    formalsmap = list(auc = "auclast"),
    depends = "auclast",
    by_route = list(
      iv_bolus = list(
        formalsmap = list(auc = "aucivlast"),
        depends = "aucivlast"
      )
    )
  )
  # Default reaches c0 -> stays bolus-only
  add.interval.col(
    "pknca_test_cls_bolus_only",
    FUN = "pknca_test_route_cls_auc",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test bolus only",
    desc = "Test bolus only",
    formalsmap = list(auc = "aucivlast"),
    depends = "aucivlast"
  )

  cls <- PKNCA:::parameter_classification()
  expect_equal(cls$route[["pknca_test_cls_all_routes"]], pknca_routes())
  expect_equal(
    cls$route[["pknca_test_cls_iv_routes"]],
    c("iv_bolus", "iv_infusion", "iv_continuous_infusion")
  )
  expect_equal(cls$route[["pknca_test_cls_bolus_only"]], "iv_bolus")
})
