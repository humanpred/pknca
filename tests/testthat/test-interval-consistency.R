# The warning for an interval specification whose parameters are not
# calculated on one basis

inconsistency_message <- function(intervals) {
  tryCatch(
    {
      warn_inconsistent_interval_parameters(intervals)
      NA_character_
    },
    pknca_warning_interval_inconsistent_parameters = conditionMessage
  )
}

test_that("a parameter from a single-dose AUC with an interval AUC warns", {
  expect_warning(
    warn_inconsistent_interval_parameters(data.frame(start = 0, end = 24, aucint.all = TRUE, cav.last = TRUE)),
    regexp = paste0(
      "aucint.all with cav.last [(]single-dose AUCs [(]AUClast, AUCall, AUCinf[)] mixed with interval AUCs [(]AUCint[)]; ",
      "AUClast mixed with AUCall[)] [(]1 interval[)]"
    ),
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, aucint.last = TRUE, cl.last = TRUE)),
    "aucint.last with cl.last (single-dose AUCs (AUClast, AUCall, AUCinf) mixed with interval AUCs (AUCint))",
    fixed = TRUE
  )
})

test_that("the interval clearances are judged, though they apply only at steady state", {
  # Unlike the multiple-dose MRT and Vss, they are built on an interval AUC
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, cl.int.all = TRUE, aucint.last = TRUE)),
    "aucint.last with cl.int.all (AUClast mixed with AUCall)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, cl.int.last = TRUE, cl.last = TRUE)),
    "cl.int.last with cl.last (single-dose AUCs (AUClast, AUCall, AUCinf) mixed with interval AUCs (AUCint))",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, cl.int.inf.obs = TRUE, vz.int.inf.pred = TRUE)),
    "cl.int.inf.obs with vz.int.inf.pred (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, cl.ivint.last = TRUE, aucivint.all = TRUE)),
    "aucivint.all with cl.ivint.last (AUClast mixed with AUCall)",
    fixed = TRUE
  )
  # They need a finite end:  at an infinite end they equal the clearances
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, cl.int.inf.obs = TRUE)),
    "cl.int.inf.obs (a parameter that needs a finite interval end) (1 interval)",
    fixed = TRUE
  )
  expect_true(
    all(c(
      "cl.int.last", "cl.int.inf.obs", "cl.ivint.last", "vz.int.all", "vss.int.inf.obs",
      "mrt.md.inf.obs", "vss.md.inf.obs", "mrt.ivmd.inf.obs", "vss.ivmd.inf.obs"
    ) %in% interval_consistent_sets()$judged)
  )
  # Multiple-dose MRT and Vss are judged on their Clast basis and finite end
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, mrt.md.inf.obs = TRUE, cl.int.inf.pred = TRUE)),
    "cl.int.inf.pred with mrt.md.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, mrt.md.inf.obs = TRUE, mrt.md.inf.pred = TRUE)),
    "mrt.md.inf.obs with mrt.md.inf.pred (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, mrt.md.inf.obs = TRUE)),
    "mrt.md.inf.obs (a parameter that needs a finite interval end) (1 interval)",
    fixed = TRUE
  )
})

test_that("parameters from AUCinf,obs and AUCinf,pred warn", {
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, cl.inf.obs = TRUE, vz.inf.pred = TRUE)),
    "cl.inf.obs with vz.inf.pred (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, vss.inf.obs = TRUE, mrt.inf.pred = TRUE)),
    "mrt.inf.pred with vss.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  # An AUC report with a parameter from the other extrapolation is common (the
  # percent extrapolated is reported both ways, for example)
  expect_true(is.na(inconsistency_message(data.frame(start = 0, end = Inf, aucinf.pred = TRUE, aucpext.inf.pred = TRUE, cl.inf.obs = TRUE))))
})

test_that("secondary parameters are judged by the AUCs they are calculated from", {
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, f.inf.obs = TRUE, cl.inf.pred = TRUE)),
    "cl.inf.pred with f.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_true(is.na(inconsistency_message(data.frame(start = 0, end = Inf, f.inf.obs = TRUE, cl.inf.obs = TRUE, ratio.auclast = TRUE))))
})

test_that("a parameter that takes an AUC through pknca_ref() is judged by that AUC", {
  # Renal clearance references its AUC with pknca_ref() rather than `depends`;
  # it and the parameters calculated from it are judged by that AUC
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, clr.inf.obs = TRUE, cl.inf.pred = TRUE)),
    "cl.inf.pred with clr.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_true(is.na(inconsistency_message(data.frame(start = 0, end = Inf, clr.last = TRUE, clr.inf.obs = TRUE, cl.inf.obs = TRUE))))
  expect_equal(parameter_basis_aucs()[["clr.inf.obs"]], "aucinf.obs")
  # No registered parameter is calculated from renal clearance, so one is
  # registered here
  local_interval_cols()
  add.interval.col(
    "clr.last.test.consistency",
    FUN = "identity",
    values = c(FALSE, TRUE),
    unit_type = "renal_clearance",
    pretty_name = "Test from renal clearance",
    desc = "Test parameter calculated from clr.last",
    depends = "clr.last",
    formalsmap = list(x = "clr.last")
  )
  expect_equal(parameter_basis_aucs()[["clr.last.test.consistency"]], "auclast")
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, clr.last.test.consistency = TRUE, vz.all = TRUE)),
    "clr.last.test.consistency with vz.all (AUClast mixed with AUCall)",
    fixed = TRUE
  )
})

