# Serial sacrifice:  three animals at each time
d_boot_serial <-
  data.frame(
    time = rep(c(0, 1, 2, 4, 8, 24), each = 3),
    conc = c(0, 0, 0, 5, 6, 4, 8, 7, 9, 6, 5, 7, 3, 2.5, 3.5, 0.6, 0.4, 0.5)
  )
d_boot_serial$animal <- seq_len(nrow(d_boot_serial))

# Batch design:  two batches of three animals, each sampled at three times
d_boot_batch <-
  data.frame(
    animal = rep(1:6, each = 3),
    time = c(rep(c(0, 2, 8), 3), rep(c(1, 4, 24), 3)),
    conc = c(0, 8, 3,  0, 7, 2.5,  0, 9, 3.5,  5, 6, 0.6,  6, 5, 0.4,  4, 7, 0.5)
  )

# Crossover:  each animal receives both treatments at one time
d_boot_crossover <-
  rbind(
    data.frame(d_boot_serial, treatment = "R"),
    data.frame(time = d_boot_serial$time, conc = d_boot_serial$conc*1.1, animal = d_boot_serial$animal, treatment = "T")
  )

test_that("sparse_bootstrap() checks its input", {
  o_dense <- PKNCAconc(d_boot_serial, conc ~ time | animal)
  expect_error(sparse_bootstrap(o_dense), class = "pknca_error_bootstrap_not_sparse")
  o_sparse <- PKNCAconc(d_boot_serial, conc ~ time | animal, sparse = TRUE)
  expect_error(sparse_bootstrap(o_sparse, n_boot = 0), regexp = "n_boot")
  expect_error(sparse_bootstrap(o_sparse, paired = "animal"), regexp = "paired")
  o_boot <- sparse_bootstrap(o_sparse, n_boot = 2, seed = 1)
  expect_error(sparse_bootstrap(o_boot), class = "pknca_error_bootstrap_already")
  d_clash <- d_boot_serial
  d_clash$bootstrap <- 1
  expect_error(
    sparse_bootstrap(PKNCAconc(d_clash, conc ~ time | animal, sparse = TRUE)),
    class = "pknca_error_bootstrap_column_exists"
  )
})

test_that("sparse_bootstrap() keeps the original data and resamples within each time", {
  o_sparse <- PKNCAconc(d_boot_serial, conc ~ time | animal, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_sparse, n_boot = 5, seed = 2)
  d <- o_boot$data_sparse
  expect_equal(unique(d$bootstrap), c("original", paste0("bootstrap", 1:5)))
  expect_equal(o_boot$bootstrap, list(n_boot = 5, seed = 2, paired = NULL, replicate_col = "bootstrap", subject = "animal"))
  expect_equal(o_boot$columns$groups$group_vars, c("bootstrap", "bootstrap_subject"))
  expect_equal(o_boot$columns$subject, "bootstrap_subject")
  expect_true(is_sparse_pk(o_boot))
  # The original data are unchanged
  original <- d[d$bootstrap == "original", ]
  expect_equal(original[, c("time", "conc", "animal")], d_boot_serial, ignore_attr = TRUE)
  for (current in paste0("bootstrap", 1:5)) {
    replicate <- d[d$bootstrap == current, ]
    # Three draws at each time, each from an animal sampled at that time
    expect_equal(as.vector(table(replicate$time)), rep(3, 6))
    expect_equal(replicate$time, d_boot_serial$time[match(replicate$animal, d_boot_serial$animal)])
    expect_equal(replicate$conc, d_boot_serial$conc[match(replicate$animal, d_boot_serial$animal)])
    # A repeated draw is a separate animal
    expect_equal(anyDuplicated(replicate$bootstrap_subject), 0L)
  }
})

test_that("sparse_bootstrap() is reproducible and restores the random number state", {
  o_sparse <- PKNCAconc(d_boot_serial, conc ~ time | animal, sparse = TRUE)
  set.seed(10)
  expected_next <- stats::runif(1)
  set.seed(10)
  o_boot1 <- sparse_bootstrap(o_sparse, n_boot = 3, seed = 5)
  expect_equal(stats::runif(1), expected_next)
  o_boot2 <- sparse_bootstrap(o_sparse, n_boot = 3, seed = 5)
  expect_equal(o_boot1$data_sparse, o_boot2$data_sparse)
  expect_false(identical(o_boot1$data_sparse, sparse_bootstrap(o_sparse, n_boot = 3, seed = 6)$data_sparse))
  # Without a seed, one is drawn from the session and stored
  set.seed(11)
  o_boot_auto <- sparse_bootstrap(o_sparse, n_boot = 3)
  expect_true(is.numeric(o_boot_auto$bootstrap$seed))
  expect_equal(
    o_boot_auto$data_sparse,
    sparse_bootstrap(o_sparse, n_boot = 3, seed = o_boot_auto$bootstrap$seed)$data_sparse
  )
})

test_that("sparse_bootstrap() keeps each animal's samples together in a batch design", {
  o_sparse <- PKNCAconc(d_boot_batch, conc ~ time | animal, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_sparse, n_boot = 10, seed = 3)
  d <- o_boot$data_sparse[o_boot$data_sparse$bootstrap != "original", ]
  for (current_subject in unique(paste(d$bootstrap, d$bootstrap_subject))) {
    rows <- d[paste(d$bootstrap, d$bootstrap_subject) == current_subject, ]
    # All three samples of one animal
    expect_equal(rows$time, d_boot_batch$time[d_boot_batch$animal == rows$animal[1]])
  }
  # Three animals from each batch in every replicate
  for (current in unique(d$bootstrap)) {
    animals <- unique(d$bootstrap_subject[d$bootstrap == current])
    original_animal <- as.integer(sub("_[0-9]+$", "", animals))
    expect_equal(sum(original_animal <= 3), 3)
    expect_equal(sum(original_animal > 3), 3)
  }
})

test_that("sparse_bootstrap() resamples paired groups together and others independently", {
  o_sparse <- PKNCAconc(d_boot_crossover, conc ~ time | treatment + animal, sparse = TRUE)
  paired <- sparse_bootstrap(o_sparse, n_boot = 10, seed = 4, paired = "treatment")
  d <- paired$data_sparse[paired$data_sparse$bootstrap != "original", ]
  # Each drawn animal brings both treatments
  for (current in unique(d$bootstrap)) {
    replicate <- d[d$bootstrap == current, ]
    expect_equal(
      sort(replicate$animal[replicate$treatment == "R"]),
      sort(replicate$animal[replicate$treatment == "T"])
    )
  }
  # Without pairing, the treatments are drawn separately
  independent <- sparse_bootstrap(o_sparse, n_boot = 10, seed = 4)
  d <- independent$data_sparse[independent$data_sparse$bootstrap != "original", ]
  same_draws <- logical()
  for (current in unique(d$bootstrap)) {
    same_draws[current] <-
      identical(
        sort(d$animal[d$bootstrap == current & d$treatment == "R"]),
        sort(d$animal[d$bootstrap == current & d$treatment == "T"])
      )
  }
  expect_false(all(same_draws))
})

