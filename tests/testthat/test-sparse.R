
# ============================================================================
# Sparse AUC Tests (Original)
# ============================================================================
test_that("sparse_auc", {
  d_sparse <- sparse_example_conc()
  # calculated using the PK library with
  # v_batch <- PK::auc(data=d_sparse, method="t", design="batch")
  # v_serial <- PK::auc(data=d_sparse, method="t", design="ssd")
  auclast <- 39.4689 # using linear trapezoidal rule
  auclast_se_batch <- 7.30997787038754 # for a batch design (with multiple measures from the same animal taken into account)
  auclast_df_batch <- 2.74598236184576
  auclast_se_serial <- 6.86584835083522 # for a serial design (with multiple measures from the same animal not taken into account)
  auclast_df_serial <- 2.82631153092225
  
  sparse_batch <- pk.calc.sparse_auc(conc = d_sparse$conc, time = d_sparse$time, subject = d_sparse$id)
  expect_equal(sparse_batch$sparse_auc, structure(auclast, method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")))
  expect_equal(sparse_batch$sparse_auc_se, structure(auclast_se_batch, method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")))
  expect_equal(sparse_batch$sparse_auc_df, structure(auclast_df_batch, method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")))

  sparse_serial <- pk.calc.sparse_auc(conc=d_sparse$conc, time=d_sparse$time, subject=seq_len(nrow(d_sparse)))
  expect_equal(sparse_serial$sparse_auc, structure(auclast, method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")))
  expect_equal(as.numeric(sparse_serial$sparse_auc_se), auclast_se_serial)
  expect_equal(sparse_serial$sparse_auc_df, structure(auclast_df_serial, method=c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")))
})

test_that("as_sparse_pk drops NA concentrations (#563)", {
  sparse_pk <- as_sparse_pk(
    conc    = c(0, 0, 5, 7, 3, NA),
    time    = c(0, 0, 4, 4, 24, 24),
    subject = c(1, 2, 3, 4, 5, 6)
  )
  # The NA row (subject 6, time 24) should be dropped
  expect_length(sparse_pk, 3)  # 3 unique times: 0, 4, 24
  expect_equal(sparse_pk[[3]]$conc, 3)
  expect_equal(sparse_pk[[3]]$subject, 5)
})

test_that("as_sparse_pk rejects invalid subject vectors", {
  conc <- c(0, 0, 5, 7, 3, NA)
  time <- c(0, 0, 4, 4, 24, 24)
  expect_error(
    as_sparse_pk(conc = conc, time = time, subject = NULL),
    regexp = "Must be of type 'vector', not 'NULL'"
  )
  # Length is checked against the full input, before NA concentrations drop
  expect_error(
    as_sparse_pk(conc = conc, time = time, subject = 1:5),
    regexp = "Must have length 6, but has length 5"
  )
  # A missing subject marks an imputed concentration, which cannot share a
  # time with measured ones
  expect_error(
    as_sparse_pk(conc = conc, time = time, subject = c(1, 2, 3, NA, 5, 6)),
    class = "pknca_error_sparse_pk_mixed_imputed"
  )
})

test_that("sparse_auc tolerates NA concentrations (#563)", {
  result <- pk.calc.sparse_auc(
    conc    = c(0, 0, 5, 7, 3, NA),
    time    = c(0, 0, 4, 4, 24, 24),
    subject = 1:6
  )
  expect_false(is.na(result$sparse_auc))
  # Mean profile: time 0 = 0, time 4 = 6, time 24 = 3
  # AUC linear: 0.5*(0+6)*4 + 0.5*(6+3)*20 = 12 + 90 = 102
  expect_equal(as.numeric(result$sparse_auc), 102)
})

test_that("sparse_auclast expected errors", {
  expect_error(
    pk.calc.sparse_auclast(auc.type = "foo"),
    class = "pknca_error_sparse_auclast_change_auclast"
  )
})

test_that("sparse_auc_df and sparse_auc_se are in the parameter list (#292)", {
  expect_true(
    all(c("sparse_auc_df", "sparse_auc_se") %in% names(get.interval.cols()))
  )
})

test_that("sparse_mean", {
  d_sparse <- sparse_example_conc(id_col = "subject")
  
  sparse_pk <- as_sparse_pk(d_sparse)
  sparse_pk_wt <- sparse_auc_weight_linear(sparse_pk)
  sparse_pk_mean <- sparse_mean(sparse_pk_wt, sparse_mean_method = "arithmetic mean")
  
  expect_equal(
    sparse_pk_mean[[7]]$mean_method,
    "arithmetic mean"
  )
})

test_that("sparse_auc and sparse_auclast method attribute", {
  d_sparse <- sparse_example_conc()
  auc <- pk.calc.sparse_auc(conc=d_sparse$conc, time=d_sparse$time, subject=seq_len(nrow(d_sparse)))
  expect_equal(attr(auc$sparse_auc, "method"),
               c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ"))

  auclast <- pk.calc.sparse_auclast(conc=d_sparse$conc, time=d_sparse$time, subject=seq_len(nrow(d_sparse)))
  expect_equal(attr(auclast$sparse_auclast, "method"),
               c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ"))
})

test_that("sparse AUC/AUMC only allow method = 'linear' (#469)", {
  d_sparse <- sparse_example_conc(include_dose = FALSE)
  subject <- seq_len(nrow(d_sparse))
  # The default ("linear") is accepted
  expect_equal(
    attr(pk.calc.sparse_auc(conc=d_sparse$conc, time=d_sparse$time, subject=subject)$sparse_auc, "method")[1],
    "AUC: linear"
  )
  # Any non-linear method is a hard error for both AUC and AUMC, including the
  # *last wrappers that forward `method` through `...`
  expect_error(
    pk.calc.sparse_auc(conc=d_sparse$conc, time=d_sparse$time, subject=subject, method="lin up/log down"),
    class = "pknca_error_sparse_auc_method"
  )
  expect_error(
    pk.calc.sparse_auclast(conc=d_sparse$conc, time=d_sparse$time, subject=subject, method="lin-log"),
    class = "pknca_error_sparse_auc_method"
  )
  expect_error(
    pk.calc.sparse_aumc(conc=d_sparse$conc, time=d_sparse$time, subject=subject, method="lin up/log down"),
    class = "pknca_error_sparse_aumc_method"
  )
  expect_error(
    pk.calc.sparse_aumclast(conc=d_sparse$conc, time=d_sparse$time, subject=subject, method="log"),
    class = "pknca_error_sparse_aumc_method"
  )
})

test_that("cov_holder clips covariance to Cauchy-Schwartz bound", {
  # Construct data where the Holder covariance formula exceeds sqrt(var1*var2).
  # Time 1: subjects 1 & 2, concentrations 0 & 10 → var = 50
  # Time 2: subjects 1, 2, & 3, concentrations 0, 10, & 5 → var = 25
  # Both subjects measured at time 1 and time 2, so subject_both = {1,2}.
  # Holder numerator = (0-5)(0-5) + (10-5)(10-5) = 50
  # Holder denominator = (2-1) + (1-2/2)*(1-2/3) = 1
  # raw cov_ij = 50 > sqrt(50*25) ≈ 35.36 → Cauchy-Schwartz is violated
  conc <- c(0, 10, 0, 10, 5)
  time <- c(1, 1, 2, 2, 2)
  subject <- c(1, 2, 1, 2, 3)

  sparse_pk <- as_sparse_pk(conc = conc, time = time, subject = subject)
  sparse_pk_wt <- sparse_auc_weight_linear(sparse_pk)
  sparse_pk_mean <- sparse_mean(sparse_pk_wt, sparse_mean_method = "arithmetic mean")
  cov_mat <- cov_holder(sparse_pk_mean)

  # After clipping, |cov[1,2]| must equal sqrt(var[1,1] * var[2,2])
  expect_equal(abs(cov_mat[1, 2]), sqrt(cov_mat[1, 1] * cov_mat[2, 2]))
})

test_that("sparse AUC degrees of freedom match Nedelman and Jia (1998) for a batch design", {
  # Example 1a of Yeh (1990), with the AUC, standard error, and degrees of
  # freedom given by the code in the appendix of Nedelman and Jia (1998):  three
  # batches of three animals, each batch sampled at three times
  time <- c(0, 0.5, 1, 2, 4, 6, 8, 12, 24)
  batch_of_time <- c(1, 2, 1, 2, 1, 2, 3, 3, 3)
  conc_by_time <-
    list(
      c(0, 0, 0), c(4, 1.3, 3.2), c(4.69, 2.07, 6.45), c(6.68, 3.83, 6.08),
      c(4.69, 4.06, 6.45), c(8.13, 9.54, 6.29), c(9.36, 13, 5.48),
      c(5.18, 5.18, 2.79), c(1.06, 2.15, 0.827)
    )
  d_yeh <-
    data.frame(
      time = rep(time, each = 3),
      subject = paste0(rep(batch_of_time, each = 3), "_", 1:3),
      conc = unlist(conc_by_time)
    )
  result <- pk.calc.sparse_auc(conc = d_yeh$conc, time = d_yeh$time, subject = d_yeh$subject)
  expect_equal(as.numeric(result$sparse_auc), 110.1015, tolerance = 1e-7)
  expect_equal(as.numeric(result$sparse_auc_se), 14.78964, tolerance = 1e-6)
  expect_equal(as.numeric(result$sparse_auc_df), 2.144318, tolerance = 1e-6)
})

test_that("sparse AUC degrees of freedom with one sample per subject are equation 6a of Nedelman et al (1995)", {
  d_serial <-
    data.frame(
      time = rep(c(0, 1, 2, 4, 8, 24), times = c(3, 4, 3, 5, 3, 4)),
      conc = c(2.1, 2.6, 1.9, 4.2, 3.6, 4.9, 4.4, 5.1, 6.0, 4.7, 4.1, 3.3, 3.9, 4.6, 3.0, 2.2, 1.5, 1.9, 0.4, 0.6, 0.3, 0.5)
    )
  d_serial$subject <- seq_len(nrow(d_serial))
  result <- pk.calc.sparse_auc(conc = d_serial$conc, time = d_serial$time, subject = d_serial$subject)
  times <- unique(d_serial$time)
  w <- c(0, diff(times)/2) + c(diff(times)/2, 0)
  s2 <- tapply(d_serial$conc, d_serial$time, stats::var)
  n <- tapply(d_serial$conc, d_serial$time, length)
  expected_df <- sum(w^2*s2/n)^2/sum(w^4*s2^2/(n^2*(n - 1)))
  expect_equal(as.numeric(result$sparse_auc_df), unname(expected_df))
})

test_that("sparse AUC degrees of freedom are NA when a time has one subject", {
  # The variance at time 2 cannot be estimated from one subject
  result <-
    pk.calc.sparse_auc(
      conc = c(0, 0, 5, 6, 3, 4, 2),
      time = c(0, 0, 1, 1, 2, 4, 4),
      subject = c(1, 2, 1, 2, 3, 1, 2)
    )
  expect_true(is.na(result$sparse_auc_se))
  expect_true(is.na(result$sparse_auc_df))
})

# Serial sacrifice where two of three animals are BLQ at 24 hours, so the mean
# there is zero and tlast is 8 hours
d_trailing_zero <-
  data.frame(
    time = rep(c(0, 1, 2, 4, 8, 24), each = 3),
    conc = c(0, 0, 0,  5, 6, 4,  8, 7, 9,  6, 5, 7,  3, 2.5, 3.5,  0, 0, 0.4)
  )
d_trailing_zero$subject <- seq_len(nrow(d_trailing_zero))

test_that("the sparse AUClast standard error stops at tlast with it", {
  result <-
    pk.calc.sparse_auc(
      conc = d_trailing_zero$conc, time = d_trailing_zero$time,
      subject = d_trailing_zero$subject
    )
  # Bailer (1988) to tlast:  sum(w^2 s^2 / n) over the times up to 8 hours
  times <- c(0, 1, 2, 4, 8)
  w <- c(0, diff(times)/2) + c(diff(times)/2, 0)
  s2 <- tapply(d_trailing_zero$conc, d_trailing_zero$time, stats::var)[1:5]
  expect_equal(as.numeric(result$sparse_auc), 41)
  expect_equal(as.numeric(result$sparse_auc_se), sqrt(sum(w^2*s2/3)))
  # The time after tlast does not change the result
  mask <- d_trailing_zero$time <= 8
  expect_equal(
    result,
    pk.calc.sparse_auc(
      conc = d_trailing_zero$conc[mask], time = d_trailing_zero$time[mask],
      subject = d_trailing_zero$subject[mask]
    )
  )
})

test_that("the sparse AUCall standard error includes the triangle after tlast", {
  result <-
    pk.calc.sparse_auc(
      conc = d_trailing_zero$conc, time = d_trailing_zero$time,
      subject = d_trailing_zero$subject, auc.type = "AUCall"
    )
  # The 24-hour mean is zero, so only the weight of the 8-hour mean grows (by
  # half of the 16 hours to the next time)
  times <- c(0, 1, 2, 4, 8)
  w <- c(0, diff(times)/2) + c(diff(times)/2, 0)
  w[5] <- w[5] + (24 - 8)/2
  s2 <- tapply(d_trailing_zero$conc, d_trailing_zero$time, stats::var)[1:5]
  expect_equal(as.numeric(result$sparse_auc), 41 + 3*16/2)
  expect_equal(as.numeric(result$sparse_auc_se), sqrt(sum(w^2*s2/3)))
})

test_that("pk.nca() calculates the sparse AUCall and AUMCall with their standard errors", {
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE, aucall = TRUE, aumcall = TRUE)
  res <-
    as.data.frame(suppressMessages(pk.nca(PKNCAdata(
      PKNCAconc(d_trailing_zero, conc ~ time | subject, sparse = TRUE),
      intervals = d_intervals
    ))))
  direct_auc <-
    pk.calc.sparse_auc(
      conc = d_trailing_zero$conc, time = d_trailing_zero$time,
      subject = d_trailing_zero$subject, auc.type = "AUCall"
    )
  direct_aumc <-
    pk.calc.sparse_aumc(
      conc = d_trailing_zero$conc, time = d_trailing_zero$time,
      subject = d_trailing_zero$subject, auc.type = "AUCall"
    )
  values <- stats::setNames(res$PPORRES, res$PPTESTCD)
  # The triangle after tlast makes AUCall differ from AUClast (41)
  expect_equal(values[["auclast"]], 41)
  expect_equal(values[["aucall"]], 41 + 3*16/2)
  expect_equal(values[["aucall_se"]], as.numeric(direct_auc$sparse_auc_se))
  expect_equal(values[["aucall_df"]], as.numeric(direct_auc$sparse_auc_df))
  expect_equal(values[["aumcall"]], as.numeric(direct_aumc$sparse_aumc))
  expect_equal(values[["aumcall_se"]], as.numeric(direct_aumc$sparse_aumc_se))
  expect_equal(values[["aumcall_df"]], as.numeric(direct_aumc$sparse_aumc_df))
  expect_match(res$PPANMETH[res$PPTESTCD == "aucall"], "Sparse: arithmetic mean", fixed = TRUE)
})

test_that("the sparse AUMClast standard error stops at tlast with it", {
  mask <- d_trailing_zero$time <= 8
  expect_equal(
    pk.calc.sparse_aumc(
      conc = d_trailing_zero$conc, time = d_trailing_zero$time,
      subject = d_trailing_zero$subject
    ),
    pk.calc.sparse_aumc(
      conc = d_trailing_zero$conc[mask], time = d_trailing_zero$time[mask],
      subject = d_trailing_zero$subject[mask]
    )
  )
})

test_that("sparse AUC and AUMC with no positive mean have no variance", {
  result <- pk.calc.sparse_auc(conc = rep(0, 6), time = rep(c(0, 1, 2), each = 2), subject = 1:6)
  expect_equal(as.numeric(result$sparse_auc), 0)
  expect_equal(as.numeric(result$sparse_auc_se), 0)
  expect_true(is.na(result$sparse_auc_df))
})

test_that("sparse AUC and AUMC refuse an AUC type whose variance they do not calculate", {
  expect_error(
    pk.calc.sparse_auc(conc = d_trailing_zero$conc, time = d_trailing_zero$time,
                       subject = d_trailing_zero$subject, auc.type = "AUCinf.obs"),
    class = "pknca_error_sparse_auc_type"
  )
  expect_error(
    pk.calc.sparse_aumc(conc = d_trailing_zero$conc, time = d_trailing_zero$time,
                        subject = d_trailing_zero$subject, auc.type = "AUCinf.obs"),
    class = "pknca_error_sparse_auc_type"
  )
})

# ============================================================================
# Sparse AUC and AUMC to infinity (Yuan 1993 and the delta method)
# ============================================================================
# Serial sacrifice:  four animals at each time, each sampled once
d_sparse_inf <-
  data.frame(
    time = rep(c(0, 0.5, 1, 2, 4, 6, 8, 12, 24), each = 4),
    conc =
      c(0, 0, 0, 0,  3.1, 4.4, 3.6, 5.2,  5.8, 6.9, 5.1, 7.4,  7.2, 6.1, 8.3, 6.6,
        5.0, 6.2, 4.4, 5.6,  4.1, 3.4, 4.8, 3.7,  2.9, 3.5, 2.4, 3.1,
        1.6, 1.9, 1.3, 1.8,  0.33, 0.27, 0.41, 0.30)
  )
d_sparse_inf$subject <- seq_len(nrow(d_sparse_inf))

# The half-life of the mean profile, as pk.nca() calculates it for sparse data
sparse_inf_half_life <- function(d) {
  means <- tapply(d$conc, d$time, mean)
  pk.calc.half.life(conc = unname(means), time = as.numeric(names(means)))
}

# AUCinf (or AUMCinf) as a function of the time-point means, with lambda.z
# refit by least squares to the log means of the half-life points; its numeric
# gradient is the delta-method weight vector
sparse_inf_from_means <- function(means, times, idx_hl, moment) {
  idx_last <- length(means)
  w <- c(0, diff(times)/2) + c(diff(times)/2, 0)
  lambda_z <- -unname(stats::coef(stats::lm(log(means[idx_hl]) ~ times[idx_hl]))[2])
  if (moment) {
    sum(w*times*means) + times[idx_last]*means[idx_last]/lambda_z + means[idx_last]/lambda_z^2
  } else {
    sum(w*means) + means[idx_last]/lambda_z
  }
}

sparse_inf_numeric_se <- function(d, hl, moment) {
  means <- unname(tapply(d$conc, d$time, mean))
  times <- sort(unique(d$time))
  idx_hl <- which(times >= hl$lambda.z.time.first & times <= hl$lambda.z.time.last)
  gradient <- numeric(length(means))
  for (j in seq_along(means)) {
    h <- 1e-6*max(means[j], 1)
    up <- down <- means
    up[j] <- up[j] + h
    down[j] <- down[j] - h
    gradient[j] <-
      (sparse_inf_from_means(up, times, idx_hl, moment) - sparse_inf_from_means(down, times, idx_hl, moment))/(2*h)
  }
  # Serial sacrifice:  the means are independent with variance s^2/n.  The
  # moment means t*ybar have variance t^2 s^2/n and gradient (d/dybar)/t, so
  # the same sum results.
  s2 <- unname(tapply(d$conc, d$time, stats::var))
  n <- unname(tapply(d$conc, d$time, length))
  sqrt(sum(gradient^2*s2/n))
}

test_that("sparse AUCinf,obs with lambda.z known is Yuan (1993) equations 3 and 4", {
  hl <- sparse_inf_half_life(d_sparse_inf)
  result <-
    pk.calc.aucinf.obs_sparse(
      conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points,
      options = list(sparse_lambda_z_se = "none")
    )
  times <- sort(unique(d_sparse_inf$time))
  means <- tapply(d_sparse_inf$conc, d_sparse_inf$time, mean)
  s2 <- tapply(d_sparse_inf$conc, d_sparse_inf$time, stats::var)
  w <- c(0, diff(times)/2) + c(diff(times)/2, 0)
  g <- w
  g[length(g)] <- g[length(g)] + 1/hl$lambda.z
  expect_equal(names(result), c("aucinf.obs", "aucinf.obs_se", "aucinf.obs_df"))
  expect_equal(result$aucinf.obs, unname(sum(w*means) + means[length(means)]/hl$lambda.z))
  expect_equal(result$aucinf.obs_se, unname(sqrt(sum(g^2*s2/4))))
  # The estimate is the sparse AUClast plus the extrapolation from the mean at tlast
  auclast <- pk.calc.sparse_auclast(conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject)
  expect_equal(result$aucinf.obs, as.numeric(auclast$sparse_auclast) + unname(means[length(means)])/hl$lambda.z)
  expect_equal(attr(result, "method")[3], "Sparse SE: lambda.z treated as known (Yuan 1993)")
})

test_that("the delta-method standard error of sparse AUCinf,obs and AUMCinf,obs matches a numeric gradient", {
  hl <- sparse_inf_half_life(d_sparse_inf)
  args <-
    list(
      conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points,
      options = list(sparse_lambda_z_se = "delta")
    )
  auc <- do.call(pk.calc.aucinf.obs_sparse, args)
  aumc <- do.call(pk.calc.aumcinf.obs_sparse, args)
  expect_equal(auc$aucinf.obs_se, sparse_inf_numeric_se(d_sparse_inf, hl, moment = FALSE), tolerance = 1e-6)
  expect_equal(aumc$aumcinf.obs_se, sparse_inf_numeric_se(d_sparse_inf, hl, moment = TRUE), tolerance = 1e-6)
  expect_equal(attr(auc, "method")[3], "Sparse SE: delta method for lambda.z")
  # The delta method is the default
  args$options <- list()
  expect_equal(do.call(pk.calc.aucinf.obs_sparse, args), auc)
  # The point estimates do not depend on the standard error method
  args$options <- list(sparse_lambda_z_se = "none")
  expect_equal(auc$aucinf.obs, do.call(pk.calc.aucinf.obs_sparse, args)$aucinf.obs)
  expect_equal(aumc$aumcinf.obs, do.call(pk.calc.aumcinf.obs_sparse, args)$aumcinf.obs)
})

test_that("the delta-method standard error covers the covariances of a batch design", {
  # Three batches of four animals, each batch sampled at three times (and the
  # first batch predose)
  d_batch <-
    data.frame(
      time = rep(c(0, 0.5, 2, 6, 1, 4, 12, 3, 8, 24), each = 4),
      subject = rep(c(rep(1:4, 4), rep(5:8, 3), rep(9:12, 3))),
      conc =
        c(0, 0, 0, 0,  4.1, 3.2, 5.0, 3.8,  6.9, 5.6, 7.7, 6.1,  4.4, 3.5, 5.3, 3.9,
          6.0, 4.8, 6.8, 5.1,  6.3, 5.0, 7.1, 5.6,  2.0, 1.5, 2.4, 1.7,
          7.1, 5.9, 7.9, 6.4,  3.1, 2.4, 3.6, 2.7,  0.40, 0.29, 0.47, 0.33)
    )
  hl <- sparse_inf_half_life(d_batch)
  auc <-
    pk.calc.aucinf.obs_sparse(
      conc = d_batch$conc, time = d_batch$time, subject = d_batch$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points,
      options = list(sparse_lambda_z_se = "delta")
    )
  # The covariance of the means:  r_ij sigma_ij / (r_i r_j), with Holder's
  # covariance sigma_ij
  sparse_pk <- sparse_mean(as_sparse_pk(conc = d_batch$conc, time = d_batch$time, subject = d_batch$subject))
  sigma <- cov_holder(sparse_pk)
  subjects <- lapply(sparse_pk, `[[`, "subject")
  r_both <- matrix(0, length(subjects), length(subjects))
  for (i in seq_along(subjects)) {
    for (j in seq_along(subjects)) {
      r_both[i, j] <- length(intersect(subjects[[i]], subjects[[j]]))
    }
  }
  cov_means <- r_both*sigma/outer(diag(r_both), diag(r_both))
  means <- sparse_pk_attribute(sparse_pk, "mean")
  times <- sparse_pk_attribute(sparse_pk, "time")
  idx_hl <- which(times >= hl$lambda.z.time.first & times <= hl$lambda.z.time.last)
  gradient <- numeric(length(means))
  for (j in seq_along(means)) {
    h <- 1e-6*max(means[j], 1)
    up <- down <- means
    up[j] <- up[j] + h
    down[j] <- down[j] - h
    gradient[j] <- (sparse_inf_from_means(up, times, idx_hl, FALSE) - sparse_inf_from_means(down, times, idx_hl, FALSE))/(2*h)
  }
  expect_equal(auc$aucinf.obs_se, sqrt(drop(t(gradient) %*% cov_means %*% gradient)), tolerance = 1e-6)
  expect_false(is.na(auc$aucinf.obs_df))
})

test_that("sparse AUMCinf,obs with lambda.z known extrapolates the moment at tlast", {
  hl <- sparse_inf_half_life(d_sparse_inf)
  result <-
    pk.calc.aumcinf.obs_sparse(
      conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points,
      options = list(sparse_lambda_z_se = "none")
    )
  times <- sort(unique(d_sparse_inf$time))
  means <- unname(tapply(d_sparse_inf$conc, d_sparse_inf$time, mean))
  s2 <- unname(tapply(d_sparse_inf$conc, d_sparse_inf$time, stats::var))
  w <- c(0, diff(times)/2) + c(diff(times)/2, 0)
  tlast <- 24
  clast <- means[length(means)]
  # Weights on the moment means t*ybar, whose variance is t^2 s^2/n
  g <- w
  g[length(g)] <- g[length(g)] + 1/hl$lambda.z + 1/(tlast*hl$lambda.z^2)
  expect_equal(result$aumcinf.obs, sum(w*times*means) + tlast*clast/hl$lambda.z + clast/hl$lambda.z^2)
  expect_equal(result$aumcinf.obs_se, sqrt(sum(g^2*times^2*s2/4)))
})

test_that("sparse AUCinf,obs and AUMCinf,obs are NA without a lambda.z", {
  result <-
    pk.calc.aucinf.obs_sparse(
      conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
      lambda.z = NA_real_, lambda.z.time.first = NA_real_, lambda.z.time.last = NA_real_,
      lambda.z.n.points = NA_integer_
    )
  expect_true(all(is.na(unlist(result))))
})

test_that("sparse AUCinf,obs and AUMCinf,obs are NA without a sample at time 0, like the sparse AUClast", {
  d_late <- d_sparse_inf[d_sparse_inf$time > 0, ]
  hl <- sparse_inf_half_life(d_late)
  args <-
    list(
      conc = d_late$conc, time = d_late$time, subject = d_late$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points
    )
  expect_warning(
    auclast <- pk.calc.sparse_auclast(conc = d_late$conc, time = d_late$time, subject = d_late$subject),
    class = "pknca_warning_auc_before_first"
  )
  expect_true(is.na(auclast$sparse_auclast))
  expect_warning(auc <- do.call(pk.calc.aucinf.obs_sparse, args), class = "pknca_warning_auc_before_first")
  expect_warning(aumc <- do.call(pk.calc.aumcinf.obs_sparse, args), class = "pknca_warning_auc_before_first")
  expect_true(all(is.na(unlist(auc))))
  expect_true(all(is.na(unlist(aumc))))
})

test_that("the delta-method standard error needs identifiable log-linear half-life points", {
  hl <- sparse_inf_half_life(d_sparse_inf)
  args <-
    list(
      conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points + 1,
      options = list(sparse_lambda_z_se = "delta")
    )
  expect_warning(
    result <- do.call(pk.calc.aucinf.obs_sparse, args),
    class = "pknca_warning_sparse_lambda_z_points"
  )
  expect_false(is.na(result$aucinf.obs))
  expect_true(is.na(result$aucinf.obs_se))
  args$lambda.z.n.points <- hl$lambda.z.n.points
  args$options <- list(sparse_lambda_z_se = "none")
  yuan <- do.call(pk.calc.aucinf.obs_sparse, args)
  # Without the log-linear half-life, the estimate is kept and the standard
  # error is NA
  args$options <- list(sparse_lambda_z_se = "delta", hl_method = "tobit")
  expect_warning(
    result <- do.call(pk.calc.aucinf.obs_sparse, args),
    class = "pknca_warning_sparse_lambda_z_se_hl_method"
  )
  expect_equal(result$aucinf.obs, yuan$aucinf.obs)
  expect_true(is.na(result$aucinf.obs_se))
  expect_true(is.na(result$aucinf.obs_df))
})

test_that("pk.nca() calculates sparse AUCinf,obs and AUMCinf,obs with their standard errors", {
  o_data <-
    PKNCAdata(
      PKNCAconc(d_sparse_inf, conc ~ time | subject, sparse = TRUE),
      intervals = data.frame(start = 0, end = Inf, aucinf.obs = TRUE, aumcinf.obs = TRUE),
      options = list(sparse_lambda_z_se = "delta")
    )
  o_nca <- suppressMessages(pk.nca(o_data))
  d_res <- as.data.frame(o_nca)
  hl <- sparse_inf_half_life(d_sparse_inf)
  direct <-
    pk.calc.aucinf.obs_sparse(
      conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
      lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
      lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points,
      options = list(sparse_lambda_z_se = "delta")
    )
  result_values <- stats::setNames(d_res$PPORRES, d_res$PPTESTCD)
  expect_equal(result_values[["aucinf.obs"]], direct$aucinf.obs)
  expect_equal(result_values[["aucinf.obs_se"]], direct$aucinf.obs_se)
  expect_equal(result_values[["aucinf.obs_df"]], direct$aucinf.obs_df)
  expect_false(is.na(result_values[["aumcinf.obs_se"]]))
  expect_match(d_res$PPANMETH[d_res$PPTESTCD == "aucinf.obs"], "Sparse SE: delta method for lambda.z", fixed = TRUE)
  # The summary shows the estimate with its standard error
  o_summary <- summary(o_nca)
  expect_equal(
    o_summary$aucinf.obs,
    sprintf("%s [%s]", signifString(direct$aucinf.obs, 3), signifString(direct$aucinf.obs_se, 3))
  )
})

test_that("pk.nca() sparse aucinf.obs and aumcinf.obs are linear only and ignore auc.method", {
  # On d_sparse_inf:
  #   times   = c(0, 0.5, 1, 2, 4, 6, 8, 12, 24)
  #   means   = c(0, 4.075, 6.3, 7.05, 5.3, 4, 2.975, 1.65, 0.3275)
  #   weights = c(0.25, 0.5, 0.75, 1.5, 2, 2, 3, 8, 6)
  # Linear AUClast = sum(weights * means) = 60.0275;
  # linear AUMClast = sum(weights * times * means) = 394.25375.
  # Half-life fit on the last 5 mean points (t = 4..24) gives
  #   lambda.z = 0.139165742216926,
  #   aucinf.obs  = 60.0275 + 0.3275 / lambda.z = 62.3808090456235,
  #   aumcinf.obs = 394.25375 + 24 * 0.3275 / lambda.z + 0.3275 / lambda.z^2
  #               = 467.6432845429439.
  o_conc <- PKNCAconc(d_sparse_inf, conc ~ time | subject, sparse = TRUE)
  d_intervals <-
    data.frame(
      start = 0, end = Inf,
      aucinf.obs = TRUE, aumcinf.obs = TRUE, aucinf.pred = TRUE
    )
  o_data_linear <-
    PKNCAdata(
      o_conc,
      intervals = d_intervals,
      options = list(auc.method = "linear")
    )
  o_data_linlog <-
    PKNCAdata(
      o_conc,
      intervals = d_intervals,
      options = list(auc.method = "lin up/log down")
    )

  expect_no_message(res_linear <- pk.nca(o_data_linear))
  expect_message(
    res_linlog <- pk.nca(o_data_linlog),
    class = "pknca_message_sparse_auc_method",
    regexp = "aucinf\\.obs, aumcinf\\.obs"
  )

  df_linear <- as.data.frame(res_linear)
  df_linlog <- as.data.frame(res_linlog)
  val_linear <- stats::setNames(df_linear$PPORRES, df_linear$PPTESTCD)
  val_linlog <- stats::setNames(df_linlog$PPORRES, df_linlog$PPTESTCD)

  expect_equal(val_linear[["aucinf.obs"]], 62.3808090456235, tolerance = 1e-10)
  expect_equal(val_linlog[["aucinf.obs"]], 62.3808090456235, tolerance = 1e-10)
  expect_equal(val_linlog[["aucinf.obs"]], val_linear[["aucinf.obs"]])
  expect_equal(val_linlog[["aucinf.obs_se"]], val_linear[["aucinf.obs_se"]])
  expect_equal(val_linlog[["aucinf.obs_df"]], val_linear[["aucinf.obs_df"]])

  expect_equal(val_linear[["aumcinf.obs"]], 467.6432845429439, tolerance = 1e-10)
  expect_equal(val_linlog[["aumcinf.obs"]], 467.6432845429439, tolerance = 1e-10)
  expect_equal(val_linlog[["aumcinf.obs"]], val_linear[["aumcinf.obs"]])
  expect_equal(val_linlog[["aumcinf.obs_se"]], val_linear[["aumcinf.obs_se"]])
  expect_equal(val_linlog[["aumcinf.obs_df"]], val_linear[["aumcinf.obs_df"]])

  # Mean-profile fallback parameters without a sparse estimator follow auc.method
  expect_equal(val_linear[["aucinf.pred"]], 62.34584258141425, tolerance = 1e-10)
  expect_equal(val_linlog[["aucinf.pred"]], 59.84170269015478, tolerance = 1e-10)
})

# ============================================================================
# Sparse AUMC Tests
# ============================================================================
test_that("sparse_aumc calculates moment-based variance correctly", {
  d_sparse <- sparse_example_conc()
  
  # Calculate sparse AUMC
  sparse_aumc_batch <- pk.calc.sparse_aumc(
    conc = d_sparse$conc,
    time = d_sparse$time,
    subject = d_sparse$id
  )

  # Basic checks
  expect_true(is.numeric(sparse_aumc_batch$sparse_aumc))
  expect_true(is.numeric(sparse_aumc_batch$sparse_aumc_se))
  # The AUMC is the linear-trapezoidal integral of the moment values (t*C), so
  # the expected values are those of the AUC method applied to them, as given by
  # the code in the appendix of Nedelman and Jia (1998)
  expect_equal(as.numeric(sparse_aumc_batch$sparse_aumc), 295.6202667, tolerance = 1e-9)
  expect_equal(as.numeric(sparse_aumc_batch$sparse_aumc_se), 66.92717545, tolerance = 1e-9)
  expect_equal(as.numeric(sparse_aumc_batch$sparse_aumc_df), 2.473378057, tolerance = 1e-9)
  
  # AUMC should be positive
  expect_true(sparse_aumc_batch$sparse_aumc > 0)
  expect_true(sparse_aumc_batch$sparse_aumc_se > 0)
  
  # For serial design (no repeated measures)
  sparse_aumc_serial <- pk.calc.sparse_aumc(
    conc = d_sparse$conc,
    time = d_sparse$time,
    subject = seq_len(nrow(d_sparse))
  )
  
  expect_true(is.numeric(sparse_aumc_serial$sparse_aumc))
  expect_true(is.numeric(sparse_aumc_serial$sparse_aumc_se))
  expect_true(is.numeric(sparse_aumc_serial$sparse_aumc_df))
  expect_true(!is.na(sparse_aumc_serial$sparse_aumc_df))
})

test_that("sparse_aumclast works correctly", {
  d_sparse <-
    data.frame(
      id = c(1L, 2L, 3L, 1L, 2L, 3L, 1L, 2L, 3L),
      conc = c(0, 0, 0, 1.75, 2.2, 1.58, 0.3, 0.4, 0.2),
      time = c(0, 0, 0, 1, 1, 1, 2, 2, 2)
    )
  
  result <- pk.calc.sparse_aumclast(
    conc = d_sparse$conc,
    time = d_sparse$time,
    subject = seq_len(nrow(d_sparse))
  )
  
  # Check column names
  expect_true("sparse_aumclast" %in% names(result))
  expect_true("sparse_aumc_se" %in% names(result))
  expect_true("sparse_aumc_df" %in% names(result))
  
  # Check values are reasonable
  expect_true(result$sparse_aumclast > 0)
  expect_true(result$sparse_aumc_se > 0)
})

test_that("sparse_aumclast expected errors", {
  expect_error(
    pk.calc.sparse_aumclast(auc.type = "foo"),
    class = "pknca_error_sparse_aumclast_change_auc_type"
  )
})

test_that("sparse_aumc_df and sparse_aumc_se are in the parameter list", {
  expect_true(
    all(c("sparse_aumc_df", "sparse_aumc_se", "sparse_aumclast") %in% names(get.interval.cols()))
  )
})


# ============================================================================
# Moment Mean Calculation Tests
# ============================================================================
test_that("moment means are calculated correctly", {
  # Create simple sparse_pk with known values
  d_test <- data.frame(
    subject = c(1, 2, 1, 2),
    conc = c(10, 12, 8, 6),
    time = c(1, 1, 2, 2)
  )
  
  sparse_pk <- as_sparse_pk(d_test)
  
  # Create moment data
  moment_sparse_pk <- sparse_pk
  for (idx in seq_along(moment_sparse_pk)) {
    time_i <- moment_sparse_pk[[idx]]$time
    moment_sparse_pk[[idx]]$conc <- moment_sparse_pk[[idx]]$conc * time_i
  }
  
  # Calculate means on moment data
  moment_sparse_pk_mean <- sparse_mean(
    moment_sparse_pk,
    sparse_mean_method = "arithmetic mean"
  )
  
  # Check moment means
  # At time 1: mean(1*10, 1*12) = mean(10, 12) = 11
  expect_equal(moment_sparse_pk_mean[[1]]$mean, 11)
  
  # At time 2: mean(2*8, 2*6) = mean(16, 12) = 14
  expect_equal(moment_sparse_pk_mean[[2]]$mean, 14)
  
  # Compare to concentration means (should be different at t=2)
  conc_sparse_pk_mean <- sparse_mean(sparse_pk, sparse_mean_method = "arithmetic mean")
  
  # At time 1: same as moment mean
  expect_equal(conc_sparse_pk_mean[[1]]$mean, 11)
  
  # At time 2: different from moment mean
  expect_equal(conc_sparse_pk_mean[[2]]$mean, 7)  # mean(8, 6) = 7, not 14
  expect_false(conc_sparse_pk_mean[[2]]$mean == moment_sparse_pk_mean[[2]]$mean)
})


# ============================================================================
# Per-run options forwarding
# ============================================================================
# Shared setup: serial sparse design with 3 animals per
# timepoint.  At t=2, 2 of 3 measurements are BLQ (strictly more than 50%), so
# sparse_mean zeroes that timepoint and the mean profile is
# (0,0), (1,3), (2,0), (3,2).  The default conc.blq (middle = "drop") drops the
# middle zero before integration (AUClast = 6.5); conc.blq = "keep" keeps it
# (AUClast = 4).
d_sparse_579 <-
  data.frame(
    id = 1:12,
    conc = c(0, 0, 0,   2, 3, 4,   0, 0, 1.5,   1, 2, 3),
    time = c(0, 0, 0,   1, 1, 1,   2, 2, 2,     3, 3, 3)
  )

test_that("pk.calc.sparse_auc and pk.calc.sparse_aumc use their options argument for the mean-profile integration", {
  r_default <-
    pk.calc.sparse_auclast(
      conc = d_sparse_579$conc, time = d_sparse_579$time, subject = d_sparse_579$id
    )
  r_keep <-
    pk.calc.sparse_auclast(
      conc = d_sparse_579$conc, time = d_sparse_579$time, subject = d_sparse_579$id,
      options = list(conc.blq = "keep")
    )
  expect_equal(as.numeric(r_default$sparse_auclast), 6.5)
  expect_equal(as.numeric(r_default$sparse_auc_se), 1.0408, tolerance = 1e-4)
  expect_equal(as.numeric(r_keep$sparse_auclast), 4)
  expect_equal(as.numeric(r_keep$sparse_auc_se), 0.8165, tolerance = 1e-4)

  # The same forwarding applies to the sparse AUMC.  Moment profile:
  # t*C = (0,0), (1,3), (2,0), (3,6); default drops the middle zero
  # concentration (AUMClast = 10.5); conc.blq = "keep" keeps it (AUMClast = 6).
  ra_default <-
    pk.calc.sparse_aumclast(
      conc = d_sparse_579$conc, time = d_sparse_579$time, subject = d_sparse_579$id
    )
  ra_keep <-
    pk.calc.sparse_aumclast(
      conc = d_sparse_579$conc, time = d_sparse_579$time, subject = d_sparse_579$id,
      options = list(conc.blq = "keep")
    )
  expect_equal(as.numeric(ra_default$sparse_aumclast), 10.5)
  expect_equal(as.numeric(ra_default$sparse_aumc_se), sqrt(3.75), tolerance = 1e-4)
  expect_equal(as.numeric(ra_keep$sparse_aumclast), 6)
  expect_equal(as.numeric(ra_keep$sparse_aumc_se), sqrt(25/12), tolerance = 1e-4)
})

test_that("per-PKNCAdata options affect sparse_auclast and match the global-option route", {
  o_conc <- PKNCAconc(d_sparse_579, conc ~ time | id, sparse = TRUE)
  d_intervals <- data.frame(start = 0, end = 3, sparse_auclast = TRUE)
  o_data_default <- without_sparse_deprecation(PKNCAdata(o_conc, intervals = d_intervals))
  o_data_keep <-
    without_sparse_deprecation(
      PKNCAdata(o_conc, intervals = d_intervals, options = list(conc.blq = "keep"))
    )
  res_default <- as.data.frame(suppressMessages(pk.nca(o_data_default, verbose = FALSE)))
  res_keep <- as.data.frame(suppressMessages(pk.nca(o_data_keep, verbose = FALSE)))
  expect_equal(
    res_default$PPORRES[res_default$PPTESTCD %in% "sparse_auclast"],
    6.5
  )
  expect_equal(
    res_keep$PPORRES[res_keep$PPTESTCD %in% "sparse_auclast"],
    4
  )

  # The global-option route matches the per-run route
  local_pknca_options(conc.blq = "keep")
  res_global <- as.data.frame(suppressMessages(pk.nca(o_data_default, verbose = FALSE)))
  expect_equal(
    res_global$PPORRES[res_global$PPTESTCD %in% "sparse_auclast"],
    4
  )
})

test_that("sparse_mean does not zero a timepoint with exactly 50% BLQ", {
  # Exactly 50% BLQ: the arithmetic mean is used (BLQ values count as zero)
  sparse_pk_half <- as_sparse_pk(conc = c(0, 0, 2, 4), time = rep(1, 4), subject = 1:4)
  expect_equal(
    sparse_pk_attribute(sparse_mean(sparse_pk_half), "mean"),
    1.5
  )
  # Strictly more than 50% BLQ: the mean is zeroed
  sparse_pk_most <- as_sparse_pk(conc = c(0, 0, 0, 4), time = rep(1, 4), subject = 1:4)
  expect_equal(
    sparse_pk_attribute(sparse_mean(sparse_pk_most), "mean"),
    0
  )
})

# ============================================================================
# Integration Tests
# ============================================================================
test_that("sparse AUC and AUMC integrate correctly with PKNCA workflow", {
  d_sparse <- data.frame(
    id = rep(1:3, 4),
    conc = c(0, 0, 0, 10, 11, 9, 6, 7, 5, 2, 3, 1),
    time = c(0, 0, 0, 1, 1, 1, 2, 2, 2, 4, 4, 4)
  )
  
  # Calculate both AUC and AUMC (every subject at every time)
  auc_result <- pk.calc.sparse_auclast(
    conc = d_sparse$conc,
    time = d_sparse$time,
    subject = d_sparse$id
  )
  aumc_result <- pk.calc.sparse_aumclast(
    conc = d_sparse$conc,
    time = d_sparse$time,
    subject = d_sparse$id
  )
  
  # Both should return data frames with 3 columns
  expect_equal(ncol(auc_result), 3)
  expect_equal(ncol(aumc_result), 3)
  
  # Column names should be correct
  expect_true(all(c("sparse_auclast", "sparse_auc_se", "sparse_auc_df") %in% names(auc_result)))
  expect_true(all(c("sparse_aumclast", "sparse_aumc_se", "sparse_aumc_df") %in% names(aumc_result)))
  
  # All values, including the degrees of freedom, should be positive
  expect_true(all(auc_result > 0))
  expect_true(all(aumc_result > 0))
})

# ============================================================================
# Deprecation of the sparse_* / *.sparse.* interval-specification names
# ============================================================================
test_that("the deprecated sparse parameter names each map to a unified name", {
  # Every deprecated name must point at a registered replacement, and the
  # replacement must not itself be deprecated
  expect_setequal(
    names(deprecated_sparse_parameters),
    c("sparse_auclast", "sparse_auc_se", "sparse_auc_df",
      "sparse_aumclast", "sparse_aumc_se", "sparse_aumc_df",
      "cl.sparse.last", "mrt.sparse.last", "kel.sparse.last",
      "vss.sparse.last", "vz.sparse.last")
  )
  expect_true(all(deprecated_sparse_parameters %in% names(get.interval.cols())))
  expect_equal(
    intersect(deprecated_sparse_parameters, names(deprecated_sparse_parameters)),
    character()
  )
})

test_that("requesting a deprecated sparse parameter warns with its replacement", {
  d_sparse <- data.frame(id = 1:8, conc = c(0, 0, 2, 3, 1, 1.5, 0.4, 0.6), time = rep(c(0, 1, 2, 4), each = 2))
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE)

  rlang::reset_warning_verbosity("pknca_deprecated_sparse_sparse_auclast")
  expect_warning(
    PKNCAdata(o_conc_sparse, intervals = data.frame(start = 0, end = 4, sparse_auclast = TRUE)),
    regexp = "deprecated, and the old name keeps working.*sparse_auclast -> auclast",
    class = "pknca_warning_deprecated_sparse_parameter"
  )
  # Only once per session for the same request
  expect_no_warning(
    PKNCAdata(o_conc_sparse, intervals = data.frame(start = 0, end = 4, sparse_auclast = TRUE)),
    class = "pknca_warning_deprecated_sparse_parameter"
  )

  # vz.sparse.last maps to vz.last with the same value, so there is no value-change note
  rlang::reset_warning_verbosity("pknca_deprecated_sparse_vz.sparse.last")
  vz_deprecation <-
    tryCatch(
      PKNCAdata(o_conc_sparse, intervals = data.frame(start = 0, end = 4, vz.sparse.last = TRUE)),
      pknca_warning_deprecated_sparse_parameter = function(w) w
    )
  expect_s3_class(vz_deprecation, "pknca_warning_deprecated_sparse_parameter")
  expect_match(conditionMessage(vz_deprecation), "vz.sparse.last -> vz.last", fixed = TRUE)
  expect_false(grepl("1/MRT", conditionMessage(vz_deprecation), fixed = TRUE))

  # A dependency that the user did not name is not reported:  cl.sparse.last is
  # calculated from sparse_auclast, but the user wrote only the one column
  rlang::reset_warning_verbosity("pknca_deprecated_sparse_cl.sparse.last")
  deprecation <-
    tryCatch(
      PKNCAdata(o_conc_sparse, intervals = data.frame(start = 0, end = 4, cl.sparse.last = TRUE)),
      pknca_warning_deprecated_sparse_parameter = function(w) w
    )
  expect_match(conditionMessage(deprecation), "cl.sparse.last -> cl.last", fixed = TRUE)
  expect_false(grepl("sparse_auclast", conditionMessage(deprecation), fixed = TRUE))

  # The unified names are silent
  expect_no_warning(
    PKNCAdata(o_conc_sparse, intervals = data.frame(start = 0, end = 4, auclast = TRUE, vz.last = TRUE)),
    class = "pknca_warning_deprecated_sparse_parameter"
  )
})

test_that("the deprecated sparse names give the same values as their unified replacements", {
  d_sparse <- sparse_example_conc(include_dose = FALSE)
  o_conc_sparse <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE)
  d_dose <- data.frame(id = unique(d_sparse$id), dose = 100, time = 0)
  o_dose <- PKNCAdose(d_dose, dose~time|id, route = "intravascular")
  d_intervals <-
    data.frame(
      start = 0, end = 24,
      sparse_auclast = TRUE, sparse_aumclast = TRUE,
      cl.sparse.last = TRUE, mrt.sparse.last = TRUE, kel.sparse.last = TRUE,
      vss.sparse.last = TRUE, vz.sparse.last = TRUE,
      auclast = TRUE, aumclast = TRUE,
      cl.last = TRUE, mrt.last = TRUE, kel.last = TRUE, vss.last = TRUE, vz.last = TRUE
    )
  o_nca <-
    suppressMessages(suppressWarnings(
      pk.nca(PKNCAdata(o_conc_sparse, o_dose, intervals = d_intervals))
    ))
  df_result <- as.data.frame(o_nca)
  value_of <- function(x) df_result$PPORRES[df_result$PPTESTCD %in% x]

  # Every deprecated sparse name matches its unified replacement
  expect_equal(value_of("auclast"), value_of("sparse_auclast"))
  expect_equal(value_of("aumclast"), value_of("sparse_aumclast"))
  expect_equal(value_of("cl.last"), value_of("cl.sparse.last"))
  expect_equal(value_of("mrt.last"), value_of("mrt.sparse.last"))
  expect_equal(value_of("kel.last"), value_of("kel.sparse.last"))
  expect_equal(value_of("vss.last"), value_of("vss.sparse.last"))
  # Both vz.sparse.last and vz.last divide by the lambda.z fitted on the mean
  # profile, which these data cannot fit (only two points after the peak)
  expect_equal(value_of("vz.sparse.last"), NA_real_)
  expect_equal(value_of("vz.last"), NA_real_)
})

test_that("vz.sparse.last uses lambda.z from the mean profile, not 1/MRT", {
  # Biexponential mean profile: rapid distribution over 0-2 h followed by an
  # exact monoexponential terminal phase over 4-16 h with half-life = 4 h
  # (lambda.z = log(2)/4), linear AUClast = 78.5, and linear AUMClast = 110.
  times <- c(0, 1, 2, 4, 8, 12, 16)
  mean_conc <- c(100, 10, 4, 2, 1, 0.5, 0.25)
  d_sparse <-
    data.frame(
      id = seq_len(2L * length(times)),
      time = rep(times, each = 2L),
      conc = as.numeric(rbind(0.9 * mean_conc, 1.1 * mean_conc))
    )
  d_dose <- data.frame(id = unique(d_sparse$id), dose = 100, time = 0)
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE)
  o_dose <- PKNCAdose(d_dose, dose ~ time | id, route = "intravascular")
  d_intervals <-
    data.frame(
      start = 0, end = 16,
      cl.sparse.last = TRUE,
      kel.sparse.last = TRUE,
      vss.sparse.last = TRUE,
      vz.sparse.last = TRUE,
      vz.last = TRUE,
      lambda.z = TRUE
    )
  o_nca <-
    without_sparse_auc_method_note(without_sparse_deprecation(
      pk.nca(PKNCAdata(o_conc, o_dose, intervals = d_intervals))
    ))
  df_res <- as.data.frame(o_nca)
  val <- stats::setNames(df_res$PPORRES, df_res$PPTESTCD)

  expected_auclast <- 78.5
  expected_aumclast <- 110
  expected_cl <- 100 / expected_auclast
  expected_lambda_z <- log(2) / 4
  expected_vss <- expected_cl * (expected_aumclast / expected_auclast)
  expected_vz <- expected_cl / expected_lambda_z

  expect_equal(val[["cl.sparse.last"]], expected_cl, tolerance = 1e-12)
  expect_equal(val[["lambda.z"]], expected_lambda_z, tolerance = 1e-12)
  expect_equal(val[["vss.sparse.last"]], expected_vss, tolerance = 1e-12)
  expect_equal(val[["vz.sparse.last"]], expected_vz, tolerance = 1e-12)
  expect_equal(val[["vz.sparse.last"]], val[["vz.last"]], tolerance = 1e-12)
  # On a biexponential profile, Vz (CL / lambda.z) differs from Vss (CL * MRT)
  expect_gt(abs(val[["vz.sparse.last"]] - val[["vss.sparse.last"]]), 5)

  # Half-life exclusions reach vz.sparse.last through its lambda.z dependency
  expect_true("vz.sparse.last" %in% get.parameter.deps("half.life"))
  expect_true("vz.sparse.last" %in% exclude_nca_halflife_affected_parameters())
  # span.ratio is (16 - 4) / 4 = 3, so a threshold of 4 excludes half-life
  # dependents including vz.sparse.last while leaving Vss and CL untouched
  o_excl <- exclude(o_nca, FUN = exclude_nca_span.ratio(min.span.ratio = 4))
  df_excl <- as.data.frame(o_excl)
  excl_of <- stats::setNames(df_excl$exclude, df_excl$PPTESTCD)
  expect_equal(excl_of[["vz.sparse.last"]], "span.ratio < 4")
  expect_equal(excl_of[["vz.last"]], "span.ratio < 4")
  expect_equal(excl_of[["vss.sparse.last"]], NA_character_)
  expect_equal(excl_of[["cl.sparse.last"]], NA_character_)
  expect_equal(excl_of[["kel.sparse.last"]], NA_character_)
})

test_that("vz.sparse.last handles degenerate sparse profiles", {
  # Single time point: lambda.z cannot be estimated and its exclusion reaches vz.sparse.last
  d_single <- data.frame(id = 1:2, time = c(0, 0), conc = c(9, 11))
  d_dose_single <- data.frame(id = 1:2, dose = 100, time = 0)
  expect_warning(
    o_single <-
      without_sparse_auc_method_note(without_sparse_deprecation(
        pk.nca(PKNCAdata(
          PKNCAconc(d_single, conc ~ time | id, sparse = TRUE),
          PKNCAdose(d_dose_single, dose ~ time | id, route = "intravascular"),
          intervals = data.frame(start = 0, end = 24, vz.sparse.last = TRUE)
        ))
      )),
    class = "pknca_warning_halflife_too_few_points"
  )
  df_single <- as.data.frame(o_single)
  expect_equal(df_single$PPORRES[df_single$PPTESTCD == "vz.sparse.last"], NA_real_)
  expect_equal(
    df_single$exclude[df_single$PPTESTCD == "vz.sparse.last"],
    df_single$exclude[df_single$PPTESTCD == "lambda.z"]
  )

  # All-NA concentrations: nothing can be calculated, which is an error
  d_na <- data.frame(id = 1:4, time = c(0, 0, 1, 1), conc = rep(NA_real_, 4))
  d_dose_na <- data.frame(id = 1:4, dose = 100, time = 0)
  expect_error(
    without_sparse_auc_method_note(without_sparse_deprecation(
      suppressWarnings(pk.nca(PKNCAdata(
        PKNCAconc(d_na, conc ~ time | id, sparse = TRUE),
        PKNCAdose(d_dose_na, dose ~ time | id, route = "intravascular"),
        intervals = data.frame(start = 0, end = 24, vz.sparse.last = TRUE)
      )))
    )),
    class = "pknca_error_no_results"
  )
})

# ============================================================================
# Imputation and the sparse estimators
# ============================================================================
# User imputation helpers for sparse-imputation error tests
sparse_test_impute_nonzero_start <- function(conc, time, start = 0, ..., options = list()) {
  ret <- data.frame(conc = conc, time = time)
  ret$conc[ret$time %in% start] <- 5
  ret
}

sparse_test_impute_add_mid <- function(conc, time, ..., options = list()) {
  ret <- rbind(data.frame(conc = conc, time = time), data.frame(conc = 5, time = 12))
  ret[order(ret$time), ]
}

sparse_test_impute_zero_mid <- function(conc, time, ..., options = list()) {
  ret <- data.frame(conc = conc, time = time)
  ret$conc[ret$time %in% 6] <- 0
  ret
}

test_that("start_cmin imputes the mean profile Cmin as a fixed start value for sparse estimators", {
  d_sparse <-
    data.frame(
      id = 1:9,
      conc = c(1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 0.3, 0.0421, 0.231),
      time = rep(c(1, 6, 24), each = 3)
    )
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE)
  o_data <-
    PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = 24, auclast = TRUE),
      impute = "start_cmin"
    )
  res <- as.data.frame(suppressMessages(pk.nca(o_data)))
  vals <- stats::setNames(res$PPORRES, res$PPTESTCD)

  # Means at t = 1, 6, 24 are 5.53/3, 9.14/3, 0.5731/3; Cmin = 0.5731/3
  # (not the individual minimum 0.0421).  Weights at t = 0, 1, 6, 24 are
  # 0.5, 3, 11.5, 9; t = 0 is fixed so it contributes no variance.
  expected_auc <- (0.5 * 0.5731 + 3 * 5.53 + 11.5 * 9.14 + 9 * 0.5731) / 3
  expected_se <- sqrt(
    (3^2 * stats::var(c(1.75, 2.2, 1.58)) +
       11.5^2 * stats::var(c(4.63, 2.99, 1.52)) +
       9^2 * stats::var(c(0.3, 0.0421, 0.231))) / 3
  )
  expect_equal(vals[["auclast"]], expected_auc, tolerance = 1e-12)
  expect_equal(vals[["auclast_se"]], expected_se, tolerance = 1e-12)

  # Matches the dense linear AUC of the mean profile
  d_mean <- stats::aggregate(conc ~ time, d_sparse, mean)
  d_mean$grp <- 1
  res_dense <- as.data.frame(suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_mean, conc ~ time | grp),
    intervals = data.frame(start = 0, end = 24, auclast = TRUE),
    impute = "start_cmin",
    options = list(auc.method = "linear")
  ))))
  expect_equal(vals[["auclast"]], res_dense$PPORRES[1], tolerance = 1e-12)

  # Legacy sparse_auclast gives the same estimate and SE
  o_data_legacy <-
    without_sparse_deprecation(
      PKNCAdata(
        o_conc,
        intervals = data.frame(start = 0, end = 24, sparse_auclast = TRUE),
        impute = "start_cmin"
      )
    )
  res_legacy <- as.data.frame(suppressMessages(pk.nca(o_data_legacy)))
  vals_legacy <- stats::setNames(res_legacy$PPORRES, res_legacy$PPTESTCD)
  expect_equal(vals_legacy[["sparse_auclast"]], expected_auc, tolerance = 1e-12)
  expect_equal(vals_legacy[["sparse_auc_se"]], expected_se, tolerance = 1e-12)
})

test_that("unsupported sparse imputations signal pknca_error_sparse_impute", {
  d_sparse <-
    data.frame(
      id = 1:12,
      conc = c(1, 2, 3, 1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 0.3, 0.0421, 0.231),
      time = rep(c(0, 1, 6, 24), each = 3)
    )
  o_conc <- PKNCAconc(d_sparse, conc ~ time | id, sparse = TRUE)
  # end_conc_drop drops the samples at end = 24, which is refused for sparse
  # estimators
  o_data <-
    PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = 24, auclast = TRUE),
      impute = "end_conc_drop"
    )
  expect_error(
    suppressMessages(pk.nca(o_data)),
    regexp = "sparse estimators support only start-time imputations.*'end_conc_drop' changed the pooled samples.*interval start=0, end=24.*calculated from the pooled samples: auclast",
    class = "pknca_error_sparse_impute"
  )
  # It is a diagnosed problem, so it does not ask for a bug report
  cnd <- rlang::catch_cnd(suppressMessages(pk.nca(o_data)))
  expect_false(grepl("report a bug", conditionMessage(cnd), fixed = TRUE))

  # The same imputation with only mean-profile parameters is fine
  o_data_dense_params <-
    PKNCAdata(
      o_conc,
      intervals = data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE),
      impute = "end_conc_drop"
    )
  expect_no_error(suppressMessages(suppressWarnings(pk.nca(o_data_dense_params))))

  # Legacy sparse_auclast refuses it too
  o_data_legacy <-
    without_sparse_deprecation(
      PKNCAdata(
        o_conc,
        intervals = data.frame(start = 0, end = 24, sparse_auclast = TRUE),
        impute = "end_conc_drop"
      )
    )
  expect_error(
    suppressMessages(pk.nca(o_data_legacy)),
    class = "pknca_error_sparse_impute"
  )

  # User methods that overwrite measured start samples with a nonzero value,
  # add a nonzero value outside start, or modify measured non-start samples
  # are all refused
  local_global_fun("PKNCA_impute_method_test_nonzero_start", sparse_test_impute_nonzero_start)
  local_global_fun("PKNCA_impute_method_test_add_mid", sparse_test_impute_add_mid)
  local_global_fun("PKNCA_impute_method_test_zero_mid", sparse_test_impute_zero_mid)
  for (imp in c("test_nonzero_start", "test_add_mid", "test_zero_mid")) {
    o_bad <-
      PKNCAdata(
        o_conc,
        intervals = data.frame(start = 0, end = 24, auclast = TRUE),
        impute = imp
      )
    expect_error(
      suppressMessages(pk.nca(o_bad)),
      class = "pknca_error_sparse_impute",
      info = imp
    )
  }
})

