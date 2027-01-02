# Verify that table-driven registrations in R/pk.calc.simple-registry.R and
# R/auc-registry.R produce a registry identical to
# tests/testthat/fixtures/registry-expected.rds in parameter count, order,
# every registered field, classification, CDISC codes, and summary instructions.

registry_test_identify_fn <- function(fn) {
  if (is.null(fn)) {
    return(NA_character_)
  }
  ns <- asNamespace("PKNCA")
  for (nm in sort(ls(ns, all.names = TRUE), method = "radix")) {
    obj <- get(nm, envir = ns)
    if (is.function(obj) && identical(fn, obj)) {
      return(nm)
    }
  }
  paste0("OTHER:", deparse1(fn, width.cutoff = 500L))
}

registry_test_deparse_field <- function(x) {
  deparse1(x, width.cutoff = 500L)
}

registry_test_dump_interval_cols <- function() {
  cols <- get.interval.cols()
  params <- names(cols)
  n <- length(params)
  out <- data.frame(
    parameter = params,
    field_names = character(n),
    FUN = character(n),
    FUN_sparse = character(n),
    values = character(n),
    unit_type = character(n),
    pretty_name = character(n),
    desc = character(n),
    formalsmap = character(n),
    formalsmap_sparse = character(n),
    depends = character(n),
    datatype = character(n),
    pptestcd_cdisc = character(n),
    pptest_cdisc = character(n),
    formula = character(n),
    formula_note = character(n),
    tier = character(n),
    selection = character(n),
    historical_names = character(n),
    historical_of = character(n),
    sparse_only = logical(n),
    stringsAsFactors = FALSE
  )
  for (i in seq_len(n)) {
    spec <- cols[[i]]
    out$field_names[[i]] <- paste(names(spec), collapse = ",")
    out$FUN[[i]] <- as.character(spec$FUN)
    out$FUN_sparse[[i]] <- as.character(spec$FUN_sparse)
    out$values[[i]] <- registry_test_deparse_field(spec$values)
    out$unit_type[[i]] <- spec$unit_type
    out$pretty_name[[i]] <- spec$pretty_name
    out$desc[[i]] <- spec$desc
    out$formalsmap[[i]] <- registry_test_deparse_field(spec$formalsmap)
    out$formalsmap_sparse[[i]] <-
      registry_test_deparse_field(spec$formalsmap_sparse)
    out$depends[[i]] <- registry_test_deparse_field(spec$depends)
    out$datatype[[i]] <- spec$datatype
    out$pptestcd_cdisc[[i]] <-
      registry_test_deparse_field(spec$pptestcd_cdisc)
    out$pptest_cdisc[[i]] <- registry_test_deparse_field(spec$pptest_cdisc)
    out$formula[[i]] <-
      if (is.null(spec$formula)) NA_character_ else spec$formula
    out$formula_note[[i]] <-
      if (is.null(spec$formula_note)) NA_character_ else spec$formula_note
    out$tier[[i]] <- spec$tier
    out$selection[[i]] <- registry_test_deparse_field(spec$selection)
    out$historical_names[[i]] <-
      registry_test_deparse_field(spec$historical_names)
    out$historical_of[[i]] <-
      if (is.null(spec$historical_of)) NA_character_ else spec$historical_of
    out$sparse_only[[i]] <- spec_is_sparse_only(spec)
  }
  out
}

registry_test_dump_summary <- function() {
  summ <- PKNCA.set.summary()
  params <- sort(names(summ), method = "radix")
  n <- length(params)
  out <- data.frame(
    parameter = params,
    description = character(n),
    point = character(n),
    spread = character(n),
    rounding = character(n),
    spread_for = character(n),
    stringsAsFactors = FALSE
  )
  for (i in seq_len(n)) {
    entry <- summ[[params[[i]]]]
    out$description[[i]] <- entry$description
    out$point[[i]] <- registry_test_identify_fn(entry$point)
    out$spread[[i]] <- registry_test_identify_fn(entry$spread)
    out$rounding[[i]] <- registry_test_deparse_field(entry$rounding)
    out$spread_for[[i]] <-
      if (is.null(entry$spread_for)) NA_character_ else entry$spread_for
  }
  out
}

