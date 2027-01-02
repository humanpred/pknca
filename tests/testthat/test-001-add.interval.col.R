# Save the original state
original_state <- get("interval.cols", envir=PKNCA:::.PKNCAEnv)

test_that("sparse-derived parameters are each registered exactly once", {
  cols <- get.interval.cols()
  sparse_derived <-
    c("cl.sparse.last", "kel.sparse.last", "mrt.sparse.last",
      "vss.sparse.last", "vz.sparse.last")
  for (param in sparse_derived) {
    expect_equal(sum(names(cols) == param), 1L, info=param)
    # Sparse-only is derived from the registration, not stored:  no dense
    # function, and a sparse estimator
    expect_true(spec_is_sparse_only(cols[[param]]), info=param)
    expect_true(is.na(cols[[param]]$FUN), info=param)
    expect_null(cols[[param]]$sparse, info=param)
  }
  # No parameter name may appear twice in the registry
  expect_equal(anyDuplicated(names(cols)), 0L)
  # Pin the registry size so that a lost or accumulating registration is
  # caught; update the value when a parameter is added or removed.
  expect_length(cols, 405)
})

test_that("add.interval.col", {
  # Invalid inputs fail
  # name
  expect_error(
    add.interval.col(name = 1),
    regexp = "Must be of type 'character'"
  )
  expect_error(
    add.interval.col(name = c("a", "b")),
    regexp = "Must have length 1"
  )
  expect_error(
    add.interval.col(name = ""),
    regexp = "at least 1 character"
  )
  expect_error(
    add.interval.col(name = NA_character_),
    regexp = "may not contain missing values|Contains missing values"
  )
  
  # FUN
  expect_error(
    add.interval.col(name = "a", FUN = c("a", "b")),
    regexp = "Must have length 1"
  )
  expect_error(
    add.interval.col(name = "a", FUN = 1),
    regexp = "Must be of type 'character'"
  )
  expect_error(
    add.interval.col(name = "a", FUN = "this function does not exist", unit_type = "conc", pretty_name = "foo", datatype = "interval", desc = "test addition"),
    class = "pknca_error_fun_not_found"
  )
  
  # unit_type
  expect_error(
    add.interval.col(name = "a", FUN = NA, pretty_name = "a", datatype = "interval", desc = "test addition"),
    regexp = 'argument "unit_type" is missing, with no default'
  )
  expect_error(
    add.interval.col(name = "a", FUN = NA, pretty_name = "a", unit_type = "foo", datatype = "interval", desc = "test addition"),
    regexp = "should be one of .*inverse_time"
  )
  
  # pretty_name checks
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = 1:2, datatype = "interval", desc = 1),
    regexp = "Must be of type 'character'"
  )
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = 1, datatype = "interval", desc = 1),
    regexp = "Must be of type 'character'"
  )
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = "", datatype = "interval", desc = 1),
    regexp = "All elements must have at least 1 characters"
  )
  
  # datatype
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = "a", datatype = "individual"),
    regexp = "Must be element of set \\{'interval'\\}"
  )
  
  # description
  ## validates desc
  # ---- Valid boundary: exactly 40 characters ----
  expect_no_warning(
    add.interval.col(
      name="a", FUN=NA, unit_type="conc", pretty_name="a", datatype="interval", desc = paste(rep("a", 40), collapse = "") )
  )
  
  # ---- Over-length: 41 characters warns, but still registers ----
  expect_warning(
    add.interval.col(name="a", FUN=NA, unit_type="conc", pretty_name="a", datatype="interval", desc = paste(rep("a", 41), collapse = "") ),
    regexp = "`desc` is 41 characters; SDTM requires <=40",
    class = "pknca_warning_desc_too_long"
  )
  expect_equal(
    PKNCA::get.interval.cols()[["a"]]$desc,
    paste(rep("a", 41), collapse = "")
  )
  
  # ---- NA ----
  expect_error(
    add.interval.col(name="a", FUN=NA, unit_type="conc", pretty_name="a", datatype="interval", desc = NA_character_  )  
  )
  
  # ---- Zero-length character ----
  expect_error(
    add.interval.col(name="a", FUN=NA, unit_type="conc", pretty_name="a", datatype="interval", desc = character(0) )
  )
  
  # ---- Length > 1 ----
  expect_error(
    add.interval.col(name="a", FUN=NA, unit_type="conc", pretty_name="a", datatype="interval", desc = c("a", "b") )
  )
  
  # ---- Wrong type (numeric, not character) ----
  expect_error(
    add.interval.col(name="a", FUN=NA, unit_type="conc", pretty_name="a", datatype="interval", desc = 123 )
  )
  
  expect_error(
    add.interval.col(name="a", FUN=NA, depends = 1, unit_type="conc", pretty_name="a", datatype="interval", desc=1),
    regexp="Must be of type 'character'",
    info="depends column must be a NULL or a character string"
  )
  
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = "a", datatype = "interval", desc = c("a", "b")),
    regexp = "Must have length 1"
  )
  
  # depends
  expect_error(
    add.interval.col(name = "a", FUN = NA, depends = 1, unit_type = "conc", pretty_name = "a", datatype = "interval", desc = "a"),
    regexp = "Must be of type 'character'"
  )
  
  # values
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = "a", datatype = "interval", desc = "a", values = NULL),
    class = "pknca_error_values_invalid"
  )
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = "a", datatype = "interval", desc = "a", values = quote(x) ),
    class = "pknca_error_values_invalid"
  )
  
  # formalsmap
  expect_error(
    add.interval.col(name = "a", FUN = "mean", unit_type = "conc", pretty_name = "foo", formalsmap = NA),
    regexp = "Must be of type 'list'"
  )
  expect_error(
    add.interval.col(name = "a", FUN = "mean", unit_type = "conc", pretty_name = "foo", formalsmap = list(1)),
    regexp = "Must have names"
  )
  expect_error(
    add.interval.col(name = "a", FUN = NA, unit_type = "conc", pretty_name = "foo", formalsmap = list(A = "b")),
    class = "pknca_error_formalsmap_with_na_fun"
  )
  expect_error(
    add.interval.col(name = "a", FUN = "mean", unit_type = "conc", pretty_name = "foo", formalsmap = list(A = "a", "b")),
    regexp = "Must have names"
  )
  expect_error(
    add.interval.col(name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a", formalsmap = list(y = "a")),
    class = "pknca_error_formalsmap_invalid_names"
  )
  expect_error(
    add.interval.col(name = "a", FUN = "mean", unit_type = "conc", pretty_name = "foo", formalsmap = list(x = "a", x = "b")),
    regexp = "Must have unique names"
  )
  
  expect_equal(
    {
      add.interval.col(name="a", FUN=NA, unit_type="conc", pretty_name="a", datatype="interval", desc="test addition")
      get("interval.cols", PKNCA:::.PKNCAEnv)[["a"]]
    },
    list(
      FUN=NA,
      FUN_sparse=NA_character_,
      values=c(FALSE, TRUE),
      unit_type="conc",
      pretty_name="a",
      desc="test addition",
      formalsmap=list(),
      formalsmap_sparse=list(),
      depends=NULL,
      datatype="interval",
      pptestcd_cdisc="a",
      pptest_cdisc="test addition",
      formula=NULL,
      formula_note=NULL,
      tier="uncommon",
      selection=list(),
      by_route=list()
    )
  )
  expect_equal(
    {
      add.interval.col(name="a", FUN="mean", unit_type="conc", pretty_name="a", datatype="interval", desc="test addition")
      get("interval.cols", PKNCA:::.PKNCAEnv)[["a"]]
    },
    list(
      FUN="mean",
      FUN_sparse=NA_character_,
      values=c(FALSE, TRUE),
      unit_type="conc",
      pretty_name="a",
      desc="test addition",
      formalsmap=list(),
      formalsmap_sparse=list(),
      depends=NULL,
      datatype="interval",
      pptestcd_cdisc="a",
      pptest_cdisc="test addition",
      formula=NULL,
      formula_note=NULL,
      tier="uncommon",
      selection=list(),
      by_route=list()
    )
  )
  expect_equal(
    {
      add.interval.col(name="a", FUN="mean", unit_type="conc", pretty_name="a", formalsmap=list(x="values"), desc="test addition")
      get("interval.cols", PKNCA:::.PKNCAEnv)[["a"]]
    },
    list(
      FUN="mean",
      FUN_sparse=NA_character_,
      values=c(FALSE, TRUE),
      unit_type="conc",
      pretty_name="a",
      desc="test addition",
      formalsmap=list(x="values"),
      formalsmap_sparse=list(),
      depends=NULL,
      datatype="interval",
      pptestcd_cdisc="a",
      pptest_cdisc="test addition",
      formula=NULL,
      formula_note=NULL,
      tier="uncommon",
      selection=list(),
      by_route=list()
    )
  )
})

