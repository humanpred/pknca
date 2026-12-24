# Gate tests guarding against joins that change the row count of result,
# dosing, or unit tables:
#   1. Behavioural checks on ambiguous join keys across CDISC route lookup,
#      sparse bootstrap with dosing, colliding conc/dose unit column names,
#      subject-stratified units tables, group-less normalize(), and update()
#      with deleted groups.
#   2. Structural check over R/ against tests/testthat/fixtures/join-sites.txt
#      so new raw join sites direct authors to pknca_join_keyed().

JOIN_SITE_EXEMPT_KEYS <- c(
  "R/join-helpers.R::pknca_join_keyed"
)

join_site_empty_scan <- function() {
  data.frame(
    file = character(0),
    fn = character(0),
    count = integer(0),
    matches = character(0),
    stringsAsFactors = FALSE
  )
}

join_site_top_level_name <- function(expr) {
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

# Unwrap a bare symbol or pkg::sym / pkg:::sym expression into list(pkg, name).
join_site_unwrap_ns <- function(expr) {
  if (is.symbol(expr)) {
    return(list(pkg = NULL, name = as.character(expr)))
  }
  if (
    is.call(expr) &&
      length(expr) == 3L &&
      is.symbol(expr[[1L]]) &&
      as.character(expr[[1L]]) %in% c("::", ":::")
  ) {
    pkg <-
      if (is.symbol(expr[[2L]]) || is.character(expr[[2L]])) {
        as.character(expr[[2L]])
      } else {
        NULL
      }
    nm <-
      if (is.symbol(expr[[3L]]) || is.character(expr[[3L]])) {
        as.character(expr[[3L]])
      } else {
        NULL
      }
    if (length(pkg) == 1L && length(nm) == 1L) {
      return(list(pkg = pkg, name = nm))
    }
  }
  NULL
}

join_site_match_name <- function(name) {
  if (!is.character(name) || length(name) != 1L || is.na(name)) {
    return(NULL)
  }
  if (name == "merge") {
    return("merge")
  }
  if (name == "crossing") {
    return("crossing")
  }
  if (name == "expand.grid") {
    return("expand.grid")
  }
  if (name == "expand_grid") {
    return("expand_grid")
  }
  if (grepl("^[A-Za-z.][A-Za-z0-9._]*_join$", name, perl = TRUE)) {
    return("*_join")
  }
  NULL
}

join_site_match_string <- function(text) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) {
    return(NULL)
  }
  unqualified <- sub("^[A-Za-z.][A-Za-z0-9._]*:::?", "", text, perl = TRUE)
  join_site_match_name(unqualified)
}

# TRUE when expr (unwrapping postfix indexing/extraction) is a names() call.
join_site_is_names_expr <- function(expr) {
  while (
    is.call(expr) &&
      length(expr) >= 2L &&
      is.symbol(expr[[1L]]) &&
      as.character(expr[[1L]]) %in% c("[", "[[", "$", "@")
  ) {
    if (identical(expr[[2L]], quote(expr = ))) {
      return(FALSE)
    }
    expr <- expr[[2L]]
  }
  if (!is.call(expr)) {
    return(FALSE)
  }
  info <- join_site_unwrap_ns(expr[[1L]])
  !is.null(info) &&
    info$name == "names" &&
    (is.null(info$pkg) || info$pkg == "base")
}

# Walk an R expression AST, recording direct join calls, intersect(names(...)),
# join symbols used as values (excluding locally bound variables), extracted
# join fields/slots ($/@), and string constants whose whole value is a join name.
join_site_walk_expr <- function(expr, local_vars = character(0)) {
  if (is.null(expr)) {
    return(list(hits = character(0), local_vars = local_vars))
  }
  if (is.character(expr) && length(expr) == 1L) {
    lbl <- join_site_match_string(expr)
    if (!is.null(lbl)) {
      return(list(hits = paste0("\"", lbl, "\""), local_vars = local_vars))
    }
    return(list(hits = character(0), local_vars = local_vars))
  }
  if (is.symbol(expr)) {
    nm <- as.character(expr)
    if (!(nm %in% local_vars)) {
      lbl <- join_site_match_name(nm)
      if (!is.null(lbl)) {
        return(list(hits = lbl, local_vars = local_vars))
      }
    }
    return(list(hits = character(0), local_vars = local_vars))
  }
  if (!is.call(expr)) {
    return(list(hits = character(0), local_vars = local_vars))
  }

  head <- expr[[1L]]
  head_sym <- if (is.symbol(head)) as.character(head) else NULL

  # Namespaced join symbol in value position (e.g. dplyr::left_join)
  if (!is.null(head_sym) && head_sym %in% c("::", ":::")) {
    info <- join_site_unwrap_ns(expr)
    if (!is.null(info)) {
      lbl <- join_site_match_name(info$name)
      if (!is.null(lbl)) {
        return(list(hits = lbl, local_vars = local_vars))
      }
    }
    return(list(hits = character(0), local_vars = local_vars))
  }

  # Grouping and block expressions: propagate local bindings sequentially
  if (!is.null(head_sym) && head_sym %in% c("{", "(")) {
    hits <- character(0)
    cur_locals <- local_vars
    for (k in seq_along(expr)[-1L]) {
      if (!identical(expr[[k]], quote(expr = ))) {
        res_k <- join_site_walk_expr(expr[[k]], local_vars = cur_locals)
        hits <- c(hits, res_k$hits)
        cur_locals <- res_k$local_vars
      }
    }
    return(list(hits = hits, local_vars = cur_locals))
  }

  # Field or slot extraction: inspect target object and quoted slot/field name
  if (!is.null(head_sym) && head_sym %in% c("$", "@")) {
    hits <- character(0)
    if (length(expr) >= 2L && !identical(expr[[2L]], quote(expr = ))) {
      res_obj <- join_site_walk_expr(expr[[2L]], local_vars = local_vars)
      hits <- c(hits, res_obj$hits)
    }
    if (length(expr) >= 3L && !identical(expr[[3L]], quote(expr = ))) {
      res_slot <- join_site_walk_expr(expr[[3L]], local_vars = character(0))
      hits <- c(hits, res_slot$hits)
    }
    return(list(hits = hits, local_vars = local_vars))
  }

  # Function definition: walk default values and body with formal names bound
  if (!is.null(head_sym) && head_sym == "function" && length(expr) >= 3L) {
    formals_pl <- expr[[2L]]
    formal_names <-
      if (is.null(names(formals_pl))) character(0) else names(formals_pl)
    hits <- character(0)
    if (length(formals_pl) > 0L) {
      for (k in seq_along(formals_pl)) {
        if (!identical(formals_pl[[k]], quote(expr = ))) {
          other_formals <- setdiff(formal_names, formal_names[k])
          res_d <- join_site_walk_expr(
            formals_pl[[k]],
            local_vars = union(local_vars, other_formals)
          )
          hits <- c(hits, res_d$hits)
        }
      }
    }
    if (!identical(expr[[3L]], quote(expr = ))) {
      res_b <- join_site_walk_expr(
        expr[[3L]],
        local_vars = union(local_vars, formal_names)
      )
      hits <- c(hits, res_b$hits)
    }
    return(list(hits = hits, local_vars = local_vars))
  }

  # Assignment: walk value first, then bind a simple target symbol locally
  if (
    !is.null(head_sym) &&
      head_sym %in% c("<-", "=", "<<-") &&
      length(expr) >= 3L
  ) {
    hits <- character(0)
    new_locals <- local_vars
    if (!identical(expr[[3L]], quote(expr = ))) {
      res_rhs <- join_site_walk_expr(expr[[3L]], local_vars = local_vars)
      hits <- c(hits, res_rhs$hits)
      new_locals <- res_rhs$local_vars
    }
    if (!identical(expr[[2L]], quote(expr = ))) {
      lhs <- expr[[2L]]
      if (is.symbol(lhs)) {
        new_locals <- union(new_locals, as.character(lhs))
      } else if (is.character(lhs) && length(lhs) == 1L) {
        new_locals <- union(new_locals, lhs)
      } else {
        res_lhs <- join_site_walk_expr(lhs, local_vars = new_locals)
        hits <- c(hits, res_lhs$hits)
      }
    }
    return(list(hits = hits, local_vars = new_locals))
  }

  # Branching: keep branches isolated and export only bindings made in both
  if (!is.null(head_sym) && head_sym == "if" && length(expr) >= 3L) {
    res_cond <-
      if (!identical(expr[[2L]], quote(expr = ))) {
        join_site_walk_expr(expr[[2L]], local_vars = local_vars)
      } else {
        list(hits = character(0), local_vars = local_vars)
      }
    res_then <-
      if (!identical(expr[[3L]], quote(expr = ))) {
        join_site_walk_expr(expr[[3L]], local_vars = res_cond$local_vars)
      } else {
        list(hits = character(0), local_vars = res_cond$local_vars)
      }
    hits <- c(res_cond$hits, res_then$hits)
    if (length(expr) >= 4L && !identical(expr[[4L]], quote(expr = ))) {
      res_else <- join_site_walk_expr(expr[[4L]], local_vars = res_cond$local_vars)
      hits <- c(hits, res_else$hits)
      out_locals <- intersect(res_then$local_vars, res_else$local_vars)
    } else {
      out_locals <- res_cond$local_vars
    }
    return(list(hits = hits, local_vars = out_locals))
  }

  # For loop: walk sequence, bind loop variable inside body, do not export loop bindings
  if (!is.null(head_sym) && head_sym == "for" && length(expr) >= 4L) {
    res_seq <-
      if (!identical(expr[[3L]], quote(expr = ))) {
        join_site_walk_expr(expr[[3L]], local_vars = local_vars)
      } else {
        list(hits = character(0), local_vars = local_vars)
      }
    loop_locals <-
      if (is.symbol(expr[[2L]])) {
        union(res_seq$local_vars, as.character(expr[[2L]]))
      } else {
        res_seq$local_vars
      }
    res_body <-
      if (!identical(expr[[4L]], quote(expr = ))) {
        join_site_walk_expr(expr[[4L]], local_vars = loop_locals)
      } else {
        list(hits = character(0), local_vars = loop_locals)
      }
    return(
      list(hits = c(res_seq$hits, res_body$hits), local_vars = res_seq$local_vars)
    )
  }

  # General call: inspect call head, then walk each argument independently
  hits <- character(0)
  head_info <- join_site_unwrap_ns(head)
  if (!is.null(head_info)) {
    lbl <- join_site_match_name(head_info$name)
    if (!is.null(lbl)) {
      hits <- c(hits, paste0(lbl, "("))
    } else if (
      head_info$name == "intersect" &&
        (is.null(head_info$pkg) || head_info$pkg == "base") &&
        length(expr) >= 2L &&
        !identical(expr[[2L]], quote(expr = )) &&
        join_site_is_names_expr(expr[[2L]])
    ) {
      hits <- c(hits, "intersect(names(")
    }
  } else if (!identical(head, quote(expr = ))) {
    res_head <- join_site_walk_expr(head, local_vars = local_vars)
    hits <- c(hits, res_head$hits)
  }

  for (k in seq_along(expr)[-1L]) {
    if (!identical(expr[[k]], quote(expr = ))) {
      res_arg <- join_site_walk_expr(expr[[k]], local_vars = local_vars)
      hits <- c(hits, res_arg$hits)
    }
  }
  list(hits = hits, local_vars = local_vars)
}

