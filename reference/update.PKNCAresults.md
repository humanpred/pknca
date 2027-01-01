# Update existing PKNCAresults with new data

The only thing that can change in the update is the concentration or
dose data. All other items (column definitions, etc) must remain the
same. Options not set in `data` are filled from the current
[`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)
before comparing with the options used to compute `object`.

## Usage

``` r
# S3 method for class 'PKNCAresults'
update(object, data, ...)
```

## Arguments

- object:

  The PKNCAresults data

- data:

  The new PKNCAdata object

- ...:

  Ignored

## Value

The PKNCAresults with updated new data

## Details

If more than the allowed settings change, then a full recalculation will
occur. A full recalculation also occurs when the intervals request a
secondary parameter (see
[`vignette("v09-secondary-parameters")`](https://humanpred.github.io/pknca/articles/v09-secondary-parameters.md)),
because it reads results from another group: a change to either group
changes it.

This function is typically used with Shiny apps which may repeat
analyses with small changes (e.g. point exclusion).

The rows that
[`normalize()`](https://humanpred.github.io/pknca/reference/normalize.md)
added are not recalculated:
[`update()`](https://rdrr.io/r/stats/update.html) drops them with a
warning (class `pknca_warning_update_normalized_dropped`); call
[`normalize()`](https://humanpred.github.io/pknca/reference/normalize.md)
or
[`normalize_by_col()`](https://humanpred.github.io/pknca/reference/normalize_by_col.md)
again on the updated results.
