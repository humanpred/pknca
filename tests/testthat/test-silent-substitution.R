# Gate tests for silent substitution where a typed error or preserved value is
# the rule:
#   1. Table-driven register of silent-substitution defect classes, one row per
#      class.  Adding a new defect class adds a row to
#      SILENT_SUBSTITUTION_REGISTER and a matching check helper.
#   2. Structural gate over R/ parsed with utils::getParseData() enforcing the
#      classed-condition convention (pknca_error_*, pknca_warning_*,
#      pknca_message_*) and keeping bare stop()/warning() outside # nocov
#      confined to a shrinking allow-list.

# --- Layer 1: Table-driven silent-substitution register ----------------------

silent_sub_check_h9 <- function() {
  d_ok <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    route = "intravascular",
    duration = 2,
    stringsAsFactors = FALSE
  )
  o_dose <- NULL
  expect_message(
    expect_message(
      o_dose <- PKNCAdose(d_ok, dose ~ time | subject),
      class = "pknca_message_foundcolumn_route"
    ),
    class = "pknca_message_foundcolumn_duration"
  )
  expect_identical(o_dose$data$route, "intravascular")
  expect_identical(o_dose$data$duration, 2)

  d_bad_route <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    route = "invalid_route",
    stringsAsFactors = FALSE
  )
  expect_error(
    suppressMessages(PKNCAdose(d_bad_route, dose ~ time | subject)),
    class = "pknca_error_invalid_route"
  )

  d_bad_dur <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    duration = -1
  )
  expect_error(
    suppressMessages(PKNCAdose(d_bad_dur, dose ~ time | subject)),
    class = "pknca_error_dose_invalid_duration"
  )

  d_conc_dur <- data.frame(
    subject = 1L,
    time = c(0, 1),
    conc = c(10, 5),
    duration = c(1, 2)
  )
  o_conc <- PKNCAconc(d_conc_dur, conc ~ time | subject)
  o_conc_kept <- NULL
  expect_message(
    o_conc_kept <- setDuration(o_conc),
    class = "pknca_message_foundcolumn_duration"
  )
  expect_identical(o_conc_kept$data$duration, c(1, 2))

  d_conc_bad_dur <- d_conc_dur
  d_conc_bad_dur$duration <- c(-1, 2)
  o_conc_bad <- PKNCAconc(d_conc_bad_dur, conc ~ time | subject)
  expect_error(
    suppressMessages(setDuration(o_conc_bad)),
    class = "pknca_error_conc_invalid_duration"
  )
}

silent_sub_check_debug <- function() {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)

  expect_identical(PKNCA.options("debug"), FALSE)
  PKNCA.options(debug = FALSE)
  expect_identical(PKNCA.options("debug"), FALSE)

  d_conc <- data.frame(subject = 1L, time = c(0, 1, 2), conc = c(0, 10, 5))
  o_conc <- PKNCAconc(d_conc, conc ~ time | subject)
  ivl <- data.frame(start = 0, end = 2, cmax = TRUE)
  res <- pk.nca(
    PKNCAdata(
      o_conc,
      intervals = ivl,
      options = list(debug = FALSE, progress = FALSE)
    )
  )
  expect_equal(as.data.frame(res)$PPORRES, 10)

  err_null <- expect_error(
    PKNCA.options(debug = NULL),
    class = "pknca_error_invalid_option_debug"
  )
  expect_s3_class(err_null, "pknca_error_invalid_option")

  err_str <- expect_error(
    PKNCA.options(debug = "yes"),
    class = "pknca_error_invalid_option_debug"
  )
  expect_s3_class(err_str, "pknca_error_invalid_option")

  expect_error(
    PKNCAdata(o_conc, intervals = ivl, options = list(debug = NULL)),
    class = "pknca_error_invalid_option_debug"
  )
  expect_error(
    PKNCAdata(o_conc, intervals = ivl, options = list(debug = "yes")),
    class = "pknca_error_invalid_option_debug"
  )
}

silent_sub_check_unit_join <- function() {
  d_conc <- data.frame(
    subject = 1L,
    time = c(0, 1, 2),
    conc = c(0, 10, 5),
    unit = "ng/mL",
    stringsAsFactors = FALSE
  )
  d_dose <- data.frame(
    subject = 1L,
    time = 0,
    dose = 100,
    unit = "mg",
    stringsAsFactors = FALSE
  )
  ivl <- data.frame(start = 0, end = 2, cmax = TRUE, cl.last = TRUE)

  o_shared <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject, concu = "unit", timeu = "hr"),
    PKNCAdose(d_dose, dose ~ time | subject, doseu = "unit"),
    intervals = ivl
  )
  u_shared <- pknca_units_table(o_shared)

  d_conc_distinct <- d_conc
  names(d_conc_distinct)[names(d_conc_distinct) == "unit"] <- "concu"
  d_dose_distinct <- d_dose
  names(d_dose_distinct)[names(d_dose_distinct) == "unit"] <- "doseu"
  o_distinct <- PKNCAdata(
    PKNCAconc(d_conc_distinct, conc ~ time | subject, concu = "concu", timeu = "hr"),
    PKNCAdose(d_dose_distinct, dose ~ time | subject, doseu = "doseu"),
    intervals = ivl
  )
  u_distinct <- pknca_units_table(o_distinct)

  expect_identical(u_shared$PPORRESU[u_shared$PPTESTCD == "totdose"], "mg")
  expect_identical(u_shared$PPORRESU[u_shared$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(u_shared$PPORRESU[u_shared$PPTESTCD == "cl.last"], "mg/(hr*ng/mL)")
  expect_identical(u_shared, u_distinct)
}

silent_sub_check_mixed_be_units <- function() {
  d_be <- data.frame(
    subject = rep(1:4, each = 2L),
    sequence = rep(c("TR", "RT"), each = 4L),
    period = rep(1:2, 4L),
    treatment = c("T", "R", "T", "R", "R", "T", "R", "T"),
    PPTESTCD = "auclast",
    PPORRES = c(100, 95, 110, 105, 98, 102, 104, 100),
    PPORRESU = c("hr*ng/mL", "hr*ug/mL", rep("hr*ng/mL", 6L)),
    stringsAsFactors = FALSE
  )
  err_mixed <- expect_error(
    be_assess(d_be, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_mixed"
  )
  expect_false(inherits(err_mixed, "pknca_error_be_units_partial_missing"))

  d_partial <- d_be
  d_partial$PPORRESU <- c(NA_character_, rep("hr*ng/mL", 7L))
  err_partial <- expect_error(
    be_assess(d_partial, "treatment", "R", "auclast", regulator = "ABE"),
    class = "pknca_error_be_units_partial_missing"
  )
  expect_s3_class(err_partial, "pknca_error_be_units_mixed")
}

silent_sub_check_misspelled_norm_group <- function() {
  d_conc <- data.frame(
    subject = rep(1:2, each = 3L),
    time = rep(0:2, 2L),
    conc = c(0, 10, 5, 0, 20, 10)
  )
  res <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE),
      options = list(progress = FALSE)
    )
  )
  norm_bad <- data.frame(Subject = 1:2, normalization = c(70, 80))
  expect_error(
    normalize(res, norm_bad, parameters = "cmax", suffix = ".wt"),
    class = "pknca_error_norm_table_unknown_groups"
  )
}