test_that("parameters from AUClast and AUCall warn", {
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, cl.last = TRUE, vz.all = TRUE)),
    "cl.last with vz.all (AUClast mixed with AUCall)",
    fixed = TRUE
  )
})

test_that("a parameter that needs a finite end warns at an infinite end", {
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, cav.last = TRUE)),
    "cav.last (a parameter that needs a finite interval end)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, deg.fluc = TRUE)),
    "deg.fluc (a parameter that needs a finite interval end)",
    fixed = TRUE
  )
  # The same parameters with a finite end are consistent
  expect_true(is.na(inconsistency_message(data.frame(start = 0, end = 24, cav.last = TRUE))))
  expect_true(is.na(inconsistency_message(data.frame(start = 0, end = 24, deg.fluc = TRUE))))
})

test_that("consistent specifications do not warn", {
  # The usual single dose
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(
        start = 0, end = Inf, cmax = TRUE, tmax = TRUE, auclast = TRUE, aucinf.obs = TRUE,
        half.life = TRUE, cl.inf.obs = TRUE, vz.inf.obs = TRUE, mrt.inf.obs = TRUE
      )
    )
  )
  # Several AUCs (and AUMCs and percent extrapolated) are reported together
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(
        start = 0, end = Inf, auclast = TRUE, aucall = TRUE, aucinf.obs = TRUE, aucinf.pred = TRUE,
        aumclast = TRUE, aucpext.inf.obs = TRUE, aucpext.inf.pred = TRUE
      )
    )
  )
  # A parameter with its own inputs:  deg.fluc is calculated from cav.last
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(start = 0, end = 24, deg.fluc = TRUE, cav.last = TRUE, cmax = TRUE, cmin = TRUE)
    )
  )
  # Multiple-dose MRT and Vss combine the AUCint over the interval with the
  # extrapolation to infinity by design
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(
        start = 0, end = 24, aucint.last = TRUE, aucint.inf.obs = TRUE, cl.int.last = TRUE,
        mrt.md.inf.obs = TRUE, vss.md.inf.obs = TRUE
      )
    )
  )
  # Routes and sample types are not judged:  one interval often covers the IV
  # and oral arms of a crossover, or plasma and urine
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(start = 0, end = Inf, c0 = TRUE, tlag = TRUE, ae = TRUE, fe = TRUE, auclast = TRUE)
    )
  )
  # The multiple-dose MRT and Vss are calculated from the single-dose AUCs
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(start = 0, end = 24, auclast = TRUE, aucinf.obs = TRUE, cl.last = TRUE, mrt.md.inf.obs = TRUE, vss.md.inf.obs = TRUE)
    )
  )
  # A parameter that no AUC is involved in is consistent with every basis, so
  # a steady-state interval may report AUClast and Cav with the trough
  for (with_auc in list(
    c("cmax", "tmax", "auclast", "ctrough"),
    c("auclast", "ptr", "swing"),
    c("cmax", "tmax", "auclast", "cav.last", "ctrough"),
    c("cmax", "ctrough", "cl.inf.obs"),
    c("cmax", "ctrough", "half.life", "aucinf.obs")
  )) {
    intervals <- data.frame(start = 0, end = 24)
    intervals[with_auc] <- TRUE
    expect_no_warning(warn_inconsistent_interval_parameters(intervals))
  }
})

test_that("a parameter and its own inputs are judged by the same AUCs", {
  # deg.fluc is calculated from cav.last, so both are judged against aucint.last
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, aucint.last = TRUE, cav.last = TRUE, deg.fluc = TRUE)),
    "aucint.last with cav.last (single-dose AUCs (AUClast, AUCall, AUCinf) mixed with interval AUCs (AUCint))",
    fixed = TRUE
  )
  # Every pair is reported:  vz.inf.obs is calculated from cl.inf.obs, and both are
  # judged against mrt.inf.pred
  msg <- inconsistency_message(data.frame(start = 0, end = Inf, cl.inf.obs = TRUE, vz.inf.obs = TRUE, mrt.inf.pred = TRUE))
  expect_match(msg, "cl.inf.obs with mrt.inf.pred (AUCinf,obs mixed with AUCinf,pred)", fixed = TRUE)
  expect_match(msg, "mrt.inf.pred with vz.inf.obs (AUCinf,obs mixed with AUCinf,pred)", fixed = TRUE)
})

