# A few common-tier parameters have no CDISC PKPARMCD equivalent at all (a
# sample count and clearances based on an interval AUC extrapolated to
# infinity -- CDISC assigns no PP parameter codes to these).  See the comments
# at their add.interval.col() registrations.  Listed here explicitly so a *new*
# common-tier parameter without a valid CT mapping fails the test below instead
# of being silently accepted.
known_cdisc_gap_common <- c(
  "count.conc",
  "cl.int.inf.obs",
  "cl.ivint.inf.obs"
)

# Map CDISC SDTM PKPARMCD (C85839) codes to their matching PKPARM (C85493)
# decode text via NCI term_code.
cdisc_pkparm_decode <- function() {
  ct <- cdiscdata::get_ct(type = "sdtm")
  pkparmcd <- ct[ct$codelist_code %in% "C85839", c("term_code", "term")]
  pkparm <- ct[ct$codelist_code %in% "C85493", c("term_code", "term")]
  ct_map <- merge(pkparmcd, pkparm, by = "term_code", suffixes = c("_cd", "_parm"))
  stats::setNames(ct_map$term_parm, ct_map$term_cd)
}

test_that("common-tier CDISC codes are valid PKPARMCD codes with matching decode text", {
  skip_if_not_installed("cdiscdata")

  decode <- cdisc_pkparm_decode()

  codes <- pknca_cdisc_codes()
  common <- codes[codes$tier %in% "common", ]
  to_check <- common[!(common$parameter %in% known_cdisc_gap_common), ]

  expect_true(nrow(to_check) > 0)
  expect_true(
    all(to_check$pptestcd_cdisc %in% names(decode)),
    info = paste(
      "Not in the CDISC PKPARMCD codelist:",
      paste(setdiff(to_check$pptestcd_cdisc, names(decode)), collapse = ", ")
    )
  )
  expect_equal(
    unname(decode[to_check$pptestcd_cdisc]),
    to_check$pptest_cdisc
  )
  expect_true(all(nchar(to_check$pptestcd_cdisc) <= 8))
  # in_ct agrees with the live CT check just performed by hand above
  expect_true(all(to_check$in_ct))

  # The documented exceptions really are gaps, not typos: confirm they are
  # still not in the current CT so this list stays honest as CT evolves.
  gap_rows <- common[common$parameter %in% known_cdisc_gap_common, ]
  expect_true(all(!(gap_rows$pptestcd_cdisc %in% names(decode))))
  expect_true(all(!gap_rows$in_ct))
})

test_that("every registered CDISC PPTESTCD is <=8 characters and PPTEST is <=40 characters", {
  codes <- pknca_cdisc_codes()
  # count.conc.measured is registered in R/exclude_nca.R, out of scope for
  # this change; tracked as a known violation so a *different* new violation
  # still fails loud.
  known_length_violation <- c("count.conc.measured", "count_conc_measured")
  to_check <- codes[!(codes$parameter %in% known_length_violation), ]
  # A parameter made by a rule (pknca_parameter_rules()) has no invented code:
  # until a controlled-terminology code is confirmed, its PPTESTCD is its name,
  # which may be longer than 8 characters
  rules <- pknca_parameter_rules()
  rule_members <-
    unlist(lapply(
      seq_len(nrow(rules)),
      function(i) paste0(rules$prefix[i], ".", strsplit(rules$bases[i], split = ", ", fixed = TRUE)[[1]])
    ))
  no_confirmed_code <- to_check$parameter %in% rule_members & to_check$pptestcd_cdisc == to_check$parameter
  # Only the six bases with no specific CDISC ratio term keep their parameter
  # name as PPTESTCD (for both ratio.* and mr.*)
  unmapped_ratio_bases <- c(
    "c0", "clast.obs", "cstart", "ceoi",
    "aucabove.predose.all", "aucabove.trough.all"
  )
  expect_setequal(
    unique(to_check$parameter[no_confirmed_code]),
    c(paste0("ratio.", unmapped_ratio_bases), paste0("mr.", unmapped_ratio_bases))
  )

  over_code <- to_check[nchar(to_check$pptestcd_cdisc) > 8 & !no_confirmed_code, c("parameter", "variant", "pptestcd_cdisc")]
  expect_equal(nrow(over_code), 0L, info = paste(capture.output(print(over_code)), collapse = "\n"))

  over_test <- to_check[nchar(to_check$pptest_cdisc) > 40, c("parameter", "variant", "pptest_cdisc")]
  expect_equal(nrow(over_test), 0L, info = paste(capture.output(print(over_test)), collapse = "\n"))
})