join_site_scan_file <- function(path, rel_path = basename(path)) {
  empty <- join_site_empty_scan()
  exprs <- parse(path, keep.source = TRUE)
  if (length(exprs) == 0L) {
    return(empty)
  }

  found_matches <- list()
  found_counts <- integer(0)
  for (i in seq_along(exprs)) {
    fn <- join_site_top_level_name(exprs[[i]])
    if (paste(rel_path, fn, sep = "::") %in% JOIN_SITE_EXEMPT_KEYS) {
      next
    }
    hits <- join_site_walk_expr(exprs[[i]])$hits
    total <- length(hits)
    if (total > 0L) {
      found_matches[[fn]] <- unique(c(found_matches[[fn]], hits))
      prev <- if (fn %in% names(found_counts)) found_counts[[fn]] else 0L
      found_counts[[fn]] <- prev + total
    }
  }
  if (length(found_matches) == 0L) {
    return(empty)
  }
  fns <- sort(names(found_matches), method = "radix")
  matches <- vapply(
    found_matches[fns],
    FUN = paste,
    FUN.VALUE = character(1),
    collapse = ", "
  )
  data.frame(
    file = rep(rel_path, length(fns)),
    fn = fns,
    count = unname(found_counts[fns]),
    matches = unname(matches),
    stringsAsFactors = FALSE
  )
}

join_site_scan_dir <- function(r_dir, prefix = "R") {
  r_files <- sort(
    list.files(r_dir, pattern = "\\.R$", full.names = TRUE),
    method = "radix"
  )
  if (length(r_files) == 0L) {
    return(join_site_empty_scan())
  }
  parts <- vector("list", length(r_files))
  for (i in seq_along(r_files)) {
    rel <- if (nzchar(prefix)) {
      paste(prefix, basename(r_files[i]), sep = "/")
    } else {
      basename(r_files[i])
    }
    parts[[i]] <- join_site_scan_file(path = r_files[i], rel_path = rel)
  }
  out <- do.call(rbind, parts)
  rownames(out) <- NULL
  out
}

join_site_read_allowlist <- function(path) {
  lines <- readLines(path, warn = FALSE)
  keep <- nzchar(trimws(lines)) & !grepl("^\\s*#", lines)
  data_lines <- lines[keep]
  if (length(data_lines) == 0L) {
    return(data.frame(
      file = character(0),
      fn = character(0),
      count = integer(0),
      reason = character(0),
      stringsAsFactors = FALSE
    ))
  }
  parts <- strsplit(data_lines, split = "\t", fixed = TRUE)
  n_fields <- lengths(parts)
  if (any(n_fields != 4L)) {
    bad <- which(n_fields != 4L)
    rlang::abort(
      sprintf(
        "Malformed allow-list row(s) in %s (expected 4 tab-separated columns): %s",
        path,
        paste(bad, collapse = ", ")
      ),
      class = "pknca_error_test_join_allowlist_format"
    )
  }
  file_col <- trimws(vapply(parts, FUN = "[[", FUN.VALUE = character(1), 1L))
  fn_col <- trimws(vapply(parts, FUN = "[[", FUN.VALUE = character(1), 2L))
  count_raw <- trimws(vapply(parts, FUN = "[[", FUN.VALUE = character(1), 3L))
  reason_col <- trimws(vapply(parts, FUN = "[[", FUN.VALUE = character(1), 4L))
  if (any(!nzchar(file_col) | !nzchar(fn_col) | !nzchar(count_raw) | !nzchar(reason_col))) {
    rlang::abort(
      sprintf("Empty field(s) in join allow-list %s.", path),
      class = "pknca_error_test_join_allowlist_format"
    )
  }
  count_col <- suppressWarnings(as.integer(count_raw))
  bad_count <- !grepl("^[1-9][0-9]*$", count_raw) | is.na(count_col) | count_col < 1L
  if (any(bad_count)) {
    rlang::abort(
      sprintf(
        "Invalid site count in join allow-list %s on row(s): %s (expected a positive integer).",
        path,
        paste(which(bad_count), collapse = ", ")
      ),
      class = "pknca_error_test_join_allowlist_format"
    )
  }
  out <- data.frame(
    file = file_col,
    fn = fn_col,
    count = count_col,
    reason = reason_col,
    stringsAsFactors = FALSE
  )
  keys <- join_site_key(out)
  if (anyDuplicated(keys) > 0L) {
    dups <- unique(keys[duplicated(keys)])
    rlang::abort(
      sprintf(
        "Duplicate entries in join allow-list %s: %s",
        path,
        paste(dups, collapse = ", ")
      ),
      class = "pknca_error_test_join_allowlist_duplicate"
    )
  }
  out
}

join_site_key <- function(df) {
  paste(df$file, df$fn, sep = "::")
}

join_site_unlisted_message <- function(unlisted_df) {
  if (nrow(unlisted_df) == 0L) {
    return("")
  }
  items <- sprintf(
    "  - %s :: %s (count: %d) [%s]",
    unlisted_df$file,
    unlisted_df$fn,
    unlisted_df$count,
    unlisted_df$matches
  )
  paste(
    c(
      "New raw join site(s) found in R/ that are not on tests/testthat/fixtures/join-sites.txt.",
      "Use pknca_join_keyed() instead so join keys are validated and row counts cannot multiply.",
      "If a non-keyed operation is required, add a justified entry to tests/testthat/fixtures/join-sites.txt:",
      items
    ),
    collapse = "\n"
  )
}

join_site_count_mismatches <- function(scanned, allowlist) {
  empty <- data.frame(
    file = character(0),
    fn = character(0),
    expected_count = integer(0),
    actual_count = integer(0),
    matches = character(0),
    stringsAsFactors = FALSE
  )
  scan_keys <- join_site_key(scanned)
  allow_keys <- join_site_key(allowlist)
  shared <- intersect(scan_keys, allow_keys)
  if (length(shared) == 0L) {
    return(empty)
  }
  s_idx <- match(shared, scan_keys)
  a_idx <- match(shared, allow_keys)
  diff_mask <- scanned$count[s_idx] != allowlist$count[a_idx]
  if (!any(diff_mask)) {
    return(empty)
  }
  s_bad <- s_idx[diff_mask]
  a_bad <- a_idx[diff_mask]
  data.frame(
    file = scanned$file[s_bad],
    fn = scanned$fn[s_bad],
    expected_count = allowlist$count[a_bad],
    actual_count = scanned$count[s_bad],
    matches = scanned$matches[s_bad],
    stringsAsFactors = FALSE
  )
}

join_site_count_mismatch_message <- function(mismatch_df) {
  if (nrow(mismatch_df) == 0L) {
    return("")
  }
  items <- sprintf(
    "  - %s :: %s (allow-list: %d, scanned: %d) [%s]",
    mismatch_df$file,
    mismatch_df$fn,
    mismatch_df$expected_count,
    mismatch_df$actual_count,
    mismatch_df$matches
  )
  has_added <- any(mismatch_df$actual_count > mismatch_df$expected_count)
  has_stale <- any(mismatch_df$actual_count < mismatch_df$expected_count)
  guidance <- c(
    "Raw join site count(s) in R/ do not match tests/testthat/fixtures/join-sites.txt.",
    if (has_added) {
      paste(
        "For added site(s), use pknca_join_keyed() instead, or update the",
        "count and reason in tests/testthat/fixtures/join-sites.txt."
      )
    },
    if (has_stale) {
      paste(
        "For removed site(s), lower the stale count in",
        "tests/testthat/fixtures/join-sites.txt."
      )
    },
    items
  )
  paste(guidance, collapse = "\n")
}