test_that("a sparse AUC needs a time-0 concentration, measured or imputed as zero", {
  # Serial sacrifice without a time-0 sample
  d_no_zero <- d_sparse_inf[d_sparse_inf$time > 0, ]
  d_no_zero$id <- seq_len(nrow(d_no_zero))
  # The same animals with known zero concentrations at time 0 from three more
  # animals
  d_zero <- rbind(data.frame(time = 0, conc = 0, id = 100 + 1:3), d_no_zero[, c("time", "conc", "id")])
  params <- c("auclast", "aumclast", "aucall", "aumcall", "aucinf.obs", "aumcinf.obs")
  d_intervals <- data.frame(start = 0, end = Inf)
  d_intervals[params] <- TRUE
  res_missing <-
    as.data.frame(suppressMessages(suppressWarnings(pk.nca(
      PKNCAdata(PKNCAconc(d_no_zero, conc~time|id, sparse = TRUE), intervals = d_intervals)
    ))))
  res_imputed <-
    as.data.frame(suppressMessages(pk.nca(
      PKNCAdata(PKNCAconc(d_no_zero, conc~time|id, sparse = TRUE), intervals = d_intervals, impute = "start_conc0")
    )))
  res_zero <-
    as.data.frame(suppressMessages(pk.nca(
      PKNCAdata(PKNCAconc(d_zero, conc~time|id, sparse = TRUE), intervals = d_intervals)
    )))
  all_params <- c(params, paste0(params, "_se"), paste0(params, "_df"))
  for (current_param in all_params) {
    value_missing <- res_missing$PPORRES[res_missing$PPTESTCD == current_param]
    value_imputed <- res_imputed$PPORRES[res_imputed$PPTESTCD == current_param]
    value_zero <- res_zero$PPORRES[res_zero$PPTESTCD == current_param]
    # Without a time-0 concentration, every sparse AUC and AUMC is missing
    expect_equal(value_missing, NA_real_, info = current_param)
    # An imputed zero is a known concentration:  the estimates, standard
    # errors, and degrees of freedom match those of measured zeros, which have
    # no variance
    expect_equal(value_imputed, value_zero, info = current_param)
    expect_false(is.na(value_imputed), info = current_param)
  }
  expect_true(all(grepl("Imputation: start_conc0", res_imputed$PPANMETH, fixed = TRUE)))
})