silent_sub_check_tampered_object <- function() {
  d_conc <- data.frame(subject = 1L, time = c(0, 1, 2), conc = c(0, 10, 5))
  res <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE),
      options = list(progress = FALSE)
    )
  )
  prov <- attr(res, "provenance", exact = TRUE)
  expect_s3_class(prov, "provenance")
  expect_false("hash" %in% names(prov))

  res$data$conc$data$conc[2L] <- 999
  err_defunct <- expect_error(
    checkProvenance(res),
    class = "defunctError"
  )
  expect_s3_class(err_defunct, "lifecycle_error_deprecated")
}

silent_sub_check_bad_unit_string <- function() {
  ut_space <- pknca_units_table(concu = "ng mL-1", doseu = "mg", timeu = "hr")
  ut_slash <- pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr")

  expect_identical(ut_space$PPORRESU[ut_space$PPTESTCD == "vz.obs"], "mg/(ng mL-1)")
  expect_identical(ut_space$PPORRESU[ut_space$PPTESTCD == "vss.obs"], "mg/(ng mL-1)")
  expect_identical(
    ut_space$PPORRESU[ut_space$PPTESTCD == "cl.last"],
    "mg/(hr*ng mL-1)"
  )

  testthat::skip_if_not_installed("units", minimum_version = "1.1-0")
  params <- c("cmax", "auclast", "cl.last", "vz.obs", "vss.obs")
  expect_equal(
    ut_space$conversion_factor[match(params, ut_space$PPTESTCD)],
    ut_slash$conversion_factor[match(params, ut_slash$PPTESTCD)]
  )
  expect_equal(
    ut_space$conversion_factor[match(c("cl.last", "vz.obs", "vss.obs"), ut_space$PPTESTCD)],
    c(1000, 1000, 1000)
  )

  ut_space_pref <- pknca_units_table(
    concu = "ng mL-1",
    doseu = "mg",
    timeu = "hr",
    concu_pref = "ng/mL",
    doseu_pref = "mg",
    timeu_pref = "hr",
    volumeu_pref = "L"
  )
  ut_slash_pref <- pknca_units_table(
    concu = "ng/mL",
    doseu = "mg",
    timeu = "hr",
    concu_pref = "ng/mL",
    doseu_pref = "mg",
    timeu_pref = "hr",
    volumeu_pref = "L"
  )
  expect_equal(
    ut_space_pref$conversion_factor[match(params, ut_space_pref$PPTESTCD)],
    ut_slash_pref$conversion_factor[match(params, ut_slash_pref$PPTESTCD)]
  )
}

SILENT_SUBSTITUTION_REGISTER <- data.frame(
  case = c(
    "H9_existing_route_duration",
    "debug_option_validation",
    "unit_join_shared_column",
    "mixed_be_units",
    "misspelled_normalization_group",
    "tampered_object_provenance",
    "bad_unit_string_whitespace"
  ),
  description = c(
    "PKNCAdose and setDuration preserve valid existing columns and reject invalid ones",
    "PKNCA.options(debug = FALSE) stays off while NULL and character values abort with typed errors",
    "PKNCAconc and PKNCAdose sharing a unit column name keep both units",
    "Bioequivalence assessment rejects mixed or partially missing units within an endpoint",
    "normalize() rejects a normalization table with unmatched group columns",
    "checkProvenance() is defunct rather than returning TRUE on a tampered object",
    "Whitespace concentration units such as 'ng mL-1' match 'ng/mL' conversion factors"
  ),
  check_fn = c(
    "silent_sub_check_h9",
    "silent_sub_check_debug",
    "silent_sub_check_unit_join",
    "silent_sub_check_mixed_be_units",
    "silent_sub_check_misspelled_norm_group",
    "silent_sub_check_tampered_object",
    "silent_sub_check_bad_unit_string"
  ),
  stringsAsFactors = FALSE
)

test_that("SILENT_SUBSTITUTION_REGISTER is well formed", {
  expect_gt(nrow(SILENT_SUBSTITUTION_REGISTER), 0L)
  expect_identical(anyDuplicated(SILENT_SUBSTITUTION_REGISTER$case), 0L)
  expect_identical(anyDuplicated(SILENT_SUBSTITUTION_REGISTER$check_fn), 0L)
  for (fn_name in SILENT_SUBSTITUTION_REGISTER$check_fn) {
    expect_true(exists(fn_name, mode = "function"), info = fn_name)
  }
})

for (reg_idx in seq_len(nrow(SILENT_SUBSTITUTION_REGISTER))) {
  reg_case <- SILENT_SUBSTITUTION_REGISTER$case[reg_idx]
  reg_fn <- SILENT_SUBSTITUTION_REGISTER$check_fn[reg_idx]
  test_that(
    sprintf("silent-substitution register [%s]", reg_case),
    {
      get(reg_fn, mode = "function")()
    }
  )
}

# --- Layer 2: Structural condition-class and bare stop/warning gate ----------

CONDITION_CLASS_PREFIXES <- c(
  abort = "pknca_error_",
  warn = "pknca_warning_",
  inform = "pknca_message_"
)

# Bare stop() / warning() calls outside # nocov permitted in R/, with the exact
# number of sites allowed per key.  The gate fails if the scanned count is
# higher (new bare call) or lower (stale entry or count).
BARE_CONDITION_ALLOWLIST <- data.frame(
  key = character(0),
  count = integer(0),
  reason = character(0),
  stringsAsFactors = FALSE
)

# rlang::abort()/warn()/inform() calls whose class is forwarded from a
# condition collected from PKNCA itself (not a static string or parameter),
# with the exact number of sites allowed per key.  The gate fails if the
# scanned count is higher (new re-emitter) or lower (stale entry or count).
CONDITION_REEMITTER_ALLOWLIST <- data.frame(
  key = c(
    "R/choose.intervals.R::pknca_emit_regimen_warnings::inform",
    "R/choose.intervals.R::pknca_emit_regimen_warnings::warn",
    "R/pk.calc.all.R::pk_nca_unwrap_pmap_error::abort"
  ),
  count = c(1L, 1L, 1L),
  reason = c(
    "re-emits pknca_message_* conditions collected by pknca_collect_regimen_warnings()",
    "re-emits pknca_warning_* conditions collected by pknca_collect_regimen_warnings()",
    "re-emits diagnosed pknca_error_* classes filtered from purrr::pmap() parent errors"
  ),
  stringsAsFactors = FALSE
)

