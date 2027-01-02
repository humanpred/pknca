test_that("filter_changed_match_ids returns all row indices when no column overlap", {
  data <- data.frame(a = 1:3, b = letters[1:3])
  changed <- data.frame(x = 10:12)
  # nrow(changed) > 0, intersect(names(data), names(changed)) == character(0)
  # -> all row indices of data are returned
  expect_identical(PKNCA:::filter_changed_match_ids(data, changed), 1:3)
})

test_that("update.PKNCAresults", {
  d_conc <- generate.conc(2, 1, c(0, 2, 6, 12, 24))
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula=conc~time|treatment+ID)
  o_dose <- PKNCAdose(d_dose, formula=dose~time|treatment+ID)
  o_data <- PKNCAdata(
    o_conc,
    o_dose,
    intervals = data.frame(start = 0, end = Inf, half.life = TRUE, cl.last = TRUE)
  )
  o_result <- pk.nca(o_data)

  expect_message(
    update(o_result, o_data),
    regexp = "No changes detected in data"
  )
  o_data_changed <-
    PKNCAdata(
      o_conc, o_dose,
      intervals = data.frame(start = 0, end = Inf, half.life = TRUE, cl.last = TRUE),
      units = pknca_units_table(concu = "foo", doseu = "bar", timeu = "baz")
    )

  expect_warning(
    update(o_result, o_data_changed),
    regexp = "changes detected in data other than source concentration or dose data"
  )

  # Change concentration and dose ----
  d_conc_changed <- d_conc
  d_conc_changed$conc[2] <- 1
  d_dose_changed <- d_dose
  d_dose_changed$dose[2] <- 2
  o_conc_changed <- PKNCAconc(d_conc_changed, formula=conc~time|treatment+ID)
  o_dose_changed <- PKNCAdose(d_dose_changed, formula=dose~time|treatment+ID)

  intervals_test <- data.frame(start = 0, end = Inf, half.life = TRUE, cl.last = TRUE)
  o_data_chconc <- PKNCAdata(o_conc_changed, o_dose, intervals = intervals_test)
  o_data_chdose <- PKNCAdata(o_conc, o_dose_changed, intervals = intervals_test)

  o_conc_changed_reordered <- PKNCAconc(d_conc_changed[order(-d_conc_changed$ID), ], formula=conc~time|treatment+ID)
  o_data_chconc_reordered <- PKNCAdata(o_conc_changed_reordered, o_dose, intervals = intervals_test)

  o_nca_chconc_reordered <- pk.nca(o_data_chconc_reordered)
  result_reorder <- o_nca_chconc_reordered$result
  result_update <- update(o_result, o_data_chconc)$result
  expect_equal(
    result_update[order(result_update$treatment, result_update$ID, result_update$start, result_update$end, result_update$PPTESTCD), ],
    result_reorder[order(result_reorder$treatment, result_reorder$ID, result_reorder$start, result_reorder$end, result_reorder$PPTESTCD), ]
  )

  expect_no_warning(o_nca_chdose_update <- update(o_result, o_data_chdose))
  result_chdose_update <- o_nca_chdose_update$result
  result_chdose_full <- pk.nca(o_data_chdose)$result
  expect_equal(
    result_chdose_update[order(result_chdose_update$treatment, result_chdose_update$ID, result_chdose_update$start, result_chdose_update$end, result_chdose_update$PPTESTCD), ],
    result_chdose_full[order(result_chdose_full$treatment, result_chdose_full$ID, result_chdose_full$start, result_chdose_full$end, result_chdose_full$PPTESTCD), ]
  )
  orig_df <- as.data.frame(o_result)
  upd_df <- as.data.frame(o_nca_chdose_update)
  cl_id1_orig <- orig_df$PPORRES[orig_df$ID == 1 & orig_df$PPTESTCD == "cl.last"]
  cl_id1_upd <- upd_df$PPORRES[upd_df$ID == 1 & upd_df$PPTESTCD == "cl.last"]
  cl_id2_orig <- orig_df$PPORRES[orig_df$ID == 2 & orig_df$PPTESTCD == "cl.last"]
  cl_id2_upd <- upd_df$PPORRES[upd_df$ID == 2 & upd_df$PPTESTCD == "cl.last"]
  expect_identical(cl_id1_upd, cl_id1_orig)
  expect_equal(cl_id2_upd, cl_id2_orig * 2, tolerance = 1e-12)
})

test_that("update() keeps concentration data", {
  d_conc <- as.data.frame(datasets::Theoph)
  d_dose <- d_conc[d_conc$Time == 0,]
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_dose <- PKNCAdose(d_dose, Dose~Time|Subject)
  o_data <- PKNCAdata(o_conc, o_dose)
  o_nca <- pk.nca(o_data)

  d_conc_setzero <- as.data.frame(datasets::Theoph)
  d_conc_setzero$conc[d_conc$Time == 0] <- 0
  o_conc_update <- PKNCAconc(d_conc_setzero, conc~Time|Subject)
  o_data_update <- PKNCAdata(o_conc_update, o_dose)
  # Unchanged subjects are not recalculated, so they raise no
  # missing-concentration warning (issue 581)
  expect_no_warning(o_nca_update <- update(o_nca, o_data_update))
  expect_equal(
    o_nca_update$data$conc,
    o_conc_update
  )
})

# Sort results for row-order-insensitive comparison
sort_update_results <- function(d) {
  d <- as.data.frame(d)
  d$Subject <- as.character(d$Subject)
  d <- d[order(d$Subject, d$start, d$end, d$PPTESTCD), , drop = FALSE]
  rownames(d) <- NULL
  d
}

test_that("update() with ordered-factor groups recalculates only changed subjects without warnings (issue 581)", {
  # datasets::Theoph$Subject is an ordered factor
  d_conc <- as.data.frame(datasets::Theoph)
  d_dose <- d_conc[d_conc$Time == 0, ]
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_dose <- PKNCAdose(d_dose, Dose~Time|Subject)
  o_data <- PKNCAdata(o_conc, o_dose)
  o_nca <- pk.nca(o_data)

  d_conc_new <- as.data.frame(datasets::Theoph)
  idx_change <- which(d_conc_new$Subject == "1")[3]
  d_conc_new$conc[idx_change] <- d_conc_new$conc[idx_change] * 2
  o_conc_new <- PKNCAconc(d_conc_new, conc~Time|Subject)
  o_data_new <- PKNCAdata(o_conc_new, o_dose)

  # Ordered-factor groups join without error, and unchanged subjects do not
  # warn about missing concentration data
  expect_no_warning(o_nca_update <- update(o_nca, data = o_data_new))

  # The updated result equals a full recalculation on the modified data
  o_nca_full <- pk.nca(o_data_new)
  expect_identical(
    sort_update_results(as.data.frame(o_nca_update)),
    sort_update_results(as.data.frame(o_nca_full))
  )
  # Guard against the comparison above being vacuous
  expect_false(
    identical(
      sort_update_results(as.data.frame(o_nca)),
      sort_update_results(as.data.frame(o_nca_full))
    )
  )

  # The ordered factor keeps its class and levels in the returned results
  df_update <- as.data.frame(o_nca_update)
  expect_true(is.ordered(df_update$Subject))
  expect_identical(levels(df_update$Subject), levels(d_conc$Subject))

  # Unchanged subjects are byte-identical to the original results
  df_orig <- as.data.frame(o_nca)
  unchanged_update <- as.data.frame(df_update[df_update$Subject != "1", , drop = FALSE])
  unchanged_orig <- as.data.frame(df_orig[df_orig$Subject != "1", , drop = FALSE])
  rownames(unchanged_update) <- NULL
  rownames(unchanged_orig) <- NULL
  expect_identical(unchanged_update, unchanged_orig)
})

test_that("update() with character groups recalculates only changed subjects without warnings (issue 581)", {
  d_conc <- as.data.frame(datasets::Theoph)
  d_conc$Subject <- as.character(d_conc$Subject)
  d_dose <- d_conc[d_conc$Time == 0, ]
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_dose <- PKNCAdose(d_dose, Dose~Time|Subject)
  o_data <- PKNCAdata(o_conc, o_dose)
  o_nca <- pk.nca(o_data)

  d_conc_new <- d_conc
  idx_change <- which(d_conc_new$Subject == "1")[3]
  d_conc_new$conc[idx_change] <- d_conc_new$conc[idx_change] * 2
  o_conc_new <- PKNCAconc(d_conc_new, conc~Time|Subject)
  o_data_new <- PKNCAdata(o_conc_new, o_dose)

  expect_no_warning(o_nca_update <- update(o_nca, data = o_data_new))
  o_nca_full <- pk.nca(o_data_new)
  expect_identical(
    sort_update_results(as.data.frame(o_nca_update)),
    sort_update_results(as.data.frame(o_nca_full))
  )
})

test_that("update() joins ordered-factor groups by value when levels differ (issue 581)", {
  d_conc <- as.data.frame(datasets::Theoph)
  d_dose <- d_conc[d_conc$Time == 0, ]
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_dose <- PKNCAdose(d_dose, Dose~Time|Subject)
  manual_int <- data.frame(start = 0, end = 24, auclast = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = manual_int)
  o_nca <- pk.nca(o_data)

  # Same subjects, but the ordered factor is re-leveled to numeric order
  relevel_sorted <- function(d) {
    d$Subject <- factor(as.character(d$Subject), levels = as.character(1:12), ordered = TRUE)
    d
  }
  d_conc_new <- relevel_sorted(d_conc)
  idx_change <- which(d_conc_new$Subject == "1")[3]
  d_conc_new$conc[idx_change] <- d_conc_new$conc[idx_change] * 2
  d_dose_new <- relevel_sorted(d_dose)
  o_data_new <-
    PKNCAdata(
      PKNCAconc(d_conc_new, conc~Time|Subject),
      PKNCAdose(d_dose_new, Dose~Time|Subject),
      intervals = manual_int
    )

  # Ordered-factor levels differing between the two objects must not block
  # the join
  expect_no_warning(o_nca_update <- update(o_nca, data = o_data_new))
  o_nca_full <- pk.nca(o_data_new)
  expect_identical(
    sort_update_results(as.data.frame(o_nca_update)),
    sort_update_results(as.data.frame(o_nca_full))
  )
  # The results keep an ordered factor with a full set of levels
  df_update <- as.data.frame(o_nca_update)
  expect_true(is.ordered(df_update$Subject))
  expect_setequal(levels(df_update$Subject), levels(d_conc$Subject))
})

test_that("update() without changes in any group keeps the results as-is (issue 581)", {
  d_conc <- as.data.frame(datasets::Theoph)
  d_dose <- d_conc[d_conc$Time == 0, ]
  o_conc <- PKNCAconc(d_conc, conc~Time|Subject)
  o_dose <- PKNCAdose(d_dose, Dose~Time|Subject)
  manual_int <- data.frame(start = 0, end = 24, auclast = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = manual_int)
  o_nca <- pk.nca(o_data)

  # Reorder the subject blocks without changing any subject's data
  d_conc_new <- d_conc[order(as.integer(d_conc$Subject)), ]
  o_data_new <- PKNCAdata(PKNCAconc(d_conc_new, conc~Time|Subject), o_dose, intervals = manual_int)
  expect_message(
    o_nca_update <- update(o_nca, data = o_data_new),
    regexp = "No changes detected within any group; keeping existing results",
    fixed = TRUE,
    class = "pknca_message_update_no_changes"
  )
  expect_identical(o_nca_update$result, o_nca$result)
  expect_identical(o_nca_update$data$conc$data, o_data_new$conc$data)
})

test_that("update() works when the concentration data drop unused factor levels (nlme groupedData)", {
  # datasets::Theoph is an nlme groupedData whose `[` method drops unused
  # levels of the ordered factor Subject, so the changed subject's
  # concentrations have one level while the dose data have all twelve
  d_conc <- datasets::Theoph[, c("Subject", "Time", "conc")]
  d_dose <- as.data.frame(datasets::Theoph)[datasets::Theoph$Time == 0, c("Subject", "Time", "Dose")]
  o_dose <- PKNCAdose(d_dose, Dose~Time|Subject)
  manual_int <- data.frame(start = 0, end = Inf, auclast = TRUE, cmax = TRUE)
  o_nca <- pk.nca(PKNCAdata(PKNCAconc(d_conc, conc~Time|Subject), o_dose, intervals = manual_int))
  o_data_new <-
    PKNCAdata(
      PKNCAconc(subset(d_conc, !(Subject == "1" & Time > 20)), conc~Time|Subject),
      o_dose,
      intervals = manual_int
    )
  o_nca_update <- update(o_nca, data = o_data_new)
  o_nca_full <- pk.nca(o_data_new)
  expect_identical(
    sort_update_results(as.data.frame(o_nca_update)),
    sort_update_results(as.data.frame(o_nca_full))
  )
  df_update <- as.data.frame(o_nca_update)
  expect_true(is.ordered(df_update$Subject))
  expect_identical(levels(df_update$Subject), levels(datasets::Theoph$Subject))
  # Only subject 1 changed; its AUClast now ends at 12.12 hr instead of 24.37 hr
  expect_false(
    identical(
      df_update$PPORRES[df_update$Subject == "1" & df_update$PPTESTCD == "auclast"],
      as.data.frame(o_nca)$PPORRES[as.data.frame(o_nca)$Subject == "1" & as.data.frame(o_nca)$PPTESTCD == "auclast"]
    )
  )
})