# Reset the original state
assign("interval.cols", original_state, envir=PKNCA:::.PKNCAEnv)
PKNCA:::interval_cols_clear_caches()

test_that("add.interval.col validates FUN_sparse and formalsmap_sparse", {
  local_interval_cols()
  expect_error(
    add.interval.col(name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a", FUN_sparse = 1),
    regexp = "Must be of type 'character'"
  )
  expect_error(
    add.interval.col(name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a", FUN_sparse = c("mean", "median")),
    regexp = "Must have length 1"
  )
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a",
      FUN_sparse = "this function does not exist"
    ),
    class = "pknca_error_fun_not_found"
  )
  # formalsmap_sparse needs a FUN_sparse to map onto
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a",
      formalsmap_sparse = list(x = "conc")
    ),
    regexp = "`formalsmap_sparse` may not be provided when `FUN_sparse` is NA",
    class = "pknca_error_formalsmap_with_na_fun"
  )
  # and may only name formals of FUN_sparse
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a",
      FUN_sparse = "mean", formalsmap_sparse = list(not_a_formal = "conc")
    ),
    regexp = "All names in `formalsmap_sparse` must be arguments to the function 'mean'",
    class = "pknca_error_formalsmap_invalid_names"
  )
  # A valid pair is stored
  add.interval.col(
    name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a", desc = "test addition",
    FUN_sparse = "mean", formalsmap_sparse = list(x = "conc.sparse")
  )
  stored <- get.interval.cols()[["a"]]
  expect_equal(stored$FUN_sparse, "mean")
  expect_equal(stored$formalsmap_sparse, list(x = "conc.sparse"))
})

test_that("the sparse estimators and the parameters only they can produce are enumerated", {
  # Every parameter that ships with a sparse estimator, and every parameter only
  # such an estimator can produce.  A new registration of either kind must be
  # added here deliberately, because a sparse-only parameter is refused for
  # dense data (see assert_intervals()).
  iv_params <- c("aucivlast", "aucivall", "aucivinf.obs", "aumcivlast", "aumcivall", "aumcivinf.obs")
  iv_companions <- c(paste0(iv_params, "_se"), paste0(iv_params, "_df"))
  expect_setequal(
    fun_sparse_params(),
    c(
      # Both a dense function and a sparse estimator
      "auclast", "aumclast", "aucall", "aumcall", "aucinf.obs", "aumcinf.obs",
      "aucivlast", "aucivall", "aucivinf.obs", "aumcivlast", "aumcivall", "aumcivinf.obs",
      # A sparse estimator and no dense function
      "sparse_auclast", "sparse_aumclast", "cl.sparse.last", "mrt.sparse.last",
      "kel.sparse.last", "vss.sparse.last", "vz.sparse.last"
    )
  )
  expect_setequal(
    sparse_only_params(),
    c(
      # A sparse estimator and no dense function
      "sparse_auclast", "sparse_aumclast", "cl.sparse.last", "mrt.sparse.last",
      "kel.sparse.last", "vss.sparse.last", "vz.sparse.last",
      # Companions:  columns of a sparse estimator's result
      "sparse_auc_se", "sparse_auc_df", "sparse_aumc_se", "sparse_aumc_df",
      "auclast_se", "auclast_df", "aumclast_se", "aumclast_df",
      "aucall_se", "aucall_df", "aumcall_se", "aumcall_df",
      "aucinf.obs_se", "aucinf.obs_df", "aumcinf.obs_se", "aumcinf.obs_df",
      iv_companions
    )
  )
  # A parameter with a dense function as well as an estimator is not sparse-only
  expect_false(any(c("auclast", "aumclast", "aucall", "aumcall", "aucinf.obs", "aumcinf.obs", iv_params) %in% sparse_only_params()))
  # Only the non-deprecated sparse-only parameters are refused for dense data;
  # the deprecated ones are still skipped
  expect_setequal(
    setdiff(sparse_only_params(), names(deprecated_sparse_parameters)),
    c(
      "auclast_se", "auclast_df", "aumclast_se", "aumclast_df",
      "aucall_se", "aucall_df", "aumcall_se", "aumcall_df",
      "aucinf.obs_se", "aucinf.obs_df", "aumcinf.obs_se", "aumcinf.obs_df",
      iv_companions
    )
  )
})

test_that("the retired `sparse` argument of add.interval.col is an error", {
  local_interval_cols()
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a", desc = "test",
      sparse = TRUE
    ),
    regexp = "`sparse` argument is retired.*Register 'a' with `FUN = NA` and `FUN_sparse = ",
    class = "pknca_error_sparse_argument_retired"
  )
  # The default and an explicit FALSE are both accepted, and neither is stored
  expect_no_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc", pretty_name = "a", desc = "test",
      sparse = FALSE
    )
  )
  expect_null(get.interval.cols()[["a"]]$sparse)
  # The replacement the message points at works
  expect_no_error(
    add.interval.col(
      name = "b", FUN = NA, FUN_sparse = "mean", unit_type = "conc",
      pretty_name = "b", desc = "test"
    )
  )
  expect_true(spec_is_sparse_only(get.interval.cols()[["b"]]))
})

test_that("add.interval.col accepts a dense/sparse CDISC mapping", {
  local_interval_cols()
  add.interval.col(
    name = "a", FUN = "mean", unit_type = "conc",
    pretty_name = "a", desc = "test",
    pptestcd_cdisc = list(dense = "AUCLST", sparse = "SPARSEAL"),
    pptest_cdisc = list(dense = "AUC to Last", sparse = "Sparse AUClast")
  )
  stored <- get.interval.cols()[["a"]]
  expect_equal(stored$pptestcd_cdisc$sparse, "SPARSEAL")
  expect_equal(stored$pptest_cdisc$dense, "AUC to Last")
  # aumclast ships with a dense/sparse pptest_cdisc mapping (CDISC has no
  # separate code for a sparsely estimated AUMClast, so only the test name
  # distinguishes it; see R/auc.R)
  expect_equal(
    get.interval.cols()[["aumclast"]]$pptest_cdisc,
    list(dense = "AUMC to Last Nonzero Conc", sparse = "Sparse AUMClast")
  )
})