test_that("a long list of problems is cut short", {
  # Each row mixes cl.inf.obs with a different AUCinf,pred-based parameter, so each
  # gives its own problem
  pred_params <- c("cl.inf.pred", "vz.inf.pred", "mrt.inf.pred", "vss.inf.pred", "kel.inf.pred", "aucinf.pred", "aumcinf.pred")
  intervals <- data.frame(start = 0, end = Inf, cl.inf.obs = TRUE)
  intervals <- intervals[rep(1, length(pred_params)), ]
  for (i in seq_along(pred_params)) {
    intervals[[pred_params[i]]] <- seq_along(pred_params) == i
  }
  # aucinf.pred and aumcinf.pred are AUC reports, which are not judged on
  # AUCinf,obs and AUCinf,pred
  expect_length(strsplit(inconsistency_message(intervals), "\n")[[1]], 1 + length(pred_params) - 2)
  # Many distinct problems:  every pair of AUCinf,obs and AUCinf,pred parameters
  obs_params <- c("cl.inf.obs", "vz.inf.obs", "mrt.inf.obs", "vss.inf.obs", "kel.inf.obs")
  many <- data.frame(start = 0, end = Inf)
  many[c(obs_params, pred_params)] <- TRUE
  lines <- strsplit(inconsistency_message(many), "\n")[[1]]
  expect_length(lines, 1 + 20 + 1)
  expect_match(lines[length(lines)], "^  [.][.][.] and [0-9]+ more$")
})

test_that("every preset gives a consistent interval", {
  presets <- expect_registry_members(
    names(pknca_presets()),
    required = c("single_dose", "steady_state")
  )
  for (preset in presets) {
    for (end in c(24, Inf)) {
      intervals <- suppressWarnings(pknca_interval_table(0, end, preset = preset))
      expect_true(is.na(inconsistency_message(intervals)), info = paste(preset, end))
    }
  }
})

test_that("every interval that pknca_interval_table() gives is consistent", {
  # The check and the context selection are built from the same contexts, so a
  # disagreement between them is a bug in one of them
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
        for (clast_type in c("obs", "pred")) {
          for (auc_type in c("last", "all")) {
            for (end in c(24, Inf)) {
              intervals <-
                tryCatch(
                  pknca_interval_table(
                    0, end,
                    dosing = dosing, route = route, sample_type = sample_type,
                    tier = "all", clast_type = clast_type, auc_type = auc_type
                  ),
                  pknca_error_interval_no_parameters = function(e) NULL
                )
              if (!is.null(intervals)) {
                expect_true(
                  is.na(inconsistency_message(intervals)),
                  info = paste(dosing, route, sample_type, clast_type, auc_type, end)
                )
              }
            }
          }
        }
      }
    }
  }
})

test_that("one warning gives every inconsistency with the number of intervals", {
  intervals <-
    data.frame(
      start = c(0, 24, 48, 72),
      end = c(24, 48, 72, Inf),
      aucint.last = TRUE,
      cl.last = TRUE,
      deg.fluc = c(TRUE, TRUE, FALSE, TRUE)
    )
  warnings <- testthat::capture_warnings(warn_inconsistent_interval_parameters(intervals))
  expect_length(warnings, 1)
  msg <- warnings[[1]]
  # The rows with the same problem are counted together, whatever their end
  expect_match(msg, "aucint.last with cl.last (single-dose AUCs (AUClast, AUCall, AUCinf) mixed with interval AUCs (AUCint)) (4 intervals)", fixed = TRUE)
  # deg.fluc applies only to repeated dosing, so (as in pknca_interval_table())
  # it is not judged against an AUC basis
  expect_false(grepl("with deg.fluc", msg, fixed = TRUE))
  expect_match(msg, "deg.fluc (a parameter that needs a finite interval end) (1 interval)", fixed = TRUE)
})

test_that("PKNCAdata() and pk.nca() each warn once for the whole specification", {
  d_conc <- data.frame(conc = c(0, 2, 4, 3, 1, 0.5), time = c(0, 1, 2, 4, 8, 12))
  d_dose <- data.frame(dose = 10, time = 0)
  intervals <-
    data.frame(start = c(0, 0, 0), end = c(12, 24, Inf), cl.inf.obs = TRUE, vz.inf.pred = TRUE)
  expect_warning(
    o_data <- PKNCAdata(PKNCAconc(d_conc, conc~time), PKNCAdose(d_dose, dose~time), intervals = intervals),
    regexp = "cl.inf.obs with vz.inf.pred [(]AUCinf,obs mixed with AUCinf,pred[)] [(]3 intervals[)]",
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  # One warning for the three intervals, not one per interval
  warnings <- testthat::capture_warnings(pk.nca(o_data))
  expect_equal(sum(grepl("not calculated on one basis", warnings, fixed = TRUE)), 1)
})

test_that("the consistent sets follow the registry", {
  sets <- interval_consistent_sets()
  expect_true(all(c(
    "auclast", "cl.inf.obs", "cav.last", "f.inf.obs", "aucpext.inf.obs",
    "mrt.md.inf.obs", "vss.md.inf.obs"
  ) %in% sets$judged))
  # A parameter calculated from no AUC, or a repeated-dose parameter not built
  # on an interval AUC, is not judged
  expect_false(any(c("cmax", "ctrough", "sparse_auclast", "deg.fluc") %in% sets$judged))
  expect_true(all(c("cav.last", "ctrough", "deg.fluc") %in% sets$finite_only))
  # A new registration drops the cache, and the next call includes the new
  # parameter wherever its dependencies go
  original <- get("interval.cols", envir = PKNCA:::.PKNCAEnv)
  on.exit({
    assign("interval.cols", original, envir = PKNCA:::.PKNCAEnv)
    PKNCA:::interval_cols_clear_caches()
  })
  add.interval.col(
    "cl.test.consistency",
    FUN = "pk.calc.cl",
    values = c(FALSE, TRUE),
    unit_type = "clearance",
    pretty_name = "Test clearance",
    desc = "Test clearance from AUCinf,pred",
    depends = "aucinf.pred",
    formalsmap = list(auc = "aucinf.pred")
  )
  expect_false(exists("interval_consistent_sets", envir = PKNCA:::.PKNCAEnv))
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, cl.test.consistency = TRUE, vz.inf.obs = TRUE)),
    "cl.test.consistency with vz.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
})