registry_test_first_diff <- function(actual, expected, key_col = "parameter") {
  common_cols <- intersect(names(expected), names(actual))
  n_check <- min(nrow(actual), nrow(expected))
  for (i in seq_len(n_check)) {
    for (col in common_cols) {
      val_act <- actual[[col]][[i]]
      val_exp <- expected[[col]][[i]]
      if (!identical(val_act, val_exp)) {
        return(
          sprintf(
            "First mismatch at row %d (parameter '%s'), field '%s': got %s, expected %s",
            i,
            expected[[key_col]][[i]],
            col,
            deparse1(val_act),
            deparse1(val_exp)
          )
        )
      }
    }
  }
  NULL
}

# `tests/testthat/fixtures/registry-expected.rds` records the expected
# parameter registry, classification table, CDISC codes, and summary
# instructions for the package.
#
# Fixture elements and fields:
# - `interval_cols` (data.frame of `get.interval.cols()` in registration
#   order): `parameter`, `field_names` (every field name on each entry in
#   order), `FUN`, `FUN_sparse`, `values`, `unit_type`, `pretty_name`, `desc`,
#   `formalsmap`, `formalsmap_sparse`, `depends`, `datatype`,
#   `pptestcd_cdisc`, `pptest_cdisc`, `formula`, `formula_note`, `tier`,
#   `selection`, `historical_names`, `historical_of`, and
#   `sparse_only` (`spec_is_sparse_only()`). `add.interval.col()` does not
#   store a `sparse` field (that argument is retired); sparse-only status is
#   captured by `FUN` (`NA`), `FUN_sparse`, `formalsmap_sparse`, `sparse_only`,
#   and `parameter_table$sparse`.
# - `parameter_table` (`pknca_parameter_table()`): `parameter`, `concept`,
#   `tier`, `sample_type`, `sparse`, `secondary`, `dose_normalized`, `route`,
#   `dosing`.
# - `cdisc_codes` (deterministic columns of `pknca_cdisc_codes()`, excluding
#   `in_ct`): `parameter`, `tier`, `variant`, `pptestcd_cdisc`,
#   `pptest_cdisc`.
# - `summary` (`PKNCA.set.summary()`): `parameter`, `description`, `point`,
#   `spread`, `rounding`, `spread_for`.
registry_test_read_fixture <- function() {
  readRDS(testthat::test_path("fixtures", "registry-expected.rds"))
}

registry_test_expect_summary_equal <- function(live_summary, expected_summary) {
  # Under covr, namespace functions are replaced with instrumented copies after
  # PKNCA.set.summary() stores the originals, so identical() cannot match point
  # or spread functions to their namespace bindings.
  if (identical(Sys.getenv("R_COVR"), "true")) {
    fn_cols <- c("point", "spread")
    keep_live <- setdiff(names(live_summary), fn_cols)
    keep_expected <- setdiff(names(expected_summary), fn_cols)
    live_summary <- live_summary[, keep_live, drop = FALSE]
    expected_summary <- expected_summary[, keep_expected, drop = FALSE]
  }
  diff_msg <- registry_test_first_diff(live_summary, expected_summary)
  expect_equal(live_summary, expected_summary, info = diff_msg)
}

test_that("live registry matches registry-expected.rds field by field and in order", {
  fixture <- registry_test_read_fixture()
  live_cols <- registry_test_dump_interval_cols()
  expected_cols <- fixture$interval_cols

  expect_equal(nrow(live_cols), nrow(expected_cols))
  expect_equal(names(live_cols), names(expected_cols))
  expect_equal(live_cols$parameter, expected_cols$parameter)

  diff_msg <- registry_test_first_diff(live_cols, expected_cols)
  for (col in names(expected_cols)) {
    expect_equal(
      live_cols[[col]],
      expected_cols[[col]],
      info = diff_msg %||% paste("field:", col)
    )
  }
})