test_that("fake parameters", {
  add.interval.col(
    name="fake_parameter",
    FUN="mean",
    unit_type="conc",
    pretty_name="a",
    formalsmap=list(x="values"),
    desc="test addition",
    depends="does_not_exist"
  )
  expect_error(
    sort_interval_cols(),
    regexp="Invalid dependencies for interval column \\(please report this as a bug\\): fake_parameter The following dependencies are missing: does_not_exist"
  )
})

test_that("add.interval.col rejects pptestcd_cdisc types", {
  
  # invalid types
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptestcd_cdisc = 123
    ),
    class = "pknca_error_cdisc_invalid_type"
  )
  
  # invalid character values
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptestcd_cdisc = c("PCMAX", "PCMIN")
    ),
    class = "pknca_error_cdisc_character_invalid"
  )
  
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptestcd_cdisc = NA_character_
    ),
    class = "pknca_error_cdisc_character_invalid"
  )
  
  # invalid route mappings
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptestcd_cdisc = list(foo = "PCMAX")
    ),
    class = "pknca_error_cdisc_route_mapping_invalid"
  )
  
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptestcd_cdisc = list(route = "PCMAX")
    ),
    class = "pknca_error_cdisc_route_mapping_invalid"
  )

  # invalid dense/sparse mappings: unlike routes, both keys must be given,
  # each a single code, with nothing else -- including the wrapped
  # list(sparse = list(...)) form that the flat mapping replaced
  for (bad in list(list(sparse = "SPARSEAL"),
                   list(dense = "AUCLST"),
                   list(dense = "AUCLST", sparse = NA_character_),
                   list(dense = "AUCLST", sparse = list("SPARSEAL")),
                   list(sparse = list(dense = "AUCLST", sparse = "SPARSEAL")),
                   list(dense = "AUCLST", sparse = "SPARSEAL", other = "X"))) {
    expect_error(
      add.interval.col(
        name = "a", FUN = "mean", unit_type = "conc",
        pretty_name = "a", desc = "test",
        pptestcd_cdisc = bad
      ),
      class = "pknca_error_cdisc_sparse_mapping_invalid"
    )
  }
})


test_that("add.interval.col rejects pptest_cdisc types", {
  
  # invalid types
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptest_cdisc = 123
    ),
    class = "pknca_error_cdisc_invalid_type"
  )
  
  # invalid character values
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptest_cdisc = c("PCMAX", "PCMIN")
    ),
    class = "pknca_error_cdisc_character_invalid"
  )
  
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptest_cdisc = NA_character_
    ),
    class = "pknca_error_cdisc_character_invalid"
  )
  
  # invalid route mappings
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptest_cdisc = list(foo = "PCMAX")
    ),
    class = "pknca_error_cdisc_route_mapping_invalid"
  )
  
  expect_error(
    add.interval.col(
      name = "a", FUN = "mean", unit_type = "conc",
      pretty_name = "a", desc = "test",
      pptest_cdisc = list(route = "PCMAX")
    ),
    class = "pknca_error_cdisc_route_mapping_invalid"
  )
})

test_that("add.interval.col accepts list for pptestcd_cdisc", {
  add.interval.col(name="a", FUN="mean", unit_type="conc", pretty_name="a",
                   desc="test",
                   pptestcd_cdisc=list(route=list(extravascular="EV", intravascular="IV")),
                   pptest_cdisc="test desc")
  result <- get("interval.cols", envir=PKNCA:::.PKNCAEnv)[["a"]]
  expect_true(is.list(result$pptestcd_cdisc))
  expect_equal(result$pptestcd_cdisc$route$extravascular, "EV")
  expect_equal(result$pptestcd_cdisc$route$intravascular, "IV")
})

test_that("add.interval.col accepts list for pptest_cdisc", {
  add.interval.col(name="a", FUN="mean", unit_type="conc", pretty_name="a",
                   desc="test",
                   pptestcd_cdisc="a",
                   pptest_cdisc=list(route=list(extravascular="Route Test EV", intravascular="Route Test IV")))
  result <- get("interval.cols", envir=PKNCA:::.PKNCAEnv)[["a"]]
  expect_true(is.list(result$pptest_cdisc))
  expect_equal(result$pptest_cdisc$route$extravascular, "Route Test EV")
  expect_equal(result$pptest_cdisc$route$intravascular, "Route Test IV")
})

test_that("parameter names that would collide with the interval-linkage columns are rejected", {
  expect_error(
    add.interval.col(name="myparam_ref", FUN="mean", unit_type="conc",
                     pretty_name="colliding", desc="test"),
    class = "pknca_error_param_name_reserved"
  )
  expect_error(
    add.interval.col(name="interval_id", FUN="mean", unit_type="conc",
                     pretty_name="colliding", desc="test"),
    class = "pknca_error_param_name_reserved"
  )
})

# Reset the original state
assign("interval.cols", original_state, envir=PKNCA:::.PKNCAEnv)
PKNCA:::interval_cols_clear_caches()

test_that("every parameter's pretty name and description follow the naming rules", {
  cols <- get.interval.cols()
  pretty <- vapply(X = cols, FUN = "[[", "pretty_name", FUN.VALUE = "")
  desc <- vapply(X = cols, FUN = "[[", "desc", FUN.VALUE = "")
  # The symbol for lambda.z is written as math in a pretty name, and as the
  # PKNCA name in a description
  mentions_lambda <- grepl(pattern = "lambda", x = pretty, ignore.case = TRUE)
  expect_true(all(grepl(pattern = "$\\lambda_z$", x = pretty[mentions_lambda], fixed = TRUE)))
  pretty_without_math <- gsub(pattern = "$\\lambda_z$", replacement = "", x = pretty, fixed = TRUE)
  expect_equal(names(pretty)[grepl(pattern = "lambda", x = pretty_without_math, ignore.case = TRUE)], character())
  desc_without_name <- gsub(pattern = "lambda.z", replacement = "", x = desc, fixed = TRUE)
  expect_equal(names(desc)[grepl(pattern = "lambda", x = desc_without_name, ignore.case = TRUE)], character())
  # Each pretty name tells its parameter apart in a summary (a deprecated name
  # shares the pretty name of its replacement)
  current <- pretty[setdiff(names(pretty), names(parameter_renames()))]
  expect_equal(names(current)[duplicated(current) | duplicated(current, fromLast = TRUE)], character())
  # One space between words, no trailing period, and descriptions short enough
  # for SDTM
  expect_equal(names(pretty)[grepl(pattern = "  ", x = pretty, fixed = TRUE)], character())
  expect_equal(names(desc)[grepl(pattern = "  ", x = desc, fixed = TRUE)], character())
  expect_equal(names(pretty)[grepl(pattern = "\\.$", x = pretty)], character())
  expect_equal(names(desc)[grepl(pattern = "\\.$", x = desc)], character())
  expect_equal(names(desc)[nchar(desc) > 40], character())
  # The display form of the AUC, AUMC, and MRT variants joins the qualifiers
  # with commas (AUCinf,obs and AUCint,last), and last and all attach directly
  # (AUClast and AUMCall)
  display_dots <- "(AUM?C|MRT)(int|inf)\\.(inf|obs|pred|last|all)"
  expect_equal(names(pretty)[grepl(pattern = display_dots, x = pretty)], character())
  expect_equal(names(desc)[grepl(pattern = display_dots, x = desc)], character())
  expect_equal(names(pretty)[grepl(pattern = "(AUM?C|MRT),(last|all)", x = pretty)], character())
})

