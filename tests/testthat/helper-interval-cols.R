# Snapshot the parameter registry and the summary instructions and restore
# them (with the registry's derived caches dropped) when the calling frame
# exits.  Use in any test that registers or modifies an interval column or
# summary setting, so that no test can leak state into another test file
# running in the same parallel worker.
local_interval_cols <- function(env = parent.frame()) {
  saved_cols <- get("interval.cols", envir = PKNCA:::.PKNCAEnv)
  saved_sorted <- get0("interval.cols_sorted", envir = PKNCA:::.PKNCAEnv)
  saved_summary <- get("summary", envir = PKNCA:::.PKNCAEnv)
  withr::defer(
    {
      assign("interval.cols", saved_cols, envir = PKNCA:::.PKNCAEnv)
      assign("summary", saved_summary, envir = PKNCA:::.PKNCAEnv)
      if (!is.null(saved_sorted)) {
        assign("interval.cols_sorted", saved_sorted, envir = PKNCA:::.PKNCAEnv)
      } else if (exists("interval.cols_sorted", envir = PKNCA:::.PKNCAEnv, inherits = FALSE)) {
        rm("interval.cols_sorted", envir = PKNCA:::.PKNCAEnv)
      }
      PKNCA:::interval_cols_clear_caches()
    },
    envir = env
  )
}

# Snapshot PKNCA.options(), defer restoration to the calling frame (so state
# is always restored even on error), optionally reset to defaults, and apply
# any named option overrides passed in `...`.
local_pknca_options <- function(..., .default = FALSE, env = parent.frame()) {
  saved <- PKNCA.options()
  withr::defer(
    assign("options", saved, envir = PKNCA:::.PKNCAEnv),
    envir = env
  )
  if (isTRUE(.default)) {
    PKNCA.options(default = TRUE)
  }
  dots <- list(...)
  if (length(dots) > 0L) {
    do.call(PKNCA.options, dots)
  }
  invisible(saved)
}

# Bind a test helper function in the global environment (where PKNCA looks up
# user-registered calculation and imputation functions by name) and restore
# the previous binding or remove it when the calling frame exits.
local_global_fun <- function(name, fun, env = parent.frame()) {
  checkmate::assert_string(name, min.chars = 1L)
  checkmate::assert_function(fun)
  g <- globalenv()
  had_prev <- exists(name, envir = g, inherits = FALSE)
  prev_val <- if (had_prev) get(name, envir = g, inherits = FALSE) else NULL
  assign(name, fun, envir = g)
  withr::defer(
    {
      if (had_prev) {
        assign(name, prev_val, envir = g)
      } else if (exists(name, envir = g, inherits = FALSE)) {
        rm(list = name, envir = g)
      }
    },
    envir = env
  )
  invisible(name)
}

pknca_test_double_auc <- function(auc) {
  auc * 2
}

# Register a temporary route-switching interval column whose default formalsmap
# and depends point to `plain` and whose `iv_bolus` entry points to `iv_bolus`,
# deferring both registry and global-function cleanup to the calling frame.
local_by_route_param <- function(
  name,
  plain,
  iv_bolus,
  fun = pknca_test_double_auc,
  fun_name = "pknca_test_double_auc",
  unit_type = "auc",
  pretty_name = name,
  desc = name,
  selection = list(),
  route = "iv_bolus",
  env = parent.frame()
) {
  local_interval_cols(env = env)
  local_global_fun(name = fun_name, fun = fun, env = env)
  by_route_entry <- stats::setNames(
    list(list(formalsmap = list(auc = iv_bolus), depends = iv_bolus)),
    route
  )
  add.interval.col(
    name,
    FUN = fun_name,
    values = c(FALSE, TRUE),
    unit_type = unit_type,
    pretty_name = pretty_name,
    desc = desc,
    formalsmap = list(auc = plain),
    depends = plain,
    selection = selection,
    by_route = by_route_entry
  )
  invisible(name)
}

# Report global PKNCA state so testthat's state inspector catches any test
# that modifies options, registered interval columns (names or definitions),
# or summary settings without restoring them.  testthat::set_state_inspector()
# always reports a state change as a warning rather than a test failure (via
# testthat:::testthat_state_condition()), so a leak warns unless the runner
# elevates warnings to failures.
pknca_test_state_inspector <- function() {
  list(
    options = PKNCA.options(),
    interval.cols = get("interval.cols", envir = PKNCA:::.PKNCAEnv),
    summary = get("summary", envir = PKNCA:::.PKNCAEnv)
  )
}

if (exists("set_state_inspector", envir = asNamespace("testthat"), mode = "function")) {
  testthat::set_state_inspector(pknca_test_state_inspector)
}
