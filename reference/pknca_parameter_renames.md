# Earlier names of the NCA parameters

Parameters that were renamed (most so that the suffix names the AUC the
parameter is calculated from, as `cl.inf.obs` from `aucinf.obs`, and
that words are separated by dots, as `count.conc`) keep their earlier
names: each still calculates, under its old name, the value of the
parameter that replaced it, and requesting one warns
(`pknca_warning_deprecated_parameter`); the old name keeps working. The
earlier names are declared with the `historical_names` argument of
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md).

## Usage

``` r
pknca_parameter_renames()
```

## Value

A data.frame with one row per earlier name: `historical` (the earlier
name) and `current` (the parameter that replaced it), sorted by
`historical`

## See also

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
[`pknca_parameter_rules()`](https://humanpred.github.io/pknca/reference/pknca_parameter_rules.md),
[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md),
[`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)

## Examples

``` r
head(pknca_parameter_renames())
#>             historical            current
#> 1   adj_tobit_residual adj.tobit.residual
#> 2      aucint.all.dose         aucint.all
#> 3  aucint.inf.obs.dose     aucint.inf.obs
#> 4 aucint.inf.pred.dose    aucint.inf.pred
#> 5     aucint.last.dose        aucint.last
#> 6        aucivpbextall     aucivpbext.all
```