pknca_test_consist_by_route <- function(auc) {
  auc * 2
}

test_that("interval consistency check judges by_route parameters on the interval's route", {
  local_interval_cols()
  assign("pknca_test_consist_by_route", pknca_test_consist_by_route, envir = globalenv())
  withr::defer(rm("pknca_test_consist_by_route", envir = globalenv()))

  # Default uses auclast ("last"), iv_bolus uses aucivall ("all")
  add.interval.col(
    "pknca_test_consist_br",
    FUN = "pknca_test_consist_by_route",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test consistency by route",
    desc = "Test consistency by route",
    formalsmap = list(auc = "auclast"),
    depends = "auclast",
    selection = list(concept = "clearance"),
    by_route = list(
      iv_bolus = list(
        formalsmap = list(auc = "aucivall"),
        depends = "aucivall"
      )
    )
  )

  # Direct calls with route argument
  ivl_with_last <- data.frame(start = 0, end = 24, pknca_test_consist_br = TRUE, auclast = TRUE)
  ivl_with_all <- data.frame(start = 0, end = 24, pknca_test_consist_br = TRUE, aucall = TRUE)

  expect_warning(
    warn_inconsistent_interval_parameters(ivl_with_last, route = "iv_bolus"),
    regexp = "AUClast mixed with AUCall",
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_no_warning(
    warn_inconsistent_interval_parameters(ivl_with_all, route = "iv_bolus")
  )
  expect_no_warning(
    warn_inconsistent_interval_parameters(ivl_with_last, route = "iv_infusion")
  )
  expect_warning(
    warn_inconsistent_interval_parameters(ivl_with_all, route = "iv_infusion"),
    regexp = "AUClast mixed with AUCall",
    class = "pknca_warning_interval_inconsistent_parameters"
  )

  # Via PKNCAdata() -> assert_intervals() using the dose object's route
  d_conc <- data.frame(id = 1, time = c(0, 1, 2, 4), conc = c(10, 5, 2, 0))
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose_bolus <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 0
  )
  o_dose_inf <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 1
  )
  expect_warning(
    PKNCAdata(o_conc, o_dose_bolus, intervals = ivl_with_last),
    regexp = "AUClast mixed with AUCall",
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_no_warning(
    PKNCAdata(o_conc, o_dose_bolus, intervals = ivl_with_all)
  )
  expect_no_warning(
    PKNCAdata(o_conc, o_dose_inf, intervals = ivl_with_last)
  )
  expect_warning(
    PKNCAdata(o_conc, o_dose_inf, intervals = ivl_with_all),
    regexp = "AUClast mixed with AUCall",
    class = "pknca_warning_interval_inconsistent_parameters"
  )

  # Continuous infusion (duration 24 sampled to 24) vs infusion (duration 1)
  add.interval.col(
    "pknca_test_consist_cont",
    FUN = "pknca_test_consist_by_route",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test consistency continuous",
    desc = "Test consistency continuous",
    formalsmap = list(auc = "auclast"),
    depends = "auclast",
    selection = list(concept = "clearance"),
    by_route = list(
      iv_continuous_infusion = list(
        formalsmap = list(auc = "aucall"),
        depends = "aucall"
      )
    )
  )
  d_conc_24 <- data.frame(
    id = 1, time = c(0, 1, 2, 4, 8, 24), conc = c(0, 2, 4, 6, 8, 10)
  )
  o_conc_24 <- PKNCAconc(d_conc_24, conc ~ time | id)
  o_dose_cont <- PKNCAdose(
    data.frame(id = 1, time = 0, dose = 100),
    dose ~ time | id,
    route = "intravascular",
    duration = 24
  )
  ivl_cont_last <- data.frame(
    start = 0, end = 24, pknca_test_consist_cont = TRUE, auclast = TRUE
  )
  ivl_cont_all <- data.frame(
    start = 0, end = 24, pknca_test_consist_cont = TRUE, aucall = TRUE
  )
  expect_equal(
    PKNCA:::intervals_route_classes(ivl_cont_last, o_dose_cont, o_conc_24),
    "iv_continuous_infusion"
  )
  expect_equal(
    PKNCA:::intervals_route_classes(ivl_cont_last, o_dose_inf, o_conc_24),
    "iv_infusion"
  )
  expect_warning(
    PKNCAdata(o_conc_24, o_dose_cont, intervals = ivl_cont_last),
    regexp = "AUClast mixed with AUCall",
    class = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_no_warning(
    PKNCAdata(o_conc_24, o_dose_cont, intervals = ivl_cont_all)
  )
  expect_no_warning(
    PKNCAdata(o_conc_24, o_dose_inf, intervals = ivl_cont_last)
  )
  expect_warning(
    PKNCAdata(o_conc_24, o_dose_inf, intervals = ivl_cont_all),
    regexp = "AUClast mixed with AUCall",
    class = "pknca_warning_interval_inconsistent_parameters"
  )
})

test_that("route-switching IV MRT and Vss are consistent with their auciv counterparts and flag mixed bases", {
  # Consistent bolus single-dose and steady-state requests
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(
        start = 0, end = Inf,
        aucivlast = TRUE, aucivinf.obs = TRUE,
        cl.iv.inf.obs = TRUE, vz.iv.inf.obs = TRUE,
        mrt.iv.last = TRUE, mrt.iv.inf.obs = TRUE,
        vss.iv.last = TRUE, vss.iv.inf.obs = TRUE
      ),
      route = "iv_bolus"
    )
  )
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(
        start = 0, end = 24,
        aucivint.inf.obs = TRUE, cl.ivint.inf.obs = TRUE,
        mrt.ivmd.inf.obs = TRUE, vss.ivmd.inf.obs = TRUE
      ),
      route = "iv_bolus"
    )
  )
  # Consistent infusion requests
  expect_no_warning(
    warn_inconsistent_interval_parameters(
      data.frame(
        start = 0, end = Inf,
        auclast = TRUE, aucinf.obs = TRUE,
        cl.inf.obs = TRUE, vz.inf.obs = TRUE,
        mrt.iv.last = TRUE, mrt.iv.inf.obs = TRUE,
        vss.iv.last = TRUE, vss.iv.inf.obs = TRUE
      ),
      route = "iv_infusion"
    )
  )
  # Mixed bases are flagged
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, mrt.iv.inf.obs = TRUE, cl.iv.inf.pred = TRUE)),
    "cl.iv.inf.pred with mrt.iv.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = Inf, vss.iv.inf.obs = TRUE, cl.iv.inf.pred = TRUE)),
    "cl.iv.inf.pred with vss.iv.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, mrt.iv.last = TRUE, aucivall = TRUE)),
    "aucivall with mrt.iv.last (AUClast mixed with AUCall)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, vss.iv.last = TRUE, cl.ivint.inf.obs = TRUE)),
    "cl.ivint.inf.obs with vss.iv.last (single-dose AUCs (AUClast, AUCall, AUCinf) mixed with interval AUCs (AUCint))",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, mrt.ivmd.inf.obs = TRUE, cl.ivint.inf.pred = TRUE)),
    "cl.ivint.inf.pred with mrt.ivmd.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
  expect_match(
    inconsistency_message(data.frame(start = 0, end = 24, vss.ivmd.inf.obs = TRUE, cl.ivint.inf.pred = TRUE)),
    "cl.ivint.inf.pred with vss.ivmd.inf.obs (AUCinf,obs mixed with AUCinf,pred)",
    fixed = TRUE
  )
})

