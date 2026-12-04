# Add or remove parameters in the intervals of a PKNCAdata object

Add or remove parameters in the intervals of a PKNCAdata object

## Usage

``` r
interval_add_param(
  data,
  param = NULL,
  param_pattern = NULL,
  target_groups = NULL,
  ...
)

interval_remove_param(
  data,
  param = NULL,
  param_pattern = NULL,
  target_groups = NULL,
  ...
)
```

## Arguments

- data:

  A `PKNCAdata` object or a data.frame of intervals.

- param:

  A character vector of NCA parameter names.

- param_pattern:

  A character vector of regular expressions matching NCA parameter
  names. One or both of `param` and `param_pattern` must be given. A
  parameter made by a rule (see
  [`pknca_parameter_rules()`](https://humanpred.github.io/pknca/reference/pknca_parameter_rules.md))
  is selected only when the pattern does not also select its base, so
  `"clast.obs"` selects only `clast.obs`, and `"^ratio[.]"` selects the
  ratios; the six ratios that PKNCA registered by name before
  (`ratio.cmax`, `ratio.auclast`, `ratio.aucinf.obs`,
  `ratio.aucinf.pred`, `ratio.aucint.last`, and `ratio.aucint.all`) are
  selected by their base's pattern, as before.

- target_groups:

  A data.frame of group values restricting the change to matching
  intervals. Its columns are group columns of the intervals and/or
  `start` and `end`, so `data.frame(start = 0, end = 24)` selects the
  intervals from 0 to 24. Every column must match (and) for at least one
  row of `target_groups` (or). `NULL` (the default) applies the change
  to all intervals.

- ...:

  Not used; giving any argument here is an error
  (`pknca_error_unknown_argument`).

## Value

The input with the parameters added or removed.

## See also

[`interval_add_impute()`](https://humanpred.github.io/pknca/reference/interval_add_impute.md),
[`get.interval.cols()`](https://humanpred.github.io/pknca/reference/get.interval.cols.md)

Other Interval specifications:
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md),
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md),
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md),
[`get.interval.cols()`](https://humanpred.github.io/pknca/reference/get.interval.cols.md),
[`get.parameter.deps()`](https://humanpred.github.io/pknca/reference/get.parameter.deps.md),
[`interval_add_impute()`](https://humanpred.github.io/pknca/reference/interval_add_impute.md),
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

## Examples

``` r
intervals <- data.frame(start = 0, end = 24, cmax = TRUE, tmax = TRUE)
interval_add_param(intervals, param = c("auclast", "half.life"))
#>   start end cmax tmax auclast half.life
#> 1     0  24 TRUE TRUE    TRUE      TRUE
# At least one parameter must remain, so removing every one is an error
interval_remove_param(intervals, param_pattern = "^tmax$")
#>   start end cmax  tmax
#> 1     0  24 TRUE FALSE
```