cond_empty_allowlist <- function() {
  data.frame(
    key = character(0),
    count = integer(0),
    reason = character(0),
    stringsAsFactors = FALSE
  )
}

cond_validate_allowlist <- function(allowlist) {
  req_cols <- c("key", "count", "reason")
  if (!checkmate::test_data_frame(allowlist) || !all(req_cols %in% names(allowlist))) {
    rlang::abort(
      "Condition allow-list must be a data.frame with columns key, count, and reason.",
      class = "pknca_error_test_cond_allowlist_format"
    )
  }
  if (nrow(allowlist) == 0L) {
    return(cond_empty_allowlist())
  }
  if (
    !checkmate::test_character(allowlist$key, any.missing = FALSE) ||
      any(!nzchar(trimws(allowlist$key)))
  ) {
    rlang::abort(
      "Condition allow-list keys must be non-empty, non-NA character strings.",
      class = "pknca_error_test_cond_allowlist_format"
    )
  }
  if (
    !checkmate::test_integerish(allowlist$count, lower = 1L, any.missing = FALSE)
  ) {
    rlang::abort(
      "Condition allow-list counts must be positive integers.",
      class = "pknca_error_test_cond_allowlist_format"
    )
  }
  if (
    !checkmate::test_character(allowlist$reason, any.missing = FALSE) ||
      any(!nzchar(trimws(allowlist$reason)))
  ) {
    rlang::abort(
      "Condition allow-list reasons must be non-empty, non-NA character strings.",
      class = "pknca_error_test_cond_allowlist_format"
    )
  }
  if (anyDuplicated(allowlist$key) > 0L) {
    dups <- unique(allowlist$key[duplicated(allowlist$key)])
    rlang::abort(
      sprintf("Duplicate keys in condition allow-list: %s", paste(dups, collapse = ", ")),
      class = "pknca_error_test_cond_allowlist_duplicate"
    )
  }
  data.frame(
    key = allowlist$key,
    count = as.integer(allowlist$count),
    reason = allowlist$reason,
    stringsAsFactors = FALSE
  )
}

# Compare scanned condition sites against a key-and-count allow-list.
# Keys with scanned count > expected fail as `new` (including unlisted keys
# where expected is 0); keys with scanned count < expected fail as `stale`
# (including removed keys where actual is 0).
cond_diff_allowlist <- function(sites, allowlist) {
  req_site_cols <- c("file", "fn", "line", "call", "key")
  if (
    !checkmate::test_data_frame(sites) ||
      !all(req_site_cols %in% names(sites)) ||
      !checkmate::test_character(sites$key, any.missing = FALSE)
  ) {
    rlang::abort(
      "Scanned condition sites must be a data.frame with columns file, fn, line, call, and non-NA character key.",
      class = "pknca_error_test_cond_sites_format"
    )
  }
  allowlist <- cond_validate_allowlist(allowlist)

  empty_counts <- data.frame(
    key = character(0),
    expected = integer(0),
    actual = integer(0),
    lines = character(0),
    stringsAsFactors = FALSE
  )

  all_keys <- unique(c(allowlist$key, sites$key))
  if (length(all_keys) == 0L) {
    return(list(counts = empty_counts, new = empty_counts, stale = empty_counts))
  }

  expected <- integer(length(all_keys))
  actual <- integer(length(all_keys))
  lines_str <- character(length(all_keys))

  allow_idx <- match(all_keys, allowlist$key)
  has_allow <- !is.na(allow_idx)
  expected[has_allow] <- allowlist$count[allow_idx[has_allow]]

  for (i in seq_along(all_keys)) {
    hit <- which(sites$key == all_keys[i])
    actual[i] <- length(hit)
    if (length(hit) > 0L) {
      lines_str[i] <- paste(sites$line[hit], collapse = ", ")
    }
  }

  counts <- data.frame(
    key = all_keys,
    expected = expected,
    actual = actual,
    lines = lines_str,
    stringsAsFactors = FALSE
  )
  new_df <- counts[counts$actual > counts$expected, , drop = FALSE]
  stale_df <- counts[counts$actual < counts$expected, , drop = FALSE]
  rownames(new_df) <- NULL
  rownames(stale_df) <- NULL

  list(counts = counts, new = new_df, stale = stale_df)
}

cond_format_allowlist_new <- function(diff_df, header) {
  if (nrow(diff_df) == 0L) {
    return("")
  }
  items <- sprintf(
    "  - %s (allow-list: %d, scanned: %d; line(s): %s)",
    diff_df$key,
    diff_df$expected,
    diff_df$actual,
    diff_df$lines
  )
  paste(c(header, items), collapse = "\n")
}

cond_format_allowlist_stale <- function(diff_df, header) {
  if (nrow(diff_df) == 0L) {
    return("")
  }
  items <- sprintf(
    "  - %s (allow-list: %d, scanned: %d)",
    diff_df$key,
    diff_df$expected,
    diff_df$actual
  )
  paste(c(header, items), collapse = "\n")
}

cond_return_null <- function(e) {
  NULL
}

cond_top_level_name <- function(expr) {
  if (
    is.call(expr) &&
      length(expr) >= 3L &&
      is.symbol(expr[[1L]]) &&
      as.character(expr[[1L]]) %in% c("<-", "=", "<<-")
  ) {
    lhs <- expr[[2L]]
    if (is.symbol(lhs)) {
      return(as.character(lhs))
    }
    if (is.character(lhs) && length(lhs) == 1L) {
      return(lhs)
    }
  }
  "<top-level>"
}

cond_is_function_def <- function(expr) {
  is.call(expr) &&
    length(expr) >= 3L &&
    is.symbol(expr[[1L]]) &&
    as.character(expr[[1L]]) %in% c("<-", "=") &&
    is.call(expr[[3L]]) &&
    identical(expr[[3L]][[1L]], quote(`function`))
}

cond_nocov_mask <- function(pd, n_lines) {
  mask <- rep(FALSE, n_lines)
  if (n_lines == 0L || nrow(pd) == 0L) {
    return(mask)
  }
  comments <- pd[pd$token == "COMMENT", , drop = FALSE]
  if (nrow(comments) == 0L) {
    return(mask)
  }
  comments <- comments[order(comments$line1, comments$col1), , drop = FALSE]
  in_block <- FALSE
  block_start <- NA_integer_
  for (i in seq_len(nrow(comments))) {
    txt <- comments$text[i]
    ln <- comments$line1[i]
    if (grepl("^#\\s*nocov\\s+start\\b", txt)) {
      in_block <- TRUE
      block_start <- ln
    } else if (grepl("^#\\s*nocov\\s+end\\b", txt)) {
      if (in_block && !is.na(block_start)) {
        mask[block_start:ln] <- TRUE
      } else {
        mask[ln] <- TRUE
      }
      in_block <- FALSE
      block_start <- NA_integer_
    } else if (grepl("^#\\s*nocov\\b", txt)) {
      mask[ln] <- TRUE
    }
  }
  if (in_block && !is.na(block_start)) {
    mask[block_start:n_lines] <- TRUE
  }
  mask
}