# The sparse auclast, aumclast, and their standard errors of `d_conc` with the
# imputation `impute`
sparse_test_impute_values <- function(d_conc, impute) {
  params <- c("auclast", "aumclast")
  d_intervals <- data.frame(start = 0, end = 24)
  d_intervals[params] <- TRUE
  res <-
    as.data.frame(suppressMessages(suppressWarnings(pk.nca(
      PKNCAdata(PKNCAconc(d_conc, conc ~ time | id, sparse = TRUE), intervals = d_intervals, impute = impute)
    ))))
  res <- res[res$PPTESTCD %in% c(params, paste0(params, "_se")), ]
  stats::setNames(res$PPORRES, res$PPTESTCD)
}

# Every result (parameter, value, and exclusion, sorted by parameter) of the
# sparse `d_conc` over 0 to 12 with the imputation `impute`
sparse_test_impute_all <- function(d_conc, impute) {
  d_intervals <-
    data.frame(start = 0, end = 12, auclast = TRUE, cmax = TRUE, count.conc = TRUE, count.conc.measured = TRUE)
  res <-
    as.data.frame(suppressWarnings(suppressMessages(pk.nca(
      PKNCAdata(PKNCAconc(d_conc, conc ~ time | id, sparse = TRUE), intervals = d_intervals, impute = impute)
    ))))
  res <- as.data.frame(res[order(res$PPTESTCD), c("PPTESTCD", "PPORRES", "exclude")])
  rownames(res) <- NULL
  res
}

test_that("a missing sample at the start time is no sample for the start imputations", {
  d_base <-
    data.frame(
      id = 1:9,
      conc = c(1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 0.3, 0.0421, 0.231),
      time = rep(c(1, 6, 24), each = 3)
    )
  # Three animals at time 0 whose samples are all missing, and one missing
  # beside two measured zeros
  d_all_missing <- rbind(data.frame(id = 101:103, conc = NA_real_, time = 0), d_base)
  d_one_missing <- rbind(data.frame(id = 101:103, conc = c(NA, 0, 0), time = 0), d_base)
  d_two_zero <- rbind(data.frame(id = 102:103, conc = 0, time = 0), d_base)
  expected <- c(auclast = 42.286025, auclast_se = 10.3677, aumclast = 257.0128, aumclast_se = 64.1776)
  # start_predose_conc0 adds a known zero at a time without samples, as without
  # the missing rows
  expect_equal(sparse_test_impute_values(d_all_missing, "start_predose_conc0"), expected, tolerance = 1e-5)
  expect_equal(
    sparse_test_impute_values(d_all_missing, "start_predose_conc0"),
    sparse_test_impute_values(d_base, "start_predose_conc0")
  )
  # start_cmin adds the mean profile's Cmin as a fixed value at time 0, with
  # and without the missing rows at time 0
  expected_cmin <- expected
  expected_cmin[["auclast"]] <-
    expected[["auclast"]] + 0.5 * mean(c(0.3, 0.0421, 0.231))
  expect_equal(sparse_test_impute_values(d_all_missing, "start_cmin"), expected_cmin, tolerance = 1e-5)
  expect_equal(
    sparse_test_impute_values(d_all_missing, "start_cmin"),
    sparse_test_impute_values(d_base, "start_cmin")
  )
  # Beside measured zeros, nothing is imputed:  the result of the measured
  # zeros
  for (current in c("start_cmin", "start_predose", "start_predose_conc0")) {
    expect_equal(sparse_test_impute_values(d_one_missing, current), expected, tolerance = 1e-5, info = current)
    expect_equal(
      sparse_test_impute_values(d_one_missing, current),
      sparse_test_impute_values(d_two_zero, current),
      info = current
    )
  }
  # start_conc0 likewise:  a known zero is added where every start sample is
  # missing, and the measured zeros are kept beside a missing one, each as
  # without the missing rows
  expect_equal(sparse_test_impute_values(d_all_missing, "start_conc0"), expected, tolerance = 1e-5)
  expect_equal(
    sparse_test_impute_values(d_all_missing, "start_conc0"),
    sparse_test_impute_values(d_base, "start_conc0")
  )
  expect_equal(sparse_test_impute_values(d_one_missing, "start_conc0"), expected, tolerance = 1e-5)
  expect_equal(
    sparse_test_impute_values(d_one_missing, "start_conc0"),
    sparse_test_impute_values(d_two_zero, "start_conc0")
  )
  # A batch design (subjects 1 to 3 at 0, 2, and 8; 4 to 6 at 1, 4, and 24)
  # whose time-0 samples are missing, 0, and 0
  d_batch <-
    rbind(
      data.frame(id = 1:3, time = 0, conc = c(NA, 0, 0)),
      data.frame(id = 4:6, time = 1, conc = c(7.5, 8, 8.8)),
      data.frame(id = 1:3, time = 2, conc = c(9, 10, 11.6)),
      data.frame(id = 4:6, time = 4, conc = c(6.5, 7, 7.9)),
      data.frame(id = 1:3, time = 8, conc = c(3.6, 4, 4.7)),
      data.frame(id = 4:6, time = 24, conc = c(0, 0, 0.6))
    )
  batch_intervals <- data.frame(start = 0, end = 24, auclast = TRUE)
  batch_with <-
    as.data.frame(suppressMessages(pk.nca(
      PKNCAdata(PKNCAconc(d_batch, conc ~ time | id, sparse = TRUE), intervals = batch_intervals, impute = "start_conc0")
    )))
  batch_without <-
    as.data.frame(suppressMessages(pk.nca(
      PKNCAdata(PKNCAconc(d_batch[-1, ], conc ~ time | id, sparse = TRUE), intervals = batch_intervals, impute = "start_conc0")
    )))
  expect_equal(batch_with, batch_without)
  expect_equal(
    stats::setNames(batch_with$PPORRES, batch_with$PPTESTCD)[c("auclast", "auclast_se", "auclast_df")],
    c(auclast = 53, auclast_se = 2.397221, auclast_df = 3.959665),
    tolerance = 1e-6
  )
  # Without an imputation at the start, the missing sample changes nothing:
  # end_conc_drop drops the samples at the end, which is refused either way
  expect_error(sparse_test_impute_values(d_one_missing, "end_conc_drop"), class = "pknca_error_sparse_impute")
  expect_error(sparse_test_impute_values(d_two_zero, "end_conc_drop"), class = "pknca_error_sparse_impute")
  # Directly:  without imputation, and with an imputation that changes nothing
  # (end_conc_drop with no sample at the end), every result, the counts
  # included, is the same with and without the missing start sample
  for (current in c(NA, "end_conc_drop")) {
    expect_equal(
      sparse_test_impute_all(d_one_missing, current),
      sparse_test_impute_all(d_two_zero, current),
      info = current
    )
  }
  expect_equal(
    sparse_test_impute_all(d_one_missing, NA),
    data.frame(
      PPTESTCD = c("auclast", "auclast_df", "auclast_se", "cmax", "count.conc", "count.conc.measured"),
      PPORRES = c(13.146667, 2.243333, 2.313108, 3.046667, 3, 2),
      exclude = NA_character_
    ),
    tolerance = 1e-6,
    ignore_attr = "row.names"
  )
})

test_that("a user's imputation method receives the missing sparse samples at the start", {
  local_global_fun("PKNCA_impute_method_test_user_record", impute_test_user_record)
  d_base <-
    data.frame(
      id = 1:9,
      conc = c(1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 0.3, 0.0421, 0.231),
      time = rep(c(1, 6, 24), each = 3)
    )
  d_all_missing <- rbind(data.frame(id = 101:103, conc = NA_real_, time = 0), d_base)
  # The pooled samples are imputed last, so the record is theirs:  the three
  # missing samples at 0 are in it
  impute_test_user_seen$conc <- NULL
  values_user <- sparse_test_impute_values(d_all_missing, "test_user_record")
  expect_equal(impute_test_user_seen$conc, d_all_missing$conc[order(d_all_missing$time)])
  # A method that changes nothing gives the results without imputation
  expect_equal(values_user, sparse_test_impute_values(d_all_missing, NA))
  # First in a chain before a start method, it still receives them, and the
  # start method then treats them as no samples
  impute_test_user_seen$conc <- NULL
  expect_equal(
    sparse_test_impute_values(d_all_missing, "test_user_record,start_predose_conc0"),
    sparse_test_impute_values(d_all_missing, "start_predose_conc0")
  )
  expect_equal(sum(is.na(impute_test_user_seen$conc)), 3)
})

test_that("as_sparse_pk() marks a time with only missing subjects as imputed", {
  sparse_pk <- as_sparse_pk(conc = c(0, 1, 2, 3), time = c(0, 1, 1, 2), subject = c(NA, 1, 2, 3))
  expect_equal(vapply(sparse_pk, `[[`, "imputed", FUN.VALUE = TRUE), c(TRUE, FALSE, FALSE))
  expect_error(
    as_sparse_pk(conc = c(0, 1, 2, 3), time = c(0, 1, 1, 2), subject = c(NA, 1, NA, 3)),
    class = "pknca_error_sparse_pk_mixed_imputed"
  )
  # The imputed time enters the estimate but not the variance
  sparse_pk <- sparse_auc_weight_linear(sparse_mean(sparse_pk))
  expect_equal(length(sparse_pk_weighted(sparse_pk)), 2)
})

test_that("an imputation that leaves the pooled samples alone still calculates", {
  # A time-0 sample of 0 already exists, so start_conc0 changes nothing
  d_sparse <-
    data.frame(
      id = 1:12,
      conc = c(0, 0, 0, 1.75, 2.2, 1.58, 4.63, 2.99, 1.52, 0.3, 0.0421, 0.231),
      time = rep(c(0, 1, 6, 24), each = 3)
    )
  o_conc <- PKNCAconc(d_sparse, conc~time|id, sparse = TRUE)
  d_intervals <- data.frame(start = 0, end = 24, auclast = TRUE)
  res_imputed <-
    as.data.frame(suppressMessages(pk.nca(
      PKNCAdata(o_conc, intervals = d_intervals, impute = "start_conc0")
    )))
  res_plain <-
    as.data.frame(suppressMessages(pk.nca(PKNCAdata(o_conc, intervals = d_intervals))))
  # The values match the un-imputed run; only the reported method differs
  expect_equal(res_imputed$PPTESTCD, res_plain$PPTESTCD)
  expect_equal(res_imputed$PPORRES, res_plain$PPORRES)
  expect_true(all(grepl("Imputation: start_conc0", res_imputed$PPANMETH, fixed = TRUE)))
})

# The variance of sum_i w_i ybar_i in matrix form (equation 7.vii of Nedelman
# and Jia 1998) with the Holder covariance, and its general Satterthwaite
# degrees of freedom:  the reference for the stratum calculation
sparse_var_matrix_reference <- function(sparse_pk) {
  covariance <- cov_holder(sparse_pk)
  weights <- sparse_pk_attribute(sparse_pk, "weight")
  subjects <- lapply(sparse_pk, `[[`, "subject")
  r_both <- matrix(0, length(subjects), length(subjects))
  for (i in seq_along(subjects)) {
    for (j in seq_along(subjects)) {
      r_both[i, j] <- length(intersect(subjects[[i]], subjects[[j]]))
    }
  }
  r <- diag(r_both)
  structure(
    drop(t(weights) %*% (r_both*covariance/outer(r, r)) %*% weights),
    df = sparse_satterthwaite_df(sparse_pk = sparse_pk, weights = weights, covariance = covariance)
  )
}

test_that("the sparse variance of serial, batch, and complete designs uses the strata of animals", {
  times <- c(0.5, 1, 2, 4, 8, 12, 24)
  d_serial <- data.frame(time = rep(times, each = 4), subject = seq_len(28))
  d_batch <-
    rbind(
      expand.grid(subject = 1:4, time = times[c(1, 4, 7)]),
      expand.grid(subject = 5:8, time = times[c(2, 5)]),
      expand.grid(subject = 9:12, time = times[c(3, 6)])
    )
  d_complete <- expand.grid(subject = 1:5, time = times)
  designs <- list(serial = d_serial, batch = d_batch, complete = d_complete)
  for (current_design in names(designs)) {
    d <- designs[[current_design]]
    d$conc <- 10*exp(-0.15*d$time)*exp(sin(seq_len(nrow(d)))/3)
    sparse_pk <- sparse_auc_weight_linear(sparse_mean(as_sparse_pk(conc = d$conc, time = d$time, subject = d$subject)))
    strata <- sparse_pk_strata(sparse_pk)
    expect_equal(
      length(strata),
      c(serial = 7, batch = 3, complete = 1)[[current_design]],
      info = current_design
    )
    # The same variance and degrees of freedom as the matrix form
    expected <- sparse_var_matrix_reference(sparse_pk)
    result <- var_sparse_auc(sparse_pk)
    expect_equal(as.numeric(result), as.numeric(expected), tolerance = 1e-12, info = current_design)
    expect_equal(attr(result, "df"), attr(expected, "df"), tolerance = 1e-10, info = current_design)
    # The AUMC uses the moments t*C with the same strata
    moment_pk <- sparse_pk
    for (idx in seq_along(moment_pk)) {
      moment_pk[[idx]]$conc <- moment_pk[[idx]]$conc*moment_pk[[idx]]$time
    }
    moment_pk <- sparse_mean(moment_pk)
    expected_aumc <- sparse_var_matrix_reference(moment_pk)
    result_aumc <- var_sparse_aumc(sparse_pk)
    expect_equal(as.numeric(result_aumc), as.numeric(expected_aumc), tolerance = 1e-12, info = current_design)
    expect_equal(attr(result_aumc, "df"), attr(expected_aumc, "df"), tolerance = 1e-10, info = current_design)
  }
})

test_that("the sparse variance uses the general calculation when the strata do not separate the times", {
  times <- c(0.5, 1, 2, 4, 8, 12, 24)
  # Every batch is also sampled at 24 hours
  d_shared <-
    rbind(
      expand.grid(subject = 1:4, time = c(0.5, 4, 24)),
      expand.grid(subject = 5:8, time = c(1, 8, 24)),
      expand.grid(subject = 9:12, time = c(2, 12, 24))
    )
  d_shared$conc <- 10*exp(-0.15*d_shared$time)*exp(sin(seq_len(nrow(d_shared)))/3)
  sparse_pk <- sparse_auc_weight_linear(sparse_mean(as_sparse_pk(conc = d_shared$conc, time = d_shared$time, subject = d_shared$subject)))
  expect_null(sparse_pk_strata(sparse_pk))
  expected <- sparse_var_matrix_reference(sparse_pk)
  result <- var_sparse_auc(sparse_pk)
  expect_equal(as.numeric(result), as.numeric(expected), tolerance = 1e-12)
  expect_equal(attr(result, "df"), attr(expected, "df"))

  # A mean set to zero by the BLQ rule is not the sample mean that the strata
  # center on, so serial sacrifice then uses the general calculation as well
  d_blq <- data.frame(time = rep(times, each = 3), subject = seq_len(21))
  d_blq$conc <- 10*exp(-0.15*d_blq$time)
  d_blq$conc[d_blq$time == 2] <- c(0, 0, 3)
  sparse_pk_blq <- sparse_auc_weight_linear(sparse_mean(as_sparse_pk(conc = d_blq$conc, time = d_blq$time, subject = d_blq$subject)))
  expect_null(sparse_pk_strata(sparse_pk_blq))
  expected_blq <- sparse_var_matrix_reference(sparse_pk_blq)
  expect_equal(as.numeric(var_sparse_auc(sparse_pk_blq)), as.numeric(expected_blq), tolerance = 1e-12)
})

test_that("the stratum calculation gives NA for a stratum of one animal, as the general calculation does", {
  d <- data.frame(time = c(0.5, 1, 1, 2, 2), subject = 1:5, conc = c(4, 5, 6, 3, 3.5))
  sparse_pk <- sparse_auc_weight_linear(sparse_mean(as_sparse_pk(conc = d$conc, time = d$time, subject = d$subject)))
  expect_false(is.null(sparse_pk_strata(sparse_pk)))
  result <- var_sparse_auc(sparse_pk)
  expect_true(is.na(result))
  expect_true(is.na(attr(result, "df")))
  expected <- sparse_var_matrix_reference(sparse_pk)
  expect_true(is.na(expected))
})

test_that("the sparse AUCinf and AUMCinf refuse half-life inputs that are not one value", {
  hl <- sparse_inf_half_life(d_sparse_inf)
  for (current_fun in list(pk.calc.aucinf.obs_sparse, pk.calc.aumcinf.obs_sparse)) {
    expect_error(
      current_fun(
        conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
        lambda.z = numeric(0), lambda.z.time.first = hl$lambda.z.time.first,
        lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points
      ),
      class = "pknca_error_lambdaz_invalid"
    )
    expect_error(
      current_fun(
        conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
        lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
        lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = integer(0)
      ),
      class = "pknca_error_lambdaz_invalid"
    )
    # A missing number of half-life points gives the estimate without its
    # delta-method standard error
    expect_warning(
      result <-
        current_fun(
          conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
          lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
          lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = NA
        ),
      class = "pknca_warning_sparse_lambda_z_points"
    )
    expected <-
      current_fun(
        conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
        lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
        lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points
      )
    expect_equal(result[[1]], expected[[1]])
    expect_true(is.na(result[[2]]))
  }
})

# The sparse AUCinf of d_sparse_inf with its half-life, with the arguments in
# `...` replacing those
sparse_inf_call <- function(...) {
  hl <- sparse_inf_half_life(d_sparse_inf)
  args <-
    utils::modifyList(
      list(
        conc = d_sparse_inf$conc, time = d_sparse_inf$time, subject = d_sparse_inf$subject,
        lambda.z = hl$lambda.z, lambda.z.time.first = hl$lambda.z.time.first,
        lambda.z.time.last = hl$lambda.z.time.last, lambda.z.n.points = hl$lambda.z.n.points
      ),
      list(...)
    )
  do.call(pk.calc.aucinf.obs_sparse, args)
}