test_that("pknca_parameter_table() matches registry-expected.rds", {
  fixture <- registry_test_read_fixture()
  live_table <- pknca_parameter_table()
  expected_table <- fixture$parameter_table

  expect_equal(nrow(live_table), nrow(expected_table))
  diff_msg <- registry_test_first_diff(live_table, expected_table)
  expect_equal(live_table, expected_table, info = diff_msg)
})

test_that("pknca_cdisc_codes() matches registry-expected.rds", {
  fixture <- registry_test_read_fixture()
  live_cdisc <- suppressMessages(pknca_cdisc_codes())
  expected_cdisc <- fixture$cdisc_codes

  live_det <- live_cdisc[, names(expected_cdisc), drop = FALSE]
  rownames(live_det) <- NULL
  expect_equal(nrow(live_det), nrow(expected_cdisc))
  diff_msg <- registry_test_first_diff(live_det, expected_cdisc)
  expect_equal(live_det, expected_cdisc, info = diff_msg)
  expect_true(is.logical(live_cdisc$in_ct))
})

test_that("PKNCA.set.summary() matches registry-expected.rds", {
  fixture <- registry_test_read_fixture()
  registry_test_expect_summary_equal(
    registry_test_dump_summary(),
    fixture$summary
  )
})

test_that("registry_test_expect_summary_equal() omits point and spread only under covr", {
  expected <- registry_test_read_fixture()$summary
  covr_like <- expected
  covr_like$point <- paste0("OTHER:", covr_like$point)
  covr_like$spread <- paste0("OTHER:", covr_like$spread)

  withr::with_envvar(c(R_COVR = "true"), {
    registry_test_expect_summary_equal(covr_like, expected)

    bad_desc <- covr_like
    bad_desc$description[[1]] <- "changed description"
    expect_failure(registry_test_expect_summary_equal(bad_desc, expected))

    bad_rounding <- covr_like
    bad_rounding$rounding[[1]] <- "list(signif = 9)"
    expect_failure(registry_test_expect_summary_equal(bad_rounding, expected))

    bad_rows <- covr_like[-1, , drop = FALSE]
    expect_failure(registry_test_expect_summary_equal(bad_rows, expected))
  })

  withr::with_envvar(c(R_COVR = ""), {
    registry_test_expect_summary_equal(expected, expected)

    bad_point <- expected
    bad_point$point[[1]] <- "OTHER:fn"
    expect_failure(registry_test_expect_summary_equal(bad_point, expected))

    bad_spread <- expected
    bad_spread$spread[[1]] <- "OTHER:fn"
    expect_failure(registry_test_expect_summary_equal(bad_spread, expected))
  })
})