cond_extract_snippet <- function(lines, l1, c1, l2, c2) {
  if (l1 == l2) {
    return(substr(lines[l1], c1, c2))
  }
  snip <- lines[l1:l2]
  snip[1L] <- substr(snip[1L], c1, nchar(snip[1L]))
  snip[length(snip)] <- substr(snip[length(snip)], 1L, c2)
  paste(snip, collapse = "\n")
}

# Distinguish bare fn() and pkg::fn() calls from method calls like obj$fn().
cond_call_package <- function(pd, tok) {
  sibs <- pd[pd$parent == tok$parent, , drop = FALSE]
  sibs <- sibs[order(sibs$line1, sibs$col1), , drop = FALSE]
  if (nrow(sibs) == 1L && identical(sibs$token[1L], "SYMBOL_FUNCTION_CALL")) {
    return(list(ok = TRUE, pkg = ""))
  }
  if (
    nrow(sibs) == 3L &&
      identical(sibs$token[1L], "SYMBOL_PACKAGE") &&
      sibs$token[2L] %in% c("NS_GET", "NS_GET_INT") &&
      identical(sibs$token[3L], "SYMBOL_FUNCTION_CALL")
  ) {
    return(list(ok = TRUE, pkg = sibs$text[1L]))
  }
  list(ok = FALSE, pkg = NA_character_)
}

cond_call_head_name <- function(expr) {
  if (!is.call(expr)) {
    return(NA_character_)
  }
  head <- expr[[1L]]
  if (is.symbol(head)) {
    return(as.character(head))
  }
  if (
    is.call(head) &&
      length(head) == 3L &&
      is.symbol(head[[1L]]) &&
      as.character(head[[1L]]) %in% c("::", ":::") &&
      is.symbol(head[[3L]])
  ) {
    return(as.character(head[[3L]]))
  }
  NA_character_
}

cond_collect_calls_ast <- function(expr, fn_name, acc) {
  if (!is.call(expr) && !is.pairlist(expr)) {
    return(acc)
  }
  if (is.call(expr)) {
    nm <- cond_call_head_name(expr)
    if (!is.na(nm)) {
      acc[[nm]][[length(acc[[nm]]) + 1L]] <- list(fn = fn_name, call = expr)
    }
  }
  for (i in seq_along(expr)) {
    if (!identical(expr[[i]], quote(expr = ))) {
      el <- expr[[i]]
      if (is.call(el) || is.pairlist(el)) {
        acc <- cond_collect_calls_ast(el, fn_name, acc)
      }
    }
  }
  acc
}

cond_collect_local_assigns <- function(expr, sym, out = list()) {
  if (!is.call(expr) && !is.pairlist(expr)) {
    return(out)
  }
  if (
    is.call(expr) &&
      length(expr) >= 3L &&
      is.symbol(expr[[1L]]) &&
      as.character(expr[[1L]]) %in% c("<-", "=") &&
      is.symbol(expr[[2L]]) &&
      identical(as.character(expr[[2L]]), sym)
  ) {
    out[[length(out) + 1L]] <- expr[[3L]]
  }
  for (i in seq_along(expr)) {
    if (!identical(expr[[i]], quote(expr = ))) {
      el <- expr[[i]]
      if (is.call(el) || is.pairlist(el)) {
        out <- cond_collect_local_assigns(el, sym, out)
      }
    }
  }
  out
}

cond_collect_char_literals <- function(expr, out = character()) {
  if (identical(expr, quote(expr = ))) {
    return(out)
  }
  if (is.character(expr)) {
    return(c(out, expr))
  }
  if (is.call(expr) || is.pairlist(expr)) {
    if (is.call(expr) && identical(expr[[1L]], quote(`if`))) {
      for (idx in seq(3L, length(expr))) {
        if (!identical(expr[[idx]], quote(expr = ))) {
          out <- cond_collect_char_literals(expr[[idx]], out)
        }
      }
      return(out)
    }
    head_nm <- if (is.call(expr)) cond_call_head_name(expr) else NA_character_
    if (
      !is.na(head_nm) &&
        head_nm %in% c("class", "inherits", "option_error_class", "paste0", "paste")
    ) {
      return(out)
    }
    for (i in seq_along(expr)) {
      if (!identical(expr[[i]], quote(expr = ))) {
        out <- cond_collect_char_literals(expr[[i]], out)
      }
    }
  }
  out
}

cond_expr_has_prefix <- function(expr, prefix, fn_name, ctx, visited = character()) {
  if (is.null(expr) || identical(expr, quote(expr = ))) {
    return(FALSE)
  }
  if (is.character(expr)) {
    return(length(expr) > 0L && all(!is.na(expr) & startsWith(expr, prefix)))
  }
  if (is.call(expr)) {
    head_nm <- cond_call_head_name(expr)
    if (identical(head_nm, "(") && length(expr) == 2L) {
      return(cond_expr_has_prefix(expr[[2L]], prefix, fn_name, ctx, visited))
    }
    if (identical(head_nm, "{") && length(expr) >= 2L) {
      return(cond_expr_has_prefix(expr[[length(expr)]], prefix, fn_name, ctx, visited))
    }
    if (identical(head_nm, "if")) {
      if (length(expr) < 4L) {
        return(FALSE)
      }
      return(
        cond_expr_has_prefix(expr[[3L]], prefix, fn_name, ctx, visited) &&
          cond_expr_has_prefix(expr[[4L]], prefix, fn_name, ctx, visited)
      )
    }
    if (identical(head_nm, "paste0") || identical(head_nm, "paste")) {
      args <- as.list(expr)[-1L]
      nms <- names(args)
      pos <- if (is.null(nms)) seq_along(args) else which(!nzchar(nms))
      if (length(pos) == 0L) {
        return(FALSE)
      }
      return(cond_expr_has_prefix(args[[pos[1L]]], prefix, fn_name, ctx, visited))
    }
    if (identical(head_nm, "c")) {
      args <- as.list(expr)[-1L]
      if (length(args) == 0L) {
        return(FALSE)
      }
      lits <- character()
      for (a in args) {
        lits <- c(lits, cond_collect_char_literals(a))
      }
      if (any(is.na(lits) | !startsWith(lits, prefix))) {
        return(FALSE)
      }
      for (a in args) {
        if (cond_expr_has_prefix(a, prefix, fn_name, ctx, visited)) {
          return(TRUE)
        }
      }
      return(FALSE)
    }
    if (identical(head_nm, "option_error_class")) {
      if (!identical(prefix, "pknca_error_")) {
        return(FALSE)
      }
      args <- as.list(expr)[-1L]
      if ("subclass" %in% names(args) && is.character(args[["subclass"]])) {
        sub_val <- args[["subclass"]]
        if (any(is.na(sub_val) | !startsWith(sub_val, "pknca_error_"))) {
          return(FALSE)
        }
      }
      return(TRUE)
    }
    return(FALSE)
  }
  if (is.symbol(expr)) {
    sym <- as.character(expr)
    fn_def <- ctx$fn_defs[[fn_name]]
    if (is.null(fn_def)) {
      return(FALSE)
    }
    body_expr <- fn_def[[3L]]
    assigns <- cond_collect_local_assigns(body_expr, sym)
    if (length(assigns) > 0L) {
      for (rhs in assigns) {
        if (!cond_expr_has_prefix(rhs, prefix, fn_name, ctx, visited)) {
          return(FALSE)
        }
      }
      return(TRUE)
    }
    formals_pl <- fn_def[[2L]]
    formal_names <- names(formals_pl)
    if (sym %in% formal_names) {
      visit_key <- paste(fn_name, sym, prefix, sep = "::")
      if (visit_key %in% visited) {
        return(TRUE)
      }
      visited <- c(visited, visit_key)
      has_default <- !identical(formals_pl[[sym]], quote(expr = ))
      default_ok <- if (has_default) {
        cond_expr_has_prefix(formals_pl[[sym]], prefix, fn_name, ctx, visited)
      } else {
        FALSE
      }
      if (has_default && !default_ok) {
        return(FALSE)
      }
      callers <- ctx$calls_by_fn[[fn_name]]
      if (length(callers) == 0L) {
        return(default_ok)
      }
      stub_fn <- eval(call("function", formals_pl, quote(NULL)), envir = baseenv())
      for (cr in callers) {
        matched <- tryCatch(
          match.call(stub_fn, cr$call, expand.dots = FALSE),
          error = cond_return_null
        )
        if (is.null(matched)) {
          return(FALSE)
        }
        if (sym %in% names(matched)) {
          if (!cond_expr_has_prefix(matched[[sym]], prefix, cr$fn, ctx, visited)) {
            return(FALSE)
          }
        } else if (!default_ok) {
          return(FALSE)
        }
      }
      return(TRUE)
    }
    return(FALSE)
  }
  FALSE
}