test_that("sparse_bootstrap() resamples analytes together", {
  d_analytes <-
    rbind(
      data.frame(d_boot_serial, analyte = "parent"),
      data.frame(time = d_boot_serial$time, conc = d_boot_serial$conc/2, animal = d_boot_serial$animal, analyte = "metabolite")
    )
  o_sparse <- PKNCAconc(d_analytes, conc ~ time | animal/analyte, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_sparse, n_boot = 5, seed = 7)
  expect_equal(o_boot$columns$groups$group_analyte, "analyte")
  d <- o_boot$data_sparse[o_boot$data_sparse$bootstrap != "original", ]
  for (current in unique(d$bootstrap)) {
    replicate <- d[d$bootstrap == current, ]
    expect_equal(
      sort(replicate$bootstrap_subject[replicate$analyte == "parent"]),
      sort(replicate$bootstrap_subject[replicate$analyte == "metabolite"])
    )
  }
})

test_that("pk.nca() results of a sparse bootstrap are their own class", {
  o_sparse <- PKNCAconc(d_boot_serial, conc ~ time | animal, sparse = TRUE)
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE)
  o_nca_boot <- suppressMessages(pk.nca(PKNCAdata(sparse_bootstrap(o_sparse, n_boot = 2, seed = 1), intervals = d_intervals)))
  expect_s3_class(o_nca_boot, c("PKNCAresults_sparse_bootstrap", "PKNCAresults"), exact = FALSE)
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_sparse, intervals = d_intervals)))
  expect_false(inherits(o_nca, "PKNCAresults_sparse_bootstrap"))
})

test_that("summary() of a sparse bootstrap summarizes the replicates like subjects", {
  o_sparse <- PKNCAconc(d_boot_serial, conc ~ time | animal, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_sparse, n_boot = 30, seed = 8)
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE)
  o_nca_boot <- suppressMessages(pk.nca(PKNCAdata(o_boot, intervals = d_intervals)))
  result <- summary(o_nca_boot)
  values <- as.data.frame(o_nca_boot)
  auclast_boot <- values$PPORRES[values$PPTESTCD == "auclast" & values$bootstrap != "original"]
  # N is the number of animals in the study, not the number of replicates
  expect_equal(result$N, "18")
  # The registered summary of auclast (geometric mean and CV) over the
  # replicates, without the original data
  expect_equal(
    result$auclast,
    sprintf(
      "%s [%s]",
      roundingSummarize(business.geomean(auclast_boot), "auclast"),
      roundingSummarize(business.geocv(auclast_boot), "auclast")
    )
  )
  # The standard errors of single replicates are not summarized
  expect_false(any(grepl("_se|_df", names(result))))
  expect_match(attr(result, "caption"), "N: number of animals in the study; summarized over 30 bootstrap replicates (seed 8)", fixed = TRUE)
  expect_s3_class(result, "summary_PKNCAresults")
  # N follows the groups, as for dense data
  expect_equal(names(result)[1:3], c("start", "end", "N"))
  # summarize_n = FALSE leaves N out
  result_no_n <- summary(o_nca_boot, summarize_n = FALSE)
  expect_false("N" %in% names(result_no_n))
  expect_equal(result_no_n$auclast, result$auclast)

  # With groups, N counts the animals in each group
  o_crossover <- PKNCAconc(d_boot_crossover, conc ~ time | treatment + animal, sparse = TRUE)
  o_nca_crossover <-
    suppressMessages(pk.nca(PKNCAdata(sparse_bootstrap(o_crossover, n_boot = 5, seed = 3), intervals = d_intervals)))
  result_crossover <- summary(o_nca_crossover)
  expect_equal(result_crossover$treatment, c("R", "T"))
  expect_equal(result_crossover$N, c("18", "18"))
  # Dropping the treatment as well counts the animals of each unpaired
  # treatment, which may reuse identifiers for different animals...
  result_pooled <- summary(o_nca_crossover, drop_group = "treatment")
  expect_false("treatment" %in% names(result_pooled))
  expect_equal(result_pooled$N, "36")
  # ... and each animal once when the treatments are paired
  o_nca_paired <-
    suppressMessages(pk.nca(PKNCAdata(sparse_bootstrap(o_crossover, n_boot = 5, seed = 3, paired = "treatment"), intervals = d_intervals)))
  expect_equal(summary(o_nca_paired, drop_group = "treatment")$N, "18")
})

test_that("be_assess() of a sparse bootstrap gives the percentile interval of the ratio", {
  o_sparse <- PKNCAconc(d_boot_crossover, conc ~ time | treatment + animal, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_sparse, n_boot = 40, seed = 9, paired = "treatment")
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE)
  o_nca_boot <- suppressMessages(pk.nca(PKNCAdata(o_boot, intervals = d_intervals)))
  expect_warning(
    result <- be_assess(o_nca_boot, reference_col = "treatment", reference_value = "R", endpoints = "auclast", alpha = 0.2),
    class = "pknca_warning_be_units_missing"
  )
  expect_s3_class(result, "be_assess")
  expect_true("units" %in% names(result))
  expect_identical(result$units, NA_character_)
  expect_identical(format(result)$units, NA_character_)
  expect_output(print(result), "auclast")
  values <- as.data.frame(o_nca_boot)
  values <- values[values$PPTESTCD == "auclast", ]
  test <- values[values$treatment == "T", ]
  reference <- values[values$treatment == "R", ]
  ratio <- test$PPORRES/reference$PPORRES[match(test$bootstrap, reference$bootstrap)]
  is_original <- test$bootstrap == "original"
  expect_equal(nrow(result), 1)
  expect_equal(result$endpoint, "auclast")
  expect_equal(result$test, "T")
  # The same 18 animals receive both treatments
  expect_equal(result$n, 18)
  expect_equal(result$design, "crossover")
  expect_equal(result$model_type, "bootstrap")
  expect_equal(result$gm_reference, reference$PPORRES[reference$bootstrap == "original"])
  expect_equal(result$gmr_percent, 100*ratio[is_original])
  # alpha = 0.2 gives the 10th and 90th percentiles
  expect_equal(c(result$ci_lower, result$ci_upper), 100*unname(stats::quantile(ratio[!is_original], c(0.1, 0.9))))
  expect_equal(c(result$limit_lower, result$limit_upper), c(80, 125))
  # The test is 1.1 times the reference in every animal, and the animals are
  # drawn together, so every replicate ratio is 1.1 and the products pass
  expect_equal(c(result$ci_lower, result$ci_upper), c(110, 110))
  expect_true(result$pass)
  expect_match(attr(result, "caption"), "percentile interval of 40 of 40 replicates", fixed = TRUE)
  # No regulatory decision with the descriptive framework
  descriptive <- suppressWarnings(be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast", regulator = "descriptive"))
  expect_false("pass" %in% names(descriptive))
  expect_identical(descriptive$units, NA_character_)
  # Reference scaling needs within-subject variability
  expect_error(
    be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast", regulator = "EMA"),
    class = "pknca_error_be_bootstrap_scaled"
  )
  expect_error(
    be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast", model_type = "lmer"),
    class = "pknca_error_be_bootstrap_model_type"
  )
  expect_error(
    be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast", subject = "animal"),
    class = "pknca_error_be_bootstrap_argument"
  )
  expect_error(
    be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast", heteroscedastic = TRUE),
    class = "pknca_error_be_bootstrap_argument"
  )
  # Only the expanding-limits frameworks widen limits.
  expect_error(
    be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast", widen_endpoints = "auclast"),
    class = "pknca_error_be_widen_endpoints_not_abel"
  )
  expect_error(
    be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast", widen_default = FALSE),
    class = "pknca_error_be_widen_endpoints_not_abel"
  )
  expect_error(be_assess(o_nca_boot, "treatment", "X", endpoints = "auclast"), class = "pknca_error_be_dataset_ref_not_found")
  expect_error(be_assess(o_nca_boot, "bootstrap", "original", endpoints = "auclast"), regexp = "reference_col")
  # be_compare() keeps the frameworks that apply
  compared <- suppressWarnings(be_compare(o_nca_boot, "treatment", "R", endpoints = "auclast", regulators = c("ABE", "EMA")))
  expect_equal(compared$regulator, "ABE")
  expect_identical(compared$units, NA_character_)
})