test_that("unify_factor_join_keys gives factor keys one set of levels", {
  # One side's levels are a subset of the other's:  the larger set, in its order
  ret <-
    unify_factor_join_keys(
      x = data.frame(g = ordered("a", levels = "a")),
      y = data.frame(g = ordered(c("a", "b"), levels = c("b", "a"))),
      by = "g"
    )
  expect_identical(ret$x$g, ordered("a", levels = c("b", "a")))
  expect_identical(ret$y$g, ordered(c("a", "b"), levels = c("b", "a")))
  # Neither is a subset:  the union, levels of x first
  ret <-
    unify_factor_join_keys(
      x = data.frame(g = ordered("a", levels = c("c", "a"))),
      y = data.frame(g = ordered("b", levels = c("a", "b"))),
      by = "g"
    )
  expect_identical(ret$x$g, ordered("a", levels = c("c", "a", "b")))
  expect_identical(ret$y$g, ordered("b", levels = c("c", "a", "b")))
  # Ordered and unordered with the same levels take the class of x
  ret <-
    unify_factor_join_keys(
      x = data.frame(g = factor("a")),
      y = data.frame(g = ordered("a", levels = "a")),
      by = "g"
    )
  expect_identical(ret$y$g, factor("a"))
  # Columns that are not factors on both sides, or not in `by`, are unchanged
  x <- data.frame(g = ordered("a", levels = "a"), h = ordered("a", levels = "a"), i = 1L)
  y <- data.frame(g = "a", h = ordered("a", levels = c("a", "b")), i = 1)
  expect_identical(unify_factor_join_keys(x, y, by = c("g", "i")), list(x = x, y = y))
  # No key columns
  expect_identical(unify_factor_join_keys(x, y, by = character()), list(x = x, y = y))
  # The joins that error on differing ordered levels work
  expect_equal(
    join_unify_factor_keys(
      data.frame(g = ordered("a", levels = "a"), v = 1),
      data.frame(g = ordered(c("a", "b"), levels = c("a", "b")), w = 2:3),
      by = "g", join_fun = dplyr::full_join
    ),
    data.frame(g = ordered(c("a", "b"), levels = c("a", "b")), v = c(1, NA), w = 2:3)
  )
})

test_that("update() recalculates everything when a secondary parameter is requested", {
  # Subject 1's oral f.inf.obs reads the IV aucinf.obs of another group, so a
  # change to the oral concentrations alone cannot be recalculated on its own.
  t_short <- c(0, 1, 2, 4, 8)
  t_long <- c(0, 1, 2, 4, 8, 16, 32, 48)
  k <- log(2) / 10
  d_conc_f <-
    rbind(
      data.frame(subject = 1, treatment = "iv", time = t_short, conc = 100 * exp(-k * t_short)),
      data.frame(
        subject = 1, treatment = "oral", time = t_long,
        conc = c(0, 20, 25 * exp(-k * (t_long[-(1:2)] - 2)))
      ),
      data.frame(subject = 2, treatment = "iv", time = t_long, conc = 100 * exp(-k * t_long)),
      data.frame(
        subject = 2, treatment = "oral", time = t_long,
        conc = c(0, 30, 40 * exp(-k * (t_long[-(1:2)] - 2)))
      )
    )
  d_dose_f <-
    expand.grid(subject = 1:2, treatment = c("iv", "oral"), stringsAsFactors = FALSE)
  d_dose_f$time <- 0
  d_dose_f$dose <- 100
  d_dose_f$route <- ifelse(d_dose_f$treatment == "iv", "intravascular", "extravascular")

  intervals_f <-
    interval_add_secondary(
      data.frame(
        treatment = c("iv", "oral"),
        start = 0, end = Inf,
        half.life = TRUE, span.ratio = TRUE, aucinf.obs = TRUE, aucpext.inf.obs = TRUE
      ),
      param = "f.inf.obs",
      reference = data.frame(treatment = "iv")
    )
  o_data_f <-
    PKNCAdata(
      PKNCAconc(d_conc_f, conc ~ time | treatment + subject),
      PKNCAdose(d_dose_f, dose ~ time | treatment + subject, route = "route"),
      intervals = intervals_f
    )
  res <- suppressWarnings(pk.nca(o_data_f))
  d_conc_2 <- d_conc_f
  d_conc_2$conc[d_conc_2$subject == 1 & d_conc_2$treatment == "oral" & d_conc_2$time == 48] <- 1
  o_data_2 <-
    PKNCAdata(
      PKNCAconc(d_conc_2, conc ~ time | treatment + subject),
      PKNCAdose(d_dose_f, dose ~ time | treatment + subject, route = "route"),
      intervals = intervals_f
    )
  expect_message(
    res_update <- suppressWarnings(update(res, o_data_2)),
    class = "pknca_message_full_recalculation_secondary"
  )
  res_full <- suppressWarnings(pk.nca(o_data_2))
  expect_equal(as.data.frame(res_update), as.data.frame(res_full))
  expect_equal(res_update$secondary_links, res_full$secondary_links)
  f_before <- as.data.frame(res)
  f_after <- as.data.frame(res_update)
  f1_before <- f_before$PPORRES[f_before$PPTESTCD == "f.inf.obs" & f_before$subject == 1]
  f1_after <- f_after$PPORRES[f_after$PPTESTCD == "f.inf.obs" & f_after$subject == 1]
  expect_false(isTRUE(all.equal(f1_before, f1_after)))
  # The links of the recalculated results carry a later exclusion
  d_excl <- as.data.frame(exclude(res_update, FUN = exclude_nca_span.ratio()))
  expect_match(
    d_excl$exclude[d_excl$PPTESTCD == "f.inf.obs" & d_excl$subject == 1],
    "Reference aucinf.obs (treatment=iv, 0-Inf): span.ratio < 2",
    fixed = TRUE
  )
})

make_three_subject_conc <- function() {
  data.frame(
    Subject = rep(1:3, each = 4),
    time = rep(c(0, 1, 2, 4), 3),
    conc = c(
      0, 10, 6, 2,
      0, 12, 8, 4,
      0, 8, 4, 1
    )
  )
}

make_three_subject_dose <- function() {
  data.frame(Subject = 1:3, time = 0, dose = 100)
}

test_that("update() works on data without doses", {
  d_conc <- make_three_subject_conc()
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    intervals = intervals
  )
  o_res <- pk.nca(o_data)

  # Edit Subject 1 only; Subjects 2 and 3 are retained unchanged
  d_conc_edit <- d_conc
  d_conc_edit$conc[d_conc_edit$Subject == 1 & d_conc_edit$time == 1] <- 50
  o_data_edit <- PKNCAdata(
    PKNCAconc(d_conc_edit, conc ~ time | Subject),
    intervals = intervals
  )

  expect_no_warning(o_res_upd <- update(o_res, data = o_data_edit))
  df_orig <- as.data.frame(o_res)
  df_upd <- as.data.frame(o_res_upd)

  cmax_upd <- df_upd[df_upd$PPTESTCD == "cmax", ]
  cmax_upd <- cmax_upd[order(cmax_upd$Subject), ]
  expect_equal(cmax_upd$Subject, c(1L, 2L, 3L))
  expect_equal(cmax_upd$PPORRES, c(50, 12, 8))

  unchanged_orig <- as.data.frame(df_orig[df_orig$Subject %in% c(2, 3), , drop = FALSE])
  unchanged_upd <- as.data.frame(df_upd[df_upd$Subject %in% c(2, 3), , drop = FALSE])
  rownames(unchanged_orig) <- NULL
  rownames(unchanged_upd) <- NULL
  expect_identical(unchanged_upd, unchanged_orig)

  # Delete Subject 3 on no-dose data
  d_conc_del <- d_conc[d_conc$Subject != 3, , drop = FALSE]
  o_data_del <- PKNCAdata(
    PKNCAconc(d_conc_del, conc ~ time | Subject),
    intervals = intervals
  )
  expect_no_warning(o_res_del <- update(o_res, data = o_data_del))
  df_del <- as.data.frame(o_res_del)
  expect_equal(sort(unique(df_del$Subject)), c(1L, 2L))
  expect_equal(
    df_del$PPORRES[df_del$PPTESTCD == "cmax"][order(df_del$Subject[df_del$PPTESTCD == "cmax"])],
    c(10, 12)
  )

  # Adding a dose object triggers a full recalculation
  o_data_with_dose <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(make_three_subject_dose(), dose ~ time | Subject),
    intervals = intervals
  )
  expect_warning(
    update(o_res, data = o_data_with_dose),
    class = "pknca_warning_full_recalculation"
  )
})

test_that("update() drops deleted subjects when deleting only or deleting and editing", {
  d_conc <- make_three_subject_conc()
  d_dose <- make_three_subject_dose()
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = intervals
  )
  o_res <- pk.nca(o_data)
  df_orig <- as.data.frame(o_res)

  # Delete Subject 3 only
  o_data_del <- PKNCAdata(
    PKNCAconc(d_conc[d_conc$Subject != 3, , drop = FALSE], conc ~ time | Subject),
    PKNCAdose(d_dose[d_dose$Subject != 3, , drop = FALSE], dose ~ time | Subject),
    intervals = intervals
  )
  expect_no_warning(o_res_del <- update(o_res, data = o_data_del))
  df_del <- as.data.frame(o_res_del)
  expect_equal(sort(unique(df_del$Subject)), c(1L, 2L))
  expect_false(3L %in% df_del$Subject)
  kept_orig <- as.data.frame(df_orig[df_orig$Subject %in% c(1L, 2L), , drop = FALSE])
  kept_del <- as.data.frame(df_del)
  rownames(kept_orig) <- NULL
  rownames(kept_del) <- NULL
  expect_identical(kept_del, kept_orig)
  expect_identical(o_res_del$data$conc, o_data_del$conc)
  expect_identical(o_res_del$data$dose, o_data_del$dose)

  # Delete Subject 3 and edit Subject 1
  d_conc_edit <- d_conc[d_conc$Subject != 3, , drop = FALSE]
  d_conc_edit$conc[d_conc_edit$Subject == 1 & d_conc_edit$time == 1] <- 99
  o_data_del_edit <- PKNCAdata(
    PKNCAconc(d_conc_edit, conc ~ time | Subject),
    PKNCAdose(d_dose[d_dose$Subject != 3, , drop = FALSE], dose ~ time | Subject),
    intervals = intervals
  )
  expect_no_warning(o_res_del_edit <- update(o_res, data = o_data_del_edit))
  df_del_edit <- as.data.frame(o_res_del_edit)
  expect_equal(sort(unique(df_del_edit$Subject)), c(1L, 2L))
  expect_false(3L %in% df_del_edit$Subject)

  # Subject 1 recalculated with exact expected values (lin up/log down)
  s1_cmax <- df_del_edit$PPORRES[df_del_edit$Subject == 1L & df_del_edit$PPTESTCD == "cmax"]
  s1_auc <- df_del_edit$PPORRES[df_del_edit$Subject == 1L & df_del_edit$PPTESTCD == "auclast"]
  expect_equal(s1_cmax, 99)
  expected_s1_auc <- 49.5 + (99 - 6) / log(99 / 6) + 2 * (6 - 2) / log(6 / 2)
  expect_equal(s1_auc, expected_s1_auc, tolerance = 1e-10)

  # Subject 2 is identical to the old results
  s2_orig <- as.data.frame(df_orig[df_orig$Subject == 2L, , drop = FALSE])
  s2_upd <- as.data.frame(df_del_edit[df_del_edit$Subject == 2L, , drop = FALSE])
  rownames(s2_orig) <- NULL
  rownames(s2_upd) <- NULL
  expect_identical(s2_upd, s2_orig)
})

test_that("update() recalculates a subject whose dose row is deleted", {
  d_conc <- make_three_subject_conc()
  d_dose <- make_three_subject_dose()
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE, cl.last = TRUE)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = intervals
  )
  o_res <- pk.nca(o_data)

  o_data_del_dose <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose[d_dose$Subject != 3, , drop = FALSE], dose ~ time | Subject),
    intervals = intervals
  )
  expect_no_warning(o_res_upd <- update(o_res, data = o_data_del_dose))
  df_upd <- as.data.frame(o_res_upd)
  s3_cl <- df_upd$PPORRES[df_upd$Subject == 3L & df_upd$PPTESTCD == "cl.last"]
  expect_true(is.na(s3_cl))
  expect_equal(
    df_upd$PPORRES[df_upd$Subject == 3L & df_upd$PPTESTCD == "cmax"],
    8
  )
  df_orig <- as.data.frame(o_res)
  expect_identical(
    df_upd$PPORRES[df_upd$Subject == 1L & df_upd$PPTESTCD == "cl.last"],
    df_orig$PPORRES[df_orig$Subject == 1L & df_orig$PPTESTCD == "cl.last"]
  )
})

test_that("update() errors with pknca_error_no_results when all groups are deleted", {
  d_conc <- make_three_subject_conc()
  d_dose <- make_three_subject_dose()
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE, auclast = TRUE)

  # Grouped with dose
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = intervals
  )
  o_res <- pk.nca(o_data)
  o_data_empty <- o_data
  o_data_empty$conc$data <- o_data_empty$conc$data[0, , drop = FALSE]
  o_data_empty$dose$data <- o_data_empty$dose$data[0, , drop = FALSE]
  expect_error(
    update(o_res, data = o_data_empty),
    class = "pknca_error_no_results",
    regexp = "deletion"
  )

  # Grouped without dose
  o_data_nd <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    intervals = intervals
  )
  o_res_nd <- pk.nca(o_data_nd)
  o_data_nd_empty <- o_data_nd
  o_data_nd_empty$conc$data <- o_data_nd_empty$conc$data[0, , drop = FALSE]
  expect_error(
    update(o_res_nd, data = o_data_nd_empty),
    class = "pknca_error_no_results",
    regexp = "deletion"
  )

  # Ungrouped
  d_conc_u <- d_conc[d_conc$Subject == 1L, c("time", "conc"), drop = FALSE]
  o_data_u <- PKNCAdata(
    PKNCAconc(d_conc_u, conc ~ time),
    intervals = data.frame(start = 0, end = Inf, cmax = TRUE)
  )
  o_res_u <- pk.nca(o_data_u)
  o_data_u_empty <- o_data_u
  o_data_u_empty$conc$data <- o_data_u_empty$conc$data[0, , drop = FALSE]
  expect_error(
    update(o_res_u, data = o_data_u_empty),
    class = "pknca_error_no_results",
    regexp = "deletion"
  )
})

