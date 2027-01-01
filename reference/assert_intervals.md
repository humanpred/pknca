# Assert Intervals

Verifies that an interval definition is valid for a PKNCAdata object.
Valid means that intervals are a data.frame (or data.frame-like object)
with `start` and `end` columns (missing either raises
`pknca_error_interval_missing_cols`), and that the column names are the
groupings of the PKNCAconc part of the PKNCAdata object, one of the NCA
parameters allowed (i.e. `names(get.interval.cols())`), or a column
named by the `keep_interval_cols` option (from `data$options` or
[`PKNCA.options()`](https://humanpred.github.io/pknca/reference/PKNCA.options.md)).
The column that the `impute` setting of the PKNCAdata object names (see
[`get_impute_method()`](https://humanpred.github.io/pknca/reference/get_impute_method.md))
is also allowed, and it must be a character column, or a
`pknca_error_interval_impute_not_character` error is raised. An
`interval_id` identifies one interval: rows that share it may differ
only in the parameters they request (and `impute`), not in `start`,
`end`, or the groups, or a `pknca_error_secondary_id_conflict` error is
raised. The `<parameter>_ref_vary` columns (see
[`interval_add_secondary()`](https://humanpred.github.io/pknca/reference/interval_add_secondary.md))
must name group columns of the concentration data other than the
subject, or a `pknca_error_secondary_ref_vary_invalid` error is raised.
Interval AUC and AUMC parameters (`aucint.*`, `aumcint.*`, `aucivint.*`,
`aumcivint.*`) and any parameter derived from them cannot be requested
on a row whose `end` is `Inf`: requesting one raises
`pknca_error_aucint_infinite_end` naming the non-interval parameter to
use instead (or asking for a finite interval end when none exists). It
will return the intervals argument unchanged, or it will raise an error.

## Usage

``` r
assert_intervals(intervals, data)
```

## Arguments

- intervals:

  Proposed intervals

- data:

  PKNCAdata object

## Value

The intervals argument unchanged, or it will raise an error.