cond_match_rlang_class <- function(parsed_call, call_name) {
  target_fn <- switch(
    call_name,
    abort = rlang::abort,
    warn = rlang::warn,
    inform = rlang::inform
  )
  matched <- tryCatch(
    match.call(target_fn, parsed_call, expand.dots = FALSE),
    error = cond_return_null
  )
  if (is.null(matched) || !("class" %in% names(matched))) {
    return(list(present = FALSE, expr = NULL))
  }
  list(present = TRUE, expr = matched[["class"]])
}

cond_collect_units_dollar <- function(pd, rel, line_to_fn) {
  dollar_toks <- pd[pd$token == "'$'", , drop = FALSE]
  if (nrow(dollar_toks) == 0L) {
    return(list())
  }
  hits <- list()
  for (k in seq_len(nrow(dollar_toks))) {
    tok <- dollar_toks[k, ]
    outer_sibs <- pd[pd$parent == tok$parent, , drop = FALSE]
    outer_sibs <- outer_sibs[order(outer_sibs$line1, outer_sibs$col1), , drop = FALSE]
    if (nrow(outer_sibs) < 3L) {
      next
    }
    lhs_id <- outer_sibs$id[1L]
    rhs_txt <- outer_sibs$text[3L]
    inner_sibs <- pd[pd$parent == lhs_id, , drop = FALSE]
    inner_sibs <- inner_sibs[order(inner_sibs$line1, inner_sibs$col1), , drop = FALSE]
    is_units_dollar <-
      nrow(inner_sibs) == 3L &&
        identical(inner_sibs$token[2L], "'$'") &&
        inner_sibs$text[3L] %in% c("units", "\"units\"", "'units'")
    is_units_lbb <- FALSE
    if (!is_units_dollar && nrow(inner_sibs) >= 4L && identical(inner_sibs$token[2L], "LBB")) {
      sub_toks <- pd[pd$parent == inner_sibs$id[3L], , drop = FALSE]
      is_units_lbb <-
        nrow(sub_toks) == 1L &&
          identical(sub_toks$token[1L], "STR_CONST") &&
          sub_toks$text[1L] %in% c("\"units\"", "'units'")
    }
    if (is_units_dollar || is_units_lbb) {
      hits[[length(hits) + 1L]] <- data.frame(
        file = rel,
        fn = line_to_fn[tok$line1],
        line = tok$line1,
        member = rhs_txt,
        stringsAsFactors = FALSE
      )
    }
  }
  hits
}