test_that("every registered parameter description is <=40 characters", {
  # add.interval.col() only warns about a long description when the package
  # loads, which no test sees
  descriptions <- vapply(get.interval.cols(), function(x) x$desc %||% NA_character_, FUN.VALUE = "")
  over_desc <- descriptions[!is.na(descriptions) & nchar(descriptions) > 40]
  expect_equal(length(over_desc), 0L, info = paste(names(over_desc), over_desc, sep = ": ", collapse = "\n"))
})

test_that("pknca_cdisc_codes() reflects the live registry", {
  codes <- pknca_cdisc_codes()
  expect_true(is.data.frame(codes))
  expect_setequal(
    names(codes),
    c("parameter", "tier", "variant", "pptestcd_cdisc", "pptest_cdisc", "in_ct")
  )
  expect_true("cmax" %in% codes$parameter)
  cmax_row <- codes[codes$parameter %in% "cmax", ]
  expect_equal(cmax_row$pptestcd_cdisc, "CMAX")

  # A route-keyed parameter expands into one row per route.
  cl_obs_rows <- codes[codes$parameter %in% "cl.inf.obs", ]
  expect_setequal(cl_obs_rows$variant, c("extravascular", "intravascular"))
  expect_setequal(cl_obs_rows$pptestcd_cdisc, c("CLFO", "CLO"))
})

test_that("pknca_cdisc_codes() flags CT membership when cdiscdata is installed", {
  skip_if_not_installed("cdiscdata")
  codes <- pknca_cdisc_codes()
  cmax_row <- codes[codes$parameter %in% "cmax", ]
  expect_true(cmax_row$in_ct)
})

test_that("pknca_cdisc_codes()'s in_ct is NA with a message when cdiscdata is unavailable", {
  local_mocked_bindings(
    requireNamespace = function(...) FALSE,
    .package = "base"
  )
  expect_message(
    ret <- pknca_cdisc_in_ct(c("CMAX", "not-a-real-code")),
    class = "pknca_message_cdiscdata_unavailable"
  )
  expect_equal(ret, c(NA, NA))
})