test_that("simple_param_registry table and helpers validate inputs and rebuild cleanly", {
  local_interval_cols()

  rebuilt <- build_simple_param_registry()
  expect_equal(rebuilt, simple_param_registry)
  expect_equal(nrow(rebuilt), 137L)
  expect_equal(anyDuplicated(rebuilt$name), 0L)

  # Re-registering one family (including its summaries) leaves the live registry unchanged
  fixture <- registry_test_read_fixture()
  expect_equal(register_simple_family("cav"), rebuilt$name[rebuilt$family == "cav"])
  expect_equal(register_simple_family("clr"), rebuilt$name[rebuilt$family == "clr"])
  expect_equal(register_simple_summaries(), rebuilt$name)
  expect_equal(registry_test_dump_interval_cols(), fixture$interval_cols)
  registry_test_expect_summary_equal(
    registry_test_dump_summary(),
    fixture$summary
  )

  # Empty table is a clean no-op for summaries
  empty_reg <- rebuilt[0, , drop = FALSE]
  expect_equal(register_simple_summaries(empty_reg), character(0))

  # Unknown variant and family signal classed errors
  expect_equal(simple_auc_param("last"), "auclast")
  expect_equal(simple_auc_param("iv.inf.obs"), "aucivinf.obs")
  expect_equal(simple_auc_param("ivint.last"), "aucivint.last")
  expect_equal(simple_auc_param("sparse.last"), "sparse_auclast")
  expect_equal(simple_auc_param("sparse.last", prefix = "aumc"), "sparse_aumclast")
  expect_error(
    simple_auc_param("not_a_variant"),
    class = "pknca_error_simple_registry_variant"
  )
  expect_error(
    simple_auc_param(""),
    class = "pknca_error_simple_registry_variant"
  )
  expect_error(
    simple_auc_param(NA_character_),
    class = "pknca_error_simple_registry_variant"
  )
  expect_error(
    simple_auc_param(character(0)),
    class = "pknca_error_simple_registry_variant"
  )
  expect_identical(
    simple_inf_variant(c("last", "md.inf.obs", "ivmd.inf.pred", "", NA_character_)),
    c("last", "inf.obs", "iv.inf.pred", "", NA_character_)
  )
  expect_identical(
    simple_route_pair("cl.last"),
    list(route = list(extravascular = "CLFLST", intravascular = "CLLST"))
  )
  expect_identical(
    simple_route_pair("cl.last", simple_cdisc_texts),
    list(route = list(
      extravascular = "CL by F (based on AUClast)",
      intravascular = "CL (based on AUClast)"
    ))
  )
  expect_error(
    register_simple_family("not_a_family"),
    class = "pknca_error_simple_registry_family"
  )
  expect_error(
    register_simple_family(NA_character_),
    regexp = "May not be NA"
  )
  expect_error(
    register_simple_family(""),
    regexp = "at least 1 character"
  )

  # Every family follows the single canonical variant order of simple_parameter_grid
  grid_vars <- rownames(simple_parameter_grid)
  for (fam in unique(rebuilt$family)) {
    expected_vars <- grid_vars[simple_parameter_grid[[fam]] != "-"]
    expect_identical(
      rebuilt$variant[rebuilt$family == fam],
      expected_vars,
      info = fam
    )
  }
})

test_that("simple_param_registry desc, pptest_cdisc, and formula satisfy length, uniqueness, and completeness", {
  cols <- get.interval.cols()
  reg <- simple_param_registry
  expect_equal(nrow(reg), 137L)

  # Every simple parameter has a non-empty formula and a <=40-char desc
  for (i in seq_len(nrow(reg))) {
    nm <- reg$name[[i]]
    spec <- cols[[nm]]
    expect_true(
      is.character(spec$desc) && length(spec$desc) == 1L &&
        !is.na(spec$desc) && nzchar(spec$desc),
      info = nm
    )
    expect_lte(nchar(spec$desc), 40L, label = sprintf("nchar(desc) for %s", nm))
    expect_true(
      is.character(spec$formula) && length(spec$formula) == 1L &&
        !is.na(spec$formula) && nzchar(spec$formula),
      info = nm
    )
    tests <- cdisc_value_variants(spec$pptest_cdisc)
    expect_true(all(!is.na(tests) & nzchar(tests)), info = nm)
    expect_true(all(nchar(tests) <= 40L), info = nm)
  }

  # Within each family: every desc is unique, every generated pptest_cdisc
  # (for codes outside simple_cdisc_texts) is unique, and no generated text
  # equals any published text
  published_codes <- names(simple_cdisc_texts)
  published_texts <- unname(simple_cdisc_texts)
  for (fam in unique(reg$family)) {
    fam_names <- reg$name[reg$family == fam]
    fam_descs <- character(length(fam_names))
    gen_tests <- character(0)
    for (j in seq_along(fam_names)) {
      spec <- cols[[fam_names[[j]]]]
      fam_descs[[j]] <- spec$desc
      codes <- cdisc_value_variants(spec$pptestcd_cdisc)
      tests <- cdisc_value_variants(spec$pptest_cdisc)
      variants <- names(codes)
      aligned_tests <- unname(
        ifelse(variants %in% names(tests), tests[variants], tests[[1L]])
      )
      is_published <- unname(codes) %in% published_codes
      gen_tests <- c(gen_tests, aligned_tests[!is_published])
    }
    expect_equal(anyDuplicated(fam_descs), 0L, info = paste("desc:", fam))
    expect_equal(anyDuplicated(gen_tests), 0L, info = paste("pptest:", fam))
    expect_equal(length(intersect(gen_tests, published_texts)), 0L, info = fam)
  }
})