test_that("intervals_route_classes resolves routes with POSIXct times and relative numeric intervals", {
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")

  # Single IV bolus subject with POSIXct times and relative numeric interval [0, 24]
  d_conc_bolus <- data.frame(
    ID = 1,
    time = t0 + c(0.25, 0.5, 1, 2, 4, 8, 24) * 3600,
    conc = 10 * exp(-0.2 * c(0.25, 0.5, 1, 2, 4, 8, 24))
  )
  d_dose_bolus <- data.frame(ID = 1, time = t0, dose = 100)
  o_conc_bolus <- PKNCAconc(d_conc_bolus, conc ~ time | ID)
  o_dose_bolus <- PKNCAdose(
    d_dose_bolus, dose ~ time | ID,
    route = "intravascular", duration = 0
  )
  iv_bolus <- data.frame(
    start = 0, end = 24,
    aucivlast = TRUE, mrt.iv.last = TRUE, vss.iv.last = TRUE
  )
  expect_equal(
    PKNCA:::intervals_route_classes(iv_bolus, o_dose_bolus, o_conc_bolus),
    "iv_bolus"
  )
  expect_no_warning(
    PKNCAdata(o_conc_bolus, o_dose_bolus, intervals = iv_bolus)
  )

  # Mixed bolus (ID 1) and infusion (ID 2) with POSIXct times and relative
  # numeric intervals [0, 24]: exercises the non-trivial dose-matching path
  d_conc_mix <- rbind(
    d_conc_bolus,
    data.frame(
      ID = 2,
      time = t0 + c(0, 0.5, 1, 2, 4, 8, 24) * 3600,
      conc = c(0, 30, 50, 40, 20, 5, 0.5)
    )
  )
  d_dose_mix <- data.frame(
    ID = c(1, 2),
    time = c(t0, t0),
    dose = c(100, 100),
    route = c("intravascular", "intravascular"),
    dur = c(0, 1)
  )
  o_conc_mix <- PKNCAconc(d_conc_mix, conc ~ time | ID)
  o_dose_mix <- PKNCAdose(
    d_dose_mix, dose ~ time | ID,
    route = "route", duration = "dur"
  )
  iv_mix <- data.frame(
    ID = c(1, 2),
    start = c(0, 0),
    end = c(24, 24),
    aucivlast = c(TRUE, FALSE),
    auclast = c(FALSE, TRUE),
    mrt.iv.last = c(TRUE, TRUE),
    vss.iv.last = c(TRUE, TRUE)
  )
  expect_equal(
    PKNCA:::intervals_route_classes(iv_mix, o_dose_mix, o_conc_mix),
    c("iv_bolus", "iv_infusion")
  )
  expect_no_warning(
    PKNCAdata(o_conc_mix, o_dose_mix, intervals = iv_mix)
  )

  # Continuous infusion (duration 4 h, last sample at 4 h) with POSIXct times
  # and relative numeric interval [0, 4]
  d_conc_ci <- data.frame(
    ID = 1,
    time = t0 + c(0, 1, 2, 4) * 3600,
    conc = c(0, 10, 20, 30)
  )
  d_dose_ci <- data.frame(ID = 1, time = t0, dose = 100, dur = 4)
  o_conc_ci <- PKNCAconc(d_conc_ci, conc ~ time | ID)
  o_dose_ci <- PKNCAdose(
    d_dose_ci, dose ~ time | ID,
    route = "intravascular", duration = "dur"
  )
  expect_equal(
    PKNCA:::intervals_route_classes(
      data.frame(start = 0, end = 4, mrt.iv.last = TRUE),
      o_dose_ci, o_conc_ci
    ),
    "iv_continuous_infusion"
  )

  # Ungrouped POSIXct interval spanning both bolus and infusion collapses to NA
  iv_dt_ungrouped <- data.frame(
    start = t0, end = t0 + 24 * 3600, mrt.iv.last = TRUE
  )
  expect_equal(
    PKNCA:::intervals_route_classes(iv_dt_ungrouped, o_dose_mix, o_conc_mix),
    NA_character_
  )

  # Confirm by_route consistency check resolves iv_bolus with POSIXct times and
  # relative numeric interval [0, 24]
  local_interval_cols()
  assign("pknca_test_consist_by_route", pknca_test_consist_by_route, envir = globalenv())
  withr::defer(rm("pknca_test_consist_by_route", envir = globalenv()))
  add.interval.col(
    "pknca_test_consist_dt_br",
    FUN = "pknca_test_consist_by_route",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Test consistency dt by route",
    desc = "Test consistency dt by route",
    formalsmap = list(auc = "auclast"),
    depends = "auclast",
    selection = list(concept = "clearance"),
    by_route = list(
      iv_bolus = list(
        formalsmap = list(auc = "aucivall"),
        depends = "aucivall"
      )
    )
  )
  # Consistent on each route: bolus with aucivall, infusion with auclast
  iv_dt_br_ok <- data.frame(
    ID = c(1, 2),
    start = c(0, 0),
    end = c(24, 24),
    aucivall = c(TRUE, FALSE),
    auclast = c(FALSE, TRUE),
    pknca_test_consist_dt_br = c(TRUE, TRUE)
  )
  expect_no_warning(
    PKNCAdata(o_conc_mix, o_dose_mix, intervals = iv_dt_br_ok)
  )
  # Inconsistent on bolus row: bolus with auclast instead of aucivall
  iv_dt_br_bad <- data.frame(
    ID = c(1, 2),
    start = c(0, 0),
    end = c(24, 24),
    auclast = c(TRUE, TRUE),
    pknca_test_consist_dt_br = c(TRUE, TRUE)
  )
  expect_warning(
    PKNCAdata(o_conc_mix, o_dose_mix, intervals = iv_dt_br_bad),
    regexp = "AUClast mixed with AUCall",
    class = "pknca_warning_interval_inconsistent_parameters"
  )
})