test_that("be_assess() of a sparse bootstrap counts a parallel design's groups separately", {
  # Parallel groups whose animal identifiers repeat between treatments
  o_sparse <- PKNCAconc(d_boot_crossover, conc ~ time | treatment + animal, sparse = TRUE)
  o_nca_boot <-
    suppressMessages(pk.nca(PKNCAdata(
      sparse_bootstrap(o_sparse, n_boot = 20, seed = 10),
      intervals = data.frame(start = 0, end = 24, auclast = TRUE)
    )))
  result <- suppressWarnings(be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast"))
  expect_equal(result$n, 36)
  expect_equal(result$design, "parallel")
  # Independent resampling gives replicate ratios that vary
  expect_true(result$ci_lower < 110 && result$ci_upper > 110)
})

test_that("be_assess() of a sparse bootstrap needs one level of the other groups and one interval", {
  d_two_studies <- rbind(data.frame(d_boot_crossover, study = 1), data.frame(d_boot_crossover, study = 2))
  o_sparse <- PKNCAconc(d_two_studies, conc ~ time | study + treatment + animal, sparse = TRUE)
  o_nca_boot <-
    suppressMessages(pk.nca(PKNCAdata(
      sparse_bootstrap(o_sparse, n_boot = 2, seed = 11),
      intervals = data.frame(start = 0, end = c(8, 24), auclast = TRUE)
    )))
  expect_error(
    be_assess(o_nca_boot, "treatment", "R", endpoints = "auclast"),
    class = "pknca_error_be_bootstrap_groups"
  )
  o_nca_one_study <- dplyr::filter(o_nca_boot, study == 1)
  expect_error(
    be_assess(o_nca_one_study, "treatment", "R", endpoints = "auclast"),
    class = "pknca_error_be_bootstrap_intervals"
  )
})

test_that("sparse_bootstrap() combines with PKNCAdose without multiplying rows", {
  d_dose <- data.frame(animal = unique(d_boot_serial$animal), dose = 100, time = 0)
  o_conc <- PKNCAconc(d_boot_serial, conc ~ time | animal, sparse = TRUE)
  o_dose <- PKNCAdose(d_dose, dose ~ time | animal, route = "intravascular")
  o_boot <- sparse_bootstrap(o_conc, n_boot = 3, seed = 1)
  d_intervals <-
    data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE, cl.last = TRUE)

  # Without units: builds and runs once per replicate (n_boot + 1 = 4)
  o_data <- PKNCAdata(o_boot, o_dose, intervals = d_intervals)
  expect_null(o_data$units)
  o_nca <- suppressMessages(pk.nca(o_data))
  df_nca <- as.data.frame(o_nca)
  param_counts <- table(df_nca$PPTESTCD)
  expect_equal(as.integer(param_counts), rep(4L, length(param_counts)))
  expect_setequal(
    names(param_counts),
    c("auclast", "auclast_se", "auclast_df", "cmax", "cl.last")
  )
  # Mean profile is (0, 5, 8, 6, 3, 0.5) at times (0, 1, 2, 4, 8, 24):
  # linear AUClast = 2.5 + 6.5 + 14 + 18 + 28 = 69, so CL = 100 / 69
  orig <- df_nca[df_nca$bootstrap == "original", ]
  expect_equal(orig$PPORRES[orig$PPTESTCD == "auclast"], 69, tolerance = 1e-12)
  expect_equal(orig$PPORRES[orig$PPTESTCD == "cl.last"], 100 / 69, tolerance = 1e-12)
  # Every bootstrap replicate receives dose = 100
  boot_auclast <- df_nca$PPORRES[df_nca$PPTESTCD == "auclast" & df_nca$bootstrap != "original"]
  boot_cl <- df_nca$PPORRES[df_nca$PPTESTCD == "cl.last" & df_nca$bootstrap != "original"]
  expect_equal(boot_cl, 100 / boot_auclast, tolerance = 1e-12)

  # With an explicit units table: same row counts and values
  u <- pknca_units_table(concu = "ng/mL", doseu = "mg", amountu = "mg", timeu = "h")
  o_data_u <- PKNCAdata(o_boot, o_dose, intervals = d_intervals, units = u)
  df_u <- as.data.frame(suppressMessages(pk.nca(o_data_u)))
  expect_equal(as.integer(table(df_u$PPTESTCD)), rep(4L, 5L))
  expect_equal(
    df_u$PPORRES[df_u$bootstrap == "original" & df_u$PPTESTCD == "cl.last"],
    100 / 69,
    tolerance = 1e-12
  )

  # With auto-generated intervals (intervals omitted): each replicate matches
  # the non-bootstrap parameter set without 18x multiplication
  o_data_auto <- PKNCAdata(o_boot, o_dose)
  df_auto <- as.data.frame(suppressMessages(pk.nca(o_data_auto)))
  df_auto_base <- as.data.frame(suppressMessages(pk.nca(PKNCAdata(o_conc, o_dose))))
  expect_equal(nrow(df_auto), 4L * nrow(df_auto_base))
  expect_equal(
    as.integer(table(df_auto$bootstrap)),
    rep(nrow(df_auto_base), 4L)
  )
  expect_equal(
    as.integer(table(df_auto$PPTESTCD)["aucivlast"]),
    4L
  )
})

test_that("sparse_bootstrap() with PKNCAdose carries per-stratum doses, units, and exclusions", {
  d_conc <-
    rbind(
      data.frame(d_boot_serial, trt = "low"),
      data.frame(d_boot_serial, trt = "high")
    )
  d_conc$excl <- NA_character_
  # Exclude one of the three time = 1 samples in the low arm (values 6, 4 remain, mean 5 -> unchanged;
  # exclude the 6 so values 5, 4 remain, mean 4.5, shifting AUClast by -0.5)
  d_conc$excl[d_conc$trt == "low" & d_conc$time == 1 & d_conc$conc == 6] <- "outlier"
  d_dose <-
    rbind(
      data.frame(animal = unique(d_boot_serial$animal), trt = "low", dose = 100, time = 0, doseu = "mg"),
      data.frame(animal = unique(d_boot_serial$animal), trt = "high", dose = 200, time = 0, doseu = "ug")
    )
  o_conc <-
    PKNCAconc(
      d_conc, conc ~ time | trt + animal,
      exclude = "excl", sparse = TRUE, concu = "ng/mL", timeu = "h"
    )
  o_dose <-
    PKNCAdose(
      d_dose, dose ~ time | trt + animal,
      route = "extravascular", doseu = "doseu"
    )
  o_boot <- sparse_bootstrap(o_conc, n_boot = 3, seed = 2)
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE, cl.last = TRUE)
  o_data <- PKNCAdata(o_boot, o_dose, intervals = d_intervals)
  o_nca <- suppressMessages(pk.nca(o_data))
  df_nca <- as.data.frame(o_nca)
  # 2 strata x 4 replicates = 8 rows per parameter
  expect_equal(as.integer(table(df_nca$PPTESTCD)), rep(8L, 4L))
  # Original low arm: time = 1 mean is 4.5 instead of 5, reducing [0,2] AUC by 0.5 to 68.5
  orig_low <- df_nca[df_nca$trt == "low" & df_nca$bootstrap == "original", ]
  orig_high <- df_nca[df_nca$trt == "high" & df_nca$bootstrap == "original", ]
  expect_equal(orig_low$PPORRES[orig_low$PPTESTCD == "auclast"], 68.5, tolerance = 1e-12)
  expect_equal(orig_low$PPORRES[orig_low$PPTESTCD == "cl.last"], 100 / 68.5, tolerance = 1e-12)
  expect_equal(orig_low$PPORRESU[orig_low$PPTESTCD == "cl.last"], "mg/(h*ng/mL)")
  expect_equal(orig_high$PPORRES[orig_high$PPTESTCD == "auclast"], 69, tolerance = 1e-12)
  expect_equal(orig_high$PPORRES[orig_high$PPTESTCD == "cl.last"], 200 / 69, tolerance = 1e-12)
  expect_equal(orig_high$PPORRESU[orig_high$PPTESTCD == "cl.last"], "ug/(h*ng/mL)")
})