test_that("update() works on ungrouped data without deprecation warnings", {
  d_conc_u <- data.frame(time = c(0, 1, 2, 4), conc = c(0, 10, 6, 2))
  d_dose_u <- data.frame(time = 0, dose = 100)
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE)

  # Ungrouped with dose
  o_data_u <- PKNCAdata(
    PKNCAconc(d_conc_u, conc ~ time),
    PKNCAdose(d_dose_u, dose ~ time),
    intervals = intervals
  )
  o_res_u <- pk.nca(o_data_u)
  d_conc_u2 <- d_conc_u
  d_conc_u2$conc[2] <- 50
  o_data_u2 <- PKNCAdata(
    PKNCAconc(d_conc_u2, conc ~ time),
    PKNCAdose(d_dose_u, dose ~ time),
    intervals = intervals
  )
  expect_no_warning(o_res_u2 <- update(o_res_u, data = o_data_u2))
  expect_equal(as.data.frame(o_res_u2)$PPORRES, 50)

  # Ungrouped without dose
  o_data_und <- PKNCAdata(
    PKNCAconc(d_conc_u, conc ~ time),
    intervals = intervals
  )
  o_res_und <- pk.nca(o_data_und)
  o_data_und2 <- PKNCAdata(
    PKNCAconc(d_conc_u2, conc ~ time),
    intervals = intervals
  )
  expect_no_warning(o_res_und2 <- update(o_res_und, data = o_data_und2))
  expect_equal(as.data.frame(o_res_und2)$PPORRES, 50)

  # Single-point ungrouped profile
  o_data_pt <- PKNCAdata(
    PKNCAconc(data.frame(time = 0, conc = 5), conc ~ time),
    intervals = intervals
  )
  o_res_pt <- pk.nca(o_data_pt)
  o_data_pt2 <- PKNCAdata(
    PKNCAconc(data.frame(time = 0, conc = 9), conc ~ time),
    intervals = intervals
  )
  expect_no_warning(o_res_pt2 <- update(o_res_pt, data = o_data_pt2))
  expect_equal(as.data.frame(o_res_pt2)$PPORRES, 9)
})

test_that("filter_changed_match_ids handles NULL, empty, and NA keys", {
  d <- data.frame(Subject = c("1", "2", NA_character_), conc = c(10, 20, 30))
  expect_identical(
    PKNCA:::filter_changed_match_ids(d, NULL),
    integer(0)
  )
  expect_identical(
    PKNCA:::filter_changed_match_ids(d, data.frame(Subject = character(0))),
    integer(0)
  )
  expect_identical(
    PKNCA:::filter_changed_match_ids(
      d[0, , drop = FALSE],
      data.frame(Subject = "1")
    ),
    integer(0)
  )
  matched_na <- PKNCA:::filter_changed_match_ids(
    d,
    data.frame(Subject = NA_character_)
  )
  expect_identical(matched_na, 3L)
  expect_equal(d$conc[matched_na], 30)
})

sort_results_by_cols <- function(df, cols) {
  df <- as.data.frame(df)
  ord <- do.call(order, df[, cols, drop = FALSE])
  df <- df[ord, , drop = FALSE]
  rownames(df) <- NULL
  df
}

test_that("update() combines retained and recalculated rows when one group has an impute split", {
  d_conc <- data.frame(
    Subject = rep(1:2, each = 5),
    time = rep(c(-0.1, 0, 1, 2, 4), 2),
    conc = c(
      0, NA, 10, 6, 2,
      0, 0, 12, 8, 4
    )
  )
  d_dose <- data.frame(Subject = 1:2, time = 0, dose = 100)

  # Subject 1 has an interval split by imputation; Subject 2 has a single row
  # with no imputation.
  intervals_na <- data.frame(
    Subject = c(1L, 1L, 2L),
    start = 0,
    end = 4,
    impute = c("start_predose", NA_character_, NA_character_),
    auclast = c(TRUE, FALSE, TRUE),
    cmax = c(FALSE, TRUE, TRUE)
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = intervals_na
  )
  res_orig <- pk.nca(o_data)

  d_conc_edit <- d_conc
  d_conc_edit$conc[d_conc_edit$Subject == 2L & d_conc_edit$time == 1] <- 20
  o_data_edit <- PKNCAdata(
    PKNCAconc(d_conc_edit, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = intervals_na
  )

  expect_no_warning(res_upd <- update(res_orig, o_data_edit))
  res_full <- pk.nca(o_data_edit)

  sort_cols <- c("Subject", "start", "end", "PPTESTCD")
  expect_equal(
    sort_results_by_cols(res_upd, sort_cols),
    sort_results_by_cols(res_full, sort_cols),
    tolerance = 1e-10
  )
  expect_identical(names(as.data.frame(res_upd)), names(as.data.frame(res_full)))
  # Retained rows come before recalculated rows
  expect_equal(as.data.frame(res_upd)$Subject, c(1L, 1L, 2L, 2L))
  # Non-vacuous: Subject 2 changed while Subject 1 stayed identical
  df_orig <- as.data.frame(res_orig)
  df_upd <- as.data.frame(res_upd)
  expect_equal(
    df_upd$PPORRES[df_upd$Subject == 2L & df_upd$PPTESTCD == "cmax"],
    20
  )
  expect_false(identical(
    df_orig$PPORRES[df_orig$Subject == 2L & df_orig$PPTESTCD == "auclast"],
    df_upd$PPORRES[df_upd$Subject == 2L & df_upd$PPTESTCD == "auclast"]
  ))
  expect_identical(
    as.data.frame(df_upd[df_upd$Subject == 1L, , drop = FALSE]),
    as.data.frame(df_orig[df_orig$Subject == 1L, , drop = FALSE])
  )

  # Same split on Subject 1, with a non-NA impute value on Subject 2's single
  # interval row: recalculated rows keep Subject 2's impute value.
  intervals_non_na <- data.frame(
    Subject = c(1L, 1L, 2L),
    start = 0,
    end = 4,
    impute = c("start_predose", NA_character_, "start_conc0"),
    auclast = c(TRUE, FALSE, TRUE),
    cmax = c(FALSE, TRUE, TRUE)
  )
  o_data_2 <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = intervals_non_na
  )
  res_orig_2 <- pk.nca(o_data_2)
  o_data_2_edit <- PKNCAdata(
    PKNCAconc(d_conc_edit, conc ~ time | Subject),
    PKNCAdose(d_dose, dose ~ time | Subject),
    intervals = intervals_non_na
  )

  expect_no_warning(res_upd_2 <- update(res_orig_2, o_data_2_edit))
  res_full_2 <- pk.nca(o_data_2_edit)
  expect_equal(
    sort_results_by_cols(res_upd_2, sort_cols),
    sort_results_by_cols(res_full_2, sort_cols),
    tolerance = 1e-10
  )
  df_upd_2 <- as.data.frame(res_upd_2)
  expect_identical(
    df_upd_2$impute[df_upd_2$Subject == 2L],
    c("start_conc0", "start_conc0")
  )
})

test_that("combine_updated_results handles differing columns, factors, and empty inputs", {
  old_with_extra <- data.frame(
    Subject = 1L,
    start = 0,
    end = 4,
    impute = "start_predose",
    PPTESTCD = "auclast",
    PPORRES = 10
  )
  new_without_extra <- data.frame(
    Subject = 2L,
    start = 0,
    end = 4,
    PPTESTCD = "auclast",
    PPORRES = 20
  )

  # Extra column only in old_df stays in old_df's column position with typed NA
  res_old_extra <- PKNCA:::combine_updated_results(old_with_extra, new_without_extra)
  expect_identical(names(res_old_extra), names(old_with_extra))
  expect_identical(res_old_extra$Subject, c(1L, 2L))
  expect_identical(res_old_extra$impute, c("start_predose", NA_character_))

  # Extra column only in new_df takes new_df's column position with typed NA
  res_new_extra <- PKNCA:::combine_updated_results(new_without_extra, old_with_extra)
  expect_identical(names(res_new_extra), names(old_with_extra))
  expect_identical(res_new_extra$Subject, c(2L, 1L))
  expect_identical(res_new_extra$impute, c(NA_character_, "start_predose"))

  # Extra columns on both sides keep new_df's columns first, then old_df's extras
  old_side <- data.frame(Subject = 1L, only_old = 1.5, PPORRES = 10)
  new_side <- data.frame(Subject = 2L, only_new = "a", PPORRES = 20)
  res_both <- PKNCA:::combine_updated_results(old_side, new_side)
  expect_identical(names(res_both), c("Subject", "only_new", "PPORRES", "only_old"))
  expect_identical(res_both$only_new, c(NA_character_, "a"))
  expect_identical(res_both$only_old, c(1.5, NA_real_))

  # Ordered factors with differing levels unify without error
  old_ord <- data.frame(
    Subject = factor("2", levels = c("2", "1"), ordered = TRUE),
    PPORRES = 10
  )
  new_ord <- data.frame(
    Subject = factor("1", levels = "1", ordered = TRUE),
    PPORRES = 20
  )
  res_ord <- PKNCA:::combine_updated_results(old_ord, new_ord)
  expect_true(is.ordered(res_ord$Subject))
  expect_identical(levels(res_ord$Subject), c("2", "1"))
  expect_identical(as.character(res_ord$Subject), c("2", "1"))

  # Degenerate inputs: empty old, empty new, both empty, NA values
  empty_old <- old_with_extra[0, , drop = FALSE]
  empty_new <- new_without_extra[0, , drop = FALSE]
  expect_identical(
    PKNCA:::combine_updated_results(empty_old, new_without_extra),
    new_without_extra
  )
  expect_identical(
    PKNCA:::combine_updated_results(old_with_extra, empty_new),
    old_with_extra
  )
  expect_identical(
    PKNCA:::combine_updated_results(empty_old, empty_new),
    empty_new
  )
  na_row <- data.frame(Subject = NA_integer_, PPORRES = NA_real_)
  res_na <- PKNCA:::combine_updated_results(na_row, na_row)
  expect_identical(nrow(res_na), 2L)
  expect_true(all(is.na(res_na$PPORRES)))
})

test_that("update() recalculates in full for plasma auclast and urine clr.last", {
  d_conc <- data.frame(
    subject = rep(c(1L, 2L), each = 5),
    PCSPEC = rep(c("plasma", "plasma", "plasma", "urine", "urine"), 2),
    time = rep(c(0, 12, 24, 0, 12), 2),
    conc = c(
      10, 6, 2, 2, 1,
      20, 10, 4, 3, 2
    ),
    vol = rep(c(NA_real_, NA_real_, NA_real_, 100, 150), 2)
  )
  intervals <- data.frame(
    PCSPEC = c("plasma", "urine"),
    start = 0,
    end = 24,
    interval_id = c("plasma024", NA_character_),
    auclast = c(TRUE, FALSE),
    ae = c(FALSE, TRUE),
    clr.last = c(FALSE, TRUE),
    clr.last_ref = c(NA_character_, "plasma024")
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | PCSPEC + subject, volume = "vol"),
    intervals = intervals
  )
  res_orig <- pk.nca(o_data)
  sort_cols <- c("PCSPEC", "subject", "start", "end", "PPTESTCD")

  # Editing neither gives pknca_message_no_changes
  expect_message(
    res_same <- update(res_orig, o_data),
    class = "pknca_message_no_changes"
  )
  expect_identical(as.data.frame(res_same), as.data.frame(res_orig))

  # Editing the plasma group recalculates in full and updates clr.last
  d_conc_plasma <- d_conc
  d_conc_plasma$conc[
    d_conc_plasma$subject == 1L &
      d_conc_plasma$PCSPEC == "plasma" &
      d_conc_plasma$time == 12
  ] <- 8
  o_data_plasma <- PKNCAdata(
    PKNCAconc(d_conc_plasma, conc ~ time | PCSPEC + subject, volume = "vol"),
    intervals = intervals
  )
  expect_message(
    res_upd_plasma <- update(res_orig, o_data_plasma),
    class = "pknca_message_full_recalculation_secondary"
  )
  res_full_plasma <- pk.nca(o_data_plasma)
  expect_equal(
    sort_results_by_cols(res_upd_plasma, sort_cols),
    sort_results_by_cols(res_full_plasma, sort_cols),
    tolerance = 1e-10
  )
  df_orig <- as.data.frame(res_orig)
  df_plasma <- as.data.frame(res_upd_plasma)
  expect_false(isTRUE(all.equal(
    df_orig$PPORRES[df_orig$subject == 1L & df_orig$PPTESTCD == "auclast"],
    df_plasma$PPORRES[df_plasma$subject == 1L & df_plasma$PPTESTCD == "auclast"]
  )))
  expect_false(isTRUE(all.equal(
    df_orig$PPORRES[df_orig$subject == 1L & df_orig$PPTESTCD == "clr.last"],
    df_plasma$PPORRES[df_plasma$subject == 1L & df_plasma$PPTESTCD == "clr.last"]
  )))

  # Editing only the urine group recalculates in full and updates clr.last
  d_conc_urine <- d_conc
  d_conc_urine$conc[
    d_conc_urine$subject == 1L &
      d_conc_urine$PCSPEC == "urine" &
      d_conc_urine$time == 0
  ] <- 5
  o_data_urine <- PKNCAdata(
    PKNCAconc(d_conc_urine, conc ~ time | PCSPEC + subject, volume = "vol"),
    intervals = intervals
  )
  expect_message(
    res_upd_urine <- update(res_orig, o_data_urine),
    class = "pknca_message_full_recalculation_secondary"
  )
  res_full_urine <- pk.nca(o_data_urine)
  expect_equal(
    sort_results_by_cols(res_upd_urine, sort_cols),
    sort_results_by_cols(res_full_urine, sort_cols),
    tolerance = 1e-10
  )
  df_urine <- as.data.frame(res_upd_urine)
  expect_equal(
    df_urine$PPORRES[df_urine$subject == 1L & df_urine$PPTESTCD == "auclast"],
    df_orig$PPORRES[df_orig$subject == 1L & df_orig$PPTESTCD == "auclast"],
    tolerance = 1e-10
  )
  expect_false(isTRUE(all.equal(
    df_orig$PPORRES[df_orig$subject == 1L & df_orig$PPTESTCD == "clr.last"],
    df_urine$PPORRES[df_urine$subject == 1L & df_urine$PPTESTCD == "clr.last"]
  )))
})