test_that("simple_param_registry pretty_name basis agrees with desc across all nine families", {
  cols <- get.interval.cols()
  reg <- simple_param_registry
  expect_equal(nrow(reg), 137L)
  expect_registry_members(
    reg$name,
    required = c(
      "thalf.eff.inf.obs", "thalf.eff.iv.inf.obs",
      "thalf.eff.int.inf.obs", "thalf.eff.ivint.inf.obs",
      "vss.md.inf.obs", "vss.ivmd.inf.obs",
      "cl.last", "clr.last", "clr.int.inf.obs", "mrt.inf.obs", "cav.last"
    )
  )
  expect_setequal(
    unique(reg$family),
    c("thalf.eff", "kel", "cl", "f", "mrt", "vz", "vss", "cav", "clr")
  )

  desc_re <- "^.+ \\((?:IV, |multi-dose, |sparse, )*(AUC[^)]+)\\)$"
  pretty_re <- "^.+ \\(.*based on ([^)]+)\\)$"

  for (i in seq_len(nrow(reg))) {
    nm <- reg$name[[i]]
    spec <- cols[[nm]]
    expect_true(grepl(desc_re, spec$desc), info = nm)
    expect_true(grepl(pretty_re, spec$pretty_name), info = nm)

    desc_basis <- sub(desc_re, "\\1", spec$desc)
    pretty_basis <- sub(pretty_re, "\\1", spec$pretty_name)
    expected_basis <- if (reg$family[[i]] == "thalf.eff") {
      sub("^AUC", "MRT", desc_basis)
    } else {
      desc_basis
    }
    expect_identical(pretty_basis, expected_basis, info = nm)

    for (alias in spec$historical_names) {
      expect_identical(
        cols[[alias]]$pretty_name,
        spec$pretty_name,
        info = alias
      )
    }
  }

  # Exact display names for each changed kind and representative interval forms
  expect_identical(
    cols[["vss.md.inf.obs"]]$pretty_name,
    "Vss (for multiple dosing, based on AUCinf,obs)"
  )
  expect_identical(
    cols[["vss.md.inf.pred"]]$pretty_name,
    "Vss (for multiple dosing, based on AUCinf,pred)"
  )
  expect_identical(
    cols[["mrt.ivmd.inf.obs"]]$pretty_name,
    "MRT (for multiple IV dosing, based on AUCinf,obs)"
  )
  expect_identical(
    cols[["mrt.ivmd.inf.pred"]]$pretty_name,
    "MRT (for multiple IV dosing, based on AUCinf,pred)"
  )
  expect_identical(
    cols[["vss.ivmd.inf.obs"]]$pretty_name,
    "Vss (for multiple IV dosing, based on AUCinf,obs)"
  )
  expect_identical(
    cols[["vss.ivmd.inf.pred"]]$pretty_name,
    "Vss (for multiple IV dosing, based on AUCinf,pred)"
  )
  expect_identical(
    cols[["thalf.eff.inf.obs"]]$pretty_name,
    "Effective half-life (based on MRTinf,obs)"
  )
  expect_identical(
    cols[["thalf.eff.inf.pred"]]$pretty_name,
    "Effective half-life (based on MRTinf,pred)"
  )
  expect_identical(
    cols[["thalf.eff.iv.inf.obs"]]$pretty_name,
    "Effective half-life (for IV dosing, based on MRTinf,obs)"
  )
  expect_identical(
    cols[["thalf.eff.iv.inf.pred"]]$pretty_name,
    "Effective half-life (for IV dosing, based on MRTinf,pred)"
  )
  expect_identical(
    cols[["thalf.eff.last"]]$pretty_name,
    "Effective half-life (based on MRTlast)"
  )
  expect_identical(
    cols[["thalf.eff.int.inf.obs"]]$pretty_name,
    "Effective half-life (based on MRTint,inf,obs)"
  )
  expect_identical(
    cols[["thalf.eff.ivint.inf.pred"]]$pretty_name,
    "Effective half-life (for IV dosing, based on MRTint,inf,pred)"
  )
  expect_identical(
    cols[["vss.md.obs"]]$pretty_name,
    "Vss (for multiple dosing, based on AUCinf,obs)"
  )
  expect_identical(
    cols[["thalf.eff.obs"]]$pretty_name,
    "Effective half-life (based on MRTinf,obs)"
  )
})