test_that("sparse_bootstrap() handles a subject column outside the formula and validates subject", {
  # Grouped with subject outside the formula
  o_conc <-
    PKNCAconc(
      d_boot_crossover, conc ~ time | treatment,
      subject = "animal", sparse = TRUE, concu = "ng/mL", timeu = "h"
    )
  d_dose <-
    rbind(
      data.frame(animal = unique(d_boot_serial$animal), treatment = "R", dose = 100, time = 0),
      data.frame(animal = unique(d_boot_serial$animal), treatment = "T", dose = 100, time = 0)
    )
  o_dose <-
    PKNCAdose(
      d_dose, dose ~ time | treatment + animal,
      route = "extravascular", doseu = "mg"
    )
  o_boot <- sparse_bootstrap(o_conc, n_boot = 5, seed = 4, paired = "treatment")
  expect_equal(o_boot$columns$groups$group_vars, c("treatment", "bootstrap"))
  expect_equal(o_boot$columns$subject, "bootstrap_subject")
  expect_equal(o_boot$bootstrap$subject, "animal")
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE, cl.last = TRUE)
  o_nca <- suppressMessages(pk.nca(PKNCAdata(o_boot, o_dose, intervals = d_intervals)))
  df_nca <- as.data.frame(o_nca)
  # 2 treatments x (5 + 1) replicates = 12 rows per parameter
  expect_equal(as.integer(table(df_nca$PPTESTCD)), rep(12L, 4L))
  expect_equal(
    df_nca$PPORRES[df_nca$treatment == "R" & df_nca$bootstrap == "original" & df_nca$PPTESTCD == "cl.last"],
    100 / 69,
    tolerance = 1e-12
  )
  s <- summary(o_nca)
  expect_equal(s$treatment, c("R", "T"))
  expect_equal(s$N, c("18", "18"))
  be_res <- be_assess(o_nca, reference_col = "treatment", reference_value = "R", endpoints = "auclast")
  expect_equal(be_res$n, 18)
  expect_equal(be_res$gmr_percent, 110, tolerance = 1e-12)
  expect_identical(be_res$units, "h*ng/mL")

  # Ungrouped with subject outside the formula
  o_ungrp <- PKNCAconc(d_boot_serial, conc ~ time, subject = "animal", sparse = TRUE)
  o_boot_ungrp <- sparse_bootstrap(o_ungrp, n_boot = 3, seed = 5)
  expect_equal(o_boot_ungrp$columns$groups$group_vars, "bootstrap")
  expect_equal(o_boot_ungrp$columns$subject, "bootstrap_subject")
  o_dose_ungrp <-
    PKNCAdose(
      data.frame(animal = unique(d_boot_serial$animal), dose = 100, time = 0),
      dose ~ time | animal
    )
  o_nca_ungrp <-
    suppressMessages(pk.nca(PKNCAdata(o_boot_ungrp, o_dose_ungrp, intervals = d_intervals)))
  expect_equal(as.integer(table(as.data.frame(o_nca_ungrp)$PPTESTCD)), rep(4L, 4L))
  expect_equal(summary(o_nca_ungrp)$N, "18")

  # Missing subject column aborts with a classed error
  d_single <- data.frame(time = c(0, 1, 2), conc = c(0, 5, 2))
  o_no_subj <- PKNCAconc(d_single, conc ~ time, sparse = TRUE)
  expect_error(
    sparse_bootstrap(o_no_subj, n_boot = 2, seed = 1),
    class = "pknca_error_sparse_bootstrap_subject"
  )

  # Subject column in the analyte slot aborts with a classed error
  d_ana <- data.frame(d_boot_serial, trt = "A")
  o_ana_subj <- PKNCAconc(d_ana, conc ~ time | trt / animal, subject = "animal", sparse = TRUE)
  expect_error(
    sparse_bootstrap(o_ana_subj, n_boot = 2, seed = 1),
    class = "pknca_error_sparse_bootstrap_subject"
  )
})

test_that("sparse_bootstrap() applies per-stratum doses to every replicate", {
  d_conc <-
    rbind(
      data.frame(d_boot_serial, trt = "low"),
      data.frame(d_boot_serial, trt = "high")
    )
  d_dose <-
    rbind(
      data.frame(animal = unique(d_boot_serial$animal), trt = "low", dose = 100, time = 0),
      data.frame(animal = unique(d_boot_serial$animal), trt = "high", dose = 300, time = 0)
    )
  o_conc <- PKNCAconc(d_conc, conc ~ time | trt + animal, sparse = TRUE)
  o_dose <- PKNCAdose(d_dose, dose ~ time | trt + animal, route = "extravascular")
  o_boot <- sparse_bootstrap(o_conc, n_boot = 5, seed = 7)
  d_int <- data.frame(start = 0, end = 24, auclast = TRUE, cl.last = TRUE)
  df_nca <- as.data.frame(suppressMessages(pk.nca(PKNCAdata(o_boot, o_dose, intervals = d_int))))

  replicates <- c("original", paste0("bootstrap", 1:5))
  for (stratum in c("low", "high")) {
    expected_dose <- if (stratum == "low") 100 else 300
    sub_df <- df_nca[df_nca$trt == stratum, ]
    auc_rows <- sub_df[sub_df$PPTESTCD == "auclast", ]
    cl_rows <- sub_df[sub_df$PPTESTCD == "cl.last", ]
    idx_auc <- match(replicates, auc_rows$bootstrap)
    idx_cl <- match(replicates, cl_rows$bootstrap)
    expect_false(anyNA(idx_auc))
    expect_false(anyNA(idx_cl))
    # Every row (original and every bootstrap replicate) uses its stratum dose
    expect_equal(
      cl_rows$PPORRES[idx_cl] * auc_rows$PPORRES[idx_auc],
      rep(expected_dose, length(replicates)),
      tolerance = 1e-12
    )
  }
})