join_site_scan_snippet <- function(code_lines, rel_path = "R/snippet.R") {
  tmp_f <- tempfile(fileext = ".R")
  on.exit(unlink(tmp_f), add = TRUE)
  writeLines(code_lines, tmp_f)
  join_site_scan_file(tmp_f, rel_path = rel_path)
}

join_site_count_unique_subjects <- function(df) {
  length(unique(df$subject))
}

# --- Layer 1: Behavioural tests on ambiguous join keys -----------------------

test_that("CDISC route lookup and translation preserve exact row counts when a subject has two routes", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  d_conc <- data.frame(
    Subject = rep(1:2, each = 6L),
    time = rep(c(0, 1, 2, 24, 25, 26), 2L),
    conc = c(0.1, 5.1, 3.1, 0.1, 6.1, 2.1, 0.1, 4.1, 2.1, 0.1, 3.1, 1.1)
  )
  # Subject 1 receives IV at t = 0 and EV at t = 24; Subject 2 receives EV at t = 0
  d_dose <- data.frame(
    Subject = c(1L, 1L, 2L),
    time = c(0, 24, 0),
    dose = c(100, 100, 100),
    route = c("intravascular", "extravascular", "extravascular")
  )
  ivl <- data.frame(
    start = c(0, 24),
    end = c(24, 48),
    cmax = TRUE,
    auclast = TRUE,
    cl.last = TRUE
  )
  # 2 subjects x 2 intervals x 3 parameters = 12 result rows
  expected_nrow <- 2L * 2L * 3L

  res <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | Subject),
      PKNCAdose(d_dose, dose ~ time | Subject, route = "route"),
      intervals = ivl
    )
  )
  res_df <- as.data.frame(res)
  routes <- PKNCA:::pknca_cdisc_get_route(res_df, res)
  cdisc_df <- as.data.frame(res, out_format = "cdisc")

  expect_identical(nrow(res_df), expected_nrow)
  expect_identical(length(routes), expected_nrow)
  expect_identical(nrow(cdisc_df), expected_nrow)

  # Each interval resolves its own governing route without bleeding into Subject 2
  cl_mask <- res_df$PPTESTCD == "cl.last"
  cl_routes <- routes[cl_mask]
  cl_cdisc <- cdisc_df$PPTESTCD[cdisc_df$pknca_parameter == "cl.last"]
  cl_keys <- paste(res_df$Subject[cl_mask], res_df$start[cl_mask], sep = ":")
  names(cl_routes) <- cl_keys
  names(cl_cdisc) <- paste(
    cdisc_df$Subject[cdisc_df$pknca_parameter == "cl.last"],
    cdisc_df$start[cdisc_df$pknca_parameter == "cl.last"],
    sep = ":"
  )
  expect_identical(
    cl_routes[c("1:0", "1:24", "2:0", "2:24")],
    c(
      "1:0" = "intravascular",
      "1:24" = "extravascular",
      "2:0" = "extravascular",
      "2:24" = "extravascular"
    )
  )
  expect_identical(
    cl_cdisc[c("1:0", "1:24", "2:0", "2:24")],
    c("1:0" = "CLLST", "1:24" = "CLFLST", "2:0" = "CLFLST", "2:24" = "CLFLST")
  )

  # Excluded IV dose at the same time as an included EV dose does not multiply rows
  d_dose_excl <- data.frame(
    Subject = c(1L, 1L, 1L, 2L),
    time = c(0, 24, 24, 0),
    dose = c(100, 100, 100, 100),
    route = c("intravascular", "intravascular", "extravascular", "extravascular"),
    exclude = c(NA_character_, "not administered", NA_character_, NA_character_)
  )
  res_excl <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | Subject),
      PKNCAdose(d_dose_excl, dose ~ time | Subject, route = "route", exclude = "exclude"),
      intervals = ivl
    )
  )
  res_excl_df <- as.data.frame(res_excl)
  expect_identical(nrow(res_excl_df), expected_nrow)
  expect_identical(length(PKNCA:::pknca_cdisc_get_route(res_excl_df, res_excl)), expected_nrow)
  expect_identical(nrow(as.data.frame(res_excl, out_format = "cdisc")), expected_nrow)
})

test_that("sparse bootstrap with a dose preserves exact replicate and animal counts without cross-multiplication", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  n_animals <- 18L
  n_boot <- 3L
  n_replicates <- n_boot + 1L
  d_sparse <- data.frame(
    id = seq_len(n_animals),
    time = rep(c(0, 1, 2, 4, 8, 24), each = 3L),
    conc = c(0, 0, 0, 5, 6, 4, 8, 7, 9, 6, 5, 7, 3, 2.5, 3.5, 0.6, 0.4, 0.5)
  )
  d_dose <- data.frame(id = seq_len(n_animals), dose = 100, time = 0)
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular")
  b_conc <- sparse_bootstrap(o_conc, n_boot = n_boot, seed = 1L)

  # auclast (+ auclast_se, auclast_df), cmax, cl.last => 5 rows per replicate
  ivl <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE, cl.last = TRUE)
  n_params <- 5L
  expected_nrow <- n_replicates * n_params

  dat <- PKNCAdata(b_conc, o_dose, intervals = ivl)
  fj <- PKNCA:::full_join_PKNCAdata(dat)
  expect_identical(nrow(fj), n_replicates)
  expect_identical(
    vapply(fj$data_sparse_conc, FUN = join_site_count_unique_subjects, FUN.VALUE = integer(1)),
    rep(n_animals, n_replicates)
  )

  res <- without_sparse_auc_method_note(pk.nca(dat))
  res_df <- as.data.frame(res)
  expect_identical(nrow(res_df), expected_nrow)
  rep_counts <- as.integer(table(res_df$bootstrap))
  expect_identical(rep_counts, rep(n_params, n_replicates))
  expect_identical(as.integer(as.data.frame(summary(res))$N), n_animals)

  # Same design with units on both conc and dose
  o_conc_u <- PKNCAconc(
    d_sparse, conc ~ time | id,
    sparse = TRUE, concu = "ng/mL", timeu = "hr"
  )
  o_dose_u <- PKNCAdose(
    d_dose, dose ~ time | id,
    route = "intravascular", doseu = "mg"
  )
  b_conc_u <- sparse_bootstrap(o_conc_u, n_boot = n_boot, seed = 1L)
  dat_u <- PKNCAdata(b_conc_u, o_dose_u, intervals = ivl)
  res_u <- without_sparse_auc_method_note(pk.nca(dat_u))
  res_u_df <- as.data.frame(res_u)
  expect_identical(nrow(res_u_df), expected_nrow)
  expect_identical(as.integer(table(res_u_df$bootstrap)), rep(n_params, n_replicates))
  expect_identical(as.integer(as.data.frame(summary(res_u))$N), n_animals)

  # Two-treatment sparse bootstrap with dose and units:
  # 2 treatments x 3 replicates (original + 2 boots) x 5 parameters = 30 rows
  d_sp2 <- rbind(
    data.frame(
      trt = "A", id = 1:6, time = rep(c(0, 1, 4), each = 2L),
      conc = c(0, 0, 10, 12, 4, 5), concu = "ng/mL", timeu = "hr"
    ),
    data.frame(
      trt = "B", id = 7:12, time = rep(c(0, 1, 4), each = 2L),
      conc = c(0, 0, 20, 22, 8, 9), concu = "ng/mL", timeu = "hr"
    )
  )
  d_dose2 <- data.frame(
    trt = rep(c("A", "B"), each = 6L),
    id = 1:12,
    time = 0,
    dose = 100,
    doseu = "mg"
  )
  b2 <- sparse_bootstrap(
    PKNCAconc(d_sp2, conc ~ time | trt + id, sparse = TRUE, concu = "concu", timeu = "timeu"),
    n_boot = 2L,
    seed = 1L
  )
  od2 <- PKNCAdose(d_dose2, dose ~ time | trt + id, doseu = "doseu", route = "intravascular")
  dat2 <- PKNCAdata(
    b2, od2,
    intervals = data.frame(start = 0, end = 4, auclast = TRUE, cmax = TRUE, cl.last = TRUE)
  )
  res2 <- without_sparse_auc_method_note(pk.nca(dat2))
  res2_df <- as.data.frame(res2)
  expect_identical(nrow(res2_df), 2L * 3L * 5L)
  expect_identical(as.integer(table(res2_df$trt, res2_df$bootstrap)), rep(5L, 6L))
  expect_identical(as.integer(as.data.frame(summary(res2))$N), c(6L, 6L))
})