test_that("the sparse AUCinf names the half-life input it refuses and keeps what gave a value", {
  hl <- sparse_inf_half_life(d_sparse_inf)
  expect_error(
    sparse_inf_call(lambda.z = c(hl$lambda.z, hl$lambda.z)),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z' failed: Must be one number (or NA).",
    fixed = TRUE
  )
  expect_error(
    sparse_inf_call(lambda.z.time.first = "4"),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z.time.first' failed: Must be a number (or NA).",
    fixed = TRUE
  )
  expect_error(
    sparse_inf_call(lambda.z.time.last = list(24)),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z.time.last' failed: Must be a number (or NA).",
    fixed = TRUE
  )
  expect_error(
    sparse_inf_call(lambda.z.n.points = 2.5),
    class = "pknca_error_lambdaz_invalid",
    regexp = "Assertion on 'lambda.z.n.points' failed: Must be one whole number (or NA).",
    fixed = TRUE
  )
  # What gave a value still gives it:  a negative number of points returns the
  # estimate (with a warning and NA SE/DF), as does a logical lambda.z
  expected <- sparse_inf_call()
  expect_warning(
    neg_pts <- sparse_inf_call(lambda.z.n.points = -1),
    class = "pknca_warning_sparse_lambda_z_points"
  )
  expect_equal(neg_pts$aucinf.obs, expected$aucinf.obs)
  expect_equal(neg_pts$aucinf.obs_se, NA_real_)
  expect_equal(neg_pts$aucinf.obs_df, NA_real_)
  expect_no_error(suppressWarnings(sparse_inf_call(lambda.z = TRUE)))
})

test_that("sparse AUC, AUMC, AUCinf, and IV estimators clean middle BLQ consistently", {
  d_579 <-
    data.frame(
      id = 1:12,
      conc = c(0, 0, 0,   2, 3, 4,   0, 0, 1.5,   1, 2, 3),
      time = c(0, 0, 0,   1, 1, 1,   2, 2, 2,     3, 3, 3)
    )

  # Default middle = "drop": cleaned means (0,0), (1,3), (3,2); weights (0.5, 1.5, 1.0)
  res_last <- pk.calc.auclast_sparse(d_579$conc, d_579$time, d_579$id)
  expect_equal(res_last$auclast, 6.5)
  expect_equal(res_last$auclast_se, 1.0408, tolerance = 1e-4)
  expect_equal(res_last$auclast_df, 338/97, tolerance = 1e-6)

  # conc.blq = "keep" (directly or via options): weights (0.5, 1.0, 1.0, 0.5)
  res_keep_opt <-
    pk.calc.auclast_sparse(
      d_579$conc, d_579$time, d_579$id,
      options = list(conc.blq = "keep")
    )
  res_keep_arg <-
    pk.calc.auclast_sparse(
      d_579$conc, d_579$time, d_579$id,
      conc.blq = "keep"
    )
  expect_equal(res_keep_opt$auclast, 4)
  expect_equal(res_keep_opt$auclast_se, 0.8165, tolerance = 1e-4)
  expect_equal(res_keep_arg, res_keep_opt)

  # AUCinf,obs uses the same cleaned profile, so aucinf.obs >= auclast
  res_inf <-
    pk.calc.aucinf.obs_sparse(
      d_579$conc, d_579$time, d_579$id,
      lambda.z = 1, lambda.z.time.first = 1,
      lambda.z.time.last = 3, lambda.z.n.points = 2
    )
  expect_equal(res_inf$aucinf.obs, 8.5)
  expect_true(res_inf$aucinf.obs >= res_last$auclast)
  expect_equal(res_inf$aucinf.obs_se, sqrt(137/54), tolerance = 1e-4)

  res_inf_keep <-
    pk.calc.aucinf.obs_sparse(
      d_579$conc, d_579$time, d_579$id,
      lambda.z = 1, lambda.z.time.first = 1,
      lambda.z.time.last = 3, lambda.z.n.points = 2,
      conc.blq = "keep"
    )
  expect_equal(res_inf_keep$aucinf.obs, 6)
  expect_true(res_inf_keep$aucinf.obs >= res_keep_opt$auclast)

  # AUMCinf,obs uses the same cleaned profile, so aumcinf.obs >= aumclast
  res_aumclast <- pk.calc.aumclast_sparse(d_579$conc, d_579$time, d_579$id)
  res_aumcinf <-
    pk.calc.aumcinf.obs_sparse(
      d_579$conc, d_579$time, d_579$id,
      lambda.z = 1, lambda.z.time.first = 1,
      lambda.z.time.last = 3, lambda.z.n.points = 2
    )
  expect_equal(res_aumclast$aumclast, 10.5)
  expect_equal(res_aumcinf$aumcinf.obs, 18.5)
  expect_true(res_aumcinf$aumcinf.obs >= res_aumclast$aumclast)

  # AUCall with a middle BLQ and a trailing BLQ
  d_all <-
    rbind(
      d_579,
      data.frame(id = 13:15, conc = c(0, 0, 0), time = c(4, 4, 4))
    )
  res_all <- pk.calc.aucall_sparse(d_all$conc, d_all$time, d_all$id)
  expect_equal(res_all$aucall, 7.5)
  expect_equal(res_all$aucall_se, sqrt(1.5), tolerance = 1e-4)

  # IV bolus with measured time 0 above C1 and a middle BLQ matches auclast
  d_iv <- d_579
  d_iv$conc[1:3] <- c(4, 5, 6)
  res_iv <- pk.calc.aucivlast_sparse(d_iv$conc, d_iv$time, d_iv$id)
  res_iv_plain <- pk.calc.auclast_sparse(d_iv$conc, d_iv$time, d_iv$id)
  expect_equal(res_iv$aucivlast, 9)
  expect_equal(res_iv$aucivlast_se, sqrt(7/6), tolerance = 1e-4)
  expect_equal(unname(unlist(res_iv)), unname(unlist(res_iv_plain)))

  res_iv_keep <-
    pk.calc.aucivlast_sparse(d_iv$conc, d_iv$time, d_iv$id, conc.blq = "keep")
  expect_equal(res_iv_keep$aucivlast, 6.5)
  expect_equal(res_iv_keep$aucivlast_se, sqrt(0.75), tolerance = 1e-4)

  # IV bolus with trough at time 0 and middle BLQ at t = 0.5 back-extrapolates C0
  d_trough_blq <-
    data.frame(
      id = 1:12,
      time = rep(c(0, 0.5, 1, 2), each = 3),
      conc = c(9, 10, 11,  0, 0, 1.5,  29, 30, 31,  19, 20, 21)
    )
  res_trough_def <-
    pk.calc.aucivlast_sparse(d_trough_blq$conc, d_trough_blq$time, d_trough_blq$id)
  expect_equal(res_trough_def$aucivlast, 62.5)
  res_trough_keep <-
    pk.calc.aucivlast_sparse(
      d_trough_blq$conc, d_trough_blq$time, d_trough_blq$id,
      conc.blq = "keep"
    )
  expect_equal(res_trough_keep$aucivlast, 35)

  # Without any BLQ, default and conc.blq = "keep" are identical
  d_no_blq <-
    data.frame(
      id = 1:12,
      time = rep(c(0, 1, 2, 3), each = 3),
      conc = c(4, 5, 6,  2, 3, 4,  1.5, 2.5, 3.5,  1, 2, 3)
    )
  expect_equal(
    pk.calc.auclast_sparse(d_no_blq$conc, d_no_blq$time, d_no_blq$id),
    pk.calc.auclast_sparse(
      d_no_blq$conc, d_no_blq$time, d_no_blq$id,
      conc.blq = "keep"
    )
  )
  expect_equal(
    pk.calc.aucinf.obs_sparse(
      d_no_blq$conc, d_no_blq$time, d_no_blq$id,
      lambda.z = 0.5, lambda.z.time.first = 1,
      lambda.z.time.last = 3, lambda.z.n.points = 3
    ),
    pk.calc.aucinf.obs_sparse(
      d_no_blq$conc, d_no_blq$time, d_no_blq$id,
      lambda.z = 0.5, lambda.z.time.first = 1,
      lambda.z.time.last = 3, lambda.z.n.points = 3,
      conc.blq = "keep"
    )
  )
})

test_that("sparse AUC and AUMC reject unused arguments in dots", {
  d_579 <-
    data.frame(
      id = 1:12,
      conc = c(0, 0, 0,   2, 3, 4,   0, 0, 1.5,   1, 2, 3),
      time = c(0, 0, 0,   1, 1, 1,   2, 2, 2,     3, 3, 3)
    )
  expect_error(
    pk.calc.sparse_auc(d_579$conc, d_579$time, d_579$id, interval = c(0, 1)),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.sparse_auc(d_579$conc, d_579$time, d_579$id, conc.na = 0),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.sparse_aumc(d_579$conc, d_579$time, d_579$id, interval = c(0, 1)),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.sparse_aumc(d_579$conc, d_579$time, d_579$id, conc.na = 0),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.auclast_sparse(d_579$conc, d_579$time, d_579$id, interval = c(0, 1)),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.aucinf.obs_sparse(
      d_579$conc, d_579$time, d_579$id,
      lambda.z = 1, lambda.z.time.first = 1,
      lambda.z.time.last = 3, lambda.z.n.points = 2,
      interval = c(0, 1)
    ),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.aucivlast_sparse(d_579$conc, d_579$time, d_579$id, conc.na = 0),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.auclast_sparse(d_579$conc, d_579$time, d_579$id, lambda.z = 0.5),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.aumclast_sparse(d_579$conc, d_579$time, d_579$id, lambda.z = 0.5),
    class = "pknca_error_sparse_unused_argument"
  )
  expect_error(
    pk.calc.sparse_auc(d_579$conc, d_579$time, d_579$id, "linear", "AUClast", 1),
    class = "pknca_error_sparse_unused_argument"
  )
})

test_that("sparse AUC and AUMC handle degenerate inputs after BLQ cleaning", {
  # All-BLQ concentrations with default conc.blq: area is 0, SE is 0, df is NA
  res_blq_auc <- pk.calc.auclast_sparse(rep(0, 6), rep(0:1, each = 3), 1:6)
  expect_equal(res_blq_auc$auclast, 0)
  expect_equal(res_blq_auc$auclast_se, 0)
  expect_equal(res_blq_auc$auclast_df, NA_real_)

  res_blq_aumc <- pk.calc.aumclast_sparse(rep(0, 6), rep(0:1, each = 3), 1:6)
  expect_equal(res_blq_aumc$aumclast, 0)
  expect_equal(res_blq_aumc$aumclast_se, 0)
  expect_equal(res_blq_aumc$aumclast_df, NA_real_)

  res_blq_inf <-
    pk.calc.aucinf.obs_sparse(
      rep(0, 6), rep(0:1, each = 3), 1:6,
      lambda.z = 0.5, lambda.z.time.first = 0,
      lambda.z.time.last = 1, lambda.z.n.points = 2
    )
  expect_equal(res_blq_inf$aucinf.obs, NA_real_)
  expect_equal(res_blq_inf$aucinf.obs_se, NA_real_)
  expect_equal(res_blq_inf$aucinf.obs_df, NA_real_)

  # All-NA concentrations
  res_na_auc <-
    suppressWarnings(
      pk.calc.sparse_auc(
        conc = c(NA_real_, NA_real_), time = c(0, 1), subject = c(1, 2)
      )
    )
  expect_equal(as.numeric(res_na_auc$sparse_auc), NA_real_)
  expect_equal(as.numeric(res_na_auc$sparse_auc_se), NA_real_)
  expect_equal(as.numeric(res_na_auc$sparse_auc_df), NA_real_)

  res_na_aumc <-
    suppressWarnings(
      pk.calc.sparse_aumc(
        conc = c(NA_real_, NA_real_), time = c(0, 1), subject = c(1, 2)
      )
    )
  expect_equal(as.numeric(res_na_aumc$sparse_aumc), NA_real_)
  expect_equal(as.numeric(res_na_aumc$sparse_aumc_se), NA_real_)
  expect_equal(as.numeric(res_na_aumc$sparse_aumc_df), NA_real_)

  res_na_inf <-
    suppressWarnings(
      pk.calc.aucinf.obs_sparse(
        conc = c(NA_real_, NA_real_), time = c(0, 1), subject = c(1, 2),
        lambda.z = 0.5, lambda.z.time.first = 0,
        lambda.z.time.last = 1, lambda.z.n.points = 2
      )
    )
  expect_equal(res_na_inf$aucinf.obs, NA_real_)
  expect_equal(res_na_inf$aucinf.obs_se, NA_real_)
  expect_equal(res_na_inf$aucinf.obs_df, NA_real_)

  # All zeros dropped by conc.blq = "drop"
  res_drop_auc <-
    pk.calc.sparse_auc(
      conc = c(0, 0, 0, 0), time = c(0, 0, 1, 1), subject = 1:4,
      conc.blq = "drop"
    )
  expect_equal(as.numeric(res_drop_auc$sparse_auc), NA_real_)
  expect_equal(as.numeric(res_drop_auc$sparse_auc_se), NA_real_)
  expect_equal(as.numeric(res_drop_auc$sparse_auc_df), NA_real_)

  res_drop_aumc <-
    pk.calc.sparse_aumc(
      conc = c(0, 0, 0, 0), time = c(0, 0, 1, 1), subject = 1:4,
      conc.blq = "drop"
    )
  expect_equal(as.numeric(res_drop_aumc$sparse_aumc), NA_real_)
  expect_equal(as.numeric(res_drop_aumc$sparse_aumc_se), NA_real_)
  expect_equal(as.numeric(res_drop_aumc$sparse_aumc_df), NA_real_)

  res_drop_iv <-
    pk.calc.aucivlast_sparse(
      conc = c(0, 0, 0, 0), time = c(0, 0, 1, 1), subject = 1:4,
      conc.blq = "drop"
    )
  expect_equal(res_drop_iv$aucivlast, NA_real_)
  expect_equal(res_drop_iv$aucivlast_se, NA_real_)
  expect_equal(res_drop_iv$aucivlast_df, NA_real_)

  # Single time point (raw and remaining after BLQ drop)
  res_one_auc <- pk.calc.auclast_sparse(c(2, 3, 4), rep(0, 3), 1:3)
  expect_equal(res_one_auc$auclast, NA_real_)
  expect_equal(res_one_auc$auclast_se, NA_real_)
  expect_equal(res_one_auc$auclast_df, NA_real_)

  res_one_aumc <- pk.calc.aumclast_sparse(c(2, 3, 4), rep(0, 3), 1:3)
  expect_equal(res_one_aumc$aumclast, NA_real_)
  expect_equal(res_one_aumc$aumclast_se, NA_real_)
  expect_equal(res_one_aumc$aumclast_df, NA_real_)

  res_single <-
    pk.calc.sparse_auc(
      conc = c(5, 6, 0, 0), time = c(0, 0, 1, 1), subject = 1:4,
      conc.blq = "drop"
    )
  expect_equal(as.numeric(res_single$sparse_auc), NA_real_)
  expect_equal(as.numeric(res_single$sparse_auc_se), NA_real_)
  expect_equal(as.numeric(res_single$sparse_auc_df), NA_real_)
})

test_that("sparse AUC and AUMC handle BLQ at first time only and at last time only", {
  # BLQ at t = 0 only; default conc.blq keeps t = 0.
  # Means: (0, 0), (1, 3), (2, 2); weights: (0.5, 1, 0.5); n = 3 per time.
  # AUClast = 1*3 + 0.5*2 = 4; var terms a = (0, 1^2 * 1/3, 0.5^2 * 1/3) = (0, 1/3, 1/12);
  # total var = 5/12, df = (5/12)^2 / ((1/3)^2/2 + (1/12)^2/2) = 50/17.
  # Moments t*C: (0,0,0), (2,3,4) [mean 3, var/3 = 1/3], (2,4,6) [mean 4, var/3 = 4/3].
  # AUMClast = 1*3 + 0.5*4 = 5; var terms a = (0, 1/3, 1/3); total var = 2/3, df = 4.
  d_first <-
    data.frame(
      id = 1:9,
      time = rep(0:2, each = 3),
      conc = c(0, 0, 0,  2, 3, 4,  1, 2, 3)
    )
  res_first_auc <- pk.calc.auclast_sparse(d_first$conc, d_first$time, d_first$id)
  expect_equal(res_first_auc$auclast, 4)
  expect_equal(res_first_auc$auclast_se, sqrt(5 / 12), tolerance = 1e-12)
  expect_equal(res_first_auc$auclast_df, 50 / 17, tolerance = 1e-12)

  res_first_aumc <- pk.calc.aumclast_sparse(d_first$conc, d_first$time, d_first$id)
  expect_equal(res_first_aumc$aumclast, 5)
  expect_equal(res_first_aumc$aumclast_se, sqrt(2 / 3), tolerance = 1e-12)
  expect_equal(res_first_aumc$aumclast_df, 4, tolerance = 1e-12)

  # BLQ at t = 2 only; default conc.blq keeps t = 2.
  # Means: (0, 5), (1, 3), (2, 0); n = 3 per time, var/3 = 1/3 at t = 0 and t = 1.
  # AUClast weights (0.5, 0.5, 0): estimate = 4, var = 1/12 + 1/12 = 1/6, df = 4.
  # AUCall weights (0.5, 1, 0): estimate = 5.5, var = 1/12 + 1/3 = 5/12, df = 50/17.
  # AUMClast weights (0.5, 0.5, 0), t*C at t = 0 is 0 and at t = 1 is (2, 3, 4):
  # estimate = 1.5, var = 1/12, df = 2.
  # AUMCall weights (0.5, 1, 0): estimate = 3, var = 1/3, df = 2.
  d_last <-
    data.frame(
      id = 1:9,
      time = rep(0:2, each = 3),
      conc = c(4, 5, 6,  2, 3, 4,  0, 0, 0)
    )
  res_last_auclast <- pk.calc.auclast_sparse(d_last$conc, d_last$time, d_last$id)
  expect_equal(res_last_auclast$auclast, 4)
  expect_equal(res_last_auclast$auclast_se, sqrt(1 / 6), tolerance = 1e-12)
  expect_equal(res_last_auclast$auclast_df, 4, tolerance = 1e-12)

  res_last_aucall <- pk.calc.aucall_sparse(d_last$conc, d_last$time, d_last$id)
  expect_equal(res_last_aucall$aucall, 5.5)
  expect_equal(res_last_aucall$aucall_se, sqrt(5 / 12), tolerance = 1e-12)
  expect_equal(res_last_aucall$aucall_df, 50 / 17, tolerance = 1e-12)

  res_last_aumclast <- pk.calc.aumclast_sparse(d_last$conc, d_last$time, d_last$id)
  expect_equal(res_last_aumclast$aumclast, 1.5)
  expect_equal(res_last_aumclast$aumclast_se, sqrt(1 / 12), tolerance = 1e-12)
  expect_equal(res_last_aumclast$aumclast_df, 2, tolerance = 1e-12)

  res_last_aumcall <- pk.calc.aumcall_sparse(d_last$conc, d_last$time, d_last$id)
  expect_equal(res_last_aumcall$aumcall, 3)
  expect_equal(res_last_aumcall$aumcall_se, sqrt(1 / 3), tolerance = 1e-12)
  expect_equal(res_last_aumcall$aumcall_df, 2, tolerance = 1e-12)
})

test_that("sparse AUC and AUMC treat numeric BLQ replacement as a known constant", {
  # Serial sacrifice with >50% BLQ at t = 2 replaced by known constant 0.5.
  # Cleaned means: (0, 0), (1, 3), (2, 0.5), (3, 2); weights: (0.5, 1, 1, 0.5).
  #
  # AUClast = 0.5*0 + 1*3 + 1*0.5 + 0.5*2 = 4.5.
  # Per-time variance of the mean (n = 3):
  #   t = 0: 0
  #   t = 1: var(2, 3, 4) / 3 = 1/3 -> w^2 * v = 1^2 * (1/3) = 1/3
  #   t = 2: known constant 0.5     -> 0
  #   t = 3: var(1, 2, 3) / 3 = 1/3 -> w^2 * v = 0.5^2 * (1/3) = 1/12
  # Total var = 1/3 + 1/12 = 5/12; SE = sqrt(5/12);
  # df = (5/12)^2 / ((1/3)^2 / 2 + (1/12)^2 / 2) = 50/17.
  #
  # AUMClast moments t*mean: (0, 0), (1, 3), (2, 1), (3, 6).
  # AUMClast = 0.5*0 + 1*3 + 1*1 + 0.5*6 = 7.
  # Per-time variance of the moment mean (n = 3):
  #   t = 0: 0
  #   t = 1: var(2, 3, 4) / 3 = 1/3 -> w^2 * v = 1^2 * (1/3) = 1/3
  #   t = 2: known constant 2 * 0.5 -> 0
  #   t = 3: var(3, 6, 9) / 3 = 3   -> w^2 * v = 0.5^2 * 3 = 3/4
  # Total var = 1/3 + 3/4 = 13/12; SE = sqrt(13/12);
  # df = (13/12)^2 / ((1/3)^2 / 2 + (3/4)^2 / 2) = 338/97.
  d_579 <-
    data.frame(
      id = 1:12,
      conc = c(0, 0, 0,   2, 3, 4,   0, 0, 1.5,   1, 2, 3),
      time = c(0, 0, 0,   1, 1, 1,   2, 2, 2,     3, 3, 3)
    )
  blq_mid <- list(first = "keep", middle = 0.5, last = "keep")

  res_auc <- pk.calc.auclast_sparse(d_579$conc, d_579$time, d_579$id, conc.blq = blq_mid)
  expect_equal(res_auc$auclast, 4.5)
  expect_equal(res_auc$auclast_se, sqrt(5 / 12), tolerance = 1e-12)
  expect_equal(res_auc$auclast_df, 50 / 17, tolerance = 1e-12)

  res_aumc <- pk.calc.aumclast_sparse(d_579$conc, d_579$time, d_579$id, conc.blq = blq_mid)
  expect_equal(res_aumc$aumclast, 7)
  expect_equal(res_aumc$aumclast_se, sqrt(13 / 12), tolerance = 1e-12)
  expect_equal(res_aumc$aumclast_df, 338 / 97, tolerance = 1e-12)

  # Complete design (4 subjects across all times): replaced t = 2 has zero
  # variance and zero covariance with other times.
  # Weights (0.5, 1, 1, 0.5).  Subject AUC weighted sums (t = 2 fixed at 0.5):
  # (6, 6.5, 8.5, 4) -> mean = 6.25, var/4 = 41/48, df = 3.
  # Subject AUMC weighted sums (t = 2 fixed at 2*0.5 = 1):
  # (9.5, 9, 13, 5.5) -> mean = 9.25, var/4 = 113/48, df = 3.
  y_comp <-
    rbind(
      c(0, 4, 0,   3),
      c(0, 5, 0,   2),
      c(0, 6, 1.5, 4),
      c(0, 3, 0,   1)
    )
  d_comp <-
    data.frame(
      id = rep(1:4, 4),
      time = rep(0:3, each = 4),
      conc = as.vector(y_comp)
    )
  res_comp_auc <- pk.calc.auclast_sparse(d_comp$conc, d_comp$time, d_comp$id, conc.blq = blq_mid)
  expect_equal(res_comp_auc$auclast, 6.25)
  expect_equal(res_comp_auc$auclast_se, sqrt(41 / 48), tolerance = 1e-12)
  expect_equal(res_comp_auc$auclast_df, 3, tolerance = 1e-12)

  res_comp_aumc <- pk.calc.aumclast_sparse(d_comp$conc, d_comp$time, d_comp$id, conc.blq = blq_mid)
  expect_equal(res_comp_aumc$aumclast, 9.25)
  expect_equal(res_comp_aumc$aumclast_se, sqrt(113 / 48), tolerance = 1e-12)
  expect_equal(res_comp_aumc$aumclast_df, 3, tolerance = 1e-12)

  # Single subject at the replaced BLQ time does not turn SE/df into NA
  d_n1 <-
    data.frame(
      id = 1:10,
      time = c(0, 0, 0,  1, 1, 1,  2,  3, 3, 3),
      conc = c(0, 0, 0,  2, 3, 4,  0,  1, 2, 3)
    )
  res_n1_auc <- pk.calc.auclast_sparse(d_n1$conc, d_n1$time, d_n1$id, conc.blq = blq_mid)
  expect_equal(res_n1_auc$auclast, 4.5)
  expect_equal(res_n1_auc$auclast_se, sqrt(5 / 12), tolerance = 1e-12)
  expect_equal(res_n1_auc$auclast_df, 50 / 17, tolerance = 1e-12)

  # All-BLQ replaced with numeric 0.5: known profile with SE = 0, df = NA
  res_all_num <- pk.calc.auclast_sparse(rep(0, 6), rep(0:1, each = 3), 1:6, conc.blq = 0.5)
  expect_equal(res_all_num$auclast, 0.5)
  expect_equal(res_all_num$auclast_se, 0)
  expect_equal(res_all_num$auclast_df, NA_real_)
})