test_that("intervals_route_classes resolves multi-bolus intervals to plain-basis iv_infusion", {
  d_conc_2b <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4, 8, 12, 13, 14, 16, 24),
    conc = c(10, 8, 6, 4, 2, 1, 9, 7, 5, 1.5)
  )
  d_dose_2b <- data.frame(ID = 1, time = c(0, 12), dose = c(50, 50))
  o_conc_2b <- PKNCAconc(d_conc_2b, conc ~ time | ID)
  o_dose_2b <- PKNCAdose(
    d_dose_2b, dose ~ time | ID,
    route = "intravascular", duration = 0
  )
  iv_2b <- data.frame(
    start = c(0, 0),
    end = c(12, Inf),
    aucinf.obs = c(FALSE, TRUE),
    mrt.iv.inf.obs = c(TRUE, TRUE)
  )
  expect_equal(
    PKNCA:::intervals_route_classes(iv_2b, o_dose_2b, o_conc_2b),
    c("iv_bolus", "iv_infusion")
  )
  expect_no_warning(
    PKNCAdata(
      o_conc_2b, o_dose_2b,
      intervals = data.frame(
        start = 0, end = Inf, aucinf.obs = TRUE, mrt.iv.inf.obs = TRUE
      )
    )
  )

  # Untimed doses: one bolus row per group across two groups stays iv_bolus;
  # grouped rows resolve per group and mixed ungrouped rows collapse to NA
  o_dose_untimed_1each <- PKNCAdose(
    data.frame(ID = c(1, 2), dose = c(50, 50)),
    dose ~ . | ID,
    route = "intravascular", duration = 0
  )
  expect_equal(
    PKNCA:::intervals_route_classes(
      data.frame(start = 0, end = Inf, mrt.iv.inf.obs = TRUE),
      o_dose_untimed_1each
    ),
    "iv_bolus"
  )
  o_dose_untimed_mix <- PKNCAdose(
    data.frame(ID = c(1, 2), dose = c(50, 50), dur = c(0, 2)),
    dose ~ . | ID,
    route = "intravascular", duration = "dur"
  )
  expect_equal(
    PKNCA:::intervals_route_classes(
      data.frame(start = 0, end = Inf, mrt.iv.inf.obs = TRUE),
      o_dose_untimed_mix
    ),
    NA_character_
  )
  expect_equal(
    PKNCA:::intervals_route_classes(
      data.frame(ID = c(1, 2), start = 0, end = Inf, mrt.iv.inf.obs = TRUE),
      o_dose_untimed_mix
    ),
    c("iv_bolus", "iv_infusion")
  )
})