test_that("expect_registry_members() returns valid enumerations and fails on empty or missing members", {
  members <- c("auclast", "cmax", "tmax")
  expect_identical(
    expect_registry_members(members, required = c("auclast", "cmax")),
    members
  )
  expect_failure(
    expect_registry_members(character(0), required = "auclast")
  )
  expect_failure(
    expect_registry_members(NULL, required = "auclast")
  )
  expect_failure(
    expect_registry_members(c("cmax", "tmax"), required = c("auclast", "cmax"))
  )
  expect_error(
    expect_registry_members(members, required = character(0)),
    regexp = "length >= 1"
  )
  expect_error(
    expect_registry_members(members, required = NA_character_),
    regexp = "missing values"
  )
  expect_error(
    expect_registry_members(members, required = "auclast", label = ""),
    regexp = "at least 1 character"
  )
})

test_that("auc_param_registry table and helpers validate inputs and rebuild cleanly", {
  local_interval_cols()

  rebuilt <- build_auc_param_registry()
  expect_equal(rebuilt, auc_param_registry)
  expect_equal(nrow(rebuilt), 56L)
  expect_equal(anyDuplicated(rebuilt$name), 0L)

  # Re-registering contexts and summaries leaves the live registry unchanged
  fixture <- registry_test_read_fixture()
  expect_equal(
    register_auc_context(""),
    rebuilt$name[rebuilt$context == ""]
  )
  expect_equal(
    register_auc_context("int"),
    rebuilt$name[rebuilt$context == "int"]
  )
  expect_equal(
    register_auc_context(c("iv", "ivint")),
    rebuilt$name[rebuilt$context %in% c("iv", "ivint")]
  )
  expect_equal(register_auc_summaries(""), rebuilt$name[rebuilt$context == ""])
  expect_equal(register_auc_summaries("int"), rebuilt$name[rebuilt$context == "int"])
  expect_equal(register_auc_summaries(), rebuilt$name)
  expect_equal(registry_test_dump_interval_cols(), fixture$interval_cols)
  registry_test_expect_summary_equal(
    registry_test_dump_summary(),
    fixture$summary
  )

  # Empty table is a clean no-op for summaries
  empty_reg <- rebuilt[0, , drop = FALSE]
  expect_equal(register_auc_summaries(registry = empty_reg), character(0))

  # Unknown or invalid contexts signal errors
  expect_error(
    register_auc_context("not_a_context"),
    class = "pknca_error_auc_registry_context"
  )
  expect_error(
    register_auc_context(character(0)),
    regexp = "length >= 1"
  )
  expect_error(
    register_auc_context(NA_character_),
    regexp = "missing values"
  )

  # Canonical variant order: all AUC rows then all AUMC rows, with _se and _df
  # right after their parent
  grid_vars <- rownames(auc_parameter_grid)
  expect_identical(simple_auc_variants, c(grid_vars, "sparse.last"))
  expected_order <- character(0)
  for (kind in c("auc", "aumc")) {
    se_col <- paste0(kind, "_se")
    for (v in grid_vars) {
      nm <- simple_auc_param(v, kind)
      expected_order <- c(expected_order, nm)
      if (auc_parameter_grid[v, se_col] != "-") {
        expected_order <- c(expected_order, paste0(nm, "_se"), paste0(nm, "_df"))
      }
    }
  }
  expect_identical(rebuilt$name, expected_order)
})