test_that("pk.nca() propagates conc.blq to sparse auclast, aumclast, and aucinf.obs", {
  # 6 times (0:5), middle BLQ at t = 2 (>50% BLQ), exact exponential decay
  # (means 4, 2, 1 at t = 3, 4, 5) giving lambda.z = log(2) and half.life = 1.
  d_hl <-
    data.frame(
      id = 1:18,
      time = rep(0:5, each = 3),
      conc = c(
        0, 0, 0,
        7, 8, 9,
        0, 0, 1.5,
        3, 4, 5,
        1.5, 2, 2.5,
        0.5, 1, 1.5
      )
    )
  o_conc <- PKNCAconc(d_hl, conc ~ time | id, sparse = TRUE)
  d_intervals <-
    data.frame(
      start = 0, end = Inf,
      auclast = TRUE, aumclast = TRUE,
      aucinf.obs = TRUE, aumcinf.obs = TRUE,
      half.life = TRUE
    )
  blq_drop <- list(first = "keep", middle = "drop", last = "keep")
  blq_num <- list(first = "keep", middle = 0.5, last = "keep")

  res_drop <-
    as.data.frame(
      suppressMessages(
        pk.nca(PKNCAdata(o_conc, intervals = d_intervals, options = list(conc.blq = blq_drop)))
      )
    )
  res_keep <-
    as.data.frame(
      suppressMessages(
        pk.nca(PKNCAdata(o_conc, intervals = d_intervals, options = list(conc.blq = "keep")))
      )
    )
  res_num <-
    as.data.frame(
      suppressMessages(
        pk.nca(PKNCAdata(o_conc, intervals = d_intervals, options = list(conc.blq = blq_num)))
      )
    )

  # Helper map from PPTESTCD to PPORRES
  val_drop <- stats::setNames(res_drop$PPORRES, res_drop$PPTESTCD)
  val_keep <- stats::setNames(res_keep$PPORRES, res_keep$PPTESTCD)
  val_num <- stats::setNames(res_num$PPORRES, res_num$PPTESTCD)

  # Direct calls for comparison
  dir_last_drop <- pk.calc.auclast_sparse(d_hl$conc, d_hl$time, d_hl$id, conc.blq = blq_drop)
  dir_last_keep <- pk.calc.auclast_sparse(d_hl$conc, d_hl$time, d_hl$id, conc.blq = "keep")
  dir_last_num <- pk.calc.auclast_sparse(d_hl$conc, d_hl$time, d_hl$id, conc.blq = blq_num)
  dir_mlast_num <- pk.calc.aumclast_sparse(d_hl$conc, d_hl$time, d_hl$id, conc.blq = blq_num)

  expect_equal(unname(val_drop["auclast"]), dir_last_drop$auclast)
  expect_equal(unname(val_drop["auclast_se"]), dir_last_drop$auclast_se, tolerance = 1e-12)
  expect_equal(unname(val_drop["auclast_df"]), dir_last_drop$auclast_df, tolerance = 1e-12)

  expect_equal(unname(val_keep["auclast"]), dir_last_keep$auclast)
  expect_equal(unname(val_keep["auclast_se"]), dir_last_keep$auclast_se, tolerance = 1e-12)
  expect_equal(unname(val_keep["auclast_df"]), dir_last_keep$auclast_df, tolerance = 1e-12)

  # Means at t = 0:5 are 0, 8, 0.5, 4, 2, 1 with per-time variances of the
  # means (0, 1, 0.75, 1, 0.25, 0.25) / 3.  Dropping the middle BLQ gives
  # weights (0.5, 1.5, 0, 1.5, 1, 0.5); keeping it gives (0.5, 1, 1, 1, 1, 0.5).
  expect_equal(unname(val_drop["auclast"]), 20.5)
  expect_equal(
    unname(val_drop["auclast_se"]),
    sqrt(sum(c(0.5, 1.5, 1.5, 1, 0.5)^2 * c(0, 1, 1, 0.25, 0.25) / 3)),
    tolerance = 1e-12
  )
  expect_equal(unname(val_keep["auclast"]), 14.5)
  expect_equal(
    unname(val_keep["auclast_se"]),
    sqrt(sum(c(0.5, 1, 1, 1, 1, 0.5)^2 * c(0, 1, 0.75, 1, 0.25, 0.25) / 3)),
    tolerance = 1e-12
  )

  expect_equal(unname(val_num["auclast"]), dir_last_num$auclast)
  expect_equal(unname(val_num["auclast_se"]), dir_last_num$auclast_se, tolerance = 1e-12)
  expect_equal(unname(val_num["auclast_df"]), dir_last_num$auclast_df, tolerance = 1e-12)
  expect_equal(unname(val_num["aumclast"]), dir_mlast_num$aumclast)
  expect_equal(unname(val_num["aumclast_se"]), dir_mlast_num$aumclast_se, tolerance = 1e-12)
  expect_equal(unname(val_num["aumclast_df"]), dir_mlast_num$aumclast_df, tolerance = 1e-12)

  # aucinf.obs and aumcinf.obs through pk.nca() match direct calls
  expect_equal(unname(val_drop["lambda.z"]), log(2), tolerance = 1e-12)
  dir_inf_drop <-
    pk.calc.aucinf.obs_sparse(
      d_hl$conc, d_hl$time, d_hl$id,
      lambda.z = unname(val_drop["lambda.z"]),
      lambda.z.time.first = unname(val_drop["lambda.z.time.first"]),
      lambda.z.time.last = unname(val_drop["lambda.z.time.last"]),
      lambda.z.n.points = unname(val_drop["lambda.z.n.points"]),
      conc.blq = blq_drop
    )
  dir_inf_keep <-
    pk.calc.aucinf.obs_sparse(
      d_hl$conc, d_hl$time, d_hl$id,
      lambda.z = unname(val_keep["lambda.z"]),
      lambda.z.time.first = unname(val_keep["lambda.z.time.first"]),
      lambda.z.time.last = unname(val_keep["lambda.z.time.last"]),
      lambda.z.n.points = unname(val_keep["lambda.z.n.points"]),
      conc.blq = "keep"
    )
  dir_minf_drop <-
    pk.calc.aumcinf.obs_sparse(
      d_hl$conc, d_hl$time, d_hl$id,
      lambda.z = unname(val_drop["lambda.z"]),
      lambda.z.time.first = unname(val_drop["lambda.z.time.first"]),
      lambda.z.time.last = unname(val_drop["lambda.z.time.last"]),
      lambda.z.n.points = unname(val_drop["lambda.z.n.points"]),
      conc.blq = blq_drop
    )

  expect_equal(unname(val_drop["aucinf.obs"]), 20.5 + 1 / log(2), tolerance = 1e-12)
  expect_equal(unname(val_drop["aucinf.obs"]), dir_inf_drop$aucinf.obs, tolerance = 1e-12)
  expect_equal(unname(val_drop["aucinf.obs_se"]), dir_inf_drop$aucinf.obs_se, tolerance = 1e-12)
  expect_equal(unname(val_drop["aucinf.obs_df"]), dir_inf_drop$aucinf.obs_df, tolerance = 1e-12)

  expect_equal(unname(val_keep["aucinf.obs"]), 14.5 + 1 / log(2), tolerance = 1e-12)
  expect_equal(unname(val_keep["aucinf.obs"]), dir_inf_keep$aucinf.obs, tolerance = 1e-12)
  expect_equal(unname(val_keep["aucinf.obs_se"]), dir_inf_keep$aucinf.obs_se, tolerance = 1e-12)
  expect_equal(unname(val_keep["aucinf.obs_df"]), dir_inf_keep$aucinf.obs_df, tolerance = 1e-12)
  expect_equal(unname(val_drop["aucinf.obs_se"]), 1.44479687179583, tolerance = 1e-10)
  expect_equal(unname(val_keep["aucinf.obs_se"]), 1.26128045055792, tolerance = 1e-10)

  expect_equal(unname(val_drop["aumcinf.obs"]), dir_minf_drop$aumcinf.obs, tolerance = 1e-12)
  expect_equal(unname(val_drop["aumcinf.obs_se"]), dir_minf_drop$aumcinf.obs_se, tolerance = 1e-12)
  expect_equal(unname(val_drop["aumcinf.obs_df"]), dir_minf_drop$aumcinf.obs_df, tolerance = 1e-12)
})

test_that("non-extrapolated sparse IV estimators accept lambda.z inputs and reject unknown dots", {
  d_iv <- data.frame(
    id = 1:9,
    time = rep(0:2, each = 3),
    conc = c(4, 5, 6, 2, 3, 4, 1, 2, 3)
  )
  # Single bolus: passing lambda.z does not change estimate or SE
  expect_equal(
    pk.calc.aucivlast_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id, lambda.z = 0.5
    ),
    pk.calc.aucivlast_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id
    ),
    ignore_attr = "exclude_unused_args"
  )
  expect_equal(
    pk.calc.aucivall_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id, lambda.z = 0.5
    ),
    pk.calc.aucivall_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id
    ),
    ignore_attr = "exclude_unused_args"
  )
  expect_equal(
    pk.calc.aumcivlast_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id,
      lambda.z.n.points = 3
    ),
    pk.calc.aumcivlast_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id
    ),
    ignore_attr = "exclude_unused_args"
  )
  expect_equal(
    pk.calc.aumcivall_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id, lambda.z = 0.5
    ),
    pk.calc.aumcivall_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id
    ),
    ignore_attr = "exclude_unused_args"
  )
  # Invalid lambda.z and unknown arguments in ... still abort
  expect_error(
    pk.calc.aucivlast_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id, lambda.z = "bad"
    ),
    class = "pknca_error_lambdaz_invalid"
  )
  expect_error(
    pk.calc.aucivlast_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id, bogus = 1
    ),
    class = "pknca_error_sparse_unused_argument",
    regexp = "bogus"
  )
  expect_error(
    pk.calc.aumcivall_sparse(
      conc = d_iv$conc, time = d_iv$time, subject = d_iv$id, bogus = 1
    ),
    class = "pknca_error_sparse_unused_argument",
    regexp = "bogus"
  )
})

# ============================================================================
# Unified sparse core edge-case rules
# ============================================================================
test_that("pk.calc.sparse_auc and pk.calc.sparse_aumc match sparse_auxc_obs and carry method attributes", {
  d_typ <-
    data.frame(
      id = 1:18,
      time = rep(c(0, 1, 2, 4, 8, 24), each = 3),
      conc = c(0, 0, 0,  5, 6, 4,  8, 7, 9,  6, 5, 7,  3, 2.5, 3.5,  0, 0, 0.4)
    )
  expected_method <- c("AUC: linear", "Sparse: arithmetic mean, <=50% BLQ")
  for (at in c("AUClast", "AUCall")) {
    auc_dir <- pk.calc.sparse_auc(d_typ$conc, d_typ$time, d_typ$id, auc.type = at)
    auc_core <- sparse_auxc_obs(
      d_typ$conc, d_typ$time, d_typ$id,
      moment = FALSE, extrapolate = FALSE, auc.type = at
    )
    expect_equal(as.numeric(auc_dir$sparse_auc), auc_core$estimate, tolerance = 1e-12)
    expect_equal(as.numeric(auc_dir$sparse_auc_se), auc_core$se, tolerance = 1e-12)
    expect_equal(as.numeric(auc_dir$sparse_auc_df), auc_core$df, tolerance = 1e-12)
    for (col in names(auc_dir)) {
      expect_equal(attr(auc_dir[[col]], "method"), expected_method)
    }

    aumc_dir <- pk.calc.sparse_aumc(d_typ$conc, d_typ$time, d_typ$id, auc.type = at)
    aumc_core <- sparse_auxc_obs(
      d_typ$conc, d_typ$time, d_typ$id,
      moment = TRUE, extrapolate = FALSE, auc.type = at
    )
    expect_equal(as.numeric(aumc_dir$sparse_aumc), aumc_core$estimate, tolerance = 1e-12)
    expect_equal(as.numeric(aumc_dir$sparse_aumc_se), aumc_core$se, tolerance = 1e-12)
    expect_equal(as.numeric(aumc_dir$sparse_aumc_df), aumc_core$df, tolerance = 1e-12)
    for (col in names(aumc_dir)) {
      expect_equal(attr(aumc_dir[[col]], "method"), expected_method)
    }
  }
})

test_that("sparse estimators return NA with exclude reason for a single time point", {
  one_pt_reason <- "AUC cannot be calculated with only one measured concentration"
  # Single time point at t = 0 (positive and zero), at t = 1, and left after BLQ drop
  cases <- list(
    t0_pos = list(conc = c(2, 3, 4), time = c(0, 0, 0), subject = 1:3, conc.blq = NULL),
    t0_zero = list(conc = c(0, 0), time = c(0, 0), subject = 1:2, conc.blq = NULL),
    t1_pos = list(conc = c(2, 4), time = c(1, 1), subject = 1:2, conc.blq = NULL),
    after_drop = list(conc = c(5, 6, 0, 0), time = c(0, 0, 1, 1), subject = 1:4, conc.blq = "drop")
  )
  for (nm in names(cases)) {
    sp <- cases[[nm]]
    auc_args <- list(conc = sp$conc, time = sp$time, subject = sp$subject)
    if (!is.null(sp$conc.blq)) {
      auc_args$conc.blq <- sp$conc.blq
    }
    expect_no_warning(res_auc <- do.call(pk.calc.sparse_auc, auc_args))
    expect_no_warning(res_aumc <- do.call(pk.calc.sparse_aumc, auc_args))
    expect_equal(as.numeric(res_auc$sparse_auc), NA_real_, info = nm)
    expect_equal(as.numeric(res_auc$sparse_auc_se), NA_real_, info = nm)
    expect_equal(as.numeric(res_auc$sparse_auc_df), NA_real_, info = nm)
    expect_equal(attr(res_auc$sparse_auc, "exclude"), one_pt_reason, info = nm)
    expect_equal(as.numeric(res_aumc$sparse_aumc), NA_real_, info = nm)
    expect_equal(as.numeric(res_aumc$sparse_aumc_se), NA_real_, info = nm)
    expect_equal(as.numeric(res_aumc$sparse_aumc_df), NA_real_, info = nm)
    expect_equal(attr(res_aumc$sparse_aumc, "exclude"), one_pt_reason, info = nm)

    # Reaches sparse IV and AUCinf/AUMCinf estimators as well (NA rather than 0)
    expect_no_warning(res_iv <- do.call(pk.calc.aucivlast_sparse, auc_args))
    expect_no_warning(res_ivm <- do.call(pk.calc.aumcivlast_sparse, auc_args))
    expect_equal(res_iv$aucivlast, NA_real_, info = nm)
    expect_equal(res_iv$aucivlast_se, NA_real_, info = nm)
    expect_equal(res_iv$aucivlast_df, NA_real_, info = nm)
    expect_equal(res_ivm$aumcivlast, NA_real_, info = nm)
    expect_equal(res_ivm$aumcivlast_se, NA_real_, info = nm)
    expect_equal(res_ivm$aumcivlast_df, NA_real_, info = nm)

    inf_args <- c(
      auc_args,
      list(
        lambda.z = 0.5,
        lambda.z.time.first = sp$time[1],
        lambda.z.time.last = sp$time[1],
        lambda.z.n.points = 1L
      )
    )
    expect_no_warning(res_inf <- do.call(pk.calc.aucinf.obs_sparse, inf_args))
    expect_no_warning(res_minf <- do.call(pk.calc.aumcinf.obs_sparse, inf_args))
    expect_equal(res_inf$aucinf.obs, NA_real_, info = nm)
    expect_equal(res_inf$aucinf.obs_se, NA_real_, info = nm)
    expect_equal(res_inf$aucinf.obs_df, NA_real_, info = nm)
    expect_equal(res_minf$aumcinf.obs, NA_real_, info = nm)
    expect_equal(res_minf$aumcinf.obs_se, NA_real_, info = nm)
    expect_equal(res_minf$aumcinf.obs_df, NA_real_, info = nm)
  }
})

test_that("sparse estimators drop negative predose times from estimate and variance", {
  # Post-dose profile at t = 0, 1, 2 with means 2, 5, 3 (n = 3, var/3 = 1/3 each).
  # Weights (0.5, 1, 0.5):
  #   AUC = 0.5*2 + 1*5 + 0.5*3 = 7.5; var = (0.25 + 1 + 0.25)/3 = 0.5; df = 4.
  #   AUMC = 0.5*0 + 1*5 + 0.5*6 = 8; moment var/3 = (0, 1/3, 4/3),
  #   var = 1/3 + 0.25*(4/3) = 2/3; df = 4.
  d_base <- data.frame(
    id = 4:12,
    time = rep(0:2, each = 3),
    conc = c(1, 2, 3,  4, 5, 6,  2, 3, 4)
  )
  d_zero_pre <- rbind(data.frame(id = 1:3, time = rep(-1, 3), conc = c(0, 0, 0)), d_base)
  d_pos_pre <- rbind(data.frame(id = 1:3, time = rep(-1, 3), conc = c(1, 2, 3)), d_base)

  base_auc <- pk.calc.sparse_auc(d_base$conc, d_base$time, d_base$id)
  base_aumc <- pk.calc.sparse_aumc(d_base$conc, d_base$time, d_base$id)
  expect_equal(as.numeric(base_auc$sparse_auc), 7.5)
  expect_equal(as.numeric(base_auc$sparse_auc_se), sqrt(0.5), tolerance = 1e-12)
  expect_equal(as.numeric(base_auc$sparse_auc_df), 4, tolerance = 1e-12)
  expect_equal(as.numeric(base_aumc$sparse_aumc), 8)
  expect_equal(as.numeric(base_aumc$sparse_aumc_se), sqrt(2 / 3), tolerance = 1e-12)
  expect_equal(as.numeric(base_aumc$sparse_aumc_df), 4, tolerance = 1e-12)

  for (d_pre in list(d_zero_pre, d_pos_pre)) {
    expect_equal(
      pk.calc.sparse_auc(d_pre$conc, d_pre$time, d_pre$id),
      base_auc,
      tolerance = 1e-12
    )
    expect_equal(
      pk.calc.sparse_aumc(d_pre$conc, d_pre$time, d_pre$id),
      base_aumc,
      tolerance = 1e-12
    )
    expect_equal(
      pk.calc.aucinf.obs_sparse(
        d_pre$conc, d_pre$time, d_pre$id,
        lambda.z = 0.5, lambda.z.time.first = 1,
        lambda.z.time.last = 2, lambda.z.n.points = 2
      ),
      pk.calc.aucinf.obs_sparse(
        d_base$conc, d_base$time, d_base$id,
        lambda.z = 0.5, lambda.z.time.first = 1,
        lambda.z.time.last = 2, lambda.z.n.points = 2
      ),
      tolerance = 1e-12
    )
  }

  # All-negative times give NA with the no-data reason; one negative + t = 0
  # leaves one time point and gives the one-point reason
  res_all_neg_t <- pk.calc.sparse_auc(c(1, 2, 3, 4), c(-2, -2, -1, -1), 1:4)
  expect_equal(as.numeric(res_all_neg_t$sparse_auc), NA_real_)
  expect_equal(attr(res_all_neg_t$sparse_auc, "exclude"), "No data for AUC calculation")

  res_neg_and_zero <- pk.calc.sparse_auc(c(1, 2, 3, 4), c(-1, -1, 0, 0), 1:4)
  expect_equal(as.numeric(res_neg_and_zero$sparse_auc), NA_real_)
  expect_equal(
    attr(res_neg_and_zero$sparse_auc, "exclude"),
    "AUC cannot be calculated with only one measured concentration"
  )
})

# Helper to run pk.nca() for one sparse dataset, intervals table, and imputation string
sparse_test_run_impute <- function(d_conc, d_intervals, imp) {
  o_conc <- PKNCAconc(d_conc, conc ~ time | id, sparse = TRUE)
  o_data <- without_sparse_deprecation(
    PKNCAdata(o_conc, intervals = d_intervals, impute = imp)
  )
  df <- as.data.frame(suppressMessages(pk.nca(o_data)))
  stats::setNames(df$PPORRES, df$PPTESTCD)
}

