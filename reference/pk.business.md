# Run any function with a maximum missing fraction of X and 0s possibly counting as missing.

When `max.missing` is `NULL` (the default), the maximum fraction missing
is resolved at call time from the returned function's `options` argument
or `PKNCA.options("max.missing")` via
[`PKNCA.choose.option()`](https://humanpred.github.io/pknca/reference/PKNCA.choose.option.md).
Note that all missing values are removed prior to calling the function.

## Usage

``` r
pk.business(FUN, zero.missing = FALSE, max.missing = NULL)
```

## Arguments

- FUN:

  function to run. The function is called as `FUN(x, ...)` with missing
  values removed.

- zero.missing:

  Are zeros counted as missing? If `TRUE` then include them in the
  missing count.

- max.missing:

  The maximum fraction of the data allowed to be missing (a number
  `>= 0` and `< 1`), or `NULL` (the default) to resolve it from
  `options` or `PKNCA.options("max.missing")`.

## Value

A function `function(x, ..., options = list())` that checks missingness
(and zeros when `zero.missing = TRUE`), removes them before calling
`FUN(x, ...)`, and returns `NA_real_` if `max.missing` is exceeded or
`x` is empty.

## Examples

``` r
my_mean <- pk.business(FUN=mean)
mean(c(1:3, NA))
#> [1] NA
# Less than half missing results in the summary statistic of the available
# values.
my_mean(c(1:3, NA))
#> [1] 2
#> attr(,"n")
#> [1] 3
# More than half missing results in a missing value
my_mean(c(1:3, rep(NA, 4)))
#> [1] NA
```