cond_scan_dir <- function(
  r_dir,
  prefix = "R",
  reemitter_allowlist = CONDITION_REEMITTER_ALLOWLIST
) {
  reemitter_allowlist <- cond_validate_allowlist(reemitter_allowlist)
  r_files <- sort(
    list.files(r_dir, pattern = "\\.R$", full.names = TRUE),
    method = "radix"
  )
  rlang_calls <- list()
  bare_rows <- list()
  units_dollar_rows <- list()
  fn_defs <- list()
  calls_by_fn <- list()

  for (f in r_files) {
    rel <- if (nzchar(prefix)) paste(prefix, basename(f), sep = "/") else basename(f)
    lines <- readLines(f, warn = FALSE)
    exprs <- parse(f, keep.source = TRUE)
    if (length(exprs) == 0L) {
      next
    }
    pd <- utils::getParseData(exprs)
    srcrefs <- attr(exprs, "srcref")
    nocov <- cond_nocov_mask(pd, length(lines))

    line_to_fn <- rep("<top-level>", length(lines))
    for (i in seq_along(exprs)) {
      sr <- srcrefs[[i]]
      fn <- cond_top_level_name(exprs[[i]])
      line_to_fn[sr[1L]:sr[3L]] <- fn
      if (cond_is_function_def(exprs[[i]])) {
        fn_defs[[fn]] <- exprs[[i]][[3L]]
      }
      calls_by_fn <- cond_collect_calls_ast(exprs[[i]], fn, calls_by_fn)
    }

    units_dollar_rows <- c(
      units_dollar_rows,
      cond_collect_units_dollar(pd, rel, line_to_fn)
    )

    target_toks <- pd[
      pd$token == "SYMBOL_FUNCTION_CALL" &
        pd$text %in% c("abort", "warn", "inform", "stop", "warning"),
      ,
      drop = FALSE
    ]
    for (k in seq_len(nrow(target_toks))) {
      tok <- target_toks[k, ]
      pkg_info <- cond_call_package(pd, tok)
      if (!pkg_info$ok) {
        next
      }
      parent_row <- pd[pd$id == tok$parent, , drop = FALSE]
      gp_row <- pd[pd$id == parent_row$parent[1L], , drop = FALSE]
      l1 <- gp_row$line1[1L]
      l2 <- gp_row$line2[1L]
      c1 <- gp_row$col1[1L]
      c2 <- gp_row$col2[1L]
      fn <- line_to_fn[tok$line1]
      call_nm <- tok$text

      if (call_nm %in% c("stop", "warning")) {
        if (!(pkg_info$pkg %in% c("", "base"))) {
          next
        }
        is_nocov <- nocov[l1] || nocov[l2] || nocov[tok$line1]
        if (!is_nocov) {
          bare_rows[[length(bare_rows) + 1L]] <- data.frame(
            file = rel,
            fn = fn,
            line = tok$line1,
            call = call_nm,
            key = paste(rel, fn, call_nm, sep = "::"),
            stringsAsFactors = FALSE
          )
        }
      } else if (pkg_info$pkg %in% c("", "rlang")) {
        snippet <- cond_extract_snippet(lines, l1, c1, l2, c2)
        parsed_call <- parse(text = snippet)[[1L]]
        rlang_calls[[length(rlang_calls) + 1L]] <- list(
          file = rel,
          fn = fn,
          line = tok$line1,
          call = call_nm,
          pkg = pkg_info$pkg,
          key = paste(rel, fn, call_nm, sep = "::"),
          parsed_call = parsed_call
        )
      }
    }
  }

  ctx <- list(fn_defs = fn_defs, calls_by_fn = calls_by_fn)
  bad_rlang <- list()
  reemitter_rows <- list()

  for (rec in rlang_calls) {
    pref <- CONDITION_CLASS_PREFIXES[[rec$call]]
    cls_info <- cond_match_rlang_class(rec$parsed_call, rec$call)
    if (!cls_info$present) {
      bad_rlang[[length(bad_rlang) + 1L]] <- data.frame(
        file = rec$file,
        fn = rec$fn,
        line = rec$line,
        call = rec$call,
        reason = "missing class argument",
        stringsAsFactors = FALSE
      )
      next
    }
    ok <- cond_expr_has_prefix(cls_info$expr, pref, rec$fn, ctx)
    if (!ok) {
      if (rec$key %in% reemitter_allowlist$key) {
        reemitter_rows[[length(reemitter_rows) + 1L]] <- data.frame(
          file = rec$file,
          fn = rec$fn,
          line = rec$line,
          call = rec$call,
          key = rec$key,
          stringsAsFactors = FALSE
        )
      } else {
        bad_rlang[[length(bad_rlang) + 1L]] <- data.frame(
          file = rec$file,
          fn = rec$fn,
          line = rec$line,
          call = rec$call,
          reason = paste0(
            "class does not guarantee prefix '",
            pref,
            "': ",
            paste(deparse(cls_info$expr), collapse = " ")
          ),
          stringsAsFactors = FALSE
        )
      }
    }
  }

  empty_bad <- data.frame(
    file = character(0),
    fn = character(0),
    line = integer(0),
    call = character(0),
    reason = character(0),
    stringsAsFactors = FALSE
  )
  empty_sites <- data.frame(
    file = character(0),
    fn = character(0),
    line = integer(0),
    call = character(0),
    key = character(0),
    stringsAsFactors = FALSE
  )

  empty_units_dollar <- data.frame(
    file = character(0),
    fn = character(0),
    line = integer(0),
    member = character(0),
    stringsAsFactors = FALSE
  )

  list(
    n_rlang = length(rlang_calls),
    bad_rlang = if (length(bad_rlang) == 0L) empty_bad else do.call(rbind, bad_rlang),
    bare = if (length(bare_rows) == 0L) empty_sites else do.call(rbind, bare_rows),
    reemitters = if (length(reemitter_rows) == 0L) empty_sites else do.call(rbind, reemitter_rows),
    units_dollar = if (length(units_dollar_rows) == 0L) empty_units_dollar else do.call(rbind, units_dollar_rows)
  )
}

test_that("condition allow-lists are well formed", {
  bare_al <- cond_validate_allowlist(BARE_CONDITION_ALLOWLIST)
  expect_identical(bare_al, BARE_CONDITION_ALLOWLIST)
  reemit_al <- cond_validate_allowlist(CONDITION_REEMITTER_ALLOWLIST)
  expect_identical(reemit_al, CONDITION_REEMITTER_ALLOWLIST)
})

test_that("condition scanner handles degenerate dirs, comments, strings, # nocov, and method calls", {
  tmp_dir <- withr::local_tempdir()

  # Empty directory
  empty_sub <- file.path(tmp_dir, "empty_sub")
  dir.create(empty_sub)
  res_empty <- cond_scan_dir(empty_sub, reemitter_allowlist = cond_empty_allowlist())
  expect_identical(res_empty$n_rlang, 0L)
  expect_identical(nrow(res_empty$bad_rlang), 0L)
  expect_identical(nrow(res_empty$bare), 0L)
  expect_identical(nrow(res_empty$reemitters), 0L)
  expect_identical(nrow(res_empty$units_dollar), 0L)

  # Empty file, comments, strings, # nocov inline & block, method call, valid rlang calls
  clean_sub <- file.path(tmp_dir, "clean_sub")
  dir.create(clean_sub)
  writeLines(character(0), file.path(clean_sub, "empty.R"))
  writeLines(
    c(
      "  # stop('comment') warning('comment') rlang::abort('comment')",
      "  # o_conc$units$timeu",
      "clean_fn <- function(x, flag) {",
      "  txt <- \"stop('in string'); rlang::warn('in string'); x$units$timeu\"",
      "  u1 <- x$units[[\"timeu\"]]",
      "  u2 <- x$units",
      "  u3 <- units$PPTESTCD",
      "  x$stop('method call')",
      "  stop('inline nocov') # nocov",
      "  # nocov start",
      "  warning('block nocov')",
      "  # nocov end",
      "  rlang::abort('a', class = 'pknca_error_one')",
      "  rlang::warn('b', class = c('pknca_warning_sub', 'pknca_warning_base'))",
      "  rlang::inform('c', class = paste0('pknca_message_', flag))",
      "  cls <- if (flag) 'pknca_error_a' else 'pknca_error_b'",
      "  rlang::abort('d', class = cls)",
      "  helper_abort('pknca_error_forwarded')",
      "}",
      "helper_abort <- function(cls) {",
      "  rlang::abort('from helper', class = cls)",
      "}"
    ),
    file.path(clean_sub, "clean.R")
  )
  res_clean <- cond_scan_dir(clean_sub, reemitter_allowlist = cond_empty_allowlist())
  expect_identical(res_clean$n_rlang, 5L)
  expect_identical(nrow(res_clean$bad_rlang), 0L)
  expect_identical(nrow(res_clean$bare), 0L)
  expect_identical(nrow(res_clean$reemitters), 0L)
  expect_identical(nrow(res_clean$units_dollar), 0L)
})