test_that("update() recalculates in full when editing the iv reference group for f.inf.obs", {
  t_long <- c(0, 1, 2, 4, 8, 16, 32, 48)
  k <- log(2) / 10
  d_conc_f <- rbind(
    data.frame(subject = 1L, treatment = "iv", time = t_long, conc = 100 * exp(-k * t_long)),
    data.frame(
      subject = 1L,
      treatment = "oral",
      time = t_long,
      conc = c(0, 20, 25 * exp(-k * (t_long[-(1:2)] - 2)))
    ),
    data.frame(subject = 2L, treatment = "iv", time = t_long, conc = 100 * exp(-k * t_long)),
    data.frame(
      subject = 2L,
      treatment = "oral",
      time = t_long,
      conc = c(0, 30, 40 * exp(-k * (t_long[-(1:2)] - 2)))
    )
  )
  d_dose_f <- expand.grid(
    subject = 1:2,
    treatment = c("iv", "oral"),
    stringsAsFactors = FALSE
  )
  d_dose_f$time <- 0
  d_dose_f$dose <- 100
  d_dose_f$route <- ifelse(d_dose_f$treatment == "iv", "intravascular", "extravascular")

  intervals_f <- interval_add_secondary(
    data.frame(
      treatment = c("iv", "oral"),
      start = 0,
      end = Inf,
      half.life = TRUE,
      aucinf.obs = TRUE
    ),
    param = "f.inf.obs",
    reference = data.frame(treatment = "iv")
  )
  o_data_f <- PKNCAdata(
    PKNCAconc(d_conc_f, conc ~ time | treatment + subject),
    PKNCAdose(d_dose_f, dose ~ time | treatment + subject, route = "route"),
    intervals = intervals_f
  )
  res_orig <- pk.nca(o_data_f)

  # Edit the iv reference group for subject 1
  d_conc_iv <- d_conc_f
  d_conc_iv$conc[
    d_conc_iv$subject == 1L & d_conc_iv$treatment == "iv" & d_conc_iv$time == 1
  ] <- 150
  o_data_iv <- PKNCAdata(
    PKNCAconc(d_conc_iv, conc ~ time | treatment + subject),
    PKNCAdose(d_dose_f, dose ~ time | treatment + subject, route = "route"),
    intervals = intervals_f
  )

  expect_message(
    res_upd <- update(res_orig, o_data_iv),
    class = "pknca_message_full_recalculation_secondary"
  )
  res_full <- pk.nca(o_data_iv)
  sort_cols <- c("treatment", "subject", "start", "end", "PPTESTCD")
  expect_equal(
    sort_results_by_cols(res_upd, sort_cols),
    sort_results_by_cols(res_full, sort_cols),
    tolerance = 1e-10
  )
  df_orig <- as.data.frame(res_orig)
  df_upd <- as.data.frame(res_upd)
  expect_false(isTRUE(all.equal(
    df_orig$PPORRES[df_orig$subject == 1L & df_orig$PPTESTCD == "f.inf.obs"],
    df_upd$PPORRES[df_upd$subject == 1L & df_upd$PPTESTCD == "f.inf.obs"]
  )))
})

test_that("update() drops normalized parameters with a warning", {
  d_conc <- generate.conc(2, 1, c(0, 2, 6, 12, 24))
  d_conc$wt <- ifelse(d_conc$ID == 1, 50, 80)
  d_dose <- generate.dose(d_conc)
  o_conc <- PKNCAconc(d_conc, formula = conc ~ time | treatment + ID)
  o_dose <- PKNCAdose(d_dose, formula = dose ~ time | treatment + ID)
  intervals <- data.frame(start = 0, end = Inf, cmax = TRUE)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = intervals)
  o_result <- pk.nca(o_data)
  o_norm <- normalize_by_col(o_result, "wt", "kg", "cmax", ".wt")
  expect_equal(sum(o_norm$result$PPTESTCD == "cmax.wt"), 2L)

  # Only subject 2 changes; subject 1 loses its normalized row too
  d_conc_changed <- d_conc
  d_conc_changed$conc[d_conc_changed$ID == 2 & d_conc_changed$time == 2] <- 100
  o_data_changed <-
    PKNCAdata(PKNCAconc(d_conc_changed, formula = conc ~ time | treatment + ID), o_dose, intervals = intervals)
  expect_warning(
    o_updated <- update(o_norm, o_data_changed),
    class = "pknca_warning_update_normalized_dropped",
    regexp = "drops the normalized parameters (cmax.wt)",
    fixed = TRUE
  )
  expect_null(o_updated$normalized_parameters)
  expect_equal(
    as.data.frame(o_updated),
    as.data.frame(suppressMessages(update(o_result, o_data_changed)))
  )
  expect_equal(o_updated$result$PPTESTCD, c("cmax", "cmax"))

  # A full recalculation drops them with the same warning
  o_data_units <-
    PKNCAdata(
      PKNCAconc(d_conc_changed, formula = conc ~ time | treatment + ID), o_dose,
      intervals = intervals,
      units = pknca_units_table(concu = "foo", doseu = "bar", timeu = "baz")
    )
  expect_warning(
    expect_warning(
      o_full <- update(o_norm, o_data_units),
      class = "pknca_warning_full_recalculation"
    ),
    class = "pknca_warning_update_normalized_dropped"
  )
  expect_null(o_full$normalized_parameters)
  expect_false("cmax.wt" %in% o_full$result$PPTESTCD)

  # With no change to the data, the normalized rows are kept
  expect_message(
    o_same <- update(o_norm, as_PKNCAdata(o_norm)),
    class = "pknca_message_no_changes"
  )
  expect_identical(o_same, o_norm)
})

test_that("update() sets user_options from the new data on every path", {
  local_pknca_options()

  d_conc <- data.frame(
    Subject = 1:10,
    time = 0,
    conc = c(NA_real_, NA_real_, NA_real_, as.numeric(4:10))
  )
  o_conc <- PKNCAconc(d_conc, conc ~ time | Subject)
  iv <- data.frame(start = 0, end = 1, cmax = TRUE)
  caption_n <- paste(
    "cmax: geometric mean and geometric coefficient of variation;",
    "N: number of subjects;",
    "n: number of measurements included in summary"
  )
  caption_nc <- paste(
    "cmax: geometric mean and geometric coefficient of variation;",
    "N: number of subjects;",
    "NC: not calculated"
  )
  expected_n7 <- as_summary_PKNCAresults(
    data.frame(start = 0, end = 1, N = "10", cmax = "6.70 [33.7], n=7"),
    caption = caption_n
  )
  expected_nc <- as_summary_PKNCAresults(
    data.frame(start = 0, end = 1, N = "10", cmax = "NC"),
    caption = caption_nc
  )

  # Build results with explicit max.missing = 0.2 while global is also 0.2 so
  # option-less new data compares equal on options and avoids full recalc.
  PKNCA.options(max.missing = 0.2)
  res_opt <- suppressWarnings(
    pk.nca(
      PKNCAdata(o_conc, intervals = iv, options = list(max.missing = 0.2))
    )
  )
  expect_identical(res_opt$user_options, list(max.missing = 0.2))

  # No-change path: option-less data drops user_options so summary() follows
  # the global option.
  expect_message(
    upd_same <- update(res_opt, PKNCAdata(o_conc, intervals = iv)),
    class = "pknca_message_no_changes"
  )
  expect_null(upd_same$user_options)
  expect_false("user_options" %in% names(upd_same))
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(upd_same), expected_n7)

  # No-group-change path (reordered rows): drops user_options
  PKNCA.options(max.missing = 0.2)
  d_conc_reord <- d_conc[rev(seq_len(nrow(d_conc))), ]
  expect_message(
    upd_reord <- update(
      res_opt,
      PKNCAdata(PKNCAconc(d_conc_reord, conc ~ time | Subject), intervals = iv)
    ),
    regexp = "No changes detected within any group"
  )
  expect_null(upd_reord$user_options)
  expect_false("user_options" %in% names(upd_reord))
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(upd_reord), expected_n7)

  # Deletion-only path: drops user_options
  PKNCA.options(max.missing = 0.2)
  d_conc_del <- d_conc[d_conc$Subject != 10, ]
  expect_no_warning(
    upd_del <- update(
      res_opt,
      PKNCAdata(PKNCAconc(d_conc_del, conc ~ time | Subject), intervals = iv)
    )
  )
  expect_null(upd_del$user_options)
  expect_false("user_options" %in% names(upd_del))
  PKNCA.options(max.missing = 0.5)
  expect_equal(
    summary(upd_del),
    as_summary_PKNCAresults(
      data.frame(start = 0, end = 1, N = "9", cmax = "6.27 [30.9], n=6"),
      caption = caption_n
    )
  )

  # Incremental recalculation path: drops user_options
  PKNCA.options(max.missing = 0.2)
  d_conc_edit <- d_conc
  d_conc_edit$conc[10] <- 20
  expect_no_warning(
    upd_incr <- update(
      res_opt,
      PKNCAdata(PKNCAconc(d_conc_edit, conc ~ time | Subject), intervals = iv)
    )
  )
  expect_null(upd_incr$user_options)
  expect_false("user_options" %in% names(upd_incr))
  PKNCA.options(max.missing = 0.5)
  expect_equal(
    summary(upd_incr),
    as_summary_PKNCAresults(
      data.frame(start = 0, end = 1, N = "10", cmax = "7.40 [55.5], n=7"),
      caption = caption_n
    )
  )

  # Equal user options (via as_PKNCAdata() or a fresh PKNCAdata) take the
  # no-change path and keep user_options intact.
  PKNCA.options(max.missing = 0.2)
  expect_message(
    upd_opt_rt <- update(res_opt, as_PKNCAdata(res_opt)),
    class = "pknca_message_no_changes"
  )
  expect_identical(upd_opt_rt, res_opt)
  expect_message(
    upd_opt_same <- update(
      res_opt,
      PKNCAdata(o_conc, intervals = iv, options = list(max.missing = 0.2))
    ),
    class = "pknca_message_no_changes"
  )
  expect_identical(upd_opt_same, res_opt)

  # Matching user options with changed conc take the incremental path without
  # full recalculation and keep user_options.
  expect_no_warning(
    upd_opt_incr <- update(
      res_opt,
      PKNCAdata(
        PKNCAconc(d_conc_edit, conc ~ time | Subject),
        intervals = iv,
        options = list(max.missing = 0.2)
      )
    )
  )
  expect_identical(upd_opt_incr$user_options, list(max.missing = 0.2))
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(upd_opt_incr), expected_nc)

  # Round-tripping option-less results via as_PKNCAdata() takes the no-change
  # path and keeps user_options absent so summary() follows global options.
  PKNCA.options(max.missing = 0.2)
  res_plain <- suppressWarnings(pk.nca(PKNCAdata(o_conc, intervals = iv)))
  expect_null(res_plain$user_options)
  expect_message(
    upd_plain_rt <- update(res_plain, as_PKNCAdata(res_plain)),
    class = "pknca_message_no_changes"
  )
  expect_identical(upd_plain_rt, res_plain)
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(upd_plain_rt), expected_n7)

  # Reverse: option-less results updated with a partial options list matching
  # the stored snapshot take the no-change path and record user_options.
  PKNCA.options(max.missing = 0.2)
  expect_message(
    upd_rev_partial <- update(
      res_plain,
      PKNCAdata(o_conc, intervals = iv, options = list(max.missing = 0.2))
    ),
    class = "pknca_message_no_changes"
  )
  expect_identical(upd_rev_partial$user_options, list(max.missing = 0.2))
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(upd_rev_partial), expected_nc)

  # Reverse with a different option value triggers full recalculation and
  # records the new user_options.
  PKNCA.options(max.missing = 0.2)
  expect_warning(
    upd_rev_diff <- suppressWarnings(
      update(
        res_plain,
        PKNCAdata(o_conc, intervals = iv, options = list(max.missing = 0.25))
      ),
      classes = "pknca_warning_all_concentration_missing"
    ),
    class = "pknca_warning_full_recalculation"
  )
  expect_identical(upd_rev_diff$user_options, list(max.missing = 0.25))
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(upd_rev_diff), expected_nc)

  # Reverse on the no-change path with a full option list matching the stored
  # snapshot also records user_options.
  PKNCA.options(max.missing = 0.2)
  full_opts <- PKNCA.options()
  data_full_opts <- PKNCAdata(o_conc, intervals = iv, options = full_opts)
  expect_message(
    upd_rev_full <- update(res_plain, data_full_opts),
    class = "pknca_message_no_changes"
  )
  expect_identical(upd_rev_full$user_options, full_opts)
  PKNCA.options(max.missing = 0.5)
  expect_equal(summary(upd_rev_full), expected_nc)
})