# The text of a line of R or R Markdown that is prose:  comments and roxygen,
# and the string literals of R code (messages, warnings, and other text).
# Inline code, math, and identifiers that only contain a spelling of lambda.z
# as part of a longer name (an option, a function, a condition class) are
# removed, as are CDISC terms, which follow the CDISC spelling.
prose_text <- function(line) {
  if (grepl(pattern = "pptest_cdisc", x = line, fixed = TRUE)) {
    return("")
  }
  text <-
    if (grepl(pattern = "^\\s*#", x = line)) {
      line
    } else {
      paste(regmatches(line, gregexpr(pattern = "\"(?:[^\"\\\\]|\\\\.)*\"", text = line, perl = TRUE))[[1]], collapse = " ")
    }
  text <- gsub(pattern = "`[^`]*`", replacement = "", x = text)
  text <- gsub(pattern = "\\$[^$]*\\$", replacement = "", x = text)
  text <- gsub(pattern = "[[:alnum:]_.]+lambda_?z[[:alnum:]_.]*|lambda_?z[[:alnum:]_.]+", replacement = "", x = text, ignore.case = TRUE)
  # The name of an element of the Tobit fit's parameters
  text <- gsub(pattern = "\"lambda_z\"", replacement = "", x = text, fixed = TRUE)
  # The CDISC spelling in the PPANMETH method text
  gsub(pattern = "Lambda z: ", replacement = "", x = text, fixed = TRUE)
}

# The prose lines of an R Markdown file:  the text outside code chunks
rmd_prose_lines <- function(lines) {
  in_chunk <- cumsum(grepl(pattern = "^\\s*```", x = lines)) %% 2 == 1
  is_fence <- grepl(pattern = "^\\s*```", x = lines)
  ifelse(in_chunk | is_fence, "", lines)
}

test_that("prose spells the parameter lambda.z, or as math, and never lambda_z, lambdaz, or Lambda z", {
  pkg_dir <- skip_if_no_package_source()
  # The math form (with a backslash) is allowed, also inside display math
  bad_spelling <- "(?<!\\\\)lambda_z|lambdaz|lambda\\s+z"
  found <- character()
  for (current_file in list.files(file.path(pkg_dir, "R"), pattern = "\\.R$", full.names = TRUE)) {
    current_lines <- readLines(current_file, warn = FALSE)
    prose <- vapply(X = current_lines, FUN = prose_text, FUN.VALUE = "", USE.NAMES = FALSE)
    bad <- grepl(pattern = bad_spelling, x = prose, ignore.case = TRUE, perl = TRUE)
    found <- c(found, sprintf("%s:%d: %s", basename(current_file), which(bad), current_lines[bad]))
  }
  for (current_file in list.files(file.path(pkg_dir, "vignettes"), pattern = "\\.Rmd$", full.names = TRUE)) {
    current_lines <- readLines(current_file, warn = FALSE)
    prose <- rmd_prose_lines(current_lines)
    prose <- gsub(pattern = "`[^`]*`", replacement = "", x = prose)
    prose <- gsub(pattern = "\\$[^$]*\\$", replacement = "", x = prose)
    bad <- grepl(pattern = bad_spelling, x = prose, ignore.case = TRUE, perl = TRUE)
    found <- c(found, sprintf("%s:%d: %s", basename(current_file), which(bad), current_lines[bad]))
  }
  expect_equal(found, character())
})

test_that("the prose check finds the spellings it is meant to find", {
  expect_equal(prose_text("#' The lambda_z of the fit"), "#' The lambda_z of the fit")
  expect_equal(prose_text("  rlang::warn(\"Lambda z is missing\")"), "\"Lambda z is missing\"")
  # Identifiers, inline code, math, CDISC terms, and code outside strings are
  # not prose
  expect_equal(prose_text("#' The `sparse_lambda_z_se` option"), "#' The  option")
  expect_equal(prose_text("#' Uses sparse_lambda_z_se and assert_lambdaz"), "#' Uses  and ")
  expect_equal(prose_text("  pretty_name=\"First time for $\\\\lambda_z$\","), "\"First time for \"")
  expect_equal(prose_text("  pptest_cdisc=\"Lambda z\","), "")
  expect_equal(prose_text("  lambda_z <- 2"), "")
  expect_equal(prose_text("  attr(ret, \"method\") <- \"Lambda z: Manual selection\""), "\"method\" \"Manual selection\"")
  expect_equal(rmd_prose_lines(c("text lambda z", "```{r}", "lambda_z <- 1", "```", "after")), c("text lambda z", "", "", "", "after"))
})

test_that("add.interval.col drops the values cached from the registry", {
  local_interval_cols()
  PKNCA:::parameter_arg_spec("cmax")
  expect_true(exists("interval.cols_derived", envir = PKNCA:::.PKNCAEnv, inherits = FALSE))
  # Adding a new parameter
  add.interval.col(
    name = "pknca_test_cache", FUN = "mean", unit_type = "conc",
    pretty_name = "test", desc = "test"
  )
  expect_false(exists("interval.cols_derived", envir = PKNCA:::.PKNCAEnv, inherits = FALSE))
  PKNCA:::parameter_arg_spec("pknca_test_cache")
  expect_true(exists("interval.cols_derived", envir = PKNCA:::.PKNCAEnv, inherits = FALSE))
  # Overwriting an existing one
  add.interval.col(
    name = "pknca_test_cache", FUN = "median", unit_type = "conc",
    pretty_name = "test", desc = "test"
  )
  expect_false(exists("interval.cols_derived", envir = PKNCA:::.PKNCAEnv, inherits = FALSE))
})