test_that("pk.nca() imputation methods work as designed for sparse_auclast and aucinf.obs", {
  # Serial sacrifice post-dose profile: times 1, 2, 4, 8, 12 with means
  # 8, 6, 4, 2, 1 (n = 3 per time).  With t = 0 equal to 0:
  #   weights = (0.5, 1, 1.5, 3, 4, 2)
  #   AUClast = 1*8 + 1.5*6 + 3*4 + 4*2 + 2*1 = 39
  #   s^2/3   = (1, 1, 0.25, 0.04, 0.01) / 3
  #   var     = (1 + 2.25 + 2.25 + 0.64 + 0.04) / 3 = 2.06, SE = sqrt(2.06)
  #   lambda.z on t = 4, 8, 12 (means 4, 2, 1) is log(2) / 4
  #   AUCinf,obs = 39 + 1 / (log(2) / 4) = 39 + 4 / log(2)
  # With t = 0 measured as c(1, 2, 3) (mean 2, s^2/3 = 1/3):
  #   AUClast = 40, var = 2.06 + 0.25/3 = 6.43/3, AUCinf,obs = 40 + 4 / log(2)
  d_post <- data.frame(
    id = 1:15,
    time = rep(c(1, 2, 4, 8, 12), each = 3),
    conc = c(7, 8, 9,  5, 6, 7,  3.5, 4, 4.5,  1.8, 2, 2.2,  0.9, 1, 1.1)
  )
  d_with_t0_zero <- rbind(data.frame(id = 101:103, time = 0, conc = c(0, 0, 0)), d_post)
  d_with_t0_pos <- rbind(data.frame(id = 101:103, time = 0, conc = c(1, 2, 3)), d_post)
  d_predose_zero <- rbind(data.frame(id = 101:103, time = -0.5, conc = c(0, 0, 0)), d_post)
  d_predose_pos <- rbind(data.frame(id = 101:103, time = -0.5, conc = c(1, 2, 3)), d_post)
  d_intervals <- data.frame(start = 0, end = Inf, sparse_auclast = TRUE, aucinf.obs = TRUE)

  expected_zero_auc <- 39
  expected_zero_se <- sqrt(2.06)
  expected_zero_inf <- 39 + 4 / log(2)
  expected_pos_auc <- 40
  expected_pos_se <- sqrt(6.43 / 3)
  expected_pos_inf <- 40 + 4 / log(2)
  expected_cmin_auc <- 39.5
  expected_cmin_inf <- 39.5 + 4 / log(2)

  # With a measured time-0 sample of 0, all four imputation methods succeed
  vals_t0_zero <- sparse_test_run_impute(d_with_t0_zero, d_intervals, "start_conc0")
  for (imp in c("start_predose", "start_conc0", "start_cmin", "start_predose,start_conc0")) {
    vals <- sparse_test_run_impute(d_with_t0_zero, d_intervals, imp)
    expect_equal(vals[["sparse_auclast"]], expected_zero_auc, tolerance = 1e-12, info = imp)
    expect_equal(vals[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs"]], expected_zero_inf, tolerance = 1e-12, info = imp)
  }

  # With a positive time-0 sample, start_predose and start_cmin leave it intact;
  # start_conc0 sets the measured time-0 samples to 0 and keeps their subjects
  # (variance 0 at time 0, matching measured zeros)
  for (imp in c("start_predose", "start_cmin")) {
    vals <- sparse_test_run_impute(d_with_t0_pos, d_intervals, imp)
    expect_equal(vals[["sparse_auclast"]], expected_pos_auc, tolerance = 1e-12, info = imp)
    expect_equal(vals[["sparse_auc_se"]], expected_pos_se, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs"]], expected_pos_inf, tolerance = 1e-12, info = imp)
  }
  for (imp in c("start_conc0", "start_predose,start_conc0")) {
    vals <- sparse_test_run_impute(d_with_t0_pos, d_intervals, imp)
    expect_equal(vals[["sparse_auclast"]], expected_zero_auc, tolerance = 1e-12, info = imp)
    expect_equal(vals[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs"]], expected_zero_inf, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs_se"]], vals_t0_zero[["aucinf.obs_se"]], tolerance = 1e-12, info = imp)
  }

  # Without time-0 and without predose: start_conc0 and start_predose,start_conc0
  # impute 0 at t = 0; start_predose leaves no t = 0 (NA + warning); start_cmin
  # adds the mean profile's Cmin (1, not individual min 0.9) as a fixed value
  for (imp in c("start_conc0", "start_predose,start_conc0")) {
    vals <- sparse_test_run_impute(d_post, d_intervals, imp)
    expect_equal(vals[["sparse_auclast"]], expected_zero_auc, tolerance = 1e-12, info = imp)
    expect_equal(vals[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs"]], expected_zero_inf, tolerance = 1e-12, info = imp)
  }
  expect_warning(
    expect_warning(
      vals_no_pre <- sparse_test_run_impute(d_post, d_intervals, "start_predose"),
      class = "pknca_warning_auc_before_first"
    ),
    class = "pknca_warning_auc_before_first"
  )
  expect_equal(vals_no_pre[["sparse_auclast"]], NA_real_)
  expect_equal(vals_no_pre[["aucinf.obs"]], NA_real_)
  vals_cmin <- sparse_test_run_impute(d_post, d_intervals, "start_cmin")
  expect_equal(vals_cmin[["sparse_auclast"]], expected_cmin_auc, tolerance = 1e-12)
  expect_equal(vals_cmin[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12)
  expect_equal(vals_cmin[["aucinf.obs"]], expected_cmin_inf, tolerance = 1e-12)
  expect_equal(vals_cmin[["aucinf.obs_se"]], vals_t0_zero[["aucinf.obs_se"]], tolerance = 1e-12)

  # Without time-0, with zero predose at t = -0.5: start_predose shifts the
  # predose zero to t = 0 and reaches both sparse_auclast and aucinf.obs
  for (imp in c("start_predose", "start_conc0", "start_predose,start_conc0")) {
    vals <- sparse_test_run_impute(d_predose_zero, d_intervals, imp)
    expect_equal(vals[["sparse_auclast"]], expected_zero_auc, tolerance = 1e-12, info = imp)
    expect_equal(vals[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs"]], expected_zero_inf, tolerance = 1e-12, info = imp)
  }

  # Without time-0, with positive predose at t = -0.5 (within max_shift = 0.6,
  # mean = 2): start_predose and start_predose_conc0 add the predose mean as a
  # fixed start value (variance 0 at t = 0); start_cmin adds the mean Cmin (1)
  for (imp in c("start_predose", "start_predose_conc0")) {
    vals <- sparse_test_run_impute(d_predose_pos, d_intervals, imp)
    expect_equal(vals[["sparse_auclast"]], expected_pos_auc, tolerance = 1e-12, info = imp)
    expect_equal(vals[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs"]], expected_pos_inf, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs_se"]], vals_t0_zero[["aucinf.obs_se"]], tolerance = 1e-12, info = imp)
  }
  for (imp in c("start_conc0", "start_predose,start_conc0")) {
    vals <- sparse_test_run_impute(d_predose_pos, d_intervals, imp)
    expect_equal(vals[["sparse_auclast"]], expected_zero_auc, tolerance = 1e-12, info = imp)
    expect_equal(vals[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12, info = imp)
    expect_equal(vals[["aucinf.obs"]], expected_zero_inf, tolerance = 1e-12, info = imp)
  }
  vals_pre_cmin <- sparse_test_run_impute(d_predose_pos, d_intervals, "start_cmin")
  expect_equal(vals_pre_cmin[["sparse_auclast"]], expected_cmin_auc, tolerance = 1e-12)
  expect_equal(vals_pre_cmin[["sparse_auc_se"]], expected_zero_se, tolerance = 1e-12)
  expect_equal(vals_pre_cmin[["aucinf.obs"]], expected_cmin_inf, tolerance = 1e-12)
})

# Helper to build a 3-subject-per-time sparse profile at t = 0, 1, 2
sparse_test_make_t012 <- function(t0_conc, pre_conc = NULL) {
  d <- data.frame(
    id = 1:9,
    time = rep(c(0, 1, 2), each = 3),
    conc = c(rep_len(t0_conc, 3), 4, 5, 6, 2, 3, 4)
  )
  if (!is.null(pre_conc)) {
    d <- rbind(
      data.frame(id = 1:3, time = -0.5, conc = pre_conc),
      d[d$time > 0, ]
    )
  }
  d
}

# Run sparse and dense mean-profile auclast for one dataset and imputation
sparse_test_compare_dense <- function(d, imp, start = 0, end = Inf) {
  d_dose <- PKNCAdose(data.frame(dose = 1, time = start), dose ~ time)
  iv <- data.frame(start = start, end = end, auclast = TRUE)
  opts <- list(auc.method = "linear")
  o_sp <- PKNCAconc(d, conc ~ time | id, sparse = TRUE)
  res_sp <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(
    PKNCAdata(o_sp, d_dose, intervals = iv, impute = imp, options = opts)
  ))))
  d_mean <- stats::aggregate(conc ~ time, d, mean, na.action = stats::na.pass)
  d_mean$grp <- 1
  o_dn <- PKNCAconc(d_mean, conc ~ time | grp)
  res_dn <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(
    PKNCAdata(o_dn, d_dose, intervals = iv, impute = imp, options = opts)
  ))))
  list(
    sparse = stats::setNames(res_sp$PPORRES, res_sp$PPTESTCD),
    dense = stats::setNames(res_dn$PPORRES, res_dn$PPTESTCD)
  )
}

test_that("sparse start_conc0 and start_cmin match the dense mean-profile AUC across all data shapes", {
  cases <- list(
    t0_pos = sparse_test_make_t012(c(1, 1, 1)),
    t0_pos_vary = sparse_test_make_t012(c(1, 2, 3)),
    t0_zero = sparse_test_make_t012(c(0, 0, 0)),
    pre_pos = sparse_test_make_t012(NA, pre_conc = c(1, 2, 3)),
    pre_zero = sparse_test_make_t012(NA, pre_conc = c(0, 0, 0)),
    no_t0 = sparse_test_make_t012(c(0, 0, 0))[-(1:3), ]
  )
  # Weights at t = 0, 1, 2 are 0.5, 1, 0.5; var at t = 1, 2 is 1 each (n = 3)
  # so with fixed/zero t = 0, var = (1^2 + 0.5^2) / 3 = 1.25 / 3.
  expected_se_zero <- sqrt(1.25 / 3)

  # Exact checks for start_conc0 and start_predose,start_conc0 over measured
  # positive time-0 values
  for (imp in c("start_conc0", "start_predose,start_conc0")) {
    for (nm in c("t0_pos", "t0_pos_vary")) {
      cmp <- sparse_test_compare_dense(cases[[nm]], imp)
      expect_equal(cmp$sparse[["auclast"]], 6.5, tolerance = 1e-12, info = paste(imp, nm))
      expect_equal(cmp$sparse[["auclast_se"]], expected_se_zero, tolerance = 1e-12, info = paste(imp, nm))
      expect_equal(cmp$sparse[["auclast"]], cmp$dense[["auclast"]], tolerance = 1e-12, info = paste(imp, nm))
    }
  }

  # Exact checks for start_cmin without time-0 (and with predose samples)
  for (nm in c("no_t0", "pre_pos", "pre_zero")) {
    cmp <- sparse_test_compare_dense(cases[[nm]], "start_cmin")
    expect_equal(cmp$sparse[["auclast"]], 8, tolerance = 1e-12, info = nm)
    expect_equal(cmp$sparse[["auclast_se"]], expected_se_zero, tolerance = 1e-12, info = nm)
    expect_equal(cmp$sparse[["auclast"]], cmp$dense[["auclast"]], tolerance = 1e-12, info = nm)
  }

  # Every combination of method and data shape matches the dense mean profile
  methods <- c("start_predose", "start_conc0", "start_cmin", "start_predose,start_conc0")
  for (imp in methods) {
    for (nm in names(cases)) {
      cmp <- sparse_test_compare_dense(cases[[nm]], imp)
      expect_equal(
        cmp$sparse[["auclast"]],
        cmp$dense[["auclast"]],
        tolerance = 1e-12,
        info = paste(imp, nm)
      )
    }
  }

  # Individual minimum (0) differs from mean-profile Cmin (3 at t = 2 with
  # 1/3 BLQ): start_cmin uses the mean-profile Cmin (3 -> AUClast = 8, not 6.5)
  d_blq_min <- data.frame(
    id = 4:9,
    time = rep(c(1, 2), each = 3),
    conc = c(4, 5, 6, 0, 3, 6)
  )
  cmp_blq <- sparse_test_compare_dense(d_blq_min, "start_cmin")
  expect_equal(cmp_blq$sparse[["auclast"]], 8, tolerance = 1e-12)
  expect_equal(cmp_blq$sparse[["auclast"]], cmp_blq$dense[["auclast"]], tolerance = 1e-12)

  # Non-zero interval start (start = 24, end = 48)
  d_md_no_start <- data.frame(
    id = 4:9,
    time = rep(c(25, 26), each = 3),
    conc = c(4, 5, 6, 2, 3, 4)
  )
  cmp_md_cmin <- sparse_test_compare_dense(d_md_no_start, "start_cmin", start = 24, end = 48)
  expect_equal(cmp_md_cmin$sparse[["auclast"]], 8, tolerance = 1e-12)
  expect_equal(cmp_md_cmin$sparse[["auclast_se"]], expected_se_zero, tolerance = 1e-12)

  d_md_pos_start <- rbind(
    data.frame(id = 1:3, time = 24, conc = c(1, 2, 3)),
    d_md_no_start
  )
  cmp_md_c0 <- sparse_test_compare_dense(d_md_pos_start, "start_conc0", start = 24, end = 48)
  expect_equal(cmp_md_c0$sparse[["auclast"]], 6.5, tolerance = 1e-12)
  expect_equal(cmp_md_c0$sparse[["auclast_se"]], expected_se_zero, tolerance = 1e-12)
})

test_that("sparse start imputations handle degenerate profiles", {
  # Single post-dose time point: start_cmin adds the mean (5) as fixed at t = 0
  # -> AUClast = 5; start_conc0 adds 0 -> AUClast = 2.5; both have SE = 0.5/sqrt(3)
  d_one_post <- data.frame(id = 1:3, time = c(1, 1, 1), conc = c(4, 5, 6))
  cmp_one_cmin <- sparse_test_compare_dense(d_one_post, "start_cmin")
  expect_equal(cmp_one_cmin$sparse[["auclast"]], 5, tolerance = 1e-12)
  expect_equal(cmp_one_cmin$sparse[["auclast_se"]], 0.5 / sqrt(3), tolerance = 1e-12)
  cmp_one_c0 <- sparse_test_compare_dense(d_one_post, "start_conc0")
  expect_equal(cmp_one_c0$sparse[["auclast"]], 2.5, tolerance = 1e-12)
  expect_equal(cmp_one_c0$sparse[["auclast_se"]], 0.5 / sqrt(3), tolerance = 1e-12)

  # Single time point at t = 0 with start_conc0 leaves one time point -> NA
  d_only_t0 <- data.frame(id = 1:3, time = c(0, 0, 0), conc = c(1, 2, 3))
  res_only_t0 <- as.data.frame(suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_only_t0, conc ~ time | id, sparse = TRUE),
    intervals = data.frame(start = 0, end = Inf, auclast = TRUE),
    impute = "start_conc0"
  ))))
  vals_only_t0 <- stats::setNames(res_only_t0$PPORRES, res_only_t0$PPTESTCD)
  expect_equal(
    vals_only_t0[c("auclast", "auclast_se", "auclast_df")],
    c(auclast = NA_real_, auclast_se = NA_real_, auclast_df = NA_real_)
  )

  # All-zero post-dose profile with start_cmin -> AUClast = 0, SE = 0, df = NA
  d_all_zero <- data.frame(id = 1:6, time = rep(c(1, 2), each = 3), conc = rep(0, 6))
  cmp_zero <- sparse_test_compare_dense(d_all_zero, "start_cmin")
  expect_equal(cmp_zero$sparse[["auclast"]], 0)
  expect_equal(cmp_zero$sparse[["auclast_se"]], 0)
  expect_equal(cmp_zero$sparse[["auclast_df"]], NA_real_)

  # Direct unit checks of sparse_impute_samples() on empty and NA-start inputs
  empty_res <- sparse_impute_samples(
    conc = numeric(0), time = numeric(0), subject = integer(0),
    conc_imputed = numeric(0), time_imputed = numeric(0),
    conc_mean_imputed = numeric(0), time_mean_imputed = numeric(0),
    start = 0
  )
  expect_equal(empty_res, list(conc = numeric(0), time = numeric(0), subject = integer(0)))
  expect_null(sparse_impute_samples(
    conc = c(4, 5), time = c(1, 1), subject = 1:2,
    conc_imputed = c(3, 4, 5), time_imputed = c(0, 1, 1),
    conc_mean_imputed = c(3, 4.5), time_mean_imputed = c(0, 1),
    start = NA_real_
  ))
  expect_null(sparse_impute_samples(
    conc = c(4, 5), time = c(1, 1), subject = 1:2,
    conc_imputed = c(NA_real_, 4, 5), time_imputed = c(0, 1, 1),
    conc_mean_imputed = c(3, 4.5), time_mean_imputed = c(0, 1),
    start = 0
  ))
  expect_null(sparse_impute_samples(
    conc = c(4, 5), time = c(1, 1), subject = 1:2,
    conc_imputed = c(3, 4, 5), time_imputed = c(0, 1, 1),
    conc_mean_imputed = c(NA_real_, 4.5), time_mean_imputed = c(0, 1),
    start = 0
  ))
  # Zeroed-start unit checks: nonzero start forced to 0 drops its subject to
  # NA; already-zero start drops its subject only when force_zero_start = TRUE
  zeroed_from_pos <- sparse_impute_samples(
    conc = c(2, 4, 5), time = c(0, 1, 1), subject = c(10L, 1L, 2L),
    conc_imputed = c(0, 4, 5), time_imputed = c(0, 1, 1),
    conc_mean_imputed = c(0, 4.5), time_mean_imputed = c(0, 1),
    start = 0
  )
  expect_equal(
    zeroed_from_pos,
    list(conc = c(0, 4, 5), time = c(0, 1, 1), subject = c(NA_integer_, 1L, 2L))
  )
  zeroed_forced <- sparse_impute_samples(
    conc = c(0, 4, 5), time = c(0, 1, 1), subject = c(10L, 1L, 2L),
    conc_imputed = c(0, 4, 5), time_imputed = c(0, 1, 1),
    conc_mean_imputed = c(0, 4.5), time_mean_imputed = c(0, 1),
    start = 0,
    force_zero_start = TRUE
  )
  expect_equal(
    zeroed_forced,
    list(conc = c(0, 4, 5), time = c(0, 1, 1), subject = c(NA_integer_, 1L, 2L))
  )
  zeroed_unforced <- sparse_impute_samples(
    conc = c(0, 4, 5), time = c(0, 1, 1), subject = c(10L, 1L, 2L),
    conc_imputed = c(0, 4, 5), time_imputed = c(0, 1, 1),
    conc_mean_imputed = c(0, 4.5), time_mean_imputed = c(0, 1),
    start = 0,
    force_zero_start = FALSE
  )
  expect_equal(
    zeroed_unforced,
    list(conc = c(0, 4, 5), time = c(0, 1, 1), subject = c(10L, 1L, 2L))
  )
})

sparse_impute_end_zero <- function(conc, time, start, end, ..., options = list()) {
  if (!(end %in% time)) {
    conc <- c(conc, 0)
    time <- c(time, end)
  }
  data.frame(conc = conc, time = time)
}

test_that("sparse imputation accepts a known zero added outside the interval start", {
  local_global_fun("PKNCA_impute_method_sparse_test_end_zero", sparse_impute_end_zero)
  # Means at t = (0, 1, 2) are (0, 5, 3) with s^2/r = (0, 1, 1).
  # Adding a known 0 at t = 4 gives AUCall weights (0.5, 1, 1.5, 0):
  #   aucall = 1*5 + 1.5*3 = 9.5, var = 1^2*1 + 1.5^2*1 = 3.25
  #   aumcall = 1*5 + 1.5*6 = 14, var = 1^2*1 + 1.5^2*4 = 10
  d_sp <- data.frame(
    id = 1:6,
    time = c(0, 0, 1, 1, 2, 2),
    conc = c(0, 0, 4, 6, 2, 4)
  )
  o_data <- PKNCAdata(
    PKNCAconc(d_sp, conc ~ time | id, sparse = TRUE),
    intervals = data.frame(start = 0, end = 4, aucall = TRUE, aumcall = TRUE),
    impute = "sparse_test_end_zero"
  )
  res <- as.data.frame(without_sparse_auc_method_note(pk.nca(o_data)))
  vals <- stats::setNames(res$PPORRES, res$PPTESTCD)
  expect_equal(vals[["aucall"]], 9.5, tolerance = 1e-12)
  expect_equal(vals[["aucall_se"]], sqrt(3.25), tolerance = 1e-12)
  expect_equal(vals[["aucall_df"]], 3.25^2 / (1 + 2.25^2), tolerance = 1e-12)
  expect_equal(vals[["aumcall"]], 14, tolerance = 1e-12)
  expect_equal(vals[["aumcall_se"]], sqrt(10), tolerance = 1e-12)
  expect_equal(vals[["aumcall_df"]], 100 / 82, tolerance = 1e-12)
})

test_that("start_conc0 with one subject at time 0 contributes zero variance", {
  # One predose animal at t = 0, three animals at each later time (1, 2, 4, 8,
  # 12 with means 8, 6, 4, 2, 1):
  #   weights  = (0.5, 1, 1.5, 3, 4, 2)
  #   auclast  = 39, var = 2.06, se = sqrt(2.06)
  #   aumclast = 1*8 + 1.5*12 + 3*16 + 4*16 + 2*12 = 162
  #   moment vars/3 = (1*1, 4*1, 16*0.25, 64*0.04, 144*0.01) / 3
  #                 = (1, 4, 4, 2.56, 1.44) / 3
  #   aumclast var  = (1*1 + 2.25*4 + 9*4 + 16*2.56 + 4*1.44) / 3 = 92.72 / 3
  #   aucinf.obs    = 39 + 4 / log(2)
  d_post <- data.frame(
    id = 1:15,
    time = rep(c(1, 2, 4, 8, 12), each = 3L),
    conc = c(7, 8, 9,  5, 6, 7,  3.5, 4, 4.5,  1.8, 2, 2.2,  0.9, 1, 1.1)
  )
  d_one_pos <- rbind(data.frame(id = 101L, time = 0, conc = 2), d_post)
  d_one_zero <- rbind(data.frame(id = 101L, time = 0, conc = 0), d_post)
  d_one_batch <- rbind(data.frame(id = 1L, time = 0, conc = 2), d_post)
  d_intervals <- data.frame(
    start = 0, end = Inf, auclast = TRUE, aumclast = TRUE, aucinf.obs = TRUE
  )
  check_cols <- c(
    "auclast", "auclast_se", "auclast_df",
    "aumclast", "aumclast_se", "aumclast_df",
    "aucinf.obs", "aucinf.obs_se", "aucinf.obs_df"
  )

  ref <- sparse_test_run_impute(d_post, d_intervals, "start_conc0")[check_cols]
  expect_equal(ref[["auclast"]], 39, tolerance = 1e-12)
  expect_equal(ref[["auclast_se"]], sqrt(2.06), tolerance = 1e-12)
  expect_equal(ref[["aumclast"]], 162, tolerance = 1e-12)
  expect_equal(ref[["aumclast_se"]], sqrt(92.72 / 3), tolerance = 1e-12)
  expect_equal(ref[["aucinf.obs"]], 39 + 4 / log(2), tolerance = 1e-12)
  expect_true(all(is.finite(ref)))

  # One predose animal (positive, zero, or shared with t = 1) forced to 0 by
  # start_conc0 matches the added-zero reference for estimate, SE, and df
  for (nm in c("pos", "zero", "batch")) {
    d_cur <- switch(
      nm,
      pos = d_one_pos,
      zero = d_one_zero,
      batch = d_one_batch
    )
    for (imp in c("start_conc0", "start_predose,start_conc0")) {
      vals <- sparse_test_run_impute(d_cur, d_intervals, imp)[check_cols]
      expect_equal(vals, ref, tolerance = 1e-12, info = paste(nm, imp))
    }
  }

  # Without imputation, a single measured animal at t = 0 still gives NA SE/df
  vals_unimp <- sparse_test_run_impute(d_one_zero, d_intervals, NA_character_)[check_cols]
  expect_equal(vals_unimp[["auclast"]], 39, tolerance = 1e-12)
  expect_equal(vals_unimp[["aumclast"]], 162, tolerance = 1e-12)
  expect_equal(vals_unimp[["aucinf.obs"]], 39 + 4 / log(2), tolerance = 1e-12)
  expect_true(all(is.na(vals_unimp[c(
    "auclast_se", "auclast_df",
    "aumclast_se", "aumclast_df",
    "aucinf.obs_se", "aucinf.obs_df"
  )])))
})

test_that("sparse estimators integrate all-negative mean profiles with matching SE", {
  # Means at t = 0, 1, 2 are -1.5, -3.5, -1.5; n = 2, var/2 = 0.25 at each time.
  # Weights (0.5, 1, 0.5):
  #   AUC = -5; var = (0.25 + 1 + 0.25) * 0.25 = 3/8; df = 2.
  #   AUMC = 0.5*0 + 1*(-3.5) + 0.5*(-3) = -5;
  #   moment var/2 = (0, 0.25, 1), var = 0.25 + 0.25 = 0.5; df = 2.
  conc <- c(-1, -2, -3, -4, -1, -2)
  time <- rep(0:2, each = 2)
  subj <- 1:6

  for (at in c("AUClast", "AUCall")) {
    expect_warning(
      res_auc <- pk.calc.sparse_auc(conc, time, subj, auc.type = at),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_auc$sparse_auc), -5)
    expect_equal(as.numeric(res_auc$sparse_auc_se), sqrt(3 / 8), tolerance = 1e-12)
    expect_equal(as.numeric(res_auc$sparse_auc_df), 2, tolerance = 1e-12)

    expect_warning(
      res_aumc <- pk.calc.sparse_aumc(conc, time, subj, auc.type = at),
      class = "pknca_warning_negative_concentration"
    )
    expect_equal(as.numeric(res_aumc$sparse_aumc), -5)
    expect_equal(as.numeric(res_aumc$sparse_aumc_se), sqrt(0.5), tolerance = 1e-12)
    expect_equal(as.numeric(res_aumc$sparse_aumc_df), 2, tolerance = 1e-12)
  }

  # Unified wrappers and IV bolus also integrate negative means
  expect_warning(
    res_last <- pk.calc.auclast_sparse(conc, time, subj),
    class = "pknca_warning_negative_concentration"
  )
  expect_equal(res_last$auclast, -5)
  expect_equal(res_last$auclast_se, sqrt(3 / 8), tolerance = 1e-12)
  expect_equal(res_last$auclast_df, 2, tolerance = 1e-12)

  # IV bolus with measured t = 0 (-1.5 > -3.5) keeps t = 0 as C0 and matches
  # auclast; without t = 0, C0 uses c1 (-3.5, gradient (1, 0)), giving
  # est = 0.5*(-3.5) + 1*(-3.5) + 0.5*(-1.5) = -6 and
  # var = (1.5^2 + 0.5^2) * 0.25 = 5/8
  expect_warning(
    res_iv <- pk.calc.aucivlast_sparse(conc, time, subj),
    class = "pknca_warning_negative_concentration"
  )
  expect_equal(res_iv$aucivlast, -5)
  expect_equal(res_iv$aucivlast_se, sqrt(3 / 8), tolerance = 1e-12)
  expect_equal(res_iv$aucivlast_df, 2, tolerance = 1e-12)

  expect_warning(
    res_iv_no0 <- pk.calc.aucivlast_sparse(
      c(-3, -4, -1, -2), c(1, 1, 2, 2), 1:4
    ),
    class = "pknca_warning_negative_concentration"
  )
  expect_equal(res_iv_no0$aucivlast, -6)
  expect_equal(res_iv_no0$aucivlast_se, sqrt(5 / 8), tolerance = 1e-12)
})

test_that("invalid auc.type always errors before any early return", {
  # Typical profile, all-NA profile, all-BLQ dropped, and no time 0
  bad_cases <- list(
    typical = list(conc = c(0, 0, 2, 4, 1, 3), time = rep(0:2, each = 2), subject = 1:6),
    all_na = list(conc = c(NA_real_, NA_real_), time = c(0, 1), subject = c(1, 2)),
    no_t0 = list(conc = c(2, 4, 1, 3), time = c(1, 1, 2, 2), subject = 1:4),
    one_pt = list(conc = c(2, 4), time = c(0, 0), subject = c(1, 2))
  )
  for (nm in names(bad_cases)) {
    sp <- bad_cases[[nm]]
    expect_error(
      pk.calc.sparse_auc(sp$conc, sp$time, sp$subject, auc.type = "AUCinf"),
      class = "pknca_error_sparse_auc_type",
      info = nm
    )
    expect_error(
      pk.calc.sparse_aumc(sp$conc, sp$time, sp$subject, auc.type = "AUCinf"),
      class = "pknca_error_sparse_auc_type",
      info = nm
    )
  }
  expect_error(
    pk.calc.sparse_auc(c(0, 0, 2, 4), c(0, 0, 1, 1), 1:4, auc.type = c("AUClast", "AUCall")),
    class = "pknca_error_sparse_auc_type"
  )
})

test_that("direct sparse AUC and AUMC calls preserve exclude reasons", {
  # All-NA -> "No data for AUC calculation"
  expect_warning(
    res_na_auc <- pk.calc.sparse_auc(c(NA_real_, NA_real_), c(0, 1), c(1, 2)),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(attr(res_na_auc$sparse_auc, "exclude"), "No data for AUC calculation")
  expect_warning(
    res_na_aumc <- pk.calc.sparse_aumc(c(NA_real_, NA_real_), c(0, 1), c(1, 2)),
    class = "pknca_warning_all_concentration_missing"
  )
  expect_equal(attr(res_na_aumc$sparse_aumc, "exclude"), "No data for AUC calculation")

  # All-BLQ dropped -> "No data for AUC calculation"
  res_drop_auc <- pk.calc.sparse_auc(rep(0, 4), c(0, 0, 1, 1), 1:4, conc.blq = "drop")
  expect_equal(attr(res_drop_auc$sparse_auc, "exclude"), "No data for AUC calculation")
  res_drop_aumc <- pk.calc.sparse_aumc(rep(0, 4), c(0, 0, 1, 1), 1:4, conc.blq = "drop")
  expect_equal(attr(res_drop_aumc$sparse_aumc, "exclude"), "No data for AUC calculation")

  # No time 0 -> warning message as exclude reason
  expect_warning(
    res_no0_auc <- pk.calc.sparse_auc(c(2, 4, 1, 3), c(1, 1, 2, 2), 1:4),
    class = "pknca_warning_auc_before_first"
  )
  expect_equal(
    attr(res_no0_auc$sparse_auc, "exclude"),
    "Requesting an AUC range starting (0) before the first measurement (1) is not allowed"
  )
  expect_warning(
    res_no0_aumc <- pk.calc.sparse_aumc(c(2, 4, 1, 3), c(1, 1, 2, 2), 1:4),
    class = "pknca_warning_auc_before_first"
  )
  expect_equal(
    attr(res_no0_aumc$sparse_aumc, "exclude"),
    "Requesting an AUC range starting (0) before the first measurement (1) is not allowed"
  )

  # All-zero means -> 0 with "DO NOT EXCLUDE"
  res_zero_auc <- pk.calc.sparse_auc(rep(0, 6), rep(0:2, each = 2), 1:6)
  expect_equal(as.numeric(res_zero_auc$sparse_auc), 0)
  expect_equal(attr(res_zero_auc$sparse_auc, "exclude"), "DO NOT EXCLUDE")
  res_zero_aumc <- pk.calc.sparse_aumc(rep(0, 6), rep(0:2, each = 2), 1:6)
  expect_equal(as.numeric(res_zero_aumc$sparse_aumc), 0)
  expect_equal(attr(res_zero_aumc$sparse_aumc, "exclude"), "DO NOT EXCLUDE")

  # Only t = 0 positive with AUClast gives all-zero trapezoidal weights and
  # zero variance with NA df via var_sparse_aumc()
  res_t0_aumc <- pk.calc.sparse_aumc(
    conc = c(10, 12, 0, 0),
    time = c(0, 0, 1, 1),
    subject = 1:4,
    auc.type = "AUClast"
  )
  expect_equal(as.numeric(res_t0_aumc$sparse_aumc), 0)
  expect_equal(as.numeric(res_t0_aumc$sparse_aumc_se), 0)
  expect_identical(as.numeric(res_t0_aumc$sparse_aumc_df), NA_real_)
  sp_zero_w <- sparse_pk_attribute(
    sparse_mean(as_sparse_pk(conc = c(10, 12), time = c(0, 0), subject = 1:2)),
    weight = 0
  )
  expect_identical(var_sparse_aumc(sp_zero_w), structure(0, df = NA_real_))
})

test_that("duplicate subject at one time raises a classed error while repeated times work", {
  # Subject 1 sampled twice at time 1 (also present at times 0 and 2)
  conc_ov <- c(0, 0, 4, 6, 5, 2, 3)
  time_ov <- c(0, 0, 1, 1, 1, 2, 2)
  subj_ov <- c(1, 2, 1, 1, 2, 1, 2)
  expect_error(
    as_sparse_pk(conc_ov, time_ov, subj_ov),
    class = "pknca_error_sparse_duplicate_subject_time",
    regexp = "time 1.*1"
  )
  expect_error(
    pk.calc.sparse_auc(conc_ov, time_ov, subj_ov),
    class = "pknca_error_sparse_duplicate_subject_time",
    regexp = "time 1.*1"
  )
  expect_error(
    pk.calc.sparse_aumc(conc_ov, time_ov, subj_ov),
    class = "pknca_error_sparse_duplicate_subject_time",
    regexp = "time 1.*1"
  )
  expect_error(
    pk.calc.aucivlast_sparse(conc_ov, time_ov, subj_ov),
    class = "pknca_error_sparse_duplicate_subject_time",
    regexp = "time 1.*1"
  )
  expect_error(
    pk.calc.aucinf.obs_sparse(
      conc_ov, time_ov, subj_ov,
      lambda.z = 0.5, lambda.z.time.first = 1,
      lambda.z.time.last = 2, lambda.z.n.points = 2
    ),
    class = "pknca_error_sparse_duplicate_subject_time",
    regexp = "time 1.*1"
  )

  # Duplicate subject at one time even when disjoint from all other times
  expect_error(
    pk.calc.sparse_auc(
      c(0, 0, 4, 6, 5, 2, 3),
      c(0, 0, 1, 1, 1, 2, 2),
      c(1, 2, 3, 3, 4, 5, 6)
    ),
    class = "pknca_error_sparse_duplicate_subject_time",
    regexp = "time 1.*3"
  )

  # Multiple duplicated subjects at one time are all named
  expect_error(
    as_sparse_pk(c(1, 2, 3, 4), c(2, 2, 2, 2), c("A", "A", "B", "B")),
    class = "pknca_error_sparse_duplicate_subject_time",
    regexp = "time 2.*A, B"
  )

  # Same subject sampled at different times (complete design) still works
  res_rep <- pk.calc.sparse_auc(
    c(0, 0, 4, 6, 2, 4),
    c(0, 0, 1, 1, 2, 2),
    c(1, 2, 1, 2, 1, 2)
  )
  expect_equal(as.numeric(res_rep$sparse_auc), 6.5)
  expect_equal(as.numeric(res_rep$sparse_auc_se), 1.5, tolerance = 1e-12)
  expect_equal(as.numeric(res_rep$sparse_auc_df), 1, tolerance = 1e-12)

  # Multiple imputed rows (subject = NA) at the same time are still allowed
  sp_imp <- as_sparse_pk(c(0, 0, 2, 4), c(0, 0, 1, 1), c(NA, NA, 1, 2))
  expect_true(sp_imp[[1]]$imputed)
})

test_that("all-zero variance gives df = NA rather than NaN", {
  # AUMC AUCall when tlast = 0: weighted moments are all 0 (stratum path)
  res_aumcall <- pk.calc.sparse_aumc(
    c(4, 6, 0, 0), c(0, 0, 1, 1), 1:4,
    auc.type = "AUCall"
  )
  expect_equal(as.numeric(res_aumcall$sparse_aumc), 0)
  expect_equal(as.numeric(res_aumcall$sparse_aumc_se), 0)
  expect_true(is.na(res_aumcall$sparse_aumc_df))
  expect_false(is.nan(res_aumcall$sparse_aumc_df))

  res_aumcall_u <- pk.calc.aumcall_sparse(c(4, 6, 0, 0), c(0, 0, 1, 1), 1:4)
  expect_equal(res_aumcall_u$aumcall, 0)
  expect_equal(res_aumcall_u$aumcall_se, 0)
  expect_true(is.na(res_aumcall_u$aumcall_df))
  expect_false(is.nan(res_aumcall_u$aumcall_df))

  # Constant concentrations across subjects (zero variance, stratum path)
  res_const_auc <- pk.calc.sparse_auc(c(0, 0, 5, 5, 2, 2), rep(0:2, each = 2), 1:6)
  expect_equal(as.numeric(res_const_auc$sparse_auc), 6)
  expect_equal(as.numeric(res_const_auc$sparse_auc_se), 0)
  expect_true(is.na(res_const_auc$sparse_auc_df))
  expect_false(is.nan(res_const_auc$sparse_auc_df))

  res_const_iv <- pk.calc.aucivlast_sparse(c(5, 5, 2, 2), c(1, 1, 2, 2), 1:4)
  expect_equal(res_const_iv$aucivlast_se, 0)
  expect_true(is.na(res_const_iv$aucivlast_df))
  expect_false(is.nan(res_const_iv$aucivlast_df))

  # Overlapping strata with zero variance (general sparse_satterthwaite_df path)
  d_ov <- data.frame(
    time = c(0, 0, 1, 1, 2, 2, 2, 2),
    subject = c(1, 2, 3, 4, 1, 2, 3, 4),
    conc = c(0, 0, 5, 5, 2, 2, 2, 2)
  )
  res_ov_auc <- pk.calc.sparse_auc(d_ov$conc, d_ov$time, d_ov$subject)
  expect_equal(as.numeric(res_ov_auc$sparse_auc), 6)
  expect_equal(as.numeric(res_ov_auc$sparse_auc_se), 0)
  expect_true(is.na(res_ov_auc$sparse_auc_df))
  expect_false(is.nan(res_ov_auc$sparse_auc_df))
})

test_that("sparse_pk_attribute() rejects values whose length does not match sparse_pk", {
  sp <- as_sparse_pk(conc = c(0, 2, 1), time = c(0, 1, 2), subject = c(1, 2, 3))
  expect_error(
    PKNCA:::sparse_pk_attribute(sp, weight = 1),
    class = "pknca_error_sparse_pk_attribute_length",
    regexp = "The length of the argument must match the length of sparse_pk"
  )
})

test_that("pk.calc.aucivlast_sparse() returns NA when only a zero mean at time 0 is present", {
  res <- pk.calc.aucivlast_sparse(conc = c(0, 0), time = c(0, 0), subject = c(1, 2))
  expect_equal(as.numeric(res$aucivlast), NA_real_)
  expect_equal(as.numeric(res$aucivlast_se), NA_real_)
  expect_equal(as.numeric(res$aucivlast_df), NA_real_)
})

test_that("sparse_c0() falls back to cmin with its gradient when no positive time exists", {
  sp_pos <- sparse_mean(
    as_sparse_pk(conc = c(3, 2), time = c(-2, -1), subject = c(1, 2))
  )
  expect_equal(
    PKNCA:::sparse_c0(sp_pos),
    list(c0 = 2, gradient = c(0, 1), method = "cmin")
  )
  sp_zero <- sparse_mean(
    as_sparse_pk(conc = c(0, 0), time = c(-2, -1), subject = c(1, 2))
  )
  expect_equal(
    PKNCA:::sparse_c0(sp_zero),
    list(c0 = 0, gradient = c(0, 0), method = "cmin")
  )
})

test_that("sparse pk.nca and get_halflife_points exclude a post-bolus sample at interval end", {
  t_obs <- c(0, 2, 4, 8, 12, 20, 24, 26, 30, 36)
  c_mean <- c(100, 80, 64, 41, 26, 11, 95, 76, 49, 25)
  n_t <- length(t_obs)
  d_sparse <- data.frame(
    subject = seq_len(2L * n_t),
    time = rep(t_obs, each = 2L),
    conc = as.numeric(rbind(c_mean - 1, c_mean + 1))
  )
  d_dose <- data.frame(time = c(0, 24), dose = 100)
  ivl <- data.frame(
    start = 0, end = 24,
    auclast = TRUE, aucivlast = TRUE, aucinf.obs = TRUE,
    half.life = TRUE, clast.obs = TRUE, ctrough = TRUE
  )
  res_pb <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_sparse, conc ~ time | subject, sparse = TRUE),
    PKNCAdose(d_dose, dose ~ time, route = "intravascular"),
    intervals = ivl
  )))
  res_no24 <- suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_sparse[d_sparse$time != 24, ], conc ~ time | subject, sparse = TRUE),
    PKNCAdose(d_dose, dose ~ time, route = "intravascular"),
    intervals = ivl
  )))
  df_pb <- as.data.frame(res_pb)
  df_no24 <- as.data.frame(res_no24)
  expect_equal(df_pb$PPTESTCD, df_no24$PPTESTCD)
  expect_equal(df_pb$PPORRES, df_no24$PPORRES, tolerance = 1e-12)
  # Post-bolus pooled samples at t = 24 (rows 13 and 14) get NA in [0, 24]
  expect_identical(
    get_halflife_points(res_pb),
    c(FALSE, FALSE, rep(TRUE, 10L), rep(NA, 8L))
  )
})