test_that("out_format = 'cdisc' maps default IV bolus parameters to plain CDISC codes", {
  d_conc <- data.frame(
    id = 1,
    time = c(0.25, 0.5, 1, 2, 4, 8),
    conc = c(80, 64, 41, 17, 3.4, 0.7)
  )
  d_dose <- data.frame(id = 1, time = 0, dose = 100)
  o_conc <- PKNCAconc(d_conc, conc ~ time | id)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular", duration = 0)
  o_res <- pk.nca(PKNCAdata(o_conc, o_dose))
  cdisc_req <- as.data.frame(o_res, filter_requested = TRUE, out_format = "cdisc")

  idx <- match(
    c("aucivlast", "aucivinf.obs", "aucivpext.inf.obs", "aucivpbext.inf.obs", "cl.iv.inf.obs"),
    cdisc_req$pknca_parameter
  )
  expect_false(anyNA(idx))
  expect_equal(
    cdisc_req$PPTESTCD[idx],
    c("AUCLST", "AUCIFO", "AUCPEO", "AUCPBEO", "CLO")
  )
  expect_equal(
    cdisc_req$PPTEST[idx],
    c(
      "AUC to Last Nonzero Conc",
      "AUC Infinity Obs",
      "AUC %Extrapolation Obs",
      "AUC %Back Extrapolation Obs",
      "Total CL Obs"
    )
  )

  # Uncommon C0-back-extrapolated counterparts share plain CDISC codes too
  codes <- pknca_cdisc_codes()
  expected_codes <- data.frame(
    parameter = c(
      "aucivall", "aucivinf.pred", "aucivpext.inf.pred", "cl.iv.inf.pred",
      "aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred",
      "aumcivlast", "aumcivinf.obs", "aumcivinf.pred",
      "vz.iv.inf.obs", "vz.iv.inf.pred"
    ),
    pptestcd_cdisc = c(
      "AUCALL", "AUCIFP", "AUCPEP", "CLP",
      "AUCINT", "AUCINT", "AUCINT", "AUCINT",
      "AUMCLST", "AUMCIFO", "AUMCIFP",
      "VZO", "VZP"
    ),
    pptest_cdisc = c(
      "AUC All", "AUC Infinity Pred", "AUC %Extrapolation Pred", "Total CL Pred",
      "AUC from T1 to T2", "AUC from T1 to T2", "AUC from T1 to T2", "AUC from T1 to T2",
      "AUMC to Last Nonzero Conc", "AUMC Infinity Obs", "AUMC Infinity Pred",
      "Vz Obs", "Vz Pred"
    ),
    stringsAsFactors = FALSE
  )
  matched <- codes[match(expected_codes$parameter, codes$parameter), ]
  expect_equal(matched$pptestcd_cdisc, expected_codes$pptestcd_cdisc)
  expect_equal(matched$pptest_cdisc, expected_codes$pptest_cdisc)
})

test_that("aumciv and vz.iv shared CDISC codes match cdiscdata CT decode text", {
  skip_if_not_installed("cdiscdata")

  decode <- cdisc_pkparm_decode()

  codes <- pknca_cdisc_codes()
  shared <- codes[codes$parameter %in% c(
    "aumcivlast", "aumcivinf.obs", "aumcivinf.pred",
    "vz.iv.inf.obs", "vz.iv.inf.pred"
  ), ]
  expect_equal(nrow(shared), 5L)
  expect_true(all(shared$in_ct))
  expect_equal(unname(decode[shared$pptestcd_cdisc]), shared$pptest_cdisc)
})

expected_ratio_cdisc_table <- function() {
  data.frame(
    base = c(
      "auclast", "aucivlast",
      "aucall", "aucivall",
      "aucinf.obs", "aucivinf.obs",
      "aucinf.pred", "aucivinf.pred",
      "aucint.last", "aucint.all", "aucint.inf.obs", "aucint.inf.pred",
      "aucivint.last", "aucivint.all", "aucivint.inf.obs", "aucivint.inf.pred",
      "cmax", "cmin",
      "cav.last", "cav.all", "cav.int.last", "cav.int.all",
      "cav.int.inf.obs", "cav.int.inf.pred",
      "cav.iv.last", "cav.iv.all", "cav.ivint.last", "cav.ivint.all",
      "cav.ivint.inf.obs", "cav.ivint.inf.pred",
      "ctrough", "ae"
    ),
    pptestcd = c(
      rep("RAAUCLST", 2L),
      rep("RAAUCALL", 2L),
      rep("RAAUCIFO", 2L),
      rep("RAAUCIFP", 2L),
      rep("RAAUCINT", 8L),
      "RACMAX", "RACMIN",
      rep("RACAVG", 12L),
      "RACTRGH", "RARECINT"
    ),
    pptest = c(
      rep("Ratio AUC to Last Nonzero Conc", 2L),
      rep("Ratio AUC All", 2L),
      rep("Ratio AUC Infinity Obs", 2L),
      rep("Ratio AUC Infinity Pred", 2L),
      rep("Ratio AUC from T1 to T2", 8L),
      "Ratio CMAX", "Ratio Min Conc",
      rep("Ratio Average Concentration", 12L),
      "Ratio Conc Trough", "Ratio Amt Rec from T1 to T2"
    ),
    stringsAsFactors = FALSE
  )
}