test_that("add.interval.col validates by_route with classed errors", {
  local_interval_cols()
  # Wrong type or unnamed/duplicate route names
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test", by_route = 1
    ),
    class = "pknca_error_by_route_not_list"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test", by_route = list(list(depends = "auclast"))
    ),
    class = "pknca_error_by_route_not_list"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(), iv_bolus = list())
    ),
    class = "pknca_error_by_route_not_list"
  )
  # Sparse-only parameter and FUN = NA parameter
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = NA, FUN_sparse = "mean",
      unit_type = "conc", pretty_name = "test",
      by_route = list(iv_bolus = list(depends = "cmax"))
    ),
    class = "pknca_error_by_route_sparse_only"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = NA, unit_type = "conc",
      pretty_name = "test",
      by_route = list(iv_bolus = list(depends = "cmax"))
    ),
    class = "pknca_error_by_route_with_na_fun"
  )
  # Empty by_route is allowed when FUN is NA or sparse-only
  expect_no_error(
    add.interval.col(
      name = "pknca_test_br_empty", FUN = NA, FUN_sparse = "mean",
      unit_type = "conc", pretty_name = "test", by_route = list()
    )
  )
  # Unknown route name
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(oral = list(depends = "auclast"))
    ),
    class = "pknca_error_by_route_unknown_route"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv = list(depends = "aucivlast"))
    ),
    class = "pknca_error_by_route_unknown_route"
  )
  # Route entry wrong type or unnamed
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = "aucivlast")
    ),
    class = "pknca_error_by_route_entry_not_list"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list("aucivlast"))
    ),
    class = "pknca_error_by_route_entry_not_list"
  )
  # Unknown element in route entry
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(FUN = "mean"))
    ),
    class = "pknca_error_by_route_unknown_element"
  )
  # Invalid formalsmap inside by_route
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(formalsmap = "aucivlast"))
    ),
    class = "pknca_error_by_route_formalsmap_invalid"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(formalsmap = list("aucivlast")))
    ),
    class = "pknca_error_by_route_formalsmap_invalid"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(formalsmap = list(not_a_formal = "aucivlast")))
    ),
    class = "pknca_error_formalsmap_invalid_names"
  )
  # pknca_ref() is refused inside by_route formalsmap
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(
        iv_bolus = list(formalsmap = list(auc = pknca_ref("aucivlast")))
      )
    ),
    class = "pknca_error_by_route_pknca_ref"
  )
  # Invalid depends inside by_route
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(depends = 1))
    ),
    class = "pknca_error_by_route_depends_invalid"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(depends = NA_character_))
    ),
    class = "pknca_error_by_route_depends_invalid"
  )
  expect_error(
    add.interval.col(
      name = "pknca_test_br", FUN = "pk.calc.cl", unit_type = "clearance",
      pretty_name = "test",
      by_route = list(iv_bolus = list(depends = ""))
    ),
    class = "pknca_error_by_route_depends_invalid"
  )
  # Valid registration stores by_route and keeps unspecified fields from default
  add.interval.col(
    name = "pknca_test_br_ok",
    FUN = "pk.calc.cl",
    unit_type = "clearance",
    pretty_name = "test",
    formalsmap = list(auc = "auclast"),
    depends = "auclast",
    by_route = list(
      iv_bolus = list(formalsmap = list(auc = "aucivlast"), depends = "aucivlast"),
      iv_infusion = list(formalsmap = list(auc = "aucall")),
      extravascular = list(depends = NULL)
    )
  )
  stored <- get.interval.cols()[["pknca_test_br_ok"]]
  expect_equal(
    stored$by_route$iv_bolus,
    list(formalsmap = list(auc = "aucivlast"), depends = "aucivlast")
  )
  expect_equal(PKNCA:::spec_depends_for_route(stored, "iv_bolus"), "aucivlast")
  expect_equal(PKNCA:::spec_depends_for_route(stored, "iv_infusion"), "auclast")
  expect_null(PKNCA:::spec_depends_for_route(stored, "extravascular"))
  expect_equal(
    PKNCA:::spec_formalsmap_for_route(stored, "iv_infusion"),
    list(auc = "aucall")
  )
  expect_equal(
    PKNCA:::spec_formalsmap_for_route(stored, "extravascular"),
    list(auc = "auclast")
  )
  expect_equal(
    sort(PKNCA:::spec_all_depends(stored)),
    c("aucivlast", "auclast")
  )
})

test_that("params_by_fun() selects registered parameters by calculation function", {
  expect_setequal(
    PKNCA:::params_by_fun("pk.calc.auciv_pbext"),
    c(
      "aucivpbext.all", "aucivpbext.inf.obs", "aucivpbext.inf.pred",
      "aucivpbext.int.all", "aucivpbext.int.last", "aucivpbext.last",
      "aucivpbextall", "aucivpbextinf.obs", "aucivpbextinf.pred",
      "aucivpbextint.all", "aucivpbextint.last", "aucivpbextlast"
    )
  )
  expect_setequal(
    PKNCA:::params_by_fun(c("pk.calc.c0", "pk.calc.ceoi")),
    c("c0", "ceoi")
  )
  expect_identical(
    PKNCA:::params_by_fun("pk.calc.does_not_exist"),
    character(0)
  )
  expect_identical(
    PKNCA:::params_by_fun(character(0)),
    character(0)
  )
  expect_identical(
    PKNCA:::params_by_fun("pk.calc.c0", all_intervals = list()),
    character(0)
  )
  expect_error(
    PKNCA:::params_by_fun(NA_character_),
    regexp = "Contains missing values"
  )
  expect_error(
    PKNCA:::params_by_fun(""),
    regexp = "at least 1 characters"
  )
})

# Compute every cached registry summary for `param` (omitting `arg_spec` when
# `param` is not registered).
snapshot_registry_caches <- function(param) {
  cols <- get.interval.cols()
  list(
    parameter_classification = PKNCA:::parameter_classification(),
    auc_basis_families = PKNCA:::auc_basis_families(),
    auc_basis_families_iv_bolus =
      PKNCA:::auc_basis_families(route = "iv_bolus"),
    interval_consistent_sets = PKNCA:::interval_consistent_sets(),
    interval_auc_params = PKNCA:::interval_auc_params(),
    parameter_deps_index = PKNCA:::parameter_deps_index(),
    requires = PKNCA:::set_requires_inputs(param),
    arg_spec =
      if (param %in% names(cols)) {
        PKNCA:::parameter_arg_spec(param)
      } else {
        NULL
      }
  )
}

# Calculation function used to verify pknca_concept<- cache invalidation.
pknca_test_cache_concept_fun <- function(conc) {
  max(conc)
}