test_that("sparse pk.nca with frac_unbound reuses the total post-bolus decision", {
  t_obs <- c(0, 2, 4, 20, 24, 26, 30)
  c_mean <- c(100, 50, 25, 20, 40, 45, 20)
  fu_val <- c(0.1, 0.1, 0.1, 0.1, 0.2, 0.1, 0.1)
  n_t <- length(t_obs)
  d_sparse <- data.frame(
    subject = seq_len(2L * n_t),
    time = rep(t_obs, each = 2L),
    conc = as.numeric(rbind(c_mean - 1, c_mean + 1)),
    fu = rep(fu_val, each = 2L)
  )
  d_dose <- data.frame(time = c(0, 24), dose = 100)
  res <- suppressMessages(as.data.frame(pk.nca(PKNCAdata(
    PKNCAconc(d_sparse, conc ~ time | subject, frac_unbound = "fu", sparse = TRUE),
    PKNCAdose(d_dose, dose ~ time, route = "intravascular"),
    intervals = data.frame(
      start = 0, end = 24, auclast = TRUE, ctrough = TRUE, tlast = TRUE
    )
  ))))
  tot <- res[res$frac_unbound == "total concentration", ]
  unb <- res[res$frac_unbound == "unbound concentration", ]
  # Total keeps t = 24 (40 <= 45), so unbound keeps t = 24 (8 > 4.5):
  # linear auclast total = 150 + 75 + 360 + 120 = 705;
  # linear auclast unbound = 15 + 7.5 + 36 + 20 = 78.5.
  expect_equal(tot$PPORRES[tot$PPTESTCD == "auclast"], 705)
  expect_equal(tot$PPORRES[tot$PPTESTCD == "ctrough"], 40)
  expect_equal(tot$PPORRES[tot$PPTESTCD == "tlast"], 24)
  expect_equal(unb$PPORRES[unb$PPTESTCD == "auclast"], 78.5)
  expect_equal(unb$PPORRES[unb$PPTESTCD == "ctrough"], 8)
  expect_equal(unb$PPORRES[unb$PPTESTCD == "tlast"], 24)
})

test_that("sparse AUC and AUMC estimators stop on numeric conc.na when NAs exist", {
  local_pknca_options(.default = TRUE)
  cc_na <- c(0, 10, NA_real_, 5, 2, 1)
  tt <- c(0, 1, 1, 2, 2, 4)
  subj <- 1:6
  opts_num <- list(conc.na = 50)

  direct_calls <- list(
    sparse_auc = list(fn = pk.calc.sparse_auc, args = list(cc_na, tt, subj, options = opts_num)),
    sparse_auclast = list(fn = pk.calc.sparse_auclast, args = list(cc_na, tt, subj, options = opts_num)),
    auclast_sparse = list(fn = pk.calc.auclast_sparse, args = list(cc_na, tt, subj, options = opts_num)),
    aucall_sparse = list(fn = pk.calc.aucall_sparse, args = list(cc_na, tt, subj, options = opts_num)),
    aucinf_sparse = list(
      fn = pk.calc.aucinf.obs_sparse,
      args = list(
        cc_na, tt, subj,
        lambda.z = 0.5, lambda.z.time.first = 1,
        lambda.z.time.last = 4, lambda.z.n.points = 3,
        options = opts_num
      )
    ),
    sparse_aumc = list(fn = pk.calc.sparse_aumc, args = list(cc_na, tt, subj, options = opts_num)),
    sparse_aumclast = list(fn = pk.calc.sparse_aumclast, args = list(cc_na, tt, subj, options = opts_num)),
    aumclast_sparse = list(fn = pk.calc.aumclast_sparse, args = list(cc_na, tt, subj, options = opts_num)),
    aumcall_sparse = list(fn = pk.calc.aumcall_sparse, args = list(cc_na, tt, subj, options = opts_num)),
    aumcinf_sparse = list(
      fn = pk.calc.aumcinf.obs_sparse,
      args = list(
        cc_na, tt, subj,
        lambda.z = 0.5, lambda.z.time.first = 1,
        lambda.z.time.last = 4, lambda.z.n.points = 3,
        options = opts_num
      )
    ),
    aucivlast_sparse = list(fn = pk.calc.aucivlast_sparse, args = list(cc_na, tt, subj, options = opts_num)),
    aumcivlast_sparse = list(fn = pk.calc.aumcivlast_sparse, args = list(cc_na, tt, subj, options = opts_num))
  )
  for (nm in names(direct_calls)) {
    err <- expect_error(
      do.call(direct_calls[[nm]]$fn, direct_calls[[nm]]$args),
      class = "pknca_error_sparse_conc_na_numeric",
      info = nm
    )
    expect_s3_class(err, "pknca_error_conc_na_numeric")
  }

  # Global conc.na option also stops when NA is present
  PKNCA.options(conc.na = 50)
  expect_error(
    pk.calc.sparse_auc(cc_na, tt, subj),
    class = "pknca_error_sparse_conc_na_numeric"
  )
  PKNCA.options(default = TRUE)

  # Without NAs, numeric conc.na succeeds and matches "drop"
  cc_clean <- c(0, 10, 10, 5, 2, 1)
  expect_equal(
    pk.calc.sparse_auc(cc_clean, tt, subj, options = opts_num),
    pk.calc.sparse_auc(cc_clean, tt, subj, options = list(conc.na = "drop"))
  )

  # Through pk.nca(): names the failing group and interval
  d_sp <- data.frame(
    trt = c(rep("A", 6L), rep("B", 6L)),
    subject = 1:12,
    time = rep(tt, 2L),
    conc = c(cc_clean, cc_na)
  )
  o_sp <- PKNCAdata(
    PKNCAconc(d_sp, conc ~ time | trt + subject, sparse = TRUE),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE, auclast = TRUE),
    options = list(conc.na = 50)
  )
  err_nca <- expect_error(
    suppressMessages(pk.nca(o_sp)),
    class = "pknca_error_sparse_conc_na_numeric"
  )
  expect_s3_class(err_nca, "pknca_error_conc_na_numeric")
  expect_s3_class(err_nca, "pknca_error_interval_calculation")
  expect_match(
    conditionMessage(err_nca),
    "trt=B: Error with interval start=0, end=4:",
    fixed = TRUE
  )

  # Without any sparse AUC/AUMC requested, dense mean-profile cmax runs
  o_sp_cmax <- PKNCAdata(
    PKNCAconc(d_sp, conc ~ time | trt + subject, sparse = TRUE),
    intervals = data.frame(start = 0, end = 4, cmax = TRUE),
    options = list(conc.na = 50)
  )
  res_cmax <- as.data.frame(pk.nca(o_sp_cmax))
  expect_equal(res_cmax$PPORRES, c(10, 10))
})

sparse_iv_test_conc <- function(t, dur, k = 0.15, t0 = 0) {
  s <- t - t0
  ifelse(
    s <= 0,
    0,
    if (dur == 0) {
      10 * exp(-k * s)
    } else {
      ifelse(
        s <= dur,
        10 * (1 - exp(-k * s)) / (k * dur),
        10 * (1 - exp(-k * dur)) / (k * dur) * exp(-k * (s - dur))
      )
    }
  )
}

sparse_iv_test_run <- function(times, mean_conc, dose_times, dur,
                               start = 0, end = 24, route = "intravascular") {
  n_t <- length(times)
  d_sp <- data.frame(
    ID = seq_len(n_t * 2L),
    time = rep(times, each = 2L),
    conc = rep(mean_conc, each = 2L) * rep(c(0.95, 1.05), n_t)
  )
  d_dn <- data.frame(ID = 1L, time = times, conc = mean_conc)
  dd <- data.frame(time = dose_times, dose = 100, dur = dur)
  dd_dn <- data.frame(ID = 1L, time = dose_times, dose = 100, dur = dur)
  iv <- data.frame(
    start = start, end = end,
    aucivlast = TRUE, aucivall = TRUE, aucivinf.obs = TRUE,
    aumcivlast = TRUE, aumcivall = TRUE, aumcivinf.obs = TRUE
  )
  o_sp <- suppressWarnings(PKNCAdata(
    PKNCAconc(d_sp, conc ~ time, subject = "ID", sparse = TRUE),
    PKNCAdose(dd, dose ~ time, route = route, duration = "dur"),
    intervals = iv
  ))
  o_dn <- suppressWarnings(PKNCAdata(
    PKNCAconc(d_dn, conc ~ time | ID),
    PKNCAdose(dd_dn, dose ~ time | ID, route = route, duration = "dur"),
    intervals = iv,
    options = list(auc.method = "linear")
  ))
  r_sp <- as.data.frame(suppressMessages(suppressWarnings(pk.nca(o_sp))))
  r_dn <- as.data.frame(suppressMessages(suppressWarnings(pk.nca(o_dn))))
  list(
    sp = stats::setNames(r_sp$PPORRES, r_sp$PPTESTCD),
    sp_exc = stats::setNames(r_sp$exclude, r_sp$PPTESTCD),
    dn = stats::setNames(r_dn$PPORRES, r_dn$PPTESTCD)
  )
}

test_that("sparse IV AUC/AUMC estimators follow the unified bolus, infusion, and multi-dose rule", {
  t0 <- c(0, 0.5, 1, 2, 4, 8, 12, 24)
  tn <- t0[-1]
  t2 <- sort(c(t0, 24 + tn))
  check_pars <- c(
    "aucivlast", "aucivall", "aucivinf.obs",
    "aumcivlast", "aumcivall", "aumcivinf.obs"
  )

  # Infusion with and without t = 0 sample: matches dense linear AUC/AUMC on
  # the mean profile, with positive SE
  r_inf0 <- sparse_iv_test_run(t0, sparse_iv_test_conc(t0, 2), 0, 2)
  r_inf_no0 <- sparse_iv_test_run(tn, sparse_iv_test_conc(tn, 2), 0, 2)
  for (p in check_pars) {
    expect_equal(r_inf0$sp[[p]], r_inf0$dn[[p]], tolerance = 1e-10, info = p)
    expect_equal(r_inf_no0$sp[[p]], r_inf_no0$dn[[p]], tolerance = 1e-10, info = p)
    expect_equal(r_inf_no0$sp[[p]], r_inf0$sp[[p]], tolerance = 1e-10, info = p)
    expect_true(r_inf_no0$sp[[paste0(p, "_se")]] > 0, info = p)
  }

  # Two boluses with trough at t = 24 and loading bolus + infusion match dense linear
  r_2b <- sparse_iv_test_run(
    t2,
    sparse_iv_test_conc(t2, 0) + sparse_iv_test_conc(t2, 0, t0 = 24),
    c(0, 24), 0, end = 48
  )
  r_li <- sparse_iv_test_run(
    t2,
    sparse_iv_test_conc(t2, 0) + sparse_iv_test_conc(t2, 2, t0 = 24),
    c(0, 24), c(0, 2), end = 48
  )
  for (p in check_pars) {
    expect_equal(r_2b$sp[[p]], r_2b$dn[[p]], tolerance = 1e-10, info = paste("2b", p))
    expect_equal(r_li$sp[[p]], r_li$dn[[p]], tolerance = 1e-10, info = paste("li", p))
    expect_true(r_2b$sp[[paste0(p, "_se")]] > 0, info = paste("2b se", p))
    expect_true(r_li$sp[[paste0(p, "_se")]] > 0, info = paste("li se", p))
  }

  # Two boluses with a post-bolus sample at t = 24 (strictly above prior and
  # next samples): the post-bolus sample does not count as a pre-bolus sample,
  # so all six estimators extrapolate to 24 with lambda.z and match dense linear
  # on the mean profile with positive SE
  r_2b_pb <- sparse_iv_test_run(
    c(1, 2, 4, 8, 12, 24, 25, 28, 36),
    c(11, 8.5, 5.5, 3.1, 1.1, 21, 12.5, 6.25, 2.1),
    c(0, 24), c(0, 0), end = 48
  )
  for (p in check_pars) {
    expect_equal(r_2b_pb$sp[[p]], r_2b_pb$dn[[p]], tolerance = 1e-10, info = p)
    expect_true(r_2b_pb$sp[[paste0(p, "_se")]] > 0, info = p)
    expect_identical(unname(r_2b_pb$sp_exc[[p]]), NA_character_, info = p)
  }

  # Non-IV (extravascular) dose gives NA with the standard reason
  r_ev <- sparse_iv_test_run(
    t0, sparse_iv_test_conc(t0, 2), 0, 0, route = "extravascular"
  )
  for (p in check_pars) {
    expect_identical(unname(r_ev$sp[[p]]), NA_real_, info = p)
    expect_identical(
      unname(r_ev$sp_exc[[p]]),
      "The first dose in the interval is not an IV dose",
      info = p
    )
  }
})

sparse_iv_test_two_bolus_conc <- function(t) {
  10 * exp(-0.15 * t) + ifelse(t > 24, 10 * exp(-0.15 * (t - 24)), 0)
}

sparse_iv_test_run_full <- function(times, mu, dose_t, dur, start = 0, end = 48,
                                    route = "intravascular") {
  pars <- c(
    "aucivlast", "aucivall", "aucivinf.obs",
    "aumcivlast", "aumcivall", "aumcivinf.obs"
  )
  n <- 3L
  d_sp <- data.frame(
    id = seq_len(n * length(times)),
    t = rep(times, each = n),
    c = rep(mu, each = n) * rep(c(0.9, 1, 1.1), length(times))
  )
  dd_sp <- data.frame(t = dose_t, d = 100, route = route, dur = dur)
  iv <- data.frame(start = start, end = end)
  iv[pars] <- TRUE
  r_sp <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(
    suppressWarnings(PKNCAdata(
      PKNCAconc(d_sp, c ~ t | id, sparse = TRUE),
      PKNCAdose(dd_sp, d ~ t, route = "route", duration = "dur"),
      intervals = iv
    ))
  ))))
  d_dn <- data.frame(id = 1L, t = times, c = mu)
  dd_dn <- data.frame(id = 1L, t = dose_t, d = 100, route = route, dur = dur)
  r_dn <- as.data.frame(suppressWarnings(suppressMessages(pk.nca(
    suppressWarnings(PKNCAdata(
      PKNCAconc(d_dn, c ~ t | id),
      PKNCAdose(dd_dn, d ~ t | id, route = "route", duration = "dur"),
      intervals = iv,
      options = list(auc.method = "linear")
    ))
  ))))
  list(
    sp = stats::setNames(r_sp$PPORRES, r_sp$PPTESTCD),
    sp_exc = stats::setNames(r_sp$exclude, r_sp$PPTESTCD),
    dn = stats::setNames(r_dn$PPORRES, r_dn$PPTESTCD),
    dn_exc = stats::setNames(r_dn$exclude, r_dn$PPTESTCD)
  )
}

sparse_iv_num_se_eval <- function(means_vec, times, hl_idx, param,
                                  dose_t, dur, end, n = 3L, start = 0) {
  hl_t <- times[hl_idx] - start
  fit <- stats::lm(log(means_vec[hl_idx]) ~ hl_t)
  lz <- -unname(stats::coef(fit)[2L])
  mask_int <- times >= start & times <= end
  sp_c <- rep(means_vec[mask_int], each = n)
  sp_t <- rep(times[mask_int] - start, each = n)
  sp_s <- seq_along(sp_c)
  fn <- get(paste0("pk.calc.", param, "_sparse"))
  out <- fn(
    conc = sp_c, time = sp_t, subject = sp_s,
    lambda.z = lz, lambda.z.time.first = min(hl_t),
    lambda.z.time.last = max(hl_t), lambda.z.n.points = length(hl_t),
    start = start, end = end, time.dose = dose_t,
    route = rep("intravascular", length(dose_t)),
    duration.dose = rep(dur, length.out = length(dose_t)),
    conc.measured = rep(means_vec, each = n),
    time.measured = rep(times, each = n)
  )
  out[[1L]]
}

sparse_iv_numerical_se <- function(times, mu, hl_first, hl_last, param,
                                   dose_t, dur, end = 48, n = 3L, start = 0) {
  tol <- sqrt(.Machine$double.eps) * max(1, abs(times))
  hl_idx <- which(
    times >= hl_first + start - tol & times <= hl_last + start + tol & mu > 0
  )
  mask_int <- times >= start & times <= end
  var_i <- (mu^2) * stats::var(c(0.9, 1, 1.1)) / n
  eps <- 1e-6
  grad <- numeric(length(times))
  for (i in which(mask_int & var_i > 0)) {
    m_plus <- mu
    m_plus[i] <- m_plus[i] + eps
    m_minus <- mu
    m_minus[i] <- m_minus[i] - eps
    grad[i] <- (
      sparse_iv_num_se_eval(
        m_plus, times, hl_idx, param, dose_t, dur, end, n, start = start
      ) -
        sparse_iv_num_se_eval(
          m_minus, times, hl_idx, param, dose_t, dur, end, n, start = start
        )
    ) / (2 * eps)
  }
  sqrt(sum(grad^2 * var_i))
}