test_that("every ratio.* and mr.* CDISC mapping is enumerated and matches cdiscdata CT", {
  expected <- expected_ratio_cdisc_table()
  unmapped_bases <- c(
    "c0", "clast.obs", "cstart", "ceoi",
    "aucabove.predose.all", "aucabove.trough.all"
  )

  # All 38 rule bases are accounted for, with no overlap
  rules <- pknca_parameter_rules()
  all_bases <- strsplit(rules$bases[rules$prefix == "ratio"], ", ", fixed = TRUE)[[1L]]
  expect_setequal(c(expected$base, unmapped_bases), all_bases)
  expect_equal(intersect(expected$base, unmapped_bases), character(0))

  overrides <- PKNCA:::ratio_cdisc_overrides()
  expect_equal(names(overrides), expected$base)
  override_codes <- vapply(overrides, FUN = "[[", "pptestcd", FUN.VALUE = "")
  override_tests <- vapply(overrides, FUN = "[[", "pptest", FUN.VALUE = "")
  expect_equal(unname(override_codes), expected$pptestcd)
  expect_equal(unname(override_tests), expected$pptest)
  expect_true(all(nchar(override_codes) <= 8L))
  expect_true(all(nchar(override_tests) <= 40L))

  codes <- suppressMessages(pknca_cdisc_codes())
  for (prefix in c("ratio.", "mr.")) {
    mapped_params <- paste0(prefix, expected$base)
    mapped_rows <- codes[match(mapped_params, codes$parameter), ]
    expect_equal(mapped_rows$pptestcd_cdisc, expected$pptestcd, info = prefix)
    expect_equal(mapped_rows$pptest_cdisc, expected$pptest, info = prefix)

    unmapped_params <- paste0(prefix, unmapped_bases)
    unmapped_rows <- codes[match(unmapped_params, codes$parameter), ]
    expect_equal(unmapped_rows$pptestcd_cdisc, unmapped_params, info = prefix)
  }

  skip_if_not_installed("cdiscdata")

  decode <- cdisc_pkparm_decode()
  expect_true(
    all(expected$pptestcd %in% names(decode)),
    info = paste(
      "Not in the CDISC PKPARMCD codelist:",
      paste(setdiff(expected$pptestcd, names(decode)), collapse = ", ")
    )
  )
  expect_equal(unname(decode[expected$pptestcd]), expected$pptest)

  for (prefix in c("ratio.", "mr.")) {
    mapped_rows <- codes[match(paste0(prefix, expected$base), codes$parameter), ]
    expect_true(all(mapped_rows$in_ct), info = prefix)
    unmapped_rows <- codes[match(paste0(prefix, unmapped_bases), codes$parameter), ]
    expect_true(all(!unmapped_rows$in_ct), info = prefix)
  }
})