test_that("every registry cache matches fresh recomputation after each mutation kind", {
  local_interval_cols()
  saved_registry <- get("interval.cols", envir = PKNCA:::.PKNCAEnv)
  param <- "pknca_test_cache_param"

  # Fill every cache before any mutation
  before_add <- snapshot_registry_caches(param)
  expect_false(param %in% names(before_add$parameter_classification$concept))
  expect_null(before_add$arg_spec)

  # Adding a parameter advances the registry version and refreshes every cache
  v0 <- PKNCA:::interval_cols_version()
  add.interval.col(
    name = param,
    FUN = "pk.calc.cl",
    values = c(FALSE, TRUE),
    unit_type = "clearance",
    pretty_name = "Test cache param",
    desc = "Test cache param",
    depends = "aucint.inf.obs",
    formalsmap = list(auc = "aucint.inf.obs")
  )
  expect_equal(PKNCA:::interval_cols_version(), v0 + 1L)
  after_add <- snapshot_registry_caches(param)
  PKNCA:::interval_cols_clear_caches()
  fresh_add <- snapshot_registry_caches(param)
  expect_identical(after_add, fresh_add)
  expect_true(param %in% names(after_add$parameter_classification$concept))
  expect_true(param %in% after_add$auc_basis_families$aucint.inf.obs)
  expect_true(param %in% names(after_add$interval_auc_params))
  expect_true(param %in% after_add$interval_consistent_sets$judged)
  expect_true(param %in% names(after_add$parameter_deps_index$fun_key))
  expect_true(after_add$requires[[param]]$requires_dose_amt)
  expect_identical(after_add$arg_spec$arglist$auc, "aucint.inf.obs")

  # Re-registering in place with new dependencies refreshes every cache even
  # when names(interval.cols) is unchanged
  names_before_rereg <- names(get.interval.cols())
  v1 <- PKNCA:::interval_cols_version()
  add.interval.col(
    name = param,
    FUN = "pk.calc.cl",
    values = c(FALSE, TRUE),
    unit_type = "clearance",
    pretty_name = "Test cache param",
    desc = "Test cache param",
    depends = "auclast",
    formalsmap = list(auc = "auclast")
  )
  expect_equal(PKNCA:::interval_cols_version(), v1 + 1L)
  expect_identical(names(get.interval.cols()), names_before_rereg)
  after_rereg <- snapshot_registry_caches(param)
  PKNCA:::interval_cols_clear_caches()
  fresh_rereg <- snapshot_registry_caches(param)
  expect_identical(after_rereg, fresh_rereg)
  expect_true(param %in% after_rereg$auc_basis_families$auclast)
  expect_false(param %in% after_rereg$auc_basis_families$aucint.inf.obs)
  expect_false(param %in% names(after_rereg$interval_auc_params))
  expect_identical(after_rereg$arg_spec$arglist$auc, "auclast")

  # Updating a function's concept via pknca_concept<- advances the version and
  # refreshes concept-derived caches even though interval.cols is unchanged
  assign("pknca_test_cache_concept_fun", pknca_test_cache_concept_fun, envir = globalenv())
  withr::defer(rm("pknca_test_cache_concept_fun", envir = globalenv()))
  add.interval.col(
    name = param,
    FUN = "pknca_test_cache_concept_fun",
    values = c(FALSE, TRUE),
    unit_type = "conc",
    pretty_name = "Test cache param",
    desc = "Test cache param",
    depends = "auclast"
  )
  before_concept <- snapshot_registry_caches(param)
  expect_equal(before_concept$parameter_classification$concept[[param]], "auc")
  expect_true(before_concept$interval_consistent_sets$is_report[[param]])

  v2 <- PKNCA:::interval_cols_version()
  fun_updated <- get("pknca_test_cache_concept_fun", envir = globalenv())
  pknca_concept(fun_updated) <- "peak_conc"
  assign("pknca_test_cache_concept_fun", fun_updated, envir = globalenv())
  expect_equal(PKNCA:::interval_cols_version(), v2 + 1L)
  after_concept <- snapshot_registry_caches(param)
  PKNCA:::interval_cols_clear_caches()
  fresh_concept <- snapshot_registry_caches(param)
  expect_identical(after_concept, fresh_concept)
  expect_equal(after_concept$parameter_classification$concept[[param]], "peak_conc")
  expect_false(after_concept$interval_consistent_sets$is_report[[param]])

  # Restoring interval.cols by direct assignment misses every cache via the
  # registry identity check even without advancing the version token
  assign("interval.cols", saved_registry, envir = PKNCA:::.PKNCAEnv)
  after_restore <- snapshot_registry_caches(param)
  PKNCA:::interval_cols_clear_caches()
  fresh_restore <- snapshot_registry_caches(param)
  expect_identical(after_restore, fresh_restore)
  expect_false(param %in% names(after_restore$parameter_classification$concept))
  expect_false(param %in% names(after_restore$parameter_deps_index$fun_key))
  expect_null(after_restore$arg_spec)
})

test_that(".PKNCAEnv holds only known state and listed registry caches", {
  local_interval_cols()
  snapshot_registry_caches("cmax")
  non_cache <-
    c(
      "exclude_rules", "impute_methods", "interval.cols",
      "interval.cols_package", "interval.cols_sorted",
      "interval.cols_version", "options", "parameter_rules", "summary"
    )
  expected_caches <-
    c(
      "auc_basis_families", "interval_auc_params",
      "interval_consistent_sets", "interval.cols_derived",
      "parameter_classification", "parameter_deps_index"
    )
  expect_setequal(PKNCA:::interval_cols_cache_names(), expected_caches)
  present <- ls(PKNCA:::.PKNCAEnv, all.names = TRUE)
  expect_setequal(setdiff(present, non_cache), expected_caches)
  expect_equal(sort(present), sort(c(non_cache, expected_caches)))
})

test_that("registry cache helpers validate cache names and version tokens", {
  local_interval_cols()
  cols <- get.interval.cols()
  expect_false(PKNCA:::interval_cols_cache_valid(NULL, cols))
  expect_false(PKNCA:::interval_cols_cache_valid("not-a-list", cols))
  expect_false(
    PKNCA:::interval_cols_cache_valid(
      list(version = -1L, registry = cols),
      cols
    )
  )
  expect_false(
    PKNCA:::interval_cols_cache_valid(
      list(version = PKNCA:::interval_cols_version(), registry = list()),
      cols
    )
  )
  expect_true(
    PKNCA:::interval_cols_cache_valid(
      list(version = PKNCA:::interval_cols_version(), registry = cols),
      cols
    )
  )
  expect_error(
    PKNCA:::interval_cols_cache_set("not_a_cache", 1, cols),
    class = "pknca_error_unknown_registry_cache"
  )
  v_before <- PKNCA:::interval_cols_version()
  PKNCA:::interval_cols_clear_caches()
  expect_equal(PKNCA:::interval_cols_version(), v_before + 1L)
  expect_null(
    PKNCA:::interval_cols_cache_get("parameter_classification", cols)
  )
})

# Counter and spy helper for sort_interval_cols() call counts
sort_interval_cols_calls <- new.env(parent = emptyenv())
sort_interval_cols_orig <- sort_interval_cols
sort_interval_cols_counting <- function() {
  sort_interval_cols_calls$n <- sort_interval_cols_calls$n + 1L
  sort_interval_cols_orig()
}