test_that("PKNCAdata() and pk.nca() handle unmatched dose keys, excluded doses, and dose-only treatments for sparse bootstrap", {
  d_sparse <-
    data.frame(
      id = 1:6,
      time = rep(c(0, 1, 2), each = 2),
      conc = c(0, 0, 4, 6, 2, 3)
    )
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_conc, n_boot = 3, seed = 1)
  d_int <- data.frame(start = 0, end = 2, auclast = TRUE, cl.last = TRUE)

  # Unmatched dose key aborts in PKNCAdata() naming the unmatched key (both
  # with manual intervals and with auto-generated intervals, with or without units)
  o_dose_other <-
    PKNCAdose(
      data.frame(other_id = 1:6, dose = 100, time = 0),
      dose ~ time | other_id
    )
  expect_error(
    PKNCAdata(o_boot, o_dose_other, intervals = d_int),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "other_id"
  )
  expect_error(
    PKNCAdata(o_boot, o_dose_other),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "other_id"
  )
  o_conc_u <-
    PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE, concu = "ng/mL", timeu = "h")
  o_boot_u <- sparse_bootstrap(o_conc_u, n_boot = 3, seed = 1)
  o_dose_other_u <-
    PKNCAdose(
      data.frame(other_id = 1:6, dose = 100, time = 0),
      dose ~ time | other_id,
      doseu = "mg"
    )
  expect_error(
    PKNCAdata(o_boot_u, o_dose_other_u, intervals = d_int),
    class = "pknca_error_dose_unmatched_groups",
    regexp = "other_id"
  )

  # All doses excluded: cl.last is NA with exact exclusion reason "Dose is missing"
  d_dose_excl <- data.frame(id = 1:6, dose = 100, time = 0, excl = "dropped")
  o_dose_excl <- PKNCAdose(d_dose_excl, dose ~ time | id, exclude = "excl")
  o_data_excl <- PKNCAdata(o_boot, o_dose_excl, intervals = d_int)
  df_excl <- as.data.frame(suppressMessages(pk.nca(o_data_excl)))
  cl_excl <- df_excl[df_excl$PPTESTCD == "cl.last", ]
  expect_equal(nrow(cl_excl), 4L)
  expect_setequal(cl_excl$bootstrap, c("original", "bootstrap1", "bootstrap2", "bootstrap3"))
  expect_equal(cl_excl$PPORRES, rep(NA_real_, 4L))
  expect_equal(cl_excl$exclude, rep("Dose is missing", 4L))
  auc_excl <- df_excl[df_excl$PPTESTCD == "auclast", ]
  expect_equal(nrow(auc_excl), 4L)
  expect_true(all(!is.na(auc_excl$PPORRES)))
  expect_equal(auc_excl$exclude, rep(NA_character_, 4L))

  # Dose for a treatment with no concentrations is dropped cleanly by the
  # bootstrap left join without fabricating empty replicates
  d_conc_trt <- data.frame(d_sparse, trt = "active")
  d_dose_extra <-
    rbind(
      data.frame(id = 1:6, trt = "active", dose = 100, time = 0),
      data.frame(id = 7:12, trt = "placebo", dose = 0, time = 0)
    )
  o_boot_trt <-
    sparse_bootstrap(
      PKNCAconc(d_conc_trt, conc ~ time | trt + id, sparse = TRUE),
      n_boot = 2, seed = 1
    )
  o_dose_extra <- PKNCAdose(d_dose_extra, dose ~ time | trt + id)
  o_data_extra <- PKNCAdata(o_boot_trt, o_dose_extra, intervals = d_int)
  df_extra <- as.data.frame(suppressMessages(pk.nca(o_data_extra)))
  expect_equal(unique(df_extra$trt), "active")
  expect_setequal(df_extra$bootstrap, c("original", "bootstrap1", "bootstrap2"))
  expect_equal(
    df_extra$PPORRES[df_extra$bootstrap == "original" & df_extra$PPTESTCD == "auclast"],
    6.25,
    tolerance = 1e-12
  )
  expect_equal(
    df_extra$PPORRES[df_extra$bootstrap == "original" & df_extra$PPTESTCD == "cl.last"],
    100 / 6.25,
    tolerance = 1e-12
  )
})