test_that("condition scanner flags $units$<member> accesses that allow partial matching", {
  tmp_dir <- withr::local_tempdir()
  writeLines(
    c(
      "bad_units_fn <- function(x) {",
      "  a <- x$units$timeu",
      "  b <- fn(x)$units$concu",
      "  c <- x$conc$units$'amountu'",
      "  d <- x[['units']]$doseu",
      "  e <- x$units[['timeu']]",
      "}"
    ),
    file.path(tmp_dir, "units_bad.R")
  )
  res <- cond_scan_dir(tmp_dir, reemitter_allowlist = cond_empty_allowlist())
  expect_identical(nrow(res$units_dollar), 4L)
  expect_identical(res$units_dollar$fn, rep("bad_units_fn", 4L))
  expect_identical(res$units_dollar$line, c(2L, 3L, 4L, 5L))
  expect_identical(
    res$units_dollar$member,
    c("timeu", "concu", "'amountu'", "doseu")
  )
})

test_that("condition scanner flags missing classes, wrong prefixes, bad helper callers, and bare stop/warning", {
  tmp_dir <- withr::local_tempdir()
  writeLines(
    c(
      "bad_fn <- function(x) {",
      "  rlang::abort('no class')",
      "  rlang::warn('wrong prefix', class = 'pknca_error_not_warning')",
      "  rlang::inform('wrong prefix', class = 'other_message')",
      "  rlang::abort('missing else', class = if (x) 'pknca_error_a')",
      "  rlang::abort('mixed literal', class = c('pknca_error_a', 'typo'))",
      "  rlang::abort('null class', class = NULL)",
      "  fwd_abort('not_pknca')",
      "  stop('bare stop')",
      "  base::warning('base warning')",
      "  s <- '# nocov'; stop('fake nocov in string')",
      "}",
      "fwd_abort <- function(cls) {",
      "  rlang::abort('forwarded', class = cls)",
      "}"
    ),
    file.path(tmp_dir, "bad.R")
  )
  res_bad <- cond_scan_dir(tmp_dir, reemitter_allowlist = cond_empty_allowlist())
  expect_identical(res_bad$n_rlang, 7L)
  expect_identical(nrow(res_bad$bad_rlang), 7L)
  expect_identical(
    res_bad$bad_rlang$fn,
    c(rep("bad_fn", 6L), "fwd_abort")
  )
  expect_identical(nrow(res_bad$bare), 3L)
  expect_identical(res_bad$bare$call, c("stop", "warning", "stop"))
  expect_identical(nrow(res_bad$reemitters), 0L)
})

test_that("condition allow-list enforces exact site counts per key for bare calls and re-emitters", {
  tmp_dir <- withr::local_tempdir()
  writeLines(
    c(
      "dup_fn <- function(x) {",
      "  warning('first bare warning')",
      "  warning('second bare warning')",
      "  rlang::warn('first reemitter', class = x)",
      "  rlang::warn('second reemitter', class = x)",
      "}"
    ),
    file.path(tmp_dir, "dup.R")
  )
  bare_key <- "R/dup.R::dup_fn::warning"
  reemit_key <- "R/dup.R::dup_fn::warn"

  # Two bare calls in one function: count 1 fails as new, count 2 passes,
  # count 3 fails as stale, and an empty allow-list fails as new.
  reemit_one <- data.frame(
    key = reemit_key,
    count = 1L,
    reason = "single re-emitter allowed",
    stringsAsFactors = FALSE
  )
  scan <- cond_scan_dir(tmp_dir, prefix = "R", reemitter_allowlist = reemit_one)
  expect_identical(nrow(scan$bad_rlang), 0L)
  expect_identical(nrow(scan$bare), 2L)
  expect_identical(scan$bare$key, c(bare_key, bare_key))
  expect_identical(scan$bare$line, c(2L, 3L))
  expect_identical(nrow(scan$reemitters), 2L)
  expect_identical(scan$reemitters$key, c(reemit_key, reemit_key))
  expect_identical(scan$reemitters$line, c(4L, 5L))

  bare_one <- data.frame(
    key = bare_key,
    count = 1L,
    reason = "single bare warning allowed",
    stringsAsFactors = FALSE
  )
  diff_bare_more <- cond_diff_allowlist(scan$bare, bare_one)
  expect_identical(nrow(diff_bare_more$new), 1L)
  expect_identical(diff_bare_more$new$key, bare_key)
  expect_identical(diff_bare_more$new$expected, 1L)
  expect_identical(diff_bare_more$new$actual, 2L)
  expect_identical(diff_bare_more$new$lines, "2, 3")
  expect_identical(nrow(diff_bare_more$stale), 0L)

  bare_two <- data.frame(
    key = bare_key,
    count = 2L,
    reason = "two bare warnings allowed",
    stringsAsFactors = FALSE
  )
  diff_bare_exact <- cond_diff_allowlist(scan$bare, bare_two)
  expect_identical(nrow(diff_bare_exact$new), 0L)
  expect_identical(nrow(diff_bare_exact$stale), 0L)

  bare_three <- data.frame(
    key = bare_key,
    count = 3L,
    reason = "three bare warnings allowed",
    stringsAsFactors = FALSE
  )
  diff_bare_fewer <- cond_diff_allowlist(scan$bare, bare_three)
  expect_identical(nrow(diff_bare_fewer$new), 0L)
  expect_identical(nrow(diff_bare_fewer$stale), 1L)
  expect_identical(diff_bare_fewer$stale$key, bare_key)
  expect_identical(diff_bare_fewer$stale$expected, 3L)
  expect_identical(diff_bare_fewer$stale$actual, 2L)

  diff_bare_unlisted <- cond_diff_allowlist(scan$bare, cond_empty_allowlist())
  expect_identical(nrow(diff_bare_unlisted$new), 1L)
  expect_identical(diff_bare_unlisted$new$expected, 0L)
  expect_identical(diff_bare_unlisted$new$actual, 2L)
  expect_identical(nrow(diff_bare_unlisted$stale), 0L)

  # Same exact-count contract for re-emitters
  diff_reemit_more <- cond_diff_allowlist(scan$reemitters, reemit_one)
  expect_identical(nrow(diff_reemit_more$new), 1L)
  expect_identical(diff_reemit_more$new$key, reemit_key)
  expect_identical(diff_reemit_more$new$expected, 1L)
  expect_identical(diff_reemit_more$new$actual, 2L)
  expect_identical(diff_reemit_more$new$lines, "4, 5")
  expect_identical(nrow(diff_reemit_more$stale), 0L)

  reemit_two <- data.frame(
    key = reemit_key,
    count = 2L,
    reason = "two re-emitters allowed",
    stringsAsFactors = FALSE
  )
  diff_reemit_exact <- cond_diff_allowlist(scan$reemitters, reemit_two)
  expect_identical(nrow(diff_reemit_exact$new), 0L)
  expect_identical(nrow(diff_reemit_exact$stale), 0L)

  reemit_three <- data.frame(
    key = reemit_key,
    count = 3L,
    reason = "three re-emitters allowed",
    stringsAsFactors = FALSE
  )
  diff_reemit_fewer <- cond_diff_allowlist(scan$reemitters, reemit_three)
  expect_identical(nrow(diff_reemit_fewer$new), 0L)
  expect_identical(nrow(diff_reemit_fewer$stale), 1L)
  expect_identical(diff_reemit_fewer$stale$expected, 3L)
  expect_identical(diff_reemit_fewer$stale$actual, 2L)

  # Degenerate inputs: empty sites + empty allow-list, empty sites + entry,
  # single site + matching entry, formatting helpers
  empty_sites <- scan$bare[0L, , drop = FALSE]
  diff_both_empty <- cond_diff_allowlist(empty_sites, cond_empty_allowlist())
  expect_identical(nrow(diff_both_empty$new), 0L)
  expect_identical(nrow(diff_both_empty$stale), 0L)

  diff_removed <- cond_diff_allowlist(empty_sites, bare_one)
  expect_identical(nrow(diff_removed$new), 0L)
  expect_identical(nrow(diff_removed$stale), 1L)
  expect_identical(diff_removed$stale$expected, 1L)
  expect_identical(diff_removed$stale$actual, 0L)

  diff_single <- cond_diff_allowlist(scan$bare[1L, , drop = FALSE], bare_one)
  expect_identical(nrow(diff_single$new), 0L)
  expect_identical(nrow(diff_single$stale), 0L)

  expect_identical(cond_format_allowlist_new(diff_both_empty$new, "hdr"), "")
  expect_identical(cond_format_allowlist_stale(diff_both_empty$stale, "hdr"), "")
  expect_true(grepl("allow-list: 1, scanned: 2; line\\(s\\): 2, 3", cond_format_allowlist_new(diff_bare_more$new, "hdr")))
  expect_true(grepl("allow-list: 3, scanned: 2", cond_format_allowlist_stale(diff_bare_fewer$stale, "hdr")))

  # Validation errors for malformed allow-lists and site tables
  expect_error(
    cond_validate_allowlist(c("a" = "reason")),
    class = "pknca_error_test_cond_allowlist_format"
  )
  expect_error(
    cond_validate_allowlist(data.frame(key = NA_character_, count = 1L, reason = "r", stringsAsFactors = FALSE)),
    class = "pknca_error_test_cond_allowlist_format"
  )
  expect_error(
    cond_validate_allowlist(data.frame(key = bare_key, count = 0L, reason = "r", stringsAsFactors = FALSE)),
    class = "pknca_error_test_cond_allowlist_format"
  )
  expect_error(
    cond_validate_allowlist(data.frame(key = bare_key, count = 1.5, reason = "r", stringsAsFactors = FALSE)),
    class = "pknca_error_test_cond_allowlist_format"
  )
  expect_error(
    cond_validate_allowlist(data.frame(key = bare_key, count = NA_integer_, reason = "r", stringsAsFactors = FALSE)),
    class = "pknca_error_test_cond_allowlist_format"
  )
  expect_error(
    cond_validate_allowlist(data.frame(key = bare_key, count = 1L, reason = "   ", stringsAsFactors = FALSE)),
    class = "pknca_error_test_cond_allowlist_format"
  )
  expect_error(
    cond_validate_allowlist(
      data.frame(
        key = c(bare_key, bare_key),
        count = c(1L, 2L),
        reason = c("r1", "r2"),
        stringsAsFactors = FALSE
      )
    ),
    class = "pknca_error_test_cond_allowlist_duplicate"
  )
  bad_sites <- scan$bare[1L, , drop = FALSE]
  bad_sites$key <- NA_character_
  expect_error(
    cond_diff_allowlist(bad_sites, bare_one),
    class = "pknca_error_test_cond_sites_format"
  )
})