test_that("update() preserves global keep_interval_cols on incremental update", {
  local_pknca_options(.default = TRUE, keep_interval_cols = "visit")

  d_conc <- data.frame(
    Subject = c(1, 1, 1, 2, 2, 2),
    time = c(0, 1, 2, 0, 1, 2),
    conc = c(0, 10, 5, 0, 20, 10)
  )
  iv <- data.frame(
    start = c(0, 0),
    end = c(2, 2),
    cmax = c(TRUE, TRUE),
    visit = c("Day1", "Day2")
  )
  o_data <- PKNCAdata(PKNCAconc(d_conc, conc ~ time | Subject), intervals = iv)
  res <- pk.nca(o_data)

  d_conc_edit <- d_conc
  d_conc_edit$conc[d_conc_edit$Subject == 1 & d_conc_edit$time == 1] <- 30
  o_data_edit <- PKNCAdata(
    PKNCAconc(d_conc_edit, conc ~ time | Subject),
    intervals = iv
  )
  expect_no_warning(res_upd <- update(res, data = o_data_edit))
  df_upd <- as.data.frame(res_upd)
  df_upd <- df_upd[order(df_upd$Subject, df_upd$visit), , drop = FALSE]
  expect_equal(df_upd$Subject, c(1, 1, 2, 2))
  expect_identical(df_upd$visit, c("Day1", "Day2", "Day1", "Day2"))
  expect_equal(df_upd$PPORRES, c(30, 30, 20, 20))
})

test_that("combine_updated_results() signals classed errors for non-data-frame inputs", {
  df_ok <- data.frame(Subject = 1L, start = 0, end = 4, PPTESTCD = "cmax", PPORRES = 10)
  bad_inputs <- list(NULL, "bad", list(), 1L)
  for (bad in bad_inputs) {
    expect_error(
      PKNCA:::combine_updated_results(bad, df_ok),
      class = "pknca_error_update_results_not_df"
    )
    expect_error(
      PKNCA:::combine_updated_results(df_ok, bad),
      class = "pknca_error_update_results_not_df"
    )
  }
})

test_that("update() aborts when recalculation leaves no results", {
  d_conc_old <- data.frame(ID = 1, time = c(0, 1, 2), conc = c(0, 10, 5))
  ivl <- data.frame(ID = 1, start = 0, end = 2, cmax = TRUE)
  o_res <- pk.nca(PKNCAdata(PKNCAconc(d_conc_old, conc ~ time | ID), intervals = ivl))

  # Replace ID = 1 with ID = 2 so the updated data have no matching interval
  d_conc_new <- data.frame(ID = 2, time = c(0, 1, 2), conc = c(0, 10, 5))
  o_data_new <- PKNCAdata(PKNCAconc(d_conc_new, conc ~ time | ID), intervals = ivl)
  expect_error(
    suppressWarnings(update(o_res, o_data_new)),
    class = "pknca_error_no_results",
    regexp = "No NCA results were calculated for any group; the warnings above say why for each group."
  )
})

test_that("update internal helpers handle empty, mismatched-class, and ungrouped inputs", {
  # is_nested_group_changed returns logical(0) for empty input and compares elements
  expect_identical(PKNCA:::is_nested_group_changed(list(), list()), logical(0))
  expect_identical(
    PKNCA:::is_nested_group_changed(list(data.frame(a = 1)), list(data.frame(a = 1))),
    FALSE
  )
  expect_identical(
    PKNCA:::is_nested_group_changed(list(data.frame(a = 1)), list(data.frame(a = 2))),
    TRUE
  )

  # find_changed_group rejects mismatched object classes
  d_conc <- data.frame(conc = c(10, 5, 2), time = c(0, 1, 2))
  o_conc <- PKNCAconc(d_conc, conc ~ time)
  o_dose <- PKNCAdose(data.frame(dose = 100, time = 0), dose ~ time)
  expect_error(
    PKNCA:::find_changed_group(o_conc, o_dose),
    class = "pknca_error_find_changed_group_class_mismatch",
    regexp = "old and new must be the same class"
  )

  # filter_old_results_keep keeps all rows when data are ungrouped and unchanged
  o_data_ungrp <- PKNCAdata(o_conc, intervals = data.frame(start = 0, end = 2, cmax = TRUE))
  o_res_ungrp <- pk.nca(o_data_ungrp)
  res_df <- as.data.frame(o_res_ungrp)
  kept <- PKNCA:::filter_old_results_keep(
    result_old_df = res_df,
    data = o_data_ungrp,
    groups_changed = list(conc = data.frame(), dose = NULL)
  )
  expect_identical(kept, res_df)
})

make_sparse_update_inputs <- function() {
  d_conc <- data.frame(
    treatment = rep(c("A", "B"), each = 6),
    ID = seq_len(12),
    time = rep(c(0, 0, 1, 1, 4, 4), 2),
    conc = c(0, 0, 10, 12, 4, 6, 0, 0, 20, 22, 8, 10),
    stringsAsFactors = FALSE
  )
  d_dose <- data.frame(
    treatment = c("A", "B"),
    time = c(0, 0),
    dose = c(100, 100),
    stringsAsFactors = FALSE
  )
  list(conc = d_conc, dose = d_dose)
}

test_that("update() recalculates sparse results in full on dose, conc, or both changes", {
  inp <- make_sparse_update_inputs()
  d_conc1 <- inp$conc
  d_conc2 <- d_conc1
  d_conc2$conc[3] <- 16
  d_dose1 <- inp$dose
  d_dose2 <- d_dose1
  d_dose2$dose[1] <- 200

  o_conc1 <- PKNCAconc(d_conc1, conc ~ time | treatment + ID, sparse = TRUE)
  o_conc2 <- PKNCAconc(d_conc2, conc ~ time | treatment + ID, sparse = TRUE)
  o_dose1 <- PKNCAdose(d_dose1, dose ~ time | treatment)
  o_dose2 <- PKNCAdose(d_dose2, dose ~ time | treatment)

  interval_cases <- list(
    no_groups = data.frame(start = 0, end = 4, auclast = TRUE, cl.last = TRUE),
    with_groups = data.frame(
      treatment = c("A", "B"),
      start = c(0, 0),
      end = c(4, 4),
      auclast = c(TRUE, TRUE),
      cl.last = c(TRUE, TRUE),
      stringsAsFactors = FALSE
    )
  )

  for (iv in interval_cases) {
    dat_base <- PKNCAdata(o_conc1, o_dose1, intervals = iv)
    dat_dose <- PKNCAdata(o_conc1, o_dose2, intervals = iv)
    dat_conc <- PKNCAdata(o_conc2, o_dose1, intervals = iv)
    dat_both <- PKNCAdata(o_conc2, o_dose2, intervals = iv)

    res_base <- suppressMessages(pk.nca(dat_base))

    # No change: no warning, pknca_message_no_changes, identical results
    expect_no_warning(
      expect_message(
        res_none <- update(res_base, dat_base),
        class = "pknca_message_no_changes"
      )
    )
    expect_identical(as.data.frame(res_none), as.data.frame(res_base))

    # Dose-only change: full recalculation, 8 rows (no duplicated treatment B)
    expect_warning(
      res_upd_dose <- suppressMessages(update(res_base, dat_dose)),
      class = "pknca_warning_full_recalculation",
      regexp = "sparse PK results are always recalculated in full"
    )
    res_full_dose <- suppressMessages(pk.nca(dat_dose))
    df_upd_dose <- as.data.frame(res_upd_dose)
    expect_identical(nrow(df_upd_dose), 8L)
    expect_equal(df_upd_dose, as.data.frame(res_full_dose), tolerance = 1e-12)
    expect_equal(
      df_upd_dose$PPORRES[df_upd_dose$treatment == "A" & df_upd_dose$PPTESTCD == "auclast"],
      29.5,
      tolerance = 1e-12
    )
    expect_equal(
      df_upd_dose$PPORRES[df_upd_dose$treatment == "A" & df_upd_dose$PPTESTCD == "cl.last"],
      200 / 29.5,
      tolerance = 1e-12
    )
    expect_equal(
      df_upd_dose$PPORRES[df_upd_dose$treatment == "B" & df_upd_dose$PPTESTCD == "cl.last"],
      100 / 55.5,
      tolerance = 1e-12
    )

    # Concentration-only change: full recalculation matching pk.nca()
    expect_warning(
      res_upd_conc <- suppressMessages(update(res_base, dat_conc)),
      class = "pknca_warning_full_recalculation",
      regexp = "sparse PK results are always recalculated in full"
    )
    res_full_conc <- suppressMessages(pk.nca(dat_conc))
    df_upd_conc <- as.data.frame(res_upd_conc)
    expect_identical(nrow(df_upd_conc), 8L)
    expect_equal(df_upd_conc, as.data.frame(res_full_conc), tolerance = 1e-12)
    expect_equal(
      df_upd_conc$PPORRES[df_upd_conc$treatment == "A" & df_upd_conc$PPTESTCD == "auclast"],
      35.5,
      tolerance = 1e-12
    )
    expect_equal(
      df_upd_conc$PPORRES[df_upd_conc$treatment == "A" & df_upd_conc$PPTESTCD == "cl.last"],
      100 / 35.5,
      tolerance = 1e-12
    )

    # Both concentration and dose changed: full recalculation matching pk.nca()
    expect_warning(
      res_upd_both <- suppressMessages(update(res_base, dat_both)),
      class = "pknca_warning_full_recalculation",
      regexp = "sparse PK results are always recalculated in full"
    )
    res_full_both <- suppressMessages(pk.nca(dat_both))
    df_upd_both <- as.data.frame(res_upd_both)
    expect_identical(nrow(df_upd_both), 8L)
    expect_equal(df_upd_both, as.data.frame(res_full_both), tolerance = 1e-12)
    expect_equal(
      df_upd_both$PPORRES[df_upd_both$treatment == "A" & df_upd_both$PPTESTCD == "auclast"],
      35.5,
      tolerance = 1e-12
    )
    expect_equal(
      df_upd_both$PPORRES[df_upd_both$treatment == "A" & df_upd_both$PPTESTCD == "cl.last"],
      200 / 35.5,
      tolerance = 1e-12
    )
  }
})

test_that("update() and strip_source_data() handle sparse metadata, switches, and degenerate inputs", {
  inp <- make_sparse_update_inputs()
  iv <- data.frame(start = 0, end = 4, cmax = TRUE)
  o_conc_sparse <- PKNCAconc(inp$conc, conc ~ time | treatment + ID, sparse = TRUE)
  o_conc_dense <- PKNCAconc(inp$conc, conc ~ time | treatment + ID, sparse = FALSE)
  o_dose <- PKNCAdose(inp$dose, dose ~ time | treatment)

  dat_sparse <- PKNCAdata(o_conc_sparse, o_dose, intervals = iv)
  dat_dense <- PKNCAdata(o_conc_dense, o_dose, intervals = iv)

  # strip_source_data() strips data_sparse while distinguishing sparse vs dense
  d_conc2 <- inp$conc
  d_conc2$conc[3] <- 16
  dat_sparse_edit <- PKNCAdata(
    PKNCAconc(d_conc2, conc ~ time | treatment + ID, sparse = TRUE),
    o_dose,
    intervals = iv
  )
  expect_identical(
    PKNCA:::strip_source_data(dat_sparse),
    PKNCA:::strip_source_data(dat_sparse_edit)
  )
  expect_false(identical(
    PKNCA:::strip_source_data(dat_sparse),
    PKNCA:::strip_source_data(dat_dense)
  ))

  # Switching from sparse to dense signals non-data change full recalculation
  res_sparse <- pk.nca(dat_sparse)
  expect_warning(
    res_switched <- update(res_sparse, dat_dense),
    class = "pknca_warning_full_recalculation",
    regexp = "changes detected in data other than source concentration or dose data"
  )
  expect_equal(as.data.frame(res_switched), as.data.frame(pk.nca(dat_dense)))

  # Sparse data without doses: conc change recalculates in full; no change keeps
  dat_nodose <- PKNCAdata(o_conc_sparse, intervals = iv)
  res_nodose <- pk.nca(dat_nodose)
  expect_message(
    update(res_nodose, dat_nodose),
    class = "pknca_message_no_changes"
  )
  dat_nodose_edit <- PKNCAdata(
    PKNCAconc(d_conc2, conc ~ time | treatment + ID, sparse = TRUE),
    intervals = iv
  )
  expect_warning(
    res_nodose_upd <- update(res_nodose, dat_nodose_edit),
    class = "pknca_warning_full_recalculation",
    regexp = "sparse PK results are always recalculated in full"
  )
  expect_equal(as.data.frame(res_nodose_upd), as.data.frame(pk.nca(dat_nodose_edit)))

  # Degenerate sparse inputs: single time point with NA concentration and empty data
  d_single <- data.frame(ID = c(1L, 2L, 3L), time = c(0, 0, 0), conc = c(4, 6, NA_real_))
  dat_single <- PKNCAdata(
    PKNCAconc(d_single, conc ~ time | ID, sparse = TRUE),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  )
  res_single <- pk.nca(dat_single)
  expect_equal(as.data.frame(res_single)$PPORRES, 5)

  d_single2 <- d_single
  d_single2$conc[1] <- 8
  dat_single2 <- PKNCAdata(
    PKNCAconc(d_single2, conc ~ time | ID, sparse = TRUE),
    intervals = data.frame(start = 0, end = 1, cmax = TRUE)
  )
  expect_warning(
    res_single_upd <- update(res_single, dat_single2),
    class = "pknca_warning_full_recalculation",
    regexp = "sparse PK results are always recalculated in full"
  )
  expect_equal(as.data.frame(res_single_upd)$PPORRES, 7)

  dat_empty <- dat_single
  dat_empty$conc$data_sparse <- dat_empty$conc$data_sparse[0, , drop = FALSE]
  expect_warning(
    expect_error(
      suppressWarnings(
        update(res_single, dat_empty),
        classes = "pknca_warning_no_results"
      ),
      class = "pknca_error_no_results"
    ),
    class = "pknca_warning_full_recalculation"
  )
})