test_that("auc_param_registry desc, pptest_cdisc, and formula satisfy length, uniqueness, and completeness", {
  cols <- get.interval.cols()
  reg <- auc_param_registry
  expect_equal(nrow(reg), 56L)
  expect_registry_members(
    reg$name,
    required = c(
      "auclast", "auclast_se", "auclast_df", "aucinf.obs",
      "aucint.last", "aucivlast", "aucivlast_se", "aucivint.inf.obs",
      "aumclast", "aumcint.all", "aumcivinf.obs", "aumcivinf.obs_df"
    )
  )

  published_codes <- names(auc_cdisc_texts)
  published_texts <- unname(auc_cdisc_texts)
  descs <- character(nrow(reg))
  gen_tests <- character(0)

  for (i in seq_len(nrow(reg))) {
    nm <- reg$name[[i]]
    spec <- cols[[nm]]
    expect_true(
      is.character(spec$desc) && length(spec$desc) == 1L &&
        !is.na(spec$desc) && nzchar(spec$desc),
      info = nm
    )
    expect_lte(nchar(spec$desc), 40L, label = sprintf("nchar(desc) for %s", nm))
    expect_true(
      is.character(spec$formula) && length(spec$formula) == 1L &&
        !is.na(spec$formula) && nzchar(spec$formula),
      info = nm
    )
    descs[[i]] <- spec$desc
    codes <- cdisc_value_variants(spec$pptestcd_cdisc)
    tests <- cdisc_value_variants(spec$pptest_cdisc)
    expect_true(all(!is.na(tests) & nzchar(tests)), info = nm)
    expect_true(all(nchar(tests) <= 40L), info = nm)
    variants <- names(codes)
    aligned_tests <- unname(
      ifelse(variants %in% names(tests), tests[variants], tests[[1L]])
    )
    is_published <- unname(codes) %in% published_codes
    gen_tests <- c(gen_tests, aligned_tests[!is_published])
  }

  expect_equal(anyDuplicated(descs), 0L)
  expect_equal(anyDuplicated(gen_tests), 0L)
  expect_equal(length(intersect(gen_tests, published_texts)), 0L)

  # All 12 sparse SE formula notes cite Nedelman and Jia (1998) and Holder
  # (2001); only inf.obs SEs add Yuan (1993) and sparse_lambda_z_se.
  se_rows <- reg[reg$role == "se", , drop = FALSE]
  expect_equal(nrow(se_rows), 12L)
  base_note <-
    "Weighted covariance across subjects (Nedelman and Jia 1998, Holder 2001)"
  inf_note <- paste0(
    base_note,
    ". Extrapolation follows Yuan (1993) with optional delta-method ",
    "lambda.z uncertainty (sparse_lambda_z_se)."
  )
  for (i in seq_len(nrow(se_rows))) {
    nm <- se_rows$name[[i]]
    expected_note <-
      if (grepl("inf\\.obs$", se_rows$variant[[i]])) inf_note else base_note
    expect_identical(cols[[nm]]$formula_note, expected_note, info = nm)
  }
})