test_that("every rlang condition in R/ uses its pknca_* class prefix and bare stop/warning stay on the allow-list", {
  testthat::skip_on_cran()
  r_dir <- file.path(skip_if_no_package_source(), "R")

  # Verify option_error_class() itself always produces pknca_error_* classes
  opt_cls <- PKNCA:::option_error_class("debug")
  expect_true(all(startsWith(opt_cls, "pknca_error_")))
  expect_identical(
    opt_cls,
    c("pknca_error_invalid_option_debug", "pknca_error_invalid_option")
  )

  scan <- cond_scan_dir(r_dir = r_dir, prefix = "R")
  expect_gt(scan$n_rlang, 0L)

  expect_identical(
    nrow(scan$bad_rlang),
    0L,
    info = paste(
      sprintf(
        "  - %s:%d (%s) rlang::%s: %s",
        scan$bad_rlang$file,
        scan$bad_rlang$line,
        scan$bad_rlang$fn,
        scan$bad_rlang$call,
        scan$bad_rlang$reason
      ),
      collapse = "\n"
    )
  )

  reemitter_diff <- cond_diff_allowlist(
    sites = scan$reemitters,
    allowlist = CONDITION_REEMITTER_ALLOWLIST
  )
  expect_identical(
    nrow(reemitter_diff$new),
    0L,
    info = cond_format_allowlist_new(
      reemitter_diff$new,
      header = c(
        "New condition re-emitter call(s) above CONDITION_REEMITTER_ALLOWLIST count in R/.",
        "Pass an explicit pknca_* class or update CONDITION_REEMITTER_ALLOWLIST:"
      )
    )
  )
  expect_identical(
    nrow(reemitter_diff$stale),
    0L,
    info = cond_format_allowlist_stale(
      reemitter_diff$stale,
      header = "Lower or remove stale count(s) in CONDITION_REEMITTER_ALLOWLIST:"
    )
  )

  bare_diff <- cond_diff_allowlist(
    sites = scan$bare,
    allowlist = BARE_CONDITION_ALLOWLIST
  )
  expect_identical(
    nrow(bare_diff$new),
    0L,
    info = cond_format_allowlist_new(
      bare_diff$new,
      header = c(
        "New bare stop()/warning() outside # nocov found in R/.",
        "Use rlang::abort()/rlang::warn() with a pknca_error_*/pknca_warning_* class instead:"
      )
    )
  )
  expect_identical(
    nrow(bare_diff$stale),
    0L,
    info = cond_format_allowlist_stale(
      bare_diff$stale,
      header = "Lower or remove stale count(s) in BARE_CONDITION_ALLOWLIST:"
    )
  )

  expect_identical(
    nrow(scan$units_dollar),
    0L,
    info = paste(
      c(
        "Found `$units$<name>` access(es) in R/; use `$units[[...]]` to avoid partial matching (e.g. `$timeu` -> `timeu_pref`):",
        sprintf(
          "  - %s:%d (%s) $units$%s",
          scan$units_dollar$file,
          scan$units_dollar$line,
          scan$units_dollar$fn,
          scan$units_dollar$member
        )
      ),
      collapse = "\n"
    )
  )
})