test_that("colliding conc and dose unit column names preserve exact units table and result row counts", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  d_conc_collide <- data.frame(
    subject = rep(1:2, each = 5L),
    time = rep(0:4, 2L),
    conc = rep(c(0, 10, 6, 3, 1), 2L),
    UNIT = "ng/mL"
  )
  d_dose_collide <- data.frame(subject = 1:2, time = 0, dose = 100, UNIT = "mg")
  ivl <- data.frame(start = 0, end = 4, cmax = TRUE, auclast = TRUE, cl.last = TRUE)

  o_collide <- PKNCAdata(
    PKNCAconc(d_conc_collide, conc ~ time | subject, concu = "UNIT", timeu = "hr"),
    PKNCAdose(d_dose_collide, dose ~ time | subject, doseu = "UNIT"),
    intervals = ivl
  )

  d_conc_clean <- d_conc_collide
  names(d_conc_clean)[names(d_conc_clean) == "UNIT"] <- "CONCU"
  d_dose_clean <- d_dose_collide
  names(d_dose_clean)[names(d_dose_clean) == "UNIT"] <- "DOSEU"
  o_clean <- PKNCAdata(
    PKNCAconc(d_conc_clean, conc ~ time | subject, concu = "CONCU", timeu = "hr"),
    PKNCAdose(d_dose_clean, dose ~ time | subject, doseu = "DOSEU"),
    intervals = ivl
  )

  u_collide <- pknca_units_table(o_collide)
  u_clean <- pknca_units_table(o_clean)
  expect_identical(nrow(u_collide), nrow(u_clean))
  expect_identical(u_collide, u_clean)
  expect_identical(u_collide$PPORRESU[u_collide$PPTESTCD == "totdose"], "mg")
  expect_identical(u_collide$PPORRESU[u_collide$PPTESTCD == "cmax"], "ng/mL")
  expect_identical(u_collide$PPORRESU[u_collide$PPTESTCD == "cl.last"], "mg/(hr*ng/mL)")

  # 2 subjects x 1 interval x 3 parameters = 6 rows
  res_collide <- as.data.frame(pk.nca(o_collide))
  expect_identical(nrow(res_collide), 2L * 3L)

  # Dose column named `timeu` collides with the default synthesized conc timeu column
  d_conc_notimeu <- d_conc_clean[, c("subject", "time", "conc")]
  d_dose_timeu <- data.frame(subject = 1:2, time = 0, dose = 100, timeu = "mg")
  o_timeu <- PKNCAdata(
    PKNCAconc(d_conc_notimeu, conc ~ time | subject, concu = "ng/mL", timeu = "hr"),
    PKNCAdose(d_dose_timeu, dose ~ time | subject, doseu = "timeu"),
    intervals = ivl
  )
  u_timeu <- pknca_units_table(o_timeu)
  expect_identical(nrow(u_timeu), nrow(u_clean))
  expect_identical(u_timeu$PPORRESU[u_timeu$PPTESTCD == "totdose"], "mg")
  expect_identical(nrow(as.data.frame(pk.nca(o_timeu))), 2L * 3L)
})

test_that("subject-stratified units tables preserve exact row counts across joins and conversions", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  d_conc <- data.frame(
    subject = rep(1:2, each = 5L),
    time = rep(0:4, 2L),
    conc = c(0, 10, 6, 3, 1, 0, 20, 12, 6, 2),
    concu = rep(c("ng/mL", "ug/mL"), each = 5L),
    timeu = "hr"
  )
  d_dose <- data.frame(
    subject = 1:2,
    time = 0,
    dose = c(100, 200),
    doseu = c("mg", "ug")
  )
  ivl <- data.frame(start = 0, end = 4, cmax = TRUE, auclast = TRUE, cl.last = TRUE)

  o_strata <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject, concu = "concu", timeu = "timeu"),
    PKNCAdose(d_dose, dose ~ time | subject, doseu = "doseu"),
    intervals = ivl
  )
  u_strata <- pknca_units_table(o_strata)
  u_single <- pknca_units_table(concu = "ng/mL", timeu = "hr", doseu = "mg")

  expect_true("subject" %in% names(u_strata))
  expect_true("subject_ref" %in% names(u_strata))
  # Non-reference rows: one complete unit table per subject
  expect_identical(nrow(u_strata[is.na(u_strata$subject_ref), , drop = FALSE]), 2L * nrow(u_single))

  # Joining units onto results without secondary parameters keeps 2 subjects x 3 params = 6 rows
  res_strata <- as.data.frame(pk.nca(o_strata))
  expect_identical(nrow(res_strata), 2L * 3L)
  expect_identical(
    res_strata$PPORRESU[res_strata$PPTESTCD == "cmax"],
    c("ng/mL", "ug/mL")
  )

  # Colliding UNIT column names combined with differing per-subject units
  d_conc_col <- d_conc
  names(d_conc_col)[names(d_conc_col) == "concu"] <- "UNIT"
  d_dose_col <- d_dose
  names(d_dose_col)[names(d_dose_col) == "doseu"] <- "UNIT"
  o_col_strata <- PKNCAdata(
    PKNCAconc(d_conc_col, conc ~ time | subject, concu = "UNIT", timeu = "timeu"),
    PKNCAdose(d_dose_col, dose ~ time | subject, doseu = "UNIT"),
    intervals = ivl
  )
  u_col_strata <- pknca_units_table(o_col_strata)
  expect_identical(nrow(u_col_strata), nrow(u_strata))
  expect_identical(u_col_strata, u_strata)
  expect_identical(nrow(as.data.frame(pk.nca(o_col_strata))), 2L * 3L)

  # Manual subject-stratified units table (both integer and character subject keys)
  u_single2 <- pknca_units_table(concu = "ug/mL", timeu = "hr", doseu = "ug")
  u_manual_int <- rbind(
    transform(u_single, subject = 1L),
    transform(u_single2, subject = 2L)
  )
  u_manual_chr <- transform(u_manual_int, subject = as.character(subject))
  o_base_conc <- PKNCAconc(d_conc[, c("subject", "time", "conc")], conc ~ time | subject)
  o_base_dose <- PKNCAdose(d_dose[, c("subject", "time", "dose")], dose ~ time | subject)
  expect_identical(
    nrow(as.data.frame(pk.nca(PKNCAdata(o_base_conc, o_base_dose, intervals = ivl, units = u_manual_int)))),
    2L * 3L
  )
  expect_identical(
    nrow(as.data.frame(pk.nca(PKNCAdata(o_base_conc, o_base_dose, intervals = ivl, units = u_manual_chr)))),
    2L * 3L
  )

  # Subject-stratified units with a secondary parameter (analyte parent/M1):
  # 2 subjects x (2 analytes x 2 primary params + 1 secondary param) = 10 rows
  d_sec <- rbind(
    data.frame(subject = 1L, analyte = "parent", time = 0:3, conc = c(0, 10, 6, 2), concu = "ng/mL", timeu = "hr"),
    data.frame(subject = 1L, analyte = "M1", time = 0:3, conc = c(0, 5, 3, 1), concu = "ng/mL", timeu = "hr"),
    data.frame(subject = 2L, analyte = "parent", time = 0:3, conc = c(0, 20, 12, 4), concu = "ug/mL", timeu = "hr"),
    data.frame(subject = 2L, analyte = "M1", time = 0:3, conc = c(0, 10, 6, 2), concu = "ug/mL", timeu = "hr")
  )
  d_sec_dose <- data.frame(subject = 1:2, time = 0, dose = 100, doseu = c("mg", "g"))
  iv_sec <- data.frame(
    analyte = c("parent", "M1"),
    interval_id = c("parent", "M1"),
    start = 0,
    end = 3,
    cmax = c(TRUE, TRUE),
    auclast = c(TRUE, TRUE),
    mr.auclast = c(FALSE, TRUE),
    mr.auclast_ref = c(NA_character_, "parent"),
    mr.auclast_ref_vary = c(NA_character_, "analyte")
  )
  o_sec <- PKNCAdata(
    PKNCAconc(d_sec, conc ~ time | subject / analyte, concu = "concu", timeu = "timeu"),
    PKNCAdose(d_sec_dose, dose ~ time | subject, doseu = "doseu"),
    intervals = iv_sec
  )
  res_sec <- as.data.frame(pk.nca(o_sec))
  expect_identical(nrow(res_sec), 2L * (2L * 2L + 1L))

  # Sparse data with differing per-subject dose units aborts rather than cross-joining
  d_sp <- data.frame(
    id = 1:6,
    time = rep(c(0, 1, 2), each = 2L),
    conc = c(0, 0, 10, 12, 5, 6),
    concu = "ng/mL",
    timeu = "hr"
  )
  d_sp_dose_mix <- data.frame(
    id = 1:6,
    time = 0,
    dose = 100,
    doseu = c("mg", "mg", "mg", "ug", "ug", "ug")
  )
  expect_error(
    PKNCAdata(
      PKNCAconc(d_sp, conc ~ time | id, sparse = TRUE, concu = "concu", timeu = "timeu"),
      PKNCAdose(d_sp_dose_mix, dose ~ time | id, doseu = "doseu"),
      intervals = data.frame(start = 0, end = 2, cmax = TRUE)
    ),
    class = "pknca_error_units_nonuniform_groups"
  )
})