pknca_test_pair_cross_fun <- function(x, y) {
  x + y
}

test_that("pair_reason uses the generic fallback when dimensions overlap but no basis fits both", {
  local_interval_cols()
  assign("pknca_test_pair_cross_fun", pknca_test_pair_cross_fun, envir = globalenv())
  withr::defer(rm("pknca_test_pair_cross_fun", envir = globalenv()))
  add.interval.col(
    "pknca_test_cross_a",
    FUN = "pknca_test_pair_cross_fun",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Cross A",
    desc = "Cross A",
    formalsmap = list(x = "auclast", y = "aucint.all"),
    depends = c("auclast", "aucint.all"),
    selection = list(concept = "clearance")
  )
  add.interval.col(
    "pknca_test_cross_b",
    FUN = "pknca_test_pair_cross_fun",
    values = c(FALSE, TRUE),
    unit_type = "auc",
    pretty_name = "Cross B",
    desc = "Cross B",
    formalsmap = list(x = "aucall", y = "aucint.last"),
    depends = c("aucall", "aucint.last"),
    selection = list(concept = "clearance")
  )
  expect_warning(
    warn_inconsistent_interval_parameters(
      data.frame(
        start = 0, end = 24,
        pknca_test_cross_a = TRUE,
        pknca_test_cross_b = TRUE
      )
    ),
    regexp = "pknca_test_cross_a with pknca_test_cross_b \\(not calculated on one basis\\) \\(1 interval\\)",
    class = "pknca_warning_interval_inconsistent_parameters"
  )
})

test_that("intervals_route_classes handles edge cases and expanded uniform POSIXct rows", {
  d_conc_sub1 <- data.frame(
    ID = 1,
    time = c(0, 1, 2, 4),
    conc = c(0, 10, 20, 30)
  )
  d_dose_sub12 <- data.frame(
    ID = c(1, 2),
    time = c(0, 0),
    dose = c(100, 100),
    dur = c(4, 4)
  )
  o_conc_sub1 <- PKNCAconc(d_conc_sub1, conc ~ time | ID)
  o_dose_sub12 <- PKNCAdose(
    d_dose_sub12, dose ~ time | ID,
    route = "intravascular", duration = "dur"
  )
  iv_sub12 <- data.frame(
    ID = c(1, 2), start = c(0, 0), end = c(4, 4), mrt.iv.last = TRUE
  )

  # Zero-row intervals return character(0)
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sub12[0, , drop = FALSE], o_dose_sub12),
    character(0)
  )

  # Missing route attribute defaults to extravascular; missing duration
  # attribute treats intravascular doses as bolus
  o_dose_no_route <- dplyr::mutate(o_dose_sub12, route = NULL)
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sub12, o_dose_no_route),
    c("extravascular", "extravascular")
  )
  o_dose_no_dur <- dplyr::mutate(o_dose_sub12, dur = NULL)
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sub12, o_dose_no_dur),
    c("iv_bolus", "iv_bolus")
  )

  # Infusion group without matching concentration rows falls back to iv_infusion
  # while a matched continuous infusion resolves to iv_continuous_infusion
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sub12, o_dose_sub12, o_conc_sub1),
    c("iv_continuous_infusion", "iv_infusion")
  )

  # Interval row whose group is absent from o_dose defaults to extravascular,
  # and rows with NA start or end remain NA_character_
  o_dose_b1 <- PKNCAdose(
    data.frame(ID = 1, time = 0, dose = 100),
    dose ~ time | ID,
    route = "intravascular", duration = 0
  )
  expect_identical(
    PKNCA:::intervals_route_classes(
      data.frame(ID = c(1, 2), start = c(0, 0), end = c(24, 24)),
      o_dose_b1
    ),
    c("iv_bolus", "extravascular")
  )
  expect_identical(
    PKNCA:::intervals_route_classes(
      data.frame(ID = c(1, 1), start = c(NA_real_, 0), end = c(24, NA_real_)),
      o_dose_b1
    ),
    c(NA_character_, NA_character_)
  )

  # Ungrouped POSIXct interval expanded across multiple groups collapses back
  # to the shared route class when all groups agree
  t0 <- as.POSIXct("2025-01-01 08:00:00", tz = "UTC")
  d_conc_dt <- data.frame(
    ID = rep(1:2, each = 3),
    time = c(t0 + c(0, 1, 24) * 3600, t0 + c(2, 3, 26) * 3600),
    conc = c(10, 5, 1, 12, 6, 2)
  )
  d_dose_dt <- data.frame(
    ID = c(1, 2),
    time = c(t0, t0 + 2 * 3600),
    dose = c(100, 100)
  )
  o_conc_dt <- PKNCAconc(d_conc_dt, conc ~ time | ID)
  o_dose_dt <- PKNCAdose(
    d_dose_dt, dose ~ time | ID,
    route = "intravascular", duration = 0
  )
  iv_dt_ungrp <- data.frame(
    start = t0, end = t0 + 24 * 3600, mrt.iv.last = TRUE
  )
  expect_identical(
    PKNCA:::intervals_route_classes(iv_dt_ungrp, o_dose_dt, o_conc_dt),
    "iv_bolus"
  )
})