test_that("sparse IV estimators extrapolate pre-bolus gaps with lambda.z, verify SE by numerical derivative, and handle edge cases", {
  pars_no_inf <- c("aucivlast", "aucivall", "aumcivlast", "aumcivall")
  pars_inf <- c("aucivinf.obs", "aumcivinf.obs")
  pars_all <- c(pars_no_inf, pars_inf)
  a <- c(1, 2, 4, 8, 12)
  b <- c(25, 26, 28, 32, 36, 48)
  reason_24 <- paste0(
    "No concentration directly before the IV bolus dose at 24, ",
    "and no half-life to extrapolate to it"
  )

  # Samples to 24, 23.9, 23, and 12 h with boluses at 0 and 24 h:
  # all six estimators match dense linear on the mean profile, and SE matches
  # central finite-difference numerical derivative
  t24 <- c(a, 24, b)
  r24 <- sparse_iv_test_run_full(t24, sparse_iv_test_two_bolus_conc(t24), c(0, 24), 0)
  for (p in pars_all) {
    expect_equal(r24$sp[[p]], r24$dn[[p]], tolerance = 1e-10, info = p)
  }
  expect_equal(r24$sp[["aucivlast"]], 138.0502136297, tolerance = 1e-8)
  expect_equal(r24$sp[["aucivlast_se"]], 2.587710, tolerance = 1e-5)
  expect_equal(r24$sp[["aumcivlast"]], 2471.824758, tolerance = 1e-5)
  expect_equal(r24$sp[["aumcivlast_se"]], 55.274646, tolerance = 1e-4)
  expect_equal(r24$sp[["aucivinf.obs"]], 139.9215675134, tolerance = 1e-8)
  expect_equal(r24$sp[["aucivinf.obs_se"]], 2.589094, tolerance = 1e-5)

  gap_times <- list(
    at23.9 = c(a, 23.9, b),
    at23 = c(a, 23, b),
    at12 = c(a, b)
  )
  for (nm in names(gap_times)) {
    t_pre <- gap_times[[nm]]
    mu_pre <- sparse_iv_test_two_bolus_conc(t_pre)
    res <- sparse_iv_test_run_full(t_pre, mu_pre, c(0, 24), 0)
    for (p in pars_all) {
      expect_equal(res$sp[[p]], res$dn[[p]], tolerance = 1e-10, info = paste(nm, p))
      expect_identical(unname(res$sp_exc[[p]]), NA_character_, info = paste(nm, p))
      se_num <- sparse_iv_numerical_se(
        times = t_pre, mu = mu_pre,
        hl_first = res$sp[["lambda.z.time.first"]],
        hl_last = res$sp[["lambda.z.time.last"]],
        param = p, dose_t = c(0, 24), dur = 0, end = 48
      )
      expect_equal(
        res$sp[[paste0(p, "_se")]], se_num,
        tolerance = 1e-6, info = paste("num SE", nm, p)
      )
    }
  }
  r12 <- sparse_iv_test_run_full(
    c(a, b), sparse_iv_test_two_bolus_conc(c(a, b)), c(0, 24), 0
  )
  expect_equal(r12$sp[["aucivlast"]], 135.69120137, tolerance = 1e-6)
  expect_equal(r12$sp[["aucivlast_se"]], 2.556138, tolerance = 1e-5)
  expect_equal(r12$sp[["aumcivlast"]], 2463.306848, tolerance = 1e-5)
  expect_equal(r12$sp[["aumcivlast_se"]], 55.179501, tolerance = 1e-4)
  expect_equal(r12$sp[["aucivinf.obs"]], 137.5625552582, tolerance = 1e-8)
  expect_equal(r12$sp[["aucivinf.obs_se"]], 2.564074, tolerance = 1e-5)
  expect_equal(r12$sp[["aumcivinf.obs"]], 2565.60752732, tolerance = 1e-6)
  expect_equal(r12$sp[["aumcivinf.obs_se"]], 56.141966, tolerance = 1e-4)

  # Interval starting between two IV boluses (12 to 48 h, doses at 0 and 24 h):
  # calculates and matches dense linear for predose at 24, post-bolus at 24,
  # and no sample at 24, with SE matching the numerical derivative (including
  # AUMC extrapolation from relative time 0).
  mu_t24 <- sparse_iv_test_two_bolus_conc(t24)
  mu_t24_pb <-
    10 * exp(-0.15 * t24) + ifelse(t24 >= 24, 10 * exp(-0.15 * (t24 - 24)), 0)
  mu_gap <- sparse_iv_test_two_bolus_conc(c(a, b))
  from12_cases <- list(
    pre24 = list(t = t24, mu = mu_t24),
    post24 = list(t = t24, mu = mu_t24_pb),
    no24 = list(t = c(a, b), mu = mu_gap)
  )
  for (nm in names(from12_cases)) {
    tc <- from12_cases[[nm]]$t
    mc <- from12_cases[[nm]]$mu
    rc <- sparse_iv_test_run_full(tc, mc, c(0, 24), 0, start = 12, end = 48)
    for (p in pars_all) {
      expect_equal(rc$sp[[p]], rc$dn[[p]], tolerance = 1e-10, info = paste(nm, p))
      expect_identical(unname(rc$sp_exc[[p]]), NA_character_, info = paste(nm, p))
      se_num <- sparse_iv_numerical_se(
        times = tc, mu = mc,
        hl_first = rc$sp[["lambda.z.time.first"]],
        hl_last = rc$sp[["lambda.z.time.last"]],
        param = p, dose_t = c(0, 24), dur = 0, start = 12, end = 48
      )
      expect_equal(
        rc$sp[[paste0(p, "_se")]], se_num,
        tolerance = 1e-6, info = paste("num SE", nm, p)
      )
    }
  }

  # No dose inside [start, end) (dose at 0, interval 12 to 24): NA with
  # "No IV dose in the interval"
  r_no_iv <- sparse_iv_test_run_full(
    t24, mu_t24, 0, 0, start = 12, end = 24
  )
  for (p in pars_all) {
    expect_identical(unname(r_no_iv$sp[[p]]), NA_real_, info = p)
    expect_identical(
      unname(r_no_iv$sp_exc[[p]]),
      "No IV dose in the interval",
      info = p
    )
  }

  # Extravascular dose at 0 followed by IV bolus at 24 in [0, 48): NA with
  # "The first dose in the interval is not an IV dose"
  r_ev_first <- sparse_iv_test_run_full(
    t24, mu_t24, c(0, 24), c(0, 0), start = 0, end = 48,
    route = c("extravascular", "intravascular")
  )
  for (p in pars_all) {
    expect_identical(unname(r_ev_first$sp[[p]]), NA_real_, info = p)
    expect_identical(
      unname(r_ev_first$sp_exc[[p]]),
      "The first dose in the interval is not an IV dose",
      info = p
    )
  }

  # Single bolus at 2 h in [0, 24), with and without a 0 sample at 0 h:
  # AUC and SE match the bolus at 0 h over 22 h
  t_bref <- c(1, 2, 4, 8, 12, 22)
  c_bref <- 10 * exp(-0.15 * t_bref)
  r_bref <- sparse_iv_test_run_full(t_bref, c_bref, 0, 0, start = 0, end = 22)
  r_bno0 <- sparse_iv_test_run_full(t_bref + 2, c_bref, 2, 0, start = 0, end = 24)
  r_bw0 <- sparse_iv_test_run_full(
    c(0, t_bref + 2), c(0, c_bref), 2, 0, start = 0, end = 24
  )
  for (p in c("aucivlast", "aucivall", "aucivinf.obs")) {
    expect_equal(r_bno0$sp[[p]], r_bref$sp[[p]], tolerance = 1e-12, info = p)
    expect_equal(r_bw0$sp[[p]], r_bref$sp[[p]], tolerance = 1e-12, info = p)
    se_nm <- paste0(p, "_se")
    expect_equal(r_bno0$sp[[se_nm]], r_bref$sp[[se_nm]], tolerance = 1e-12, info = se_nm)
    expect_equal(r_bw0$sp[[se_nm]], r_bref$sp[[se_nm]], tolerance = 1e-12, info = se_nm)
  }

  # Single infusion starting at 3 h in [0, 24): matches dense linear and plain
  # sparse AUC/AUMC
  t_inf3 <- c(0, 3, 4, 5, 6, 8, 12, 24)
  c_inf3 <- sparse_iv_test_conc(t_inf3, 2, t0 = 3)
  r_inf3 <- sparse_iv_test_run_full(t_inf3, c_inf3, 3, 2, start = 0, end = 24)
  for (p in pars_all) {
    expect_equal(r_inf3$sp[[p]], r_inf3$dn[[p]], tolerance = 1e-10, info = p)
    expect_true(r_inf3$sp[[paste0(p, "_se")]] > 0, info = p)
  }

  # Infusion followed by bolus without sample at 24 h: matches dense linear and
  # numerical-derivative SE
  t_ib <- c(0, 1, 2, 3, 4, 8, 12, 25, 26, 28, 32, 36, 48)
  c_ib <- sparse_iv_test_conc(t_ib, 2) + sparse_iv_test_conc(t_ib, 0, t0 = 24)
  r_ib <- sparse_iv_test_run_full(t_ib, c_ib, c(0, 24), c(2, 0))
  for (p in pars_all) {
    expect_equal(r_ib$sp[[p]], r_ib$dn[[p]], tolerance = 1e-10, info = p)
    se_num <- sparse_iv_numerical_se(
      times = t_ib, mu = c_ib,
      hl_first = r_ib$sp[["lambda.z.time.first"]],
      hl_last = r_ib$sp[["lambda.z.time.last"]],
      param = p, dose_t = c(0, 24), dur = c(2, 0), end = 48
    )
    expect_equal(r_ib$sp[[paste0(p, "_se")]], se_num, tolerance = 1e-6, info = p)
  }
  expect_equal(r_ib$sp[["aucivlast"]], 135.61618698, tolerance = 1e-6)
  expect_equal(r_ib$sp[["aucivlast_se"]], 2.467752, tolerance = 1e-5)
  expect_equal(r_ib$sp[["aucivinf.obs_se"]], 2.477142, tolerance = 1e-5)

  # Bolus at 2 during 0-4 h infusion without sample at 2: matches dense linear
  # and numerical-derivative SE
  t_bd <- c(0, 0.5, 1, 2.25, 3, 4, 5, 6, 8, 12, 24)
  c_bd <- sparse_iv_test_conc(t_bd, 4) + sparse_iv_test_conc(t_bd, 0, t0 = 2)
  r_bd <- sparse_iv_test_run_full(t_bd, c_bd, c(0, 2), c(4, 0), end = 24)
  for (p in pars_all) {
    expect_equal(r_bd$sp[[p]], r_bd$dn[[p]], tolerance = 1e-10, info = p)
    se_num <- sparse_iv_numerical_se(
      times = t_bd, mu = c_bd,
      hl_first = r_bd$sp[["lambda.z.time.first"]],
      hl_last = r_bd$sp[["lambda.z.time.last"]],
      param = p, dose_t = c(0, 2), dur = c(4, 0), end = 24
    )
    expect_equal(r_bd$sp[[paste0(p, "_se")]], se_num, tolerance = 1e-6, info = p)
  }
  expect_equal(r_bd$sp[["aucivlast"]], 134.53000190, tolerance = 1e-6)
  expect_equal(r_bd$sp[["aucivlast_se"]], 3.072912, tolerance = 1e-5)

  # Gap before second bolus with no half-life (only 2 points after 24 h):
  # NA and exact exclusion reason matching dense
  t_nohl <- c(1, 2, 4, 8, 12, 25, 26)
  c_nohl <- sparse_iv_test_two_bolus_conc(t_nohl)
  r_nohl <- sparse_iv_test_run_full(t_nohl, c_nohl, c(0, 24), 0)
  expected_nohl_exc <- paste0(
    "Too few points for half-life calculation (min.hl.points=3 with only 1 points); ",
    reason_24
  )
  for (p in pars_all) {
    expect_identical(unname(r_nohl$sp[[p]]), NA_real_, info = p)
    expect_identical(unname(r_nohl$sp_exc[[p]]), expected_nohl_exc, info = p)
    expect_identical(unname(r_nohl$sp_exc[[p]]), unname(r_nohl$dn_exc[[p]]), info = p)
  }

  # BLQ at end of piece before second bolus: nothing missing, matches dense
  t_blq <- c(1, 2, 4, 12, 25, 26, 28, 32, 36, 48)
  c_blq <- c(8, 4, 2, 0, 10, 8, 5, 2.5, 1.2, 0.3)
  r_blq <- sparse_iv_test_run_full(t_blq, c_blq, c(0, 24), 0)
  for (p in pars_all) {
    expect_equal(r_blq$sp[[p]], r_blq$dn[[p]], tolerance = 1e-10, info = p)
  }
  expect_equal(r_blq$sp[["aucivlast"]], 96.65, tolerance = 1e-10)
  expect_equal(r_blq$sp[["aumcivlast"]], 1944, tolerance = 1e-10)

  # Half-life QC rules never exclude sparse aucivlast or its companions and
  # dependents, even when half-life extrapolated a pre-bolus gap (PPANMETH
  # records when half-life was used)
  d_sp_t24 <- data.frame(
    id = seq_len(3L * length(t24)),
    t = rep(t24, each = 3L),
    c = rep(sparse_iv_test_two_bolus_conc(t24), each = 3L) *
      rep(c(0.9, 1, 1.1), length(t24))
  )
  t_gap <- c(a, b)
  d_sp_gap <- data.frame(
    id = seq_len(3L * length(t_gap)),
    t = rep(t_gap, each = 3L),
    c = rep(sparse_iv_test_two_bolus_conc(t_gap), each = 3L) *
      rep(c(0.9, 1, 1.1), length(t_gap))
  )
  dd_sp2 <- data.frame(t = c(0, 24), d = 100, route = "intravascular", dur = 0)
  iv_ex <- data.frame(
    start = 0, end = 48,
    aucivlast = TRUE, aumcivlast = TRUE, cl.iv.last = TRUE,
    mrt.iv.last = TRUE, half.life = TRUE, span.ratio = TRUE
  )
  o_sp_t24 <- suppressWarnings(suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_t24, c ~ t | id, sparse = TRUE),
    PKNCAdose(dd_sp2, d ~ t, route = "route", duration = "dur"),
    intervals = iv_ex
  ))))
  o_sp_gap <- suppressWarnings(suppressMessages(pk.nca(PKNCAdata(
    PKNCAconc(d_sp_gap, c ~ t | id, sparse = TRUE),
    PKNCAdose(dd_sp2, d ~ t, route = "route", duration = "dur"),
    intervals = iv_ex
  ))))
  ex_sp_t24 <- as.data.frame(exclude(o_sp_t24, FUN = exclude_nca_span.ratio(100)))
  ex_sp_gap <- as.data.frame(exclude(o_sp_gap, FUN = exclude_nca_span.ratio(100)))
  sp_check <- c(
    "aucivlast", "aucivlast_se", "aucivlast_df",
    "aumcivlast", "aumcivlast_se", "aumcivlast_df",
    "cl.iv.last", "mrt.iv.last"
  )
  expect_true(all(is.na(ex_sp_t24$exclude[ex_sp_t24$PPTESTCD %in% sp_check])))
  expect_true(all(is.na(ex_sp_gap$exclude[ex_sp_gap$PPTESTCD %in% sp_check])))
  expect_equal(ex_sp_gap$exclude[ex_sp_gap$PPTESTCD == "half.life"], "span.ratio < 100")
  expect_false(any(grepl(
    "Extrapolation: half-life",
    ex_sp_t24$PPANMETH[ex_sp_t24$PPTESTCD %in% c("aucivlast", "aumcivlast")],
    fixed = TRUE
  )))
  expect_true(all(grepl(
    "Extrapolation: half-life",
    ex_sp_gap$PPANMETH[ex_sp_gap$PPTESTCD %in% c("aucivlast", "aumcivlast")],
    fixed = TRUE
  )))

  # Steady-state infusion without a sample at time 0 (doses at -24 and 0):
  # sparse and dense give the same NA and exact exclusion reason
  ti <- c(0.5, 1, 2, 3, 4, 8, 12, 24)
  r_ss <- sparse_iv_test_run_full(
    ti, 3 + sparse_iv_test_conc(ti, 2), c(-24, 0), 2, start = 0, end = 24
  )
  for (p in pars_all) {
    expect_identical(unname(r_ss$sp[[p]]), NA_real_, info = p)
    expect_identical(unname(r_ss$dn[[p]]), NA_real_, info = p)
    expect_identical(unname(r_ss$sp_exc[[p]]), unname(r_ss$dn_exc[[p]]), info = p)
  }

  # Replicated conc.measured in direct call: averaged cleanly without error
  mu_inf <- 3 + sparse_iv_test_conc(ti, 2)
  cm_rep <- c(2.7, 3.0, 3.3, rep(mu_inf, each = 3L) * rep(c(0.9, 1, 1.1), length(ti)))
  tm_rep <- c(-0.5, -0.5, -0.5, rep(ti, each = 3L))
  id_rep <- seq_along(cm_rep)
  res_rep_last <- pk.calc.aucivlast_sparse(
    conc = cm_rep, time = tm_rep, subject = id_rep,
    start = 0, end = 24, time.dose = c(-24, 0),
    route = c("intravascular", "intravascular"), duration.dose = c(2, 2),
    conc.measured = cm_rep, time.measured = tm_rep
  )
  res_mean_last <- pk.calc.aucivlast_sparse(
    conc = cm_rep, time = tm_rep, subject = id_rep,
    start = 0, end = 24, time.dose = c(-24, 0),
    route = c("intravascular", "intravascular"), duration.dose = c(2, 2),
    conc.measured = c(3, mu_inf), time.measured = c(-0.5, ti)
  )
  expect_equal(res_rep_last, res_mean_last)

  res_rep_inf <- pk.calc.aucivinf.obs_sparse(
    conc = cm_rep, time = tm_rep, subject = id_rep,
    lambda.z = 0.15, lambda.z.time.first = 8, lambda.z.time.last = 24,
    lambda.z.n.points = 3L,
    start = 0, end = 24, time.dose = c(-24, 0),
    route = c("intravascular", "intravascular"), duration.dose = c(2, 2),
    conc.measured = cm_rep, time.measured = tm_rep
  )
  res_mean_inf <- pk.calc.aucivinf.obs_sparse(
    conc = cm_rep, time = tm_rep, subject = id_rep,
    lambda.z = 0.15, lambda.z.time.first = 8, lambda.z.time.last = 24,
    lambda.z.n.points = 3L,
    start = 0, end = 24, time.dose = c(-24, 0),
    route = c("intravascular", "intravascular"), duration.dose = c(2, 2),
    conc.measured = c(3, mu_inf), time.measured = c(-0.5, ti)
  )
  expect_equal(res_rep_inf, res_mean_inf)
  # Pin exact point estimates: aucivlast starts from 0 at t = 0 while
  # aucivinf.obs extrapolates the start conc 3 * exp(-0.15 * 0.5) and adds the
  # tail at t = 24
  expect_equal(res_rep_last$aucivlast, 139.396132552, tolerance = 1e-8)
  expect_equal(res_rep_inf$aucivinf.obs, 162.216261268, tolerance = 1e-8)

  # No concentration between an earlier dose (infusion at 20) and a later IV
  # bolus (at 24): NA with the between-dose reason even when half-life exists
  t20 <- c(0, 0.5, 1, 2, 4, 8, 12, 24.5, 25, 26, 28, 36, 48)
  c20 <- sparse_iv_test_conc(t20, 0, t0 = 0) +
    sparse_iv_test_conc(t20, 2, t0 = 20) +
    sparse_iv_test_conc(t20, 0, t0 = 24)
  r_t20 <- sparse_iv_test_run_full(
    t20, c20, c(0, 20, 24), c(0, 2, 0), start = 0, end = 48
  )
  expected_t20_reason <-
    "No concentration between the dose at 20 and the IV bolus dose at 24"
  for (p in pars_all) {
    expect_identical(unname(r_t20$sp[[p]]), NA_real_, info = p)
    expect_identical(unname(r_t20$dn[[p]]), NA_real_, info = p)
    expect_identical(unname(r_t20$sp_exc[[p]]), expected_t20_reason, info = p)
    expect_identical(unname(r_t20$dn_exc[[p]]), expected_t20_reason, info = p)
  }

  # Non-positive lambda.z on a pre-bolus gap gives NA with the missing-hl reason
  t_gap2 <- c(0.5, 1, 2, 4, 8, 12, 24.5, 25, 26, 28, 36, 48)
  c_gap2 <- sparse_iv_test_conc(t_gap2, 0, t0 = 0) +
    sparse_iv_test_conc(t_gap2, 0, t0 = 24)
  r_lz0 <- pk.calc.aucivlast_sparse(
    conc = rep(c_gap2, each = 3L), time = rep(t_gap2, each = 3L),
    subject = seq_len(3L * length(t_gap2)),
    lambda.z = 0, start = 0, end = 48, time.dose = c(0, 24),
    route = c("intravascular", "intravascular"), duration.dose = c(0, 0)
  )
  expect_identical(r_lz0$aucivlast, NA_real_)
  expect_identical(
    attr(r_lz0, "exclude", exact = TRUE),
    "No concentration directly before the IV bolus dose at 24, and no half-life to extrapolate to it"
  )

  # Direct sparse IV calls reject start/end/route/duration.dose without time.dose
  expect_error(
    pk.calc.aucivlast_sparse(cm_rep, tm_rep, id_rep, start = 0),
    regexp = "`start` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_error(
    pk.calc.aumcivlast_sparse(cm_rep, tm_rep, id_rep, route = "intravascular"),
    regexp = "`route` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )
  expect_error(
    pk.calc.aucivinf.obs_sparse(
      cm_rep, tm_rep, id_rep,
      lambda.z = 0.15, lambda.z.time.first = 8, lambda.z.time.last = 24,
      lambda.z.n.points = 3L, duration.dose = 2
    ),
    regexp = "`duration\\.dose` cannot be supplied without `time\\.dose`",
    class = "pknca_error_auciv_missing_time_dose"
  )
})

test_that("sparse IV AUC matches dense and hand values for BLQ or positive predose before an interior bolus", {
  # 1. All-BLQ piece between an earlier IV infusion (t = 0) and a later IV
  #    bolus (t = 4): [0, 4] contributes 0 and [4, 12] integrates from C0 = 160.
  times_blq <- c(0, 1, 2, 5, 6, 8, 10)
  means_blq <- c(0, 0, 0, 80, 40, 10, 2.5)
  n_sp_blq <- 2L * length(times_blq)
  d_conc_blq_sp <- data.frame(
    Trt = "A",
    Subject = seq_len(n_sp_blq),
    time = rep(times_blq, each = 2L),
    conc = rep(means_blq, each = 2L)
  )
  d_dose_blq_sp <- data.frame(
    Trt = "A",
    Subject = rep(seq_len(n_sp_blq), each = 2L),
    time = rep(c(0, 4), times = n_sp_blq),
    dose = 100,
    route = "intravascular",
    dur = rep(c(1, 0), times = n_sp_blq)
  )
  ivl_iv <- data.frame(start = 0, end = 12, aucivlast = TRUE, aumcivlast = TRUE)
  res_blq_sp <- without_sparse_auc_method_note(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_blq_sp, conc ~ time | Trt + Subject, sparse = TRUE),
    PKNCAdose(
      d_dose_blq_sp, dose ~ time | Trt + Subject,
      route = "route", duration = "dur"
    ),
    intervals = ivl_iv,
    options = list(auc.method = "linear")
  )))
  df_blq_sp <- as.data.frame(res_blq_sp)
  vals_blq_sp <- stats::setNames(df_blq_sp$PPORRES, df_blq_sp$PPTESTCD)
  expect_equal(unname(vals_blq_sp[["aucivlast"]]), 242.5, tolerance = 1e-12)
  expect_equal(unname(vals_blq_sp[["aumcivlast"]]), 1265, tolerance = 1e-12)

  # 2. Positive predose concentrations before the first dose (interior IV bolus
  #    at t = 4, no earlier dose, no pre-bolus sample at t = 4): appends (4, 0)
  #    to [0, 4] (AUC = 8, AUMC = 8) and adds [4, 12] from C0 = 160.
  #    Pairs (mean - 1, mean + 1) give s^2 / r = 1 at every time point, so
  #    Var(AUC) = 1^2 + 2^2 + 3^2 + (-0.5)^2 + 2^2 + 1^2 = 19.25 and
  #    Var(AUMC) = 0^2 + 4^2 + 13^2 + 1^2 + 16^2 + 10^2 = 542.
  times_pre <- c(0, 2, 5, 6, 8, 10)
  means_pre <- c(4, 2, 80, 40, 10, 2.5)
  n_sp_pre <- 2L * length(times_pre)
  d_conc_pre_sp <- data.frame(
    Trt = "A",
    Subject = seq_len(n_sp_pre),
    time = rep(times_pre, each = 2L),
    conc = as.numeric(rbind(means_pre - 1, means_pre + 1))
  )
  d_dose_pre_sp <- data.frame(
    Trt = "A",
    Subject = seq_len(n_sp_pre),
    time = 4,
    dose = 100,
    route = "intravascular",
    dur = 0
  )
  res_pre_sp <- without_sparse_auc_method_note(pk.nca(PKNCAdata(
    PKNCAconc(d_conc_pre_sp, conc ~ time | Trt + Subject, sparse = TRUE),
    PKNCAdose(
      d_dose_pre_sp, dose ~ time | Trt + Subject,
      route = "route", duration = "dur"
    ),
    intervals = ivl_iv,
    options = list(auc.method = "linear")
  )))
  df_pre_sp <- as.data.frame(res_pre_sp)
  vals_pre_sp <- stats::setNames(df_pre_sp$PPORRES, df_pre_sp$PPTESTCD)

  res_pre_dn <- pk.nca(PKNCAdata(
    PKNCAconc(
      data.frame(Trt = "A", time = times_pre, conc = means_pre),
      conc ~ time | Trt
    ),
    PKNCAdose(
      data.frame(
        Trt = "A", time = 4, dose = 100,
        route = "intravascular", dur = 0
      ),
      dose ~ time | Trt,
      route = "route", duration = "dur"
    ),
    intervals = ivl_iv,
    options = list(auc.method = "linear")
  ))
  df_pre_dn <- as.data.frame(res_pre_dn)
  vals_pre_dn <- stats::setNames(df_pre_dn$PPORRES, df_pre_dn$PPTESTCD)

  expect_equal(unname(vals_pre_sp[["aucivlast"]]), 250.5, tolerance = 1e-12)
  expect_equal(
    unname(vals_pre_sp[["aucivlast_se"]]),
    sqrt(19.25),
    tolerance = 1e-12
  )
  expect_equal(unname(vals_pre_sp[["aumcivlast"]]), 1273, tolerance = 1e-12)
  expect_equal(
    unname(vals_pre_sp[["aumcivlast_se"]]),
    sqrt(542),
    tolerance = 1e-12
  )
  expect_equal(
    unname(vals_pre_sp[["aucivlast"]]),
    unname(vals_pre_dn[["aucivlast"]]),
    tolerance = 1e-12
  )
  expect_equal(
    unname(vals_pre_sp[["aumcivlast"]]),
    unname(vals_pre_dn[["aumcivlast"]]),
    tolerance = 1e-12
  )
})

test_that("sparse IV AUC returns NA when no sample follows the first or a later IV bolus", {
  ivl <- data.frame(start = 0, end = 12, aucivlast = TRUE)
  expected_reason <- "No concentration after the IV bolus dose in the interval"

  # 1. Boluses at t = 0 and t = 4 with samples only after t = 4
  #    (plain auclast warns on the missing t = 0 sample)
  t_after <- c(5, 6, 8, 10)
  c_after <- c(80, 40, 10, 2.5)
  n_after <- 2L * length(t_after)
  res_gap1_sp <- suppressWarnings(
    without_sparse_auc_method_note(pk.nca(PKNCAdata(
      PKNCAconc(
        data.frame(
          Trt = "A", Subject = seq_len(n_after),
          time = rep(t_after, each = 2L), conc = rep(c_after, each = 2L)
        ),
        conc ~ time | Trt + Subject,
        sparse = TRUE
      ),
      PKNCAdose(
        data.frame(
          Trt = "A", Subject = rep(seq_len(n_after), each = 2L),
          time = rep(c(0, 4), times = n_after), dose = 100,
          route = "intravascular", dur = 0
        ),
        dose ~ time | Trt + Subject,
        route = "route", duration = "dur"
      ),
      intervals = ivl,
      options = list(auc.method = "linear")
    ))),
    classes = "pknca_warning_auc_before_first"
  )
  res_gap1_dn <- suppressWarnings(
    pk.nca(PKNCAdata(
      PKNCAconc(
        data.frame(Trt = "A", time = t_after, conc = c_after),
        conc ~ time | Trt
      ),
      PKNCAdose(
        data.frame(
          Trt = "A", time = c(0, 4), dose = 100,
          route = "intravascular", dur = 0
        ),
        dose ~ time | Trt,
        route = "route", duration = "dur"
      ),
      intervals = ivl,
      options = list(auc.method = "linear")
    )),
    classes = "pknca_warning_auc_before_first"
  )
  df_gap1_sp <- as.data.frame(res_gap1_sp)
  df_gap1_dn <- as.data.frame(res_gap1_dn)
  row_gap1_sp <- df_gap1_sp[df_gap1_sp$PPTESTCD == "aucivlast", ]
  row_gap1_dn <- df_gap1_dn[df_gap1_dn$PPTESTCD == "aucivlast", ]
  expect_identical(row_gap1_sp$PPORRES, NA_real_)
  expect_identical(row_gap1_dn$PPORRES, NA_real_)
  expect_identical(row_gap1_sp$exclude, expected_reason)
  expect_identical(row_gap1_dn$exclude, expected_reason)

  # 2. Boluses at t = 0 and t = 8 with samples only up to t = 8 (none after 8;
  #    plain auclast warns on missing t = 0 and lambda.z has no points after 8)
  t_before <- c(1, 2, 4, 8)
  c_before <- c(100, 50, 25, 10)
  n_before <- 2L * length(t_before)
  gap2_warns <- c(
    "pknca_warning_auc_before_first",
    "pknca_warning_halflife_too_few_points"
  )
  res_gap2_sp <- suppressWarnings(
    without_sparse_auc_method_note(pk.nca(PKNCAdata(
      PKNCAconc(
        data.frame(
          Trt = "A", Subject = seq_len(n_before),
          time = rep(t_before, each = 2L), conc = rep(c_before, each = 2L)
        ),
        conc ~ time | Trt + Subject,
        sparse = TRUE
      ),
      PKNCAdose(
        data.frame(
          Trt = "A", Subject = rep(seq_len(n_before), each = 2L),
          time = rep(c(0, 8), times = n_before), dose = 100,
          route = "intravascular", dur = 0
        ),
        dose ~ time | Trt + Subject,
        route = "route", duration = "dur"
      ),
      intervals = ivl,
      options = list(auc.method = "linear")
    ))),
    classes = gap2_warns
  )
  res_gap2_dn <- suppressWarnings(
    pk.nca(PKNCAdata(
      PKNCAconc(
        data.frame(Trt = "A", time = t_before, conc = c_before),
        conc ~ time | Trt
      ),
      PKNCAdose(
        data.frame(
          Trt = "A", time = c(0, 8), dose = 100,
          route = "intravascular", dur = 0
        ),
        dose ~ time | Trt,
        route = "route", duration = "dur"
      ),
      intervals = ivl,
      options = list(auc.method = "linear")
    )),
    classes = gap2_warns
  )
  df_gap2_sp <- as.data.frame(res_gap2_sp)
  df_gap2_dn <- as.data.frame(res_gap2_dn)
  row_gap2_sp <- df_gap2_sp[df_gap2_sp$PPTESTCD == "aucivlast", ]
  row_gap2_dn <- df_gap2_dn[df_gap2_dn$PPTESTCD == "aucivlast", ]
  expect_identical(row_gap2_sp$PPORRES, NA_real_)
  expect_identical(row_gap2_dn$PPORRES, NA_real_)
  expect_identical(row_gap2_sp$exclude, expected_reason)
  expect_identical(row_gap2_dn$exclude, expected_reason)
})