test_that("normalize() with a group-less table preserves exact row counts and rejects ambiguous tables", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  d_conc <- data.frame(
    subject = rep(1:2, each = 5L),
    time = rep(0:4, 2L),
    conc = c(0, 10, 6, 3, 1, 0, 20, 12, 6, 2)
  )
  d_dose <- data.frame(subject = 1:2, time = 0, dose = 100)
  ivl <- data.frame(start = 0, end = 4, cmax = TRUE, auclast = TRUE, cl.last = TRUE)
  res <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | subject, concu = "ng/mL", timeu = "hr"),
      PKNCAdose(d_dose, dose ~ time | subject, doseu = "mg"),
      intervals = ivl
    )
  )
  res_df <- as.data.frame(res)
  # 2 subjects x 3 parameters = 6 original rows
  expect_identical(nrow(res_df), 6L)

  # 1-row group-less norm_table applied to 2 parameters across 2 subjects => 4 normalized rows
  nt_single <- data.frame(normalization = 70, unit = "kg")
  norm_df <- normalize(res_df, nt_single, parameters = c("cmax", "auclast"), suffix = ".wt")
  expect_identical(nrow(norm_df), 2L * 2L)

  norm_res <- normalize(res, nt_single, parameters = c("cmax", "auclast"), suffix = ".wt")
  expect_identical(nrow(as.data.frame(norm_res)), 6L + 4L)
  expect_identical(nrow(as.data.frame(norm_res, filter_requested = TRUE)), 6L + 4L)

  # Ungrouped concentration data with group-less normalization table and normalize_by_col()
  d_conc_u <- data.frame(time = c(0, 1, 2, 4), conc = c(0, 10, 6, 2), wt = 70)
  d_dose_u <- data.frame(time = 0, dose = 100)
  res_u <- pk.nca(
    PKNCAdata(
      PKNCAconc(d_conc_u, conc ~ time),
      PKNCAdose(d_dose_u, dose ~ time),
      intervals = data.frame(start = 0, end = 4, cmax = TRUE, auclast = TRUE)
    )
  )
  expect_identical(nrow(as.data.frame(res_u)), 2L)
  res_u_norm <- normalize(
    res_u,
    data.frame(normalization = 70),
    parameters = c("cmax", "auclast"),
    suffix = ".wt"
  )
  expect_identical(nrow(as.data.frame(res_u_norm)), 2L + 2L)
  expect_identical(nrow(as.data.frame(res_u_norm, filter_requested = TRUE)), 2L + 2L)

  res_u_col <- normalize_by_col(res_u, col = "wt", unit = NULL, parameters = "cmax", suffix = ".wt")
  expect_identical(nrow(as.data.frame(res_u_col)), 2L + 1L)

  # Multi-row group-less table aborts instead of cross-joining
  nt_multi <- data.frame(normalization = c(70, 80), unit = c("kg", "kg"))
  expect_error(
    normalize(res_df, nt_multi, parameters = "cmax", suffix = ".wt"),
    class = "pknca_error_norm_table_not_single_row"
  )

  # Misspelled group column aborts instead of silently cross-joining
  nt_bad_col <- data.frame(Subject = 1:2, normalization = c(70, 80), unit = c("kg", "kg"))
  expect_error(
    normalize(res_df, nt_bad_col, parameters = "cmax", suffix = ".wt"),
    class = "pknca_error_norm_table_unknown_groups"
  )
})

test_that("update() with deleted groups preserves exact row counts for remaining groups", {
  saved_opts <- PKNCA.options()
  withr::defer(do.call(PKNCA.options, saved_opts))
  PKNCA.options(default = TRUE)
  PKNCA.options(progress = FALSE)

  d_conc <- data.frame(
    Subject = rep(1:3, each = 5L),
    time = rep(c(0, 1, 2, 4, 8), 3L),
    conc = c(
      0, 10, 6, 3, 1,
      0, 12, 7, 3.5, 1.2,
      0, 8, 5, 2.5, 0.8
    )
  )
  d_dose <- data.frame(Subject = 1:3, time = 0, dose = 100)
  ivl <- data.frame(start = 0, end = 8, cmax = TRUE, auclast = TRUE)

  o0 <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = ivl
  )
  r0 <- pk.nca(o0)
  # 3 subjects x 2 parameters = 6 rows
  expect_identical(nrow(as.data.frame(r0)), 3L * 2L)

  # Delete Subject 3 only => 2 subjects x 2 parameters = 4 rows
  d_conc_del <- d_conc[d_conc$Subject != 3L, , drop = FALSE]
  d_dose_del <- d_dose[d_dose$Subject != 3L, , drop = FALSE]
  o_del <- PKNCAdata(
    PKNCAconc(d_conc_del, conc ~ time | Subject),
    PKNCAdose(d_dose_del, dose ~ time | Subject),
    intervals = ivl
  )
  r_del <- update(r0, data = o_del)
  df_del <- as.data.frame(r_del)
  expect_identical(nrow(df_del), 2L * 2L)
  expect_identical(sort(unique(df_del$Subject)), c(1L, 2L))

  # Delete Subject 3 and edit Subject 1 => 2 subjects x 2 parameters = 4 rows,
  # Subject 3 absent, Subject 1 recalculated, Subject 2 unchanged
  d_conc_del_edit <- d_conc_del
  d_conc_del_edit$conc[d_conc_del_edit$Subject == 1L & d_conc_del_edit$time == 1] <- 25
  o_del_edit <- PKNCAdata(
    PKNCAconc(d_conc_del_edit, conc ~ time | Subject),
    PKNCAdose(d_dose_del, dose ~ time | Subject),
    intervals = ivl
  )
  r_del_edit <- update(r0, data = o_del_edit)
  df_del_edit <- as.data.frame(r_del_edit)
  expect_identical(nrow(df_del_edit), 2L * 2L)
  expect_identical(sort(unique(df_del_edit$Subject)), c(1L, 2L))
  expect_equal(
    df_del_edit$PPORRES[df_del_edit$Subject == 1L & df_del_edit$PPTESTCD == "cmax"],
    25
  )
  expect_equal(
    df_del_edit$PPORRES[df_del_edit$Subject == 2L & df_del_edit$PPTESTCD == "cmax"],
    12
  )

  # Deleting all subjects aborts with pknca_error_no_results
  o_empty <- o0
  o_empty$conc$data <- o0$conc$data[0, , drop = FALSE]
  o_empty$dose$data <- o0$dose$data[0, , drop = FALSE]
  expect_error(
    update(r0, data = o_empty),
    class = "pknca_error_no_results"
  )
})

# --- Layer 2: Structural gate over R/ raw join sites -------------------------