test_that("add.interval.col() rejects circular dependencies with a classed error", {
  local_interval_cols()
  cols_before <- get.interval.cols()

  # Self-dependency is rejected before mutating the registry
  err_self <- expect_error(
    add.interval.col(
      name = "pknca_cycle_self",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle self",
      desc = "Cycle self",
      depends = "pknca_cycle_self"
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_self),
    "Circular dependency detected in interval columns: pknca_cycle_self -> pknca_cycle_self"
  )
  expect_false("pknca_cycle_self" %in% names(get.interval.cols()))

  # Forward dependency registers cleanly; closing the 2-cycle aborts
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle_a",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle A",
      desc = "Cycle A",
      depends = "pknca_cycle_b"
    )
  )
  err_2 <- expect_error(
    add.interval.col(
      name = "pknca_cycle_b",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle B",
      desc = "Cycle B",
      depends = "pknca_cycle_a"
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_2),
    "Circular dependency detected in interval columns: pknca_cycle_b -> pknca_cycle_a -> pknca_cycle_b"
  )
  expect_false(
    "pknca_cycle_b" %in% names(get("interval.cols", envir = PKNCA:::.PKNCAEnv))
  )

  # 3-node cycle is rejected and names the cycle in dependency order
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle3_a",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle 3A",
      desc = "Cycle 3A",
      depends = "pknca_cycle3_b"
    )
  )
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle3_b",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle 3B",
      desc = "Cycle 3B",
      depends = "pknca_cycle3_c"
    )
  )
  err_3 <- expect_error(
    add.interval.col(
      name = "pknca_cycle3_c",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle 3C",
      desc = "Cycle 3C",
      depends = "pknca_cycle3_a"
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_3),
    paste0(
      "Circular dependency detected in interval columns: ",
      "pknca_cycle3_c -> pknca_cycle3_a -> pknca_cycle3_b -> pknca_cycle3_c"
    )
  )
  expect_false(
    "pknca_cycle3_c" %in% names(get("interval.cols", envir = PKNCA:::.PKNCAEnv))
  )

  # Cycles through by_route dependencies are rejected too (2-node and 4-node)
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle_br1",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle BR1",
      desc = "Cycle BR1",
      by_route = list(iv_bolus = list(depends = "pknca_cycle_br2"))
    )
  )
  err_br2 <- expect_error(
    add.interval.col(
      name = "pknca_cycle_br2",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle BR2",
      desc = "Cycle BR2",
      depends = "pknca_cycle_br1"
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_br2),
    "Circular dependency detected in interval columns: pknca_cycle_br2 -> pknca_cycle_br1 -> pknca_cycle_br2"
  )
  expect_false(
    "pknca_cycle_br2" %in% names(get("interval.cols", envir = PKNCA:::.PKNCAEnv))
  )

  # 4-node cycle passing through a by_route dependency
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle4_a",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle 4A",
      desc = "Cycle 4A",
      depends = "pknca_cycle4_b"
    )
  )
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle4_b",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle 4B",
      desc = "Cycle 4B",
      by_route = list(iv_bolus = list(depends = "pknca_cycle4_c"))
    )
  )
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle4_c",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle 4C",
      desc = "Cycle 4C",
      depends = "pknca_cycle4_d"
    )
  )
  err_4 <- expect_error(
    add.interval.col(
      name = "pknca_cycle4_d",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle 4D",
      desc = "Cycle 4D",
      depends = "pknca_cycle4_a"
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_4),
    paste0(
      "Circular dependency detected in interval columns: ",
      "pknca_cycle4_d -> pknca_cycle4_a -> pknca_cycle4_b -> ",
      "pknca_cycle4_c -> pknca_cycle4_d"
    )
  )
  expect_false(
    "pknca_cycle4_d" %in% names(get("interval.cols", envir = PKNCA:::.PKNCAEnv))
  )

  # Re-registering an existing parameter to form a cycle leaves it unchanged
  cmax_spec <- cols_before[["cmax"]]
  err_cmax <- expect_error(
    add.interval.col(
      name = "cmax",
      FUN = cmax_spec$FUN,
      values = cmax_spec$values,
      unit_type = cmax_spec$unit_type,
      pretty_name = cmax_spec$pretty_name,
      desc = cmax_spec$desc,
      depends = "cmax.dn"
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_cmax),
    "Circular dependency detected in interval columns: cmax -> cmax.dn -> cmax"
  )
  expect_null(get("interval.cols", envir = PKNCA:::.PKNCAEnv)[["cmax"]]$depends)

  # Replacing a historical alias with a cyclic dependency aborts without
  # emitting the replacement message or removing the alias
  err_alias <- NULL
  expect_no_message(
    err_alias <- expect_error(
      add.interval.col(
        name = "cl.obs",
        FUN = "mean",
        values = c(FALSE, TRUE),
        unit_type = "conc",
        pretty_name = "Cyclic alias",
        desc = "Cyclic alias",
        depends = "cl.obs"
      ),
      class = "pknca_error_interval_cols_dependency_cycle"
    )
  )
  expect_identical(
    conditionMessage(err_alias),
    "Circular dependency detected in interval columns: cl.obs -> cl.obs"
  )
  expect_equal(
    get("interval.cols", envir = PKNCA:::.PKNCAEnv)[["cl.obs"]]$historical_of,
    "cl.inf.obs"
  )

  # A cycle through an earlier name (alias) is found when searching from the
  # parameter name, because the alias copies the parameter's dependencies
  expect_no_error(
    add.interval.col(
      name = "pknca_cycle_alias_dep",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle alias dep",
      desc = "Cycle alias dep",
      depends = "pknca_cycle_alias_old"
    )
  )
  err_hist <- expect_error(
    add.interval.col(
      name = "pknca_cycle_alias",
      FUN = "pk.calc.cmax",
      values = c(FALSE, TRUE),
      unit_type = "conc",
      pretty_name = "Cycle alias",
      desc = "Cycle alias",
      depends = "pknca_cycle_alias_dep",
      historical_names = "pknca_cycle_alias_old"
    ),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_hist),
    paste0(
      "Circular dependency detected in interval columns: ",
      "pknca_cycle_alias_dep -> pknca_cycle_alias_old -> ",
      "pknca_cycle_alias_dep"
    )
  )
  expect_false(
    any(
      c("pknca_cycle_alias", "pknca_cycle_alias_old") %in%
        names(get("interval.cols", envir = PKNCA:::.PKNCAEnv))
    )
  )
})

test_that("sort_interval_cols() aborts on a dependency cycle and names cycle members", {
  local_interval_cols()
  base_cols <- get.interval.cols()
  template <- base_cols[["cmax"]]

  # Self-dependency injected directly into .PKNCAEnv
  cols_self <- base_cols
  spec_self <- template
  spec_self$depends <- "pknca_direct_self"
  cols_self[["pknca_direct_self"]] <- spec_self
  assign("interval.cols", cols_self, envir = PKNCA:::.PKNCAEnv)
  err_self <- expect_error(
    get.interval.cols(),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_self),
    "Circular dependency detected in interval columns: pknca_direct_self -> pknca_direct_self"
  )

  # 2-cycle with an uninvolved dependent bystander: only the cycle is named
  cols_cycle <- base_cols
  spec_bystander <- template
  spec_bystander$depends <- "pknca_direct_p1"
  spec_p1 <- template
  spec_p1$depends <- "pknca_direct_p2"
  spec_p2 <- template
  spec_p2$depends <- "pknca_direct_p1"
  cols_cycle[["pknca_direct_bystander"]] <- spec_bystander
  cols_cycle[["pknca_direct_p1"]] <- spec_p1
  cols_cycle[["pknca_direct_p2"]] <- spec_p2
  assign("interval.cols", cols_cycle, envir = PKNCA:::.PKNCAEnv)
  err <- expect_error(
    get.interval.cols(),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err),
    "Circular dependency detected in interval columns: pknca_direct_p1 -> pknca_direct_p2 -> pknca_direct_p1"
  )

  # 3-node cycle injected directly into .PKNCAEnv
  cols_3 <- base_cols
  spec_c1 <- template
  spec_c1$depends <- "pknca_direct_c2"
  spec_c2 <- template
  spec_c2$depends <- "pknca_direct_c3"
  spec_c3 <- template
  spec_c3$depends <- "pknca_direct_c1"
  cols_3[["pknca_direct_c1"]] <- spec_c1
  cols_3[["pknca_direct_c2"]] <- spec_c2
  cols_3[["pknca_direct_c3"]] <- spec_c3
  assign("interval.cols", cols_3, envir = PKNCA:::.PKNCAEnv)
  err_3 <- expect_error(
    get.interval.cols(),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_3),
    paste0(
      "Circular dependency detected in interval columns: ",
      "pknca_direct_c1 -> pknca_direct_c2 -> pknca_direct_c3 -> ",
      "pknca_direct_c1"
    )
  )

  # 4-node cycle through a by_route dependency injected directly into .PKNCAEnv
  cols_4 <- base_cols
  spec_r1 <- template
  spec_r1$depends <- "pknca_direct_r2"
  spec_r2 <- template
  spec_r2$by_route <- list(iv_bolus = list(depends = "pknca_direct_r3"))
  spec_r3 <- template
  spec_r3$depends <- "pknca_direct_r4"
  spec_r4 <- template
  spec_r4$depends <- "pknca_direct_r1"
  cols_4[["pknca_direct_r1"]] <- spec_r1
  cols_4[["pknca_direct_r2"]] <- spec_r2
  cols_4[["pknca_direct_r3"]] <- spec_r3
  cols_4[["pknca_direct_r4"]] <- spec_r4
  assign("interval.cols", cols_4, envir = PKNCA:::.PKNCAEnv)
  err_4 <- expect_error(
    get.interval.cols(),
    class = "pknca_error_interval_cols_dependency_cycle"
  )
  expect_identical(
    conditionMessage(err_4),
    paste0(
      "Circular dependency detected in interval columns: ",
      "pknca_direct_r1 -> pknca_direct_r2 -> pknca_direct_r3 -> ",
      "pknca_direct_r4 -> pknca_direct_r1"
    )
  )
})