test_that("out_format = 'cdisc' emits published codes for newly mapped ratio.* and mr.* parameters", {
  d_conc <- data.frame(
    subject = 1,
    analyte = rep(c("parent", "metab"), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(1, 10, 8, 4, 2, 2, 20, 16, 8, 4),
    vol = rep(100, 10)
  )
  intervals <- data.frame(
    analyte = c("parent", "metab"),
    start = 0,
    end = 8,
    interval_id = c("par", NA),
    auclast = TRUE,
    aucall = TRUE,
    cmin = TRUE,
    ctrough = TRUE,
    cav.last = TRUE,
    ae = TRUE,
    clast.obs = TRUE,
    ratio.aucall = c(FALSE, TRUE),
    ratio.aucall_ref = c(NA, "par"),
    ratio.cmin = c(FALSE, TRUE),
    ratio.cmin_ref = c(NA, "par"),
    ratio.ctrough = c(FALSE, TRUE),
    ratio.ctrough_ref = c(NA, "par"),
    ratio.cav.last = c(FALSE, TRUE),
    ratio.cav.last_ref = c(NA, "par"),
    ratio.ae = c(FALSE, TRUE),
    ratio.ae_ref = c(NA, "par"),
    ratio.auclast = c(FALSE, TRUE),
    ratio.auclast_ref = c(NA, "par"),
    mr.auclast = c(FALSE, TRUE),
    mr.auclast_ref = c(NA, "par"),
    ratio.clast.obs = c(FALSE, TRUE),
    ratio.clast.obs_ref = c(NA, "par")
  )
  o_res <- suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | subject / analyte, volume = "vol"),
    intervals = intervals
  )))
  cdisc <- as.data.frame(o_res, filter_requested = TRUE, out_format = "cdisc")

  params <- c(
    "ratio.aucall", "ratio.cmin", "ratio.ctrough", "ratio.cav.last",
    "ratio.ae", "ratio.auclast", "mr.auclast", "ratio.clast.obs"
  )
  rows <- cdisc[match(params, cdisc$pknca_parameter), ]
  expect_equal(rows$pknca_parameter, params)
  expect_equal(
    rows$PPTESTCD,
    c(
      "RAAUCALL", "RACMIN", "RACTRGH", "RACAVG",
      "RARECINT", "RAAUCLST", "RAAUCLST", "ratio.clast.obs"
    )
  )
  expect_equal(
    rows$PPTEST,
    c(
      "Ratio AUC All",
      "Ratio Min Conc",
      "Ratio Conc Trough",
      "Ratio Average Concentration",
      "Ratio Amt Rec from T1 to T2",
      "Ratio AUC to Last Nonzero Conc",
      "Ratio AUC to Last Nonzero Conc",
      "Ratio of Clast to Reference"
    )
  )
  expect_equal(rows$PPORRES, rep(2, length(params)))
})

test_that("out_format = 'cdisc' keeps ratio.aucint.last and ratio.aucint.all apart under RAAUCINT", {
  d_conc <- data.frame(
    subject = 1,
    period = rep(c("reference", "test"), each = 5),
    time = rep(c(0, 1, 2, 4, 8), 2),
    conc = c(0, 10, 8, 4, 0, 0, 20, 16, 8, 0)
  )
  intervals <- data.frame(
    period = c("reference", "test"),
    start = 0,
    end = 8,
    interval_id = c("ref", NA),
    aucint.last = TRUE,
    aucint.all = TRUE,
    ratio.aucint.last = c(FALSE, TRUE),
    ratio.aucint.last_ref = c(NA, "ref"),
    ratio.aucint.all = c(FALSE, TRUE),
    ratio.aucint.all_ref = c(NA, "ref")
  )
  o_res <- suppressWarnings(pk.nca(PKNCAdata(
    PKNCAconc(d_conc, conc ~ time | period + subject),
    intervals = intervals
  )))
  cdisc <- as.data.frame(o_res, filter_requested = TRUE, out_format = "cdisc")
  ratio_rows <- cdisc[
    cdisc$pknca_parameter %in% c("ratio.aucint.last", "ratio.aucint.all"),
  ]
  expect_setequal(
    ratio_rows$pknca_parameter,
    c("ratio.aucint.last", "ratio.aucint.all")
  )
  expect_equal(ratio_rows$PPTESTCD, c("RAAUCINT", "RAAUCINT"))
  expect_equal(
    ratio_rows$PPTEST,
    c("Ratio AUC from T1 to T2", "Ratio AUC from T1 to T2")
  )
  expect_equal(ratio_rows$PPORRES, c(2, 2))
})