test_that("join-site scanner handles degenerate files, comments, strings, multi-line calls, and line-independent matching", {
  tmp_dir <- withr::local_tempdir()

  # Empty file and comment/string/non-join file produce 0 matches
  empty_f <- file.path(tmp_dir, "empty.R")
  writeLines(character(0), empty_f)
  expect_identical(nrow(join_site_scan_file(empty_f, "R/empty.R")), 0L)

  clean_f <- file.path(tmp_dir, "clean.R")
  writeLines(
    c(
      "# merge(a, b) dplyr::cross_join(a, b) expand.grid(a, b) tidyr::expand_grid(a, b)",
      "#' @details tidyr::crossing(a, b) semi_join(a, b) anti_join(a, b) right_join(a, b) nest_join(a, b)",
      "safe_fn <- function(x, y) {",
      "  msg <- \"merge(x, y) dplyr::cross_join(x, y) expand.grid(x, y) expand_grid(x, y)\"",
      "  z <- my_merge(x, y)",
      "  w <- x$id",
      "  u <- x@slot",
      "  v <- x[[\"id\"]]",
      "  pknca_join_keyed(x, y, by = \"id\")",
      "}"
    ),
    clean_f
  )
  expect_identical(nrow(join_site_scan_file(clean_f, "R/clean.R")), 0L)

  # Empty directory returns 0 rows
  empty_dir <- file.path(tmp_dir, "empty_sub")
  dir.create(empty_dir)
  expect_identical(nrow(join_site_scan_dir(empty_dir)), 0L)

  # Detects raw join patterns (including multi-line calls, base::merge,
  # and top-level calls) by enclosing function with exact per-function counts
  raw_f <- file.path(tmp_dir, "raw.R")
  writeLines(
    c(
      "f_merge <- function(a, b) merge(a, b)",
      "f_base_merge <- function(a, b) base::merge(a, b)",
      "f_left <- function(a, b) dplyr::left_join(a, b, by = \"id\")",
      "f_inner <- function(a, b) dplyr::inner_join(a, b, by = \"id\")",
      "f_full <- function(a, b) dplyr::full_join(a, b, by = \"id\")",
      "f_cross <- function(a, b) tidyr::crossing(a, b)",
      "f_int <- function(a, b) {",
      "  intersect(",
      "    names(a),",
      "    names(b)",
      "  )",
      "}",
      "merge(x, y)"
    ),
    raw_f
  )
  scanned <- join_site_scan_file(raw_f, "R/raw.R")
  expect_identical(
    scanned$fn,
    c("<top-level>", "f_base_merge", "f_cross", "f_full", "f_inner", "f_int", "f_left", "f_merge")
  )
  expect_identical(scanned$count, rep(1L, 8L))
  expect_identical(
    scanned$matches,
    c(
      "merge(",
      "merge(",
      "crossing(",
      "*_join(",
      "*_join(",
      "intersect(names(",
      "*_join(",
      "merge("
    )
  )

  # Shifting line numbers inside the same function yields identical (file, fn, count) rows
  raw_shifted <- file.path(tmp_dir, "raw_shifted.R")
  writeLines(c("", "", "# padding", "", readLines(raw_f)), raw_shifted)
  scanned_shifted <- join_site_scan_file(raw_shifted, "R/raw.R")
  expect_identical(scanned_shifted, scanned)

  # Unlisted failure message names the site, count, and directs to pknca_join_keyed()
  msg <- join_site_unlisted_message(scanned[scanned$fn == "f_cross", , drop = FALSE])
  expect_true(grepl("R/raw.R :: f_cross", msg, fixed = TRUE))
  expect_true(grepl("count: 1", msg, fixed = TRUE))
  expect_true(grepl("crossing(", msg, fixed = TRUE))
  expect_true(grepl("pknca_join_keyed()", msg, fixed = TRUE))
  expect_identical(join_site_unlisted_message(scanned[0, , drop = FALSE]), "")

  # Allow-list reader validates column count, count integers, non-empty fields, and duplicates
  empty_allow <- file.path(tmp_dir, "empty_allow.txt")
  writeLines(c("# comment only", ""), empty_allow)
  empty_al <- join_site_read_allowlist(empty_allow)
  expect_identical(nrow(empty_al), 0L)
  expect_identical(names(empty_al), c("file", "fn", "count", "reason"))

  valid_allow <- file.path(tmp_dir, "valid_allow.txt")
  writeLines("R/a.R\tfn_a\t2\tTwo justified sites", valid_allow)
  parsed_al <- join_site_read_allowlist(valid_allow)
  expect_identical(parsed_al$file, "R/a.R")
  expect_identical(parsed_al$fn, "fn_a")
  expect_identical(parsed_al$count, 2L)
  expect_identical(parsed_al$reason, "Two justified sites")

  bad_cols <- file.path(tmp_dir, "bad_cols.txt")
  writeLines("R/a.R\tfn_only_three_cols\treason", bad_cols)
  expect_error(
    join_site_read_allowlist(bad_cols),
    class = "pknca_error_test_join_allowlist_format"
  )

  bad_empty <- file.path(tmp_dir, "bad_empty.txt")
  writeLines("R/a.R\tfn\t1\t   ", bad_empty)
  expect_error(
    join_site_read_allowlist(bad_empty),
    class = "pknca_error_test_join_allowlist_format"
  )

  bad_counts <- c("0", "-1", "1.5", "two", "01")
  for (bc in bad_counts) {
    bad_cnt_f <- file.path(tmp_dir, paste0("bad_cnt_", bc, ".txt"))
    writeLines(sprintf("R/a.R\tfn\t%s\treason", bc), bad_cnt_f)
    expect_error(
      join_site_read_allowlist(bad_cnt_f),
      class = "pknca_error_test_join_allowlist_format"
    )
  }

  bad_dup <- file.path(tmp_dir, "bad_dup.txt")
  writeLines(
    c("R/a.R\tfn\t1\treason one", "R/a.R\tfn\t2\treason two"),
    bad_dup
  )
  expect_error(
    join_site_read_allowlist(bad_dup),
    class = "pknca_error_test_join_allowlist_duplicate"
  )
})

test_that("join-site scanner matches each *_join, cross_join, expand.grid, expand_grid, and crossing pattern once", {
  cases <- list(
    list(code = "fn <- function(a, b) dplyr::cross_join(a, b)", match = "*_join("),
    list(code = "fn <- function(a, b) cross_join(a, b)", match = "*_join("),
    list(code = "fn <- function(a, b) dplyr::semi_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) semi_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) dplyr::anti_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) anti_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) dplyr::right_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) right_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) dplyr::nest_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) nest_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) left_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) inner_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) full_join(a, b, by = \"id\")", match = "*_join("),
    list(code = "fn <- function(a, b) otherpkg::custom_join(a, b)", match = "*_join("),
    list(code = "fn <- function(a, b) custom_join(a, b)", match = "*_join("),
    list(code = "fn <- function(a, b) expand.grid(a = a, b = b)", match = "expand.grid("),
    list(code = "fn <- function(a, b) base::expand.grid(a = a, b = b)", match = "expand.grid("),
    list(code = "fn <- function(a, b) tidyr::expand_grid(a = a, b = b)", match = "expand_grid("),
    list(code = "fn <- function(a, b) expand_grid(a = a, b = b)", match = "expand_grid("),
    list(code = "fn <- function(a, b) crossing(a = a, b = b)", match = "crossing("),
    list(code = "fn <- function(a, b) tidyr::crossing(a = a, b = b)", match = "crossing(")
  )
  for (case in cases) {
    res <- join_site_scan_snippet(case$code)
    expect_identical(nrow(res), 1L, info = case$code)
    expect_identical(res$fn, "fn", info = case$code)
    expect_identical(res$count, 1L, info = case$code)
    expect_identical(res$matches, case$match, info = case$code)
  }
})

test_that("join-site scanner matches join symbols used as values and join-name strings, ignoring non-join forms", {
  value_cases <- list(
    list(code = "fn <- function(xs) Reduce(merge, xs)", match = "merge"),
    list(code = "fn <- function(xs) Reduce(base::merge, xs)", match = "merge"),
    list(code = "fn <- function(xs) do.call(merge, xs)", match = "merge"),
    list(code = "fn <- function(xs) do.call(base::merge, xs)", match = "merge"),
    list(code = "fn <- function(xs) Reduce(dplyr::left_join, xs)", match = "*_join"),
    list(code = "fn <- function(xs) Reduce(left_join, xs)", match = "*_join"),
    list(code = "fn <- function(xs) purrr::reduce(xs, dplyr::left_join)", match = "*_join"),
    list(code = "fn <- function(x, y) join_unify_factor_keys(x, y, by = \"id\", join_fun = dplyr::inner_join)", match = "*_join"),
    list(code = "fn <- function(xs) Reduce(cross_join, xs)", match = "*_join"),
    list(code = "fn <- function(xs) Reduce(dplyr::cross_join, xs)", match = "*_join"),
    list(code = "fn <- function(xs) Reduce(otherpkg::custom_join, xs)", match = "*_join"),
    list(code = "fn <- function(xs) do.call(expand.grid, xs)", match = "expand.grid"),
    list(code = "fn <- function(xs) do.call(base::expand.grid, xs)", match = "expand.grid"),
    list(code = "fn <- function(xs) do.call(expand_grid, xs)", match = "expand_grid"),
    list(code = "fn <- function(xs) do.call(tidyr::expand_grid, xs)", match = "expand_grid"),
    list(code = "fn <- function(xs) do.call(crossing, xs)", match = "crossing"),
    list(code = "fn <- function(xs) do.call(tidyr::crossing, xs)", match = "crossing"),
    list(code = "fn <- function(x, join_fun = dplyr::full_join) join_fun(x, x)", match = "*_join"),
    list(code = "fn <- function(xs) { f <- dplyr::right_join; f(xs[[1]], xs[[2]]) }", match = "*_join"),
    list(code = "fn <- function(xs) do.call(\"merge\", xs)", match = "\"merge\""),
    list(code = "fn <- function(xs) do.call('merge', xs)", match = "\"merge\""),
    list(code = "fn <- function(xs) do.call(what = \"merge\", args = xs)", match = "\"merge\""),
    list(code = "fn <- function(xs) do.call(args = xs, what = \"base::merge\")", match = "\"merge\""),
    list(code = "fn <- function(xs) base::do.call(\"dplyr::left_join\", xs)", match = "\"*_join\""),
    list(code = "fn <- function(xs) do.call(\"cross_join\", xs)", match = "\"*_join\""),
    list(code = "fn <- function(xs) do.call(\"expand.grid\", xs)", match = "\"expand.grid\""),
    list(code = "fn <- function(xs) do.call(\"tidyr::expand_grid\", xs)", match = "\"expand_grid\""),
    list(code = "fn <- function(xs) do.call(\"crossing\", xs)", match = "\"crossing\""),
    list(code = "fn <- function(xs) match.fun(\"merge\")(xs[[1]], xs[[2]])", match = "\"merge\""),
    list(code = "fn <- function(xs) base::match.fun(\"dplyr::inner_join\")(xs[[1]], xs[[2]])", match = "\"*_join\""),
    list(code = "fn <- function(xs) match.fun(FUN = \"expand.grid\")", match = "\"expand.grid\""),
    list(code = "fn <- function(xs) match.fun(\"expand_grid\")", match = "\"expand_grid\""),
    list(code = "fn <- function(xs) match.fun(\"cross_join\")", match = "\"*_join\""),
    list(code = "fn <- function(xs) do.call(match.fun(\"merge\"), xs)", match = "\"merge\"")
  )
  for (case in value_cases) {
    res <- join_site_scan_snippet(case$code)
    expect_identical(nrow(res), 1L, info = case$code)
    expect_identical(res$fn, "fn", info = case$code)
    expect_identical(res$count, 1L, info = case$code)
    expect_identical(res$matches, case$match, info = case$code)
  }

  # Exact counts when a function combines multiple value/string/branching forms
  combined <- join_site_scan_snippet(
    c(
      "f_combo <- function(xs, ys, flag) {",
      "  a <- Reduce(merge, xs)",
      "  b <- do.call(\"left_join\", ys)",
      "  do.call(if (flag) \"merge\" else \"expand.grid\", list(a, b))",
      "}",
      "f_branch <- function(xs, cond) {",
      "  if (cond) { merge <- 1 } else { Reduce(merge, xs) }",
      "}"
    )
  )
  expect_identical(combined$fn, c("f_branch", "f_combo"))
  expect_identical(combined$count, c(1L, 4L))

  # Non-join strings, non-join slots/indices, named args, and locally bound
  # non-join variables produce 0 hits
  safe_cases <- c(
    "fn <- function(x) { msg <- \"please merge these tables\"; msg }",
    "fn <- function(x) do.call(\"my_merge\", list(x))",
    "fn <- function(x) match.fun(\"rbind\")",
    "fn <- function(x) list(merge = x, left_join = x, expand.grid = x)",
    "fn <- function(x) c(x$id, x@slot, x[[\"id\"]])",
    "fn <- function(x, merge = FALSE) if (merge) x else NULL",
    "fn <- function(x, y) { norm_join <- y[, \"id\", drop = FALSE]; pknca_join_keyed(x, norm_join, by = \"id\") }",
    "my_safe_join <- function(x, y) pknca_join_keyed(x, y, by = \"id\")"
  )
  for (code in safe_cases) {
    res <- join_site_scan_snippet(code)
    expect_identical(nrow(res), 0L, info = code)
  }
})

