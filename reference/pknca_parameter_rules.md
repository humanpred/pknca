# The rules that make NCA parameters from base parameters

Some NCA parameters are not registered one by one but made by a rule
from a base parameter: `ratio.<base>` is the ratio of `<base>` to its
value in a reference interval, and `mr.<base>` is the metabolite to
parent ratio of `<base>` (its reference is the same interval of the
parent analyte, named with the `group_ref` argument of
[`PKNCAdata()`](https://humanpred.github.io/pknca/reference/PKNCAdata.md)).
A member is registered for every eligible base when PKNCA is loaded; a
parameter registered later with
[`add.interval.col()`](https://humanpred.github.io/pknca/reference/add.interval.col.md)
does not get one.

## Usage

``` r
pknca_parameter_rules()
```

## Value

A data frame with one row per rule: `prefix` (members are named
`<prefix>.<base>`) and `bases` (the registered parameters a member is
made from, separated by commas)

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
[`pknca_parameter_renames()`](https://humanpred.github.io/pknca/reference/pknca_parameter_renames.md),
[`pknca_parameter_table()`](https://humanpred.github.io/pknca/reference/pknca_parameter_table.md),
[`pknca_presets()`](https://humanpred.github.io/pknca/reference/pknca_presets.md),
[`pknca_ref()`](https://humanpred.github.io/pknca/reference/pknca_ref.md)

## Examples

``` r
pknca_parameter_rules()
#>   prefix
#> 1  ratio
#> 2     mr
#>                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     bases
#> 1 auclast, aucall, aucint.last, aucint.all, aucivint.last, aucivint.all, c0, cmax, cmin, clast.obs, cav.last, cav.int.last, cav.int.all, cav.all, cav.ivint.last, cav.ivint.all, ctrough, cstart, ceoi, aucabove.predose.all, aucabove.trough.all, ae, aucivlast, aucivall, cav.iv.last, cav.iv.all, aucinf.obs, aucinf.pred, aucint.inf.obs, aucint.inf.pred, aucivint.inf.obs, aucivint.inf.pred, aucivinf.obs, aucivinf.pred, cav.int.inf.obs, cav.int.inf.pred, cav.ivint.inf.obs, cav.ivint.inf.pred
#> 2 auclast, aucall, aucint.last, aucint.all, aucivint.last, aucivint.all, c0, cmax, cmin, clast.obs, cav.last, cav.int.last, cav.int.all, cav.all, cav.ivint.last, cav.ivint.all, ctrough, cstart, ceoi, aucabove.predose.all, aucabove.trough.all, ae, aucivlast, aucivall, cav.iv.last, cav.iv.all, aucinf.obs, aucinf.pred, aucint.inf.obs, aucint.inf.pred, aucivint.inf.obs, aucivint.inf.pred, aucivinf.obs, aucivinf.pred, cav.int.inf.obs, cav.int.inf.pred, cav.ivint.inf.obs, cav.ivint.inf.pred
```