test_that("intervals_route_classes pools sparse concentrations and keeps sparse bolus/infusion classes", {
  # Sparse 2 h IV infusion: ID 1 sampled only at 1 h (<= 2 h), ID 2 at 4 h,
  # ID 3 at 24 h; pooled last sample is 24 h so the group is iv_infusion
  d_conc_sp_inf <- data.frame(
    Trt = "A",
    ID = c(1, 2, 3),
    time = c(1, 4, 24),
    conc = c(50, 30, 5)
  )
  d_dose_sp_inf <- data.frame(
    Trt = "A",
    ID = 1:3,
    time = 0,
    dose = 100
  )
  o_conc_sp_inf <- PKNCAconc(d_conc_sp_inf, conc ~ time | Trt + ID, sparse = TRUE)
  o_dose_sp_inf <- PKNCAdose(
    d_dose_sp_inf, dose ~ time | Trt + ID,
    route = "intravascular", duration = 2
  )
  iv_sp <- data.frame(Trt = "A", start = 0, end = 24, mrt.iv.last = TRUE)
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sp, o_dose_sp_inf, o_conc_sp_inf),
    "iv_infusion"
  )

  # Sparse continuous infusion where a late time point has only NA conc:
  # NA conc rows are excluded from sparse_mean_profile(), so last sample is 2 h
  d_conc_sp_na <- data.frame(
    Trt = "A",
    ID = c(1, 2, 3),
    time = c(1, 2, 24),
    conc = c(50, 60, NA_real_)
  )
  o_conc_sp_na <- PKNCAconc(d_conc_sp_na, conc ~ time | Trt + ID, sparse = TRUE)
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sp, o_dose_sp_inf, o_conc_sp_na),
    "iv_continuous_infusion"
  )

  # Sparse IV bolus with per-subject dose rows stays iv_bolus
  o_dose_sp_b <- PKNCAdose(
    d_dose_sp_inf, dose ~ time | Trt + ID,
    route = "intravascular", duration = 0
  )
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sp, o_dose_sp_b, o_conc_sp_inf),
    "iv_bolus"
  )

  # Sparse IV subjects with mismatched doses fall back cleanly during
  # validation rather than aborting PKNCAdata() before pk.nca()
  d_dose_sp_mis <- d_dose_sp_inf
  d_dose_sp_mis$dur <- c(0, 2, 2)
  o_dose_sp_mis <- PKNCAdose(
    d_dose_sp_mis, dose ~ time | Trt + ID,
    route = "intravascular", duration = "dur"
  )
  expect_identical(
    PKNCA:::intervals_route_classes(iv_sp, o_dose_sp_mis, o_conc_sp_inf),
    NA_character_
  )
  o_data_sp_mis <- PKNCAdata(o_conc_sp_inf, o_dose_sp_mis, intervals = iv_sp)
  expect_error(
    pk.nca(o_data_sp_mis),
    class = "pknca_error_sparse_dose_mismatch"
  )
})

test_that("intervals_route_classes matches integer and double subject IDs across tables", {
  pairs <- list(
    list(dose = c(100000L, 200000L), other = c(100000, 200000)),
    list(dose = c(100000, 200000), other = c(100000L, 200000L))
  )
  for (pair in pairs) {
    # IV bolus: dose vs intervals
    o_dose_bolus <- PKNCAdose(
      data.frame(
        subject = pair$dose,
        time = 0,
        dose = 100,
        route = "intravascular",
        duration = 0
      ),
      dose ~ time | subject,
      route = "route",
      duration = "duration"
    )
    iv_bolus <- data.frame(
      subject = pair$other,
      start = 0,
      end = 4,
      aucivlast = TRUE,
      mrt.iv.last = TRUE
    )
    expect_identical(
      PKNCA:::intervals_route_classes(iv_bolus, o_dose_bolus),
      c("iv_bolus", "iv_bolus")
    )

    # Continuous infusion: dose vs intervals and conc
    o_dose_inf <- PKNCAdose(
      data.frame(
        subject = pair$dose,
        time = 0,
        dose = 100,
        route = "intravascular",
        duration = 4
      ),
      dose ~ time | subject,
      route = "route",
      duration = "duration"
    )
    o_conc_inf <- PKNCAconc(
      data.frame(
        subject = rep(pair$other, each = 3L),
        time = rep(c(0, 2, 4), 2L),
        conc = rep(c(0, 5, 10), 2L)
      ),
      conc ~ time | subject
    )
    iv_inf <- data.frame(
      subject = pair$other,
      start = 0,
      end = 4,
      auclast = TRUE
    )
    expect_identical(
      PKNCA:::intervals_route_classes(iv_inf, o_dose_inf, o_conc = o_conc_inf),
      c("iv_continuous_infusion", "iv_continuous_infusion")
    )
  }
})