test_that("be_assess() on a sparse bootstrap enforces min_replicates and reports surviving counts", {
  d_two <- rbind(
    data.frame(d_boot_serial, formulation = "reference"),
    data.frame(
      time = d_boot_serial$time,
      conc = d_boot_serial$conc * c(0.9, 1.05, 1.1),
      animal = d_boot_serial$animal + 100L,
      formulation = "test"
    )
  )
  o_conc <- PKNCAconc(
    d_two, conc ~ time | formulation + animal,
    sparse = TRUE, concu = "ng/mL", timeu = "hr"
  )
  o_boot <- sparse_bootstrap(o_conc, n_boot = 20, seed = 3)
  d_int <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE)
  o_nca <- suppressMessages(
    pk.nca(PKNCAdata(o_boot, intervals = d_int, options = list(progress = FALSE)))
  )
  reps <- paste0("bootstrap", seq_len(20))

  # 19 of 20 replicate cmax values set to NA (1 surviving): typed error with exact counts
  r_1 <- o_nca
  r_1$result$PPORRES[
    r_1$result$PPTESTCD == "cmax" & r_1$result$bootstrap %in% reps[-1]
  ] <- NA_real_
  err_1 <- expect_error(
    be_assess(r_1, "formulation", "reference", endpoints = "cmax"),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )
  expect_s3_class(err_1, "pknca_error_be_not_estimable")
  expect_match(conditionMessage(err_1), "1 of 20", fixed = TRUE)
  expect_match(conditionMessage(err_1), "minimum required: 18", fixed = TRUE)

  # Default min_replicates = 0.9 on 20 replicates requires 18:
  # 18 surviving passes and caption states "18 of 20 replicates"
  r_18 <- o_nca
  r_18$result$PPORRES[
    r_18$result$PPTESTCD == "cmax" & r_18$result$bootstrap %in% reps[19:20]
  ] <- NA_real_
  res_18 <- be_assess(r_18, "formulation", "reference", endpoints = "cmax")
  expect_match(attr(res_18, "caption"), "18 of 20 replicates", fixed = TRUE)

  # 17 surviving fails the default 0.9 threshold
  r_17 <- o_nca
  r_17$result$PPORRES[
    r_17$result$PPTESTCD == "cmax" & r_17$result$bootstrap %in% reps[18:20]
  ] <- NA_real_
  err_17 <- expect_error(
    be_assess(r_17, "formulation", "reference", endpoints = "cmax"),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )
  expect_match(conditionMessage(err_17), "17 of 20", fixed = TRUE)
  expect_match(conditionMessage(err_17), "minimum required: 18", fixed = TRUE)

  # Whole count min_replicates = 5: 5 surviving passes, 4 surviving errors
  r_5 <- o_nca
  r_5$result$PPORRES[
    r_5$result$PPTESTCD == "cmax" & r_5$result$bootstrap %in% reps[6:20]
  ] <- NA_real_
  res_5 <- be_assess(
    r_5, "formulation", "reference", endpoints = "cmax", min_replicates = 5
  )
  expect_match(attr(res_5, "caption"), "5 of 20 replicates", fixed = TRUE)
  r_4 <- o_nca
  r_4$result$PPORRES[
    r_4$result$PPTESTCD == "cmax" & r_4$result$bootstrap %in% reps[5:20]
  ] <- NA_real_
  err_4 <- expect_error(
    be_assess(
      r_4, "formulation", "reference", endpoints = "cmax", min_replicates = 5
    ),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )
  expect_match(conditionMessage(err_4), "4 of 20", fixed = TRUE)
  expect_match(conditionMessage(err_4), "minimum required: 5", fixed = TRUE)

  # min_replicates = 1 requires every replicate (20 of 20)
  res_all <- be_assess(
    o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = 1
  )
  expect_match(attr(res_all, "caption"), "20 of 20 replicates", fixed = TRUE)
  r_19 <- o_nca
  r_19$result$PPORRES[
    r_19$result$PPTESTCD == "cmax" & r_19$result$bootstrap == reps[20]
  ] <- NA_real_
  err_19 <- expect_error(
    be_assess(
      r_19, "formulation", "reference", endpoints = "cmax", min_replicates = 1
    ),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )
  expect_match(conditionMessage(err_19), "19 of 20", fixed = TRUE)
  expect_match(conditionMessage(err_19), "minimum required: 20", fixed = TRUE)

  # Multiple endpoints with different surviving counts report each in the caption
  res_both <- be_assess(
    r_18, "formulation", "reference", endpoints = c("auclast", "cmax")
  )
  expect_match(
    attr(res_both, "caption"),
    "20 of 20 replicates for auclast, 18 of 20 replicates for cmax",
    fixed = TRUE
  )

  # Inf in a replicate does not count as a surviving finite replicate
  r_inf <- r_18
  r_inf$result$PPORRES[
    r_inf$result$PPTESTCD == "cmax" &
      r_inf$result$formulation == "reference" &
      r_inf$result$bootstrap == reps[1]
  ] <- Inf
  err_inf <- expect_error(
    be_assess(r_inf, "formulation", "reference", endpoints = "cmax"),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )
  expect_match(conditionMessage(err_inf), "17 of 20", fixed = TRUE)

  # The required count is rounded before ceiling(): 0.06 * 50 is
  # 3.0000000000000004 in floating point but requires 3 replicates
  expect_identical(sparse_bootstrap_min_replicates(0.06, 50L), 3)
  expect_identical(sparse_bootstrap_min_replicates(NULL, 20L), 18)
  expect_identical(sparse_bootstrap_min_replicates(1, 20L), 20)
  expect_identical(sparse_bootstrap_min_replicates(5L, 20L), 5)
  expect_identical(sparse_bootstrap_min_replicates(3e9, 20L), 3e9)

  # Validation of min_replicates (non-positive, non-whole count, NA, Inf, vector)
  expect_error(
    sparse_bootstrap_min_replicates("0.9", 20L),
    class = "pknca_error_be_min_replicates_invalid"
  )
  expect_error(
    be_assess(o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = 0),
    class = "pknca_error_be_min_replicates_invalid"
  )
  expect_error(
    be_assess(o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = -0.5),
    class = "pknca_error_be_min_replicates_invalid"
  )
  expect_error(
    be_assess(o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = 1.5),
    class = "pknca_error_be_min_replicates_invalid"
  )
  expect_error(
    be_assess(o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = NA_real_),
    class = "pknca_error_be_min_replicates_invalid"
  )
  expect_error(
    be_assess(o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = Inf),
    class = "pknca_error_be_min_replicates_invalid"
  )
  expect_error(
    be_assess(o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = c(0.8, 0.9)),
    class = "pknca_error_be_min_replicates_invalid"
  )
  expect_error(
    be_assess(o_nca, "formulation", "reference", endpoints = "cmax", min_replicates = 25),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )

  # be_compare() forwards min_replicates and re-signals too_few_replicates when all fail
  cmp_5 <- be_compare(
    r_5, "formulation", "reference", endpoints = "cmax",
    regulators = c("ABE", "descriptive"), min_replicates = 5
  )
  expect_identical(cmp_5$regulator, c("ABE", "descriptive"))
  expect_error(
    suppressWarnings(
      be_compare(
        r_17, "formulation", "reference", endpoints = "cmax",
        regulators = c("ABE", "descriptive")
      )
    ),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )

  # Single-replicate degenerate bootstrap (n_boot = 1)
  o_nca_1 <- suppressMessages(
    pk.nca(PKNCAdata(
      sparse_bootstrap(o_conc, n_boot = 1, seed = 3),
      intervals = d_int,
      options = list(progress = FALSE)
    ))
  )
  res_single <- be_assess(o_nca_1, "formulation", "reference", endpoints = "cmax")
  expect_match(attr(res_single, "caption"), "1 of 1 replicate", fixed = TRUE)
  r_single_na <- o_nca_1
  r_single_na$result$PPORRES[
    r_single_na$result$PPTESTCD == "cmax" & r_single_na$result$bootstrap == "bootstrap1"
  ] <- NA_real_
  expect_error(
    be_assess(r_single_na, "formulation", "reference", endpoints = "cmax"),
    class = "pknca_error_be_bootstrap_too_few_replicates"
  )
})