test_that("join-site scanner matches join-name string constants and string call heads everywhere", {
  string_cases <- list(
    list(code = "fn <- function(xs) Reduce(\"merge\", xs)", match = "\"merge\""),
    list(code = "fn <- function(xs, ys) Map(\"merge\", xs, ys)", match = "\"merge\""),
    list(code = "fn <- function(xs, y) lapply(xs, \"left_join\", y)", match = "\"*_join\""),
    list(code = "fn <- function() get(\"merge\")", match = "\"merge\""),
    list(code = "fn <- function(xs) rlang::exec(\"merge\", xs)", match = "\"merge\""),
    list(code = "fn <- function() utils::getFromNamespace(\"left_join\", \"dplyr\")", match = "\"*_join\""),
    list(code = "fn <- function(a, b) \"merge\"(a, b)", match = "merge("),
    list(code = "fn <- function(a, b) \"left_join\"(a, b)", match = "*_join("),
    list(code = "fn <- function(a, b) (\"merge\")(a, b)", match = "\"merge\""),
    list(code = "fn <- function(x) { msg <- \"merge\"; msg }", match = "\"merge\""),
    list(code = "fn <- function(x) do.call(my_fun, list(label = \"merge\"))", match = "\"merge\""),
    list(code = "fn <- function() \"cross_join\"", match = "\"*_join\""),
    list(code = "fn <- function() \"crossing\"", match = "\"crossing\""),
    list(code = "fn <- function() \"expand.grid\"", match = "\"expand.grid\""),
    list(code = "fn <- function() \"expand_grid\"", match = "\"expand_grid\""),
    list(code = "fn <- function() \"dplyr::left_join\"", match = "\"*_join\""),
    list(code = "fn <- function() \"base::merge\"", match = "\"merge\"")
  )
  for (case in string_cases) {
    res <- join_site_scan_snippet(case$code)
    expect_identical(nrow(res), 1L, info = case$code)
    expect_identical(res$fn, "fn", info = case$code)
    expect_identical(res$count, 1L, info = case$code)
    expect_identical(res$matches, case$match, info = case$code)
  }

  # Vector of six join-name strings yields exact count 6
  vec_res <- join_site_scan_snippet(
    "fn <- function() c(\"merge\", \"left_join\", \"cross_join\", \"crossing\", \"expand.grid\", \"expand_grid\")"
  )
  expect_identical(vec_res$count, 6L)

  # Degenerate inputs to join_site_walk_expr() produce 0 hits
  expect_identical(join_site_walk_expr(NULL)$hits, character(0))
  expect_identical(join_site_walk_expr(NA_character_)$hits, character(0))
  expect_identical(join_site_walk_expr("")$hits, character(0))
  expect_identical(join_site_walk_expr(quote(expr = ))$hits, character(0))
  expect_identical(join_site_walk_expr(call("{"))$hits, character(0))
})

test_that("join-site scanner matches join names extracted via $, @, and [[", {
  extraction_cases <- list(
    list(code = "fn <- function() asNamespace(\"dplyr\")$left_join", match = "*_join"),
    list(code = "fn <- function(a, b) asNamespace(\"dplyr\")$left_join(a, b)", match = "*_join"),
    list(code = "fn <- function(x) x[[\"left_join\"]]", match = "\"*_join\""),
    list(code = "fn <- function(x, a, b) x[[\"left_join\"]](a, b)", match = "\"*_join\""),
    list(code = "fn <- function(x) x@left_join", match = "*_join"),
    list(code = "fn <- function(x, y) x@right_join(y)", match = "*_join"),
    list(code = "fn <- function(x, y) x$merge(y)", match = "merge"),
    list(code = "fn <- function(x) x$\"merge\"", match = "\"merge\""),
    list(code = "fn <- function(x) x@\"left_join\"", match = "\"*_join\""),
    list(code = "fn <- function(x) x$cross_join", match = "*_join"),
    list(code = "fn <- function(x) x$crossing", match = "crossing"),
    list(code = "fn <- function(x) x$expand.grid", match = "expand.grid"),
    list(code = "fn <- function(x) x$expand_grid", match = "expand_grid"),
    list(code = "fn <- function(x) x[[\"merge\"]]", match = "\"merge\""),
    list(code = "fn <- function(x) x[[\"cross_join\"]]", match = "\"*_join\""),
    list(code = "fn <- function(x) x[[\"crossing\"]]", match = "\"crossing\""),
    list(code = "fn <- function(x) x[[\"expand.grid\"]]", match = "\"expand.grid\""),
    list(code = "fn <- function(x) x[[\"expand_grid\"]]", match = "\"expand_grid\"")
  )
  for (case in extraction_cases) {
    res <- join_site_scan_snippet(case$code)
    expect_identical(nrow(res), 1L, info = case$code)
    expect_identical(res$fn, "fn", info = case$code)
    expect_identical(res$count, 1L, info = case$code)
    expect_identical(res$matches, case$match, info = case$code)
  }

  # Multiple extractions in one expression yield exact count
  multi_ext <- join_site_scan_snippet(
    "fn <- function(x) c(x$merge, x@left_join, x$expand.grid, x$expand_grid, x$crossing)"
  )
  expect_identical(multi_ext$count, 5L)

  # Quoted slot/field names survive a same-named local variable
  local_shadow_ext <- join_site_scan_snippet(
    c(
      "f_dollar <- function() { left_join <- NULL; asNamespace(\"dplyr\")$left_join }",
      "f_at <- function(x) { merge <- NULL; x@merge }"
    )
  )
  expect_identical(local_shadow_ext$fn, c("f_at", "f_dollar"))
  expect_identical(local_shadow_ext$count, c(1L, 1L))

  # Top-level extracted call is scanned without error
  top_ext <- join_site_scan_snippet("asNamespace(\"dplyr\")$left_join(a, b)")
  expect_identical(top_ext$fn, "<top-level>")
  expect_identical(top_ext$count, 1L)
  expect_identical(top_ext$matches, "*_join")
})