test_that("find_dependency_cycle() and sort_interval_cols() handle degenerate graphs", {
  local_interval_cols()
  expect_identical(
    PKNCA:::find_dependency_cycle(list(a = list(depends = NULL)), "a"),
    character(0)
  )
  expect_identical(
    PKNCA:::find_dependency_cycle(
      list(a = list(depends = NA_character_)),
      "a"
    ),
    character(0)
  )
  expect_identical(
    PKNCA:::find_dependency_cycle(list(a = list(depends = "a")), "a"),
    c("a", "a")
  )
  # Diamond DAG has shared dependencies but no cycle
  diamond <- list(
    d = list(depends = c("b", "c")),
    b = list(depends = "a"),
    c = list(depends = "a"),
    a = list(depends = NULL)
  )
  expect_identical(
    PKNCA:::find_dependency_cycle(diamond, "d"),
    character(0)
  )
  # A cycle reached through the first dependency returns immediately rather
  # than continuing to an acyclic sibling
  branch_cycle <- list(
    z = list(depends = c("a", "q")),
    a = list(depends = "b"),
    b = list(depends = "a"),
    q = list(depends = NULL)
  )
  expect_identical(
    PKNCA:::find_dependency_cycle(branch_cycle, "z"),
    c("a", "b", "a")
  )

  # Direct sort_interval_cols() on an already-sorted registry returns early
  cols_ready <- get.interval.cols()
  expect_identical(PKNCA:::sort_interval_cols(), names(cols_ready))

  # Empty registry sorts cleanly
  assign("interval.cols", list(), envir = PKNCA:::.PKNCAEnv)
  PKNCA:::interval_cols_clear_caches()
  expect_identical(get.interval.cols(), list())
})

# Counter and spy helper for spec_all_depends() call counts
spec_all_depends_calls <- new.env(parent = emptyenv())
spec_all_depends_orig <- spec_all_depends
spec_all_depends_counting <- function(spec) {
  spec_all_depends_calls$n <- spec_all_depends_calls$n + 1L
  spec_all_depends_orig(spec)
}

test_that("find_dependency_cycle() searches each parameter once", {
  # Chain of 15 diamonds: n0; a_i and b_i depend on n_(i-1); n_i depends on
  # a_i and b_i (46 parameters total)
  diamond_chain <- list(n0 = list(depends = NULL))
  for (i in seq_len(15L)) {
    prev <- paste0("n", i - 1L)
    a_i <- paste0("a_", i)
    b_i <- paste0("b_", i)
    n_i <- paste0("n", i)
    diamond_chain[[a_i]] <- list(depends = prev)
    diamond_chain[[b_i]] <- list(depends = prev)
    diamond_chain[[n_i]] <- list(depends = c(a_i, b_i))
  }
  expect_length(diamond_chain, 46L)

  spec_all_depends_calls$n <- 0L
  testthat::local_mocked_bindings(
    spec_all_depends = spec_all_depends_counting
  )
  expect_identical(
    PKNCA:::find_dependency_cycle(diamond_chain, "n15"),
    character(0)
  )
  expect_identical(spec_all_depends_calls$n, 46L)

  # A cycle reached behind an already-searched parameter is found
  cycle_behind_done <- list(
    u = list(depends = c("d", "v")),
    v = list(depends = c("d", "u")),
    d = list(depends = NULL)
  )
  spec_all_depends_calls$n <- 0L
  expect_identical(
    PKNCA:::find_dependency_cycle(cycle_behind_done, "u"),
    c("u", "v", "u")
  )
  expect_identical(spec_all_depends_calls$n, 3L)
})

test_that("get.interval.cols() skips re-sorting without a mutation and preserves order on version bump", {
  local_interval_cols()
  fixture <- readRDS(testthat::test_path("fixtures", "registry-expected.rds"))

  sort_interval_cols_calls$n <- 0L
  testthat::local_mocked_bindings(
    sort_interval_cols = sort_interval_cols_counting
  )

  # A registry version bump with no content change forces one sort and leaves
  # names(get.interval.cols()) identical to the registry-unchanged fixture
  v_before <- PKNCA:::interval_cols_version()
  PKNCA:::interval_cols_clear_caches()
  expect_identical(PKNCA:::interval_cols_version(), v_before + 1L)

  cols_first <- get.interval.cols()
  expect_identical(sort_interval_cols_calls$n, 1L)
  expect_identical(names(cols_first), fixture$interval_cols$parameter)

  # A second call without a mutation does not re-sort
  cols_second <- get.interval.cols()
  expect_identical(sort_interval_cols_calls$n, 1L)
  expect_identical(names(cols_second), fixture$interval_cols$parameter)

  # Another version bump triggers a fresh sort and still preserves the order
  PKNCA:::interval_cols_clear_caches()
  cols_third <- get.interval.cols()
  expect_identical(sort_interval_cols_calls$n, 2L)
  expect_identical(names(cols_third), fixture$interval_cols$parameter)

  # A subsequent call again skips sorting
  cols_fourth <- get.interval.cols()
  expect_identical(sort_interval_cols_calls$n, 2L)
  expect_identical(cols_fourth, cols_third)
})

test_that("re-registering a parameter in place with a new dependency re-sorts the registry", {
  local_interval_cols()
  fixture <- readRDS(testthat::test_path("fixtures", "registry-expected.rds"))
  ord_before <- names(get.interval.cols())
  expect_equal(ord_before, fixture$interval_cols$parameter)
  expect_lt(match("cmax", ord_before), match("half.life", ord_before))

  cmax_spec <- get.interval.cols()[["cmax"]]
  add.interval.col(
    name = "cmax",
    FUN = cmax_spec$FUN,
    values = cmax_spec$values,
    unit_type = cmax_spec$unit_type,
    pretty_name = cmax_spec$pretty_name,
    desc = cmax_spec$desc,
    depends = "half.life"
  )
  cols_after <- get.interval.cols()
  ord_after <- names(cols_after)
  expect_gt(match("cmax", ord_after), match("half.life", ord_after))
  for (dep_param in c("cmax.dn", "ptr", "deg.fluc", "swing", "ratio.cmax", "mr.cmax")) {
    expect_gt(match(dep_param, ord_after), match("cmax", ord_after), label = dep_param)
  }
  # Every parameter in the re-sorted registry appears after all its dependencies
  for (nm in ord_after) {
    deps <- PKNCA:::spec_all_depends(cols_after[[nm]])
    if (length(deps) > 0L) {
      expect_true(all(match(deps, ord_after) < match(nm, ord_after)), info = nm)
    }
  }
})
