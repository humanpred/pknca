# Apply `FUN` to non-missing elements of `x`, returning `NA_real_` when `x` is
# empty or the missing fraction exceeds `max.missing` (resolved from `options`
# or `PKNCA.options("max.missing")` when `max.missing` is `NULL`).
pk_business_apply <- function(x,
                              FUN,
                              zero.missing,
                              max.missing,
                              options,
                              ...) {
  current_max_missing <-
    if (is.null(max.missing)) {
      PKNCA.choose.option(
        name = "max.missing",
        value = NULL,
        options = options
      )
    } else {
      max.missing
    }
  mask.missing <- is.na(x) | (zero.missing & (x %in% 0))
  if (length(x) == 0L) {
    return(NA_real_)
  }
  if (sum(mask.missing) / length(x) > current_max_missing) {
    return(NA_real_)
  }
  ret <- FUN(x[!mask.missing], ...)
  attr(ret, "n") <- sum(!mask.missing)
  ret
}

#' Run any function with a maximum missing fraction of X and 0s possibly
#' counting as missing.
#'
#' When `max.missing` is `NULL` (the default), the maximum fraction missing is
#' resolved at call time from the returned function's `options` argument or
#' `PKNCA.options("max.missing")` via [PKNCA.choose.option()].  Note that all
#' missing values are removed prior to calling the function.
#'
#' @param FUN function to run.  The function is called as `FUN(x, ...)` with
#'   missing values removed.
#' @param zero.missing Are zeros counted as missing?  If `TRUE` then include
#'   them in the missing count.
#' @param max.missing The maximum fraction of the data allowed to be missing (a
#'   number `>= 0` and `< 1`), or `NULL` (the default) to resolve it from
#'   `options` or `PKNCA.options("max.missing")`.
#' @returns A function `function(x, ..., options = list())` that checks
#'   missingness (and zeros when `zero.missing = TRUE`), removes them before
#'   calling `FUN(x, ...)`, and returns `NA_real_` if `max.missing` is exceeded
#'   or `x` is empty.
#' @examples
#' my_mean <- pk.business(FUN=mean)
#' mean(c(1:3, NA))
#' # Less than half missing results in the summary statistic of the available
#' # values.
#' my_mean(c(1:3, NA))
#' # More than half missing results in a missing value
#' my_mean(c(1:3, rep(NA, 4)))
#' @export
pk.business <- function(FUN,
                        zero.missing = FALSE,
                        max.missing = NULL) {
  checkmate::assert_function(FUN)
  checkmate::assert_flag(zero.missing)
  if (!is.null(max.missing)) {
    max.missing <- PKNCA.options(
      name = "max.missing",
      value = max.missing,
      check = TRUE
    )
  }
  function(x, ..., options = list()) {
    pk_business_apply(
      x = x,
      FUN = FUN,
      zero.missing = zero.missing,
      max.missing = max.missing,
      options = options,
      ...
    )
  }
}

#' Compute the geometric mean, sd, and CV
#'
#' @param x A vector to compute the geometric mean of
#' @param na.rm Should missing values be removed?
#' @return The scalar value of the geometric mean, geometric standard deviation,
#'   or geometric coefficient of variation.
#' @references Kirkwood T. B.L. Geometric means and measures of dispersion.
#'   Biometrics 1979; 35: 908-909
#' @examples
#' geomean(1:3)
#' @export
geomean <- function(x, na.rm=FALSE) {
  if (na.rm)
    x <- stats::na.omit(x)
  if (anyNA(x)) {
    NA_real_
  } else if (any(x == 0)) {
    0
  } else if (any(x < 0)) {
    # Protect from overflows by using the logarithm
    prod(sign(x))*exp(sum(log(abs(x)))/length(x))
  } else {
    exp(sum(log(x))/length(x))
  }
}

#' @describeIn geomean
#' Compute the geometric standard deviation, `exp(sd(log(x)))`.
#' @examples
#' geosd(1:3)
#' @export
geosd <- function(x, na.rm=FALSE) {
  exp(stats::sd(log(x), na.rm=na.rm))
}

#' @describeIn geomean
#' Compute the geometric coefficient of variation,
#' `sqrt(exp(sd(log(x))^2)-1)*100`.
#' @examples
#' geocv(1:3)
#' @export
geocv <- function(x, na.rm=FALSE) {
  sqrt(exp(stats::sd(log(x), na.rm=na.rm)^2)-1)*100
}

# Arithmetic coefficient of variation (percent) for business.cv()
business_cv_fun <- function(x, ...) {
  100 * stats::sd(x, ...) / mean(x, ...)
}

#' Generate functions to do the named function (e.g. mean) applying
#' the business rules.
#'
#' @inheritParams PKNCA.choose.option
#' @param x vector to be passed to the various functions
#' @param ... Additional arguments to be passed to the underlying function.
#' @return The value of the various functions or NA if too many values are
#'   missing
#' @seealso [pk.business()]
#' @export
business.mean <- pk.business(mean)

#' @describeIn business.mean
#' Compute the standard deviation with business rules.
#' @export
business.sd <- pk.business(stats::sd)

#' @describeIn business.mean
#' Compute the coefficient of variation with business rules.
#' @export
business.cv <- pk.business(business_cv_fun)

#' @describeIn business.mean
#' Compute the geometric mean with business rules.
#' @export
business.geomean <- pk.business(geomean, zero.missing = TRUE)

#' @describeIn business.mean
#' Compute the geometric coefficient of variation with business rules.
#' @export
business.geocv <- pk.business(geocv, zero.missing = TRUE)

#' @describeIn business.mean
#' Compute the minimum with business rules.
#' @export
business.min <- pk.business(min)

#' @describeIn business.mean
#' Compute the maximum with business rules.
#' @export
business.max <- pk.business(max)

#' @describeIn business.mean
#' Compute the median with business rules.
#' @export
business.median <- pk.business(stats::median)

#' @describeIn business.mean
#' Compute the range with business rules.
#' @export
business.range <- pk.business(range)

# The summary spread of a sparse estimate:  its standard error.  A standard
# error describes one estimate, so a summary row combining several estimates
# has no valid spread.
summary_spread_one_se <- function(x, ...) {
  if (length(x) > 1) {
    rlang::abort(
      sprintf(
        paste(
          "Cannot summarize %d standard errors in one summary row:  each describes",
          "one estimate.  Check whether drop_group removed a grouping column or",
          "whether intervals with the same start and end need a column in the",
          "keep_interval_cols option to tell them apart."
        ),
        length(x)
      ),
      class = "pknca_error_summary_multiple_spread"
    )
  }
  x
}