test_that("out_format = 'cdisc' keeps a plain and an IV bolus AUC sharing a code apart", {
  o_res <- pk.nca(PKNCAdata(
    PKNCAconc(
      data.frame(
        id = 1,
        time = c(0, 0.25, 0.5, 1, 2, 4, 8),
        conc = c(0, 80, 64, 41, 17, 3.4, 0.7)
      ),
      conc ~ time | id
    ),
    PKNCAdose(
      data.frame(id = 1, time = 0, dose = 100), dose ~ time | id,
      route = "intravascular", duration = 0
    ),
    intervals = data.frame(start = 0, end = Inf, auclast = TRUE, aucivlast = TRUE)
  ))
  cdisc <- as.data.frame(o_res, filter_requested = TRUE, out_format = "cdisc")
  expect_equal(sort(cdisc$pknca_parameter), c("aucivlast", "auclast"))
  expect_equal(cdisc$PPTESTCD, c("AUCLST", "AUCLST"))
  # aucivlast replaces the first segment from zero with one from C0
  expect_gt(
    cdisc$PPORRES[cdisc$pknca_parameter == "aucivlast"],
    cdisc$PPORRES[cdisc$pknca_parameter == "auclast"]
  )
  expect_true(all(is.na(cdisc$exclude)))
})

test_that("cdisc_value_variants() returns all variants and coerces fallback inputs", {
  expect_equal(PKNCA:::cdisc_value_variants("CMAX"), c(single = "CMAX"))
  expect_equal(
    PKNCA:::cdisc_value_variants(list(dense = "AUCLST", sparse = "SPARSEAL")),
    c(dense = "AUCLST", sparse = "SPARSEAL")
  )
  expect_equal(
    PKNCA:::cdisc_value_variants(list(route = list(extravascular = "CLFO", intravascular = "CLO"))),
    c(extravascular = "CLFO", intravascular = "CLO")
  )
  expect_equal(PKNCA:::cdisc_value_variants(NA), c(single = NA_character_))
  expect_equal(PKNCA:::cdisc_value_variants(42), c(single = "42"))
  expect_equal(PKNCA:::cdisc_value_variants(NULL), character(0))
})

test_that("every CT code in simple_param_registry keeps a published PPTEST text", {
  skip_if_not_installed("cdiscdata")

  codes <- pknca_cdisc_codes()
  simple_ct <- codes[
    codes$parameter %in% simple_param_registry$name & codes$in_ct,
  ]
  expect_gt(nrow(simple_ct), 0L)
  expect_true(
    all(simple_ct$pptestcd_cdisc %in% names(simple_cdisc_texts)),
    info = paste(
      "CT codes missing from simple_cdisc_texts:",
      paste(
        setdiff(simple_ct$pptestcd_cdisc, names(simple_cdisc_texts)),
        collapse = ", "
      )
    )
  )
  expect_equal(
    simple_ct$pptest_cdisc,
    unname(simple_cdisc_texts[simple_ct$pptestcd_cdisc])
  )
})

test_that("every CT code in auc_param_registry keeps a published PPTEST text", {
  skip_if_not_installed("cdiscdata")

  codes <- pknca_cdisc_codes()
  auc_ct <- codes[
    codes$parameter %in% auc_param_registry$name & codes$in_ct,
  ]
  expect_gt(nrow(auc_ct), 0L)
  expect_true(
    all(auc_ct$pptestcd_cdisc %in% names(auc_cdisc_texts)),
    info = paste(
      "CT codes missing from auc_cdisc_texts:",
      paste(
        setdiff(auc_ct$pptestcd_cdisc, names(auc_cdisc_texts)),
        collapse = ", "
      )
    )
  )
  expect_equal(
    auc_ct$pptest_cdisc,
    unname(auc_cdisc_texts[auc_ct$pptestcd_cdisc])
  )
})
