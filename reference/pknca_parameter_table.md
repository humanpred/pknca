# How each NCA parameter is classified for interval selection

How each NCA parameter is classified for interval selection

## Usage

``` r
pknca_parameter_table(param = NULL)
```

## Arguments

- param:

  Parameter names to describe. The default is every registered
  parameter.

## Value

A data.frame with one row per parameter and columns for the `concept`,
`tier`, `sample_type`, whether it is `sparse`, `dose_normalized`, or
`secondary` (needing inputs from more than one profile), and the `route`
and `dosing` contexts it applies to (comma-separated).

## Details

A parameter whose concept could not be resolved has `NA` for `concept`.
That is not an error: it is calculated normally when asked for by name,
but it is never selected automatically.

## See also

[`pknca_concept()`](https://humanpred.github.io/pknca/reference/pknca_concept.md),
[`get.interval.cols()`](https://humanpred.github.io/pknca/reference/get.interval.cols.md)

Other Interval specifications:
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md),
[`check.interval.specification()`](https://humanpred.github.io/pknca/reference/check.interval.specification.md),
[`choose.auc.intervals()`](https://humanpred.github.io/pknca/reference/choose.auc.intervals.md),
[`get.interval.cols()`](https://humanpred.github.io/pknca/reference/get.interval.cols.md),
[`get.parameter.deps()`](https://humanpred.github.io/pknca/reference/get.parameter.deps.md),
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
[`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)

## Examples

``` r
head(pknca_parameter_table())
#>    parameter concept     tier sample_type sparse secondary dose_normalized
#> 1    auclast     auc   common        spot  FALSE     FALSE           FALSE
#> 2 auclast_se     auc uncommon        spot   TRUE     FALSE           FALSE
#> 3 auclast_df     auc uncommon        spot   TRUE     FALSE           FALSE
#> 4     aucall     auc uncommon        spot  FALSE     FALSE           FALSE
#> 5  aucall_se     auc uncommon        spot   TRUE     FALSE           FALSE
#> 6  aucall_df     auc uncommon        spot   TRUE     FALSE           FALSE
#>                                                       route
#> 1 extravascular,iv_bolus,iv_infusion,iv_continuous_infusion
#> 2 extravascular,iv_bolus,iv_infusion,iv_continuous_infusion
#> 3 extravascular,iv_bolus,iv_infusion,iv_continuous_infusion
#> 4 extravascular,iv_bolus,iv_infusion,iv_continuous_infusion
#> 5 extravascular,iv_bolus,iv_infusion,iv_continuous_infusion
#> 6 extravascular,iv_bolus,iv_infusion,iv_continuous_infusion
#>                                    dosing
#> 1 single,first_dose,multiple,steady_state
#> 2 single,first_dose,multiple,steady_state
#> 3 single,first_dose,multiple,steady_state
#> 4 single,first_dose,multiple,steady_state
#> 5 single,first_dose,multiple,steady_state
#> 6 single,first_dose,multiple,steady_state
```
