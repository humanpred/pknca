test_that("geomean", {
  # Test normal, nonzero scalars
  expect_equal(geomean(5), 5)
  expect_equal(geomean(c(5, 5)), 5)
  expect_equal(geomean(c(10, 1000)), 100)
  # Test zeros
  expect_equal(geomean(0), 0)
  expect_equal(geomean(c(0, 1)), 0)
  # Test negative numbers
  expect_equal(geomean(c(-1, 2)), -geomean(c(1, 2)))
  # Test NAs
  expect_equal(geomean(NA), NA_real_)
  expect_equal(geomean(c(NA, 0)), NA_real_)
  expect_equal(geomean(c(NA, 5), na.rm=TRUE), 5)
  expect_equal(geomean(c(NA, NA), na.rm=TRUE), NaN)
})

test_that("empty inputs give NA_real_", {
  expect_equal(business.geomean(c()), NA_real_)
})

test_that("geosd", {
  expect_equal(geosd(c(1, 2)), exp(sd(log(c(1, 2)))))
  expect_equal(geosd(c(NA, 1, 2)), NA_real_)
})

test_that("geocv", {
  expect_equal(geocv(c(1, 2)),
               sqrt(exp(sd(log(c(1, 2)))^2)-1)*100)
  expect_equal(geocv(c(NA, 1, 2)), NA_real_)
})

test_that("business.mean", {
  PKNCA.options(default=TRUE)
  PKNCA.options(max.missing=0.5)
  # Test a normal mean of a scalar and vector
  expect_equal(business.mean(1), structure(1, n = 1))
  expect_equal(business.mean(c(1, 2)), structure(1.5, n = 2))
  # Ensure that at the max.missing fraction a value is reported and
  # above that, NA is returned.
  expect_equal(business.mean(c(NA, NA, 1, 2)), structure(1.5, n = 2))
  expect_equal(business.mean(c(NA, NA, NA, 2)), NA_real_)
  # Ensure that it uses the current value of max.missing
  PKNCA.options(max.missing=0.3)
  expect_equal(business.mean(c(NA, 1, 2, 3)), structure(2, n = 3))
  expect_equal(business.mean(c(NA, NA, 1, 2)), NA_real_)
})

test_that("pk.business", {
  PKNCA.options(default=TRUE)
  PKNCA.options(max.missing=0.5)
  b.mean <- pk.business(mean)
  expect_equal(b.mean(c(1, 2)), structure(1.5, n = 2))
  # Right at the border, it still reports
  expect_equal(b.mean(c(1, NA)), structure(1, n = 1))
  # When too much data is missing, NA is returned
  expect_equal(b.mean(c(1, NA, NA)), NA_real_)
  # It respects zero.missing
  b.mean.2 <- pk.business(mean, zero.missing=TRUE)
  expect_equal(b.mean(c(0, 1)), structure(0.5, n = 2))
  expect_equal(b.mean.2(c(0, 1)), structure(1, n = 1))
})

test_that("summary_spread_one_se gives the one standard error and refuses more", {
  expect_equal(summary_spread_one_se(3), 3)
  expect_equal(summary_spread_one_se(NA_real_), NA_real_)
  expect_error(
    summary_spread_one_se(c(3, 4)),
    regexp = "Cannot summarize 2 standard errors in one summary row",
    class = "pknca_error_summary_multiple_spread"
  )
})

test_that("pk.business() honors max.missing argument, options, and global option", {
  old_max_missing <- PKNCA.options("max.missing")
  withr::defer(PKNCA.options(max.missing = old_max_missing))
  PKNCA.options(max.missing = 0.5)

  # Explicit max.missing = 0.2 rejects 25% and 30% missing, accepts 20%
  f_low <- pk.business(mean, max.missing = 0.2)
  expect_identical(f_low(c(1, 2, 3, NA)), NA_real_)
  expect_identical(f_low(c(1:7, NA, NA, NA)), NA_real_)
  expect_equal(f_low(c(1, 2, 3, 4, NA)), structure(2.5, n = 4))
  # Factory argument wins over call-time options
  expect_identical(
    f_low(c(1, 2, 3, NA), options = list(max.missing = 0.5)),
    NA_real_
  )

  # Explicit max.missing = 0.8 warns once at creation and allows 60% missing
  expect_warning(
    f_high <- pk.business(mean, max.missing = 0.8),
    regexp = "max.missing is usually <= 0.5",
    class = "pknca_warning_max_missing_large"
  )
  expect_no_warning(
    res_high <- f_high(c(1, 2, NA, NA, NA))
  )
  expect_equal(res_high, structure(1.5, n = 2))

  # Omitted or NULL max.missing resolves options first, then global option
  f_default <- pk.business(mean)
  expect_equal(f_default(c(1, 2, 3, NA)), structure(2, n = 3))
  expect_identical(
    f_default(c(1, 2, 3, NA), options = list(max.missing = 0.2)),
    NA_real_
  )
  expect_identical(
    business.mean(c(1, 2, 3, NA), options = list(max.missing = 0.2)),
    NA_real_
  )
  PKNCA.options(max.missing = 0.2)
  expect_identical(f_default(c(1, 2, 3, NA)), NA_real_)
  expect_equal(
    f_default(c(1, 2, 3, NA), options = list(max.missing = 0.4)),
    structure(2, n = 3)
  )
})

test_that("pk.business() validates max.missing and handles degenerate inputs", {
  expect_error(
    pk.business(mean, max.missing = -0.1),
    class = "pknca_error_max.missing_out_of_bounds"
  )
  expect_error(
    pk.business(mean, max.missing = 1),
    class = "pknca_error_max.missing_out_of_bounds"
  )
  expect_error(
    pk.business(mean, max.missing = "0.2"),
    class = "pknca_error_invalid_option_max_missing"
  )
  expect_error(
    pk.business(mean, max.missing = NA),
    class = "pknca_error_invalid_option_max_missing"
  )

  f_zero <- pk.business(mean, max.missing = 0)
  expect_identical(f_zero(numeric(0)), NA_real_)
  expect_identical(f_zero(NA_real_), NA_real_)
  expect_equal(f_zero(5), structure(5, n = 1))
  expect_identical(f_zero(c(5, NA)), NA_real_)

  f_zero_missing <- pk.business(mean, zero.missing = TRUE, max.missing = 0.2)
  expect_identical(f_zero_missing(c(0, 1, 2, 3)), NA_real_)
  expect_equal(
    business.cv(c(1, 2, 3)),
    structure(100 * stats::sd(c(1, 2, 3)) / mean(c(1, 2, 3)), n = 3)
  )
})

test_that("business_cv_fun() computes arithmetic percent CV", {
  expect_equal(business_cv_fun(c(1, 2, 3)), 50)
  expect_equal(business_cv_fun(c(1, 2, 3, NA), na.rm = TRUE), 50)
  expect_identical(business_cv_fun(5), NA_real_)
  expect_identical(business_cv_fun(numeric(0)), NA_real_)
})