test_that("be_assess() on a sparse bootstrap gives typed errors and warns on non-positive drops", {
  d_two <- rbind(
    data.frame(d_boot_serial, formulation = "reference"),
    data.frame(
      time = d_boot_serial$time,
      conc = d_boot_serial$conc * c(0.9, 1.05, 1.1),
      animal = d_boot_serial$animal + 100L,
      formulation = "test"
    )
  )
  o_conc <- PKNCAconc(
    d_two, conc ~ time | formulation + animal,
    sparse = TRUE, concu = "ng/mL", timeu = "hr"
  )
  o_boot <- sparse_bootstrap(o_conc, n_boot = 20, seed = 3)
  d_int <- data.frame(start = 0, end = 24, auclast = TRUE, cmax = TRUE)
  o_nca <- suppressMessages(
    pk.nca(PKNCAdata(o_boot, intervals = d_int, options = list(progress = FALSE)))
  )

  # No test levels (only reference rows, or all test values NA)
  r_ref_only <- o_nca
  r_ref_only$result <- o_nca$result[o_nca$result$formulation == "reference", ]
  err_no_test <- expect_error(
    be_assess(r_ref_only, "formulation", "reference", endpoints = "cmax"),
    class = "pknca_error_be_no_test_levels"
  )
  expect_s3_class(err_no_test, "pknca_error_be_not_estimable")

  r_test_na <- o_nca
  r_test_na$result$PPORRES[r_test_na$result$formulation == "test"] <- NA_real_
  expect_error(
    be_assess(r_test_na, "formulation", "reference", endpoints = "cmax"),
    class = "pknca_error_be_no_test_levels"
  )

  # Reference with no usable values (all NA, all zero, or all NA for one endpoint)
  r_ref_na <- o_nca
  r_ref_na$result$PPORRES[r_ref_na$result$formulation == "reference"] <- NA_real_
  err_ref_na <- expect_error(
    be_assess(r_ref_na, "formulation", "reference", endpoints = "cmax"),
    class = "pknca_error_be_reference_unusable"
  )
  expect_s3_class(err_ref_na, "pknca_error_be_not_estimable")

  r_ref_zero <- o_nca
  r_ref_zero$result$PPORRES[r_ref_zero$result$formulation == "reference"] <- 0
  expect_error(
    expect_warning(
      be_assess(r_ref_zero, "formulation", "reference", endpoints = "cmax"),
      class = "pknca_warning_be_nonpositive_dropped",
      regexp = "21"
    ),
    class = "pknca_error_be_reference_unusable"
  )

  r_ep_ref_na <- o_nca
  r_ep_ref_na$result$PPORRES[
    r_ep_ref_na$result$formulation == "reference" &
      r_ep_ref_na$result$PPTESTCD == "cmax"
  ] <- NA_real_
  expect_error(
    be_assess(r_ep_ref_na, "formulation", "reference", endpoints = c("auclast", "cmax")),
    class = "pknca_error_be_reference_unusable"
  )

  # Non-positive replicate values warn with exact count and are dropped
  r_nonpos <- o_nca
  r_nonpos$result$PPORRES[
    r_nonpos$result$PPTESTCD == "cmax" &
      r_nonpos$result$formulation == "test" &
      r_nonpos$result$bootstrap == "bootstrap1"
  ] <- 0
  r_nonpos$result$PPORRES[
    r_nonpos$result$PPTESTCD == "cmax" &
      r_nonpos$result$formulation == "test" &
      r_nonpos$result$bootstrap == "bootstrap2"
  ] <- -1
  expect_warning(
    res_nonpos <- be_assess(
      r_nonpos, "formulation", "reference", endpoints = "cmax"
    ),
    class = "pknca_warning_be_nonpositive_dropped",
    regexp = "2"
  )
  expect_match(attr(res_nonpos, "caption"), "18 of 20 replicates", fixed = TRUE)

  # Non-positive values in an unrequested endpoint do not warn
  expect_no_warning(
    be_assess(r_nonpos, "formulation", "reference", endpoints = "auclast")
  )

  # Sparse bootstrap comparison argument: pairwise default is recorded,
  # all_arms errors as an unsupported bootstrap argument, and invalid values
  # signal pknca_error_be_comparison_invalid.
  res_pw <- be_assess(
    o_nca, "formulation", "reference", endpoints = "cmax",
    comparison = "pairwise"
  )
  expect_identical(res_pw$comparison, "pairwise")
  expect_identical(attr(res_pw, "comparison"), "pairwise")
  expect_output(print(res_pw), "comparison: pairwise", fixed = TRUE)
  expect_match(attr(summary(res_pw), "caption"), "comparison pairwise", fixed = TRUE)

  expect_error(
    be_assess(
      o_nca, "formulation", "reference", endpoints = "cmax",
      comparison = "all_arms"
    ),
    class = "pknca_error_be_bootstrap_argument"
  )
  expect_no_warning(
    expect_error(
      be_compare(
        o_nca, "formulation", "reference", endpoints = "cmax",
        regulators = c("ABE", "descriptive"), comparison = "all_arms"
      ),
      class = "pknca_error_be_bootstrap_argument"
    )
  )
  expect_error(
    be_assess(
      o_nca, "formulation", "reference", endpoints = "cmax",
      comparison = "invalid"
    ),
    class = "pknca_error_be_comparison_invalid"
  )
  expect_no_warning(
    expect_error(
      be_compare(
        o_nca, "formulation", "reference", endpoints = "cmax",
        regulators = c("ABE", "descriptive"), comparison = "invalid"
      ),
      class = "pknca_error_be_comparison_invalid"
    )
  )
})

test_that("sparse_bootstrap() validates PKNCAconc class with pknca_error_not_concdata", {
  bad_inputs <- list(
    NULL,
    NA,
    character(0),
    data.frame(conc = 1, time = 0)
  )
  for (bad in bad_inputs) {
    expect_error(
      sparse_bootstrap(bad),
      regexp = "Must be a PKNCAconc object",
      fixed = TRUE,
      class = "pknca_error_not_concdata"
    )
  }
})

test_that("sparse_bootstrap() and sparse be_dataset() signal classed input errors", {
  o_sparse <- PKNCAconc(
    d_boot_crossover,
    conc ~ time | treatment + animal,
    sparse = TRUE
  )
  expect_error(
    sparse_bootstrap(o_sparse, n_boot = 0),
    class = "pknca_error_bootstrap_n_boot_invalid"
  )
  expect_error(
    sparse_bootstrap(o_sparse, seed = -1),
    class = "pknca_error_bootstrap_seed_invalid"
  )
  expect_error(
    sparse_bootstrap(o_sparse, replicate_col = ""),
    class = "pknca_error_bootstrap_replicate_col_invalid"
  )
  expect_error(
    sparse_bootstrap(o_sparse, paired = "animal"),
    class = "pknca_error_bootstrap_paired_invalid"
  )

  o_boot <- sparse_bootstrap(o_sparse, n_boot = 2, seed = 1)
  o_nca_boot <- suppressMessages(
    pk.nca(
      PKNCAdata(
        o_boot,
        intervals = data.frame(start = 0, end = 24, cmax = TRUE),
        options = list(progress = FALSE)
      )
    )
  )
  expect_error(
    be_dataset(o_nca_boot, reference_col = 1, reference_value = "R"),
    class = "pknca_error_be_reference_col_invalid"
  )
  expect_error(
    be_dataset(o_nca_boot, reference_col = "missing", reference_value = "R"),
    class = "pknca_error_be_reference_col_invalid"
  )
  expect_error(
    be_dataset(
      o_nca_boot,
      reference_col = "treatment",
      reference_value = "R",
      endpoints = character(0)
    ),
    class = "pknca_error_be_endpoints_invalid"
  )
  expect_error(
    be_dataset(
      o_nca_boot,
      reference_col = "treatment",
      reference_value = "R",
      endpoints = NA_character_
    ),
    class = "pknca_error_be_endpoints_invalid"
  )
})

test_that("sparse_bootstrap() and summary() distinguish NA from 'NA' in group columns", {
  d_na <- data.frame(
    time = c(rep(c(0, 1, 2), each = 2), rep(c(0, 1, 2), each = 3)),
    conc = c(0, 0, 4, 6, 2, 3, 0, 0, 0, 40, 50, 60, 20, 25, 30),
    animal = c(1:6, 1:9),
    trt = c(rep(NA_character_, 6), rep("NA", 9))
  )
  o_conc <- PKNCAconc(d_na, conc ~ time | trt + animal, sparse = TRUE)
  o_boot <- sparse_bootstrap(o_conc, n_boot = 10, seed = 1)
  boot_rows <- o_boot$data_sparse[o_boot$data_sparse$bootstrap != "original", ]

  # Each replicate resamples the NA group (6 rows) and "NA" group (9 rows)
  # independently rather than pooling them into one group
  na_counts <- as.integer(tapply(is.na(boot_rows$trt), boot_rows$bootstrap, sum))
  str_counts <- as.integer(
    tapply(!is.na(boot_rows$trt) & boot_rows$trt == "NA", boot_rows$bootstrap, sum)
  )
  expect_equal(na_counts, rep(6L, 10L))
  expect_equal(str_counts, rep(9L, 10L))

  d_int <- data.frame(start = 0, end = 2, auclast = TRUE)
  o_nca <- suppressMessages(
    pk.nca(
      PKNCAdata(o_boot, intervals = d_int, options = list(progress = FALSE))
    )
  )
  s <- summary(o_nca)
  expect_equal(s$N[is.na(s$trt)], "6")
  expect_equal(s$N[!is.na(s$trt) & s$trt == "NA"], "9")

  # Dropping the unpaired group counts animals from NA and "NA" separately
  s_pooled <- summary(o_nca, drop_group = "trt")
  expect_equal(s_pooled$N, "15")
})

