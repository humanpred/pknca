# Get all columns that depend on a parameter

Get all columns that depend on a parameter

## Usage

``` r
get.parameter.deps(x, recursive = FALSE)
```

## Arguments

- x:

  The parameter name (as a character string)

- recursive:

  Search backward to the inputs `x` is calculated from, rather than
  forward to the parameters calculated from `x`. See the details.

## Value

With `recursive = FALSE` (default), a character vector of parameter
names that depend on the parameter `x`; empty if none do. With
`recursive = TRUE`, the sorted, unique set of the inputs `x` is
calculated from, following each dependency through the intermediate
parameters to the end; empty if `x` has none (such as `"start"`). The
result never contains the name of a parameter.

## Details

The two directions answer different questions. The default answers "what
becomes invalid if `x` changes?". `recursive = TRUE` answers "what does
`x` need?". Its result is the leaf inputs only, not the intermediate
parameters on the way to them (`cl.inf.obs` gives `"dose"` and the
inputs of the half-life, not `"half.life"` or `"aucinf.obs"`). The
leaves are the data the calculation reads (`"conc"`, `"time"`, `"dose"`,
`"time.dose"`, `"duration.dose"`, and so on) and the other arguments of
the calculation functions, such as `"options"`, `"check"`, and
`"manually.selected.points"`.

For a parameter registered with route-specific inputs (the `by_route`
argument of
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md)),
both directions take the union over every route: with
`recursive = FALSE`, a parameter that depends on `x` for any route is
included, and with `recursive = TRUE`, every input used on any route is
included.

Both directions follow `depends`, which links parameters calculated in
the same interval. A secondary parameter that reads `x` from another
interval through
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)
(such as `clr.inf.obs` reading the plasma `aucinf.obs`) is not listed;
[`exclude()`](https://humanpred.github.io/pknca/reference/exclude.md)
carries an exclusion of `x` to it through the link recorded when the
results were calculated.

## See also

Other Interval specifications:
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md),
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md),
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md),
[`get.interval.cols()`](https://humanpred.github.io/pknca/reference/get.interval.cols.md),
[`interval_add_impute()`](https://humanpred.github.io/pknca/reference/interval_add_impute.md),
[`interval_add_param()`](https://humanpred.github.io/pknca/reference/interval_add_param.md),
[`interval_add_secondary()`](https://humanpred.github.io/pknca/reference/interval_add_secondary.md),
[`pknca_cdisc_codes()`](https://humanpred.github.io/pknca/reference/pknca_cdisc_codes.md),
[`pknca_check_parameter_classification()`](https://humanpred.github.io/pknca/reference/pknca_check_parameter_classification.md),
[`pknca_concepts()`](https://humanpred.github.io/pknca/reference/pknca_concepts.md),
[`pknca_interval_table()`](https://humanpred.github.io/pknca/reference/pknca_interval_table.md),
[`pknca_match_route()`](https://humanpred.github.io/pknca/reference/pknca_match_route.md),
[`pknca_parameter_renames()`](https://humanpred.github.io/pknca/reference/pknca_parameter_renames.md),
[`pknca_parameter_rules()`](https://humanpred.github.io/pknca/reference/pknca_parameter_rules.md),
[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md),
[`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)