test_that("join-site scanner scopes local bindings across if, switch, loops, call args, ->, and for", {
  # One-branch if binding must not hide a later use
  if_one <- join_site_scan_snippet(
    "fn <- function(x, xs) { if (x) merge <- NULL; Reduce(merge, xs) }"
  )
  expect_identical(if_one$count, 1L)
  expect_identical(if_one$matches, "merge")

  # Two-branch if exports only the intersection of both branches
  if_partial <- join_site_scan_snippet(
    c(
      "f_then_only <- function(x, xs) { if (x) merge <- NULL else y <- 1; Reduce(merge, xs) }",
      "f_else_only <- function(x, xs) { if (x) y <- 1 else merge <- NULL; Reduce(merge, xs) }",
      "f_both <- function(x, xs) { if (x) merge <- 1 else merge <- 2; Reduce(merge, xs) }"
    )
  )
  expect_identical(if_partial$fn, c("f_else_only", "f_then_only"))
  expect_identical(if_partial$count, c(1L, 1L))

  # switch, while, repeat, and call-argument bindings do not carry over
  scoped <- join_site_scan_snippet(
    c(
      "f_switch <- function(x, xs) { switch(x, a = { merge <- NULL; identity(merge) }, b = Reduce(merge, xs)); Reduce(merge, xs) }",
      "f_while <- function(cond, xs) { while (cond) { merge <- NULL; identity(merge) }; Reduce(merge, xs) }",
      "f_repeat <- function(xs) { repeat { merge <- NULL; identity(merge); break }; Reduce(merge, xs) }",
      "f_call_args <- function(xs) { list(merge <- NULL, Reduce(merge, xs)); Reduce(merge, xs) }",
      "f_call_block <- function(xs) { list({ merge <- NULL; identity(merge) }, Reduce(merge, xs)) }"
    )
  )
  expect_identical(
    scoped$fn,
    c("f_call_args", "f_call_block", "f_repeat", "f_switch", "f_while")
  )
  expect_identical(scoped$count, c(2L, 1L, 1L, 2L, 1L))

  # Right-assignment (->) parses as <- and follows the same binding and if-branch scoping
  right_assign <- join_site_scan_snippet(
    c(
      "f_bound <- function(xs) { NULL -> merge; Reduce(merge, xs) }",
      "f_rhs_first <- function(xs) { Reduce(merge, xs) -> merge; identity(merge) }",
      "f_if_leak <- function(x, xs) { if (x) NULL -> merge; Reduce(merge, xs) }"
    )
  )
  expect_identical(right_assign$fn, c("f_if_leak", "f_rhs_first"))
  expect_identical(right_assign$count, c(1L, 1L))

  # for loop variable binds inside the body, not in the sequence or after the loop
  for_bind <- join_site_scan_snippet(
    c(
      "f_in_body <- function(xs) { for (merge in xs) identity(merge) }",
      "f_in_seq <- function(xs) { for (merge in Reduce(merge, xs)) identity(merge) }",
      "f_after_var <- function(xs) { for (merge in xs) identity(merge); Reduce(merge, xs) }",
      "f_after_body <- function(xs) { for (i in xs) { merge <- i; identity(merge) }; Reduce(merge, xs) }"
    )
  )
  expect_identical(for_bind$fn, c("f_after_body", "f_after_var", "f_in_seq"))
  expect_identical(for_bind$count, c(1L, 1L, 1L))

  # Namespaced calls and values survive a same-named local variable
  ns_survive <- join_site_scan_snippet(
    c(
      "f_call_merge <- function(a, b) { merge <- NULL; base::merge(a, b) }",
      "f_call_join <- function(a, b) { left_join <- NULL; dplyr::left_join(a, b) }",
      "f_val_join <- function(xs) { left_join <- NULL; Reduce(dplyr::left_join, xs) }"
    )
  )
  expect_identical(ns_survive$fn, c("f_call_join", "f_call_merge", "f_val_join"))
  expect_identical(ns_survive$count, c(1L, 1L, 1L))
  expect_identical(ns_survive$matches, c("*_join(", "merge(", "*_join"))
})

test_that("join-site scanner counts direct calls to a local merge function to fail safe", {
  local_fn_calls <- join_site_scan_snippet(
    c(
      "f_local_merge <- function(a, b) { merge <- function(x, y) x; merge(a, b) }",
      "f_local_join <- function(a, b) { left_join <- function(x, y) x; left_join(a, b) }"
    )
  )
  expect_identical(local_fn_calls$fn, c("f_local_join", "f_local_merge"))
  expect_identical(local_fn_calls$count, c(1L, 1L))
  expect_identical(local_fn_calls$matches, c("*_join(", "merge("))
})

test_that("join-site scanner exempts pknca_join_keyed() only in R/join-helpers.R", {
  exempt_only <- join_site_scan_snippet(
    c(
      "pknca_join_keyed <- function(x, y, by, type = \"left\") {",
      "  join_fun <- if (type == \"left\") dplyr::left_join else dplyr::inner_join",
      "  join_fun(x, y, by = by)",
      "}"
    ),
    rel_path = "R/join-helpers.R"
  )
  expect_identical(nrow(exempt_only), 0L)

  # Other functions in R/join-helpers.R (including join_row_index and
  # join_with_rowid) are scanned if they make a raw join call
  mixed_helpers <- join_site_scan_snippet(
    c(
      "pknca_join_keyed <- function(x, y, by) dplyr::left_join(x, y, by = by)",
      "join_row_index <- function(x, y, by) dplyr::semi_join(x, y, by = by)",
      "join_with_rowid <- function(x, y, by) dplyr::inner_join(x, y, by = by)",
      "other_helper <- function(x, y, by) dplyr::right_join(x, y, by = by)"
    ),
    rel_path = "R/join-helpers.R"
  )
  expect_identical(
    mixed_helpers$fn,
    c("join_row_index", "join_with_rowid", "other_helper")
  )
  expect_identical(mixed_helpers$count, c(1L, 1L, 1L))

  # An unlisted join site is reported as unlisted against an allow-list
  allow_subset <- data.frame(
    file = "R/join-helpers.R",
    fn = "other_helper",
    count = 1L,
    reason = "test",
    stringsAsFactors = FALSE
  )
  unlisted <- mixed_helpers[
    !(join_site_key(mixed_helpers) %in% join_site_key(allow_subset)),
    ,
    drop = FALSE
  ]
  expect_identical(unlisted$fn, c("join_row_index", "join_with_rowid"))
  expect_true(grepl("R/join-helpers.R :: join_with_rowid", join_site_unlisted_message(unlisted), fixed = TRUE))

  # pknca_join_keyed outside R/join-helpers.R is not exempted
  other_file <- join_site_scan_snippet(
    "pknca_join_keyed <- function(x, y, by) dplyr::left_join(x, y, by = by)",
    rel_path = "R/other.R"
  )
  expect_identical(other_file$fn, "pknca_join_keyed")
  expect_identical(other_file$count, 1L)
})

test_that("join-site scanner counts multiple sites per function and detects added or removed sites", {
  multi <- join_site_scan_snippet(
    c(
      "f_two_same <- function(a, b, c) {",
      "  x <- dplyr::left_join(a, b, by = \"id\")",
      "  dplyr::left_join(x, c, by = \"id\")",
      "}",
      "f_nested_merge <- function(a, b, c) merge(merge(a, b), c)",
      "f_mixed <- function(a, b) {",
      "  cols <- intersect(names(a), names(b))",
      "  dplyr::cross_join(a, b)",
      "}",
      "left_join(a, b)",
      "right_join(a, b)"
    ),
    rel_path = "R/multi.R"
  )
  expect_identical(
    multi$fn,
    c("<top-level>", "f_mixed", "f_nested_merge", "f_two_same")
  )
  expect_identical(multi$count, c(2L, 2L, 2L, 2L))

  allow_exact <- data.frame(
    file = rep("R/multi.R", 4L),
    fn = c("<top-level>", "f_mixed", "f_nested_merge", "f_two_same"),
    count = c(2L, 2L, 2L, 2L),
    reason = rep("test", 4L),
    stringsAsFactors = FALSE
  )
  expect_identical(nrow(join_site_count_mismatches(multi, allow_exact)), 0L)
  expect_identical(
    join_site_count_mismatch_message(join_site_count_mismatches(multi, allow_exact)),
    ""
  )

  # Second join added to a listed function (allow-list says 1, scanned finds 2)
  allow_too_low <- allow_exact
  allow_too_low$count[allow_too_low$fn == "f_two_same"] <- 1L
  mm_added <- join_site_count_mismatches(multi, allow_too_low)
  expect_identical(mm_added$fn, "f_two_same")
  expect_identical(mm_added$expected_count, 1L)
  expect_identical(mm_added$actual_count, 2L)
  msg_added <- join_site_count_mismatch_message(mm_added)
  expect_true(grepl("allow-list: 1, scanned: 2", msg_added, fixed = TRUE))
  expect_true(grepl("pknca_join_keyed()", msg_added, fixed = TRUE))

  # Site removed from a listed function (allow-list says 3, scanned finds 2)
  allow_too_high <- allow_exact
  allow_too_high$count[allow_too_high$fn == "f_mixed"] <- 3L
  mm_stale <- join_site_count_mismatches(multi, allow_too_high)
  expect_identical(mm_stale$fn, "f_mixed")
  expect_identical(mm_stale$expected_count, 3L)
  expect_identical(mm_stale$actual_count, 2L)
  msg_stale <- join_site_count_mismatch_message(mm_stale)
  expect_true(grepl("allow-list: 3, scanned: 2", msg_stale, fixed = TRUE))
  expect_true(grepl("stale count", msg_stale, fixed = TRUE))
})

test_that("R/ has no unlisted raw join sites outside tests/testthat/fixtures/join-sites.txt", {
  testthat::skip_on_cran()
  r_dir <- testthat::test_path("..", "..", "R")
  testthat::skip_if_not(
    dir.exists(r_dir),
    "R/ source directory is absent from installed packages"
  )

  allowlist_path <- testthat::test_path("fixtures", "join-sites.txt")
  expect_true(file.exists(allowlist_path))

  allowlist <- join_site_read_allowlist(allowlist_path)
  scanned <- join_site_scan_dir(r_dir = r_dir, prefix = "R")

  allow_keys <- join_site_key(allowlist)
  scan_keys <- join_site_key(scanned)

  unlisted <- scanned[!(scan_keys %in% allow_keys), , drop = FALSE]
  expect_identical(
    nrow(unlisted),
    0L,
    info = join_site_unlisted_message(unlisted)
  )

  stale <- allowlist[!(allow_keys %in% scan_keys), , drop = FALSE]
  expect_identical(
    nrow(stale),
    0L,
    info = paste(
      c(
        "Remove stale entry/entries from tests/testthat/fixtures/join-sites.txt:",
        sprintf("  - %s :: %s", stale$file, stale$fn)
      ),
      collapse = "\n"
    )
  )

  mismatches <- join_site_count_mismatches(scanned = scanned, allowlist = allowlist)
  expect_identical(
    nrow(mismatches),
    0L,
    info = join_site_count_mismatch_message(mismatches)
  )
})