count_interval_calcs <- function(expr) {
  counter <- new.env(parent = emptyenv())
  counter$n <- 0L
  ns <- asNamespace("PKNCA")
  suppressMessages(trace(
    what = "pk.nca.interval",
    tracer = bquote(
      assign("n", get("n", envir = .(counter)) + 1L, envir = .(counter))
    ),
    print = FALSE,
    where = ns
  ))
  withr::defer(
    suppressMessages(untrace(what = "pk.nca.interval", where = ns))
  )
  val <- force(expr)
  list(value = val, n_calls = counter$n)
}

make_datetime_update_inputs <- function() {
  t0 <- as.POSIXct("2026-01-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(
    ID = rep(1:2, each = 4L),
    time = rep(t0 + c(0, 1, 2, 4) * 3600, 2L),
    conc = c(0, 10, 6, 2, 0, 20, 12, 4)
  )
  d_dose <- data.frame(
    ID = 1:2,
    time = rep(t0, 2L),
    dose = c(100, 100)
  )
  iv <- data.frame(start = 0, end = 4, auclast = TRUE, cmax = TRUE)
  list(t0 = t0, conc = d_conc, dose = d_dose, intervals = iv)
}

test_that("update() handles unchanged and incrementally edited date-time data", {
  inp <- make_datetime_update_inputs()
  o_conc <- PKNCAconc(inp$conc, conc ~ time | ID)
  o_dose <- PKNCAdose(inp$dose, dose ~ time | ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = inp$intervals)
  res <- pk.nca(o_data)
  sort_cols <- c("ID", "start", "end", "PPTESTCD")

  # Unchanged date-time data give pknca_message_no_changes with 0 recalculations
  expect_no_warning(
    expect_message(
      counted_same <- count_interval_calcs(update(res, o_data)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_same$n_calls, 0L)
  expect_identical(as.data.frame(counted_same$value), as.data.frame(res))
  expect_identical(
    counted_same$value$data$time_reference,
    res$data$time_reference
  )

  # Round-tripping via as_PKNCAdata() also triggers no recalculation
  expect_no_warning(
    expect_message(
      counted_rt <- count_interval_calcs(update(res, as_PKNCAdata(res))),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_rt$n_calls, 0L)
  expect_identical(counted_rt$value, res)

  # Single-subject concentration change recalculates only that subject
  d_conc_edit <- inp$conc
  d_conc_edit$conc[2L] <- 15
  o_data_edit <- PKNCAdata(
    PKNCAconc(d_conc_edit, conc ~ time | ID),
    o_dose,
    intervals = inp$intervals
  )
  expect_no_warning(
    counted_one <- count_interval_calcs(update(res, o_data_edit))
  )
  expect_identical(counted_one$n_calls, 1L)
  res_full_edit <- pk.nca(o_data_edit)
  expect_equal(
    sort_results_by_cols(counted_one$value, sort_cols),
    sort_results_by_cols(res_full_edit, sort_cols),
    tolerance = 1e-12
  )
  expect_true(is.numeric(counted_one$value$data$conc$data$time))
  expect_true(is.numeric(counted_one$value$data$dose$data$time))
  df_one <- as.data.frame(counted_one$value)
  expect_equal(
    df_one$PPORRES[df_one$ID == 1L & df_one$PPTESTCD == "cmax"],
    15
  )
  expect_equal(
    df_one$PPORRES[df_one$ID == 2L & df_one$PPTESTCD == "cmax"],
    20
  )

  # Deleting one subject retains the remaining subject with 0 recalculations
  o_data_del <- PKNCAdata(
    PKNCAconc(inp$conc[inp$conc$ID == 1L, , drop = FALSE], conc ~ time | ID),
    PKNCAdose(inp$dose[inp$dose$ID == 1L, , drop = FALSE], dose ~ time | ID),
    intervals = inp$intervals
  )
  expect_no_warning(
    counted_del <- count_interval_calcs(update(res, o_data_del))
  )
  expect_identical(counted_del$n_calls, 0L)
  expect_equal(
    sort_results_by_cols(counted_del$value, sort_cols),
    sort_results_by_cols(pk.nca(o_data_del), sort_cols),
    tolerance = 1e-12
  )
  expect_identical(counted_del$value$data$time_reference$ID, 1L)

  # Switching from date-time to numeric times triggers full recalculation
  d_conc_num <- inp$conc
  d_conc_num$time <- rep(c(0, 1, 2, 4), 2L)
  d_dose_num <- inp$dose
  d_dose_num$time <- c(0, 0)
  o_data_num <- PKNCAdata(
    PKNCAconc(d_conc_num, conc ~ time | ID),
    PKNCAdose(d_dose_num, dose ~ time | ID),
    intervals = inp$intervals
  )
  expect_warning(
    counted_num <- count_interval_calcs(update(res, o_data_num)),
    class = "pknca_warning_full_recalculation"
  )
  expect_identical(counted_num$n_calls, 2L)
  expect_null(counted_num$value$data$time_reference)
  expect_equal(
    sort_results_by_cols(counted_num$value, sort_cols),
    sort_results_by_cols(pk.nca(o_data_num), sort_cols),
    tolerance = 1e-12
  )
})

test_that("update() handles changed date-time reference times correctly", {
  inp <- make_datetime_update_inputs()
  o_conc <- PKNCAconc(inp$conc, conc ~ time | ID)
  o_dose <- PKNCAdose(inp$dose, dose ~ time | ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = inp$intervals)
  res <- pk.nca(o_data)
  sort_cols <- c("ID", "start", "end", "PPTESTCD")

  # Earlier first dose for ID 1 (07:00 instead of 08:00): ID 1's samples shift
  # from 0, 1, 2, 4 hr to 1, 2, 3, 5 hr, so [0, 4] starts before the first
  # sample and warns pknca_warning_auc_before_first (auclast becomes NA).
  # Only ID 1 is recalculated and results match pk.nca() including CDISC output.
  d_dose_earlier <- inp$dose
  d_dose_earlier$time[1L] <- inp$t0 - 3600
  o_data_earlier <- PKNCAdata(
    o_conc,
    PKNCAdose(d_dose_earlier, dose ~ time | ID),
    intervals = inp$intervals
  )
  expect_warning(
    counted_earlier <- count_interval_calcs(update(res, o_data_earlier)),
    class = "pknca_warning_auc_before_first"
  )
  expect_identical(counted_earlier$n_calls, 1L)
  res_full_earlier <- suppressWarnings(
    pk.nca(o_data_earlier),
    classes = "pknca_warning_auc_before_first"
  )
  expect_equal(
    sort_results_by_cols(counted_earlier$value, sort_cols),
    sort_results_by_cols(res_full_earlier, sort_cols),
    tolerance = 1e-12
  )
  expect_identical(
    counted_earlier$value$data$time_reference,
    res_full_earlier$data$time_reference
  )
  df_earlier <- as.data.frame(counted_earlier$value)
  expect_true(is.na(
    df_earlier$PPORRES[df_earlier$ID == 1L & df_earlier$PPTESTCD == "auclast"]
  ))
  expect_equal(
    df_earlier$PPORRES[df_earlier$ID == 1L & df_earlier$PPTESTCD == "cmax"],
    10
  )
  expect_equal(
    sort_results_by_cols(
      as.data.frame(counted_earlier$value, out_format = "cdisc"),
      c("ID", "PPSTINT", "PPENINT", "PPTESTCD")
    ),
    sort_results_by_cols(
      as.data.frame(res_full_earlier, out_format = "cdisc"),
      c("ID", "PPSTINT", "PPENINT", "PPTESTCD")
    ),
    tolerance = 1e-12
  )

  # Earlier first dose at 07:00 with a sample at 07:00 (conc = 0): relative
  # sample times become 0, 1, 2, 3, 5 hr, so [0, 4] drops the 5 hr sample and
  # gives a finite changed auclast for ID 1 without recalculating ID 2.
  d_conc_with_pre <- rbind(
    data.frame(ID = 1L, time = inp$t0 - 3600, conc = 0),
    inp$conc
  )
  d_dose_extra <- rbind(
    data.frame(ID = 1L, time = inp$t0 - 3600, dose = 100),
    inp$dose
  )
  o_data_extra <- PKNCAdata(
    PKNCAconc(d_conc_with_pre, conc ~ time | ID),
    PKNCAdose(d_dose_extra, dose ~ time | ID),
    intervals = inp$intervals
  )
  expect_no_warning(
    counted_extra <- count_interval_calcs(update(res, o_data_extra))
  )
  expect_identical(counted_extra$n_calls, 1L)
  res_full_extra <- pk.nca(o_data_extra)
  expect_equal(
    sort_results_by_cols(counted_extra$value, sort_cols),
    sort_results_by_cols(res_full_extra, sort_cols),
    tolerance = 1e-12
  )
  df_extra <- as.data.frame(counted_extra$value)
  expected_id1_auc <- 5 + (10 - 6) / log(10 / 6)
  expect_equal(
    df_extra$PPORRES[df_extra$ID == 1L & df_extra$PPTESTCD == "auclast"],
    expected_id1_auc,
    tolerance = 1e-12
  )

  # Shifting both dose and all concentrations of ID 1 by -1 hr keeps identical
  # relative times while updating time_reference (and CDISC PPRFTDTC)
  d_conc_shift <- inp$conc
  d_conc_shift$time[d_conc_shift$ID == 1L] <-
    d_conc_shift$time[d_conc_shift$ID == 1L] - 3600
  o_data_shift <- PKNCAdata(
    PKNCAconc(d_conc_shift, conc ~ time | ID),
    PKNCAdose(d_dose_earlier, dose ~ time | ID),
    intervals = inp$intervals
  )
  expect_no_warning(
    expect_message(
      counted_shift <- count_interval_calcs(update(res, o_data_shift)),
      class = "pknca_message_update_no_changes"
    )
  )
  expect_identical(counted_shift$n_calls, 0L)
  res_full_shift <- pk.nca(o_data_shift)
  expect_identical(
    counted_shift$value$data$time_reference,
    res_full_shift$data$time_reference
  )
  expect_equal(
    sort_results_by_cols(
      as.data.frame(counted_shift$value, out_format = "cdisc"),
      c("ID", "PPSTINT", "PPENINT", "PPTESTCD")
    ),
    sort_results_by_cols(
      as.data.frame(res_full_shift, out_format = "cdisc"),
      c("ID", "PPSTINT", "PPENINT", "PPTESTCD")
    ),
    tolerance = 1e-12
  )

  # Deleting ID 1's dose falls back to first_conc with a warning for ID 1 only
  o_data_nodose1 <- PKNCAdata(
    o_conc,
    PKNCAdose(inp$dose[inp$dose$ID == 2L, , drop = FALSE], dose ~ time | ID),
    intervals = inp$intervals
  )
  expect_warning(
    counted_nodose1 <- count_interval_calcs(update(res, o_data_nodose1)),
    class = "pknca_warning_datetime_first_conc_reference",
    regexp = "ID=1"
  )
  expect_identical(counted_nodose1$n_calls, 1L)
  res_full_nodose1 <- suppressWarnings(pk.nca(o_data_nodose1))
  expect_equal(
    sort_results_by_cols(counted_nodose1$value, sort_cols),
    sort_results_by_cols(res_full_nodose1, sort_cols),
    tolerance = 1e-12
  )
  expect_identical(
    counted_nodose1$value$data$time_reference$time_reference_type,
    c("first_conc", "first_dose")
  )
})

test_that("update() handles date-time interval bounds", {
  inp <- make_datetime_update_inputs()
  iv_dt <- data.frame(
    start = inp$t0,
    end = inp$t0 + 4 * 3600,
    auclast = TRUE,
    cmax = TRUE
  )
  o_conc <- PKNCAconc(inp$conc, conc ~ time | ID)
  o_dose <- PKNCAdose(inp$dose, dose ~ time | ID)
  o_data <- PKNCAdata(o_conc, o_dose, intervals = iv_dt)
  res <- pk.nca(o_data)
  sort_cols <- c("ID", "start", "end", "PPTESTCD")

  # Unchanged date-time intervals give pknca_message_no_changes with 0 calls
  expect_no_warning(
    expect_message(
      counted_same <- count_interval_calcs(update(res, o_data)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_same$n_calls, 0L)

  # Single-subject conc change recalculates only that subject
  d_conc_edit <- inp$conc
  d_conc_edit$conc[2L] <- 15
  o_data_edit <- PKNCAdata(
    PKNCAconc(d_conc_edit, conc ~ time | ID),
    o_dose,
    intervals = iv_dt
  )
  expect_no_warning(
    counted_one <- count_interval_calcs(update(res, o_data_edit))
  )
  expect_identical(counted_one$n_calls, 1L)
  expect_equal(
    sort_results_by_cols(counted_one$value, sort_cols),
    sort_results_by_cols(pk.nca(o_data_edit), sort_cols),
    tolerance = 1e-12
  )

  # Earlier first dose shifts the converted numeric interval bounds for ID 1
  # from [0, 4] to [1, 5], triggering full recalculation and matching pk.nca()
  d_dose_earlier <- inp$dose
  d_dose_earlier$time[1L] <- inp$t0 - 3600
  o_data_earlier <- PKNCAdata(
    o_conc,
    PKNCAdose(d_dose_earlier, dose ~ time | ID),
    intervals = iv_dt
  )
  expect_warning(
    counted_earlier <- count_interval_calcs(update(res, o_data_earlier)),
    class = "pknca_warning_full_recalculation"
  )
  res_full_earlier <- pk.nca(o_data_earlier)
  expect_equal(
    sort_results_by_cols(counted_earlier$value, sort_cols),
    sort_results_by_cols(res_full_earlier, sort_cols),
    tolerance = 1e-12
  )
  expect_equal(
    counted_earlier$value$data$intervals$start,
    c(1, 0)
  )
  expect_equal(
    counted_earlier$value$data$intervals$end,
    c(5, 4)
  )
})

test_that("update() converts and stores difftime durations for dose and conc", {
  d_conc_n <- data.frame(
    ID = rep(1:2, each = 4L),
    time = rep(c(0, 0.5, 2, 4), 2L),
    conc = c(0, 10, 6, 2, 0, 20, 12, 4)
  )
  d_dose_n <- data.frame(
    ID = 1:2,
    time = c(0, 0),
    dose = c(100, 100),
    dur = as.difftime(c(30, 30), units = "mins"),
    route = "intravascular",
    stringsAsFactors = FALSE
  )
  iv_n <- data.frame(start = 0, end = 4, auclast = TRUE, ceoi = TRUE)
  o_data_n <- PKNCAdata(
    PKNCAconc(d_conc_n, conc ~ time | ID, concu = "ng/mL", timeu = "hr"),
    PKNCAdose(d_dose_n, dose ~ time | ID, duration = "dur", route = "route"),
    intervals = iv_n
  )
  res_n <- pk.nca(o_data_n)
  sort_cols <- c("ID", "start", "end", "PPTESTCD")

  # Unchanged numeric times + difftime dose duration: 0 calls, numeric stored
  expect_no_warning(
    expect_message(
      counted_same <- count_interval_calcs(update(res_n, o_data_n)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_same$n_calls, 0L)
  expect_identical(counted_same$value$data$dose$data$dur, c(0.5, 0.5))
  expect_false(inherits(counted_same$value$data$dose$data$dur, "difftime"))

  # Reordered rows with difftime duration keep converted numeric duration
  o_data_reord <- PKNCAdata(
    PKNCAconc(
      d_conc_n[order(-d_conc_n$ID, d_conc_n$time), , drop = FALSE],
      conc ~ time | ID,
      concu = "ng/mL",
      timeu = "hr"
    ),
    PKNCAdose(d_dose_n, dose ~ time | ID, duration = "dur", route = "route"),
    intervals = iv_n
  )
  expect_no_warning(
    expect_message(
      counted_reord <- count_interval_calcs(update(res_n, o_data_reord)),
      class = "pknca_message_update_no_changes"
    )
  )
  expect_identical(counted_reord$n_calls, 0L)
  expect_identical(counted_reord$value$data$dose$data$dur, c(0.5, 0.5))

  # Changing ID 1's difftime duration recalculates only ID 1 and stores numeric
  d_dose_edit <- d_dose_n
  d_dose_edit$dur <- as.difftime(c(120, 30), units = "mins")
  o_data_dur_edit <- PKNCAdata(
    PKNCAconc(d_conc_n, conc ~ time | ID, concu = "ng/mL", timeu = "hr"),
    PKNCAdose(d_dose_edit, dose ~ time | ID, duration = "dur", route = "route"),
    intervals = iv_n
  )
  expect_no_warning(
    counted_dur <- count_interval_calcs(update(res_n, o_data_dur_edit))
  )
  expect_identical(counted_dur$n_calls, 1L)
  expect_identical(counted_dur$value$data$dose$data$dur, c(2, 0.5))
  expect_equal(
    sort_results_by_cols(counted_dur$value, sort_cols),
    sort_results_by_cols(pk.nca(o_data_dur_edit), sort_cols),
    tolerance = 1e-12
  )
  df_dur <- as.data.frame(counted_dur$value)
  expect_equal(
    df_dur$PPORRES[df_dur$ID == 1L & df_dur$PPTESTCD == "ceoi"],
    6
  )
  expect_equal(
    df_dur$PPORRES[df_dur$ID == 2L & df_dur$PPTESTCD == "ceoi"],
    20
  )

  # Concentration difftime duration (e.g. urine collection duration)
  d_urine <- data.frame(
    ID = rep(1:2, each = 2L),
    time = rep(c(0, 2), 2L),
    conc = c(10, 5, 20, 10),
    vol = c(100, 100, 100, 100),
    dur = as.difftime(rep(c(120, 120), 2L), units = "mins")
  )
  iv_u <- data.frame(start = 0, end = 4, ae = TRUE, ermax = TRUE)
  o_data_u <- PKNCAdata(
    PKNCAconc(
      d_urine,
      conc ~ time | ID,
      volume = "vol",
      duration = "dur",
      amountu = "ng",
      timeu = "hr"
    ),
    intervals = iv_u
  )
  res_u <- pk.nca(o_data_u)

  expect_no_warning(
    expect_message(
      counted_u_same <- count_interval_calcs(update(res_u, o_data_u)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_u_same$n_calls, 0L)
  expect_identical(counted_u_same$value$data$conc$data$dur, c(2, 2, 2, 2))

  d_urine_edit <- d_urine
  d_urine_edit$dur <- as.difftime(c(60, 120, 120, 120), units = "mins")
  o_data_u_edit <- PKNCAdata(
    PKNCAconc(
      d_urine_edit,
      conc ~ time | ID,
      volume = "vol",
      duration = "dur",
      amountu = "ng",
      timeu = "hr"
    ),
    intervals = iv_u
  )
  expect_no_warning(
    counted_u_edit <- count_interval_calcs(update(res_u, o_data_u_edit))
  )
  expect_identical(counted_u_edit$n_calls, 1L)
  expect_identical(counted_u_edit$value$data$conc$data$dur, c(1, 2, 2, 2))
  expect_equal(
    sort_results_by_cols(counted_u_edit$value, sort_cols),
    sort_results_by_cols(pk.nca(o_data_u_edit), sort_cols),
    tolerance = 1e-12
  )
})

test_that("update() handles degenerate and sparse date-time inputs", {
  t0 <- as.POSIXct("2026-01-01 08:00:00", tz = "UTC")

  # Single-point ungrouped date-time profile
  d_pt <- data.frame(time = t0, conc = 5)
  iv_pt <- data.frame(start = 0, end = 2, cmax = TRUE)
  o_data_pt <- PKNCAdata(PKNCAconc(d_pt, conc ~ time), intervals = iv_pt)
  res_pt <- pk.nca(o_data_pt)
  expect_no_warning(
    expect_message(
      counted_pt_same <- count_interval_calcs(update(res_pt, o_data_pt)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_pt_same$n_calls, 0L)

  d_pt2 <- data.frame(time = t0, conc = 9)
  o_data_pt2 <- PKNCAdata(PKNCAconc(d_pt2, conc ~ time), intervals = iv_pt)
  expect_no_warning(
    counted_pt_edit <- count_interval_calcs(update(res_pt, o_data_pt2))
  )
  expect_identical(counted_pt_edit$n_calls, 1L)
  expect_equal(as.data.frame(counted_pt_edit$value)$PPORRES, 9)

  # Deleting all groups from date-time data aborts with pknca_error_no_results
  inp <- make_datetime_update_inputs()
  o_data_dt <- PKNCAdata(
    PKNCAconc(inp$conc, conc ~ time | ID),
    PKNCAdose(inp$dose, dose ~ time | ID),
    intervals = inp$intervals
  )
  res_dt <- pk.nca(o_data_dt)
  o_data_empty <- o_data_dt
  o_data_empty$conc$data <- o_data_empty$conc$data[0, , drop = FALSE]
  o_data_empty$dose$data <- o_data_empty$dose$data[0, , drop = FALSE]
  expect_error(
    update(res_dt, o_data_empty),
    class = "pknca_error_no_results",
    regexp = "deletion"
  )

  # Sparse date-time data: unchanged gives no recalculation; edited gives full
  d_sp_conc <- data.frame(
    treatment = rep(c("A", "B"), each = 4L),
    ID = seq_len(8L),
    time = rep(t0 + c(0, 0, 2, 2) * 3600, 2L),
    conc = c(0, 0, 10, 12, 0, 0, 20, 22),
    stringsAsFactors = FALSE
  )
  d_sp_dose <- data.frame(
    treatment = c("A", "B"),
    time = rep(t0, 2L),
    dose = c(100, 100),
    stringsAsFactors = FALSE
  )
  iv_sp <- data.frame(start = 0, end = 4, cmax = TRUE)
  o_sp <- PKNCAdata(
    PKNCAconc(d_sp_conc, conc ~ time | treatment + ID, sparse = TRUE),
    PKNCAdose(d_sp_dose, dose ~ time | treatment),
    intervals = iv_sp
  )
  res_sp <- pk.nca(o_sp)
  expect_no_warning(
    expect_message(
      counted_sp_same <- count_interval_calcs(update(res_sp, o_sp)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_sp_same$n_calls, 0L)

  d_sp_conc2 <- d_sp_conc
  d_sp_conc2$conc[3L] <- 16
  o_sp2 <- PKNCAdata(
    PKNCAconc(d_sp_conc2, conc ~ time | treatment + ID, sparse = TRUE),
    PKNCAdose(d_sp_dose, dose ~ time | treatment),
    intervals = iv_sp
  )
  expect_warning(
    res_sp_upd <- update(res_sp, o_sp2),
    class = "pknca_warning_full_recalculation",
    regexp = "sparse PK results are always recalculated in full"
  )
  expect_equal(as.data.frame(res_sp_upd), as.data.frame(pk.nca(o_sp2)))
})

record_warning_class <- function(cnd, acc) {
  acc$classes <- c(acc$classes, class(cnd)[1L])
  invokeRestart("muffleWarning")
}

capture_warning_classes <- function(expr) {
  acc <- new.env(parent = emptyenv())
  acc$classes <- character(0)
  value <- withCallingHandlers(
    expr,
    warning = purrr::partial(record_warning_class, acc = acc)
  )
  list(value = value, warnings = acc$classes)
}

build_pkncadata_in_fn <- function(d_conc,
                                  d_dose = NULL,
                                  conc_formula = NULL,
                                  dose_formula = NULL,
                                  intervals = NULL,
                                  options = list()) {
  if (is.null(conc_formula)) {
    conc_formula <- conc ~ time | ID
  }
  if (is.null(intervals)) {
    intervals <- data.frame(start = 0, end = 4, auclast = TRUE, cmax = TRUE)
  }
  o_conc <- PKNCAconc(d_conc, conc_formula)
  if (is.null(d_dose)) {
    return(PKNCAdata(o_conc, intervals = intervals, options = options))
  }
  if (is.null(dose_formula)) {
    dose_formula <- dose ~ time | ID
  }
  o_dose <- PKNCAdose(d_dose, dose_formula)
  PKNCAdata(o_conc, o_dose, intervals = intervals, options = options)
}

make_formula_in_fn <- function(rhs_time_only = FALSE) {
  if (rhs_time_only) {
    conc ~ time
  } else {
    conc ~ time | ID
  }
}

test_that("update() emits pknca_warning_interval_inconsistent_parameters once", {
  t0 <- as.POSIXct("2026-01-01 08:00:00", tz = "UTC")
  d_conc <- data.frame(
    ID = rep(1:2, each = 5L),
    time = rep(t0 + c(0, 1, 2, 12, 24) * 3600, 2L),
    conc = c(0, 10, 6, 3, 1, 0, 20, 12, 6, 2)
  )
  d_dose <- data.frame(ID = 1:2, time = rep(t0, 2L), dose = c(100, 100))
  iv <- data.frame(
    start = c(0, 0),
    end = c(24, Inf),
    auclast = c(TRUE, TRUE),
    ctrough = c(TRUE, TRUE)
  )
  o_data <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID),
      PKNCAdose(d_dose, dose ~ time | ID),
      intervals = iv
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  sort_cols <- c("ID", "start", "end", "PPTESTCD")

  pk_out <- capture_warning_classes(pk.nca(o_data))
  expect_identical(
    pk_out$warnings,
    "pknca_warning_interval_inconsistent_parameters"
  )
  res <- pk_out$value

  # Unchanged date-time data emit no warning
  expect_message(
    same_out <- capture_warning_classes(count_interval_calcs(update(res, o_data))),
    class = "pknca_message_no_changes"
  )
  expect_identical(same_out$warnings, character(0))
  expect_identical(same_out$value$n_calls, 0L)

  # Changing one subject's concentration emits the warning once and
  # recalculates only that subject's 2 intervals
  d_conc_edit <- d_conc
  d_conc_edit$conc[2L] <- 15
  o_data_edit <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc_edit, conc ~ time | ID),
      PKNCAdose(d_dose, dose ~ time | ID),
      intervals = iv
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  upd_out <- capture_warning_classes(
    count_interval_calcs(update(res, o_data_edit))
  )
  expect_identical(
    upd_out$warnings,
    "pknca_warning_interval_inconsistent_parameters"
  )
  expect_identical(upd_out$value$n_calls, 2L)
  res_full_edit <- suppressWarnings(
    pk.nca(o_data_edit),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  expect_equal(
    sort_results_by_cols(upd_out$value$value, sort_cols),
    sort_results_by_cols(res_full_edit, sort_cols),
    tolerance = 1e-12
  )

  # Full recalculation also emits the inconsistent-parameters warning once
  o_data_units <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc_edit, conc ~ time | ID),
      PKNCAdose(d_dose, dose ~ time | ID),
      intervals = iv,
      units = pknca_units_table(concu = "ng/mL", doseu = "mg", timeu = "hr")
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  full_out <- capture_warning_classes(update(res, o_data_units))
  expect_identical(
    full_out$warnings,
    c(
      "pknca_warning_full_recalculation",
      "pknca_warning_interval_inconsistent_parameters"
    )
  )

  # Date-time interval bounds with one changed concentration warn once
  iv_dt <- data.frame(
    start = c(t0, t0),
    end = as.POSIXct(c(as.numeric(t0) + 24 * 3600, Inf), origin = "1970-01-01", tz = "UTC"),
    auclast = c(TRUE, TRUE),
    ctrough = c(TRUE, TRUE)
  )
  o_data_dt <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc, conc ~ time | ID),
      PKNCAdose(d_dose, dose ~ time | ID),
      intervals = iv_dt
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  res_dt <- suppressWarnings(
    pk.nca(o_data_dt),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  o_data_dt_edit <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc_edit, conc ~ time | ID),
      PKNCAdose(d_dose, dose ~ time | ID),
      intervals = iv_dt
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  dt_upd_out <- capture_warning_classes(
    count_interval_calcs(update(res_dt, o_data_dt_edit))
  )
  expect_identical(
    dt_upd_out$warnings,
    "pknca_warning_interval_inconsistent_parameters"
  )
  expect_identical(dt_upd_out$value$n_calls, 2L)

  # Numeric times with inconsistent intervals also warn once on update()
  d_conc_num <- d_conc
  d_conc_num$time <- rep(c(0, 1, 2, 12, 24), 2L)
  d_dose_num <- data.frame(ID = 1:2, time = c(0, 0), dose = c(100, 100))
  o_data_num <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc_num, conc ~ time | ID),
      PKNCAdose(d_dose_num, dose ~ time | ID),
      intervals = iv
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  res_num <- suppressWarnings(
    pk.nca(o_data_num),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  d_conc_num_edit <- d_conc_num
  d_conc_num_edit$conc[2L] <- 15
  o_data_num_edit <- suppressWarnings(
    PKNCAdata(
      PKNCAconc(d_conc_num_edit, conc ~ time | ID),
      PKNCAdose(d_dose_num, dose ~ time | ID),
      intervals = iv
    ),
    classes = "pknca_warning_interval_inconsistent_parameters"
  )
  num_upd_out <- capture_warning_classes(
    count_interval_calcs(update(res_num, o_data_num_edit))
  )
  expect_identical(
    num_upd_out$warnings,
    "pknca_warning_interval_inconsistent_parameters"
  )
  expect_identical(num_upd_out$value$n_calls, 2L)
})

test_that("update() compares formulas by content across function calls", {
  d_conc <- data.frame(
    ID = rep(1:2, each = 4L),
    time = rep(c(0, 1, 2, 4), 2L),
    conc = c(0, 10, 6, 2, 0, 20, 12, 4)
  )
  d_dose <- data.frame(ID = 1:2, time = c(0, 0), dose = c(100, 100))
  sort_cols <- c("ID", "start", "end", "PPTESTCD")

  dat1 <- build_pkncadata_in_fn(d_conc, d_dose)
  dat2 <- build_pkncadata_in_fn(d_conc, d_dose)
  # Precondition: formula environments differ across calls
  expect_false(identical(dat1$conc$formula, dat2$conc$formula))
  expect_false(identical(dat1$dose$formula, dat2$dose$formula))
  expect_false(identical(dat1, dat2))

  res1 <- pk.nca(dat1)
  orig_conc_env <- environment(res1$data$conc$formula)
  orig_dose_env <- environment(res1$data$dose$formula)

  # Same function called twice gives pknca_message_no_changes with 0 calcs
  expect_no_warning(
    expect_message(
      counted_same <- count_interval_calcs(update(res1, dat2)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_same$n_calls, 0L)
  expect_identical(as.data.frame(counted_same$value), as.data.frame(res1))
  # Stored object keeps its original formula environments untouched
  expect_identical(environment(counted_same$value$data$conc$formula), orig_conc_env)
  expect_identical(environment(counted_same$value$data$dose$formula), orig_dose_env)
  expect_false(identical(orig_conc_env, emptyenv()))

  # One subject changed recalculates only that subject
  d_conc_edit <- d_conc
  d_conc_edit$conc[2L] <- 15
  dat_edit <- build_pkncadata_in_fn(d_conc_edit, d_dose)
  edit_conc_env <- environment(dat_edit$conc$formula)
  expect_no_warning(
    counted_one <- count_interval_calcs(update(res1, dat_edit))
  )
  expect_identical(counted_one$n_calls, 1L)
  expect_equal(
    sort_results_by_cols(counted_one$value, sort_cols),
    sort_results_by_cols(pk.nca(dat_edit), sort_cols),
    tolerance = 1e-12
  )
  df_one <- as.data.frame(counted_one$value)
  expect_equal(df_one$PPORRES[df_one$ID == 1L & df_one$PPTESTCD == "cmax"], 15)
  expect_equal(df_one$PPORRES[df_one$ID == 2L & df_one$PPTESTCD == "cmax"], 20)
  # Stored updated object keeps the new data's formula environment untouched
  expect_identical(environment(counted_one$value$data$conc$formula), edit_conc_env)
  expect_false(identical(edit_conc_env, emptyenv()))

  # Formula list-column in intervals kept via keep_interval_cols
  iv_f1 <- data.frame(start = 0, end = 4, cmax = TRUE)
  iv_f1$fcol <- I(list(make_formula_in_fn()))
  iv_f2 <- data.frame(start = 0, end = 4, cmax = TRUE)
  iv_f2$fcol <- I(list(make_formula_in_fn()))
  opts_keep <- list(keep_interval_cols = "fcol")
  dat_ivf1 <- build_pkncadata_in_fn(d_conc, d_dose, intervals = iv_f1, options = opts_keep)
  dat_ivf2 <- build_pkncadata_in_fn(d_conc, d_dose, intervals = iv_f2, options = opts_keep)
  expect_false(identical(dat_ivf1$intervals$fcol, dat_ivf2$intervals$fcol))
  res_ivf <- pk.nca(dat_ivf1)
  orig_iv_env <- environment(res_ivf$data$intervals$fcol[[1L]])
  expect_no_warning(
    expect_message(
      counted_ivf <- count_interval_calcs(update(res_ivf, dat_ivf2)),
      class = "pknca_message_no_changes"
    )
  )
  expect_identical(counted_ivf$n_calls, 0L)
  expect_identical(
    environment(counted_ivf$value$data$intervals$fcol[[1L]]),
    orig_iv_env
  )
  expect_false(identical(orig_iv_env, emptyenv()))

  # Different formula with the exact same data is a change (full recalculation)
  # 1. Different concentration formula column (identical numeric values)
  d_conc_two <- d_conc
  d_conc_two$conc2 <- d_conc_two$conc
  dat_c1 <- build_pkncadata_in_fn(
    d_conc_two,
    d_dose,
    conc_formula = conc ~ time | ID
  )
  dat_c2 <- build_pkncadata_in_fn(
    d_conc_two,
    d_dose,
    conc_formula = conc2 ~ time | ID
  )
  res_c1 <- pk.nca(dat_c1)
  expect_warning(
    counted_diff_conc <- count_interval_calcs(update(res_c1, dat_c2)),
    class = "pknca_warning_full_recalculation"
  )
  expect_identical(counted_diff_conc$n_calls, 2L)
  expect_identical(
    deparse(counted_diff_conc$value$data$conc$formula),
    "conc2 ~ time | ID"
  )

  # 2. Different dose formula with identical parsed columns (~ time | ID vs . ~ time | ID)
  dat_d1 <- build_pkncadata_in_fn(
    d_conc,
    d_dose,
    dose_formula = ~ time | ID
  )
  dat_d2 <- build_pkncadata_in_fn(
    d_conc,
    d_dose,
    dose_formula = . ~ time | ID
  )
  expect_identical(dat_d1$dose$columns, dat_d2$dose$columns)
  res_d1 <- pk.nca(dat_d1)
  expect_warning(
    counted_diff_dose <- count_interval_calcs(update(res_d1, dat_d2)),
    class = "pknca_warning_full_recalculation"
  )
  expect_identical(counted_diff_dose$n_calls, 2L)

  # 3. Different formula in intervals with the same data
  iv_f_diff <- data.frame(start = 0, end = 4, cmax = TRUE)
  iv_f_diff$fcol <- I(list(make_formula_in_fn(rhs_time_only = TRUE)))
  dat_iv_diff <- build_pkncadata_in_fn(
    d_conc,
    d_dose,
    intervals = iv_f_diff,
    options = opts_keep
  )
  expect_warning(
    counted_diff_iv <- count_interval_calcs(update(res_ivf, dat_iv_diff)),
    class = "pknca_warning_full_recalculation"
  )
  expect_identical(counted_diff_iv$n_calls, 2L)
})

test_that("strip_formula_envs() handles degenerate inputs without mutating", {
  expect_null(PKNCA:::strip_formula_envs(NULL))
  expect_identical(PKNCA:::strip_formula_envs(list()), list())
  expect_identical(PKNCA:::strip_formula_envs(NA), NA)
  expect_identical(PKNCA:::strip_formula_envs(1:3), 1:3)
  empty_df <- data.frame(a = numeric(0), b = character(0))
  expect_identical(PKNCA:::strip_formula_envs(empty_df), empty_df)

  lt <- as.POSIXlt("2026-01-01 08:00:00", tz = "UTC")
  expect_identical(PKNCA:::strip_formula_envs(lt), lt)

  f1 <- make_formula_in_fn()
  f2 <- make_formula_in_fn()
  orig_env <- environment(f1)
  expect_false(identical(f1, f2))

  lst1 <- list(a = 1, b = NULL, f = f1)
  lst2 <- list(a = 1, b = NULL, f = f2)
  s1 <- PKNCA:::strip_formula_envs(lst1)
  s2 <- PKNCA:::strip_formula_envs(lst2)
  expect_identical(s1, s2)
  expect_identical(names(s1), c("a", "b", "f"))
  expect_null(s1$b)
  expect_identical(environment(s1$f), emptyenv())
  expect_identical(environment(lst1$f), orig_env)

  df1 <- data.frame(x = 1)
  attr(df1, "formula") <- f1
  df2 <- data.frame(x = 1)
  attr(df2, "formula") <- f2
  expect_false(identical(df1, df2))
  expect_identical(
    PKNCA:::strip_formula_envs(df1),
    PKNCA:::strip_formula_envs(df2)
  )
  expect_identical(environment(attr(df1, "formula")), orig_env)
})

test_that("update() with units handles full-subject exclusion and empty recalculation", {
  d_conc <- data.frame(
    ID = c(1, 1, 1, 2, 2, 2),
    time = c(0, 1, 2, 0, 1, 2),
    conc = c(0, 10, 5, 0, 8, 4),
    excl = NA_character_
  )
  d_int <- data.frame(start = 0, end = 24, cmax = TRUE, auclast = TRUE)

  o_data_no_u <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | ID, exclude = "excl"),
    intervals = d_int
  )
  o_data_u <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | ID, exclude = "excl", concu = "ng/mL", timeu = "hr"),
    intervals = d_int
  )
  res_no_u <- pk.nca(o_data_no_u)
  res_u <- pk.nca(o_data_u)

  # Exclude all rows of subject 1; subject 2 remains with units intact
  d_excl1 <- d_conc
  d_excl1$excl[d_excl1$ID == 1] <- "bad"
  o_excl1_no_u <- PKNCAdata(
    PKNCAconc(d_excl1, conc ~ time | ID, exclude = "excl"),
    intervals = d_int
  )
  o_excl1_u <- PKNCAdata(
    PKNCAconc(d_excl1, conc ~ time | ID, exclude = "excl", concu = "ng/mL", timeu = "hr"),
    intervals = d_int
  )
  expect_warning(
    upd_no_u <- update(res_no_u, o_excl1_no_u),
    class = "pknca_warning_no_results"
  )
  expect_warning(
    upd_u <- update(res_u, o_excl1_u),
    class = "pknca_warning_no_results"
  )
  df_no_u <- as.data.frame(upd_no_u)
  df_u <- as.data.frame(upd_u)
  expect_identical(unique(df_u$ID), 2)
  expect_identical(df_u[, names(df_no_u), drop = FALSE], df_no_u)
  expect_identical(df_u$PPORRESU, c("hr*ng/mL", "ng/mL"))

  # Exclude all rows of both subjects; aborts with pknca_error_no_results
  d_excl_all <- d_conc
  d_excl_all$excl <- "bad"
  o_excl_all_u <- PKNCAdata(
    suppressWarnings(
      PKNCAconc(
        d_excl_all,
        conc ~ time | ID,
        exclude = "excl",
        concu = "ng/mL",
        timeu = "hr"
      )
    ),
    intervals = d_int
  )
  expect_error(
    expect_warning(update(res_u, o_excl_all_u), class = "pknca_warning_no_results"),
    class = "pknca_error_no_results"
  )
})

test_that("update does not re-warn for an unchanged undosed group with date-time input", {
  t0 <- as.POSIXct("2025-01-01 00:00:00", tz = "UTC")
  d_conc <- data.frame(
    subject = c(1, 1, 2, 2),
    time = t0 + c(0, 3600, 0, 3600),
    conc = c(10, 5, 20, 10)
  )
  d_dose <- data.frame(subject = 2, time = t0, dose = 100)
  iv <- data.frame(start = 0, end = 2, cmax = TRUE)
  o_data <- PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = iv
  )
  expect_warning(
    res_orig <- pk.nca(o_data),
    class = "pknca_warning_datetime_first_conc_reference"
  )

  d_conc_upd <- d_conc
  d_conc_upd$conc[3L] <- 30
  o_data_upd <- PKNCAdata(
    PKNCAconc(d_conc_upd, conc ~ time | subject),
    PKNCAdose(d_dose, dose ~ time | subject),
    intervals = iv
  )
  expect_no_warning(res_upd <- update(res_orig, data = o_data_upd))
  df_upd <- as.data.frame(res_upd)
  expect_equal(df_upd$PPORRES[df_upd$subject == 1], 10)
  expect_equal(df_upd$PPORRES[df_upd$subject == 2], 30)
})