test_that("be_assess() on a sparse bootstrap labels surviving replicates by endpoint and test level", {
  d_three <- rbind(
    data.frame(d_boot_serial, formulation = "reference"),
    data.frame(
      time = d_boot_serial$time,
      conc = d_boot_serial$conc * 1.05,
      animal = d_boot_serial$animal + 100L,
      formulation = "test1"
    ),
    data.frame(
      time = d_boot_serial$time,
      conc = d_boot_serial$conc * 0.95,
      animal = d_boot_serial$animal + 200L,
      formulation = "test2"
    )
  )
  o_conc <- PKNCAconc(
    d_three, conc ~ time | formulation + animal,
    sparse = TRUE, concu = "ng/mL", timeu = "hr"
  )
  o_boot <- sparse_bootstrap(o_conc, n_boot = 10, seed = 3)
  o_nca <- suppressMessages(
    pk.nca(PKNCAdata(
      o_boot,
      intervals = data.frame(start = 0, end = 24, cmax = TRUE),
      options = list(progress = FALSE)
    ))
  )
  o_nca$result$PPORRES[
    o_nca$result$PPTESTCD == "cmax" &
      o_nca$result$formulation == "test1" &
      o_nca$result$bootstrap == "bootstrap1"
  ] <- NA_real_

  res <- be_assess(o_nca, "formulation", "reference", endpoints = "cmax")
  expect_equal(as.character(res$test), c("test1", "test2"))
  expect_equal(res$gmr_percent, c(105, 95), tolerance = 1e-12)
  expect_match(
    attr(res, "caption"),
    "9 of 10 replicates for cmax (test1), 10 of 10 replicates for cmax (test2)",
    fixed = TRUE
  )
})

test_that("be_assess() and be_dataset() on sparse bootstraps reject unknown arguments", {
  d_two <- rbind(
    data.frame(d_boot_serial, treatment = "R"),
    data.frame(
      time = d_boot_serial$time,
      conc = d_boot_serial$conc * 1.05,
      animal = d_boot_serial$animal + 100L,
      treatment = "T"
    )
  )
  o_conc <- PKNCAconc(
    d_two, conc ~ time | treatment + animal,
    sparse = TRUE, concu = "ng/mL", timeu = "hr"
  )
  o_boot <- sparse_bootstrap(o_conc, n_boot = 5, seed = 3)
  o_nca <- suppressMessages(
    pk.nca(PKNCAdata(
      o_boot,
      intervals = data.frame(start = 0, end = 24, auclast = TRUE),
      options = list(progress = FALSE)
    ))
  )

  # be_assess.PKNCAresults_sparse_bootstrap()
  err_reg <- expect_error(
    be_assess(o_nca, "treatment", "R", endpoints = "auclast", regulatr = "ABE"),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_reg),
    "Unknown argument(s) to be_assess(): `regulatr` (did you mean `regulator`?)."
  )

  err_minrep <- expect_error(
    be_assess(
      o_nca, "treatment", "R", endpoints = "auclast", min_replcates = 4
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_minrep),
    paste0(
      "Unknown argument(s) to be_assess(): ",
      "`min_replcates` (did you mean `min_replicates`?)."
    )
  )

  err_unrelated <- expect_error(
    be_assess(o_nca, "treatment", "R", endpoints = "auclast", foo_unused = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unrelated),
    "Unknown argument(s) to be_assess(): `foo_unused`."
  )

  err_unnamed <- expect_error(
    be_assess(
      o_nca, "treatment", "R", "auclast", "ABE", NULL, 0.10, NULL, NULL, NULL,
      NULL, NULL, FALSE, NULL, TRUE, NULL, "pairwise", "extra_unnamed"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_unnamed),
    "Unknown argument(s) to be_assess(): (unnamed)."
  )

  err_cache <- expect_error(
    be_assess(
      o_nca, "treatment", "R", endpoints = "auclast",
      .lmer_cache = new.env(parent = emptyenv())
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_cache),
    "Unknown argument(s) to be_assess(): `.lmer_cache`."
  )

  # be_compare() on sparse bootstrap keeps working without passing `.lmer_cache`
  cmp <- be_compare(
    o_nca, "treatment", "R", endpoints = "auclast",
    regulators = c("ABE", "descriptive")
  )
  expect_s3_class(cmp, "be_compare")
  expect_identical(as.character(cmp$regulator), c("ABE", "descriptive"))

  # be_dataset.PKNCAresults_sparse_bootstrap()
  err_ds_ep <- expect_error(
    be_dataset(o_nca, "treatment", "R", endponts = "auclast"),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_ep),
    "Unknown argument(s) to be_dataset(): `endponts` (did you mean `endpoints`?)."
  )

  err_ds_unrelated <- expect_error(
    be_dataset(o_nca, "treatment", "R", endpoints = "auclast", foo_unused = 1),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_unrelated),
    "Unknown argument(s) to be_dataset(): `foo_unused`."
  )

  err_ds_unnamed <- expect_error(
    be_dataset(
      o_nca, "treatment", "R", "auclast", NULL, NULL, NULL, NULL, "extra_unnamed"
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_ds_unnamed),
    "Unknown argument(s) to be_dataset(): (unnamed)."
  )

  err_dup_unknown <- expect_error(
    be_assess(
      o_nca, "treatment", "R", endpoints = "auclast",
      foo_unused = 1, foo_unused = 2
    ),
    class = "pknca_error_unknown_argument"
  )
  expect_identical(
    conditionMessage(err_dup_unknown),
    "Unknown argument(s) to be_assess(): `foo_unused`."
  )

  ds_boot <- be_dataset(o_nca, "treatment", "R", endpoints = "auclast")
  expect_s3_class(ds_boot, "be_dataset_sparse_bootstrap")
})

test_that("be_dataset() on a sparse bootstrap works when reference_col is the only group column", {
  o_sparse <- PKNCAconc(
    d_boot_crossover, conc ~ time | treatment + animal,
    sparse = TRUE
  )
  o_boot <- sparse_bootstrap(o_sparse, n_boot = 4, seed = 11, paired = "treatment")
  o_nca <- suppressMessages(
    pk.nca(PKNCAdata(
      o_boot,
      intervals = data.frame(start = 0, end = 24, cmax = TRUE),
      options = list(progress = FALSE)
    ))
  )
  ds <- be_dataset(
    o_nca,
    reference_col = "treatment",
    reference_value = "R",
    endpoints = "cmax"
  )
  expect_s3_class(ds, "be_dataset_sparse_bootstrap")
  expect_identical(nrow(ds$data), 10L)
  expect_identical(sort(unique(as.character(ds$data$.trt))), c("R", "T"))
  expect_identical(ds$reference_value, "R")
  expect_identical(ds$test_levels, "T")
  expect_identical(ds$design, "crossover")

  # Adding another multi-level group column still aborts
  d_extra <- rbind(
    cbind(d_boot_crossover, cohort = "C1"),
    cbind(d_boot_crossover, cohort = "C2")
  )
  o_nca_extra <- suppressMessages(
    pk.nca(PKNCAdata(
      sparse_bootstrap(
        PKNCAconc(d_extra, conc ~ time | cohort + treatment + animal, sparse = TRUE),
        n_boot = 2, seed = 11, paired = "treatment"
      ),
      intervals = data.frame(start = 0, end = 24, cmax = TRUE),
      options = list(progress = FALSE)
    ))
  )
  expect_error(
    be_dataset(
      o_nca_extra,
      reference_col = "treatment",
      reference_value = "R",
      endpoints = "cmax"
    ),
    class = "pknca_error_be_bootstrap_groups"
  )
})
